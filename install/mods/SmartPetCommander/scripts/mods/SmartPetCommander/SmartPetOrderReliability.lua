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
        local _,unit,_,_,epoch = deps.context()
        local fixed=deps.fixed()
        if not unit or not finite(fixed) then return nil end
        local ude = ScriptUnit.has_extension(unit, "unit_data_system")
        local inv, ga = component(ude, "inventory"), component(ude, "grenade_ability_action")
        local wa = component(ude, "weapon_action")
        local ability=ScriptUnit.has_extension(unit,'ability_system')
        local handler=ability and ability._action_handler
        local weapon=ScriptUnit.has_extension(unit,'weapon_system')
        if not ga or not inv or not handler then return nil end
        return {unit=unit, slot=inv and inv.wielded_slot, native=ga and ga.current_action_name,
            weapon=wa and wa.current_action_name, component=ga, ability=ability, handler=handler,
            template=ga.template_name, context=ga.action_context_id, start=ga.start_t, input=ga.used_input,
            previous=ga.previous_action_name, weapon_component=wa, weapon_extension=weapon,
            weapon_context=wa and wa.action_context_id, weapon_start=wa and wa.start_t,
            fixed=fixed, epoch=epoch}
    end
    local function raw(service, name)
        if not service then return nil end
        local ok, v = pcall(deps.real_input, service, name)
        return ok and v == true or false
    end

    local primary={'action_one_pressed','action_one_hold','action_one_release','action_one_released',
        'action_two_pressed','action_two_hold','action_two_release','action_two_released'}
    local blitz={'grenade_ability_pressed','grenade_ability_hold','grenade_ability_release'}
    local other={'combat_ability_pressed','combat_ability_hold','combat_ability_release',
        'weapon_reload_pressed','weapon_reload_hold','interact_pressed','interact_hold','dodge'}
    local wield={'wield_1','wield_2','wield_3','wield_3_gamepad','wield_4','wield_5',
        'quick_wield','wield_next','wield_previous','wield_scroll_up','wield_scroll_down'}
    function mod._order_physical_sample(service,cache,lookup,index)
        local function any(keys,use_cache)
            for _,key in ipairs(keys) do
                if raw(service,key) or (use_cache and cache and lookup and lookup[key]
                    and mod._input_cache_get(cache,lookup,key,index)==true) then return true end
            end
            return false
        end
        return {blitz=any(blitz,false),manual=any(primary,false) or any(other,true),wield=any(wield,true)}
    end

    function mod._order_note_start18(kind)
        local s=snapshot()
        if not s or s.template~='cryptic_servo_skull_order' or s.native=='action_aim'
            or s.native=='action_companion_start_ability' or not finite(s.context) then return false end
        s.kind=kind
        mod._order_aim18=s
        return true
    end

    local function matching_aim(tx,s)
        if not tx or not s or s.unit~=tx.unit or s.epoch~=tx.epoch or s.handler~=tx.handler
            or s.component~=tx.component or s.template~=tx.template or s.native~='action_aim'
            or not finite(s.start) or not finite(s.context) or s.start<tx.fixed or s.fixed<s.start
            or s.input~='grenade_ability_pressed' or s.context==tx.context then return false end
        if not tx.aim_context then tx.aim_context=s.context;tx.aim_start=s.start;tx.aim_slot=s.slot end
        return s.context==tx.aim_context and s.start==tx.aim_start and s.slot==tx.aim_slot
    end

    function mod._order_aim_is_current18(kind,waiting)
        local tx,s=mod._order_aim18,snapshot()
        if not tx or tx.kind~=kind then return false end
        if matching_aim(tx,s) then return true end
        return waiting and s and not tx.aim_context and s.epoch==tx.epoch and s.handler==tx.handler
            and s.component==tx.component and s.template==tx.template and s.context==tx.context
            and s.native==tx.native and s.fixed>=tx.fixed and s.fixed-tx.fixed<=.22
    end

    function mod._order_forget_aim18(kind)
        if mod._order_aim18 and mod._order_aim18.kind==kind then mod._order_aim18=nil end
    end

    function mod._order_cancel_begin(kind)
        if mod._order_cancel then return end -- never reset an in-flight deadline
        local tx=mod._order_aim18
        mod._order_aim18=nil
        if not tx or tx.kind~=kind or not matching_aim(tx,snapshot()) then return end
        tx.started=now();tx.deadline=tx.started+.80
        local previous=kind=='flame' and mod._flame_restore_slot or mod._order_start_slot
        if previous=='slot_primary' or previous=='slot_secondary' then tx.return_slot=previous end
        mod._order_cancel=tx
        if mod._flame_clear_restore_context then mod._flame_clear_restore_context() end
        note("cancel-request", "kind=" .. tostring(kind) .. " input=hold+native-RMB-cancel")
    end

    function mod._order_abort_values(service,physical)
        local tx = mod._order_cancel
        if not tx then return nil end
        local t, s = now(), snapshot()
        if not s or s.unit~=tx.unit or s.epoch~=tx.epoch or s.handler~=tx.handler or s.component~=tx.component then
            mod._order_cancel = nil
            return nil
        end
        -- Genuine Blitz input transfers ownership back to the player. Do not cancel
        -- their new cast and do not synthesize a release of their held key.
        physical=physical or mod._order_physical_sample(service)
        if physical.manual or physical.wield then tx.manual_handoff=true end
        if physical.blitz then
            mod._order_cancel = nil
            note("cancel-player-takeover", "kind=" .. tostring(tx.kind))
            return nil
        end
        if s.native == "action_companion_start_ability" then
            mod._order_cancel = nil
            note("cancel-too-late-native-committed", "kind=" .. tostring(tx.kind))
            return nil
        end
        if not matching_aim(tx,s) then
            mod._order_cancel = nil
            if not tx.manual_handoff and tx.return_slot and s.slot==tx.aim_slot
                and s.slot=='slot_grenade_ability' and s.template==tx.template and s.native=='none'
                and s.previous=='action_aim' and s.context==tx.aim_context and s.start==tx.aim_start
                and s.weapon_component and s.weapon_extension then
                mod._order_restore18=s
                mod._flame_restore_slot=tx.return_slot
                mod._flame_restore_pending=true
                mod._flame_restore_attempts=0
                mod._flame_restore_next_t=t
                mod._flame_restore_deadline=t+deps.restore_deadline
            end
            note("cancel-owner-ended", "kind=" .. tostring(tx.kind))
            return nil
        end
        if t>=tx.deadline and not tx.unconfirmed then
            tx.unconfirmed=true
            mod._order_faulted = true
            note("cancel-unconfirmed-auto-orders-suspended", "use-manual-RMB-or-weapon-selection")
        end
        local values={grenade_ability_hold=true}
        if not physical.manual and not physical.wield and type(s.ability.action_input_is_currently_valid)=='function' then
            local ok,allowed=pcall(s.ability.action_input_is_currently_valid,s.ability,
                'grenade_ability_action','block_cancel','action_two_pressed',s.fixed)
            if ok and allowed==true then values.action_two_pressed=true end
        end
        return values
    end

    function mod._order_restore_allowed18(input)
        local owner=mod._order_restore18
        local s=owner and snapshot()
        if not s or s.unit~=owner.unit or s.epoch~=owner.epoch or s.handler~=owner.handler or s.slot~=owner.slot
            or s.context~=owner.context or s.start~=owner.start or s.native~=owner.native
            or s.weapon_extension~=owner.weapon_extension or s.weapon_component~=owner.weapon_component
            or s.weapon~=owner.weapon
            or s.weapon_context~=owner.weapon_context or s.weapon_start~=owner.weapon_start then return false end
        local ok,allowed=pcall(s.weapon_extension.action_input_is_currently_valid,s.weapon_extension,
            'weapon_action','wield',input,s.fixed)
        return ok and allowed==true
    end

    function mod._order_apply_abort_cache(cache, lookup, index, service, physical)
        if service and service.type ~= nil and service.type ~= "Ingame" then return false end
        local values = mod._order_abort_values(service,physical)
        if not values then return false end
        for name,value in pairs(values) do
            mod._input_cache_set(cache,lookup,name,index,value)
        end
        return true
    end

    function mod._order_wrap_get(func, service, action)
        if service.type ~= nil and service.type ~= "Ingame" then return func(service,action) end
        local physical
        if mod._order_cancel or mod._flame_auto_stage or mod._heal_auto_stage then
            physical=mod._order_physical_sample(service)
            mod._order_preempt_physical18(physical)
        end
        local values = mod._order_abort_values(service,physical)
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
        values = mod._order_abort_values(service,physical)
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
        mod._order_aim18=nil
        mod._order_start_slot,mod._order_aim_error_t,mod._order_build_logged_unit=nil,nil,nil
    end
    note("BUILD", "package=4.5.46 atomic-press-hold=true cancel=native-RMB position=ballistic-ground+2 heal-lock=bounded-reacquire flame-attribution=exact-profile")
    return M
end
return M
