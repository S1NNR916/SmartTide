-- Pure, bounded runtime policy. No new inputs, no settings/model reset.
local M={}
local function number(v,default)
    v=tonumber(v)
    if not v or v~=v or v==math.huge or v==-math.huge then return default end
    return v
end
function M.reserve(ctx)
    local charges=math.max(0,number(ctx.special_charges,0))
    local required=math.max(1,number(ctx.special_charge_required,1))
    local maximum=math.max(required,number(ctx.special_max_charges,6))
    local reserve
    if ctx.monster or ctx.captain_like or ctx.hard_armor then reserve=3
    elseif ctx.high or ctx.disabler then reserve=4
    else reserve=5 end
    reserve=math.min(reserve,math.max(0,maximum-required))
    local budget=math.max(0,math.floor((charges-reserve)/required))
    -- Completing a windup that already consumed a charge isn't a NEW spend.
    if ctx.special_lane_committed then budget=math.max(budget,1) end
    return reserve,budget
end
function M.new_stance()
    local state=nil
    local api={}
    function api:allow(template,current,desired,now,victim)
        now=number(now,0)
        local boolean_mode=template=='crowbar_p1_m1' or template=='saw_p1_m1'
        if boolean_mode then
            if type(current)~='boolean' or type(desired)~='boolean' or not victim then return false,'unknown-mode' end
        elseif current~='slayer' and current~='dueller' then return false,'unknown-mode' end
        if not state or state.template~=template or now<(state.last_t or 0) then
            state={template=template,current=current,since=now,last_t=now,attempt=-100}
        end
        local s=state
        -- A special stance edge need not be evaluated every rendered frame. The
        -- old 0.40s expiry repeatedly erased the 0.65s confirmation window.
        if now-(s.last_t or now)>1.6 then s.desired=nil;s.want_since=nil end
        s.last_t=now
        if s.current~=current then
            s.current=current;s.since=now;s.desired=nil;s.want_since=nil
        end
        if desired==nil or desired==current or (desired==false and not boolean_mode) then
            s.desired=nil;s.victim=nil;s.want_since=nil;return false,'already-suitable'
        end
        if s.desired~=desired or s.victim~=victim then s.desired=desired;s.victim=victim;s.want_since=now end
        if now-s.attempt<2.0 then return false,'attempt-cooldown' end
        if now-s.since<1.5 then return false,'stance-dwell' end
        if now-(s.want_since or now)<0.40 then return false,'scene-confirmation' end
        return true,'stable-transition'
    end
    function api:attempt(template,now)
        if state and state.template==template then state.attempt=number(now,0) end
    end
    function api:ack(template,mode,now)
        if state and state.template==template then
            if mode~=nil then state.current=mode end
            state.since=number(now,0)
            state.desired=nil;state.want_since=nil;state.victim=nil
        end
    end
    return api
end
return M
