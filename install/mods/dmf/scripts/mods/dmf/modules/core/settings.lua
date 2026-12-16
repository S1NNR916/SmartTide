---@class DMFMod
local dmf = get_mod("DMF")

--[[
  Settings manager.
  * Operates settings within the mod namespace (you can define settings with the same name for different mods)
  * Settings location: "%AppData%\Roaming\Fatshark\Warhammer End Times Darktide\user_settings.config"
  * All settings are saved to the settings-file when game state changes, when options menu is closed, and on reload
  * Serializable settings types: number, string, boolean, table (array-like and map-like, but not mixed)
--]]

local _mods_settings = Application.user_setting("mods_settings") or {}

-- Track replacements by setting. A durable transaction may flush a single
-- setting, leaving unrelated edits pending for the normal DMF save event.
local dirty = {}

local function save_all_settings(only_mod, only_key, fields)
  local pending = {}
  if only_mod and only_key then
    local stamp = dirty[only_mod] and dirty[only_mod][only_key]
    if stamp then pending[1] = {only_mod, only_key, stamp} end
  else
    for name, changes in pairs(dirty) do
      for key, stamp in pairs(changes) do
        pending[#pending + 1] = {name, key, stamp}
      end
    end
  end
  if #pending == 0 then return true end

  local function persist()
    for _, entry in ipairs(pending) do
      local name, key = entry[1], entry[2]
      local value = _mods_settings[name][key]
      -- Application accepts a variable-length settings path. Only an
      -- explicit, single-setting caller may provide changed child keys.
      if only_mod and only_key and fields and #fields > 0 then
        for _, field in ipairs(fields) do
          if Application.set_user_setting("mods_settings", name, key, field, value[field]) == false then
            return false
          end
        end
      elseif Application.set_user_setting("mods_settings", name, key, value) == false then
        return false
      end
    end
    return Application.save_user_settings() ~= false
  end

  local success, result = pcall(persist)
  if not success or result ~= true then
    dmf:error("Darktide Mod Framework failed to save mods settings: %s", tostring(result))
    return false
  end
  for _, entry in ipairs(pending) do
    local changes = dirty[entry[1]]
    if changes and changes[entry[2]] == entry[3] then
      changes[entry[2]] = nil
      if not next(changes) then dirty[entry[1]] = nil end
    end
  end
  return true
end

local function serialize_vector4(setting_value)
  if type(setting_value) == "userdata" and Script.type_name(setting_value) == "Vector4" then
    return {
      Quaternion.to_elements(setting_value),
    }
  end

  return setting_value
end

-- #####################################################################################################################
-- ##### DMFMod ########################################################################################################
-- #####################################################################################################################

--[[
  Sets mod's setting to a given value. If setting is used in some option widget, make sure given
  value matches one of the predefined values in this widget.
  * setting_id    [string]  : setting's identifier
  * setting_value [anything]: setting value (can be any SJSON serializable format)
  * notify_mod    [bool]    : if 'true', calls 'mod.on_setting_changed' event
--]]
function DMFMod:set(setting_id, setting_value, notify_mod)
  local mod_name = self:get_name()

  if not _mods_settings[mod_name] then
    _mods_settings[mod_name] = {}
  end

  local mod_settings = _mods_settings[mod_name]
  setting_value = serialize_vector4(setting_value)
  mod_settings[setting_id] = type(setting_value) == "table" and table.clone(setting_value) or setting_value

  dirty[mod_name] = dirty[mod_name] or {}
  dirty[mod_name][setting_id] = {}

  if notify_mod then
    dmf.mod_setting_changed_event(self, setting_id)
  end
end


--[[
  Returns a mod's setting. Don't call this method for table settings very frequently, because tables are cloned on every
  call.
  * setting_id [string]: setting's identifier
--]]
function DMFMod:get(setting_id)
  local mod_name = self:get_name()
  local mod_settings = _mods_settings[mod_name]
  local setting_value = mod_settings and mod_settings[setting_id]

  return type(setting_value) == "table" and table.clone(setting_value) or setting_value
end

-- #####################################################################################################################
-- ##### DMF internal functions and variables ##########################################################################
-- #####################################################################################################################

function dmf._get_setting_value(mod_name, setting_id)
  local mod_settings = _mods_settings[mod_name]

  return mod_settings and mod_settings[setting_id]
end

function dmf.save_unsaved_settings_to_file(mod_name, setting_id, fields)
  -- Keep the existing no-argument and method-call conventions.
  if type(mod_name) ~= "string" or not setting_id then return save_all_settings() end
  return save_all_settings(mod_name, setting_id, fields)
end

function dmf.mod_has_settings(mod)
  if _mods_settings[mod:get_name()] then
    return true
  end
end
