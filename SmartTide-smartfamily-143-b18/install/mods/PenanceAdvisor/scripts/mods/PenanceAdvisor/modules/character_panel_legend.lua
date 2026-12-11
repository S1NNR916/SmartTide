local mod = get_mod("PenanceAdvisor")

mod.character_panel_legend = mod.character_panel_legend or {}

mod:hook_require("scripts/ui/views/inventory_background_view/inventory_background_view_definitions", function (view_defs)
	local scenegraph = view_defs.scenegraph_definition

if scenegraph and not scenegraph[mod.mission_overlay_blueprint.SCENEGRAPH_ID] and scenegraph.screen then

scenegraph[mod.mission_overlay_blueprint.SCENEGRAPH_ID] = mod.mission_overlay_blueprint.build_overlay_node("screen", "right", "center", {
			-300,
			0,
			200,
		}, mod.mission_overlay_blueprint.resolve_height_px("character_panel_height_percent"))
	elseif not (scenegraph and scenegraph.screen) then
		mod:error("(character_panel_legend) screen scenegraph node not found -- character screen penance overlay disabled")
	end

	if scenegraph and scenegraph[mod.mission_overlay_blueprint.SCENEGRAPH_ID] then
		mod.mission_overlay_blueprint.register_height_node("character_panel_height_percent", scenegraph[mod.mission_overlay_blueprint.SCENEGRAPH_ID])
	end

end)
