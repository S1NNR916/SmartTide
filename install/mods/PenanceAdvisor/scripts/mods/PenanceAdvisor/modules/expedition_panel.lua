local mod = get_mod("PenanceAdvisor")

mod.expedition_panel = mod.expedition_panel or {}

mod:hook_safe(CLASS.ExpeditionView, "init", function (self)
	self._penance_advisor = self._penance_advisor or {
		runtime = nil,
		mode = "expedition",

hotkey_legend_id = nil,
		last_mission_id = nil,
		last_difficulty_name = nil,
		match_count = 0,
	}

mod.mission_overlay_panel.install(self)
end)

mod:hook_safe(CLASS.ExpeditionView, "on_enter", function (self)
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

	mod.mission_overlay_panel.setup(self, "expedition_panel_height_percent")

local visibility_function = function (parent, id)
		if mod.mission_overlay_panel.is_open(parent) then
			return true
		end

		local parent_penance_advisor = parent._penance_advisor

		return parent_penance_advisor ~= nil and (parent_penance_advisor.match_count or 0) > 0
	end
	local input_legend_element = self:_element("input_legend")

	if input_legend_element then
		penance_advisor.hotkey_legend_id = input_legend_element:add_entry("penance_advisor_mission_hotkey_label_show", mod.mission_overlay_legend.current_input_action(), visibility_function, callback(self, "_penance_advisor_toggle_overlay"), "right_alignment")
	else
		mod:error("(expedition_panel) input_legend element not found -- expedition penance hotkey hint disabled")
	end

penance_advisor.last_mission_id = nil
	penance_advisor.last_difficulty_name = nil
end)

mod:hook_safe(CLASS.ExpeditionView, "update", function (self)
	mod.mission_context.refresh_expedition(self)

	local penance_advisor = self._penance_advisor

	if not penance_advisor or not penance_advisor.runtime then
		return
	end

mod.mission_overlay_legend.sync_hotkey_input_action(self:_element("input_legend"), penance_advisor.hotkey_legend_id)

if self._block_input then
		mod.mission_overlay_panel.close(self)
	end

local runtime_changed66=mod.cache_builder.refresh_state66(self:_player(),penance_advisor)
	local was_context_resolved = penance_advisor.archetype_name ~= nil and penance_advisor.equipped_weapon_patterns ~= nil

	mod.player_context.resolve(self, penance_advisor)

local context_just_resolved = not was_context_resolved and penance_advisor.archetype_name ~= nil and penance_advisor.equipped_weapon_patterns ~= nil

	local selection = mod.mission_context.get_selected()
	local selection_unchanged = selection.mission_id == penance_advisor.last_mission_id and selection.difficulty_name == penance_advisor.last_difficulty_name

	if selection_unchanged and not context_just_resolved and not runtime_changed66 then
		return
	end

	penance_advisor.last_mission_id = selection.mission_id
	penance_advisor.last_difficulty_name = selection.difficulty_name

	local candidates, _, group_by_id = mod.mission_overlay_panel.compute_candidates(self)

	penance_advisor.match_count = #candidates

local mission_info_element = self:_element(mod.mission_count_widget.EXPEDITION_ELEMENT_NAME)
	local count_widget = mission_info_element and mission_info_element._widgets_by_name and mission_info_element._widgets_by_name[mod.mission_count_widget.EXPEDITION_WIDGET_NAME]

local has_selection = mod:get("expedition_show_count_panel")

	mod.mission_count_widget.refresh_count_text(count_widget, candidates, group_by_id, has_selection)

	mod.mission_overlay_panel.refresh_if_visible(self, penance_advisor.runtime, candidates)
end)

mod:hook_safe(CLASS.ExpeditionView, "on_exit", function (self)
	mod.mission_context.clear()
	mod.mission_overlay_panel.teardown(self)

	self._penance_advisor = nil
end)
