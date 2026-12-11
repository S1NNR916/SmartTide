-- HOTFIX59: read-only assessment of whether an ordinary Purgator cast is worth a charge.
-- Actual target, terrain, resource use and input stay owned by native game and SmartPet.
local M = {}
local function finite(x)
    x=tonumber(x)
    return x and x==x and x~=math.huge and x~=-math.huge and x or nil
end

function M.assess(members, charges, context)
    context=context or {}
    charges=finite(charges)
    if not charges or charges < 2 then
        return {allow=false,reason="shared-rescue-reserve",score=0}
    end
    if type(members)~="table" then
        return {allow=false,reason="no-observed-enemies",score=0}
    end
    local total,trash,elite,critical,bosses,near_dying=0,0,0,0,0,0
    local score=0
    for i=1,#members do
        local enemy=members[i]
        if type(enemy)=="table" then
            local weight=finite(enemy.weight) or 0
            local boss=enemy.boss==true
            local hp=finite(enemy.hp)
            -- Avoid wasting 15-second flame on a group of nearly finished enemies.
            -- Nil HP is treated as unknown, not as proof that the unit is dying.
            local dying=hp~=nil and hp>=0 and hp<=0.10 and not boss
            if dying then
                near_dying=near_dying+1
            elseif boss then
                bosses=bosses+1;total=total+1;score=score+82
            elseif weight>=90 then
                critical=critical+1;total=total+1;score=score+48
            elseif weight>=65 then
                elite=elite+1;total=total+1;score=score+27
            elseif weight>0 then
                trash=trash+1;total=total+1;score=score+11
            end
        end
    end
    local priority=elite+critical+bosses
    if total<2 and bosses==0 then
        return {allow=false,reason="isolated-or-dying-target",score=score,total=total,priority=priority,near_dying=near_dying}
    end
    if priority==0 and trash<4 then
        return {allow=false,reason="insufficient-horde",score=score,total=total,priority=priority,near_dying=near_dying}
    end
    local distance=finite(context.distance) or math.huge
    if distance<=8 then score=score+9 end
    if distance<=4 then score=score+9 end
    if context.pressure==true and distance<=9 then score=score+12 end
    -- More spare charges permit smaller groups. The last charge is never routine.
    local threshold=charges<3 and 86 or charges<4 and 62 or 49
    if bosses==1 and total==1 and charges<4 and distance>10 then
        return {allow=false,reason="distant-single-boss-reserve",score=score,total=total,priority=priority,near_dying=near_dying}
    end
    if score<threshold then
        return {allow=false,reason="low-expected-impact",score=score,total=total,priority=priority,near_dying=near_dying}
    end
    return {allow=true,reason="verified-value",score=score,total=total,priority=priority,near_dying=near_dying,scarce=charges<3}
end

return M
