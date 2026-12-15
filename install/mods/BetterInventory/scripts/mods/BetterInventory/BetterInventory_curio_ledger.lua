-- Curio rotation ledger. Sanitizes persisted history and bounded pending reports,
-- owns migration/eviction rules, and receives live acquisition state explicitly.
local CurioLedger = {}
CurioLedger.native85 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_contracts")
local Promise=require("scripts/foundation/utilities/promise")
local MasterItems=require("scripts/backend/master_items")
local ItemSlotSettings112=require("scripts/settings/item/item_slot_settings")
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
    PURCHASE_SETTLED=true, PURCHASE_UNCONFIRMED=true, PURCHASE_REJECTED_NATIVE=true, PURCHASE_NOT_DISPATCHED=true,
    REJECTED=true, DEFERRED=true, TRANSIENT_FAILURE=true,
}
local PENDING_RECEIPT = {
    PURCHASE_PENDING=true, PURCHASE_ACK_UNCONFIRMED=true,
    PURCHASE_UNCONFIRMED=true,
}
local session_mod84,session_table84
local function session_receipts84(mod)
    if not mod or type(mod.persistent_table)~='function' then return nil end
    if session_mod84==mod and session_table84 then return session_table84 end
    local ok,t=pcall(mod.persistent_table,mod,'receipt_dispatch84',{})
    if ok and type(t)=='table' then session_mod84,session_table84=mod,t;return t end
end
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
            out[key]={status=raw.status,dispatch105=raw.dispatch105,attempt105=raw.attempt105,wallet112=raw.wallet112,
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
                progression_settled61=raw.progression_settled61==true or nil,progression_terminal94=raw.progression_terminal94}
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
    if CurioLedger.storage_blocked105 and CurioLedger.storage_blocked105(mod) then return false,'PURCHASE_LOCAL_STORAGE_HELD105' end
    local s=safety_module42(mod)
    if not s then return false,'JOURNAL_VALIDATOR_UNAVAILABLE' end
    local entry,known,reason,saved,account,history=s.journal_status42(mod)
    if known~=true then return false,reason end
    local migrations=mod:get('_betterinventory_migration32')
    if not s.reconcile_terminal_attempts94(mod,entry,account,saved,history,migrations)
        or not s.reconcile_migration_removals94(mod,migrations) then return false,'TERMINAL_TRANSITION_UNKNOWN94' end
    return true,account
end
-- Verify the whole in-memory DMF journal after each write, not merely set's
-- return value. This is not a claim of durable SaveManager disk flush.
local function persist_checked42(mod,history)
    local safety=safety_module42(mod)
    if not safety then return false,'ROTATION_VALIDATOR_UNAVAILABLE105' end
    return safety.rotation_write105(mod,history)
end
CurioLedger.write_admitted42=write_admitted42
-- Use the same bounded exact transition map for terminal purchase receipts.
-- No additional writer or whole-root rollback. A failed verification keeps
-- the original native dispatch fence until the exact row is observed.
function CurioLedger.prepare_receipt_transition94(mod,account,key,target)
    local s=safety_module42(mod)
    if not s then return nil end
    local entry,known,_,saved,actual,history=s.journal_status42(mod)
    if known~=true or actual~=account or type(entry.offer_receipts[key])~='table'
        or not s.setting_persisted89(mod,ROTATION_HISTORY_SETTING_ID,history) then return nil end
    local prior=entry.offer_receipts[key]
    if prior.intent~=target.intent or prior.character_id~=target.character_id or prior.offer_id~=target.offer_id
        or prior.offer_fingerprint~=target.offer_fingerprint then return nil end
    local attempts=s.terminal_attempts94(mod)
    local k='receipt:'..account..':'..key
    local count=0;for _ in pairs(attempts) do count=count+1 end
    if count>=64 or attempts[k] then return nil end
    attempts[k]={kind='RECEIPT',account=account,saved=saved,env=rawget(_G,'BACKEND_ENV') or false,
        key=key,prior=table.clone(prior),target=table.clone(target),entered=true}
    return k
end
function CurioLedger.finish_receipt_transition94(mod,key)
    local s=safety_module42(mod)
    if not s or not key then return false end
    local attempt=s.terminal_attempts94(mod)[key]
    local entry,known,_,saved,account,history=s.journal_status42(mod)
    return attempt~=nil and known==true and attempt.account==account and attempt.saved==saved
        and table.equals(entry.offer_receipts[attempt.key],attempt.target)
        and s.reconcile_terminal_attempts94(mod,entry,account,saved,history,mod:get('_betterinventory_migration32'))
        and s.terminal_attempts94(mod)[key]==nil
end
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
        local progression_pending=receipt.progression_old61 and (not safety or safety.progression_receipt_pending61(receipt,migrations,mod))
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

function CurioLedger.scope_current85(state)
    local saved,account,backend,save,auth=CurioLedger.native85.account_scope85()
    local scope=state.scope85
    return account~=nil and scope~=nil and state.account_key==account and scope.saved==saved
        and scope.backend==backend and scope.save==save and scope.auth==auth
        and scope.env==rawget(_G,'BACKEND_ENV')
end
local function ensure_rotation_history(mod, state)
    local saved,account_key,backend,save,auth=CurioLedger.native85.account_scope85()
    local scope=state.scope85
    if not account_key then
        if scope then
            -- Retire optional observations, not dispatched-write ownership.
            state.token=state.token+1;state.scope85=nil;state.rotation_history=nil
            state.operation_snapshot=nil;state.purchase_retry68=nil;state.started=false
            if CurioLedger.invalidate_observation85 then CurioLedger.invalidate_observation85() end
            if dependencies.on_scope_lost85 then dependencies.on_scope_lost85() end
        end
        return nil
    end
    local env=rawget(_G,'BACKEND_ENV')
    local same=scope and state.account_key==account_key and scope.saved==saved and scope.backend==backend
        and scope.save==save and scope.auth==auth and scope.env==env
    if not same then
        if scope then
            state.token=state.token+1;state.operation_snapshot=nil;state.purchase_retry68=nil;state.started=false
            if CurioLedger.invalidate_observation85 then CurioLedger.invalidate_observation85() end
            if dependencies.on_scope_lost85 then dependencies.on_scope_lost85() end
        end
        state.rotation_history=nil
        state.scope85={saved=saved,backend=backend,save=save,auth=auth,env=env}
        -- A same-account reconnect needs a fresh qualified pass, not an old
        -- "completed" latch. Existing purchase/rarity leases still settle.
        if state.active_context then
            state.entry_consumed=false;state.completed=false;state.scheduled=enabled(mod)
            state.scheduled_reason='entry';state.elapsed=0;state.scan_attempts=0
        end
    end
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
	local safety=safety_module42(mod)
    if not safety then return nil end
    local read,raw=safety.rotation_read105(mod)
    if not read then return nil end
    -- Mutating consumers start from the fresh exact root, not a sanitizer
    -- that drops foreign fields or changes false to absent.
    state.rotation_history = type(raw)=='table' and type(raw.accounts)=='table' and raw
        or sanitize_rotation_history(raw,server_time())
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
    if not entry then return false,'ACCOUNT_UNKNOWN' end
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

    -- Only current-account terminal/diagnostic rows enter existing bounded housekeeping.
    entry.offer_receipts=bounded_receipts(entry.offer_receipts,now,mod)
    -- Foreign account records are preserved exactly. The versioned storage
    -- bound fails closed rather than evicting an unrelated account.
    local success=persist_checked42(mod,state.rotation_history)
    local safety=safety_module42(mod)
    if success then success=safety and safety.rotation_flush105(mod,state.rotation_history) end
    if not success then
        entry.rotation_status="ROTATION_UNVERIFIED"
        state.rotation_history=nil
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
    if not entry then return false,'ACCOUNT_UNKNOWN' end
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
    if not entry then return nil end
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
    if not entry then return nil end
    return locate_receipt(entry.offer_receipts or {},key,candidate,boundary_ms)
end
-- OFF105: prepared is local-only; ENTERED is the conservative native
-- boundary. No native method can be called until ENTERED survives the
-- supported settings readback. Old unphased pending receipts are ambiguous.
function CurioLedger.local_state105(mod)
    local session=session_receipts84(mod)
    if not session then return nil end
    session._local105=session._local105 or {}
    return session._local105,session
end
function CurioLedger.current_witness105(w)
    if type(w)~='table' then return false end
    local saved,account,backend,save,auth=CurioLedger.native85.account_scope85()
    return saved~=nil and saved==w.save and account==w.account and backend==w.backend
        and save==w.save_manager and auth==w.auth85 and rawget(_G,'BACKEND_ENV')==w.env85
end
function CurioLedger.storage_blocked105(mod)
    local _,account=CurioLedger.native85.account_scope85()
    local work=CurioLedger.local_state105(mod)
    return work~=nil and account~=nil and work[account]~=nil
end
function CurioLedger.history_for_write105(mod)
    local safety=safety_module42(mod)
    if not safety then return nil end
    local _,known,_,_,_,history=safety.journal_status42(mod)
    if known~=true then return nil end
    return history
end
function CurioLedger.new_scope105(mod,account)
    local saved,current,backend,save,auth=CurioLedger.native85.account_scope85()
    if not saved or current~=account then return nil end
    local work,session=CurioLedger.local_state105(mod)
    if not work or work[account] then return nil end
    local n=0;for _ in pairs(work) do n=n+1 end
    if n>=8 then return nil end
    return {account=account,save=saved,backend=backend,save_manager=save,auth85=auth,
        env85=rawget(_G,'BACKEND_ENV'),due=0},work,session
end
function CurioLedger.same_other105(safety,a,b,account,key)
    if type(a)~='table' or type(b)~='table' or type(a.accounts)~='table' or type(b.accounts)~='table'
        or type(a.accounts[account])~='table' or type(b.accounts[account])~='table' then return false end
    local left,right=table.clone(a),table.clone(b)
    if type(left.accounts[account].offer_receipts)~='table' or type(right.accounts[account].offer_receipts)~='table' then return false end
    left.accounts[account].offer_receipts[key]=nil;right.accounts[account].offer_receipts[key]=nil
    return safety.same105(left,right)
end
-- A new purchase must have an exact verified full-root preimage. This
-- includes all foreign accounts, old receipts and nonspending metadata.
-- Never repair an unexplained difference by overwriting a stale root.
function CurioLedger.preimage105(safety,root,disk,account)
    return type(root)=='table' and type(disk)=='table' and type(root.accounts)=='table'
        and type(root.accounts[account])=='table' and safety.same105(root,disk)
end
function CurioLedger.verify_storage105(mod,root,w)
    local safety=safety_module42(mod)
    if not safety or not CurioLedger.current_witness105(w) then return false,'PURCHASE_LOCAL_SCOPE_CHANGED105' end
    local got,disk=safety.rotation_read105(mod,true)
    if not got or not CurioLedger.preimage105(safety,root,disk,w.account) then return false,'PURCHASE_PERSISTED_PREIMAGE_UNKNOWN105' end
    -- Even an exactly equal legacy root is migrated and verified before the
    -- first prepared intent. No ambiguous row is created by a storage probe.
    return safety.rotation_flush105(mod,root)
end
function CurioLedger.begin_local105(mod,state,candidate,key,root,receipt)
    local safety=safety_module42(mod)
    local w,work,session=CurioLedger.new_scope105(mod,state.account_key)
    if not safety or not w or w.save~=receipt.save_account68 then return false,'PURCHASE_LOCAL_STORAGE_HELD105' end
    if type(receipt.updated_at_ms)~='number' or receipt.updated_at_ms<=0 then return false,'PURCHASE_CLOCK_UNKNOWN105' end
    local entry=root.accounts[w.account]
    local prior=entry.offer_receipts[key]
    if prior and (prior.status=='PURCHASE_SETTLED' or prior.status=='PURCHASE_REJECTED_NATIVE') then
        return false,'PURCHASE_EXACT_KEY_TERMINAL_CONFLICT105'
    end
    if receipt_protected(prior) then return false,'EXACT_KEY_PROTECTED109' end
    local conflict=CurioLedger.resource109(mod,'BUY',candidate,candidate.frontier109,nil,true)
    if conflict then return false,conflict end
    work[w.account]=w
    w.expected=table.clone(root);w.storage_only=true
    local ok,why=CurioLedger.verify_storage105(mod,root,w)
    if not ok then w.due=Application.time_since_launch()+15;return false,why end
    local _,known,_,saved,account,fresh=safety.journal_status42(mod)
    if not known or saved~=w.save or account~=w.account or not safety.same105(root,fresh) then
        w.due=Application.time_since_launch()+15;return false,'PURCHASE_LOCAL_PREIMAGE_CHANGED105'
    end
    session._sequence105=(session._sequence105 or 0)+1
    receipt.attempt105=string.format('%.0f',receipt.updated_at_ms)..'_'..string.format('%.0f',session._sequence105)
    receipt.intent='I105_'..receipt.offer_fingerprint..'_'..receipt.attempt105
    if #receipt.intent>120 then work[w.account]=nil;return false,'PURCHASE_INTENT_IDENTITY_TOO_LONG105' end
    receipt.dispatch105='PREPARED';receipt.reason='LOCAL_PREPARED105'
    -- Record only the actual fresh native wallet used by the typed direct
    -- port. Quote and sequence are evidence, not a server-side debit limit.
    if candidate.frontier109 and CurioLedger.funded109(candidate,candidate.frontier109) then
        local f=candidate.funds109
        receipt.wallet112={version=1,owner=f.owner,scope=f.scope,currency=candidate.currency,
            quote=candidate.price,sequence=f.sequence,transaction=f.transaction}
    end
    w.storage_only=false;w.expected=nil;w.key=key;w.intent=receipt.intent;w.offer=receipt.offer_id
    w.owner=receipt.character_id;w.fingerprint=receipt.offer_fingerprint;w.rotation=receipt.rotation
    w.prior=entry.offer_receipts[key] and table.clone(entry.offer_receipts[key]) or nil
    w.prepared=table.clone(receipt);w.native_called105=false
    candidate._receipt_witness84=w
    -- Only the affected row changes between the verified preimage, prepared,
    -- entered and positive non-dispatch state. No housekeeping in this write.
    fresh.accounts[account].offer_receipts[key]=table.clone(w.prepared)
    local wrote,write_why=persist_checked42(mod,fresh)
    if wrote then wrote,write_why=safety.rotation_flush105(mod,fresh) end
    state.rotation_history=nil
    if not wrote then
        w.due=Application.time_since_launch()+15
        CurioLedger.abort_purchase105(mod,state,candidate,'PREPARE_DURABILITY_FAILED105')
        -- Even a successful local abort must stop this scan's spending lane.
        -- A storage-only hold gets a bounded fresh probe on the recovery turn.
        if not work[account] then
            local actual=CurioLedger.history_for_write105(mod)
            if actual then
                local hold=CurioLedger.new_scope105(mod,account)
                if hold then hold.storage_only=true;hold.expected=actual;hold.due=Application.time_since_launch()+15;work[account]=hold end
            end
        end
        return false,write_why or 'PURCHASE_PREPARED_DURABILITY_UNKNOWN105'
    end
    w.prepared_verified=true
    return true,'PURCHASE_PREPARED_VERIFIED105'
end
function CurioLedger.enter_purchase105(mod,state,candidate)
    local safety=safety_module42(mod)
    local w=type(candidate)=='table' and candidate._receipt_witness84
    local work,session=CurioLedger.local_state105(mod)
    if not safety or not w or not work or work[w.account]~=w or not w.prepared_verified
        or w.native_called105 or w.entered or not CurioLedger.current_witness105(w)
        or offer_fingerprint(candidate)~=w.fingerprint then return false,'PURCHASE_PREPARED_AUTHORITY_CHANGED105' end
    local entry,known,_,saved,account,root=safety.journal_status42(mod)
    if not known or saved~=w.save or account~=w.account or not safety.same105(entry.offer_receipts[w.key],w.prepared)
        or not safety.rotation_persisted105(mod,root) then return false,'PURCHASE_PREPARED_PREIMAGE_UNKNOWN105' end
    local conflict=CurioLedger.resource109(mod,'BUY',candidate,candidate.frontier109,w.key,true)
    if conflict then return false,conflict end
    local entered=table.clone(w.prepared);entered.dispatch105='ENTERED';entered.reason='POST_WILL_DISPATCH'
    w.entered=entered -- may be stored even if subsequent verification fails
    entry.offer_receipts[w.key]=table.clone(entered)
    local ok,why=persist_checked42(mod,root)
    if ok then ok,why=safety.rotation_flush105(mod,root) end
    state.rotation_history=nil
    if not ok then w.due=Application.time_since_launch()+15;return false,why or 'PURCHASE_ENTERED_DURABILITY_UNKNOWN105' end
    -- Session fencing is established only for the verified entered boundary.
    session[account]=session[account] or {};session[account][w.key]=w.intent
    session._revision84=(session._revision84 or 0)+1
    w.entered_verified=true
    return true
