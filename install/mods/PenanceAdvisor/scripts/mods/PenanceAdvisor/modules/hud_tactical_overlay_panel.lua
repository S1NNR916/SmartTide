local mod = get_mod("PenanceAdvisor")

mod.hud_tactical_overlay_panel = mod.hud_tactical_overlay_panel or {}

local ALL_GROUPS = {
	"mission",
	"class",
	"weapon",
	"other",
}
local GROUP_SETTING_ID_BY_GROUP = {
	mission = "show_group_mission",
	class = "show_group_class",
	weapon = "show_group_weapons",
	other = "show_group_other",
}
local DEFAULT_GROUP_ENABLED_BY_GROUP = {
	mission = true,
	class = true,
	weapon = false,
	other = true,
}
local DEFAULT_MAX_PER_GROUP = 3

local RETRY_INTERVAL_SECONDS = 1

-- A HUD hook may run before login/character creation. Only the engine's
-- null-safe accessor is permitted; the raw accessor can AV in peer_id().
local function safe_local_player()
	local pm = Managers and Managers.player
	if not pm or (type(pm._num_players) == "number" and pm._num_players <= 0) then
		return nil
	end
	if type(pm.local_player_safe) ~= "function" then
		return nil
	end
	local core = get_mod("SmartCombatCore")
	local api = core and (not core.is_enabled or core:is_enabled()) and core.smart_api
	if api and api.forecast_local_player then
		return api:forecast_local_player()
	end
	local ok, player = pcall(pm.local_player_safe, pm, 1)
	return ok and player or nil
end

local function resolve_in_hub()
	local ok, mechanism_name = pcall(function ()
		return Managers.mechanism:mechanism_name()
	end)

	return ok and mechanism_name == "hub"
end

local function in_hub(state)
	if state.in_hub == nil then
		state.in_hub = resolve_in_hub()
	end

	return state.in_hub
end

local function favorite_ids()
	local save_manager = Managers.save
	local ok, account_data = pcall(function ()
		return save_manager and save_manager:account_data()
	end)

	return (ok and account_data and account_data.favorite_achievements) or {}
end

local function resolve_player_context(state, player)
	if state.archetype_name and state.equipped_weapon_patterns and state.active_talents then
		return
	end

	mod.player_context.resolve_player(player or safe_local_player(), state)
end

