-- Curio rotation ledger. Sanitizes persisted history and bounded pending reports,
-- retains receipt evidence and receives live acquisition state explicitly.
local CurioLedger = {}
local dependencies = {}

local STORE_ROTATION_GRACE_MS = 5000
local STORE_ROTATION_HOUR_MS = 60 * 60 * 1000
local MAX_STORE_ROTATION_AHEAD_MS = 2 * STORE_ROTATION_HOUR_MS
local MAX_PENDING_REPORT_ITEMS = 8
local MAX_PENDING_REPORTS = 8
local MAX_PENDING_REPORT_TEXT_LENGTH = 96
local MAX_PENDING_REPORT_ID_LENGTH = 64
local ROTATION_HISTORY_SETTING_ID = "_automatic_curio_rotation_history"
local ROTATION_HISTORY_SCHEMA_VERSION = 4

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
	local label_id = bounded_report_text(source.label_id, MAX_PENDING_REPORT_TEXT_LENGTH)
	local currency

	if source.currency == "credits" or source.currency == "marks" then
		currency = source.currency
	end
	local primary_value = tonumber(source.primary_value)
	local item_level = tonumber(source.item_level)
	local price = tonumber(source.price)

	if label_id == "" or not currency or not primary_value or not item_level or not price then
		return
	end

	return {
		character_id = character_id,
		character_name = character_name,
		class_name = class_name,
		item_level = math.max(0, math.floor(item_level + 0.5)),
		label_id = label_id,
        weapon_name=source.weapon_name and bounded_report_text(source.weapon_name,96),
		primary_value = primary_value,
		price = math.max(0, math.floor(price + 0.5)),
		unit = bounded_report_text(source.unit, 16),
		currency = currency,
	}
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

local PERSISTED_MS_FIELDS = {"next_refresh_at_ms", "last_successful_scan_at_ms", "last_used_at_ms"}

local function ms_string(value)
	value = tonumber(value)

	return value and string.format("%.0f", value) or nil
end

local function shallow_copy(source)
	local copy = {}

	for key, value in pairs(source) do
		copy[key] = value
	end

	return copy
end

-- The engine's settings store does not round-trip millisecond timestamps
-- (~1.8e12, above 32 bits): user_settings.config keeps ~6 significant digits, so the saved
-- boundary differed from the written one and every purchase failed closed.
-- Persist them as exact decimal strings; every reader already tonumber()s them.
local function persistable_rotation_history(history)
	local accounts = {}

	for key, entry in pairs(type(history) == "table" and type(history.accounts) == "table" and history.accounts or {}) do
		if type(entry) == "table" then
			local copy = shallow_copy(entry)
			copy.offer_receipts = nil -- historical rows are never copied on a boundary update

			for index = 1, #PERSISTED_MS_FIELDS do
				local field = PERSISTED_MS_FIELDS[index]
				copy[field] = ms_string(entry[field])
			end

			local reports = {}

			for index, report in ipairs(type(entry.pending_reports) == "table" and entry.pending_reports or {}) do
				reports[index] = type(report) == "table" and shallow_copy(report) or report

				if type(report) == "table" then
					reports[index].created_at_ms = ms_string(report.created_at_ms)
				end
			end

			copy.pending_reports = reports
			accounts[key] = copy
		end
	end

	return {
		schema_version = history and history.schema_version or ROTATION_HISTORY_SCHEMA_VERSION,
		accounts = accounts,
	}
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

			if account.next_refresh_at_ms or account.last_successful_scan_at_ms or account.last_used_at_ms or #account.pending_reports > 0 then
				result.accounts[tostring(key)] = account
			end
		end
	end

	return result
end

local Safety = {}
local function identity(v) return type(v)=="string" and v~="" end
local function copy_map(v)
    local result={}
    for k,item in pairs(v or {}) do result[k]=item end
    return result
end
local rotation_key105='_automatic_curio_rotation_history'
local rotation_codec105='BI_ROTATION_TYPED_V1'
local rotation_bytes105=8*1024*1024
function Safety.same105(a,b)
    if a==b then return true end
    if type(a)~=type(b) then return false end
    if type(a)=='table' then return table.equals(a,b) end
    return a==b
