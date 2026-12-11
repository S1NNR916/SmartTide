local Promise = require("scripts/foundation/utilities/promise")

local Guard = {}
local Mastery63 = require("scripts/utilities/mastery")
local claim_ports63,claim_active63
local claim_time63,claim_due63=0,0
local claim_retry63={}
-- Native view/session-report waiters are volatile continuations, not durable
-- write intents. The journal remains the sole source of mutation authority.
local claim_waiters65={}
local function cancel_waiters65(reason)
    local waiters=claim_waiters65;claim_waiters65={}
    for _,w in ipairs(waiters) do
        if w.promise:is_pending() then w.promise:reject({code="better_inventory_mastery_claim65",description=reason}) end
    end
end
local auto_crafter
local additional_busy
local host_mod
local owned_call_depth = 0
local blocked_notice_keys = {}
-- DMF owns this tiny table across Ctrl+Shift+R. It contains no views, promises,
-- callbacks or controller references; only native-write settlement counters.
local fence = { generation = 0, pending = 0 }
local generation = 0
local active = true
local installed_hooks = {}
local pack_values = table.pack or function(...)
	return { n = select("#", ...), ... }
end
local unpack_values = table.unpack or unpack

local SERVICE_MUTATIONS = {
	{
		path = "scripts/managers/data_service/services/store_service",
		methods = { "purchase_item", "purchase_item_with_wallet" },
		prefix = "store",
	},
	{
		path = "scripts/managers/data_service/services/crafting_service",
		methods = {
			"add_weapon_expertise",
			"extract_weapon_mastery",
			"replace_perk_in_weapon",
			"replace_trait_in_weapon",
			"upgrade_weapon_rarity",
			"upgrade_gadget_rarity",
		},
		prefix = "crafting",
	},
	{
		path = "scripts/managers/data_service/services/mastery_service",
		methods = { "claim_levels_by_new_exp", "check_and_claim_all_masteries_levels", "purchase_traits", "switch_mark" },
		prefix = "mastery",
	},
	{
		path = "scripts/managers/data_service/services/gear_service",
		methods = { "delete_gear_batch" },
		prefix = "gear",
	},
	{
		path = "scripts/utilities/items",
		methods = { "set_item_id_as_favorite" },
		prefix = "items",
	},
}

local function log(level, message)
	local logger = host_mod and host_mod[level]

	if type(logger) == "function" then
		pcall(logger, host_mod, "%s", "[AutoCrafterGuard] " .. tostring(message))
	end
end

local function notify(message)
	local managers = rawget(_G, "Managers")
	local event_manager = managers and managers.event

	if event_manager and type(event_manager.trigger) == "function" then
		pcall(event_manager.trigger, event_manager, "event_add_notification_message", "custom", {
			line_1 = "Auto Crafter Helper",
			line_2 = message,
		})
	end
end

local function rejected(kind)
	return Promise.rejected({
		code = "better_inventory_auto_crafter_busy",
		description = "Auto Crafter has an account request in flight; " .. tostring(kind) .. " was blocked until it settles",
	})
end

local function rejected_invalid_mark(gear_id, mark_id)
	local description = "Malformed weapon-mark request was ignored (gear_id=" .. tostring(gear_id) .. ", mark_id=" .. tostring(mark_id) .. ")"

	log("error", description)
	notify(description)

	return Promise.rejected({
		code = "better_inventory_invalid_mark_request",
		description = description,
	})
end

function Guard.configure(dependencies)
    cancel_waiters65("CLAIM_RUNTIME_RECONFIGURED")
	dependencies = dependencies or {}
	host_mod = dependencies.mod or host_mod
	auto_crafter = dependencies.auto_crafter or auto_crafter
	additional_busy = dependencies.additional_busy or additional_busy
	claim_ports63 = dependencies.claim_ports63 or claim_ports63
	if host_mod and type(host_mod.persistent_table) == "function" then
		fence = host_mod:persistent_table("account_write_fence", { generation = 0, pending = 0 })
	end
	fence.generation = (fence.generation or 0) + 1
	fence.pending = fence.pending or 0
	generation = fence.generation
	active = true
	blocked_notice_keys = {}
end

function Guard.has_pending()
	return fence.pending > 0
end
-- Read-only presentation observer; never admits a mutation or changes the
-- existing dispatch fence. External wallet-affecting promises are observed
-- independently from owned_call leases.
function Guard.wallet_pending66() return (fence.wallet_pending66 or 0)>0 end
function Guard.wallet_generation66() return fence.wallet_generation66 or 0 end

function Guard.set_active(value)
    if value~=true then cancel_waiters65("CLAIM_RUNTIME_DISABLED") end
	if active and value ~= true then
		fence.generation = fence.generation + 1
		generation = fence.generation
	end
	active = value == true
	-- DMF disables hooks before on_disabled. Retain only the account guard
	-- while a native write is pending; once settled it is a pass-through.
	if not active and Guard.has_pending() and host_mod and type(host_mod.hook_enable) == "function" then
		for _, hook in ipairs(installed_hooks) do
			pcall(host_mod.hook_enable, host_mod, hook[1], hook[2])
		end
	end
end

local function observe_settlement(result)
	if type(result) ~= "table" or type(result.next) ~= "function" then
		return
	end
	local state = fence
	if state.pending == 0 then
		state.owner_generation = generation
	end
	state.pending = state.pending + 1
	local settled = false
	local function settle()
		if not settled then
			settled = true
			state.pending = state.pending - 1
			if state.pending == 0 then state.owner_generation = nil end
		end
	end
	-- Observe the original promise, not a cancelable read wrapper or a
	-- controller-generation callback. Failure to attach stays fail-closed.
	local ok, err = pcall(result.next, result, settle, settle)
	if not ok then log("error", "Could not observe native write settlement: " .. tostring(err)) end
end

-- Existing account fence also observes the native managed-loadout owner's
-- original promises, without intercepting unrelated user/native talent calls.
function Guard.observe_penance_write67(promise)
    if type(promise)~="table" or type(promise.next)~="function" then return false end
    observe_settlement(promise)
    return true
end

function Guard.scope()
	local epoch = generation
	return {
		with_owned_call = function(callback)
			if epoch ~= fence.generation then return rejected("stale runtime dispatch") end
			return Guard.with_owned_call(callback)
		end,
	}
end

