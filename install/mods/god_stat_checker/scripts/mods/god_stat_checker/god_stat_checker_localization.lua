-- NOTE: DMF runs localized strings through string.format WHEN mod:localize is
-- called with arguments -- so a literal percent sign in those must be %%.
-- Setting *_description strings are the exception: DMF reads them raw
-- (quick_localize, no format pass), so a %% there would RENDER as %%.
local localization = {
	mod_name = {
		en = "God Stat Checker",
	},
	-- Kept SHORT. DMF renders this inline above the first widgets without
	-- reserving space for it, so a long paragraph overruns the controls. The
	-- colour meanings live on the colour groups below, where each has room.
	mod_description = {
		en = "Colors weapon cards by roll quality so you can scan a shop at a glance. Every weapon's five bars share a 380-point budget, so one always rolls low - a god roll dumps that low roll on the stat that matters least. Curios are graded too, on how close their one stat rolled to its maximum. The detail panel explains every call. Community voting is opt-in.",
	},

	opt_display_enabled = {
		en = "Show God Stat Checker",
	},
	opt_display_enabled_description = {
		en = "Master switch. Turn this off and item cards go back to their normal rarity colors and the detail panel section disappears, so you can read consecration level as usual. The toggle key flips this.",
	},

	opt_toggle_keybind = {
		en = "Toggle key",
	},
	opt_toggle_keybind_description = {
		en = "Flips the master switch above without leaving the inventory. Repaints the cards on screen and redraws the open weapon straight away, including the second panel when you are comparing. Defaults to Left Ctrl + H, since G is the game's own compare key.",
	},

	opt_evaluate_mode = {
		en = "Judge stats as",
	},
	opt_evaluate_mode_description = {
		en = "Potential judges the weapon by what it will reach at max Expertise, so fresh drops can be graded before you spend anything on them. Current judges it as it stands right now.",
	},
	opt_evaluate_mode_potential = {
		en = "Potential (at max Expertise)",
	},
	opt_evaluate_mode_current = {
		en = "Current",
	},

	opt_threshold = {
		en = "God roll threshold (%%)",
	},
	opt_threshold_description = {
		en = "Every stat other than the lowest one must be at least this high for the weapon to count as a god spread. 80 is the game's per-stat cap, so 80 means a true 80/80/80/80/dump roll rated 380. Lower it to catch near-misses - the total-rating requirement relaxes with it.",
	},

	opt_show_detail_panel = {
		en = "Explain in the weapon detail panel",
	},
	opt_show_detail_panel_description = {
		en = "Adds a section under the stat bars naming the dump stat, and for weapons with more than one valid dump stat, what each option is good for.",
	},

	opt_mark_wrong_dump = {
		en = "Color wrong-dump rolls brown",
	},
	opt_mark_wrong_dump_description = {
		en = "A weapon with every stat maxed except one, where that one is a stat you actually wanted. Turn this off to leave them at their normal rarity color.",
	},

	opt_mark_black = {
		en = "Color everything else black",
	},
	opt_mark_black_description = {
		en = "Weapons that are not a god spread at all. Turn this off to leave them at their normal rarity color and only highlight the good ones.",
	},

	sort_god_roll_tiers = {
		en = "God Roll Tiers",
	},

	opt_compat_bi = {
		en = "Compatibility: Better Inv",
	},
	opt_compat_bi_description = {
		en = "Options that only apply while the BetterInventory mod is installed and enabled.",
	},
	opt_bi_tier_names_always = {
		en = "Tier name colors always on",
	},
	opt_test = {
		en = "Experimental",
	},
	opt_test_description = {
		en = "Features being tried out. Everything here is off by default, may change between releases, and is safe to toggle freely -- feedback on the mod page decides what graduates to a real feature.",
	},
	opt_test_maxout_scheme = {
		en = "Max-out scheme: red = god roll + maxed",
	},
	opt_test_maxout_scheme_description = {
		en = "A god roll on a finished weapon - max Empowerment, top consecration tier, every perk and blessing at max rank (curios: top tier with maxed perks) - wears the Sainted red as its card color, so gold means \"best dump stat, still improvable\" and red means \"best dump stat, finished\". Works on its own, no other mod needed; the red is the \"Tier text - Sainted\" color below. Wrong-dump cards keep the usual ladder and black. Follows the card coloring style: with \"Name = roll grade\" the red lands on the name instead, and with \"No coloring\" it does nothing. Suggested by Atohmik on the mod page.",
	},
	opt_test_auto_god_sort = {
		en = "Open grids sorted by God Roll Tiers",
	},
	opt_test_auto_god_sort_description = {
		en = "The inventory and vendor grids select the \"God Roll Tiers\" sort automatically when they open, instead of your last-used sort.",
	},
	opt_test_sainted_sort_first = {
		en = "Sort maxed god rolls first",
	},
	opt_test_sainted_sort_first_description = {
		en = "Within the \"God Roll Tiers\" sort, finished (fully maxed) god rolls rank above god rolls still being improved. Finished means max Empowerment, top consecration tier and every perk and blessing at max rank - judged by this mod itself, no other mod needed.",
	},

	opt_bi_tier_names_always_description = {
		en = "Keeps the consecration tier color (orange for Transcendent, purple for Exalted, and so on) on weapon names at all times -- even with the display toggle (Ctrl+H) off, and whatever the card coloring style, \"No coloring\" included. A name color you set in BetterInventory's own customizer still wins.",
	},

	opt_min_rarity = {
		en = "Minimum rarity to grade",
	},
	opt_min_rarity_description = {
		en = "Weapons and curios below this rarity are left alone entirely. 0 grades everything.",
	},

	opt_card_style = {
		en = "Card coloring style",
	},
	opt_card_style_description = {
		en = "How weapon cards wear their colors. \"Roll grade\" is this mod's verdict: gold god roll, silver/bronze near-miss, black wrong dump, pink anomaly. \"Tier color\" is the consecration tier: orange Transcendent, purple Exalted, and so on. The colored name is the tier word -- or the weapon name itself when BetterInventory's grid is active. The detail panel grades the weapon whichever style you pick, and the \"Tier name colors always on\" compat option, if enabled, keeps coloring BetterInventory names under every style here, \"No coloring\" included.",
	},
	opt_card_style_verdict_bg_tier_text = {
		en = "Card = roll grade, name = tier color",
	},
	opt_card_style_verdict_all = {
		en = "Card and name = roll grade",
	},
	opt_card_style_verdict_text_only = {
		en = "Name = roll grade, card untouched",
	},
	opt_card_style_none = {
		en = "No coloring",
	},
	opt_tier_profane_color = {
		en = "Tier text - Profane",
	},
	opt_tier_profane_red = {
		en = "Red",
	},
	opt_tier_profane_green = {
		en = "Green",
	},
	opt_tier_profane_blue = {
		en = "Blue",
	},
	opt_tier_redeemed_color = {
		en = "Tier text - Redeemed",
	},
	opt_tier_redeemed_red = {
		en = "Red",
	},
	opt_tier_redeemed_green = {
		en = "Green",
	},
	opt_tier_redeemed_blue = {
		en = "Blue",
	},
	opt_tier_anointed_color = {
		en = "Tier text - Anointed",
	},
	opt_tier_anointed_red = {
		en = "Red",
	},
	opt_tier_anointed_green = {
		en = "Green",
	},
	opt_tier_anointed_blue = {
		en = "Blue",
	},
	opt_tier_exalted_color = {
		en = "Tier text - Exalted",
	},
	opt_tier_exalted_red = {
		en = "Red",
	},
	opt_tier_exalted_green = {
		en = "Green",
	},
	opt_tier_exalted_blue = {
		en = "Blue",
	},
	opt_tier_transcendent_color = {
		en = "Tier text - Transcendent",
	},
	opt_tier_transcendent_red = {
		en = "Red",
	},
	opt_tier_transcendent_green = {
		en = "Green",
	},
	opt_tier_transcendent_blue = {
		en = "Blue",
	},
	opt_tier_sainted_color = {
		en = "Tier text - Sainted (6th tier)",
	},
	opt_tier_sainted_color_description = {
		en = "The tier above Transcendent, which some mods add for fully maxed items. This mod recognizes it by the tier word itself, whichever mod provides it, and this color is what the tier name and rarity strip wear then. It is also the card color of the experimental max-out scheme. Purely this mod's setting - nothing is read from any other mod.",
	},
	opt_tier_sainted_red = {
		en = "Red",
	},
	opt_tier_sainted_green = {
		en = "Green",
	},
	opt_tier_sainted_blue = {
		en = "Blue",
	},
	opt_gold_color = {
		en = "Gold - god roll, preferred dump stat; on a curio, a perfect roll",
	},
	opt_gold_red = {
		en = "Red",
	},
	opt_gold_green = {
		en = "Green",
	},
	opt_gold_blue = {
		en = "Blue",
	},

	opt_silver_color = {
		en = "Silver - god roll, 2nd best dump stat",
	},
	opt_silver_red = {
		en = "Red",
	},
	opt_silver_green = {
		en = "Green",
	},
	opt_silver_blue = {
		en = "Blue",
	},

	opt_brown_color = {
		en = "Bronze - 3rd best dump stat, and the fade below it; a curio 2+ under max",
	},
	opt_brown_red = {
		en = "Red",
	},
	opt_brown_green = {
		en = "Green",
	},
	opt_brown_blue = {
		en = "Blue",
	},

	opt_curio_flat_color = {
		en = "Light yellow - a curio stat that is always at maximum (Wounds)",
	},
	opt_curio_flat_red = {
		en = "Red",
	},
	opt_curio_flat_green = {
		en = "Green",
	},
	opt_curio_flat_blue = {
		en = "Blue",
	},

	opt_curio_nearmiss_color = {
		en = "Faint yellow - a curio one point off the maximum (the near miss)",
	},
	opt_curio_nearmiss_red = {
		en = "Red",
	},
	opt_curio_nearmiss_green = {
		en = "Green",
	},
	opt_curio_nearmiss_blue = {
		en = "Blue",
	},

	opt_pink_color = {
		en = "Pink - over the rating cap",
	},
	opt_pink_red = {
		en = "Red",
	},
	opt_pink_green = {
		en = "Green",
	},
	opt_pink_blue = {
		en = "Blue",
	},
	opt_black_color = {
		en = "Black - not a god roll",
	},
	opt_black_red = {
		en = "Red",
	},
	opt_black_green = {
		en = "Green",
	},
	opt_black_blue = {
		en = "Blue",
	},

	-- Weapon detail panel
	detail_title = {
		en = "God Stat Checker",
		pl = "God Stat Checker",
	},

	-- The word shown against the section title, in the tier colour. This is what
	-- should be readable at a glance without reading anything else.
	-- Where this roll's dump stat sits in the running order for the weapon.
	-- Title Case: these read as a badge rather than a sentence.
	tier_rank_1 = {
		en = "GodRoll",
		pl = "Idealny roll",
	},
	tier_rank_2 = {
		en = "2nd Best Dump Stat",
		pl = "2. najlepsza statystyka do zaniżenia",
	},
	tier_rank_3 = {
		en = "3rd Best Dump Stat",
		pl = "3. najlepsza statystyka do zaniżenia",
	},
	tier_rank_4 = {
		en = "4th Best Dump Stat",
		pl = "4. najlepsza statystyka do zaniżenia",
	},
	tier_rank_5 = {
		en = "5th Best Dump Stat",
		pl = "5. najlepsza statystyka do zaniżenia",
	},
	tier_unranked = {
		en = "Unrated Dump Stat",
		pl = "Nieoceniona statystyka do zaniżenia",
	},
	tier_not_god = {
		en = "Not a God Roll",
		pl = "To nie jest idealny roll",
	},
	-- Over the budget. The bars are floats shown rounded, so this reads the same
	-- as an ordinary god roll on the card without its own colour.
	tier_exceptional = {
		en = "Over Cap",
		pl = "Ponad limitem",
	},

	-- %s = stat name, first %d = its value, second %d = the threshold
	detail_lowest = {
		en = "Lowest: %s at %d%% - everything else needs %d%%",
		pl = "Najniższa: %s przy %d%% - pozostałe muszą mieć co najmniej %d%%",
	},
	-- first %d = how many stats tied, second %d = the value, third %d = threshold
	detail_lowest_tied = {
		en = "%d stats tied lowest at %d%% - only one may sit below %d%%",
		pl = "%d statystyk ma najniższą wartość %d%% - tylko jedna może być poniżej %d%%",
	},
	-- %s = the rating to one decimal, %d = the cap. Shown on a god roll so the
	-- number behind the rounded bars is visible.
	detail_rating = {
		en = "Rated %s of %d",
		pl = "Ocena %s z %d",
	},
	-- Follows detail_rating on the over-cap call. "Rated 381 of 380" beside a pink
	-- card reads as "you got extra", and the truth is the opposite: the budget is
	-- hard, so if the dump rounds UP past 60 then something else must sit under 80
	-- and round up too. Players report the same weapon reading 60 one moment and
	-- 61 the next for this reason. Say so plainly rather than let a pink card imply
	-- a prize.
	detail_over_cap = {
		en = "Nothing is over budget - two bars rounded up. The 380 points are fixed, so a dump reading just over 60 means another bar sits just under 80. It plays as a 60-dump god roll, a fraction under one rather than over, and the game itself shows this roll as 60 on some screens and 61 on others",
		pl = "Nic nie przekracza budżetu - dwa paski zaokrągliły się w górę. Pula 380 punktów jest stała, więc dump nieco ponad 60 oznacza inny pasek odrobinę poniżej 80. W praktyce to idealny roll z dumpem 60; gra może pokazywać ten sam roll jako 60 albo 61 na różnych ekranach",
	},
	-- first %d = the weapon's rating, second %d = the cap. The spread is right and
	-- it still is not a god roll, which is the one failure people read as a bug.
	detail_under_rating = {
		en = "Rated %d of %d - right shape, missing points, and no upgrade adds them",
		pl = "Ocena %d z %d - układ statystyk jest dobry, ale brakuje punktów i żaden upgrade ich nie doda",
	},
	-- first %d = how many stats are under the bar, second %d = the threshold
	detail_unreachable = {
		en = "%d stats top out below %d%% - this roll can never be a god roll",
		pl = "%d statystyk kończy poniżej %d%% - ten roll nigdy nie będzie idealnym rollem",
	},
	-- first %d = current Damage, second %d = the live game cap
	detail_damage_required = {
		en = "Damage is %d%% - Damage must be the full %d%% to qualify as any GodRoll tier",
		pl = "Obrażenia: %d%% - Obrażenia muszą mieć pełne %d%%, aby broń mogła zostać uznana za idealny roll",
	},

	-- Curio (GADGET) detail panel. One graded number -- the innate trait --
	-- so the tier words are about roll quality, not dump choice. Title Case
	-- badges, same as the weapon tiers.
	curio_tier_perfect = {
		en = "Perfect Roll",
		pl = "Idealny roll",
	},
	-- The Wounds rung. Every wounds curio sits here, because +1 is the whole
	-- roll -- there is no better one to be short of.
	curio_tier_flat = {
		en = "Always Maximum",
		pl = "Zawsze maksimum",
	},
	-- Every rung below the maximum, with %s = how many points short the roll
	-- landed. NEVER "God Stat": this roll is not the god stat, it is a stat
	-- worth keeping that rolled under the ceiling, and the badge is the one line
	-- a player reads without reading anything else. Saying the gap out loud
	-- cannot mislead the way a grade word can.
	curio_tier_below = {
		en = "%s Below Max",
		pl = "%s poniżej maksimum",
	},
	-- The value lines: %s = stat name, %s = its displayed value (with its own
	-- % sign when it is a percentage), %s = the game maximum.
	curio_line_perfect = {
		en = "%s %s - the game maximum (best possible is %s). Nothing rolls higher, and Power rating does not change it",
		pl = "%s %s - maksimum gry (najlepsza możliwa wartość to %s). Nic nie rolluje wyżej, a Power tego nie zmienia",
	},
	curio_line_near = {
		en = "%s %s - one step below the %s maximum. Curios never upgrade, so the gap is permanent",
		pl = "%s %s - o jeden stopień poniżej maksimum %s. Ciekawostek nie można ulepszać, więc ta różnica jest stała",
	},
	curio_line_low = {
		en = "%s %s - short of the %s maximum, and curios never upgrade: this roll is final",
		pl = "%s %s - poniżej maksimum %s. Ciekawostek nie można ulepszać, więc ten roll jest ostateczny",
	},
	-- Wounds is flat +1 at every roll: the trait value only moves item level,
	-- never the bonus, and a LOWER level is cheaper to consecrate. So this
	-- line replaces the grade line outright and never calls the curio bad.
	curio_line_wounds = {
		en = "+1 Wound at every Power - the bonus never varies. Low Power is cheaper to consecrate and refine; high Power rolls better perks",
		pl = "+1 rana na każdym poziomie mocy - bonus nie zmienia się. Niższa moc obniża koszt konsekracji i ulepszeń; wyższa sprzyja lepszym rolkom atutów",
	},
	curio_perks_note = {
		en = "Perks are not graded: Hadron rerolls them freely",
		pl = "Atuty nie są oceniane: u Hadron można je dowolnie przerollować",
	},
	curio_stat_health = {
		en = "Health",
		pl = "Zdrowie",
	},
	curio_stat_toughness = {
		en = "Toughness",
		pl = "Odporność",
	},
	curio_stat_stamina = {
		en = "Stamina",
		pl = "Wytrzymałość",
	},
	curio_stat_wounds = {
		en = "Wounds",
		pl = "Rany",
	},

	opt_sources = {
		en = "Other: where this comes from",
	},
	opt_sources_description = {
		en = "The two sources every built-in recommendation was derived from. Bind a key to open one, or just read the address below.",
	},

	opt_link_guide = {
		en = "Dump stat guide",
	},
	opt_link_guide_description = {
		en = "The community dump stat guide by u/Do0m3d_1804, which the built-in ordering follows where the build sample was thin. steamcommunity.com/sharedfiles/filedetails/?id=3510913179",
	},

	opt_link_builds = {
		en = "Published builds",
	},
	opt_link_builds_description = {
		en = "396 published builds scraped from Games Lantern across all seven classes, which decided the ordering wherever the sample was large enough. Every build the panel links to lives here. darktide.gameslantern.com/builds",
	},

	opt_community = {
		en = "Community Features",
	},

	opt_grading = {
		en = "Grading",
	},
	opt_grading_description = {
		en = "What counts as a god roll and which weapons get graded at all.",
	},
	opt_display = {
		en = "Display",
	},
	opt_display_description = {
		en = "What the grading looks like: the detail panel and the card coloring style.",
	},

	opt_share_votes = {
		en = "Share votes with the community",
	},
	opt_share_votes_description = {
		en = "Off by default. When on, your votes are sent so everyone can see what the community actually dumps, and the panel shows those results. Sent: weapon, stat, class, mod version - plus the blessings, perks and build link if you submit them. Never your name, account or anything identifying. The mod works fully offline without this; you just see the built-in recommendations instead of live ones.",
	},




	community_none = {
		en = "Nobody has recorded this yet - the list fills as players vote",
	},
	-- The other reason the list is empty, and by far the commoner one: sharing
	-- is off by default, and with it off the mod never asks the server anything.
	community_off = {
		en = "Community data is off - turn on sharing in Mod Options to see what others run",
	},
	-- Shown in place of a stat's expanded list if building it threw. The panel
	-- above it survives; the log says why this part did not.
	expand_failed = {
		en = "Could not load this list - see the mod log",
	},
	-- first %s = class, second %s = difficulty. Makes clear this list is filtered,
	-- unlike the sample count on the stat row above it.
	-- First %s = class, second = the difficulty the share counts. The gear and
	-- builds below deliberately span every difficulty, tagged per row.
	-- An expanded configuration whose submissions carried no perks. Without
	-- this the row opens into nothing, which reads as a broken control.
	community_no_perks = {
		en = "No perks recorded for this setup yet",
	},
	community_scope = {
		en = "Showing %s only - the count above is every class",
	},

	-- Class names, keyed by the archetype name the game reports.
	class_veteran = {
		en = "Veteran",
	},
	class_zealot = {
		en = "Zealot",
	},
	class_psyker = {
		en = "Psyker",
	},
	class_ogryn = {
		en = "Ogryn",
	},
	class_adamant = {
		en = "Arbites",
	},
	class_broker = {
		en = "Hive Scum",
	},
	class_cryptic = {
		en = "Skitarii",
	},
	class_dauntless = { en = "Sister Novitiate", pl = "Siostra Nowicjuszka" },
	class_unknown = {
		en = "your class",
	},
	community_open_build = {
		en = "open in browser",
	},

	-- Detailed submit. Every field is optional; the vote is already recorded.
	submit_open = {
		en = "Add what you run",
	},
	submit_close = {
		en = "Close",
	},
	submit_why = {
		en = "why",
	},
	submit_using = {
		en = "Using",
	},
	submit_update = {
		en = "Update what you run",
	},
	-- First %s = the gear sent, second = the tagged difficulties it went to.
	-- Shown in the submit form when the weapon is below Transcendent: the vote
	-- and link still send, the gear does not.
	submit_gear_incomplete = {
		en = "Below Transcendent - blessings and perks are not recorded until the loadout is complete",
	},
	submit_yours = {
		en = "Yours - %s",
	},
	submit_yours_gearless = {
		en = "no blessings recorded",
	},
	submit_saved_mark = {
		en = "saved",
	},
	submit_saved_notice = {
		en = "God Stat Checker: your setup was saved",
	},
	-- Shown once per session, the first time you vote while opted out. Voting
	-- still works and still marks your tick -- it just goes nowhere else. Says how
	-- to turn sharing on AND how to silence this, because someone who meant to opt
	-- out should not be nagged about it every session.
	share_off_notice = {
		en = "God Stat Checker: vote saved on this machine only, not sent. Mod Options > God Stat Checker > Community features > \"Share votes with the community\" to send it and see live results. Turn off \"Tell me when a vote is not shared\" there to hide this message.",
	},

	opt_notify_share_off = {
		en = "Tell me when a vote is not shared",
	},
	opt_notify_share_off_description = {
		en = "Every vote pressed while sharing is off gets a notice saying why nothing was recorded. Turn this off to press in silence.",
	},
	submit_link = {
		en = "Build link",
	},
	submit_link_paste = {
		en = "click to paste",
	},
	submit_link_ok = {
		en = "attached",
	},
	submit_link_bad = {
		en = "not a build link",
	},
	submit_link_unavailable = {
		en = "needs a text field",
	},
	submit_confirm = {
		en = "Save these details",
	},

	reason_no_sprint = {
		en = "I never sprint with this",
	},
	reason_dodge_capped = {
		en = "Dodges are already capped",
	},
	reason_blessing_covers = {
		en = "A blessing covers it",
	},
	reason_talents_carry = {
		en = "Talents carry it, not the weapon",
	},
	reason_single_target = {
		en = "Single-target weapon, cleave is wasted",
	},
	reason_plentiful = {
		en = "There is plenty of it already",
	},
	-- The configuration row opens its list when pressed, so the marker leads the
	-- row rather than sitting at the far right where it read as decoration.
	community_running_closed = {
		en = "[+] %d running",
	},
	community_running_open = {
		en = "[-] %d running",
	},
	-- The build row's left column IS the upvote button. [^] casts one, [v] takes
	-- it back -- without a marker it looked like a statistic.
	community_upvoted = {
		en = "[v] %d up",
	},
	-- %d = upvotes cast inside this mod. Kept apart from the build's own likes on
	-- Games Lantern: merging them read as one number nobody could interpret.
	community_upvotes = {
		en = "[^] %d up",
	},
	-- %d = the build's like count on Games Lantern. In the right-hand column, so
	-- the left is always "what this community thinks" and the right is always
	-- "where it came from".
	community_likes_meta = {
		en = "%d likes - open",
	},
	-- Pager. First %d = the page you are on, second = how many there are.
	builds_page = {
		en = "%d/%d",
	},
	-- Shown when a keybind was refused for being a bare mouse button. Without
	-- the notice the widget just appears not to take, which reads as broken.
	keybind_refused = {
		en = "God Stat Checker: that key is your mouse button - bound here, every click in the menus would trigger this instead of clicking. Add a modifier like Ctrl, or pick another key.",
	},
	-- The mark cycle on the configuration pager: [All] -> [Mk II] -> [Mk X]...
	marks_label = {
		en = "Mark:",
	},
	marks_all = {
		en = "All",
	},
	-- Fallback when the game's template name does not carry a readable mark:
	-- shown as e.g. "M2".
	marks_prefix = {
		en = "M",
	},
	-- Prefixes the sort. On its own the order read as a caption rather than a
	-- control, so nobody pressed it.
	builds_sort_label = {
		en = "Sort by:",
	},
	-- Which order the build list is in. Named rather than shown as an arrow: the
	-- two orders disagree often, so which one you are looking at matters.
	builds_sort_up = {
		en = "by upvotes here",
	},
	builds_sort_likes = {
		en = "by likes on site",
	},
	-- %s = a perk, %d = how many in this configuration run it. Perks no longer
	-- split a configuration, so this says what the group runs rather than what one
	-- person happened to pick.
	community_perk = {
		en = "%s (%d)",
	},
	-- %d = every build that dumps this stat, for your class: the ones people here
	-- linked and the ones the mod ships with, in one list. They used to be two,
	-- and which list a build landed in told the reader nothing useful.
	builds_header = {
		en = "Builds dumping this stat: (%d)",
	},

	-- Cross-mark advice. %s = the mark whose curated data calls this exact
	-- dump its best. A mark swap carries the roll unchanged, so buy first,
	-- swap after.
	detail_better_mark = {
		en = "God roll for %s - swap Marks after buying.",
		pl = "Idealny roll dla %s - po zakupie zmień Mk.",
	},
	-- %s = the balanced requirement, built from the family data, e.g.
	-- "68+ Thermal Resistance / 72+ Charge Rate".
	detail_balanced_near = {
		en = "Near balanced ideal: %s -- within leniency, just under the mark.",
		pl = "Blisko idealnego balansu: %s - mieści się w tolerancji, ale jest lekko poniżej celu.",
	},
	detail_balanced = {
		en = "Balanced ideal met: %s",
		pl = "Idealny balans spełniony: %s",
	},
	-- First %d = votes in this bucket so far, second %d = the sample size at
	-- which votes start ordering the ladder instead of the curated guide.
	collecting_votes = {
		en = "%d/%d votes - curated advice shown until then",
		pl = "%d/%d głosów - do tego progu wyświetlana jest rekomendacja poradnika",
	},

	opt_guide_first = {
		en = "Order dump stats by the guide's pick first",
	},
	opt_guide_first_description = {
		en = "Off, the built-in list is ordered by what published builds actually run, with the guide as tiebreak - today's behavior. On, the dump stat guide's own pick leads the list for weapons where it names one. Community votes past the sample bar still outrank both, and your own overrides outrank everything.",
	},

	opt_finished_sainted = {
		en = "Mark fully finished items as Sainted",
	},
	opt_finished_sainted_description = {
		en = "Off by default. When on, an item with nothing left to upgrade - max Empowerment, top consecration, every perk and blessing at max rank - shows the sixth consecration tier's name and color on its tier text, whatever its roll grades. This is the mod's own audit of the game's upgrade caps; no other mod is involved. The card body keeps its usual grade color.",
	},

	-- Our own name for the sixth consecration tier, used only when nothing
	-- else installed registers one (loc_item_weapon_rarity_6).
	sainted_word = {
		en = "Sainted",
	},

	-- The short tag on a stat row whose place comes from the player's own
	-- override rather than the shared data.
	override_short = {
		en = "your override",
		pl = "twoja reguła",
	},
	-- The provenance line on the panel: this verdict is the player's own rule.
	override_line = {
		en = "Graded by your personal override - not the guide, builds or votes. /gsc_overrides lists yours.",
		pl = "Ocena według twojej własnej reguły - nie poradnika, buildów ani głosów. /gsc_overrides pokazuje twoje reguły.",
	},

	-- Chat command descriptions, shown by DMF's command listing.
	cmd_override_desc = {
		en = "Set a personal dump stat: /gsc_override <stat> for the weapon whose panel is open, or /gsc_override <weapon name> <stat> [second stat for a split]",
	},
	cmd_overrides_desc = {
		en = "List your personal dump stat overrides",
	},
	cmd_override_clear_desc = {
		en = "Clear a personal dump stat override: /gsc_override_clear with a weapon panel open, or /gsc_override_clear <weapon name or 'all'>",
	},

	-- Command replies. Every command answers with one of these; none may fail
	-- silently.
	override_usage = {
		en = "Usage: /gsc_override <stat> [second stat] for the weapon whose panel is open, or /gsc_override <weapon> <stat>. The weapon is the name on the card ('infantry autogun', 'infantry autogun mk v'), the word 'this', or a template id.",
	},
	override_clear_usage = {
		en = "Usage: /gsc_override_clear with a weapon panel open, or /gsc_override_clear <weapon name, 'this' or 'all'>",
	},
	override_unknown_weapon = {
		en = "No weapon called '%s'. Type the name on the card ('infantry autogun', 'combat blade mk iii'), or the template id (ogryn_thumper_p1_m2 for the mark, ogryn_thumper_p1 for the family), or open the weapon's panel and use /gsc_override <stat>.",
	},
	-- The name matched several weapons. Listing them is the whole point: the
	-- player picks one instead of guessing at a longer spelling.
	override_ambiguous_weapon = {
		en = "'%s' matches %d weapons: %s. Type more of the name, or open the one you mean and use /gsc_override <stat>.",
	},
	override_more_matches = {
		en = "and %d more",
	},
	-- Read as a stat it is not one this weapon has; read as a weapon it names
	-- nothing. Both readings are reported, because saying only one of them
	-- sends the player looking in the wrong place.
	override_neither = {
		en = "'%s' is not one of %s's stats, and no weapon has that name. That weapon's stats: %s",
	},
	override_no_panel = {
		en = "No weapon detail panel is open. Open a weapon and type /gsc_override <stat>, or name the weapon: /gsc_override <weapon> <stat>.",
	},
	override_two_panels = {
		en = "Two weapons are on screen: %s. Name the one you mean, or close the comparison.",
	},
	override_unknown_stat = {
		en = "'%s' is not a stat %s has. Its stats: %s",
	},
	override_same_stat = {
		en = "That names %s twice - a split needs two different stats.",
	},
	override_set = {
		en = "Override saved: %s now dumps %s. It replaces the guide, builds and votes for that weapon; /gsc_override_clear removes it.",
	},
	override_set_split = {
		en = "Override saved: %s now splits %s and %s instead of dumping either. It replaces the guide, builds and votes for that weapon; /gsc_override_clear removes it.",
	},
	override_list_empty = {
		en = "No personal overrides set. /gsc_override <weapon> <stat> adds one.",
	},
	override_list_header = {
		en = "Your %d personal override(s) - these replace the shared data:",
	},
	override_none = {
		en = "No override set for '%s'. /gsc_overrides lists what you have.",
	},
	override_cleared = {
		en = "Override cleared: %s follows the shared data again.",
	},
	override_cleared_all = {
		en = "All %d override(s) cleared - everything follows the shared data again.",
	},

	-- The same feature from the options page: three dropdowns and two action
	-- rows, calling the same functions the chat commands call.
	opt_overrides = {
		en = "Personal overrides",
	},
	opt_overrides_description = {
		en = "Your own dump stat for a weapon, set without typing a command. Pick the weapon, pick the stat it should dump, then trigger Apply. Your rule replaces the guide, published builds and community votes for that weapon, and it stays personal - it is never shared or voted with. The same rules can be set with /gsc_override and listed with /gsc_overrides.",
	},
	opt_override_weapon = {
		en = "Weapon",
	},
	opt_override_weapon_description = {
		en = "Every weapon, plus one entry per family. A family entry covers every Mark of that weapon; a Mark entry covers only that Mark and beats the family rule.",
	},
	opt_override_stat = {
		en = "Dump stat",
	},
	opt_override_stat_description = {
		en = "The stat this weapon should roll LOW. Every stat in the game is listed here, because this list is built once at startup and cannot follow the weapon you pick - Apply refuses a stat the chosen weapon does not have and names the ones it does.",
	},
	opt_override_stat_two = {
		en = "Second dump stat",
	},
	opt_override_stat_two_description = {
		en = "Leave this at (none) for an ordinary single dump stat. Choosing a second stat makes the rule a split: the weapon is graded on both stats sitting near the bar together, which is how the built-in split recommendations are graded.",
	},
	opt_override_apply = {
		en = "Apply the override above",
	},
	opt_override_apply_description = {
		en = "Trigger this row to save the rule for the weapon selected above. There is no button widget in the mod framework, so this is a keybind - trigger it from this row, or bind a key if you set overrides often. The answer arrives as a notification, and says exactly what was saved or why it was refused.",
	},
	opt_override_clear = {
		en = "Clear the override for that weapon",
	},
	opt_override_clear_description = {
		en = "Removes the rule for the weapon selected above, so it follows the shared data again. If that Mark has no rule of its own but its family does, this clears the family rule. Use /gsc_override_clear all to remove every rule at once.",
	},
	-- The sentinel row on the weapon dropdown; also what Apply and Clear say
	-- when it is still the selection.
	override_menu_pick_weapon = {
		en = "- select a weapon -",
	},
	override_menu_pick_weapon_first = {
		en = "Select a weapon in the Personal overrides group first, then apply.",
	},
	-- A family row, covering every Mark of that weapon.
	override_menu_family = {
		en = "%s (all Marks)",
	},
	-- The sentinel row on the second stat dropdown: one dump stat, not a split.
	override_menu_no_stat = {
		en = "(none)",
	},

}


