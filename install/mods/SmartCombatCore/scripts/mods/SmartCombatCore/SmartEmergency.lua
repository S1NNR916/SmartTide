-- HOTFIX58: pure, shared emergency assessment for SmartAbilities and SmartPetCommander.
-- No game globals, input actions, camera manipulation or resource mutation.
-- Engine-free Lua 5.1; invalid vitals fail closed. This is a decision service, not a cast.
local M = {VERSION="58.1"}
local min, max = math.min, math.max
local function finite(v)
    return type(v)=="number" and v==v and v>-math.huge and v<math.huge
end
local function clamp(v,a,b) return min(b,max(a,v)) end
M.finite=finite
function M.assess_pressure(s)
    s=s or {}
    if not finite(s.health) or not finite(s.toughness)
        or s.health<0 or s.health>1 or s.toughness<0 or s.toughness>1 then
        return {level="none",rank=0,reason="vitals-unknown",valid=false}
    end
    local close=clamp(tonumber(s.close) or 0,0,64)
    local nearby=clamp(tonumber(s.nearby) or close,0,64)
    local high=clamp(tonumber(s.high) or 0,0,64)
    local shooters=clamp(tonumber(s.shooters) or 0,0,64)
    local surrounds=clamp(tonumber(s.surrounds) or 0,0,64)
    local damage=clamp(tonumber(s.health_loss_per_second) or 0,0,2)
    local tough_loss=clamp(tonumber(s.toughness_loss_per_second) or 0,0,3)
    local hurt=s.recent_damage==true or damage>=.065 or tough_loss>=.20
    local close_crisis=(close>=4 and (s.toughness<=.26 or s.health<=.40 or damage>=.14))
        or (close>=7 and (s.toughness<=.56 or s.health<=.60))
        or (close>=3 and high>=2 and (s.toughness<=.40 or damage>=.09))
        or (close>=3 and surrounds>=2 and s.toughness<=.28)
        or (close>=2 and s.health<=.18 and s.toughness<=.28)
    local ranged_crisis=shooters>=4 and s.toughness<=.24 and (hurt or s.health<=.38)
    local critical=close_crisis or ranged_crisis
    local high_pressure=(close>=3 and (s.toughness<=.72 or s.health<=.64 or hurt))
        or (close>=5 and surrounds>=2)
        or (shooters>=3 and (s.toughness<=.55 or s.health<=.45))
        or (close>=2 and high>=2 and s.toughness<=.65)
    local rank=critical and 2 or high_pressure and 1 or 0
    return {valid=true, rank=rank, level=rank==2 and "critical" or rank==1 and "high" or "none",
        reason=close_crisis and "melee-collapse" or ranged_crisis and "ranged-collapse"
            or high_pressure and "combat-pressure" or "no-crisis",
        close=close, nearby=nearby, high=high, shooters=shooters,
        surrounds=surrounds,health=s.health,toughness=s.toughness,
        health_loss_per_second=damage,toughness_loss_per_second=tough_loss,
        ally_danger=s.ally_danger==true, recent_damage=hurt}
end
function M.evaluate(s,previous)
    s=s or {}
    local close,nearby,high,shooters,surrounds=0,0,0,0,0
    for i=1,#(s.enemies or {}) do
        local e=s.enemies[i]
        if e and e.alive==true and e.visible==true and e.engaged==true
            and not e.forbidden and not e.controlled and finite(e.distance) then
            if e.distance<=4.5 then
                close=close+1
                if finite(e.dot) and e.dot<.20 then surrounds=surrounds+1 end
                if e.elite or e.special or e.hard or e.monster then high=high+1 end
            end
            if e.distance<=8 then nearby=nearby+1 end
            if e.distance<=24 and e.ranged then shooters=shooters+1 end
        end
    end
    local dt=previous and previous.unit==s.unit and finite(previous.t) and finite(s.now)
        and s.now-previous.t or nil
    local health_loss,toughness_loss=0,0
    if finite(dt) and dt>=.07 and dt<=1.0 and finite(s.health) and finite(s.toughness)
        and finite(previous.health) and finite(previous.toughness) then
        health_loss=clamp((previous.health-s.health)/dt,0,2)
        toughness_loss=clamp((previous.toughness-s.toughness)/dt,0,3)
    end
    local result=M.assess_pressure({health=s.health,toughness=s.toughness,
        close=close,nearby=nearby,high=high,shooters=shooters,surrounds=surrounds,
        health_loss_per_second=health_loss,toughness_loss_per_second=toughness_loss,
        ally_danger=s.ally_danger})
    local new_history={unit=s.unit,t=s.now,health=s.health,toughness=s.toughness}
    return result,new_history
end
-- Dynamic native-impact verification: never consider a blind throw a rescue.
function M.worthy_impact(kind, emergency, group, self_distance)
    if not emergency or emergency.valid~=true or emergency.rank<1
        or type(group)~="table" or not finite(self_distance) then return false end
    local total=group.total or 0
    local unstaggered=group.unstaggered or 0
    local high=group.high or 0
    if unstaggered<2 then return false end
    if kind=="stun" or kind=="flash" or kind=="quick_flash" then
        return self_distance<=5.5 and (unstaggered>=3 or high>=1)
    elseif kind=="smoke" then
        return self_distance<=5.5 and emergency.shooters>=3
            and (emergency.toughness<=.55 or emergency.health<=.45)
    elseif kind=="mine" or kind=="arc" then
        return self_distance>=.8 and self_distance<=6.0 and (total>=3 or high>=1)
    elseif kind=="fire" or kind=="tox" then
        return self_distance>=2 and self_distance<=7.5 and (total>=4 or high>=2)
    elseif kind=="frag" or kind=="big_frag" then
        return emergency.rank>=2 and self_distance>=3.8 and self_distance<=9
            and (total>=4 or high>=2)
    end
    return false
end
-- Pure shared reservation decision. Does not spend resources or bypass native gates.
function M.purgator_last_charge_allowed(emergency,charges,coverage)
    return emergency and emergency.valid==true and emergency.rank==2
        and type(charges)=="number" and charges>=1
        and type(coverage)=="number" and coverage>=4
        and emergency.close>=5 and emergency.health<=.22
        and emergency.toughness<=.25
end
function M.can_emergency_start(s,budget)
    if not s or s.valid~=true or s.manual or s.ui or s.busy
        or s.reloading or s.weapon_busy or s.defense or s.block_hold then return false end
    if not s.emergency58 or s.emergency58.rank<1 then return false end
    local tti=s.tti
    return not finite(tti) or tti>max(.85,(tonumber(budget) or .5)+.25)
end
return M
