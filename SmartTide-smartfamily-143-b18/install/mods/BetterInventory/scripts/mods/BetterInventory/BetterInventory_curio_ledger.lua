-- Curio rotation ledger. Sanitizes persisted history and bounded pending reports,
-- owns migration/eviction rules, and receives live acquisition state explicitly.
local CurioLedger = {}
local Promise=require("scripts/foundation/utilities/promise")
local MasterItems=require("scripts/backend/master_items")
local dependencies = {}

local STORE_ROTATION_GRACE_MS = 5000
local STORE_ROTATION_HOUR_MS = 60 * 60 * 1000
local MAX_STORE_ROTATION_AHEAD_MS = 2 * STORE_ROTATION_HOUR_MS
local MAX_ROTATION_HISTORY_ACCOUNTS = 4
local MAX_PENDING_REPORT_ITEMS = 8
local MAX_PENDING_REPORTS = 8
local MAX_PENDING_REPORT_TEXT_LENGTH = 96
local MAX_PENDING_REPORT_ID_LENGTH = 64
local ROTATION_HISTORY_SETTING_ID = "_automatic_curio_rotation_history"
local ROTATION_HISTORY_SCHEMA_VERSION = 4
-- A 320-entry bound applies ONLY to non-spending scan decisions. Native
-- pending intents are never removed; confirmed purchases are only pruned after
-- their native offer validity has provably elapsed.
local MAX_OFFER_RECEIPTS = 320
local OFFER_POLICY_VERSION = "HOTFIX146_DURABLE_FAST_PURCHASE_06"
local RECEIPT_STATES = {
    PURCHASE_PENDING=true, PURCHASE_ACK_UNCONFIRMED=true,
    PURCHASE_SETTLED=true, PURCHASE_UNCONFIRMED=true, PURCHASE_REJECTED_NATIVE=true,
    REJECTED=true, DEFERRED=true, TRANSIENT_FAILURE=true,
}
local PENDING_RECEIPT = {
    PURCHASE_PENDING=true, PURCHASE_ACK_UNCONFIRMED=true,
    PURCHASE_UNCONFIRMED=true,
}
local function receipt_protected(r)
    return type(r)=="table" and PENDING_RECEIPT[r.status]==true
end
-- NEXT34: terminal rejection is not ACK and is not an ambiguous timeout.
-- Do not apply this to a historical journal without the live typed response.
function CurioLedger.native_offer_rejected34(error_value, candidate)
    if type(error_value)~='table' or error_value.code~=400 or type(error_value.description)~='string'
        or type(candidate)~='table' or type(candidate.offer_id)~='string' then return false end
    local offer=candidate.offer
    local front=type(offer)=='table' and offer._store_front
    local data=type(front)=='table' and front.data
    local name=type(data)=='table' and data.name
    if type(name)~='string' or name=='' or offer.offerId~=candidate.offer_id
        or tostring(front.character_id or '')~=tostring(candidate.character_id or '')
        or not candidate.character_id then return false end
    local description=error_value.description:gsub('^"+',''):gsub('"+$','')
    return description=='No such offer: '..candidate.offer_id..' in store '..name
end
local function receipt_string(value, limit)
    if type(value)~="string" and type(value)~="number" then return nil end
    local text=tostring(value):gsub("[%c|]", "_")
    return text~="" and text:sub(1,limit or 120) or nil
end
local function exact_millis(value)
    local n=tonumber(value)
    if n and n==n and n>0 and n<math.huge then return math.floor(n+0.5) end
    return nil
end
-- Native price validity is a separate dimension from the hourly Ordo scan.
-- Melk offers may remain active when the Ordo boundary advances.
local function offer_validity(candidate)
    if type(candidate)~="table" then return nil,nil end
    local offer=type(candidate.offer)=="table" and candidate.offer or nil
    local price=offer and type(offer.price)=="table" and offer.price or nil
    local from=exact_millis(price and price.validFrom)
    local until_ms=exact_millis(price and price.validTo)
    if from and until_ms and until_ms<=from then return nil,nil end
    return from,until_ms
end
local function store_kind(candidate)
    return candidate.store_kind=="mark" and "mark" or "credit"
end
local function store_catalogue(candidate)
    if store_kind(candidate)=="mark" then return "mark_aliases" end
    return receipt_string(candidate.store_catalogue,60) or "personal"
