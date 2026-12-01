local mod = get_mod("DT13Compat")

-- Exact Darktide 1.13.4 UISettings item_type_localization_lookup inventory.
-- Preserve supplied mappings; never guess a localization key for an unknown type.
local native_types = {
    ARMS = "loc_item_type_arms",
    BODY_TATTOO = "loc_item_type_body_tattoo",
    BOON = "loc_item_type_boon",
    BUNDLE = "loc_item_type_bundle",
    CHARACTER_INSIGNIA = "loc_item_type_character_insignia",
    CHARACTER_TITLE = "loc_item_type_title",
    COMPANION_GEAR_FULL = "loc_inventory_title_slot_companion_gear_full_new",
    CRYPTIC_ARMS = "loc_item_type_cryptic_arms",
    CRYPTIC_LEGS = "loc_item_type_cryptic_legs",
    DEVICE = "loc_item_type_device",
    EMOTE = "loc_item_type_emote",
    END_OF_ROUND = "loc_item_type_end_of_round",
    EYE_COLOR = "loc_item_type_eye_color",
    FACE = "loc_item_type_face",
    FACE_HAIR = "loc_item_type_face_hair",
    FACE_MAKEUP = "loc_item_type_face_makeup",
    FACE_SCAR = "loc_item_type_face_scar",
    FACE_TATTOO = "loc_item_type_face_tattoo",
    GADGET = "loc_item_type_gadget",
    GEAR_EXTRA_COSMETIC = "loc_item_type_gear_extra_cosmetic",
    GEAR_HEAD = "loc_item_type_gear_head",
    GEAR_LOWERBODY = "loc_item_type_gear_lowerbody",
    GEAR_UPPERBODY = "loc_item_type_gear_upperbody",
    HAIR = "loc_item_type_hair",
    HAIR_COLOR = "loc_item_type_hair_color",
    LEGS = "loc_item_type_legs",
    LENS_COLOR = "loc_item_type_lens_color",
    LUGGABLE = "loc_item_type_luggable",
    METAL_COLOR = "loc_item_type_metal_color",
    PERK = "loc_item_type_perk",
    POCKETABLE = "loc_item_type_pocketable",
    PORTRAIT_FRAME = "loc_item_type_portrait_frame",
    SET = "loc_item_type_set",
    SKIN = "loc_item_type_skin",
    SKIN_COLOR = "loc_item_type_skin_color",
    TRAIT = "loc_item_type_trait",
    WEAPON_MELEE = "loc_item_type_weapon_melee",
    WEAPON_RANGED = "loc_item_type_weapon_ranged",
    WEAPON_SKIN = "loc_item_type_weapon_skin",
    WEAPON_TRINKET = "loc_item_type_trinket",
}
local ok, UISettings = pcall(require, "scripts/settings/ui/ui_settings")
if not ok or type(UISettings) ~= "table" then
    mod:error("1.13 UI compatibility: unable to load UiSettings: %s", tostring(UISettings))
    return
end
local lookup = UISettings.item_type_localization_lookup
if type(lookup) ~= "table" then
    mod:error("1.13 UI compatibility: item_type_localization_lookup is unavailable")
    return
end
local function valid_key(value)
    return type(value) == "string" and value ~= ""
end
local function ensure_lookup(t)
    if type(t) ~= "table" then return 0 end
    local added = 0
    for item_type, canonical in pairs(native_types) do
        if rawget(t, item_type) == nil then
            local existing = rawget(t, string.lower(item_type))
            rawset(t, item_type, valid_key(existing) and existing or canonical)
            added = added + 1
        end
    end
    return added
end
local added = ensure_lookup(lookup)
if added > 0 then mod:info("DT13Compat NEXT68.1: %d known native UI aliases installed", added) end

-- The feed captures the original lookup in a local. Keep it as well as a
-- subsequently replaced UiSettings lookup intact. Never install a catch-all
-- metatable that invents keys for unsupported item types.
local function ensure_current_item_lookup(item_type)
    local function ensure_item(t)
        if rawget(t, item_type) == nil then
            local existing = rawget(t, string.lower(item_type))
            rawset(t, item_type, valid_key(existing) and existing or native_types[item_type])
        end
    end
    ensure_item(lookup)
    local ok_new, current = pcall(require, "scripts/settings/ui/ui_settings")
    local active = ok_new and type(current) == "table" and current.item_type_localization_lookup
    if type(active) == "table" and active ~= lookup then ensure_item(active) end
    return type(active) == "table" and active or lookup
end

