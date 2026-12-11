--[[
  Name: Stimmfo
  Author: Wobin
  Date: 25/08/2026
  Repository: https://github.com/Wobin/Stimmfo
]]--

local mod = get_mod("Stimmfo")
mod.version = mod.get_metadata and mod:get_metadata("version") or "unknown"

local broker_settings_ok, BrokerTalentSettings = pcall(require, "scripts/settings/talent/talent_settings_broker")

local STIMM_SLOT = "slot_pocketable_small"
local LOC_BRAIN_RUPTURE = "loc_talent_psyker_brain_burst_improved"
local BROKER_DURATION_PASSIVE = "broker_passive_stimm_increased_duration"
local BROKER_BASE_DURATION = 15
local BROKER_DURATION_BONUS = 5
local BROKER_BRANCHES = { "combat", "concentration", "durability", "celerity" }
local BROKER_COLOUR_PREFIX = "stimmfo_broker_colour_"
local BROKER_COLOUR_MODE = "stimmfo_broker_colour_mode"
local COLOUR_RESET = "{#reset()}"

local BROKER_IS_BRANCH = {}

for i = 1, #BROKER_BRANCHES do
  BROKER_IS_BRANCH[BROKER_BRANCHES[i]] = true
end

local branch_colours = {}
local colouring_enabled = false

local player

local hud_element_settings = {
  class_name = "Stimmformation",
  filename = "Stimmfo/scripts/mods/Stimmfo/Stimmformation",
  use_hud_scale = true,
  use_retained_mode = false,
  visibility_groups = {
    "alive"
  },
  validation_function = function() return not mod.in_hub() end
}

mod.in_hub = function()
  local gm = Managers.state and Managers.state.game_mode
  if not gm then return true end
  return gm:game_mode_name() == "hub"
end

mod.getPlayer = function(self)
  if player then return player end
  player = Managers.player and Managers.player:local_player_safe(1)
  return player
end

local function refresh_branch_colour(branch)
  local colour = colouring_enabled and mod:get(BROKER_COLOUR_PREFIX .. branch)

  if type(colour) == "table" and colour[2] and colour[3] and colour[4] then
    branch_colours[branch] = string.format("{#color(%d,%d,%d)}", colour[2], colour[3], colour[4])
  else
    branch_colours[branch] = nil
  end
end

mod.refreshBranchColours = function()
  colouring_enabled = mod:get(BROKER_COLOUR_MODE) == "on"

  for i = 1, #BROKER_BRANCHES do
    refresh_branch_colour(BROKER_BRANCHES[i])
  end
end

mod.on_setting_changed = function(setting_id)
  if setting_id == BROKER_COLOUR_MODE then
    mod.refreshBranchColours()
  else
    local branch = setting_id and string.match(setting_id, "^" .. BROKER_COLOUR_PREFIX .. "(%a+)$")

    if not branch or not BROKER_IS_BRANCH[branch] then return end

    refresh_branch_colour(branch)
  end

  mod._cached_stimm = nil
  mod._cached_profile = nil
end

mod.getBrokerMix = function(self, local_player)
  local unit = local_player and local_player.player_unit
  local talent_extension = unit and ScriptUnit.has_extension(unit, "talent_system")
  local stimm = broker_settings_ok and BrokerTalentSettings and BrokerTalentSettings.broker_stimm

  if not talent_extension or not stimm or not talent_extension.buff_template_tier then
    return ""
  end

  local best = {}

  for talent_name, data in pairs(stimm) do
    local tier = talent_extension:buff_template_tier(talent_name)
    local talent_data = tier and tier > 0 and data.talent_data
    local key = talent_data and talent_data.display_name

    if key then
      local rank = tonumber(string.match(talent_name, "_(%d+)%a?$")) or tier
      local branch = string.match(talent_name, "^broker_stimm_(%a+)_")

      if not best[key] or rank > best[key].rank then
        best[key] = { rank = rank, format_values = talent_data.format_values, branch = branch }
      end
    end
  end

  local branches = {}

  for key, entry in pairs(best) do
    branches[#branches + 1] = {
      text = (function()
        -- Native broker stimm names require {tier}. Never mutate the shared
        -- talent-data format_values table; always supply the actual tier.
        local values = {}
        if type(entry.format_values) == "table" then
          for k, v in pairs(entry.format_values) do values[k] = v end
        end
        if values.tier == nil then values.tier = entry.rank end
        return Localize(key, true, values)
      end)(),
      colour = branch_colours[entry.branch]
    }
  end

  if #branches == 0 then return "" end

  table.sort(branches, function(a, b) return a.text < b.text end)

  local terms = {}

  for i = 1, #branches do
    local entry = branches[i]
    terms[i] = entry.colour and (entry.colour .. entry.text .. COLOUR_RESET) or entry.text
  end

  local duration = BROKER_BASE_DURATION
  local bonus = talent_extension:buff_template_tier(BROKER_DURATION_PASSIVE)

  if bonus and bonus > 0 then
    duration = duration + BROKER_DURATION_BONUS
  end

  return "[" .. duration .. "s] [" .. table.concat(terms, " / ") .. "]"
