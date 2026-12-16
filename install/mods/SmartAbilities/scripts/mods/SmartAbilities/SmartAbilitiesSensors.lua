-- v4.7.10.11: Read-only player vitals for SmartAbilities. Lua 5.1 compatible.
-- Do not make an optional toughness percentage a fatal condition for ALL native F/G.
-- Unknown health/toughness remains nil; the tactical policy uses conservative
-- full-health/full-toughness fallbacks, never fabricated emergency values.
local M = {}
local function finite(x)
    return type(x) == "number" and x == x and x < math.huge and x > -math.huge
end
local function read(obj, method)
    if not obj or type(obj[method]) ~= "function" then return nil end
    local ok,value=pcall(obj[method],obj)
    if ok and finite(value) then return value end
    return nil
end
local function yes(obj,method)
    if not obj or type(obj[method]) ~= "function" then return nil end
    local ok,value=pcall(obj[method],obj)
    if ok and type(value)=="boolean" then return value end
end
local function ratio(current, maximum)
    if finite(current) and finite(maximum) and maximum>0 and current>=0 then
        return math.min(1,math.max(0,current/maximum))
    end
end
function M.read(unit, health, toughness, alive_table, fallback_alive, shared)
    local o={valid=false,health=nil,toughness=nil,health_source="unavailable",toughness_source="unavailable"}
    if unit==nil then o.failure="missing-player-unit";return o end
    local cached=alive_table and alive_table[unit]
    if cached==false then o.failure="native-unit-dead";return o end
    local unit_alive=cached==true
    if not unit_alive and type(fallback_alive)=="function" then
        local ok,value=pcall(fallback_alive,unit)
        unit_alive=ok and value==true
    end
    if not unit_alive then o.failure="native-unit-unconfirmed";return o end
    if not health then o.failure="health-extension-missing";return o end
    local known_living=yes(health,"is_alive")
    if known_living==false then o.failure="native-health-dead";return o end
    local actual_health,percent,maximum,tpercent
    local use_shared=shared and shared.forecast_ability_vitals
    if use_shared then
        actual_health,percent,maximum,tpercent=shared:forecast_ability_vitals(unit,health,toughness)
    else
        actual_health=read(health,"current_health")
    end
    if actual_health~=nil and actual_health<=0 then
        o.failure="native-health-dead";return o
    end
    if not use_shared then percent=read(health,"current_health_percent") end
    if percent~=nil and percent>=0 and percent<=1 then
        o.health,o.health_source=percent,"native-percent"
    else
        if not use_shared then maximum=read(health,"max_health") end
        o.health=ratio(actual_health,maximum)
        if o.health~=nil then o.health_source="current-over-max" end
    end
    if o.health==0 then o.failure="native-health-zero";return o end
    if o.health==nil and actual_health==nil and known_living~=true then
        o.failure="native-health-unconfirmed";return o
    end
    if not use_shared then tpercent=read(toughness,"current_toughness_percent") end
    if tpercent~=nil and tpercent>=0 and tpercent<=1 then
        o.toughness,o.toughness_source=tpercent,"native-percent"
    else
        o.toughness=ratio(read(toughness,"current_toughness"),read(toughness,"max_toughness"))
        if o.toughness~=nil then o.toughness_source="current-over-max" end
    end
    o.valid=true
    o.failure=nil
    return o
end
return M
