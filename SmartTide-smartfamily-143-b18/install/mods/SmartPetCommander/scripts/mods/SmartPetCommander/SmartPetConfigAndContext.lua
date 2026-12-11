-- v4.7.10.47 - physically extracted in original source order.
-- Owner: SmartPetCommander; original lines 1-1014
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- SmartCombatCore is a required module for all Smart* feature controllers.
    local core18 = assert(get_mod("SmartCombatCore"), "SmartPetCommander requires enabled SmartCombatCore")
    -- Modpack 4.5.46: Medicae native-lock recovery and corrected Purgator observation.
    -- Melee AoE policy, independent reserves and final native validation are unchanged.
    mod = get_mod("SmartPetCommander")

    -- One-time namespace migration only. Never erase the original settings.
    do
        local ok, old = pcall(function()
            local all = Application.user_setting("mods_settings")
            return type(all) == "table" and all.ServoSkullHoundCommander or nil
        end)
        if ok and type(old) == "table" then
            local previous_prefix = string.char(106, 112, 95)
            for key, value in pairs(old) do
                local target = key
                if type(key) == "string" and key:sub(1, #previous_prefix) == previous_prefix then
                    target = "SmartPet_" .. key:sub(#previous_prefix + 1)
                end
                if mod:get(target) == nil then mod:set(target, value) end
            end
        end
    end


    -- Optional read-only bridge: active only when Smart Pokuty is ON and the
    -- CURRENT character has a verified, unfinished matching achievement.
    -- No managed preset or loadout switching is ever required.
    function mod._penance_target_active(id)
    	local advisor = get_mod("PenanceAdvisor")
    	local api = advisor and advisor.smart_auto_penance
    	if not api or type(api.runtime_target_active) ~= "function" then
    		return false
    	end
    	local ok, active = pcall(api.runtime_target_active, id)
    	return ok and active == true
    end

    CompanionServoSkullAbility = require("scripts/utilities/companion/companion_servo_skull_ability")
    CompanionServoSkullSettings = require("scripts/settings/companion/companion_servo_skull_settings")
    NavQueries = require("scripts/utilities/nav_queries")
    OutlineSettings = require("scripts/settings/outline/outline_settings")
    PlayerUnitStatus = require("scripts/utilities/attack/player_unit_status")
    SpecialRulesSettings = require("scripts/settings/ability/special_rules_settings")
    FixedFrame = require("scripts/utilities/fixed_frame")
    mod._SmartPet_TALENT_SETTINGS = require("scripts/settings/talent/talent_settings")

    special_rules = SpecialRulesSettings.special_rules
    STATES = CompanionServoSkullSettings.STATES
    OUTLINE_NAME = "smartpet_downed_ally"
    OUTLINE_LAYERS = { "player_outline_knocked_down", "player_outline_knocked_down_reversed_depth" }
    GREEN = { 0.1, 1, 0.2 }
    -- V4.5.2: automatic Advanced Combat Doctrines marks the exact enemy/enemies that
    -- justified the automatic F with a dedicated yellow minion outline. Keep these on the
    -- mod table so the already-large chunk does not approach Lua/LuaJIT's 200-local limit.
    mod._AUTO_DOCTRINE_OUTLINE_NAME = "smartpet_auto_doctrine_trigger"
    mod._AUTO_DOCTRINE_OUTLINE_COLOR = { 1, 1, 0 } -- RGB 255/255/0
    PI = math.pi
    TWO_PI = PI * 2
    -- Keep scalar tuning values in one table so the main chunk stays below Lua's
    -- 200-active-local limit. This is structural only; the values and behavior are unchanged.
    CFG = {
    	HEAL_LAUNCH_MIN_WIELD = 0.5,
    	HEAL_LAUNCH_MIN_LOCK = 0.12,
    	HEAL_AUTO_PRESS_TIMEOUT = 1.0,
    	HEAL_AUTO_HOLD_TIMEOUT = 1.25,
    	HEAL_AUTO_RETRY = 0.65,
    	-- A synthetic Medicae hold may wait for the game's target lock, but it must not
    	-- keep the Blitz raised for seconds after the last valid ally disappeared.
    	HEAL_CANDIDATE_LOST_GRACE = 0.35,
    	-- V4.5.18: Medicae camera ownership remains COMMIT-ONLY. For the instant cast, the
    	-- validated target may be anywhere around the player; physical look input still wins
    	-- immediately and the saved view is restored after the transaction.
    	HEAL_VIEW_ASSIST_MAX_ANGLE = math.pi,
    	HEAL_VIEW_ASSIST_DELAY = 0.05,
    	HEAL_SNAP_CONFIRM_TIMEOUT = 0.35,
    	HEAL_VIEW_RESTORE_DELAY = 0.05,
    	HEAL_VIEW_RESTORE_TOLERANCE = math.rad(1.5),
    	-- V4.5.4: camera takeover is proven from a new physical look-input sample, not
    	-- from engine settling of yaw/pitch after our commit-only snap.
    	VIEW_INPUT_EPSILON = 0.0001,
    	-- V0.6.13: Medicae is a rescue action. Start slightly later into pressure than before,
    	-- but keep the final release check authoritative so a new immediate threat still aborts.
    	HEAL_SMARTDEFENSE_START_BUDGET = 0.55,
    	BASE_SKILL_AUTO_PRESS_TIMEOUT = 1.0,
    	BASE_SKILL_AUTO_RETRY = 1.0,
    	FLAME_AUTO_PRESS_TIMEOUT = 1.0,
    	FLAME_AUTO_HOLD_TIMEOUT = 1.75,
    	FLAME_AUTO_RETRY = 0.75,
    	-- V0.6.13: the 0.62 s transaction deadline cancelled real 1.13 casts before the
    	-- grenade slot / ground-position state could settle. The pre-start SmartDefense gate
    	-- still uses the measured commit estimate; this deadline only lets an already-safe,
    	-- verified cast finish. Final release safety remains authoritative.
    	FLAME_COMMIT_BUDGET = 1.50,
    	FLAME_EQUIP_ESTIMATE = 0.18,
    	FLAME_POSITION_SETTLE_ESTIMATE = 0.08,
    	FLAME_RESTORE_DEADLINE = 0.55,
    	FLAME_RESTORE_RETRY = 0.12,
    	FLAME_RESTORE_MAX_ATTEMPTS = 2,
    	FLAME_MODE_RETRY = 0.10,
    	FLAME_FAILED_TARGET_SKIP = 0.90,
    	FLAME_CLUSTER_RADIUS = 5.5,
    	FLAME_SAFE_BURSTER_RADIUS = 12,
    	FLAME_SCAN_INTERVAL = 0.18,
    	FLAME_AIM_TOLERANCE = math.rad(4.0),
    	FLAME_PRECOMMIT_AIM_TOLERANCE = math.pi,
    	-- Aim a few centimetres THROUGH the verified floor surface. Aiming 10 cm above it
    	-- left vanilla action_module_position_finder without a surface hit and produced the
    	-- repeated position_valid=false seen in the 2026-10-04 two-mission trace.
    	FLAME_AIM_SURFACE_BIAS = -0.04,
    	FLAME_MIN_AUTO_CLUSTER = 2,
    	FLAME_EQUIP_RETRY_INTERVAL = 0.18,
    	FLAME_EQUIP_RETRY_MAX = 2,
    	FLAME_POSITION_TOLERANCE = 1.25,
    	FLAME_POSITION_Z_TOLERANCE = 0.75,
    	FLAME_TARGET_GROUND_Z_TOLERANCE = 1.25,
    	FLAME_CLUSTER_Z_TOLERANCE = 1.50,
    	FLAME_CONE_ANCHOR_TOLERANCE = 1.75,
    	FLAME_ROTATE_ANCHOR_TOLERANCE = 3.25,
    	FLAME_ROTATE_MIN_CLUSTER = 3,
    	FLAME_ROTATE_MIN_SPREAD = 1.40,
    	FLAME_COMPACT_CONE_SPREAD = 1.20,
    	FLAME_CENTER_MIN_COVERAGE = 2,
    	FLAME_LOCK_TIME = 0.00,
    	-- V4.5.18: after a commit-only full-angle snap, vanilla position_finder gets a short
    	-- confirmation window for the already-verified surface. No long camera hold.
    	FLAME_SNAP_CONFIRM_TIMEOUT = 0.35,
    	FLAME_VIEW_RESTORE_DELAY = 0.06,
    	FLAME_VIEW_RESTORE_TOLERANCE = math.rad(1.5),
    	SEEN_SCAN_INTERVAL = 0.20,
    	SEEN_RAYCAST_BUDGET = 16,
    	SEEN_MAX_DISTANCE = 120,
        SEEN_RECENT_TTL = 4.0,
    	BUILD_PROFILE_PROBE_INTERVAL = 1.0,
    	SMART_CAP_SAME_TARGET_REFRESH = 2.00,
    	-- V4.5.18: finish a live same target aggressively when it is about to threaten again
    	-- or is already controlled/DoTed and low enough that another skull order can secure the kill.
    	SMART_CAP_FINISH_TARGET_REFRESH = 0.55,
    	SMART_CAP_FINISH_TARGET_HP = 35.0,
    	SMART_CAP_FINISH_TARGET_TTI = 1.50,
    	SMART_CAP_FINISH_TARGET_NEAR = 5.5,
    	SMART_CAP_NORMAL_RESERVE = 1.00,
    	SMART_CAP_HIGH_RESERVE = 0.50,
    	-- V4.4.36: while Advanced Combat Doctrines is already running, Noospheric
    	-- Command keeps a little more Capacitance so the stance is not shortened by an
    	-- ordinary refresh. High-value targets still use the smaller bonus.
    	SMART_CAP_DOCTRINE_NORMAL_RESERVE_BONUS = 0.35,
    	SMART_CAP_DOCTRINE_HIGH_RESERVE_BONUS = 0.20,
    	SMART_CAP_HIGH_BREEDS = {
            chaos_daemonhost = true,
            chaos_daemonhost_torment = true,
            chaos_mutator_daemonhost = true,
    		chaos_ogryn_executor = true,
    		chaos_ogryn_bulwark = true,
    		renegade_executor = true,
    		renegade_berzerker = true,
    		cultist_berzerker = true,
    	},
    	DEFAULT_REVIVE_PRIO = 50,
    	HEAL_LOCK_TIMEOUT = 0.95,
    	HEAL_SKIP_TIME = 3,
    	AUTOTAG_ORDER_HANDOFF_TTL = 2.5,
    	-- Data Interrogator automation is intentionally camera-free. The scan sees every
    	-- currently replicated decoder device; actual hack acceptance remains server-side.
    	AUTO_HACK_SCAN_INTERVAL = 0.10,
    	AUTO_HACK_RETRY = 0.75,
    	AUTO_HACK_PENDING_TTL = 2.00,
    	AUTO_F_REQUEST_TIMEOUT = 0.75,
    	AUTO_F_RETRY = 1.00,
    	AUTO_F_POST_FIRE_LOCK = 0.75,
    	-- V4.4.19 Advanced Combat Doctrines (cryptic_precision_stance). Keep this
    	-- deliberately conservative: it is a ranged-value stance, not an emergency
    	-- interrupt, and must never race the hard-defense owner.
    	AUTO_DOCTRINE_POST_LOCK = 5.00,
    	AUTO_DOCTRINE_STOP_GRACE = 1.20,
    	-- The delayed ACD bonuses reach their stronger state after four seconds. An
    	-- automatically-started stance therefore gets a minimum value window before a
    	-- mere target gap may end it; hard reasons (melee pressure/no ammo/leaving ranged)
    	-- still stop immediately.
    	AUTO_DOCTRINE_MIN_VALUE_HOLD = 4.15,
    	-- Ranged-pressure-only starts are opportunistic. On builds with at least two
    	-- Capacitance charges, prefer entering them with two charge-equivalents available.
    	-- A directly aimed elite/special/boss remains allowed at the old one-charge gate.
    	AUTO_DOCTRINE_RANGED_PRESSURE_MIN_CAP = 2.00,
    	-- Purgator normally yields to ACD while the Arc Rifle has a valuable firing
    	-- window. It may take over for genuinely dense/mixed packs.
    	AUTO_DOCTRINE_PURGATOR_DENSE_CLUSTER = 6,
    	AUTO_DOCTRINE_PURGATOR_MIXED_CLUSTER = 4,
    	AUTO_DOCTRINE_PURGATOR_HIGH_COUNT = 2,
    	AUTO_DOCTRINE_STOP_RETRY = 0.60,
    	AUTO_DOCTRINE_START_CONFIRM = 1.25,
    	AUTO_DOCTRINE_TARGET_DISTANCE = 45.0,
    	AUTO_DOCTRINE_RANGED_COUNT = 3,
    	-- V4.4.38: ACD is a shooting-value stance. Apart from a boss/captain under the
    	-- reticle, it starts only when at least three enemies are actually on-screen with
    	-- clear camera LOS inside a central 70-degree cone. Enemies behind walls no longer
    	-- create a "where am I supposed to shoot?" activation.
    	AUTO_DOCTRINE_VISIBLE_MIN = 3,
    	AUTO_DOCTRINE_VISIBLE_FOV = 70.0,
    	AUTO_DOCTRINE_VISIBLE_SCAN_INTERVAL = 0.12,
    	-- Static LOS is the expensive part of the screen-value scan. We only need to know
    	-- whether the threshold is reached, so cap rays and stop as soon as three truly
    	-- visible enemies are confirmed.
    	AUTO_DOCTRINE_VISIBLE_RAY_BUDGET = 16,
    	THREAT_SCAN_INTERVAL = 0.10,
    	THREAT_RECONCILE_INTERVAL = 0.35,
    	THREAT_EVENT_TTL = 1.25,
    	THREAT_MAX_DISTANCE = 125,
    	THREAT_CRITICAL_TTI = 0.75,
    	THREAT_DODGE_TTI = 0.45,
    	THREAT_SWITCH_MARGIN = 18,
    	DODGE_REQUEST_TIMEOUT = 0.20,
    	-- HOTFIX138: request debounce, not a replacement for native dodge cooldown.
    	DODGE_POST_LOCK = 0.12,
    	-- Melee fallback returns promptly after native action recovery.
    	DODGE_MELEE_POST_LOCK = 0.10,
    	SLIDE_REQUEST_TIMEOUT = 0.20,
    	SLIDE_SPRINT_HOLD = 0.18,
    	SLIDE_POST_LOCK = 0.60,
    	-- Depths of the Damned (announced for 2026-09-29): Poxburster damage is
    	-- 100% through 3 m and falls to 20% at the 6 m edge. Keep the emergency
    	-- dodge envelope aligned with the announced damage edge, not the old 8 m guess.
    	BURSTER_FULL_DAMAGE_RADIUS = 3.0,
    	BURSTER_DODGE_MAX_DISTANCE = 6.0,
    	-- Voltaic Emitter Weapon Malfunction requires 2+ charges. From 2026-09-29
    	-- Motivator/Overcharge also scale per charge spent; emergency casts may still
    	-- fire at 1 charge, but ranged-control casts must never waste a 1-charge Emitter.
    	AUTO_F_EMITTER_MALFUNCTION_MIN_SPEND = 2,
    	-- V4.2.1 KNOWN EXPLOIT gate (Fatshark bug #125508, acknowledged 2026-09-13).
    	-- The report reproduced it on Chasm Station, but the 1.12.5 dump shows the same
    	-- toughness armor family (`armor_types.void_shield`) on both ordinary Captains
    	-- and both Karnak Twins. Eligibility is therefore shield-family based, NOT map based.
    	AUTO_F_VOID_SHIELD_EXPLOIT_REQUIRED_CHARGES = 3,
    	AUTO_F_VOID_SHIELD_EXPLOIT_MAX_DISTANCE = 12.0,
    	AUTO_F_VOID_SHIELD_EXPLOIT_FIRST_LOS_WINDOW = 2.50,
    	-- V4.1.8: melee outline/commitment is only considered damage-relevant when
    	-- the attacker can plausibly reach the local player during the immediate hit window.
    	MELEE_IMPACT_PREDICT_WINDOW = 0.75,
    	MELEE_REACH_DEFAULT = 6.0,
    	-- Ordinary horde melee now participates in Auto Dodge, but only in a much
    	-- tighter envelope than elites/bosses to avoid panic-dodging across a room.
    	MELEE_REACH_HORDE = 3.75,
    	MELEE_REACH_OGRYN = 8.0,
    	MELEE_REACH_CAPTAIN = 8.0,
    	MELEE_REACH_MONSTER = 10.0,
    	MELEE_OGRYN = {
    		chaos_ogryn_bulwark = true,
    		chaos_ogryn_executor = true,
    		chaos_ogryn_houndmaster = true,
    	},
    	DODGE_MOVE_WINDOW = 0.34,
    }

    -- 2026-09-21 hotfix: FULL AUTO Purgator may scan/select a target while a normal
    -- weapon is equipped, but it must NEVER rotate the player's view until the Blitz is
    -- actually wielded. Once raised, the normal aim hook gets a short 1.0 s window to
    -- align the ground-position order and confirm vanilla position_valid.

    -- V3.9.6 Seen Once memory for Servo-Skull enemy automation. An enemy must have been
    -- genuinely on the player's screen with clear level-geometry LOS at least once before
    -- automatic skull orders/hostile skills may use it from memory. Memory lasts for that
    -- unit's life; weak keys avoid retaining despawned units.

    -- V3.9 Smart Capacitance / adaptive-build profile.  The expensive checks are cached
    -- and refreshed only once per second (or immediately when the local player unit
    -- changes), so changing loadout/talents is detected without adding per-frame work.

    -- V3.9.3 Smart Doomed Target. Keep this deliberately cheap: no global enemy scan,
    -- no damage history, no TTD tracker. We only inspect the already-selected unit and
    -- cache its replicated health / DoT state for half a second. The mastiff and skull
    -- then consume the same state with slightly different actions.
    mod._SMART_DOOMED_CACHE_TIME = 0.50
    mod._SMART_DOOMED_SKULL_HP = 10
    mod._SMART_DOOMED_SKULL_BLEED_STACKS = 5
    mod._SMART_DOOMED_STRONG_DOT_HP = 5

    mod._SMART_DOOMED_FIRE_BUFFS = {
    	burning = true,
    	flamer_assault = true,
    	flame_grenade_liquid_area = true,
    }
    mod._SMART_DOOMED_WARP_BUFFS = {
    	warp_fire = true,
    }
    mod._SMART_DOOMED_TOXIN_BUFFS = {
    	neurotoxin_interval_buff = true,
    	neurotoxin_interval_buff2 = true,
    	neurotoxin_interval_buff3 = true,
    	exploding_toxin_interval_buff = true,
    }

    HOUNDS = { chaos_hound = true, chaos_hound_mutator = true, chaos_armored_hound = true }
    TRAPPERS = { renegade_netgunner = true }
    FLAMERS = { renegade_flamer = true, renegade_flamer_mutator = true, cultist_flamer = true }
    SNIPERS = { renegade_sniper = true }
    BOMBERS = { renegade_grenadier = true, cultist_grenadier = true }
    GUNNERS = { renegade_gunner = true, cultist_gunner = true }
    REAPERS = { chaos_ogryn_gunner = true }
    HOUNDMASTERS = { chaos_ogryn_houndmaster = true }

    -- Current 1.12.5 boss/captain breed IDs from the decompiled game dump.
    -- IMPORTANT POLICY: a boss is NOT an Auto-F interrupt target merely because it is
    -- listed here. Action-specific F is allowed only when the dump/code proves that the
    -- corresponding Voltaic effect actually aborts that action. Until then the policy is
    -- boss_unverified and normal Dodge/utility logic owns the response.
    CURRENT_BOSS_BREEDS = {
    	chaos_spawn = true,
    	chaos_plague_ogryn = true,
    	chaos_beast_of_nurgle = true,
    	chaos_ogryn_houndmaster = true,
    	chaos_daemonhost = true,
    	chaos_mutator_daemonhost = true,
    	renegade_captain = true,
    	cultist_captain = true,
    	renegade_twin_captain = true,
    	renegade_twin_captain_two = true,
    }
    -- V4.2.1: code-backed allowlist for the current Captain void-shield family.
    -- In the 1.12.5 dump all four breeds below declare:
    --     toughness_armor_type = armor_types.void_shield
    -- Ordinary Captains and Twins use different toughness templates/lifecycles, so this
    -- proves a shared shield armor family, NOT identical bug behaviour. The user wants the
    -- exploit attempted on all current members of that family. Rebuild this list from a
    -- fresh dump on every release recheck.
    CAPTAIN_VOID_SHIELD_BREEDS = {
    	renegade_captain = true,
    	cultist_captain = true,
    	renegade_twin_captain = true,
    	renegade_twin_captain_two = true,
    }
    PLASMA = { renegade_plasma_gunner = true }
    SHOTGUNNERS = { renegade_shocktrooper = true, cultist_shocktrooper = true }
    NON_AGGRESSIVE_LEVELS = { tg_shooting_range = true, om_basic_combat_01 = true }
    BURSTERS = { chaos_poxwalker_bomber = true }
    MUTANTS = { cultist_mutant = true, cultist_mutant_mutator = true }
    -- Companion kinds the mod can command. Both the Skitarii servo-skull and the
    -- Arbites cyber-mastiff take orders through the very same "unit_threat_companion"
    -- contextual tag, so the whole ordering pipeline is shared; only the engagement
    -- envelope differs (the dog runs to its target, so line-of-sight style checks are
    -- meaningless for it and it must not be sent across the map).
    KIND_SKULL = "skull"
    KIND_DOG = "dog"
    COMPANION_BREED_KIND = { companion_servo_skull = KIND_SKULL, companion_dog = KIND_DOG }
    ARCHETYPE_KIND = { cryptic = KIND_SKULL, adamant = KIND_DOG }

    REVIVE_PRIO_KEYS = {
    	veteran = "heal_prio_veteran",
    	zealot = "heal_prio_zealot",
    	psyker = "heal_prio_psyker",
    	ogryn = "heal_prio_ogryn",
    	adamant = "heal_prio_adamant",
    	cryptic = "heal_prio_cryptic",
    	broker = "heal_prio_broker",
    }

    mod._outlined = mod._outlined or {}
    mod._last_order_t = 0
    mod._last_manual_t = -1000
    mod._last_outline_t = 0
    mod._last_think_t = 0
    mod._current_target = nil
    mod._target_acquired_t = 0
    mod._last_dbg_t = -100
    mod._last_dbg_msg = nil
    mod._pending_order = nil
    mod._await_confirm = nil
    mod._known_tags = mod._known_tags or {}
    mod._ctx_why = nil
    mod._pending_stale = 0
    mod._last_slow_t = -100
    mod._last_slow_msg = nil
    mod._launch_heal = nil
    mod._suppress_hold = false
    mod._heal_wield_t = nil
    mod._heal_wield_last = nil
    mod._heal_aligned_since = nil
    mod._heal_aligned_last = nil
    mod._heal_aligned_ally = nil
    mod._heal_auto_stage = nil
    mod._heal_auto_started_t = 0
    mod._heal_auto_hold_until = 0
    mod._heal_auto_next_t = 0
    mod._heal_auto_target = nil
    -- V4.5 commit-only Medicae micro-snap state.
    mod._heal_view_saved_yaw = nil
    mod._heal_view_saved_pitch = nil
    mod._heal_view_owned_yaw = nil
    mod._heal_view_owned_pitch = nil
    mod._heal_view_restore_pending = false
    mod._heal_view_restore_t = 0
    mod._heal_view_assist_used = false
    mod._heal_view_commit_deadline = 0
    mod._heal_view_commit_target = nil
    mod._heal_view_commit_confirmed = false
    mod._heal_snap_input_seq = 0
    mod._physical_look_seq = 0
    mod._physical_look_t = -100
    mod._physical_look_mag = 0
    -- V0.6.1 Purgator transaction state. All of this is local bookkeeping only; weapon
    -- switching itself is performed later through normal wield_1/wield_2 input edges.
    mod._flame_cast_id = 0
    mod._flame_commit_deadline = 0
    mod._flame_input_lock = false
    mod._flame_owned_yaw = nil
    mod._flame_owned_pitch = nil
    -- V4.5: Purgator may take a tiny transient view lock only as the LAST step of an
    -- already-approved cast. PRECOMMIT must prove the point is within 10 degrees; smart mode
    -- and SmartDefense must also be ready. Native position confirmation then gets 0.18 s.
    mod._flame_view_saved_yaw = nil
    mod._flame_view_saved_pitch = nil
    mod._flame_view_owned_yaw = nil
    mod._flame_view_owned_pitch = nil
    mod._flame_view_restore_pending = false
    mod._flame_view_restore_t = 0
    mod._flame_snap_commit_pending = false
    mod._flame_snap_commit_deadline = 0
    mod._flame_snap_input_seq = 0
    mod._flame_prev_slot = nil
    mod._flame_restore_slot = nil
    mod._flame_restore_pending = false
    mod._flame_restore_attempts = 0
    mod._flame_restore_next_t = 0
    mod._flame_restore_deadline = 0
    mod._base_skill_auto_stage = nil
    mod._base_skill_auto_started_t = 0
    mod._base_skill_auto_next_t = 0
    mod._base_skill_last_target = nil
    mod._skull_skill_preempt_until = 0
    mod._skull_skill_preempt_reason = nil
    -- V0.6.9 diagnostic-only Servo skill trace. This never changes targeting/input/timing;
    -- it records why an automatic Blitz transaction started, waited, released or was cancelled.
    mod._skill_trace_seq = 0
    mod._skill_trace_tx = nil
    mod._skill_orphan_wield_t = nil
    mod._skill_orphan_last_log_t = -100
    mod._flame_auto_stage = nil
    mod._flame_auto_started_t = 0
    mod._flame_auto_hold_until = 0
    mod._flame_auto_next_t = 0
    mod._flame_auto_target = nil
    mod._flame_auto_point = nil
    mod._flame_preaim_target = nil
    mod._flame_preaim_point = nil
    mod._flame_aligned_since = nil
    mod._launch_flame = nil
    mod._flame_scan_t = -100
    mod._flame_scan_target = nil
    mod._flame_scan_point = nil
    mod._flame_scan_mode = nil
    mod._flame_scan_cluster = nil
    mod._flame_scan_high = nil
    mod._flame_auto_mode = nil
    mod._flame_auto_skull = nil
    mod._flame_mode_toggle_sent_t = -100
    mod._flame_mode_toggle_tries = 0
    mod._flame_mode_wait_started_t = 0
    mod._flame_equip_retry_t = -100
    mod._flame_equip_retry_tries = 0
    mod._flame_debug_cast = nil
    mod._flame_debug_profile_map = nil
    mod._flame_debug_summary = { casts = 0, circle = 0, cone = 0, unique = 0, hits = 0, damage = 0, zero = 0 }
    mod._auto_f_request = false
    mod._auto_f_request_t = 0
    mod._auto_f_next_t = 0
    mod._auto_f_lock_until = 0
    mod._auto_f_last_reason = nil
    mod._auto_doctrine_lock_until = 0
    mod._auto_doctrine_last_reason = nil
    mod._auto_doctrine_owned = false
    mod._auto_doctrine_owned_since = 0
    mod._auto_doctrine_stop_retry_until = 0
    mod._auto_doctrine_no_need_since = nil
    mod._auto_doctrine_visible_scan_t = -100
    mod._auto_doctrine_visible_count = 0
    mod._auto_doctrine_visible_priority = 0
    mod._auto_doctrine_visible_boss = 0
    mod._auto_doctrine_highlighted = mod._auto_doctrine_highlighted or setmetatable({}, { __mode = "k" })
    mod._auto_f_motion = mod._auto_f_motion or setmetatable({}, { __mode = "k" })
    setmetatable(mod._auto_f_motion, { __mode = "k" })
    mod._auto_f_prev_toughness = nil
    mod._auto_f_prev_health = nil
    mod._auto_f_recent_damage_until = 0
    mod._AUTO_F_AMMO = mod._AUTO_F_AMMO or require("scripts/utilities/ammo")
    -- V4.1.0 Unified Threat Engine: one cache feeds Auto-F, threat outlines and
    -- companion target ranking. Weak keys ensure despawned minions disappear naturally.
    mod._threat_cache = mod._threat_cache or setmetatable({}, { __mode = "k" })
    setmetatable(mod._threat_cache, { __mode = "k" })
    mod._threat_ranked = mod._threat_ranked or {}
    mod._threat_event_hint = mod._threat_event_hint or setmetatable({}, { __mode = "k" })
    setmetatable(mod._threat_event_hint, { __mode = "k" })
    mod._threat_last_scan_t = -100
    mod._threat_force_scan = false
    mod._threat_summary = nil
    mod._move_input = nil
    mod._move_input_t = -100
    mod._dodge_request = false
    mod._dodge_request_t = 0
    mod._dodge_next_t = 0
    mod._dodge_move_override = nil
    mod._dodge_move_until = 0
    mod._slide_request = false
    mod._slide_request_t = 0
    mod._slide_hold_until = 0
    mod._slide_next_t = 0
    mod._flame_skip = mod._flame_skip or setmetatable({}, { __mode = "k" })
    mod._seen_enemies = mod._seen_enemies or setmetatable({}, { __mode = "k" })
    setmetatable(mod._flame_skip, { __mode = "k" })
    setmetatable(mod._seen_enemies, { __mode = "k" })
    mod._seen_scan_t = -100
    mod._seen_scan_cursor = 1
    mod._skull_state = nil
    mod._auto_hack_last_request_t = -100
    mod._auto_hack_stats = nil
    mod._auto_hack_summary_logged = false
    mod._panic_latch = false
    mod._panic_until = 0
    mod._disabler_scan_t = -100
    mod._disabler_scan_hit = false
    mod._companion_kind = nil
    mod._dh_scan_t = -100
    mod._dh_scan_hit = false
    mod._dh_near = false
    mod._dh_latched = false
    mod._heal_skip = mod._heal_skip or {}
    mod._heal_lock_ally = nil
    mod._heal_lock_since = nil
    mod._rescue_scan_t = -100
    mod._rescue_n = 0
    mod._pet_failed_targets = setmetatable({}, {__mode="k"})
    mod._pet_downed_health = setmetatable({}, {__mode="k"})
    mod._pet_order_sample = nil
    mod._pet_order_history = {}
    mod._pet_feedback_counters = {}
    mod._pet_order_serial = 0
    mod._det_stage = nil
    mod._det_last_t = -100
    mod._det_close_unit = nil
    mod._det_close_since = 0
    mod._doomed_unit = nil
    mod._doomed_scan_t = -100
    mod._doomed_valid = false
    mod._doomed_hp = 100
    mod._doomed_bleed = 0
    mod._doomed_fire = false
    mod._doomed_warp = false
    mod._doomed_toxin = false
    mod._cur_los_unit = nil
    mod._cur_los_t = 0
    mod._cur_los_scan_t = -100
    mod._dog_close = false
    mod._order_key_t = -100
    mod._exec_scan_t = -100
    mod._exec_n = 0
    mod._manual_target = nil
    mod._empty_press_t = -100

    -- Cached V3.9 build profile.  These fields are intentionally simple scalars rather
    -- than a freshly allocated table so the 10 Hz think loop stays allocation-free.
    mod._build_profile_unit = nil
    mod._build_profile_t = -100
    mod._build_improved_tagging = false
    mod._build_medicae = false
    mod._build_purgator = false
    mod._build_combat_max = 0

    -- AutoTag_Survey integration. Automatic companion orders use the same SmartTag
    -- infrastructure as a player's manual ping/order. Keep a tiny, one-shot handoff table
    -- so AutoTag can tell "SmartPet generated this companion_order" from "the player tagged
    -- this by hand" without changing the game's tag template or depending on load order.
    -- Entries are consumed by AutoTag on SmartTag.init and expire quickly on their own.
    mod._autotag_auto_order_tags = mod._autotag_auto_order_tags or {}

    pcall(function()
    	local pt = OutlineSettings.PlayerUnitOutlineExtension
    	if pt and not pt[OUTLINE_NAME] then
    		pt[OUTLINE_NAME] = {
    			priority = 1,
    			color = GREEN,
    			material_layers = OUTLINE_LAYERS,
    			visibility_check = function(unit)
    				return HEALTH_ALIVE[unit] and true or false
    			end,
    		}
    	end

    	local mt = OutlineSettings.MinionOutlineExtension
    	if mt and not mt[mod._AUTO_DOCTRINE_OUTLINE_NAME] then
    		mt[mod._AUTO_DOCTRINE_OUTLINE_NAME] = {
    			priority = 4,
    			color = mod._AUTO_DOCTRINE_OUTLINE_COLOR,
    			material_layers = { "minion_outline", "minion_outline_reversed_depth" },
    			visibility_check = function(unit)
    				return HEALTH_ALIVE[unit] and true or false
    			end,
    		}
    	end
    end)

    -- NEXT21: all Pet control tickets stay on main, but an epoch change
    -- revokes their ownership before an old hold/order can be reused.
    local pet_owner_refs = setmetatable({}, {__mode="v"})
    local pet_has_context = false
    local pet_context_generation = 0
    function _pet_clock_reset_next21(t)
        if mod._det_reset146 then mod._det_reset146() end
        pet_has_context = false
        pet_context_generation = pet_context_generation + 1
        pet_owner_refs.targeting, pet_owner_refs.manager, pet_owner_refs.session = nil, nil, nil
        if mod._order_reset then mod._order_reset() end
        if mod._reset_decoder_context then mod._reset_decoder_context() end
        if mod._v45_reset then mod._v45_reset() end
        if mod._auto_doctrine_reset_receipts then mod._auto_doctrine_reset_receipts() end
        if mod._pet_rescue_reset then mod._pet_rescue_reset() end
        if mod._pet_response73 then mod._pet_response73:reset() end
        for _,key in ipairs({'_pending_order','_await_confirm','_launch_heal','_launch_flame',
            '_det_stage','_det_close_unit','_det_cluster_dog',
            '_heal_auto_stage','_heal_auto_target','_base_skill_auto_stage','_flame_auto_stage',
            '_flame_auto_target','_flame_auto_point','_flame_preaim_target','_flame_preaim_point',
            '_flame_scan_target','_flame_scan_point','_flame_scan_mode','_flame_scan_cluster','_flame_scan_high',
            '_heal_wield_t','_heal_wield_last','_heal_aligned_since','_heal_aligned_last',
            '_heal_aligned_ally','_flame_aligned_since','_skill_trace_tx','_skill_orphan_wield_t',
            '_dodge_move_override','_pet_order_sample','_pet_skull_tag_call',
            '_auto_doctrine_no_need_since','_current_target','_manual_target','_heal_lock_ally',
            '_heal_lock_since'}) do mod[key]=nil end
        for _,key in ipairs({'_auto_f_request','_dodge_request','_slide_request','_suppress_hold',
            '_auto_doctrine_owned','_panic_latch'}) do mod[key]=false end
        for _,key in ipairs({'_heal_auto_hold_until','_heal_auto_next_t','_base_skill_auto_next_t',
            '_det_close_since','_det_cluster_n',
            '_skull_skill_preempt_until','_flame_auto_hold_until','_flame_auto_next_t',
            '_auto_f_next_t','_auto_f_lock_until','_auto_doctrine_lock_until',
            '_auto_doctrine_stop_retry_until',
            '_dodge_next_t','_dodge_move_until','_slide_next_t','_slide_hold_until',
            '_panic_until',
            '_last_order_t','_order_key_t','_next_update_t','_next_think_t'}) do mod[key]=0 end
        mod._last_manual_t=t -- retain a conservative manual quiet period
        mod._pending_stale=0
        mod._known_tags={}
        mod._autotag_auto_order_tags={}
        mod._pet_failed_targets=setmetatable({}, {__mode='k'})
        -- NEXT24: detonation is another Pet-owned main-clock transaction.
        -- Revoke its old hold/dwell and cluster cache with the other tickets.
        mod._det_last_t=-100;mod._det_cluster_t=-100
        mod._threat_cache=setmetatable({},{__mode='k'})
        mod._threat_ranked={};mod._threat_summary={};mod._threat_last_scan_t=-100
        mod._threat_force_scan=true;mod._auto_f_motion=setmetatable({},{__mode='k'})
        mod._threat_event_hint=setmetatable({},{__mode='k'})
        mod._seen_scan_t=-100;mod._flame_scan_t=-100
        mod._disabler_scan_t=-100;mod._dh_scan_t=-100;mod._rescue_scan_t=-100
        if mod._heal_clear_view_restore then mod._heal_clear_view_restore() end
        if mod._flame_clear_view_restore then mod._flame_clear_view_restore() end
        if mod._flame_clear_restore_context then mod._flame_clear_restore_context() end
    end

    function _pet_targeting_context()
        local state=Managers and Managers.state
        local manager=state and state.extension
        local session=state and state.game_session
        local player, unit, ext = core18._registered_targeting_context18()
        if not mod:is_enabled() or not ext then
            if pet_has_context then _pet_clock_reset_next21(mod._pet_clock_main_next21 or 0) end
            return
        end
        if pet_has_context and (pet_owner_refs.targeting~=ext or pet_owner_refs.manager~=manager
            or pet_owner_refs.session~=session) then
            _pet_clock_reset_next21(mod._pet_clock_main_next21 or 0)
        end
        pet_has_context = true
        pet_owner_refs.targeting, pet_owner_refs.manager, pet_owner_refs.session = ext, manager, session
        return player,unit,ext,manager,pet_context_generation
    end

    function _time_main()
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local clock=core and core.smart_time
        local t
        if clock then t=clock:now('main') elseif Managers.time then t=Managers.time:time("main") end
        if type(t)~='number' or t~=t or t<0 or t==math.huge then
            if pet_has_context then _pet_clock_reset_next21(mod._pet_clock_main_next21 or 0) end
            return nil
        end
        local generation=clock and clock:generation() or nil
        local prior=mod._pet_clock_main_next21
        local previous_generation=mod._pet_clock_generation_next21
        mod._pet_clock_main_next21=t;mod._pet_clock_generation_next21=generation
        if prior and (t<prior or (generation~=nil and previous_generation~=nil
            and generation~=previous_generation)) then _pet_clock_reset_next21(t) end
        return t
    end

    function _now()
    	local ok, t = pcall(_time_main)
    	if ok and t then
    		return t
    	end
    	return nil
    end

    function _main_now()
    	local ok, t = pcall(_time_main)
    	if ok and t then
    		return t
    	end
    	return 0
    end


    function _autotag_note_automatic_order(unit)
    	local now = _main_now()
    	for tagged_unit, expires in pairs(mod._autotag_auto_order_tags) do
    		if expires < now then
    			mod._autotag_auto_order_tags[tagged_unit] = nil
    		end
    	end
    	if unit then
    		mod._autotag_auto_order_tags[unit] = now + CFG.AUTOTAG_ORDER_HANDOFF_TTL
    	end
    end

    function _autotag_forget_automatic_order(unit)
    	if unit then
    		mod._autotag_auto_order_tags[unit] = nil
    	end
    end

    -- Public, deliberately narrow bridge for AutoTag_Survey. It is a CONSUME operation:
    -- one automatic order may suppress exactly one SmartTag.init classification. Manual
    -- companion orders are never entered into this table, so they continue to count as
    -- manual input and AutoTag still respects them.
    function mod.smartpet_consume_automatic_order_tag(target_unit)
    	if not target_unit then
    		return false
    	end
    	local expires = mod._autotag_auto_order_tags[target_unit]
    	if not expires then
    		return false
    	end
    	mod._autotag_auto_order_tags[target_unit] = nil
    	return expires >= _main_now()
    end

    -- Medicae/Purgator are higher-value actions than continuing a gun order. Fatshark's
    -- exact validators require the specialized skull to be back in STATES.following, while
    -- our automatic attack orders can keep it in following_shooting indefinitely by
    -- refreshing the companion tag. When a full-auto skill has a real candidate, cancel
    -- THIS player's active companion-order tag and briefly suppress re-ordering so the
    -- vanilla tag template can return the skull to following. We only touch the dedicated
    -- companion marker, never a normal squad ping.
    COMPANION_ORDER_TAG_NAMES = {
    	enemy_companion_target = true,
    	servo_skull_enemy_companion_target = true,
    }

    function _is_companion_order_tag(tag)
    	if not tag then
    		return false
    	end
    	local template = tag.template and tag:template() or tag._template
    	if not template then
    		return false
    	end
    	return COMPANION_ORDER_TAG_NAMES[template.name] or template.marker_type == "unit_threat_companion" or false
    end

    function _skull_skill_preempt_active()
    	if (mod._skull_skill_preempt_until or 0) <= _main_now() then
    		mod._skull_skill_preempt_until = 0
    		mod._skull_skill_preempt_reason = nil
    		return false
    	end
    	return true
    end

    function _clear_skull_skill_preempt(reason)
    	if not reason or mod._skull_skill_preempt_reason == reason then
    		mod._skull_skill_preempt_until = 0
    		mod._skull_skill_preempt_reason = nil
    	end
    end

    -- V3.9.5 hotfix: these helpers must be in lexical scope before
    -- _preempt_skull_attack_order() calls _dbg(). Defining them later makes Lua resolve
    -- that call as a global `_dbg`, which is nil and crashes the full-auto skill preempt path.
    function _fmt(fmt, ...)
    	if select("#", ...) == 0 then
    		return fmt
    	end
    	local ok, msg = pcall(string.format, fmt, ...)
    	return ok and msg or fmt
    end

    function _dbg(t, fmt, ...)
    	if not mod:get("debug_enabled") then
    		return
    	end
    	local msg = _fmt(fmt, ...)
    	if msg == mod._last_dbg_msg and t - mod._last_dbg_t < 1.0 then
    		return
    	end
    	mod._last_dbg_t = t
    	mod._last_dbg_msg = msg
    	mod:info("[SmartPet] " .. msg)
    end

    function _dbg_slow(t, fmt, ...)
    	if not mod:get("debug_enabled") then
    		return
    	end
    	local msg = _fmt(fmt, ...)
    	if msg == mod._last_slow_msg and t - mod._last_slow_t < 3.0 then
    		return
    	end
    	mod._last_slow_t = t
    	mod._last_slow_msg = msg
    	mod:info("[SmartPet] " .. msg)
    end

    -- Mission-level diagnostics for automatic Servo-Skull skills. These counters distinguish
    -- "no legal Medicae/Purgator opportunity" from "candidate existed but a safety gate won".
    function mod._skill_stats_reset()
    	mod._skill_stats = {}
    	mod._skill_stats_logged = false
    	mod._skill_stat_last_target = {}
    	mod._skill_stat_last_rate = {}
    end

    function mod._skill_stat_bump(key, amount)
    	if not mod._skill_stats then mod._skill_stats_reset() end
    	mod._skill_stats[key] = (tonumber(mod._skill_stats[key]) or 0) + (tonumber(amount) or 1)
    end

    function mod._skill_stat_candidate(kind, target, now)
    	if not target then return end
    	if not mod._skill_stats then mod._skill_stats_reset() end
    	kind = tostring(kind or "unknown")
    	now = tonumber(now) or 0
    	local prev = mod._skill_stat_last_target[kind]
    	if not prev or prev.unit ~= target or now - (prev.t or -100) >= 1.0 then
    		mod._skill_stat_bump(kind .. "_candidates")
    		mod._skill_stat_last_target[kind] = { unit = target, t = now }
    	end
    end

    function mod._skill_stat_rate_bump(key, now, gap)
    	if not mod._skill_stats then mod._skill_stats_reset() end
    	now = tonumber(now) or 0
    	gap = tonumber(gap) or 0.5
    	local last = tonumber(mod._skill_stat_last_rate[key]) or -100
    	if now - last >= gap then
    		mod._skill_stat_last_rate[key] = now
    		mod._skill_stat_bump(key)
    	end
    end

    function mod._skill_stats_log(reason)
        if reason=="game-state-exit" or reason=="mod-unload" then
            mod._skill_last_mission17={}
            for k,v in pairs(mod._skill_stats or {}) do
                if type(k)=="string" and type(v)=="number" and v==v then mod._skill_last_mission17[k]=v end
            end
        end
    	if mod._skill_stats_logged then return end
    	local s = mod._skill_stats or {}
    	mod:info(_fmt("SmartPet AUTO-SKILL SUMMARY [%s]: flame candidates=%d started=%d release=%d cancel=%d sd_reject=%d budget_reject=%d skull_busy=%d reserve_last=%d last_charge_spent=%d doctrine_wait=%d doctrine_yield=%d no_candidate=%d not_aimable=%d off_angle_skip=%d alt_in_angle=%d reload_wait=%d view_snap=%d snap_release=%d snap_no_confirm=%d snap_restore=%d vanilla_reject=%d | heal candidates=%d started=%d release=%d cancel=%d sd_reject=%d preempt_busy=%d no_help=%d validator_reject=%d distance_reject=%d no_candidate=%d no_charge=%d skull_busy=%d no_build=%d no_rule=%d no_ability=%d no_skull=%d owner_disabled=%d manual_blitz=%d snap_attempt=%d snap_release=%d snap_no_confirm=%d snap_restore=%d | doctrine considered=%d requested=%d lock=%d not_ready=%d active=%d no_ammo=%d skill_busy=%d movement=%d not_ranged=%d defense=%d pressure=%d no_target=%d sd_reject=%d owned=%d stop_req=%d auto_ended=%d",
    		tostring(reason or "-"),
    		tonumber(s.flame_candidates) or 0, tonumber(s.flame_started) or 0, tonumber(s.flame_release) or 0, tonumber(s.flame_cancel) or 0,
    		tonumber(s.flame_sd_reject) or 0, tonumber(s.flame_budget_reject) or 0, tonumber(s.flame_skull_busy) or 0,
    		tonumber(s.flame_reserve_last) or 0, tonumber(s.flame_last_charge_spent) or 0,
    		tonumber(s.flame_doctrine_wait) or 0, tonumber(s.flame_doctrine_yield) or 0,
    		tonumber(s.flame_no_candidate) or 0, tonumber(s.flame_not_aimable) or 0,
    		tonumber(s.flame_off_angle_skip) or 0, tonumber(s.flame_alt_in_angle) or 0, tonumber(s.flame_reload_wait) or 0,
    		tonumber(s.flame_view_snap) or 0, tonumber(s.flame_snap_release) or 0, tonumber(s.flame_snap_no_confirm) or 0, tonumber(s.flame_snap_restore) or 0,
    		tonumber(s.flame_vanilla_reject) or 0,
    		tonumber(s.heal_candidates) or 0, tonumber(s.heal_started) or 0, tonumber(s.heal_release) or 0, tonumber(s.heal_cancel) or 0,
    		tonumber(s.heal_sd_reject) or 0, tonumber(s.heal_preempt_busy) or 0,
    		tonumber(s.heal_no_help) or 0, tonumber(s.heal_validator_reject) or 0, tonumber(s.heal_distance_reject) or 0,
    		tonumber(s.heal_no_candidate) or 0, tonumber(s.heal_no_charge) or 0, tonumber(s.heal_skull_busy) or 0,
    		tonumber(s.heal_no_build) or 0, tonumber(s.heal_no_rule) or 0, tonumber(s.heal_no_ability) or 0, tonumber(s.heal_no_skull) or 0,
    		tonumber(s.heal_owner_disabled) or 0, tonumber(s.heal_manual_blitz) or 0,
    		tonumber(s.heal_snap_attempt) or 0, tonumber(s.heal_snap_release) or 0, tonumber(s.heal_snap_no_confirm) or 0, tonumber(s.heal_snap_restore) or 0,
    		tonumber(s.doctrine_considered) or 0, tonumber(s.doctrine_requested) or 0, tonumber(s.doctrine_lock) or 0, tonumber(s.doctrine_not_ready) or 0,
    		tonumber(s.doctrine_active) or 0, tonumber(s.doctrine_no_ammo) or 0, tonumber(s.doctrine_skill_busy) or 0,
    		tonumber(s.doctrine_movement) or 0, tonumber(s.doctrine_not_ranged) or 0, tonumber(s.doctrine_defense) or 0, tonumber(s.doctrine_pressure) or 0,
    		tonumber(s.doctrine_no_target) or 0, tonumber(s.doctrine_sd_reject) or 0,
    		tonumber(s.doctrine_owned_confirmed) or 0, tonumber(s.doctrine_stop_requested) or 0, tonumber(s.doctrine_auto_ended) or 0))
    	mod:info(_fmt("SmartPet VOLTAIC v40 [%s]: offense_sent=%d boss=%d elite_pack=%d reserve_held=%d no_surplus=%d defensive_sent=%d safety_veto=%d sd_reject=%d",
    		tostring(reason or "-"),
    		tonumber(s.voltaic_offense_sent) or 0,
    		tonumber(s.voltaic_offense_boss) or 0,
    		tonumber(s.voltaic_offense_elite_pack) or 0,
    		tonumber(s.voltaic_reserve_held) or 0,
    		tonumber(s.voltaic_no_surplus) or 0,
    		tonumber(s.voltaic_defensive_sent) or 0,
    		tonumber(s.voltaic_safety_veto) or 0,
    		tonumber(s.voltaic_sd_reject) or 0))
    	mod._skill_stats_logged = true
    end

    -- Console/file diagnostics for automatic Servo-Skull skills. Unlike `_dbg`, these are
    -- intentionally written with mod:info so a single test run leaves a complete timeline in
    -- the Darktide log even when on-screen debug is disabled. Events are transaction-level only.
    function mod._skill_trace_start(kind, reason, target, extra)
    	local now = tonumber(_main_now()) or 0
    	mod._skill_trace_seq = (tonumber(mod._skill_trace_seq) or 0) + 1
    	mod._skill_stat_bump(tostring(kind or "unknown") .. "_started")
    	mod._skill_trace_tx = {
    		id = mod._skill_trace_seq,
    		kind = tostring(kind or "unknown"),
    		start_t = now,
    		hold_t = nil,
    		last_hold_log_t = -100,
    		last_hold_reason = nil,
    		target = target and tostring(target) or "-",
    	}
    	mod:info(_fmt("SmartPet SKILLTRACE START id=%d kind=%s t=%.3f reason=%s target=%s%s",
    		mod._skill_trace_tx.id, mod._skill_trace_tx.kind, now, tostring(reason or "-"),
    		mod._skill_trace_tx.target, extra and (" | " .. tostring(extra)) or ""))
    end

    function mod._skill_trace_phase(kind, phase, reason, extra)
    	local tx = mod._skill_trace_tx
    	if not tx or tx.kind ~= tostring(kind or "unknown") then return end
    	local now = tonumber(_main_now()) or 0
    	phase = tostring(phase or "STATE")
    	reason = tostring(reason or "-")
    	if phase == "HOLD" then
    		if not tx.hold_t then tx.hold_t = now end
    		-- Log immediately when the reason changes, then at most once every 0.75 s while
    		-- the same condition keeps the skill in hand.
    		if tx.last_hold_reason == reason and now - (tx.last_hold_log_t or -100) < 0.75 then return end
    		tx.last_hold_reason = reason
    		tx.last_hold_log_t = now
    	end
    	mod:info(_fmt("SmartPet SKILLTRACE %s id=%d kind=%s elapsed=%.3f hold=%.3f reason=%s%s",
    		phase, tx.id, tx.kind, math.max(0, now - (tx.start_t or now)),
    		tx.hold_t and math.max(0, now - tx.hold_t) or 0, reason,
    		extra and (" | " .. tostring(extra)) or ""))
    end

    function mod._skill_trace_end(kind, result, reason, extra)
    	local tx = mod._skill_trace_tx
    	if not tx or tx.kind ~= tostring(kind or "unknown") then return end
    	local now = tonumber(_main_now()) or 0
    	local stat_result = string.lower(tostring(result or "end"))
    	mod._skill_stat_bump(tostring(kind or "unknown") .. "_" .. stat_result)
    	mod:info(_fmt("SmartPet SKILLTRACE END id=%d kind=%s result=%s elapsed=%.3f hold=%.3f reason=%s%s",
    		tx.id, tx.kind, tostring(result or "END"), math.max(0, now - (tx.start_t or now)),
    		tx.hold_t and math.max(0, now - tx.hold_t) or 0, tostring(reason or "-"),
    		extra and (" | " .. tostring(extra)) or ""))
    	mod._skill_trace_tx = nil
    end

    -- If the grenade/Blitz slot remains visibly wielded after automation has no active
    -- transaction, record it. This is diagnostic only: it never swaps the player's weapon.
    function mod._skill_trace_orphan_tick(ctx)
        if mod._order_cancel then mod._skill_orphan_wield_t=nil; return end
    	if not ctx or ctx.kind ~= "skull" then
    		mod._skill_orphan_wield_t = nil
    		return
    	end
    	if mod._heal_auto_stage or mod._flame_auto_stage or mod._base_skill_auto_stage then
    		mod._skill_orphan_wield_t = nil
    		return
    	end
    	local ude = ctx.unit and ScriptUnit.has_extension(ctx.unit, "unit_data_system")
    	local inv = ude and ude:read_component("inventory")
    	if not inv or inv.wielded_slot ~= "slot_grenade_ability" then
    		if mod._skill_orphan_wield_t then
    			local now = tonumber(_main_now()) or 0
    			mod:info(_fmt("SmartPet SKILLTRACE ORPHAN_END held=%.3f reason=left-grenade-slot",
    				math.max(0, now - mod._skill_orphan_wield_t)))
    		end
    		mod._skill_orphan_wield_t = nil
    		return
    	end
    	local now = tonumber(_main_now()) or 0
    	if not mod._skill_orphan_wield_t then
    		mod._skill_orphan_wield_t = now
    		mod._skill_orphan_last_log_t = -100
    	end
    	if now - (mod._skill_orphan_last_log_t or -100) < 0.75 then return end
    	mod._skill_orphan_last_log_t = now
    	local ae = ScriptUnit.has_extension(ctx.unit, "ability_system")
    	local ability_name = "unknown"
    	if ae and ae.ability_name then
    		local ok, name = pcall(ae.ability_name, ae, "grenade_ability")
    		if ok and name then ability_name = tostring(name) end
    	end
    	mod:info(_fmt("SmartPet SKILLTRACE ORPHAN_HOLD held=%.3f ability=%s reason=no-active-auto-transaction (manual-or-engine-stuck)",
    		math.max(0, now - mod._skill_orphan_wield_t), ability_name))
    end

    function _preempt_skull_attack_order(t, ctx, reason)
    	mod._skull_skill_preempt_until = _main_now() + 2.5
    	mod._skull_skill_preempt_reason = reason
    	mod._pending_order = nil
        local compat = get_mod("DT13Compat")
        local sts = compat and compat.smarttag_system5 and compat.smarttag_system5()
        local sample = mod._pet_order_sample
        local order = sample and sample.skull_order
        -- No new ownership registry. Only an existing exact host-side automatic
        -- receipt authorizes canceling a companion tag; unknown or independently
        -- dispatched/manual orders remain native-owned.
        if sts and order and order.host_tag_issued and order.request_linked and order.tag_id
            and order.refs and order.refs.owner == ctx.unit and order.refs.tags == sts
            and order.refs.session == Managers.state.game_session and order.refs.target == sample.target
            and sample.companion == order.refs.skull and mod._pet_owned_skull_tag5
            and mod._pet_owned_skull_tag5(order) then
            local status, id, tag = compat.smarttag_match33(sample.target,sts,ctx.unit,"servo_skull_enemy_companion_target",order.tag_id)
            local known, owner, template = compat.smarttag_details5(tag)
            if status == "TAGGED" and id == order.tag_id and known and owner == ctx.unit
                and template.name == "servo_skull_enemy_companion_target" and type(sts.cancel_tag) == "function" then
                local ok, result = pcall(sts.cancel_tag, sts, id, ctx.unit, true)
                if ok and result ~= false then _dbg(t, "full-auto %s: requested cancellation of exact owned skull tag", tostring(reason)) end
            end
        end
    	mod._current_target = nil
    	mod._target_acquired_t = 0
    end

    function _panic_active()
    	if mod._panic_latch then
    		return true
    	end
    	return mod._panic_until > _main_now()
    end

    -- Checkbox settings added after release read back as nil on profiles saved by an
    -- older version, so every new boolean goes through this instead of a bare :get().
    function _opt(key, dflt)
    	local v = mod:get(key)
    	if v == nil then
    		return dflt
    	end
    	return v
    end

    -- V0.6.1: SmartDefense owns local-player defensive inputs. SmartPet remains the
    -- companion/Servo-Skull automation layer and asks SmartDefense only for a short safety
    -- handshake before player-consuming automatic skills. These are methods rather than
    -- locals because SmartPet already sits close to Lua's 200-local main-chunk limit.
    function mod._smartdefense_mod()
    	local ok, sd = pcall(get_mod, "SmartCombatCore")
    	return ok and sd or nil
    end

    function mod._smartdefense_active()
    	local sd = mod._smartdefense_mod()
    	if not sd or not sd._smart_feature_enabled or not sd._smart_feature_enabled("SmartDefense") then return false end
    	if sd.is_active then
    		local ok, active = pcall(sd.is_active)
    		if ok then return active == true end
    	end
    	return false
    end

    function mod._sd_can_start_skill(kind, budget)
    	local sd = mod._smartdefense_mod()
    	if not sd or not mod._smartdefense_active() or not sd.can_start_companion_skill then
    		return true
    	end
    	local ok, safe = pcall(sd.can_start_companion_skill, kind, budget)
    	return not ok or safe ~= false
    end

    function mod._sd_release_safe(kind, remaining)
    	local sd = mod._smartdefense_mod()
    	if not sd or not mod._smartdefense_active() or not sd.skill_release_safe then
    		return true
    	end
    	local ok, safe = pcall(sd.skill_release_safe, kind, remaining)
    	return not ok or safe ~= false
    end

    function mod._sd_skill_committed(kind, budget)
    	local sd = mod._smartdefense_mod()
    	if not sd or not mod._smartdefense_active() or not sd.companion_skill_committed then return end
    	pcall(sd.companion_skill_committed, kind, budget)
    end

    function _breed_name_body(unit)
    	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
    	local breed = ude and ude:breed()
    	return breed and breed.name
    end

    function _breed_name(unit)
    	local ok, name = pcall(_breed_name_body, unit)
    	return ok and name or nil
    end

    -- V4.1.0: shared read-only threat probes backed by the 1.12.5 AI behavior extension.
    -- MinionBehaviorExtension:running_action() exposes the currently active behavior-tree
    -- leaf (for example leap / shoot_net / charge / shoot). Missing internals fail closed.
    function _minion_running_action(unit)
    	local be = unit and ScriptUnit.has_extension(unit, "behavior_system")
    	if not be or not be.running_action then
    		return nil, nil, false
    	end
    	local ok, action_name, action_data = pcall(be.running_action, be)
    	if not ok then
    		return nil, nil, false
    	end
    	if action_name == nil then
    		return nil, action_data, true
    	end
    	return tostring(action_name), action_data, true
    end


end
