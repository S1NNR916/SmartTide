local Promise = require("scripts/foundation/utilities/promise")

local Guard = {}
Guard.native85 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_contracts")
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
-- Native Darktide returns its count separately. Keep our tuple self-contained.
local function pack_values(...)
	return { n = select("#", ...), ... }
end
local unpack_values = table.unpack or unpack

local SERVICE_MUTATIONS = {
    {
        path = "scripts/backend/utilities/offer",
        methods = { "make_purchase" },
        prefix = "offer",
    },
	{
		path = "scripts/managers/data_service/services/store_service",
		methods = { "purchase_item", "purchase_item_with_wallet", "_decorate_item_purchase_promise" },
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
    Guard.progression_ready100=nil
    cancel_waiters65("CLAIM_RUNTIME_RECONFIGURED")
    if Guard.pump_family_reads87 then Guard.pump_family_reads87("CLAIM_RUNTIME_RECONFIGURED") end
    if Guard.retire_claim_read89 then Guard.retire_claim_read89('CLAIM_RUNTIME_RECONFIGURED') end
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
    if fence.manual108 and Guard.poll_manual108 then Guard.poll_manual108() end
	return fence.pending > 0
end
-- Read-only presentation observer; never admits a mutation or changes the
-- existing dispatch fence. External wallet-affecting promises are observed
-- independently from owned_call leases.
function Guard.wallet_pending66() return (fence.wallet_pending66 or 0)>0 end
function Guard.wallet_generation66() return fence.wallet_generation66 or 0 end

function Guard.set_active(value)
    if value~=true then Guard.progression_ready100=nil end
    if value~=true then cancel_waiters65("CLAIM_RUNTIME_DISABLED") end
	if active and value ~= true then
		fence.generation = fence.generation + 1
		generation = fence.generation
	end
	active = value == true
    if not active and Guard.pump_family_reads87 then Guard.pump_family_reads87("CLAIM_RUNTIME_DISABLED") end
    if not active and Guard.retire_claim_read89 then Guard.retire_claim_read89('CLAIM_RUNTIME_DISABLED') end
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
    return settle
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
		with_owned_call = function(callback,menu88)
			if epoch ~= fence.generation then return rejected("stale runtime dispatch") end
			return Guard.with_owned_call(callback,menu88)
		end,
	}
end

function Guard.with_owned_call(callback,menu88)
	if type(callback) ~= "function" then
		error("owned account mutation callback is unavailable")
	end
	if not active or generation ~= fence.generation or claim_active63 or fence.pending > 0 and fence.owner_generation ~= generation then
		return rejected("previous runtime dispatch")
	end

    if Guard.manual_start108 or fence.manual108 or claim_ports63 and claim_ports63.owner and claim_ports63.owner()=='native_store_manual99' then
        return rejected('native manual store operation99')
    end
    if menu88 and not menu88.valid() then return rejected('stale menu dispatch88') end
    local prior88=Guard.owned_scope88
    Guard.owned_scope88=menu88 or prior88
	owned_call_depth = owned_call_depth + 1
	local results = pack_values(pcall(callback))
	owned_call_depth = math.max(0, owned_call_depth - 1)
    Guard.owned_scope88=prior88

	if not results[1] then
		error(results[2],0)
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
function Guard.mastery_generation106() return mastery_read_generation67 end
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
        local mod_at_dispatch,finished109=host_mod,false
        local function settled()
            if finished109 then return end
            finished109=true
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
local receipt_reasons120={
    PURCHASE_REQUEST_INFLIGHT=true,OPTIONAL_LIFECYCLE_READ88=true,LIFECYCLE_OWNER_INFLIGHT=true,
    CONSECRATION_WRITE_INFLIGHT=true,PURCHASE_LOCAL_STORAGE_HELD105=true,CURIO_RARITY_TRANSITION_UNRESOLVED96=true,
    PURCHASE_JOURNAL_UNKNOWN64=true,PURCHASE_RECEIPT_UNRESOLVED64=true,PURCHASE_SCOPE_UNKNOWN110=true,
    resource_identity=true,journal_unknown=true,journal_preimage=true,journal_scope=true,resource_unknown=true,
    category_service=true,category_unknown=true,linked_progression110=true,journal_changed=true,
    VALIDATOR_UNAVAILABLE84=true,RAW_JOURNAL_PORT_UNAVAILABLE84=true,ACCOUNT_UNKNOWN=true,READ_ERROR=true,
    TERMINAL_TRANSITION_UNKNOWN94=true,RECEIPT_MAP_MISSING=true,ABSENT_UNINITIALIZED_OR_LOST=true,ACCOUNT_ENTRY_ABSENT=true,
    RECEIPT_PORT_UNAVAILABLE120=true,MENU56_OPTIONAL_READ=true,MENU56_READ_ONLY_MUTATION_QUALIFICATION89=true,
    MENU56_UNCLASSIFIED_COMPOSITE89=true,MENU56_AUTHORITATIVE_READBACK_PENDING=true,
    MENU56_READBACK_RECEIVED_NOT_SETTLED=true,MENU56_READBACK_UNRESOLVED=true,
    MENU56_NATIVE_RESULT_OBSERVED=true,MENU56_NATIVE_RESULT_UNKNOWN=true,MENU56_TERMINAL=true,
    MENU56_PURCHASE_LOCAL_PREPARE105=true,MENU56_MASTERY_DURABLE_INTENT89=true,MENU56_MASTERY_NATIVE_CALL_ENTERED=true,
    MENU56_NATIVE_CALL_ENTERED=true,MENU56_AUTHORITATIVE_SETTLEMENT89=true}
local function receipt_diagnostic120(reason,phase)
    local typed=receipt_reasons120[reason] and reason or 'UNCLASSIFIED_RECEIPT_DEPENDENCY120'
    log('warning','MASTERY63 receipt_dependency='..typed..' phase='..phase)
end
local function claim_reject63(reason)
    log("warning", "MASTERY63 state=" .. reason)
    return Promise.rejected({code="better_inventory_mastery_claim63",description=reason})
end
local function claim_context63(service)
    local m=Managers
    if not active or not service or not m or not m.data_service or m.data_service.mastery~=service then return nil end
    local saved,account,backend,save,auth=Guard.native85.account_scope85()
    local tracks=service._backend_interface and service._backend_interface.tracks
    if not account or not tracks then return nil end
    return {key=account..":"..saved..":"..tostring(rawget(_G,"BACKEND_ENV")),account=account,service=service,
        backend=backend,save=save,saved85=saved,env85=rawget(_G,"BACKEND_ENV"),auth85=auth,tracks85=tracks,epoch=generation}
end
function Guard.claim_phase87(ctx)
    return active and (not ctx.menu88 or ctx.menu88.valid()) and (not ctx.recovery or claim_ports63 and type(claim_ports63.context)=='function' and claim_ports63.context())
        and (not ctx.earned86 or claim_ports63 and type(claim_ports63.earned_context86)=='function'
            and claim_ports63.earned_context86() and (not claim_ports63.earned_continue87 or claim_ports63.earned_continue87()))
end
local function claim_current63(ctx)
    if ctx.retired89 then return false end
    local now=claim_context63(ctx.service)
    return now and now.key==ctx.key and now.backend==ctx.backend and now.save==ctx.save and now.saved85==ctx.saved85 and now.account==ctx.account and now.env85==ctx.env85 and now.auth85==ctx.auth85 and now.tracks85==ctx.tracks85 and now.epoch==ctx.epoch and fence.generation==ctx.epoch
        and (not ctx.menu88 or ctx.menu88.account_current88())
        and (ctx.settling87==true or Guard.claim_phase87(ctx))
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
-- Independent point spending must not race an uncertain earned-claim
-- intent for the same family. Keep the existing claim journal untouched.
function Guard.blessing_family_clear106(pattern)
    if type(pattern)~='string' or pattern=='' or Guard.has_pending() or claim_active63 then return false end
    local service=Managers and Managers.data_service and Managers.data_service.mastery
    local ctx=claim_context63(service)
    if not ctx or not claim_current63(ctx) then return false end
    local ok,local_root=pcall(host_mod.get,host_mod,CLAIM_JOURNAL63)
    local read,durable=pcall(Application.user_setting,'mods_settings',host_mod:get_name(),CLAIM_JOURNAL63)
    if not ok or not read or not same63(local_root,durable,0) then return false end
    local rows=claim_rows63(ctx)
    if not rows then return false end
    for family,row in pairs(rows) do
        if type(family)~='string' or type(row)~='table' then return false end
        if row.intent~=nil and (family==pattern or row.pattern~=family) then return false end
    end
    return true
end
-- A durable unresolved dispatch is not equivalent to an unavailable GET.
-- Only an exact native read can settle its own intent; never start another
-- earned claim merely because the unresolved family's retry timer is later.
function Guard.uncertain_rows87(ctx,rows,except)
    local found,ready=false,nil
    for pattern,row in pairs(rows or {}) do
        if pattern~=except and type(row)=='table' and row.intent~=nil then
            found=true
            if type(pattern)=='string' and row.pattern==pattern
                and (claim_retry63[ctx.key..':'..pattern] or 0)<=claim_time63
                and (not ready or pattern<ready) then ready=pattern end
        end
    end
    return found,ready
end
local function claim_save63(ctx,pattern,row)
    if not claim_current63(ctx) then return false end
    local rows,root=claim_rows63(ctx)
    if not rows then return false end
    if same63(rows[pattern],row,0) then
        local ok,disk=pcall(Application.user_setting,'mods_settings',host_mod:get_name(),CLAIM_JOURNAL63)
        if ok and type(disk)=='table' and same63(root,disk,0) then return true end
    end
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
-- Native conversion mutates tiers, and its cached definitions can contain old
-- reward.claimed flags. Use only a detached definition and this exact account
-- observation (root claims, not state.claims) as reward evidence.
function Guard.convert_track97(service,pattern,definition,raw)
    local state=type(raw)=='table' and raw.state
    if type(raw)~='table' then return nil,'TRACK_RESPONSE_ABSENT100' end
    if type(state)~='table' then return nil,'TRACK_STATE_ABSENT100' end
    if next(state)==nil then return nil,'TRACK_STATE_EXPLICIT_EMPTY100' end
    if type(state.xpTracked)~='number' or not (state.xpTracked>=0 and state.xpTracked<math.huge) then return nil,'TRACK_XP_UNVERIFIED100' end
    if state.rewarded~=nil and (type(state.rewarded)~='number' or state.rewarded< -1
        or state.rewarded~=math.floor(state.rewarded) or state.rewarded>=#definition.tiers) then return nil,'TRACK_REWARDED_INVALID100' end
    if raw.claims~=nil and type(raw.claims)~='table' then return nil,'TRACK_CLAIMS_INVALID100' end
    local detached=table.clone(definition)
    for i,tier in ipairs(detached.tiers) do
        if type(tier)~='table' or type(tier.xpLimit)~='number' or not (tier.xpLimit>=0 and tier.xpLimit<math.huge)
            or tier.rewards~=nil and type(tier.rewards)~='table' then return nil,'TRACK_TIER_DEFINITION_INVALID100' end
        if i>1 and tier.xpLimit<detached.tiers[i-1].xpLimit then return nil,'TRACK_TIER_ORDER_INVALID100' end
        for name,reward in pairs(tier.rewards or {}) do
            if type(name)~='string' or type(reward)~='table' then return nil,'TRACK_REWARD_DEFINITION_INVALID100' end
            reward.claimed=nil
        end
    end
    for k,claims in pairs(raw.claims or {}) do
        local n=tonumber(k)
        if type(k)~='string' or not n or n<0 or n~=math.floor(n) or tostring(n)~=k
            or n>(state.rewarded or -1) or not detached.tiers[n+1] or type(claims)~='table' then return nil,'TRACK_CLAIM_INDEX_INVALID100' end
        local rewards=detached.tiers[n+1].rewards
        local seen,count={},0
        for index,id in pairs(claims) do
            if type(index)~='number' or index<1 or index%1~=0 or type(id)~='string'
                or type(rewards)~='table' or type(rewards[id])~='table' or seen[id] then return nil,'TRACK_CLAIM_REWARD_INVALID100' end
            seen[id]=true;count=count+1
        end
        if count~=#claims then return nil,'TRACK_CLAIM_ARRAY_INVALID100' end
    end
    return service:_convert_mastery_data({id=pattern,mastery=detached,mastery_overview=raw,
        traits=service:_get_traits_data_by_mastery_id(pattern)})
end
local function claim_valid63(data,pattern)
    return type(data)=="table" and data.mastery_id==pattern and type(data.current_xp)=="number"
        and data.current_xp>=0 and data.current_xp<math.huge and type(data.claimed_level)=="number"
        and data.claimed_level>=-1 and data.claimed_level==math.floor(data.claimed_level)
        and type(data.mastery_level)=="number" and type(data.milestones)=="table" and #data.milestones>0
        and data.mastery_level>=0 and data.mastery_level<=#data.milestones
        and data.claimed_level<data.mastery_level and data.mastery_level==math.floor(data.mastery_level)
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
function Guard.rewards_settled89(data,pattern)
    if not claim_valid63(data,pattern) then return false end
    local ok,need,why=pcall(claim_next63,data)
    return ok and need==nil and why==nil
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
-- A native canceled Promise never calls ordinary error handlers. Keep the
-- read-only consumer independent of the shared native metadata/GET promises.
Guard.family_reads87={}
Guard.family_evidence101=setmetatable({},{__mode='k'})
function Guard.pump_family_reads87(reason)
    for work in pairs(Guard.family_reads87) do
        local native=work.native
        local child=work.child
        local canceled=native and type(native.is_canceled)=='function' and native:is_canceled()
            or child and type(child.is_canceled)=='function' and child:is_canceled()
        local checked,qualified=false,false
        if work.ctx and not reason then checked,qualified=pcall(claim_current63,work.ctx) end
        if reason or not checked or not qualified or claim_time63>=work.deadline or canceled then
            work.finish(false,reason or canceled and 'FAMILY_READ_CANCELED87' or 'FAMILY_READ_EXPIRED_OR_CONTEXT_CHANGED87')
        elseif not work.promise:is_pending() then
            work.finish(false,'FAMILY_READ_CONSUMER_RETIRED87')
        end
    end
end
function Guard.track_mapping97(service,pattern,track)
    if type(pattern)~='string' or not track or type(service._mastery_tracks)~='table'
        or type(service._mastery_track_ids)~='table' or type(service._mastery_track_ids_inverted)~='table'
        or service._mastery_track_ids[pattern]~=track or service._mastery_track_ids_inverted[track]~=pattern then return false end
    local found=false
    for id,definition in pairs(service._mastery_tracks) do
        if type(definition)=='table' and type(definition.data)=='table' and definition.data.pattern==pattern then
            if id~=track or definition.id~=track or found then return false end
            found=true
        end
    end
    return found
end
-- A live single-family caller may earn points on its own track while
-- another family retains an uncertain points reward. This is not a
-- recovery or retry of the old row. Tiers and other reward kinds stay held.
local function separate_points119(ctx,rows,pattern,entered124)
    local service=ctx.service
    local ids=service and service._mastery_track_ids
    if type(ids)~='table' or not Guard.track_mapping97(service,pattern,ids[pattern]) then return false end
    local live,root=claim_rows63(ctx)
    local ok,disk=pcall(Application.user_setting,'mods_settings',host_mod:get_name(),CLAIM_JOURNAL63)
    if not live or not ok or not same63(root,disk,0) or not same63(rows,live,0) or not claim_current63(ctx) then return false end
    local found=false
    for family,r in pairs(rows) do
        if type(r)~='table' or r.pattern~=family then return false end
        local q=r.intent
        if q~=nil and family==pattern and entered124 then
            if not same63(q,entered124,0) then return false end
        elseif q~=nil then
            if family==pattern or ids[family]==ids[pattern] or not Guard.track_mapping97(service,family,ids[family])
                or type(q)~='table' or (q.kind~='tier' and (q.kind~='reward' or q.reward~='mastery_points'))
                or type(q.index)~='number' or not (q.index>=0 and q.index<math.huge and q.index==math.floor(q.index))
                then return false end
            local tiers=service._mastery_tracks[ids[family]].tiers
            local tier=type(tiers)=='table' and tiers[q.index+1]
            local pay=type(tier)=='table' and type(tier.rewards)=='table' and tier.rewards.mastery_points
            if type(tier)~='table' then return false end
            if q.kind=='reward' and (type(pay)~='table' or type(pay.stats)~='table' or type(pay.stats.points)~='number'
                or not (pay.stats.points>0 and pay.stats.points<math.huge)) then return false end
            found=true
        end
    end
    return found
end
local function claim_read63(ctx,pattern)
    local service=ctx.service
    local tracks=ctx.tracks85
    if not claim_current63(ctx) or not tracks or type(tracks.get_track_state)~="function" or type(tracks.get_track)~="function"
        or type(service._get_masteries_tracks)~="function" or type(service._convert_mastery_data)~="function"
        or type(service._get_traits_data_by_mastery_id)~="function" then return claim_reject63("NATIVE_TRACK_READ_PORT_UNKNOWN") end
    local count=0;for _ in pairs(Guard.family_reads87) do count=count+1 end
    if count>=64 then return claim_reject63('FAMILY_READ_LIMIT87') end
    local consumer=Promise.new()
    local work={ctx=ctx,pattern=pattern,deadline=claim_time63+45,promise=consumer,
        rev=mastery_read_generation67,economic100=host_mod._bi_economic_revision53 or 0}
    Guard.family_reads87[work]=true
    local function current()
        if Guard.family_reads87[work]~=true or not work.promise or not work.promise:is_pending()
            or claim_time63>=work.deadline or work.rev~=mastery_read_generation67
            or work.economic100~=(host_mod._bi_economic_revision53 or 0) then return false end
        local ok,qualified=pcall(claim_current63,work.ctx)
        return ok and qualified
    end
    local function finish(ok,value)
        if not Guard.family_reads87[work] then return end
        Guard.family_reads87[work]=nil
        local promise=work.promise
        work.ctx=nil;work.promise=nil;work.native=nil;work.child=nil;work.finish=nil;work.definition=nil
        if promise:is_pending() then
            if ok then promise:resolve(value)
            else promise:reject(type(value)=='table' and value or {code='better_inventory_mastery_claim65',description=value or 'FAMILY_READ_FAILED87'}) end
        end
    end
    work.finish=finish
    local function launch(fn,consume)
        if not current() then finish(false,'FAMILY_READ_CONTEXT_CHANGED87');return end
        local ok,native=pcall(fn,work.ctx)
        if not ok or type(native)~='table' or type(native.next)~='function' then finish(false,'FAMILY_READ_START_FAILED87');return end
        work.native=native
        local attached,child=pcall(native.next,native,function(value)
            if not current() then finish(false,'FAMILY_READ_CONTEXT_CHANGED87');return end
            local accepted,err=pcall(consume,value,work.ctx)
            if not accepted then finish(false,'FAMILY_READ_CONVERSION_FAILED87') end
        end,function(err) finish(false,err or 'FAMILY_READ_REJECTED87') end)
        if not attached then finish(false,'FAMILY_READ_BIND_FAILED87')
        elseif Guard.family_reads87[work] and work.native==native then work.child=child end
    end
    launch(function(c)return c.service:_get_masteries_tracks() end,function(_,c)
        local track=c.service:get_track_id(work.pattern)
        if not Guard.track_mapping97(c.service,work.pattern,track) then finish(false,'TRACK_MAPPING_UNKNOWN97');return end
        launch(function(now)return now.tracks85:get_track(track) end,function(definition,qualified)
            if type(definition)~='table' or definition.id~=track or type(definition.data)~='table'
                or definition.data.pattern~=work.pattern or type(definition.tiers)~='table' or #definition.tiers==0
                or not Guard.track_mapping97(qualified.service,work.pattern,track) then finish(false,'TRACK_DEFINITION_UNKNOWN');return end
            work.definition=definition
            launch(function(now)return now.tracks85:get_track_state(track,now.account) end,function(raw,now)
                if not Guard.track_mapping97(now.service,work.pattern,track) then finish(false,'TRACK_MAPPING_UNKNOWN97');return end
                -- The native port projects body.track, so nil carries no
                -- authoritative state or proof of a valid empty envelope.
                if raw==nil then finish(false,'TRACK_RESPONSE_ABSENT100');return end
                if type(raw)~='table' then finish(false,'TRACK_RESPONSE_MALFORMED101');return end
                if raw.id~=nil and raw.id~=track then finish(false,'CONTRADICTORY_TRACK_ID97');return end
                -- Exact get_track_state(track,account) returns body.track, not a bulk keyed row.
                -- Its optional echoed ID may be absent; the live exact request and definition
                -- bind identity. Never synthesize XP or claims for an empty response.
                local bound=copy63(raw);bound.id=track
                local ok,data,reason=pcall(Guard.convert_track97,now.service,work.pattern,work.definition,bound)
                if not ok then finish(false,'TRACK_NATIVE_CONVERSION_EXCEPTION100');return end
                if not claim_valid63(data,work.pattern) then finish(false,reason or 'TRACK_CONVERTED_STATE_INVALID100');return end
                Guard.family_evidence101[data]={ctx=now,rev=work.rev,economic100=work.economic100,at=claim_time63}
                finish(true,data)
            end)
        end)
    end)
    return consumer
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
-- Weak result identity: the shared bulk map is never mutated by a consumer.
Guard.progression_evidence96=setmetatable({},{__mode='k'})
function Guard.progression_view100(source)
    local view={}
    for pattern,data in pairs(source) do view[pattern]=table.clone_instance(data) end
    local evidence=Guard.progression_evidence96[source]
    if evidence then
        for pattern,data in pairs(evidence.exact98 or {}) do
            if claim_valid63(data,pattern) then view[pattern]=table.clone_instance(data) end
        end
    end
    Guard.progression_evidence96[view]=evidence
    return view
end
function Guard.progression_reasons100(tracks)
    local e=Guard.progression_evidence96[tracks]
    if not Guard.progression_observation_current100(e) then return nil end
    local reasons=copy63(e.reasons)
    for pattern,reason in pairs(e.outcomes100 or {}) do reasons[pattern]=reason end
    return reasons
end
function Guard.progression_observation_current100(e)
    return e and claim_current63(e.ctx) and e.rev==mastery_read_generation67
        and e.economic100==(host_mod._bi_economic_revision53 or 0) and claim_time63<e.at+45
end
function Guard.progression_current101(tracks)
    return Guard.progression_observation_current100(Guard.progression_evidence96[tracks])==true
end
-- A detached cookie proves only that discovery still sees the same
-- snapshot. Never register bulk rows as exact family write witnesses.
function Guard.discovery_cookie107(tracks)
    local e=Guard.progression_evidence96[tracks]
    if not Guard.progression_observation_current100(e) then return nil end
    e.cookie107=e.cookie107 or {}
    return e.cookie107
end
function Guard.family_current101(data)
    return Guard.progression_observation_current100(Guard.family_evidence101[data])==true
end
function Guard.read_progression68(service)
    local ctx=claim_context63(service)
    local port=service and service._backend_interface and service._backend_interface.tracks
    if not ctx or not claim_current63(ctx) or not port or type(port.get_track_state)~='function'
        or type(service._get_masteries_tracks)~='function' or type(service._convert_mastery_data)~='function'
        or type(service._get_traits_data_by_mastery_id)~='function' then return claim_reject63('PROGRESSION_READ_PORT_UNKNOWN68') end
    local rev=mastery_read_generation67
    local economic=host_mod._bi_economic_revision53 or 0
    local ready=Guard.progression_ready100
    if ready and Guard.progression_observation_current100(Guard.progression_evidence96[ready])
        and Guard.progression_evidence96[ready].ctx.service==service and not Guard.has_pending() then
        return Promise.resolved(Guard.progression_view100(ready))
    end
    Guard.progression_ready100=nil
    local prior=progression_read68
    if prior and prior.ctx.key==ctx.key and prior.ctx.service==service and prior.ctx.backend==ctx.backend
        and prior.ctx.save==ctx.save and prior.ctx.saved85==ctx.saved85 and prior.ctx.account==ctx.account and prior.ctx.env85==ctx.env85 and prior.ctx.auth85==ctx.auth85 and prior.ctx.tracks85==ctx.tracks85
        and prior.ctx.epoch==ctx.epoch and prior.rev==rev and prior.economic100==economic and prior.promise and prior.promise:is_pending() then
        return prior.promise:next(Guard.progression_view100)
    end
    if prior and prior.promise and prior.promise:is_pending() then prior.promise:reject('PROGRESSION_SUPERSEDED86') end
    local work={ctx=ctx,rev=rev,economic100=economic,deadline=claim_time63+45,promise=Promise.new()};progression_read68=work
    local function current() return progression_read68==work and claim_current63(ctx) and mastery_read_generation67==rev
        and (host_mod._bi_economic_revision53 or 0)==economic end
    local function clear() if progression_read68==work then progression_read68=nil end end
    local function fail86(err)
        clear();if work.promise:is_pending() then work.promise:reject(err) end
    end
    local started,metadata=pcall(service._get_masteries_tracks,service)
    if not started or type(metadata)~='table' or type(metadata.next)~='function' then
        fail86('PROGRESSION_METADATA_START_FAILED86');return work.promise
    end
    work.native=metadata
    local chain=metadata:next(function()
        if not current() then return claim_reject63('PROGRESSION_CONTEXT_CHANGED68') end
        local read=port:get_track_state(nil,ctx.account);work.native=read
        return read
    end):next(function(raw)
        if not current() or type(raw)~='table' or type(service._mastery_tracks)~='table'
            or type(service._mastery_track_ids)~='table' then return claim_reject63('PROGRESSION_TRACK_STATE_UNKNOWN68') end
        local result,seen,reasons,outcomes={},{},{},{}
        for id,definition in pairs(service._mastery_tracks) do
            local pattern=type(definition)=='table' and type(definition.data)=='table' and definition.data.pattern
            local observed=raw[id]
            if type(pattern)=='string' and pattern~='' then
                if seen[pattern] then result[pattern]=nil;reasons[pattern]='CONTRADICTORY_PATTERN96'
                elseif definition.id~=id or service._mastery_track_ids[pattern]~=id
                    or type(service._mastery_track_ids_inverted)~='table' or service._mastery_track_ids_inverted[id]~=pattern
                    or type(definition.tiers)~='table' or #definition.tiers==0 then reasons[pattern]='TRACK_DEFINITION_UNKNOWN96'
                elseif observed==nil then reasons[pattern]='BULK_RECORD_ABSENT96'
                elseif type(observed)=='table' and observed.id~=nil and observed.id~=id then reasons[pattern]='CONTRADICTORY_TRACK_ID97'
                elseif type(observed)=='table' and observed.id==id then
                    local ok,data,reason=pcall(Guard.convert_track97,service,pattern,definition,observed)
                    if ok and claim_valid63(data,pattern) then result[pattern]=data
                    else reasons[pattern]='TRACK_CONVERSION_UNKNOWN96'
                        outcomes[pattern]=not ok and 'TRACK_NATIVE_CONVERSION_EXCEPTION100' or reason or 'TRACK_CONVERTED_STATE_INVALID100' end
                else reasons[pattern]='BULK_STATE_INVALID96';outcomes[pattern]='BULK_TRACK_ID_UNVERIFIED100' end
                seen[pattern]=true
            end
        end
        Guard.progression_evidence96[result]={ctx=ctx,rev=rev,economic100=economic,reasons=reasons,outcomes100=outcomes,at=claim_time63}
        return result
    end)
    work.chain=chain
    chain:next(function(value)
        if not current() then fail86('PROGRESSION_CONTEXT_CHANGED86');return end
        clear();if work.promise:is_pending() then
            Guard.progression_ready100=value
            work.promise:resolve(value)
        end
    end,fail86)
    return work.promise:next(Guard.progression_view100)
end
-- Recover missing or malformed bulk state with a unique, qualified native
-- mapping. A rejected bulk GET, denied read, contradictory ID or definition
-- never authorizes recovery. Use the existing exact native family consumer.
function Guard.qualify_required96(service,tracks,required,earned_only97)
    local evidence=type(tracks)=='table' and Guard.progression_evidence96[tracks]
    if not evidence or type(required)~='table' then return Promise.resolved(tracks) end
    local ctx=evidence.ctx
    local function current()
        return ctx.service==service and Guard.progression_observation_current100(evidence) and not Guard.has_pending()
            and (not earned_only97 or claim_ports63 and claim_ports63.earned_context86
                and claim_ports63.earned_context86() and claim_ports63.earned_discover86
                and claim_ports63.earned_discover86())
    end
    if not current() then return claim_reject63('REQUIRED_TRACK_CONTEXT_CHANGED96') end
    local result=Guard.progression_view100(tracks)
    evidence.outcomes100=evidence.outcomes100 or {}
    local Global=Guard.progression_global96
    if not Global then
        Global=host_mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_mastery_global146')
        Guard.progression_global96=Global
    end
    local function usable(data,pattern)
        if not claim_valid63(data,pattern) then return false,'TRACK_CONVERTED_STATE_INVALID100' end
        if earned_only97 then
            local ok,_,why=pcall(claim_next63,data)
            return ok and why==nil,not ok and 'TRACK_CLAIM_ANALYSIS_EXCEPTION100' or why
        end
        local ok,step,why=pcall(Global.analyze,data,100)
        return ok and step~=nil,not ok and 'TRACK_GLOBAL_ANALYSIS_EXCEPTION100' or why
    end
    -- One observation owns the budget and its positive exact reads. The
    -- caller receives a detached map; concurrent consumers never mutate bulk.
    evidence.exact98=evidence.exact98 or {}
    local missing={}
    for pattern in pairs(required) do
        local reason=evidence.reasons[pattern]
        if type(pattern)=='string' then
            local exact=evidence.exact98[pattern]
            if claim_valid63(exact,pattern) then result[pattern]=table.clone_instance(exact) end
            if usable(exact,pattern) then evidence.outcomes100[pattern]=nil
            elseif not usable(tracks[pattern],pattern) and (reason=='BULK_RECORD_ABSENT96'
                or reason=='BULK_STATE_INVALID96' or reason=='TRACK_CONVERSION_UNKNOWN96'
                or reason==nil and (tracks[pattern]~=nil or Guard.track_mapping97(service,pattern,
                    type(service._mastery_track_ids)=='table' and service._mastery_track_ids[pattern]))) then
                -- Missing from both maps is not a negative result. Admit an
                -- exact read only through the existing verified native mapping.
                missing[#missing+1]=pattern
                if tracks[pattern]~=nil then local _,why=usable(tracks[pattern],pattern);evidence.outcomes100[pattern]=why end
            elseif not usable(tracks[pattern],pattern) and reason==nil then
                evidence.reasons[pattern]='TRACK_MAPPING_UNKNOWN99';evidence.outcomes100[pattern]='TRACK_MAPPING_UNKNOWN99'
            end
        end
    end
    table.sort(missing)
    if #missing==0 then return Promise.resolved(result) end
    local retry=Guard.progression_retry96
    if not retry or retry.key~=ctx.key or retry.auth~=ctx.auth85 or retry.backend~=ctx.backend
        or retry.save~=ctx.save or retry.service~=service or retry.epoch~=ctx.epoch
        or retry.saved~=ctx.saved85 or retry.account~=ctx.account or retry.env~=ctx.env85 or retry.tracks~=ctx.tracks85 then
        retry={key=ctx.key,auth=ctx.auth85,backend=ctx.backend,save=ctx.save,service=service,epoch=ctx.epoch,
            saved=ctx.saved85,account=ctx.account,env=ctx.env85,tracks=ctx.tracks85,due={},reasons100={}}
        Guard.progression_retry96=retry
    end
    retry.reasons100=retry.reasons100 or {}
    local pending=0
    for pattern,due in pairs(retry.due) do
        if due<=claim_time63 then retry.due[pattern]=nil;retry.reasons100[pattern]=nil else pending=pending+1 end
    end
    -- For earned-only discovery, rotate the missing-family window, rather
    -- than repeatedly inspecting the same first twelve absent records.
    local cursor=earned_only97 and retry.earned_cursor97 or retry.global_cursor98
    if cursor then
        local first=1
        while first<=#missing and missing[first]<=cursor do first=first+1 end
        if first>1 and first<=#missing then
            local rotated={}
            for i=first,#missing do rotated[#rotated+1]=missing[i] end
            for i=1,first-1 do rotated[#rotated+1]=missing[i] end
            missing=rotated
        end
    end
    local function step(index)
        if not current() then return claim_reject63('REQUIRED_TRACK_CONTEXT_CHANGED96') end
        while index<=#missing do
            local name=missing[index]
            local exact=evidence.exact98[name]
            if claim_valid63(exact,name) then result[name]=table.clone_instance(exact) end
            if usable(exact,name) then evidence.outcomes100[name]=nil;index=index+1
            elseif retry.due[name] then evidence.outcomes100[name]=retry.reasons100[name] or 'TRACK_READ_INFLIGHT_OR_COOLDOWN100';index=index+1
            else break end
        end
        pending=0;for _ in pairs(retry.due) do pending=pending+1 end
        if index>#missing or (evidence.admitted98 or 0)>=12 or pending>=64 or evidence.denied98 then
            for i=index,#missing do
                local name=missing[i]
                evidence.outcomes100[name]=retry.reasons100[name] or evidence.outcomes100[name]
                    or (evidence.denied98 and 'TRACK_OBSERVATION_ACCESS_HOLD100' or 'TRACK_READ_BUDGET_EXHAUSTED100')
            end
            return Promise.resolved(result)
        end
        local pattern=missing[index]
        evidence.admitted98=(evidence.admitted98 or 0)+1;pending=pending+1
        if earned_only97 then retry.earned_cursor97=pattern else retry.global_cursor98=pattern end
        retry.due[pattern]=claim_time63+120;retry.reasons100[pattern]='TRACK_READ_INFLIGHT100'
        return Guard.read_claim63(service,pattern):next(function(data)
            if not current() then return claim_reject63('REQUIRED_TRACK_CONTEXT_CHANGED96') end
            -- Only a current, independently valid exact observation is cached.
            -- Earned validity never confers global economic curve authority.
            if claim_valid63(data,pattern) then evidence.exact98[pattern]=table.clone_instance(data) end
            local valid,why=usable(data,pattern)
            if valid then result[pattern]=data;retry.due[pattern]=nil;retry.reasons100[pattern]=nil;evidence.outcomes100[pattern]=nil;pending=pending-1
            else retry.reasons100[pattern]=why or 'TRACK_CONVERTED_STATE_INVALID100';evidence.outcomes100[pattern]=retry.reasons100[pattern] end
            return step(index+1)
        end,function(err)
            if not current() then return claim_reject63('REQUIRED_TRACK_CONTEXT_CHANGED96') end
            local code=type(err)=='table' and tonumber(err.code)
            local why=type(err)=='table' and err.description or err
            -- Retain only controlled reason codes, never a backend body or identity.
            local reason=type(why)=='string' and (why:match('^TRACK_[A-Z0-9_]+$') or why:match('^FAMILY_READ_[A-Z0-9_]+$')
                or why=='CONTRADICTORY_TRACK_ID97' and why) or 'TRACK_NATIVE_READ_REJECTED100'
            if code==401 or code==403 then
                reason=code==403 and 'TRACK_NATIVE_FORBIDDEN100' or 'TRACK_NATIVE_UNAUTHORIZED100'
                retry.due[pattern]=claim_time63+600;evidence.denied98=true
            elseif code==404 then reason='TRACK_NATIVE_NOT_FOUND100' end
            retry.reasons100[pattern]=reason;evidence.outcomes100[pattern]=reason
            return step(index+1)
        end)
    end
    return step(1)
end
function Guard.read_required_progression96(service,required)
    return Guard.read_progression68(service):next(function(tracks)
        return Guard.qualify_required96(service,tracks,required)
    end)
end
function Guard.pump_progression_read86()
    local ready=Guard.progression_ready100
    if ready and not Guard.progression_observation_current100(Guard.progression_evidence96[ready]) then Guard.progression_ready100=nil end
    local work=progression_read68
    if not work then return end
    local function cancelled(p) return p and type(p.is_canceled)=='function' and p:is_canceled() end
    if not claim_current63(work.ctx) or work.rev~=mastery_read_generation67
        or work.economic100~=(host_mod._bi_economic_revision53 or 0) or claim_time63>=work.deadline or cancelled(work.native) or cancelled(work.chain) then
        progression_read68=nil
        if work.promise:is_pending() then work.promise:reject('PROGRESSION_READ_RETIRED86') end
    end
end
-- OFFLINE67: one qualified account read shared by every owned Mk and operative.
-- Read only; the existing claim/extraction transaction owner is unchanged.
function Guard.invalidate_mastery_snapshot67()
    Guard.progression_ready100=nil
    mastery_read_generation67=mastery_read_generation67+1
end
local function mastery_context_same67(a,b)
    return a and b and a.key==b.key and a.service==b.service and a.backend==b.backend and a.save==b.save and a.saved85==b.saved85 and a.account==b.account and a.env85==b.env85 and a.auth85==b.auth85 and a.tracks85==b.tracks85 and a.epoch==b.epoch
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
    -- Native Promise.cancel clears its continuation queue without rejection.
    -- An explicitly cancelled optional read must not strand this cache latch.
    local read=cache.read83
    if cache.inflight and read then
        local function cancelled(p)
            return p and type(p.is_canceled)=="function" and p:is_canceled()
        end
        if now>=(read.deadline87 or 0) or read.rev87~=rev or cancelled(read.metadata) or cancelled(read.state) or cancelled(read.chain) then
            cache.read83=nil;cache.inflight=false;cache.result=nil;cache.next_read=now+15
        end
    end
    local verified=cache.result and cache.rev==rev and now<cache.expires and cache.result or nil
    if verified and now<cache.refresh then return verified,"MASTERY_NATIVE_READY" end
    if cache.inflight or now<cache.next_read or Guard.has_pending() then
        return verified,verified and "MASTERY_NATIVE_READY_REFRESH_PENDING" or "MASTERY_READ_PENDING"
    end
    read={deadline87=now+45,rev87=rev};cache.read83=read;cache.inflight=true;cache.next_read=now+8
    local function current_read() return mastery_cache67==cache and cache.read83==read end
    local function fail()
        if current_read() then
            cache.read83=nil;cache.inflight=false;cache.result=nil;cache.next_read=math.max(cache.next_read,cache.last_now+15)
        end
    end
    local ok,promise=pcall(function()
        read.metadata=service:_get_masteries_tracks()
        read.chain=read.metadata:next(function()
            if not current_read() or not claim_current63(ctx) or mastery_read_generation67~=rev then
                return Promise.rejected("MASTERY_CONTEXT_CHANGED")
            end
            read.state=tracks:get_track_state(nil,ctx.account)
            return read.state
        end)
        return read.chain
    end)
    if not ok or not promise or type(promise.next)~="function" then fail();return nil,"MASTERY_READ_UNAVAILABLE" end
    promise:next(function(raw)
        if not current_read() then return end
        if not claim_current63(ctx) or mastery_read_generation67~=rev then
            cache.read83=nil;cache.inflight=false;cache.result=nil;return
        end
        local result=qualify_mastery67(service,raw)
        if not result then fail();return end
        cache.read83=nil;cache.inflight=false
        cache.result=result;cache.rev=rev;cache.refresh=cache.last_now+30;cache.expires=cache.last_now+90
    end):catch(fail)
    return verified,verified and "MASTERY_NATIVE_READY_REFRESH_PENDING" or "MASTERY_READ_PENDING"
end
local function waiter_context65(ctx,w)
    return ctx and w.ctx.key==ctx.key and w.ctx.service==ctx.service and w.ctx.backend==ctx.backend and w.ctx.save==ctx.save and w.ctx.saved85==ctx.saved85 and w.ctx.account==ctx.account and w.ctx.env85==ctx.env85 and w.ctx.auth85==ctx.auth85 and w.ctx.tracks85==ctx.tracks85 and w.ctx.epoch==ctx.epoch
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
    ctx.settling87=false
    local service=ctx.service
    local writes=0
    local function step(initial84)
        if not claim_current63(ctx) then return claim_reject63("CONTEXT_CHANGED") end
        local read=initial84 and Promise.resolved(initial84) or claim_read63(ctx,pattern)
        return read:next(function(data)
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
                settle_waiters65(ctx,pattern,data)
                log("info","MASTERY63 family="..pattern.." state=SETTLED xp="..data.current_xp.." claimed="..data.claimed_level.." cap="..cap)
                return data
            end
            -- An acknowledged mutation can be read back after phase loss,
            -- but the next distinct native write requires fresh admission.
            if ctx.recovery_only87 or Guard.uncertain_rows87(ctx,rows,pattern)
                and not (ctx.points119==pattern and (next_claim.kind=='tier' or next_claim.kind=='reward' and next_claim.reward=='mastery_points')
                    and separate_points119(ctx,rows,pattern)) then
                return claim_reject63('RECOVERY_ONLY_HANDOFF87')
            end
            if not Guard.claim_phase87(ctx) then return claim_reject63('CLAIM_PHASE_LOST_BEFORE_NEXT_WRITE87') end
            ctx.settling87=false
            if writes>=32 then return claim_reject63("BOUNDED_CLAIM_CONTINUATION") end
            local track=type(service.get_track_id)=="function" and service:get_track_id(pattern)
            if not ((type(track)=="string" and track~="") or (type(track)=="number" and track>=0 and track<math.huge and track==math.floor(track))) or not claim_current63(ctx) then return claim_reject63("NATIVE_TRACK_UNKNOWN") end
            local tracks=service._backend_interface and service._backend_interface.tracks
            if next_claim.kind=="tier" and type(service.claim_level)~="function" or next_claim.kind=="reward" and (not tracks or type(tracks.claim_track_tier_reward)~="function") then return claim_reject63("NATIVE_CLAIM_PORT_UNAVAILABLE") end
            if ctx.native_track84 then
                local ready,why
                if claim_ports63 and claim_ports63.native_receipt_ready84 then ready,why=claim_ports63.native_receipt_ready84(pattern)
                else why='RECEIPT_PORT_UNAVAILABLE120' end
                if not ready then
                    receipt_diagnostic120(why,'BEFORE_INTENT')
                    return claim_reject63('NATIVE_RECEIPT_CONTEXT_HOLD84')
                end
            end
            -- A failed durable intent write can itself be uncertain. Mark
            -- entry before persistence, not after returning from it.
            if ctx.menu88 and not ctx.menu88.begin_mutation88('MASTERY_DURABLE_INTENT89') then
                return claim_reject63('MENU56_CLAIM_CONTEXT_CHANGED_BEFORE_INTENT89')
            end
            ctx.intent_attempt89=true
            row=copy63(row);row.intent=next_claim
            if not claim_save63(ctx,pattern,row) then return claim_reject63("CLAIM_INTENT_PERSIST_FAILED") end
            if not claim_current63(ctx) or not Guard.claim_phase87(ctx) then
                return claim_reject63("CONTEXT_CHANGED_AFTER_INTENT")
            end
            local latest=claim_rows63(ctx)
            if not latest or not same63(latest[pattern],row,0) or Guard.uncertain_rows87(ctx,latest,pattern)
                and not (ctx.points119==pattern and (next_claim.kind=='tier' or next_claim.kind=='reward' and next_claim.reward=='mastery_points')
                    and separate_points119(ctx,latest,pattern,next_claim)) then
                return claim_reject63('CLAIM_SCOPE_CHANGED_AFTER_INTENT124')
            end
            if ctx.native_track84 then
                local ready,why=claim_ports63.native_receipt_ready84(pattern)
                if not ready then
                    receipt_diagnostic120(why,'AFTER_INTENT')
                    return claim_reject63("CONTEXT_CHANGED_AFTER_INTENT")
                end
            end
            if ctx.menu88 and not ctx.menu88.begin_mutation88('MASTERY_NATIVE_CALL_ENTERED') then
                return claim_reject63('MENU56_CLAIM_CONTEXT_CHANGED_AFTER_INTENT88')
            end
            writes=writes+1
            ctx.settling87=true
            invalidate_economic53("mastery.claim_levels_by_new_exp",data)
            log("info","MASTERY63 family="..pattern.." state=NATIVE_DISPATCH kind="..next_claim.kind.." tier="..next_claim.index)
            -- Exact native 1.14.1 single-tier and missing-reward ports; no
            -- projected XP, no claim of an unearned tier, no replay of intent.
            local native
            ctx.native_entered89=true
            if next_claim.kind=="tier" then native=service:claim_level(data,next_claim.index)
            else native=tracks:claim_track_tier_reward(track,next_claim.index,next_claim.reward) end
            if type(native)~="table" or type(native.next)~="function" then return claim_reject63("NATIVE_CLAIM_PROMISE_UNKNOWN") end
            observe_settlement(native)
            return native:next(function() return step() end):catch(function(err)
                log("warning","MASTERY65 state=CLAIM_OR_READBACK_UNRESOLVED family="..pattern)
                return Promise.rejected(err or {code="better_inventory_mastery_claim65",description="CLAIM_OR_READBACK_UNRESOLVED"})
            end)
        end)
    end
    local counted
    local function clear_count()
        local witness=counted;counted=nil
        if ctx.clear_count89==clear_count then ctx.clear_count89=nil end
        if not witness then return end
        -- The native remover indexes the CURRENT track map. A stale service
        -- or replaced counter table must never debit a successor's counter.
        if service._track_claim_in_progress==witness.counter and type(witness.counter[witness.track])=='number'
            and witness.counter[witness.track]>0 then
            local remaining=witness.counter[witness.track]-1
            witness.counter[witness.track]=remaining>0 and remaining or nil
        end
    end
    -- The track catalogue is established by the first native read, so the
    -- native in-progress counter is entered only after track identity exists.
    return claim_read63(ctx,pattern):next(function(data)
        if not claim_current63(ctx) or not claim_valid63(data,pattern) then return claim_reject63("INITIAL_TRACK_READ_UNKNOWN") end
        if type(service.is_mastery_claim_in_progress)=="function" and service:is_mastery_claim_in_progress(pattern) then return claim_reject63("NATIVE_CLAIM_IN_PROGRESS") end
        local track=service:get_track_id(pattern)
        if type(service._add_mastery_claim_count)=='function' and type(service._track_claim_in_progress)=='table' and track then
            local counter=service._track_claim_in_progress
            service:_add_mastery_claim_count(pattern);counted={counter=counter,track=track}
            ctx.clear_count89=clear_count
        else return claim_reject63('NATIVE_CLAIM_COUNT_UNKNOWN87') end
        return step(data)
    end):next(function(data) clear_count();return data end):catch(function(err) clear_count();return Promise.rejected(err) end)
end
local function claim_run63(ctx,patterns,bulk,lease)
    if claim_active63 then
        if lease and claim_ports63 and type(claim_ports63.release)=='function' then pcall(claim_ports63.release,'mastery_claim63',lease) end
        return claim_reject63("CLAIM_OWNER_BUSY")
    end
    ctx.lease65=lease
    local running={ctx=ctx,lease=lease,deadline89=claim_time63+45};claim_active63=running
    local release=claim_ports63 and claim_ports63.release
    local function finish()
        if running.finished then return end
        running.finished=true;running.chain89=nil;running.retire89=nil
        if claim_active63==running then claim_active63=nil end
        if lease and type(release)=='function' then pcall(release,'mastery_claim63',lease) end
    end
    local result={}
    local failure
    local chain=Promise.resolved()
    for _,pattern in ipairs(patterns) do
        local family=pattern
        chain=chain:next(function()
            if not claim_current63(ctx) then return claim_reject63('CONTEXT_CHANGED') end
            running.deadline89=claim_time63+45
            return claim_family63(ctx,family):next(function(data)
                result[family]=data;claim_retry63[ctx.key..':'..family]=nil
                settle_waiters65(ctx,family,data)
            end):catch(function(err)
                -- The retired read has already handed off its exact row. A late
                -- rejection has no authority over a successor's retry or waiter.
                if ctx.retired89 then return Promise.rejected(err) end
                failure=failure or err
                local rows=claim_rows63(ctx);local row=rows and rows[family]
                local why=type(err)=='table' and err.description
                local read_retired=type(why)=='string' and (why:match('^FAMILY_READ_')
                    or why=='CLAIM_PHASE_LOST_BEFORE_NEXT_WRITE87' or why=='CONTEXT_CHANGED'
                    or why=='NATIVE_READBACK_UNKNOWN' or why=='NATIVE_TRACK_READ_PORT_UNKNOWN' or why=='RECOVERY_ONLY_HANDOFF87')
                local handoff=read_retired and (ctx.native_track84 or ctx.menu88 or ctx.earned86 or ctx.recovery or ctx.recovery_only87 or why=='RECOVERY_ONLY_HANDOFF87') and type(row)=='table'
                    and row.intent==nil and mastery_context_same67(claim_context63(ctx.service),ctx)
                claim_retry63[ctx.key..':'..family]=claim_time63+(handoff and (#claim_waiters65>0 and 2 or 15) or 60)
                -- Retiring an optional read is not a native caller failure.
                -- The matching waiter still owns its original 120s deadline.
                -- An uncertain native intent never receives this exception.
                if not handoff then
                    settle_waiters65(ctx,family,nil,err or {code="better_inventory_mastery_claim65",description="CLAIM_SETTLEMENT_FAILED"})
                end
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
    -- The composite is not evidence that a POST entered. An independent
    -- consumer can retire only a proven never-dispatched claim run. Actual
    -- intent/POST observers keep their original native fences.
    local consumer=Promise.new()
    local release_composite=observe_settlement(chain)
    running.chain89=chain
    running.retire89=function(reason)
        if running.finished or claim_active63~=running or ctx.intent_attempt89 or ctx.native_entered89 then return false end
        local rows=claim_rows63(ctx)
        if not rows or Guard.uncertain_rows87(ctx,rows) then return false end
        -- Before the first intent only, hand the queued family back using
        -- the existing short pre-dispatch retry. Keep an actual later hold.
        for _,family in ipairs(patterns) do
            local row=rows[family]
            local key=ctx.key..':'..family
            if type(row)=='table' and row.pattern==family and not row.intent
                and (claim_retry63[key] or 0)<=claim_time63 then claim_retry63[key]=claim_time63+2 end
        end
        ctx.retired89=true
        if ctx.clear_count89 then ctx.clear_count89() end
        if release_composite then release_composite() end
        finish()
        Guard.pump_family_reads87()
        if consumer:is_pending() then consumer:reject({code='better_inventory_mastery_claim65',description=reason}) end
        claim_due63=claim_time63
        return true
    end
    chain:next(function(value)
        if consumer:is_pending() then consumer:resolve(value) end
    end,function(err)
        if consumer:is_pending() then consumer:reject(err) end
    end)
    return consumer:next(function(value)return value end)
end
function Guard.retire_claim_read89(reason)
    local running=claim_active63
    if not running or not running.retire89 then return false end
    local chain=running.chain89
    local canceled=chain and type(chain.is_canceled)=='function' and chain:is_canceled()
    local checked,current=pcall(claim_current63,running.ctx)
    if reason or canceled or not checked or not current or claim_time63>=running.deadline89 then
        return running.retire89(reason or 'FAMILY_READ_COMPOSITE_RETIRED89')
    end
    return false
end
local function handle_claim63(kind,service,first,added,busy)
    local bulk=kind=="mastery.check_and_claim_all_masteries_levels"
    if bulk and (first==nil or type(first)=='table' and next(first)==nil) then return Promise.resolved({}) end
    local ctx=claim_context63(service)
    if not ctx then return claim_reject63("ACCOUNT_OR_SERVICE_UNKNOWN") end
    ctx.menu88=Guard.owned_scope88
    local rows=claim_rows63(ctx)
    if not rows then return claim_reject63('DURABLE_JOURNAL_UNAVAILABLE') end
    local patterns={};local seen={};local requested_xp={}
    local function add(data,extra)
        local pattern=type(data)=="table" and data.mastery_id
        if not claim_valid63(data,pattern) or type(pattern)~="string" then return false end
        local checked,obligation,why=pcall(claim_next63,data)
        if not checked then return false end
        local n=extra==nil and 0 or tonumber(extra)
        if why or not n or n~=n or n<0 or n>=math.huge then return false end
        if not obligation and n==0 and rows[pattern]==nil and (bulk or not Guard.is_owned_call()) then return true end
        if not seen[pattern] then
            local minimum=data.current_xp+n
            if minimum>=math.huge then return false end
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
        if not bulk then
            return claim_read63(ctx,first.mastery_id):next(function(data)
                local needs_claim,why=claim_next63(data)
                local live_rows=claim_rows63(ctx)
                if why or not live_rows or not Guard.family_current101(data) then
                    return claim_reject63(why or 'SINGLE_CLAIM_CONTEXT_CHANGED101')
                end
                if needs_claim or live_rows[data.mastery_id]~=nil then
                    return handle_claim63(kind,service,data,nil,busy)
                end
                return data
            end)
        end
        return Promise.resolved({})
    end
    table.sort(patterns)
    for _,pattern in ipairs(patterns) do
        if not enqueue63(ctx,pattern,requested_xp[pattern]) then return claim_reject63('CLAIM_QUEUE_PERSIST_OR_INPUT_UNKNOWN') end
    end
    rows=claim_rows63(ctx)
    if not rows then return claim_reject63('DURABLE_JOURNAL_UNAVAILABLE') end
    if Guard.uncertain_rows87(ctx,rows) then
        -- An outer owned mutation must never wait for a new owner that
        -- requires its own lease to be released. Keep durable rows intact.
        if Guard.is_owned_call() then return claim_reject63('OWNED_CLAIM_RECOVERY_HANDOFF88') end
        return wait_claim65(ctx,patterns,bulk,'DURABLE_CLAIM_RECOVERY87',requested_xp)
    end
    if busy or claim_active63 then
        if Guard.is_owned_call() then return claim_reject63('OWNED_CLAIM_BUSY_HANDOFF88') end
        return wait_claim65(ctx,patterns,bulk,tostring(busy or 'CLAIM_OWNER_BUSY'),requested_xp)
    end
    if not Guard.is_owned_call() then
        if not claim_ports63 or type(claim_ports63.acquire)~="function" then return claim_reject63("ACCOUNT_OWNER_UNKNOWN") end
        -- Use the already-existing report waiter and native-ready admission
        -- for first callers too. A pre-dispatch read failure does not consume
        -- the native caller or bypass the original 120-second deadline.
        return wait_claim65(ctx,patterns,bulk,'NATIVE_READY_ADMISSION89',requested_xp)
    end
    return claim_run63(ctx,patterns,bulk,nil)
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
-- Compact independent earned-track worklist, using the existing claim owner
-- and durable intent/readback implementation. No gear or storefront frontier.
-- Reuse an already qualified account discovery instead of asking the menu
-- owner to perform a nested claim or rebuilding the whole account roster.
function Guard.merge_earned89(work,rows)
    local merged,by={},{}
    local function add(row)
        local existing=by[row.pattern]
        if existing then existing.xp=math.max(existing.xp,row.xp)
        elseif #merged<128 then
            local value={pattern=row.pattern,xp=row.xp,need124=row.need124}
            merged[#merged+1]=value;by[row.pattern]=value
        else work.rediscover89=true end
    end
    for i=work.index or 1,#(work.rows or {}) do add(work.rows[i]) end
    for _,row in ipairs(rows) do add(row) end
    work.rows=merged;work.index=1
end
local function earned_scope124(ctx,pattern,need)
    local rows=claim_rows63(ctx)
    if not rows then return false end
    if not Guard.uncertain_rows87(ctx,rows) then return true end
    return need and (need.kind=='tier' or need.kind=='reward' and need.reward=='mastery_points')
        and separate_points119(ctx,rows,pattern)
end
local function earned_receipt_preflight123(ports,pattern)
    if not ports.earned_receipt_ready123 then return true end
    local ok,ready=pcall(ports.earned_receipt_ready123,pattern)
    return ok and ready==true
end
function Guard.offer_earned88(service,tracks)
    local ctx=claim_context63(service)
    local ports=claim_ports63
    if not ctx or not claim_current63(ctx) or not ports or not ports.earned_context86
        or not ports.earned_context86() or type(tracks)~='table'
        or (ports.earned_dependency101 and not ports.earned_dependency101()) then return false end
    local rows={}
    for pattern,data in pairs(tracks) do
        if claim_valid63(data,pattern) and (claim_retry63[ctx.key..':'..pattern] or 0)<=claim_time63 then
            local ok,need=pcall(claim_next63,data)
            if ok and need and earned_receipt_preflight123(ports,pattern) and earned_scope124(ctx,pattern,need) then
                    rows[#rows+1]={pattern=pattern,xp=data.current_xp,need124=need}
                end
        end
    end
    if #rows==0 then return false end
    table.sort(rows,function(a,b)return a.pattern<b.pattern end)
    local work=Guard.earned86
    if not work or not mastery_context_same67(work.ctx,ctx) then
        work={ctx=copy63(ctx),due=0};Guard.earned86=work
    end
    -- Preserve unconsumed rows in FIFO order. An overlapping native read
    -- may be in flight, so merge its result with this same bounded worklist.
    Guard.merge_earned89(work,rows)
    claim_due63=math.min(claim_due63,claim_time63)
    return true
end
function Guard.earned_tick86(ctx)
    local ports=claim_ports63
    if not ports or not ports.earned_context86 or not ports.earned_context86() then Guard.earned86=nil;return end
    local work=Guard.earned86
    if not work or not mastery_context_same67(work.ctx,ctx) then
        work={ctx=copy63(ctx),due=0};Guard.earned86=work
    end
    local durable=claim_rows63(ctx)
    if not durable then return end
    local uncertain,recover=Guard.uncertain_rows87(ctx,durable)
    if uncertain and recover then
        if not ports.earned_ready86 or not ports.earned_ready86() then return end
        local lease=ports.acquire('mastery_claim63',nil)
        if not lease then return end
        ctx.earned86=true;ctx.native_track84=true;ctx.recovery_only87=true;ctx.lease65=lease
        claim_run63(ctx,{recover},false,lease):catch(function()
            claim_retry63[ctx.key..':'..recover]=claim_retry63[ctx.key..':'..recover] or claim_time63+60
        end)
        return
    end
    -- A positively witnessed row from an owned cycle can arrive while
    -- optional coverage is still in flight. Its exact claim admission below
    -- does not depend on that coverage request completing.
    if work.reading and (not work.rows or work.index>#work.rows) then return end
    if not work.rows then
        if not ports.earned_discover86 or not ports.earned_discover86() or claim_time63<work.due then return end
        work.reading=true;work.due=claim_time63+60
        local revision104=host_mod._bi_economic_revision53 or 0
        local function earned_rows97(tracks)
            local rows={}
            for pattern,data in pairs(type(tracks)=='table' and tracks or {}) do
                if claim_valid63(data,pattern) then
                    local ok,need=pcall(claim_next63,data)
                    if ok and need and earned_receipt_preflight123(ports,pattern) and earned_scope124(ctx,pattern,need) then
                    rows[#rows+1]={pattern=pattern,xp=data.current_xp,need124=need}
                end
                end
            end
            table.sort(rows,function(a,b)return a.pattern<b.pattern end)
            return rows
        end
        local function live97()
            return Guard.earned86==work and claim_current63(work.ctx) and ports.earned_context86()
        end
        Guard.read_progression68(ctx.service):next(function(tracks)
            if not live97() then return {} end
            local rows=earned_rows97(tracks)
            -- Never delay positively discovered rewards for optional coverage.
            if #rows>0 then return rows end
            local evidence=Guard.progression_evidence96[tracks]
            if not evidence or not ports.earned_discover86() then return rows end
            local required=copy63(evidence.reasons)
            for pattern,data in pairs(tracks) do
                if not claim_valid63(data,pattern) then required[pattern]=true
                else
                    local ok,_,why=pcall(claim_next63,data)
                    if not ok or why then required[pattern]=true end
                end
            end
            return Guard.qualify_required96(ctx.service,tracks,required,true):next(earned_rows97)
        end):next(function(rows)
            if not live97() then if Guard.earned86==work then Guard.earned86=nil end;return end
            work.reading=false
            if revision104~=(host_mod._bi_economic_revision53 or 0) then
                work.due=claim_time63+2;return
            end
            Guard.merge_earned89(work,rows)
        end,function()
            if Guard.earned86==work then
                work.reading=false
                work.due=claim_time63+(revision104~=(host_mod._bi_economic_revision53 or 0) and 2 or 60)
            end
        end)
        return
    end
    while work.index<=#work.rows do
        local row=work.rows[work.index]
        if (claim_retry63[ctx.key..':'..row.pattern] or 0)>claim_time63 then work.index=work.index+1
        elseif not earned_scope124(ctx,row.pattern,row.need124) then
            -- Another unsettled family may only coexist with a proven
            -- independent points reward. Recovery still owns the old row.
            work.index=work.index+1
        elseif not earned_receipt_preflight123(ports,row.pattern) then
            -- The exact historical effect still intersects this family.
            -- Advance the existing bounded worklist before preempting any
            -- current optional read. Re-evaluate on its ordinary retry.
            claim_retry63[ctx.key..':'..row.pattern]=claim_time63+60
            work.index=work.index+1
        else
            if not ports.earned_ready86 or not ports.earned_ready86() or not claim_current63(ctx) then return end
            local lease=ports.acquire('mastery_claim63',nil)
            if not lease then return end
            ctx.earned86=true;ctx.native_track84=true;ctx.lease65=lease
            if uncertain then ctx.points119=row.pattern end
            local admitted86,ready86=pcall(function()
                return claim_current63(ctx) and ports.native_receipt_ready84(row.pattern) and enqueue63(ctx,row.pattern,row.xp)
            end)
            if not admitted86 or not ready86 then
                ports.release('mastery_claim63',lease)
                claim_retry63[ctx.key..':'..row.pattern]=claim_time63+60
                work.index=work.index+1;return
            end
            work.index=work.index+1
            claim_run63(ctx,{row.pattern},false,lease):next(function()
                claim_retry63[ctx.key..':'..row.pattern]=nil
            end):catch(function() claim_retry63[ctx.key..':'..row.pattern]=claim_retry63[ctx.key..':'..row.pattern] or claim_time63+60 end)
            return
        end
    end
    work.rows=nil;work.index=nil
    work.due=claim_time63+(work.rediscover89 and 2 or 60);work.rediscover89=nil
end

function Guard.update_claims63(dt)
    if fence.manual108 then Guard.poll_manual108() end
    if Guard.manual_start108 then return end
    claim_time63=claim_time63+math.max(0,tonumber(dt) or 0)
    if claim_time63>=(Guard.earned_poll86 or 0) then
        Guard.earned_poll86=claim_time63+1
        Guard.pump_family_reads87()
        Guard.retire_claim_read89()
        Guard.pump_progression_read86()
        local earned=Guard.earned86
        if earned and (not claim_current63(earned.ctx) or not claim_ports63 or not claim_ports63.earned_context86
            or not claim_ports63.earned_context86()) then Guard.earned86=nil end
    end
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
        if live_caller then Guard.wait_status77(not ready_ok and 'NATIVE_READINESS_PORT_ERROR' or why or 'NATIVE_READINESS_HOLD')
        else Guard.earned_tick86(ctx) end
        return
    end
    local rows=claim_rows63(ctx)
    if not rows then Guard.wait_status77('DURABLE_JOURNAL_UNAVAILABLE');return end
    local uncertain,recover=Guard.uncertain_rows87(ctx,rows)
    if uncertain then
        local first
        for p in pairs(wanted) do
            if type(rows[p])=='table' and not rows[p].intent and (claim_retry63[ctx.key..':'..p] or 0)<=claim_time63
                and (not first or p<first) and separate_points119(ctx,rows,p) then first=p end
        end
        if first then ctx.points119=first;uncertain=false end
    end
    local patterns={}
    if uncertain then
        if recover then patterns[1]=recover end
    else
        for p,r in pairs(rows) do if (not ctx.points119 or ctx.points119==p) and type(r)=="table" and r.pattern==p and (claim_retry63[ctx.key..":"..p] or 0)<=claim_time63 then patterns[#patterns+1]=p end end
    end
    table.sort(patterns,function(a,b)
        if (wanted[a]==true)~=(wanted[b]==true) then return wanted[a]==true end
        return a<b
    end)
    if #patterns==0 or live_caller and not wanted[patterns[1]] and not uncertain then
        Guard.wait_status77('DURABLE_OBLIGATION_OR_RETRY_HOLD')
        if not live_caller then Guard.earned_tick86(ctx) end
        return
    end
    local lease=claim_ports63.acquire("mastery_claim63",nil)
    if not lease then Guard.wait_status77('ARBITER_LEASE_DENIED');return end
    Guard.wait_status77('NATIVE_CLAIM_ACQUIRED')
    local pattern=patterns[1]
    -- Native callers in EndView/session_report are not HUB automation. Their
    -- exact account/service/lease is sufficient; ordinary recovery keeps the
    -- existing hub-context fence.
    ctx.recovery=not live_caller
    ctx.native_track84=true -- exact family gate also applies to recovery
    ctx.recovery_only87=uncertain and true or nil
    claim_due63=claim_time63+(live_caller and .25 or 2)
    claim_run63(ctx,{pattern},false,lease):next(function()
        claim_retry63[ctx.key..":"..pattern]=nil
    end):catch(function()
        -- No new POST while intent is uncertain. A later fresh read may
        -- confirm it, or a queued (never-dispatched) obligation may resume.
        claim_retry63[ctx.key..":"..pattern]=claim_retry63[ctx.key..":"..pattern] or claim_time63+60
    end)
end

-- Manual authority comes from the current native store, not from an
-- automation save or receipt. Capture identity across synchronous handoff and
-- again when the native wallet continuation actually enters the Offer port.
function Guard.manual_context115(service,offer,prior)
    local m=Managers
    local backend,ds=m and m.backend,m and m.data_service
    local front=type(offer)=='table' and offer._store_front
    local price=type(offer)=='table' and offer.price
    local amount=type(price)=='table' and price.amount
    local data=type(front)=='table' and front.data
    local catalog=type(data)=='table' and data.catalog
    if not backend or backend.__deleted or backend._initialized~=true or not ds
        or type(service)~='table' or ds.store~=service or service.__deleted or type(front)~='table'
        or type(price)~='table' or type(amount)~='table' or type(data)~='table' or type(catalog)~='table'
        or type(offer.make_purchase)~='function'
        or type(backend.authenticated)~='function' or type(backend.account_id)~='function' then return nil end
    local ok,authenticated=pcall(backend.authenticated,backend)
    local got,account=pcall(backend.account_id,backend)
    if not ok or authenticated~=true or not got or type(account)~='string' and type(account)~='number'
        or tostring(account)=='' or tostring(account)=='default' or front.account_id==nil
        or tostring(front.account_id)~=tostring(account) then return nil end
    local id=offer._is_personal and offer.offerId or not offer._is_personal and price.id
    if type(id)~='string' and type(id)~='number' or tostring(id)=='' then return nil end
    if prior then
        if prior.backend~=backend or prior.auth~=backend._initialize_promise or prior.ds~=ds
            or prior.service~=service or prior.account~=tostring(account) or prior.offer~=offer
            or prior.front~=front or prior.character~=front.character_id or prior.personal~=offer._is_personal
            or prior.price~=price or prior.id~=id or prior.currency~=amount.type or prior.amount~=amount.amount
            or prior.valid_from~=price.validFrom or prior.valid_to~=price.validTo
            or prior.store_name~=data.name or prior.catalog_id~=catalog.id or prior.wallet_owner~=front.wallet_owner then return nil end
        return prior
    end
    return {backend=backend,auth=backend._initialize_promise,ds=ds,service=service,
        account=tostring(account),offer=offer,front=front,character=front.character_id,
        personal=offer._is_personal,price=price,id=id,currency=amount.type,amount=amount.amount,
        valid_from=price.validFrom,valid_to=price.validTo,store_name=data.name,catalog_id=catalog.id,wallet_owner=front.wallet_owner}
end

-- One transient witness in the existing reload fence. Observe the actual
-- decorated Promise, not a chained result returned in its place. Poll the
-- same native objects if listener enrollment fails or the caller cancels.
function Guard.poll_manual108()
    local w=fence.manual108
    if not w or w.calling then return end
    local function terminal(p)
        return type(p)=='table' and (p:is_fulfilled() or p:is_rejected())
    end
    local ok,done=pcall(function()
        local source=w.source or w.offer_promise115
        if terminal(w.result) then return not source or terminal(source) end
        -- A canceled presentation is not a transaction result. Require
        -- terminal state of the exact source passed to StoreService.
        return (w.threw or type(w.result)=='table' and w.result:is_canceled()) and terminal(source)
    end)
    if ok and done then w.settle() end
end
function Guard.manual_store99(kind,original,service,...)
    local ports=claim_ports63
    local offer=...
    local owner='native_store_manual99'
    local function conflict(why)
        why=why or 'account_owner'
        if blocked_notice_keys[owner]~=why then
            blocked_notice_keys[owner]=why
            log('warning','MANUAL_STORE108 hold='..why)
        end
        return Promise.rejected({code='better_inventory_store_conflict',description=why})
    end
    if Guard.manual_start108 or not ports or not ports.manual_ready99 then return conflict('handoff_unavailable') end
    Guard.poll_manual108()
    if fence.manual108 then return conflict('native_store_unsettled') end
    local context=Guard.manual_context115(service,offer)
    if not context then return conflict('native_store_scope') end
    Guard.manual_start108=true
    local ok,lease,why=pcall(function()
        if claim_active63 and claim_active63.ctx.earned86 then Guard.retire_claim_read89('MANUAL_PRIORITY108') end
        if claim_active63 then return nil,'claim_owner' end
        if Guard.has_pending() or Guard.wallet_pending66() then return nil,'native_writer' end
        local ready,reason=ports.manual_ready99(offer)
        if ready~=true then return nil,reason end
        if not Guard.manual_context115(service,offer,context) then return nil,'native_store_scope' end
        if not active or claim_ports63~=ports or generation~=fence.generation or ports.owner()~=nil
            or Guard.has_pending() or Guard.wallet_pending66() or claim_active63 then return nil,'handoff_changed' end
        return ports.acquire(owner,nil)
    end)
    Guard.manual_start108=nil
    if not ok or not lease then return conflict(ok and why or 'handoff_failed') end
    blocked_notice_keys[owner]=nil
    local state=fence
    local w={calling=true,service=service,lease=lease,context115=context,offer115=offer,offer_hook115=Guard.offer_hook115==true,generation118=generation}
    state.manual108=w
    state.owner_generation=generation
    state.pending=state.pending+1
    state.wallet_pending66=(state.wallet_pending66 or 0)+1
    local function invalidate()
        invalidate_economic53(kind,offer)
        Guard.invalidate_mastery_snapshot67()
    end
    function w.settle()
        if state.manual108~=w or w.calling then return end
        state.manual108=nil
        state.pending=state.pending-1
        if state.pending==0 then state.owner_generation=nil end
        state.wallet_pending66=state.wallet_pending66-1
        state.wallet_generation66=(state.wallet_generation66 or 0)+1
        invalidate()
        if ports.is_current(owner,lease) then ports.release(owner,lease) end
        if active and claim_ports63==ports then pcall(ports.manual_settled108) end
    end
    invalidate()
    local values=pack_values(pcall(original,service,...))
    w.calling=false;w.threw=not values[1]
    if not w.threw then w.result=values[2] end
    if type(w.result)=='table' and type(w.result.next)=='function' then
        local function check() if state.manual108==w then Guard.poll_manual108() end end
        local attached=pcall(w.result.next,w.result,check,check)
        if not attached then log('warning','MANUAL_STORE108 polling native settlement') end
    elseif w.threw and not w.source and w.offer_hook115 and not w.offer_invoked115 then
        -- The actual native Offer entry was observed by the installed hook.
        -- No entry occurred; a synchronous error is safe to release.
        w.settle()
    else
        log('warning','MANUAL_STORE108 native result unavailable')
    end
    if w.source and state.manual108==w then
        local function check() if state.manual108==w then Guard.poll_manual108() end end
        pcall(w.source.next,w.source,check,check)
    end
    Guard.poll_manual108()
    if w.threw then error(values[2],0) end
    return unpack_values(values,2,values.n)
end

function Guard.intercept(kind, original, service, ...)
	if type(original) ~= "function" then
		return rejected(kind)
	end

    -- Retired hooks cannot authorize new native ingress. Settlement callbacks
    -- of requests already entered still observe their exact original witness.
    if generation~=fence.generation then return rejected('stale runtime hook118') end
    if kind=='offer.make_purchase' then
        local w=fence.manual108
        -- The original StoreService wallet continuation owns this exact offer.
        -- Do not turn another native Offer call into an authorized manual one.
        if not w then return original(service,...) end
        if service~=w.offer115 or w.offer_invoked115 then return rejected('manual native offer already entered115') end
        if not active or w.generation118~=generation then
            return Promise.rejected({code='better_inventory_store_conflict',description='native_store_generation118'})
        end
        if not Guard.manual_context115(w.service,service,w.context115) then
            return Promise.rejected({code='better_inventory_store_conflict',description='native_store_scope'})
        end
        w.offer_invoked115=true
        local values=pack_values(original(service,...))
        if type(values[1])=='table' then w.offer_promise115=values[1] end
        return unpack_values(values,1,values.n)
    end
    if kind=='store._decorate_item_purchase_promise' then
        local w=fence.manual108
        local source=...
        if w and w.calling and w.service==service and not w.source and type(source)=='table' then w.source=source end
        return original(service,...)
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

    if active and not Guard.is_owned_call() and (kind=='store.purchase_item' or kind=='store.purchase_item_with_wallet') then
        return Guard.manual_store99(kind,original,service,...)
    end
    if active and not Guard.is_owned_call() and (kind:match('^crafting%.') or kind=='gear.delete_gear_batch'
        or kind=='mastery.purchase_traits' or kind=='mastery.switch_mark') then
        if Guard.manual_start108 then return rejected(kind) end
        if not Guard.has_pending() and claim_ports63 and claim_ports63.yield_optional108 then
            pcall(claim_ports63.yield_optional108)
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
        -- Only a real queued obligation reaches native_ready65, the existing
        -- priority/retirement port. A native UI call alone has no owner effect.
        return handle_claim63(kind,service,first,added,pending and 'NATIVE_WRITE_INFLIGHT' or nil)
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
                        if kind=='offer.make_purchase' then Guard.offer_hook115=true end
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
