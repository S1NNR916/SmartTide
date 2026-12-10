-- Personal dump stat overrides: "for THIS weapon, the dump is X" (or a split
-- "X and Y"), set from chat, or picked from dropdowns in the mod options.
--
-- Two front ends, one implementation. Chat resolves a typed name to a key and
-- the options menu picks the key off a list, but both then call Overrides.apply
-- and Overrides.clear, so precedence, persistence, validation and the wording
-- of every answer are inherited rather than reimplemented. The only difference
-- is delivery: chat answers in chat, the options menu answers with a
-- notification, because a modal settings page has no chat on screen.
--
-- Overrides are personal and local, full stop. Nothing in this file touches
-- the community module or the vote store: an override never rides a payload,
-- never changes what gets voted or submitted, and never edits bundled data.
-- The main script consults Overrides.options_for at the top of its resolution
-- path; the other direction is two read-only accessors, mod.open_panel_weapons
-- and mod.weapon_names, so that panel state and game item lookups stay owned by
-- the main script. That is the whole integration surface.
--
-- Storage is a plain delimited file under the mod's APPDATA directory (the
-- same root the vote store uses), so it survives mod updates. The store's
-- rule applies: nothing on disk can become code -- every line is parsed,
-- validated field by field, and a malformed line is skipped and logged,
-- never fatal.

local mod = get_mod("god_stat_checker")

-- Two files load this one -- the main script, and the options data file, which
-- DMF loads FIRST. io_dofile has no cache, so a second execution would build a
-- second `records` table and re-register the chat commands onto it: the menu
-- and chat would then be writing to different stores, and only one of them
-- would be the one the panel reads. One instance, kept for both.
local instance = mod:persistent_table("overrides_module")

if instance.module then
	return instance.module
end

local WeaponTemplates = require("scripts/settings/equipment/weapon_templates/weapon_templates")

local Store = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_store")

local FILE = "overrides.txt"
local FORMAT_VERSION = 1

-- How far the family probe walks looking for marks.
--
-- Exported, because the cross-mark advice in the main script walks the same
-- range and used to write the literal 4 into its own loop -- two copies of one
-- fact, neither pointing at the other. Curated data currently stops at _m3, so
-- nothing is missed today; the day Fatshark ships a Mk V that earns a curated
-- entry, both walks have to grow, and silently skipping it is the failure mode.
local MAX_MARK = 4

local Overrides = {}

Overrides.MAX_MARK = MAX_MARK

-- weapon key (a full template name, or a family) -> { stats = { key[, key] }, at }
local records = {}
local loaded = false

-- Bumped on every change; the verdict cache and the sort memo key on it the
-- same way they key on the vote generation, so a fresh rule re-grades
-- everything on screen without a restart.
local generation = 0

Overrides.generation = function ()
	return generation
end

-- Assigned by the main script; called after any change so open panels and
-- painted cards refresh. pcall'd at the call sites -- a repaint failure must
-- never eat the confirmation message.
Overrides.on_changed = nil

-- Weapon keys and stat keys are engine identifiers: lowercase words, digits,
-- underscores. Anything else on disk is a malformed line, not data.
local function valid_name(text)
	return type(text) == "string" and string.match(text, "^[a-z0-9_]+$") ~= nil
end

local function family_of(template)
	return string.match(template, "^(.-)_m%d+$")
end

local function now()
	local time = Store.os and Store.os.time

	return time and time() or 0
end

---------------------
-- LOAD AND SAVE --
---------------------

