-- HOTFIX116. Pure one-shot grenade landing-point candidate planner.
-- Generates only points close to the originally VERIFIED target;
-- native AP + collision/landing validation remains mandatory before view change.
local M={}
local sqrt,min,max=math.sqrt,math.min,math.max
local function finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
local function valid(v) return type(v)=='table' and finite(v.x) and finite(v.y) and finite(v.z) end
local function dist2(a,b)
    return (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2
end
function M.eligible(kind)
    return kind=='frag' or kind=='big_frag' or kind=='fire' or kind=='tox'
        or kind=='stun' or kind=='flash' or kind=='smoke' or kind=='mine'
        or kind=='arc' or kind=='quick_flash' or kind=='holy'
end
local function worth(e)
    if e.alive==false or e.visible==false or e.controlled==true then return 0 end
    if e.daemonhost_active or e.boss_shield_state=='invulnerable' then return 0 end
    local n=1
    if e.elite then n=n+2 end
    if e.special then n=n+2.2 end
    if e.disabler then n=n+3 end
    if e.crusher then n=n+3 end
    if e.monster then n=n+3 end
    if e.ranged and e.elite then n=n+1 end
    if finite(e.health_fraction) and e.health_fraction<=.35 then n=n*1.15 end
    return n
end
function M.impact_value(group,kind)
    if type(group)~='table' then return 0 end
    local utility=kind=='smoke' or kind=='stun' or kind=='flash' or kind=='quick_flash'
    local value=(group.total or 0)+(group.high or 0)*4+
        (group.crusher or 0)*2.7+(group.reaper or 0)*1.8+
        (group.ranged_elites or 0)*(utility and 3.0 or 1.5)+
        (group.weakened or 0)*1.0+(group.unstaggered or 0)*(utility and 1.5 or .3)
    if kind=='fire' or kind=='tox' then value=value+(group.soft or 0)*.5 end
    if kind=='krak' or kind=='rock' then value=value*.70 end
    return value
end
function M.anchors(target, enemies, kind, max_count, admitted_retry, stop18)
    if not valid(target) then return {} end
    local original={x=target.x,y=target.y,z=target.z,kind='target',score=0}
    if not M.eligible(kind) or type(enemies)~='table' then return {original} end
    local neighbors={}
    local scanned=0
    for i=1,#enemies do
        if stop18 and stop18() then return {original} end
        local e=enemies[i]
        if e and e.unit~=target.unit and valid(e) and worth(e)>0 then
            scanned=scanned+1
            if scanned>28 then break end
            local d=dist2(target,e)
            if d>0.09 and d<=11.56 and math.abs(e.z-target.z)<=2.0 then
                neighbors[#neighbors+1]={enemy=e,d=d}
            end
        end
    end
    table.sort(neighbors,function(a,b) return a.d<b.d end)
    local proposals={original}
    for i=1,min(#neighbors,5) do
        local e=neighbors[i].enemy
        proposals[#proposals+1]={x=(target.x+e.x)*.5,y=(target.y+e.y)*.5,
            z=(target.z+e.z)*.5,kind='midpoint'}
    end
    if #neighbors>=2 then
        local a,b=neighbors[1].enemy,neighbors[2].enemy
        proposals[#proposals+1]={x=(target.x+a.x+b.x)/3,
            y=(target.y+a.y+b.y)/3,z=(target.z+a.z+b.z)/3,kind='centroid'}
    end
    local radius2=10.24
    for i=1,#proposals do
        if stop18 and stop18() then return {original} end
        local p=proposals[i]
        -- Geometry coordinator requires the original target within 2m of
        -- projected overhand ground impact. Reserve .15m for integration error.
        if dist2(p,target)<=3.42 then
            local value=0
            for j=1,min(#enemies,28) do
                if stop18 and stop18() then return {original} end
                local e=enemies[j]
                if valid(e) then
                    local d=dist2(p,e)
                    if d<=radius2 then value=value+worth(e)*(1-.25*d/radius2) end
                end
            end
            p.score=value
        else
            p.score=-1
        end
    end
    local others={}
    for i=2,#proposals do
        if proposals[i].score>0 and (admitted_retry or proposals[i].score>original.score*1.10) then
            others[#others+1]=proposals[i]
        end
    end
    if stop18 and stop18() then return {original} end
    table.sort(others,function(a,b) return a.score>b.score end)
    local result={}
    local cap=min(max_count or 3,4)
    for i=1,min(#others,cap-1) do result[#result+1]=others[i] end
    result[#result+1]=original -- retain the known original as the fallback.
    return result
end
-- The exact target fallback is not execution permission. Native throw
-- geometry and the existing coordinator still own release and settlement.
function M.optional_anchors18(api,target,enemies,kind,max_count,retry)
    if not valid(target) then return {} end
    local result
    if api and api.run_family_optional then
        result=api:run_family_optional('SmartAbilities.GrenadeAlternatives',.003,function(stop)
            return M.anchors(target,enemies,kind,max_count,retry,stop)
        end)
    end
    return result or {{x=target.x,y=target.y,z=target.z,kind='target',score=0}}
end
return M
