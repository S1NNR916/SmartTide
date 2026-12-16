-- Lua 5.4 offline extraction. Only load native numeric settings and declarations.
-- UI formatting, lunge names and companion callbacks are outside this projection.
local root=assert(arg[1])
local env=setmetatable({table=setmetatable({},{__index=table})},{__index=_G})
function env.table.merge(a,b) for k,v in pairs(b) do a[k]=v end return a end
function env.table.clone(t) return env.table.merge({},t) end
local damage=assert(io.open(root.."/scripts/settings/damage/damage_settings.lua"))
local constants=damage:read("*a")
damage:close()
local function value(key) return assert(tonumber(constants:match("local "..key.." = ([%d.]+)"))) end
local deps={
    ["scripts/utilities/ui/text"]={convert_to_roman_numerals=tostring},
    ["scripts/settings/damage/damage_settings"]={ranged_close=value("CLOSE_RANGE"),ranged_far=value("FAR_RANGE"),in_melee_range=value("MELEE_RANGE")},
    ["scripts/settings/damage/power_level_settings"]={},
    ["scripts/settings/companion/companion_servo_skull_settings"]={},
    ["scripts/settings/ability/special_rules_settings"]={special_rules={}},
    ["scripts/settings/lunge/lunge_templates"]=setmetatable({},{__index=function() return {} end}),
}
function env.require(path)
    if not deps[path] then
        assert(path:match("^scripts/settings/talent/talent_settings") or path:match("^scripts/settings/ability/player_abilities/abilities/"))
        deps[path]=assert(loadfile(root.."/"..path..".lua","t",env))()
    end
    return deps[path]
end
local file=assert(io.open(root.."/scripts/settings/archetype/archetype_settings.lua"))
local names=assert(file:read("*a"):match("archetype_names = table.enum%(unpack%((%b{})"))
file:close()
local cols={"ability_group","ability_template","usage_cost_type","max_charges","max_resource","resource_cost_per_charge",
    "resource_cost_per_use","resource_regen_per_second","resource_regen_percent_per_second","only_uses_charges",
    "resource_pool_override","min_charges_usage_cost","max_charges_usage_cost","stat_buff","required_weapon_type"}
print("archetype,id,"..table.concat(cols,",")..",base_seconds_per_cost,conditional_fields")
for class in names:gmatch('"(%w+)"') do
    local defs=env.require("scripts/settings/ability/player_abilities/abilities/"..class.."_abilities")
    local ids={}
    for id in pairs(defs) do ids[#ids+1]=id end
    table.sort(ids)
    for _,id in ipairs(ids) do
        local d=defs[id]
        local row={class,id}
        for _,k in ipairs(cols) do
            local v=d[k]
            if type(v)=="table" then v=v.min and v.max and (v.min..".."..v.max) or "dynamic" end
            row[#row+1]=v~=nil and tostring(v) or ""
        end
        local cost=d.resource_cost_per_charge or d.resource_cost_per_use
        local rate=d.resource_regen_per_second
        local base=d.max_charges~=0 and not d.only_uses_charges and type(cost)=="number" and cost>0 and rate and rate>0 and not d.resource_regen_percent_per_second
        row[#row+1]=base and tostring(cost/rate) or ""
        local flags={}
        for k,v in pairs(d) do
            if type(v)=="function" or k:find("pause") or k:find("regen_condition") then flags[#flags+1]=k end
        end
        table.sort(flags)
        row[#row+1]=table.concat(flags,"+")
        print(table.concat(row,","))
    end
end