end
-- Keep a yielding codec outside pcall on Lua 5.1. The buyer's reader
-- owns the frame budget. A codec error belongs to this value only.
local function codec_call(tick,fn)
    if type(tick)~="function" then return pcall(fn) end
    local thread=coroutine.create(fn)
    while true do
        local ok,value=coroutine.resume(thread)
        if not ok or coroutine.status(thread)=="dead" then return ok,value end
        tick()
    end
end
local function codec_reason(prefix,err)
    return prefix..":"..(tostring(err):match("([A-Z_]+)$") or "CODEC_ERROR")
end
local row_codec136='BI_ROTATION_TYPED_V2'
local function part136(text,tick)
    return Safety.rotation_decode105({codec105=rotation_codec105,payload105=text},tick)
end
-- V2 stored each receipt separately. Its first sorted field identifies
-- the account even if an unrelated row uses an unsupported value type.
local function unit_identity(text)
    if type(text)~="string" then return end
    local function atom(pos)
        local digits,first=text:match("^S([1-9]%d*):()",pos)
        if not first or #digits>4 or tonumber(digits)>4096 then return end
        local last=first+tonumber(digits)
        if last>#text+1 then return end
        local value=text:sub(first,last-1)
        local decoded=value:gsub("%%(%x%x)",function(h) return string.char(tonumber(h,16)) end)
        if decoded:gsub("[^A-Za-z0-9_./%-]",function(c) return string.format("%%%02X",c:byte()) end)==value then
            return decoded,last
        end
    end
    local start=text:match("^T3:S7:account()")
    if not start then return end
    local owner,pos=atom(start)
    if not owner or text:sub(pos,pos+5)~="S3:key" then return end
    local key,after=atom(pos+6)
    if key and text:sub(after,after+5)=="S3:row" then return owner,key end
    return owner