function Guard.with_owned_call(callback)
	if type(callback) ~= "function" then
		error("owned account mutation callback is unavailable")
	end
	if not active or generation ~= fence.generation or claim_active63 or fence.pending > 0 and fence.owner_generation ~= generation then
		return rejected("previous runtime dispatch")
	end

	owned_call_depth = owned_call_depth + 1
	local results = pack_values(pcall(callback))
	owned_call_depth = math.max(0, owned_call_depth - 1)

	if not results[1] then
		error(results[2])
	end
	observe_settlement(results[2])

	return unpack_values(results, 2, results.n)
end

function Guard.is_owned_call()
	return owned_call_depth > 0
end

local mastery_read_generation67=0
local inventory_read_generation67=0
local mastery_cache67
function Guard.inventory_generation67() return inventory_read_generation67 end
local function invalidate_economic53(kind,first,settlement57)
    if not host_mod then return end
    if kind:match('^store%.') or kind:match('^crafting%.') or kind:match('^gear%.') or kind=='mastery.switch_mark' then
        inventory_read_generation67=inventory_read_generation67+1
    end
    if kind:match('^mastery%.') or kind:find('mastery',1,true) or kind:find('extract',1,true) then
        mastery_read_generation67=mastery_read_generation67+1
    end
    if not settlement57 then host_mod._bi_economic_revision53=(host_mod._bi_economic_revision53 or 0)+1 end
    -- Exact target IDs are not XP, claimed levels or live unlock permission.
    -- A sacrifice never changes the catalogue. A claim/purchase may change
    -- valid ranks for its family; fence old readers without throwing away
    -- the rest of the account's exact identities.
    if kind=='mastery.purchase_traits' or kind=='mastery.claim_levels_by_new_exp' then
        local pattern=kind=='mastery.purchase_traits' and first or type(first)=='table' and first.mastery_id
        local cache=host_mod._bi_material_targets47
        if type(pattern)~='string' or pattern=='' or type(cache)~='table' or cache.schema57~=1 then
            host_mod._bi_catalog_epoch53=(host_mod._bi_catalog_epoch53 or 0)+1
            host_mod._bi_material_targets47=nil
        else
            cache.serial57=(cache.serial57 or 0)+1
            for k,row in pairs(cache.targets or {}) do
                if type(row)~='table' or row.pattern57==nil or row.pattern57==pattern then cache.targets[k]=nil end
            end
            for k,row in pairs(cache.shared57 or {}) do
                if type(row)~='table' or row.pattern57==nil or row.pattern57==pattern then cache.shared57[k]=nil end
            end
        end
    end
end

local function dispatch57(kind,original,service,...)
    local first=...
    invalidate_economic53(kind,first)
    local results=pack_values(original(service,...))
    local result=results[1]
    if type(result)=='table' and type(result.next)=='function' and
        (kind:match('^store%.') or kind:match('^crafting%.') or kind:match('^gear%.')) then
        local state=fence
        -- Extracting XP changes inventory/mastery, not a currency balance.
        -- Other wallet-bearing native operations may have accepted a write
        -- even when the acknowledgement is lost. Count settlement once,
        -- including uncertain errors, not both dispatch and settlement.
        local wallet_affecting=kind~='crafting.extract_weapon_mastery'
        if wallet_affecting then state.wallet_pending66=(state.wallet_pending66 or 0)+1 end
        local settled=false
        local function wallet_settled()
            if settled then return end
            settled=true
            if wallet_affecting then
                state.wallet_pending66=math.max(0,(state.wallet_pending66 or 1)-1)
                state.wallet_generation66=(state.wallet_generation66 or 0)+1
            end
            inventory_read_generation67=inventory_read_generation67+1
            if kind=='crafting.extract_weapon_mastery' then mastery_read_generation67=mastery_read_generation67+1 end
        end
        pcall(result.next,result,wallet_settled,wallet_settled)
    end
    if (kind=='mastery.purchase_traits' or kind=='mastery.claim_levels_by_new_exp' or kind=='mastery.switch_mark') and type(result)=='table' and type(result.next)=='function' then
        local mod_at_dispatch=host_mod
        local function settled()
            if host_mod==mod_at_dispatch then invalidate_economic53(kind,first,true) end
        end
        -- Observe both outcomes: an uncertain write must not leave a stale quote.
        pcall(result.next,result,settled,settled)
    end
    return unpack_values(results,1,results.n)
end


-- OFFLINE63: one serialized, account-scoped earned-reward settlement lane in
-- the existing guard. The persistent record is evidence/intent, never a saved
-- POST or an instruction to retry an uncertain native request.
local CLAIM_JOURNAL63 = "_betterinventory_earned_claim63"
local function claim_reject63(reason)
    log("warning", "MASTERY63 state=" .. reason)
    return Promise.rejected({code="better_inventory_mastery_claim63",description=reason})
end
local function claim_context63(service)
    local m=rawget(_G,"Managers")
    local backend,save=m and m.backend,m and m.save
    if not active or not service or not backend or not save or not m.data_service or m.data_service.mastery~=service
        or type(backend.account_id)~="function" or type(save.save_data_account_id)~="function" then return nil end
    local ok,account=pcall(backend.account_id,backend)
    local good,saved=pcall(save.save_data_account_id,save)
    local auth_ok,auth=pcall(function() return backend:authenticated() end)
    if not auth_ok or auth~=true or not ok or not good or account==nil or saved==nil or tostring(account)=="" or tostring(saved)=="" or tostring(account)=="default" or tostring(saved)=="default" then return nil end
    return {key=tostring(account)..":"..tostring(saved)..":"..tostring(rawget(_G,"BACKEND_ENV")),account=tostring(account),service=service,backend=backend,epoch=generation}
end
local function claim_current63(ctx)
    local now=claim_context63(ctx.service)
    return now and now.key==ctx.key and now.backend==ctx.backend and now.epoch==ctx.epoch and fence.generation==ctx.epoch
        and (not ctx.recovery or claim_ports63 and type(claim_ports63.context)=="function" and claim_ports63.context())
        and (not ctx.lease65 or claim_ports63 and type(claim_ports63.is_current)=="function"
            and claim_ports63.is_current("mastery_claim63",ctx.lease65))
end
local function claim_root63()
    if not host_mod or type(host_mod.get)~="function" then return nil end
    local ok,root=pcall(host_mod.get,host_mod,CLAIM_JOURNAL63)
    if not ok then return nil end
    if root==nil then return {version=1,accounts={}} end
    if type(root)~="table" or root.version~=1 or type(root.accounts)~="table" then return nil end
    return root