end
function CurioLedger.mark_native105(mod,candidate)
    local w=type(candidate)=='table' and candidate._receipt_witness84
    local work=CurioLedger.local_state105(mod)
    if not w or not work or work[w.account]~=w or not w.entered_verified or w.native_called105
        or not CurioLedger.current_witness105(w) then return false end
    local safety=safety_module42(mod)
    local entry,known,_,saved,account,root=safety.journal_status42(mod)
    if not known or saved~=w.save or account~=w.account or not safety.same105(entry.offer_receipts[w.key],w.entered)
        or not safety.rotation_persisted105(mod,root) or offer_fingerprint(candidate)~=w.fingerprint
        or CurioLedger.resource109(mod,'BUY',candidate,candidate.frontier109,w.key,true) then return false end
    -- Immediately followed by the original native StoreService call; from
    -- this line onwards errors/timeouts are never proof of non-dispatch.
    w.native_called105=true;work[w.account]=nil
    return true
end
function CurioLedger.settle_local105(mod,state,w,reason)
    local safety=safety_module42(mod)
    local work,session=CurioLedger.local_state105(mod)
    if not safety or not work or work[w.account]~=w or w.storage_only or w.native_called105
        or not CurioLedger.current_witness105(w) or not w.prepared then return false end
    local entry,known,_,saved,account,root=safety.journal_status42(mod)
    local got,disk=safety.rotation_read105(mod,true)
    if not known or saved~=w.save or account~=w.account or not got
        or w.restored and (not CurioLedger.row_key107(w.key,w.prepared)
            or w.prepared.dispatch105~='PREPARED' or w.prepared.save_account68~=saved
            or w.prepared.character_id~=w.owner or w.prepared.intent~=w.intent
            or type(w.prepared.updated_at_ms)~='number' or w.prepared.updated_at_ms<=0
            or type(w.prepared.attempt105)~='string' or w.prepared.attempt105:match('^(%d+)_')~=string.format('%.0f',w.prepared.updated_at_ms))
        or not CurioLedger.same_other105(safety,root,disk,account,w.key) then return false end
    -- A second conflicting receipt cannot be silently retired with this row.
    for key,other in pairs(entry.offer_receipts) do
        if key~=w.key and (other.intent==w.intent or other.attempt105==w.prepared.attempt105
            or (receipt_protected(other) or other.status=='PURCHASE_SETTLED')
                and other.offer_id==w.prepared.offer_id and other.character_id==w.prepared.character_id
                and other.store==w.prepared.store and other.rotation==w.prepared.rotation) then return false end
    end
    local current=entry.offer_receipts[w.key]
    local persisted=disk.accounts[account].offer_receipts[w.key]
    local function attributable(row)
        return not w.restored and safety.same105(row,w.prior) or safety.same105(row,w.prepared)
            or w.entered~=nil and safety.same105(row,w.entered) or w.terminal~=nil and safety.same105(row,w.terminal)
    end
    if not attributable(current) or not attributable(persisted) then return false end
    if not w.restored and safety.same105(current,w.prior) and safety.same105(persisted,w.prior)
        and safety.rotation_flush105(mod,root) then
        -- Both roots still contain the exact pre-attempt row. No receipt
        -- from this attempt exists; no synthetic terminal row is needed.
        if session[account] and session[account][w.key]==w.intent then session[account][w.key]=nil end
        session._revision84=(session._revision84 or 0)+1
        work[account]=nil;w.local_settled105=true;state.rotation_history=nil
        CurioLedger.invalidate_observation85()
        return true,w.owner
    end
    -- A positively identified non-dispatch is terminal but NOT a native
    -- rejection, ACK or completed purchase. Keep exact intent/participant data.
    local terminal=w.terminal or table.clone(w.prepared)
    terminal.status='PURCHASE_NOT_DISPATCHED';terminal.dispatch105='NOT_DISPATCHED';terminal.reason=reason
    w.terminal=terminal
    entry.offer_receipts[w.key]=table.clone(terminal)
    local ok=persist_checked42(mod,root)
    if ok then ok=safety.rotation_flush105(mod,root) end
    state.rotation_history=nil
    if not ok or not CurioLedger.current_witness105(w) or not safety.rotation_persisted105(mod,root) then return false end
    if session[account] and session[account][w.key]==w.intent then session[account][w.key]=nil end
    session._revision84=(session._revision84 or 0)+1
    work[account]=nil;w.local_settled105=true
    CurioLedger.invalidate_observation85()
    return true,w.owner
end
function CurioLedger.abort_purchase105(mod,state,candidate,reason)
    local w=type(candidate)=='table' and candidate._receipt_witness84
    if not w or w.native_called105 then return false end
    if w.local_settled105 then return true,w.owner end
    local ok,owner=CurioLedger.settle_local105(mod,state,w,reason or 'LOCAL_NO_NATIVE_ENTRY105')
    if not ok then w.due=Application.time_since_launch()+15 end
    return ok,owner
end
-- A restored PREPARED row is eligible only under the new explicit protocol
-- and a fresh exact durable root. Legacy unphased OFF104 rows and all restored
-- ENTERED rows remain ambiguous. No empty-UUID or age-based inference.
function CurioLedger.recover_local105(mod,state)
    local safety=safety_module42(mod)
    local work,session=CurioLedger.local_state105(mod)
    local saved,account=CurioLedger.native85.account_scope85()
    if not safety or not work or not saved or not account then return false end
    local w=work[account]
    local now=Application.time_since_launch()
    if w then
        if now<(w.due or 0) then return false end
        w.due=now+15
        if not CurioLedger.current_witness105(w) then
            -- After reauthentication, do not transfer an entered/ambiguous
            -- live witness. Only a fresh exact durable prepared/terminal
            -- row (or an unchanged storage-only root) can rebind.
            if w.save~=saved or w.native_called105 then return false end
            local entry,known,_,_,_,root=safety.journal_status42(mod)
            if not known or not safety.rotation_persisted105(mod,root) then return false end
            local row=w.key and entry.offer_receipts[w.key]
            local prepared=not w.storage_only and w.prepared and safety.same105(row,w.prepared)
                and not (session[account] and session[account][w.key])
            local terminal=w.terminal and safety.same105(row,w.terminal)
            if terminal or w.storage_only and safety.same105(root,w.expected) then
                if not safety.rotation_flush105(mod,root) then return false end
                if session[account] and w.key and session[account][w.key]==w.intent then session[account][w.key]=nil end
                work[account]=nil;session._revision84=(session._revision84 or 0)+1
                CurioLedger.invalidate_observation85();state.rotation_history=nil
                return true,w.owner
            end
            if not prepared then return false end
            work[account]=nil
            local rebound=CurioLedger.new_scope105(mod,account)
            if not rebound then work[account]=w;return false end
            rebound.key=w.key;rebound.intent=row.intent;rebound.owner=row.character_id
            rebound.prepared=table.clone(row);rebound.restored=true;rebound.native_called105=false
            rebound.due=now+15;work[account]=rebound;w=rebound
        end
        if w.storage_only then
            local root=CurioLedger.history_for_write105(mod)
            if not root or not safety.same105(root,w.expected) or not CurioLedger.verify_storage105(mod,root,w) then return false end
            work[account]=nil;session._revision84=(session._revision84 or 0)+1
            CurioLedger.invalidate_observation85();state.rotation_history=nil
            return true
        end
        return CurioLedger.settle_local105(mod,state,w,w.terminal and w.terminal.reason or 'LOCAL_NO_NATIVE_ENTRY_RECOVERED105')
    end
    local entry,known,_,_,_,root=safety.journal_status42(mod)
    if not known or not safety.rotation_persisted105(mod,root) then return false end
    for key,row in pairs(entry.offer_receipts) do
        if row.status=='PURCHASE_PENDING' and row.dispatch105=='PREPARED' and row.save_account68==saved
            and CurioLedger.row_key107(key,row) and row.reason=='LOCAL_PREPARED105'
            and not (session[account] and session[account][key]) then
            local restored=CurioLedger.new_scope105(mod,account)
            if not restored then return false end
            restored.key=key;restored.intent=row.intent;restored.owner=row.character_id
            restored.prepared=table.clone(row);restored.restored=true;restored.native_called105=false
            work[account]=restored
            local ok,owner=CurioLedger.settle_local105(mod,state,restored,'DURABLE_PREPARED_NO_NATIVE_ENTRY105')
            if not ok then restored.due=now+15 end
            return ok,owner
        end
    end
    return false
end

local function record_offer_status(mod,state,boundary_ms,candidate,status,reason,intent,gear_ids,native_transaction_id,native_error34)
    -- Nonspending scan decisions are already logged and do not gate future
    -- native admission. Keep existing historical rows; avoid serializing the
    -- complete durable journal for each new diagnostic-only rejection.
    if status=='REJECTED' or status=='DEFERRED' or status=='TRANSIENT_FAILURE' then return true,status end
    if status=='PURCHASE_PENDING' and CurioLedger.storage_blocked105(mod) then return false,'PURCHASE_LOCAL_STORAGE_HELD105' end
    local admitted,account=write_admitted42(mod)
    if not admitted or account~=account_key() then return false,admitted and 'ACCOUNT_CONTEXT_MISMATCH' or account end
    local key=offer_receipt_key(candidate,boundary_ms)
    if not key or not RECEIPT_STATES[status] then return false,"receipt_identity_unknown" end
    state.rotation_history=nil
    local entry=ensure_rotation_history(mod,state)
    if not entry then return false,'ACCOUNT_UNKNOWN' end
    local old_receipts=entry.offer_receipts or {}
    local previous,previous_key=locate_receipt(old_receipts,key,candidate,boundary_ms)
    if status=='PURCHASE_PENDING' and previous and previous.status=='PURCHASE_NOT_DISPATCHED' then previous=nil;previous_key=nil end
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
    if status~='PURCHASE_PENDING' and (status=='PURCHASE_ACK_UNCONFIRMED' or status=='PURCHASE_UNCONFIRMED'
        or status=='PURCHASE_SETTLED' or status=='PURCHASE_REJECTED_NATIVE') then
        local w=candidate._receipt_witness84
        if not w or w.native_called105~=true or not previous or previous_key~=w.key or account~=w.account
            or Managers.backend~=w.backend or Managers.save~=w.save_manager
            or Managers.backend._initialize_promise~=w.auth85 or rawget(_G,'BACKEND_ENV')~=w.env85
            or previous.intent~=w.intent or previous.offer_id~=w.offer or previous.character_id~=w.owner
            or previous.offer_fingerprint~=w.fingerprint or previous.save_account68~=w.save
            or previous.rotation~=w.rotation then return false,'PURCHASE_RECEIPT_WITNESS_CHANGED84' end
        local save=Managers and Managers.save
        if not save or type(save.save_data_account_id)~='function' or tostring(save:save_data_account_id())~=w.save then
            return false,'PURCHASE_SAVE_CONTEXT_CHANGED84'
        end
        -- An error during local readback is not a revocation of a native ACK.
        if status=='PURCHASE_UNCONFIRMED' and previous.status=='PURCHASE_ACK_UNCONFIRMED' then
            status='PURCHASE_ACK_UNCONFIRMED'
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
        local count,seen=0,{}
        for k,id in pairs(gear_ids) do
            if type(k)~='number' or k<1 or k>#gear_ids or k~=math.floor(k)
                or type(id)~='string' or receipt_string(id,100)~=id or seen[id] then return false,"invalid_gear_receipt_id" end
            seen[id]=true;safe_ids[k]=id;count=count+1
        end
        if count~=#gear_ids then return false,"invalid_gear_receipt_ids" end
    elseif gear_ids~=nil then
        return false,"invalid_gear_receipt_ids"
    elseif previous and (receipt_protected(previous) or previous.status=='PURCHASE_SETTLED') and type(previous.gear_ids)=="table" then
        safe_ids=previous.gear_ids
    end
    if previous and receipt_protected(previous) then
        if #(previous.gear_ids or {})>0 then
            if #safe_ids~=#previous.gear_ids then return false,'ACK_GEAR_IDENTITY_CHANGED84' end
            for i,id in ipairs(previous.gear_ids) do if safe_ids[i]~=id then return false,'ACK_GEAR_IDENTITY_CHANGED84' end end
        end
        if previous.native_transaction_id and native_transaction_id~=nil
            and receipt_string(native_transaction_id,120)~=previous.native_transaction_id then return false,'ACK_TRANSACTION_CHANGED84' end
    end
    if status=='PURCHASE_SETTLED' then
        if not previous or previous.status~='PURCHASE_ACK_UNCONFIRMED' or #safe_ids==0 then return false,'ACK_REQUIRED_BEFORE_SETTLEMENT84' end
        for other_key,other in pairs(old_receipts) do
            if other_key~=key then
                for _,id in ipairs(other.gear_ids or {}) do
                    for _,expected in ipairs(safe_ids) do if id==expected then return false,'ACK_GEAR_ATTRIBUTION_COLLISION68' end end
                end
            end
        end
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
    if status=='PURCHASE_PENDING' and (not current_save68 or current_save68=='default') then
        return false,'PURCHASE_SAVE_CONTEXT_UNKNOWN84'
    end
    local preserve68=previous and (receipt_protected(previous) or previous.status=='PURCHASE_SETTLED')
    if status=='PURCHASE_PENDING' and (not offer_fingerprint(candidate) or not receipt_string(candidate.offer_id,120)
        or not receipt_string(candidate.character_id,120)) then return false,'PURCHASE_INTENT_IDENTITY_UNKNOWN84' end
    local linked78=preserve68 and previous.progression_link72 or not preserve68 and status=='PURCHASE_PENDING' and candidate.progression_link72
    local missing78=type(linked78)=='table' and linked78.missing78==true
    local reason38=preserve68 and previous.acquisition_reason38 or not preserve68 and candidate.acquisition_reason
    if missing78 and reason38~='missing_mk' then return false,'linked_missing_acquisition_reason_changed78' end
    local next_receipt={status=status,dispatch105=preserve68 and previous.dispatch105 or nil,attempt105=preserve68 and previous.attempt105 or nil,
        wallet112=preserve68 and previous.wallet112 or nil,
        purchase_kind68=preserve68 and previous.purchase_kind68 or not preserve68 and status=="PURCHASE_PENDING" and receipt_string(candidate.kind,40) or nil,
        source_master68=preserve68 and previous.source_master68 or not preserve68 and status=="PURCHASE_PENDING" and receipt_string(type(description)=='table' and description.id,240) or nil,
        source_template68=preserve68 and previous.source_template68 or not preserve68 and status=="PURCHASE_PENDING" and receipt_string(candidate.weapon_template,120) or nil,
        target_template68=preserve68 and previous.target_template68 or not preserve68 and status=="PURCHASE_PENDING" and receipt_string(candidate.replacement_target_template or candidate.weapon_template,120) or nil,
        save_account68=preserve68 and previous.save_account68 or not preserve68 and status=="PURCHASE_PENDING" and receipt_string(current_save68,120) or nil,
        policy_version=previous and previous.policy_version or OFFER_POLICY_VERSION,
        reason=receipt_string(reason,120) or "NONE",
        intent=preserve68 and previous.intent or receipt_string(intent,120)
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
        offer_fingerprint=preserve68 and previous.offer_fingerprint or offer_fingerprint(candidate),
        native_transaction_id=receipt_string(native_transaction_id,120)
            or preserve68 and previous.native_transaction_id or nil,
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
        progression_settled61=previous and previous.progression_settled61 or nil,progression_terminal94=previous and previous.progression_terminal94}
    if preserve68 and status~='PURCHASE_PENDING' then
        -- The native ACK changes only its own state and evidence. Keep the
        -- original exact identity, route fields and any versioned metadata.
        local updated=table.clone(previous)
        updated.status=status;updated.reason=next_receipt.reason;updated.updated_at_ms=observed
        updated.gear_ids=table.clone(safe_ids);updated.native_transaction_id=next_receipt.native_transaction_id
        next_receipt=updated
    end
    if status=='PURCHASE_PENDING' then
        local root=CurioLedger.history_for_write105(mod)
        if not root or not root.accounts[account] or type(root.accounts[account].offer_receipts)~='table' then
            return false,'PURCHASE_PREIMAGE_UNKNOWN105'
        end
        return CurioLedger.begin_local105(mod,state,candidate,key,root,next_receipt)
    end
    -- Build a copy first. A failed durable write must not mutate a previously
    -- persisted table through shared references.
    local new_receipts={}
    for old_key,r in pairs(old_receipts) do new_receipts[old_key]=r end
    new_receipts[key]=next_receipt
    local terminal94=status=='PURCHASE_SETTLED' or status=='PURCHASE_REJECTED_NATIVE'
    local attempt94
    if terminal94 then
        attempt94=CurioLedger.prepare_receipt_transition94(mod,account,key,next_receipt)
        if not attempt94 then state.rotation_history=nil;return false,'PURCHASE_TERMINAL_PREIMAGE_UNKNOWN94' end
    end
    -- Preserve the exact affected row until terminal readback. Ordinary
    -- bounded housekeeping can run at a later qualified rotation boundary.
    entry.offer_receipts=new_receipts
    entry.last_used_at_ms=observed
    if not persist_checked42(mod,state.rotation_history) then
        state.rotation_history=nil
        return false,"receipt_persist_failed"
    end
    -- ACK and exact terminal receipts still use the original durable
    -- transition protocol. Prepared/entered ownership is handled above.
    if receipt_protected(next_receipt) or status=='PURCHASE_SETTLED' or status=='PURCHASE_REJECTED_NATIVE' then
        local session=session_receipts84(mod)
        local safety=safety_module42(mod)
        local ok,why
        if safety then ok,why=safety.rotation_flush105(mod,state.rotation_history) end
        if not ok then state.rotation_history=nil;return false,why or 'PURCHASE_DURABILITY_UNVERIFIED84' end
        if attempt94 and not CurioLedger.finish_receipt_transition94(mod,attempt94) then
            state.rotation_history=nil;return false,'PURCHASE_TERMINAL_READBACK_UNKNOWN94' end
        if session and session[account] and (status=='PURCHASE_SETTLED' or status=='PURCHASE_REJECTED_NATIVE') then
            session[account][key]=nil;session._revision84=(session._revision84 or 0)+1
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
    if not safety.reconcile_terminal_attempts94(mod,entry,account,save_account,history,migrations)
        or not safety.reconcile_migration_removals94(mod,migrations) then return false end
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
    local read,raw=safety.rotation_read105(mod)
    local read_disk,actual=safety.rotation_read105(mod,true)
    local raw_entry=read and type(raw)=='table' and type(raw.accounts)=='table' and raw.accounts[account]
    local raw_receipt=type(raw_entry)=='table' and type(raw_entry.offer_receipts)=='table' and raw_entry.offer_receipts[matched]
    if not read_disk or type(actual)~='table' or type(raw_receipt)~='table'
        or not table.equals(raw,actual) or not safety.rotation_persisted105(mod,raw) or not table.equals(raw_receipt,entry.offer_receipts[matched]) then return false end
    -- Recovery may have committed the receipt before the migration journal
    -- was cleared. Re-read the complete durable history before skipping a
    -- redundant write; never infer persistence from the in-memory flag.
    local pending=raw_receipt.progression_terminal94
    if pending then
        if pending.state~='REMOVE_PENDING' or pending.account~=account or pending.save_account~=save_account
            or pending.env~=(rawget(_G,'BACKEND_ENV') or false) or not table.equals(pending.plan,p) then return false end
        return true,raw,{account=account,save_account=save_account,key=matched,receipt=table.clone(raw_receipt)}
    end
    -- Keep the exact, already verified migration plan in its own purchase
    -- receipt before removing the migration. The flag alone is not terminal.
    local pending_count=0
    for _,row in pairs(raw_entry.offer_receipts) do
        if row.progression_terminal94 and row.progression_terminal94.state~='COMPLETE' then pending_count=pending_count+1 end
    end
    if pending_count>=64 then return false end
    local function copy(t)local v={};for k,x in pairs(t) do v[k]=x end;return v end
    local root=copy(raw);root.accounts=copy(raw.accounts);local next_entry=copy(raw_entry)
    root.accounts[account]=next_entry;next_entry.offer_receipts=copy(raw_entry.offer_receipts)
    local r=copy(next_entry.offer_receipts[matched]);r.progression_settled61=true
    r.progression_terminal94={state='REMOVE_PENDING',account=account,save_account=save_account,
        env=rawget(_G,'BACKEND_ENV') or false,plan=table.clone(p)}
    next_entry.offer_receipts[matched]=r
    local attempts=safety.terminal_attempts94(mod)
    local count=0;for _ in pairs(attempts) do count=count+1 end
    if count>=64 or attempts[old_id] or not safety.terminal_plan_valid94(r) then return false end
    attempts[old_id]={kind='PREPARE',account=account,saved=save_account,env=rawget(_G,'BACKEND_ENV') or false,
        key=matched,prior=table.clone(raw_receipt),target=table.clone(r),plan=table.clone(p),entered=true}
    if not persist_checked42(mod,root) then return false end
    if not safety.flush_setting72(mod,ROTATION_HISTORY_SETTING_ID,root) then return false end
    local witness={account=account,save_account=save_account,key=matched,receipt=table.clone(r)}
    if not CurioLedger.progression_terminal_readback93(mod,witness,old_id,false) then return false end
    attempts[old_id]=nil
    return true,root,witness
