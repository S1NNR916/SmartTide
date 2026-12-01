local mod = get_mod("AutoTag_Survey")

-- The breed manifest and the translation tables live in their own files; this
-- one wires them together. DMF loads a mod's files in a fixed, documented order
-- - localization -> data -> script (dmf_mod_manager.lua:119-123) - so this file
-- runs first and is where mod.BREEDS is published for the other two.
local ROOT = "AutoTag_Survey/scripts/mods/AutoTag_Survey/"

-- io_dofile is pcall'd and answers a load error with nil rather than raising,
-- so every load is checked: a silent nil here would surface much later as an
-- unrelated nil-index crash.
local function load_file(path)
	local result = mod:io_dofile(ROOT .. path)

	if type(result) ~= "table" then
		error("AutoTag_Survey: failed to load " .. path .. ".lua")
	end

	return result
end

local manifest = load_file("modules/breeds")

mod.BREEDS = manifest.BREEDS
mod.TAG_ORDER = manifest.TAG_ORDER

local strings = {}

-- Split only for size; the two parts are one flat namespace. A duplicate key
-- would mean one translation silently shadowing another, so merging is the
-- one place that can catch it.
for _, part in ipairs({"settings", "breeds"}) do
	for key, value in pairs(load_file("localization/" .. part)) do
		if strings[key] then
			error("AutoTag_Survey: duplicate localization key " .. key)
		end

		strings[key] = value
	end
end

-- ###################################################################
-- ##### Presentation ################################################
-- ###################################################################

-- The version the options menu shows. Kept here because the menu is built from
-- localization, and cross-checked against AutoTag_Survey.mod by
-- tests/check_options.lua so the two cannot drift apart.
mod.version = "2.5.2"

mod.AUTHOR = "tadeasf"

-- Applied after the merge so every language is coloured from its own plain
-- string, rather than each translator having to carry the markup.
local style = load_file("localization/style")

for language, text in pairs(strings.mod_name) do
	strings.mod_name[language] = style.name(text)
end

for language, text in pairs(strings.mod_description) do
	strings.mod_description[language] = style.description(text, mod.AUTHOR, mod.version)
end

return strings
