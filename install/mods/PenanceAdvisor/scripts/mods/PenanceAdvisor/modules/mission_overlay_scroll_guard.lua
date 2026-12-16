local mod = get_mod("PenanceAdvisor")

mod:hook(CLASS.ViewElementCampaignMissionList, "draw", function (func, self, dt, t, ui_renderer, render_settings, input_service)
	local view = self:parent()

	if view and mod.mission_overlay_panel.is_hovered(view) then
		input_service = input_service:null_service()
	end

	return func(self, dt, t, ui_renderer, render_settings, input_service)
end)

mod:hook(CLASS.ViewElementCampaignMissionList, "update", function (func, self, dt, t, input_service)
	local view = self:parent()

	if view and mod.mission_overlay_panel.is_hovered(view) then
		input_service = input_service:null_service()
	end

	return func(self, dt, t, input_service)
end)
