local mod = get_mod("PenanceAdvisor")

mod.version = "1.3.4-jpl-4.7.30.17"

return {
	name = mod:localize("mod_name"),
	description = string.format("%s (v%s)", mod:localize("mod_description"), mod.version),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "smart_auto_penance_mode",
				type = "checkbox",
				default_value = true,
				tooltip = "smart_auto_penance_mode_description",
			},
            {
                setting_id = "penance_build_mode",
                type = "dropdown",
                default_value = "AUTO_MAINTAIN",
                tooltip = "penance_build_mode_description",
                options = {
                    {text = "penance_mode_manual", value = "MANUAL"},
                    {text = "penance_mode_maintain", value = "AUTO_MAINTAIN"},
                    {text = "penance_mode_switch", value = "AUTO_SWITCH_MANAGED"},
                    {text = "penance_mode_adapt", value = "AUTO_ADAPT_ACTIVE"},
                },
            },
            {
                setting_id = "penance_apply_prepared",
                type = "keybind", default_value = {}, keybind_trigger = "pressed",
                keybind_type = "function_call", function_name = "penance_apply_prepared",
                tooltip = "penance_apply_prepared_description",
            },
            {
                setting_id = "penance_allow_weapon_changes",
                type = "checkbox",
                default_value = true,
                tooltip = "penance_allow_weapon_changes_description",
            },
            {
                setting_id = "veteran_accuracy_finish_enabled",
                type = "checkbox",
                default_value = true,
                tooltip = "veteran_accuracy_finish_enabled_description",
                sub_widgets = {
                    {
                        setting_id = "veteran_accuracy_active_assist",
                        type = "checkbox",
                        default_value = false,
                        tooltip = "veteran_accuracy_active_assist_description",
                    },
                    {
                        setting_id = "veteran_accuracy_arm_finale",
                        type = "keybind",
                        default_value = {},
                        keybind_trigger = "pressed",
                        keybind_type = "function_call",
                        function_name = "veteran_accuracy_arm_finale",
                        tooltip = "veteran_accuracy_arm_finale_description",
                    },
                },
            },
			{
				setting_id = "enable_debug_mode",
				type = "checkbox",
				default_value = false,
			},
			{
				setting_id = "max_favorite_achievements_cap",
				type = "numeric",
				default_value = 5,
				range = {
					5,
					20,
				},
				decimals_number = 0,
			},
			{
				setting_id = "penance_overview_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "enable_penance_overview_tooltip",
						type = "checkbox",
						default_value = true,
						sub_widgets = {
							{
								setting_id = "show_tooltip_also_requires",
								type = "checkbox",
								default_value = true,
							},
							{
								setting_id = "show_tooltip_leads_to",
								type = "checkbox",
								default_value = true,
							},
						},
					},
				},
			},
			{
				setting_id = "character_loadout_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "character_show_completed_matching_penances",
						type = "checkbox",
						default_value = false,
					},
					{
						setting_id = "character_show_group_weapons",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "character_show_group_other",
						type = "checkbox",
						default_value = false,
					},
					{
						setting_id = "character_panel_height_percent",
						type = "numeric",
						default_value = 45.0,
						range = {
							40.0,
							90.0,
						},
						decimals_number = 1,
						step_size_value = 1,
						unit_text = "unit_percent",
					},
				},
			},
			{
				setting_id = "mission_board_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "show_completed_matching_penances",
						type = "checkbox",
						default_value = false,
					},
					{
						setting_id = "mission_board_show_group_class",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "mission_board_show_group_weapons",
						type = "checkbox",
						default_value = false,
					},
					{
						setting_id = "mission_board_show_group_other",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "mission_board_overlay_position",
						type = "dropdown",
						default_value = "top_center",
						options = {
							{
								text = "penance_advisor_panel_position_center",
								value = "center",
							},
							{
								text = "penance_advisor_panel_position_top_center",
								value = "top_center",
							},
							{
								text = "penance_advisor_panel_position_top_left",
								value = "top_left",
							},
							{
								text = "penance_advisor_panel_position_left_center",
								value = "left_center",
							},
						},
					},
					{
						setting_id = "mission_board_panel_height_percent",
						type = "numeric",
						default_value = 45.0,
						range = {
							40.0,
							90.0,
						},
						decimals_number = 1,
						step_size_value = 1,
						unit_text = "unit_percent",
					},
					{
						setting_id = "mission_board_show_count_panel",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "expedition_overlay_position",
						type = "dropdown",
						default_value = "top_center",
						options = {
							{
								text = "penance_advisor_panel_position_center",
								value = "center",
							},
							{
								text = "penance_advisor_panel_position_top_center",
								value = "top_center",
							},
							{
								text = "penance_advisor_panel_position_top_left",
								value = "top_left",
							},
							{
								text = "penance_advisor_panel_position_left_center",
								value = "left_center",
							},
						},
					},
					{
						setting_id = "expedition_panel_height_percent",
						type = "numeric",
						default_value = 45.0,
						range = {
							40.0,
							90.0,
						},
						decimals_number = 1,
						step_size_value = 1,
						unit_text = "unit_percent",
					},
					{
						setting_id = "expedition_show_count_panel",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "havoc_overlay_position",
						type = "dropdown",
						default_value = "top_center",
						options = {
							{
								text = "penance_advisor_panel_position_center",
								value = "center",
							},
							{
								text = "penance_advisor_panel_position_top_center",
								value = "top_center",
							},
							{
								text = "penance_advisor_panel_position_top_left",
								value = "top_left",
							},
							{
								text = "penance_advisor_panel_position_left_center",
								value = "left_center",
							},
						},
					},
					{
						setting_id = "havoc_panel_height_percent",
						type = "numeric",
						default_value = 45.0,
						range = {
							40.0,
							90.0,
						},
						decimals_number = 1,
						step_size_value = 1,
						unit_text = "unit_percent",
					},
					{
						setting_id = "havoc_show_count_panel",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "horde_show_count_panel",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "horde_panel_height_percent",
						type = "numeric",
						default_value = 45.0,
						range = {
							40.0,
							90.0,
						},
						decimals_number = 1,
						step_size_value = 1,
						unit_text = "unit_percent",
					},
				},
			},
			{
				setting_id = "mission_intro_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "enable_mission_intro_overlay",
						type = "checkbox",
						default_value = true,
						sub_widgets = {
							{
								setting_id = "mission_intro_overlay_position",
								type = "dropdown",
								default_value = "top_center",
								options = {
									{
										text = "penance_advisor_panel_position_top_left",
										value = "top_left",
									},
									{
										text = "penance_advisor_panel_position_top_center",
										value = "top_center",
									},
									{
										text = "penance_advisor_panel_position_top_right",
										value = "top_right",
									},
									{
										text = "penance_advisor_panel_position_left_center",
										value = "left_center",
									},
									{
										text = "penance_advisor_panel_position_center",
										value = "center",
									},
									{
										text = "penance_advisor_panel_position_right_center",
										value = "right_center",
									},
								},
							},
							{
								setting_id = "mission_intro_panel_height_percent",
								type = "numeric",
								default_value = 40.0,
								range = {
									40.0,
									95.0,
								},
								decimals_number = 1,
								step_size_value = 1,
								unit_text = "unit_percent",
							},
						},
					},
					{
						setting_id = "enable_tactical_overlay_condensed_list",
						type = "checkbox",
						default_value = true,
						sub_widgets = {
							{
								setting_id = "tactical_overlay_condensed_list_size",
								type = "numeric",
								default_value = 6,
								range = {
									3,
									9,
								},
								decimals_number = 0,
							},
						},
					},
					{
						setting_id = "mission_intro_max_penances_per_group",
						type = "numeric",
						default_value = 2,
						range = {
							0,
							10,
						},
						decimals_number = 0,
					},
					{
						setting_id = "show_group_mission",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "show_group_class",
						type = "checkbox",
						default_value = true,
					},
					{
						setting_id = "show_group_weapons",
						type = "checkbox",
						default_value = false,
					},
					{
						setting_id = "show_group_other",
						type = "checkbox",
						default_value = true,
					},
				},
			},
			{
				setting_id = "reward_weight_group",
				type = "group",
				sub_widgets = {
					{
						setting_id = "reward_weight_titles",
						type = "numeric",
						default_value = 100,
						range = {
							0,
							100,
						},
						decimals_number = 0,
					},
					{
						setting_id = "reward_weight_outfits",
						type = "numeric",
						default_value = 90,
						range = {
							0,
							100,
						},
						decimals_number = 0,
					},
					{
						setting_id = "reward_weight_frames",
						type = "numeric",
						default_value = 70,
						range = {
							0,
							100,
						},
						decimals_number = 0,
					},
					{
						setting_id = "reward_weight_insignias",
						type = "numeric",
						default_value = 65,
						range = {
							0,
							100,
						},
						decimals_number = 0,
					},
					{
						setting_id = "reward_weight_weapon_cosmetics",
						type = "numeric",
						default_value = 60,
						range = {
							0,
							100,
						},
						decimals_number = 0,
					},
					{
						setting_id = "reward_weight_emotes",
						type = "numeric",
						default_value = 50,
						range = {
							0,
							100,
						},
						decimals_number = 0,
					},
					{
						setting_id = "reward_weight_stances",
						type = "numeric",
						default_value = 50,
						range = {
							0,
							100,
						},
						decimals_number = 0,
					},
					{
						setting_id = "reward_weight_other",
						type = "numeric",
						default_value = 45,
						range = {
							0,
							100,
						},
						decimals_number = 0,
					},
					{
						setting_id = "near_complete_threshold_percent",
						type = "numeric",
						default_value = 85,
						range = {
							0,
							100,
						},
						decimals_number = 0,
						unit_text = "unit_percent",
					},
					{
						setting_id = "near_complete_bonus_weight",
						type = "numeric",
						default_value = 50,
						range = {
							0,
							100,
						},
						decimals_number = 0,
					},
				},
			},
		},
	},
}
