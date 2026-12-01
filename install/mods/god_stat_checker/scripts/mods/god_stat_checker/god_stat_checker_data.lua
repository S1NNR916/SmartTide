local mod = get_mod("god_stat_checker")

local data = {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "opt_display_enabled",
				type = "checkbox",
				default_value = true,
			},
			{
				setting_id = "opt_toggle_keybind",
				type = "keybind",
				-- Not G: that is the game's own compare key in the inventory.
				default_value = { "h", "left ctrl" },
				-- global so it still fires while the inventory has input focus
				keybind_global = true,
				keybind_trigger = "pressed",
				keybind_type = "function_call",
				function_name = "toggle_display",
			},
			{
				setting_id = "opt_community",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_share_votes",
						type = "checkbox",
						default_value = false,
					},
					{
						-- On by default: a vote that quietly goes nowhere is worse
						-- than one sentence explaining why. Off for anyone who has
						-- read it and meant to stay opted out.
						setting_id = "opt_notify_share_off",
						type = "checkbox",
						default_value = true,
					},
				},
			},
			{
				setting_id = "opt_grading",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_evaluate_mode",
						type = "dropdown",
						default_value = "potential",
						options = {
							{
								text = "opt_evaluate_mode_potential",
								value = "potential",
							},
							{
								text = "opt_evaluate_mode_current",
								value = "current",
							},
						},
					},
					{
						setting_id = "opt_threshold",
						type = "numeric",
						default_value = 80,
						range = { 50, 80 },
					},
					{
						-- OFF: build evidence keeps ordering the curated
						-- ladder, exactly as before this option existed.
						setting_id = "opt_guide_first",
						type = "checkbox",
						default_value = false,
					},
					{
						setting_id = "opt_mark_wrong_dump",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "opt_mark_black",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "opt_min_rarity",
						type = "numeric",
						default_value = 0,
						range = { 0, 5 },
					},
				},
			},
			{
				setting_id = "opt_display",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_show_detail_panel",
						type = "checkbox",
						default_value = true,
					},
					{
						-- Opt-in: fully finished items wear the sixth tier's
						-- word and color on the tier channel.
						setting_id = "opt_finished_sainted",
						type = "checkbox",
						default_value = false,
					},
					{
						setting_id = "opt_card_style",
						type = "dropdown",
						default_value = "verdict_bg_tier_text",
						options = {
							{
								text = "opt_card_style_verdict_bg_tier_text",
								value = "verdict_bg_tier_text",
							},
							{
								text = "opt_card_style_verdict_all",
								value = "verdict_all",
							},
							{
								text = "opt_card_style_verdict_text_only",
								value = "verdict_text_only",
							},
							{
								text = "opt_card_style_none",
								value = "none",
							},
						},
					},
				},
			},
			{
				setting_id = "opt_compat_bi",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_bi_tier_names_always",
						type = "checkbox",
						default_value = false,
					},
				},
			},
			{
				setting_id = "opt_test",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_test_maxout_scheme",
						type = "checkbox",
						default_value = false,
					},
					{
						setting_id = "opt_test_auto_god_sort",
						type = "checkbox",
						default_value = false,
					},
					{
						setting_id = "opt_test_sainted_sort_first",
						type = "checkbox",
						default_value = false,
					},
				},
			},
			{
				setting_id = "opt_tier_profane_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_tier_profane_red",
						type = "numeric",
						default_value = 168,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_profane_green",
						type = "numeric",
						default_value = 168,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_profane_blue",
						type = "numeric",
						default_value = 168,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_tier_redeemed_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_tier_redeemed_red",
						type = "numeric",
						default_value = 129,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_redeemed_green",
						type = "numeric",
						default_value = 174,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_redeemed_blue",
						type = "numeric",
						default_value = 84,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_tier_anointed_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_tier_anointed_red",
						type = "numeric",
						default_value = 84,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_anointed_green",
						type = "numeric",
						default_value = 148,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_anointed_blue",
						type = "numeric",
						default_value = 196,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_tier_exalted_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_tier_exalted_red",
						type = "numeric",
						default_value = 165,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_exalted_green",
						type = "numeric",
						default_value = 110,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_exalted_blue",
						type = "numeric",
						default_value = 220,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_tier_transcendent_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_tier_transcendent_red",
						type = "numeric",
						default_value = 226,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_transcendent_green",
						type = "numeric",
						default_value = 156,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_transcendent_blue",
						type = "numeric",
						default_value = 60,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_tier_sainted_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_tier_sainted_red",
						type = "numeric",
						default_value = 210,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_sainted_green",
						type = "numeric",
						default_value = 30,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_tier_sainted_blue",
						type = "numeric",
						default_value = 40,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_gold_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_gold_red",
						type = "numeric",
						default_value = 232,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_gold_green",
						type = "numeric",
						default_value = 180,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_gold_blue",
						type = "numeric",
						default_value = 52,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_silver_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_silver_red",
						type = "numeric",
						default_value = 198,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_silver_green",
						type = "numeric",
						default_value = 202,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_silver_blue",
						type = "numeric",
						default_value = 190,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_brown_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_brown_red",
						type = "numeric",
						default_value = 186,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_brown_green",
						type = "numeric",
						default_value = 124,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_brown_blue",
						type = "numeric",
						default_value = 72,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_curio_flat_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_curio_flat_red",
						type = "numeric",
						default_value = 246,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_curio_flat_green",
						type = "numeric",
						default_value = 228,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_curio_flat_blue",
						type = "numeric",
						default_value = 140,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_curio_nearmiss_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_curio_nearmiss_red",
						type = "numeric",
						default_value = 252,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_curio_nearmiss_green",
						type = "numeric",
						default_value = 248,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_curio_nearmiss_blue",
						type = "numeric",
						default_value = 214,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_pink_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_pink_red",
						type = "numeric",
						default_value = 255,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_pink_green",
						type = "numeric",
						default_value = 92,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_pink_blue",
						type = "numeric",
						default_value = 190,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_black_color",
				type = "group",
				sub_widgets = {
					{
						setting_id = "opt_black_red",
						type = "numeric",
						default_value = 20,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_black_green",
						type = "numeric",
						default_value = 20,
						range = { 0, 255 },
					},
					{
						setting_id = "opt_black_blue",
						type = "numeric",
						default_value = 20,
						range = { 0, 255 },
					},
				},
			},
			{
				setting_id = "opt_sources",
				type = "group",
				sub_widgets = {
					-- DMF gives mods no static text widget, so these are keybinds:
					-- the row names the source, the description carries the URL, and
					-- binding a key opens it. Unbound by default -- the point is that
					-- the attribution is visible, not that anyone needs a shortcut.
					{
						setting_id = "opt_link_guide",
						type = "keybind",
						default_value = {},
						keybind_global = true,
						keybind_trigger = "pressed",
						keybind_type = "function_call",
						function_name = "open_dump_stat_guide",
					},
					{
						setting_id = "opt_link_builds",
						type = "keybind",
						default_value = {},
						keybind_global = true,
						keybind_trigger = "pressed",
						keybind_type = "function_call",
						function_name = "open_published_builds",
					},
				},
			},
		},
	},
}

