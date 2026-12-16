-- OFFLINE60: shared, read-only account progression frontier. One canonical
-- physical weapon per owner/Mk; native Mastery tracks are account-scoped.
local M={}
local function nonnegative(v)
    local n=tonumber(v)
    return n and n==n and n~=math.huge and n~=-math.huge and n>=0 and n or nil
end
local Native=require("scripts/utilities/mastery")
local Items=require("scripts/utilities/items")
local function verified_levels(m)
    if type(m)~="table" or type(m.milestones)~="table" or type(m.claimed_level)~="number"
        or not nonnegative(m.current_xp) or not nonnegative(m.mastery_level) then return end
    local ok,cap=pcall(Native.get_current_expertise_cap,m)
    if not ok or not nonnegative(cap) then return end
    local rewards={}
    for i,level in ipairs(m.milestones) do
        local xp=nonnegative(level.xpLimit or level.xp_limit)
        if not xp then return end
        for _,reward in pairs(level.rewards or {}) do
            if reward.type=="expertise_point" then
                local value=nonnegative(reward.presentation_data and reward.presentation_data.value)
                if not value then return end
                rewards[#rewards+1]={level=level.level or i,cap=value,xp=xp}
            end
        end
    end
    if #rewards==0 then return end
    return {cap=cap,xp=m.current_xp,level=m.mastery_level,claimed_level=m.claimed_level,rewards=rewards}
end
function M.claim_pending63(mastery)
    if type(mastery)~='table' or type(mastery.current_xp)~='number' or type(mastery.claimed_level)~='number' then return nil,'native_claim_data_unavailable63' end
    local ok,Native=pcall(require,'scripts/utilities/mastery')
    if not ok then return nil,'native_claim_rules_unavailable63' end
    local good,first,last=pcall(Native.get_levels_to_claim,mastery,mastery.current_xp)
    if not good or type(first)~='number' or type(last)~='number' or first<0 then return nil,'native_claim_range_unavailable63' end
    if first<=last then return {kind='tier',index=first} end
    local read,rewards=pcall(Native.get_unclaimed_rewards,mastery)
    if not read or type(rewards)~='table' then return nil,'native_reward_state_unavailable63' end
    local choices={}
    for index,ids in pairs(rewards) do
        if type(index)~='number' or index<0 or index>mastery.claimed_level or type(ids)~='table' then return nil,'native_reward_identity_unavailable63' end
        for _,id in ipairs(ids) do
            if type(id)~='string' or id=='' then return nil,'native_reward_identity_unavailable63' end
            choices[#choices+1]={kind='reward',index=index,reward=id}
        end
    end
    table.sort(choices,function(a,b)if a.index~=b.index then return a.index<b.index end;return a.reward<b.reward end)
    return choices[1]
end
function M.claim_confirmed63(mastery,intent)
    if type(mastery)~='table' or type(mastery.claimed_level)~='number' or type(intent)~='table' or type(intent.index)~='number' then return false end
    if mastery.claimed_level<intent.index then return false end
    if intent.kind==nil or intent.kind=='tier' then return true end
    local m=mastery.milestones and mastery.milestones[intent.index+1]
    local r=m and m.rewards and m.rewards[intent.reward]
    return intent.kind=='reward' and type(r)=='table' and r.claimed==true
end
function M.analyze(mastery,target)
    local state,why=verified_levels(mastery)
    if not state then return nil,why end
    if type(target)~="number" then return nil end
    local step={stage=type(target)=='number' and 'POWER_'..target or target,
        required_cap=type(target)=='number' and target or nil,current_cap=state.cap,
        current_xp=state.xp,current_level=state.level,claimed_level=state.claimed_level,missing_xp=0}
    local pending,claim_reason=M.claim_pending63(mastery)
    if claim_reason then return nil,claim_reason end
    if pending then
        step.status='AWAIT_NATIVE_CLAIM';step.reason='earned_native_claim_before_spend63';step.claim63=pending
        return step,'verified'
    end
    local milestone
    if type(target)=='number' then
        if state.cap>=target then step.status='CAP_READY';step.reason='native_cap_confirmed';return step end
        for _,reward in ipairs(state.rewards) do
            if reward.cap>=target and (not milestone or reward.level<milestone.level) then milestone=reward end
        end
    end
    if not milestone then step.status='DEFERRED';step.reason='native_milestone_unavailable';return step end
    step.next_cap=milestone.cap;step.milestone_level=milestone.level;step.target_xp=milestone.xp
    step.missing_xp=math.max(0,milestone.xp-state.xp)
    step.status=step.missing_xp>0 and 'NEEDS_XP' or 'DEFERRED'
    step.reason=step.missing_xp>0 and 'native_milestone_xp' or 'native_milestone_reached_but_cap_not_confirmed63'
    return step,'verified'
end

-- Determine the unlock before looking at recipes or money. The negative
-- result is consumed exclusively by discretionary Mastery procurement.
function M.frontier(entries,tracks,craft)
    local result={unlocked={},needs={},unknown=false}
    local step=Items.get_expertise_multiplier()
    if not step or step<=0 then result.unknown=true return result end
    for _,e in ipairs(entries) do
        if craft.eligible(e) then
            local target=math.min(500,e.power+step)
            local data=tracks and tracks[e.pattern]
            local cap,maximum=craft.max_available_power(data)
            if not cap or not maximum or maximum<target or target%step~=0 or data.mastery_id~=e.pattern then
                result.unknown=true
            elseif cap>=target then
                result.unlocked[#result.unlocked+1]={entry=e,target=target,cap=cap,maximum=maximum}
            else
                local need=M.analyze(data,target)
                if need and need.status=="NEEDS_XP" then
                    need.entry=e
                    need.pattern=e.pattern
                    need.target=target
                    need.maximum=maximum
                    local prior=result.needs[e.pattern]
                    if not prior or need.entry.power>prior.entry.power or need.entry.power==prior.entry.power and need.missing_xp<prior.missing_xp then result.needs[e.pattern]=need end
                else result.unknown=true end
            end
        elseif e.strict and e.keeper and not e.power then result.unknown=true end
    end
    table.sort(result.unlocked,function(a,b)
        if a.entry.power~=b.entry.power then return a.entry.power>b.entry.power end
        return tostring(a.entry.gear_id)<tostring(b.entry.gear_id)
    end)
    result.paid=#result.unlocked==0 and not result.unknown and next(result.needs)~=nil
    return result
end
return M
