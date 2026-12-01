-- HOTFIX15. Pure rules mirrored from the supplied 1.13.3 conditions.
local M={}
local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
function M.release_type(kind,phase)
    return kind=="explosion" or (kind=="heavy" and phase=="digesting")
end
function M.stagger_type(strength,reduction,armor,category,thresholds,categories,resistance,override)
    if not finite(strength) or not finite(reduction) or not finite(armor) then return nil end
    if reduction>strength then return nil end
    local sum=strength*armor-0.5*reduction
    local chosen,threshold=nil,0
    for _,kind in ipairs(categories[category] or {}) do
        local v=thresholds[kind]
        if finite(v) and v>=0 then
            v=v*(resistance or 1)
            if v>threshold and v<sum then chosen=override or kind;threshold=v end
        end
    end
    return chosen,sum
end
function M.threat(s)
    if not s or s.target_me~=true or s.local_disabled or not finite(s.distance) then return nil end
    if s.action=="consume" and s.action_known then
        if not finite(s.mouth_distance) or s.mouth_distance>3.5 then return nil end
        if finite(s.exact_tti) and s.exact_tti>=-0.08 and s.exact_tti<=0.65 then
            return "beast_consume",math.max(0.02,s.exact_tti),"beast-native-consume-clock"
        end
        if finite(s.age) and s.age>=0 and s.age<=0.55 then
            return "beast_consume",math.max(0.025,0.4333333333-s.age),"beast-observed-consume"
        end
    elseif s.action=="fast_movement" and s.action_known and s.distance<=7
        and (s.wants_to_eat or (s.vomit_stacks or 0)>0) and (s.closing or 0)>0.5
        and (s.facing_dot or -1)>=0.5 then
        return "beast_consume",math.max(0.06,math.min(1,(s.distance-3)/s.closing+0.4333333333)),"beast-native-dash"
    elseif s.action=="vomit" and s.action_known and s.line_clear==true and s.distance<=20 and (s.facing_dot or -1)>=0.85 then
        return "beast_vomit",0.25,"beast-visible-vomit-corridor"
    end
end
function M.best_rescue(s,id,a)
    local caps=s.beast_caps and s.beast_caps[id]
    if not caps then return nil end
    local best,quality
    for _,e in ipairs(s.enemies or {}) do
        local cap=caps[e.unit]
        if cap and e.beast_rescue and e.alive and e.visible and not e.controlled and not e.forbidden
            and e.distance<=cap.range and e.distance>=(cap.min_distance or 0)
            and e.dot>=(cap.dot or -1) then
            -- Fast native release first, then economical finite ammunition.
            local q=(cap.forced and 30 or 0)+(cap.throwable and 0 or 40)-e.distance*.5
            if not quality or q>quality then
                best={unit=e.unit,enemy=e,value=q,beast_rescue=true,release_type=cap.release_type}
                quality=q
            end
        end
    end
    return best
end
return M
