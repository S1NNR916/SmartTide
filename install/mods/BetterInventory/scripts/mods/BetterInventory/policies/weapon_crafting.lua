local Items = require("scripts/utilities/items")
local Mastery = require("scripts/utilities/mastery")
local CraftingSettings = require("scripts/settings/item/crafting_settings")
local MechanicusSettings = require("scripts/settings/item/crafting_mechanicus_settings")

local Weapon107 = {}
local MIN_POWER = 300
local TARGET_POWER = 500
local function weapon(item)
    return type(item) == "table" and (item.item_type == "WEAPON_MELEE" or item.item_type == "WEAPON_RANGED")
end

local function finite(value)
    local n = tonumber(value)
    return n and n == n and n ~= math.huge and n ~= -math.huge and n or nil
end

local function displayed_power(item)
    if not weapon(item) or type(Items.expertise_level) ~= "function" then return nil end
    local ok, value, verified = pcall(Items.expertise_level, item, true)
    local n = ok and verified==true and finite(value) or nil
    return n and math.floor(n + 0.5) or nil
end

local function validate_costs(raw)
    if type(raw)~='table' or #raw==0 or #raw>32 then return nil end
    local sum={credits=0,plasteel=0,diamantine=0}
    local count=0
    for k,c in pairs(raw) do
        if type(k)~='number' or k<1 or k>#raw or k~=math.floor(k)
            or type(c)~='table' or sum[c.type]==nil then return nil end
        local value=finite(c.amount)
        if not value or value<0 or value~=math.floor(value) then return nil end
        sum[c.type]=sum[c.type]+value
        if sum[c.type]>9007199254740991 then return nil end
        count=count+1
    end
    if count~=#raw then return nil end
    return sum
end

local function max_available_power(mastery_data)
    if type(mastery_data) ~= "table" or not next(mastery_data) then return nil, nil end
    local ok_current, current = pcall(Mastery.get_current_expertise_cap, mastery_data)
    local ok_max, maximum = pcall(Mastery.get_max_expertise_cap, mastery_data)
    current = ok_current and finite(current) or nil
    maximum = ok_max and finite(maximum) or nil
    local ok_game, game_max = pcall(Items.max_expertise_level)
    game_max = ok_game and finite(game_max) or 500
    if not current or not maximum or maximum <= 0 or not game_max then return nil, nil end
    -- Future game releases may raise the weapon cap above 500.
    return current, math.min(TARGET_POWER,game_max,maximum)
end

local function empowerment_costs(item, from, target, mastery_cap, ultimate)
    -- Native Hadron calculation: +10 displayed Power == +1 internal Expertise;
    -- startCost keys are the floor of internal Expertise to a multiple of ten.
    local recipes = MechanicusSettings and MechanicusSettings.recipes
    local recipe = recipes and recipes.upgrade_expertise
    if not recipe or type(recipe.get_costs) ~= "function" then return nil end
    if not weapon(item) or from<MIN_POWER or target<=from or target>math.min(mastery_cap,ultimate,TARGET_POWER) then return end
    local data={expertise_data={start=from,current=target,max_available=mastery_cap,max=ultimate}}
    if recipe.is_valid_item then
        local ok,valid=pcall(recipe.is_valid_item,item,data)
        if not ok or not valid then return end
    end
    local ok, raw = pcall(recipe.get_costs, {item=item}, data)
    return ok and validate_costs(raw) and raw or nil
end

local function rarity_costs(item)
    local recipes = CraftingSettings and CraftingSettings.recipes
    local recipe = recipes and recipes.upgrade_item
    if not recipe or type(recipe.is_valid_item) ~= "function" or type(recipe.get_costs) ~= "function" then return nil end
    local valid, allowed = pcall(recipe.is_valid_item, item)
    if not valid or allowed ~= true then return nil end
    local ok, costs = pcall(recipe.get_costs, { item = item })
    return ok and validate_costs(costs) and costs or nil
end


Weapon107.displayed_power=displayed_power
Weapon107.validate_costs=validate_costs
Weapon107.rarity_costs=rarity_costs
Weapon107.empowerment_costs=empowerment_costs
Weapon107.max_available_power=max_available_power
function Weapon107.eligible(e)
    return e.strict and e.keeper and e.power and e.power>=MIN_POWER and e.power<TARGET_POWER
        and weapon(e.item) and not e.item.no_crafting
end
return Weapon107
