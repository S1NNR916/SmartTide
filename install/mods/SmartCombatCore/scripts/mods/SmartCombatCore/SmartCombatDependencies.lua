-- Smart Family v4.7.10.47; original part 1, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- Modpack 4.5.49 / SmartDefense 0.2.37: verified attack windows and shorter safe guard holds.
    -- Modpack 4.5.46: native dodge budget uses fixed/gameplay time, never main time.
    -- External-F reserve, dodge input pulses and manual guard remain unchanged.
    -- Modpack 4.5.39 / SmartDefense 0.2.36: native-aware generic melee decision engine;
    -- Transonic attunement, charged Power Sword heavy, explicit Arc manual-off and shock targeting.
    mod = get_mod("SmartCombatCore")

    NavQueries = require("scripts/utilities/nav_queries")
    Ammo = require("scripts/utilities/ammo")
    Block = require("scripts/utilities/attack/block")
    AttackSettings = require("scripts/settings/damage/attack_settings")
    DamageCalculation = require("scripts/utilities/attack/damage_calculation")
    DamageProfile = require("scripts/utilities/attack/damage_profile")
    Armor = require("scripts/utilities/attack/armor")
    mod._sms_Action = require("scripts/utilities/action/action")
    mod._sd_fixed_frame = require("scripts/utilities/fixed_frame")
    Health = require("scripts/utilities/health")
    PlayerUnitStatus = require("scripts/utilities/attack/player_unit_status")
    MinionState = require("scripts/utilities/minion_state")
    PlayerCharacterConstants = require("scripts/settings/player_character/player_character_constants")

    PI = math.pi
    TWO_PI = PI * 2

    -- SmartDefense 0.2.8 / Modpack V4.4.21
    -- Design rule: only normal player inputs are synthesized. The mod never writes inventory,
    -- movement state, invulnerability, damage reduction, toughness or evasion state and never
    -- turns the camera during ordinary combat. SmartAbilities v4.7.9 has a distinct,
    -- penance-only bounded transient snap with manual takeover and saved-view restoration.
    -- The only automatic weapon switch here is the bounded AutoUseHPStimm transaction:
    -- remember the last real weapon -> use one verified Med Stimm -> restore that exact weapon.
    -- Darktide/server remains authoritative.
    CFG = {
        SCAN_IDLE = 0.08,
        SCAN_ACTIVE = 0.025,
        EVENT_TTL = 1.25,
        MAX_DISTANCE = 125,

        HOUND_PUSH_TTI = 0.68,
        HARD_DODGE_TTI = 0.60,
        -- V4.3.33: ordinary horde melee must not consume dodge like a disabler. Trash uses
        -- last-moment block first and may spend a dodge only in a very short final window.
        HORDE_DODGE_TTI = 0.28,
        DISABLER_DODGE_TTI = 1.05,
        DISABLER_CRITICAL_RETRY_TTI = 0.40,
        DISABLER_CRITICAL_RETRY_GAP = 0.12,
        -- V4.3.30: hard-disabler detection is intentionally biased toward survival. The latch
        -- contains Lua scalars only (never engine vectors/units) and survives long enough to
        -- explain a pounce/net/charge even after the attacker leaves its attack leaf.
        DISABLER_LATCH_TTL = 1.50,
        HOUND_PREEMPT_DISTANCE = 10.0,
        MUTANT_PREEMPT_DISTANCE = 12.5,
        TRAPPER_PREEMPT_DISTANCE = 24.0,
        HOUND_360_RADIAL = 4.75,
        MUTANT_360_RADIAL = 5.75,
        TRAPPER_360_RADIAL = 7.50,
        -- V4.3.36: very-close blind radial gates repair one concrete replication hole seen in
        -- the 2026-09-26 log: a Mutant at 4.60 m was latched as `seen-not-active` because
        -- action/target/corridor data were all missing. These are intentionally smaller than
        -- the normal 360 radial envelopes and apply only to physical pounce/charge disablers.
        -- Trapper stays intent/corridor-gated to avoid spending dodge merely for standing nearby.
        HOUND_BLIND_EMERGENCY_RADIAL = 3.85,
        MUTANT_BLIND_EMERGENCY_RADIAL = 4.85,
        -- Unlike an actual native charge action, a proximity-only prediction must show
        -- real approach velocity. Otherwise an idle/stunned Mutant inside 4.85 m
        -- creates a fake dodge demand and repeatedly steals physical LMB.
        MUTANT_BLIND_MIN_CLOSING_SPEED = 1.0,
        -- Monitor melee early, but do not actually hold block this early. The real press
        -- window is calculated from fixed-step cadence, exact/heuristic timing confidence
        -- and the CURRENT action chain. This is intentionally patch-adaptive for 2026-09-29.
        MELEE_MONITOR_TTI = 0.92,
        MELEE_PARRY_TTI = 0.30,
        MELEE_MULTI_TTI = 0.92,
        MELEE_MULTI_BLOCK_HOLD = 0.54,
        MELEE_SINGLE_BLOCK_HOLD = 0.40,
        -- V4.3.32: block is a last-moment pulse, not a maintained stance. Monitoring may
        -- begin early, but ownership starts only inside this reaction window and each pulse
        -- must fully expire before another automatic melee pulse may begin.
        MELEE_LAST_MOMENT_MIN = 0.18,
        MELEE_LAST_MOMENT_MAX = 0.30,
        MELEE_MULTI_LAST_MOMENT_MAX = 0.56,
        -- One real release/fixed-frame gap between pulses. The previous 80 ms gap was
        -- long enough to miss the next swing in a fast combo after the first block.
        BLOCK_REARM_GAP = 0.030,
        CRITICAL_INPUT_VETO_TTI = 0.70,
        HARD_INPUT_VETO_TTI = 0.90,
        BLOCK_FIXED_STEPS = 2,
        BLOCK_NETWORK_MARGIN = 0.030,
        BLOCK_MIN_LEAD = 0.085,
        BLOCK_HEURISTIC_EXTRA = 0.070,
        BLOCK_RELEASE_GRACE = 0.045,
        BLOCK_POST_HIT_GRACE = 0.040,
        -- V4.3.44: confidence-aware press window. Exact scratchpad timing can wait longest;
        -- heuristic timing still gets a safety premium but no longer begins a visible block ~0.28-0.30 s
        -- before an enemy sweep merely because the attack leaf has started.
        BLOCK_EXACT_ENGAGE_PAD = 0.055,
        BLOCK_PREDICTED_ENGAGE_PAD = 0.045,
        BLOCK_HEURISTIC_ENGAGE_PAD = 0.235,
        BLOCK_EXACT_ENGAGE_MAX = 0.255,
        BLOCK_PREDICTED_ENGAGE_MAX = 0.320,
        BLOCK_HEURISTIC_ENGAGE_MAX = 0.490,
        -- V4.4.17: elite/special melee can expose only a constant heuristic TTI (0.38/0.40).
        -- The old 0.235 cap could therefore never open a block window for that threat. Expand
        -- only NON-HORDE generic heuristic leaves; trash keeps the old last-moment policy.
        BLOCK_HEURISTIC_NONHORDE_ENGAGE_PAD = 0.235,
        BLOCK_HEURISTIC_NONHORDE_ENGAGE_MAX = 0.560,
        BLOCK_HEURISTIC_RETRIGGER = 0.42,
        BLOCK_RESERVATION_MAX = 0.50,
        BLOCK_ACK_RETRY_SEC = 0.115,
        BLOCK_ACK_FAIL_SEC = 0.205,
        BLOCK_ACK_DODGE_TTI = 0.43,
        BLOCK_CHAIN_THREAT_TTI = 0.55,
        BLOCK_CHAIN_AFTER_HIT = 0.14,
        -- V4.5.38: release only an ACKed native guard after confirmed threat cessation.
        -- These are validation margins, NOT blanket reductions of normal block duration.
        GUARD_RELEASE_MIN_SCANS = 2,
        GUARD_RELEASE_SCAN_MAX_AGE = 0.12,
        GUARD_RELEASE_SCAN_GAP = 0.045,
        GUARD_RELEASE_THREAT_CLEAR_GRACE = 0.115,
        GUARD_RELEASE_NATIVE_MARGIN = 0.045,
        GUARD_RELEASE_UNKNOWN_MINIMUM = 0.22,
        GUARD_RELEASE_EXACT_IMPACT_GRACE = 0.075,

        -- Rear-melee escape while the player is intentionally moving forward. This never rotates
        -- camera/movement direction: it only adds sprint+crouch to the existing W path.
        REAR_SLIDE_HALF_ANGLE = PI * (25 / 180),
        REAR_SLIDE_TTI = 0.42,
        REAR_SLIDE_FORWARD_MIN = 0.45,

        -- V4.3.24 adaptive BLOCK timing. Runtime action-chain data remains authoritative;
        -- learning only calibrates the real request->action_block latency and a per-mission
        -- safety margin. Profiles are separated by archetype + weapon template + talent build.
        BLOCK_TIMING_SCHEMA = 1,
        BLOCK_PROFILE_SETTING = "SmartDefense_BlockTimingProfiles_v1",
        BLOCK_PROFILE_MAX_SAMPLES = 96,
        BLOCK_PROFILE_SOURCE_MAX_SAMPLES = 64,
        BLOCK_PROFILE_MIN_SAMPLES = 8,
        BLOCK_REVALIDATE_SAMPLES = 8,
        BLOCK_REVALIDATE_TOLERANCE = 0.035,
        BLOCK_SAMPLE_TIMEOUT = 0.45,
        BLOCK_TIMING_FLOOR = 0.075,
        -- Persistent learning is intentionally asymmetric: worse/slower observations raise the
        -- safety floor immediately, while improvement is allowed to decay only very slowly.
        -- One isolated high-latency sample is quarantined from the persistent profile, but is
        -- still visible to the current-mission margin so a laggy session becomes safer at once.
        BLOCK_PROFILE_P95_DECAY = 0.0005,
        BLOCK_OUTLIER_MIN_SAMPLES = 12,
        BLOCK_OUTLIER_HIGH_ADD = 0.060,
        BLOCK_OUTLIER_HIGH_MULT = 1.75,
        BLOCK_OUTLIER_CONFIRM = 3,
        BLOCK_OUTLIER_WINDOW = 12.0,
        BLOCK_SESSION_MARGIN_INITIAL = 0.025,
        BLOCK_SESSION_MARGIN_MIN = 0.015,
        BLOCK_SESSION_MARGIN_MAX = 0.140,
        BLOCK_SESSION_MARGIN_DECAY = 0.001,
        BLOCK_SESSION_MARGIN_STEP_UP_MAX = 0.025,
        BLOCK_SESSION_SAFETY = 0.015,
        BLOCK_PROFILE_STALE_EXTRA = 0.030,
        BLOCK_PROFILE_SAVE_INTERVAL = 10.0,

        -- Flight Recorder is an in-memory rolling trace fed by data SmartGuard already reads.
        -- It emits a compact console dump only on a defensive anomaly/outlier.
        FLIGHT_INTERVAL = 0.08, -- HOTFIX105: diagnostic-only sampling, not dodge/block cadence
        FLIGHT_WINDOW = 56,    -- about 4.5s of recent timing evidence
        FLIGHT_DUMP_LINES = 14, -- keep useful pre-anomaly context; smaller log dump
        FLIGHT_DUMP_COOLDOWN = 5.0,

        MELEE_REACH_HORDE = 3.75,
        MELEE_REACH_DEFAULT = 6.0,
        MELEE_REACH_OGRYN = 8.0,
        MELEE_REACH_CAPTAIN = 8.0,
        MELEE_REACH_MONSTER = 10.0,
        MELEE_SWEEP_HORDE = 1.15,
        MELEE_SWEEP_DEFAULT = 1.55,
        MELEE_SWEEP_MONSTER = 2.25,
        VERTICAL_TOL = 2.25,

        -- V4.3.31: ordinary horde BT leaves are not reliably replicated on every client.
        -- A close enemy that is server-targeting the local player is therefore allowed to
        -- create a conservative pre-commit melee window even when running_action is opaque.
        -- Elites/specials/monsters are excluded from this fallback so unknown overheads are
        -- never guessed as blockable.
        -- The opaque-horde fallback is EDGE triggered. Merely standing next to a trash mob
        -- must never refresh block every scan. It may fire once when a server-targeting horde
        -- enemy enters a very-close/fast-closing zone, and cannot rearm until that enemy leaves.
        MELEE_FALLBACK_TRIGGER_DISTANCE = 1.90,
        MELEE_FALLBACK_FAST_DISTANCE = 2.65,
        MELEE_FALLBACK_REARM_DISTANCE = 3.10,
        MELEE_FALLBACK_MIN_CLOSING = 1.00,
        MELEE_FALLBACK_BLOCK_HOLD = 0.18,

        BURSTER_DANGER = 6.0,
        MOVE_CAPTURE_TTL = 0.25,
        DODGE_REQUEST_TTL = 0.26,
        DODGE_HARD_REQUEST_TTL = 0.62,
        DODGE_MOVE_HOLD = 0.38,
        DODGE_FORCE_MOVE_HOLD = 0.28,
        -- HOTFIX138: short request-edge debounce ONLY. Native dodge cooldown
        -- and active movement_state, not artificial 300/380 ms request locks,
        -- decide when a new real dodge is possible.
        DODGE_POST_LOCK = 0.08,
        DODGE_HARD_POST_LOCK = 0.10,
        SLIDE_HOLD = 0.18,
        SLIDE_POST_LOCK = 0.60,

        PUSH_DEFAULT_BLOCK_DURATION = 0.16,
        PUSH_DEFAULT_DAMAGE_TIME = 0.20,
        PUSH_DEFAULT_RADIUS = 2.5,
        PUSH_DEFAULT_ANGLE = math.rad(100),
        PUSH_SAFETY_MARGIN = 0.035,
        -- V4.4.21: ordinary melee auto-push is deliberately horde-only and requires at least
        -- two push-neutralizable bodies in the live cone. Elite/special/monster stagger is never
        -- guessed. A short lock prevents push spam between normal block/attack windows.
        MELEE_AUTO_PUSH_MIN_TARGETS = 2,
        MELEE_AUTO_PUSH_POST_LOCK = 0.55,
        -- V4.5.21: generic native melee block-counter. Classification is derived only from the
        -- live action graph: block -> push -> optional direct damaging push_follow_up -> block.
        -- Manual RMB may repeat aggressively; SmartDefense may attempt one counter per existing
        -- defensive block pulse. This feature NEVER creates RMB merely to manufacture offense.
        MELEE_COUNTER_POST_LOCK = 0.02,
        MELEE_COUNTER_BLOCK_INPUT_TTL = 0.16,
        MELEE_COUNTER_TARGET_FRESH = 0.30,
        MELEE_COUNTER_TARGET_MAX = 3.40,
        -- v4.5.22: manual RMB is allowed to wait through stamina regeneration for the native
        -- push to become legal; SMART-origin counters stay bounded and never wait on resources.
        MELEE_COUNTER_AWAIT_PUSH_TTL = 0.11, -- legacy/static compatibility only
        MELEE_COUNTER_MANUAL_AWAIT_PUSH_TTL = 1.35,
        MELEE_COUNTER_SMART_AWAIT_PUSH_TTL = 0.14,
        MELEE_COUNTER_AIM_EXTRA_RANGE = 2.0,
        MELEE_COUNTER_FOLLOW_TTL = 0.90,
        MELEE_COUNTER_REBLOCK_MARGIN = 0.055,
        MELEE_COUNTER_SMART_POST_HOLD = 0.16,

        -- V4.5.36: physical RMB is ALWAYS vanilla manual guard. Holding LMB (without RMB)
        -- requests native Smart Melee planning. Manual guard outranks offensive automation.
        -- The old RMB trigger is intentionally removed even if saved in older DMF settings.
        SMART_MELEE_RMB_AIM_EXTRA_RANGE = 2.0,
        SMART_MELEE_RMB_BASE_REACH = 2.35,
        SMART_MELEE_RMB_MAX_AIM_RANGE = 10.0,
        SMART_MELEE_RMB_AIM_STATUS_TTL = 0.16,
        SMART_MELEE_RMB_ATTACK_REACH_PAD = 0.45,
        SMART_MELEE_RMB_ATTACK_REARM = 0.040,
        SMART_MELEE_RMB_BLOCK_CANCEL_HOLD = 0.060,
        SMART_MELEE_RMB_HORDE_NEUTRALIZE_PAD = 0.035,
        SMART_MELEE_RMB_HORDE_NEUTRALIZE_HALF_ANGLE = math.rad(58),
        SMART_MELEE_RMB_DENSE_HORDE = 3,
        -- V4.5.24: bounded receding-horizon solver. Search is over the LIVE weapon action graph,
        -- never a weapon-name combo table. The first input is executed, then the plan is rebuilt
        -- from the real game state on the next frame.
        SMART_MELEE_SOLVER_DEPTH = 6,
        SMART_MELEE_SOLVER_HORIZON = 2.6,
        SMART_MELEE_SOLVER_DISCOUNT = 0.80,
        SMART_MELEE_SOLVER_SPECIAL_FUTURE_DISCOUNT = 0.94,
        SMART_MELEE_SOLVER_REPLAN_INTERVAL = 0.100,
        SMART_MELEE_SOLVER_MIN_STEP = 0.08,
        SMART_MELEE_SOLVER_RESET_COST = 0.18,
        SMART_MELEE_SOLVER_SPECIAL_SETUP_COST = 0.08,
        SMART_MELEE_SOLVER_SPECIAL_REARM = 0.12,
        SMART_MELEE_SOLVER_SPECIAL_HOLD_MAX = 0.45,
        -- Weapon-extra special on p3 Power Sword is the ATTACK button, not this generic hold.
        -- Native heavy_attack_special permits release during the 1.6 s window after min 0.35 s.
        SMART_MELEE_POWER_SWORD_CHARGE_BOSS = 1.45,
        SMART_MELEE_POWER_SWORD_CHARGE_ELITE = 1.20,
        SMART_MELEE_POWER_SWORD_CHARGE_OTHER = 0.86,
        SMART_MELEE_ARC_REACTIVATION_AFTER_OFF = 1.00,
        SMART_MELEE_SHOCK_SPECIAL_REARM = 0.90,
        -- A synthetic Weapon Special must obey the weapon template's own input buffer. 0.20 is
        -- only a fallback for templates that do not expose action_inputs[...].buffer_time.
        SMART_MELEE_SOLVER_SPECIAL_BUFFER_FALLBACK = 0.20,
        SMART_MELEE_SOLVER_SPECIAL_BUFFER_MAX = 0.55,
        SMART_MELEE_SOLVER_SPECIAL_POST_ACK = 0.35,
        SMART_MELEE_SOLVER_SPECIAL_ACK_GRACE = 0.25,
        SMART_MELEE_SOLVER_SPECIAL_ACK_MAX = 1.10,
        SMART_MELEE_BREAKPOINT_PROBE_INTERVAL = 0.50,
        SMART_MELEE_SOLVER_MODE_SWITCH_THRESHOLD = 0.55,
        -- Mode changes are deliberately sticky: Transonic must not ping-pong stance around a
        -- single target while the runtime action graph is still settling.
        SMART_MELEE_SOLVER_MODE_SWITCH_REARM = 0.48,
        SMART_MELEE_SOLVER_MOVESET_MAX_NODES = 40,
        SMART_MELEE_SOLVER_MODE_SWITCH_COST = 0.85,
        SMART_MELEE_SOLVER_SETUP_GAIN_WEIGHT = 1.35,
        SMART_MELEE_SOLVER_CONTROL_PENALTY = 48.0,
        SMART_MELEE_SOLVER_PUSH_REARM = 0.12,
        STAMINA_SAMPLE_MAX_AGE = 0.20,
        STAMINA_REGEN_EMA_ALPHA = 0.28,
        STAMINA_RESERVE_MARGIN = 0.05,
        -- Legacy names are retained for old settings/tests only; v4.5.21 logic uses MELEE_COUNTER_*.
        KNIFE_STAB_POST_LOCK = 0.02,
        KNIFE_BLOCK_INPUT_TTL = 0.16,
        KNIFE_STAB_TARGET_FRESH = 0.30,
        KNIFE_STAB_TARGET_MAX = 2.60,
        KNIFE_STAB_AWAIT_PUSH_TTL = 0.10,
        KNIFE_STAB_FOLLOW_TTL = 0.70,
        KNIFE_STAB_REBLOCK_MARGIN = 0.055,
        PUSH_REPLAY_CAMERA_DELTA = math.rad(38),
        PUSH_MAX_TARGET_DISTANCE_EXTRA = 0.7,
        RANGED_PUSH_REQUEST_TTL = 0.18,
        RANGED_PUSH_POST_LOCK = 0.45,
        RANGED_PUSH_HARD_TTI = 0.42,
        RANGED_PUSH_LAST_RESORT_TTI = 0.38,
        RAGER_REDODGE_WINDOW = 0.72,
        RAGER_REDODGE_CORRIDOR_RADIUS = 1.35,
        RAGER_REDODGE_CORRIDOR_LENGTH = 6.0,
        HOUND_RECOVERY_MAX_CLOSING = 0.80,
        SHOTGUN_SPECIAL_REQUEST_TTL = 0.24,
        SHOTGUN_SPECIAL_POST_LOCK = 0.90,
        SHOTGUN_SPECIAL_DENSE_RADIUS = 4.25,
        SHOTGUN_SPECIAL_DENSE_MIN = 3,
        RANGED_DODGE_TTI = 0.36,
        RANGED_PANIC_TTI = 0.46,
        -- During a real ranged reload there is no melee block available. Start an evasive dodge
        -- somewhat earlier for a proven incoming hit, while retaining path/cooldown validation.
        RELOAD_MELEE_DODGE_TTI = 0.50,
        RELOAD_RANGED_DODGE_TTI = 0.48,
        RANGED_PRESSURE_COUNT = 2,
        RANGED_LOW_TOUGHNESS = 0.62,
        RECENT_DAMAGE_TTL = 0.90,

        VOLTAIC_POST_LOCK = 0.75,
        VOLTAIC_REQUEST_TTL = 0.25,
        VOLTAIC_BASE_RADIUS = 6,
        VOLTAIC_EMITTER_RADIUS = 12,
        DOCTRINE_POST_LOCK = 5.00,
        DOCTRINE_REQUEST_TTL = 0.25,

        SKILL_START_MARGIN = 0.055,
        SKILL_ABORT_MIN = 0.045,
        SKILL_HARD_REACTION_LEAD = 0.15,
        SKILL_HEURISTIC_REACTION_LEAD = 0.22,

        -- AutoUseHPStimm is intentionally conservative. It is not an HP-threshold macro:
        -- it values a recovered wound/down first, then genuinely critical HP, and starts only
        -- in a short verified safety window. No PanicStimm RMB/_get/_get_simulate logic is used.
        MED_STIMM_SLOT = "slot_pocketable_small",
        MED_STIMM_ITEM = "content/items/pocketable/syringe_corruption_pocketable",
        MED_STIMM_DAMAGE_GRACE = 0.60,
        MED_STIMM_FATAL_DAMAGE_GRACE = 0.35,
        -- Initial end-to-end weapon lockout budget (weapon -> stimm -> inject -> same weapon).
        -- A successful transaction measures its real duration and can only make this MORE
        -- conservative for the rest of the mission. Threat TTI/contact ETA must exceed the
        -- budget plus margin before a new transaction may start.
        MED_STIMM_INITIAL_LOCKOUT = 2.45,
        MED_STIMM_TTI_MARGIN = 0.20,
        MED_STIMM_APPROACH_MIN_SPEED = 0.60,
        MED_STIMM_CLEAR_RADIUS = 5.00,
        MED_STIMM_ATTEMPT_COOLDOWN = 2.50,
        -- A native/forced interruption is retried at the first newly safe window. The tiny
        -- settle avoids racing the same state transition/late network acknowledgement.
        MED_STIMM_FORCED_RETRY_MIN = 0.35,
        -- A deliberate weapon selection is the only user cancel and carries a hard minimum
        -- retry delay before the normal safety/TTI gates are evaluated again.
        MED_STIMM_PLAYER_CANCEL_RETRY = 30.00,
        MED_STIMM_INPUT_QUIET = 0.30,
        MED_STIMM_WIELD_TIMEOUT = 1.00,
        MED_STIMM_EQUIP_SETTLE = 0.08,
        MED_STIMM_CONSUME_TIMEOUT = 2.60,
        -- After the committed injection edge, inventory/wield can change before replicated health
        -- catches up. Give the server a brief acknowledgement grace instead of treating a slot
        -- change as proof of success or as an immediate forced cancel.
        MED_STIMM_POST_EDGE_ACK_GRACE = 0.60,
        MED_STIMM_EFFECT_EPSILON_FRAC = 0.01,
        MED_STIMM_RETURN_TIMEOUT = 2.00,
        MED_STIMM_CRITICAL_HP = 0.25,
        MED_STIMM_COLLAPSE_HP = 0.35,
        MED_STIMM_LAST_WOUND_HP = 0.50,
        MED_STIMM_LOW_TOUGHNESS = 0.20,
    }

end