end
function Safety.rotation_decode105(raw,tick,active)
    if raw==nil then return true,nil end
    if type(raw)~='table' then return false,nil,'ROTATION_STORAGE_TYPE105' end
    if raw.codec105==nil and raw.payload105==nil then return true,raw end
    if raw.codec105==row_codec136 then
        local ok,root=part136(raw.payload105,tick)
        local count,revision
        if type(raw.version105)=='string' then count,revision=raw.version105:match('^(%d+)_(%d+)$') end
        count,revision=tonumber(count),tonumber(revision)
        if not ok or not root or type(root.accounts)~='table' or not count or not revision then
            return false,nil,'ROTATION_CODEC_HEADER105'
        end
        local n,opaque=0,0
        for account,entry in pairs(root.accounts) do
            if type(entry)~='table' or entry.offer_receipts~=nil and
                (type(entry.offer_receipts)~='table' or next(entry.offer_receipts)) then return false,nil,'INVALID_SCHEMA' end
        end
        for field,text in pairs(raw) do
            if field~='codec105' and field~='version105' and field~='payload105' then
                local index=type(field)=='string' and tonumber(field:match('^r([1-9]%d*)$'))
                if not index or index>count then return false,nil,'ROTATION_CODEC_FIELDS105' end
                local owner,known_key=unit_identity(text)
                if active and owner and owner~=active and root.accounts[owner] then
                    if tick then tick() end
                else
                    local valid,unit=part136(text,tick)
                    local entry=valid and unit and root.accounts[unit.account]
                    if not entry or not entry.offer_receipts or not identity(unit.key) or type(unit.row)~="table"
                        or entry.offer_receipts[unit.key] then
                        local account=owner and root.accounts[owner]
                        if owner==active and known_key and account and account.offer_receipts and not account.offer_receipts[known_key] then
                            -- In-memory conflict only. The original bytes remain authoritative.
                            account.offer_receipts[known_key]={}
                        else
                            opaque=opaque+1
                        end
                    else
                        entry.offer_receipts[unit.key]=unit.row
                    end
                end
                n=n+1
            end
        end
        if n~=count then return false,nil,'RECEIPT_MAP_MISSING' end
        return true,root,nil,opaque
    end
    if raw.codec105~=rotation_codec105 or type(raw.payload105)~='string'
        or #raw.payload105>rotation_bytes105 then return false,nil,'ROTATION_CODEC_HEADER105' end
    for k in pairs(raw) do if k~='codec105' and k~='payload105' then return false,nil,'ROTATION_CODEC_FIELDS105' end end
    local ok,root=codec_call(tick,function()
        local text,pos,nodes=raw.payload105,1,0
        local function count()
            local stop=text:find(':',pos,true)
            if not stop or stop-pos>8 or stop==pos then error('LENGTH') end
            local digits=text:sub(pos,stop-1)
            if not digits:match('^%d+$') or #digits>1 and digits:sub(1,1)=='0' then error('LENGTH') end
            pos=stop+1;return tonumber(digits)
        end
        local function value(depth)
            if type(tick)=="function" and nodes%64==0 then coroutine.yield() end
            nodes=nodes+1;if depth>24 or nodes>300000 or pos>#text then error('BOUND') end
            local tag=text:sub(pos,pos);pos=pos+1
            if tag=='B' then
                local bit=text:sub(pos,pos);pos=pos+1
                if bit~='0' and bit~='1' then error('BOOLEAN') end
                return bit=='1'
            elseif tag=='T' then
                local n=count();if n>300000 or n*2>300000-nodes then error('BOUND') end
                local result={}
                for _=1,n do
                    local k=value(depth+1)
                    if type(k)~='string' and type(k)~='number' or result[k]~=nil then error('KEY') end
                    result[k]=value(depth+1)
                end
                return result
            elseif tag=='S' or tag=='N' then
                local n=count();if n>#text-pos+1 then error('LENGTH') end
                local field=text:sub(pos,pos+n-1);pos=pos+n
                if tag=='N' then
                    local v=tonumber(field)
                    if not v or v~=v or v==math.huge or v==-math.huge or string.format('%.17g',v)~=field then error('NUMBER') end
                    return v
                end
                local remainder=field:gsub('%%[0-9A-F][0-9A-F]','')
                if remainder:find('[^A-Za-z0-9_./%-]') then error('STRING') end
                local decoded=field:gsub('%%([0-9A-F][0-9A-F])',function(h)return string.char(tonumber(h,16)) end)
                -- Reject noncanonical escaping; no alternate wire spelling.
                if (decoded:gsub('[^A-Za-z0-9_./%-]',function(c)return string.format('%%%02X',string.byte(c)) end))~=field then error('STRING') end
                return decoded
            end
            error('TAG')
        end
        local result=value(0)
        if type(result)~='table' or pos~=#text+1 then error('TRAILING') end
        return result
    end)
    if ok then return true,root end
    return false,nil,codec_reason('ROTATION_CODEC_DECODE_FAILED105',root)
end
local function local_setting(mod)
    local dmf=get_mod('DMF')
    if not dmf or type(dmf._get_setting_value)~='function' then return false end
    return pcall(dmf._get_setting_value,mod:get_name(),rotation_key105)
end
local function disk(mod)
    return pcall(Application.user_setting,'mods_settings',mod:get_name(),rotation_key105)
end
local closed={PURCHASE_REJECTED_NATIVE=true,LOCAL_ABORTED=true,PURCHASE_NOT_DISPATCHED=true}
local function index_receipt(m,key,row,original_key)
    -- Historical fields are aliases for lookup only. Never rewrite a
    -- historical status, evidence, wallet binding or participant list.
    local view=type(row)=="table" and copy_map(row) or {}
    local owner,shop,offer
    if identity(original_key) then owner,shop,offer=original_key:match("^([^|]+)|([^|]+)|R%d+|(.+)$") end
    if not owner and identity(original_key) then
        local kind,who,id=original_key:match("^([^|]+)|([^|]+)|([^|]+)|%d+$")
        if kind=="mark" or kind=="credit" or kind=="credit_goods" then owner,shop,offer=who,kind,id end
    end
    view.character_id=view.character_id or view.characterId or owner
    view.store=view.store or view.store_kind or shop
    view.offer_id=view.offer_id or view.offerId or offer
    view.purchase_kind68=view.purchase_kind68 or view.kind
    if view.offer_id then
        local id=tostring(view.offer_id)
        m.offers[id]=m.offers[id] or {}
        m.offers[id][key]=view
    end
    local ids=type(view.gear_ids)=="table" and view.gear_ids or {}
    if not identity(view.status) then m.unreadable=(m.unreadable or 0)+1 end
    if view.status~="PURCHASE_SETTLED" and not closed[view.status] then
        m.open[key]=view
    elseif view.status=="PURCHASE_SETTLED" then
        for _,id in pairs(ids) do
            if identity(id) then
                if view.purchase_kind68=="fodder" then m.prepared[id]=view end
                if view.target_template68 then m.targets[id]=view end
            end
        end
    end
    if view.progression_old61 and not view.progression_settled61 then
        m.pending[view.progression_old61]=true
        for _,id in pairs(ids) do if identity(id) then m.pending[id]=true end end
    end
