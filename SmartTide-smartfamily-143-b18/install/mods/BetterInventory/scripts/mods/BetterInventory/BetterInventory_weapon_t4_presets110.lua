-- HOTFIX110: read-only, per-character source of saved weapon-preset references.
-- No equipment, crafting, purchases, settings or character data are changed.
local Policy = {}
local SLOTS = { "slot_primary", "slot_secondary" }

local function item_id(value)
    if (type(value) == "string" or type(value) == "number") and tostring(value) ~= "" then return tostring(value) end
    if type(value) ~= "table" then return nil end
    local id = value.gear_id or value.gearId or value.uuid
    if (type(id) == "string" or type(id) == "number") and tostring(id) ~= "" then
        return tostring(id)
    end
    return nil
end

function Policy.source_is_used(character_id, old_id, profile)
    if character_id == nil or old_id == nil or tostring(character_id) == "" or tostring(old_id) == "" then
        return nil, "invalid_character_or_gear_id"
    end
    if type(profile) ~= "table" then return nil, "profile_unavailable" end
    local profile_id = profile.character_id or profile.characterId
    if profile_id == nil or tostring(profile_id) ~= tostring(character_id) then
        return nil, "character_mismatch"
    end
    local save = Managers and Managers.save
    if not save or type(save.character_data) ~= "function" then
        return nil, "character_save_unavailable"
    end
    local ok, data = pcall(save.character_data, save, character_id)
    if not ok or type(data) ~= "table" then
        return nil, "character_data_unavailable"
    end
    -- In native Darktide, a character with no profile_presets field has no
    -- explicitly saved builds. Never create the field or queue a save here.
    local presets = data.profile_presets
    if presets == nil then return false, "no_saved_presets" end
    if type(presets) ~= "table" then return nil, "invalid_saved_presets" end
    local wanted = tostring(old_id)
    local used = false
    for key, preset in pairs(presets) do
        -- Native SaveData stores schema metadata beside the preset array.
        -- It is not a malformed preset and must not invalidate every loadout.
        if key=="profile_presets_version" then
            if preset~=1 then
                return nil,"invalid_preset_schema_version"
            end
        else
        if type(preset) ~= "table" then return nil, "invalid_preset_entry" end
        if (preset.loadout ~= nil and type(preset.loadout) ~= "table")
            or (preset.loadout_item_ids ~= nil and type(preset.loadout_item_ids) ~= "table") then
            return nil, "invalid_preset_loadout"
        end
        for _, slot in ipairs(SLOTS) do
            local loadout = preset.loadout
            local ids = preset.loadout_item_ids
            if (loadout and item_id(loadout[slot]) == wanted)
                or (ids and item_id(ids[slot]) == wanted) then
                used = true
            end
        end
        end
    end
    return used, used and "saved_weapon_preset" or "not_used_by_saved_weapon_preset"
end

return Policy
