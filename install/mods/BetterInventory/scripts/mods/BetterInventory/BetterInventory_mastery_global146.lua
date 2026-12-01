-- HOTFIX146: account-wide, source-based Mastery progression PLAN (no POST).
-- The stage boundaries are native expertise_point milestone rewards, NOT
-- guessed Mastery-level numbers. Existing needed_then_all allocation is separate.
local M = {}
local POWER_CAPS = { 200, 300, 400, 500 }
local function nonnegative(n)
    n = tonumber(n)
    return n and n == n and n ~= math.huge and n ~= -math.huge and n >= 0 and n or nil
end
local function verified_levels(mastery)
    if type(mastery) ~= 'table' or type(mastery.milestones) ~= 'table'
        or type(mastery.claimed_level) ~= 'number' then return nil, 'native_mastery_level_unavailable' end
    local current_xp = nonnegative(mastery.current_xp)
    local current_level = nonnegative(mastery.mastery_level)
    if current_xp == nil or current_level == nil then return nil, 'native_mastery_xp_unavailable' end
    local rewards = {}
    local target20 = nil
    local cap = nil
    for idx, milestone in ipairs(mastery.milestones) do
        if type(milestone) ~= 'table' then return nil, 'milestone_unverified' end
        local xp_limit = nonnegative(milestone.xpLimit or milestone.xp_limit)
        local lvl = nonnegative(milestone.level)
        if not xp_limit or not lvl then return nil, 'milestone_xp_unverified' end
        if lvl == 20 then target20 = xp_limit end
        for _, reward in pairs(type(milestone.rewards) == 'table' and milestone.rewards or {}) do
            if type(reward) == 'table' and reward.type == 'expertise_point' then
                local value = nonnegative(reward.presentation_data and reward.presentation_data.value)
                if value == nil then return nil, 'native_expertise_reward_unverified' end
                rewards[value] = rewards[value] or {level=lvl,xp=xp_limit}
                -- The game reports rewards as unlocked after claimed_level+1.
                if mastery.claimed_level + 1 >= lvl then
                    cap = math.max(cap or 0, value)
                end
            end
        end
    end
    if next(rewards) == nil then return nil, 'native_power_cap_rewards_unavailable' end
    -- A missing first claimed reward is NOT treated as unknown=READY.
    -- Native default cap is derived from Items.get_expertise_multiplier.
    if cap == nil then
        local ok, items = pcall(require, 'scripts/utilities/items')
        local good, multiplier = false, nil
        if ok and type(items) == 'table' and type(items.get_expertise_multiplier) == 'function' then
            good, multiplier = pcall(items.get_expertise_multiplier)
        end
        cap = good and nonnegative(multiplier) and 10 * multiplier or nil
        if not cap then return nil, 'native_default_cap_unverified' end
    end
    return {cap=cap, xp=current_xp, level=current_level, rewards=rewards,
        xp20=target20, claimed_level=mastery.claimed_level}, 'verified'
end
function M.analyze(mastery)
    local state, why = verified_levels(mastery)
    if not state then return nil, why end
    for _, required in ipairs(POWER_CAPS) do
        if state.cap < required then
            local milestone = state.rewards[required]
            if not milestone then
                return { stage='POWER_CAP_' .. required, required_cap=required,
                    status='DEFERRED', reason='exact_native_cap_reward_unavailable',
                    current_cap=state.cap, current_level=state.level }, 'deferred'
            end
            local remaining = math.max(0, milestone.xp - state.xp)
            return { stage='POWER_CAP_' .. required, required_cap=required,
                status=remaining > 0 and 'NEEDS_XP' or 'AWAIT_NATIVE_CLAIM',
                reason=remaining > 0 and 'native_milestone_xp' or 'xp_at_threshold_without_cap_ack',
                missing_xp=remaining, current_cap=state.cap,
                current_xp=state.xp, target_xp=milestone.xp,
                current_level=state.level, milestone_level=milestone.level }, 'verified'
        end
    end
    if state.level < 20 then
        if not state.xp20 then
            return {stage='MASTERY_LEVEL_20',status='DEFERRED',reason='native_level20_xp_unavailable',
                current_cap=state.cap,current_level=state.level},'deferred'
        end
        local remaining = math.max(0, state.xp20-state.xp)
        return { stage='MASTERY_LEVEL_20',status=remaining > 0 and 'NEEDS_XP' or 'AWAIT_NATIVE_CLAIM',
            reason=remaining > 0 and 'native_level20_milestone' or 'xp_at_level20_without_ack',
            missing_xp=remaining,current_cap=state.cap,current_xp=state.xp,target_xp=state.xp20,
            current_level=state.level,milestone_level=20 }, 'verified'
    end
    return {stage='COMPLETE',status='COMPLETE',reason='native_cap500_and_mastery20',
        current_cap=state.cap,current_level=state.level,missing_xp=0},'verified'
