local mod = get_mod("loadout_vault")

-- Kept in its own file because the offline harness reads the defaults back out of it: a renamed setting
-- then fails the test instead of quietly losing its saved value on a live profile.
return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			{
				setting_id = "backups",
				type = "group",
				sub_widgets = {
					{
						setting_id = "open_vault",
						-- Declared so the key can be rebound, and polled by the mod itself, because a keybind the framework
						-- drops is a dead end. It sits in this group so the menu shows it under Backups.
						type = "keybind",
						keybind_trigger = "pressed",
						keybind_type = "function_call",
						default_value = { "f7" },
						function_name = "open_vault",
					},
					{
						setting_id = "hotkey_backup",
						-- Declared and polled the same way as the key that opens the window.
						type = "keybind",
						keybind_trigger = "pressed",
						keybind_type = "function_call",
						default_value = { "f8" },
						function_name = "create_backup",
					},
					{
						setting_id = "hotkey_restore",
						-- The reapply key, declared and polled the same way as the back-up one.
						type = "keybind",
						keybind_trigger = "pressed",
						keybind_type = "function_call",
						default_value = { "f9" },
						function_name = "restore_newest",
					},
					{
						setting_id = "hotkey_delete_all",
						-- The key that empties the vault, declared and polled the same way as the others. It asks
						-- for a confirmation before anything is removed.
						type = "keybind",
						keybind_trigger = "pressed",
						keybind_type = "function_call",
						default_value = { "f10" },
						function_name = "delete_all_flow",
					},
					{
						setting_id = "max_backups",
						type = "numeric",
						default_value = 50,
						range = { 1, 200 },
						decimals_number = 0,
					},
				},
			},
			{
				setting_id = "behaviour",
				type = "group",
				sub_widgets = {
					{ setting_id = "include_talents", type = "checkbox", default_value = true },
					{ setting_id = "include_cosmetics", type = "checkbox", default_value = true },
					{ setting_id = "restore_talents", type = "checkbox", default_value = true },
					{ setting_id = "confirm_apply", type = "checkbox", default_value = true },
					{ setting_id = "show_notifications", type = "checkbox", default_value = true },
					{ setting_id = "debug_logging", type = "checkbox", default_value = false },
				},
			},
		},
	},
}
