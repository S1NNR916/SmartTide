-- Modpack 4.5.46: bounded Medicae lock recovery and strict flame attribution.
-- Native order input and placement contracts from 4.5.44 are unchanged.
-- No component writes, network messages, resource changes or direct ability execution.
-- Placement parameters checked against MultiTargetingActionModule / BallisticRaycast
-- in the public 1.13.0 scripts snapshot, Darktide-Source-Code commit 419fe18.
local M = { VERSION = "4.5.46", HEIGHT = 2, SPEED = 12.5, GRAVITY = 19.64,
    DT = 0.4, STEPS = 5, ANGLE = math.pi / 16 }
local abs, sqrt, sin, cos = math.abs, math.sqrt, math.sin, math.cos
local function finite(x)
    return type(x) == "number" and x == x and x > -math.huge and x < math.huge
end
local function atan2(y, x)
    if math.atan2 then return math.atan2(y, x) end
    return math.atan(y, x) -- standalone Lua 5.4 tests; Darktide supplies atan2
end

-- Invert the ACTUAL five-segment explicit-Euler ray, not a continuous projectile
-- parabola and not a straight ray to the ground. For segment k, solve
-- r*sin(a) + (g*dt^2*k*(k+1)/2-dz)*cos(a) = g*dt*k*r/v.
-- Only a solution whose flight time belongs to that segment is admissible.
function M.solve_pitch(r, dz, instant)
    if not finite(r) or not finite(dz) or r < 0.05 then return nil end
    local v = instant and 2.5 or M.SPEED
    local best, flight
    for k = 0, M.STEPS - 1 do
        local b = M.GRAVITY * M.DT * M.DT * k * (k + 1) / 2 - dz
        local c = M.GRAVITY * M.DT * k * r / v
        local h = sqrt(r * r + b * b)
        if h > 0 and abs(c) <= h then
            local alpha, beta = math.asin(math.max(-1, math.min(1, c / h))), atan2(b, r)
            for branch = 1, 2 do
                local a = (branch == 1 and alpha or math.pi - alpha) - beta
                a = (a + math.pi) % (2 * math.pi) - math.pi
                local ca = cos(a)
                if ca > 0.00001 then
                    local t = r / (v * ca)
                    local pitch = a - M.ANGLE
                    if t >= k * M.DT - 0.000001 and t <= (k + 1) * M.DT + 0.000001
                        and abs(pitch) < math.pi * 0.499
                        and (not best or pitch < best) then
                        best, flight = pitch, t
                    end
                end
            end
        end
    end
    return best, flight
end

function M.surface_error(position, ground)
    if not position or not ground then return nil end
    local x, y, z = position.x, position.y, position.z
    if not finite(x) or not finite(y) or not finite(z)
        or not finite(ground.x) or not finite(ground.y) or not finite(ground.z) then return nil end
    local dx, dy, dz = x - ground.x, y - ground.y, z - M.HEIGHT - ground.z
    return sqrt(dx * dx + dy * dy + dz * dz), abs(dz)
end

-- The 0.35 s acquisition deadline is absolute. A first native lock must NOT
-- zero it: a single missing fixed-frame sample used to cancel an otherwise valid
-- order immediately. Missing lock clears release intent and continuous-lock time.
-- This function never changes a replicated target or authorizes a release.
function M.heal_commit_status(state, t, locked)
    if not finite(t) then return "expired" end
    if locked == true then
        local first = state._heal_view_commit_confirmed ~= true
        local reacquired = state._heal_v46_lock_lost == true
        state._heal_view_commit_confirmed = true
        state._heal_v46_lock_lost = nil
        return "locked", first, reacquired
    end
    state._launch_heal = nil
    state._heal_aligned_ally = nil
    state._heal_aligned_since = nil
    state._heal_aligned_last = nil
    state._heal_v46_lock_lost = true
    local deadline = state._heal_view_commit_deadline
    if not finite(deadline) or t >= deadline then return "expired" end
    return "wait"
end

-- Automatic re-equipping must not erase the existing three-second skip for an
-- un-lockable ally. A deliberate manual hold is still free to retry immediately.
function M.prune_heal_skips(skips, t, automatic)
    for unit, until_t in pairs(skips) do
        if not automatic or not finite(until_t) or not finite(t) or t >= until_t then
            skips[unit] = nil
        end
    end
end

