-- Deterministic bounded contexts. No raw account/player IDs are serialized.
local M={}
local function finite(x) return type(x)=='number' and x==x and x~=math.huge and x~=-math.huge end
local function call(o,k,...) if o and type(o[k])=='function' then local ok,r=pcall(o[k],o,...);if ok then return r end end end
local function ext(u,k) if u and ScriptUnit and ScriptUnit.has_extension then local ok,r=pcall(ScriptUnit.has_extension,u,k);if ok then return r end end end
local function canonical(x,d,seen)
    if type(x)~='table' then return (type(x)=='string' or type(x)=='boolean' or finite(x)) and tostring(x) or '?' end
    if (d or 0)>5 then return '<depth>' end
    seen=seen or {};if seen[x] then return '<cycle>' end;seen[x]=true
    local ks={};for k in pairs(x) do if type(k)=='string' or type(k)=='number' then ks[#ks+1]=k end end
    table.sort(ks,function(a,b)return tostring(a)<tostring(b) end)
    local out={};for i=1,math.min(#ks,160) do local k=ks[i];local v=canonical(x[k],(d or 0)+1,seen);out[#out+1]=tostring(k)..':'..#v..':'..v end
    seen[x]=nil;return table.concat(out,'|')
end
function M.hash(x)
    local s=type(x)=='string' and x or canonical(x);local a,b=5381,52711
    for i=1,#s do local c=s:byte(i);a=(a*33+c)%2147483647;b=(b*31+c)%2147483629 end
    return tostring(a)..'-'..tostring(b)
end
function M.bucket(x,ts)
    if not finite(x) then return 'unknown' end
    for i,t in ipairs(ts) do if x<t then return tostring(i) end end
    return tostring(#ts+1)
end
function M.identity(w,profile)
    if not w or type(w.item)~='table' then return nil end
    local item=w.item;local id=item.gear_id or item.id
    if not id then return nil end
    profile=profile or {};local ar=profile.archetype
    return M.hash({gear=tostring(id),template=w.weapon_template and w.weapon_template.name or item.weapon_template,
        name=item.name,rarity=item.rarity,power=item.power_level,level=item.item_level,
        base=item.base_stats,traits=item.traits,perks=item.perks,talents=profile.talents,
        archetype=type(ar)=='table' and ar.name or ar})
end
function M.buffs(unit)
    local stats=call(ext(unit,'buff_system'),'stat_buffs')
    if type(stats)~='table' then return nil end
    local out={};local n=0
    for k,v in pairs(stats) do
        if type(k)=='string' and finite(v) and (k:find('damage',1,true) or k:find('power',1,true) or
            k:find('attack_speed',1,true) or k:find('rending',1,true) or k:find('cleave',1,true)) then
            n=n+1;if n>160 then return nil end;out[k]=math.floor(v*1000+.5)/1000
        end
    end
    return M.hash(out)
end
function M.melee(identity,buffs,ctx,edge,powered,mission)
    if not identity or not buffs or not ctx or not edge or not ctx.status then return nil end
    return {schema='22.1',revision=tostring(rawget(_G,'LOCAL_CONTENT_REVISION') or rawget(_G,'BUILD') or 'unknown'),
        identity=identity,buffs=buffs,weapon=tostring(ctx.template_name),action=tostring(edge.action_name),
        breed=tostring(ctx.status.name or 'unknown'),armor=tostring(ctx.armor_type or 'unknown'),
        distance=M.bucket(tonumber(ctx.target_distance),{1.8,2.6,3.5,5}),density=tostring(math.min(3,#(ctx.targets or {}))),
        health=M.bucket(tonumber(ctx.target_health),{250,750,2000,8000}),powered=powered==true,
        charge=tostring(edge._sms_future_stacks19 or edge._sms_charge_level or 0),
        charges=tostring(ctx.special_charges or 0),stance=tostring(ctx.root_action or 'unknown'),
        difficulty=tostring(mission and mission.difficulty or 'unknown'),modifiers=M.hash(mission and mission.modifiers or {}),origin='auto_melee'}
end
function M.zone(ctx,zone)
    if not ctx then return nil end;local c={};for k,v in pairs(ctx) do c[k]=v end;c.zone=tostring(zone or 'unknown');return c
end
function M.ranged(ctx,mission)
    -- Damage feedback has a verified synchronous hitscan witness only.
    -- Other domains retain native forecasts; do not consult incompatible persisted cohorts.
    if type(ctx)~='table' or ctx.domain~='hitscan' or not ctx.identity22 or not ctx.buffs22 or ctx.charge22~=1
        or type(ctx.damage_profile22)~='string' or ctx.damage_profile22=='' then return nil end
    local c={schema='22.1',revision=tostring(rawget(_G,'LOCAL_CONTENT_REVISION') or rawget(_G,'BUILD') or 'unknown'),
        difficulty=tostring(mission and mission.difficulty or 'unknown'),modifiers=M.hash(mission and mission.modifiers or {})}
    for _,k in ipairs({'weapon','mode','family','armor','zone','distance','stance','motion','spread','origin','phase','domain','target_motion','identity22','buffs22','charge22','damage_profile22'}) do c[k]=ctx[k] or 'unknown' end
    return c
end
M.ext=ext;M.call=call
return M