end
function CurioLedger.progression_terminal_readback93(mod,witness,old,cleared)
    local safety=safety_module42(mod)
    if not safety or type(witness)~='table' then return false end
    local entry,known,_,save_account,account=safety.journal_status42(mod)
    if known~=true or account~=witness.account or save_account~=witness.save_account
        or type(witness.receipt)~='table' or witness.receipt.progression_old61~=old or witness.receipt.progression_settled61~=true
        or type(entry.offer_receipts[witness.key])~='table' or not table.equals(entry.offer_receipts[witness.key],witness.receipt) then return false end
    local ok,raw=safety.rotation_read105(mod)
    local read,disk=safety.rotation_read105(mod,true)
    if not ok or not read or type(raw)~='table' or type(disk)~='table' or not table.equals(raw,disk) or not safety.rotation_persisted105(mod,raw) then return false end
    local row=type(disk.accounts)=='table' and disk.accounts[account]
    local receipt=type(row)=='table' and type(row.offer_receipts)=='table' and row.offer_receipts[witness.key]
    if type(receipt)~='table' or not table.equals(receipt,witness.receipt) then return false end
    local got,migrations=pcall(mod.get,mod,'_betterinventory_migration32')
    local saved,actual=pcall(Application.user_setting,'mods_settings',mod:get_name(),'_betterinventory_migration32')
    local terminal=witness.receipt.progression_terminal94
    return got and saved and type(migrations)=='table' and type(actual)=='table' and table.equals(migrations,actual)
        and type(terminal)=='table' and terminal.account==account and terminal.save_account==save_account
        and terminal.env==(rawget(_G,'BACKEND_ENV') or false)
        and (cleared and migrations[old]==nil or not cleared and type(migrations[old])=='table'
            and table.equals(migrations[old],terminal.plan))
