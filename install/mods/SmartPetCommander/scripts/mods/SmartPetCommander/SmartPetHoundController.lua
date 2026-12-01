-- SmartPetCommander / Hound. Physical policy extracted from the v4.7.10.42 source.
-- Owns ONLY the companion's native scoring and envelope; no independent input hook.
-- The ranking and thresholds intentionally remain equivalent to the original policy.
local M = {}
function M.envelope(mod, ENV, _opt)
		ENV.max_d = mod:get("dog_max_distance") or 25
	local configured_cone = tonumber(mod:get("dog_cone_angle"))
    ENV.cone = (configured_cone == nil or configured_cone == 180) and 360 or configured_cone
	ENV.interval = mod:get("dog_interval") or 4
	ENV.switch = mod:get("dog_switch_interval") or 5
	ENV.check_blocks = false
	ENV.allow_wall_target = true
	ENV.far_exempt = false
	ENV.skip_game_excluded = _opt("dog_skip_game_excluded", true)
	-- Hunter reach: snipers and bombers are worth a run beyond the normal leash,
	-- each up to its own distance (0 = no extension). Rescue reach works the same
	-- way for an enemy that is actively holding a teammate.
	ENV.sniper_d = mod:get("dog_dist_sniper") or 40
	ENV.bomber_d = mod:get("dog_dist_bomber") or 80
	ENV.rescue_d = mod:get("dog_rescue_distance") or 40
	ENV.leash_enabled = _opt("dog_leash_enabled", true)
	local leash=tonumber(mod:get("dog_leash_distance"))
    -- Existing DMF 20 m default migrates to the closer HOTFIX97 14 m owner envelope.
    -- Non-default custom distances are preserved; rescue and critical threat retain exemptions.
    ENV.leash_d = (leash == nil or leash == 20) and 14 or leash
	ENV.require_los = _opt("dog_require_los", true)
	ENV.los_hunt_exempt = _opt("dog_los_hunters", true)
	ENV.check_nav = _opt("dog_check_navmesh", true)
	ENV.hold_pin = _opt("dog_hold_pin", true)
	-- Close-combat mode (keybind): leash everything to the close radius and guard
	-- all around - no sniper/bomber trips mid-brawl. Teammate rescue keeps its
	-- full reach: a carried ally is exactly the emergency this mode must not mute.
	if mod._dog_close then
		local close_d = mod:get("dog_close_distance") or 10
		ENV.max_d = math.min(ENV.max_d, close_d)
		ENV.sniper_d = math.min(ENV.sniper_d, close_d)
		ENV.bomber_d = math.min(ENV.bomber_d, close_d)
		ENV.leash_d = math.min(ENV.leash_d, close_d)
		ENV.cone = 360
	end
	return ENV
end
function M.score_factory(mod, deps)
    local _teammate_within = deps.teammate_within
    local BURSTERS = deps.BURSTERS
    local HOUNDS = deps.HOUNDS
    local TRAPPERS = deps.TRAPPERS
    local MUTANTS = deps.MUTANTS
    local SNIPERS = deps.SNIPERS
    local BOMBERS = deps.BOMBERS
    local FLAMERS = deps.FLAMERS
    local SHOTGUNNERS = deps.SHOTGUNNERS
    local REAPERS = deps.REAPERS
    local PLASMA = deps.PLASMA
    local GUNNERS = deps.GUNNERS
    local HOUNDMASTERS = deps.HOUNDMASTERS
    local _opt = deps.opt

local function _score_dog(name, tags, d, epos)
	if BURSTERS[name] then
		-- Only reachable with 'skip targets the game keeps it away from' turned off.
		-- The kick on a Poxburster deals zero damage (safe knockback), but the
		-- forbidden radius still applies: a knockback TOWARD someone helps nobody.
		if _opt("dog_burster_never", false) then
			return 0
		end
		local forbidden = mod:get("dog_dist_burster_forbidden") or 10
		if d < forbidden then
			return 0
		end
		if epos and mod:get("burster_team_radius") and _teammate_within(epos, forbidden) then
			return 0
		end
		return mod:get("dog_prio_burster_far") or 0
	end
	-- Kick-only breeds first. A hound/mutant actually holding an ally never reaches
	-- these lines - the rescue branch in _score catches it earlier.
	if HOUNDS[name] then
		return mod:get("dog_prio_hound") or 0
	end
	if MUTANTS[name] then
		return mod:get("dog_prio_mutant") or 0
	end
	if REAPERS[name] then
		return mod:get("dog_prio_reaper") or 0
	end
	if HOUNDMASTERS[name] then
		-- "pushed_away" breed: the pounce deals zero damage and the dog is shoved
		-- off with 10 s of stagger immunity on the target - a strictly wasted order.
		return mod:get("dog_prio_houndmaster") or 0
	end
	if tags.elite and tags.ogryn then
		-- Crushers / Bulwarks: only scratched with a full re-approach per hit.
		return mod:get("dog_prio_elite_ogryn") or 0
	end
	if TRAPPERS[name] then
		if d <= (mod:get("dog_dist_trapper") or 15) then
			return mod:get("dog_prio_trapper_close") or 0
		end
		return mod:get("dog_prio_trapper_far") or 0
	end
	if SNIPERS[name] then
		return mod:get("dog_prio_sniper") or 0
	end
	if BOMBERS[name] then
		return mod:get("dog_prio_bomber") or 0
	end
	local s = 0
	-- Gunners/plasma/shotgunners carry the elite tag and flamers the special tag, so a
	-- slider zeroed by the user must not resurrect through the generic fallbacks below -
	-- in this table 0 means never. (The skull table keeps its historical behaviour.)
	local matched = false
	if FLAMERS[name] then
		matched = true
		if d <= (mod:get("dog_dist_flamer") or 15) then
			s = math.max(s, mod:get("dog_prio_flamer_close") or 0)
		else
			s = math.max(s, mod:get("dog_prio_special_other") or 0)
		end
	end
	if SHOTGUNNERS[name] then
		matched = true
		if d <= (mod:get("dog_dist_shotgunner") or 15) then
			s = math.max(s, mod:get("dog_prio_shotgunner_close") or 0)
		else
			s = math.max(s, mod:get("dog_prio_gunner") or 0)
		end
	elseif PLASMA[name] then
		matched = true
		s = math.max(s, mod:get("dog_prio_plasma") or 0)
	elseif GUNNERS[name] then
		matched = true
		s = math.max(s, mod:get("dog_prio_gunner") or 0)
	end
	if tags.monster or tags.captain or tags.cultist_captain then
		-- The dog hangs on a Plague Ogryn / Chaos Spawn / Beast for ~1.5 s of
		-- monster-grade bites, but only kicks captains and twins once.
		s = math.max(s, mod:get("dog_prio_monster") or 0)
	end
	if not matched and s == 0 and tags.elite then
		-- Human-sized elites only (Ragers, Maulers...): ogryn-sized ones returned above.
		if d <= (mod:get("dog_dist_elite") or 10) then
			s = mod:get("dog_prio_elite_close") or 0
		else
			s = mod:get("dog_prio_elite_far") or 0
		end
	end
	if not matched and s == 0 and tags.special then
		s = mod:get("dog_prio_special_other") or 0
	end
	return s
end
    return _score_dog
end
return M