-- JPL-POLISH-MENU-OVERRIDES
local _jpl_pl = {
	["mod_description"] = "Koloruje karty broni według jakości rolla, aby dało się szybko ocenić ofertę sklepu. Pięć statystyk każdej broni dzieli pulę 380 punktów, więc jedna zawsze wypada słabiej - idealny roll „zrzuca” niski wynik na najmniej istotną statystykę. Ciekawostki są oceniane według tego, jak blisko ich pojedyncza statystyka trafiła maksimum. Panel szczegółów wyjaśnia każdą ocenę. Głosowanie społecznościowe jest opcjonalne.",
	["mod_name"] = "God Stat Checker",
	["opt_bi_tier_names_always"] = "Zawsze koloruj nazwy tierów",
	["opt_black_blue"] = "Niebieski",
	["opt_black_color"] = "Czarny - to nie jest idealny roll",
	["opt_black_green"] = "Zielony",
	["opt_black_red"] = "Czerwony",
	["opt_brown_blue"] = "Niebieski",
	["opt_brown_color"] = "Brązowy - 3. najlepsza statystyka do zrzutu i słabsze; ciekawostki co najmniej 2 poniżej maksimum",
	["opt_brown_green"] = "Zielony",
	["opt_brown_red"] = "Czerwony",
	["opt_card_style"] = "Styl kolorowania kart",
	["opt_card_style_none"] = "Bez kolorowania",
	["opt_card_style_verdict_all"] = "Karta i nazwa = ocena rolla",
	["opt_card_style_verdict_bg_tier_text"] = "Karta = ocena rolla, nazwa = kolor tieru",
	["opt_card_style_verdict_text_only"] = "Nazwa = ocena rolla, karta bez zmian",
	["opt_community"] = "Funkcje społecznościowe",
	["opt_compat_bi"] = "Zgodność: Better Inventory",
	["opt_curio_flat_blue"] = "Niebieski",
	["opt_curio_flat_color"] = "Jasnożółty - statystyka ciekawostki, która zawsze ma maksimum (rany)",
	["opt_curio_flat_green"] = "Zielony",
	["opt_curio_flat_red"] = "Czerwony",
	["opt_curio_nearmiss_blue"] = "Niebieski",
	["opt_curio_nearmiss_color"] = "Bladożółty - ciekawostki o 1 punkt poniżej maksimum",
	["opt_curio_nearmiss_green"] = "Zielony",
	["opt_curio_nearmiss_red"] = "Czerwony",
	["opt_display"] = "Wyświetlanie",
	["opt_display_enabled"] = "Pokaż God Stat Checker",
	["opt_evaluate_mode"] = "Oceniaj statystyki jako",
	["opt_evaluate_mode_current"] = "Aktualne",
	["opt_evaluate_mode_potential"] = "Potencjalne (przy maks. Expertise)",
	["opt_finished_sainted"] = "Oznacz w pełni ukończone przedmioty jako Sainted",
	["opt_gold_blue"] = "Niebieski",
	["opt_gold_color"] = "Złoty - idealny roll, preferowana statystyka do zrzutu; dla ciekawostek: idealny roll",
	["opt_gold_green"] = "Zielony",
	["opt_gold_red"] = "Czerwony",
	["opt_grading"] = "Ocena",
	["opt_guide_first"] = "Najpierw ustawiaj statystyki do zrzutu według poradnika",
	["opt_link_builds"] = "Opublikowane buildy",
	["opt_link_guide"] = "Poradnik statystyki do zrzutu",
	["opt_mark_black"] = "Koloruj wszystko pozostałe na czarno",
	["opt_mark_wrong_dump"] = "Koloruj rolle ze złą statystyką do zrzutu na brązowo",
	["opt_min_rarity"] = "Minimalna rzadkość do oceny",
	["opt_notify_share_off"] = "Powiadamiaj, gdy głos nie jest udostępniany",
	["opt_override_apply"] = "Zastosuj powyższe nadpisanie",
	["opt_override_clear"] = "Usuń nadpisanie dla tej broni",
	["opt_override_stat"] = "Statystyka do zrzutu",
	["opt_override_stat_two"] = "Druga statystyka do zrzutu",
	["opt_override_weapon"] = "Broń",
	["opt_overrides"] = "Własne nadpisania",
	["opt_pink_blue"] = "Niebieski",
	["opt_pink_color"] = "Różowy - ponad limit ratingu",
	["opt_pink_green"] = "Zielony",
	["opt_pink_red"] = "Czerwony",
	["opt_share_votes"] = "Udostępniaj głosy społeczności",
	["opt_show_detail_panel"] = "Wyjaśniaj ocenę w panelu szczegółów broni",
	["opt_silver_blue"] = "Niebieski",
	["opt_silver_color"] = "Srebrny - idealny roll, 2. najlepsza statystyka do zrzutu",
	["opt_silver_green"] = "Zielony",
	["opt_silver_red"] = "Czerwony",
	["opt_sources"] = "Inne: źródła danych",
	["opt_test"] = "Eksperymentalne",
	["opt_test_auto_god_sort"] = "Otwieraj siatki posortowane według tierów idealnego rolla",
	["opt_test_maxout_scheme"] = "Schemat max-out: czerwony = idealny roll + maksimum",
	["opt_test_sainted_sort_first"] = "Sortuj ukończone idealne rolle jako pierwsze",
	["opt_threshold"] = "Próg idealnego rolla (%%)",
	["opt_tier_anointed_blue"] = "Niebieski",
	["opt_tier_anointed_color"] = "Tekst tieru - Anointed",
	["opt_tier_anointed_green"] = "Zielony",
	["opt_tier_anointed_red"] = "Czerwony",
	["opt_tier_exalted_blue"] = "Niebieski",
	["opt_tier_exalted_color"] = "Tekst tieru - Exalted",
	["opt_tier_exalted_green"] = "Zielony",
	["opt_tier_exalted_red"] = "Czerwony",
	["opt_tier_profane_blue"] = "Niebieski",
	["opt_tier_profane_color"] = "Tekst tieru - Profane",
	["opt_tier_profane_green"] = "Zielony",
	["opt_tier_profane_red"] = "Czerwony",
	["opt_tier_redeemed_blue"] = "Niebieski",
	["opt_tier_redeemed_color"] = "Tekst tieru - Redeemed",
	["opt_tier_redeemed_green"] = "Zielony",
	["opt_tier_redeemed_red"] = "Czerwony",
	["opt_tier_sainted_blue"] = "Niebieski",
	["opt_tier_sainted_color"] = "Tekst tieru - Sainted (6. tier)",
	["opt_tier_sainted_green"] = "Zielony",
	["opt_tier_sainted_red"] = "Czerwony",
	["opt_tier_transcendent_blue"] = "Niebieski",
	["opt_tier_transcendent_color"] = "Tekst tieru - Transcendent",
	["opt_tier_transcendent_green"] = "Zielony",
	["opt_tier_transcendent_red"] = "Czerwony",
	["opt_toggle_keybind"] = "Klawisz włącz/wyłącz",
	["opt_display_enabled_description"] = "Główny przełącznik. Po wyłączeniu karty przedmiotów wracają do zwykłych kolorów rzadkości, a sekcja w panelu szczegółów znika, dzięki czemu poziom konsekracji znów jest czytelny jak standardowo. Klawisz przełączania zmienia właśnie tę opcję.",
	["opt_toggle_keybind_description"] = "Przełącza główną opcję powyżej bez wychodzenia z ekwipunku. Od razu odświeża kolory kart i otwartą broń, także drugi panel podczas porównywania. Domyślnie Lewy Ctrl + H, ponieważ G jest klawiszem porównania w grze.",
	["opt_evaluate_mode_description"] = "Potencjalne ocenia broń według tego, co osiągnie przy maksymalnym Expertise, więc świeże dropy można ocenić, zanim wydasz na nie cokolwiek. Aktualne ocenia broń w jej obecnym stanie.",
	["opt_threshold_description"] = "Każda statystyka poza najniższą musi osiągać co najmniej ten próg, aby układ został uznany za idealny roll. 80 to limit pojedynczej statystyki w grze, więc 80 oznacza prawdziwy układ 80/80/80/80/dump o ratingu 380. Obniż próg, aby łapać bliskie trafienia - wraz z nim łagodnieje też wymaganie całkowitego ratingu.",
	["opt_show_detail_panel_description"] = "Dodaje pod paskami statystyk sekcję wskazującą statystykę do zrzutu oraz - dla broni z więcej niż jedną poprawną opcją - wyjaśnienie, do czego nadaje się każda z nich.",
	["opt_mark_wrong_dump_description"] = "Broń ma prawie wszystkie statystyki maksymalne, ale nisko wypadła akurat statystyka, na której ci zależało. Wyłącz tę opcję, aby takie rolle zachowały zwykły kolor rzadkości.",
	["opt_mark_black_description"] = "Bronie, które w ogóle nie mają układu idealnego rolla. Wyłącz tę opcję, aby zachowały zwykły kolor rzadkości i podświetlane były tylko dobre rolle.",
	["opt_compat_bi_description"] = "Opcje działające tylko wtedy, gdy mod BetterInventory jest zainstalowany i włączony.",
	["opt_test_description"] = "Funkcje w trakcie testów. Wszystko tutaj jest domyślnie wyłączone, może zmieniać się między wersjami i można bezpiecznie przełączać te opcje. Opinie na stronie moda decydują, które funkcje trafią do głównego zestawu.",
	["opt_test_maxout_scheme_description"] = "Idealny roll na ukończonej broni - maksymalne Empowerment, najwyższy tier konsekracji oraz wszystkie atuty i błogosławieństwa na maksymalnej randze (dla ciekawostek: najwyższy tier i maksymalne atuty) - dostaje czerwony kolor Sainted. Złoty oznacza więc „najlepszy dump stat, ale przedmiot można jeszcze ulepszyć”, a czerwony „najlepszy dump stat i przedmiot ukończony”. Działa samodzielnie, bez innych modów; używany jest kolor „Tekst tieru - Sainted” poniżej. Rolle ze złą statystyką do zrzutu zachowują zwykłą drabinkę i czerń. Ustawienie respektuje styl kolorowania kart: przy „Nazwa = ocena rolla” czerwony trafia na nazwę, a przy „Bez kolorowania” nic nie zmienia. Pomysł Atohmika ze strony moda.",
	["opt_test_auto_god_sort_description"] = "Siatki ekwipunku i sprzedawców automatycznie wybierają sortowanie „Tiery idealnego rolla” po otwarciu zamiast ostatnio używanego sortowania.",
	["opt_test_sainted_sort_first_description"] = "W sortowaniu „Tiery idealnego rolla” ukończone idealne rolle są ustawiane przed tymi, które nadal można ulepszać. Ukończony przedmiot ma maksymalne Empowerment, najwyższy tier konsekracji oraz każdy atut i błogosławieństwo na maksymalnej randze - ocenia to sam mod, bez udziału innych modów.",
	["opt_bi_tier_names_always_description"] = "Zawsze zachowuje kolor tieru konsekracji na nazwach broni (np. pomarańczowy dla Transcendent, fioletowy dla Exalted), nawet gdy wyświetlanie moda jest wyłączone skrótem Ctrl+H i niezależnie od stylu kolorowania kart, także przy „Bez kolorowania”. Własny kolor nazwy ustawiony w BetterInventory nadal ma pierwszeństwo.",
	["opt_min_rarity_description"] = "Bronie i ciekawostki poniżej tej rzadkości są całkowicie pomijane. Wartość 0 ocenia wszystko.",
	["opt_card_style_description"] = "Określa, jak kolory są nakładane na karty broni. „Ocena rolla” to werdykt tego moda: złoty idealny roll, srebrne/brązowe bliskie trafienia, czarny zły dump i różowa anomalia. „Kolor tieru” to tier konsekracji: pomarańczowy Transcendent, fioletowy Exalted itd. Kolorowana nazwa to słowo tieru - albo nazwa broni, gdy aktywna jest siatka BetterInventory. Panel szczegółów ocenia broń niezależnie od wybranego stylu, a opcja zgodności „Zawsze koloruj nazwy tierów”, jeśli jest włączona, utrzymuje kolory nazw BetterInventory w każdym stylu, także przy „Bez kolorowania”.",
	["opt_tier_sainted_color_description"] = "Tier powyżej Transcendent, dodawany przez niektóre mody dla w pełni wymaksowanych przedmiotów. Ten mod rozpoznaje go po samej nazwie tieru, niezależnie od tego, który mod ją dostarcza. Ten kolor jest wtedy używany dla nazwy tieru i paska rzadkości. Jest też kolorem karty w eksperymentalnym schemacie max-out. To ustawienie należy wyłącznie do tego moda - nic nie jest odczytywane z innych modów.",
	["opt_sources_description"] = "Dwa źródła, z których wyprowadzono wszystkie wbudowane rekomendacje. Przypisz klawisz, aby otworzyć wybrane źródło, albo po prostu przeczytaj adres poniżej.",
	["opt_link_guide_description"] = "Społecznościowy poradnik statystyk do zrzutu autorstwa u/Do0m3d_1804. Wbudowane sortowanie korzysta z niego tam, gdzie próbka buildów była zbyt mała. steamcommunity.com/sharedfiles/filedetails/?id=3510913179",
	["opt_link_builds_description"] = "396 opublikowanych buildów zebranych z Games Lantern dla wszystkich siedmiu klas. Tam, gdzie próbka była wystarczająco duża, to one wyznaczyły kolejność. Każdy build linkowany przez panel znajduje się tutaj: darktide.gameslantern.com/builds",
	["opt_grading_description"] = "Określa, co liczy się jako idealny roll i które bronie w ogóle są oceniane.",
	["opt_display_description"] = "Określa sposób prezentacji oceny: panel szczegółów oraz styl kolorowania kart.",
	["opt_share_votes_description"] = "Domyślnie wyłączone. Po włączeniu twoje głosy są wysyłane, aby wszyscy mogli zobaczyć, jakie statystyki społeczność faktycznie zrzuca, a panel pokazuje te wyniki. Wysyłane są: broń, statystyka, klasa i wersja moda, a przy szczegółowym zgłoszeniu także błogosławieństwa, atuty i link do buildu. Nigdy nazwa gracza, konto ani dane identyfikujące. Mod działa w pełni offline; bez udostępniania widzisz po prostu wbudowane rekomendacje zamiast wyników na żywo.",
	["opt_notify_share_off_description"] = "Każde oddanie głosu przy wyłączonym udostępnianiu pokazuje komunikat wyjaśniający, dlaczego nic nie wysłano. Wyłącz tę opcję, aby głosować bez tych powiadomień.",
	["opt_guide_first_description"] = "Wył.: wbudowana lista jest sortowana według tego, czego faktycznie używają opublikowane buildy, a poradnik rozstrzyga remisy - tak działa to domyślnie. Wł.: dla broni opisanych w poradniku jego własny wybór statystyki do zrzutu trafia na początek listy. Głosy społeczności po przekroczeniu wymaganego progu próby nadal mają pierwszeństwo przed oboma źródłami, a twoje własne nadpisania mają pierwszeństwo przed wszystkim.",
	["opt_finished_sainted_description"] = "Domyślnie wyłączone. Po włączeniu przedmiot, którego nie da się już dalej ulepszyć - maksymalne Empowerment, najwyższa konsekracja, każdy atut i błogosławieństwo na maksymalnej randze - pokazuje nazwę i kolor szóstego tieru konsekracji na tekście tieru, niezależnie od oceny rolla. To własna kontrola limitów ulepszeń gry wykonywana przez ten mod; żaden inny mod nie jest potrzebny. Tło karty zachowuje zwykły kolor oceny.",
	["opt_overrides_description"] = "Własna statystyka do zrzutu dla wybranej broni, bez wpisywania komendy. Wybierz broń, wskaż statystykę, która ma rollować nisko, a następnie uruchom „Zastosuj”. Twoja reguła zastępuje poradnik, opublikowane buildy i głosy społeczności dla tej broni, pozostaje prywatna i nigdy nie jest udostępniana ani głosowana. Te same reguły można ustawiać komendą /gsc_override i wyświetlać przez /gsc_overrides.",
	["opt_override_weapon_description"] = "Lista zawiera każdą broń oraz po jednej pozycji dla każdej rodziny. Wpis rodziny obejmuje wszystkie Mk danej broni; wpis konkretnego Mk dotyczy tylko tego Mk i ma pierwszeństwo przed regułą rodziny.",
	["opt_override_stat_description"] = "Statystyka, która w tej broni ma rollować NISKO. Lista zawiera wszystkie statystyki w grze, ponieważ jest budowana raz przy starcie i nie może dynamicznie podążać za wybraną bronią. „Zastosuj” odrzuci statystykę, której wybrana broń nie ma, i poda dostępne statystyki.",
	["opt_override_stat_two_description"] = "Pozostaw „(brak)” dla zwykłej pojedynczej statystyki do zrzutu. Wybranie drugiej statystyki tworzy układ dzielony: broń jest oceniana z założeniem, że obie statystyki znajdują się blisko wspólnego progu, tak jak w wbudowanych rekomendacjach dzielonych.",
	["opt_override_apply_description"] = "Uruchom ten wiersz, aby zapisać regułę dla wybranej powyżej broni. Framework modów nie ma widżetu zwykłego przycisku, więc jest to keybind - aktywuj go z tego wiersza albo przypisz klawisz, jeśli często ustawiasz nadpisania. Wynik pojawi się jako powiadomienie i dokładnie opisze, co zapisano lub dlaczego operacja została odrzucona.",
	["opt_override_clear_description"] = "Usuwa regułę dla wybranej powyżej broni, dzięki czemu znów korzysta ona ze wspólnych danych. Jeśli dany Mk nie ma własnej reguły, ale ma ją cała rodzina, usunięta zostanie reguła rodziny. Komenda /gsc_override_clear all usuwa wszystkie reguły naraz.",
	["community_off"] = "Dane społeczności są wyłączone - włącz udostępnianie w Opcjach modów, aby zobaczyć, czego używają inni.",
	["sort_god_roll_tiers"] = "Tiery idealnego rolla",
	["builds_header"] = "Buildy z niską wartością tej statystyki: (%d)",
	["builds_page"] = "%d/%d",
	["builds_sort_label"] = "Sortuj według:",
	["builds_sort_likes"] = "polubień na stronie",
	["builds_sort_up"] = "głosów tutaj",
	["class_adamant"] = "Arbites",
	["class_broker"] = "Hive Scum",
	["class_cryptic"] = "Skitarii",
	["class_dauntless"] = "Siostra Nowicjuszka",
	["class_ogryn"] = "Ogryn",
	["class_psyker"] = "Psyker",
	["class_unknown"] = "twoja klasa",
	["class_veteran"] = "Weteran",
	["class_zealot"] = "Zelota",
	["cmd_override_clear_desc"] = "Usuń własną statystykę do zrzutu: /gsc_override_clear przy otwartym panelu broni albo /gsc_override_clear <nazwa broni lub all>",
	["cmd_override_desc"] = "Ustaw własną statystykę do zrzutu: /gsc_override <statystyka> dla otwartej broni albo /gsc_override <nazwa broni> <statystyka> [druga statystyka dla układu dzielonego]",
	["cmd_overrides_desc"] = "Wyświetl własne reguły statystyk do zrzutu",
	["community_likes_meta"] = "%d polubień - otwórz",
	["community_no_perks"] = "Nie zapisano jeszcze atutów dla tego zestawu",
	["community_none"] = "Nikt jeszcze nie zapisał danych - lista uzupełnia się w miarę głosowania",
	["community_open_build"] = "otwórz w przeglądarce",
	["community_perk"] = "%s (%d)",
	["community_running_closed"] = "[+] %d używanych zestawów",
	["community_running_open"] = "[-] %d używanych zestawów",
	["community_scope"] = "Wyświetlam tylko %s - liczba powyżej obejmuje wszystkie klasy",
	["community_upvoted"] = "[v] %d głosów",
	["community_upvotes"] = "[^] %d głosów",
	["expand_failed"] = "Nie udało się wczytać listy - sprawdź log moda",
	["keybind_refused"] = "God Stat Checker: ten klawisz to przycisk myszy. Przypisanie go spowodowałoby uruchamianie akcji zamiast kliknięć w menu. Dodaj modyfikator, np. Ctrl, lub wybierz inny klawisz.",
	["marks_all"] = "Wszystkie",
	["marks_label"] = "Wariant Mk:",
	["marks_prefix"] = "Mk",
	["override_ambiguous_weapon"] = "„%s” pasuje do %d broni: %s. Wpisz więcej nazwy albo otwórz wybraną broń i użyj /gsc_override <statystyka>.",
	["override_clear_usage"] = "Użycie: /gsc_override_clear przy otwartym panelu broni albo /gsc_override_clear <nazwa broni, this lub all>",
	["override_cleared"] = "Usunięto regułę: %s ponownie korzysta z danych wspólnych.",
	["override_cleared_all"] = "Usunięto wszystkie reguły (%d) - wszystko ponownie korzysta z danych wspólnych.",
	["override_list_empty"] = "Nie ustawiono własnych reguł. /gsc_override <broń> <statystyka> dodaje regułę.",
	["override_list_header"] = "Twoje reguły (%d) - mają pierwszeństwo przed wspólnymi danymi:",
	["override_menu_family"] = "%s (wszystkie warianty Mk)",
	["override_menu_no_stat"] = "(brak)",
	["override_menu_pick_weapon"] = "- wybierz broń -",
	["override_menu_pick_weapon_first"] = "Najpierw wybierz broń w sekcji „Własne reguły”, następnie zastosuj.",
	["override_more_matches"] = "i %d kolejnych",
	["override_neither"] = "„%s” nie jest statystyką broni %s ani nazwą żadnej broni. Statystyki tej broni: %s",
	["override_no_panel"] = "Nie otwarto panelu szczegółów broni. Otwórz broń i wpisz /gsc_override <statystyka> albo podaj jej nazwę: /gsc_override <broń> <statystyka>.",
	["override_none"] = "Brak własnej reguły dla „%s”. /gsc_overrides pokazuje aktualne reguły.",
	["override_same_stat"] = "Wybrano %s dwukrotnie - układ dzielony wymaga dwóch różnych statystyk.",
	["override_set"] = "Zapisano regułę: %s ma teraz niską statystykę %s. Reguła zastępuje poradnik, buildy i głosy dla tej broni; /gsc_override_clear ją usuwa.",
	["override_set_split"] = "Zapisano regułę: %s dzieli teraz pulę między %s i %s zamiast zaniżać tylko jedną z nich. Reguła zastępuje poradnik, buildy i głosy dla tej broni; /gsc_override_clear ją usuwa.",
	["override_two_panels"] = "Wyświetlane są dwie bronie: %s. Podaj nazwę wybranej albo zamknij porównanie.",
	["override_unknown_stat"] = "„%s” nie jest statystyką broni %s. Jej statystyki: %s",
	["override_unknown_weapon"] = "Nie znaleziono broni „%s”. Wpisz nazwę z karty (np. infantry autogun, combat blade mk iii), ID szablonu (ogryn_thumper_p1_m2 dla Mk lub ogryn_thumper_p1 dla rodziny) albo otwórz panel broni i użyj /gsc_override <statystyka>.",
	["override_usage"] = "Użycie: /gsc_override <statystyka> [druga statystyka] dla otwartego panelu broni albo /gsc_override <broń> <statystyka>. Broń określ nazwą z karty (np. infantry autogun mk v), słowem this lub ID szablonu.",
	["reason_blessing_covers"] = "Błogosławieństwo to kompensuje",
	["reason_dodge_capped"] = "Uniki osiągnęły już limit",
	["reason_no_sprint"] = "Nie sprintuję tą bronią",
	["reason_plentiful"] = "Mam już jej wystarczająco dużo",
	["reason_single_target"] = "Broń na pojedynczy cel, rozłupywanie jest zbędne",
	["reason_talents_carry"] = "To zapewniają talenty, nie broń",
	["sainted_word"] = "Sainted",
	["share_off_notice"] = "God Stat Checker: głos zapisano tylko na tym komputerze, nie wysłano go. Aby go udostępniać i widzieć wyniki na żywo, włącz „Udostępniaj głosy społeczności” w Opcje modów > God Stat Checker > Funkcje społecznościowe. Opcja „Informuj, gdy głos nie jest udostępniany” ukrywa ten komunikat.",
	["submit_close"] = "Zamknij",
	["submit_confirm"] = "Zapisz szczegóły",
	["submit_gear_incomplete"] = "Ranga poniżej Transcendent - błogosławieństwa i atuty zostaną zapisane dopiero po ukończeniu zestawu",
	["submit_link"] = "Link do buildu",
	["submit_link_bad"] = "to nie jest link do buildu",
	["submit_link_ok"] = "dołączono",
	["submit_link_paste"] = "kliknij, aby wkleić",
	["submit_link_unavailable"] = "wymaga pola tekstowego",
	["submit_open"] = "Dodaj swój zestaw",
	["submit_saved_mark"] = "zapisano",
	["submit_saved_notice"] = "God Stat Checker: zapisano twój zestaw",
	["submit_update"] = "Zaktualizuj swój zestaw",
	["submit_using"] = "Używam",
	["submit_why"] = "dlaczego",
	["submit_yours"] = "Twój zestaw - %s",
	["submit_yours_gearless"] = "nie zapisano błogosławieństw",
}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end
return localization