mod.hud_tactical_overlay_panel.ordered_candidate_ids = function (runtime, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, group_by_id, total_cap, talent_by_id, max_per_group_override)
	local ids_by_group = {
		mission = {},
		class = {},
		weapon = {},
		other = {},
	}

	for id in pairs(runtime.definitions) do
		local group_ids = ids_by_group[group_by_id[id] or "other"]

		if group_ids and not runtime.completed_by_id[id] and not runtime.is_blocked_by_id[id] and runtime.priority_score_by_id[id] and mission_by_id[id] and difficulty_by_id[id] and archetype_by_id[id] and weapon_by_id[id] and (not talent_by_id or talent_by_id[id]) then
			group_ids[#group_ids + 1] = id
		end
	end

	local tracked_by_id = {}
	local favorites = favorite_ids()

	for i = 1, #favorites do
		tracked_by_id[favorites[i]] = true
	end

	local ordered_ids = {}

local max_per_group = max_per_group_override or mod:get("mission_intro_max_penances_per_group") or DEFAULT_MAX_PER_GROUP

	for i = 1, #ALL_GROUPS do
		local group = ALL_GROUPS[i]
		local setting_id = GROUP_SETTING_ID_BY_GROUP[group]
		local group_enabled = mod:get(setting_id)

		if group_enabled == nil then
			group_enabled = DEFAULT_GROUP_ENABLED_BY_GROUP[group]
		end

		local ids = group_enabled and ids_by_group[group] or nil

		if ids and #ids > 0 then
			table.sort(ids, function (a, b)
				local tracked_a = tracked_by_id[a] or false
				local tracked_b = tracked_by_id[b] or false

				if tracked_a ~= tracked_b then
					return tracked_a
				end

				return (runtime.priority_score_by_id[a] or 0) > (runtime.priority_score_by_id[b] or 0)
			end)

			local limit = (max_per_group > 0) and math.min(#ids, max_per_group) or #ids

			for j = 1, limit do
				if #ordered_ids >= total_cap then
					return ordered_ids
				end

				ordered_ids[#ordered_ids + 1] = ids[j]
			end
		end
	end

	return ordered_ids
end

mod.hud_tactical_overlay_panel.resolve_mode = function (mech_data)
	if mech_data and mech_data.havoc_data then
		return "havoc_locked"
	elseif mech_data and mech_data.expedition_template_name then
		return "expedition"
	elseif mech_data and mech_data.mission_name == "psykhanium" then
		return "horde"
	end

	return "mission_board"
end

local function compute_applicability(state, player)
	if state.applicability_context_resolved then
		return
	end

	player = player or safe_local_player()
	if not player then
		return
	end

	mod.mission_context.refresh_mission_intro(nil)

	local ok, mech_data = pcall(function ()
		return Managers.mechanism:mechanism_data()
	end)
	local mode = mod.hud_tactical_overlay_panel.resolve_mode(ok and mech_data or nil)

	local selection = mod.mission_context.get_selected()

local mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, group_by_id, talent_by_id = mod.applicability.compute_for_mission(state.runtime, selection, state.archetype_name, state.equipped_weapon_patterns, mode, state.active_talents, true, player)

	state.applicability = {
		mission_by_id = mission_by_id,
		difficulty_by_id = difficulty_by_id,
		archetype_by_id = archetype_by_id,
		weapon_by_id = weapon_by_id,
		group_by_id = group_by_id,
		talent_by_id = talent_by_id,
	}
	state.applicability_context_resolved = state.archetype_name ~= nil and state.equipped_weapon_patterns ~= nil and state.active_talents ~= nil
end

local function compute_candidate_ids(state)
	local player = safe_local_player()

	if not player then
		return nil
	end

	mod.cache_builder.refresh_state66(player,state)

	resolve_player_context(state, player)
	compute_applicability(state, player)

	if not state.applicability then
		return nil
	end

	local applicability = state.applicability
	local total_cap = mod:get("tactical_overlay_condensed_list_size") or 5

	return mod.hud_tactical_overlay_panel.ordered_candidate_ids(state.runtime, applicability.mission_by_id, applicability.difficulty_by_id, applicability.archetype_by_id, applicability.weapon_by_id, applicability.group_by_id, total_cap, applicability.talent_by_id)
end

local function try_lock_in(state)
	if not state.locked_ordered_ids then
		local ordered_ids = compute_candidate_ids(state)

		if ordered_ids and state.applicability_context_resolved and state.runtime.live_ready66 then
			state.locked_ordered_ids = ordered_ids
		end
	end

	return state.locked_ordered_ids
end

local function ids_equal(a, b)
	if a == b then
		return true
	end

	if not a or not b or #a ~= #b then
		return false
	end

	for i = 1, #a do
		if a[i] ~= b[i] then
			return false
		end
	end

	return true
end

local function apply_ids(self, ui_renderer, ordered_ids)
	local state = self._penance_helper

	if ids_equal(state.current_ids, ordered_ids) then
		return
	end

	state.current_ids = ordered_ids

	if #ordered_ids == 0 then
		self:_delete_right_panel_widgets("achievements", ui_renderer)

		return
	end

	local configs = {}

	for i = 1, #ordered_ids do
		configs[i] = {
			blueprint = "achievement",
			id = ordered_ids[i],
		}
	end

	self:_create_right_panel_widgets("achievements", configs, ui_renderer)
end

mod:hook_safe(CLASS.HudElementTacticalOverlay, "init", function (self)
	self._penance_helper = {
		runtime = nil,
		archetype_name = nil,
		equipped_weapon_patterns = nil,
		active_talents = nil,
		current_ids = nil,
		poll_timer = 0,
		applicability = nil,
		applicability_context_resolved = false,

locked_ordered_ids = nil,
		
		in_hub = nil,
	}
end)

mod:hook_safe(CLASS.HudElementTacticalOverlay, "_setup_achievements", function (self, ui_renderer)
	if not mod:get("enable_tactical_overlay_condensed_list") then
		return
	end

	local state = self._penance_helper

	if not state or in_hub(state) then
		return
	end

	local ordered_ids = try_lock_in(state)

	if not ordered_ids then
		return
	end

	apply_ids(self, ui_renderer, ordered_ids)
end)

mod:hook_safe(CLASS.HudElementTacticalOverlay, "_update_achievements", function (self, dt, ui_renderer)
	if not mod:get("enable_tactical_overlay_condensed_list") then
		return
	end

	local state = self._penance_helper

	if not state or not self._context.show_right_side then
		return
	end

	if in_hub(state) then
		return
	end

	state.poll_timer = state.poll_timer + dt

	if state.poll_timer < RETRY_INTERVAL_SECONDS then
		return
	end

	state.poll_timer = 0
    if mod.cache_builder.refresh_state66(safe_local_player(),state) then
        state.locked_ordered_ids=nil
        state.applicability=nil
        state.applicability_context_resolved=false
    end
    if state.locked_ordered_ids then return end
	local ordered_ids = try_lock_in(state)

	if ordered_ids then
		apply_ids(self, ui_renderer, ordered_ids)
	end
end)

mod:hook_safe(CLASS.HudElementTacticalOverlay, "destroy", function (self)
	self._penance_helper = nil
end)