-- Personal overrides, picked instead of typed. The same rules /gsc_override
-- sets, for players who would rather not use a chat command -- the rows below
-- call straight into the overrides module, so there is one set of semantics.
--
-- DMF loads this file BEFORE the mod script, and io_dofile has no cache, so
-- this is what first executes the overrides module; it hands back the same
-- instance the main script gets.
local function build_override_group()
	local Overrides = mod:io_dofile(
		"god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_overrides")
	local weapons = Overrides.weapon_options()
	local stats = Overrides.stat_options(false)
	local seconds = Overrides.stat_options(true)

	-- DMF refuses a dropdown holding fewer than two rows, and a weapon list
	-- that is only its sentinel offers nothing to choose anyway. Degrade to no
	-- group rather than to a page that throws.
	if #weapons < 2 or #stats < 2 or #seconds < 2 then
		return nil
	end

	return {
		setting_id = "opt_overrides",
		type = "group",
		sub_widgets = {
			{
				setting_id = "opt_override_weapon",
				type = "dropdown",
				default_value = Overrides.MENU_NONE,
				options = weapons,
			},
			{
				-- No sentinel: the list is the stat vocabulary, and the first
				-- row is a real stat. Choosing one that the chosen weapon does
				-- not have is what Apply refuses, by name.
				setting_id = "opt_override_stat",
				type = "dropdown",
				default_value = stats[1].value,
				options = stats,
			},
			{
				setting_id = "opt_override_stat_two",
				type = "dropdown",
				default_value = Overrides.MENU_NONE,
				options = seconds,
			},
			{
				-- DMF has no button widget, so an action row is a keybind with
				-- nothing bound: the row itself is the affordance and the key
				-- is optional. Same shape as the source links below.
				setting_id = "opt_override_apply",
				type = "keybind",
				default_value = {},
				keybind_global = true,
				keybind_trigger = "pressed",
				keybind_type = "function_call",
				function_name = "apply_personal_override",
			},
			{
				setting_id = "opt_override_clear",
				type = "keybind",
				default_value = {},
				keybind_global = true,
				keybind_trigger = "pressed",
				keybind_type = "function_call",
				function_name = "clear_personal_override",
			},
		},
	}
end

-- Straight after Grading, because an override IS a grading rule. Found by name
-- rather than by index so that adding a group above it cannot silently move it.
local function insert_after(widgets, setting_id, group)
	for i = 1, #widgets do
		if widgets[i].setting_id == setting_id then
			table.insert(widgets, i + 1, group)

			return
		end
	end

	widgets[#widgets + 1] = group
end

-- Guarded whole: this group is the only part of the page built out of live game
-- data, and a weapon table the game renamed must cost this one group rather
-- than every setting the mod has.
local built, built_group = pcall(build_override_group)

if not built then
	mod:error("the personal overrides options could not be built, so that "
		.. "group is absent this session: %s", tostring(built_group))
elseif built_group then
	insert_after(data.options.widgets, "opt_grading", built_group)
end

return data
