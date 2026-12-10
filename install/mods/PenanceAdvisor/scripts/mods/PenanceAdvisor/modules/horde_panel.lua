local mod = get_mod("PenanceAdvisor")

mod.horde_panel = mod.horde_panel or {}

mod:hook_safe(CLASS.HordePlayView, "init", function (self)
	self._penance_advisor = self._penance_advisor or {
		runtime = nil,
		mode = "horde",
		last_mission_id = nil,
		last_difficulty_name = nil,
		match_count = 0,
	}

mod.mission_overlay_panel.install(self)
end)

mod:hook_safe(CLASS.HordePlayView, "on_enter", function (self)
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

	mod.mission_overlay_panel.setup(self, "horde_panel_height_percent")

penance_advisor.last_mission_id = nil
	penance_advisor.last_difficulty_name = nil
end)

mod:hook_safe(CLASS.HordePlayView, "update", function (self)
	mod.mission_context.refresh_horde(self)

	local penance_advisor = self._penance_advisor

	if not penance_advisor or not penance_advisor.runtime then
		return
	end

if self._mission_board_options ~= nil then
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

mod.mission_count_widget.refresh_count_text(self._widgets_by_name and self._widgets_by_name[mod.mission_count_widget.HORDE_WIDGET_NAME], candidates, group_by_id, mod:get("horde_show_count_panel"))

	mod.mission_overlay_panel.refresh_if_visible(self, penance_advisor.runtime, candidates)
end)

mod:hook_safe(CLASS.HordePlayView, "on_exit", function (self)
	mod.mission_context.clear()
	mod.mission_overlay_panel.teardown(self)

	self._penance_advisor = nil
end)

mod.horde_panel.set_hotkey_label = function (is_open)
	local training_grounds_view = Managers.ui:view_instance("training_grounds_view")
	local legend_entry_id = training_grounds_view and training_grounds_view._penance_advisor_horde_legend_id

	if not training_grounds_view or not legend_entry_id then
		return
	end

	local input_legend_element = training_grounds_view:_element("input_legend")

	if not input_legend_element then
		return
	end

	local display_name = is_open and "penance_advisor_mission_hotkey_label_hide" or "penance_advisor_mission_hotkey_label_show"

	input_legend_element:set_display_name(legend_entry_id, display_name)
end

mod:hook_safe(CLASS.TrainingGroundsView, "_switch_tab", function (self, index)
	local existing_id = self._penance_advisor_horde_legend_id

	if existing_id then
		self:remove_input_legend_entry(existing_id)

		self._penance_advisor_horde_legend_id = nil
	end

	if self._active_view ~= "horde_play_view" then
		return
	end

	local input_legend_element = self:_element("input_legend")

	if not input_legend_element then
		return
	end

local on_pressed_callback = "_penance_advisor_toggle_overlay"
	local callback_parent = self[on_pressed_callback] and self or nil

	if not callback_parent and self._active_view then
		callback_parent = Managers.ui:view_instance(self._active_view)
	end

	if not callback_parent then
		return
	end

	local visibility_function = function (parent, id)
		local horde_view = Managers.ui:view_instance("horde_play_view")
		local penance_advisor = horde_view and horde_view._penance_advisor
		local has_matches = penance_advisor ~= nil and (penance_advisor.match_count or 0) > 0

		return has_matches or (horde_view ~= nil and mod.mission_overlay_panel.is_open(horde_view))
	end

	self._penance_advisor_horde_legend_id = input_legend_element:add_entry("penance_advisor_mission_hotkey_label_show", mod.mission_overlay_legend.current_input_action(), visibility_function, callback(callback_parent, on_pressed_callback), "right_alignment")
end)

mod:hook_safe(CLASS.TrainingGroundsView, "update", function (self)
	local legend_id = self._penance_advisor_horde_legend_id

	if legend_id then
		mod.mission_overlay_legend.sync_hotkey_input_action(self:_element("input_legend"), legend_id)
	end
end)

mod:hook_safe(CLASS.TrainingGroundsView, "on_exit", function (self)

self._penance_advisor_horde_legend_id = nil
end)