end

-- Typed journals are immutable input. Retain the exact source once
-- under the original rotation setting, without rebuilding historical rows.
local function load_history(mod,state,raw,tick)
    local a=state.account_key
    if raw==nil then
        local read,value=disk(mod)
        if not read or value~=nil then error("missing local history") end
    elseif type(raw)~="table" then error("invalid rotation history") end
    local typed=raw and (raw.codec105~=nil or raw.payload105~=nil)
    local source=typed and raw or raw and raw.typed_history
    local history=not typed and raw or {accounts={},schema_version=ROTATION_HISTORY_SCHEMA_VERSION}
    if type(history.accounts)~="table" then error("unreadable accounts") end
    local m={raw=raw,typed=typed,open={},pending={},prepared={},targets={},offers={}}
    local current=history.accounts[a]
    local function ingest(entry,origin)
        if entry==nil then return end
        if type(entry)~="table" or entry.offer_receipts~=nil and type(entry.offer_receipts)~="table" then
            error("unreadable account receipts")
        end
        for key,row in pairs(entry.offer_receipts or {}) do
            tick()
            index_receipt(m,origin..tostring(key),row,key)
        end
    end
    if source then
        local valid,prior,why,opaque=Safety.rotation_decode105(source,tick,a)
        if not valid or not prior or type(prior.accounts)~="table" then error(why or "invalid typed history") end
        m.opaque=(opaque or 0)>0
        if m.opaque then log_info(mod,"V2: unreadable receipt fields preserved: "..opaque) end
        local old=prior.accounts[a]
        ingest(old,"typed:")
        if old and not current then
            current={}
            for _,field in ipairs({"pending_operations","pending_reports","pending_report","build_records",
                "next_refresh_at_ms","last_context","last_used_at_ms","last_successful_scan_at_ms"}) do
                current[field]=old[field]
            end
        end
    end
    ingest(current,"live:")
    if m.unreadable then log_info(mod,"Unresolved receipt status, original data retained: "..m.unreadable) end
    local entry=shallow_copy(current or {})
    if entry.pending_operations~=nil and type(entry.pending_operations)~="table" then error("unreadable operations") end
    entry.pending_operations=copy_map(entry.pending_operations)
    if type(entry.build_records)=="table" then entry.build_records=copy_map(entry.build_records) end
    entry.pending_reports=sanitize_pending_reports(entry.pending_reports,entry.pending_report)
    entry.next_refresh_at_ms=sane_rotation_boundary(entry.next_refresh_at_ms)
    -- Store only changes here. Old rows remain in the original setting.
    entry.offer_receipts={}
    m.root={schema_version=ROTATION_HISTORY_SCHEMA_VERSION,accounts={[a]=entry}}
    return m
end

-- Decode legacy data incrementally in the buyer's update. Never substitute
-- an empty history on a failed read, or flush another mod's settings.
function CurioLedger.step(mod,state)
    if not state.reader then return end
    local ok,value=coroutine.resume(state.reader)
    if not ok or coroutine.status(state.reader)=="dead" then
        state.reader=nil
        if ok then
            state.storage=value
            state.rotation_history=value.root
            state.next_rotation_at_ms=value.root.accounts[state.account_key].next_refresh_at_ms
        else
            state.storage_error=tostring(value)
            log_info(mod,state.storage_error)
        end
    end
