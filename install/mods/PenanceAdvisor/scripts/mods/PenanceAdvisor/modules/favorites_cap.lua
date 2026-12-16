local mod = get_mod("PenanceAdvisor")
local UISettings = require("scripts/settings/ui/ui_settings")

local MIN_CAP, MAX_CAP, DEFAULT_CAP = 5, 20, 5

local function clamped_cap()
	local value = mod:get("max_favorite_achievements_cap") or DEFAULT_CAP

	return math.max(MIN_CAP, math.min(MAX_CAP, value))
end

mod.favorites_cap = {}

mod.favorites_cap.apply = function ()
	UISettings.max_favorite_achievements = clamped_cap()
end

mod:hook_require("scripts/settings/ui/ui_settings", mod.favorites_cap.apply)
