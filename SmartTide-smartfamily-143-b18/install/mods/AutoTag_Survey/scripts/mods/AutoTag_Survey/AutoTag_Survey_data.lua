local mod = get_mod("AutoTag_Survey")

-- The breed manifest is defined in AutoTag_Survey_localization.lua, which DMF always
-- loads before this file (dmf_mod_manager.lua:119-123). The per-breed widgets
-- below are generated from it so the breed list exists in exactly one place.
local BREEDS = mod.BREEDS
local TAG_ORDER = mod.TAG_ORDER

if type(BREEDS) ~= "table" or BREEDS[1] == nil then
	error("AutoTag_Survey: mod.BREEDS missing - AutoTag_Survey_localization.lua must load first")
end

-- One FRESH options table per dropdown. Sharing a single instance across all of
-- them looks harmless and is not: DMF localizes option text in place -
--
--   core/options.lua:254   option.text = mod:localize(option.text)
--
-- so a shared table gets localized once per widget. The first pass turns
-- "priority_high" into "High"; the second asks for the translation of "High",
-- which is not a key, and DMF answers a missing key with the key in angle
-- brackets (core/localization.lua:79). Thirty-nine widgets later the menu reads
-- <<<<<<<High>>>>>>>, with one more layer per dropdown down the list.
--
-- DMF also writes option.show_widgets in place (core/options.lua:284), so this
-- is not the only field at risk.
local TIER_VALUES = {"high", "medium", "low", "disabled"}

local function tier_options()
	local options = {}

	for i, value in ipairs(TIER_VALUES) do
		options[i] = {text = "priority_" .. value, value = value}
	end

	return options
end

local function custom_mode()
	return mod:get("filter_mode") == "custom"
end

local priority_widgets = {}
local row_by_breed = {}

for _, row in ipairs(BREEDS) do
	row_by_breed[row.breed] = row
	priority_widgets[#priority_widgets + 1] = {
		setting_id = "priority_" .. row.breed,
		type = "dropdown",
		default_value = row.tier,
		options = tier_options()
	}
end

-- Emitted in TAG_ORDER rather than manifest order: the hand-written list used a
-- different sequence and reordering it would reshuffle the menu for existing
-- users. `tag = false` is a real default, so the test is against nil.
local tag_widgets = {}

for _, breed in ipairs(TAG_ORDER) do
	local row = row_by_breed[breed]

	if row and row.tag ~= nil then
		tag_widgets[#tag_widgets + 1] = {
			setting_id = "tag_" .. breed,
			type = "checkbox",
			default_value = row.tag,
			show_widget = custom_mode
		}
	end
end

local widgets = {
	{
		setting_id = "tag_mode",
		type = "dropdown",
		default_value = "classic",
		options = {
			{text = "tag_mode_classic", value = "classic"},
			{text = "tag_mode_hound", value = "hound"},
			{text = "tag_mode_noospheric", value = "noospheric"}
		}
	},
	-- Where the target comes from, which is orthogonal to the cadence above:
	-- the sweep used to be a fourth "mode", which meant choosing it gave up
	-- Hound's lock and Noospheric's buff pacing. Now any mode can use it.
	{
		setting_id = "targeting",
		type = "dropdown",
		default_value = "survey",
		options = {
			{text = "targeting_crosshair", value = "crosshair"},
			{text = "targeting_survey", value = "survey"}
		}
	},
	-- Snipers open fire from well beyond 35m, so a short survey radius left the
	-- single most worth-tagging special out of the broadphase result entirely.
	{
		setting_id = "survey_radius",
		type = "numeric",
		default_value = 120,
		range = {5, 120},
		decimals_number = 0,
		show_widget = function() return mod:get("targeting") == "survey" end
	},
	{
		setting_id = "survey_interval",
		type = "numeric",
		default_value = 0.2,
		range = {0.1, 2.0},
		decimals_number = 1,
		show_widget = function() return mod:get("targeting") == "survey" end
	},
	{
		setting_id = "pause_key",
		type = "keybind",
		default_value = {},
		keybind_trigger = "pressed",
		keybind_type = "function_call",
		function_name = "toggle_pause"
	},
	-- Noospheric Command grants the Servo-Skull a fire rate buff for 2s
	-- per attack order and costs 25% Capacitance, so the order cadence
	-- tracks the buff rather than a generic cooldown.
	{
		setting_id = "noo_buff_duration",
		type = "numeric",
		default_value = 2.0,
		range = {0.5, 10},
		decimals_number = 1,
		show_widget = function() return mod:get("tag_mode") == "noospheric" end
	},
	{
		setting_id = "cd",
		type = "numeric",
		default_value = 0.5,
		range = {0.5, 30},
		decimals_number = 1,
		show_widget = function() return mod:get("tag_mode") ~= "noospheric" end
	},
	{
		setting_id = "retag_same_target",
		type = "checkbox",
		default_value = false,
		show_widget = function() return mod:get("tag_mode") == "classic" end
	},
	{
		setting_id = "manualoverride",
		type = "checkbox",
		default_value = false
	},
	{
		setting_id = "refresh",
		type = "checkbox",
		default_value = true
	},
	{
		setting_id = "filter_mode",
		type = "dropdown",
		default_value = "specials_and_elites",
		options = {
			{text = "filter_mode_everything", value = "everything"},
			{text = "filter_mode_all_pingable", value = "all_pingable"},
			{text = "filter_mode_high_priority", value = "high_priority_only"},
			{text = "filter_mode_specials_elites", value = "specials_and_elites"},
			{text = "filter_mode_custom", value = "custom"}
		}
	},
	{
		setting_id = "priority_targeting",
		type = "checkbox",
		default_value = true
	},
	{
		setting_id = "companion_attack_mode",
		type = "checkbox",
		default_value = false
	},
	{
		setting_id = "debug_mode",
		type = "checkbox",
		default_value = false
	},
	{
		setting_id = "diagnostics",
		type = "checkbox",
		default_value = false
	},
	-- Priority Level Settings
	{
		setting_id = "priority_settings_header",
		type = "group",
		sub_widgets = priority_widgets
	}
}

-- Legacy Custom Mode Settings (kept for backward compatibility)
for _, widget in ipairs(tag_widgets) do
	widgets[#widgets + 1] = widget
end

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	allow_rehooking = true,
	options = {
		widgets = widgets
	}
}