-- Explicit native family definitions bypass family(), which normally inserts tier.
-- Only titles with a demonstrated missing tier are admitted; additional families
-- require a verified native title contract (localization assets are not in source ZIP).
local missing_family_tiers = {
    loc_achievement_broker_enemies_hit_by_flash_grenade_name={id="broker_enemies_hit_by_flash_grenade_1",index=1},
    loc_achievement_broker_enemies_killed_by_missile_launcher_name={id="broker_enemies_killed_by_missile_launcher_1",index=1},
}
-- Native family() assigns tier from family_index. Preserve existing context,
-- do not modify the definition, translations, progress, rewards or other titles.
local ok_helper, helper = pcall(require, "scripts/managers/achievements/utility/achievement_ui_helper")
if ok_helper and type(helper) == "table" and type(helper.localized_title) == "function" then
    mod:hook(helper, "localized_title", function(func, definition, ...)
        local family=type(definition)=="table" and missing_family_tiers[definition.title]
        if family and (definition.id==nil or definition.id==family.id)
            and definition.family_index==family.index then
            local variables = definition.loc_title_variables
            if variables == nil or (type(variables) == "table" and variables.tier == nil) then
                local copy, context = {}, {}
                for key, value in pairs(definition) do copy[key] = value end
                for key, value in pairs(variables or {}) do context[key] = value end
                context.tier = definition.family_index
                copy.loc_title_variables = context
                return func(copy, ...)
            end
        end
        return func(definition, ...)
    end)
else
    mod:warning("DT13Compat NEXT68.1: achievement title helper unavailable")
end

-- Native Items.obtained_display_name resolves the achievement label only AFTER
-- an initial context-free Localize. Handle the known reward path before that
-- call; retain native output/description and never fabricate an achievement.
local items_ok,items=pcall(require,"scripts/utilities/items")
local source_ok,sources=pcall(require,"scripts/settings/item/item_source_settings")
if items_ok and source_ok and type(items)=="table" and type(sources)=="table"
    and type(items.obtained_display_name)=="function" and ok_helper and type(helper)=="table" then
    mod:hook(items,"obtained_display_name",function(func,item,...)
        local source=type(item)=="table" and sources[item.source]
        if not source or not source.is_achievement or source.display_name~="loc_item_source_achievement"
            or not item.slots or not item.slots[1] or type(helper.get_achievement_by_reward_item)~="function"
            or not Managers or not Managers.player or not Managers.achievements then return func(item,...) end
        local achievement=helper.get_achievement_by_reward_item(item)
        if not achievement or not achievement.id then return func(item,...) end
        local player=Managers.player:local_player(1)
        if not player then return func(item,...) end
        local label=helper.localized_title(achievement)
        if type(label)~="string" or label=="" then return func(item,...) end
        local optional_description
        if not Managers.achievements:achievement_completed(player,achievement.id) then
            if achievement.type=="meta" then
                optional_description=Localize("loc_inventory_cosmetic_item_acquisition_penance_description_multiple_requirement",true,{penance_amount=table.size(achievement.achievements)})
            else optional_description=helper.localized_description(achievement) end
        end
        local color=Color.terminal_text_body(255,true)
        local colored=Localize("loc_color_value_fomat_key",true,{value=label,r=color[2],g=color[3],b=color[4]})
        return Localize(source.display_name,true,{achievement_label=colored}),optional_description
    end)
end

local notification_class = CLASS and CLASS.ConstantElementNotificationFeed
if not notification_class then
    local ok_feed, feed = pcall(require,
        "scripts/ui/constant_elements/elements/notification_feed/constant_element_notification_feed")
    if ok_feed and type(feed) == "table" then notification_class = feed end
end
local native_false_positive_format = 'Item type %q is not defined in UiSettings.item_type_localization_lookup!'
local suppressed_types = {}
if notification_class then
    mod:hook(notification_class, "_generate_notification_data", function(func, self, message_type, data, ...)
        if message_type ~= "item_granted" and message_type ~= "penance_item_can_be_claimed" then
            return func(self, message_type, data, ...)
        end
        local item = type(data) == "table" and data or nil
        if item and item.ignore_in_notifications then return func(self, message_type, data, ...) end
        if message_type == "item_granted" and item and item.reason then item = item.item end
        local item_type = type(item) == "table" and item.item_type or nil
        if type(item_type) ~= "string" or native_types[item_type] == nil then
            return func(self, message_type, data, ...)
        end
        local active_lookup = ensure_current_item_lookup(item_type)
        -- The native 1.13.4 renderer logs this exact diagnostic unconditionally
        -- even when the lookup succeeds. Filter only the current known item,
        -- with a real, nonempty lookup in both captured/current tables.
        if not valid_key(rawget(lookup, item_type))
            or not valid_key(rawget(active_lookup, item_type)) then
            return func(self, message_type, data, ...)
        end
        local logger = Log
        local original_exception = logger and logger.exception
        if type(original_exception) ~= "function" then return func(self, message_type, data, ...) end
        logger.exception = function(system, format_string, reported_type, ...)
            if system == "ConstantElementNotificationFeed"
                and format_string == native_false_positive_format
                and reported_type == item_type then
                if not suppressed_types[item_type] then
                    suppressed_types[item_type] = true
                    mod:info("DT13Compat NEXT68.1: native unconditional notification diagnostic corrected for %s", item_type)
                end
                return nil
            end
            return original_exception(system, format_string, reported_type, ...)
        end
        local success, result = pcall(func, self, message_type, data, ...)
        logger.exception = original_exception
        if not success then error(result, 0) end
        return result
    end)
else
    mod:warning("DT13Compat notification hook unavailable at load; no unsafe UI patch installed")
end
