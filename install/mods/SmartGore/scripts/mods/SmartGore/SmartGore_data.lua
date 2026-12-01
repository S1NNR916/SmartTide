-- SmartGore 2.1.6: cinematic defaults with bounded native blood and no gameplay modifications.
local mod = get_mod("SmartGore")
local path = "SmartGore/scripts/mods/SmartGore/"
local Sources = mod:io_dofile(path .. "SmartGore_sources")
local Balance = mod:io_dofile(path .. "SmartGore_balance")
local Catalog = mod:io_dofile(path .. "SmartGore_effect_catalog")
local gib_ok, GibbingSettings = pcall(require, "scripts/settings/gibbing/gibbing_settings")
if not gib_ok or type(GibbingSettings) ~= "table" then GibbingSettings = {} end
if type(Sources) ~= "table" or type(Sources.order) ~= "table" or type(Sources.families) ~= "table" then
    error("SmartGore: missing source catalog")
end
if type(Balance) ~= "table" then error("SmartGore: missing family defaults") end
if type(Catalog) ~= "table" then Catalog = {} end

local function select_options(items)
    local result, found = {{text="off", value="off"}}, {}
    for key, value in pairs(items or {}) do
        local name = type(value) == "string" and value or type(key) == "string" and key or nil
        if name and name ~= "off" then found[name] = true end
    end
    local names = {}
    for name in pairs(found) do names[#names+1] = name end
    table.sort(names)
    for _, name in ipairs(names) do result[#result+1] = {text=name, value=name} end
    return result
end
local gib_options = select_options(GibbingSettings.gibbing_types)
-- DMF localizes dropdown options in place. Each family needs its own table.
local function copy_options(options)
    local result = {}
    for index, item in ipairs(options) do
        result[index] = {text=item.text, value=item.value}
    end
    return result
end
local function has_option(items, value)
    for _, item in ipairs(items) do if item.value == value then return true end end
    return false
end
local all_fx = {}
for name in pairs(Catalog) do all_fx[#all_fx+1] = name end
table.sort(all_fx)
local global_fx = {{text="off",value="off"}}
for index, name in ipairs(all_fx) do
    global_fx[#global_fx+1] = {text="fx_"..index,value=name}
end
local function family_fx_options(mechanic)
    local keywords = {
        cut={"blood","gib","spray"}, impact={"hit","dust","impact"},
        heat={"flame","fire","burn"}, shock={"spark","electric","shock","lightning"},
        energy={"warp","plasma","void","energy"},
        projectile={"blood","impact","explosion"}, generic={"blood","impact","gib"},
    }
    local result = {{text="off",value="off"},{text="use_global",value="use_global"}}
    local count = 0
    for _, name in ipairs(all_fx) do
        local lower_name = string.lower(name)
        for _, word in ipairs(keywords[mechanic] or keywords.generic) do
            if string.find(lower_name, word, 1, true) then
                result[#result+1] = {text=name,value=name}
                count = count+1
                break
            end
        end
        if count>=8 then break end
    end
    return result
end
local function mechanism(family)
    if family=="flame" or family=="staff_inferno" or family=="grenade_fire" then return "heat" end
    if family=="staff_electro" or family=="psyker_smite" or family=="power_maul" or family=="arc" then
        return "shock"
    end
    if family=="plasma" or family=="staff_voidstrike" or family=="staff_voidblast" or
       family=="force_sword" then return "energy" end
    if family=="knife" or family=="chain" or family=="power_sword" or
       family=="sword" or family=="axe" then return "cut" end
    if family=="blunt" or family=="ogryn_melee" or family=="thunder_hammer" then return "impact" end
    return "projectile"
end

-- All category switches are in one general panel. Family controls are lazy-visible.
local categories = {"melee", "ranged", "grenade", "psyker", "ability"}
local main_widgets = {
    {setting_id="gore_enabled_v215",type="checkbox",default_value=true},
}
for _, category in ipairs(categories) do
    main_widgets[#main_widgets+1] = {
        setting_id="category_"..category.."_enabled_v215",type="checkbox",default_value=true,
    }
end
main_widgets[#main_widgets+1] = {
    setting_id="gore_style_v217",type="dropdown",default_value="cinematic",options={
        {text="gore_style_classic_v217",value="classic"},
        {text="gore_style_vivid_v217",value="vivid"},
        {text="gore_style_cinematic_v217",value="cinematic"},
    },
}
main_widgets[#main_widgets+1] = {setting_id="blood_splatter_v217",type="checkbox",default_value=true}
main_widgets[#main_widgets+1] = {
    setting_id="blood_chance_v225",type="numeric",default_value=35,
    range={0,100},step_size_value=0.5,decimals_number=1,
}
main_widgets[#main_widgets+1] = {
    setting_id="gib_relative_to_blood_v225",type="numeric",default_value=50,
    range={0,100},step_size_value=0.5,decimals_number=1,
}
main_widgets[#main_widgets+1] = {
    setting_id="blood_max_per_second_v217",type="numeric",default_value=4,
    range={0,4},step_size_value=1,
}
main_widgets[#main_widgets+1] = {setting_id="allow_area_gore_v215",type="checkbox",default_value=true}
main_widgets[#main_widgets+1] = {setting_id="allow_dot_gore",type="checkbox",default_value=false}
main_widgets[#main_widgets+1] = {setting_id="enable_for_teammates",type="checkbox",default_value=false}
main_widgets[#main_widgets+1] = {setting_id="enable_for_owned_companions",type="checkbox",default_value=true}
main_widgets[#main_widgets+1] = {setting_id="enable_on_ragdoll_hits",type="checkbox",default_value=false}
main_widgets[#main_widgets+1] = {
    setting_id="max_effects_per_second_v215",type="numeric",default_value=3,range={1,8},step_size_value=1,
}
main_widgets[#main_widgets+1] = {
    setting_id="max_effects_per_frame",type="numeric",default_value=1,range={1,4},step_size_value=1,
}
main_widgets[#main_widgets+1] = {
    setting_id="add_extra_vfx",type="dropdown",default_value="off",options=global_fx,
}
main_widgets[#main_widgets+1] = {
    setting_id="log_mode",type="dropdown",default_value="summary",options={
        {text="off",value="off"},{text="summary",value="summary"},{text="verbose",value="verbose"},
    },
}

local family_options, family_widgets = {}, {}
for _, family in ipairs(Sources.order) do
    local metadata = Sources.families[family]
    local defaults = Balance[family]
    if type(metadata)~="table" or type(defaults)~="table" then
        error("SmartGore: incomplete family defaults: "..tostring(family))
    end
    local root = "family_"..family
    local bolter_type = family=="bolter" and has_option(gib_options,"boltshell") and "boltshell" or "off"
    local sub = {
        {setting_id=root.."_enabled_v215",type="checkbox",default_value=true},
        {setting_id=root.."_intensity_v215",type="numeric",default_value=defaults.intensity,range={1,5},step_size_value=1},
        {setting_id=root.."_chance_v215",type="numeric",default_value=defaults.chance,range={0,100},step_size_value=1},
        {setting_id=root.."_critical_bonus_v215",type="numeric",default_value=defaults.critical_bonus,range={0,50},step_size_value=1},
        {setting_id=root.."_weakspot_bonus_v215",type="numeric",default_value=defaults.weakspot_bonus,range={0,50},step_size_value=1},
        {setting_id=root.."_gib_push_v215",type="numeric",default_value=defaults.gib_push,range={1,3},step_size_value=0.05,decimals_number=2},
        {setting_id=root.."_ragdoll_push_v215",type="numeric",default_value=defaults.ragdoll_push,range={1,3},step_size_value=0.05,decimals_number=2},
        {setting_id=root.."_gib_type",type="dropdown",default_value=bolter_type,options=copy_options(gib_options)},
        {setting_id=root.."_vfx",type="dropdown",default_value="off",options=family_fx_options(mechanism(family))},
        {setting_id=root.."_sfx",type="checkbox",default_value=false},
        {setting_id=root.."_allow_area_v215",type="checkbox",default_value=true},
        {setting_id=root.."_allow_dot",type="checkbox",default_value=false},
    }
    for _, variant in ipairs({"light","heavy","special","charged","unknown"}) do
        local initial = variant~="unknown" and (variant~="special" or metadata.category=="melee")
        sub[#sub+1] = {
            setting_id=root.."_"..variant.."_enabled_v215",type="checkbox",default_value=initial,
        }
    end
    family_widgets[#family_widgets+1] = {
        setting_id=root,type="group",sub_widgets=sub,
    }
    family_options[#family_options+1] = {
        text="select_family_"..family,value=family,show_widgets={#family_widgets},
    }
end

return {
    name=mod:localize("mod_name"),
    description=mod:localize("mod_description"),
    is_togglable=true,
    options={widgets={
        {setting_id="main_settings_v216",type="group",sub_widgets=main_widgets},
        {setting_id="family_settings_v216",type="group",sub_widgets={
            {setting_id="selected_family_v216",type="dropdown",default_value="knife",
             options=family_options,sub_widgets=family_widgets},
        }},
    }},
}
