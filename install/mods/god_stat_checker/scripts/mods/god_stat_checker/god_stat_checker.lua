-- God Stat Checker
--
-- Recolours weapon item cards so a perfect roll is obvious at a glance, and
-- explains the call in the weapon detail panel.
--
-- A weapon has a "god spread" when every stat except the single lowest one sits
-- at or above the god-roll threshold (80% -- the per-stat cap the game itself
-- uses). What the low stat actually is decides the colour:
--
--   Gold   -- god spread, dumping the preferred stat for that weapon and mark.
--   Silver -- god spread, dumping a stat that is valid for a different build.
--   Bronze -- god spread, third best dump stat.
--   Faded  -- god spread, but the low roll landed somewhere unranked.
--   Black  -- not a god spread at all.
--
-- Colours are applied by wrapping Items.rarity_color, the same lever
-- red_weapons_at_home uses, so the card background, frame and gradient all follow.
-- Sharing that lever means we load AFTER it (see load_after in the .mod) and are
-- therefore the wrapper that wins. Nothing is READ from that mod any more: a
-- sixth consecration tier is recognised from the tier WORD itself and painted
-- with our own colour setting, and "finished" is decided by our own audit of
-- the game's upgrade caps -- see SIXTH TIER + FINISHED DETECTION.

local mod = get_mod("god_stat_checker")

local Items = require("scripts/utilities/items")
local InputUtils = require("scripts/managers/input/input_utils")
local WeaponTemplates = require("scripts/settings/equipment/weapon_templates/weapon_templates")

local WeaponData = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_weapon_data")
local Blueprints = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_blueprints")
local Tactical = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_tactical_descriptions")
local TacticalPL44 = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_tactical_hotfix44_pl")
local TacticalEN51 = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_tactical_hotfix51_en")
local Votes = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_votes")
local Community = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_community")
local PublishedBuilds = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_published")
local Experimental = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_experimental")
local Overrides = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_overrides")

-- Which stat's community list is open, and which configuration inside it. One at
-- a time: the panel is a column, not a tree browser.
--
-- Tied to the item it was opened on. Comparing puts a SECOND weapon panel on
-- screen, and every redraw re-presents both -- so a single shared "which stat is
-- open" was wiped by the other panel the instant it was set, and expanding did
-- nothing at all on any weapon shown alongside a comparison.
local expanded_item = nil
local expanded_stat = nil
local expanded_config = nil

-- Which page of the build list is showing, and how it is ordered. Reset whenever
-- a different stat is opened: page 3 of the last stat's list means nothing here.
local build_page = 1
local build_sort = "up"
-- The configuration list's own page, and which mark it is filtered to (nil =
-- every mark). Both reset when the expansion moves, same as the build page.
local config_page = 1
local mark_filter = nil
-- Set by anything that changes what the panel should show, consumed on the
-- next frame: the click callbacks fire from inside the grid's own widget loop,
-- and re-presenting there destroys the very widgets it is still iterating.
--
-- Declared HERE, at the top, with the rest of the state. It lived mid-file for
-- a while, below two of its writers -- which therefore assigned a global
-- nobody read, so a fresh shard or a settings change never rebuilt an open
-- panel. Fifth instance of this bug class in this file; the test suite now
-- scans for it mechanically.
local redraw_pending = false
-- Set when Blueprints.generate throws; detail rows are skipped from then on so
-- the grid never receives widget types it has no blueprint for.
local blueprints_broken = false

-- The detailed submit, when open. Everything in it is optional -- a quick vote is
-- already recorded by the time anyone opens this.
local submit_stat = nil
local submit_reasons = {}
local submit_url = nil

-- Fixed reasons, authored by us. Nothing here is user-written, so there is no
-- moderation surface and the answers aggregate into percentages.
--
-- Each is tied to the stats it can sensibly explain. Showing all six under every
-- stat was both long and mostly nonsense -- "I never sprint with this" has
-- nothing to say about Ammo. Filtering cuts the form to two or three rows and
-- makes the ones that remain worth reading.
local REASON_TAGS = {
	{ key = "reason_no_sprint", stats = { loc_stats_display_mobility_stat = true } },
	{
		key = "reason_dodge_capped",
		stats = {
			loc_stats_display_mobility_stat = true,
			loc_stats_display_defense_stat = true,
		},
	},
	{
		key = "reason_talents_carry",
		stats = {
			loc_stats_display_damage_stat = true,
			loc_stats_display_finesse_stat = true,
			loc_stats_display_crit_stat = true,
			loc_stats_display_first_target_stat = true,
			loc_glossary_term_melee_damage = true,
		},
	},
	{
		key = "reason_single_target",
		stats = {
			loc_stats_display_cleave_damage_stat = true,
			loc_stats_display_cleave_targets_stat = true,
			loc_stats_display_cleave_damage_and_targets_stat = true,
			loc_stats_display_control_stat_ranged = true,
			loc_stats_display_control_stat_melee = true,
		},
	},
	{
		key = "reason_plentiful",
		stats = {
			loc_stats_display_ammo_stat = true,
			loc_stats_display_range_stat = true,
			loc_stats_display_reload_speed_stat = true,
			loc_stats_display_stability_stat = true,
		},
	},
	-- Applies to anything: stats is nil.
	{ key = "reason_blessing_covers" },
}


-- How much of a busy weapon fits on screen before it stops being readable. The
-- counts always reflect everything; only the rows are capped.
local CONFIGS_SHOWN = 6
local BUILDS_PER_PAGE = 5

-- Stamped on every vote so old data can be weighted down after a rebalance.
local MOD_VERSION = "1.1.3"

-- How many launches will mention the opt-in features before it stops asking. If
-- someone has ignored it this many times, they have decided.

-- Assigned further down, once the panel tracking it needs exists.
local redraw_panels

---------------
-- CONSTANTS --
---------------

local WEAPON_ITEM_TYPES = {
	WEAPON_MELEE = true,
	WEAPON_RANGED = true,
}

local VERDICT_GOD = "god"
local VERDICT_GOD_ALT = "god_alt"
local VERDICT_UNRANKED = "unranked"
local VERDICT_NOT_GOD = "not_god"

-- Curios. A curio (GADGET) has EXACTLY ONE graded number: its innate trait,
-- item.traits[1] = { id, value, rarity }, where value is a 0..1 interpolation.
-- No base_stats, no five bars, no weapon_template -- none of the weapon
-- machinery applies. Perks are DELIBERATELY not graded: Hadron rerolls them
-- freely, so the community's "god curio" is the maxed primary alone.
local CURIO_ITEM_TYPE = "GADGET"

-- Curios are graded on the number the trait DISPLAYS, never on the item level
-- behind it. The trait value is a 0..1 interpolation that caps at 0.80 (item
-- level 430), but the bonus it feeds is rounded to whole percent -- so a curio
-- a point or two under 430 shows the same 21% Health as a 430 one and plays
-- identically. Grading the raw value called those "not perfect", which is a
-- distinction the game does not have. Reported by ALIEN109 on the mod page.
--
-- The four innate primaries. `max` is the displayed game maximum, verified
-- against red_weapons_at_home's TRAIT_MAX_VALUE (red_weapons_at_home.lua:25-30);
-- BetterInventory's acquisition sliders hard-cap at the same numbers. `buff`
-- names the BuffTemplates stat buff the tooltip value comes from. The
-- lerp/steps/flat fields are the fallback ranges, transcribed from the game
-- data (GiftShredder.lua:408-428), used only when BuffTemplates is unreadable:
-- health lerps 0.05..0.25, toughness 0.05..0.20, stamina steps 1..3, and
-- wounds is FLAT +1 -- the roll moves the item level, never the bonus, so a
-- low wound curio loses nothing and is cheaper to consecrate.
local CURIO_TRAITS = {
	gadget_innate_health_increase = {
		buff = "max_health_modifier",
		label = "curio_stat_health",
		max = 21,
		percent = true,
		lerp_min = 0.05,
		lerp_max = 0.25,
	},
	gadget_innate_toughness_increase = {
		buff = "toughness_bonus",
		label = "curio_stat_toughness",
		max = 17,
		percent = true,
		lerp_min = 0.05,
		lerp_max = 0.20,
	},
	gadget_stamina_increase = {
		buff = "stamina_modifier",
		label = "curio_stat_stamina",
		max = 3,
		steps = { 1, 2, 3 },
	},
	gadget_innate_max_wounds_increase = {
		buff = "extra_max_amount_of_wounds",
		label = "curio_stat_wounds",
		max = 1,
		wounds = true,
		flat = 1,
	},
}

-- Every style field an item card ever fills from the rarity colour. Some
-- blueprints use the light variant here and some the dark one, so which is which
-- gets worked out per widget rather than assumed. rarity_name and rarity_tag
-- are NOT card body: the tier name and the rarity strip are each their own
-- channel in repaint_record, so the strip can keep the item's tier colour
-- while the body wears the verdict.
local COLOUR_FIELDS = {
	{ "background_gradient", "color" },
	{ "rarity_name", "text_color" },
	{ "sub_display_name", "text_color" },
	{ "rarity_tag", "color" },
}

-- How much darker the "_dark" variant of a rarity colour is. Matches the ratio
-- the game uses between color and color_dark.
local DARKEN_FACTOR = 0.4

-- How much dimmer each ladder step below bronze gets. Deliberately NOT
-- DARKEN_FACTOR: with both at the same ratio, rank N's dark half equalled rank
-- N+1's light half exactly for every rank past bronze, and the repaint shade
-- probe (which tries lights first) then read any field seeded from the DARK
-- variant as light -- bronze and faded cards came back BRIGHTER than gold.
-- Close to it, though: each step must stay unambiguously dimmer than bronze.
local FADE_FACTOR = 0.35

-- Fallback if Items.get_max_weapon_preview() ever disappears. 0.8 -> 80%.
local FALLBACK_MAX_STAT = 80

-- The stat budget. Every roll distributes EXACTLY 380 points across the five
-- bars -- not "up to" -- with 80% the per-stat cap. Four stats at 80 therefore
-- force the fifth to 60: one stat is always dumped, and a god roll is that
-- forced 60 landing on the stat the build wants lowest. The one exception is a
-- rounding anomaly where the dump can read 61 on an otherwise perfect roll --
-- the pink tier, handled as "exceptional" rather than by loosening this number.
--
-- A constant, DELIBERATELY. An earlier version read Items.max_expertise_level()
-- on the theory that the expertise cap and the stat budget were the same
-- number. They are not: in game it returns 500, the panel said "Rated 380 of
-- 500", and every weapon in the inventory -- god rolls included -- went black,
-- because nothing can total 500. The harness stubbed that function at 380, so
-- thirteen green test files never saw what one minute in the real game showed.
-- If the budget ever moves with a patch, this number moves with it in an
-- update; a constant that is briefly stale beats a live read that is confidently
-- wrong about every item in the game.
local MAX_RATING = 380

-- Votes only get to ORDER the ladder once the bucket is a real sample. Below
-- this many votes (counted AFTER the local overlay) the curated order stands,
-- the raw counts stay visible, and the panel says it is still collecting.
local VOTE_DISPLAY_THRESHOLD = 20

---------------
-- VARIABLES --
---------------

local gold_color = { 255, 232, 180, 52 }
local gold_color_dark = { 255, 139, 108, 31 }
local silver_color = { 255, 198, 202, 190 }
local silver_color_dark = { 255, 118, 121, 114 }
local brown_color = { 255, 186, 124, 72 }
local brown_color_dark = { 255, 111, 74, 43 }
local black_color = { 255, 20, 20, 20 }
local black_color_dark = { 255, 12, 12, 12 }
-- A curio whose stat is ALWAYS at maximum -- Wounds, and only Wounds. Gold
-- means "this roll came out perfect"; a wounds curio never had a roll to come
-- out of, so it gets its own lighter yellow rather than diluting gold into
-- something every wounds curio in the game wears. Adjacent to gold on purpose:
-- it is the same good news, arrived at differently.
local curio_flat_color = { 255, 246, 228, 140 }
local curio_flat_color_dark = { 255, 147, 136, 84 }
-- The near miss: a curio ONE point off the maximum. It gets a colour of its own
-- rather than the top of the bronze ramp, because one point short is the roll
-- worth actually looking at -- close enough to keep and be glad of, close enough
-- to sting.
--
-- A FAINT yellow -- the wounds yellow's family, washed out. Deliberately NOT a
-- shade of gold, and that is the second thing tried here: anything sharing gold's
-- hue and saturation is just gold in worse lighting. 196,158,46 was hue 45 to
-- gold's 43 and saturation 0.765 to its 0.776, and in game a perfect roll and a
-- near miss were indistinguishable. Luminance separation keeps the LADDER honest
-- (a worse roll must not look better); only hue or saturation separation makes
-- two colours TELLABLE APART. They are different tests and both are needed.
--
-- 252,248,214 against the wounds 246,228,140: same hue family, saturation 0.15
-- against 0.43. Perceptual distance 113 from wounds, 134 from silver, 271 from
-- gold -- comfortably clear of everything, with wounds the nearest neighbour,
-- which is correct: these two are meant to be cousins.
--
-- NOTE what this gives up, on purpose. It is the PALEST rung, brighter than gold
-- and than wounds, so the top of the ladder is no longer a brightness ramp -- the
-- three good rungs are told apart by colour identity instead (rich gold / yellow /
-- washed-out yellow), and only the bronze rungs below still dim as the roll falls.
-- That is sound rather than backwards: in a loot grid richness reads as value, so
-- a faded near-white reads as LESS than a saturated gold even while measuring
-- brighter. Do not "fix" this by darkening it back toward gold -- that is the
-- change that failed.
local curio_near_color = { 255, 252, 248, 214 }
local curio_near_color_dark = { 255, 151, 149, 128 }
-- Above the podium entirely. Deliberately not a metal: this is not a better
-- place on the same scale, it is a weapon that should not exist.
local pink_color = { 255, 255, 92, 190 }
local pink_color_dark = { 255, 153, 44, 113 }

-- Consecration tier text colours, indexed by item.rarity (1..5). The verdict
-- paint stomps the game's own tier colouring, so "Transcendent" and "Exalted"
-- stopped being readable at a glance; these give the tier NAME its colour
-- back. User-configurable like every other palette; defaults approximate the
-- game's rarity ladder.
-- Index 6, "sainted", sits ABOVE the game's own ladder: item.rarity never
-- reaches it, so it is only ever handed out by the sixth-tier word probe (see
-- SIXTH TIER + FINISHED DETECTION) and by the max-out scheme. It is OUR
-- setting -- the deep red is a default, not a read of any other mod's colour.
local TIER_KEYS = { "profane", "redeemed", "anointed", "exalted", "transcendent",
	"sainted" }
local TIER_DEFAULTS = {
	{ 168, 168, 168 },
	{ 129, 174, 84 },
	{ 84, 148, 196 },
	{ 165, 110, 220 },
	{ 226, 156, 60 },
	{ 210, 30, 40 },
}
local tier_colors = {}

-- cache key -> verdict table, or false meaning "no verdict, don't retry"
local verdict_cache = {}
-- The cache keys on gear id AND rolled values, so a long session browsing
-- vendors accumulates entries nothing ever hits again. Counted on insert and
-- dropped wholesale past the cap -- a rebuild costs one evaluation per visible
-- card, unbounded growth costs memory for the rest of the session.
local verdict_cache_count = 0
local VERDICT_CACHE_LIMIT = 2000

-- Blueprint definitions are stateless, so one set per panel width serves every
-- weapon rather than being rebuilt on each click.
local blueprint_cache = {}

-- Layouts we have already added our entries to, and item cards we have recoloured.
-- Weak keys so anything the UI throws away is not kept alive here.
local processed_layouts = setmetatable({}, { __mode = "k" })
local coloured_widgets = setmetatable({}, { __mode = "k" })
-- Assigned further down, once its dependencies exist; declared here so the
-- settings handler above it captures the LOCAL, not a nil global.
local repaint_tracked_cards

-- Sort tier for the god-first grid ordering: larger sorts earlier. Mirrors
-- colors_for exactly -- pink above the ladder, the ladder descending, black
-- under every graded spread, and no-verdict items (unknown weapon templates,
-- below min_rarity, curios whose trait cannot be read) at the very bottom in
-- their original order. Curios grade now -- gold/silver/bronze/black off their
-- one trait -- so a curio tab ranks by grade like any weapon grid.
-- Defined in SIXTH TIER + FINISHED DETECTION further down; declared here
-- because sort_tier_of (a comparator dependency) runs above it.
local item_is_finished

local function tier_for_verdict(verdict)
	if not verdict then
		return 0
	end

	if verdict.exceptional then
		return 1000
	end

	local status = verdict.status

	if status == VERDICT_GOD or status == VERDICT_GOD_ALT
		or status == VERDICT_UNRANKED then
		-- matched_index == ladder_index for every god spread; 1 = gold. A
		-- weapon has five bars, so the index never approaches the clamp.
		return 999 - math.min(verdict.matched_index or verdict.ladder_index or 6, 900)
	end

	return 1 -- VERDICT_NOT_GOD: black, last among weapons, above no-verdict
end

-- Weak-keyed memo so a sort's n*log(n) comparator calls cost one table lookup
-- per item instead of rebuilding the verdict cache key every time (and vendor
-- items without a gear_id bypass the verdict cache entirely -- without this
-- they would re-run the full stat math per comparison). Validated against the
-- same counters the verdict cache keys on; a stale epoch drops the table.
local sort_tier_memo = setmetatable({}, { __mode = "k" })
local memo_revision, memo_generation, memo_rules = -1, -1, -1

local function sort_tier_of(item)
	if not item then
		return 0
	end

	local revision = Community.revision and Community.revision() or 0
	local generation = Votes.generation and Votes.generation() or 0
	local rules = Overrides.generation and Overrides.generation() or 0

	if revision ~= memo_revision or generation ~= memo_generation
		or rules ~= memo_rules then
		sort_tier_memo = setmetatable({}, { __mode = "k" })
		memo_revision, memo_generation, memo_rules = revision, generation, rules
	end

	local tier = sort_tier_memo[item]

	if tier == nil then
		local verdict = mod.get_verdict(item)

		tier = tier_for_verdict(verdict)

		-- TEST (sainted_sort_first): a maxed god roll outranks an unmaxed one
		-- at the SAME rung inside "God Roll Tiers". "Maxed" is OUR OWN audit
		-- of the game's upgrade caps (item_is_finished), never another mod's
		-- predicate. Half a step: above its own tier, below the next one up,
		-- so a maxed silver never overtakes an unmaxed gold. Every god spread
		-- (god/god_alt) earns it, not just rank 1 -- the option promises maxed
		-- god rolls first, and boosting gold alone left a maxed silver under
		-- an unmaxed silver. The comparator only ever compares these numbers,
		-- so a fraction is safe. The memo caches the boost; refresh_settings
		-- resets it on flag changes, and an upgrade hands the backend a fresh
		-- item table so the weak-keyed memo never serves a stale answer.
		if verdict and not verdict.exceptional
			and (verdict.status == VERDICT_GOD or verdict.status == VERDICT_GOD_ALT)
			and mod.settings.test and mod.settings.test.sainted_sort_first
			and item_is_finished(item) then
			tier = tier + 0.5
		end

		sort_tier_memo[item] = tier
	end

	return tier
end

---------------
-- UTILITIES --
---------------

local function darken_color(color, factor)
	local darkened_color = { color[1] }

	for i = 2, #color do
		darkened_color[i] = color[i] * (1 - (factor or DARKEN_FACTOR))
	end

	return darkened_color
end

