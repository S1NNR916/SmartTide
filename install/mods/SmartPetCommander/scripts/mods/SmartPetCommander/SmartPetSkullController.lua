-- SmartPetCommander / Skull. Physical policy extracted from the v4.7.10.42 source.
-- Owns ONLY the companion's native scoring and envelope; no independent input hook.
-- The ranking and thresholds intentionally remain equivalent to the original policy.
local M = {}
function M.envelope(mod, ENV, _opt)
	ENV.max_d = mod:get("auto_max_distance") or 40
	ENV.cone = mod:get("auto_cone_angle") or 360
	ENV.interval = mod:get("auto_interval") or 1
	ENV.switch = mod:get("switch_interval") or 3
	ENV.check_blocks = true
	ENV.allow_wall_target = false
	ENV.far_exempt = true
	ENV.skip_game_excluded = false
	ENV.sniper_d = 0
	ENV.bomber_d = 0
	ENV.rescue_d = 0
	ENV.leash_enabled = false
	ENV.leash_d = 0
	ENV.require_los = false
	ENV.los_hunt_exempt = true
	ENV.check_nav = false
	ENV.hold_pin = false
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

local function _score_skull(name, tags, d, epos)
	if BURSTERS[name] then
		if mod:get("burster_never") then
			return 0
		end
		local forbidden = mod:get("dist_burster_forbidden") or 10
		if d < forbidden then
			return 0
		end
		if epos and mod:get("burster_team_radius") and _teammate_within(epos, forbidden) then
			return 0
		end
		return mod:get("prio_burster_far") or 0
	end
	if HOUNDS[name] then
		if d <= (mod:get("dist_hound") or 15) then
			return mod:get("prio_hound_close") or 0
		end
		return mod:get("prio_hound_far") or 0
	end
	if TRAPPERS[name] then
		if d <= (mod:get("dist_trapper") or 15) then
			return mod:get("prio_trapper_close") or 0
		end
		return mod:get("prio_trapper_far") or 0
	end
	if MUTANTS[name] then
		return mod:get("prio_mutant") or 0
	end
	if SNIPERS[name] then
		return mod:get("prio_sniper") or 0
	end
	if BOMBERS[name] then
		return mod:get("prio_bomber") or 0
	end
	local s = 0
    local matched = false
	if FLAMERS[name] then
        matched = true
		if d <= (mod:get("dist_flamer") or 15) then
			s = math.max(s, mod:get("prio_flamer_close") or 0)
		else
			s = math.max(s, mod:get("prio_special_other") or 0)
		end
	end
	if SHOTGUNNERS[name] then
        matched = true
		if d <= (mod:get("dist_shotgunner") or 15) then
			s = math.max(s, mod:get("prio_shotgunner_close") or 0)
		else
			s = math.max(s, mod:get("prio_gunner") or 0)
		end
	elseif REAPERS[name] then
        matched = true
		s = math.max(s, mod:get("prio_reaper") or 0)
	elseif PLASMA[name] then
        matched = true
		s = math.max(s, mod:get("prio_plasma") or 0)
	elseif GUNNERS[name] then
        matched = true
		s = math.max(s, mod:get("prio_gunner") or 0)
	end
	if tags.monster or tags.captain or tags.cultist_captain then
		s = math.max(s, mod:get("prio_monster") or 0)
	end
	if not matched and s == 0 and tags.elite then
		if d <= (mod:get("dist_elite") or 10) then
			s = mod:get("prio_elite_close") or 0
		else
			s = mod:get("prio_elite_far") or 0
		end
	end
	if not matched and s == 0 and tags.special then
		s = mod:get("prio_special_other") or 0
	end
	return s
end
    return _score_skull
end
return M