end
local function same63(a,b,depth)
    if type(a)~=type(b) then return false end
    if type(a)~="table" then return a==b end
    if depth>7 then return false end
    for k,v in pairs(a) do if not same63(v,b[k],depth+1) then return false end end
    for k in pairs(b) do if a[k]==nil then return false end end
    return true
end
local function copy63(a)
    local out={};for k,v in pairs(a or {}) do out[k]=v end;return out
end
local function claim_rows63(ctx)
    local root=claim_root63()
    if not root then return nil end
    local rows=root.accounts[ctx.key]
    if rows~=nil and type(rows)~="table" then return nil end
    return rows or {},root
end
local function claim_save63(ctx,pattern,row)
    if not claim_current63(ctx) then return false end
    local rows,root=claim_rows63(ctx)
    if not rows then return false end
    rows=copy63(rows);rows[pattern]=row
    root=copy63(root);root.accounts=copy63(root.accounts);root.accounts[ctx.key]=rows
    local ok,saved=pcall(function()
        host_mod:set(CLAIM_JOURNAL63,root,false)
        local dmf=get_mod("DMF")
        assert(dmf and type(dmf.save_unsaved_settings_to_file)=="function","claim persistence unavailable")
        dmf.save_unsaved_settings_to_file()
        return Application.user_setting("mods_settings",host_mod:get_name(),CLAIM_JOURNAL63)
    end)
    return ok and type(saved)=="table" and same63(root,saved,0)
end
local function claim_valid63(data,pattern)
    return type(data)=="table" and data.mastery_id==pattern and type(data.current_xp)=="number"
        and data.current_xp>=0 and data.current_xp<math.huge and type(data.claimed_level)=="number"
        and data.claimed_level>=-1 and data.claimed_level==math.floor(data.claimed_level)
        and type(data.mastery_level)=="number" and type(data.milestones)=="table" and #data.milestones>0