end
-- Recovery never reconstructs an absent migration from the item list. Only
-- the exact terminal plan retained before removal can qualify fresh proofs.
function CurioLedger.pending_terminal94(mod,owner)
    local safety=safety_module42(mod)
    if not safety then return nil end
    local entry,known,_,saved,account,history=safety.journal_status42(mod)
    if known~=true then return nil end
    local migrations=mod:get('_betterinventory_migration32')
    if not safety.reconcile_terminal_attempts94(mod,entry,account,saved,history,migrations)
        or not safety.reconcile_migration_removals94(mod,migrations) then return nil end
    local result={}
    for key,r in pairs(entry.offer_receipts or {}) do
        local w=r.progression_terminal94
        if w and w.state=='REMOVE_PENDING' and r.character_id==owner then
            if w.account~=account or w.save_account~=saved or w.env~=(rawget(_G,'BACKEND_ENV') or false)
                or not safety.terminal_plan_valid94(r) or #result>=64 then return nil end
            if type(migrations)~='table' then return nil end
            if migrations[r.progression_old61]==nil then
                local witness={account=account,save_account=saved,key=key,receipt=table.clone(r)}
                if not CurioLedger.progression_terminal_readback93(mod,witness,r.progression_old61,true) then return nil end
                result[#result+1]=witness
            elseif not table.equals(migrations[r.progression_old61],w.plan) then return nil end
        end
    end
    table.sort(result,function(a,b)return a.key<b.key end)
    return result
end
function CurioLedger.finish_progression94(mod,witness,old)
    local safety=safety_module42(mod)
    if not safety or not CurioLedger.progression_terminal_readback93(mod,witness,old,true) then return false end
    local entry,known,_,saved,account,root=safety.journal_status42(mod)
    if known~=true or account~=witness.account or saved~=witness.save_account
        or not table.equals(entry.offer_receipts[witness.key],witness.receipt)
        or not safety.setting_persisted89(mod,ROTATION_HISTORY_SETTING_ID,root) then return false end
    local attempts=safety.terminal_attempts94(mod)
    if attempts[old] then return false end
    local count=0;for _ in pairs(attempts) do count=count+1 end
    if count>=64 then return false end
    local r=entry.offer_receipts[witness.key]
    if r.progression_terminal94.state~='REMOVE_PENDING' then return false end
    local prior=table.clone(r)
    r.progression_terminal94.state='COMPLETE'
    local target=table.clone(r)
    attempts[old]={kind='FINISH',account=account,saved=saved,env=rawget(_G,'BACKEND_ENV') or false,
        key=witness.key,prior=prior,target=target,entered=true}
    -- Fresh root from exact current scope. No stale-root restoration on any
    -- failed readback. The in-session attempt and durable pending receipt
    -- independently hold the participants until the exact outcome is known.
    if not persist_checked42(mod,root) or not safety.flush_setting72(mod,ROTATION_HISTORY_SETTING_ID,root) then return false end
    local final={account=account,save_account=saved,key=witness.key,receipt=target}
    if not CurioLedger.progression_terminal_readback93(mod,final,old,true) then return false end
    attempts[old]=nil
    return true,root
end
-- OFFLINE68: recover receipts independently of current catalogue rotation.
-- The persisted native ACK UUID is attribution; an offer match is not.
local function ack_bound68(r,save_account,allow_restored84)
    if not receipt_protected(r) then return false end
    -- The exact legacy producer writes gear_ids only from an ACK/readback,
    -- and its error path could downgrade ACK to UNCONFIRMED while retaining
    -- those IDs. Transaction ID is not a required field in native Offer's
    -- result contract. Require full scoped source evidence for this subset;
    -- progression still needs its native transaction identity.
    local restored84=allow_restored84==true and r.status=='PURCHASE_UNCONFIRMED' and r.policy_version==OFFER_POLICY_VERSION
        and r.save_account68==save_account and (r.purchase_kind68=='curio' or r.purchase_kind68=='godroll')
        and type(r.source_master68)=='string' and not r.progression_old61 and not r.progression_link72
    if r.status~='PURCHASE_ACK_UNCONFIRMED' and not (r.status=='PURCHASE_UNCONFIRMED' and type(r.native_transaction_id)=='string')
        and not restored84 then return false end
    return type(r.intent)=='string' and type(r.offer_id)=='string' and type(r.character_id)=='string'
        and type(r.offer_fingerprint)=='string' and type(r.gear_ids)=='table' and #r.gear_ids>0
        and (not r.save_account68 or r.save_account68==save_account)
        and (not r.save_account37 or r.save_account37==save_account)
        and (not r.progression_save61 or r.progression_save61==save_account)
end
-- An ACK may qualify a narrowly disjoint read/reward/rarity route only if
-- its UUID attribution is unique across every receipt, including settled rows.
local function unique_ack69(entry,key,r,save_account,allow_restored84)
    if not ack_bound68(r,save_account,allow_restored84) then return false end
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
-- DMFMod:get deep-clones every table. The private journal has no raw
-- mutating consumer; DMFMod:set replaces its root. Validate once per exact
-- root and authenticated scope, keep only counts and small scalar flags.
local observation84,root84=setmetatable({},{__mode='v'}),nil
function CurioLedger.invalidate_observation85()
    observation84[1]=nil;root84=nil
end
local function durable84(mod,root)
    local safety=safety_module42(mod)
    if not safety then return false end
    local ok,decoded=safety.rotation_decode105(root)
    return ok and type(decoded)=='table' and safety.rotation_persisted105(mod,decoded)
end
function CurioLedger.receipt_observation84(mod)
    local safety=safety_module42(mod)
    if not safety or type(safety.journal_scope84)~='function' then observation84[1]=nil;root84=nil;return nil,'VALIDATOR_UNAVAILABLE84' end
    local dmf=get_mod('DMF')
    if not dmf or type(dmf._get_setting_value)~='function' then observation84[1]=nil;root84=nil;return nil,'RAW_JOURNAL_PORT_UNAVAILABLE84' end
    local save,account,backend,save_manager,auth=safety.journal_scope84()
    if not save or not account then
        observation84[1]=nil;root84=nil
        return nil,'ACCOUNT_UNKNOWN'
    end
    local env=rawget(_G,'BACKEND_ENV')
    local ok,raw=pcall(dmf._get_setting_value,mod:get_name(),ROTATION_HISTORY_SETTING_ID)
    if not ok then observation84[1]=nil;root84=nil;return nil,'READ_ERROR' end
    if CurioLedger.storage_blocked105(mod) then observation84[1]=nil;root84=nil;return nil,'PURCHASE_LOCAL_STORAGE_HELD105' end
    if safety.has_terminal_attempt94(mod,account,save) then
        local now=Application.time_since_launch()
        local retry=CurioLedger.terminal_read_retry94
        if retry and retry.account==account and retry.saved==save and retry.raw[1]==raw
            and now>=retry.t and now-retry.t<1 then return nil,'TERMINAL_TRANSITION_UNKNOWN94' end
        local decoded,history=safety.rotation_decode105(raw)
        local entry,known
        if decoded then entry,known=safety.validate_journal84(history,save,account) end
        if not known or not safety.reconcile_terminal_attempts94(mod,entry,account,save,history,mod:get('_betterinventory_migration32')) then
            CurioLedger.terminal_read_retry94={account=account,saved=save,raw=setmetatable({raw},{__mode='v'}),t=now}
            observation84[1]=nil;root84=nil;return nil,'TERMINAL_TRANSITION_UNKNOWN94'
        end
        CurioLedger.terminal_read_retry94=nil
    end
    local session=session_receipts84(mod)
    local session_revision=session and session._revision84 or 0
    local prior=root84
    if prior and observation84[1]==raw and prior.account==account and prior.save==save and prior.backend==backend
        and prior.save_manager==save_manager and prior.auth==auth and prior.env==env and prior.dmf==dmf
        and prior.session_revision==session_revision and (raw~=nil or prior.absent) then
        return prior.known and prior or nil,prior.why
    end
    local decoded,history,decode_why=safety.rotation_decode105(raw)
    local entry,known,why
    if decoded then entry,known,why=safety.validate_journal84(history,save,account) else known=false;why=decode_why end
    if known and type(entry.offer_receipts)~='table' then known=false;why='RECEIPT_MAP_MISSING' end
    local result={known=known,why=why,account=account,save=save,backend=backend,save_manager=save_manager,auth=auth,env=env,dmf=dmf,
        absent=raw==nil,count=0,unbound=0,recoverable=0,prepared105=0,quarantine=true,session_revision=session_revision}
    if known then
        -- Scalar admission hint for report delivery, not a report or write.
        -- Legacy and malformed report shapes still reach authoritative handling.
        result.report_pending=entry.pending_report~=nil or (type(entry.pending_reports)=='table' and next(entry.pending_reports)~=nil)
            or (entry.pending_reports~=nil and type(entry.pending_reports)~='table')
        local touched=session and session[account]
        for key,r in pairs(entry.offer_receipts or {}) do
            if receipt_protected(r) then
                result.count=result.count+1
                -- Observation is not write admission. Classify every row;
                -- a linked/ACK/legacy row cannot veto nonmutating planning.
                local reason=CurioLedger.audit109(key,r,save,session,touched) or 'ORDINARY_LEGACY109'
                result.classes110=result.classes110 or {}
                result.classes110[reason]=(result.classes110[reason] or 0)+1
                if r.dispatch105=='PREPARED' then result.prepared105=result.prepared105+1;result.quarantine=false end
                if not unique_ack69(entry,key,r,save) then
                    if unique_ack69(entry,key,r,save,true) then
                        -- Admission hint only. The actual row selection and
                        -- settlement both require fresh durable root equality.
                        result.recoverable=result.recoverable+1
                    end
                    result.unbound=result.unbound+1
                    local same_save=r.save_account68==save or r.save_account37==save or r.progression_save61==save
                    if not session or touched and touched[key] or not same_save
                        or r.save_account68 and r.save_account68~=save or r.save_account37 and r.save_account37~=save
                        or r.progression_save61 and r.progression_save61~=save or type(r.intent)~='string'
                        or type(r.offer_id)~='string' or type(r.character_id)~='string' then result.quarantine=false end
                end
            end
        end
    end
    observation84[1]=raw;root84=result
    return known and result or nil,why
end
function CurioLedger.current_durable_observation85(mod,observation)
    if not observation or CurioLedger.receipt_observation84(mod)~=observation then return false end
    local safety=safety_module42(mod)
    local _,known,_,save,account,history=safety.journal_status42(mod)
    local raw=observation84[1]
    local decoded,logical=safety.rotation_decode105(raw)
    return known==true and save==observation.save and account==observation.account and decoded and raw~=nil
        and type(history)=='table' and safety.same105(logical,history) and durable84(mod,history)
end
-- Classification only. A durable purchase identifies a store resource, not a
-- request on the current stack. Never infer outcome, release a UUID, grant
-- paid work or alter a receipt from this predicate.
function CurioLedger.independent108(mod,resource,id)
    if type(id)~='string' or id=='' then return false,'resource_identity' end
    local observed,why=CurioLedger.receipt_observation84(mod)
    if not observed then return false,why or 'journal_unknown' end
    if observed.count==0 then return true end
    local safety=safety_module42(mod)
    local session=session_receipts84(mod)
    local entry,known,_,save,account,root=safety.journal_status42(mod)
    if not session or not known or not safety.rotation_persisted105(mod,root) then return false,'journal_preimage' end
    if not known or save~=observed.save or account~=observed.account then return false,'journal_scope' end
    local touched=session[account]
    local manual=resource=='offer' or resource=='price'
    local mastery,category
    if not manual then
        if resource~='points' and resource~='reward' then return false,'resource_unknown' end
        local ok,api=pcall(require,'scripts/utilities/mastery')
        if not ok or not api then return false,'category_service' end
        mastery=api
        local mapped,value=pcall(api.get_pattern_id_to_category_id,id)
        if mapped and type(value)=='string' and value~='' then category=value end
        if not category then return false,'category_unknown' end
    end
    local n=0
    for key,r in pairs(entry.offer_receipts) do
        if receipt_protected(r) then
            n=n+1
            if not manual then
                local dependency=CurioLedger.track_dependency122(entry,key,r,save,MasterItems.get_cached(),
                    touched,id,mastery,category)
                if not dependency.allowed then return false,dependency.reason end
            else
                if type(r.character_id)~='string' or type(r.offer_id)~='string' or type(r.intent)~='string'
                    or not (r.save_account68==save or r.save_account37==save or r.progression_save61==save)
                    or r.save_account68 and r.save_account68~=save or r.save_account37 and r.save_account37~=save
                    or r.progression_save61 and r.progression_save61~=save then return false,'purchase_scope' end
                local bound=unique_ack69(entry,key,r,save,true)
                if not bound and (touched and touched[key] or r.dispatch105~=nil) then return false,'live_or_phased_purchase' end
                if not bound and (r.purchase_kind68~='curio' and r.purchase_kind68~='godroll'
                    or r.status~='PURCHASE_PENDING' and r.status~='PURCHASE_UNCONFIRMED'
                    or r.native_transaction_id or r.gear_ids and next(r.gear_ids)) then return false,'purchase_attribution' end
                if r.offer_id==id then return false,'same_native_offer' end
            end
        end
    end
    if n~=observed.count or CurioLedger.receipt_observation84(mod)~=observed then return false,'journal_changed' end
    return true
end
function CurioLedger.blessing_isolated106(mod,pattern)
    return CurioLedger.independent108(mod,'points',pattern)
end

-- Even an acknowledged extraction can clear only its own H40 records.
-- Unbound store rows must be ordinary purchases with no progression
-- participant, no UUID and no collision with the donor or its source.
function CurioLedger.donor_isolated107(mod,pattern,r)
    local observed=CurioLedger.receipt_observation84(mod)
    if not observed or type(r)~='table' or r.family~=pattern or r.save_account~=observed.save then return false end
    if observed.count==0 then return true end
    if not observed.quarantine or observed.unbound~=observed.count
        or type(r.offer)~='string' or r.offer=='' or type(r.route)~='table'
        or type(r.route.master)~='string' or type(r.route.mark)~='string'
        or not CurioLedger.current_durable_observation85(mod,observed) then return false end
    local entry,known,_,save,account=safety_module42(mod).journal_status42(mod)
    if not known or save~=observed.save or account~=observed.account then return false end
    local count=0
    for key,p in pairs(entry.offer_receipts) do
        if p.progression_old61==r.id or p.old_keeper38==r.id
            or p.progression_link72 and safety_module42(mod).linked_contains72(p.progression_link72,r.id) then return false end
        for _,uuid in ipairs(p.gear_ids or {}) do if uuid==r.id then return false end end
        if receipt_protected(p) then
            if not CurioLedger.row_key107(key,p) or p.progression_old61 or p.prospective37 or p.family37
                or p.offer_id==r.offer or p.source_master68==r.route.master
                or p.purchase_kind68=='godroll' and (not p.source_template68 or p.source_template68==r.route.mark
                    or p.target_template68==r.route.mark) then return false end
            count=count+1
        end
    end
    return count==observed.count
end

function CurioLedger.row_key107(key,row)
    if type(row.character_id)~='string' or type(row.offer_id)~='string' or type(row.rotation)~='number'
        or row.rotation<=0 or (row.store~='credit' and row.store~='mark') or type(row.store_catalogue)~='string'
        or row.store_catalogue=='' then return false end
    local from,until_ms=row.native_valid_from_ms,row.native_valid_to_ms
    if from and (type(from)~='number' or from<=0) or until_ms and (type(until_ms)~='number' or until_ms<=0)
        or from and until_ms and until_ms<=from then return false end
    local period=(from or until_ms) and ('V'..tostring(from or 0)..'_'..tostring(until_ms or 0)) or 'R'..tostring(row.rotation)
    return key==row.character_id..'|'..row.store..'|'..period..'|'..row.offer_id
end
-- This is an admission hint only. No age, rotation or absence resolves a POST.
function CurioLedger.audit109(key,r,save,session,touched)
    if not session or touched and touched[key] then return 'SESSION_PURCHASE109' end
    if r.dispatch105 or r.attempt105 then return 'PHASED_PURCHASE109' end
    if r.status~='PURCHASE_PENDING' and r.status~='PURCHASE_UNCONFIRMED' or r.native_transaction_id
        or type(r.gear_ids)~='table' or next(r.gear_ids) then return 'PURCHASE_RESULT_PENDING109' end
    if r.progression_old61 or r.progression_link72 or r.progression_pattern61 or r.progression_save61
        or r.prospective37 or r.family37 or r.old_keeper38 or r.save_account37 or r.source_template37
        or r.target_template37 or r.progression_template61 or r.progression_wave61 then return 'LINKED_PARTICIPANT109' end
    if r.save_account68~=save or not CurioLedger.row_key107(key,r) or r.policy_version~=OFFER_POLICY_VERSION
        or r.purchase_kind68~='curio' and r.purchase_kind68~='godroll'
        or type(r.source_master68)~='string' or r.source_master68==''
        or type(r.offer_fingerprint)~='string' or #r.offer_fingerprint~=21
        or not r.offer_fingerprint:match('^FP7_%x%x%x%x%x%x%x%x_%x%x%x%x%x%x%x%x$')
        or type(r.intent)~='string' or not r.intent:match('^INTENT146_'..r.offer_fingerprint..'_%d+$')
        or not exact_millis(r.updated_at_ms) then return 'PURCHASE_PROVENANCE109' end
end

-- Scope identity and actual mutation generations are distinct from a cache
-- refresh. A read may renew its timestamp only after a new native snapshot.
function CurioLedger.epoch109(mod)
    local ds=Managers and Managers.data_service
    local saved,account,backend,save,auth=CurioLedger.native85.account_scope85()
    local wallet=mod.penance_wallet_generation74()
    local generation=mod.penance_inventory_generation67()
    local version=MasterItems.get_cached_version()
    local registry=MasterItems.get_cached()
    local env=rawget(_G,'BACKEND_ENV')
    if not account or not saved or not backend or not auth or not env or not ds or not ds.gear or not ds.profiles
        or not ds.store or not version or type(registry)~='table' or wallet==nil or generation==nil then return nil end
    return {account=account,saved=saved,backend=backend,save=save,auth=auth,env=env,ds=ds,gear=ds.gear,
        store=ds.store,profiles=ds.profiles,crafting=ds.crafting,mastery=ds.mastery,version=version,registry=registry,
        wallet=wallet,generation=generation,mutation=mod.background_gear_mutation75(),
        revision=mod._bi_economic_revision53 or 0,at=Application.time_since_launch()}
end
function CurioLedger.epoch_reason111(mod,epoch)
    if type(epoch)~='table' then return 'EPOCH_MISSING111' end
    local now=CurioLedger.epoch109(mod)
    if not now then return 'EPOCH_CONTEXT_UNAVAILABLE111' end
    if now.at<epoch.at or now.at-epoch.at>=45 then return 'EPOCH_EXPIRED111' end
    for k,v in pairs(now) do if k~='at' and epoch[k]~=v then return 'EPOCH_CHANGED111:'..k end end
    for k in pairs(epoch) do if k~='at' and now[k]==nil then return 'EPOCH_FIELD_LOST111:'..k end end
end
function CurioLedger.live109(mod,epoch)
    return CurioLedger.epoch_reason111(mod,epoch)==nil
end
function CurioLedger.seal111(mod,epoch)
    if not CurioLedger.live109(mod,epoch) then return nil end
    return CurioLedger.epoch109(mod)
end
-- ProfilesService filters unknown archetypes. Read the actual character list
-- through its same supported backend interface; never infer orphan gear.
function CurioLedger.roster_read111(mod,epoch,result,track)
    if not CurioLedger.live109(mod,epoch) or type(result)~='table' then return Promise.resolved(result) end
    local characters=epoch.backend.interfaces and epoch.backend.interfaces.characters
    if not characters or type(characters.fetch)~='function' then return Promise.resolved(result) end
    local ok,p=pcall(characters.fetch,characters)
    if not ok or not p or type(p.next)~='function' or type(p.catch)~='function' then return Promise.resolved(result) end
    if track then p=track(p) end
    if not p or type(p.next)~='function' then return Promise.resolved(result) end
    return p:next(function(rows)
        if CurioLedger.live109(mod,epoch) and type(rows)=='table' then result.characters111=rows end
        return result
    end):catch(function() return result end)
end
function CurioLedger.roster109(mod,epoch,snapshot)
    local why=CurioLedger.epoch_reason111(mod,epoch)
    if why then return nil,why end
    if type(snapshot)~='table' or type(snapshot.profiles)~='table' or type(snapshot.gear)~='table' then
        return nil,'ROSTER_TRANSPORT111' end
    local owners,n={},0
    for k,p in pairs(snapshot.profiles) do
        local id=type(p)=='table' and p.character_id
        if type(k)~='number' or k<1 or k>#snapshot.profiles or k%1~=0
            or type(id)~='string' or id=='' or owners[id] then return nil,'PROFILE_IDENTITY111' end
        owners[id]=p;n=n+1
    end
    if n==0 or n~=#snapshot.profiles then return nil,'PROFILE_LIST_INCOMPLETE111' end
    local native,refs,holds={},{},{}
    local ref_owners113={}
    local refs_complete=true
    local rows=snapshot.characters111
    if type(rows)~='table' then return nil,'NATIVE_CHARACTER_LIST_UNKNOWN111' end
    local count=0
    for k,row in pairs(rows) do
        local id=type(row)=='table' and row.id
        if type(k)~='number' or k<1 or k>#rows or k%1~=0 or type(id)~='string' or id=='' or native[id]
            then return nil,'NATIVE_CHARACTER_IDENTITY111' end
        native[id]=row;count=count+1
        if type(row.inventory)~='table' then
            refs_complete=false;holds[id]='NATIVE_LOADOUT_UNKNOWN111'
        else
            for slot,ref in pairs(row.inventory) do
                if type(slot)~='string' or type(ref)~='string' or ref=='' then
                    refs_complete=false;holds[id]='NATIVE_LOADOUT_IDENTITY111'
                else
                    refs[ref]=true
                    local owners=ref_owners113[ref] or {};ref_owners113[ref]=owners;owners[id]=true
                end
            end
        end
    end
    if count~=#rows or count==0 then return nil,'NATIVE_CHARACTER_LIST_INCOMPLETE111' end
    for id,p in pairs(owners) do
        if not native[id] or type(p.loadout_item_ids)~='table'
            or type(native[id].inventory)~='table'
            or not table.equals(p.loadout_item_ids,native[id].inventory) then holds[id]='PROFILE_NATIVE_REFERENCE_CHANGED111' end
    end
    -- Preserve all raw rows. Unknown ownerless/economic rows are blockers for
    -- their possibly affected scope, not a fictional character or global roster failure.
    return {owners=owners,native=native,refs=refs,ref_owners113=ref_owners113,holds=holds,refs_complete=refs_complete,profiles=snapshot.profiles}
end
-- Build once for a detached, immutable native gear snapshot. A scoped hold
-- never removes a row from the actual physical collection or keeper counts.
-- A native slot can prove non-target visibility, never physical identity or
-- permission to dispose. Only native presentation-only slots are accepted.
-- Separate native slot domain from exact identity. Only these native
-- equipment slots participate in this policy. Camera anchors, bundle slots,
-- temporary weapons and unknown/mixed slot shapes are not absence evidence.
-- Native GearService filters the materialized item's type and slots, not the
-- raw storage/association slots. Preserve both axes; a different raw slot is
-- not a contradiction in the native instance merge contract.
function CurioLedger.slot_domain113(slots)
    if slots==nil then return nil,{} end
    if type(slots)~='table' or getmetatable(slots)~=nil then return 'UNKNOWN',{} end
    local domains,n={},0
    for k,slot in pairs(slots) do
        if type(k)~='number' or k%1~=0 or k<1 or k>#slots or type(slot)~='string' then return 'UNKNOWN',{} end
        local d=ItemSlotSettings112[slot]
        if not d then return 'UNKNOWN',{} end
        local kind=d.slot_type
        local v=(slot=='slot_primary' or slot=='slot_secondary') and 'WEAPON'
            or (slot=='slot_attachment_1' or slot=='slot_attachment_2' or slot=='slot_attachment_3') and 'CURIO'
            or (slot=='slot_weapon_skin' and kind=='weapon' and d.ignore_character_spawning==true
                or kind=='body' or kind=='gear' or kind=='material' or kind=='ui' or kind=='vfx') and 'PRESENTATION'
            or 'OTHER_NATIVE'
        domains[v]=true;n=n+1
    end
    if n~=#slots then return 'UNKNOWN',{} end
    local first=next(domains)
    return first and next(domains,first) and 'MIXED' or first,domains
end
-- Explicit native types in UISettings.ITEM_TYPES and native cosmetic readers.
-- An unfamiliar future type is uncertainty, not positive non-target evidence.
CurioLedger.non_target_types114={BODY_TATTOO=true,BOON=true,CHARACTER_INSIGNIA=true,CHARACTER_TITLE=true,
    DEVICE=true,EMOTE=true,END_OF_ROUND=true,EYE_COLOR=true,FACE_HAIR=true,FACE_MAKEUP=true,FACE_SCAR=true,
    FACE_TATTOO=true,FACE=true,GEAR_EXTRA_COSMETIC=true,GEAR_HEAD=true,GEAR_LOWERBODY=true,GEAR_UPPERBODY=true,
    HAIR_COLOR=true,HAIR=true,LUGGABLE=true,PERK=true,POCKETABLE=true,PORTRAIT_FRAME=true,SET=true,SKIN_COLOR=true,
    TRAIT=true,SKIN=true,WEAPON_SKIN=true,WEAPON_TRINKET=true,COMPANION_GEAR_FULL=true,COMPANION_BODY_COAT_PATTERN=true,
    COLOR_MATERIAL_OVERRIDE=true,PATTERN_MATERIAL_OVERRIDE=true,MATERIAL_OVERRIDES=true,
    ARMS=true,LEGS=true,CRYPTIC_ARMS=true,CRYPTIC_LEGS=true,LENS_COLOR=true,METAL_COLOR=true,BUNDLE=true}
function CurioLedger.type_domain113(kind)
    if kind=='WEAPON_MELEE' or kind=='WEAPON_RANGED' then return 'WEAPON' end
    if kind=='GADGET' then return 'CURIO' end
    if type(kind)=='string' and CurioLedger.non_target_types114[kind] then return 'NON_ECONOMIC' end
    return kind~=nil and 'UNKNOWN' or nil
end
-- Mirror the native recursive merge only for the validated scalar slot array.
-- Native merges array indices rather than replacing the whole table. A short
-- override therefore retains the rest of the base array. Unknown shapes stay
-- unknown. The real materializer is still required for economic instances.
function CurioLedger.effective_slots114(base,override)
    if override==nil then return CurioLedger.slot_domain113(base) end
    if type(override)~='table' then return 'UNKNOWN',{} end
    local a=CurioLedger.slot_domain113(base)
    local b=CurioLedger.slot_domain113(override)
    if a=='UNKNOWN' or b=='UNKNOWN' then return 'UNKNOWN',{} end
    local slots={}
    for k,v in pairs(base or {}) do slots[k]=v end
    for k,v in pairs(override) do slots[k]=v end
    return CurioLedger.slot_domain113(slots)
end
-- Domain confidence and exact mutation identity are different. In particular
-- the native registry is authoritative for effective type, while a raw gear
-- association is not a second master definition. No fallback is materialized
-- here; missing definitions can prove presentation only under a narrow shape.
function CurioLedger.domain113(row,registry)
    local ev={}
    if type(row)~='table' or getmetatable(row)~=nil or type(registry)~='table' then return 'UNKNOWN',nil,'RAW_SHAPE',ev end
    ev.raw_slots=CurioLedger.slot_domain113(row.slots)
    ev.raw_type=CurioLedger.type_domain113(row.item_type)
    local md=rawget(row,'masterDataInstance')
    if type(md)~='table' or getmetatable(md)~=nil or type(md.id)~='string' or md.id=='' then return 'UNKNOWN',nil,'MASTER_KEY',ev end
    local master=rawget(registry,md.id)
    local o=md.overrides
    if o~=nil and (type(o)~='table' or getmetatable(o)~=nil) then return 'UNKNOWN',nil,'OVERRIDE_SHAPE',ev end
    o=o or {}
    local base_kind=type(master)=='table' and rawget(master,'item_type') or nil
    local effective_kind=o.item_type
    if effective_kind==nil then effective_kind=base_kind end
    local base=CurioLedger.type_domain113(base_kind)
    local domain=CurioLedger.type_domain113(effective_kind)
    ev.base_type=base;ev.effective_type=domain
    local base_slots=type(master)=='table' and master.slots or nil
    local slots,domains=CurioLedger.effective_slots114(base_slots,o.slots)
    ev.effective_slots=slots
    if type(master)=='table' and getmetatable(master)==nil and domain and domain~='UNKNOWN' then
        if domain=='NON_ECONOMIC' then
            return domain,effective_kind,'NATIVE_EFFECTIVE_NON_TARGET',ev
        end
        local exact=master.name==md.id and effective_kind==base_kind and (o.name==nil or o.name==md.id)
        local coherent=(o.parent_pattern==nil or o.parent_pattern==master.parent_pattern)
            and (o.weapon_template==nil or o.weapon_template==master.weapon_template)
            and (row.parent_pattern==nil or row.parent_pattern==master.parent_pattern)
            and (row.weapon_template==nil or row.weapon_template==master.weapon_template)
        if domain=='WEAPON' and coherent and type(master.parent_pattern)=='string' and master.parent_pattern~=''
            and type(master.weapon_template)=='string' and master.weapon_template~='' then ev.pattern=master.parent_pattern end
        if exact and coherent and slots~='UNKNOWN' and domains[domain] and (domain~='WEAPON' or ev.pattern) then
            return domain,effective_kind,'EXACT_EFFECTIVE_MASTER',ev
        end
        local item=MasterItems.get_cached()==registry and CurioLedger.materialize112(nil,{registry=registry},row,row.uuid)
        if item then
            local actual,actual_domains=CurioLedger.slot_domain113(item.slots)
            if domain=='WEAPON' and type(item.parent_pattern)=='string' and item.parent_pattern~='' then ev.pattern=item.parent_pattern end
            if actual~='UNKNOWN' and actual_domains[domain] and (domain~='WEAPON' or ev.pattern) then
                return domain,effective_kind,'EXACT_EFFECTIVE_MASTER',ev
            end
        end
        -- A proven effective economic type is useful for domain capacity even
        -- when the exact gear/grade is not usable. Never turn it into a donor.
        local projection=MasterItems.get_cached()==registry and CurioLedger.materialize112(nil,{registry=registry},row,row.uuid,true)
        local pattern=projection and projection.parent_pattern or o.parent_pattern or master.parent_pattern
        if domain=='WEAPON' and type(pattern)=='string' and pattern~='' then ev.pattern=pattern end
        return domain,nil,'ECONOMIC_IDENTITY_OR_SLOTS_UNQUALIFIED',ev
    end
    -- With no trustworthy master, raw presentation is positive only if the
    -- explicit native association is exclusively presentation and no field
    -- can describe an economic object. Never trust a fallback registry item.
    local function empty(v) return v==nil or type(v)=='table' and getmetatable(v)==nil and next(v)==nil end
    local raw_presentation=ev.raw_slots=='PRESENTATION' and (ev.raw_type==nil or ev.raw_type=='NON_ECONOMIC')
    local override_presentation=(o.item_type==nil or domain=='NON_ECONOMIC')
        and (slots==nil or slots=='PRESENTATION')
    -- Native UISettings classifies SKIN separately from WEAPON_SKIN.
    -- Weapon skins may carry a weapon template as presentation compatibility
    -- metadata. With a missing registry entry require the explicit native
    -- effective type override plus the actual presentation slot. Never use
    -- the fallback master to establish an economic identity.
    local function skin_slots115(list)
        if list==nil then return false end
        for _,slot in ipairs(list) do if slot=='slot_weapon_skin' then return true end end
        return false
    end
    local function template115(v) return v==nil or type(v)=='string' and v~='' end
    local skin_metadata=o.item_type=='WEAPON_SKIN' and raw_presentation and override_presentation
        and (row.item_type==nil or row.item_type=='WEAPON_SKIN')
        and skin_slots115(row.slots) and (o.slots==nil or skin_slots115(o.slots))
        and template115(o.weapon_template) and template115(row.weapon_template)
        and (o.weapon_template==nil or row.weapon_template==nil or o.weapon_template==row.weapon_template)
    if not master and raw_presentation and override_presentation
        and empty(o.traits) and empty(o.perks) and empty(row.traits) and empty(row.perks)
        and o.parent_pattern==nil and row.parent_pattern==nil
        and (o.weapon_template==nil and row.weapon_template==nil or skin_metadata) then
        return 'NON_ECONOMIC',nil,'NATIVE_PRESENTATION_SLOT',ev
    end
    -- A recognized exact native type on a known definition can bound an
    -- uncertain identity. Unknown override types can change either domain.
    if base and base~='UNKNOWN' and (o.item_type==nil or domain==base) and base~='NON_ECONOMIC' then
        return base,nil,'ECONOMIC_MASTER_UNQUALIFIED',ev
    end
    -- A native override of the scalar item_type survives the recursive native
    -- merge, including when a master is unavailable. It bounds possible capacity
    -- only; no fallback object is admitted as an exact item. Contradictions or
    -- raw association alone cannot establish a domain.
    if not master and o.item_type~=nil and domain and domain~='UNKNOWN' then
        if domain=='NON_ECONOMIC' then return domain,o.item_type,'NATIVE_EFFECTIVE_NON_TARGET',ev end
        if domain=='WEAPON' and type(o.parent_pattern)=='string' and o.parent_pattern~='' then ev.pattern=o.parent_pattern end
        return domain,nil,'NATIVE_OVERRIDE_DOMAIN_ONLY',ev
    end
    return 'UNKNOWN',nil,'EFFECTIVE_DOMAIN_UNQUALIFIED',ev
end
function CurioLedger.presentation_slots112(row,registry)
    local domain,_,reason=CurioLedger.domain113(row,registry)
    return domain=='NON_ECONOMIC' and reason=='NATIVE_PRESENTATION_SLOT'
end
-- Exact native instances only. Missing master/fallback presentation is not
-- economic identity; the native materializer normalizes a detached row.
function CurioLedger.materialize112(mod,epoch,row,id,capacity_only)
    local instance=type(row)=='table' and row.masterDataInstance
    local master=type(instance)=='table' and type(instance.id)=='string' and epoch.registry[instance.id]
    local overrides=type(instance)=='table' and instance.overrides
    if type(master)~='table' or not capacity_only and master.name~=instance.id or (overrides~=nil and type(overrides)~='table')
        or type(id)~='string' or id=='' or row.uuid~=id or MasterItems.get_cached()~=epoch.registry then return nil end
    local effective=overrides and overrides.item_type or master.item_type
    if type(effective)~='string' then return nil end
    local ok,item=pcall(function()
        local v=MasterItems.get_item_instance(table.clone(row),id)
        if type(v)=='table' and rawget(v,'__gear_id')==id and rawget(v,'__is_preview_item')~=true
            and rawget(v,'__temp_overrides')==nil and v.item_type==effective
            and type(rawget(v,'__gear'))=='table'
            and (capacity_only or v.name==instance.id and table.equals(rawget(v,'__gear'),row)
                and (v.item_type~='WEAPON_MELEE' and v.item_type~='WEAPON_RANGED'
                    or v.parent_pattern==(overrides and overrides.parent_pattern or master.parent_pattern)
                    and v.weapon_template==(overrides and overrides.weapon_template or master.weapon_template))) then return v end
    end)
    return ok and item or nil
end
function CurioLedger.scope_index111(mod,epoch,scope,gear,tick)
    if scope.index_gear111==gear and scope.index111 then return scope.index111 end
    local index={issues={},shared={},shared_curio120={},physical={},shared_economic112=false,unqualified112=false}
    for id,row in pairs(gear) do
        if tick then tick() end
        if type(id)~='string' or id=='' or type(row)~='table' or row.uuid~=id
            or row.gear_id and row.gear_id~=id or row.gearId and row.gearId~=id then
            index.invalid='GEAR_IDENTITY_UNKNOWN111';break
        end
        local a,b=row.characterId,row.character_id
        local bad_owner=(a~=nil and (type(a)~='string' or a=='')) or (b~=nil and (type(b)~='string' or b==''))
        local conflict=bad_owner or a~=nil and b~=nil and a~=b
        local alias_only=a==nil and b~=nil
        local domain,kind,reason,evidence=CurioLedger.domain113(row,epoch.registry)
        local known=type(kind)=='string' or domain=='NON_ECONOMIC'
        local weapon=domain=='WEAPON'
        local curio=domain=='CURIO'
        local item
        local p=evidence and evidence.pattern
        if weapon and known and not p then
            local md=row.masterDataInstance
            local d=type(md)=='table' and epoch.registry[md.id]
            local o=type(md)=='table' and md.overrides
            if type(d)=='table' and type(d.parent_pattern)=='string' and d.parent_pattern~=''
                and (not o or type(o)=='table' and (o.parent_pattern==nil or o.parent_pattern==d.parent_pattern)
                    and (o.weapon_template==nil or o.weapon_template==d.weapon_template)) then p=d.parent_pattern end
        end
        local ownership=conflict and 'CONFLICTING_OWNER' or alias_only and 'ALIAS_OWNER_UNQUALIFIED'
            or a==nil and 'ACCOUNT_OWNED' or not scope.native[a] and 'UNRECOGNIZED_EXPLICIT_OWNER' or 'CHARACTER_OWNED'
        local entry={id=id,row=row,a=a,b=b,who=a,conflict=conflict,known=known,weapon=weapon,curio=curio,
            pattern=p,ownership=ownership,item=item,domain113=domain,domain_reason113=reason,domain_evidence114=evidence,
            presentation_only=domain=='NON_ECONOMIC',available112={}}
        index.physical[id]=entry
        if ownership=='ACCOUNT_OWNED' then
            index.shared[id]=entry
            -- Exact subset for quota matching. Unknown domain must remain a
            -- possible Curio; only positively irrelevant rows are excluded.
            if entry.curio or entry.domain113=='UNKNOWN' then index.shared_curio120[id]=entry end
        end
        if not known or weapon or curio then
            if not known or ownership~='CHARACTER_OWNED' and ownership~='ACCOUNT_OWNED' then index.unqualified112=true end
            if ownership~='CHARACTER_OWNED' or not known then index.issues[#index.issues+1]=entry end
            if ownership~='CHARACTER_OWNED' then index.shared_economic112=true end
        end
    end
    scope.index_gear111=gear;scope.index111=index
    return index
end
-- Visibility and native profile eligibility are distinct from assignment.
-- False requires a positive native restriction; nil is not a free slot.
function CurioLedger.available112(mod,epoch,scope,entry,owner)
    local cached=entry.available112[owner]
    if cached=='UNKNOWN' then return nil end
    if cached~=nil then return cached end
    local profile=scope.owners[owner]
    local item=entry.item or CurioLedger.materialize112(mod,epoch,entry.row,entry.id)
    entry.item=item
    if not item then
        -- Native MasterItems can remove invalid trait/perk IDs during materialization.
        -- That projection may prove a restriction, never an exact mutation identity.
        if not entry.capacity_read113 then
            entry.capacity_read113=true
            entry.capacity_item113=CurioLedger.materialize112(mod,epoch,entry.row,entry.id,true)
        end
        item=entry.capacity_item113
    end
    local arch=profile and profile.archetype
    local result
    if item and type(arch)=='table' and type(arch.name)=='string' and type(arch.breed)=='string' then
        local function allows(list,value)
            if list==nil then return true end
            if type(list)~='table' then return nil end
            local count,found=0,false
            for k,v in pairs(list) do
                if type(k)~='number' or k<1 or k>#list or k%1~=0 or type(v)~='string' then return nil end
                count=count+1;if v==value then found=true end
            end
            if count~=#list then return nil end
            return found
        end
        local breed,archetype=allows(item.breeds,arch.breed),allows(item.archetypes,arch.name)
        if breed==false or archetype==false then result=false
        elseif breed==true and archetype==true then
            local slots=item.slots
            local match=false
            if type(slots)=='table' then
                for _,slot in ipairs(slots) do
                    if entry.weapon and (slot=='slot_primary' or slot=='slot_secondary')
                        or entry.curio and (slot=='slot_attachment_1' or slot=='slot_attachment_2' or slot=='slot_attachment_3') then match=true end
                end
            end
            -- Native Items.character_level returns characterLevel or zero.
            local required,level=item.characterLevel or 0,profile.current_level
            if type(required)=='number' and type(level)=='number' and required>=0 and level>=0
                and required<math.huge and level<math.huge then
                if required>level then result=false elseif match then result=true end
            end
        end
    end
    entry.available112[owner]=result==nil and 'UNKNOWN' or result
    return result
end
function CurioLedger.shared_trait112(mod,epoch,entry)
    if entry.trait_read112 then return entry.trait112 end
    entry.trait_read112=true
    local item=entry.item or CurioLedger.materialize112(mod,epoch,entry.row,entry.id)
    entry.item=item
    if item and type(mod.physical_primary112)=='function' then
        local ok,trait=pcall(mod.physical_primary112,item)
        if ok and type(trait)=='string' then entry.trait112=trait end
    end
    return entry.trait112
end
-- A native active reference is actual assignment evidence, not ownership.
-- Unreferenced items with exactly one positively eligible native profile may
-- be reserved to that profile. Multiple eligible profiles remain potential
-- availability; no virtual UUID is ever inserted in character-owned gear.
function CurioLedger.assign_shared113(mod,epoch,scope,gear,tick)
    local index=CurioLedger.scope_index111(mod,epoch,scope,gear,tick)
    if index.assignment_attempted114 then return index.assignments113 end
    local out={};index.assignments113=out;index.assignment_ready113=false;index.assignment_attempted114=true
    if index.invalid or type(scope.ref_owners113)~='table' then return out end
    local has_economic=false
    for _,entry in pairs(index.shared) do
        if tick then tick() end
        if entry.known and (entry.weapon or entry.curio) then has_economic=true;break end
    end
    if not has_economic then index.assignment_ready113=scope.refs_complete==true;return out end
    -- One bounded scan of the existing character saves. Treat any occurrence
    -- in another character as a protection; it is not itself proof of allocation.
    local ok,data=pcall(epoch.save.data,epoch.save)
    local saved_ok,raw_saved=pcall(epoch.save.save_data_account_id,epoch.save)
    local account=ok and type(data)=='table' and type(data.account_data)=='table' and data.account_data[raw_saved]
    local chars=type(account)=='table' and account.character_data
    if not saved_ok or tostring(raw_saved)~=epoch.saved or type(chars)~='table' then return out end
    local saved_refs,budget={},50000
    local function mark(v,owner)
        if type(v)=='string' and index.shared[v] then
            local refs=saved_refs[v] or {};saved_refs[v]=refs;refs[owner]=true
        end
    end
    local function scan(v,owner,seen,depth)
        if budget<=0 or depth>24 then return false end
        if type(v)~='table' or seen[v] then return true end
        seen[v]=true
        for k,x in pairs(v) do
            budget=budget-1;if tick then tick() end
            if budget<=0 then return false end
            mark(k,owner);mark(x,owner)
            if type(x)=='table' and not scan(x,owner,seen,depth+1) then return false end
        end
        return true
    end
    for owner,row in pairs(chars) do
        if type(owner)~='string' or type(row)~='table' or not scan(row,owner,{},0) then return out end
    end
    index.saved_refs119=saved_refs
    for id,entry in pairs(index.shared) do
        if tick then tick() end
        if entry.known and (entry.weapon or entry.curio) then
            local refs=scope.ref_owners113[id] or {}
            local owner,proof,count=nil,nil,0
            for who in pairs(refs) do owner=who;count=count+1 end
            if count==1 then proof='NATIVE_ACTIVE_REFERENCE'
            elseif count==0 then
                -- Saved references reserve the physical UUID. Only one exact
                -- owner can receive credit; multi-owner references remain a
                -- competing component, never several physical copies.
                local saved_count=0
                for who in pairs(saved_refs[id] or {}) do owner=who;saved_count=saved_count+1 end
                if saved_count==1 and not scope.holds[owner]
                    and CurioLedger.available112(mod,epoch,scope,entry,owner)==true then proof='SINGLE_SAVED_REFERENCE' end
                if saved_count==0 then
                local eligible,unknown=0,false
                for who in pairs(scope.native) do
                    if tick then tick() end
                    local v
                    -- Lua false is a positive native restriction; preserve it.
                    if not scope.holds[who] then v=CurioLedger.available112(mod,epoch,scope,entry,who) end
                    if v==true then eligible=eligible+1;owner=who elseif v==nil then unknown=true end
                end
                if eligible==1 and not unknown then proof='SOLE_NATIVE_ELIGIBLE_PROFILE' end
                end
            end
            if scope.refs_complete and proof and owner and not scope.holds[owner] and CurioLedger.available112(mod,epoch,scope,entry,owner)==true and entry.item then
                local independent=true
                for who in pairs(saved_refs[id] or {}) do if who~=owner then independent=false;break end end
                if independent then
                    -- An exact active native slot is a fixed planning reservation.
                    -- Broad save references alone are protection, not proof of
                    -- a current equipped slot. Retain all other possibilities.
                    local fixed=false
                    if proof=='NATIVE_ACTIVE_REFERENCE' and entry.item then
                        local inventory=scope.native[owner] and scope.native[owner].inventory
                        local slot_count,legal_slot=0,false
                        for slot,uuid in pairs(inventory or {}) do
                            if uuid==id then
                                slot_count=slot_count+1
                                for _,allowed in ipairs(entry.item.slots or {}) do
                                    if slot==allowed and (entry.weapon and (slot=='slot_primary' or slot=='slot_secondary')
                                        or entry.curio and (slot=='slot_attachment_1' or slot=='slot_attachment_2' or slot=='slot_attachment_3')) then legal_slot=true end
                                end
                            end
                        end
                        fixed=slot_count==1 and legal_slot
                    end
                    out[id]={owner=owner,proof=proof,entry=entry,fixed118=fixed}
                end
            end
        end
    end
    index.assignment_ready113=scope.refs_complete==true
    return out
end
-- Bounded, deterministic bipartite quota matching. A UUID is one vertex,
-- not one copy per character. Positive edges and merely possible edges are
-- solved separately. The extrema are planning evidence, never authority to
-- overwrite a native owner, consume a shared item, or retire a keeper.
function CurioLedger.match_quota117(demand,edges,target,tick,remaining119)
    local owners,ids,slots={}, {},0
    for owner,n in pairs(demand) do
        if type(owner)~='string' or type(n)~='number' or n<0 or n>3 or n%1~=0 then return nil end
        if n>0 then owners[#owners+1]=owner;slots=slots+n end
    end
    if not demand[target] or slots>48 or #owners>48 then return nil end
    for id,row in pairs(edges) do
        if type(id)~='string' or type(row)~='table' then return nil end
        ids[#ids+1]=id;if #ids>128 then return nil end
        for who,quality in pairs(row) do
            if not demand[who] or (quality~='confirmed' and quality~='possible') then return nil end
        end
    end
    table.sort(owners);table.sort(ids)
    local remaining=math.min(48000,remaining119 or 48000)
    local function step()
        if remaining<=0 then return false end
        remaining=remaining-1;if tick then tick() end
        return true
    end
    local function solve(confirmed,first)
        local order,by_slot={},{}
        local function append(who) for i=1,demand[who] do order[#order+1]=who end end
        if first==nil then
            for _,who in ipairs(owners) do append(who) end
        else
            if first then append(target) end
            for _,who in ipairs(owners) do if who~=target then append(who) end end
            if not first then append(target) end
        end
        for k,who in ipairs(order) do
            local list={};by_slot[k]=list
            for _,id in ipairs(ids) do
                if not step() then return nil end
                local v=edges[id][who]
                if v=='confirmed' or not confirmed and v=='possible' then list[#list+1]=id end
            end
        end
        local assigned={}
        local function augment(k,seen)
            for _,id in ipairs(by_slot[k]) do
                if not step() then return nil end
                if not seen[id] then
                    seen[id]=true
                    local prev=assigned[id]
                    local ok=true
                    if prev then ok=augment(prev,seen) end
                    if ok==nil then return nil end
                    if ok then assigned[id]=k;return true end
                end
            end
            return false
        end
        for k=1,#order do if augment(k,{})==nil then return nil end end
        local count,at_target=0,0
        local witness={}
        for id,k in pairs(assigned) do witness[id]=order[k] end
        for _,k in pairs(assigned) do count=count+1;if order[k]==target then at_target=at_target+1 end end
        return {total=count,target=at_target,witness=witness}
    end
    local positive=solve(true,true)
    local confirmed_low=solve(true,false)
    local high=solve(false,true)
    local low=solve(false,false)
    if not positive or not confirmed_low or positive.total~=confirmed_low.total or not high or not low or high.total~=low.total or low.target>high.target then return nil end
    -- Target-last is a coherent maximum assignment that leaves the selected
    -- target the least capacity. A purchase filling its actual deficit
    -- increases the maximum possible coverage by one. Every UUID occurs once.
    return {demand=demand,edges=edges,slots=slots,confirmed_witness119=positive.witness,possible_witness119=high.witness,confirmed_max=positive.total,
        possible_max=high.total,target_min_at_max=low.target,target_max=high.target,target_need=demand[target],
        allocation119=low.witness,allocated_target119=low.target,confirmed_allocation=confirmed_low.witness,confirmed_target_min=confirmed_low.target}
end
function CurioLedger.coverage111(mod,epoch,scope,gear,owner,kind,pattern,tick,trait,operation,retained114)
    if not CurioLedger.live109(mod,epoch) or type(scope)~='table' or not scope.owners[owner]
        or type(gear)~='table' or (kind~='curio' and kind~='godroll') then return 'RESOURCE_OWNER_OR_EPOCH111' end
    if scope.holds[owner] then return scope.holds[owner] end
    local index=CurioLedger.scope_index111(mod,epoch,scope,gear,tick)
    if index.invalid then return index.invalid end
    local disposal=operation=='SELL' or operation=='XP'
    local allocations=not disposal and CurioLedger.assign_shared113(mod,epoch,scope,gear,tick) or {}
    if not index.assignment_ready113 then allocations={} end
    local matches={}
    for _,issue in ipairs(index.issues) do
        if tick then tick() end
        local relevant=issue.domain113=='UNKNOWN' or kind=='curio' and issue.curio or kind=='godroll' and issue.weapon
        if relevant and issue.weapon and kind=='godroll' and type(pattern)=='string' and issue.pattern and issue.pattern~=pattern then relevant=false end
        if relevant and issue.known and issue.curio and kind=='curio' and not disposal and type(trait)=='string'
            and trait~='gadget_innate_max_wounds_increase' then
            local other=CurioLedger.shared_trait112(mod,epoch,issue)
            if other and other~=trait then relevant=false end
        end
        -- A different explicit native character cannot contribute gear to
        -- this character's native inventory. Uncertain shared rows remain
        -- possible capacity, and an exact retained disposal leaves them intact.
        if relevant and not issue.conflict and issue.a~=nil and issue.a~=owner then relevant=false end
        if relevant and disposal and retained114==true then relevant=false end
        if relevant then
            if issue.conflict then
                if issue.a==owner or issue.b==owner or not scope.native[issue.a] or not scope.native[issue.b] then return 'GEAR_OWNER_CONFLICT111' end
            elseif issue.ownership=='ALIAS_OWNER_UNQUALIFIED' then return 'NATIVE_ALIAS_OWNER_UNQUALIFIED112'
            elseif issue.ownership=='ACCOUNT_OWNED' then
                local available
                if not disposal then available=CurioLedger.available112(mod,epoch,scope,issue,owner) end
                if available==false then
                    -- A positively restricted item cannot fill this owner's target.
                elseif not issue.known then
                    -- A direct retirement has an independently revalidated
                    -- character-owned retained lower bound. The uncertain
                    -- shared UUID stays untouched. For a Curio purchase each
                    -- uncertain physical UUID can contribute at most one to
                    -- the target upper bound; it is not an owned keeper.
                    if disposal and retained114==true then
                        -- Retain the entire shared row; no deletion authority.
                    elseif operation=='BUY' then
                        -- One possible contribution, not an account-wide rejection.
                        -- Existing target policy decides whether this can satisfy demand.
                        matches[issue.id]={entry=issue,unknown114=true,available=false}
                    else
                        if issue.domain113=='UNKNOWN' then return 'SHARED_DOMAIN_'..issue.domain_reason113..'113' end
                        return issue.weapon and 'SHARED_WEAPON_MASTER_UNQUALIFIED113' or 'SHARED_CURIO_MASTER_UNQUALIFIED113'
                    end
                elseif not disposal then
                    local allocation=allocations[issue.id]
                    -- Retain the complete target projection, even for a fixed
                    -- reservation elsewhere. Only a proven exact active slot
                    -- may exclude a shared UUID from competing quota credit.
                    if available~=false then
                        matches[issue.id]={entry=issue,assigned=allocation and allocation.owner or nil,
                            proof=allocation and allocation.proof or nil,available=available==true and issue.item~=nil,
                            reserved_elsewhere118=allocation and allocation.fixed118==true and allocation.owner~=owner or false}
                    end
                end
            elseif issue.ownership=='UNRECOGNIZED_EXPLICIT_OWNER' then return 'UNRECOGNIZED_OWNER_RESOURCE111'
            elseif issue.who==owner and not issue.known then return issue.weapon and 'OWNER_WEAPON_MASTER_UNQUALIFIED113'
                or issue.curio and 'OWNER_CURIO_MASTER_UNQUALIFIED113' or 'OWNER_DOMAIN_UNQUALIFIED113' end
        end
    end
    return nil,matches
end
-- Other characters' active loadouts are native references, even when their
-- archetype cannot be materialized. Saved references are read without creating
-- a missing character save. Existing exact owner protection remains in Safety.
function CurioLedger.cross_refs111(epoch,scope,owner,ids,known_target_refs)
    if type(scope)~='table' or not known_target_refs and scope.refs_complete~=true or type(epoch.save.data)~='function' then return false end
    local ok,data=pcall(epoch.save.data,epoch.save)
    local accounts=ok and type(data)=='table' and data.account_data
    local saved_ok,raw_saved=pcall(epoch.save.save_data_account_id,epoch.save)
    if not saved_ok or tostring(raw_saved)~=epoch.saved then return false end
    local account=type(accounts)=='table' and accounts[raw_saved]
    local chars=type(account)=='table' and account.character_data
    if type(chars)~='table' then return false end
    local targets={};for _,id in ipairs(ids) do targets[id]=true;if scope.refs[id] then return false end end
    local function contains(value,seen,depth)
        if type(value)=='string' and targets[value] then return true end
        if type(value)~='table' or seen[value] then return false end
        if depth>24 then return true end
        seen[value]=true
        for k,v in pairs(value) do if targets[k] or contains(v,seen,depth+1) then return true end end
        return false
    end
    for id,row in pairs(chars) do
        if id~=owner then
            if type(row)~='table' then return false end
            if contains(row,{},0) then return false end
        end
    end
    return true
end
function CurioLedger.item109(registry,id)
    local d=type(registry)=='table' and type(id)=='string' and rawget(registry,id)
    if type(d)~='table' or d.name~=id then return nil end
    if d.item_type=='GADGET' then return d,'curio' end
    if (d.item_type=='WEAPON_MELEE' or d.item_type=='WEAPON_RANGED')
        and type(d.parent_pattern)=='string' and d.parent_pattern~='' and type(d.weapon_template)=='string'
        and d.weapon_template~='' then return d,'godroll' end
end
-- Interpret the existing validated offer_receipts namespace once. Store
-- receipts are not Mastery claim/trait or extraction intents; those have
-- independent durable owners. A purchase can debit its store wallet and
-- create gear. Only an acquired linked progression can additionally reserve
-- a follow-up track. Binding and offer-key reconstruction are recovery facts,
-- not prerequisites for identifying the store operation class.
function CurioLedger.effect124(entry,key,r,save,registry,touched)
    if type(entry)~='table' or type(entry.offer_receipts)~='table' or entry.offer_receipts[key]~=r
        or not receipt_protected(r) then return nil,'PURCHASE_SCOPE_UNKNOWN110' end
    local bound=(r.save_account68==save or r.save_account37==save or r.progression_save61==save)
        and (not r.save_account68 or r.save_account68==save)
        and (not r.save_account37 or r.save_account37==save)
        and (not r.progression_save61 or r.progression_save61==save)
    local exact=CurioLedger.row_key107(key,r)
    local scope={owner=bound and exact and r.character_id or nil,
        store=(r.store=='credit' or r.store=='mark') and r.store or nil,
        offer=r.offer_id,fp=r.offer_fingerprint,ids={},families={},
        provenance122=bound and 'CURRENT_BINDING' or 'UNBOUND_STORE_JOURNAL',
        history124=not (touched and touched[key]),phase124=r.dispatch105 or 'UNPHASED'}
    local master,kind=CurioLedger.item109(registry,r.source_master68)
    local declared=(r.purchase_kind68=='curio' or r.purchase_kind68=='godroll') and r.purchase_kind68 or nil
    if master and declared and declared~=kind then master,kind=nil,nil
    elseif not master and (not r.source_master68 or not registry or not registry[r.source_master68]) then kind=declared end
    scope.kind=kind
    scope.master=master and r.source_master68 or nil
    scope.source_template=master and kind=='godroll' and master.weapon_template or nil
    scope.target_template=scope.source_template
    if master and kind=='godroll' and (not r.source_template68 or r.source_template68==master.weapon_template) then
        scope.families[master.parent_pattern]=true;scope.family_known=true
    end
    -- These are real plan participants, even when the offer itself cannot be recovered.
    scope.linked=r.prospective37==true or r.family37~=nil or r.source_template37~=nil or r.target_template37~=nil
        or r.old_keeper38~=nil or r.progression_old61~=nil or r.progression_link72~=nil
    local progression=r.progression_old61~=nil or r.progression_pattern61~=nil or r.progression_link72~=nil
        or r.progression_preparation61~=nil or r.progression_terminal94~=nil
    if scope.linked or progression then
        scope.target_template=r.target_template37 or r.progression_template61 or r.target_template68
        -- Linked work may change Mk. Do not infer the final target from its source.
    end
    local acquired=type(r.gear_ids)=='table' and next(r.gear_ids)~=nil
    local pre_acquisition=(r.status=='PURCHASE_PENDING' or r.status=='PURCHASE_UNCONFIRMED')
        and not acquired and not r.native_transaction_id and not r.progression_terminal94 and r.progression_settled61~=true
    scope.purchase_only124=not progression or pre_acquisition
    scope.track_linked=progression and not pre_acquisition
    scope.followup_cost=progression and not pre_acquisition and (r.progression_preparation61~=nil or r.prospective37==true)
    if progression and type(r.progression_pattern61)=='string' then
        if scope.family_known and not scope.families[r.progression_pattern61] then
            scope.family_known=false;scope.track_conflicting=true
        end
        scope.families[r.progression_pattern61]=true
        -- The explicit progression writer names the native track. A missing
        -- purchase master is not a missing progression track identity.
        scope.track_family=r.progression_pattern61
    end
    for _,id in ipairs(r.gear_ids or {}) do scope.ids[id]=true end
    scope.acquired_ids=acquired and r.status=='PURCHASE_ACK_UNCONFIRMED' and r.native_transaction_id~=nil
    if r.old_keeper38 then scope.ids[r.old_keeper38]=true end
    if r.progression_old61 then scope.ids[r.progression_old61]=true end
    local link=r.progression_link72
    if link then
        if link.keeper then scope.ids[link.keeper]=true end
        for _,step in ipairs(link.steps) do scope.ids[step.id]=true end
        for _,step in ipairs(link.fallbacks80 or {}) do scope.ids[step.id]=true end
    end
    scope.ack=bound and exact and master~=nil and r.policy_version==OFFER_POLICY_VERSION
        and unique_ack69(entry,key,r,save,false) or false
    if bound and exact and r.dispatch105=='ENTERED' and r.policy_version==OFFER_POLICY_VERSION then scope.wallet112=r.wallet112 end
    if scope.ack then scope.phase124='ACK' end
    scope.debit124=scope.store=='credit' and 'credits' or scope.store=='mark' and 'marks' or nil
    scope.outcome122=scope.ack and 'ACK_RECORDED' or 'UNKNOWN'
    scope.effects122=scope.track_linked and 'POSSIBLE_LINKED_PROGRESSION' or 'STORE_STAGE_GEAR_AND_TYPED_DEBIT'
    return scope
end

function CurioLedger.track_dependency122(entry,key,r,save,registry,touched,pattern,mastery,category)
    local scope,reason=CurioLedger.effect124(entry,key,r,save,registry,touched)
    if not scope then return {allowed=false,reason=reason,provenance122='UNQUALIFIED',outcome122='UNKNOWN',intersection122='UNKNOWN'} end
    local conflict=false
    if scope.track_linked then
        if scope.track_conflicting or not scope.track_family or not category then conflict=true
        elseif scope.track_family==pattern then conflict=true
        else
            local ok,mapped=pcall(mastery.get_pattern_id_to_category_id,scope.track_family)
            conflict=not ok or type(mapped)~='string' or mapped=='' or mapped==category
        end
    end
    return {allowed=not conflict,reason=conflict and 'linked_progression110' or nil,
        provenance122=scope.provenance122,outcome122=scope.outcome122,effects122=scope.effects122,
        intersection122=conflict and 'POSSIBLE_TRACK_EFFECT' or 'DISJOINT_NATIVE_TRACK'}
end

function CurioLedger.funded109(c,epoch)
    local f=c.funds109
    local wallet=f and f.wallet
    local price=c.offer and c.offer.price
    local front=c.offer and c.offer._store_front
    local now=exact_millis(server_time())
    local from,until_ms=offer_validity(c)
    local boundary=exact_millis(c._purchase_ledger_boundary_ms)
    if not now or not boundary or now>=boundary or not price or not front or not wallet or not wallet.balance
        or price.validFrom and not from or price.validTo and not until_ms
        or from and now<from or until_ms and now>=until_ms
        or f.store~=epoch.store or f.backend~=epoch.backend.interfaces.wallet or not f.backend
        or front.account_id~=epoch.account or front.character_id~=c.character_id
        or front.wallet_owner~=c.character_id and front.wallet_owner~=epoch.account
        or f.owner~=(wallet.owner or front.wallet_owner)
        or not (f.scope=='account' and f.owner==epoch.account or f.scope==c.character_id and f.owner==c.character_id)
        or type(f.sequence)~='number' or f.sequence<0 or f.sequence%1~=0 or wallet.lastTransactionId~=f.sequence
        or wallet.balance.type~=c.currency or f.amount~=wallet.balance.amount
        or type(f.amount)~='number' or type(c.price)~='number' or c.price~=c.price
        or c.price<=0 or c.price==math.huge or c.price%1~=0 or f.amount<c.price
        or not f.transaction or offer_transaction_fingerprint(c)~=f.transaction then return false end
    return true
end
-- Returns a reason or nil. Only the exact row already verified by the local
-- PREPARED/ENTERED protocol can be omitted from its own conflict set.
function CurioLedger.resource109(mod,op,c,epoch,own,final)
    local safety=safety_module42(mod)
    local entry,known,_,save,account,root=safety.journal_status42(mod)
    if not known or type(entry.offer_receipts)~='table' then return 'RESOURCE_JOURNAL_UNKNOWN109' end
    if own then
        local w=type(c)=='table' and c._receipt_witness84
        local work=CurioLedger.local_state105(mod)
        local expected=w and (w.entered or w.prepared)
        if not w or not work or work[account]~=w or w.key~=own or w.account~=account or w.save~=save
            or not expected or not CurioLedger.current_witness105(w)
            or not safety.same105(entry.offer_receipts[own],expected) then return 'OWN_ROW_AUTHORITY110' end
    end
    local scoped=epoch~=nil
    for key,r in pairs(entry.offer_receipts) do
        if receipt_protected(r) and key~=own then scoped=true;break end
    end
    if not scoped then return nil end
    if not session_receipts84(mod) or not safety.rotation_persisted105(mod,root)
        or not CurioLedger.live109(mod,epoch) or epoch.account~=account or epoch.saved~=save then
        return 'RESOURCE_EPOCH_OR_STORAGE109'
    end
    local registry=MasterItems.get_cached()
    local owner,item,kind,id,keeper
    if op=='BUY' then
        owner=c.character_id
        item,kind=CurioLedger.item109(registry,c.offer and c.offer.description and c.offer.description.id)
        if not item or kind~=c.kind or c.owner109~=owner then return 'NATIVE_OFFER_IDENTITY109' end
        if c.progression_old61 or c.progression_link72 or c.progression_preparation61 then
            -- Paid linked acquisitions still require their existing selected
            -- continuation and quote; never disguise one as a direct purchase.
            return 'LINKED_PURCHASE_PLAN_REQUIRED109'
        end
        if c.currency~=(store_kind(c)=='mark' and 'marks' or 'credits') then return 'NATIVE_OFFER_CURRENCY109' end
        if not offer_transaction_fingerprint(c) then return 'NATIVE_OFFER_TRANSACTION_UNKNOWN109' end
        if kind=='godroll' then
            if c.weapon_template~=item.weapon_template or not c.store_item
                or c.store_item.parent_pattern~=item.parent_pattern or c.weapon_family~=(item.weapon_template:gsub('_m%d+$','')) then
                return 'NATIVE_OFFER_WEAPON_IDENTITY109' end
            local target=c.replacement_target_template or item.weapon_template
            if target~=item.weapon_template or c.source_strict37==false then
                local policy=mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_store')
                if c.projected_target37~=true or not policy.prospective_target37(c,target) then return 'NATIVE_PROJECTED_MK_UNKNOWN109' end
            end
        end
        keeper=c.replacement_target_gear_id
        if final and (not c.collection_verified110 or not CurioLedger.funded109(c,epoch)) then
            return 'NATIVE_WALLET_OR_COLLECTION110'
        end
        if keeper and (kind~='godroll' or c.acquisition_reason~='smart_replacement'
            or type(keeper)~='string' or type(c.replacement_target_template)~='string'
            or type(c.replacement_evaluation)~='table' or c.replacement_evaluation.ok~=true
            or final and c.keeper_verified110~=keeper) then return 'REPLACEMENT_KEEPER_UNKNOWN110' end
    elseif op=='SELL' or op=='XP' or op=='MARK' then
        owner=c.characterId
        id=c.uuid
        item,kind=CurioLedger.item109(registry,type(c.masterDataInstance)=='table' and c.masterDataInstance.id)
        if not item or type(id)~='string' or id=='' or (op=='XP' or op=='MARK') and kind~='godroll'
            or c.characterId and c.character_id and c.characterId~=c.character_id then return 'GEAR_MASTER_UNKNOWN109' end
    else return 'UNSCOPED_MUTATION109' end
    if type(owner)~='string' or owner=='' then return 'GEAR_OWNER_UNKNOWN109' end
    for key,r in pairs(entry.offer_receipts) do
        if receipt_protected(r) and key~=own then
            local session=session_receipts84(mod)
            local scope,why=CurioLedger.effect124(entry,key,r,save,registry,session and session[account])
            if not scope then return why end
            if op=='BUY' then
                if c.offer_id==scope.offer or offer_fingerprint(c)==scope.fp then return 'REPLAY_TARGET109' end
                -- Native BackendManager retries requests and the native ACK
                -- carries the actual debit. A quote/sequence cannot bound an
                -- old ambiguous debit. Exact typed wallet identity can, however,
                -- establish disjoint wallet resources after fresh qualification.
                if not scope.ack and (not scope.store or scope.store==store_kind(c)) then
                    local w=scope.wallet112
                    local exact=w and w.currency==c.currency and (w.scope=='account' and w.owner==account
                        or w.scope==scope.owner and w.owner==scope.owner)
                    if not exact then return 'PAID_PURCHASE_ACCOUNT_SCOPE_UNRESOLVED112' end
                    if final then
                        local f=c.funds109
                        if not f or f.owner==w.owner then return 'PAID_WALLET_EXPOSURE_UNBOUNDED112' end
                    end
                end
            end
            if (id and scope.ids[id]) or (keeper and scope.ids[keeper]) then return 'EXACT_PARTICIPANT110' end
            local possible_kind=not scope.kind or scope.kind==kind
            local possible_owner=not scope.owner or scope.owner==owner
            local possible_family=kind=='curio' or not scope.family_known or scope.families[item.parent_pattern]
            if op=='BUY' then
                -- A store receipt records a creation/debit, not a reservation
                -- of every Mk in its family. Exact offer replay, debit exposure
                -- and known participant UUIDs were checked above. A linked
                -- continuation can reserve a target; an ordinary old purchase
                -- can only compete for its identified native target. Current
                -- collection revalidation, not receipt age, proves new demand.
                if possible_kind and possible_owner and possible_family then
                    local target=c.replacement_target_template or item.weapon_template
                    local exact_target=kind=='godroll' and scope.target_template~=nil and scope.target_template==target
                        or kind=='curio' and scope.master~=nil and scope.master==item.name
                    local visible=scope.owner and scope.acquired_ids and c.collection110 and type(c.collection110.gear)=='table'
                    if visible then
                        for _,uuid in ipairs(r.gear_ids) do
                            local row=c.collection110.gear[uuid]
                            local master_id=row and type(row.masterDataInstance)=='table' and row.masterDataInstance.id
                            if not row or row.uuid~=uuid or row.characterId~=scope.owner or master_id~=scope.master then visible=false;break end
                        end
                    end
                    if scope.linked and (not scope.target_template or kind=='curio' or exact_target)
                        or not scope.master or exact_target and not visible then return 'POSSIBLE_KEEPER_OR_PARTICIPANT109' end
                end
            elseif possible_kind and possible_owner and possible_family then
                -- The actual store call creates gear; it does not delete or
                -- modify a different existing UUID. Known acquired IDs and
                -- actual plan participants were checked above. If the new UUID
                -- is unknown, the original master can bound possible identity.
                local possible_acquired=not scope.acquired_ids and (not scope.master or scope.master==item.name)
                if possible_acquired or scope.track_linked then return 'POSSIBLE_KEEPER_OR_PARTICIPANT109' end
            end
            if op=='XP' and scope.track_linked then
                local ok,api=pcall(require,'scripts/utilities/mastery')
                local a,category,b,other
                if ok and api and scope.track_family and not scope.track_conflicting then
                    a,category=pcall(api.get_pattern_id_to_category_id,item.parent_pattern)
                    b,other=pcall(api.get_pattern_id_to_category_id,scope.track_family)
                end
                if not a or not b or type(category)~='string' or type(other)~='string' or category==other then
                    return 'POSSIBLE_TRACK_EFFECT'
                end
            end
        end
    end
    if not CurioLedger.live109(mod,epoch) then return 'RESOURCE_CHANGED109' end
end
-- Only for an exact, existing Curio. No acquisition, disposal or replay
-- authority. This is called on both sides of the durable rarity intent.
function CurioLedger.rarity_dependency124(mod,id,proof)
    local epoch=proof and proof.epoch
    if not epoch or not CurioLedger.live109(mod,epoch) or proof.id~=id
        or not proof.owner or not proof.profile or proof.profile.character_id~=proof.owner
        or not proof.totals then return 'RARITY_SCOPE_OR_REFERENCE124' end
    local safety=safety_module42(mod)
    local entry,known,_,save,account,root=safety.journal_status42(mod)
    local session=session_receipts84(mod)
    if not known or not session or save~=epoch.saved or account~=epoch.account
        or not safety.rotation_persisted105(mod,root) then return 'RARITY_STORAGE124' end
    if type(entry.offer_receipts)~='table' then return 'RARITY_STORAGE124' end
    for key,r in pairs(entry.offer_receipts) do
        if receipt_protected(r) then
            local e,why=CurioLedger.effect124(entry,key,r,save,epoch.registry,session[account])
            if not e then return why end
            if e.ids[id] then return 'CRAFT_PARTICIPANT124' end
            if proof.pattern and e.track_linked and (e.track_conflicting or not e.track_family
                or e.track_family==proof.pattern) then return 'CRAFT_LINKED_TRACK124' end
            if not e.ack then
                local w=e.wallet112
                -- This journal's native store writers spend credits or marks,
                -- not crafting materials. Unknown store => both possible.
                -- Keep an actual common wallet exposure, not a global hold.
                local overlap=e.debit124 and (proof.totals[e.debit124] or 0)>0
                    or not e.debit124 and ((proof.totals.credits or 0)>0 or (proof.totals.marks or 0)>0)
                if overlap and not (w and w.currency==e.debit124
                    and w.scope==e.owner and w.owner==e.owner and w.owner~=account
                    and proof.wallet_scope and type(proof.wallet_scope[e.debit124])=='string'
                    and proof.wallet_scope[e.debit124]~=''
                    and proof.wallet_scope[e.debit124]~=w.owner) then
                    return 'RARITY_WALLET_EXPOSURE124:'..tostring(e.debit124 or 'STORE_CURRENCY_UNKNOWN')
                end
            end
            if e.followup_cost and ((proof.totals.credits or 0)>0 or (proof.totals.plasteel or 0)>0 or (proof.totals.diamantine or 0)>0) then
                return 'RARITY_FOLLOWUP_COST_UNKNOWN124'
            end
        end
    end
    if not CurioLedger.live109(mod,epoch) then return 'RARITY_EPOCH124' end
end

function CurioLedger.spend_blocker105(mod,candidate,final)
    if CurioLedger.storage_blocked105(mod) then return 'PURCHASE_LOCAL_STORAGE_HELD105' end
    local observation=CurioLedger.receipt_observation84(mod)
    if not observation then return 'PURCHASE_JOURNAL_UNKNOWN105' end
    if candidate then
        if candidate.frontier109 and not CurioLedger.live109(mod,candidate.frontier109) then return 'STALE_QUOTE109' end
        if observation.count>0 then return CurioLedger.resource109(mod,'BUY',candidate,candidate.frontier109,nil,final) end
    end
end
function CurioLedger.native_claim_quarantine84(mod,observation,fresh85)
    if not observation or observation.unbound==0 or not observation.quarantine
        or CurioLedger.receipt_observation84(mod)~=observation then return false end
    if fresh85 then return CurioLedger.current_durable_observation85(mod,observation) end
    local raw=observation84[1]
    if not raw then return false end
    -- Full durable equality once per exact private journal root. The track
    -- lane does not change this receipt or infer any purchase outcome.
    local now=Application.time_since_launch()
    if observation.durable~=true and (not observation.durable_retry84 or now>=observation.durable_retry84) then
        observation.durable=durable84(mod,raw);observation.durable_retry84=now+5
    end
    return observation.durable==true
end
function CurioLedger.pending68(mod,allow_restored84)
    local safety=safety_module42(mod)
    if not safety then return nil end
    local entry,known,why,save_account,account,history=safety.journal_status42(mod)
    if known~=true then return nil,why end
    local restored=allow_restored84==true and durable84(mod,history)
    local rows,unknown={},0
    for key,r in pairs(entry.offer_receipts or {}) do
        if receipt_protected(r) then
            local bound=unique_ack69(entry,key,r,save_account,restored)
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
function CurioLedger.sale_candidate108(mod,owner,observed)
    local safety=safety_module42(mod)
    if not safety or type(owner)~='string' or owner=='' then return nil end
    return safety.direct_ack108(mod,owner,observed)
end
function CurioLedger.read_sale108(mod,observed,sale,current)
    local safety=safety_module42(mod)
    local backend=Managers.backend
    local api=backend.interfaces.gear
    local revision=mod._bi_economic_revision53 or 0
    local function separate()
        if not current() or Managers.backend~=backend or backend.interfaces.gear~=api
            or (mod._bi_economic_revision53 or 0)~=revision or not observed.quarantine
            or not CurioLedger.current_durable_observation85(mod,observed) then return false end
        local entry,known,_,saved,account=safety.journal_status42(mod)
        if not known or saved~=observed.save or account~=observed.account then return false end
        for _,r in pairs(entry.offer_receipts) do
            if r.progression_old61==sale.id or r.old_keeper38==sale.id or r.progression_link72
                and safety.linked_contains72(r.progression_link72,sale.id) then return false end
            for _,id in ipairs(r.gear_ids or {}) do if id==sale.id then return false end end
            if receipt_protected(r) and (r.dispatch105 or r.progression_old61 or r.prospective37
                or not r.source_master68 or r.source_master68==sale.row.master58) then return false end
        end
        return true
    end
    if not separate() or type(api.fetch)~='function' then return Promise.resolved({reason='SALE_SCOPE_HELD108'}) end
    -- Read all pages on the pinned backend interface, without canceling a
    -- shared GearService producer. Only exact previously acknowledged sales.
    return api:fetch():next(function(source)
        if not separate() then return {reason='DIRECT_SALE_READBACK_HELD108'} end
        return safety.finish_direct108(mod,sale,source,separate):next(function(done)
            if done then return {sale108=true,reason='DIRECT_SALE_LOCAL_RECOVERY108'} end
            return {reason='DIRECT_SALE_READBACK_HELD108'}
        end)
    end)
end

-- Fresh wallet readback for the exact typed purchase debit. The native ACK
-- and UUID establish attribution; a current balance alone never does.
-- Legacy untyped receipts retain their original ACK/gear recovery contract.
function CurioLedger.read_purchase_wallet118(mod,receipt,current)
    local f=receipt and receipt.wallet112
    local function outcome(ok,reason) return {ok=ok,reason=reason} end
    if f==nil then return Promise.resolved(outcome(true,'LEGACY_NO_TYPED_WALLET118')) end
    if type(f)~='table' then return Promise.resolved(outcome(false,'PURCHASE_WALLET_CONTEXT_UNKNOWN118')) end
    local saved,account,backend,save,auth=CurioLedger.native85.account_scope85()
    local env=rawget(_G,'BACKEND_ENV')
    local store=Managers and Managers.data_service and Managers.data_service.store
    local api=backend and backend.interfaces and backend.interfaces.wallet
    local owner=receipt.character_id
    local function valid()
        local d,a,b,s,g=CurioLedger.native85.account_scope85()
        return current() and saved~=nil and account~=nil and d==saved and a==account and b==backend and s==save and g==auth
            and rawget(_G,'BACKEND_ENV')==env and Managers.data_service and Managers.data_service.store==store
            and backend.interfaces and backend.interfaces.wallet==api and receipt.save_account68==saved
            and (f.scope=='account' and f.owner==account or f.scope==owner and f.owner==owner)
    end
    local function integer(v) return type(v)=='number' and v==v and v>=0 and v<=9007199254740991 and v%1==0 end
    if not valid() or f.version~=1 or not integer(f.sequence) or not integer(f.quote)
        or f.currency~=(receipt.store=='mark' and 'marks' or receipt.store=='credit' and 'credits' or '')
        or type(owner)~='string' or not store or not api or type(store.invalidate_wallets_cache)~='function'
        or type(store.account_wallets)~='function' or type(api.character_wallets)~='function' then
        return Promise.resolved(outcome(false,'PURCHASE_WALLET_CONTEXT_UNKNOWN118'))
    end
    local function collect(rows,expected)
        if type(rows)~='table' then return false end
        local found,count=nil,0
        for k,r in pairs(rows) do
            count=count+1
            if type(k)~='number' or k%1~=0 or k<1 or k>#rows or type(r)~='table'
                or type(r.balance)~='table' or type(r.balance.type)~='string' then return false end
            if r.balance.type==f.currency then
                if found or r.owner~=nil and r.owner~=expected or not integer(r.balance.amount)
                    or not integer(r.lastTransactionId) then return false end
                found=r
            end
        end
        return count==#rows,found
    end
    local function read(fn,obj,...)
        local ok,p=pcall(fn,obj,...)
        if not ok or not p or type(p.next)~='function' then return Promise.rejected('PURCHASE_WALLET_PORT_FAILED118') end
        return p
    end
    if not pcall(store.invalidate_wallets_cache,store) or not valid() then
        return Promise.resolved(outcome(false,'PURCHASE_WALLET_REFRESH_FAILED118'))
    end
    return read(store.account_wallets,store,true):next(function(a)
        if not valid() then return outcome(false,'PURCHASE_WALLET_CONTEXT_CHANGED118') end
        local ok,ar=collect(a,account)
        if not ok then return outcome(false,'PURCHASE_WALLET_ACCOUNT_UNQUALIFIED118') end
        return read(api.character_wallets,api,owner):next(function(c)
            if not valid() then return outcome(false,'PURCHASE_WALLET_CONTEXT_CHANGED118') end
            local good,cr=collect(c,owner)
            if not good then return outcome(false,'PURCHASE_WALLET_CHARACTER_UNQUALIFIED118') end
            -- Fresh financial authority must be unambiguous in the same
            -- currency across scopes, just as in the owner-wallet preflight.
            if ar and cr then return outcome(false,'PURCHASE_WALLET_SCOPE_OR_SEQUENCE_CHANGED118') end
            local scope=ar and 'account' or cr and owner
            local row=ar or cr
            if scope~=f.scope or not row or row.lastTransactionId<f.sequence then
                return outcome(false,'PURCHASE_WALLET_SCOPE_OR_SEQUENCE_CHANGED118')
            end
            if type(mod.info)=='function' then pcall(mod.info,mod,'PURCHASE_WALLET118 currency=%s scope=%s balance=%s sequence=%s',
                f.currency,scope,tostring(row.balance.amount),tostring(row.lastTransactionId)) end
            return outcome(true,'PURCHASE_WALLET_CURRENT118')
        end)
    end):catch(function() return outcome(false,'PURCHASE_WALLET_READ_FAILED118') end)
end

function CurioLedger.recover_acknowledged68(mod,state,selected,current)
    local safety=safety_module42(mod)
    if not safety then return Promise.resolved({reason='JOURNAL_VALIDATOR_UNAVAILABLE'}) end
    local entry,known,_,save_account,account,history=safety.journal_status42(mod)
    local r=known and selected and entry.offer_receipts[selected.key]
    local backend=Managers and Managers.backend
    local api=backend and backend.interfaces and backend.interfaces.gear
    local restored=r and not unique_ack69(entry,selected.key,r,save_account)
        and unique_ack69(entry,selected.key,r,save_account,true) and durable84(mod,history)
    if not r or not safety.same105(r,selected.row) or not durable84(mod,history)
        or r.dispatch105 and (r.dispatch105~='ENTERED' or not CurioLedger.row_key107(selected.key,r))
        or not unique_ack69(entry,selected.key,r,save_account,restored) or not current() or not api or type(api.fetch_by_id)~='function' then
        return Promise.resolved({reason='ACK_IDENTITY_UNVERIFIED68'})
    end
    if r.status=='PURCHASE_UNCONFIRMED' and not r.native_transaction_id and not durable84(mod,history) then
        return Promise.resolved({reason='ACK_LEGACY_DURABILITY_UNKNOWN84'})
    end
    local witness=fingerprint_text(r)
    local gear_service=Managers and Managers.data_service and Managers.data_service.gear
    local function scope_current84()
        return current() and Managers.backend==backend and Managers.backend.interfaces.gear==api
            and Managers.data_service and Managers.data_service.gear==gear_service
    end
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
            if not valid or not scope_current84() then return false end
            return api:fetch_by_id(account,gear_id):next(function(raw)
                if not scope_current84() or type(raw)~='table' or raw.uuid~=gear_id
                    or raw.gear_id~=nil and raw.gear_id~=gear_id or raw.gearId~=nil and raw.gearId~=gear_id
                    or raw.characterId~=nil and raw.character_id~=nil and raw.characterId~=raw.character_id
                    or tostring(raw.characterId or raw.character_id or '')~=r.character_id then return false end
                local ok,item=pcall(MasterItems.get_item_instance,table.clone_instance(raw),gear_id)
                if not ok or type(item)~='table' then return false end
                local master=type(raw.masterDataInstance)=='table' and raw.masterDataInstance.id
                if type(master)~='string' or master=='' or r.source_master68 and master~=r.source_master68 then return false end
                local present,registry=pcall(MasterItems.get_cached)
                local found=present and type(registry)=='table'
                local definition=found and rawget(registry,master)
                if not found or type(definition)~='table' or definition.name~=master or definition.item_type~=item.item_type then return false end
                local source=r.source_template68 or r.source_template37
                local target=r.target_template68 or r.target_template37
                if item.item_type=='GADGET' then
                    return r.purchase_kind68=='curio' and r.source_master68==master and not r.prospective37
                        and not r.progression_old61 and not r.family37 and not r.source_template37 and not r.target_template37
                        and (not source or source=='N/A_CURIO') and (not target or target=='N/A_CURIO')
                end
                local mark=item.weapon_template or item.weapon_progression_template
                local family=definition.parent_pattern
                if r.purchase_kind68~='godroll' or not r.source_master68 or type(source)~='string'
                    or item.item_type~='WEAPON_MELEE' and item.item_type~='WEAPON_RANGED'
                    or definition.weapon_template~=source or mark~=source and (not target or mark~=target)
                    or type(family)~='string' or family=='' or item.parent_pattern~=family
                    or r.family37 and r.family37~=family or r.progression_pattern61 and r.progression_pattern61~=family then return false end
                return true
            end,function() return false end)
        end)
    end
    return chain:next(function(valid)
        if not valid or not scope_current84() then return {reason='ACK_EXACT_GEAR_READBACK_PENDING68'} end
        return CurioLedger.read_purchase_wallet118(mod,r,scope_current84):next(function(wallet_result)
        if not scope_current84() then return {reason='PURCHASE_WALLET_CONTEXT_CHANGED118'} end
        if not wallet_result or wallet_result.ok~=true then
            return {reason=wallet_result and wallet_result.reason or 'ACK_WALLET_PENDING118'} end
        local live,ok,_,live_save,live_account,root=safety.journal_status42(mod)
        local actual=ok and live.offer_receipts[selected.key]
        if not actual or live_save~=save_account or live_account~=account or not safety.same105(actual,r) or fingerprint_text(actual)~=witness
            or not unique_ack69(live,selected.key,actual,live_save,restored)
            or restored and not durable84(mod,root) then
            return {reason='ACK_RECEIPT_CONTEXT_CHANGED68'}
        end
        local function copy(t)local v={};for k,x in pairs(t) do v[k]=x end;return v end
        local next_root=copy(root);next_root.accounts=copy(root.accounts)
        local next_entry=copy(live);next_root.accounts[account]=next_entry
        next_entry.offer_receipts=copy(live.offer_receipts)
        local settled=copy(actual);settled.status='PURCHASE_SETTLED';settled.reason=r.wallet112 and 'ACK_EXACT_GEAR_WALLET_READBACK118' or 'ACK_EXACT_OWNER_GEAR_READBACK68'
        next_entry.offer_receipts[selected.key]=settled
        if not write_admitted42(mod) or not durable84(mod,root) then return {reason='ACK_TERMINAL_PREIMAGE_UNKNOWN94'} end
        local attempt94=CurioLedger.prepare_receipt_transition94(mod,account,selected.key,settled)
        if not attempt94 then return {reason='ACK_TERMINAL_PREIMAGE_UNKNOWN94'} end
        if not persist_checked42(mod,next_root) then state.rotation_history=nil;return {reason='ACK_RECEIPT_PERSIST_FAILED68'} end
        if not safety.rotation_flush105(mod,next_root) then
            -- Retain the exact attempted row. A failed observation is not
            -- authority to restore a whole previous purchase journal.
            state.rotation_history=nil
            return {reason='ACK_RECEIPT_DURABILITY_UNVERIFIED68'}
        end
        if not CurioLedger.finish_receipt_transition94(mod,attempt94) then
            state.rotation_history=nil;return {reason='ACK_TERMINAL_READBACK_UNKNOWN94'} end
        state.rotation_history=nil
        local session=session_receipts84(mod)
        if session and session[account] and session[account][selected.key]==r.intent then
            session[account][selected.key]=nil;session._revision84=(session._revision84 or 0)+1
        end
        mod._bi_economic_revision53=(mod._bi_economic_revision53 or 0)+1
        return {reason=r.wallet112 and 'ACK_EXACT_GEAR_WALLET_READBACK118' or 'ACK_EXACT_OWNER_GEAR_READBACK68',confirmed=true,owner=r.character_id,gear_count=#r.gear_ids}
        end)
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
    if not entry then return nil end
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
