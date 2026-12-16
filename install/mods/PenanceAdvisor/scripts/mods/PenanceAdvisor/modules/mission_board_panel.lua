local mod = get_mod("PenanceAdvisor")

local AchievementUIHelper = require("scripts/managers/achievements/utility/achievement_ui_helper")

mod.mission_board_panel = mod.mission_board_panel or {}

local MISSION_LOCATION_ELEMENT_NAME = "mission_location"

local PSEUDO_MISSION_IDS = {
	qp_mission_widget = true,
	campaign_playlist_upsell = true,
}

mod.mission_board_panel.is_pseudo_mission_selected = function (mission_id)
	return mission_id ~= nil and PSEUDO_MISSION_IDS[mission_id] == true
end

mod.mission_board_panel.resolve_title = function (definition)
	local ok, title = pcall(AchievementUIHelper.localized_title, definition)

	return ok and title or definition.id
end

mod.mission_board_panel.build_candidates = function (runtime, mission_by_id, difficulty_by_id, archetype_by_id, weapon_by_id, talent_by_id)
    local candidates={}
    local c={applicable=0,done=0,open=0,unknown=0,blocked=0,filtered=0}
    for id in pairs(runtime.definitions) do
        if mission_by_id[id] and difficulty_by_id[id] and archetype_by_id[id] and weapon_by_id[id] and (not talent_by_id or talent_by_id[id]) then
            c.applicable=c.applicable+1
            local status=runtime.completion_status_by_id and runtime.completion_status_by_id[id]
            if status=="DONE" then c.done=c.done+1
            elseif status=="OPEN" then
                c.open=c.open+1
                if not runtime.is_blocked_by_id[id] and runtime.priority_score_by_id[id] then candidates[#candidates+1]=id
                else c.blocked=c.blocked+1 end
            else c.unknown=c.unknown+1 end
        else c.filtered=c.filtered+1 end
    end
    local state=runtime.readiness66
    if state=="READY" then
        state=c.applicable==0 and "NO_APPLICABLE_PENANCES" or c.done==c.applicable and "ALL_APPLICABLE_COMPLETED"
            or c.unknown>0 and "NATIVE_DATA_UNAVAILABLE" or "READY_WITH_OPEN_PENANCES"
    end
    local stamp=table.concat({tostring(state),c.applicable,c.done,c.open,c.unknown,c.blocked,c.filtered},":")
    if mod._pa_filter_diagnostic66~=stamp then
        mod._pa_filter_diagnostic66=stamp
        if mod:get("enable_debug_mode") then mod:info("SMART POKUTY66 state=%s applicable=%d open=%d done=%d unknown=%d prerequisite_blocked=%d filtered=%d",tostring(state),c.applicable,c.open,c.done,c.unknown,c.blocked,c.filtered) end
    end

	table.sort(candidates, function (a, b)
		return (runtime.priority_score_by_id[a] or 0) > (runtime.priority_score_by_id[b] or 0)
	end)

	return candidates
end

mod.mission_board_panel.refresh = function (view)
	local penance_advisor = view._penance_advisor
	local runtime = penance_advisor and penance_advisor.runtime
	local mission_location_element = view:_element(MISSION_LOCATION_ELEMENT_NAME)
	local panel_widget = mission_location_element and mission_location_element._widgets_by_name.penance_advisor_recommendations

	if not runtime or not panel_widget then
		return
	end

	local candidates, _, group_by_id = mod.mission_overlay_panel.compute_candidates(view)

penance_advisor.match_count = #candidates

local has_selection = mod:get("mission_board_show_count_panel")

	mod.mission_count_widget.refresh_count_text(panel_widget, candidates, group_by_id, has_selection)

	mod.mission_overlay_panel.refresh_if_visible(view, runtime, candidates)

if mod:get("enable_debug_mode") then
		for i = 1, #candidates do
			local id = candidates[i]
			local definition = runtime.definitions[id]

			mod:info(
				"(mission_board_panel) candidate: id=%s category=%s stat_name=%s",
				tostring(id),
				tostring(definition.category),
				tostring(definition.stat_name)
			)
		end
	end
end

mod:hook_safe(CLASS.MissionBoardView, "init", function (self)
	self._penance_advisor = self._penance_advisor or {
		runtime = nil,
		mode = "mission_board",

hotkey_legend_id = nil,
		last_mission_id = nil,
		last_difficulty_name = nil,
		last_ignore_filter = nil,
		match_count = 0,
	}

mod.mission_overlay_panel.install(self)
end)

mod:hook_safe(CLASS.MissionBoardView, "on_enter", function (self)
	local penance_advisor = self._penance_advisor

	if not penance_advisor then
		return
	end

	penance_advisor.runtime = mod.cache_builder.rebuild(self:_player())
	penance_advisor.match_count = 0

penance_advisor.archetype_name = nil
	penance_advisor.equipped_weapon_patterns = nil
    penance_advisor.active_talents = nil

	mod.player_context.resolve(self, penance_advisor)

	mod.mission_overlay_panel.setup(self, "mission_board_panel_height_percent")

mod.mission_board_debrief_hotkey.apply()

penance_advisor.last_mission_id = nil
	penance_advisor.last_difficulty_name = nil
	penance_advisor.last_ignore_filter = nil
end)

mod:hook_safe(CLASS.MissionBoardView, "update", function (self)
	mod.mission_context.refresh(self)

	local penance_advisor = self._penance_advisor

	if not penance_advisor or not penance_advisor.runtime then
		return
	end

mod.mission_overlay_legend.sync_hotkey_input_action(self:_element("input_legend"), penance_advisor.hotkey_legend_id)

if self._mission_board_options ~= nil then
		mod.mission_overlay_panel.close(self)
	end

	local runtime_changed66=mod.cache_builder.refresh_state66(self:_player(),penance_advisor)
	local was_context_resolved = penance_advisor.archetype_name ~= nil and penance_advisor.equipped_weapon_patterns ~= nil

	mod.player_context.resolve(self, penance_advisor)

local context_just_resolved = not was_context_resolved and penance_advisor.archetype_name ~= nil and penance_advisor.equipped_weapon_patterns ~= nil

	local selection = mod.mission_context.get_selected()
	local selection_unchanged = selection.mission_id == penance_advisor.last_mission_id and selection.difficulty_name == penance_advisor.last_difficulty_name and selection.ignore_filter == penance_advisor.last_ignore_filter

	if selection_unchanged and not context_just_resolved and not runtime_changed66 then
		return
	end

	penance_advisor.last_mission_id = selection.mission_id
	penance_advisor.last_difficulty_name = selection.difficulty_name
	penance_advisor.last_ignore_filter = selection.ignore_filter

mod.mission_board_panel.refresh(self)
end)

mod:hook_safe(CLASS.MissionBoardView, "on_exit", function (self)
	mod.mission_context.clear()
	mod.mission_overlay_panel.teardown(self)

	self._penance_advisor = nil
end)
