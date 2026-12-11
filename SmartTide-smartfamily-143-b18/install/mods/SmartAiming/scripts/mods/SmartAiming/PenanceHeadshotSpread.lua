-- v4.6.6: approximate, read-only head coverage under native randomized spread.
-- This is a deterministic angular sampling proxy, not a calibrated shot chance.
-- It never changes projectiles, recoil, weapon settings or achievement progress.
local WeaponMovementState = require("scripts/extension_systems/weapon/utilities/weapon_movement_state")
local Suppression = require("scripts/utilities/attack/suppression")
local M = {}
local PI = math.pi
local TWO_PI = PI * 2
local SAMPLES = 20
local MAX_CACHE_AGE = 0.095
local MAX_YAW_PITCH = 0.45

local function ext(unit, name)
    if not unit then return nil end
    return ScriptUnit.has_extension(unit, name)
end

local function component(ude, name)
    if not ude then return nil end
    return ude:read_component(name)
end

local function spread_axes(unit, profile)
    local ude = ext(unit, "unit_data_system")
    if not ude then return nil end
    local spread = component(ude, "spread")
    if not spread then return nil end
    local yaw, pitch = tonumber(spread.yaw), tonumber(spread.pitch)
    if not yaw or not pitch then return nil end
    yaw, pitch = math.abs(yaw), math.abs(pitch)

    local buffs = ext(unit, "buff_system")
    local stat_buffs = buffs and buffs:stat_buffs() or nil
    local modifier = stat_buffs and tonumber(stat_buffs.spread_modifier) or 1
    yaw, pitch = yaw * modifier, pitch * modifier

    local suppression = component(ude, "suppression")
    if suppression then
        local suppressed_pitch, suppressed_yaw = Suppression.apply_suppression_offsets_to_spread(suppression, pitch, yaw)
        if type(suppressed_pitch) == "number" and type(suppressed_yaw) == "number" then
            pitch, yaw = math.abs(suppressed_pitch), math.abs(suppressed_yaw)
        end
    end

    local weapon = ext(unit, "weapon_system")
    local movement = component(ude, "movement_state")
    local locomotion = component(ude, "locomotion")
    local inair = component(ude, "inair_state")
    local shots = component(ude, "shooting_status")
    if not weapon or type(weapon.spread_template) ~= "function" or not movement or not locomotion or not inair or not shots then
        return nil
    end
    local template = weapon:spread_template()
    if type(template) ~= "table" then return nil end
    local movement_state = WeaponMovementState.translate_movement_state_component(movement, locomotion, inair)
    local settings = template[movement_state]
    if type(settings) ~= "table" then return nil end
    local randomized = settings.randomized_spread or {}
    local min_ratio, random_ratio
    if shots.num_shots == 0 then
        min_ratio = tonumber(randomized.first_shot_min_ratio) or 0.25
        random_ratio = tonumber(randomized.first_shot_random_ratio) or 0.40
    else
        min_ratio = tonumber(randomized.min_ratio) or 0.25
        random_ratio = tonumber(randomized.random_ratio) or 0.75
    end
    local max_ratio = math.max(0, min_ratio + random_ratio)
    yaw, pitch = yaw * max_ratio, pitch * max_ratio

    -- A single-shell weapon can still carry pellet-group deviation.
    if profile and profile.mode and profile.mode.family == "single-shell" then
        local fix = type(get_mod) == "function" and get_mod("crosshairs_fix") or nil
        local shell = fix and type(fix.get_active_shotshell) == "function" and fix.get_active_shotshell() or nil
        if shell then
            yaw = yaw + math.abs(tonumber(shell.corrected_yaw) or tonumber(shell.spread_yaw) or 0)
            pitch = pitch + math.abs(tonumber(shell.corrected_pitch) or tonumber(shell.spread_pitch) or 0)
        end
    end
    -- Engine `spread.pitch/yaw` and shotshell angles are DEGREES.
    -- The old sensor treated them as radians, rejected real hip-fire values
    -- above 0.45, and silently reverted to a fictitious small proxy.
    yaw, pitch = math.rad(yaw), math.rad(pitch)
    if yaw ~= yaw or pitch ~= pitch or yaw < 0 or pitch < 0
        or yaw > MAX_YAW_PITCH or pitch > MAX_YAW_PITCH then
        return nil
    end
    -- Third/fourth outputs preserve the true NATIVE radial distribution.
    -- On Galvanic hip-fire: first 0.05..0.10, repeat 0.35..0.60.
    return yaw, pitch, math.max(0, min_ratio), max_ratio
