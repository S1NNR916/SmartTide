-- quickevent_data.lua
local mod = get_mod("quickevent")

return {
name = mod:localize("mod_name"),
description = mod:localize("mod_description"),
is_togglable = true,
options = {
widgets = {
{
setting_id = "instant_play",
type = "checkbox",
default_value = false,
tooltip = "instant_play_tooltip",
},
},
},
}