end
local function claim_next63(data)
    local first,last=Mastery63.get_levels_to_claim(data,data.current_xp)
    if type(first)~="number" or type(last)~="number" or first<0 or first~=math.floor(first) or last~=math.floor(last) then return nil,"CLAIM_RANGE_UNKNOWN" end
    if first<=last then
        if not data.milestones[first+1] then return nil,"CLAIM_TIER_UNKNOWN" end
        return {kind="tier",index=first}
    end
    local missing=Mastery63.get_unclaimed_rewards(data)
    if type(missing)~="table" then return nil,"REWARD_STATE_UNKNOWN" end
    local rewards={}
    for index,ids in pairs(missing) do
        if type(index)~="number" or index<0 or index~=math.floor(index) or index>data.claimed_level or type(ids)~="table" then return nil,"REWARD_INDEX_UNKNOWN" end
        for _,id in ipairs(ids) do
            if type(id)~="string" or id=="" then return nil,"REWARD_ID_UNKNOWN" end
            rewards[#rewards+1]={kind="reward",index=index,reward=id}
        end
    end
    table.sort(rewards,function(a,b) if a.index~=b.index then return a.index<b.index end return a.reward<b.reward end)
    return rewards[1]
end
local function confirmed63(data,intent)
    if type(intent)~="table" or type(intent.index)~="number" then return false end
    if intent.kind=="tier" then return data.claimed_level>=intent.index end
    local milestone=data.milestones[intent.index+1]
    local reward=milestone and milestone.rewards and milestone.rewards[intent.reward]
    return intent.kind=="reward" and data.claimed_level>=intent.index and type(reward)=="table" and reward.claimed==true
end
local function enqueue63(ctx,pattern,min_xp)
    local rows=claim_rows63(ctx)
    if not rows or type(pattern)~="string" or pattern=="" then return false end
    local row=rows[pattern]
    if row~=nil and (type(row)~="table" or row.pattern~=pattern) then return false end
    if row==nil then
        local n=0;for _ in pairs(rows) do n=n+1 end
        if n>=128 then return false end
    end
    row=copy63(row);row.pattern=pattern
    if type(min_xp)=="number" and min_xp>=0 and min_xp<math.huge then row.min_xp=math.max(row.min_xp or 0,min_xp) end
    return claim_save63(ctx,pattern,row)
end
-- Native get_mastery catches a failed state GET and converts an empty state.
-- For settlement, read the same native track ports without that fallback;
-- convert a fresh definition so earlier cached reward flags cannot leak in.
local function claim_read63(ctx,pattern)
    local service=ctx.service
    local tracks=service._backend_interface and service._backend_interface.tracks
    if not claim_current63(ctx) or not tracks or type(tracks.get_track_state)~="function" or type(tracks.get_track)~="function"
        or type(service._get_masteries_tracks)~="function" or type(service._convert_mastery_data)~="function"
        or type(service._get_traits_data_by_mastery_id)~="function" then return claim_reject63("NATIVE_TRACK_READ_PORT_UNKNOWN") end
    return service:_get_masteries_tracks():next(function()
        local track=service:get_track_id(pattern)
        if not claim_current63(ctx) or not track then return claim_reject63("TRACK_ID_UNKNOWN") end
        return tracks:get_track(track):next(function(definition)
            if not claim_current63(ctx) or type(definition)~="table" or definition.id~=track or type(definition.data)~="table"
                or definition.data.pattern~=pattern or type(definition.tiers)~="table" or #definition.tiers==0 then return claim_reject63("TRACK_DEFINITION_UNKNOWN") end
            return tracks:get_track_state(track,ctx.account):next(function(raw)
                local state=type(raw)=="table" and raw.state
                if not claim_current63(ctx) or type(state)~="table" or raw.id~=track or type(state.xpTracked)~="number"
                    or state.xpTracked<0 or (state.rewarded~=nil and type(state.rewarded)~="number")
                    or (state.claims~=nil and type(state.claims)~="table") then return claim_reject63("AUTHORITATIVE_TRACK_STATE_UNKNOWN") end
                local data=service:_convert_mastery_data({id=pattern,mastery=table.clone(definition),mastery_overview=raw,
                    traits=service:_get_traits_data_by_mastery_id(pattern)})
                if not claim_valid63(data,pattern) then return claim_reject63("TRACK_CONVERSION_UNKNOWN") end
                return data
            end)
        end)
    end)
end
function Guard.read_claim63(service,pattern)
    local ctx=claim_context63(service)
    if not ctx then return claim_reject63("ACCOUNT_OR_SERVICE_UNKNOWN") end
    return claim_read63(ctx,pattern)
end
-- OFFLINE68: strict account-wide progression read. Missing native track
-- records remain absent; they cannot be converted into default level/XP.
-- Concurrent exact-context reads share the same in-flight promise only.
local progression_read68
function Guard.read_progression68(service)
    local ctx=claim_context63(service)
    local port=service and service._backend_interface and service._backend_interface.tracks
    if not ctx or not claim_current63(ctx) or not port or type(port.get_track_state)~='function'
        or type(service._get_masteries_tracks)~='function' or type(service._convert_mastery_data)~='function'
        or type(service._get_traits_data_by_mastery_id)~='function' then return claim_reject63('PROGRESSION_READ_PORT_UNKNOWN68') end
    local rev=mastery_read_generation67
    local prior=progression_read68
    if prior and prior.ctx.key==ctx.key and prior.ctx.service==service and prior.ctx.backend==ctx.backend
        and prior.ctx.epoch==ctx.epoch and prior.rev==rev and prior.promise then return prior.promise end
    local work={ctx=ctx,rev=rev};progression_read68=work
    local function current() return claim_current63(ctx) and mastery_read_generation67==rev end
    local function clear() if progression_read68==work then progression_read68=nil end end
    local chain=service:_get_masteries_tracks():next(function()
        if not current() then return claim_reject63('PROGRESSION_CONTEXT_CHANGED68') end
        return port:get_track_state(nil,ctx.account)
    end):next(function(raw)
        if not current() or type(raw)~='table' or type(service._mastery_tracks)~='table'
            or type(service._mastery_track_ids)~='table' then return claim_reject63('PROGRESSION_TRACK_STATE_UNKNOWN68') end
        local result,seen={},{}
        for id,definition in pairs(service._mastery_tracks) do
            local pattern=type(definition)=='table' and type(definition.data)=='table' and definition.data.pattern
            local observed=raw[id]
            local state=type(observed)=='table' and observed.state
            if type(pattern)=='string' and pattern~='' then
                if seen[pattern] then result[pattern]=nil
                elseif definition.id==id and service._mastery_track_ids[pattern]==id and type(definition.tiers)=='table'
                    and type(state)=='table' and observed.id==id and type(state.xpTracked)=='number'
                    and state.xpTracked>=0 and state.xpTracked<math.huge
                    and (state.rewarded==nil or type(state.rewarded)=='number')
                    and (state.claims==nil or type(state.claims)=='table') then
                    local ok,data=pcall(function()
                        return service:_convert_mastery_data({id=pattern,mastery=table.clone(definition),
                            mastery_overview=observed,traits=service:_get_traits_data_by_mastery_id(pattern)})
                    end)
                    if ok and claim_valid63(data,pattern) then result[pattern]=data end
                end
                seen[pattern]=true
            end
        end
        return result
    end)
    work.promise=chain
    chain:next(clear,clear)
    return chain
end
-- OFFLINE67: one qualified account read shared by every owned Mk and operative.
-- Read only; the existing claim/extraction transaction owner is unchanged.
function Guard.invalidate_mastery_snapshot67()
    mastery_read_generation67=mastery_read_generation67+1
end
local function mastery_context_same67(a,b)
    return a and b and a.key==b.key and a.service==b.service and a.backend==b.backend and a.epoch==b.epoch
end
local function exact_nonnegative67(v)
    return type(v)=="number" and v==v and v>=0 and v<math.huge
end
local function qualify_mastery67(service,raw)
    if type(raw)~="table" or type(service._mastery_tracks)~="table" or type(service._mastery_track_ids)~="table" then return nil end
    local result,seen={},{}
    for id,definition in pairs(service._mastery_tracks) do
        local pattern=type(definition)=="table" and type(definition.data)=="table" and definition.data.pattern
        local tiers=type(definition)=="table" and definition.tiers
        if type(pattern)=="string" and pattern~="" then
            if seen[pattern] then
                result[pattern]=nil
            else
                seen[pattern]=true
                local observed=raw[id]
                local xp=type(observed)=="table" and type(observed.state)=="table" and observed.state.xpTracked
                if definition.id==id and service._mastery_track_ids[pattern]==id
                    and type(tiers)=="table" and #tiers>=20 and type(observed)=="table" and observed.id==id
                    and exact_nonnegative67(xp) then
                    local previous,earned,valid=-1,0,true
                    for index,tier in ipairs(tiers) do
                        local threshold=type(tier)=="table" and tier.xpLimit
                        if not exact_nonnegative67(threshold) or threshold<previous then valid=false;break end
                        previous=threshold
                        if xp>=threshold then earned=index end
                    end
                    if valid then
                        local claimed=observed.state.rewarded
                        result[pattern]={track=id,status=earned>=20 and "MASTERY_COMPLETE" or "MASTERY_INCOMPLETE",
                            earned_level=earned,claimed_level=type(claimed)=="number" and claimed or nil}
                    end
                end
            end
        end
    end
    return next(result) and result or nil
end
function Guard.penance_mastery_snapshot67(service,now)
    local ctx=claim_context63(service)
    if not ctx or not claim_current63(ctx) or type(now)~="number" then return nil,"MASTERY_CONTEXT_UNKNOWN" end
    local tracks=service._backend_interface and service._backend_interface.tracks
    if not tracks or type(tracks.get_track_state)~="function" or type(service._get_masteries_tracks)~="function" then return nil,"MASTERY_READ_PORT_UNKNOWN" end
    local cache=mastery_cache67
    if not cache or not mastery_context_same67(cache.ctx,ctx) or now<(cache.last_now or now) then
        cache={ctx=ctx,next_read=0};mastery_cache67=cache
    end
    cache.last_now=now
    local rev=mastery_read_generation67
    local verified=cache.result and cache.rev==rev and now<cache.expires and cache.result or nil
    if verified and now<cache.refresh then return verified,"MASTERY_NATIVE_READY" end
    if cache.inflight or now<cache.next_read or Guard.has_pending() then
        return verified,verified and "MASTERY_NATIVE_READY_REFRESH_PENDING" or "MASTERY_READ_PENDING"
    end
    cache.inflight=true;cache.next_read=now+8
    local function fail()
        if mastery_cache67==cache then cache.inflight=false;cache.result=nil;cache.next_read=math.max(cache.next_read,cache.last_now+15) end
    end
    local ok,promise=pcall(function()
        return service:_get_masteries_tracks():next(function()
            if mastery_cache67~=cache or not claim_current63(ctx) or mastery_read_generation67~=rev then
                return Promise.rejected("MASTERY_CONTEXT_CHANGED")
            end
            return tracks:get_track_state(nil,ctx.account)
        end)
    end)
    if not ok or not promise or type(promise.next)~="function" then fail();return nil,"MASTERY_READ_UNAVAILABLE" end
    promise:next(function(raw)
        if mastery_cache67~=cache then return end
        cache.inflight=false
        if not claim_current63(ctx) or mastery_read_generation67~=rev then cache.result=nil;return end
        local result=qualify_mastery67(service,raw)
        if not result then fail();return end
        cache.result=result;cache.rev=rev;cache.refresh=cache.last_now+30;cache.expires=cache.last_now+90
    end):catch(fail)
    return verified,verified and "MASTERY_NATIVE_READY_REFRESH_PENDING" or "MASTERY_READ_PENDING"
end
local function waiter_context65(ctx,w)
    return ctx and w.ctx.key==ctx.key and w.ctx.service==ctx.service and w.ctx.backend==ctx.backend and w.ctx.epoch==ctx.epoch
end
local function wait_claim65(ctx,patterns,bulk,reason,requested_xp)
    -- An internal owned call must not wait for its own lease. Its durable
    -- obligation is already queued; the existing owner will reconcile it.
    if Guard.is_owned_call() then return claim_reject63("QUEUED_AFTER_"..reason) end
    local waiting={ctx=ctx,bulk=bulk,patterns={},requested={},min_xp={},data={},created77=claim_time63,deadline=claim_time63+120}
    local rows=claim_rows63(ctx)
    if not rows then return claim_reject63("CLAIM_JOURNAL_UNAVAILABLE") end
    for _,pattern in ipairs(patterns) do
        waiting.patterns[pattern]=true;waiting.requested[pattern]=true
        waiting.min_xp[pattern]=requested_xp[pattern]
    end
    -- Equivalent requests share the same authoritative settlement and deadline.
    for _,w in ipairs(claim_waiters65) do
        if w.promise:is_pending() and waiter_context65(ctx,w) and w.bulk==bulk
            and same63(w.requested,waiting.requested,0) and same63(w.patterns,w.requested,0)
            and same63(w.min_xp,waiting.min_xp,0) then
            return w.promise:next(function(value) return value end)
        end
    end
    if #claim_waiters65>=128 then return claim_reject63("CLAIM_WAITER_BOUND") end
    waiting.promise=Promise.new()
    claim_waiters65[#claim_waiters65+1]=waiting
    claim_due63=claim_time63
    log("info","MASTERY65 state=NATIVE_CALLER_DEFERRED reason="..reason.." families="..#patterns)
    return waiting.promise:next(function(value) return value end)
end
local function settle_waiters65(ctx,pattern,data,err)
    for i=#claim_waiters65,1,-1 do
        local w=claim_waiters65[i]
        if not w.promise:is_pending() then table.remove(claim_waiters65,i)
        elseif waiter_context65(ctx,w) and w.patterns[pattern] then
            if err~=nil then
                table.remove(claim_waiters65,i);w.promise:reject(err)
                log('warning','MASTERY77 state=NATIVE_CALLER_REJECTED')
            elseif claim_current63(ctx) and claim_valid63(data,pattern) and data.current_xp>=(w.min_xp[pattern] or 0) then
                w.patterns[pattern]=nil;w.data[pattern]=data
                if next(w.patterns)==nil then
                    table.remove(claim_waiters65,i)
                    w.promise:resolve(w.bulk and w.data or data)
                    log("info","MASTERY65 state=NATIVE_CALLER_SETTLED")
                end
            end
        end
    end
end
local function prune_waiters65(ctx)
    for i=#claim_waiters65,1,-1 do
        local w=claim_waiters65[i]
        if not w.promise:is_pending() then table.remove(claim_waiters65,i)
        elseif ctx and not waiter_context65(ctx,w) or claim_time63>=w.deadline then
            local reason=ctx and not waiter_context65(ctx,w) and "CLAIM_CALLER_CONTEXT_CHANGED" or "CLAIM_CALLER_SETTLEMENT_TIMEOUT"
            table.remove(claim_waiters65,i)
            -- Never resolve with fabricated rewards, or clear a durable intent.
            w.promise:reject({code="better_inventory_mastery_claim65",description=reason})
            log("warning","MASTERY65 state="..reason)
        end
    end
end
local function claim_family63(ctx,pattern)
    local service=ctx.service
    local writes=0
    local function step()
        if not claim_current63(ctx) then return claim_reject63("CONTEXT_CHANGED") end
        return claim_read63(ctx,pattern):next(function(data)
            if not claim_current63(ctx) or not claim_valid63(data,pattern) then return claim_reject63("NATIVE_READBACK_UNKNOWN") end
            local rows=claim_rows63(ctx)
            local row=rows and rows[pattern]
            if type(row)~="table" or row.pattern~=pattern then return claim_reject63("JOURNAL_UNKNOWN") end
            if row.intent then
                if not confirmed63(data,row.intent) then return claim_reject63("UNCERTAIN_NATIVE_CLAIM_NO_REPLAY") end
                row=copy63(row);row.intent=nil
                if not claim_save63(ctx,pattern,row) then return claim_reject63("CLAIM_READBACK_PERSIST_FAILED") end
                host_mod._bi_economic_revision53=(host_mod._bi_economic_revision53 or 0)+1
                invalidate_economic53("mastery.claim_levels_by_new_exp",data,true)
                log("info","MASTERY63 family="..pattern.." state=CLAIM_READBACK_CONFIRMED claimed="..data.claimed_level.." cap="..tostring(Mastery63.get_current_expertise_cap(data)))
            end
            if row.min_xp and data.current_xp<row.min_xp then return claim_reject63("EXTRACTION_XP_NOT_VISIBLE") end
            local next_claim,why=claim_next63(data)
            if why then return claim_reject63(why) end
            if not next_claim then
                local cap=Mastery63.get_current_expertise_cap(data)
                if type(cap)~="number" or cap<0 or cap>=math.huge then return claim_reject63("EXPERTISE_CAP_UNKNOWN") end
                if not claim_save63(ctx,pattern,nil) then return claim_reject63("CLAIM_SETTLEMENT_PERSIST_FAILED") end
                log("info","MASTERY63 family="..pattern.." state=SETTLED xp="..data.current_xp.." claimed="..data.claimed_level.." cap="..cap)
                return data
            end
            if writes>=32 then return claim_reject63("BOUNDED_CLAIM_CONTINUATION") end
            local track=type(service.get_track_id)=="function" and service:get_track_id(pattern)
            if not ((type(track)=="string" and track~="") or (type(track)=="number" and track>=0 and track<math.huge and track==math.floor(track))) or not claim_current63(ctx) then return claim_reject63("NATIVE_TRACK_UNKNOWN") end
            local tracks=service._backend_interface and service._backend_interface.tracks
            if next_claim.kind=="tier" and type(service.claim_level)~="function" or next_claim.kind=="reward" and (not tracks or type(tracks.claim_track_tier_reward)~="function") then return claim_reject63("NATIVE_CLAIM_PORT_UNAVAILABLE") end
            row=copy63(row);row.intent=next_claim
            if not claim_save63(ctx,pattern,row) then return claim_reject63("CLAIM_INTENT_PERSIST_FAILED") end
            if not claim_current63(ctx) then return claim_reject63("CONTEXT_CHANGED_AFTER_INTENT") end
            writes=writes+1
            invalidate_economic53("mastery.claim_levels_by_new_exp",data)
            log("info","MASTERY63 family="..pattern.." state=NATIVE_DISPATCH kind="..next_claim.kind.." tier="..next_claim.index)
            -- Exact native 1.14.1 single-tier and missing-reward ports; no
            -- projected XP, no claim of an unearned tier, no replay of intent.
            local native
            if next_claim.kind=="tier" then native=service:claim_level(data,next_claim.index)
            else native=tracks:claim_track_tier_reward(track,next_claim.index,next_claim.reward) end
            if type(native)~="table" or type(native.next)~="function" then return claim_reject63("NATIVE_CLAIM_PROMISE_UNKNOWN") end
            return native:next(step):catch(function(err)
                log("warning","MASTERY65 state=CLAIM_OR_READBACK_UNRESOLVED family="..pattern)
                return Promise.rejected(err or {code="better_inventory_mastery_claim65",description="CLAIM_OR_READBACK_UNRESOLVED"})
            end)
        end)
    end
    local counted=false
    local function clear_count()
        if counted then counted=false;service:_remove_mastery_claim_count(pattern) end
    end
    -- The track catalogue is established by the first native read, so the
    -- native in-progress counter is entered only after track identity exists.
    return claim_read63(ctx,pattern):next(function(data)
        if not claim_current63(ctx) or not claim_valid63(data,pattern) then return claim_reject63("INITIAL_TRACK_READ_UNKNOWN") end
        if type(service.is_mastery_claim_in_progress)=="function" and service:is_mastery_claim_in_progress(pattern) then return claim_reject63("NATIVE_CLAIM_IN_PROGRESS") end
        if type(service._add_mastery_claim_count)=="function" and type(service._remove_mastery_claim_count)=="function" and service:get_track_id(pattern) then
            service:_add_mastery_claim_count(pattern);counted=true
        end
        return step()
    end):next(function(data) clear_count();return data end):catch(function(err) clear_count();return Promise.rejected(err) end)
end
local function claim_run63(ctx,patterns,bulk,lease)
    if claim_active63 then
        if lease and claim_ports63 and type(claim_ports63.release)=='function' then pcall(claim_ports63.release,'mastery_claim63',lease) end
        return claim_reject63("CLAIM_OWNER_BUSY")
    end
    ctx.lease65=lease
    local running={ctx=ctx,lease=lease};claim_active63=running
    local function finish()
        if claim_active63==running then claim_active63=nil end
        if lease and claim_ports63 and type(claim_ports63.release)=="function" then pcall(claim_ports63.release,"mastery_claim63",lease) end
    end
    local result={}
    local failure
    local chain=Promise.resolved()
    for _,pattern in ipairs(patterns) do
        local family=pattern
        chain=chain:next(function()
            return claim_family63(ctx,family):next(function(data)
                result[family]=data;claim_retry63[ctx.key..':'..family]=nil
                settle_waiters65(ctx,family,data)
            end):catch(function(err)
                failure=failure or err
                claim_retry63[ctx.key..':'..family]=claim_time63+60
                local rows=claim_rows63(ctx);local row=rows and rows[family]
                -- Keep uncertain receipts durable. A genuine failure is not
                -- converted into a successful native session-report result.
                settle_waiters65(ctx,family,nil,err or {code="better_inventory_mastery_claim65",description="CLAIM_SETTLEMENT_FAILED"})
                if not bulk or not rows or type(row)~='table' or row.intent then return Promise.rejected(err) end
                return nil
            end)
        end)
    end
    chain=chain:next(function()
        finish()
        if failure then return Promise.rejected(failure) end
        return bulk and result or result[patterns[1]]
    end):catch(function(err) finish();return Promise.rejected(err) end)
    -- Keep the original write-chain alive independently of a native view.
    observe_settlement(chain)
    return chain:next(function(value)return value end)
end
local function handle_claim63(kind,service,first,added,busy)
    local ctx=claim_context63(service)
    if not ctx then return claim_reject63("ACCOUNT_OR_SERVICE_UNKNOWN") end
    local bulk=kind=="mastery.check_and_claim_all_masteries_levels"
    local patterns={};local seen={};local requested_xp={}
    local function add(data,extra)
        local pattern=type(data)=="table" and data.mastery_id
        if not claim_valid63(data,pattern) or type(pattern)~="string" then return false end
        local checked,obligation,why=pcall(claim_next63,data)
        if not checked then return false end
        local n=extra==nil and 0 or tonumber(extra)
        local rows=claim_rows63(ctx)
        if not rows or why or not n or n~=n or n<0 or n>=math.huge then return false end
        if bulk and not obligation and n==0 and rows[pattern]==nil then return true end
        if not seen[pattern] then
            local minimum=data.current_xp+n
            if minimum>=math.huge or not enqueue63(ctx,pattern,minimum) then return false end
            requested_xp[pattern]=minimum;seen[pattern]=true;patterns[#patterns+1]=pattern
        elseif requested_xp[pattern]~=data.current_xp+n then return false
        end
        return true
    end
    if bulk then
        if type(first)~="table" then return claim_reject63("NATIVE_CLAIM_INPUT_UNKNOWN") end
        for _,data in pairs(first) do if not add(data,0) then return claim_reject63("CLAIM_QUEUE_PERSIST_OR_INPUT_UNKNOWN") end end
    elseif not add(first,added) then return claim_reject63("CLAIM_QUEUE_PERSIST_OR_INPUT_UNKNOWN") end
    if #patterns==0 then
        -- An explicit single-family settlement still requires authoritative
        -- XP/reward/cap evidence, even when the caller snapshot says no work.
        if not bulk and type(first)=="table" and type(first.mastery_id)=="string" then return claim_read63(ctx,first.mastery_id) end
        return Promise.resolved({})
    end
    table.sort(patterns)
    if busy or claim_active63 then return wait_claim65(ctx,patterns,bulk,tostring(busy or "CLAIM_OWNER_BUSY"),requested_xp) end
    local lease
    if not Guard.is_owned_call() then
        if not claim_ports63 or type(claim_ports63.acquire)~="function" then return claim_reject63("ACCOUNT_OWNER_UNKNOWN") end
        lease=claim_ports63.acquire("mastery_claim63",nil)
        if not lease then return wait_claim65(ctx,patterns,bulk,"ACCOUNT_OWNER_BUSY",requested_xp) end
    end
    return claim_run63(ctx,patterns,bulk,lease)
end
function Guard.claim_busy63() return claim_active63~=nil end
function Guard.native_waiting76() return #claim_waiters65>0 end
-- Observe the actual early-return path, not just the late readiness port.
function Guard.wait_status77(reason)
    if #claim_waiters65==0 then
        if Guard.wait_reason77 then log('info','MASTERY77 state=NATIVE_WAITERS_DRAINED') end
        Guard.wait_reason77=nil;Guard.next_wait_log76=nil;return
    end
    -- Poll admission is a brief internal timer, not a new long-lived blocker.
    if reason=='RETRY_ADMISSION_DELAY' and Guard.wait_reason77 and Guard.wait_reason77~='RETRY_ADMISSION_DELAY' then return end
    if claim_time63<(Guard.next_wait_log76 or 0) and reason~='NATIVE_CLAIM_ACQUIRED' then return end
    Guard.wait_reason77=reason;Guard.next_wait_log76=claim_time63+5
    local age=0
    for _,w in ipairs(claim_waiters65) do age=math.max(age,claim_time63-(w.created77 or claim_time63)) end
    local owner=claim_ports63 and claim_ports63.owner and claim_ports63.owner()
    local lease_age=claim_ports63 and claim_ports63.owner_age77 and claim_ports63.owner_age77()
    log('info','MASTERY77 state=NATIVE_WAIT reason='..reason..' owner='..tostring(owner or 'NONE')
        ..' lease_age_s='..(lease_age and string.format('%.1f',lease_age) or 'UNKNOWN')
        ..' waiter_age_s='..string.format('%.1f',age)..' waiters='..#claim_waiters65)
end
function Guard.observe_report77()
    local progression=Managers and Managers.progression
    local state='UNAVAILABLE'
    if progression and type(progression.is_fetching_session_report)=='function'
        and type(progression.session_report_success)=='function' and type(progression.session_report_fail)=='function'
        and type(progression.fetching_session_report_not_started)=='function' then
        state=progression:session_report_success() and 'SUCCESS' or progression:session_report_fail() and 'FAILURE'
            or progression:is_fetching_session_report() and 'FETCHING_OR_PROCESSING'
            or progression:fetching_session_report_not_started() and 'NOT_STARTED' or 'UNKNOWN'
    end
    if Guard.report_state77~=state then
        Guard.report_state77=state
        log('info','MASTERY77 state=NATIVE_REPORT_'..state..' pending_callers='..#claim_waiters65)
    end
end
function Guard.update_claims63(dt)
    claim_time63=claim_time63+math.max(0,tonumber(dt) or 0)
    Guard.observe_report77()
    -- No per-frame account-key/table construction when no native waiter or
    -- due durable obligation needs service. Waiters still use the same deadline.
    if #claim_waiters65==0 then
        Guard.wait_status77('NONE')
        if claim_active63 or claim_time63<claim_due63 then return end
    end
    local service=Managers and Managers.data_service and Managers.data_service.mastery
    local ctx=claim_context63(service)
    prune_waiters65(ctx)
    local hold=not active and 'GUARD_INACTIVE' or not ctx and 'NATIVE_CONTEXT_UNAVAILABLE'
        or claim_active63 and 'ACTIVE_NATIVE_CLAIM' or Guard.has_pending() and 'ACCOUNT_DISPATCH_UNSETTLED'
        or claim_time63<claim_due63 and 'RETRY_ADMISSION_DELAY' or not claim_ports63 and 'CLAIM_PORTS_UNAVAILABLE'
    if hold then
        Guard.wait_status77(hold)
        if #claim_waiters65==0 then claim_due63=claim_time63+2 end
        return
    end
    local wanted={}
    for _,w in ipairs(claim_waiters65) do
        if waiter_context65(ctx,w) then for family in pairs(w.patterns) do wanted[family]=true end end
    end
    local live_caller=next(wanted)~=nil
    claim_due63=claim_time63+(live_caller and .25 or 2)
    local ready_port=live_caller and claim_ports63.native_ready65 or claim_ports63.ready
    local ready_ok,ready,why=pcall(ready_port)
    if not ready_ok or ready~=true then
        if live_caller then Guard.wait_status77(not ready_ok and 'NATIVE_READINESS_PORT_ERROR' or why or 'NATIVE_READINESS_HOLD') end
        return
    end
    local rows=claim_rows63(ctx)
    if not rows then Guard.wait_status77('DURABLE_JOURNAL_UNAVAILABLE');return end
    local patterns={};for p,r in pairs(rows) do if type(r)=="table" and r.pattern==p and (claim_retry63[ctx.key..":"..p] or 0)<=claim_time63 then patterns[#patterns+1]=p end end
    table.sort(patterns,function(a,b)
        if (wanted[a]==true)~=(wanted[b]==true) then return wanted[a]==true end
        return a<b
    end)
    if #patterns==0 or live_caller and not wanted[patterns[1]] then Guard.wait_status77('DURABLE_OBLIGATION_OR_RETRY_HOLD');return end
    local lease=claim_ports63.acquire("mastery_claim63",nil)
    if not lease then Guard.wait_status77('ARBITER_LEASE_DENIED');return end
    Guard.wait_status77('NATIVE_CLAIM_ACQUIRED')
    local pattern=patterns[1]
    -- Native callers in EndView/session_report are not HUB automation. Their
    -- exact account/service/lease is sufficient; ordinary recovery keeps the
    -- existing hub-context fence.
    ctx.recovery=not live_caller
    claim_due63=claim_time63+(live_caller and .25 or 2)
    claim_run63(ctx,{pattern},false,lease):next(function()
        claim_retry63[ctx.key..":"..pattern]=nil
    end):catch(function()
        -- No new POST while intent is uncertain. A later fresh read may
        -- confirm it, or a queued (never-dispatched) obligation may resume.
        claim_retry63[ctx.key..":"..pattern]=claim_time63+60
    end)
end

function Guard.intercept(kind, original, service, ...)
	if type(original) ~= "function" then
		return rejected(kind)
	end

        if kind=="items.set_item_id_as_favorite" and not Guard.is_owned_call() and host_mod then
            -- Static Items function: its first argument arrives as `service`.
            -- Reuse this existing interception; no second hook/owner is added.
            local ok,safety=pcall(host_mod.io_dofile,host_mod,"BetterInventory/scripts/mods/BetterInventory/BetterInventory_cleanup_safety28")
            if ok and type(safety)=="table" and type(safety.clear_auto_favorite)=="function" then
                safety.clear_auto_favorite(host_mod,service)
            end
        end

	if kind == "mastery.switch_mark" then
		local gear_id, mark_id = ...

		if type(gear_id) ~= "string" or gear_id == "" or type(mark_id) ~= "string" or mark_id == "" then
			return rejected_invalid_mark(gear_id, mark_id)
		end
	end

	local pending = Guard.has_pending()
	local other_busy = false
	if type(additional_busy) == "function" then
		local ok, busy = pcall(additional_busy)
		other_busy = not ok or busy == true
	end
	local busy = pending or other_busy

	if auto_crafter and type(auto_crafter.is_busy) == "function" then
		local busy_ok, resolved_busy = pcall(auto_crafter.is_busy)
		busy = pending or other_busy or not busy_ok or resolved_busy == true
	end

    if kind=="mastery.claim_levels_by_new_exp" or kind=="mastery.check_and_claim_all_masteries_levels" then
        local first,added=...
        if not active and not pending then return original(service,...) end
        local external_conflict=false
        if not Guard.is_owned_call() and claim_ports63 and type(claim_ports63.external_busy)=="function" then
            local ok,value=pcall(claim_ports63.external_busy)
            external_conflict=not ok or value==true
        end
        local blocker
        if pending then blocker="NATIVE_WRITE_INFLIGHT"
        elseif not Guard.is_owned_call() then
            if external_conflict then blocker="ACCOUNT_OPERATION_OWNER"
            elseif other_busy then blocker="CURIO_LEASE_OR_WRITE"
            elseif busy then
                local ok,s=pcall(auto_crafter and auto_crafter.snapshot or function()return {}end)
                blocker=ok and type(s)=="table" and (s.operation_inflight or s.operation_quarantined or (tonumber(s.auxiliary_inflight_count) or 0)>0)
                    and "AUTOCRAFTER_MUTATION_UNRESOLVED" or "AUTOCRAFTER_UI_OR_READ_OWNER"
            end
        end
        return handle_claim63(kind,service,first,added,blocker)
    end
	if Guard.is_owned_call() or not busy then
		if not busy then
			blocked_notice_keys = {}
		end

        return dispatch57(kind,original,service,...)
	end

	local snapshot_ok, snapshot = pcall(auto_crafter and type(auto_crafter.snapshot) == "function" and auto_crafter.snapshot or function() return {} end)
	snapshot = snapshot_ok and type(snapshot) == "table" and snapshot or {}
	local mutation_inflight = pending or other_busy or snapshot.operation_inflight == true or snapshot.operation_quarantined == true or (tonumber(snapshot.auxiliary_inflight_count) or 0) > 0

	if not mutation_inflight and auto_crafter and type(auto_crafter.interrupt_for_external_mutation) == "function" then
		local interrupt_ok, interrupted = pcall(auto_crafter.interrupt_for_external_mutation, kind)
		local after_ok, after_busy = pcall(auto_crafter.is_busy)

		if interrupt_ok and interrupted == true and after_ok and after_busy ~= true then
			log("warning", "Stopped Auto Crafter before external " .. tostring(kind) .. ".")
			notify("Auto Crafter stopped before your " .. tostring(kind) .. " request.")

            return dispatch57(kind,original,service,...)
		end
	end

	-- Native mastery initialization can retry the same mutation dozens of times
	-- in one frame. Keep rejecting every call, but surface only one warning for
	-- each unresolved operation so a safe interruption cannot create a toast
	-- storm when the player changes context.
	local notice_key = table.concat({
		tostring(kind),
		tostring(snapshot.operation_sequence),
		tostring(snapshot.operation_kind),
		tostring(snapshot.operation_quarantined),
		tostring(snapshot.auxiliary_inflight_count),
	}, "|")

	if not blocked_notice_keys[notice_key] then
		blocked_notice_keys[notice_key] = true
		log("warning", "Blocked external " .. tostring(kind) .. " while an Auto Crafter request is unresolved.")
		notify("Wait for the current Auto Crafter request to settle before " .. tostring(kind) .. ".")
	end

	return rejected(kind)
end

function Guard.install_hooks(mod)
	if not mod or type(mod.hook) ~= "function" then
		return false
	end

	local installed = 0

	for _, definition in ipairs(SERVICE_MUTATIONS) do
		local ok, service_class = pcall(require, definition.path)

		if ok and type(service_class) == "table" then
			for _, method_name in ipairs(definition.methods) do
				if type(service_class[method_name]) == "function" then
					local kind = definition.prefix .. "." .. method_name
					local hook_ok, hook_error = pcall(mod.hook, mod, service_class, method_name, function(original, service, ...)
						return Guard.intercept(kind, original, service, ...)
					end)

					if hook_ok then
						installed = installed + 1
						installed_hooks[#installed_hooks + 1] = { service_class, method_name }
					else
						log("error", "Could not hook " .. kind .. ": " .. tostring(hook_error))
					end
				end
			end
		end
	end

	log("info", string.format("Installed %d account-mutation interception hook(s).", installed))

	return installed > 0
end


Guard.SERVICE_MUTATIONS = SERVICE_MUTATIONS

return Guard