end

function M.new()
    local guard = {cache = nil, stats = {sampled = 0, low = 0, unknown = 0, passed = 0}}

    function guard:reset()
        self.cache = nil
    end

    -- Read-only reuse by SmartAimingBallistics. This returns the game's actual
    -- current randomized spread envelope (radians), or nil if unsupported.
    -- It has no dependence on headshot penances and never modifies the weapon.
    function guard:current_spread_axes(unit, profile)
        return spread_axes(unit, profile)
    end

    -- `first_hit` returns the nearest unit and hit-zone from the game's current
    -- shooting collision ray. `is_head` validates a natural weakspot, not body.
    function guard:allows(context)
        if type(context) ~= "table" then return true, "missing_context" end
        local unit, target = context.player, context.target
        if not unit or not target or not context.position or not context.direction or not context.first_hit then
            self.stats.unknown = self.stats.unknown + 1
            return true, "unknown_context" -- keep the existing trigger if unsupported
        end
        local ok, yaw_spread, pitch_spread, min_ratio, max_ratio = pcall(spread_axes, unit, context.profile)
        if not ok or not yaw_spread or not pitch_spread then
            self.stats.unknown = self.stats.unknown + 1
            return true, "unknown_spread"
        end
        local now = tonumber(context.now) or 0
        local required = math.max(0.5, math.min(1, (tonumber(context.min_percent) or 85) / 100))
        local cache = self.cache
        if cache and cache.target == target and cache.weapon == (context.profile and context.profile.template_name)
            and now >= cache.at and now - cache.at < MAX_CACHE_AGE
            and math.abs(cache.yaw_spread - yaw_spread) < 0.00002
            and math.abs(cache.pitch_spread - pitch_spread) < 0.00002
            and cache.required == required
            and context.angle(cache.direction, context.direction) < (0.08 * PI / 180)
            and Vector3.length(cache.position - context.position) < 0.10 then
            return cache.allowed, cache.reason
        end
        local yaw0, pitch0 = context.dir_to_angles(context.direction)
        if not yaw0 or not pitch0 then
            self.stats.unknown = self.stats.unknown + 1
            return true, "unknown_camera"
        end
        local successes = 0
        -- Evenly distributed disk samples (golden-angle spiral). Sampling actual
        -- head hit zones accounts for target silhouette, occlusions and distance.
        for i = 1, SAMPLES do
            -- The game samples radius uniformly between min_ratio and
            -- min_ratio+random_ratio, NOT uniformly inside a disk.
            local lower = max_ratio and max_ratio > 0 and
                math.max(0,math.min(1,(min_ratio or 0)/max_ratio)) or 0
            local radial = lower + (1 - lower) * ((i - 0.5) / SAMPLES)
            local phi = i * 2.399963229728653
            local dir = context.angles_to_dir(yaw0 + math.cos(phi) * radial * yaw_spread,
                pitch0 + math.sin(phi) * radial * pitch_spread)
            local hit_unit, _, hit_zone = context.first_hit(context.position, dir, context.max_distance)
            if hit_unit and context.same_target(hit_unit, target) and hit_zone == "head"
                and context.is_weakspot(hit_zone) then
                successes = successes + 1
            end
            local remaining = SAMPLES - i
            if (successes + remaining) / SAMPLES < required then
                break
            end
        end
        local fraction = successes / SAMPLES
        local allowed = fraction >= required
        local reason = allowed and "coverage_ok" or "coverage_low"
        self.cache = {at = now, target = target, weapon = context.profile and context.profile.template_name,
            yaw_spread = yaw_spread, pitch_spread = pitch_spread,
            direction = context.direction, position = context.position, required = required,
            allowed = allowed, reason = reason}
        self.stats.sampled = self.stats.sampled + 1
        if allowed then self.stats.passed = self.stats.passed + 1 else self.stats.low = self.stats.low + 1 end
        return allowed, reason
    end

    return guard
end

return M
