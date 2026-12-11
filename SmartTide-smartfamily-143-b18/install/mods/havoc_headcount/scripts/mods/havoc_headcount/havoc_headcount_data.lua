local mod = get_mod("havoc_headcount")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "min_players",
				type = "numeric",
				default_value = 4,
				range = { 2, 4 },
			},
			{
				setting_id = "host_guard",
				type = "checkbox",
				default_value = true,
			},
			{
				setting_id = "member_auto_decline",
				type = "checkbox",
				default_value = false,
			},
		},
	},
}
