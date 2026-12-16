local mod = get_mod("dupe_checker")

local Items = require("scripts/utilities/items")
local WeaponTemplates = require("scripts/settings/equipment/weapon_templates/weapon_templates")
local GearService = require("scripts/managers/data_service/services/gear_service")
local MasterItems = require("scripts/backend/master_items")
local perf81 = {requests=0,responses=0,stale=0,cancelled=0,materializations=0,filtered=0,rebuilds=0,errors=0}
mod._inventory_perf81 = perf81

-- Seconds to wait before retrying a failed inventory request, so a backend
-- that is down is asked once in a while instead of once a frame.
local RETRY_SECONDS = 5

-- The four innate curio blessings, and how to turn the rolled 0..1 value into
-- the number the card shows. `buff` names the BuffTemplates stat buff the
-- tooltip reads; the lerp/steps/flat fields are the same ranges transcribed
-- from game data, used only when BuffTemplates cannot be read.
--
-- Wounds is FLAT +1 at every roll -- the roll moves the item level, never the
-- bonus -- which is why every wound curio matches every other one.
local CURIO_TRAITS = {
	gadget_innate_health_increase = {
		buff = "max_health_modifier",
		percent = true,
		lerp_min = 0.05,
		lerp_max = 0.25,
	},
	gadget_innate_toughness_increase = {
		buff = "toughness_bonus",
		percent = true,
		lerp_min = 0.05,
		lerp_max = 0.20,
	},
	gadget_stamina_increase = {
		buff = "stamina_modifier",
		steps = { 1, 2, 3 },
	},
	gadget_innate_max_wounds_increase = {
		buff = "extra_max_amount_of_wounds",
		flat = 1,
	},
}

local CURIO_ITEM_TYPE = "GADGET"
local MELEE_ITEM_TYPE = "WEAPON_MELEE"
local RANGED_ITEM_TYPE = "WEAPON_RANGED"

local BADGE_ID = "dupe_checker_badge"

-- Card templates the badge is added to. These are three separate literal pass
-- lists in item_pass_templates, not clones of one another: `item` builds the
-- inventory and crafting cards, `credits_goods_item` Brunt's Armoury, and
-- `general_goods_item` Melk's. Adding the pass to only `item` silently drops
-- the badge in exactly the vendor screens this mod exists for.
local CARD_TEMPLATES = { "item", "general_goods_item", "credits_goods_item" }

--------------
-- SETTINGS --
--------------

-- Seeded with the defaults so a draw that lands before the first read is still
-- safe. Colours are Darktide's {alpha, red, green, blue} channel order.
mod.settings = {
	show_singles = true,
	strict_match = false,
	scale_color = false,
	color = { 255, 250, 189, 73 },
}

-- Bumped whenever the answer for a card could have changed: a fresh snapshot,
-- or a settings edit. Cards carry their own stamp and recompute only when it
-- differs, which keeps the per-frame cost to one integer comparison.
local generation = 0

local invalidate_snapshot

local function read_settings()
	local settings = mod.settings
	local was_strict = settings.strict_match

	-- Written out rather than `and true or false` because this one defaults ON:
	-- that idiom turns the nil DMF returns before it has stored the default
	-- into false, which is the opposite of what the default says.
	local show_singles = mod:get("show_singles")

	settings.show_singles = show_singles == nil or show_singles ~= false
	settings.strict_match = mod:get("strict_match") and true or false
	settings.scale_color = mod:get("scale_color") and true or false

	local color = settings.color
	color[1] = mod:get("color_a") or 255
	color[2] = mod:get("color_r") or 250
	color[3] = mod:get("color_g") or 189
	color[4] = mod:get("color_b") or 73

	generation = generation + 1

	-- Strict matching changes what a key means, so every tally built under the
	-- old rule is wrong and has to be rebuilt on the next tick.
	if settings.strict_match ~= was_strict then
		invalidate_snapshot()
	end
end

mod.on_all_mods_loaded = read_settings
mod.on_setting_changed = read_settings

-------------------
-- ROLL IDENTITY --
-------------------

