local mod = get_mod("PenanceAdvisor")

mod.player_context = mod.player_context or {}

local function weapon_pattern_from_item(item)
	local weapon_template = item and item.weapon_template

	if not weapon_template then
		return nil
	end

	local pattern = weapon_template:gsub("_m%d+$", "")

	return pattern
end

mod.player_context.resolve_player = function (player, penance_advisor)
	if penance_advisor.archetype_name and penance_advisor.equipped_weapon_patterns and penance_advisor.active_talents then
		return
	end

	if not player then
		return
	end

	if not penance_advisor.archetype_name then
		local ok, archetype_name = pcall(player.archetype_name, player)

		if ok and archetype_name then
			penance_advisor.archetype_name = archetype_name
		end
	end

	local core = get_mod("SmartCombatCore")
	local api = core and (not core.is_enabled or core:is_enabled()) and core.smart_api
	local build, profile
	if api and api.forecast_player_build then
		build = api:forecast_player_build(player, not penance_advisor.active_talents)
	end
	local ok, value = pcall(player.profile, player)
	profile = ok and value or nil
	if not penance_advisor.archetype_name and profile and profile.archetype then
		penance_advisor.archetype_name = profile.archetype.name
	end

	local loadout = profile and profile.loadout
	if not penance_advisor.equipped_weapon_patterns and ((build and build.has_loadout) or loadout) then
		local patterns = {}
		local primary = build and build.primary_family or loadout and weapon_pattern_from_item(loadout.slot_primary)
		local secondary = build and build.secondary_family or loadout and weapon_pattern_from_item(loadout.slot_secondary)
		if primary then patterns[primary] = true end
		if secondary then patterns[secondary] = true end
		penance_advisor.equipped_weapon_patterns = patterns
	end
	if not penance_advisor.active_talents then
		penance_advisor.active_talents = build and build.talents or profile and profile.talents
	end
end

mod.player_context.resolve = function (view, penance_advisor)
	if penance_advisor.archetype_name and penance_advisor.equipped_weapon_patterns and penance_advisor.active_talents then
		return
	end
	mod.player_context.resolve_player(view:_player(), penance_advisor)
end