-- One record type:
--   #override;weapon;stat1[,stat2];timestamp
Overrides.load = function ()
	if loaded then
		return
	end

	loaded = true
	records = {}

	local contents = Store.read(FILE)

	if type(contents) ~= "string" then
		return
	end

	for line in string.gmatch(contents, "[^\r\n]+") do
		if not string.match(line, "^#gsc_overrides;") then
			local weapon, stats_text, at =
				string.match(line, "^#override;([^;]*);([^;]*);([^;]*)$")
			local stats = {}

			if stats_text then
				for part in string.gmatch(stats_text, "[^,]+") do
					stats[#stats + 1] = part
				end
			end

			local ok = weapon ~= nil and valid_name(weapon)
				and #stats >= 1 and #stats <= 2

			if ok then
				for i = 1, #stats do
					if not valid_name(stats[i]) then
						ok = false
					end
				end
			end

			-- A split of a stat against itself is a hand-edit gone wrong.
			if ok and stats[2] == stats[1] then
				ok = false
			end

			if ok then
				records[weapon] = { stats = stats, at = tonumber(at) or 0 }
			else
				mod:info("overrides.txt: skipping a malformed line: %s",
					tostring(line))
			end
		end
	end
end

Overrides.save = function ()
	local lines = { "#gsc_overrides;" .. FORMAT_VERSION }
	local keys = {}

	for weapon in pairs(records) do
		keys[#keys + 1] = weapon
	end

	-- Sorted so the file diffs cleanly for anyone who reads or edits it.
	table.sort(keys)

	for i = 1, #keys do
		local record = records[keys[i]]

		lines[#lines + 1] = string.format("#override;%s;%s;%d",
			keys[i], table.concat(record.stats, ","), record.at or 0)
	end

	return Store.write_atomic(FILE, table.concat(lines, "\n") .. "\n")
end

-- Drops the in-memory image so the next reader re-parses the file. For the
-- harness, and for a file edited by hand outside the game.
Overrides.reload = function ()
	loaded = false
	generation = generation + 1
end

local function commit()
	generation = generation + 1

	Overrides.save()

	if Overrides.on_changed then
		pcall(Overrides.on_changed)
	end
end

------------
-- LOOKUP --
------------

-- A rule for a specific MARK beats a rule for the FAMILY.
Overrides.get = function (weapon_template_name)
	if type(weapon_template_name) ~= "string" then
		return nil
	end

	Overrides.load()

	local record = records[weapon_template_name]

	if record then
		return record, weapon_template_name
	end

	local family = family_of(weapon_template_name)

	if family and records[family] then
		return records[family], family
	end

	return nil
end

-- The options table the verdict machinery consumes, or nil when the player
-- holds no rule for this weapon. Same shape as the curated data -- entries
-- with stat/short, plus `balanced` for a split -- so the ladder, the notes
-- and the panel read it unchanged. `override = true` is what gates the vote
-- ordering off and puts the provenance line on the panel.
--
-- `split_floor` is what each side of a split must hold, computed by the main
-- script from its own threshold -- a split override is evaluated by the SAME
-- balanced-ideal path the curated splits use, never by a second one.
-- Defined below, used by options_for immediately underneath. See the note at
-- the definition for why it is split this way.
local stats_of

-- Keys already reported as not belonging to their weapon, so the log line below
-- is written once rather than on every panel draw.
local warned_unknown_stat = {}

Overrides.options_for = function (weapon_template_name, split_floor)
	local record, key = Overrides.get(weapon_template_name)

	if not record then
		return nil
	end

	-- Checked HERE rather than at load, because here the weapon is known to
	-- resolve -- we are being asked to grade it. The loader only checks SHAPE
	-- (lowercase words, digits, underscores), so a hand-edited file naming a
	-- plausible-but-nonexistent stat loads perfectly and then does nothing at
	-- all: no stat matches, every entry falls to the ladder's default position,
	-- and the panel still shows the "your own rule" provenance line over an
	-- ordering the rule had no part in. Silent and wrong is the worst of the
	-- available behaviours, so say it out loud and fall back to curated advice.
	local valid = stats_of(weapon_template_name)
	local options = { override = true }

	for i = 1, #record.stats do
		local stat = record.stats[i]

		if valid and next(valid) ~= nil and not valid[stat] then
			if not warned_unknown_stat[key .. "|" .. stat] then
				warned_unknown_stat[key .. "|" .. stat] = true

				mod:info(
					"overrides: %s is not a stat on %s -- ignoring that part of your rule",
					tostring(stat), tostring(key))
			end
		else
			options[#options + 1] = {
				stat = stat,
				short = mod:localize("override_short"),
			}
		end
	end

	-- Nothing survived, so there is no rule to apply. nil, not an empty table:
	-- the caller reads nil as "no personal override" and goes back to the
	-- curated ladder, which is the right answer for a rule that names nothing
	-- real.
	if #options == 0 then
		return nil
	end

	if #options == 2 and split_floor then
		options.balanced = {
			{ stat = options[1].stat, min = split_floor },
			{ stat = options[2].stat, min = split_floor },
		}
	end

	return options
end

---------------------
-- STAT RESOLUTION --
---------------------

-- Every template a weapon argument names: the exact template, or -- for a
-- family -- each mark that exists.
local function templates_for(weapon)
	local list = {}

	if WeaponTemplates[weapon] then
		list[#list + 1] = WeaponTemplates[weapon]
	end

	for n = 1, MAX_MARK do
		local sibling = WeaponTemplates[weapon .. "_m" .. n]

		if sibling then
			list[#list + 1] = sibling
		end
	end

	return list
end

-- The stats the weapon actually has (display_name keys), as a set and a
-- sorted list. A family answers with the union across its marks.
--
-- Assigned rather than declared: options_for above is defined earlier in the
-- file and now calls this, so it needs the upvalue to already exist. Declared
-- with `local function` here, that call would have resolved to a nil global.
stats_of = function (weapon)
	local found = {}
	local ordered = {}

	for _, template in ipairs(templates_for(weapon)) do
		local base_stats = template and template.base_stats

		if type(base_stats) == "table" then
			for _, stat in pairs(base_stats) do
				local key = type(stat) == "table" and stat.display_name

				if key and not found[key] then
					found[key] = true
					ordered[#ordered + 1] = key
				end
			end
		end
	end

	table.sort(ordered)

	return found, ordered
end

-- "loc_stats_display_mobility_stat" -> "mobility". The special keys keep
-- their remaining words: control_ranged, cleave_targets, melee_damage...
local function friendly(stat_key)
	local name = stat_key

	name = string.gsub(name, "^loc_stats_display_", "")
	name = string.gsub(name, "^loc_glossary_term_", "")
	name = string.gsub(name, "_stat$", "")
	name = string.gsub(name, "_stat_", "_")

	return name
end

local function friendly_list(ordered)
	local parts = {}

	for i = 1, #ordered do
		parts[#parts + 1] = friendly(ordered[i])
	end

	return table.concat(parts, ", ")
end

-- What the game itself calls the stat, normalised to one typeable chat token:
-- markup stripped, lowercased, spaces to underscores ("First Target" ->
-- "first_target").
local function display_alias(stat_key)
	local ok, localized = pcall(Localize, stat_key)

	if not ok or type(localized) ~= "string" or localized == ""
		or string.find(localized, "^<") then
		return nil
	end

	localized = string.gsub(localized, "{#[^}]*}", "")
	localized = string.lower(localized)
	localized = string.gsub(localized, "%s+", "_")

	return localized
end

-- The stat key a typed token names ON THIS WEAPON, or nil plus the valid
-- list for the refusal message. Accepted spellings: the display_name loc key
-- itself, the friendly short name, or the localized display name.
local function resolve_stat(weapon, token)
	local _, ordered = stats_of(weapon)
	local wanted = string.lower(tostring(token or ""))

	for i = 1, #ordered do
		local key = ordered[i]

		if wanted == string.lower(key) or wanted == friendly(key)
			or wanted == display_alias(key) then
			return key, ordered
		end
	end

	return nil, ordered
end

-- Where an answer goes. Chat commands answer in chat; the options menu is a
-- modal page with no chat on screen, so it answers with a notification. The
-- MESSAGE is built in one place either way -- only the delivery differs, which
-- is why the menu's confirmations and refusals are word for word the ones a
-- chat command gives.
local sink = nil

local function reply(key, ...)
	local text = mod:localize(key, ...)

	if sink then
		sink(text)
	else
		mod:echo(text)
	end
end

-- Runs fn with answers delivered as notifications. The sink is cleared whatever
-- happens inside: an error must not leave chat commands talking to the options
-- page for the rest of the session.
local function with_notifications(fn)
	sink = function (text)
		mod:notify(text)
	end

	local ok, result = pcall(fn)

	sink = nil

	if not ok then
		mod:error("overrides: %s", tostring(result))
	end

	return result
end

-- The stat vocabulary, shared with the options menu so the names it lists are
-- the names the chat command accepts.
Overrides.stats_of = stats_of
Overrides.friendly = friendly
Overrides.display_alias = display_alias

-----------------------
-- WEAPON RESOLUTION --
-----------------------

-- How many candidates a refusal names before it starts counting instead.
local MAX_LISTED = 8

-- How many leading tokens a weapon name may run to: "infantry autogun mk v".
local MAX_NAME_TOKENS = 4

-- One typeable token: markup gone, lowercased, spaces and hyphens to
-- underscores, remaining punctuation dropped. Both sides of every name
-- comparison go through this, so "Infantry Autogun", "infantry_autogun" and
-- "INFANTRY-AUTOGUN" are one string.
local function normalise_name(text)
	if type(text) ~= "string" then
		return ""
	end

	text = string.gsub(text, "{#[^}]*}", "")
	text = string.lower(text)
	text = string.gsub(text, "[%s%-]+", "_")
	text = string.gsub(text, "[^%w_]", "")
	text = string.gsub(text, "_+", "_")
	text = string.gsub(text, "^_+", "")
	text = string.gsub(text, "_+$", "")

	return text
end

-- The same token with its underscores gone, so "infantry_autogun_mkv" and
-- "Infantry Autogun Mk V" reduce to one comparable string.
local function squash(text)
	return (string.gsub(normalise_name(text), "_", ""))
end

-- The typed arguments as a list, empties dropped: DMF hands over one argument
-- per space, and a double space must not become a token.
local function tokens_of(...)
	local list = {}

	for i = 1, select("#", ...) do
		local token = select(i, ...)

		if token ~= nil and normalise_name(tostring(token)) ~= "" then
			list[#list + 1] = tostring(token)
		end
	end

	return list
end

-- What the game calls a template, through the main script's accessor. Nothing
-- here is fatal: no accessor, an item database not loaded yet, or a template
-- with no player item behind it all answer "no name", and names simply fall
-- back to template ids.
local function game_names(template)
	if type(mod.weapon_names) ~= "function" then
		return nil, nil
	end

	local ok, family_name, mark_name = pcall(mod.weapon_names, template)

	if not ok then
		return nil, nil
	end

	return family_name, mark_name
end

-- Everything a player could aim a NAME at: one entry per family, one per mark.
-- `display` is what messages show, `form`/`squashed` are what a typed token is
-- compared against. Templates the game has no name for are absent -- they stay
-- reachable by their id, which is the fallback everywhere here.
local weapon_index = nil

local function build_weapon_index()
	local list = {}
	local by_key = {}
	local ordered = {}

	for template in pairs(WeaponTemplates) do
		ordered[#ordered + 1] = template
	end

	-- Sorted, because pairs() order is not: candidate lists and partial-match
	-- order must be the same answer on every machine.
	table.sort(ordered)

	local function add(key, display)
		if by_key[key] then
			return
		end

		local entry = { key = key, display = display,
			form = normalise_name(display), squashed = squash(display) }

		by_key[key] = entry
		list[#list + 1] = entry
	end

	for i = 1, #ordered do
		local template = ordered[i]
		local family_name, mark_name = game_names(template)

		if family_name then
			local family = family_of(template)

			if family then
				add(family, family_name)
			end

			add(template, mark_name and (family_name .. " " .. mark_name)
				or family_name)
		end
	end

	return { list = list, by_key = by_key }
end

-- Built once, lazily. An EMPTY index is deliberately NOT cached: the item
-- database answers nothing until the inventory has been opened once, and
-- caching that would mean names never worked again for the rest of the
-- session.
local function names_index()
	if weapon_index and #weapon_index.list > 0 then
		return weapon_index
	end

	weapon_index = build_weapon_index()

	return weapon_index
end

-- What to call a stored key in a message: the name on the card, with the key
-- itself in parentheses so it stays copy-pasteable into a command or into
-- overrides.txt.
local function label_for(key)
	local entry = names_index().by_key[key]

	if not entry then
		return key
	end

	return string.format("%s (%s)", entry.display, key)
end

local function candidate_list(entries)
	local parts = {}
	local shown = #entries < MAX_LISTED and #entries or MAX_LISTED

	for i = 1, shown do
		parts[#parts + 1] = string.format("%s (%s)", entries[i].display,
			entries[i].key)
	end

	if #entries > shown then
		parts[#parts + 1] = mod:localize("override_more_matches",
			#entries - shown)
	end

	return table.concat(parts, ", ")
end

-- The stored key a typed weapon name points at: a template id, a family, or
-- the name the player reads off the card. Returns the key alone on a clean
-- hit, or nil plus the candidates when the name caught several -- which the
-- caller must refuse with rather than guess past.
local function resolve_weapon(token)
	local wanted = normalise_name(token)

	if wanted == "" then
		return nil, {}
	end

	-- Ids first: they are what the file stores, what an overrides.txt written
	-- by an older build holds, and what a power user types.
	if valid_name(wanted) and #templates_for(wanted) > 0 then
		return wanted, nil
	end

	local index = names_index()
	local wanted_squashed = squash(wanted)
	local exact = {}
	local partial = {}

	for i = 1, #index.list do
		local entry = index.list[i]

		if entry.form == wanted or entry.squashed == wanted_squashed then
			exact[#exact + 1] = entry
		elseif string.find(entry.form, wanted, 1, true)
			or string.find(entry.squashed, wanted_squashed, 1, true) then
			partial[#partial + 1] = entry
		end
	end

	local found = #exact > 0 and exact or partial

	if #found == 1 then
		return found[1].key, nil
	end

	if #found == 0 then
		return nil, {}
	end

	-- A name that caught a family AND that family's own marks is not a
	-- question: the family is the answer containing the others, and it is what
	-- "combat blade" means. Only a match spanning two families is ambiguous.
	local families = {}

	for i = 1, #found do
		if family_of(found[i].key) == nil then
			families[#families + 1] = found[i].key
		end
	end

	if #families == 1 then
		local one_family = true

		for i = 1, #found do
			local key = found[i].key

			if key ~= families[1] and family_of(key) ~= families[1] then
				one_family = false
			end
		end

		if one_family then
			return families[1], nil
		end
	end

	return nil, found
end

-- The weapon whose detail panel is open, through the main script's accessor --
-- panel state belongs to the panel. Returns the template when exactly one
-- weapon is on screen, or nil plus every open one so a refusal can name them.
local function panel_weapon()
	if type(mod.open_panel_weapons) ~= "function" then
		return nil, {}
	end

	local ok, open = pcall(mod.open_panel_weapons)

	if not ok or type(open) ~= "table" then
		return nil, {}
	end

	if #open == 1 then
		return open[1], open
	end

	return nil, open
end

-- Which of "nothing open" and "two weapons open" happened, and the way past it
-- either way.
local function refuse_panel(open)
	if #open > 1 then
		local names = {}

		for i = 1, #open do
			names[#names + 1] = label_for(open[i])
		end

		reply("override_two_panels", table.concat(names, " and "))

		return
	end

	reply("override_no_panel")
end

-- The weapon a command is about, plus the index of the first token past its
-- name. Every refusal is answered here, so a caller sees either a resolved
-- weapon or nil.
--
-- The order is the one the player experiences: "this" is the explicit spelling
-- of the open panel; then a first token naming a stat the OPEN weapon has
-- means the whole command is about that weapon; only then is it read as a
-- weapon name, longest run of tokens first. Nothing is guessed -- when both
-- readings fail the refusal says both were tried.
local function target_from(tokens, wants_stat)
	local open, panels = panel_weapon()
	local first = tokens[1]

	if first == nil or normalise_name(first) == "this" then
		if open then
			return open, first == nil and 1 or 2
		end

		refuse_panel(panels)

		return nil
	end

	if open and wants_stat and resolve_stat(open, first) then
		return open, 1
	end

	-- A single token in a command that also needs a stat can only BE the stat:
	-- there is nothing left over for one. So the answer here is which panel to
	-- open, not which weapon does not exist.
	if wants_stat and #tokens < 2 and not open then
		refuse_panel(panels)

		return nil
	end

	local last = #tokens - (wants_stat and 1 or 0)

	if last > MAX_NAME_TOKENS then
		last = MAX_NAME_TOKENS
	end

	local ambiguous = nil
	local ambiguous_text = nil

	for count = last, 1, -1 do
		local joined = table.concat(tokens, "_", 1, count)
		local key, candidates = resolve_weapon(joined)

		if key then
			return key, count + 1
		end

		if not ambiguous and candidates and #candidates > 0 then
			ambiguous = candidates
			ambiguous_text = joined
		end
	end

	if ambiguous then
		reply("override_ambiguous_weapon", ambiguous_text, #ambiguous,
			candidate_list(ambiguous))

		return nil
	end

	if open and wants_stat then
		local _, ordered = stats_of(open)

		reply("override_neither", tostring(first), label_for(open),
			friendly_list(ordered))

		return nil
	end

	-- Comparing, with a name that matched nothing: the two weapons on screen
	-- are the likeliest thing meant, so name them rather than only saying no.
	if #panels > 1 then
		refuse_panel(panels)

		return nil
	end

	reply("override_unknown_weapon", tostring(first))

	return nil
end

-----------------------
-- THE SHARED WRITES --
-----------------------

-- The ONLY two functions that change a rule. Both front ends arrive here with
-- keys already chosen -- chat by resolving a typed name, the menu by picking
-- one off a dropdown -- so what gets written, what gets refused and what the
-- player is told are one implementation with no second copy to drift.
--
-- Stats are validated here as well as at the front end: a key that is not on
-- the weapon must never reach the file, whichever way it arrived. The weapon
-- guard doubles as the menu's "nothing picked yet" check, because the dropdown
-- sentinel is not a template and answers no templates.
Overrides.apply = function (weapon, stat_a, stat_b)
	Overrides.load()

	if type(weapon) ~= "string" or #templates_for(weapon) == 0 then
		reply("override_menu_pick_weapon_first")

		return false
	end

	local valid, ordered = stats_of(weapon)

	if type(stat_a) ~= "string" or not valid[stat_a] then
		reply("override_unknown_stat", friendly(tostring(stat_a)),
			label_for(weapon), friendly_list(ordered))

		return false
	end

	local stats = { stat_a }

	if stat_b ~= nil then
		if type(stat_b) ~= "string" or not valid[stat_b] then
			reply("override_unknown_stat", friendly(tostring(stat_b)),
				label_for(weapon), friendly_list(ordered))

			return false
		end

		if stat_b == stat_a then
			reply("override_same_stat", friendly(stat_a))

			return false
		end

		stats[2] = stat_b
	end

	records[weapon] = { stats = stats, at = now() }

	commit()

	if stats[2] then
		reply("override_set_split", label_for(weapon), friendly(stats[1]),
			friendly(stats[2]))
	else
		reply("override_set", label_for(weapon), friendly(stats[1]))
	end

	return true
end

-- The rule grading a mark may sit on its FAMILY, and that is what clearing a
-- mark means when the mark has no rule of its own.
Overrides.clear = function (weapon)
	Overrides.load()

	if type(weapon) ~= "string" or #templates_for(weapon) == 0 then
		reply("override_menu_pick_weapon_first")

		return false
	end

	local record, key = Overrides.get(weapon)

	if not record then
		reply("override_none", label_for(weapon))

		return false
	end

	records[key] = nil

	commit()
	reply("override_cleared", label_for(key))

	return true
end

--------------
-- COMMANDS --
--------------

-- /gsc_override [weapon] <stat> [second stat]
--
-- The weapon argument is optional: with a detail panel open the command is
-- about that weapon, which is the one name a player always has. Given, it is
-- whatever the card says -- "infantry autogun", "infantry autogun mk v" -- or
-- the template id.
Overrides.set_command = function (...)
	Overrides.load()

	local tokens = tokens_of(...)

	if #tokens == 0 or #tokens > MAX_NAME_TOKENS + 2 then
		reply("override_usage")

		return
	end

	local weapon, at = target_from(tokens, true)

	if not weapon then
		return
	end

	local stat_a = tokens[at]
	local stat_b = tokens[at + 1]

	if not stat_a or tokens[at + 2] ~= nil then
		reply("override_usage")

		return
	end

	local key_a, valid = resolve_stat(weapon, stat_a)

	if not key_a then
		reply("override_unknown_stat", tostring(stat_a), label_for(weapon),
			friendly_list(valid))

		return
	end

	local key_b = nil

	if stat_b then
		key_b = resolve_stat(weapon, stat_b)

		if not key_b then
			reply("override_unknown_stat", tostring(stat_b), label_for(weapon),
				friendly_list(valid))

			return
		end
	end

	-- Refusals above name the TYPED token, which is the thing the player got
	-- wrong. Past them the command holds keys, and the write is the shared one.
	Overrides.apply(weapon, key_a, key_b)
end

-- /gsc_overrides
Overrides.list_command = function ()
	Overrides.load()

	local keys = {}

	for weapon in pairs(records) do
		keys[#keys + 1] = weapon
	end

	if #keys == 0 then
		reply("override_list_empty")

		return
	end

	table.sort(keys)
	reply("override_list_header", #keys)

	for i = 1, #keys do
		local record = records[keys[i]]
		local names = friendly(record.stats[1])

		if record.stats[2] then
			names = names .. " + " .. friendly(record.stats[2])
		end

		-- The name off the card, with the key kept in parentheses so the line
		-- stays copy-pasteable into a command or into overrides.txt.
		mod:echo(string.format("  %s -> %s", label_for(keys[i]), names))
	end
end

-- /gsc_override_clear [weapon|this|all]
--
-- Everything the setter accepts, plus "all". Bare, it clears the rule on the
-- open panel's weapon.
Overrides.clear_command = function (...)
	Overrides.load()

	local tokens = tokens_of(...)

	if #tokens > MAX_NAME_TOKENS then
		reply("override_clear_usage")

		return
	end

	if #tokens == 1 and normalise_name(tokens[1]) == "all" then
		local count = 0

		for _ in pairs(records) do
			count = count + 1
		end

		if count == 0 then
			reply("override_list_empty")

			return
		end

		records = {}

		commit()
		reply("override_cleared_all", count)

		return
	end

	if #tokens == 0 and not panel_weapon() then
		reply("override_clear_usage")

		return
	end

	local weapon, at = target_from(tokens, false)

	if not weapon then
		return
	end

	if tokens[at] ~= nil then
		reply("override_clear_usage")

		return
	end

	Overrides.clear(weapon)
end

mod:command("gsc_override", mod:localize("cmd_override_desc"),
	Overrides.set_command)
mod:command("gsc_overrides", mod:localize("cmd_overrides_desc"),
	Overrides.list_command)
mod:command("gsc_override_clear", mod:localize("cmd_override_clear_desc"),
	Overrides.clear_command)

----------------------
-- THE OPTIONS MENU --
----------------------

-- Same feature without the chat window: three dropdowns and two action rows.
--
-- DMF builds its options page ONCE, at mod load, so these lists are static --
-- every weapon, and the whole stat vocabulary rather than the chosen weapon's
-- subset, which no static widget could follow. What makes that safe is that
-- Overrides.apply validates the pair against the weapon anyway, so an
-- impossible combination is refused with the weapon's real stats named rather
-- than written.

-- What both sentinel rows carry. Not a template id and not a stat key, so the
-- guards in apply and clear reject it with no special case for it.
local MENU_NONE = "none"

Overrides.MENU_NONE = MENU_NONE

-- The game's own word for a loc key, or nil when it has none. Absent keys are
-- not an error here: a weapon the game cannot name loses a word from its label
-- and, in the end, falls back to its template id -- which is still selectable.
local function loc_or_nil(key)
	if type(key) ~= "string" or key == "" then
		return nil
	end

	local localization = Managers and Managers.localization
	if not localization or type(localization.exists) ~= "function"
		or localization:exists(key) ~= true then return nil end
	local ok, text = pcall(Localize, key)

	if not ok or type(text) ~= "string" or text == ""
		or string.find(text, "<", 1, true) == 1 then
		return nil
	end

	return text
end

-- "Graia Mk VIII Braced Autogun": the three words the game builds an item's
-- name from. The pattern key belongs to the mark; where a mark has none, the
-- family's first mark carries it.
local function mark_display(template, family_loc)
	local pattern = loc_or_nil("loc_weapon_pattern_" .. template)
		or loc_or_nil("loc_weapon_pattern_"
			.. string.gsub(template, "_m%d+$", "_m1"))
	local mark = loc_or_nil("loc_weapon_mark_" .. template)
	local family = loc_or_nil(family_loc)
	local parts = {}

	if pattern then
		parts[#parts + 1] = pattern
	end

	if mark then
		parts[#parts + 1] = mark
	end

	if family then
		parts[#parts + 1] = family
	end

	if #parts == 0 then
		return template
	end

	return table.concat(parts, " ")
end

-- Every weapon a rule can name: one entry per mark, and one per FAMILY so a
-- family-wide rule is settable from here too.
--
-- Built from UiSettings.weapon_patterns, which is static game data present at
-- mod load. The chat resolver's index cannot be used: it reads item names out
-- of the item database, which answers nothing until an inventory has been
-- opened -- long after DMF has built this page.
Overrides.weapon_options = function ()
	local options = { { text = mod:localize("override_menu_pick_weapon"),
		value = MENU_NONE } }
	local seen = { [MENU_NONE] = true }
	local ok, UiSettings = pcall(require, "scripts/settings/ui/ui_settings")
	local patterns = ok and type(UiSettings) == "table"
		and UiSettings.weapon_patterns

	if type(patterns) ~= "table" then
		options.localize = false

		return options
	end

	local families = {}

	for family in pairs(patterns) do
		families[#families + 1] = family
	end

	-- pairs() order is not an order: the same install must build the same list
	-- twice, or a saved selection points at a different row next launch.
	table.sort(families)

	for i = 1, #families do
		local family = families[i]
		local entry = patterns[family]
		local marks = type(entry) == "table" and entry.marks

		-- The bot loadout families are not weapons a player owns.
		if string.sub(family, 1, 4) ~= "bot_" and type(marks) == "table" then
			local family_loc = entry.display_name
				or ("loc_weapon_family_" .. family)
			local family_name = loc_or_nil(family_loc) or family

			for n = 1, #marks do
				local template = type(marks[n]) == "table" and marks[n].name

				if type(template) == "string" and WeaponTemplates[template] and not seen[template] then
					seen[template] = true
					options[#options + 1] = {
						text = mark_display(template, family_loc),
						value = template,
					}

					local key = family_of(template) or family

					if not seen[key] then
						seen[key] = true
						options[#options + 1] = {
							text = mod:localize("override_menu_family",
								family_name),
							value = key,
						}
					end
				end
			end
		end
	end

	table.sort(options, function (a, b)
		if a.value == MENU_NONE then
			return true
		end

		if b.value == MENU_NONE then
			return false
		end

		return a.text < b.text
	end)

	-- These texts are already the game's own words. DMF must not try to look
	-- them up as localisation keys.
	options.localize = false

	return options
end

-- Every stat any weapon carries, under the same short name the chat command
-- accepts -- so what the menu shows is also what a player can type. Generated
-- from the templates rather than listed by hand, which is the only way it
-- cannot drift from the data.
Overrides.stat_options = function (with_none)
	local options = {}
	local seen = {}
	local keys = {}

	if with_none then
		options[1] = { text = mod:localize("override_menu_no_stat"),
			value = MENU_NONE }
		seen[MENU_NONE] = true
	end

	for _, template in pairs(WeaponTemplates) do
		local base_stats = type(template) == "table" and template.base_stats

		if type(base_stats) == "table" then
			for _, stat in pairs(base_stats) do
				local key = type(stat) == "table" and stat.display_name

				if type(key) == "string" and not seen[key] then
					seen[key] = true
					keys[#keys + 1] = key
				end
			end
		end
	end

	table.sort(keys, function (a, b)
		return friendly(a) < friendly(b)
	end)

	for i = 1, #keys do
		options[#options + 1] = { text = friendly(keys[i]), value = keys[i] }
	end

	options.localize = false

	return options
end

-- The two action rows. They read the three dropdowns and hand the keys to the
-- shared write path -- nothing is decided here that a chat command would decide
-- differently, and nothing here writes.
Overrides.menu_apply = function ()
	with_notifications(function ()
		local stat_b = mod:get("opt_override_stat_two")

		if stat_b == MENU_NONE then
			stat_b = nil
		end

		Overrides.apply(mod:get("opt_override_weapon"),
			mod:get("opt_override_stat"), stat_b)
	end)
end

Overrides.menu_clear = function ()
	with_notifications(function ()
		Overrides.clear(mod:get("opt_override_weapon"))
	end)
end

instance.module = Overrides

return Overrides