end

mod.getStimmfo = function(self)
  local local_player = self:getPlayer()
  local prof = local_player and local_player:profile()

  if self._cached_stimm == self.stimmName and self._cached_profile == prof then
    return self._cached_info
  end

  local infoString = ""

  if not prof then return infoString end

  if self.stimmName == "syringe_broker_pocketable" then
    infoString = self:getBrokerMix(local_player)
  elseif self.stimmName == "syringe_corruption_pocketable" then
    infoString = self:localize("stimmfo_short_med")
  elseif self.stimmName == "syringe_ability_boost_pocketable" then
    infoString = self:localize("stimmfo_short_concentration")
  elseif self.stimmName == "syringe_power_boost_pocketable" then
    infoString = self:localize("stimmfo_short_combat")
  elseif self.stimmName == "syringe_speed_boost_pocketable" then
    infoString = self:localize("stimmfo_short_celerity")
  end

  self._cached_stimm = self.stimmName
  self._cached_profile = prof
  self._cached_info = infoString
  return infoString
end

mod.on_game_state_changed = function(status, state_name)
  if status == "exit" and state_name == "StateGameplay" then
    mod.stimmElement = nil
    mod.stimmPivot = nil
    mod.stimmName = nil
    mod.wielded = nil
    mod._cached_stimm = nil
    mod._cached_profile = nil
    mod._cached_info = nil
    player = nil
  end
end

mod.on_all_mods_loaded = function ()
  mod:info(mod.version)

  mod.refreshBranchColours()

  -- HOTFIX54: The game loads all 12 Broker-stimm display names during mission
  -- intro without passing format_values. Some names contain {tier}; this is
  -- outside getBrokerMix(), whose real Roman tiers were fixed in HOTFIX46.
  -- For missing contexts only, inject an EMPTY tier (native optional b/c use
  -- empty string too). Never guess a rank or rewrite another localization key.
  if not mod._hf54_tier_hook_installed then
  mod:hook("LocalizationManager", "localize", function(func, self, key, no_cache, context)
    if type(key) == "string" then
      local branch, suffix = string.match(key,
          "^loc_talent_broker_stimm_([a-z]+)_([abc])$")
      if branch and BROKER_IS_BRANCH[branch] and (not context or context.tier == nil) then
        local safe_context = {}
        if type(context) == "table" then
          for k, v in pairs(context) do safe_context[k] = v end
        end
        safe_context.tier = ""
        return func(self, key, no_cache, safe_context)
      end
    end
    return func(self, key, no_cache, context)
  end)
  mod._hf54_tier_hook_installed = true
  end

  if not mod.register_hud_element then
    mod:echo("Not running latest dmf")
    return
  end

  mod:register_hud_element(hud_element_settings)

  mod:hook_safe("HudElementPlayerWeapon", "update", function(self, dt, t, ui_renderer)
    if self._slot_name == STIMM_SLOT then
      mod.stimmName = self._widgets_by_name.icon and self._widgets_by_name.background and self._data and self._data.item and self._data.item.weapon_template
    end
  end)

  mod:hook_safe("HudElementPlayerWeaponHandler", "_set_wielded_slot", function (self, wielded_slot)
    mod.wielded = wielded_slot == STIMM_SLOT
  end)

  mod:hook_safe("HudElementPlayerWeaponHandler", "_align_weapon_scenegraphs", function(self)
    local player_weapons_array = self._player_weapons_array

    for i = 1, #player_weapons_array do
      local data = player_weapons_array[i]

      if data.slot_id == STIMM_SLOT then
        mod.stimmElement = data.hud_element_player_weapon
        mod.stimmPivot = self._ui_scenegraph.weapon_pivot
        return
      end
    end

    mod.stimmElement = nil
    mod.stimmPivot = nil
    mod.stimmName = nil
    mod._cached_stimm = nil
    mod._cached_info = nil
  end)
end