-- RGB only, on purpose: the game animates the ALPHA of card fields per frame
-- (the background gradient's hover/selection fade), so a full four-component
-- compare stops recognising a field the moment it has ever been hovered --
-- after which no repaint can reach it and its colour is stuck until the view
-- is rebuilt. The colour identity lives in the RGB.
local function same_color(a, b)
	if not a or not b or #a < 4 or #b < 4 then
		return false
	end

	for i = 2, 4 do
		if a[i] ~= b[i] then
			return false
		end
	end

	return true
end

local function game_max_stat_value()
	if Items.get_max_weapon_preview then
		local max_preview = Items.get_max_weapon_preview()

		if type(max_preview) == "number" and max_preview > 0 then
			return math.floor(max_preview * 100 + 0.5)
		end
	end

	return FALLBACK_MAX_STAT
end

local function game_max_rating()
	return MAX_RATING
end

-- Colour by how good a dump stat would be, so the ranking is readable without
-- reading: gold is the pick, silver the alternate, bronze a distant third, and
-- anything that is not a recommended dump stays faded.
--
-- Lives here, above the card colouring, because the card has to use it too.
-- While it sat further down only the tier LABEL used it, and the card fell back
-- to one colour for every rank below first -- so on the eleven weapons that list
-- three dump options, a weapon dumping the third got a silver card and a bronze
-- label at the same time, for the same roll.
local function rank_colors(index)
	if index == 1 then
		return gold_color, gold_color_dark
	elseif index == 2 then
		return silver_color, silver_color_dark
	elseif index == 3 then
		return brown_color, brown_color_dark
	elseif index then
		-- Below the podium the fade CONTINUES, one dimming per step, so the
		-- whole list reads as a single ladder from gold down rather than three
		-- medals floating over a flat grey block. Derived from bronze rather
		-- than given its own setting; each step is unambiguously dimmer than
		-- the one above it. The step uses FADE_FACTOR, never DARKEN_FACTOR:
		-- every rank's light half must stay distinct from every dark half, or
		-- the repaint shade probe misreads seeded-dark fields as light.
		local faded = brown_color

		for _ = 4, math.min(index, 8) do
			faded = darken_color(faded, FADE_FACTOR)
		end

		return faded, darken_color(faded)
	end

	return nil
end

local function rank_color(index)
	local color = rank_colors(index)

	return color
end

-- The curio ladder's own colours, which are NOT the weapon ladder's. Nothing
-- here is a warning -- every curio stat is worth keeping -- but the grid still
-- has to say which roll landed well, or the grading only exists in the detail
-- panel one item at a time, and a wall of identical cards tells you nothing.
--
--   rank 1  gold           -- the perfect roll, at the displayed maximum.
--   rank 2  lighter yellow -- Wounds. Always maximum, so it is always good
--                            news, but it never had a roll to win: gold is
--                            reserved for the rolls that actually came out
--                            perfect, or every wounds curio would wear it.
--   rank 3  dark yellow    -- ONE point off the maximum. Its own colour, not the
--                            top of the bronze ramp: this is the near miss, the
--                            roll that is worth a second look, and it should not
--                            be shaded like a roll that simply came out poor.
--                            Darker than gold AND than the wounds yellow -- it
--                            is the one rung of the three that missed, so it
--                            must not outshout the two that did not.
--   rank 4+ bronze, dimmer -- two points under is bronze, and each further point
--                            down is a step dimmer.
--
-- SILVER IS SKIPPED DELIBERATELY. rank_colors(2) is silver and silver already
-- means "2nd best dump stat" everywhere else in the mod; spending it on a curio
-- rung would give one colour two unrelated meanings in one inventory.
--
-- Ranks 4+ come straight off rank_colors, which is not just convenient -- it is
-- what keeps these cards repaintable. our_palettes enumerates rank_colors(1..8)
-- so repaint_record can recognise a colour as ours and know which half of the
-- pair a field is wearing; same_color is exact channel equality, so a shade that
-- is not in that enumeration reads as nobody's, leaves `shade` nil, and the
-- field is then neither repainted nor restored. A computed gradient cannot be
-- enumerated. Discrete rungs can. The two colours that are NOT rank_colors
-- rungs -- the wounds yellow and this darker one -- are named in our_palettes by
-- hand for exactly that reason.
--
-- The bronze ramp is entered at rank_colors(3) by rank 4, so it is offset by one
-- (rank - 1) and clamped at rank_colors(5): THREE bronze shades, 186,124,72 then
-- 121,81,47 then 79,53,31. The weapon ladder runs to 8 because down there a
-- wrong dump stat is supposed to look dead -- FADE_FACTOR compounds, so rung 8
-- is 21,14,8, which is black to the eye when black_color is 20,20,20. A curio
-- must never arrive there: nothing about a curio is a warning, and the whole
-- reason there is no black curio tier is that the item is still worth keeping.
-- So the dimming stops while the shade is still unmistakably bronze.
--
-- Rolls more than four points under maximum therefore share the darkest rung.
-- That is the colour being deliberately coarse: matched_index keeps counting
-- past where the shade stops, so the SORT still separates every one of them,
-- and the badge states the exact gap in words.
local CURIO_DIMMEST_RANK = 5

local function curio_colors(rank)
	rank = rank or 1

	if rank <= 1 then
		return rank_colors(1)
	end

	if rank == 2 then
		return curio_flat_color, curio_flat_color_dark
	end

	if rank == 3 then
		return curio_near_color, curio_near_color_dark
	end

	return rank_colors(math.min(rank - 1, CURIO_DIMMEST_RANK))
end

-- The colour a verdict should paint the card, or nil to leave the card alone.
local function colors_for(verdict)
	local status = verdict and verdict.status

	-- Above every rank. A weapon carrying more than the budget allows is worth
	-- spotting from across the inventory, and which stat it dumped is a detail
	-- next to that.
	if verdict and verdict.exceptional then
		return pink_color, pink_color_dark
	end

	if status == VERDICT_GOD or status == VERDICT_GOD_ALT then
		-- Curios ride their own palette: gold for a perfect roll, a lighter yellow
		-- for always-maximum Wounds, a darker yellow for the near miss one point
		-- off, then bronze dimming step by step as the roll falls further short.
		-- Silver is skipped -- it means "2nd best dump stat" on a weapon. No
		-- curio is ever black either: there is no wrong-stat curio the way there
		-- is a wrong-dump weapon, but the card still has to show how the roll
		-- landed. See curio_colors.
		if verdict.curio then
			return curio_colors(verdict.matched_index)
		end

		-- By rank, not by status. GOD_ALT covers every option after the first,
		-- so painting it silver flatly made the third choice look like the
		-- second.
		return rank_colors(verdict.matched_index or 1)
	elseif status == VERDICT_UNRANKED and mod.settings.mark_wrong_dump then
		-- The ladder shade for wherever this dump actually sits, so the card
		-- and the panel list tell one story. rank_colors never hands back gold
		-- or silver here: an unranked dump's index starts past the options.
		return rank_colors(verdict.ladder_index or 4)
	elseif status == VERDICT_NOT_GOD and mod.settings.mark_black then
		return black_color, black_color_dark
	end

	return nil
end

-------------------------------------
-- SIXTH TIER + FINISHED DETECTION --
-------------------------------------

-- Some mods (red_weapons_at_home among them) invent a sixth consecration tier
-- above Transcendent -- but item.rarity STAYS 5 on such an item, so a palette
-- indexed straight off item.rarity would dress it as plain Transcendent and
-- erase the one highlight that tier exists to draw. That is not a cosmetic
-- tie: we wrap Items.rarity_display_name after such mods (load_after), so
-- ours is the markup that reaches the screen.
--
-- Everything here is deliberately SELF-SUFFICIENT. An earlier version asked
-- red_weapons_at_home -- its is_sainted_item predicate, its rarity_color_6_*
-- settings -- and another mod's internals are exactly the surface an update
-- moves, silently. Instead: the sixth tier is recognised from the tier WORD
-- the item actually wears, compared against the localization any such tier
-- registers (loc_item_weapon_rarity_6) -- whichever mod invented it, and nil
-- when none did. The colour is OURS, the "sainted" entry of the tier palette
-- (opt_tier_sainted_*), not a read of anyone else's configured red. And
-- "finished" is decided by our own audit of the game's upgrade caps below,
-- never by another mod's predicate.
--
-- PRECEDENCE, stated once and honoured everywhere: while the display is ON,
-- our grading owns every channel we manage -- card body, tier word, rarity
-- strip -- for any item we hold a verdict for, so another mod's sixth-tier
-- red never competes with the grade. Items with NO verdict (unknown template,
-- below min_rarity, unreadable curio trait) pass through untouched, markup
-- included. While the display is OFF -- the Ctrl+H toggle or the DMF mod
-- toggle -- every wrapper is a complete pass-through and repaints restore the
-- true originals, so whatever mod invented the tier looks exactly as if we
-- were not installed. Restoration is by DECLINING to override: nothing here
-- ever calls into, mutates, or disables another mod.

-- The sainted colour pair -- OUR palette's sixth entry. Shared by the word
-- probe and the max-out scheme so the tier channel and the scheme can never
-- disagree about what red means. Nil before the first settings refresh, which
-- every caller treats as "nothing to say".
local function sainted_pair()
	local sainted = tier_colors[6]

	return sainted, sainted and darken_color(sainted)
end

-- The sixth tier's display word, or nil when nothing installed defines one.
-- Localize answers a bracketed "<...>" marker (or the key itself) for a
-- string nobody registered, and neither may ever match a real tier word.
local function sixth_tier_word()
	local ok, word = pcall(Localize, "loc_item_weapon_rarity_6")

	if not ok or type(word) ~= "string" or word == "" then
		return nil
	end

	if string.find(word, "^<")
		or string.find(word, "loc_item_weapon_rarity_6", 1, true) then
		return nil
	end

	return word
end

-- The sainted colour pair for THIS item, or nil when its tier word is not the
-- sixth tier's. Read from the ORIGINAL rarity_display_name (the value saved
-- before our wrapper), so our own markup never feeds the comparison; inline
-- colour markup is stripped first because the mod that invented the tier
-- bakes its own {#color()} into the word.
-- Frame-scoped memo for item_is_finished, which is forward-declared up in the
-- constants block and defined below.
--
-- It cannot ride the verdict cache: consecrating a weapon or ranking up a perk
-- moves no stat bar, so the verdict key would not change and a cached answer
-- would outlive the upgrade. Within a single frame, though, nothing can be
-- upgraded -- so this is both safe and exact.
--
-- Worth having because one repaint asks up to three times for the same item
-- (the max-out scheme, the sainted probe, then the finished probe), and every
-- one of those runs two pcalled Items calls plus a walk of the perks and the
-- traits. Per card, on grids of thirty-plus.
local FINISHED_MEMO_META = { __mode = "k" }
local finished_memo = setmetatable({}, FINISHED_MEMO_META)

local function forget_finished_memo()
	finished_memo = setmetatable({}, FINISHED_MEMO_META)
end

local function sainted_tier_color(item)
	if not item then
		return nil
	end

	local word = sixth_tier_word()

	if not word then
		return nil
	end

	local original_name = Items.gsc_original_rarity_display_name
		or Items.rarity_display_name
	local ok, name = pcall(original_name, item)

	if not ok or type(name) ~= "string" then
		return nil
	end

	name = string.gsub(name, "{#[^}]*}", "")

	if name ~= word then
		return nil
	end

	-- A foreign sixth-tier claim supplies the WORD, not the judgement. Whether
	-- an item IS that tier is ours to decide for anything we grade, or a mod
	-- whose rule differs from ours paints its tier over a card we graded lower
	-- (red_weapons_at_home calls every maxed +1 Wound curio Sainted, and a
	-- wound roll is maxed at any Power). Ungraded items keep the foreign
	-- answer untouched -- we have nothing to say about those.
	if mod.get_verdict(item) and not item_is_finished(item) then
		return nil
	end

	return sainted_pair()
end

-- Transcribed caps, used only when the game's settings tables are unreadable:
-- five consecration tiers, perk/blessing ranks topping out at 4.
local FALLBACK_MAX_RARITY = 5
local FALLBACK_MAX_RANK = 4

-- The highest numeric index of a settings table. RaritySettings and
-- RankSettings are keyed by tier/rank number; computed rather than hardcoded
-- so a patch that adds a tier moves the bar by itself.
local function highest_index(map)
	local top = nil

	for key in pairs(map) do
		if type(key) == "number" and (not top or key > top) then
			top = key
		end
	end

	return top
end

-- Read once and kept: settings tables do not change mid-session, and
-- item_is_finished runs inside sort comparator memo fills and per-card paints.
local max_rarity_known = nil
local max_rank_known = nil

local function game_max_rarity()
	if not max_rarity_known then
		local ok, top = pcall(function ()
			return highest_index(require("scripts/settings/item/rarity_settings"))
		end)

		-- CLAMPED to the highest rarity an item can actually reach. The game
		-- defines a sixth rarity that consecration never produces -- it is the
		-- one red_weapons_at_home borrows loc_item_weapon_rarity_6 from -- so
		-- taking the table's top index straight would set the bar at a tier no
		-- item can hold, and nothing would ever count as fully consecrated.
		top = ok and top or FALLBACK_MAX_RARITY
		max_rarity_known = math.min(top, FALLBACK_MAX_RARITY)
	end

	return max_rarity_known
end

local function game_max_rank()
	if not max_rank_known then
		local ok, top = pcall(function ()
			return highest_index(require("scripts/settings/item/rank_settings"))
		end)

		max_rank_known = ok and top or FALLBACK_MAX_RANK
	end

	return max_rank_known
end

-- What a curio's one trait displays, and the maximum it could display.
-- Defined in the CURIO GRADING section further down, beside the buff-template
-- readers it needs; declared here because upgrades_remaining runs above it.
local curio_roll_info

-- Every route by which this item could still be improved, as a set; empty
-- means finished. The caps come from the GAME -- Items' own expertise pair,
-- the rarity/rank settings tables -- so "finished" means the same thing
-- whatever else is installed. Curios have no Empowerment path, and their
-- innate blessing is graded separately by the curio verdict (a perfect ROLL
-- is not what finished means), so only consecration and perk ranks count for
-- them.
local function upgrades_remaining(item)
	local remaining = {}
	local is_curio = item.item_type == CURIO_ITEM_TYPE

	if not is_curio then
		-- Items.expertise_level returns two values, so it has to land in a
		-- local first: tonumber(x, y) would read the second as a numeric base.
		local ok, expertise_text = pcall(Items.expertise_level, item, true)
		local current_expertise = ok and tonumber(expertise_text) or 0
		local ok_max, expertise_cap = pcall(Items.max_expertise_level)

		expertise_cap = ok_max and tonumber(expertise_cap) or nil

		if expertise_cap and current_expertise < expertise_cap then
			remaining.empowerment = true
		end
	end

	if (tonumber(item.rarity) or 0) < game_max_rarity() then
		remaining.consecration = true
	end

	local max_rank = game_max_rank()

	if is_curio then
		-- A curio is finished when its BLESSING already shows the game
		-- maximum, because that is the only part of it that can never be
		-- improved: the roll is fixed at drop and curios cannot be empowered.
		-- The DISPLAYED number decides it, not the item level behind it --
		-- see the CURIO_TRAITS note above. Wounds shows +1 at every roll, so
		-- a wounds curio has nothing left to gain here whatever its Power.
		-- Perk ranks are deliberately not part of this -- the panel tells the
		-- player Hadron rerolls perks freely, so demanding maxed perks here
		-- would call a maxed roll unfinished and contradict our own advice.
		-- An unreadable trait counts as unfinished, as it always has: we
		-- cannot see the roll, so we do not get to call it done.
		local info, _, shown = curio_roll_info(item)

		if not info or (not info.wounds and shown < info.max) then
			remaining.blessing_roll = true
		end

		return remaining
	end

	local perks = item.perks

	if type(perks) == "table" then
		for i = 1, #perks do
			local perk = perks[i]

			if type(perk) == "table"
				and (tonumber(perk.rarity) or 0) < max_rank then
				remaining.perk_ranks = true

				break
			end
		end
	end

	-- No is_curio guard: the curio arm returned above, so this is only ever
	-- reached for a weapon. The condition that used to be here read as though
	-- the check were optional when it cannot be.
	local traits = item.traits

	if type(traits) == "table" then
		for i = 1, #traits do
			local trait = traits[i]

			if type(trait) == "table"
				and (tonumber(trait.rarity) or 0) < max_rank then
				remaining.trait_ranks = true

				break
			end
		end
	end

	return remaining
end

-- FINISHED: no upgrade path remains. This is what the max-out scheme and the
-- sainted-first sort mean by "maxed". NEVER cached into a verdict:
-- consecrating or upgrading a perk moves no stat bar, so the verdict cache
-- key (gear id + rolled values) would not change and a cached copy would
-- outlive the upgrade -- callers ask at paint or sort time instead.
item_is_finished = function (item)
	if not item then
		return false
	end

	local cached = finished_memo[item]

	if cached ~= nil then
		return cached
	end

	local finished = next(upgrades_remaining(item)) == nil

	finished_memo[item] = finished

	return finished
end

-- The OPT-IN finished marking (Display group, default OFF): a fully finished
-- item -- nothing left to upgrade, by the audit above -- wears the sixth
-- tier's look on its TIER channel, whatever its roll grades. This is the one
-- signal red_weapons_at_home provides that the grading itself does not
-- ("fully built", as opposed to the max-out scheme's "finished GOD ROLL"),
-- and it works with that mod absent: our audit decides, our colour paints,
-- and nothing is ever read from or written to another mod. A TIER channel,
-- not a verdict channel -- the card body keeps its grade, so a card that
-- qualifies for both this and the max-out scheme carries one message twice,
-- never two messages. Honours the precedence policy above through its
-- callers: every one of them is already gated on the display being on and on
-- the item holding a verdict.
local function finished_sainted_pair(item)
	if not mod.settings.finished_sainted then
		return nil
	end

	if not item_is_finished(item) then
		return nil
	end

	return sainted_pair()
end

-- TEST FEATURE (maxout_scheme), from Atohmik's request on the mod page: a god
-- roll on a FINISHED weapon -- max Empowerment, top consecration tier, every
-- perk and blessing at max rank, per item_is_finished above -- wears the
-- sainted red as its CARD colour, so gold keeps meaning "best dump stat,
-- still improvable" and red means "best dump stat, finished". Only the rank-1
-- dump earns it; pink (over-budget) stays pink -- rarer than red and worth
-- keeping distinct. Returns nil whenever the scheme has nothing to say.
--
-- Curio verdicts pass through here unchanged: a gold curio (matched_index 1,
-- which already demands the maximum displayed roll) at max rarity is finished
-- the same way a maxed god-roll weapon is. Perk ranks deliberately do not
-- count for curios -- see upgrades_remaining, which explains why.
local function maxout_scheme_color(verdict, item)
	if not mod.settings.test or not mod.settings.test.maxout_scheme then
		return nil
	end

	if not verdict or verdict.status ~= VERDICT_GOD or verdict.exceptional
		or (verdict.matched_index or 1) ~= 1 then
		return nil
	end

	if not item_is_finished(item) then
		return nil
	end

	return sainted_pair()
end

-- What the tier NAME should wear: the sainted red when the item wears the
-- sixth tier's word, otherwise our consecration palette indexed by the game's
-- rarity.
local function tier_color_for(item)
	local sainted, sainted_dark = sainted_tier_color(item)

	if sainted then
		return sainted, sainted_dark
	end

	local finished, finished_dark = finished_sainted_pair(item)

	if finished then
		return finished, finished_dark
	end

	local tier = tier_colors[item and item.rarity or 0]

	return tier, tier and darken_color(tier)
end

-- The class whose inventory is being looked at, which is what decides a per-class
-- override -- not anything stored on the item itself, since shared weapons are
-- shared.
local function current_archetype_name()
	local player_manager = Managers and Managers.player

	if not player_manager then
		return nil
	end

	local success, archetype_name = pcall(function ()
		local player = player_manager:local_player(1)

		return player and player:archetype_name() or nil
	end)

	return success and archetype_name or nil
end

-- What each side of a split override must hold: three stats at the threshold
-- leave the rest of the budget for the two split bars -- 70/70 at the default
-- 80, the same shape the chainaxe's curated split declares. Scales with the
-- threshold the way required_rating does, so a relaxed slider relaxes this
-- floor with it.
-- What each half of a split override has to reach: the budget left once the
-- other three stats sit at the cap, shared between the two -- 70 each on a
-- 380 weapon capped at 80.
--
-- Derived at the CAP and then relaxed by however much the player relaxed the
-- threshold, because solving it against the threshold directly runs backwards:
-- a lower bar frees budget, so it ASKED FOR MORE the more forgiving the
-- setting got (82 at threshold 72, on a stat that stops at 80), and the split
-- quietly became unmeetable across most of the slider while the panel still
-- reported the override in force.
local function split_override_floor()
	local cap = game_max_stat_value()
	local ideal = math.floor((game_max_rating() - cap * 3) / 2)
	local relaxed_by = math.max(0, cap - mod.settings.threshold)

	return math.max(0, math.min(ideal - relaxed_by, cap))
end

-- The curated order with the guide's own pick sorted first, when the option
-- asks for it. A COPY, never a reorder of the shared data table; the named
-- fields (balanced) ride along. Weapons that declare no guide pick -- or
-- whose pick already leads -- come back unchanged.
local function guide_first_order(options)
	if not mod.settings.guide_first then
		return options
	end

	local guide_at = nil

	for i = 1, #options do
		if options[i].guide and not guide_at then
			guide_at = i
		end
	end

	if not guide_at or guide_at == 1 then
		return options
	end

	local reordered = { options[guide_at] }

	for i = 1, #options do
		if i ~= guide_at then
			reordered[#reordered + 1] = options[i]
		end
	end

	reordered.balanced = options.balanced

	return reordered
end

-- Which stats are allowed to be the low roll on this weapon, best option first.
-- A personal override outranks everything below it; after that it falls back
-- from class override to mark to family, so marks the data file does not name
-- individually still work.
local function dump_options_for(weapon_template_name, archetype_name)
	-- The player's own rule for this weapon (mark beats family, decided in the
	-- module). It replaces guide, builds and votes outright, so neither the
	-- guide-first reorder nor anything after applies on top of it.
	local personal = Overrides.options_for(weapon_template_name,
		split_override_floor())

	if personal then
		return personal
	end

	local family = string.match(weapon_template_name, "^(.-)_m%d+$")

	local by_archetype = archetype_name and WeaponData.by_archetype[archetype_name]

	if by_archetype then
		local override = by_archetype[weapon_template_name] or (family and by_archetype[family])

		if override then
			return guide_first_order(override)
		end
	end

	local curated = WeaponData.by_mark[weapon_template_name]
		or (family and WeaponData.by_family[family]) or nil

	return curated and guide_first_order(curated) or nil
end

-- Same shape as WeaponStats:get_comparing_stats(), rebuilt here so we never pay
-- for a full WeaponStats instance (which computes DPS, damage profiles, etc.)
-- on what can be a per-frame UI path.
-- Exact new-mark identity and complete native stat coverage. Unknown is not
-- a low-quality roll. Do not repair malformed or mismatched native item data.
local function new_mark_schema36(item, archetype)
    local rule = WeaponData.source_rules36 and WeaponData.source_rules36[item.weapon_template]
    if not rule then return true end
    if not rule.classes[archetype or ""] then return false end
    local template = WeaponTemplates[item.weapon_template]
    local defs = template and template.base_stats
    local stats = item.base_stats
    if type(defs) ~= "table" or type(stats) ~= "table" or #stats ~= 5 then return false end
    local native_keys, seen_display, count = {}, {}, 0
    for name, def in pairs(defs) do
        local display = type(def) == "table" and def.display_name
        if type(name) ~= "string" or not display or not rule.schema[display] or seen_display[display] then return false end
        native_keys[name] = display; seen_display[display] = true; count = count + 1
    end
    if count ~= 5 then return false end
    local seen, actual = {}, 0
    for index, stat in pairs(stats) do
        if type(index) ~= "number" or index < 1 or index > 5 or index ~= math.floor(index)
            or type(stat) ~= "table" or not native_keys[stat.name] or seen[stat.name] then return false end
        local v = stat.value
        if type(v) ~= "number" or v ~= v or v < 0 or v > 1 then return false end
        seen[stat.name] = true; actual = actual + 1
    end
    return actual == 5
end

local function get_comparing_stats(item)
	local weapon_template = WeaponTemplates[item.weapon_template]
	local weapon_base_stats = weapon_template and weapon_template.base_stats
	local item_base_stats = item.base_stats

	if not weapon_base_stats or not item_base_stats then
		return nil
	end

	local stats = {}

	for i = 1, #item_base_stats do
		local stat = item_base_stats[i]
		local stat_template = weapon_base_stats[stat.name]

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

	return stats
end

-- Keyed on the rolled stat values as well as the gear id, so spending Expertise
-- (or anything else that shifts the distribution) invalidates the entry by itself.
local function cache_key_for(item, archetype_name)
	local gear_id = item.gear_id

	-- A curio has no base_stats, so the weapon key below can never form. Its
	-- verdict is a function of the one trait (id + rolled value + rarity), so
	-- that is what the key carries -- two curios differing only in trait.value
	-- MUST miss each other's entries. Perk ids/rarities ride along because
	-- they are cheap and a Hadron reroll then invalidates by itself.
	if item.item_type == CURIO_ITEM_TYPE then
		local trait = type(item.traits) == "table" and item.traits[1]

		if not gear_id or type(trait) ~= "table" then
			return nil
		end

		local parts = { "curio", gear_id, tostring(trait.id),
			tostring(trait.value), tostring(trait.rarity), tostring(item.rarity) }
		local perks = item.perks

		if type(perks) == "table" then
			for i = 1, #perks do
				local perk = perks[i]

				if type(perk) == "table" then
					parts[#parts + 1] = tostring(perk.id) .. "@" .. tostring(perk.rarity)
				end
			end
		end

		return table.concat(parts, ":")
	end

	local item_base_stats = item.base_stats

	if not gear_id or not item_base_stats then
		return nil
	end

	local parts = { gear_id, tostring(item.weapon_template), tostring(item.rarity),
		tostring(item.baseItemLevel), archetype_name or "-",
		tostring(Community.revision and Community.revision() or 0),
		tostring(Votes.generation and Votes.generation() or 0),
		-- A changed personal override re-grades this weapon the same way a
		-- fresh shard or a new vote does: by missing every stale entry.
		tostring(Overrides.generation and Overrides.generation() or 0) }

	for i = 1, #item_base_stats do
		parts[#parts + 1] = tostring(item_base_stats[i].name) .. "=" .. tostring(item_base_stats[i].value)
	end

	return table.concat(parts, ":")
end

-- The highest previewed value ever seen for one stat of one item, keyed by gear
-- id + stat + the RAW rolled fraction that went in.
--
-- Items.preview_stats_change returns whole percents ONLY -- confirmed by dumping
-- every field it hands back: `fraction` and `value` are the same number, 0.61 and
-- 61, at every stat on every weapon. It rounds before we see it, so the real
-- value is unrecoverable. And where a stat's true potential lands on a .5 it
-- rounds that tie INCONSISTENTLY: one Quickdraw Stub Revolver's Mobility came
-- back as 61, then 60, for byte-identical inputs (same expertise 380/500, same
-- five raw fractions), flipping its card between gold and pink on its own.
--
-- A 61 reading is evidence. A 60 reading is not. Were the truth 60.0 there would
-- be no tie to get wrong and the answer would never move -- so a single 61 proves
-- the truth is at or above 60.5, and the game rounds .5 UP, which makes 61 the
-- correct number to show. A 60 reading is equally consistent with a true 60.0 and
-- a true 60.5 knocked down by float noise, so it proves nothing. Keep the
-- highest; never lower it.
--
-- This is why the fix is NOT to clamp the total back to the 380 budget. A weapon
-- really can display 80/80/80/80/61 while its raw fractions total a legal 380 --
-- that is the anomaly the pink card exists to flag (see the two over-cap tests in
-- evaluate_item). Clamping would erase real ones.
--
-- Lives OUTSIDE verdict_cache deliberately. That cache is dropped whenever a
-- shard lands or a vote changes, and every invalidation re-queries the preview
-- and re-rolls the tie -- which is exactly how one card came out gold at
-- 22:30:51 and pink at 22:30:53.
--
-- The raw fraction is in the key so this can never pin a value across a genuine
-- change to the item: a different roll is a different key. Base stats are fixed
-- at drop, so a potential has no legitimate way to fall.
--
-- KNOWN LIMIT: the first reading of a session wins until a higher one appears. A
-- card whose true value is 60.5 therefore shows gold until some re-grade happens
-- to return the 61, then settles pink for good. That is unavoidable without the
-- unrounded number -- we cannot know a tie exists until we have seen both faces
-- of it -- and it is one transition per item per session, in the safe direction:
-- toward the reading we can prove is right, never away from it.
local potential_ceiling = {}
local potential_ceiling_count = 0
local POTENTIAL_CEILING_LIMIT = 4000

-- Highest previewed fraction seen for this exact (item, stat, roll), recording
-- `previewed` when it is the highest yet. `raw` is passed in rather than read off
-- the stat table: the caller overwrites that field with the return value, and
-- depending on argument evaluation order for the key would be a trap.
local function highest_potential(item, stat_name, raw, previewed, expertise)
	local gear_id = item.gear_id

	if not gear_id then
		return previewed
	end

	-- Expertise is in the key as well as the roll. Players report that ranking a
	-- weapon up can settle a 61 back to 60, and a ceiling that outlived the
	-- upgrade would keep showing the old reading for the rest of the session.
	-- Base stats cannot change, but the expertise the preview starts FROM can, so
	-- a change there is a genuinely new question and deserves a fresh answer.
	local key = gear_id .. "|" .. tostring(item.weapon_template) .. "|" .. tostring(stat_name) .. "|" .. tostring(raw)
		.. "|" .. tostring(expertise)
	local seen = potential_ceiling[key]

	if seen then
		if seen >= previewed then
			return seen
		end

		-- The ceiling RISES on a higher reading -- that is the informative one,
		-- and forgetting to store it here would let the next call fall back.
		potential_ceiling[key] = previewed

		return previewed
	end

	-- Wholesale clear rather than an eviction policy, the same shape as
	-- verdict_cache: this table is a stabiliser, not a record of truth, and
	-- rebuilding it costs nothing but the preview calls we already make.
	if potential_ceiling_count >= POTENTIAL_CEILING_LIMIT then
		potential_ceiling = {}
		potential_ceiling_count = 0
	end

	potential_ceiling[key] = previewed
	potential_ceiling_count = potential_ceiling_count + 1

	return previewed
end

-- display_name -> whole percent, rounded the same way the item card rounds it.
local function get_stat_percentages(item,strict_inventory98)
	local strict_schema = strict_inventory98==true or WeaponData.source_rules36 and WeaponData.source_rules36[item.weapon_template]
	local stats = get_comparing_stats(item)

	if not stats then
		return nil
	end

	if mod.settings.evaluate_mode == "potential" then
		-- Items.expertise_level returns two values, so it has to land in a local
		-- first: tonumber(x, y) would read the second one as a numeric base.
		local expertise_text = Items.expertise_level(item, true)
		local current_expertise = tonumber(expertise_text)
		if strict_schema and (not current_expertise or current_expertise ~= current_expertise or current_expertise < 0 or current_expertise >= math.huge) then return nil end
		current_expertise = current_expertise or 0
		local remaining_expertise = Items.max_expertise_level() - current_expertise

		if remaining_expertise > 0 then
			local max_stats = Items.preview_stats_change(item, remaining_expertise, stats)

			if strict_schema and type(max_stats) ~= "table" then return nil end
			if max_stats then
				for i = 1, #stats do
					local max_stat = max_stats[stats[i].display_name]

					if strict_schema then
						local v = type(max_stat) == "table" and max_stat.fraction
						if type(v) ~= "number" or v ~= v or v < 0 or v > 1 then return nil end
					end
					if max_stat and max_stat.fraction then
						-- Through the ceiling, never straight from the preview:
						-- the same call returns 60 or 61 for the same stat on
						-- the same item. See potential_ceiling.
						stats[i].fraction = highest_potential(item, stats[i].name,
							stats[i].fraction, max_stat.fraction, current_expertise)
					end
				end
			end
		end
	end

	local percentages = {}
	-- Summed from the raw fractions, NOT from the rounded values above.
	--
	-- Each bar is rounded to the nearest whole percent for display, so five of
	-- them can drift up to two and a half points from the real total. Adding the
	-- rounded numbers to test a 380 would reject genuine perfect weapons that
	-- happened to round down -- exactly the false negative that gets a good
	-- weapon scrapped.
	local exact = 0

	for i = 1, #stats do
		percentages[stats[i].display_name] = math.floor(stats[i].fraction * 100 + 0.5)
		exact = exact + stats[i].fraction * 100
	end

	return percentages, exact
end

--------------------------
-- MOD SETTINGS CACHING --
--------------------------

-- Seeded with the defaults so the rarity_color wrapper is safe even if it somehow
-- runs before the settings have been read.
mod.settings = {
	mode = "all",
	card_style = "verdict_bg_tier_text",
	display_enabled = true,
	bi_tier_names_always = false,
	test = {},
	evaluate_mode = "potential",
	threshold = FALLBACK_MAX_STAT,
	mark_wrong_dump = true,
	mark_black = true,
	show_detail_panel = true,
	min_rarity = 0,
	guide_first = false,
	finished_sainted = false,
}

local function bool_setting(setting_id, default_value)
	local value = mod:get(setting_id)

	if value == nil then
		return default_value
	end

	return value
end

local function refresh_settings()
	local max_stat_value = game_max_stat_value()
	local threshold = mod:get("opt_threshold") or max_stat_value

	mod.settings.display_enabled = bool_setting("opt_display_enabled", true)
	mod.settings.evaluate_mode = mod:get("opt_evaluate_mode") or "potential"
	-- Never ask for more than the game can actually give, or nothing would ever
	-- qualify if Fatshark lowers the per-stat cap.
	mod.settings.threshold = math.min(threshold, max_stat_value)
	mod.settings.mark_wrong_dump = bool_setting("opt_mark_wrong_dump", true)
	mod.settings.mark_black = bool_setting("opt_mark_black", true)
	mod.settings.bi_tier_names_always = bool_setting("opt_bi_tier_names_always", false)
	-- OFF by default: build evidence keeps ordering the curated ladder, which
	-- is today's behaviour. On, the guide's own pick leads it -- votes past
	-- the sample bar still outrank both.
	mod.settings.guide_first = bool_setting("opt_guide_first", false)
	-- OFF by default: fully finished items (nothing left to upgrade) wear the
	-- sixth tier's word and colour on the tier channel, whatever they rolled.
	mod.settings.finished_sainted = bool_setting("opt_finished_sainted", false)

	-- The Test group: every experimental flag defaults off, and the module
	-- owns the list so adding a feature never touches this function again.
	mod.settings.test = {}

	for i = 1, #Experimental.FEATURES do
		local feature = Experimental.FEATURES[i]

		mod.settings.test[feature.key] = bool_setting(feature.setting_id, false)
	end
	mod.settings.show_detail_panel = bool_setting("opt_show_detail_panel", true)
	mod.settings.min_rarity = mod:get("opt_min_rarity") or 0

	-- Everything that reads or sends anything is off until asked for.
	mod.settings.share_votes = bool_setting("opt_share_votes", false)
	mod.settings.notify_share_off = bool_setting("opt_notify_share_off", true)

	Community.reset()

	-- One pool, no difficulty axis. There used to be three buckets per class
	-- with a dropdown, a Scoreboard II detector, and per-difficulty submit
	-- checkboxes deciding which one a vote landed in -- and at any realistic
	-- scale that machinery just split a small sample three ways and confused
	-- everyone, starting with the people who built it. Havoc wisdom holds up
	-- at lower difficulties anyway. The constant keeps every key and payload
	-- shape intact, so difficulty can return as an additive change if the data
	-- ever justifies it.
	mod.settings.mode = "all"

	gold_color = { 255, mod:get("opt_gold_red") or 232, mod:get("opt_gold_green") or 180, mod:get("opt_gold_blue") or 52 }
	gold_color_dark = darken_color(gold_color)
	silver_color = { 255, mod:get("opt_silver_red") or 198, mod:get("opt_silver_green") or 202, mod:get("opt_silver_blue") or 190 }
	silver_color_dark = darken_color(silver_color)
	brown_color = { 255, mod:get("opt_brown_red") or 186, mod:get("opt_brown_green") or 124, mod:get("opt_brown_blue") or 72 }
	brown_color_dark = darken_color(brown_color)
	curio_flat_color = { 255, mod:get("opt_curio_flat_red") or 246, mod:get("opt_curio_flat_green") or 228, mod:get("opt_curio_flat_blue") or 140 }
	curio_flat_color_dark = darken_color(curio_flat_color)
	curio_near_color = { 255, mod:get("opt_curio_nearmiss_red") or 252, mod:get("opt_curio_nearmiss_green") or 248, mod:get("opt_curio_nearmiss_blue") or 214 }
	curio_near_color_dark = darken_color(curio_near_color)
	black_color = { 255, mod:get("opt_black_red") or 20, mod:get("opt_black_green") or 20, mod:get("opt_black_blue") or 20 }
	black_color_dark = darken_color(black_color)
	pink_color = { 255, mod:get("opt_pink_red") or 255, mod:get("opt_pink_green") or 92, mod:get("opt_pink_blue") or 190 }
	pink_color_dark = darken_color(pink_color)

	for i = 1, #TIER_KEYS do
		local key = TIER_KEYS[i]
		local defaults = TIER_DEFAULTS[i]

		tier_colors[i] = { 255,
			mod:get("opt_tier_" .. key .. "_red") or defaults[1],
			mod:get("opt_tier_" .. key .. "_green") or defaults[2],
			mod:get("opt_tier_" .. key .. "_blue") or defaults[3] }
	end

	-- How the card wears its colours:
	--   verdict_bg_tier_text: verdict on the card, tier colour on the tier name
	--   verdict_all:          verdict on everything (tier palette unused)
	--   verdict_text_only:    vanilla card, verdict on the tier name -- the
	--                         game's tier colouring stays legible on the card
	--                         while the text alone carries the grade
	--   none:                 nothing recoloured; the panel still grades
	local style_value = mod:get("opt_card_style")
	local known_styles = { verdict_bg_tier_text = true, verdict_all = true,
		verdict_text_only = true, none = true }

	mod.settings.card_style = known_styles[style_value] and style_value
		or "verdict_bg_tier_text"

	verdict_cache = {}
	verdict_cache_count = 0
	-- The memo's epoch counters do not see settings changes, so this reset is
	-- what covers threshold / min_rarity / evaluate_mode moving underneath it.
	sort_tier_memo = setmetatable({}, { __mode = "k" })
end

-------------------------------
-- KEYBIND SELF-PRESERVATION --
-------------------------------

-- The three function_call keybinds this mod declares. DMF's keybind widget
-- happily accepts a bare left or right mouse button for any of them, and the
-- result is unrecoverable from inside the game: every click opens a web page
-- (or flips the display) instead of clicking, INCLUDING the clicks needed to
-- reach Mod Options and unbind it. The only escape is editing the settings
-- file by hand, which is not something a Nexus user should ever need to learn.
local GUARDED_KEYBINDS = {
	opt_toggle_keybind = true,
	opt_link_guide = true,
	opt_link_builds = true,
}

-- Local names for the two buttons that brick the UI, asked of the game's own
-- input mapping rather than guessed -- the saved setting stores local names,
-- and hardcoding them would break quietly the day the naming shifts. Empty if
-- the API moves; the guard then simply never arms, which fails safe.
local dangerous_primary = nil

local function dangerous_primary_keys()
	if not dangerous_primary then
		dangerous_primary = {}

		for _, global_name in ipairs({ "mouse_left", "mouse_right" }) do
			local ok, local_name = pcall(InputUtils.local_key_name, global_name, "mouse")

			if ok and type(local_name) == "string" then
				dangerous_primary[local_name] = true
			end
		end
	end

	return dangerous_primary
end

-- True for a bind that would eat basic UI interaction: left or right mouse as
-- the primary key with no modifier. Mouse 4/5 stay allowed -- people genuinely
-- bind those -- and so does modifier + click, which does not fire on a plain
-- press.
local function keybind_eats_the_mouse(keys)
	return type(keys) == "table" and #keys == 1
		and dangerous_primary_keys()[keys[1]] == true
end

local function drop_dangerous_keybind(setting_id)
	local keys = mod:get(setting_id)

	if not keybind_eats_the_mouse(keys) then
		return false
	end

	-- Unbind it live, not just in the saved value, or it keeps firing until the
	-- next launch. add_mod_keybind with no main key removes the binding; it is
	-- how DMF's own options menu clears one. Behind pcall because it is DMF
	-- internals -- if it ever moves, the saved value below still stops the bind
	-- coming back next session, which is the part that matters most.
	pcall(function ()
		local dmf = get_mod("DMF")

		dmf.add_mod_keybind(mod, setting_id, {})
	end)

	-- mod:set WITHOUT the notify flag: this already runs from inside
	-- on_setting_changed, and notifying again from within it is reentry. The
	-- toast below is unrelated -- that one goes to the screen, not to us.
	mod:set(setting_id, {})
	mod:notify(mod:localize("keybind_refused"))

	return true
end

mod.on_setting_changed = function (setting_id)
	if setting_id and GUARDED_KEYBINDS[setting_id] then
		drop_dangerous_keybind(setting_id)
	end

	refresh_settings()

	-- Repaint live: without this, flipping the card style (or adjusting any
	-- colour) did nothing until the cards happened to be rebuilt -- which
	-- reads as the setting being broken.
	if repaint_tracked_cards then
		pcall(repaint_tracked_cards)
	end

	redraw_pending = true
end

-- DMF's mod toggle. The colour wrappers check is_enabled() on every call, but
-- cards already on screen keep whatever they were last painted -- without
-- these, switching the mod off left our colours up until the view was rebuilt.
mod.on_disabled = function ()
	pcall(repaint_tracked_cards)

	-- Re-present open weapon panels NOW, not via redraw_pending: DMF disables
	-- the hooks before this runs, so the update hook that consumes the flag
	-- never fires again and our detail rows would sit in the panel until it
	-- was rebuilt. With the hooks already off, the rebuilt layout is vanilla.
	redraw_pending = false
	pcall(redraw_panels)
end

mod.on_enabled = function ()
	verdict_cache = {}
	verdict_cache_count = 0
	sort_tier_memo = setmetatable({}, { __mode = "k" })
	pcall(repaint_tracked_cards)
	redraw_pending = true
end

mod.on_all_mods_loaded = function ()

	-- A dangerous bind that made it into the settings file -- saved by an older
	-- version, or written while the guard was somehow not loaded -- is cleared
	-- here, before DMF has generated any keybinds from it.
	for setting_id in pairs(GUARDED_KEYBINDS) do
		drop_dangerous_keybind(setting_id)
	end

	refresh_settings()
end

----------------------
-- GOD ROLL VERDICT --
----------------------

-- A mark swap carries the whole roll -- stats, blessings, perks -- so advice
-- to swap is only honest when the sibling mark grades the SAME five bars:
-- every display stat here must exist there, name for name, five for five.
-- Seven families vary their stat lineup between marks; those are refused,
-- silently, rather than graded against bars the other mark does not have.
local function sibling_stats_match(sibling_template, percentages)
	local definition = WeaponTemplates[sibling_template]
	local base_stats = definition and definition.base_stats

	if not base_stats then
		return false
	end

	local matched = {}
	local count = 0

	for _, stat in pairs(base_stats) do
		local display_name = stat and stat.display_name

		if not display_name or percentages[display_name] == nil then
			return false
		end

		if not matched[display_name] then
			matched[display_name] = true
			count = count + 1
		end
	end

	return count == 5
end

local function evaluate_item(item, archetype_name,strict_inventory98)
	local options = dump_options_for(item.weapon_template, archetype_name)

	-- Unknown weapon: stay out of the way entirely rather than guess.
	if not options then
		return nil
	end

	local percentages, rating = get_stat_percentages(item,strict_inventory98)

	if not percentages then
		return nil
	end

	local max_rating = game_max_rating()

	rating = rating or 0

	local lowest_stat, lowest_value

	for name, value in pairs(percentages) do
		if not lowest_value or value < lowest_value then
			lowest_stat, lowest_value = name, value
		end
	end

	-- A tie for lowest is worth reporting: it is the reason a roll fails, and
	-- naming only one of them reads as if the other stat were fine.
	local tied_count = 0
	-- How many stats sit under the bar. A god spread allows exactly one, so two
	-- or more means this weapon cannot qualify however it is upgraded -- worth
	-- saying outright rather than implying a reroll would fix it.
	local below_count = 0

	for _, value in pairs(percentages) do
		if value == lowest_value then
			tied_count = tied_count + 1
		end

		if value < mod.settings.threshold then
			below_count = below_count + 1
		end
	end

	-- A god spread is every stat except the single lowest sitting at or above the
	-- threshold. A tie for lowest fails this, which is correct: two low rolls
	-- means budget was wasted somewhere it did not need to be.
	local threshold = options.source_preferred36 and game_max_stat_value() or mod.settings.threshold
	local is_god_spread = true

	for name, value in pairs(percentages) do
		if name ~= lowest_stat and value < threshold then
			is_god_spread = false

			break
		end
	end

	-- A tie for lowest fails REGARDLESS of the threshold. The loop above only
	-- catches a tied stat that also sits under the bar, so with the slider
	-- lowered, a 75/75/76/77/77 roll slipped through as god while the detail
	-- line simultaneously explained that its tie disqualified it -- and which
	-- of the tied stats got called the dump fell out of hash order.
	if tied_count > 1 then
		is_god_spread = false
	end

	-- Spent budget, not just a good shape. Four stats at the cap with a dump
	-- below 60 means points went nowhere: the same four numbers, a worse weapon,
	-- and no upgrade path to fix it.
	--
	-- SCALED to the threshold, not fixed at the game's 380. The threshold
	-- option promises "lower it to catch near-misses", and a fixed 380 broke
	-- that promise completely: a 4x75 + 60 roll passes a 75 threshold, totals
	-- 360, and a flat >= 380 check painted it black anyway -- so lowering the
	-- slider made every weapon in the game read as a failed roll. The bar here
	-- is what the threshold itself implies: four stats at your bar plus the
	-- natural dump. At the default 80 that is exactly 380, the true cap.
	--
	-- Half a point of slack. The exact total is float arithmetic over five
	-- values, and refusing a 379.9999 would be refusing a 380.
	local max_stat = game_max_stat_value()
	local required_rating = max_rating - (max_stat - threshold) * 4
	local at_rating_cap = rating >= required_rating - 0.5

	if not at_rating_cap then
		is_god_spread = false
	end

	-- Pack policy: Damage is never a dump stat. The normal threshold remains useful for
	-- near-miss scanning on the other four bars, but Damage itself must hit the game's
	-- current full stat cap (80 today). This is intentionally independent of the slider:
	-- 79% Damage, 60% Damage, etc. can never be gold/silver GodRolls.
	local damage_stat = "loc_stats_display_damage_stat"
	local damage_value = percentages[damage_stat]
	local damage_below_cap = damage_value ~= nil and damage_value < max_stat

	if damage_below_cap then
		is_god_spread = false
	end

	-- Above the cap. TWO tests, because the anomaly has two faces and each
	-- test misses one of them:
	--
	-- The RAW test (rating is the unrounded fraction sum -- see the comment in
	-- get_stat_percentages for why the god-spread maths must sum raw) catches
	-- a roll genuinely carrying more than the budget: bars shown as a flat
	-- 80/80/80/80/60 can hold most of a point more than that apiece.
	--
	-- The DISPLAYED test catches the visible anomaly the raw one cannot: five
	-- bars each rounding UP can READ over budget (80/80/80/80/61 -- the exact
	-- card pink exists to flag) while the raw fractions sum to a legal 380.0,
	-- so the raw test never fires on the very weapon whose card shows the
	-- impossible number. Summing the rounded values here does NOT reintroduce
	-- the false negative that comment warns about -- this test only ever ADDS
	-- pink on top of a roll the raw maths already passed, it never rejects one.
	--
	-- Both compare against the game's absolute budget, never the threshold-
	-- scaled bar: pink means over the GAME's cap, whatever the slider says.
	-- Costs nothing if the budget turns out to be hard capped: neither fires.
	local displayed_rating = 0

	for _, value in pairs(percentages) do
		displayed_rating = displayed_rating + value
	end

	local exceptional = rating > max_rating + 0.5
		or displayed_rating > max_rating

	local source_rule36 = WeaponData.source_rules36 and WeaponData.source_rules36[item.weapon_template]
	local strict_shape36 = true
	if source_rule36 then
		local nominal_dump = max_rating - 4 * max_stat
		strict_shape36 = tied_count == 1 and lowest_value == nominal_dump and math.abs(rating-max_rating) <= 0.5 and not exceptional
		for name, value in pairs(percentages) do
			if name ~= lowest_stat and value ~= max_stat then strict_shape36 = false end
		end
	end
	local status, matched_index = VERDICT_NOT_GOD, nil

	-- THE ladder: every stat on the weapon, ordered by the community's live
	-- vote share first, the curated guide order as the tiebreak and the
	-- no-data fallback, then how well the stat rolled. The panel renders this
	-- order, the row colours follow it, and the card takes the dump stat's
	-- position on it -- one ranking, three places it shows. Because the
	-- verdict cache keys on Community.revision(), a fresh shard re-ranks all
	-- three in realtime.
	local curated_pos = {}

	for i = 1, #options do
		curated_pos[options[i].stat] = i
	end

	-- The OVERLAID bucket, exactly what the panel prints: your unsent pick
	-- added, your last-confirmed one subtracted once the shard includes it.
	-- Ranking from the raw download instead meant your own vote moved the
	-- printed percentage but never the order or the colours -- and shifting a
	-- pick left your old contribution stuck in the old stat until a server
	-- round-trip.
	local bucket = Community.get
		and Community.get(item.weapon_template, archetype_name, "all") or nil

	if Community.with_local_vote and Votes.get then
		local your_picks, _, picked_at = Votes.get(
			item.weapon_template, archetype_name, "all")
		local confirmed, confirmed_at = Votes.confirmed(
			item.weapon_template, archetype_name, "all")

		bucket = Community.with_local_vote(
			bucket,
			Community.exported_at and Community.exported_at(item.weapon_template) or nil,
			your_picks, picked_at, confirmed, confirmed_at)
	end

	-- Below the sample bar the shares are display-only: the ladder keeps the
	-- curated order (then roll, then name) exactly as if no votes existed, and
	-- your own pick may tick and show its count but never reorder. Counted
	-- AFTER the overlay, so the twentieth voter sees their own press tip it.
	local vote_total = (bucket and tonumber(bucket.total)) or 0
	local votes_gated = vote_total < VOTE_DISPLAY_THRESHOLD

	-- A personal override outranks the vote pool outright, at any sample size:
	-- the counts stay printed, the ORDER is the player's. Same mechanism as
	-- the sample gate, so everything downstream already knows what it means.
	if options.override or options.source_preferred36 then
		votes_gated = true
	end

	local ranking = {}

	for name in pairs(percentages) do
		local share = not votes_gated and Community.share
			and Community.share(bucket, name) or nil

		ranking[#ranking + 1] = {
			stat = name,
			share = share or -1,
			curated = curated_pos[name] or 99,
			roll = percentages[name] or 0,
		}
	end

	table.sort(ranking, function (a, b)
		if a.share ~= b.share then
			return a.share > b.share
		end

		if a.curated ~= b.curated then
			return a.curated < b.curated
		end

		if a.roll ~= b.roll then
			return a.roll > b.roll
		end

		-- Total order even for identical rows, or pairs() hash order decides.
		return a.stat < b.stat
	end)

	local ranked_stats = {}
	local ladder_index = nil

	for i = 1, #ranking do
		ranked_stats[i] = ranking[i].stat

		if ranking[i].stat == lowest_stat then
			ladder_index = i
		end
	end

	if is_god_spread then
		-- Gold is dumping the ladder's number one -- which is the community's
		-- top-voted stat once votes exist, and the guide's pick until then.
		-- Anything else on the ladder with EVIDENCE behind it (votes or a
		-- curated entry) is an alternate; a dump nothing recommends and nobody
		-- votes for stays unrated.
		local entry = ranking[ladder_index]

		matched_index = ladder_index

		if ladder_index == 1 then
			status = VERDICT_GOD
		elseif entry and (entry.share >= 0 or entry.curated < 99) then
			status = VERDICT_GOD_ALT
		else
			status = VERDICT_UNRANKED
		end
	end

	-- THE CROSS-MARK CASE: the spread is god-shaped but the dump landed wrong
	-- for THIS mark -- and a mark swap carries the roll unchanged, so a sibling
	-- whose curated data WANTS this dump makes the weapon worth buying anyway.
	-- Curated data only, never votes: the shard has no per-mark share. The
	-- lowest-numbered matching mark wins; a sibling with a different stat
	-- lineup is not comparable and is refused by the guard.
	local better_mark = nil

	if is_god_spread and status ~= VERDICT_GOD then
		local family = string.match(item.weapon_template, "^(.-)_m%d+$")

		-- Only when this mark's own curated pick is NOT the dump: when it is,
		-- a sibling sharing the family data would "agree" vacuously and the
		-- advice would point at an identical mark.
		if family and options[1] and options[1].stat ~= lowest_stat then
			-- The overrides module owns this range and walks the same one.
			for n = 1, (Overrides.MAX_MARK or 4) do
				local sibling = family .. "_m" .. n

				if sibling ~= item.weapon_template and WeaponTemplates[sibling]
					and sibling_stats_match(sibling, percentages) then
					local sibling_options = dump_options_for(sibling, archetype_name)

					if sibling_options and sibling_options[1]
						and sibling_options[1].stat == lowest_stat then
						better_mark = { template = sibling }

						break
					end
				end
			end
		end
	end

	-- THE BALANCED IDEAL (Plasma, Chainaxe): some guides split two stats
	-- rather than dumping either. When the single-dump check fails but every
	-- listed stat clears its own floor and every unlisted stat clears the
	-- normal threshold, the roll IS the ideal and grades gold.
	local balanced_meta = options.balanced
	local balanced_met = false

	local balanced_near

	if not is_god_spread and not damage_below_cap
		and type(balanced_meta) == "table" and #balanced_meta > 0 then
		balanced_met = true

		local listed = {}
		local misses

		for i = 1, #balanced_meta do
			local ideal = balanced_meta[i]
			local value = ideal.stat and percentages[ideal.stat]
			local floor = ideal.min or 0

			listed[ideal.stat] = true

			if not value or value < floor - (ideal.slack or 2) then
				-- Past the leniency band the breakpoint argument is truly
				-- lost (the Plasma's 68 Thermal is a hard 8-shot line).
				balanced_met = false
				misses = nil

				break
			elseif value < floor then
				misses = misses or {}
				misses[#misses + 1] = { stat = ideal.stat, value = value,
					min = floor }
			end
		end

		if balanced_met then
			for name, value in pairs(percentages) do
				if not listed[name] and value < threshold then
					balanced_met = false
					misses = nil

					break
				end
			end
		end

		if balanced_met and misses then
			-- Inside the band but under a floor: worth buying, worth saying.
			-- Silver, not gold -- the ideal was missed, if only just.
			balanced_met = false
			balanced_near = misses
			status = VERDICT_GOD_ALT
			matched_index = 2
		elseif balanced_met then
			status = VERDICT_GOD
			matched_index = 1
		end
	end

	-- Absolute policy wins last as well, so neither a balanced ideal nor a future alternate
	-- path can accidentally promote sub-cap Damage back into a GodRoll tier.
	if damage_below_cap then
		status = VERDICT_NOT_GOD
		matched_index = nil
		better_mark = nil
		balanced_met = false
		balanced_near = nil
	end

	return {
		status = status,
		options = options,
		source_rule36 = source_rule36 ~= nil,
		strict_native_shape36 = source_rule36 and strict_shape36 or nil,
		matched_index = matched_index,
		lowest_stat = lowest_stat,
		lowest_value = lowest_value,
		tied_count = tied_count,
		below_count = below_count,
		ladder_index = ladder_index,
		-- Every stat, ladder order. The panel renders exactly this.
		ranking = ranked_stats,
		-- The CURATED entry that best explains this roll, for the note text --
		-- notes are hand-written per option and stay attached to their option
		-- whatever the ladder does.
		note_index = curated_pos[lowest_stat] or 1,
		percentages = percentages,
		-- Carried so the panel can say "the spread is right, the rating is not",
		-- which is otherwise an indistinguishable kind of failure.
		rating = rating,
		max_rating = max_rating,
		-- What this verdict actually demanded, which is max_rating only at the
		-- default threshold. The detail line quotes it so a relaxed threshold
		-- does not produce "Rated 360 of 380" beside a roll that needed 340.
		required_rating = required_rating,
		-- Only meaningful on a roll that qualified; a bad spread that happens to
		-- total high is not exceptional, it is just badly distributed.
		exceptional = exceptional and is_god_spread or false,
		spread_ok = below_count <= 1 and tied_count <= 1 and not damage_below_cap,
		damage_below_cap = damage_below_cap or nil,
		damage_value = damage_value,
		damage_required = max_stat,
		-- The sibling mark whose curated data wants this exact dump, if any.
		better_mark = better_mark,
		-- The balanced ideal this roll met, when the family declares one --
		-- or the floors it only NEARLY met, inside the leniency band.
		balanced = balanced_met or nil,
		balanced_ideal = (balanced_met or balanced_near) and balanced_meta or nil,
		balanced_near = balanced_near,
		-- What the ladder ordering was decided by: votes, or (under the sample
		-- bar) the curated order while the count shown here accumulates.
		vote_total = vote_total,
		votes_gated = votes_gated,
		-- The verdict came from the player's own rule, not the shared data.
		-- The panel says so; nothing else may read it into a payload.
		override = options.override or nil,
	}
end

-- The trait's engine name. item.traits[1].id is a MASTER ITEM id; the trait
-- name lives on that record -- the same resolution BetterInventory
-- (BetterInventory_curio_values.lua) and red_weapons_at_home use. The
-- substring fallback covers a backend that will not answer: the four names
-- are mutually non-overlapping, so a match is unambiguous.
local function curio_trait_name(trait_id)
	local ok, name = pcall(function ()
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

-- The number the game's own tooltip shows for this trait at this
-- interpolation: BuffTemplates lerp/stepped plus the percentage flag,
-- mirroring BetterInventory_curio_values.lua:28-72 and RWaH's get_trait_data
-- (red_weapons_at_home.lua:92-125). pcall'd throughout -- game data tables
-- are exactly the surface a patch moves -- and nil on any surprise, which
-- hands over to the transcribed fallback ranges.
local function curio_buff_template_value(info, trait_name, interpolation)
	local ok, value = pcall(function ()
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

	return ok and value or nil
end

-- The transcribed ranges, for when BuffTemplates is unreadable. Same shapes,
-- same rounding, so the two paths agree wherever both can answer.
local function curio_fallback_value(info, interpolation)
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

-- The one trait a curio is graded on, read once: its entry in CURIO_TRAITS,
-- the trait name, the number the game DISPLAYS for this roll, and the raw
-- 0..1 value behind it. Returns nil for a curio whose trait cannot be read or
-- is not one of the four we know -- same as an unknown weapon template, we
-- stay out of the way. Shared with upgrades_remaining, which runs far above
-- and reaches this through the forward declaration near the top of the file.
curio_roll_info = function (item)
	local trait = type(item.traits) == "table" and item.traits[1]

	if type(trait) ~= "table" then
		return nil
	end

	local value = tonumber(trait.value)

	if not value then
		return nil
	end

	local trait_name = curio_trait_name(trait.id)
	local info = trait_name and CURIO_TRAITS[trait_name]

	if not info then
		return nil
	end

	local interpolation = math.max(0, math.min(value, 1))
	local shown = curio_buff_template_value(info, trait_name, interpolation)
		or curio_fallback_value(info, interpolation)

	return info, trait_name, shown, value
end

-- The curio verdict. No curio is ever a BAD item: all four innate primaries are
-- worth holding, so there is no wrong-stat curio the way there is a wrong-dump
-- weapon, and nothing here returns VERDICT_NOT_GOD. But the roll still has a
-- quality, and the card has to show it -- an inventory where every curio looks
-- identical has no grading in it. Let shown = the displayed number, max = the
-- game maximum (21% Health / 17% Toughness / 3 Stamina / +1 Wound) and min the
-- bottom of the roll:
--
--   1 "Perfect Roll"    -- shown >= max, GOLD. At the ceiling, nothing can
--                          raise it. Item level is deliberately NOT part of
--                          this: a curio just under 430 displays the same
--                          number and plays identically, so calling it short of
--                          perfect describes nothing a player can feel.
--   2 "Always Maximum"  -- Wounds, always, in its OWN lighter yellow. The bonus
--                          is flat +1 at EVERY roll, so there is no roll to
--                          win; gold would then be worn by every wounds curio
--                          in the game and stop meaning "this one rolled
--                          perfectly". The panel explains it, and says a LOW
--                          Power wounds curio is cheaper to consecrate.
--   3+ "N Below Max"    -- one rung per displayed point below the maximum, so
--                          rank 3 is exactly one under (20% health / 16%
--                          toughness / 2 stamina) and wears silver, and the
--                          shade walks down to brown at `min`. The rungs run
--                          as deep as the stat can fall -- 3..18 for health --
--                          because matched_index is what tier_for_verdict
--                          sorts on, and three buckets could not order a grid
--                          of health curios that all sat below maximum.
--
-- Below the maximum the badge names the GAP, never a grade. Calling a 16%
-- toughness roll a "god stat" would be the mod asserting the opposite of what
-- it just measured, and the badge gets read on its own -- the honest line
-- underneath does not travel with it. The roll is still worth keeping, which is
-- what the colour says; it is simply not the perfect one, which is what the
-- word says.
--
-- min_rarity still applies -- it returns before either arm, in get_verdict --
-- but mark_black cannot reach a curio, since no arm here is VERDICT_NOT_GOD.
--
-- opt_evaluate_mode is deliberately ignored here: "potential" has no curio
-- meaning (no upgrade path; Items.preview_stats_change is weapon-only).
-- `curio = true` is what the panel and colors_for branch on.
local function evaluate_curio(item)
	local info, trait_name, shown, value = curio_roll_info(item)

	if not info then
		return nil
	end

	local status, matched_index

	-- Wounds first: shown == max at every roll, so without this arm every
	-- wounds curio would claim "Perfect Roll" and that word would stop
	-- distinguishing anything.
	if info.wounds then
		status, matched_index = VERDICT_GOD_ALT, 2
	elseif shown >= info.max then
		status, matched_index = VERDICT_GOD, 1
	else
		-- One rung per displayed point below the maximum, so rank 3 is always
		-- "one under" and the rungs keep going for as far as the stat can
		-- actually fall. The extra rungs exist for the SORT -- tier_for_verdict
		-- reads matched_index, and three buckets could not order a grid of
		-- health curios that all sat below maximum. The rung is also the badge:
		-- tier_label_and_color renders it as "N Below Max" off rank - 2, so each
		-- of these rungs names its own gap instead of borrowing a grade word it
		-- has not earned. Rank 3 -- one point off -- wears its own near-miss
		-- colour, and the bronze ramp below it stops dimming four points under
		-- (see curio_colors, which explains why it must stop short of black).
		-- The rung keeps counting past that, for the sort and for the badge.
		status = VERDICT_GOD_ALT
		matched_index = 2 + (info.max - shown)
	end

	return {
		curio = true,
		status = status,
		matched_index = matched_index,
		trait_name = trait_name,
		shown = shown,
		max = info.max,
		value = value,
		percent = info.percent or false,
		wounds = info.wounds or false,
	}
end

-- Public explicit-archetype entry point. Cross-character consumers such as
-- BetterInventory's Armoury scanner must judge a shared weapon against the
-- operative who owns that storefront, not whichever operative happens to be
-- logged in locally. Keeping the normal get_verdict wrapper below preserves
-- the existing DMF/public API while making that ownership context explicit.
mod.get_verdict_for_archetype = function (item, archetype_name,strict_inventory98)
	if not item then
		return nil
	end

	-- Above BOTH arms: min_rarity means the same thing on a curio card as on
	-- a weapon card. mark_black does NOT reach a curio any more -- no curio
	-- arm returns VERDICT_NOT_GOD -- but this gate still does, which is why it
	-- sits above them both.
	if item.rarity and item.rarity < mod.settings.min_rarity then
		return nil
	end

	-- Curios have no class-dependent dump-stat ladder, so the explicit
	-- archetype argument is intentionally ignored for this arm.
	if item.item_type == CURIO_ITEM_TYPE then
		local cache_key = cache_key_for(item)

		if cache_key then
			local cached = verdict_cache[cache_key]

			if cached ~= nil then
				return cached or nil
			end
		end

		local verdict = evaluate_curio(item)

		if cache_key then
			if verdict_cache_count >= VERDICT_CACHE_LIMIT then
				verdict_cache = {}
				verdict_cache_count = 0
			end

			verdict_cache[cache_key] = verdict or false
			verdict_cache_count = verdict_cache_count + 1
		end

		return verdict
	end

	if not WEAPON_ITEM_TYPES[item.item_type] or not item.weapon_template then
		return nil
	end
	if not new_mark_schema36(item, archetype_name) then return nil end

	local cache_key = cache_key_for(item, archetype_name)
    if cache_key and strict_inventory98==true then cache_key=cache_key.."|inventory98" end

	if cache_key then
		local cached = verdict_cache[cache_key]

		if cached ~= nil then
			return cached or nil
		end
	end

	local verdict = evaluate_item(item, archetype_name,strict_inventory98)

	if cache_key then
		if verdict_cache_count >= VERDICT_CACHE_LIMIT then
			verdict_cache = {}
			verdict_cache_count = 0
		end

		verdict_cache[cache_key] = verdict or false
		verdict_cache_count = verdict_cache_count + 1
	end

	return verdict
end

mod.get_verdict = function (item)
	return mod.get_verdict_for_archetype(item, current_archetype_name())
end

------------------
-- APPLY COLOUR --
------------------

mod:hook_require("scripts/utilities/items", function (Items)
	-- Uniquely named so we chain cleanly with other mods that wrap rarity_color
	-- (red_weapons_at_home uses Items.original_rarity_color).
	Items.gsc_original_rarity_color = Items.gsc_original_rarity_color or Items.rarity_color

	Items.rarity_color = function (item)
		local original_color, original_color_dark = Items.gsc_original_rarity_color(item)

		local style = mod.settings.card_style

		if mod:is_enabled() and mod.settings.display_enabled
			and (style == "verdict_bg_tier_text" or style == "verdict_all") then
			local verdict = mod.get_verdict(item)
			local color, color_dark = colors_for(verdict)
			local scheme, scheme_dark = maxout_scheme_color(verdict, item)

			if scheme then
				color, color_dark = scheme, scheme_dark
			end

			if color then
				return color, color_dark
			end
		end

		return original_color, original_color_dark
	end

	-- The tier NAME is fetched through its own function, and inline colour
	-- markup renders on every surface that shows it -- the inventory list, the
	-- weapon detail card, the loadout screen, curios. This is what makes the
	-- text channel work on the cards the widget-tracking can never reach: the
	-- grid hook only sees list entries, but everything asks here for the word.
	Items.gsc_original_rarity_display_name =
		Items.gsc_original_rarity_display_name or Items.rarity_display_name

	Items.rarity_display_name = function (item)
		local name = Items.gsc_original_rarity_display_name(item)

		-- Display off (Ctrl+H, or the whole mod disabled in DMF): a COMPLETE
		-- pass-through, byte for byte -- whatever another wrapper baked into
		-- the word reaches the screen exactly as if we were not installed.
		if not (mod:is_enabled() and mod.settings.display_enabled)
			or type(name) ~= "string" then
			return name
		end

		-- PRECEDENCE: while the display is on, this channel is ours for every
		-- item we can grade -- and ONLY those. An item with no verdict at all
		-- (unknown template, below min_rarity, unreadable curio trait) passes
		-- through untouched, which is what keeps another mod's sixth-tier
		-- colouring intact exactly where we have nothing to say.
		local verdict = mod.get_verdict(item)

		if not verdict then
			return name
		end

		-- The word half of the same precedence rule: a foreign sixth-tier word
		-- on an item we grade but do not consider finished would contradict the
		-- tier colour we just took back, so restore the game's own word for the
		-- item's real rarity.
		local foreign = sixth_tier_word()

		if foreign and not item_is_finished(item)
			and string.gsub(name, "{#[^}]*}", "") == foreign then
			local ok, real = pcall(Localize,
				"loc_item_weapon_rarity_" .. tostring(item.rarity or 5))

			-- Localize hands the key straight back when it knows no such
			-- string; showing "loc_item_weapon_rarity_5" on a card is worse
			-- than leaving the foreign word alone.
			if ok and type(real) == "string" and real ~= ""
				and not string.find(real, "^loc_") then
				name = real
			end
		end

		local style = mod.settings.card_style
		local color

		if style == "verdict_bg_tier_text" then
			color = tier_color_for(item)

			-- The finished marking's WORD, on the one style whose tier channel
			-- is the tier name -- and only when the item is not ALREADY wearing
			-- a sixth-tier word of its own (no double-apply over whatever mod
			-- put it there). The game's own word for tier 6 wins when anything
			-- registered one, so the word matches whatever the rest of the UI
			-- calls that tier; our own localized string stands in when nothing
			-- did.
			if finished_sainted_pair(item) and not sainted_tier_color(item) then
				local word = sixth_tier_word()

				name = word and string.gsub(word, "{#[^}]*}", "")
					or mod:localize("sainted_word")
			end
		elseif style == "verdict_all" or style == "verdict_text_only" then
			-- The max-out scheme outranks the verdict the same way it does on
			-- the card -- without it, verdict_all drew a red card under a gold
			-- tier word.
			local scheme = maxout_scheme_color(verdict, item)

			color = scheme or colors_for(verdict)
		end

		if color then
			-- Our answer WINS on this channel: strip any colour token another
			-- wrapper baked into the word first, because a token sitting
			-- closer to the text overrides everything prepended before it.
			name = string.gsub(name, "{#color%([^)]*%)}", "")

			return string.format("{#color(%d,%d,%d)}", color[2], color[3], color[4])
				.. name
		end

		return name
	end
end)

local function our_palettes()
	local lights, darks = {}, {}

	for rank = 1, 8 do
		local light, dark = rank_colors(rank)

		lights[#lights + 1] = light
		darks[#darks + 1] = dark
	end

	lights[#lights + 1] = pink_color
	darks[#darks + 1] = pink_color_dark
	lights[#lights + 1] = black_color
	darks[#darks + 1] = black_color_dark
	-- The two curio colours that are not rank_colors rungs: the Wounds yellow and
	-- the near-miss dark yellow. Every other curio rung is a rank_colors rung and so is
	-- already listed above. These have to be named here or the shade probe cannot
	-- tell such a card is wearing our paint -- which means the card is neither
	-- repainted on a re-grade nor restored when the mod is switched off.
	lights[#lights + 1] = curio_flat_color
	darks[#darks + 1] = curio_flat_color_dark
	lights[#lights + 1] = curio_near_color
	darks[#darks + 1] = curio_near_color_dark

	-- The tier text palette is ours to repaint too -- INCLUDING the sainted
	-- sixth entry, which is always present. That is what keeps a card wearing
	-- the sainted red identifiable and repaintable even after whatever mod
	-- invented the sixth tier is disabled mid-session: the colour is ours, so
	-- it never stops matching a palette.
	for i = 1, #tier_colors do
		lights[#lights + 1] = tier_colors[i]
		darks[#darks + 1] = darken_color(tier_colors[i])
	end

	return lights, darks
end

local function matches_any(color, list)
	for i = 1, #list do
		if same_color(color, list[i]) then
			return true
		end
	end

	return false
end

-- Whether BetterInventory is running -- its grid cards hide the rarity-name
-- row, which moves the tier-word colour channel onto the weapon name instead.
-- pcall because probing another mod's object is exactly the kind of surface a
-- DMF update could move.
local function better_inventory_active()
	local ok, other = pcall(get_mod, "BetterInventory")

	return ok and other ~= nil
		and (not other.is_enabled or other:is_enabled()) or false
end

-- The player's LIVE customization for an item, straight from BetterInventory's
-- own store. Restore targets must come from here, not from colours we captured
-- earlier: the player can edit or reset a custom colour while our paint covers
-- the card, and a stale capture would resurrect a colour they deleted.
local function bi_customization(item)
	local gear_id = item and item.gear_id

	if not gear_id then
		return nil
	end

	local ok, records = pcall(function ()
		local other = get_mod("BetterInventory")

		return other and other:get("custom_item_name_and_colors") or nil
	end)

	if not ok or type(records) ~= "table" then
		return nil
	end

	local record = records[gear_id]

	return type(record) == "table" and record or nil
end

local NAME_KEYS = { "text_color", "default_color", "hover_color" }

-- One record: identify each managed field by what it currently wears, then
-- dress it for the active card style. The tier NAME (rarity_name) is its own
-- channel -- it can wear the consecration tier colour while the rest of the
-- card wears the verdict, which is the default style.
local function repaint_record(record, enabled, lights, darks, original_rarity_color)
	-- Nothing below reads the verdict unless we are painting, and fetching one
	-- reaches Community.get -- which can request a shard. A restore pass (mod
	-- disabled, display off) must stay off the network.
	local verdict = enabled and mod.get_verdict(record.item) or nil
	local ours, ours_dark = colors_for(verdict)
	local scheme, scheme_dark = maxout_scheme_color(verdict, record.item)

	if scheme then
		ours, ours_dark = scheme, scheme_dark
	end
	local ok, original, original_dark = pcall(original_rarity_color, record.item)

	if not ok or not original then
		return
	end

	-- Both probes only while painting: a restore pass cannot use either answer
	-- (every channel resolves to "original" when disabled), and a toggle-off
	-- repaints a whole grid at once -- the worst moment to run a per-card
	-- verdict and upgrade audit for a result nothing reads.
	local sainted, sainted_dark

	if enabled then
		sainted, sainted_dark = sainted_tier_color(record.item)

		if not sainted then
			sainted, sainted_dark = finished_sainted_pair(record.item)
		end
	end

	-- DELIBERATELY no "on a sainted item the red is the original" override any
	-- more: `original` stays exactly what the original rarity_color answers,
	-- because that is the restore target -- and restoring means the OTHER
	-- mod's colour comes back untouched (pass-through by declining to
	-- override), never a red of ours standing in for it. Recognition does not
	-- suffer: a field wearing the other mod's paint matches `original`, and a
	-- field wearing our sainted red matches our palette.

	local style_name = mod.settings.card_style
	-- The card body (everything except the tier name and the rarity strip).
	local verdict_card = enabled
		and (style_name == "verdict_bg_tier_text" or style_name == "verdict_all")
	-- The tier name's own channel: the consecration colour, the verdict, or
	-- the original.
	local name_mode = "original"

	if enabled and style_name == "verdict_bg_tier_text" then
		name_mode = "tier"
	elseif enabled
		and (style_name == "verdict_all" or style_name == "verdict_text_only") then
		name_mode = "verdict"
	end

	-- The rarity strip carries the GRADE wherever we colour the card at all:
	-- it sits directly beside the roll it describes, so showing consecration
	-- there while the body showed the verdict just made two adjacent stripes
	-- disagree. Untouched under verdict_text_only / none, like the rest.
	local strip_mode = "original"

	if enabled and (style_name == "verdict_bg_tier_text"
		or style_name == "verdict_all") then
		strip_mode = "verdict"
	end

	-- What tier_color_for says, spelled out here so the sixth-tier word probe
	-- is asked once per card, not twice.
	local tier = sainted or tier_colors[record.item.rarity or 0]
	local tier_dark = sainted_dark or (tier and darken_color(tier))

	local bi_active = better_inventory_active()
	local bi_live = bi_active and bi_customization(record.item) or nil

	for i = 1, #COLOUR_FIELDS do
		local group, key = COLOUR_FIELDS[i][1], COLOUR_FIELDS[i][2]
		local color_table = record.style[group]
		local target = color_table and color_table[key]

		if target then
			-- Which half of a pair is this field wearing right now?
			local shade

			if same_color(target, original) or matches_any(target, lights) then
				shade = "light"
			elseif same_color(target, original_dark) or matches_any(target, darks) then
				shade = "dark"
			end

			-- A colour we cannot identify while BetterInventory runs is its
			-- customizer's paint: paint over it. The restore target is NOT
			-- remembered from here -- it is read live from BI's store at
			-- restore time, because the player can edit or reset the custom
			-- colour while our paint covers the card, and a stale capture
			-- would resurrect a colour they deleted.
			if not shade and bi_active then
				shade = "light"
			end

			if shade then
				local chosen

				-- Every channel is gated on `verdict`: an item we have nothing
				-- to say about keeps whatever it wears (custom or original),
				-- so another mod's colouring survives us exactly where we do
				-- not grade. The verdict-mode arms need no explicit gate --
				-- `ours` is already nil without one.
				if group == "rarity_name" then
					if name_mode == "tier" and tier and verdict then
						chosen = shade == "light" and tier or tier_dark
					elseif name_mode == "verdict" then
						chosen = shade == "light" and ours or ours_dark
					end
				elseif group == "rarity_tag" then
					if strip_mode == "tier" and tier and verdict then
						chosen = shade == "light" and tier or tier_dark
					elseif strip_mode == "verdict" then
						chosen = shade == "light" and ours or ours_dark
					end
				elseif verdict_card then
					chosen = shade == "light" and ours or ours_dark
				end

				-- Nothing chosen means the original shows -- and for a card
				-- the player customized in BetterInventory, the original IS
				-- their custom colour, read LIVE so edits and resets made
				-- under our paint are honoured.
				local custom

				if bi_live and (group == "background_gradient"
					or group == "rarity_tag") then
					custom = bi_live.background_color
				end

				local wanted = chosen or custom
					or (shade == "light" and original or original_dark)

				-- RGB only; the alpha is the game's animation state, not ours.
				for j = 2, #wanted do
					target[j] = wanted[j]
				end

				-- BI restores card colours from this snapshot on refresh AND
				-- when its "reset color" clears a customization. While we
				-- paint, own it so refreshes keep our colour; while restoring,
				-- hand it the VANILLA pair -- never our paint, never the
				-- custom -- so a reset always lands on a normal-looking card.
				local backup = color_table["better_inventory_original_" .. key]

				if backup then
					local sync = chosen
						or (shade == "light" and original or original_dark)

					for j = 2, 4 do
						backup[j] = sync[j]
					end
				end
			end
		end
	end

	-- BetterInventory hides the rarity-name row on its grid cards, so the tier
	-- word has nowhere to wear its colour there. When BI is running, this same
	-- channel moves onto the weapon NAME text -- the line its cards actually
	-- show. While the toggle is on, the verdict outranks everything, the
	-- player's customizer included; restoring reads the player's LIVE custom
	-- colour from BI's store (never a capture that could go stale), then BI's
	-- own pre-custom snapshot, then the colours seen at first sight. The block
	-- also runs with BI gone but paint outstanding, purely to restore it.
	local name_style = (bi_active or record.name_original) and record.style
		and record.style.display_name

	if name_style and name_style.text_color then
		-- Last-resort restore targets, captured per key on first sight.
		if not record.name_original then
			record.name_original = {}

			for k = 1, #NAME_KEYS do
				local current = name_style[NAME_KEYS[k]]

				if current then
					record.name_original[NAME_KEYS[k]] =
						{ current[1], current[2], current[3], current[4] }
				end
			end
		end

		local chosen

		if bi_active then
			-- Same gate as the card channels: only a graded item takes our
			-- colour here; the always-on compat tier below has its own,
			-- deliberately broader contract.
			if name_mode == "tier" and tier and verdict then
				chosen = tier
			elseif name_mode == "verdict" and ours then
				chosen = ours
			end
		end

		local custom_name = bi_live and bi_live.name_color

		-- "Tier name colors always on": the consecration colour stays on BI's
		-- weapon names regardless of the Ctrl+H toggle. Its place in the
		-- wanted chain keeps it BELOW the card style and BELOW the player's
		-- customizer colour; not custom_name here keeps the custom colour out
		-- of BI's snapshot sync too, so "reset color" stays truthful. Gated on
		-- mod:is_enabled() so disabling the whole mod restores everything.
		local compat_tier

		if bi_active and tier and not custom_name
			and mod:is_enabled() and mod.settings.bi_tier_names_always then
			compat_tier = tier
		end

		for k = 1, #NAME_KEYS do
			local key = NAME_KEYS[k]
			local color_table = name_style[key]
			local backup = name_style["better_inventory_original_" .. key]

			if backup then
				-- BI's snapshot held the pre-custom colour before we ever
				-- touched it; stashed so restores and BI's "reset color" can
				-- always land there.
				record.name_bi_backup = record.name_bi_backup or {}
				record.name_bi_backup[key] = record.name_bi_backup[key]
					or { backup[1], backup[2], backup[3], backup[4] }
			end

			local stash = record.name_bi_backup and record.name_bi_backup[key]
			local fallback = record.name_original
				and record.name_original[key]
			local wanted = chosen or custom_name or compat_tier
				or stash or fallback

			if color_table and wanted then
				for j = 2, 4 do
					color_table[j] = wanted[j]
				end
			end

			-- Own the snapshot while painting so BI's refresh keeps our
			-- colour; hand back the true pre-custom colour while restoring.
			if backup then
				local sync = (chosen or compat_tier) and wanted or stash

				if sync then
					for j = 2, 4 do
						backup[j] = sync[j]
					end
				end
			end
		end
	end

	-- The tier word's colour travels IN the text as {#color()} markup -- that is
	-- what reaches the detail card and loadout screens -- so repainting the
	-- style tables alone leaves the old markup baked into cards already on
	-- screen, most visibly when the mod itself is toggled off. The field holding
	-- the word is found by value, not by key: strip EVERY colour token from
	-- both sides before comparing -- the original itself can carry another
	-- wrapper's markup on a sixth-tier item -- then re-bake whatever the
	-- wrapper would say today (which, with the display off, is that original
	-- byte for byte).
	local content = record.content

	if content and Items.gsc_original_rarity_display_name then
		local plain_ok, plain = pcall(Items.gsc_original_rarity_display_name, record.item)
		local now_ok, wanted_name = pcall(Items.rarity_display_name, record.item)

		if plain_ok and now_ok
			and type(plain) == "string" and type(wanted_name) == "string" then
			local plain_word = string.gsub(plain, "{#color%([^)]*%)}", "")

			-- The finished marking can have REPLACED the word outright, so a
			-- field wearing the sixth tier's word (the game's, or our own
			-- fallback) is ours to re-bake too. Without these two extra
			-- matches, toggling the marking off left "Sainted" baked into
			-- every card already on screen.
			local sixth_word = sixth_tier_word()

			sixth_word = sixth_word and string.gsub(sixth_word, "{#[^}]*}", "")
			local fallback_word = mod:localize("sainted_word")

			for key, value in pairs(content) do
				if type(value) == "string" and value ~= wanted_name then
					local stripped = string.gsub(value, "{#color%([^)]*%)}", "")

					if stripped == plain_word or stripped == sixth_word
						or stripped == fallback_word then
						content[key] = wanted_name
					end
				end
			end
		end
	end
end

-- Item cards bake the rarity colour into their style when they are built, so
-- toggling has to reach back into the cards that are already on screen. Record
-- which style fields took our colour, and which variant of it, so both can be
-- swapped back and forth without rebuilding the grid.
local function track_widget(widget, item)
	local style = widget and widget.style

	if not style then
		return
	end

	-- Tracked UNCONDITIONALLY. The old version matched the widget's current
	-- colours against the palettes it expected at creation and stored only the
	-- fields that matched -- one unexpected value and the card got zero slots,
	-- after which no repaint could ever reach it, silently. Field identification
	-- now happens at repaint time instead, against every palette this mod can
	-- have painted.
	-- A re-tracked widget (loadout re-equip) keeps its restore memory:
	-- name_original and the BI snapshot stash are the card's true pre-paint
	-- colours, and forgetting them would make whatever we painted for the
	-- PREVIOUS item read as original.
	local previous = coloured_widgets[widget]
	local record = {
		item = item,
		style = style,
		content = widget.content,
		name_original = previous and previous.name_original,
		name_bi_backup = previous and previous.name_bi_backup,
	}

	coloured_widgets[widget] = record

	-- The wrapper paints the whole card one uniform pair at build; the tier
	-- text earns its own colour immediately, not at the next global repaint.
	pcall(function ()
		local enabled = mod:is_enabled() and mod.settings.display_enabled
		local lights, darks = our_palettes()

		repaint_record(record, enabled, lights, darks,
			Items.gsc_original_rarity_color or Items.rarity_color)
	end)
end

-- Every colour this mod can ever have written to a card: the rank ladder,
-- pink, black -- light and dark halves. A card field wearing any of these (or
-- the item's original rarity pair) is ours to repaint; anything else is the
-- game's and gets left alone.
-- Repaint every tracked card from a FRESH verdict. This is the one writer:
-- the display toggle, a local vote, a new shard and a style change all land
-- here.
repaint_tracked_cards = function ()
	local enabled = mod:is_enabled() and mod.settings.display_enabled
	local lights, darks = our_palettes()
	local original_rarity_color = Items.gsc_original_rarity_color or Items.rarity_color

	for _, record in pairs(coloured_widgets) do
		repaint_record(record, enabled, lights, darks, original_rarity_color)
	end
end

-- The name the toggle path and older call sites use.
local function apply_color_state()
	repaint_tracked_cards()
end

Community.on_data_changed = function ()
	verdict_cache = {}
	verdict_cache_count = 0
	redraw_pending = true
	pcall(repaint_tracked_cards)
end

-- A changed personal override re-grades that weapon everywhere. The verdict
-- cache and the sort memo both key on Overrides.generation(), so stale
-- entries simply stop being hit; the cards and any open panel just need the
-- push.
Overrides.on_changed = function ()
	redraw_pending = true
	pcall(repaint_tracked_cards)
end

---------------------------------
-- "GOD ROLL TIERS" SORT OPTION --
---------------------------------

-- Owner views whose sort button gets the option. _element_view_id is
-- "<view_name or __class_name>_<reference_name>", so both spellings are listed
-- and matched as prefixes. Brunt's buy-blind offers carry no rolled stats
-- (every verdict is nil), and the SACRIFICE / Hadron pickers are deliberately
-- absent: floating god rolls to the top of a sacrifice list is how someone
-- feeds Hadron their best weapon.
--
-- KNOWN LEAK: mods that reuse these view classes inherit the option. The
-- GlobalStore mod runs its cosmetic shop through CreditsVendorView, so its
-- grids match the "credits_vendor_view" prefix and offer God Roll Tiers over
-- items that can never have a verdict (harmless: everything ties at tier 0
-- and keeps its original order). The views only differ by
-- _optional_store_service, which lives on the VIEW -- the grid this hook sees
-- carries no reference back to it, so there is no clean signal to gate on.
local SORTABLE_GRID_OWNERS = {
	"inventory_weapons_view", "InventoryWeaponsView",
	"credits_vendor_view", "CreditsVendorView", -- Armoury Exchange (rolled stock)
	"marks_vendor_view", "MarksVendorView", -- Sire Melk's Requisitorium
}

local function grid_is_sortable(grid)
	local id = grid and grid._element_view_id

	if type(id) ~= "string" then
		return false
	end

	for i = 1, #SORTABLE_GRID_OWNERS do
		if string.find(id, SORTABLE_GRID_OWNERS[i], 1, true) == 1 then
			return true
		end
	end

	return false
end

-- The "God Roll Tiers" comparator. Picking the option from the sort button is
-- its own opt-in -- the same way the game's own sorts work -- so it ignores
-- the Ctrl+H view toggle and every setting. Ties among GRADED items break by
-- item level then gear id, so the order is total and never crashes table.sort.
local function compare_named_tiers(a, b)
	local a_item = a and (a.real_item or a.item)
	local b_item = b and (b.real_item or b.item)
	local a_tier = sort_tier_of(a_item)
	local b_tier = sort_tier_of(b_item)

	if a_tier ~= b_tier then
		return a_tier > b_tier
	end

	-- Neither side has a verdict (unknown templates, below min_rarity, Brunt's
	-- blind offers -- curios grade now and rank above this band): hold the
	-- grid's original order instead of inventing one from item level -- an
	-- all-tier-0 list must come out looking untouched. The stamp is laid down
	-- by the present_grid_layout hook when an entry is first shown.
	if a_tier == 0 then
		local a_pos = a and a.__gsc_sort_index
		local b_pos = b and b.__gsc_sort_index

		if a_pos and b_pos then
			if a_pos ~= b_pos then
				return a_pos < b_pos
			end
		elseif a_pos or b_pos then
			-- One has been shown before and one has not: shown first, so the
			-- order stays total whatever mix reaches a sort.
			return a_pos ~= nil
		end

		-- No stamps to hold on to. The FIRST sort of a fresh grid runs before
		-- the first present lays stamps down -- the view sorts its fetched
		-- layout and only then hands it over -- and answering "equal" for
		-- every unstamped pair let table.sort PERMUTE the run: the curio tab
		-- came out shuffled whenever God Roll Tiers was already active. Fall
		-- through to the level/gear-id order below instead: deterministic,
		-- and the stamps laid at present freeze whatever this pass produced.
	end

	local a_level = a_item and tonumber(a_item.item_level) or 0
	local b_level = b_item and tonumber(b_item.item_level) or 0

	if a_level ~= b_level then
		return a_level > b_level
	end

	local a_id = a_item and tostring(a_item.gear_id or "") or ""
	local b_id = b_item and tostring(b_item.gear_id or "") or ""

	return a_id < b_id
end

local function add_named_sort_option(options)
	if type(options) ~= "table" then
		return
	end

	for i = 1, #options do
		if options[i] and options[i].__gsc_named_option then
			return
		end
	end

	options[#options + 1] = {
		__gsc_named_option = true,
		-- Pre-localized, the same shape ItemSorting uses: the sort button
		-- renders display_name raw.
		display_name = mod:localize("sort_god_roll_tiers"),
		sort_function = compare_named_tiers,
	}
end

-- Appended BEFORE func so the game's saved-index restore sees the full list.
-- Every source of sort options funnels through setup_sort_button -- vanilla,
-- ItemSorting's rebuilt list, BetterInventory's decorated one -- which is what
-- makes one append serve all three regardless of load order. Unconditional and
-- setting-free on purpose: the sort list is the vanilla game's own opt-in
-- surface, and one extra entry in the cycle costs a click.
mod:hook("ViewElementGrid", "setup_sort_button", function (func, self, options, sort_callback, start_index)
	if grid_is_sortable(self) then
		pcall(add_named_sort_option, options)

		-- A new grid can mean a new character; the memo keys on item tables
		-- that outlive an archetype switch, so start it fresh.
		sort_tier_memo = setmetatable({}, { __mode = "k" })
	end

	local grid = func(self, options, sort_callback, start_index)

	-- TEST (auto_god_sort): open grids already sorted by God Roll Tiers. After
	-- func so the game's own saved-sort restore has run and simply loses.
	if grid_is_sortable(self) and mod.settings.test
		and mod.settings.test.auto_god_sort then
		pcall(function ()
			for i = 1, #options do
				if options[i].__gsc_named_option then
					if self._active_sort_index ~= i and self.trigger_sort_index then
						-- trigger_sort_index writes the choice into
						-- account_data.selected_sort_options and queues a
						-- save -- which would permanently overwrite the sort
						-- the player picked for themselves. Put their saved
						-- index back afterwards: the grid stays on God Roll
						-- Tiers for this session, the file keeps their own.
						local saved_options
						local saved_index

						if Managers and Managers.save then
							local ok, account_data = pcall(function ()
								return Managers.save:account_data()
							end)

							saved_options = ok and account_data
								and account_data.selected_sort_options or nil
							saved_index = saved_options
								and saved_options[self._element_view_id]
						end

						self:trigger_sort_index(i)

						if saved_options then
							saved_options[self._element_view_id] = saved_index
						end
					end

					break
				end
			end
		end)
	end

	return grid
end)

mod:hook("ViewElementGrid", "_create_entry_widget_from_config", function (func, self, config, suffix, callback_name, secondary_callback_name, double_click_callback_name)
	local widget, alignment_widget = func(
		self, config, suffix, callback_name, secondary_callback_name, double_click_callback_name
	)

	local content = widget and widget.content
	local item = content and content.element and content.element.item

	if item then
		pcall(track_widget, widget, item)
	end

	return widget, alignment_widget
end)

-- The loadout overview (InventoryView's Primary/Secondary/Curios cards) builds
-- its widgets outside any ViewElementGrid, so the hook above never sees them.
-- Swept from the view's update instead: a handful of widgets, and one weak
-- -table lookup skips the ones already tracked. Comparing record.item catches
-- re-equips, which swap the element's item without rebuilding the widget.
mod:hook("InventoryView", "update", function (func, self, ...)
	local widgets = self._loadout_widgets

	if widgets then
		for i = 1, #widgets do
			local widget = widgets[i]
			local element = widget and widget.content and widget.content.element
			local item = element and (element.real_item or element.item)

			if item then
				local record = coloured_widgets[widget]

				if not record or record.item ~= item then
					pcall(track_widget, widget, item)
				end
			end
		end
	end

	return func(self, ...)
end)

-----------------------------
-- EXPLAIN IN DETAIL PANEL --
-----------------------------

local function stat_display_name(stat_key)
	local localized = Localize(stat_key)

	-- Localize hands back "<key>" when the key is missing.
	if not localized or localized == "" or string.find(localized, "^<") then
		return stat_key
	end

	-- Stat names come back carrying their own colour markup. Left in place it
	-- wins over whatever colour the row sets, so every rank renders identically
	-- and inline colouring elsewhere silently does nothing.
	return (string.gsub(localized, "{#[^}]*}", ""))
end

-- The name of a mark, from the game's own per-template localization:
-- Localize("loc_weapon_mark_<template>") is "Mk II", "Mk X", and so on.
-- The template suffix digits are a DIFFERENT numbering -- _m1 can be
-- Mk II -- which is why showing them was wrong, not merely plain. A
-- missing key comes back as the bracketed key itself or empty, so both
-- are treated as absent; second try is fishing the "Mk ..." out of the
-- weapon's display name, and the digits are the honest last resort.
-- File scope: the mark filter and the cross-mark advice line both need it.
local function mark_label(weapon_template, digits)
	if not digits then
		return mod:localize("marks_all")
	end

	local family = string.match(weapon_template, "^(.-)_m%d+$")
		or weapon_template
	local tpl = digits == "0" and family or (family .. "_m" .. digits)

	local key = "loc_weapon_mark_" .. tpl
	local localization = Managers and Managers.localization
	local exists = WeaponTemplates[tpl] and localization
		and type(localization.exists) == "function" and localization:exists(key)
	local ok, named
	if exists == true then ok, named = pcall(Localize, key) end

	if ok and type(named) == "string" and named ~= ""
		and not string.find(named, "loc_weapon_mark", 1, true)
		and not string.find(named, "unlocalized", 1, true) then
		return named
	end

	local def = WeaponTemplates[tpl]
	local ok2, localized = pcall(function ()
		local key = def and def.display_name
		if type(key) == "string" and localization and type(localization.exists) == "function"
			and localization:exists(key) then return Localize(key) end
	end)
	local mark = ok2 and type(localized) == "string"
		and string.match(localized, "[Mm][Kk]%s*[IVXLCivxlc]+")

	return mark or (mod:localize("marks_prefix") .. digits)
end

-- What the player SEES a template called: the lore family name off the master
-- item ("Infantry Autogun") and the mark word ("Mk V"). Both may be nil -- the
-- item database is not loaded before the inventory has been opened once, and a
-- minion template has no player item at all.
--
-- Lives here rather than in the overrides module because it is the same game
-- lookup mark_label already does, and because a chat command must not be the
-- thing that decides how a weapon is named. Callers get names or nothing;
-- nothing means "fall back to the template id", never an error.
mod.weapon_names = function (weapon_template_name)
	if type(weapon_template_name) ~= "string" then
		return nil, nil
	end

	local digits = string.match(weapon_template_name, "_m(%d+)$")
	local ok_mark, mark = pcall(mark_label, weapon_template_name, digits)

	-- The path the game itself walks (Items.weapon_skin_requirement_text): a
	-- template name is a melee item or a ranged one, and only one of the two
	-- exists.
	local ok_family, family = pcall(function ()
		local MasterItems = require("scripts/backend/master_items")
		local base = "content/items/weapons/player/"

		for _, path in ipairs({ base .. "melee/" .. weapon_template_name,
				base .. "ranged/" .. weapon_template_name }) do
			local master = MasterItems.get_item and MasterItems.get_item(path)
			local named = master and Items.weapon_lore_family_name(master)

			-- "n/a" is what the game answers with when an item carries no
			-- family name, and a missing loc key comes back bracketed.
			if type(named) == "string" and named ~= "" and named ~= "n/a"
				and not string.find(named, "^<") then
				-- Names carry their own colour markup, and this one goes into
				-- chat lines and gets matched against what a player types.
				return (string.gsub(named, "{#[^}]*}", ""))
			end
		end

		return nil
	end)

	return ok_family and family or nil, ok_mark and digits and mark or nil
end

-- Voting with sharing off still records the vote -- it drives your tick and your
-- own share -- but nothing leaves the machine. Say so, once, because a vote that
-- silently goes nowhere is worse than one that explains itself.

local function mention_sharing_is_off()
	-- EVERY press, not once per session. The once-latch meant the second vote
	-- of a session just silently did nothing, which reads as a broken button.
	-- The setting below is the mute for anyone who finds it noisy.
	if not mod.settings.notify_share_off then
		return
	end

	mod:notify(mod:localize("share_off_notice"))
end

-- Clicking a stat row records your vote for it. Clicking the row you already
-- voted for clears it, so the same gesture is both vote and undo.
mod.on_vote_pressed = function (element)
	if not element or not element.stat or not element.template then
		return
	end

	-- Declined outright rather than stored. A vote is a statement to the
	-- community; recorded where nobody will ever read it, it is just a file on
	-- your disk saying something you never said to anyone.
	if not mod.settings.share_votes then
		mention_sharing_is_off()

		return
	end

	local stats = Votes.toggle(
		element.template, element.archetype, element.mode, element.stat, true)

	-- The generation bump above made every cached verdict stale; the open
	-- panel rebuilds via redraw_pending below, and the CARDS repaint here --
	-- your own vote moves the order, the shades and the card, immediately.
	pcall(repaint_tracked_cards)

	if #stats > 0 then
		-- The whole SET, never the change. Replaying an "add" would double a
		-- pick; replaying a set is a no-op, which is what makes the retry on the
		-- next launch safe.
		Community.queue({
			install_id = Votes.install_id(),
			weapon = element.template,
			archetype = element.archetype,
			mode = element.mode,
			stats = stats,
			-- Captured from the weapon rather than typed. A vote cast on a god
			-- roll already says what it was running; asking people to fill a form
			-- for it would mean almost nobody ever did.
			blessings = element.blessings,
			perks = element.perks,
			mod_version = MOD_VERSION,
		})
	else
		-- Cleared. Take the rows back rather than leaving opinions on the server
		-- that their owner has withdrawn.
		Community.queue_withdrawal(
			Votes.install_id(), element.template, element.archetype, element.mode)
	end

	-- A full rebuild, not a tick repointed in place. A vote changes the share
	-- percentages and the counts under every stat, not just its own mark, and
	-- updating the mark alone left the numbers stale -- which reads as the vote
	-- not registering at all. Correctness over the flash.
	redraw_pending = true
end

-- Opening a stat's community list closes whatever else was open, so the panel
-- never grows into a wall.
mod.on_expand_pressed = function (element)
	if not element or not element.stat then
		return
	end


	-- Toggling only counts as a toggle on the same item; expanding the same stat
	-- on a different weapon is opening it there, not closing it here.
	local same = expanded_item == element.item_id and expanded_stat == element.stat

	expanded_stat = (not same) and element.stat or nil
	expanded_item = (not same) and element.item_id or nil
	expanded_config = nil
	build_page = 1
	config_page = 1
	mark_filter = nil
	-- The submit form too: it is keyed by stat name, and two different weapons
	-- often share a dump stat -- without this, opening weapon B found weapon A's
	-- form already open, pre-filled with A's reasons and A's build link, one
	-- press away from being filed against B.
	submit_stat = nil
	submit_reasons = {}
	submit_url = nil
	redraw_pending = true
end

-- Blessings and perks are read off the weapon in front of you rather than asked
-- for. Confirming beats typing, and it is the field most likely to explain why a
-- dump stat differs between builds.
local function gear_names(list, limit)
	local names = {}

	if type(list) ~= "table" then
		return names
	end

	local MasterItems = require("scripts/backend/master_items")

	for i = 1, math.min(#list, limit) do
		local entry = list[i]
		local success, name = pcall(function ()
			local master = entry.id and MasterItems.get_item(entry.id)

			if not master then
				return nil
			end

			local display = Items.display_name(master)

			-- Blessings have a name; perks do not, and Items.display_name hands
			-- back the "<unlocalized>" marker for them. Fall back to the trait
			-- description, which is the "+25% Damage vs Unyielding" text.
			if not display or display == "" or string.find(display, "unlocalized", 1, true) then
				display = Items.trait_description(master, entry.rarity, entry.value)
			end

			return display
		end)

		if success and type(name) == "string" and name ~= ""
			and not string.find(name, "unlocalized", 1, true) then
			names[#names + 1] = (string.gsub(name, "{#[^}]*}", ""))
		end
	end

	return names
end

mod.on_submit_open = function (element)
	if submit_stat == element.stat then
		submit_stat = nil
	else
		submit_stat = element.stat
		submit_reasons = {}
		submit_url = nil

		-- Reopen with whatever was saved last time FOR THIS STAT, so this edits
		-- rather than starting blank and silently replacing it.
		local saved = Votes.get_detail(element.template, element.archetype, element.stat)

		if saved then
			for i = 1, #(saved.reasons or {}) do
				submit_reasons[saved.reasons[i]] = true
			end

			submit_url = saved.url
		end
	end

	redraw_pending = true
end

mod.on_submit_toggle_reason = function (element)
	submit_reasons[element.value] = not submit_reasons[element.value] or nil
	redraw_pending = true
end

-- The engine exposes no clipboard read, so this only works where one exists.
local function clipboard_available()
	local success, getter = pcall(function ()
		return rawget(_G, "Clipboard") and Clipboard.get or nil
	end)

	return success and getter ~= nil
end

-- Paste rather than type. Typing a build URL in-game is miserable, and the
-- clipboard is where it already is after copying it from the browser.
mod.on_submit_paste = function ()
	if not clipboard_available() then
		submit_url = false

		redraw_pending = true

		return
	end

	local success, text = pcall(function ()
		return Clipboard.get()
	end)

	if success and type(text) == "string" then
		text = string.gsub(text, "^%s*(.-)%s*$", "%1")

		-- Same allowlist the browser hand-off uses. A pasted string is untrusted
		-- input, whatever it claims to be.
		if string.match(text, "^https://darktide%.gameslantern%.com/builds/[%w%-]+/?[%w%-]*$") then
			submit_url = text
		else
			submit_url = false
		end
	end

	redraw_pending = true
end

mod.on_submit_confirm = function (element)
	-- Same reasoning as a quick vote: with sharing off there is nobody to submit
	-- to, so nothing is written.
	if not mod.settings.share_votes then
		mention_sharing_is_off()

		return
	end

	local reasons = {}

	for reason in pairs(submit_reasons) do
		reasons[#reasons + 1] = reason
	end

	Votes.set_detail(element.template, element.archetype, {
		stat = element.stat,
		reasons = reasons,
		blessings = element.blessings,
		perks = element.perks,
		url = submit_url or nil,
	})

	local modes = { mod.settings.mode }

	for i = 1, #modes do
		-- JOIN the pick set, never replace it. Sending { element.stat } alone
		-- used to erase any other pick held in a ticked mode, because the
		-- server replaces the whole set per submission -- a build submission
		-- silently withdrawing a vote. The full set goes out, with gear_stat
		-- naming which of them this gear belongs to, so the server attaches the
		-- blessings to this stat's row and leaves the others' gear alone.
		local list, set = Votes.get(element.template, element.archetype, modes[i])

		if not set[element.stat] then
			list = Votes.toggle(
				element.template, element.archetype, modes[i], element.stat, true)
		end

		Community.queue({
			install_id = Votes.install_id(),
			weapon = element.template,
			archetype = element.archetype,
			mode = modes[i],
			stats = list,
			gear_stat = element.stat,
			blessings = element.blessings,
			perks = element.perks,
			reasons = reasons,
			build_url = submit_url or nil,
			mod_version = MOD_VERSION,
		})
	end

	-- Saving to a local file is invisible, so say it happened. The collapsed row
	-- also changes to "Update what you run" once something is stored.
	mod:notify(mod:localize("submit_saved_notice"))

	submit_stat = nil
	redraw_pending = true
end

-- Backing a build, or taking it back. The count moves at once: the server has no
-- read path for us, so waiting for confirmation would mean the number never moved
-- at all.
mod.on_build_backed = function (element)
	if not element or not element.url then
		return
	end

	if not mod.settings.share_votes then
		mention_sharing_is_off()

		return
	end

	-- will_send: this is owed to the server, so a send that never lands leaves a
	-- pending flag for the next launch to finish rather than being lost.
	local backed = Votes.toggle_backed(
		element.url, element.template, element.archetype, element.mode,
		mod.settings.share_votes)

	Community.upvote_build({
		install_id = Votes.install_id(),
		build_url = element.url,
		weapon = element.template,
		archetype = element.archetype,
		mode = element.mode,
		remove = not backed,
	})

	redraw_pending = true
end

mod.on_builds_prev = function ()
	build_page = math.max(1, build_page - 1)
	redraw_pending = true
end

mod.on_builds_next = function ()
	-- Clamped when the list is measured, so overshooting here is harmless and
	-- saves the handler needing to know how long the list is.
	build_page = build_page + 1
	redraw_pending = true
end

mod.on_configs_prev = function ()
	config_page = math.max(1, config_page - 1)
	redraw_pending = true
end

mod.on_configs_next = function ()
	config_page = config_page + 1
	redraw_pending = true
end

-- Cycle: every mark -> each mark the family has -> back to every mark. The
-- element carries the list, so this needs no knowledge of which weapon.
mod.on_marks_cycle = function (element)
	local marks = element and element.marks or {}

	if #marks == 0 then
		return
	end

	local at = nil

	for i = 1, #marks do
		if marks[i] == mark_filter then
			at = i

			break
		end
	end

	if not at then
		mark_filter = marks[1]
	elseif at < #marks then
		mark_filter = marks[at + 1]
	else
		mark_filter = nil
	end

	expanded_config = nil
	config_page = 1
	redraw_pending = true
end

mod.on_builds_sort = function ()
	build_sort = build_sort == "up" and "likes" or "up"

	-- Back to the top: staying on page three of a list that just reordered shows
	-- a different set of builds for no reason the reader can see.
	build_page = 1
	redraw_pending = true
end

mod.on_config_pressed = function (element)
	expanded_config = expanded_config ~= element.index and element.index or nil
	redraw_pending = true
end

-- Opening a build hands off to the browser. The URL is checked against the one
-- host we accept rather than trusted because it arrived in a data file.
-- Where the recommendations came from. Everything the mod ships was derived from
-- these two, and saying so is the least the sources are owed.
--
-- Same allowlist discipline as a build link: a fixed set of URLs we wrote, never
-- anything that arrived from outside.
local SOURCE_LINKS = {
	dump_stat_guide = "https://steamcommunity.com/sharedfiles/filedetails/?id=3510913179",
	published_builds = "https://darktide.gameslantern.com/builds",
}

local function open_link(url)
	if type(url) ~= "string" then
		return
	end

	pcall(function ()
		if rawget(_G, "Steam") and Steam.open_url then
			Steam.open_url(url)
		else
			Application.open_url_in_browser(url)
		end
	end)
end

mod.open_dump_stat_guide = function ()
	open_link(SOURCE_LINKS.dump_stat_guide)
end

mod.open_published_builds = function ()
	open_link(SOURCE_LINKS.published_builds)
end

-- The two action rows in the options menu's overrides group. DMF calls a
-- keybind's function by name, so these have to live on the mod; they hold no
-- logic of their own, because the menu is a second front end over the overrides
-- module and not a second implementation of it.
mod.apply_personal_override = function ()
	Overrides.menu_apply()
end

mod.clear_personal_override = function ()
	Overrides.menu_clear()
end

mod.on_build_pressed = function (element)
	local url = element and element.url

	if type(url) ~= "string" then
		return
	end

	if not string.match(url, "^https://darktide%.gameslantern%.com/builds/[%w%-]+/?[%w%-]*$") then
		return
	end

	pcall(function ()
		if rawget(_G, "Steam") and Steam.open_url then
			Steam.open_url(url)
		else
			Application.open_url_in_browser(url)
		end
	end)
end

-- Build titles are user-written and some are very long. The row grows if one
-- wraps, but a wall of wrapped titles reads badly, so clip them to one line.
local function clip(text, limit)
	if type(text) ~= "string" then
		return ""
	end

	-- Same rule as the blueprint's fit(): a byte cut inside a {#color(...)}
	-- token renders as garbage, and titles are downloaded text.
	if string.find(text, "{#", 1, true) then
		return text
	end

	if #text <= limit then
		return text
	end

	local cut = limit - 3

	-- Never cut a multi-byte character in half: walk back over UTF-8
	-- continuation bytes, same as the blueprint's fit(). Build titles are
	-- user-written text from the site and do carry them.
	while cut > 1 and string.byte(text, cut + 1) ~= nil
		and string.byte(text, cut + 1) >= 128 and string.byte(text, cut + 1) < 192 do
		cut = cut - 1
	end

	-- ASCII dots: the single-character ellipsis is not a proven glyph.
	return string.sub(text, 1, cut) .. "..."
end

-- Inline colour for a run of text. The game's own blueprints use this markup, so
-- a single text pass can carry more than one colour.
local function color_markup(color)
	if not color then
		return ""
	end

	return string.format("{#color(%d,%d,%d)}", color[2], color[3], color[4])
end


local function polish_hud_enabled()
	local managers = rawget(_G, "Managers")
	local localization = managers and managers.localization

	if localization and type(localization.language) == "function" then
		local ok, language = pcall(localization.language, localization)

		if ok and type(language) == "string" then
			return language == "pl" or string.sub(language, 1, 2) == "pl"
		end
	end

	local application = rawget(_G, "Application")

	if application and type(application.user_setting) == "function" then
		local ok, language = pcall(application.user_setting, "language_id")

		if ok and type(language) == "string" then
			return language == "pl" or string.sub(language, 1, 2) == "pl"
		end
	end

	return false
end

local function polish_option_short(text)
	if not polish_hud_enabled() or type(text) ~= "string" or text == "" then
		return text or ""
	end

	local translated = text
	translated = string.gsub(translated, "guide's pick", "wybór poradnika")
	translated = string.gsub(translated, "guide %+ (%d+/%d+) agree", "poradnik + %1 zgodnych")
	translated = string.gsub(translated, "(%d+/%d+) agree", "%1 zgodnych")
	translated = string.gsub(translated, "no sample data", "brak danych z buildów")
	translated = string.gsub(translated, "default pick", "domyślny wybór")
	translated = string.gsub(translated, "1%.14 provisional preference", "preferencja 1.14 (wstępna)")
	translated = string.gsub(translated, "single%-target play", "gra pod pojedynczy cel")
	translated = string.gsub(translated, "talents carry damage", "obrażenia z talentów")
	translated = string.gsub(translated, "toxin does the work", "toksyna robi robotę")
	translated = string.gsub(translated, "shield already blocks", "tarcza już blokuje")
	translated = string.gsub(translated, "planted, not moving", "stacjonarnie, bez ruchu")
	translated = string.gsub(translated, "venting build", "build pod wentylację")
	translated = string.gsub(translated, "burn is unaffected", "podpalenie bez zmian")
	translated = string.gsub(translated, "keeps push %+ heavy", "zachowuje push + heavy")
	translated = string.gsub(translated, "or split 70/70", "lub podział 70/70")
	translated = string.gsub(translated, "or ~70/70 with thermal", "lub ~70/70 z termiką")
	translated = string.gsub(translated, "with Surgical", "z Surgical")
	translated = string.gsub(translated, "with Slaughterer", "z Slaughterer")
	translated = string.gsub(translated, "with Brutal Momentum", "z Brutal Momentum")

	return translated
end

local POLISH_STAT_NOTES = {
	loc_glossary_term_melee_damage = "Bazowe obrażenia broni wręcz.",
	loc_stats_display_ammo_stat = "Amunicja w magazynku i zapasie.",
	loc_stats_display_charge_speed = "Szybkość ładowania naładowanego strzału.",
	loc_stats_display_cleave_damage_and_targets_stat = "Łączne obrażenia cleave i liczba trafianych celów.",
	loc_stats_display_cleave_damage_stat = "Obrażenia zachowane przy przechodzeniu zamachu przez kolejnych przeciwników.",
	loc_stats_display_cleave_targets_stat = "Liczba przeciwników, przez których przechodzi jeden zamach.",
	loc_stats_display_control_stat_melee = "Kontrola, zachwianie i odczucie prowadzenia broni wręcz.",
	loc_stats_display_control_stat_ranged = "Odrzut i szybkość powrotu rozrzutu.",
	loc_stats_display_crit_stat = "Premia do trafień krytycznych.",
	loc_stats_display_damage_stat = "Bazowe obrażenia.",
	loc_stats_display_defense_stat = "Koszt wytrzymałości blokowania i odpychania.",
	loc_stats_display_explosion_stat = "Siła efektu wybuchowego broni.",
	loc_stats_display_first_saw_damage = "Obrażenia pierwszego trafienia piłą/łańcuchem.",
	loc_stats_display_first_target_stat = "Obrażenia pierwszego przeciwnika trafionego zamachem.",
	loc_stats_display_heat_management = "Pojemność cieplna i zarządzanie przegrzaniem.",
	loc_stats_display_heat_management_powersword_2h = "Pojemność cieplna i zarządzanie przegrzaniem.",
	loc_stats_display_mobility_stat = "Parametry ruchu i uników zależą od natywnego szablonu danej broni; 60% nie gwarantuje zachowania pełnej liczby uników.",
	loc_stats_display_power_output = "Siła aktywowanego efektu mocy.",
	loc_stats_display_power_output_powermaul_shield_p1 = "Siła aktywowanego efektu mocy.",
	loc_stats_display_power_stat = "Siła i obrażenia zależne od mocy broni.",
	loc_stats_display_range_stat = "Dystans, po którym obrażenia zaczynają spadać.",
	loc_stats_display_reload_speed_stat = "Czas przeładowania.",
	loc_stats_display_stability_stat = "Odrzut i szybkość powrotu rozrzutu.",
	loc_stats_display_vent_speed = "Szybkość chłodzenia / wentylacji broni.",
	loc_stats_display_warp_resist_stat = "Zagrożenie generowane przez broń i odporność na Warp.",
}

local function localized_recommendation_note(stat, fallback, mark)
	if not polish_hud_enabled() then
		return fallback
	end

    local rule = WeaponData.source_rules36 and WeaponData.source_rules36[mark or ""]
    if rule and stat == rule.dump then
        local note = stat == "loc_stats_display_defense_stat"
            and "Wstępna preferencja Defense 60: zachowuje pozostałe cztery statystyki, lecz zwiększa koszt bloku i pchnięcia oraz ogranicza parametry uników."
            or "Preferencja Mobility 60: zachowuje pozostałe cztery statystyki kosztem parametrów ruchu i uników."
        if rule.extra_dodge then note = note .. " Natywny szablon: bazowy limit efektywnych uników 3 przy 60 i 4 przy 80, przed modyfikatorami buildu." end
        return note
    end
	return POLISH_STAT_NOTES[stat] or "Opis tej statystyki jest używany do wyboru najlepszego dump statu dla tej broni."
end

-- The word shown against the section title, and the colour it is drawn in. This
-- is the at-a-glance element: you should be able to read the verdict without
-- reading any words below it.
-- A scale rather than a verdict. Every stat is votable, so in time every stat
-- will have a standing -- what matters is how far down the order this roll
-- dumped, not whether it hit some hand-picked shortlist.
local RANK_KEYS = { "tier_rank_1", "tier_rank_2", "tier_rank_3", "tier_rank_4", "tier_rank_5" }

-- The curio ladder has its own words: "2nd Best Dump Stat" is meaningless on an
-- item with one graded number and no dump concept. Only the two rungs that ARE
-- at maximum get a word of their own -- rung 1 the perfect roll, rung 2 Wounds.
-- Everything below is named by its gap instead (curio_tier_below), because a
-- grade word there would be claiming the roll is something it is not.
local CURIO_RANK_KEYS = {
	"curio_tier_perfect", "curio_tier_flat",
}

local function tier_label_and_color(status, rank, exceptional, ladder, curio)
	if curio then
		-- The word and the colour come off the same rank, but from different
		-- ladders: curio_colors, not rank_colors, because a curio's rungs are
		-- gold / lighter yellow / near-miss dark yellow / dimming bronze, skipping
		-- silver and never reaching black. Bound to one
		-- local first: curio_colors returns a light/dark PAIR, and every branch
		-- of this function returns exactly two values -- tail-expanding it here
		-- would hand the caller a third. Same reason rank_color wraps
		-- rank_colors.
		local curio_color = curio_colors(rank)
		local key = CURIO_RANK_KEYS[rank]

		if key then
			return mod:localize(key), curio_color
		end

		-- Rank 3 and below. matched_index is 2 + points below maximum, so the
		-- gap is rank - 2: "1 Below Max" one step down, "16 Below Max" at the
		-- floor of a health roll. This roll is NOT the god stat and must not say
		-- it is -- the badge is read on its own, without the line underneath.
		return mod:localize("curio_tier_below", tostring((rank or 3) - 2)), curio_color
	end

	if exceptional then
		return mod:localize("tier_exceptional"), pink_color
	end

	if status == VERDICT_NOT_GOD then
		return mod:localize("tier_not_god"), nil
	end

	if status == VERDICT_UNRANKED or not rank then
		return mod:localize("tier_unranked"), rank_color(ladder or 4)
	end

	return mod:localize(RANK_KEYS[rank] or "tier_unranked"), rank_color(rank)
end

-- Joins a list that came from downloaded data. table.concat raises on a
-- non-string, non-number entry, and a shard is parsed JSON -- so anything that is
-- not text is dropped rather than allowed to take the panel down.
local function join_text(list, separator)
	if type(list) ~= "table" then
		return ""
	end

	local parts = {}

	for i = 1, #list do
		if type(list[i]) == "string" then
			parts[#parts + 1] = list[i]
		end
	end

	return table.concat(parts, separator)
end

-- Splice our rows into the panel directly below the stat bars, since that is
-- what the section is explaining. The stats block is weapon_stats plus the
-- padding entries that share its background, so step past those before
-- inserting. A curio layout carries no weapon_stats widget at all, so its
-- section lands at the end of the column -- under the trait and perk cards,
-- which is the right place for it anyway.
local function splice_below_stats(layout, entries)
	local insert_at = #layout + 1

	for i = 1, #layout do
		if layout[i].widget_type == "weapon_stats" then
			insert_at = i + 1

			while layout[insert_at] and layout[insert_at].add_background do
				insert_at = insert_at + 1
			end

			break
		end
	end

	for i = #entries, 1, -1 do
		table.insert(layout, insert_at, entries[i])
	end
end

local function insert_detail_entries(self, layout, item)
	if not mod:is_enabled() or not mod.settings.display_enabled or not mod.settings.show_detail_panel then
		return
	end

	if not layout or not item then
		return
	end

	if processed_layouts[layout] then
		return
	end

	-- Without blueprints the grid cannot draw our rows; inserting them anyway
	-- takes the whole inventory panel down inside the game's own widget loop.
	-- Card recolouring is untouched -- that path needs no blueprint.
	if blueprints_broken then
		return
	end

	local verdict = mod.get_verdict(item)

	if not verdict then
		return
	end

	-- "injected", not true: the vendor-clearance pass below needs to know the
	-- difference between "seen this layout and added rows" and "seen it and
	-- left it alone" (no verdict), and this table is the only place that fact
	-- survives a re-present of the same layout.
	processed_layouts[layout] = "injected"

	local grid_width = 500
	local menu_settings = self._menu_settings

	if menu_settings and menu_settings.grid_size then
		grid_width = menu_settings.grid_size[1]
	end

	local tier_label, tier_color = tier_label_and_color(
		verdict.status, verdict.matched_index, verdict.exceptional,
		verdict.ladder_index, verdict.curio)

	-- HOTFIX51: the approved 132 tiers/techniques/class synergies are shown
	-- for BOTH Polish and English while leaving the GodRoll verdict unchanged.
	local polish = polish_hud_enabled()
	local tactical_module = polish and TacticalPL44 or TacticalEN51
	local tactical_desc = (not verdict.curio and tactical_module)
		and tactical_module.get(item.weapon_template, current_archetype_name()) or nil
	local header_title = mod:localize("detail_title")
	if tactical_desc and tactical_desc.tier then
		header_title = "Tier: " .. color_markup(tactical_desc.tier.color)
			.. tactical_desc.tier.name
			.. color_markup(Color.terminal_text_header(255, true))
	end

	local entries = {
		{
			widget_type = "dynamic_spacing",
			size = { grid_width, 14 },
		},
		{
			widget_type = "divider_line",
		},
		{
			widget_type = "gsc_header",
			title = header_title,
			tier = tier_label,
			tier_color = tier_color,
		},
	}

	-- Curios get their own COMPACT section and nothing else: one graded
	-- number, one line about it, one line saying why perks are not graded.
	-- Deliberately none of the weapon machinery follows -- no stat ladder, no
	-- vote rows, no build list, no pager, no submit form. The community layer
	-- is about dump stats, and a curio has none.
	if verdict.curio then
		local info = CURIO_TRAITS[verdict.trait_name]
		local stat_name = mod:localize(info and info.label or "curio_stat_health")
		local shown_text = tostring(verdict.shown) .. (verdict.percent and "%" or "")
		local max_text = tostring(verdict.max) .. (verdict.percent and "%" or "")
		local text

		-- The badge says "keep this" for every curio, so THIS line is where the
		-- roll is stated plainly -- how far off maximum it landed, and that the
		-- gap is permanent. Keyed off matched_index rather than status, since
		-- every curio is now a god status and the status no longer separates
		-- them.
		if verdict.wounds then
			-- The truth replaces the grade line: +1 Wound rolls identically at
			-- every Power, and a LOWER Power is cheaper to consecrate -- a
			-- wound curio is never a bad roll, whatever its level reads.
			text = mod:localize("curio_line_wounds")
		elseif verdict.matched_index == 1 then
			text = mod:localize("curio_line_perfect", stat_name, shown_text, max_text)
		elseif verdict.matched_index == 3 then
			text = mod:localize("curio_line_near", stat_name, shown_text, max_text)
		else
			text = mod:localize("curio_line_low", stat_name, shown_text, max_text)
		end

		-- gsc_note, NOT gsc_dim_line. A dim line fits its text by CUTTING it at
		-- roughly 61 characters, and every one of these lines is 86 to 126 --
		-- so the clause that made the line worth printing ("the gap is
		-- permanent", "Low Power is cheaper to consecrate") was the part being
		-- thrown away. The note widget measures its own height and wraps, and its
		-- style is a clone of the dim line's, so it reads identically.
		entries[#entries + 1] = { widget_type = "gsc_note", text = text }
		entries[#entries + 1] = {
			widget_type = "gsc_dim_line",
			text = mod:localize("curio_perks_note"),
		}
		entries[#entries + 1] = {
			widget_type = "dynamic_spacing",
			size = { grid_width, 14 },
		}

		splice_below_stats(layout, entries)

		return
	end

	do
	-- HOTFIX51: identical panel structure in both locales. The tier on the
	-- left and the GodRoll verdict on the right retain their approved colours.
	if tactical_desc then
		local prose_color = Color.terminal_text_body(255, true)
		local function add_tactical(label, value, rgb)
			if type(value) ~= "string" or value == "" then
				return
			end
			entries[#entries + 1] = {
				widget_type = "gsc_tactical_note",
				text = color_markup(rgb) .. label .. color_markup(prose_color) .. " " .. value,
			}
		end
		add_tactical(polish and "Zastosowanie:" or "Application:", tactical_desc.application, {255, 201, 170, 100})
		add_tactical(polish and "Zalety:" or "Strengths:", tactical_desc.advantages, {255, 80, 173, 107})
		add_tactical(polish and "Wady:" or "Limitations:", tactical_desc.limitations, {255, 207, 98, 98})
		add_tactical(polish and "Technika:" or "Technique:", tactical_desc.technique, {255, 81, 182, 186})
		if tactical_desc.synergy then
			add_tactical(polish and "Synergia:" or "Synergy:", tactical_desc.synergy, {255, 93, 159, 223})
		end
	else
		-- Three technical-only weapon IDs retain the legacy presentation.
		local info = Tactical and Tactical.get(
			item.weapon_template, current_archetype_name(), polish)
		if info then
			local function add_note(label, value)
				if type(value) == "string" and value ~= "" then
					entries[#entries + 1] = {widget_type = "gsc_note", text = label .. value}
				end
			end
			add_note(polish and "Najlepiej: " or "Best for: ", info.best)
			add_note(polish and "Zalety: " or "Strengths: ", info.advantages)
			add_note(polish and "Ograniczenia: " or "Limitations: ", info.limitations)
			if info.synergy then
				local title = polish and "Synergia" or "Class synergy"
				add_note(title .. (info.class_name and " (" .. info.class_name .. ")" or "") .. ": ", info.synergy)
			end
		end
	end
	entries[#entries + 1] = {widget_type = "dynamic_spacing", size = {grid_width, 14}}
	splice_below_stats(layout, entries)
	return
	end

	-- One dim line stating the actual low roll and what it had to beat. A tie is
	-- called out, because a tie is usually the reason a roll failed.
	--
	-- A balanced ideal replaces that line outright: quoting "everything else
	-- needs 80%" beside a roll that just PASSED by splitting two stats would
	-- contradict the verdict one line up.
	if verdict.balanced and verdict.balanced_ideal then
		local parts = {}

		for i = 1, #verdict.balanced_ideal do
			local ideal = verdict.balanced_ideal[i]

			parts[#parts + 1] = string.format("%d+ %s", ideal.min or 0,
				stat_display_name(ideal.stat))
		end

		entries[#entries + 1] = {
			widget_type = "gsc_dim_line",
			text = mod:localize("detail_balanced", table.concat(parts, " / ")),
		}
	elseif verdict.balanced_near then
		-- Inside the leniency band: name each floor that was missed and by
		-- how little, so the buyer knows exactly what they are trading away.
		local parts = {}

		for i = 1, #verdict.balanced_near do
			local miss = verdict.balanced_near[i]

			parts[#parts + 1] = string.format("%s %d (ideal %d+)",
				stat_display_name(miss.stat), miss.value, miss.min)
		end

		entries[#entries + 1] = {
			widget_type = "gsc_dim_line",
			text = mod:localize("detail_balanced_near", table.concat(parts, " / ")),
		}
	elseif verdict.lowest_stat then
		-- DMF already runs the localised string through string.format, so the
		-- values go through localize itself rather than a second format pass.
		local text

		if verdict.damage_below_cap then
			text = mod:localize(
				"detail_damage_required",
				verdict.damage_value or 0,
				verdict.damage_required or game_max_stat_value()
			)
		elseif (verdict.below_count or 0) > 1 then
			-- Two or more under the bar means no amount of upgrading gets there.
			-- Say that, rather than quoting a target the weapon cannot reach.
			text = mod:localize(
				"detail_unreachable",
				verdict.below_count,
				mod.settings.threshold
			)
		elseif verdict.spread_ok and verdict.rating and verdict.required_rating
			and verdict.rating < verdict.required_rating then
			-- The confusing failure: four stats at the cap, and still not a god
			-- roll. Without this line it reads as the mod being wrong, because
			-- everything the eye checks looks right.
			--
			-- Quotes the bar this verdict actually applied -- which is 380 only
			-- at the default threshold. With the slider lowered, "Rated 360 of
			-- 380" beside a roll that only needed 340 would be nonsense.
			-- Rounded: %d truncates, and 359.9 reading as 359 misstates the one
			-- number this line exists to explain.
			local rounded = math.floor(verdict.rating + 0.5)
			local needed = math.floor(verdict.required_rating + 0.5)

			text = mod:localize("detail_under_rating", rounded, needed)
		elseif (verdict.tied_count or 1) > 1 then
			text = mod:localize(
				"detail_lowest_tied",
				verdict.tied_count,
				verdict.lowest_value,
				mod.settings.threshold
			)
		else
			-- Colour only the stat name, in whatever tier this weapon earned, then
			-- hand the colour back so the rest of the line stays quiet.
			local dim_color = Color.terminal_text_body_dark(255, true)
			local name = color_markup(tier_color or dim_color)
				.. stat_display_name(verdict.lowest_stat)
				.. color_markup(dim_color)

			text = mod:localize(
				"detail_lowest",
				name,
				verdict.lowest_value,
				mod.settings.threshold
			)
		end

		entries[#entries + 1] = { widget_type = "gsc_dim_line", text = text }
	end

	-- Where the verdict came from, when it is the player's own rule: one dim
	-- line, so a weapon grading differently from the wiki explains itself.
	if verdict.override then
		entries[#entries + 1] = {
			widget_type = "gsc_dim_line",
			text = mod:localize("override_line"),
		}
	end

	-- The cross-mark call, right under the low-roll line and NOT dim: this is
	-- the one line that turns "wrong dump" into "buy it, swap Marks". Bright
	-- via inline markup -- the dim widget is the only single-line widget -- and
	-- led by the same arrow the recommended-stat marker uses.
	if verdict.better_mark and verdict.better_mark.template then
		local digits = string.match(verdict.better_mark.template, "_m(%d+)$")

		entries[#entries + 1] = {
			widget_type = "gsc_dim_line",
			text = color_markup(gold_color) .. "› " .. mod:localize(
				"detail_better_mark", mark_label(item.weapon_template, digits)),
		}
	end

	-- The number behind the bars -- but ONLY when it earns its row. On an
	-- ordinary god roll "Rated 380.0 of 380" restates what the gold already
	-- says. It appears for the over-cap call alone, where a pink card claiming
	-- an impossible roll needs the receipt (the bars are shown rounded, so the
	-- card cannot show it), and shortfalls have their own line above.
	if verdict.exceptional and verdict.rating and verdict.max_rating then
		entries[#entries + 1] = {
			widget_type = "gsc_dim_line",
			text = mod:localize("detail_rating",
				string.format("%.1f", verdict.rating), verdict.max_rating),
		}

		-- And what it MEANS, immediately under the number. A pink card reading
		-- "Rated 381.0 of 380" and nothing else invites the one wrong conclusion
		-- -- that the roll carries more than the game allows.
		--
		-- gsc_note, NOT gsc_dim_line: a dim line is deliberately one line and
		-- fits its text by TRUNCATING it, so this arrived in game as "Nothing is
		-- over budget - two bars rounded up. The 380 points..." with the actual
		-- explanation cut off. The note widget measures its own height and wraps,
		-- and its style is a clone of the dim line's, so it reads identically.
		entries[#entries + 1] = {
			widget_type = "gsc_note",
			text = mod:localize("detail_over_cap"),
		}
	end

	-- The option the note below is about: the one this weapon rolled into, or the
	-- recommendation if it missed.
	local relevant_index = verdict.note_index or 1

	local archetype = current_archetype_name()
	local mode = mod.settings.mode
	-- Identifies the copy in front of you. Two relic blades are two items and open
	-- independently, even though they share one vote -- see below.
	local item_id = item.gear_id or item.name

	-- Only this item's expansion applies. Another panel's is not ours to draw.
	local open_stat = (expanded_item == item_id) and expanded_stat or nil

	-- Up to two picks, so the panel ticks each of them rather than just one.
	local your_picks, your_pick_set, voted_at =
		Votes.get(item.weapon_template, archetype, mode)

	-- What the server was last confirmed to hold for this bucket. Not necessarily
	-- what you hold now, and that difference is the whole problem: the published
	-- shard counts the old stat until the next export, so adding the new one
	-- without removing the old shows one person as two.
	local confirmed, confirmed_at = Votes.confirmed(item.weapon_template, archetype, mode)

	-- Reconciled immediately rather than waiting for the next export, which is
	-- hours away. Without this, voting moves nothing on screen and reads as a
	-- button that does not work.
	local bucket = Community.with_local_vote(
		Community.get(item.weapon_template, archetype, mode),
		Community.exported_at(item.weapon_template),
		your_picks, voted_at, confirmed, confirmed_at
	)


	local blessings = gear_names(item.traits, 2)
	local perks = gear_names(item.perks, 2)

	-- COMPLETE gear or none. Two blessings only exist on a Transcendent weapon,
	-- and a Transcendent weapon always carries two perks -- so any capture with
	-- fewer than 2+2 is a partially consecrated weapon, and recording half a
	-- loadout puts junk in the configurations (a 22-strong blessing pair whose
	-- perk counts sum to 30 reads as data corruption to anyone who checks the
	-- arithmetic). Below Transcendent the vote still counts; the gear does not.
	-- Deliberately no deferred capture for weapons upgraded later: resubmitting
	-- once the weapon is finished is the whole "Update what you run" flow.
	local gear_complete = #blessings == 2 and #perks == 2
	-- What actually rides along with votes and submissions; the raw lists stay
	-- for the form's display, which shows what the weapon has either way.
	local shared_blessings = gear_complete and blessings or nil
	local shared_perks = gear_complete and perks or nil

	-- The optional detail behind a vote. Collapsed to a single line until asked
	-- for, because the quick vote is the path that matters and this must never
	-- feel like a toll gate on it.
	local function add_submit_rows(stat_key)
		-- Only under the stat this weapon actually dumps. The gear on the form
		-- is read off this weapon, so it describes THIS roll -- offering to file
		-- it under a stat the weapon does not dump would attach real gear to a
		-- configuration it was never part of. A different roll dumping elsewhere
		-- gets its own form under its own stat, and submissions accumulate.
		if stat_key ~= verdict.lowest_stat then
			return
		end

		local open = submit_stat == stat_key

		local saved = Votes.get_detail(item.weapon_template, archetype, stat_key)
		local has_saved = saved ~= nil

		-- What you already sent, from the local record -- so a submission is
		-- visible the moment it is made, whatever difficulty the panel happens
		-- to be showing and before the server aggregate catches up. Absent
		-- until there is one; a row about nothing is noise.
		if has_saved and not open then
			local gear = join_text(saved.blessings, " + ")

			if gear == "" then
				gear = mod:localize("submit_yours_gearless")
			end

			entries[#entries + 1] = {
				widget_type = "gsc_dim_line",
				text = mod:localize("submit_yours", clip(gear, 40)),
			}
		end

		entries[#entries + 1] = {
			widget_type = "gsc_config",
			count = open and "[-]" or "[+]",
			name = mod:localize(open and "submit_close"
				or (has_saved and "submit_update" or "submit_open")),
			-- Class rides on this row rather than taking one of its own.
			meta = open and mod:localize("class_" .. (archetype or "unknown"))
				or (has_saved and mod:localize("submit_saved_mark") or ""),
			stat = stat_key,
			template = item.weapon_template,
			archetype = archetype,
			on_pressed = mod.on_submit_open,
		}

		if not open then
			return
		end

		-- What you are running, read off the weapon. One item per line: perk
		-- descriptions are long sentences and joining them just truncates both.
		if #blessings > 0 or #perks > 0 then
			entries[#entries + 1] = {
				widget_type = "gsc_dim_line",
				text = mod:localize("submit_using"),
			}

			if #blessings > 0 then
				entries[#entries + 1] = {
					widget_type = "gsc_dim_line",
					text = "   · " .. join_text(blessings, " + "),
				}
			end

			for i = 1, #perks do
				entries[#entries + 1] = {
					widget_type = "gsc_dim_line",
					text = "   · " .. perks[i],
				}
			end

			-- Two blessings only exist at Transcendent, which always has two
			-- perks -- anything less is a half-consecrated loadout, and half a
			-- loadout is noise in the configurations. Say so, or the submitter
			-- believes their gear went through.
			if not gear_complete then
				entries[#entries + 1] = {
					widget_type = "gsc_dim_line",
					text = "   " .. mod:localize("submit_gear_incomplete"),
				}
			end
		end

		-- Only the reasons that can actually explain this stat.
		local shown = 0

		for i = 1, #REASON_TAGS do
			local reason = REASON_TAGS[i]

			if not reason.stats or reason.stats[stat_key] then
				shown = shown + 1

				entries[#entries + 1] = {
					widget_type = "gsc_config",
					count = submit_reasons[reason.key] and "[x]" or "[ ]",
					name = mod:localize(reason.key),
					meta = shown == 1 and mod:localize("submit_why") or "",
					value = reason.key,
					on_pressed = mod.on_submit_toggle_reason,
				}
			end
		end

		-- Short name, status in the right column. The status sentence used to be
		-- the name and got clipped to nothing useful.
		local link_status

		if submit_url then
			link_status = mod:localize("submit_link_ok")
		elseif not clipboard_available() then
			link_status = mod:localize("submit_link_unavailable")
		elseif submit_url == false then
			link_status = mod:localize("submit_link_bad")
		else
			link_status = mod:localize("submit_link_paste")
		end

		entries[#entries + 1] = {
			widget_type = "gsc_config",
			count = submit_url and "[x]" or "[ ]",
			name = mod:localize("submit_link"),
			meta = link_status,
			on_pressed = mod.on_submit_paste,
		}

		-- The attached URL on its own line, where it has room to be read.
		if submit_url then
			entries[#entries + 1] = {
				widget_type = "gsc_dim_line",
				text = "   · " .. submit_url,
			}
		end

		entries[#entries + 1] = {
			widget_type = "gsc_config",
			count = "[>]",
			name = mod:localize("submit_confirm"),
			meta = "",
			stat = stat_key,
			template = item.weapon_template,
			archetype = archetype,
			blessings = shared_blessings,
			perks = shared_perks,
			is_god = verdict.status ~= VERDICT_NOT_GOD,
			on_pressed = mod.on_submit_confirm,
		}
	end

	-- One build row, used by both the configuration lists and the bundled set so
	-- the same build cannot show two different numbers in one panel.
	--
	-- That number is what the build has on gameslantern, plus everyone who has
	-- backed it in here, plus you if the export has not caught up with your press
	-- yet. Both sources are the same statement -- this build is good -- so they
	-- add rather than sit in two columns nobody can compare.
	-- One build row, used by every list so the same build cannot show two
	-- different numbers in one panel.
	--
	-- The two counts are deliberately NOT added together any more. "22 backing"
	-- turned out to be three upvotes cast in here plus nineteen likes on Games
	-- Lantern, and no way to tell which was which -- so the reader could not know
	-- whether this community rates it or a stranger's site does.
	-- How many back this build: everyone the shard knows about, plus you if the
	-- export has not caught up with your press yet.
	--
	-- Shared with the sort deliberately. When the row counted your press and the
	-- sort did not, backing a build changed its number without moving it -- a list
	-- contradicting the figures printed down its own side.
	local function backing_for(url)
		local backed, backed_at = Votes.has_backed(
			url, item.weapon_template, archetype, mode)

		-- Stop adding your own press once an export ran after it, or one press
		-- would read as two forever.
		local exported = Community.exported_at(item.weapon_template)
		local counted = backed
			and not (exported and backed_at > 0 and backed_at <= exported)

		return Community.build_votes(bucket, url) + (counted and 1 or 0), backed
	end

	-- The build's like count on the site. The shard's figure first -- it was
	-- refreshed from the build page and so is current -- falling back to the
	-- bundled scrape.
	--
	-- Shared with the sort for the same reason backing_for is: a linked build
	-- carries no like count in the shard, so the sort saw 0 while the row showed
	-- the bundled figure. Every linked build then sank to the bottom of the "by
	-- likes" order no matter what its row said.
	local function likes_for(url, known)
		return tonumber(known) or PublishedBuilds.likes_for(url)
	end

	local function build_row(url, name, known_likes)
		local upvotes, backed = backing_for(url)
		local likes = likes_for(url, known_likes)

		-- Left column is ours and is what the row's left hotspot changes. The
		-- right says where the build came from and what it scores there.
		local meta

		if likes > 0 then
			meta = mod:localize("community_likes_meta", likes)
		else
			meta = mod:localize("community_open_build")
		end

		return {
			widget_type = "gsc_build",
			-- The left column is the upvote button, and it did not look like one.
			-- [^] is press-to-upvote, [v] is press-to-take-it-back.
			up = mod:localize(
				backed and "community_upvoted" or "community_upvotes", upvotes),
			name = clip(name or "", 60),
			meta = meta,
			url = url,
			template = item.weapon_template,
			archetype = archetype,
			mode = mode,
			backed = backed,
			on_pressed = mod.on_build_pressed,
			on_back = mod.on_build_backed,
		}
	end

	-- Everything a stat's community list contains, added directly beneath it.
	-- Runs whether or not there is community data: the expander is also how you
	-- add your own, and gating it on existing data means the stats that most need
	-- a first submission are the ones you cannot submit for.
	local function add_expanded_rows(stat_key)
		local configs = Community.configs_for(bucket, stat_key)

		-- Which marks this family actually has data for, from the configs
		-- themselves -- the digits, sorted, so the cycle order is stable.
		local marks_present = {}
		local marks_seen = {}

		for i = 1, #configs do
			-- `or {}` does not save us from a truthy non-table in downloaded
			-- data; pairs() on a string throws inside the expansion.
			local config_marks = type(configs[i].marks) == "table"
				and configs[i].marks or {}

			for digits in pairs(config_marks) do
				if not marks_seen[digits] then
					marks_seen[digits] = true
					marks_present[#marks_present + 1] = digits
				end
			end
		end

		table.sort(marks_present, function (a, b)
			return (tonumber(a) or 0) < (tonumber(b) or 0)
		end)

		-- A filter for a mark that stopped having data (fresh shard, different
		-- weapon) silently shows everything rather than an empty list.
		if mark_filter and not marks_seen[mark_filter] then
			mark_filter = nil
		end

		-- Filtered to the chosen mark, with the headcount narrowed to it. The
		-- perks stay the whole group's: the shard does not split them by mark,
		-- and a distribution over three people is noise anyway.
		local shown_configs = configs

		if mark_filter then
			shown_configs = {}

			for i = 1, #configs do
				local per_mark = tonumber((configs[i].marks or {})[mark_filter])

				if per_mark and per_mark > 0 then
					local narrowed = {}

					for k, v in pairs(configs[i]) do
						narrowed[k] = v
					end

					narrowed.count = per_mark
					shown_configs[#shown_configs + 1] = narrowed
				end
			end
		end

		local config_pages = math.max(1, math.ceil(#shown_configs / CONFIGS_SHOWN))

		if config_page > config_pages then
			config_page = config_pages
		end



		if bucket then
			-- Say what is filtered: this list is your class only, while the
			-- count on the row above is the whole sample. Difficulty is not an
			-- axis any more -- one pool, every difficulty together.
			entries[#entries + 1] = {
				widget_type = "gsc_dim_line",
				text = mod:localize(
					"community_scope",
					mod:localize("class_" .. (archetype or "unknown"))
				),
			}
		end

		-- Published builds that dump this stat, from the set bundled with the mod.
		-- Always available, so a weapon nobody has voted on yet still has something
		-- to show rather than an empty list -- which is every weapon on day one.
		local published = PublishedBuilds.for_stat(item.weapon_template, archetype, stat_key)

		-- ONE list of builds for this stat, not two.
		--
		-- Builds used to appear nested inside whichever configuration cited them
		-- AND again in a separate bundled list below, with no way to tell why a
		-- build was in one place rather than the other. They are all just builds
		-- that dump this stat; where we first heard about one is not a category
		-- the reader cares about.
		local function add_build_rows()
			local seen = {}
			local all = {}

			-- Cited by anyone running this stat -- WHETHER OR NOT their
			-- submission carried blessings. Citations used to flow only through
			-- configurations, so a link submitted off an unconsecrated weapon
			-- formed no configuration and its build silently vanished from the
			-- very list it was submitted to. The shard now carries them per
			-- stat, each with the marks that cited it, so the mark filter still
			-- applies.
			local cited = bucket and type(bucket.stat_builds) == "table"
				and bucket.stat_builds[stat_key] or {}

			if type(cited) ~= "table" then
				cited = {}
			end

			for i = 1, #cited do
				local build = cited[i]

				if type(build) == "table" and type(build.url) == "string"
					and not seen[build.url] then
					local carried = not mark_filter
						or (type(build.marks) == "table"
							and tonumber(build.marks[mark_filter]) ~= nil)

					if carried then
						seen[build.url] = true
						all[#all + 1] = { url = build.url, name = build.name, likes = build.likes }
					end
				end
			end

			-- Then the ones that ship with the mod.
			for i = 1, #published do
				if not seen[published[i].url] then
					seen[published[i].url] = true
					all[#all + 1] = {
						url = published[i].url,
						name = published[i].name,
						likes = published[i].up,
					}
				end
			end

			if #all == 0 then
				return
			end

			-- Ordered by what this community backs, or by what the wider site
			-- does. Both are real answers to "which of these is good" and they
			-- disagree often enough to be worth switching between.
			table.sort(all, function (a, b)
				local a_likes = likes_for(a.url, a.likes)
				local b_likes = likes_for(b.url, b.likes)

				if build_sort == "likes" then
					if a_likes ~= b_likes then
						return a_likes > b_likes
					end

					return backing_for(a.url) > backing_for(b.url)
				end

				local a_up, b_up = backing_for(a.url), backing_for(b.url)

				if a_up ~= b_up then
					return a_up > b_up
				end

				return a_likes > b_likes
			end)

			local pages = math.max(1, math.ceil(#all / BUILDS_PER_PAGE))

			-- The list changes under the pager: a build is backed, a shard
			-- arrives, the sort flips. Clamp rather than showing an empty page.
			local page = math.min(math.max(build_page, 1), pages)

			-- Written back, not just used. Clamping only for display lets the
			-- stored page drift past the end when the list shrinks, and then the
			-- first press of [<] appears to do nothing.
			build_page = page

			local first = (page - 1) * BUILDS_PER_PAGE + 1
			local last = math.min(first + BUILDS_PER_PAGE - 1, #all)

			entries[#entries + 1] = {
				widget_type = "gsc_dim_line",
				text = mod:localize("builds_header", #all),
			}

			for i = first, last do
				entries[#entries + 1] = build_row(all[i].url, all[i].name, all[i].likes)
			end

			-- Only worth a pager when there is more than one page, but the sort
			-- is worth offering as soon as there is anything to order.
			if #all > 1 then
				entries[#entries + 1] = {
					widget_type = "gsc_pager",
					has_prev = page > 1,
					has_next = page < pages,
					page = pages > 1 and mod:localize("builds_page", page, pages) or "",
					sort_label = mod:localize("builds_sort_label"),
					sort = mod:localize(build_sort == "likes"
						and "builds_sort_likes" or "builds_sort_up"),
					on_prev = mod.on_builds_prev,
					on_next = mod.on_builds_next,
					on_sort = mod.on_builds_sort,
				}
			end
		end

		if #configs == 0 then
			if #published == 0 then
				-- Two completely different situations that looked identical.
				-- Reading is opt-in along with everything else -- the mod makes
				-- no request at all until sharing is on -- so with it off this
				-- list is empty because nobody ASKED, not because nobody voted.
				-- Saying "no builds recorded" there is simply untrue, and it is
				-- what every new player saw on every weapon.
				entries[#entries + 1] = {
					widget_type = "gsc_dim_line",
					text = mod:localize(mod.settings.share_votes
						and "community_none" or "community_off"),
				}
			end

			add_build_rows()
			add_submit_rows(stat_key)

			return
		end

		-- What you told the panel you run, so a configuration can say whether you
		-- are one of the people in it.
		local mine = Votes.get_detail(item.weapon_template, archetype, stat_key)

		local function is_mine(config)
			if not mine or mine.stat ~= stat_key or type(mine.blessings) ~= "table" then
				return false
			end

			local theirs = type(config.blessings) == "table" and config.blessings or {}

			if #theirs ~= #mine.blessings then
				return false
			end

			-- Order is whatever the weapon reported, so compare as a set.
			local seen = {}

			for j = 1, #theirs do
				seen[theirs[j]] = true
			end

			for j = 1, #mine.blessings do
				if not seen[mine.blessings[j]] then
					return false
				end
			end

			return true
		end

		local first_config = (config_page - 1) * CONFIGS_SHOWN + 1
		local last_config = math.min(#shown_configs, first_config + CONFIGS_SHOWN - 1)

		for i = first_config, last_config do
			local config = shown_configs[i]
			local blessings = config.blessings or {}
			local open = expanded_config == i
			local yours = is_mine(config)

			-- Each number says what it counts. The configuration's is a headcount
			-- of people running it; the builds' are upvotes. They looked identical
			-- before, in the same column, with nothing to tell them apart.
			entries[#entries + 1] = {
				widget_type = "gsc_config",
				-- A configuration has no separate vote button on purpose: the
				-- number is a headcount of people who run it, and letting anyone
				-- click to endorse a setup they do not run would make it mean
				-- nothing. You join by saying what you run, and this says whether
				-- you already have.
				-- Marker first, then the count. It used to sit alone at the far
				-- right of the row as a bare "+", which read as decoration rather
				-- than the control that opens the list.
				count = mod:localize(
					open and "community_running_open" or "community_running_closed",
					tonumber(config.count) or 0),
				name = clip(join_text(blessings, " + "), 36)
					.. (yours and "  ✓" or ""),
				meta = "",
				index = i,
				on_pressed = mod.on_config_pressed,
			}

			if open then
				-- Perks only. A configuration is "what people run"; the builds are
				-- listed once, below, for the stat as a whole.
				local perks = type(config.perks) == "table" and config.perks or {}

				-- An open row that adds nothing reads as a broken control, not
				-- as an empty set. Submissions can legitimately carry no perks
				-- (an unconsecrated weapon, or an older mod build), so say that.
				if #perks == 0 then
					entries[#entries + 1] = {
						widget_type = "gsc_dim_line",
						text = "      · " .. mod:localize("community_no_perks"),
					}
				end

				for p = 1, math.min(#perks, 4) do
					local perk = perks[p]
					local text

					if type(perk) == "table" and type(perk.name) == "string" then
						text = mod:localize("community_perk", clip(perk.name, 30),
							tonumber(perk.count) or 0)
					elseif type(perk) == "string" then
						-- A shard from before perks carried counts.
						text = clip(perk, 36)
					end

					if text then
						entries[#entries + 1] = {
							widget_type = "gsc_dim_line",
							text = "      · " .. text,
						}
					end
				end
			end
		end

		-- Pager + the mark cycle, same treatment as the builds list. Worth a
		-- row when there is more than one page OR more than one mark to cycle
		-- through -- with neither, it would be a row of dead controls.
		if config_pages > 1 or #marks_present > 1 then
			entries[#entries + 1] = {
				widget_type = "gsc_pager",
				has_prev = config_page > 1,
				has_next = config_page < config_pages,
				page = config_pages > 1
					and mod:localize("builds_page", config_page, config_pages) or "",
				sort_label = mod:localize("marks_label"),
				sort = mark_label(item.weapon_template, mark_filter),
				marks = marks_present,
				on_prev = mod.on_configs_prev,
				on_next = mod.on_configs_next,
				on_sort = mod.on_marks_cycle,
			}
		end

		add_build_rows()
		add_submit_rows(stat_key)
	end

	local function add_stat_row(stat_key, option, index)
		-- The dot marks what this weapon actually dumped, wherever that falls in
		-- the order -- including stats nothing recommends. Every stat tied for
		-- lowest gets one, because a tie is usually why a roll failed and marking
		-- only one of them reads as if the other were fine.
		local percentages = verdict.percentages
		local is_dumped = percentages ~= nil
			and verdict.lowest_value ~= nil
			and percentages[stat_key] == verdict.lowest_value
		local marker = ""

		if is_dumped then
			marker = "•"
		elseif index == 1 then
			-- Otherwise point at the ladder's number one -- what the community
			-- (or, with no votes, the guide) says it should have dumped. This
			-- compared against the CURATED index for a while, which is the same
			-- row only until votes reorder the ladder.
			marker = "›"
		end

		entries[#entries + 1] = {
			widget_type = "gsc_option",
			name = stat_display_name(stat_key),
			short = polish_option_short(option and option.short or ""),
			marker = marker,
			voted = your_pick_set[stat_key] == true,
			-- Coloured by rank, not by whether this weapon hit it: the list is
			-- advice about what to aim for, and the dot already says what landed.
			name_color = rank_color(index),
			-- Not a recommended dump: present so it can be voted for, but held
			-- back so it does not read as advice.
			dim = option == nil,
			share = Community.share(bucket, stat_key),
			-- Always expandable. Community data may be absent, but adding yours
			-- never is.
			expandable = true,
			expanded = open_stat == stat_key,
			stat = stat_key,
			template = item.weapon_template,
			-- Which copy this row belongs to. The expansion is owned by an item,
			-- so without this the handler cannot tell which one was clicked and
			-- nothing ever opens.
			item_id = item_id,
			archetype = archetype,
			mode = mode,
			-- What this weapon actually has, so a quick vote records the setup it
			-- was cast on.
			--
			-- Not gated on the roll. A vote says which stat you would rather
			-- dump; it is an opinion about the weapon, not a report on the five
			-- numbers you happened to be handed, and those numbers are fixed at
			-- creation so nobody chose them anyway. Blessings and perks are the
			-- opposite -- deliberately crafted -- so a mediocre spread says
			-- nothing about whether they were chosen carefully.
			blessings = shared_blessings,
			perks = shared_perks,
			-- Carried for the tests, which use it to assert the grading stays
			-- honest while any roll may vote. Nothing in the panel gates on it.
			is_god = verdict.status ~= VERDICT_NOT_GOD,
			on_pressed = mod.on_vote_pressed,
			on_expand = mod.on_expand_pressed,
		}

		if open_stat == stat_key then
			-- Contained. Everything above builds into `entries`, which is only
			-- spliced into the layout at the very end -- so a throw anywhere in
			-- here used to take the whole panel with it and look like the expander
			-- deleting the section. The expansion is the risky part (community
			-- data, bundled builds, the submit form), so it fails alone.
			local ok, err = pcall(add_expanded_rows, stat_key)

			if not ok then
				mod:error("expanding %s failed: %s", tostring(stat_key), tostring(err))

				entries[#entries + 1] = {
					widget_type = "gsc_dim_line",
					text = mod:localize("expand_failed"),
				}
			end
		end
	end

	-- The verdict's ladder, verbatim: community share first, curated order as
	-- the tiebreak and the no-data fallback, then roll. Rendering any other
	-- order here would have the colours disagreeing with the list -- both come
	-- from the same ranking, and both move live as votes arrive.
	local options_by_stat = {}

	for i = 1, #verdict.options do
		options_by_stat[verdict.options[i].stat] = verdict.options[i]
	end

	local ranking = verdict.ranking or {}

	for i = 1, #ranking do
		add_stat_row(ranking[i], options_by_stat[ranking[i]], i)
	end

	-- Sample still too thin for votes to order the list: say so, once, under
	-- the stat list -- the counts above are real, the ORDER is the guide's.
	-- Nothing when no votes exist at all; "0 of 20" under every untouched
	-- weapon would just be noise. Nothing under an override either: there the
	-- gate is the player's own rule, the provenance line above says so, and
	-- "curated advice shown until then" would be promising a flip at 20 votes
	-- that an override never makes.
	if verdict.votes_gated and (verdict.vote_total or 0) > 0
		and not verdict.override then
		entries[#entries + 1] = {
			widget_type = "gsc_dim_line",
			text = mod:localize("collecting_votes",
				verdict.vote_total, VOTE_DISPLAY_THRESHOLD),
		}
	end


	local relevant = verdict.options[relevant_index]

	if relevant and relevant.note then
		-- Name the stat the note is about. Without this it reads as if it were
		-- describing the lowest stat named in the line above, which it is not
		-- when the weapon missed.
		entries[#entries + 1] = {
			widget_type = "gsc_note",
			text = stat_display_name(relevant.stat) .. " - " .. localized_recommendation_note(relevant.stat, relevant.note, item.weapon_template),
		}
	end

	entries[#entries + 1] = {
		widget_type = "dynamic_spacing",
		size = { grid_width, 14 },
	}

	splice_below_stats(layout, entries)
end

-- ==== VENDOR ACTION-ROW CLEARANCE ====
--
-- quick_level_mastery puts a SACRIFICE button beside ACQUIRE on the vendor
-- detail panels (base_vendor_sacrifice.lua): it narrows the native ACQUIRE
-- button and parents SACRIFICE next to it on the shared purchase_button node,
-- and BetterInventory 1.9.2+ then centers that pair horizontally on the weapon
-- panel (align_quick_level_mastery_buttons). The row keeps the native vertical
-- slot -- vendor_view_base_definitions.purchase_button: bottom-anchored, 76
-- tall, 90 up from the canvas bottom -- so on a 1080 canvas its top edge is at
-- y 914. The panel itself starts at y 80 (weapon_stats_pivot,
-- item_grid_view_base_definitions) and may grow to its default grid height of
-- 920 (weapon_stats_grid_settings, same file), i.e. down to y 1000. A panel
-- tall enough to use that budget -- which ours is, once the God Stat Checker
-- section is added -- paints its last rows (the section's note paragraph, the
-- Blessings text) underneath the buttons.
--
-- The fix: on vendor-owned panels that carry our section while the sacrifice
-- row exists, shrink the element's height budget so the grid ends above the
-- row and the tail scrolls instead. Gated on quick_level_mastery, NOT on
-- BetterInventory: the pair overlaps the panel with or without BI (QLM's own
-- x puts it at 790..1289 against a panel spanning 780..1310); BI's centering
-- only slides it within that band.
--
-- All terms live in the same 1080p canvas space and scale together with the
-- UI, so the subtraction is scale-safe.
local VENDOR_PANEL_TOP_Y = 80 -- weapon_stats_pivot position[2], item_grid_view_base_definitions
local VENDOR_CANVAS_HEIGHT = 1080 -- canvas scenegraph node, same file
local VENDOR_ACTION_ROW_BOTTOM_OFFSET = 90 -- |purchase_button position[2]|, vendor_view_base_definitions
local VENDOR_ACTION_ROW_HEIGHT = 76 -- purchase_button size[2], same node (QLM keeps both values)
local VENDOR_ACTION_ROW_GAP = 10 -- breathing room so text does not touch the button frame

-- Vendor views whose detail panel shares its bottom edge with that button row.
-- Prefix-matched against _element_view_id ("<owner>_<reference_name>") exactly
-- the way SORTABLE_GRID_OWNERS is. Both vendors run the same
-- vendor_view_base scenegraph, and quick_level_mastery hooks both
-- (requisition_view.lua, acquisitions_view.lua).
local VENDOR_PANEL_OWNERS = {
	"credits_vendor_view", "CreditsVendorView", -- Armoury Exchange
	"marks_vendor_view", "MarksVendorView", -- Sire Melk's Requisitorium
}

local function panel_is_vendor_owned(element)
	local id = element and element._element_view_id

	if type(id) ~= "string" then
		return false
	end

	for i = 1, #VENDOR_PANEL_OWNERS do
		if string.find(id, VENDOR_PANEL_OWNERS[i], 1, true) == 1 then
			return true
		end
	end

	return false
end

-- Whether quick_level_mastery's vendor SACRIFICE row exists. Mirrors the gate
-- its own requisition_view.lua uses (enable_view_armoury and
-- enable_view_armoury_requisition, captured on its mod object at load).
-- pcall + ~= false: probing another mod's internals, which an update can move
-- -- if the flags vanish the row is assumed present, and the cost of being
-- wrong is a slightly shorter panel with a scrollbar, not a crash.
local function vendor_sacrifice_row_active()
	local ok, active = pcall(function ()
		local qlm = get_mod("quick_level_mastery")

		if not qlm or (qlm.is_enabled and not qlm:is_enabled()) then
			return false
		end

		return qlm.enable_view_armoury ~= false
			and qlm.enable_view_armoury_requisition ~= false
	end)

	return ok and active == true
end

-- Shrink -- or restore -- the element's height budget. The element reads
-- _default_grid_size[2] as its maximum presented height every layout pass
-- (present_grid_layout resets to it, _on_present_grid_layout_changed clamps to
-- it), so adjusting that one number moves the grid, its mask, its scrollbar
-- and the shine overlay together. The native value is remembered on first
-- touch and written back whenever the conditions no longer hold, so a vendor
-- panel later showing a verdict-less item -- or running without
-- quick_level_mastery -- is exactly native.
local function apply_vendor_row_clearance(element, section_injected)
	local ok, err = pcall(function ()
		local default_size = element._default_grid_size

		if type(default_size) ~= "table" or type(default_size[2]) ~= "number" then
			return
		end

		local native = element.__gsc_native_grid_height or default_size[2]

		element.__gsc_native_grid_height = native

		local height = native

		if section_injected and panel_is_vendor_owned(element)
			and vendor_sacrifice_row_active() then
			-- (80 + 920) - (1080 - 90 - 76) + 10 = 96 with native values.
			local row_top = VENDOR_CANVAS_HEIGHT
				- VENDOR_ACTION_ROW_BOTTOM_OFFSET - VENDOR_ACTION_ROW_HEIGHT
			local intrusion = (VENDOR_PANEL_TOP_Y + native) - row_top
				+ VENDOR_ACTION_ROW_GAP

			if intrusion > 0 then
				height = math.max(0, native - intrusion)
			end
		end

		default_size[2] = height
	end)

	if not ok then
		mod:error("vendor row clearance failed: %s", tostring(err))
	end
end

mod:hook("ViewElementWeaponStats", "present_grid_layout", function (func, self, layout, on_present_callback, item)
	-- Never let a formatting slip take the whole weapon panel down with it.
	-- Never let a formatting slip take the whole weapon panel down with it -- but
	-- say so in the log, because a silently missing section is the hardest kind of
	-- bug to be told about.
	local ok, err = pcall(insert_detail_entries, self, layout, item)

	if not ok then
		mod:error("building the detail panel failed: %s", tostring(err))
	end

	-- After the insert, so a re-present of an already-processed layout still
	-- knows our rows are in it.
	apply_vendor_row_clearance(self, processed_layouts[layout] == "injected")

	return func(self, layout, on_present_callback, item)
end)

-- ViewElementWeaponStats builds the blueprint table then hands it to the grid on
-- the way through, so this is where our own blueprints get added. Purely
-- additive, and every other grid in the game is left untouched.
mod:hook("ViewElementGrid", "present_grid_layout", function (func, self, layout, content_blueprints, ...)
	-- Original-order stamp for the God Roll Tiers comparator: entries without
	-- a verdict keep the position they were FIRST presented at. Stamped once;
	-- sorting moves these same entry tables around, so the stamp survives it.
	if layout and grid_is_sortable(self) then
		for i = 1, #layout do
			local entry = layout[i]

			if type(entry) == "table" and not entry.__gsc_sort_index then
				entry.__gsc_sort_index = i
			end
		end
	end

	if content_blueprints and not content_blueprints.gsc_header then
		local grid_width = 500
		local menu_settings = self._menu_settings

		if menu_settings and menu_settings.grid_size then
			grid_width = menu_settings.grid_size[1]
		end

		-- Generated once per panel width and reused. This runs on every weapon you
		-- click, and each call built a dozen blueprint tables with a style table
		-- and closures apiece -- pure garbage on a path that fires constantly.
		local generated = blueprint_cache[grid_width]

		if not generated then
			local success, result = pcall(Blueprints.generate, grid_width)

			if success and result then
				generated = result
				blueprint_cache[grid_width] = result
			else
				-- Loud, and remembered. If a game patch moves a palette or font
				-- API, rows already spliced into the layout would reach the grid
				-- with no blueprint behind them -- an error inside the game's own
				-- draw loop, outside every pcall here, with zero diagnostics.
				mod:error("blueprint generation failed: %s", tostring(result))
				blueprints_broken = true
			end
		end

		if generated then
			for name, blueprint in pairs(generated) do
				content_blueprints[name] = blueprint
			end
		end
	end

	return func(self, layout, content_blueprints, ...)
end)

-------------------------------
-- TOGGLE WHILE IN INVENTORY --
-------------------------------

-- Every weapon panel currently on screen, so the hotkey can redraw them in place
-- instead of making you back out and reselect. Comparing puts up a second panel
-- (the view keeps a separate _weapon_compare_stats element for the equipped item),
-- so this has to be a set rather than a single slot. Weak keys: a panel the UI
-- throws away should not be kept alive here.
local active_panels = setmetatable({}, { __mode = "k" })

-- Which weapon the open expansion and half-filled form belong to. Both are keyed
-- by stat name, so without this, switching to another weapon that shares a stat
-- would show it expanded carrying the previous weapon's answers.
mod:hook("ViewElementWeaponStats", "present_item", function (func, self, item, context, on_present_callback)
	-- Deliberately no "the item changed, clear everything" reset here any more.
	-- With two panels up it fired on every redraw and undid the click that caused
	-- it. The state names the item it belongs to instead, so anything belonging to
	-- another weapon is simply not applied.

	active_panels[self] = {
		item = item,
		context = context,
		callback = on_present_callback,
	}

	return func(self, item, context, on_present_callback)
end)

mod:hook("ViewElementWeaponStats", "stop_presenting", function (func, self)
	active_panels[self] = nil

	return func(self)
end)

-- The weapons whose detail panels are on screen right now, as template names,
-- deduplicated and in a stable order. This is how the override commands mean
-- "the weapon I am looking at" -- the one name a player always has -- without
-- the overrides module reaching into panel state it does not own.
--
-- A list rather than a slot because comparing puts up two panels: the caller
-- decides what to do when they disagree, which is to refuse and name both.
mod.open_panel_weapons = function ()
	local seen = {}
	local list = {}

	for _, panel in pairs(active_panels) do
		local item = panel and panel.item
		local template = type(item) == "table" and item.weapon_template

		if type(template) == "string" and not seen[template] then
			seen[template] = true
			list[#list + 1] = template
		end
	end

	table.sort(list)

	return list
end

-- Scroll positions captured during a redraw, applied on the following frame.
local pending_scroll = {}

-- Scroll position lives on the grid the element rebuilds, so it has to be read
-- before the rebuild and pushed back after.
local function grid_scroll_progress(element)
	local success, progress = pcall(function ()
		local grid = element._grid

		return grid and grid.scrollbar_progress and grid:scrollbar_progress() or nil
	end)

	return success and progress or nil
end

local function restore_grid_scroll(element, progress)
	if not progress or progress <= 0 then
		return
	end

	pcall(function ()
		local grid = element._grid

		if grid and grid.set_scrollbar_progress then
			grid:set_scrollbar_progress(progress)
		end
	end)
end

-- Rebuilding the panel happens here, at the top of a frame, rather than from the
-- click that caused it. Doing it inline would tear down the grid widgets that the
-- click is still being dispatched from.
mod:hook("ViewElementWeaponStats", "update", function (func, self, dt, t, input_service)
	if redraw_pending then
		redraw_pending = false

		local ok, err = pcall(redraw_panels)

		if not ok then
			mod:error("redrawing the panel failed: %s", tostring(err))
		end
	elseif #pending_scroll > 0 then
		-- A frame after the rebuild, once the panel has finished resizing itself.
		for i = 1, #pending_scroll do
			restore_grid_scroll(pending_scroll[i].element, pending_scroll[i].progress)
		end

		pending_scroll = {}
	end

	return func(self, dt, t, input_service)
end)


redraw_panels = function ()
	-- Snapshot first: re-presenting runs our own present_item hook, which writes
	-- back into active_panels while we would still be walking it.
	local panels = {}

	for element, panel in pairs(active_panels) do
		panels[#panels + 1] = { element = element, panel = panel }
	end

	for i = 1, #panels do
		local element, panel = panels[i].element, panels[i].panel

		if panel.item then
			pcall(function ()
				if element.is_presenting and not element:is_presenting() then
					return
				end

				-- present_grid_layout builds a fresh grid and resets it to the
				-- top, so voting halfway down the list would throw you back up
				-- there. Read the position first and queue it for the next
				-- frame: the weapon panel resizes its grid after laying out,
				-- which re-clamps scroll, so restoring inline gets overwritten.
				local progress = grid_scroll_progress(element)

				element:present_item(panel.item, panel.context, panel.callback)

				if progress and progress > 0 then
					pending_scroll[#pending_scroll + 1] = {
						element = element,
						progress = progress,
					}
				end
			end)
		end
	end
end

mod.toggle_display = function ()
	local enabled = not mod.settings.display_enabled

	-- notify_mod = true so on_setting_changed refreshes the cached settings.
	mod:set("opt_display_enabled", enabled, true)

	-- Cards already on screen keep the colour they were built with, so repaint
	-- them directly rather than waiting for the grid to be rebuilt.
	pcall(apply_color_state)

	-- Deferred for the same reason a vote is: a keybind can land mid-frame, and
	-- rebuilding the grid from inside its own update tears out the widgets it is
	-- iterating. One frame later is imperceptible.
	redraw_pending = true
end

-- Clearing the pending flag is the last step of a send, and only the server
-- reaching back proves it happened.
Community.on_sent = function (payload)
	Votes.mark_sent(payload.weapon, payload.archetype, payload.mode, payload.stats)

	-- The server has it now, so what we hold for this weapon is out of date --
	-- most visibly when the write added a configuration, which is not folded in
	-- locally the way a vote is.
	Community.invalidate(payload.weapon)

	redraw_pending = true
end

Community.on_withdrawn = function (payload)
	Votes.mark_withdrawn(payload.weapon, payload.archetype, payload.mode)
	Community.invalidate(payload.weapon)

	redraw_pending = true
end

-- A backing (or its removal) the service has confirmed. Until this existed, an
-- upvote was fire-and-forget: cast one with the service unreachable and the
-- panel showed it backed forever while the server never heard of it.
Community.on_backed = function (payload)
	Votes.mark_backed_sent(payload.build_url, payload.weapon, payload.archetype,
		payload.mode, payload.remove)

	-- The bucket's backer count just moved, so what we hold for this weapon is
	-- out of date -- the same reason a confirmed vote invalidates it.
	Community.invalidate(payload.weapon)

	redraw_pending = true
end

-- Votes the last session wrote but never got to send: the game closed inside the
-- send delay, or the request failed. Sending is deferred until the backend is up,
-- because a request made before then goes nowhere.
local resent_pending = false

-- Everything a submission carried, read back off disk, or nil if this vote was
-- a bare quick-vote.
--
-- Without this the resend rebuilt a BARE payload, so a submission that failed to
-- send once arrived at the server stripped of the blessings, perks, reasons and
-- build link that made it a submission -- and because the server replaces the
-- whole row per send, that erased them there for good while the local record
-- went on showing them. The detail was on disk the entire time.
--
-- One payload names one gear_stat, so when a vote holds two picks with a
-- submission apiece the newer one rides along and the older stays on disk for
-- the next send to carry.
local function detail_for(vote)
	if not Votes.get_detail then
		return nil
	end

	local newest = nil

	for i = 1, #(vote.stats or {}) do
		local candidate = Votes.get_detail(vote.template, vote.archetype, vote.stats[i])

		if candidate and (not newest or (candidate.at or 0) > (newest.at or 0)) then
			newest = candidate
		end
	end

	return newest
end

local function resend_pending_votes()
	if resent_pending or not mod.settings.share_votes then
		return
	end

	if not Managers or not Managers.backend or not Managers.backend.url_request then
		return
	end

	resent_pending = true

	local owed = Votes.pending()

	for i = 1, #owed do
		local vote = owed[i]
		local detail = detail_for(vote)
		local payload = {
			install_id = Votes.install_id(),
			weapon = vote.template,
			archetype = vote.archetype,
			mode = vote.mode,
			stats = vote.stats,
			mod_version = MOD_VERSION,
		}

		if detail then
			payload.gear_stat = detail.stat
			payload.blessings = detail.blessings
			payload.perks = detail.perks
			payload.reasons = detail.reasons
			-- Re-checked against the same pattern the paste field applied. A
			-- stored link that no longer passes would fail validation for the
			-- WHOLE payload, throwing away the vote over a field that is
			-- optional -- so it is dropped rather than allowed to do that.
			payload.build_url = detail.url
				and string.match(detail.url,
					"^https://darktide%.gameslantern%.com/builds/[%w%-]+")
				and detail.url or nil
		end

		Community.queue(payload)
	end

	-- Withdrawals are owed the same way votes are, and are just as easy to lose
	-- by closing the game inside the send delay.
	local taken_back = Votes.pending_withdrawals()

	for i = 1, #taken_back do
		local vote = taken_back[i]

		Community.queue_withdrawal(
			Votes.install_id(), vote.template, vote.archetype, vote.mode)
	end

	-- Backings are owed the same way, and were the last write on this path with
	-- no record of whether they landed. Not queued: upvote_build targets a
	-- different row than any vote, so there is nothing to coalesce with.
	local backings = Votes.pending_backings and Votes.pending_backings() or {}

	for i = 1, #backings do
		local backing = backings[i]

		Community.upvote_build({
			install_id = Votes.install_id(),
			build_url = backing.url,
			weapon = backing.template,
			archetype = backing.archetype,
			mode = backing.mode,
			remove = backing.remove,
		})
	end

	if #owed > 0 or #taken_back > 0 or #backings > 0 then
		mod:info("resending %d vote(s), %d withdrawal(s) and %d build backing(s) left over from a previous session",
			#owed, #taken_back, #backings)
	end
end

-- DMF calls this every frame, whether or not any panel is open. The vote outbox
-- is drained from here for exactly that reason: closing the inventory twenty
-- seconds after voting must still send it.
mod.update = function (dt)
	-- Ahead of the enabled check, so a mod toggled off and on again cannot come
	-- back holding answers about items that were upgraded in between. The memo
	-- is only ever valid for the frame it was filled on.
	forget_finished_memo()

	-- DMF keeps calling update while the mod is toggled off. Nothing may leave
	-- the machine from a disabled mod; on_unload's flush still covers a queued
	-- vote if the game closes before it is re-enabled.
	if not mod:is_enabled() then
		return
	end

	pcall(resend_pending_votes)
	pcall(Community.tick, dt)
end

-- Anything still waiting when the game shuts down goes now. The vote is already
-- on disk, but nothing re-sends it on the next launch yet, so a queued vote lost
-- here would be lost for good.
mod.on_unload = function ()
	pcall(Community.flush)
end