end
-- DMF's normal boundary write for a new history. On later changes
-- update only the affected leaves, so untouched receipts never go through
-- a serializer, a settings clone or a full-history comparison.
local function save(mod,state,key)
    local m,a=state.storage,state.account_key
    if not m or a~=account_key() or state.storage_error then return false end
    local ok,err=pcall(function()
        local got,raw=local_setting(mod)
        if not got or raw~=m.raw then error("rotation setting changed") end
        local name=mod:get_name()
        local persisted=persistable_rotation_history(m.root)
        local entry=persisted.accounts[a]
        local receipt=key and m.root.accounts[a].offer_receipts[key]
        if not raw or m.typed then
            if receipt then entry.offer_receipts={[key]=receipt} end
            if m.typed then persisted.typed_history=raw end
            mod:set(ROTATION_HISTORY_SETTING_ID,persisted,false)
            local dmf=get_mod("DMF")
            if dmf.save_unsaved_settings_to_file(name,ROTATION_HISTORY_SETTING_ID)==false then error("history save failed") end
            local read,new=local_setting(mod)
            if not read or not new then error("history missing") end
            if m.typed then
                local stored=Application.user_setting("mods_settings",name,rotation_key105,"typed_history","payload105")
                if stored~=raw.payload105 then error("historical payload changed") end
            end
            m.raw,m.typed=new,false
        else
            local prior=raw.accounts[a]
            local changes={}
            local function patch(path,dst,k,value)
                local before=dst[k]
                if Safety.same105(before,value) then return end
                path[#path+1]=k
                if not Safety.same105(Application.user_setting(unpack(path)),before) then error("history leaf changed") end
                changes[#changes+1]={path=path,dst=dst,k=k,value=value}
            end
            local function path() return {"mods_settings",name,rotation_key105,"accounts",a} end
            if not prior then
                if receipt then entry.offer_receipts={[key]=receipt} end
                patch({"mods_settings",name,rotation_key105,"accounts"},raw.accounts,a,entry)
            else
                if receipt then
                    if prior.offer_receipts then
                        local fields=path()
                        fields[6]="offer_receipts"
                        patch(fields,prior.offer_receipts,key,receipt)
                    else patch(path(),prior,"offer_receipts",{[key]=receipt}) end
                end
                for _,field in ipairs({"pending_operations","pending_reports","build_records","next_refresh_at_ms","last_context","last_used_at_ms","last_successful_scan_at_ms"}) do
                    if entry[field]~=nil then patch(path(),prior,field,entry[field]) end
                end
            end
            for _,change in ipairs(changes) do
                local fields=change.path
                fields[#fields+1]=change.value
                if Application.set_user_setting(unpack(fields))==false then error("history patch failed") end
                fields[#fields]=nil
            end
            if #changes>0 and Application.save_user_settings()==false then error("history save failed") end
            for _,change in ipairs(changes) do
                local value=Application.user_setting(unpack(change.path))
                if not Safety.same105(value,change.value) then error("history readback failed: "..change.k) end
                change.dst[change.k]=type(value)=="table" and table.clone(value) or value
            end
        end
        local expected=entry.next_refresh_at_ms
        if expected and Application.user_setting("mods_settings",name,rotation_key105,"accounts",a,"next_refresh_at_ms")~=expected then
            error("rotation boundary mismatch")
        end
        if receipt and Application.user_setting("mods_settings",name,rotation_key105,"accounts",a,"offer_receipts",key,"status")~=receipt.status then
            error("receipt status missing")
        end
    end)
    if not ok then
        state.storage_error=tostring(err)
        log_info(mod,state.storage_error)
    end
    return ok
end
CurioLedger.save=save
function CurioLedger.conflict(state,c)
    local m=state.storage
    if not m or m.opaque or state.storage_error then return true end
    for _,row in pairs(m.offers[tostring(c.offer_id)] or {}) do
        local same=(not row.character_id or row.character_id==c.character_id) and (not row.store or row.store==c.store_kind)
        if same and not closed[row.status] then
            if row.status~="PURCHASE_SETTLED" then return true end
            if c.store_kind=="credit_goods" and c.kind=="fodder" then
                if row.xp_before==c.xp_before and row.track==c.track then return true end
            elseif not tonumber(row.native_valid_to_ms) or not c.valid_from or tonumber(row.native_valid_to_ms)>c.valid_from then return true end
        end
    end
    for _,row in pairs(m.open) do
        if (not row.character_id or row.character_id==c.character_id) and
            ((not row.offer_id and not row.purchase_kind68) or (c.weapon_template and (c.replacement_target_template and row.target_template68==c.replacement_target_template or row.source_template68==c.weapon_template or row.target_template68==c.weapon_template))
            or (c.kind=="curio" and row.purchase_kind68=="curio" and (not row.variant or row.variant==c.curio_variant_id))
            or (c.kind=="fodder" and row.track==c.track)) then return true end
    end
    return false
end

function CurioLedger.exposed(state,owner,currency,scope)
    local amount=0
    local function add(r)
        local w=type(r.wallet112)=="table" and r.wallet112 or r
        local k=w.currency or r.currency or (r.store=="mark" and "marks" or (r.store=="credit" or r.store=="credit_goods") and "credits")
        if k and k~=currency or not k and currency~="credits" and currency~="marks" then return end
        local person=w.owner or r.character_id
        if scope and scope~="account" and person and person~=owner and person~=state.account_key
            and w.scope~="account" and r.character_id~=owner then return end
        local n=tonumber(w.price or w.quote or w.amount or r.price)
        amount=amount+(n and n>=0 and n or math.huge)
    end
    if not state.storage or state.storage.opaque and (currency=="credits" or currency=="marks") then return math.huge end
    for _,row in pairs(state.storage.open) do add(row) end
    local a=state.rotation_history.accounts[state.account_key]
    for _,row in pairs(a.pending_operations) do
        local value=type(row)=="table" and type(row.cost)=="table" and tonumber(row.cost[currency])
        if value and value>0 and (scope=="account" or not scope or row.owner==owner) then amount=amount+value end
    end
    return amount
end

-- The original buyer owns dispatch and settlement. Extend its rotation
-- write only with the fields needed for crash-safe no-replay and follow-up.
function CurioLedger.remember(mod,state,c,wallet)
    if CurioLedger.conflict(state,c) then return end
    local m=state.storage
    local entry=m.root.accounts[state.account_key]
    local now=ms_string(server_time())
    if not now then return end
    local key="offer_"..now.."_"..tostring(c.offer_id):gsub("[^%w_]","_")
    if entry.offer_receipts[key] or m.raw and m.raw.accounts and m.raw.accounts[state.account_key]
        and (m.raw.accounts[state.account_key].offer_receipts or {})[key] then return end
    local row={status="PURCHASE_PENDING",character_id=c.character_id,offer_id=tostring(c.offer_id),
        store=c.store_kind,store_catalogue=c.store_catalogue,purchase_kind68=c.kind,
        primary_trait=c.primary_trait,variant=c.curio_variant_id,replaces=c.replaces,source_master68=c.master_id,
        source_template68=c.weapon_template,target_template68=c.replacement_target_template,
        native_valid_from_ms=ms_string(c.valid_from),native_valid_to_ms=ms_string(c.valid_to),
        offer_fingerprint=c.identity,xp_before=c.xp_before,track=c.track,
        wallet112={owner=wallet.owner or c.character_id,scope=c.balances.scope62[c.currency],currency=c.currency,price=c.price}}
    entry.offer_receipts[key]=row
    m.open[key]=row
    m.offers[row.offer_id]=m.offers[row.offer_id] or {}
    m.offers[row.offer_id][key]=row
    if save(mod,state,key) then return {key=key,row=row,storage=m} end
end

function CurioLedger.purchased(mod,state,receipt,items)
    if state.storage~=receipt.storage or type(items)~="table" or #items~=1 then return false end
    local obj=items[1]
    local v=type(obj)=="table" and (obj.uuid and obj or obj.item or obj.gear or obj) or obj
    local id=type(v)=="table" and (v.uuid or v.gear_id or v.gearId) or type(v)=="string" and v
    if not identity(id) then return false end
    local row=receipt.row
    row.gear_ids={id}
    row.status="PURCHASE_ACK_UNCONFIRMED"
    if not save(mod,state,receipt.key) then return false end
    return id
end

function CurioLedger.received(mod,state,receipt,id,gear,c)
    if state.storage~=receipt.storage or not gear or not gear[id] then return false end
    local r=gear[id]
    if (r.characterId or r.character_id)~=c.character_id or not r.masterDataInstance or r.masterDataInstance.id~=c.master_id then return false end
    receipt.row.status="PURCHASE_SETTLED"
    if not save(mod,state,receipt.key) then return false end
    state.storage.open[receipt.key]=nil
    if c.kind=="fodder" then state.storage.prepared[id]=receipt.row end
    if c.kind=="godroll" then state.storage.targets[id]=receipt.row end
    return true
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

    if state.account_key~=account_key then
        state.account_key=account_key
        state.storage=nil
        state.rotation_history=nil
        state.storage_error=nil
        state.reader=nil
    end
    if not state.reader and not state.storage_error and account_key and account_key~="default" then
        state.reader=coroutine.create(function()
            local ok,raw=local_setting(mod)
            if not ok then error("DMF history unavailable") end
            local budget=0
            return load_history(mod,state,raw,function()
                budget=budget+1
                if budget>=12 then budget=0 coroutine.yield() end
            end)
        end)
    end
    return nil
end

local function persist_rotation_boundary(mod, state, boundary_ms, context)
	local entry = ensure_rotation_history(mod, state)
	local now = server_time() or 0

	if not entry or not boundary_ms or boundary_ms <= now then
		return false
	end

	entry.next_refresh_at_ms = math.floor(boundary_ms + 0.5)
	entry.last_successful_scan_at_ms = math.floor(now + 0.5)
	entry.last_used_at_ms = math.floor(now + 0.5)
	entry.last_context = context
	state.next_rotation_at_ms = entry.next_refresh_at_ms

    -- Persisted with the selected offer in one write before dispatch.
    return true
end

local function commit_rotation_boundary(mod, state, boundary_ms, context)
	local now = server_time()
	boundary_ms = sane_rotation_boundary(boundary_ms, now)

	if not boundary_ms then
		return false
	end

	-- Keep the in-memory gate protective even if the settings write fails. The
	-- boundary is committed only when a pass is terminal or immediately before
	-- the first purchase POST is dispatched.
	state.rotation_boundary_ms = boundary_ms
	state.next_rotation_at_ms = boundary_ms
	state.ledger_rotation_boundary_ms = boundary_ms

	if mod:get("automatic_curio_once_per_store_rotation") ~= false then
		local persisted = persist_rotation_boundary(mod, state, boundary_ms, context)
		-- persist_rotation_boundary rehydrates state from the old entry before
		-- writing it; restore the committed value for this live session.
		state.next_rotation_at_ms = boundary_ms

		-- Fail closed: a purchase must not be sent while a crash could still
		-- allow a second purchase in the same rotation.
		return persisted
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
	local next_refresh_at_ms = tonumber(entry and entry.next_refresh_at_ms or state.next_rotation_at_ms)

	if not next_refresh_at_ms then
		return true
	end

	return now >= next_refresh_at_ms + STORE_ROTATION_GRACE_MS
end
CurioLedger.sane_rotation_boundary = sane_rotation_boundary
CurioLedger.fallback_rotation_boundary = fallback_rotation_boundary
CurioLedger.sanitize_pending_report_item = sanitize_pending_report_item
CurioLedger.sanitize_pending_report = sanitize_pending_report
CurioLedger.sanitize_pending_reports = sanitize_pending_reports
CurioLedger.sanitize_rotation_history = sanitize_rotation_history
CurioLedger.persistable_rotation_history = persistable_rotation_history
CurioLedger.ensure_rotation_history = ensure_rotation_history
CurioLedger.commit_rotation_boundary = commit_rotation_boundary
CurioLedger.rotation_gate_status = rotation_gate_status

CurioLedger._test = {
	fallback_rotation_boundary = fallback_rotation_boundary,
	sanitize_pending_reports = sanitize_pending_reports,
	sanitize_rotation_history = sanitize_rotation_history,
	sane_rotation_boundary = sane_rotation_boundary,
}

return CurioLedger