-- Intentionally exact. Generic "servo" matches counted the Artificer lasgun,
-- while generic "flame" also admits player weapons and unattributable burn DoT.
-- Unknown profiles remain unmeasured rather than being presented as Purgator DPS.
function M.flame_report_kind(profile_name)
    if type(profile_name) ~= "string" or profile_name == "" then return "unknown" end
    if profile_name == "companion_servo_skull_flamer" then return "flame" end
    if profile_name:find("servo_skull_lasgun", 1, true) then return "lasgun" end
    return "other"
end

function M.install(mod, deps)
    local function now() return deps.now() end
    local function note(message, detail)
        mod:info("SmartPet ORDER 4.5.46 %s %s", message, detail or "")
    end
    local function component(ude, name)
        if not ude then return nil end
        local ok, value = pcall(ude.read_component, ude, name)
        return ok and value or nil
    end
    local function snapshot()
        local p = Managers.player and Managers.player:local_player_safe(1)
        local unit = p and p.player_unit
        if not unit or not ALIVE[unit] then return nil end
        local ude = ScriptUnit.has_extension(unit, "unit_data_system")
        local inv, ga = component(ude, "inventory"), component(ude, "grenade_ability_action")
        local wa = component(ude, "weapon_action")
        return {unit=unit, slot=inv and inv.wielded_slot, native=ga and ga.current_action_name,
            weapon=wa and wa.current_action_name, valid=ga ~= nil and inv ~= nil}
    end
    local function raw(service, name)
        if not service then return nil end
        local ok, v = pcall(deps.real_input, service, name)
        return ok and v == true or false
    end

    function mod._order_cancel_begin(kind)
        if mod._order_cancel then return end -- never reset an in-flight deadline
        local s = snapshot()
        if not s then return end
        if s.native == "action_companion_start_ability" then
            note("already-native-committed", "kind=" .. tostring(kind))
            return -- an accepted order cannot be undone by a client mod
        end
        mod._order_cancel = {kind=kind, unit=s.unit, started=now(), deadline=now()+0.80,
            seen_aim=s.native == "action_aim",
            return_slot=(kind == "flame" and mod._flame_restore_slot or mod._order_start_slot) == "slot_secondary" and "wield_2" or "wield_1"}
        if mod._flame_clear_restore_context then mod._flame_clear_restore_context() end
        note("cancel-request", "kind=" .. tostring(kind) .. " input=hold+native-RMB-cancel")
    end

    function mod._order_abort_values(service)
        local tx = mod._order_cancel
        if not tx then return nil end
        local t, s = now(), snapshot()
        if not s or s.unit ~= tx.unit then
            mod._order_cancel = nil
            return nil
        end
        -- Genuine Blitz input transfers ownership back to the player. Do not cancel
        -- their new cast and do not synthesize a release of their held key.
        local manual_takeover=raw(service,"grenade_ability_hold") or raw(service,"grenade_ability_pressed")
        if not manual_takeover then
            for _,key in ipairs({"wield_1","wield_2","wield_3","wield_3_gamepad","wield_4","wield_5",
                "quick_wield","wield_scroll_up","wield_scroll_down","action_one_pressed"}) do
                if raw(service,key) then manual_takeover=true;break end
            end
        end
        if manual_takeover then
            mod._order_cancel = nil
            note("cancel-player-takeover", "kind=" .. tostring(tx.kind))
            return nil
        end
        if s.native == "action_companion_start_ability" then
            mod._order_cancel = nil
            note("cancel-too-late-native-committed", "kind=" .. tostring(tx.kind))
            return nil
        end
        if s.native == "action_aim" then tx.seen_aim=true end
        if s.valid and (tx.seen_aim or t-tx.started >= 0.30) and s.native ~= "action_aim"
            and (s.slot ~= "slot_grenade_ability" or s.weapon == "action_cancel"
                or s.weapon == "action_unwield_to_previous") then
            mod._order_cancel = nil
            note("cancel-confirmed", "kind=" .. tostring(tx.kind))
            return nil
        end
        if t >= tx.deadline then
            -- Finite fail-safe, not an immortal synthetic key: relinquish all inputs
            -- and suspend further auto-orders for this gameplay session. A server/mod
            -- refusing BOTH native cancel and native weapon selection needs a live log.
            mod._order_cancel = nil
            mod._order_faulted = true
            note("cancel-unconfirmed-auto-orders-suspended", "use-manual-RMB-or-weapon-selection")
            return nil
        end
        local values = {grenade_ability_hold=true, grenade_ability_pressed=false,
            action_two_pressed=true, action_two_hold=true,
            action_one_pressed=false, action_one_hold=false,
            action_two_release=false, action_two_released=false}
        if t-tx.started >= 0.15 and s.slot == "slot_grenade_ability" then values[tx.return_slot] = true end
        return values
    end

    function mod._order_apply_abort_cache(cache, lookup, index, service)
        if service and service.type ~= nil and service.type ~= "Ingame" then return false end
        local values = mod._order_abort_values(service)
        if not values then return false end
        local manual_wield = false
        for _, key in ipairs({"wield_1","wield_2","wield_3","wield_3_gamepad","wield_4","wield_5",
            "quick_wield","wield_scroll_up","wield_scroll_down"}) do
            if raw(service,key) then manual_wield=true; break end
        end
        for name,value in pairs(values) do
            if not (manual_wield and (name == "wield_1" or name == "wield_2")) then
                mod._input_cache_set(cache,lookup,name,index,value)
            end
        end
        return true
    end

    function mod._order_wrap_get(func, service, action)
        if service.type ~= nil and service.type ~= "Ingame" then return func(service,action) end
        local values = mod._order_abort_values(service)
        if values and values[action] ~= nil then
            if (action == "wield_1" or action == "wield_2") then
                -- Let the fixed-cache path resolve competing manual weapon choices.
                return func(service,action)
            end
            return values[action]
        end
        -- HumanInputHandler may query HOLD before PRESSED. The first frame must be
        -- atomic: never deliver press=true/hold=false (which means cast-now to vanilla).
        if action == "grenade_ability_hold"
            and (mod._flame_auto_stage == "press" or mod._heal_auto_stage == "press") then
            local ok, real = pcall(deps.real_input,service,action)
            if ok and real ~= nil then return true end
        end
        local value = mod._order_legacy_get(func,service,action)
        -- Legacy code can discover a timeout while reading HOLD. Apply cancel in
        -- THIS same query, before its false return could become an aim_released edge.
        values = mod._order_abort_values(service)
        if values and values[action] ~= nil and action ~= "wield_1" and action ~= "wield_2" then
            return values[action]
        end
        return value
    end

    function mod._order_aim_direction(cam, ground)
        if not cam or not ground then return nil end
        local dx,dy = ground.x-cam.x,ground.y-cam.y
        local r = sqrt(dx*dx+dy*dy)
        local pitch = M.solve_pitch(r,ground.z-cam.z,false)
        if not pitch then return nil end
        local cp = cos(pitch)
        return Vector3(cp*dx/r,cp*dy/r,sin(pitch))
    end

    function mod._order_position_ok(pf, ground, fp, tolerance, z_tolerance)
        if not pf or not pf.position_valid or not pf.position then return false end
        local d,dz = M.surface_error(pf.position,ground)
        if not d or d > tolerance or dz > z_tolerance then return false end
        -- position_valid alone is insufficient: native MultiTargeting sets it true
        -- even at the end of a ray that hit nothing. Verify an actual walkable surface
        -- with the same native five-step ray and the CURRENT first-person rotation.
        local wm = Managers.world
        local world = wm and wm:has_world("level_world") and wm:world("level_world")
        local pw = world and World.physics_world(world)
        if not pw or not fp then return false end
        local ok,hit,p,_,normal = pcall(deps.ballistic.cast,pw,"filter_place_force_field",fp,
            M.STEPS,M.STEPS*M.DT,M.SPEED,M.ANGLE,-M.GRAVITY)
        if not ok or not hit or not p or not normal or normal.z < 0.75 then return false end
        local dx,dy,dz_hit=p.x-ground.x,p.y-ground.y,p.z-ground.z
        return dx*dx+dy*dy+dz_hit*dz_hit <= tolerance*tolerance and abs(dz_hit)<=z_tolerance
    end

    function mod._order_reset()
        mod._order_cancel,mod._order_faulted=nil,nil
        mod._order_start_slot,mod._order_aim_error_t,mod._order_build_logged_unit=nil,nil,nil
    end
    note("BUILD", "package=4.5.46 atomic-press-hold=true cancel=native-RMB position=ballistic-ground+2 heal-lock=bounded-reacquire flame-attribution=exact-profile")
    return M
end
return M
