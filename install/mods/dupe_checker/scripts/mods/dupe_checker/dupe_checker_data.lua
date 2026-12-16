local mod = get_mod("dupe_checker")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				-- ON by default: a badge on every card answers the question
				-- without the player having to know that a blank corner means
				-- anything. Off narrows it back to "you have seen this before".
				setting_id = "show_singles",
				type = "checkbox",
				default_value = true,
			},
			{
				-- OFF by default: the question at a vendor is "same stat line"
				-- for a weapon and "same blessing" for a curio, both ignoring
				-- what can be changed later. On narrows it to "the same item".
				setting_id = "strict_match",
				type = "checkbox",
				default_value = false,
			},
			{
				setting_id = "badge_color",
				type = "group",
				sub_widgets = {
					{
						-- OFF by default so the chosen colour is drawn exactly
						-- as chosen unless the ramp is asked for.
						setting_id = "scale_color",
						type = "checkbox",
						default_value = false,
					},
					{
						setting_id = "color_r",
						type = "numeric",
						default_value = 250,
						range = { 0, 255 },
					},
					{
						setting_id = "color_g",
						type = "numeric",
						default_value = 189,
						range = { 0, 255 },
					},
					{
						setting_id = "color_b",
						type = "numeric",
						default_value = 73,
						range = { 0, 255 },
					},
					{
						setting_id = "color_a",
						type = "numeric",
						default_value = 255,
						range = { 0, 255 },
					},
				},
			},
		},
	},
}