end
-- Two independent rolling digests: a fingerprint is diagnostic and forces
-- review of a changed candidate, NOT permission to resend an uncertain POST.
-- NEXT26: native price.amount is a table, never an identity-bearing scalar.
-- Canonicalize the native item overrides (the data consumed by MasterItems),
-- not the whole storefront with callbacks, caches and transient metadata.
local function fingerprint_text(value, byte_budget)
    local parts, active, entries = {}, {}, 0
    local function append(v, depth)
        entries = entries + 1
        if entries > 4096 or depth > 12 then error("fingerprint_content_limit") end
        local kind = type(v)
        if byte_budget then
            byte_budget = byte_budget - 32 - (kind == "string" and #v or 0)
            if byte_budget < 0 then error("planning_evidence_size_limit") end
        end
        if kind == "nil" then parts[#parts + 1] = "z;"
        elseif kind == "boolean" then parts[#parts + 1] = v and "b1;" or "b0;"
        elseif kind == "number" then
            if v ~= v or v == math.huge or v == -math.huge then error("fingerprint_number_invalid") end
            parts[#parts + 1] = "n" .. string.format("%.17g", v == 0 and 0 or v) .. ";"
        elseif kind == "string" then
            if #v > 4096 then error("fingerprint_string_limit") end
            parts[#parts + 1] = "s" .. tostring(#v) .. ":" .. v
        elseif kind == "table" then
            if byte_budget and getmetatable(v) ~= nil then error("planning_evidence_not_plain") end
            if active[v] then error("fingerprint_content_cycle") end
            active[v] = true
            local keys = {}
            for key in pairs(v) do
                local key_kind = type(key)
                if key_kind ~= "string" and key_kind ~= "number" then error("fingerprint_key_invalid") end
                if byte_budget and #keys >= 4096-entries then error("planning_evidence_field_limit") end
                keys[#keys + 1] = key
            end
            table.sort(keys, function(a, b)
                if type(a) ~= type(b) then return type(a) < type(b) end
                return a < b
            end)
            parts[#parts + 1] = "t" .. tostring(#keys) .. "{"
            for _, key in ipairs(keys) do append(key, depth + 1); append(v[key], depth + 1) end
            parts[#parts + 1] = "}"
            active[v] = nil
        else error("fingerprint_type_invalid") end
    end
    append(value, 0)
    return table.concat(parts)
end
local function fingerprint_payload(candidate)
    local offer=type(candidate.offer)=="table" and candidate.offer or {}
    local description=type(offer.description)=="table" and offer.description or {}
    local sku=type(offer.sku)=="table" and offer.sku or {}
    local price=type(offer.price)=="table" and offer.price or {}
    local amount=type(price.amount)=="table" and price.amount or {}
    local front=type(offer._store_front)=="table" and offer._store_front or {}
    local data=type(front.data)=="table" and front.data or {}
    local catalog=type(data.catalog)=="table" and data.catalog or {}
    return {
        format="FP7",store=store_kind(candidate),catalogue=store_catalogue(candidate),
        kind=candidate.kind,character=candidate.character_id,offer_id=candidate.offer_id,
        currency=candidate.currency,price=candidate.price,item_level=candidate.item_level,
        primary_trait=candidate.primary_trait,primary_value=candidate.primary_value,
        curio_variant=candidate.curio_variant_id,curio_is_godroll=candidate.curio_is_godroll,
        weapon_family=candidate.weapon_family,weapon_template=candidate.weapon_template,
        verdict=candidate.verdict_status,matched_index=candidate.matched_index,
        rarity=candidate.rarity,item_rarity=candidate.item_rarity,
        master_version=candidate._native_master_data_version,
        native={id=description.id,gear_id=description.gear_id,gearId=description.gearId,
            overrides=description.overrides,category=sku.category,
            price_id=price.id,currency=amount.type,amount=tonumber(amount.amount) or amount.amount,
            valid_from=tonumber(price.validFrom) or price.validFrom,
            valid_to=tonumber(price.validTo) or price.validTo,
            store_name=data.name,catalog_id=catalog.id,
            character=front.character_id,account=front.account_id},
    }
end
local function fingerprint_digest(text)
    local h1,h2=2166136261,5381
    for i=1,#text do
        local c=text:byte(i)
        h1=(h1*33+c)%4294967296
        h2=(h2*65599+c)%4294967296
    end
    return string.format("FP7_%08x_%08x",h1,h2)
end
-- NEXT27: optional immutable field evidence. It never authorizes a purchase;
-- the existing FP7 byte stream and revalidation gates remain authoritative.
-- Bound both the number and depth of paths; never retain native field values.
local function fingerprint_components(payload)
    local out,count={},0
    local function visit(value,path,depth)
        if count>=128 or depth>6 then out.__truncated=true;return end
        local ok,text=pcall(fingerprint_text,value)
        count=count+1
        out[path]={kind=type(value),digest=ok and fingerprint_digest(text) or "UNREADABLE"}
        if type(value)~="table" then return end
        local keys={}
        for key in pairs(value) do keys[#keys+1]=key end
        table.sort(keys,function(a,b)
            if type(a)~=type(b) then return type(a)<type(b) end
            return a<b
        end)
        for _,key in ipairs(keys) do
            local child
            if type(key)=="number" and key>=0 and key<=4096 and key==math.floor(key) then
                child=path.."["..tostring(key).."]"
            elseif type(key)=="string" and #key<=48 and key:match("^[A-Za-z_][A-Za-z0-9_]*$") then
                child=path=="" and key or path.."."..key
            else
                -- A backend map key could itself be an identifier; its parent
                -- component still records a change without disclosing the key.
                out.__truncated=true
            end
            if child then visit(value[key],child,depth+1) end
            if count>=128 then out.__truncated=true;break end
        end
    end
    visit(payload,"",0)
    out[""]=nil
    return out
end
-- A small immutable identity summary is retained even when verbose logging is
-- disabled. It identifies a changed branch without retaining/logging values.
local function fingerprint_summary(payload)
    local out = {}
    for key, value in pairs(payload) do
        if key ~= "native" then
            out[key] = {kind=type(value), digest=fingerprint_digest(fingerprint_text(value))}
        end
    end
    for key, value in pairs(payload.native or {}) do
        out["native."..key] = {kind=type(value), digest=fingerprint_digest(fingerprint_text(value))}
    end
    return out
end
local function offer_fingerprint(candidate,include_components)
    if type(candidate)~="table" then return nil end
    local payload=fingerprint_payload(candidate)
    local ok,text=pcall(fingerprint_text,payload)
    if not ok then return nil end
    local fingerprint=fingerprint_digest(text)
    if include_components==true then
        return fingerprint,fingerprint_components(payload),fingerprint_summary(payload)
    elseif include_components=="summary" then
        return fingerprint,fingerprint_summary(payload)
    end
    return fingerprint
end
-- NEXT29: an Offer description carries a preview-instance gearId (gear_id is
-- the alias installed by native Offer.init). Native purchase identity is the
-- offer/price/catalogue route, not that preview instance. Preserve FP7 for
-- legacy callers and diagnostics; this stricter, optional boundary compares
-- the complete item description and native purchase inputs except BOTH equal
-- preview aliases. Missing source shape remains unknown, never permission.
local function offer_transaction_fingerprint(candidate)
    if type(candidate)~="table" then return nil end
    local offer=candidate.offer
    local front=type(offer)=="table" and offer._store_front
    local data=type(front)=="table" and front.data
    local catalog=type(data)=="table" and data.catalog
    local description=type(offer)=="table" and offer.description
    local price=type(offer)=="table" and offer.price
    local amount=type(price)=="table" and price.amount
    local function text(v) return type(v)=="string" and v~="" end
    if type(offer)~="table" or type(offer.make_purchase)~="function"
        or type(offer._is_personal)~="boolean" or not text(offer.offerId)
        or type(offer.sku)~="table" or offer.sku.category~="item_instance"
        or type(front)~="table" or type(front._on_interaction)~="function"
        or not text(front.account_id) or not text(front.wallet_owner)
        or type(data)~="table" or not text(data.name)
        or type(catalog)~="table" or not text(catalog.id)
        or type(description)~="table" or not text(description.id)
        or not text(description.gearId) or description.gear_id~=description.gearId
        or type(description.overrides)~="table" or type(price)~="table"
        or not text(price.id) or type(amount)~="table" or not text(amount.type)
        or tonumber(amount.amount)~=candidate.price or candidate.currency~=amount.type
        or candidate.offer_id~=offer.offerId or not text(candidate.character_id)
        or (front.character_id~=nil and front.character_id~=candidate.character_id)
    then return nil end
    local payload=fingerprint_payload(candidate)
    payload.format="FP7_NATIVE_TRANSACTION29"
    local content={}
    for key,value in pairs(description) do
        if key~="gearId" and key~="gear_id" then content[key]=value end
    end
    payload.native.gearId=nil;payload.native.gear_id=nil
    payload.native.description=content
    payload.native.price=price
    payload.native.offer_id=offer.offerId
    payload.native.personal=offer._is_personal
    payload.native.wallet_owner=front.wallet_owner
    payload.native.sku=offer.sku
    payload.native.entitlement=offer.entitlement
    payload.native.owned_skus=offer.owned_skus
    payload.native.offer_state=offer.state
    payload.native.offer_version=offer.version
    payload.native.store_version=data.version
    payload.native.catalog=catalog
    local ok,encoded=pcall(fingerprint_text,payload)
    return ok and fingerprint_digest(encoded) or nil
end
local function sanitize_receipts(source)
    local out={}
    if type(source)~="table" then return out end
    for key,raw in pairs(source) do
        if type(key)=="string" and #key<=240 and type(raw)=="table"
            and RECEIPT_STATES[raw.status] then
            local gear_ids={}
            if type(raw.gear_ids)=="table" and #raw.gear_ids<=12 then
                for _,id in ipairs(raw.gear_ids) do
                    local safe=receipt_string(id,100)
                    if safe then gear_ids[#gear_ids+1]=safe end
                end
            end
            out[key]={status=raw.status,
                -- Do not rewrite the policy identity of an old native POST.
                policy_version=receipt_string(raw.policy_version,100) or "LEGACY_UNKNOWN",
                reason=receipt_string(raw.reason,120) or "UNKNOWN",
                intent=receipt_string(raw.intent,120),updated_at_ms=exact_millis(raw.updated_at_ms) or 0,
                offer_id=receipt_string(raw.offer_id,120),character_id=receipt_string(raw.character_id,120),
                store=receipt_string(raw.store,60),
                store_catalogue=receipt_string(raw.store_catalogue,60),
                rotation=exact_millis(raw.rotation),gear_ids=gear_ids,
                native_valid_from_ms=exact_millis(raw.native_valid_from_ms),
                native_valid_to_ms=exact_millis(raw.native_valid_to_ms),
                offer_fingerprint=receipt_string(raw.offer_fingerprint,100),
                native_transaction_id=receipt_string(raw.native_transaction_id,120),
                purchase_kind68=receipt_string(raw.purchase_kind68,40),
                source_master68=receipt_string(raw.source_master68,240),
                source_template68=receipt_string(raw.source_template68,120),
                target_template68=receipt_string(raw.target_template68,120),
                save_account68=receipt_string(raw.save_account68,120),
                prospective37=raw.prospective37==true or nil,
                source_template37=receipt_string(raw.source_template37,120),
                target_template37=receipt_string(raw.target_template37,120),
                family37=receipt_string(raw.family37,120),
                save_account37=receipt_string(raw.save_account37,120),
                acquisition_reason38=receipt_string(raw.acquisition_reason38,40),
                source_strict38=raw.source_strict38==true or nil,
                old_keeper38=receipt_string(raw.old_keeper38,120),
                progression_old61=receipt_string(raw.progression_old61,120),
                progression_pattern61=receipt_string(raw.progression_pattern61,240),
                progression_template61=receipt_string(raw.progression_template61,120),
                progression_wave61=receipt_string(raw.progression_wave61,40),
                progression_save61=receipt_string(raw.progression_save61,120),
                -- The journal validator owns this schema. Preserve malformed
                -- route evidence rather than normalizing it into a direct pair.
                progression_link72=raw.progression_link72,
                progression_quote72=raw.progression_quote72,
                progression_preparation61=raw.progression_preparation61,
                progression_wallet_scope72=raw.progression_wallet_scope72,
                progression_settled61=raw.progression_settled61==true or nil}
        end
    end
    return out
end
local safety42
local function safety_module42(mod)
    if not safety42 and mod and type(mod.io_dofile)=='function' then
        local ok,value=pcall(mod.io_dofile,mod,'BetterInventory/scripts/mods/BetterInventory/BetterInventory_cleanup_safety28')
        if ok and type(value)=='table' then safety42=value end
    end
    return safety42
end
local function write_admitted42(mod)
    local s=safety_module42(mod)
    if not s then return false,'JOURNAL_VALIDATOR_UNAVAILABLE' end
    local _,known,reason,_,account=s.journal_status42(mod)
    if known~=true then return false,reason end
    return true,account
end
-- Verify the whole in-memory DMF journal after each write, not merely set's
-- return value. This is not a claim of durable SaveManager disk flush.
local function persist_checked42(mod,history)
    local function equal(a,b,depth)
        if type(a)~=type(b) then return false end
        if type(a)~='table' then return a==b end
        if depth>16 then return false end
        for k,v in pairs(a) do if not equal(v,b[k],depth+1) then return false end end
        for k in pairs(b) do if a[k]==nil then return false end end
        return true
    end
    local function copy(v,depth)
        if type(v)~='table' then return v end
        if depth>16 then error('JOURNAL_DEPTH_INVALID') end
        local t={};for k,x in pairs(v) do t[k]=copy(x,depth+1) end;return t
    end
    local ok,expected=pcall(copy,history,0)
    if not ok then return false end
    local written,returned=pcall(mod.set,mod,ROTATION_HISTORY_SETTING_ID,history,false)
    if not written or returned==false then return false end
    local safety=safety_module42(mod)
    local _,valid,_,_,_,observed=safety.journal_status42(mod)
    return valid==true and equal(expected,observed,0)
end
CurioLedger.write_admitted42=write_admitted42
CurioLedger.persist_checked42=persist_checked42
local function bounded_receipts(receipts,now,mod)
    local intents=mod and mod:get('_betterinventory_mk36_intents')
    local migrations=mod and mod:get('_betterinventory_migration32')
    local safety=safety_module42(mod)
    local function settled_conversion(r)
        local id=r.gear_ids and #r.gear_ids==1 and r.gear_ids[1]
        local record=type(intents)=='table' and id and intents[id]
        if not safety then return false end
        local plan={character_id=r.character_id,save_account38=r.save_account37,weapon_template=r.source_template37,
            replacement_target_template=r.target_template37,weapon_family=r.family37,replacement_target_gear_id=r.old_keeper38,
            acquisition_reason=r.acquisition_reason38 or 'missing_mk',source_strict37=r.source_strict38==true,
            offer_id=r.offer_id,native_transaction_id=r.native_transaction_id,rotation=r.rotation,intent=r.intent,
            offer_fingerprint=r.offer_fingerprint,store=r.store,store_catalogue=r.store_catalogue,
            native_valid_from_ms=r.native_valid_from_ms,native_valid_to_ms=r.native_valid_to_ms,policy_version=r.policy_version}
        return safety.plan_settled38(record,plan)
    end
    local candidates={}
    local seen=0
    for key,receipt in pairs(receipts) do
        -- An authoritative native validTo is positive evidence that a settled
        -- availability period can no longer be purchased. There is NO TTL
        -- eviction for unknown/native-ambiguous receipts.
        local progression_pending=receipt.progression_old61 and (not safety or safety.progression_receipt_pending61(receipt,migrations))
        if receipt.status=="PURCHASE_SETTLED" and not progression_pending
            and (not receipt.prospective37 or settled_conversion(receipt)) and receipt.native_valid_to_ms
            and now and now>receipt.native_valid_to_ms+STORE_ROTATION_GRACE_MS then
            receipts[key]=nil
        elseif not receipt_protected(receipt) and receipt.status~="PURCHASE_SETTLED" then
            seen=seen+1
            candidates[#candidates+1]={key=key,clock=tonumber(receipt.updated_at_ms) or 0}
        end
    end
    if seen<=MAX_OFFER_RECEIPTS then return receipts end
    table.sort(candidates,function(a,b)
        if a.clock~=b.clock then return a.clock>b.clock end
        return a.key<b.key
    end)
    for i=MAX_OFFER_RECEIPTS+1,#candidates do receipts[candidates[i].key]=nil end
    return receipts
end

CurioLedger.configure = function(options)
	dependencies = type(options) == "table" and options or {}
end

local function server_time()
	local callback = dependencies.server_time

	return type(callback) == "function" and callback() or nil
end

local function account_key()
	local callback = dependencies.account_key

	return type(callback) == "function" and callback() or "default"
end

local function enabled(mod)
	local callback = dependencies.enabled

	return type(callback) == "function" and callback(mod) or false
end

local function log_info(mod, message)
	local callback = dependencies.log_info

	if type(callback) == "function" then
		return callback(mod, message)
	end
end

local function bounded_report_text(value, maximum)
	if type(value) ~= "string" then
		return ""
	end

	value = string.gsub(value, "[%c]", " ")

	if #value > maximum then
		return string.sub(value, 1, maximum)
	end

	return value
end

local function sane_rotation_boundary(value, now)
	value = tonumber(value)
	now = tonumber(now) or server_time()

	if not value or value ~= value or not now or value <= now then
		return
	end

	if value > now + MAX_STORE_ROTATION_AHEAD_MS then
		return
	end

	return math.floor(value + 0.5)
end

local function fallback_rotation_boundary(now)
	now = tonumber(now)

	if not now then
		return
	end

	return (math.floor(now / STORE_ROTATION_HOUR_MS) + 1) * STORE_ROTATION_HOUR_MS
end

local function sanitize_pending_report_item(source)
	if type(source) ~= "table" then
		return
	end

	local character_id = bounded_report_text(source.character_id, MAX_PENDING_REPORT_TEXT_LENGTH)
	local character_name = bounded_report_text(source.character_name, MAX_PENDING_REPORT_TEXT_LENGTH)
	local class_name = bounded_report_text(source.class_name, MAX_PENDING_REPORT_TEXT_LENGTH)
	local currency

	if source.currency == "credits" or source.currency == "marks" then
		currency = source.currency
	end

	local item_level = tonumber(source.item_level)
	local price = tonumber(source.price)

	if not currency or not item_level or not price then
		return
	end

	local common = {
		character_id = character_id,
		character_name = character_name,
		class_name = class_name,
		item_level = math.max(0, math.floor(item_level + 0.5)),
		price = math.max(0, math.floor(price + 0.5)),
		currency = currency,
	}

	if source.kind == "godroll" then
		local weapon_name = bounded_report_text(source.weapon_name, MAX_PENDING_REPORT_TEXT_LENGTH)
		local weapon_template = bounded_report_text(source.weapon_template, MAX_PENDING_REPORT_TEXT_LENGTH)

		if weapon_name == "" and weapon_template == "" then
			return
		end

		common.kind = "godroll"
		common.weapon_name = weapon_name
		common.weapon_template = weapon_template

		return common
	end

	local label_id = bounded_report_text(source.label_id, MAX_PENDING_REPORT_TEXT_LENGTH)
	local primary_value = tonumber(source.primary_value)

	if label_id == "" or not primary_value then
		return
	end

	common.label_id = label_id
	common.primary_value = primary_value
	common.unit = bounded_report_text(source.unit, 16)

	return common
end

local function sanitize_pending_report(source)
	if type(source) ~= "table" then
		return
	end

	local report_id = bounded_report_text(source.report_id, MAX_PENDING_REPORT_ID_LENGTH)

	if report_id == "" then
		return
	end

	local result = {
		account_key = bounded_report_text(source.account_key, MAX_PENDING_REPORT_TEXT_LENGTH),
		context = source.context == "operative_selection" and source.context or "morningstar",
		created_at_ms = tonumber(source.created_at_ms) or 0,
		insufficient = {},
		notification_dispatched = source.notification_dispatched == true,
		partial_failure = source.partial_failure == true,
		purchased = {},
		report_id = report_id,
		spent = {
			credits = 0,
			marks = 0,
		},
	}

	local item_count = 0

	for _, field in ipairs({"purchased", "insufficient"}) do
		local source_items = source[field]

		if type(source_items) == "table" then
			for index = 1, #source_items do
				if item_count >= MAX_PENDING_REPORT_ITEMS then
					break
				end

				local item = sanitize_pending_report_item(source_items[index])

				if item then
					result[field][#result[field] + 1] = item
					item_count = item_count + 1
				end
			end
		end
	end

	local source_spent = source.spent

	if type(source_spent) == "table" then
		for _, currency in ipairs({"credits", "marks"}) do
			result.spent[currency] = math.max(0, math.floor(tonumber(source_spent[currency]) or 0))
		end
	end

	if item_count == 0 then
		return
	end

	return result
end

local function sanitize_pending_reports(source, legacy_report)
	local result = {}
	local seen_ids = {}

	local function append(candidate)
		local report = sanitize_pending_report(candidate)

		if not report or seen_ids[report.report_id] then
			return
		end

		seen_ids[report.report_id] = true
		result[#result + 1] = report
	end

	if type(source) == "table" then
		for index = 1, #source do
			if #result >= MAX_PENDING_REPORTS then
				break
			end

			append(source[index])
		end
	end

	-- Schema 1/2 installations have one pending_report. Migrate it once and
	-- keep all newer reports in the ordered queue thereafter.
	if #result == 0 then
		append(legacy_report)
	end

	return result
end

local function sanitize_rotation_history(source, now)
	local result = {
		schema_version = ROTATION_HISTORY_SCHEMA_VERSION,
		accounts = {},
	}

	if type(source) ~= "table" or type(source.accounts) ~= "table" then
		return result
	end

	local source_schema_version = math.floor(tonumber(source.schema_version) or 1)
	-- Schema 3 only adds the pending-report queue. Schema 2's confirmed
	-- storefront boundaries remain trustworthy during this additive migration.
	local boundaries_are_trusted = source_schema_version >= 2

	for key, entry in pairs(source.accounts) do
		if type(entry) == "table" then
			local account = {}
			local next_refresh_at_ms = tonumber(entry.next_refresh_at_ms)
			local last_successful_scan_at_ms = tonumber(entry.last_successful_scan_at_ms)
			local last_used_at_ms = tonumber(entry.last_used_at_ms)

			-- Schema 1 could persist the next fallback hour after evaluating an
			-- expired pre-refresh response. Preserve reports and account metadata,
			-- but force one safe scan under the confirmed-boundary rules instead of
			-- trusting a potentially poisoned consumption gate.
			if boundaries_are_trusted and next_refresh_at_ms and next_refresh_at_ms > 0 and (not now or next_refresh_at_ms <= now + MAX_STORE_ROTATION_AHEAD_MS) then
				account.next_refresh_at_ms = math.floor(next_refresh_at_ms + 0.5)
			end

			if boundaries_are_trusted and last_successful_scan_at_ms and last_successful_scan_at_ms > 0 then
				account.last_successful_scan_at_ms = math.floor(last_successful_scan_at_ms + 0.5)
			end

			if last_used_at_ms and last_used_at_ms > 0 then
				account.last_used_at_ms = math.floor(last_used_at_ms + 0.5)
			end

			if type(entry.last_context) == "string" and #entry.last_context <= 32 then
				account.last_context = entry.last_context
			end

            account.pending_reports = sanitize_pending_reports(entry.pending_reports, entry.pending_report)
            -- Schema 1-3 recorded a rotation *even before* a native purchase
            -- settled. Never trust that old gate as proof of full evaluation.
            account.rotation_status = source_schema_version>=4 and entry.rotation_status=="ROTATION_COMPLETE"
                and "ROTATION_COMPLETE" or "ROTATION_UNVERIFIED"
            -- A present receipt map must survive additive migration even when the
            -- schema marker is older or missing; journal admission validates it.
            account.offer_receipts = sanitize_receipts(entry.offer_receipts)

            if type(entry.offer_receipts)=="table" or account.next_refresh_at_ms or account.last_successful_scan_at_ms or account.last_used_at_ms or #account.pending_reports > 0 or next(account.offer_receipts)~=nil then
				result.accounts[tostring(key)] = account
			end
		end
	end

	return result
end

local function ensure_rotation_history(mod, state)
	local account_key = account_key()

	if state.account_key == account_key and state.rotation_history then
		local entry = state.rotation_history.accounts[account_key]

		if not entry then
			entry = {
				pending_reports = {},
			}
			state.rotation_history.accounts[account_key] = entry
		end

        entry.pending_reports = entry.pending_reports or {}
        entry.offer_receipts = entry.offer_receipts or {}
        entry.rotation_status = entry.rotation_status or "ROTATION_UNVERIFIED"

        state.next_rotation_at_ms = entry.next_refresh_at_ms

		return entry
	end

	if state.account_key and state.account_key ~= account_key then
		state.token = state.token + 1
		state.entry_consumed = false
		state.completed = false
		state.elapsed = 0
		state.scan_attempts = 0
		state.scheduled = enabled(mod)
		state.started = false
		state.rotation_boundary_ms = nil
		state.ledger_rotation_boundary_ms = nil
		if dependencies.on_account_changed then
			dependencies.on_account_changed(mod, state)
		end
	end

	state.account_key = account_key
	state.rotation_history = sanitize_rotation_history(mod:get(ROTATION_HISTORY_SETTING_ID), server_time())
	local entry = state.rotation_history.accounts[account_key]

	if not entry then
		entry = {
			pending_reports = {},
		}
		state.rotation_history.accounts[account_key] = entry
	end

    entry.pending_reports = entry.pending_reports or {}
    entry.offer_receipts = entry.offer_receipts or {}
    entry.rotation_status = entry.rotation_status or "ROTATION_UNVERIFIED"

    state.next_rotation_at_ms = entry.next_refresh_at_ms
	state.rotation_boundary_ms = state.next_rotation_at_ms

	return entry
end

local function persist_rotation_boundary(mod, state, boundary_ms, context)
    local admitted,account=write_admitted42(mod)
    if not admitted or account~=account_key() then return false,account end
    state.rotation_history=nil
	local entry = ensure_rotation_history(mod, state)
	local now = server_time() or 0

	if not boundary_ms or boundary_ms <= now then
		return false
	end

    entry.next_refresh_at_ms = math.floor(boundary_ms + 0.5)
    entry.rotation_status = "ROTATION_COMPLETE"
    entry.last_successful_scan_at_ms = math.floor(now + 0.5)
	entry.last_used_at_ms = math.floor(now + 0.5)
	entry.last_context = context
	state.next_rotation_at_ms = entry.next_refresh_at_ms

	local accounts = state.rotation_history.accounts
	local migrations = mod:get('_betterinventory_migration32')
	local safety = safety_module42(mod)
	local account_count = 0

	for _ in pairs(accounts) do
		account_count = account_count + 1
	end

	while account_count > MAX_ROTATION_HISTORY_ACCOUNTS do
		local oldest_key
		local oldest_time = math.huge

		for key, value in pairs(accounts) do
			if key ~= state.account_key then
				local used_at = tonumber(value.last_used_at_ms) or 0

                local unresolved=false
                for _,receipt in pairs(value.offer_receipts or {}) do
                    if receipt_protected(receipt) or receipt.prospective37
                        or receipt.progression_old61 and (not safety or safety.progression_receipt_pending61(receipt,migrations)) then
                        unresolved=true
                        break
                    end
                end
                if not unresolved and used_at<oldest_time then
                    oldest_key=key
                    oldest_time=used_at
                end
			end
		end

		if not oldest_key then
			break
		end

		accounts[oldest_key] = nil
		account_count = account_count - 1
	end

    local success=persist_checked42(mod,state.rotation_history)
    if not success then
        entry.rotation_status="ROTATION_UNVERIFIED"
		log_info(mod, "Could not persist the Automatic Curio Buyer rotation boundary; session memory remains protective.")
	end

	return success
end

local function commit_rotation_boundary(mod, state, boundary_ms, context)
	local now = server_time()
	boundary_ms = sane_rotation_boundary(boundary_ms, now)

	if not boundary_ms then
		return false,"ROTATION_BOUNDARY_EXPIRED_OR_INVALID"
	end

    -- FULL ROTATION completion is exclusively after all required storefront
    -- reads, candidate evaluations, POST ACKs and GearService readbacks.
    -- Defense-in-depth: an old in-flight native intent forbids completion even
    -- if a caller accidentally declares an empty terminal candidate set.
    local admitted,account=write_admitted42(mod)
    if not admitted or account~=account_key() then return false,account end
    state.rotation_history=nil
    local entry=ensure_rotation_history(mod,state)
    for _,receipt in pairs(entry.offer_receipts or {}) do
        if receipt.rotation==math.floor(boundary_ms) and PENDING_RECEIPT[receipt.status] then
            log_info(mod,"ROTATION_NOT_COMPLETE reason=UNRECONCILED_PURCHASE_RECEIPT")
            return false,"UNRECONCILED_PURCHASE_RECEIPT"
        end
    end
	state.rotation_boundary_ms = boundary_ms
	state.next_rotation_at_ms = boundary_ms
	state.ledger_rotation_boundary_ms = boundary_ms

    if mod:get("automatic_curio_once_per_store_rotation")~=false then
        local persisted=persist_rotation_boundary(mod,state,boundary_ms,context)
        if not persisted then return false,"ROTATION_LEDGER_PERSIST_FAILED" end
        state.next_rotation_at_ms=boundary_ms
    end
    return true
end

local function rotation_gate_status(mod, state)
	if mod:get("automatic_curio_once_per_store_rotation") == false then
		return true
	end

	local now = server_time()

	if not now then
		return
	end

	local entry = ensure_rotation_history(mod, state)
    -- In particular, schema-3 `consumed_rotation` entries must be revisited:
    -- their gate may have been written *before* a POST/gear readback.
    if entry.rotation_status ~= "ROTATION_COMPLETE" then return true end
    local next_refresh_at_ms = tonumber(entry.next_refresh_at_ms or state.next_rotation_at_ms)

    if not next_refresh_at_ms then
		return true
	end

	return now >= next_refresh_at_ms + STORE_ROTATION_GRACE_MS
end
-- The receipt key identifies a *native availability period*, when the server
-- supplies it. The hourly Ordo boundary is merely a last-resort scan key.
-- Older schema-4 keys remain readable through the independent identity lookup.
local function offer_receipt_key(candidate,boundary_ms)
    if type(candidate)~="table" then return nil end
    local character=receipt_string(candidate.character_id,80)
    local offer=receipt_string(candidate.offer_id,100)
    local rotation=exact_millis(boundary_ms)
    if not character or not offer or not rotation then return nil end
    local from,until_ms=offer_validity(candidate)
    local period
    if from or until_ms then
        period="V"..tostring(from or 0).."_"..tostring(until_ms or 0)
    else
        period="R"..tostring(rotation)
    end
    return character.."|"..store_kind(candidate).."|"..period.."|"..offer
end
local function same_native_offer(receipt,candidate)
    if type(receipt)~="table" or type(candidate)~="table" then return false end
    if receipt.character_id~=receipt_string(candidate.character_id,120)
        or receipt.offer_id~=receipt_string(candidate.offer_id,120)
        or receipt.store~=store_kind(candidate) then return false end
    -- The two Melk views are aliases of one native offer. A different store
    -- category must never block another independent category.
    if store_kind(candidate)~="mark" and receipt.store_catalogue
        and receipt.store_catalogue~=store_catalogue(candidate) then return false end
    return true
end
local function separate_availability(receipt,candidate)
    local from,until_ms=offer_validity(candidate)
    local old_from=exact_millis(receipt.native_valid_from_ms)
    local old_until=exact_millis(receipt.native_valid_to_ms)
    if from and old_until and from>=old_until then return true end
    if until_ms and old_from and until_ms<=old_from then return true end
    -- A trusted new native validFrom later than a legacy settled purchase
    -- timestamp establishes a new period even when the old receipt had no
    -- native expiry. Never use this rule for any unresolved native POST.
    if receipt.status=="PURCHASE_SETTLED" and from and not old_until
        and tonumber(receipt.updated_at_ms) and receipt.updated_at_ms>0
        and from>receipt.updated_at_ms then return true end
    return false
end
local function locate_receipt(receipts,key,candidate,boundary_ms)
    local exact=receipts[key]
    if receipt_protected(exact) then return exact,key end
    -- Pending must win over even a fresh local rejection. This is critical
    -- when an earlier native POST used a different hourly scan key.
    local pending,pending_key,settled,settled_key
    local now_rotation=exact_millis(boundary_ms)
    for other_key,r in pairs(receipts) do
        if other_key~=key and same_native_offer(r,candidate) then
            if receipt_protected(r) then
                if not pending or (tonumber(r.updated_at_ms) or 0)>(tonumber(pending.updated_at_ms) or 0) then
                    pending,pending_key=r,other_key
                end
            elseif r.status=="PURCHASE_SETTLED" and not separate_availability(r,candidate) then
                local from,until_ms=offer_validity(candidate)
                local same_period=(from and r.native_valid_from_ms==from)
                    or (until_ms and r.native_valid_to_ms==until_ms)
                    or (from and r.native_valid_to_ms and from<r.native_valid_to_ms)
                    or (until_ms and r.native_valid_from_ms and until_ms>r.native_valid_from_ms)
                -- Unknown Melk availability is conservatively one still-active
                -- offer until the native backend proves a *new* validity period.
                local legacy_mark=store_kind(candidate)=="mark"
                    and (not from or not r.native_valid_to_ms)
                if same_period or legacy_mark or (now_rotation and r.rotation==now_rotation) then
                    if not settled or (tonumber(r.updated_at_ms) or 0)>(tonumber(settled.updated_at_ms) or 0) then
                        settled,settled_key=r,other_key
                    end
                end
            end
        end
    end
    if pending then return pending,pending_key end
    if exact and exact.status=="PURCHASE_SETTLED" and not separate_availability(exact,candidate) then
        return exact,key
    end
    if settled then return settled,settled_key end
    if exact and exact.status=="PURCHASE_SETTLED" then return nil,nil end
    if exact and exact.status=='PURCHASE_REJECTED_NATIVE' then return exact,key end
    -- A rejection belongs to its original fingerprint and policy, not to an
    -- unrelated version of a reused offer ID.
    if exact and (exact.policy_version~=OFFER_POLICY_VERSION or
        (exact.offer_fingerprint and exact.offer_fingerprint~=offer_fingerprint(candidate))) then
        return nil,nil
    end
    return exact,key
end

local function receipt_for(mod,state,boundary_ms,candidate)
    local key=offer_receipt_key(candidate,boundary_ms)
    if not key then return nil end
    local entry=ensure_rotation_history(mod,state)
    return locate_receipt(entry.offer_receipts or {},key,candidate,boundary_ms)
end
local function record_offer_status(mod,state,boundary_ms,candidate,status,reason,intent,gear_ids,native_transaction_id,native_error34)
    local admitted,account=write_admitted42(mod)
    if not admitted or account~=account_key() then return false,admitted and 'ACCOUNT_CONTEXT_MISMATCH' or account end
    local key=offer_receipt_key(candidate,boundary_ms)
    if not key or not RECEIPT_STATES[status] then return false,"receipt_identity_unknown" end
    state.rotation_history=nil
    local entry=ensure_rotation_history(mod,state)
    local old_receipts=entry.offer_receipts or {}
    local previous,previous_key=locate_receipt(old_receipts,key,candidate,boundary_ms)
    if status=='PURCHASE_REJECTED_NATIVE' then
        -- Only a matching current POST intent may be terminally rejected. An
        -- ACK, gear IDs, another account/offer, or legacy unknown remains fenced.
        if not previous or previous.status~='PURCHASE_PENDING'
            or previous.reason~='POST_WILL_DISPATCH' or previous.native_transaction_id~=nil
            or #(previous.gear_ids or {})~=0 or type(previous.offer_fingerprint)~="string"
            or previous.offer_fingerprint~=offer_fingerprint(candidate)
            or not CurioLedger.native_offer_rejected34(native_error34,candidate) then
            return false,'native_rejection_evidence_missing_or_ambiguous'
        end
    end
    if previous and previous.status=='PURCHASE_REJECTED_NATIVE' then
        return false,'terminal_native_rejection_immutable'
    end
    if previous and (previous.status=="PURCHASE_SETTLED" or receipt_protected(previous)) then
        if status=="PURCHASE_PENDING" then return false,"already_purchased_or_unconfirmed" end
        if status=="REJECTED" or status=="DEFERRED" or status=="TRANSIENT_FAILURE" then
            return false,"native_post_receipt_must_be_reconciled"
        end
    end
    if previous and previous.status=="PURCHASE_SETTLED" and status~="PURCHASE_SETTLED" then
        return false,"settled_receipt_is_immutable"
    end
    -- A change of the scan's Ordo boundary MUST NOT create a second record
    -- when the same native transaction is awaiting reconciliation.
    if previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED") then
        key=previous_key
    end
    local safe_ids={}
    if type(gear_ids)=="table" and #gear_ids<=12 then
        for _,id in ipairs(gear_ids) do
            local safe=receipt_string(id,100)
            if not safe then return false,"invalid_gear_receipt_id" end
            safe_ids[#safe_ids+1]=safe
        end
    elseif gear_ids~=nil then
        return false,"invalid_gear_receipt_ids"
    elseif previous and type(previous.gear_ids)=="table" then
        safe_ids=previous.gear_ids
    end
    local observed=exact_millis(server_time()) or 0
    local from,until_ms=offer_validity(candidate)
    local prospective=previous and previous.prospective37==true or (candidate.kind=='godroll' and (candidate.acquisition_reason=='missing_mk' or candidate.acquisition_reason=='smart_replacement') and type(candidate.replacement_target_template)=='string' and candidate.replacement_target_template~=candidate.weapon_template)
    local save_account
    if prospective then
        local save=Managers and Managers.save
        if save and type(save.save_data_account_id)=='function' then
            local ok,id=pcall(save.save_data_account_id,save);if ok and id~=nil then save_account=tostring(id) end
        end
        if state.account_key==nil or state.account_key=='default' or not save_account or type(candidate.replacement_target_template)~='string' then
            return false,'prospective_target_or_save_owner_unknown'
        end
        if previous and previous.prospective37 and (previous.target_template37~=candidate.replacement_target_template
            or previous.source_template37~=candidate.weapon_template or previous.save_account37~=save_account) then
            return false,'prospective_receipt_identity_changed'
        end
    end
    local description=type(candidate.offer)=='table' and candidate.offer.description
    local save=Managers and Managers.save
    local current_save68
    if save and type(save.save_data_account_id)=='function' then
        local ok,id=pcall(save.save_data_account_id,save);if ok and id~=nil then current_save68=tostring(id) end
    end
    local preserve68=previous and (receipt_protected(previous) or previous.status=='PURCHASE_SETTLED')
    local linked78=preserve68 and previous.progression_link72 or not preserve68 and status=='PURCHASE_PENDING' and candidate.progression_link72
    local missing78=type(linked78)=='table' and linked78.missing78==true
    local reason38=preserve68 and previous.acquisition_reason38 or not preserve68 and candidate.acquisition_reason
    if missing78 and reason38~='missing_mk' then return false,'linked_missing_acquisition_reason_changed78' end
    local next_receipt={status=status,
        purchase_kind68=preserve68 and previous.purchase_kind68 or not preserve68 and status=="PURCHASE_PENDING" and receipt_string(candidate.kind,40) or nil,
        source_master68=preserve68 and previous.source_master68 or not preserve68 and status=="PURCHASE_PENDING" and receipt_string(type(description)=='table' and description.id,240) or nil,
        source_template68=preserve68 and previous.source_template68 or not preserve68 and status=="PURCHASE_PENDING" and receipt_string(candidate.weapon_template,120) or nil,
        target_template68=preserve68 and previous.target_template68 or not preserve68 and status=="PURCHASE_PENDING" and receipt_string(candidate.replacement_target_template or candidate.weapon_template,120) or nil,
        save_account68=preserve68 and previous.save_account68 or not preserve68 and status=="PURCHASE_PENDING" and receipt_string(current_save68,120) or nil,
        policy_version=previous and previous.policy_version or OFFER_POLICY_VERSION,
        reason=receipt_string(reason,120) or "NONE",
        intent=previous and previous.intent or receipt_string(intent,120)
            or ("INTENT146_"..(offer_fingerprint(candidate) or "UNVERIFIED").."_"..tostring(observed)),
        updated_at_ms=observed,
        offer_id=receipt_string(candidate.offer_id,120),
        character_id=receipt_string(candidate.character_id,120),
        store=store_kind(candidate),
        store_catalogue=previous and previous.store_catalogue or store_catalogue(candidate),
        rotation=previous and previous.rotation or exact_millis(boundary_ms),
        gear_ids=safe_ids,
        native_valid_from_ms=previous and previous.native_valid_from_ms or from,
        native_valid_to_ms=previous and previous.native_valid_to_ms or until_ms,
        offer_fingerprint=previous and previous.offer_fingerprint or offer_fingerprint(candidate),
        native_transaction_id=receipt_string(native_transaction_id,120)
            or previous and previous.native_transaction_id or nil,
        prospective37=prospective or nil,
        source_template37=prospective and receipt_string(candidate.weapon_template,120) or nil,
        target_template37=prospective and receipt_string(candidate.replacement_target_template,120) or nil,
        family37=prospective and receipt_string(candidate.weapon_family,120) or nil,
        save_account37=prospective and save_account or nil,
        acquisition_reason38=missing78 and reason38 or prospective and (previous and previous.acquisition_reason38 or candidate.acquisition_reason) or nil,
        source_strict38=prospective and (previous and previous.source_strict38 or candidate.source_strict37==true) or nil,
        old_keeper38=prospective and (previous and previous.old_keeper38 or receipt_string(candidate.replacement_target_gear_id,120)) or nil,
        progression_old61=previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED") and previous.progression_old61 or not (previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED")) and status=="PURCHASE_PENDING" and receipt_string(candidate.progression_old61,120) or nil,
        progression_pattern61=previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED") and previous.progression_pattern61 or not (previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED")) and status=="PURCHASE_PENDING" and receipt_string(candidate.progression_pattern61,240) or nil,
        progression_template61=previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED") and previous.progression_template61 or not (previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED")) and status=="PURCHASE_PENDING" and receipt_string(candidate.progression_template61,120) or nil,
        progression_wave61=previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED") and previous.progression_wave61 or not (previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED")) and status=="PURCHASE_PENDING" and receipt_string(candidate.progression_wave61,40) or nil,
        progression_save61=previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED") and previous.progression_save61 or not (previous and (receipt_protected(previous) or previous.status=="PURCHASE_SETTLED")) and status=="PURCHASE_PENDING" and receipt_string(candidate.progression_save61,120) or nil,
        progression_link72=preserve68 and previous.progression_link72 or not preserve68 and status=='PURCHASE_PENDING' and candidate.progression_link72 or nil,
        progression_quote72=preserve68 and previous.progression_quote72 or not preserve68 and status=='PURCHASE_PENDING' and candidate.progression_selected69==true and candidate.progression_quote72 or nil,
        progression_preparation61=preserve68 and previous.progression_preparation61 or not preserve68 and status=='PURCHASE_PENDING' and candidate.progression_selected69==true and candidate.progression_preparation61 or nil,
        progression_wallet_scope72=preserve68 and previous.progression_wallet_scope72 or not preserve68 and status=='PURCHASE_PENDING' and candidate.progression_selected69==true and candidate.progression_wallet_scope72 or nil,
        progression_settled61=previous and previous.progression_settled61 or nil}
    -- Build a copy first. A failed durable write must not mutate a previously
    -- persisted table through shared references.
    local new_receipts={}
    for old_key,r in pairs(old_receipts) do new_receipts[old_key]=r end
    new_receipts[key]=next_receipt
    entry.offer_receipts=bounded_receipts(new_receipts,observed,mod)
    local prior_last_used=entry.last_used_at_ms
    entry.last_used_at_ms=observed
    if not persist_checked42(mod,state.rotation_history) then
        entry.offer_receipts=old_receipts
        entry.last_used_at_ms=prior_last_used
        return false,"receipt_persist_failed"
    end
    if next_receipt.progression_link72 then
        local safety=safety_module42(mod)
        if not safety or not safety.flush_setting72(mod,ROTATION_HISTORY_SETTING_ID,state.rotation_history) then
            -- Preserve the intent/ACK in memory and leave the route fenced.
            return false,'linked_purchase_durability_unverified72'
        end
    end
    return true,status
end

function CurioLedger.settle_progression61(mod,owner,old_id,new_id)
    local safety=safety_module42(mod)
    if not safety then return false end
    local entry,known,_,save_account,account,history=safety.journal_status42(mod)
    if known~=true then return false end
    local migrations=mod:get('_betterinventory_migration32')
    local p=type(migrations)=='table' and migrations[old_id]
    local proof=type(p)=='table' and p.extraction61
    local route=type(p)=='table' and p.progression61
    local function finite(v)return type(v)=='number' and v==v and v>=0 and v<math.huge end
    if type(route)~='table' or type(proof)~='table' or p.owner~=owner or p.old~=old_id or p.new~=new_id
        or p.save_account38~=save_account or proof.gear~=old_id or proof.owner~=owner or proof.pattern~=route.pattern
        or not finite(proof.before) or not finite(proof.after) or not finite(proof.amount) or proof.amount<=0
        or proof.after<proof.before+proof.amount or not finite(proof.claimed_level)
        or proof.claimed_level~=math.floor(proof.claimed_level) or not finite(proof.power_cap63) then return false end
    local disk_ok,disk=pcall(Application.user_setting,'mods_settings',mod:get_name(),'_betterinventory_migration32')
    if not disk_ok or type(disk)~='table' or type(disk[old_id])~='table' or not table.equals(disk[old_id],p) then return false end
    local matched
    for key,r in pairs(entry.offer_receipts or {}) do
        if r.progression_old61==old_id and r.character_id==owner and r.progression_save61==save_account
            and r.status=='PURCHASE_SETTLED' and #r.gear_ids==1
            and r.intent==route.intent and r.progression_pattern61==route.pattern and r.progression_template61==route.template
            and r.progression_wave61==route.wave and type(r.native_transaction_id)=='string' and r.native_transaction_id~=''
            and (not route.transaction79 or route.transaction79==r.native_transaction_id)
            and (not proof.keeper79 or proof.keeper79==new_id) and (not proof.intent79 or proof.intent79==r.intent)
            and (not proof.transaction79 or proof.transaction79==r.native_transaction_id)
            and (r.progression_link72~=nil)==(route.linked72~=nil)
            and (not r.progression_link72 or route.acquired72==r.gear_ids[1] and table.equals(route.linked72,r.progression_link72))
            and (r.progression_link72 and r.progression_link72.keeper or r.gear_ids[1])==new_id then
            if matched then return false end
            matched=key
        end
    end
    if not matched then return false end
    local function copy(t)local v={};for k,x in pairs(t) do v[k]=x end;return v end
    local root=copy(history);root.accounts=copy(history.accounts);local next_entry=copy(entry)
    root.accounts[account]=next_entry;next_entry.offer_receipts=copy(entry.offer_receipts)
    local r=copy(next_entry.offer_receipts[matched]);r.progression_settled61=true;next_entry.offer_receipts[matched]=r
    if not persist_checked42(mod,root) then return false end
    if not safety.flush_setting72(mod,ROTATION_HISTORY_SETTING_ID,root) then
        persist_checked42(mod,history)
        return false
    end
    return true,root
end
-- OFFLINE68: recover receipts independently of current catalogue rotation.
-- The persisted native ACK UUID is attribution; an offer match is not.
local function ack_bound68(r,save_account)
    if not receipt_protected(r) then return false end
    if r.status~='PURCHASE_ACK_UNCONFIRMED' and not (r.status=='PURCHASE_UNCONFIRMED' and type(r.native_transaction_id)=='string') then return false end
    return type(r.intent)=='string' and type(r.offer_id)=='string' and type(r.character_id)=='string'
        and type(r.offer_fingerprint)=='string' and type(r.gear_ids)=='table' and #r.gear_ids>0
        and (not r.save_account68 or r.save_account68==save_account)
        and (not r.save_account37 or r.save_account37==save_account)
        and (not r.progression_save61 or r.progression_save61==save_account)
end
-- An ACK may qualify a narrowly disjoint read/reward/rarity route only if
-- its UUID attribution is unique across every receipt, including settled rows.
local function unique_ack69(entry,key,r,save_account)
    if not ack_bound68(r,save_account) then return false end
    local seen={}
    for _,id in ipairs(r.gear_ids) do
        if type(id)~='string' or id=='' or seen[id] then return false end
        seen[id]=true
    end
    for other_key,other in pairs(entry.offer_receipts or {}) do
        if other_key~=key then
            for _,id in ipairs(other.gear_ids or {}) do
                if seen[id] then return false end
            end
        end
    end
    return true
end
function CurioLedger.pending68(mod)
    local safety=safety_module42(mod)
    if not safety then return nil end
    local entry,known,why,save_account,account=safety.journal_status42(mod)
    if known~=true then return nil,why end
    local rows,unknown={},0
    for key,r in pairs(entry.offer_receipts or {}) do
        if receipt_protected(r) then
            local bound=unique_ack69(entry,key,r,save_account)
            if not bound then unknown=unknown+1 end
            rows[#rows+1]={key=key,row=r,bound=bound}
        end
    end
    table.sort(rows,function(a,b)
        if a.bound~=b.bound then return a.bound end
        if a.row.updated_at_ms~=b.row.updated_at_ms then return (a.row.updated_at_ms or 0)<(b.row.updated_at_ms or 0) end
        return a.key<b.key
    end)
    return {rows=rows,unbound=unknown,save=save_account,account=account}
end
function CurioLedger.recover_acknowledged68(mod,state,selected,current)
    local safety=safety_module42(mod)
    local entry,known,_,save_account,account,history=safety.journal_status42(mod)
    local r=known and selected and entry.offer_receipts[selected.key]
    local backend=Managers and Managers.backend
    local api=backend and backend.interfaces and backend.interfaces.gear
    if not r or not unique_ack69(entry,selected.key,r,save_account) or not current() or not api or type(api.fetch_by_id)~='function' then
        return Promise.resolved({reason='ACK_IDENTITY_UNVERIFIED68'})
    end
    local witness=fingerprint_text(r)
    -- Refuse duplicate attribution even if both saved records name a real item.
    for key,other in pairs(entry.offer_receipts) do
        if key~=selected.key then
            for _,id in ipairs(other.gear_ids or {}) do
                for _,expected in ipairs(r.gear_ids) do
                    if id==expected then return Promise.resolved({reason='ACK_GEAR_ATTRIBUTION_COLLISION68'}) end
                end
            end
        end
    end
    local chain=Promise.resolved(true)
    for _,id in ipairs(r.gear_ids) do
        local gear_id=id
        chain=chain:next(function(valid)
            if not valid or not current() or Managers.backend~=backend then return false end
            return api:fetch_by_id(account,gear_id):next(function(raw)
                if not current() or type(raw)~='table' or raw.uuid~=gear_id
                    or tostring(raw.characterId or raw.character_id or '')~=r.character_id then return false end
                local ok,item=pcall(MasterItems.get_item_instance,raw,gear_id)
                if not ok or type(item)~='table' then return false end
                local source=r.source_template68 or r.source_template37
                local target=r.target_template68 or r.target_template37
                local mark=item.weapon_template or item.weapon_progression_template
                if source and mark~=source and (not target or mark~=target) then return false end
                local master=type(raw.masterDataInstance)=='table' and raw.masterDataInstance.id
                if r.source_master68 and master~=r.source_master68 then return false end
                if r.purchase_kind68=='curio' and item.item_type~='GADGET' then return false end
                if r.purchase_kind68=='godroll' and item.item_type~='WEAPON_MELEE' and item.item_type~='WEAPON_RANGED' then return false end
                return true
            end,function() return false end)
        end)
    end
    return chain:next(function(valid)
        if not valid or not current() or Managers.backend~=backend then return {reason='ACK_EXACT_GEAR_READBACK_PENDING68'} end
        local live,ok,_,live_save,live_account,root=safety.journal_status42(mod)
        local actual=ok and live.offer_receipts[selected.key]
        if not actual or live_save~=save_account or live_account~=account or fingerprint_text(actual)~=witness
            or not unique_ack69(live,selected.key,actual,live_save) then
            return {reason='ACK_RECEIPT_CONTEXT_CHANGED68'}
        end
        local function copy(t)local v={};for k,x in pairs(t) do v[k]=x end;return v end
        local next_root=copy(root);next_root.accounts=copy(root.accounts)
        local next_entry=copy(live);next_root.accounts[account]=next_entry
        next_entry.offer_receipts=copy(live.offer_receipts)
        local settled=copy(actual);settled.status='PURCHASE_SETTLED';settled.reason='ACK_EXACT_OWNER_GEAR_READBACK68'
        next_entry.offer_receipts[selected.key]=settled
        if not persist_checked42(mod,next_root) then return {reason='ACK_RECEIPT_PERSIST_FAILED68'} end
        local dmf=get_mod('DMF')
        local flushed=dmf and type(dmf.save_unsaved_settings_to_file)=='function' and pcall(dmf.save_unsaved_settings_to_file)
        local read_ok,disk=pcall(Application.user_setting,'mods_settings',mod:get_name(),ROTATION_HISTORY_SETTING_ID)
        if not flushed or not read_ok or type(disk)~='table' or not table.equals(disk,next_root) then
            -- Never make a failed persistence attempt authorize destructive work.
            persist_checked42(mod,root);state.rotation_history=nil
            if dmf and type(dmf.save_unsaved_settings_to_file)=='function' then pcall(dmf.save_unsaved_settings_to_file) end
            return {reason='ACK_RECEIPT_DURABILITY_UNVERIFIED68'}
        end
        state.rotation_history=nil
        mod._bi_economic_revision53=(mod._bi_economic_revision53 or 0)+1
        return {reason='ACK_EXACT_OWNER_GEAR_READBACK68',confirmed=true,owner=r.character_id,gear_count=#r.gear_ids}
    end,function() return {reason='ACK_NATIVE_READ_FAILED68'} end)
end
CurioLedger.offer_receipt_key = offer_receipt_key
function CurioLedger.linked_planning_identity(candidate, evidence)
    -- Continuation needs exact equality. Do not retain native responses or
    -- substitute the collision-prone receipt diagnostic digest.
    local ok, text = pcall(fingerprint_text, {offer=fingerprint_payload(candidate), evidence=evidence}, 65536)
    return ok and text or nil
end
CurioLedger.offer_fingerprint = offer_fingerprint
CurioLedger.offer_transaction_fingerprint = offer_transaction_fingerprint
CurioLedger.receipt_for = receipt_for
CurioLedger.record_offer_status = record_offer_status
CurioLedger.offer_pending = function(receipt)
    return type(receipt)=="table" and PENDING_RECEIPT[receipt.status]==true
end
CurioLedger.receipts_count = function(mod,state,boundary_ms)
    local entry=ensure_rotation_history(mod,state)
    local counter=0
    for _,receipt in pairs(entry.offer_receipts or {}) do
        if receipt.rotation==math.floor(tonumber(boundary_ms) or -1) then counter=counter+1 end
    end
    return counter
end

CurioLedger.sane_rotation_boundary = sane_rotation_boundary
CurioLedger.fallback_rotation_boundary = fallback_rotation_boundary
CurioLedger.sanitize_pending_report_item = sanitize_pending_report_item
CurioLedger.sanitize_pending_report = sanitize_pending_report
CurioLedger.sanitize_pending_reports = sanitize_pending_reports
CurioLedger.sanitize_rotation_history = sanitize_rotation_history
CurioLedger.ensure_rotation_history = ensure_rotation_history
CurioLedger.persist_rotation_boundary = persist_rotation_boundary
CurioLedger.commit_rotation_boundary = commit_rotation_boundary
CurioLedger.rotation_gate_status = rotation_gate_status

CurioLedger._test = {
	fallback_rotation_boundary = fallback_rotation_boundary,
	sanitize_pending_reports = sanitize_pending_reports,
	sanitize_rotation_history = sanitize_rotation_history,
	sane_rotation_boundary = sane_rotation_boundary,
}

return CurioLedger