-- Traits and perks flattened to "id@rarity@value" strings.
--
-- The rolled value has to ride along: two curios both reading +16% Toughness
-- are different items if one rolled higher inside that band.
local function collect_rolls(list, out)
	if type(list) ~= "table" then
		return
	end

	for i = 1, #list do
		local entry = list[i]

		if type(entry) == "table" then
			out[#out + 1] = tostring(entry.id) .. "@" .. tostring(entry.rarity) ..
				"@" .. tostring(entry.value)
		end
	end
end

-- The rolled stat spread, normalised to full Expertise.
--
-- item.base_stats holds the CURRENT values, which climb as Expertise is spent,
-- so two copies of one roll sitting at different upgrade levels would not
-- compare equal. Previewing each at max Expertise cancels that out and leaves
-- the stat ceilings, which are what actually make two weapons the same item.
local function potential_stats(item)
	local weapon_template = WeaponTemplates[item.weapon_template]
	local template_stats = weapon_template and weapon_template.base_stats
	local item_stats = item.base_stats

	if not template_stats or not item_stats then
		return nil
	end

	local stats = {}

	for i = 1, #item_stats do
		local stat = item_stats[i]
		local stat_template = template_stats[stat.name]

		if stat_template then
			local value = stat.value or 0

			stats[#stats + 1] = {
				max = 1,
				min = 0,
				display_name = stat_template.display_name,
				description = stat_template.description,
				fraction = value,
				current = value,
				name = stat.name,
			}
		end
	end

	if #stats == 0 then
		return nil
	end

	-- Items.expertise_level returns two values, so it has to land in a local
	-- first: tonumber(x, y) would read the second one as a numeric base.
	local expertise_text = Items.expertise_level(item, true)
	local remaining = Items.max_expertise_level() - (tonumber(expertise_text) or 0)

	if remaining > 0 then
		local ceilings = Items.preview_stats_change(item, remaining, stats)

		if ceilings then
			for i = 1, #stats do
				local ceiling = ceilings[stats[i].display_name]

				if ceiling and ceiling.fraction then
					stats[i].fraction = ceiling.fraction
				end
			end
		end
	end

	return stats
end

-- NEXT55: default count is physical copies of the exact native Mk.
-- Strict mode retains stat/perk/blessing matching. Unknown Mk has no badge.
local function weapon_family(item)
    local id=item.weapon_template
    if type(id)~='string' or id=='' then return nil end
    return id
end

local function weapon_key(item)
    local mk=weapon_family(item)
    if not mk then return nil end
    if not mod.settings.strict_match then return 'weapon_mk:'..mk end
	local stats = potential_stats(item)

	if not stats then
		return nil
	end

	local rolled = {}

	for i = 1, #stats do
		-- The DISPLAY name, not stat.name. Internal stat ids are scoped to the
		-- weapon template -- lasgun_p3_m1_dps_stat and lasgun_p3_m2_dps_stat are
		-- the same bar on two marks -- so keying on them puts the mark straight
		-- back into the key that weapon_family just took out of it, and two marks
		-- of one weapon could never match however identical their rolls. The
		-- display name is a shared localisation key, the same identity the card
		-- prints and the same one Items.preview_stats_change indexes its answer
		-- by above.
		local label = stats[i].display_name or stats[i].name

		-- Rounded to whole percent exactly as the card rounds it, so float
		-- noise cannot split two weapons that read identically on screen.
		rolled[i] = tostring(label) .. "=" .. math.floor(stats[i].fraction * 100 + 0.5)
	end

	if mod.settings.strict_match then
		collect_rolls(item.traits, rolled)
		collect_rolls(item.perks, rolled)
	end

	-- Sorted so a key never depends on the order the backend happened to return
	-- these in; every part names itself, so the result still reads plainly.
	table.sort(rolled)

	-- An engine id rather than the display name: no localisation call, and the
	-- key does not change meaning when the game language does.
	local parts = { weapon_family(item) }

	for i = 1, #rolled do
		parts[#parts + 1] = rolled[i]
	end

	return table.concat(parts, ":")
end

-- The trait's engine name. item.traits[1].id is a MASTER ITEM id and the trait
-- name lives on that record. The substring fallback covers a backend that will
-- not answer; the four names do not overlap, so a match is unambiguous.
local function curio_trait_name(trait_id)
	local ok, name = pcall(function()
		local MasterItems = require("scripts/backend/master_items")
		local master = MasterItems.get_item and MasterItems.get_item(trait_id)

		return master and master.trait or nil
	end)

	if ok and type(name) == "string" and CURIO_TRAITS[name] then
		return name
	end

	if type(trait_id) == "string" then
		for known in pairs(CURIO_TRAITS) do
			if string.find(trait_id, known, 1, true) then
				return known
			end
		end
	end

	return nil
end

-- The number the card actually prints for this roll. Game data first, since a
-- patch can retune the ranges; the transcribed ones only answer when
-- BuffTemplates cannot be read. Both round the same way, so they agree.
local function curio_shown_value(trait_name, info, interpolation)
	local ok, value = pcall(function()
		local BuffTemplates = require("scripts/settings/buff/buff_templates")
		local template = BuffTemplates and BuffTemplates[trait_name]

		if type(template) ~= "table" then
			return nil
		end

		local buffs = template.stat_buffs or template.lerped_stat_buffs
		local buff = buffs and buffs[info.buff]

		if not buff then
			return nil
		end

		local out

		if template.lerped_stat_buffs and type(buff) == "table" then
			local minimum = tonumber(buff.min)
			local maximum = tonumber(buff.max)

			if not minimum or not maximum then
				return nil
			end

			if type(buff.lerp_value_func) == "function" then
				out = tonumber(buff.lerp_value_func(minimum, maximum, interpolation))
			else
				out = minimum + (maximum - minimum) * interpolation
			end
		elseif template.class_name == "stepped_range_buff" and type(buff) == "table" then
			local count = #buff

			if count == 0 then
				return nil
			end

			local index = math.floor(1 + (count - 1) * interpolation + 0.5)

			out = tonumber(buff[math.max(1, math.min(index, count))])
		else
			out = tonumber(buff)
		end

		if not out then
			return nil
		end

		local localization_info = template.localization_info

		if localization_info and localization_info[info.buff] == "percentage" then
			out = out * 100
		end

		return math.floor(out + 0.5)
	end)

	if ok and value then
		return value
	end

	if info.flat then
		return info.flat
	end

	if info.steps then
		local count = #info.steps
		local index = math.floor(1 + (count - 1) * interpolation + 0.5)

		return info.steps[math.max(1, math.min(index, count))]
	end

	local out = info.lerp_min + (info.lerp_max - info.lerp_min) * interpolation

	return math.floor((info.percent and out * 100 or out) + 0.5)
end

-- A curio is matched on its blessing and the number that blessing SHOWS.
--
-- Not on the item level behind it: a 400 and a 430 curio that both print 20%
-- Health play identically, so empowerment is not what makes two curios
-- different. Not on perks, which reroll on demand, nor on rarity or the
-- cosmetic name, which differ freely between curios doing the identical job.
-- Keying on those made four +1 Wound curios look like four different items;
-- keying on the blessing alone went the other way and called every Stamina
-- curio the same when +3 and +2 are not. The printed number is the line
-- between those. Strict matching puts everything back.
local function curio_key(item)
	local trait = type(item.traits) == "table" and item.traits[1]

	if type(trait) ~= "table" or trait.id == nil then
		return nil
	end

	if not mod.settings.strict_match then
		local trait_name = curio_trait_name(trait.id)
		local info = trait_name and CURIO_TRAITS[trait_name]
		local value = tonumber(trait.value)

		-- An unreadable or unknown blessing stays out of the way rather than
		-- guessing a match.
		if not info or not value then
			return nil
		end

		local interpolation = math.max(0, math.min(value, 1))

		return "curio:" .. trait_name .. "=" ..
			tostring(curio_shown_value(trait_name, info, interpolation))
	end

	local rolled = {}

	collect_rolls(item.traits, rolled)
	collect_rolls(item.perks, rolled)
	table.sort(rolled)

	local parts = { "curio", tostring(item.name), tostring(item.rarity) }

	for i = 1, #rolled do
		parts[#parts + 1] = rolled[i]
	end

	return table.concat(parts, ":")
end

local function item_key(item)
	local item_type = item and item.item_type

	if item_type == MELEE_ITEM_TYPE or item_type == RANGED_ITEM_TYPE then
		return weapon_key(item)
	elseif item_type == CURIO_ITEM_TYPE then
		return curio_key(item)
	end

	return nil
end

--------------
-- SNAPSHOT --
--------------

local owned_by_key = {}
local key_by_gear_id = {}

-- Refetching is driven by these flags rather than by view transitions: the
-- backend call is only worth making when something actually changed.
local snapshot_stale = true
local fetch_in_flight = nil
local snapshot_service = nil
local snapshot_master_version = nil

-- Set once the first fetch has answered. Until then the tally is empty, which
-- is indistinguishable from "you own none of this" -- so every card, including
-- the ones in your own inventory, would read "None" for the moment between the
-- grid drawing and the reply landing.
local snapshot_ready = false

-- The character the tally was built for. The inventory is per character, so a
-- tally built for one is not merely out of date on another's cards -- it is an
-- answer to a different question, and every roll reads N/A.
--
-- Nothing else notices the switch. It happens on the character select screen,
-- where no gear moves, so not one of the gear events below fires. Loading the
-- Mourningstar invalidates the gear cache and hid this; a mod that opens the
-- inventory straight from the main menu never reaches that, and the first
-- tally -- built for whichever character the menu preselected -- stood for the
-- whole session.
local snapshot_character_id = nil

-- Counts invalidations so a reply can tell whether it is still current. A
-- purchase landing while the request is out would otherwise be erased by that
-- reply clearing the stale flag, and nothing would refetch until some
-- unrelated change came along -- the vendor case this exists for.
local invalidation_count = 0
local retry_delay = 0

invalidate_snapshot = function()
	snapshot_stale = true
	invalidation_count = invalidation_count + 1
end

-- Whose inventory the badges are about, or nil while the game cannot say.
--
-- local_player RAISES before the network connection is up: it asks for a peer
-- id that does not exist yet. mod.update runs from the first frame of boot,
-- well inside that window, so calling it there crash-looped the game on the
-- loading screen. local_player_safe returns nil for exactly that window
-- instead; the pcalls are for the day a patch takes one away, since this runs
-- every frame and must never be the thing that kills a launch.
local function current_character_id()
	local player_manager = Managers.player

	if not player_manager or not player_manager.local_player_safe then
		return nil
	end

	local ok, player = pcall(player_manager.local_player_safe, player_manager, 1)

	if not ok or not player or player.__deleted or type(player.character_id) ~= "function" then
		return nil
	end

	local found, character_id = pcall(player.character_id, player)

	return found and character_id or nil
end

-- The duplicate index needs only three native types. Unknown definitions or
-- possible item_type overrides take the ordinary native materialization path.
local function known_irrelevant81(raw, definitions)
    if type(raw) ~= "table" or getmetatable(raw) ~= nil or type(definitions) ~= "table" then return false end
    local instance = rawget(raw,"masterDataInstance")
    if type(instance) ~= "table" or getmetatable(instance) ~= nil then return false end
    local id = rawget(instance,"id")
    if type(id) ~= "string" then return false end
    local master = rawget(definitions,id)
    local kind = type(master) == "table" and rawget(master,"item_type")
    local overrides = rawget(instance,"overrides")
    return type(kind) == "string" and kind ~= MELEE_ITEM_TYPE and kind ~= RANGED_ITEM_TYPE and kind ~= CURIO_ITEM_TYPE
        and (not overrides or type(overrides) == "table" and getmetatable(overrides) == nil and rawget(overrides,"item_type") == nil)
end

local function item_key_from_raw81(raw,id)
    local item = MasterItems.get_item_instance(raw,id)
    return item_key(item)
end

local function refresh_snapshot()
	local character_id = current_character_id()

	if not character_id then
		return
	end

	-- Checked ahead of both guards below, because the states they protect are
	-- exactly the ones a switch has to break out of: a settled tally that
	-- nothing marked, and a request already in the air for the character the
	-- player just left.
	if character_id ~= snapshot_character_id then
		snapshot_character_id = character_id

		-- Dropped rather than left standing until the reply lands. A count from
		-- another character's kit is wrong, and no badge at all is the honest
		-- reading of "not answered yet" -- copies_of returns nil for it.
		table.clear(owned_by_key)
		table.clear(key_by_gear_id)
		snapshot_ready = false
		generation = generation + 1

		invalidate_snapshot()
	end

	local gear = Managers.data_service and Managers.data_service.gear
	if not gear then return end
	local version_ok, version = pcall(MasterItems.get_cached_version)
	if not version_ok or version == nil then return end
	if snapshot_service ~= gear or snapshot_master_version ~= version then
		snapshot_service = gear
		snapshot_master_version = version
		snapshot_ready = false
		table.clear(owned_by_key)
		table.clear(key_by_gear_id)
		generation = generation + 1
		invalidate_snapshot()
	end
	local inflight = fetch_in_flight
	if inflight and (inflight.service ~= gear or inflight.promise:is_canceled()) then
		perf81.cancelled = perf81.cancelled + 1
		fetch_in_flight = nil
	end
	if fetch_in_flight or not snapshot_stale then return end
	-- A cache miss would cancel/restart the service-owned backend request.
	if GameParameters and GameParameters.enable_backend_gear_cache==true
		and not gear._cached_gear_list and gear._backend_gear_promise then return end

	-- Use the native consumer-owned fetch_gear promise itself. In the native
	-- implementation cancel clears its queue without rejecting chained promises.
	-- Holding only a fetch_inventory child could otherwise strand this latch.
	local read_ok, promise = pcall(gear.fetch_gear,gear)
	if not read_ok or not promise then
		perf81.errors = perf81.errors + 1
		retry_delay = RETRY_SECONDS
		return
	end
	local token = {service=gear,character=character_id,version=version,serial=invalidation_count,promise=promise}
	fetch_in_flight = token
	perf81.requests = perf81.requests + 1
	promise:next(function(raw_items)
		perf81.responses = perf81.responses + 1
		if fetch_in_flight ~= token then perf81.stale = perf81.stale + 1;return end
		local current_ok, current_version = pcall(MasterItems.get_cached_version)
		if token.character ~= current_character_id() or token.character ~= snapshot_character_id
			or token.service ~= (Managers.data_service and Managers.data_service.gear)
			or token.serial ~= invalidation_count or not current_ok or current_version ~= token.version then
			fetch_in_flight = nil
			perf81.stale = perf81.stale + 1
			return
		end
		if type(raw_items) ~= "table" then fetch_in_flight=nil;perf81.errors=perf81.errors+1;retry_delay=RETRY_SECONDS;return end
		local clock_ok, started = pcall(Application.query_performance_counter)
		local definitions_ok, definitions = pcall(MasterItems.get_cached)
		if not definitions_ok then definitions = nil end
		-- The native inventory map is keyed by UUID, with the last eligible raw
		-- row winning. Preserve that behavior, including a non-target duplicate.
		local next_owned, next_keys = {}, {}
		for gear_id, raw in pairs(raw_items) do
			if type(raw)=="table" and (not raw.characterId or raw.characterId==token.character) then
				local id = raw.uuid or gear_id
				local old = next_keys[id]
				if old then next_owned[old]=next_owned[old]-1;if next_owned[old]==0 then next_owned[old]=nil end end
				next_keys[id]=nil
				if known_irrelevant81(raw,definitions) then perf81.filtered=perf81.filtered+1
				else
					perf81.materializations=perf81.materializations+1
					local ok,key=pcall(item_key_from_raw81,raw,id)
					if not ok then
						fetch_in_flight=nil;retry_delay=RETRY_SECONDS;perf81.errors=perf81.errors+1;return
					end
					if key then next_keys[id]=key;next_owned[key]=(next_owned[key] or 0)+1 end
				end
			end
		end
		fetch_in_flight=nil
		owned_by_key=next_owned;key_by_gear_id=next_keys
		snapshot_ready=true;snapshot_stale=false;generation=generation+1
		perf81.rebuilds=perf81.rebuilds+1
		if clock_ok then
			local ok,ms=pcall(Application.time_since_query,started)
			if ok and type(ms)=="number" and ms>=0 and ms<math.huge then
				perf81.rebuild_us=(perf81.rebuild_us or 0)+math.floor(ms*1000+0.5)
			end
		end
	end,function()
		if fetch_in_flight==token then fetch_in_flight=nil;retry_delay=RETRY_SECONDS;perf81.errors=perf81.errors+1 end
	end):catch(function()
		-- Errors inside our callback cannot clear a newer request's latch.
		if fetch_in_flight==token then
			fetch_in_flight=nil;snapshot_stale=true;retry_delay=RETRY_SECONDS;perf81.errors=perf81.errors+1
		end
	end)
end

-- The tally is built as soon as the game can answer, rather than when a shop
-- first draws its grid. Waiting for the grid meant paying a backend round trip
-- with the shop already open, so the badges arrived a moment after the cards.
-- Once the tally is current this costs a table lookup and a string compare a
-- frame -- the character has to be read every tick, since a switch announces
-- itself nowhere else.
mod.update = function(dt)
	if retry_delay > 0 then
		retry_delay = retry_delay - dt

		return
	end

	refresh_snapshot()
end

-- How many items with this roll you OWN. nil means "no answer" -- an item the
-- mod does not grade, or a tally that has not been built yet -- and draws no
-- badge at all, which is not the same as the zero a vendor offer can legitimately
-- have.
--
-- The badge answers the same question everywhere: how many of these are in your
-- inventory. An owned card counts itself, because it is one of them. A vendor
-- card does not add itself -- it is not yours yet -- so an offer you have never
-- seen before reads zero, and buying it is what makes it a one.
local function copies_of(item)
	if not snapshot_ready then
		return nil
	end

	local gear_id = item.gear_id
	local key = (gear_id and key_by_gear_id[gear_id]) or item_key(item)

	if not key then
		return nil
	end

	return owned_by_key[key] or 0
end

-----------
-- BADGE --
-----------

local scratch_color = { 255, 255, 255, 255 }

-- Base colour as chosen, optionally dimmed for the smaller counts so a shelf
-- full of x4s reads louder than a lone x2. Hue and opacity are left alone --
-- those are the player's picks, and only brightness carries the ranking.
local function badge_color(copies)
	local base = mod.settings.color

	scratch_color[1] = base[1]

	if not mod.settings.scale_color or not copies then
		scratch_color[2] = base[2]
		scratch_color[3] = base[3]
		scratch_color[4] = base[4]

		return scratch_color
	end

	local ramp = math.min(math.max((copies - 2) / 3, 0), 1)
	local brightness = 0.55 + 0.45 * ramp

	for channel = 2, 4 do
		scratch_color[channel] = math.floor(base[channel] * brightness + 0.5)
	end

	return scratch_color
end

local badge_pass = {
	pass_type = "text",
	style_id = BADGE_ID,
	value_id = BADGE_ID,
	value = "",
	style = {
		vertical_alignment = "top",
		horizontal_alignment = "right",
		text_vertical_alignment = "top",
		text_horizontal_alignment = "right",
		offset = { -10, 6, 20 },
		size = { 60, 20 },
		text_color = { 255, 250, 189, 73 },
		-- NOT machine_medium, the face the card's power number uses: Machine has
		-- no lowercase, so a lowercase "x" reaches the screen as "X" and "None"
		-- as "NONE". Proxima is the game's mixed-case UI face and keeps both.
		font_type = "proxima_nova_bold",
		font_size = 15,
		drop_shadow = true,
	},
	visibility_function = function(content, style)
		if not mod:is_enabled() then
			return false
		end

		local element = content and content.element
		local item = element and element.item

		if not item or not item.item_type then
			return false
		end

		if content.dupe_checker_generation ~= generation then
			content.dupe_checker_generation = generation

			local ok, copies = pcall(copies_of, item)

			if not ok then
				copies = nil
			end

			-- With singles marked, zero is a real answer worth printing at a
			-- vendor; without, the badge is only ever a duplicate warning.
			local minimum = mod.settings.show_singles and 0 or 2

			if copies and copies >= minimum then
				content[BADGE_ID] = copies > 0 and ("x" .. tostring(copies))
					or mod:localize("badge_none")
				content.dupe_checker_copies = copies
			else
				content[BADGE_ID] = ""
				content.dupe_checker_copies = nil
			end
		end

		return content[BADGE_ID] ~= ""
	end,
	change_function = function(content, style)
		-- Sit below whatever already occupies the top-right corner: the
		-- equipped checkmark, and the favourite marker when a mod has moved it
		-- up there (vanilla keeps favourites bottom-left).
		local y = 6

		if content.equipped then
			y = 36
		end

		if content.favorite and content.dupe_checker_favorite_top_right then
			y = y + 30
		end

		style.offset[2] = y

		-- Re-applied per frame rather than at build: styles are cloned per
		-- widget, so a colour edit would otherwise only reach cards created
		-- after it.
		local color = badge_color(content.dupe_checker_copies)
		local text_color = style.text_color

		for channel = 1, 4 do
			text_color[channel] = color[channel]
		end
	end,
}

mod:hook_require("scripts/ui/pass_templates/item_pass_templates", function(instance)
	for _, template_name in ipairs(CARD_TEMPLATES) do
		local template = instance[template_name]

		if template then
			for i, pass in ipairs(template) do
				if pass.style_id == BADGE_ID then
					table.remove(template, i)

					break
				end
			end

			template[#template + 1] = table.clone(badge_pass)
		end
	end
end)

-----------
-- HOOKS --
-----------

-- Record whether this card's favourite marker sits in the top-right corner, so
-- the badge only dodges it when it is actually in the way. Read once at build
-- from the widget's own cloned style, which detects a mod that moved the
-- marker without depending on that mod by name.
mod:hook("ViewElementGrid", "_create_entry_widget_from_config", function(func, self, ...)
	local widget, alignment_widget = func(self, ...)
	local styles = widget and widget.style
	local content = widget and widget.content

	if content and styles and styles[BADGE_ID] then
		local favorite = styles.favorite_icon

		content.dupe_checker_favorite_top_right = favorite ~= nil
			and favorite.horizontal_alignment == "right"
			and favorite.vertical_alignment == "top"
	end

	return widget, alignment_widget
end)

-- Gaining, losing or altering gear invalidates the tally wherever it happened:
-- a purchase, a sacrifice, a mission reward, an Expertise upgrade that shifts a
-- weapon onto a different stat line. Watching the gear cache catches all of
-- them without hooking each view that can cause one.
--
-- These only mark. Rebuilding is left to the tick above so that every refetch
-- goes through one path with one set of guards -- notably, so a hook firing
-- during an invalidation cannot start a request that races the one the game
-- just cancelled.
for _, event in ipairs({ "on_gear_created", "on_gear_deleted", "on_gear_updated", "on_character_deleted", "invalidate_gear_cache", "reset" }) do
	if GearService[event] then
		local reset = event == "reset"
		mod:hook_safe(GearService, event, function(service)
			if service ~= (Managers.data_service and Managers.data_service.gear) then return end
			invalidate_snapshot()
			if reset then
				if fetch_in_flight then perf81.cancelled=perf81.cancelled+1 end
				fetch_in_flight=nil;snapshot_ready=false;snapshot_service=nil;snapshot_master_version=nil
				table.clear(owned_by_key);table.clear(key_by_gear_id);generation=generation+1
			end
		end)
	end
end