end
function M.reserve_policy(plan)
    if type(plan)~='table' then return nil end
    if plan.stage=='MASTERY_LEVEL_20' then return 'RESERVE_STANDARD' end
    if type(plan.required_cap)=='number' then return 'RESERVE_MASTERY_POWER_CAP' end
    return nil
end
local function stage_rank(stage)
    if stage=='POWER_CAP_200' then return 1 end
    if stage=='POWER_CAP_300' then return 2 end
    if stage=='POWER_CAP_400' then return 3 end
    if stage=='POWER_CAP_500' then return 4 end
    if stage=='MASTERY_LEVEL_20' then return 5 end
    if stage=='COMPLETE' then return 6 end
    return 7
end
function M.plan(tracks, entries, needed)
    if type(tracks)~='table' or type(entries)~='table' then return nil,'account_mastery_unavailable' end
    local known = {}
    for _, entry in ipairs(entries) do
        local pattern = entry and entry.item and entry.item.parent_pattern
        if type(pattern)=='string' and type(tracks[pattern])=='table' and not known[pattern] then
            known[pattern] = entry
        end
    end
    local candidates, deferred, complete = {}, {}, 0
    for pattern, mastery in pairs(tracks) do
        if type(pattern)=='string' and type(mastery)=='table' then
            local step, why = M.analyze(mastery)
            if not step then step={stage='UNKNOWN',status='DEFERRED',reason=why} end
            step.pattern=pattern
            step.entry=known[pattern]
            step.priority=step.entry and (type(needed)=='function' and needed(step.entry)==true or step.entry.equipped==true) or false
            step.policy=M.reserve_policy(step)
            if step.status=='COMPLETE' then complete=complete+1
            elseif step.status=='NEEDS_XP' and step.entry then candidates[#candidates+1]=step
            else
                if step.status=='NEEDS_XP' and not step.entry then
                    step.status='DEFERRED';step.reason='native_family_has_no_verified_current_character_offer_context'
                end
                deferred[#deferred+1]=step
            end
        end
    end
    table.sort(candidates,function(a,b)
        local ra,rb=stage_rank(a.stage),stage_rank(b.stage)
        if ra~=rb then return ra<rb end
        if a.priority~=b.priority then return a.priority end
        return a.pattern<b.pattern
    end)
    table.sort(deferred,function(a,b)
        local ra,rb=stage_rank(a.stage),stage_rank(b.stage)
        if ra~=rb then return ra<rb end
        return a.pattern<b.pattern
    end)
    return {candidates=candidates,deferred=deferred,complete=complete,total=complete+#candidates+#deferred,
        current_stage=candidates[1] and candidates[1].stage or 'NO_READY_CANDIDATE'},'verified'
end
function M.sort_economic(candidates, quotes)
    local result={}
    for _, step in ipairs(candidates or {}) do result[#result+1]=step end
    table.sort(result,function(a,b)
        local ra,rb=stage_rank(a.stage),stage_rank(b.stage)
        if ra~=rb then return ra<rb end
        if a.priority~=b.priority then return a.priority end
        local qa,qb=quotes and quotes[a.pattern],quotes and quotes[b.pattern]
        local sa,sb=qa and nonnegative(qa.score),qb and nonnegative(qb.score)
        if (sa~=nil)~=(sb~=nil) then return sa~=nil end
        if sa and sb and sa~=sb then return sa>sb end
        return a.pattern<b.pattern
    end)
    return result
end
M._test={verified_levels=verified_levels,stage_rank=stage_rank}
return M
