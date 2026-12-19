-- SmartMelee / Darktide 1.13.3: bounded, native Dual Shivs special throw.
-- One Core input owner, one orientation transaction; zero resource/world writes.
-- <= 5 degrees: keep camera (with a no-drift anchor).
-- > 5 up to 10 degrees: restore saved orientation AFTER native projectile fire time.
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local Rules = mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeShivsThrowRules")
    assert(type(Rules) == "table" and type(Rules.camera_policy) == "function", "Shivs throw rules unavailable")
    local FixedFrame=require("scripts/utilities/fixed_frame")
    local HitZone=require("scripts/utilities/attack/hit_zone")
    local CFG_SHIVS = {
        SCAN = 0.13, MAX_ENEMIES = 88,
        AIM_TIMEOUT = 0.24, READY_TIMEOUT = 0.24, ACK_TIMEOUT = 0.30,
        MAX_TX_TIME = 1.10, RECENT_LOOK = 0.10, ERROR_RETRY = 1.2,
    }
    local LOOK_KEYS = {
        "look_raw", "look", "look_ranged", "look_ranged_alternate_fire",
        "look_controller", "look_controller_improved", "look_controller_lunging", "look_controller_ranged",
    }
    mod._shivs_look_seq = 0
    mod._shivs_last_look_t = -100
    mod._shivs_next_t = 0
    mod._shivs_next_scan_t = 0
    mod._shivs_tx = nil

    local function enabled()
        return mod._active == true and mod._smart_feature_enabled("SmartMelee")
            and _opt("smart_melee_shivs_auto_throw", true) == true
    end
    local function native(ws)
        if not ws or not ws.melee or ws.slot ~= "slot_primary" then return nil end
        local name = tostring(ws.template_name or "")
        if name ~= "dual_shivs_p1_m1" and name ~= "dual_shivs_p1_m2" then return nil end
        local tpl = ws.template
        local action = tpl and tpl.actions and tpl.actions.action_special_throw
        local tweak = tpl and tpl.weapon_special_tweak_data
        if not action or action.kind ~= "weapon_throw" or action.start_input ~= "special_action"
            or not tweak or tonumber(tweak.num_charges_to_consume_on_activation) ~= 1 then return nil end
        local ok, count = pcall(function() return ws.slot_component.num_special_charges end)
        if not ok or type(count) ~= "number" or count~=count or count < 1 or count==math.huge then return nil end
        return action, count, tweak.num_charges_to_consume_on_activation
    end
    local function safe_chain(ws, now)
        if not ws or ws.action_name == "action_special_throw" then return false end
        local wait, entry = _chain_wait(ws, "special_action", now, "action_special_throw")
        return entry ~= nil and wait ~= nil and wait <= _fixed_step() * 0.8 + 0.009
    end
    local function busy()
        local ctx=_local_player_ctx()
        if ctx and mod._sd_automatic_dodge_view57 and mod._sd_automatic_dodge_view57(ctx.unit) then return true end
        if mod._sg_ui_guard_blocked == true or mod._med_tx or mod._v44_tx or mod._sa_tx or mod._sa_view
            or mod._sa_claw_focus
            or mod._dodge_request or mod._parry_request or mod._voltaic_request or mod._auto_push_request
            or mod._auto_block_required or mod._pending_push or mod._ranged_push_request
            or mod._doctrine_request or mod._doctrine_stop_request
            or mod._smart_melee_special_post or mod._shotgun_special_request then return true end
        if (mod._input_veto_until or 0) > _now() or mod._smart_melee_charge_lock then return true end
        local ok, pet = pcall(get_mod, "SmartPetCommander")
        if ok and pet and (pet._flame_auto_stage or pet._heal_auto_stage or pet._flame_view_restore_pending
            or pet._heal_view_restore_pending or pet._flame_snap_commit_pending) then return true end
        local ui = mod._sg_ui_guard_active
        if type(ui) == "function" then
            local ok_ui, active = pcall(ui)
            if not ok_ui or active == true then return true end
        end
        return false
    end
    local function look_seq() return tonumber(mod._shivs_look_seq) or 0 end
    local function clear_anchor()
        mod._shivs_anchor_yaw = nil
        mod._shivs_anchor_pitch = nil
        mod._shivs_anchor_unit = nil
        mod._shivs_anchor_template = nil
        mod._shivs_anchor_simulation = nil
    end
    function mod._shivs_note_physical_look(cache, lookup, index, now)
        if not lookup then return false end
        for i = 1, #LOOK_KEYS do
            local key = LOOK_KEYS[i]
            if lookup[key] and Rules.look_moved(_cache_get(cache, lookup, key, index), key) then
                mod._shivs_look_seq = look_seq() + 1
                mod._shivs_last_look_t = now
                clear_anchor()
                -- R20: mouse movement is never an action blocker. A throw
                -- started on the player's own crosshair (no snap) follows
                -- the new look; only a camera snap yields to the mouse.
                local tx20 = mod._shivs_tx
                if tx20 and tx20.look_free20 and (tx20.stage == "requested" or tx20.stage == "aimed") then
                    tx20.seq = mod._shivs_look_seq
                elseif tx20 then mod._shivs_cancel("manual-look", true, now) end
                return true
            end
        end
        return false
    end
    local function same_weapon(tx, ctx, ws)
        return tx and ctx and tx.player_unit == ctx.unit
            and ws and ws.slot == "slot_primary" and ws.template==tx.template
            and ws.clock_generation==tx.clock and ws.action_simulation_generation==tx.simulation
            and (mod._intent_epoch or 0)==tx.epoch
    end
    local function shot_state(unit)
        local extension=ScriptUnit.has_extension(unit,"unit_data_system")
        local shooting=extension and extension:read_component("shooting_status")
        return shooting and shooting.num_shots,shooting and shooting.shooting_end_time
    end
    local function throw_context(tx,ws)
        local fixed=FixedFrame.get_latest_fixed_time()
        return type(fixed)=="number" and ws.action_name=="action_special_throw"
            and ws.action_used_input146=="weapon_extra_pressed"
            and type(ws.action_context_id146)=="number" and ws.action_context_id146~=tx.before_context
            and type(ws.action_start_t)=="number" and ws.action_start_t>=tx.fixed_press-.000001
            and ws.action_start_t<=fixed+.000001
    end
    local function release_observed(tx,ws)
        if ws.action_context_id146~=tx.throw_context or ws.action_start_t~=tx.throw_start
            or ws.action_name~="action_special_throw" then return false end
        local count,t=shot_state(tx.player_unit)
        local fixed=FixedFrame.get_latest_fixed_time()
        return type(fixed)=="number" and count==tx.shots_before+1 and type(t)=="number"
            and t>=tx.throw_start and t<=fixed+.000001
    end
    local function current_native_admission57(ctx,ws)
        local fixed=FixedFrame.get_latest_fixed_time()
        local weapon=ctx and ScriptUnit.has_extension(ctx.unit,'weapon_system')
        if not weapon or type(weapon.action_input_is_currently_valid)~='function'
            or type(fixed)~='number' or fixed~=fixed or fixed==math.huge or fixed<0
            or not ws or type(ws.action_context_id146)~='number' then return false end
        local ok,allowed=pcall(weapon.action_input_is_currently_valid,weapon,
            'weapon_action','special_action','weapon_extra_pressed',fixed)
        return ok and allowed==true
    end
    local function mark_cooldown(now, seconds)
        mod._shivs_next_t = math.max(tonumber(mod._shivs_next_t) or 0, now + (seconds or Rules.COOLDOWN))
    end
    function mod._shivs_cancel(reason, no_restore, now)
        local tx = mod._shivs_tx
        if not tx then return end
        now = tonumber(now) or _now()
        tx.reason = reason
        if now-(mod._shivs_cancel_log57 or -100)>=2 then
            mod._shivs_cancel_log57=now
            mod:info('SMARTMELEE SHIVS57 cancelled stage=%s reason=%s weapon=%s',
                tostring(tx.stage),tostring(reason),tostring(tx.weapon))
        end
        mark_cooldown(now, 0.65)
        -- Even a <=5-degree snap must be rolled back if the knife was NOT confirmed
        -- to fly. "Keep camera" applies only to completed native throws.
        if tx.saved_yaw ~= nil and no_restore ~= true then
            tx.restore = true
            tx.stage = "restore"
            tx.restore_t = now
        else
            mod._shivs_tx = nil
        end
    end
    function mod._shivs_reset()
        mod._shivs_tx = nil
        clear_anchor()
        mod._shivs_next_t = 0
        mod._shivs_next_scan_t = 0
        mod._shivs_last_look_t = -100
        mod._shivs_look_seq = 0
    end
    local function enemy_body(unit)
        local ok_has, has = pcall(Unit.has_node, unit, "j_spine2")
        if ok_has and has then
            local ok_n, node = pcall(Unit.node, unit, "j_spine2")
            if ok_n and node then
                local ok_p, point = pcall(Unit.world_position, unit, node)
                if ok_p and point then return point end
            end
        end
        local names = {"j_spine1", "j_spine", "j_hips"}
        for i=1,#names do
            local ok_h, present = pcall(Unit.has_node, unit, names[i])
            if ok_h and present then
                local ok_n, node = pcall(Unit.node, unit, names[i])
                if ok_n and node then
                    local ok_p, point = pcall(Unit.world_position, unit, node)
                    if ok_p and point then return point end
                end
            end
        end
        return nil -- no guessed feet/coordinate fallback for a limited resource
    end
    local function physics_world()
        local wm = Managers and Managers.world
        if not wm then return nil end
        local ok, result = pcall(function()
            if not wm:has_world("level_world") then return nil end
            return World.physics_world(wm:world("level_world"))
        end)
        return ok and result or nil
    end
    local function clear_los(pw, eye, point, target)
        if not pw then return false end
        local delta = point - eye
        local dist = Vector3.length(delta)
        if dist < 0.25 then return false end
        local direction=delta/dist
        -- Both marks use this native projectile filter and a .2 m forward
        -- spawn offset. This confirms a clear direct path to the live body.
        local ok,hit,_position,distance,_normal,actor=pcall(PhysicsWorld.raycast,pw,eye+direction*.2,direction,dist,
            "closest","types","both","collision_filter","filter_player_character_shooting_projectile")
        if not ok or not hit or not actor then return false end
        local identified,unit=pcall(Actor.unit,actor)
        if not identified or unit~=target then return false end
        local has_zone,zone=pcall(HitZone.get_name,target,actor)
        return true,has_zone and zone or nil,distance
    end
    local function project(eye, point)
        return Rules.bearing(point.x - eye.x, point.y - eye.y, point.z - eye.z)
    end
    local function yield_to_melee(ctx,ws,now,action,target,zone,flight_distance,charges,cost,tags)
        local sms=mod._sms
        local ext=ScriptUnit.has_extension(ctx.unit,"weapon_system")
        if not ext or type(ext._weapon_tweak_template)~="function" then return true end
        local settings=ext:_weapon_tweak_template("weapon_handling",action.weapon_handling_template)
        local scale=type(settings)=="table" and settings.time_scale
        local fire=action.fire_time
        if not (type(scale)=="number" and scale>0 and scale<math.huge
            and type(fire)=="number" and fire>=0 and fire<math.huge) then return true end
        local launch=fire/scale
        local finish=sms.reachable_melee_finish(ws,ctx,now)
        if finish and finish.unit==target and sms.target_health(target)==finish.health
            and finish.time<=launch then return true end
        local locomotion=action.projectile_template and action.projectile_template.locomotion_template
        local spawn=locomotion and locomotion.spawn_projectile_parameters
        local speed=spawn and spawn.initial_speed
        if not (type(speed)=="number" and speed>0 and speed<math.huge and type(zone)=="string"
            and type(flight_distance)=="number" and flight_distance>=0 and flight_distance<math.huge) then return true end
        -- Use the direct flight at native launch speed as the early comparison
        -- window. Do not assume a hit, favorable drag or enemy movement.
        local window=launch+flight_distance/speed
        local melee=sms.melee_contact_value146(ws,ctx,now,target,window)
        if not melee or not melee.armor then return true end
        local hp=melee.health
        local damage=sms.estimate_action_damage(action,false,{
            status={unit=target,distance=flight_distance+.2},hit_zone=zone,armor_type=melee.armor,
        },{shivs_impact146=true})
        if type(damage)~="number" or damage~=damage or damage<0 or damage>=math.huge then return true end
        local impact=math.min(hp,damage)
        if damage>=hp then return melee.damage>=hp end
        if tags.disabler or tags.monster or tags.captain or tags.witch or tags.daemonhost then
            return impact>0 and melee.damage>=impact
        end
        local group=melee.cleave and melee.cleave>0 and math.min(melee.collateral*.25,hp*.12) or 0
        local control=melee.control*hp*.03
        local saved=math.min(.06,.08*cost/charges)*impact
        return melee.damage>=impact*.8 and melee.damage+group+control+saved>=impact
    end
    local function score_target(unit, eye, yaw, pitch, charges)
        if not HEALTH_ALIVE[unit] then return nil end
        local ok_b, breed, name, tags = pcall(_breed, unit)
        if not ok_b or type(tags) ~= "table" then return nil end
        local is_daemon=tags.witch or tags.daemonhost
        local core=get_mod("SmartCombatCore")
        local dh=core and core.daemonhost_policy
        local awake=is_daemon and dh and dh.attackable(unit,breed) == true
        if (is_daemon and not awake) or tags.poxburster
            or tostring(name or ""):find("poxburster", 1, true) then return nil end
        local aim = enemy_body(unit)
        if not aim then return nil end
        local ay, ap, distance = project(eye, aim)
        if not ay or not Rules.spend_allowed(charges, tags, distance, awake) then return nil end
        local in_view, restore, delta = Rules.camera_policy(yaw, pitch, ay, ap)
        if not in_view then return nil end
        return {
            unit = unit, yaw = ay, pitch = ap, point = aim,
            distance = distance, angle = delta, restore = restore,
            priority = Rules.priority(tags, distance, delta, awake), tags = tags,
            active_daemonhost = awake == true,
        }
    end
    local function select_target(charges, eye, yaw, pitch)
        local ext = Managers.state and Managers.state.extension
        local side_sys = ext and ext:system("side_system")
        local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
        local enemies = side and side:relation_units("enemy")
        if not enemies then return nil end
        local first, second = nil, nil
        for i=1,math.min(#enemies, CFG_SHIVS.MAX_ENEMIES) do
            local e = score_target(enemies[i], eye, yaw, pitch, charges)
            if e then
                if not first or e.priority > first.priority then
                    second, first = first, e
                elseif not second or e.priority > second.priority then
                    second = e
                end
            end
        end
        local pw = physics_world()
        if not pw then return nil end
        for i=1,2 do
            local picked=i==1 and first or second
            if picked then
                local clear,zone,flight_distance=clear_los(pw,eye,picked.point,picked.unit)
                if clear then
                    picked.impact_zone,picked.flight_distance=zone,flight_distance
                    return picked
                end
            end
        end
        return nil
    end
    local function can_start(now, ctx, ws)
        if not ctx or not ctx.unit or not ws or ws.clock_generation==nil or ws.action_simulation_generation==nil
            or not enabled() or busy() or now < (mod._shivs_next_t or 0) then return nil end
        local action, charges, cost = native(ws)
        if not action or not safe_chain(ws, now) or not current_native_admission57(ctx,ws) then return nil end
        return action, charges, cost, now - (mod._shivs_last_look_t or -100) <= CFG_SHIVS.RECENT_LOOK
    end
    local function suppress_lmb(cache, lookup, index)
        if lookup.action_one_pressed then _cache_set(cache, lookup, "action_one_pressed", index, false) end
        if lookup.action_one_hold then _cache_set(cache, lookup, "action_one_hold", index, false) end
    end
    function mod._shivs_parse_input(cache, lookup, index, now, ctx, ws,
        physical_rmb, physical_lmb, physical_lmb_hold, physical_special, physical_special_hold)
        local tx = mod._shivs_tx
        if tx and tx.stage == "restore" then
            if not enabled() or not same_weapon(tx,ctx,ws) or busy() or look_seq()~=tx.seq
                or physical_rmb or physical_lmb or physical_special or physical_special_hold
                or now>(tx.restore_t or now)+CFG_SHIVS.AIM_TIMEOUT then
                mod._shivs_cancel('restore-retired57',true,now)
            end
            return false
        end
        if tx and (not enabled() or not same_weapon(tx, ctx, ws) or busy()
            or physical_rmb or physical_special or physical_special_hold
            or look_seq() ~= tx.seq or now > tx.began_t + CFG_SHIVS.MAX_TX_TIME) then
            mod._shivs_cancel("preempted", false, now)
            tx = mod._shivs_tx
            return false
        end
        if tx then
            if tx.stage == "requested" or tx.stage == "aimed" then
                if physical_lmb then
                    mod._shivs_cancel('manual-primary57',true,now)
                    return false
                end
                if ws.action_context_id146~=tx.source_context or ws.action_start_t~=tx.source_start then
                    mod._shivs_cancel("native-source-changed",false,now)
                    return false
                end
                if now > tx.began_t + CFG_SHIVS.AIM_TIMEOUT then
                    mod._shivs_cancel("aim-timeout", false, now)
                    return false
                end
                if not current_native_admission57(ctx,ws) then
                    mod._shivs_cancel('native-admission-lost57',false,now)
                    return false
                end
                if tx.stage == "aimed" and tx.aim_confirmed == true then
                    if not safe_chain(ws, now) or not HEALTH_ALIVE[tx.target] then
                        mod._shivs_cancel("chain-or-target-lost", false, now)
                        return false
                    end
                    local action, charges, cost = native(ws)
                    local core=get_mod("SmartCombatCore")
                    local dh=core and core.daemonhost_policy
                    if not action or not Rules.spend_allowed(charges, tx.tags, tx.distance, tx.active_daemonhost)
                        or (tx.active_daemonhost and not (dh and dh.attackable(tx.target))) then
                        mod._shivs_cancel("charge-lost", false, now)
                        return false
                    end
                    local eye=select(1,_camera(ctx))
                    local point=enemy_body(tx.target)
                    local clear,zone,flight_distance
                    if eye and point then clear,zone,flight_distance=clear_los(physics_world(),eye,point,tx.target) end
                    if not clear then
                        mod._shivs_cancel("throw-path-changed",false,now)
                        return false
                    end
                    if (physical_lmb or physical_lmb_hold)
                        and yield_to_melee(ctx,ws,now,action,tx.target,zone,flight_distance,charges,cost,tx.tags) then
                        mod._shivs_cancel("reachable-melee-value",false,now)
                        return false
                    end
                    local yaw,pitch,distance=project(eye,point)
                    if not yaw or not Rules.spend_allowed(charges,tx.tags,distance,tx.active_daemonhost)
                        or Rules.angle(tx.yaw,tx.pitch,yaw,pitch)>math.rad(2) then
                        mod._shivs_cancel("throw-target-moved",false,now)
                        return false
                    end
                    local fixed=FixedFrame.get_latest_fixed_time()
                    local weapon=ScriptUnit.has_extension(ctx.unit,"weapon_system")
                    local shots=shot_state(ctx.unit)
                    local legal=weapon and type(weapon.action_input_is_currently_valid)=="function"
                        and type(fixed)=="number" and type(shots)=="number"
                        and type(ws.action_context_id146)=="number"
                        and weapon:action_input_is_currently_valid("weapon_action","special_action","weapon_extra_pressed",fixed)==true
                    local ok = legal and lookup.weapon_extra_pressed
                        and _cache_set(cache,lookup,"weapon_extra_pressed",index,true)==true
                    if not ok then
                        mod._shivs_cancel("input-not-writable", false, now)
                        return false
                    end
                    if lookup.weapon_extra_hold then _cache_set(cache, lookup, "weapon_extra_hold", index, false) end
                    suppress_lmb(cache, lookup, index)
                    tx.fixed_press,tx.before_context,tx.shots_before,tx.charges_before=fixed,ws.action_context_id146,shots,charges
                    tx.charge_cost=cost
                    tx.stage, tx.injected_t = "await_ack", now
                    _mark_injection("smart-melee-dual-shivs-throw")
                    mod:info("SMARTMELEE SHIVS throw requested weapon=%s angle=%.2f restore=%s charges=%d",
                        tostring(tx.weapon), math.deg(tx.angle), tostring(tx.restore), charges)
                    if mod.smart_learning then mod.smart_learning.core_owner_claim("SmartMelee") end
                    return true
                end
                suppress_lmb(cache, lookup, index)
                return true
            end
            if tx.stage == "await_ack" then
                local charges=ws.slot_component and ws.slot_component.num_special_charges
                if throw_context(tx,ws) and charges==tx.charges_before-tx.charge_cost then
                    tx.stage, tx.ack_t = "await_fire", now
                    tx.throw_context,tx.throw_start=ws.action_context_id146,ws.action_start_t
                elseif now > tx.injected_t + CFG_SHIVS.ACK_TIMEOUT then
                    mod._shivs_cancel("native-no-ack", false, now)
                    return false
                else
                    -- Keep the automated owner while awaiting the native ack,
                    -- without masking a fresh manual primary edge.
                    if not physical_lmb then suppress_lmb(cache, lookup, index) end
                    return true
                end
            end
            if tx.stage == "await_fire" then
                if ws.action_name~="action_special_throw" or ws.action_context_id146~=tx.throw_context
                    or ws.action_start_t~=tx.throw_start then
                    mod._shivs_cancel("native-action-interrupted", false, now)
                    return false
                end
                if release_observed(tx,ws) then
                    mark_cooldown(now)
                    if tx.restore then
                        tx.stage, tx.restore_t = "restore", now
                    else
                        mod._shivs_tx = nil
                    end
                    return false
                end
                -- A paid, acknowledged native throw remains our input owner
                -- until its shot witness or bounded terminal cancellation.
                -- Do not suppress new physical inputs here; simply keep the
                -- ordinary automatic combo planner from racing this action.
                return true
            end
            mod._shivs_cancel("unexpected-stage", false, now)
            return false
        end
        if not lookup.weapon_extra_pressed or not cache[lookup.weapon_extra_pressed]
            or cache[lookup.weapon_extra_pressed][index] == nil
            or physical_rmb or physical_lmb or physical_special or physical_special_hold then return false end
        local action, charges, cost, recent_look20 = can_start(now, ctx, ws)
        if not action or now < (mod._shivs_next_scan_t or 0) then return false end
        mod._shivs_next_scan_t = now + CFG_SHIVS.SCAN
        local eye, fwd, rot = _camera(ctx)
        if not eye or not fwd or not rot then return false end
        local cy, cp = Quaternion.yaw(rot), Quaternion.pitch(rot)
        local ok, picked = pcall(select_target, charges, eye, cy, cp)
        if not ok or not picked then return false end
        -- R20: while the mouse moves, throw only at a target already on the
        -- player's crosshair (no camera snap against the mouse).
        if recent_look20 and not (type(picked.angle)=="number" and picked.angle<=math.rad(2)) then return false end
        if (physical_lmb or physical_lmb_hold) and yield_to_melee(ctx,ws,now,action,picked.unit,
            picked.impact_zone,picked.flight_distance,charges,cost,picked.tags) then return false end
        mod._shivs_tx = {
            stage = "requested", began_t = now, seq = look_seq(),
            player_unit = ctx.unit, weapon = ws.template_name, target = picked.unit,
            template=ws.template,clock=ws.clock_generation,simulation=ws.action_simulation_generation,
            source_context=ws.action_context_id146,source_start=ws.action_start_t,
            epoch=mod._intent_epoch or 0,active_daemonhost=picked.active_daemonhost,
            yaw = picked.yaw, pitch = picked.pitch, angle = picked.angle,
            distance = picked.distance, restore = picked.restore,
            tags = picked.tags, look_free20 = recent_look20 == true,
        }
        -- A single short input reservation, then native special; no independent input hook.
        suppress_lmb(cache, lookup, index)
        return true
    end
    function mod._shivs_view_tick(self)
        local tx = mod._shivs_tx
        if not tx then return end
        local now = _now()
        -- DefaultPlayerOrientation may execute for more than one controlled actor.
        -- No local identity means no automatic camera manipulation.
        local orientation_unit = self and (self._unit or self._player_unit
            or (self._player and self._player.player_unit))
        if not orientation_unit or orientation_unit ~= tx.player_unit then return end
        local o = self and self._orientation
        if not o or type(o.yaw) ~= "number" or type(o.pitch) ~= "number" then
            mod._shivs_cancel("no-orientation", true, now)
            return
        end
        local ctx = _local_player_ctx()
        local ws = ctx and _weapon_state(ctx) or nil
        if tx.stage == "restore" then
            if now < (tx.restore_t or 0) then return end
            if tx.restore and tx.saved_yaw ~= nil and tx.seq == look_seq()
                and mod._active and same_weapon(tx, ctx, ws) and not busy()
                and tx.orientation57==o and tx.orientation_owner57==self
                and Rules.angle(o.yaw,o.pitch,tx.yaw,tx.pitch)<=math.rad(2) then
                o.yaw, o.pitch = tx.saved_yaw, tx.saved_pitch
                mod:info("SMARTMELEE SHIVS camera restored angle=%.2f", math.deg(tx.angle or 0))
            end
            mod._shivs_tx = nil
            return
        end
        if not enabled() or not same_weapon(tx, ctx, ws) or busy() or tx.seq ~= look_seq() then
            mod._shivs_cancel("view-preempted", false, now)
            return
        end
        if tx.stage == "requested" then
            if now > tx.began_t + CFG_SHIVS.AIM_TIMEOUT or not safe_chain(ws, now)
                or not current_native_admission57(ctx,ws)
                or ws.action_context_id146~=tx.source_context or ws.action_start_t~=tx.source_start
                or not HEALTH_ALIVE[tx.target]
                or (not tx.look_free20 and now - (mod._shivs_last_look_t or -100) <= CFG_SHIVS.RECENT_LOOK) then
                mod._shivs_cancel("snap-no-longer-safe", false, now)
                return
            end
            local eye = select(1, _camera(ctx))
            local point = enemy_body(tx.target)
            if not eye or not point or not clear_los(physics_world(),eye,point,tx.target) then
                mod._shivs_cancel("snap-los", false, now)
                return
            end
            local yaw, pitch, distance = project(eye, point)
            local core=get_mod("SmartCombatCore")
            local dh=core and core.daemonhost_policy
            if not yaw or not Rules.spend_allowed(select(2,native(ws)), tx.tags, distance, tx.active_daemonhost)
                or (tx.active_daemonhost and not (dh and dh.attackable(tx.target))) then
                mod._shivs_cancel("snap-ammo-target", false, now)
                return
            end
            -- Anchor belongs to THIS player/weapon and survives repeated micro corrections.
            if mod._shivs_anchor_unit ~= ctx.unit or mod._shivs_anchor_template~=ws.template
                or mod._shivs_anchor_simulation~=ws.action_simulation_generation then clear_anchor() end
            local allow, restore, delta = Rules.camera_policy(o.yaw, o.pitch, yaw, pitch,
                mod._shivs_anchor_yaw, mod._shivs_anchor_pitch)
            if not allow then
                mod._shivs_cancel("snap-angle-or-drift", false, now)
                return
            end
            local min,max=self._min_pitch,self._max_pitch
            if type(min)~='number' or type(max)~='number' or min~=min or max~=max
                or pitch<min or pitch>max then
                mod._shivs_cancel('native-pitch-unreachable57',true,now)
                return
            end
            tx.saved_yaw, tx.saved_pitch = o.yaw, o.pitch
            tx.orientation57,tx.orientation_owner57=o,self
            tx.restore, tx.angle = restore, delta
            tx.yaw, tx.pitch, tx.distance = yaw, pitch, distance
            tx.seq = look_seq()
            o.yaw, o.pitch = yaw%(2*math.pi), pitch%(2*math.pi)
            if not restore and mod._shivs_anchor_yaw == nil then
                mod._shivs_anchor_yaw, mod._shivs_anchor_pitch = tx.saved_yaw, tx.saved_pitch
                mod._shivs_anchor_unit = ctx.unit
                mod._shivs_anchor_template = ws.template
                mod._shivs_anchor_simulation = ws.action_simulation_generation
            end
            tx.stage, tx.snapped_t, tx.aim_confirmed = "aimed", now, false
            return
        end
        if tx.stage == "aimed" then
            if now > tx.snapped_t + CFG_SHIVS.READY_TIMEOUT then
                mod._shivs_cancel("aim-confirm-timeout", false, now)
                return
            end
            -- Allow the engine's orientation update a frame to adopt the snapped view.
            if Rules.angle(o.yaw, o.pitch, tx.yaw, tx.pitch) > math.rad(2.0) then
                mod._shivs_cancel("aim-not-held", false, now)
                return
            end
            tx.aim_confirmed = true
            return
        end
        if tx.stage == "await_ack" and now > tx.injected_t + CFG_SHIVS.ACK_TIMEOUT then
            mod._shivs_cancel("ack-timeout", false, now)
        elseif tx.stage == "await_fire" then
            if not ws or ws.action_name~="action_special_throw" or ws.action_context_id146~=tx.throw_context then
                mod._shivs_cancel("native-interrupted-before-fire", false, now)
                return
            end
            if not release_observed(tx,ws) then return end
            mark_cooldown(now)
            if tx.restore then
                tx.stage, tx.restore_t = "restore", now
            else
                -- For a finished <=5 degree shot, do not forcibly move the camera.
                mod._shivs_tx = nil
            end
        end
    end
    -- R6: shared with the SmartAbilities F/G view under the same DMF
    -- identity (SmartCombatCore); DMF kept only one handler.
    local function register6(cls, method, fn)
        if type(mod._smart_hook_mux146) == "function" then
            return mod._smart_hook_mux146("hook_safe", cls, method, "melee_shivs_view", fn)
        end
        return mod:hook_safe(cls, method, fn)
    end
    register6("DefaultPlayerOrientation", "pre_update", function(self)
        local ok, err = pcall(mod._shivs_view_tick, self)
        if not ok then
            if _now() - (mod._shivs_error_t or -100) > 5 then
                mod:error("SMARTMELEE SHIVS view error: %s", tostring(err))
                mod._shivs_error_t = _now()
            end
            mod._shivs_cancel("view-error", true)
            mark_cooldown(_now(), CFG_SHIVS.ERROR_RETRY)
        end
    end)
end
