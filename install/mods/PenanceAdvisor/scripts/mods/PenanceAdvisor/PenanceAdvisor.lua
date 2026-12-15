local mod = get_mod("PenanceAdvisor")

mod:add_global_localize_strings({
	penance_advisor_mission_hotkey_label_show = {
		en = "Show Penances",
	},
	penance_advisor_mission_hotkey_label_hide = {
		en = "Hide Penances",
	},
	penance_advisor_overlay_title = {
		en = "Penance Advisor",
		pl = "Pokuty",
	},
})

mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/favorites_cap")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/ranking")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/cache_builder")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/dependency_graph")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/navigation")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/tooltip_blueprint")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/tooltip_rows")

mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_context")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/applicability")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/player_context")
-- Read-only combat opportunities always use CURRENT equipped loadout.
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_auto_penance")
-- Existing planner plus explicit opt-in native managed-build transactions.
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/penance_equipment_rules60")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/penance_curio_policy")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/penance_weapon_meta")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_build_optimizer")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_penance_dynamic_build28")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/smart_penance_preset_builder")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/penance_loadout_guard75")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/veteran_accuracy_finish")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/penance_audit")

mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/data/penance_hints")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/hints")

mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_count_widget")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_board_blueprint")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_overlay_blueprint")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_overlay_panel")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_overlay_scroll_guard")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_overlay_legend")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_board_debrief_hotkey")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/character_panel_legend")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_intro_blueprint")

mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_board_panel")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/expedition_panel")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/horde_panel")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/havoc_panel")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/character_panel")
mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/mission_intro_panel")

mod:io_dofile("PenanceAdvisor/scripts/mods/PenanceAdvisor/modules/hud_tactical_overlay_panel")

mod.favorites_cap.apply()

local Achievements66=require("scripts/managers/achievements/achievements_manager")
mod:hook_safe(Achievements66,"_unlock_achievement",function(manager,player_id)
    if Managers and manager==Managers.achievements and player_id==1 then mod.cache_builder.note_change66() end
end)
mod:hook_safe(Achievements66,"_backend_achievement_progress",function(manager,stat_name,value)
    if Managers and manager==Managers.achievements then mod.cache_builder.note_stat74(stat_name,value) end
end)

local HumanPlayer73=require("scripts/managers/player/human_player")
mod:hook_safe(HumanPlayer73,"set_profile",function(player)
    local pm=Managers and Managers.player
    if pm and mod.cache_builder.local_player85(pm)==player then mod.cache_builder.note_profile74(player) end
end)

function mod.on_all_mods_loaded()
    -- OFFLINE67 explicitly supersedes the inherited prepare-only/weapon-freeze
    -- defaults. Run once; later user opt-outs remain authoritative.
    if mod:get("_penance_maintenance_policy67")~=1 then
        local mode=mod:get("penance_build_mode")
        if mode==nil or mode=="AUTO_PREPARE" then
            mode="AUTO_MAINTAIN"
            mod:set("penance_build_mode",mode)
        end
        if mode=="AUTO_MAINTAIN" or mode=="AUTO_SWITCH_MANAGED" or mode=="AUTO_ADAPT_ACTIVE" then
            mod:set("penance_allow_weapon_changes",true)
        end
        mod:set("_penance_maintenance_policy67",1)
    end
	mod:info(
		"Loaded v%s",
		mod.version
	)
end

function mod.update(dt)
    mod.performance73.begin_update()
	if mod.penance_audit and mod.penance_audit.update then
		mod.penance_audit.update()
	end
	if mod.smart_auto_penance and mod.smart_auto_penance.update then
		mod.smart_auto_penance.update(dt)
	end
    mod.cache_builder.pump73()
    if mod.smart_penance_preset_builder and mod.smart_penance_preset_builder.update then
        mod.smart_penance_preset_builder.update(dt)
    end
	if mod.veteran_accuracy_finish and mod.veteran_accuracy_finish.update then
		mod.veteran_accuracy_finish.update(dt)
	end
    mod.performance73.report()
end

function mod.on_setting_changed(setting_id)
    if setting_id:find("^near_complete_") then
        mod.cache_builder.note_change66("settings")
    end
	if setting_id == "smart_auto_penance_mode" or setting_id == "penance_build_mode"
        or setting_id == "penance_allow_weapon_changes" then
		if mod.smart_auto_penance and mod.smart_auto_penance.on_option_changed then
            mod.smart_auto_penance.on_option_changed()
        end
        if mod.smart_penance_preset_builder and mod.smart_penance_preset_builder.on_option_changed then
            mod.smart_penance_preset_builder.on_option_changed()
        end
	elseif setting_id == "max_favorite_achievements_cap" then
		mod.favorites_cap.apply()
	elseif setting_id == "mission_board_overlay_position" or setting_id == "expedition_overlay_position" or setting_id == "havoc_overlay_position" then

mod.mission_overlay_blueprint.apply_position(setting_id)
	elseif setting_id == "mission_board_panel_height_percent" or setting_id == "expedition_panel_height_percent" or setting_id == "havoc_panel_height_percent" or setting_id == "horde_panel_height_percent" or setting_id == "character_panel_height_percent" then

mod.mission_overlay_blueprint.apply_height(setting_id)
	elseif setting_id:find("^reward_weight_") then

mod.cache_builder.invalidate_reward_profiles()
	end
end

mod:hook_safe(CLASS.PenanceOverviewView, "init", function (self)
	self._penance_advisor = self._penance_advisor or {
		runtime = nil,
	}
end)

mod:hook_safe(CLASS.PenanceOverviewView, "_build_achievements_cache", function (self)
	local penance_advisor = self._penance_advisor

	if not penance_advisor then
		return
	end

	local player = self:_player()
	local runtime = mod.cache_builder.rebuild(player)

	penance_advisor.runtime = runtime
end)

mod:hook(CLASS.PenanceOverviewView, "_get_tooltip_layout", function (func, self, achievement_id)
	local layout = func(self, achievement_id)

	if mod:get("enable_penance_overview_tooltip") then
        if self._penance_advisor then self._penance_advisor.runtime=mod.cache_builder.rebuild(self:_player()) end
		mod:pcall(mod.tooltip_rows.append_rows, self, achievement_id, layout)
	end

	return layout
end)

mod:hook_safe(CLASS.PenanceOverviewView, "destroy", function (self)
	self._penance_advisor = nil
end)

-- Veteran accuracy guidance is advisory unless active assistance is enabled.
-- SmartAiming owns any optional native single-shot input.

-- Compatibility only for a legacy persisted binding; no arming state or action.
function mod.veteran_accuracy_arm_finale() return end

function mod.penance_apply_prepared()
    if mod.smart_penance_preset_builder then
        mod.smart_penance_preset_builder.apply_prepared()
    end
end
