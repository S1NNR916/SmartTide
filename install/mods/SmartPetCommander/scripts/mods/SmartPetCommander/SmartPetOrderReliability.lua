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

local SKULL_BASE = "cryptic_servo_skull_order_base"
local SKULL_ORDER = "cryptic_servo_skull_order"
local GRENADE = "grenade_ability"
local GRENADE_LANE = "grenade_ability_action"
local G_PRESS, G_HOLD = "grenade_ability_pressed", "grenade_ability_hold"
local START_ORDER = "action_companion_start_ability"

local function install_skull_receipts(mod, deps)
    local settings = require("scripts/settings/companion/companion_servo_skull_settings")
    local rules = require("scripts/settings/ability/special_rules_settings").special_rules
    local native_orders = require("scripts/utilities/companion/companion_servo_skull_ability")
    local routes = {base = rules.cryptic_servo_skull_hack,
        heal = rules.cryptic_servo_skull_inject_ally, flame = rules.cryptic_servo_skull_flamethrower}

    local function binding(kind)
        local _, unit, targeting, _, epoch = deps.context()
        if not unit or not HEALTH_ALIVE[unit] then return end
        local state = Managers.state
        local session = state and state.game_session
        local spawner = ScriptUnit.has_extension(unit, "companion_spawner_system")
        local skull = spawner and spawner:spawned_unit_lookup(routes[kind])
        local extension = ScriptUnit.has_extension(unit, "ability_system")
        local handler = extension and extension._action_handler
        local lane = handler and handler._registered_components and handler._registered_components[GRENADE_LANE]
        local data = extension and extension._abilities and extension._abilities[GRENADE_LANE]
        local ability, template = data and data.ability, data and data.ability_template
        local name = kind == "base" and SKULL_BASE or SKULL_ORDER
        local clock = deps.clock()
        local fixed = clock and clock:now("fixed")
        if not (session and finite(session.fixed_time_step) and session.fixed_time_step > 0
            and skull and ALIVE[skull] and extension and not extension.__deleted
            and extension._unit == unit and extension._is_local_unit == true
            and targeting and extension._world == targeting._world
            and lane and lane.component and lane.component.template_name == name
            and ability and ability.name == name and ability.ability_template == name
            and extension:ability_is_equipped(GRENADE) == ability
            and template and template.actions and template.action_inputs and finite(fixed)) then return end
        local pool = extension:get_target_ability_resource_pool(GRENADE)
        local pool_component = extension._ability_components[pool]
        if not pool_component then return end
        return {unit = unit, skull = skull, extension = extension, handler = handler, component = lane.component,
            lane = lane, ability = ability, template = template, session = session, pool = pool,
            pool_component = pool_component, fixed = fixed, step = session.fixed_time_step,
            epoch = epoch, generation = clock:generation(), simulation = clock:simulation_generation()}
    end

    local function current(tx)
        local live = binding(tx.kind)
        local refs = tx.refs
        if not live or (mod._skull_cast_receipt ~= tx and mod._skull_base_fence ~= tx)
            or live.unit ~= refs.unit or live.skull ~= refs.skull or live.session ~= refs.session
            or live.extension ~= refs.extension or live.handler ~= refs.handler or live.component ~= refs.component
            or live.ability ~= refs.ability or live.template ~= refs.template or live.pool ~= tx.pool
            or live.pool_component ~= refs.pool_component or live.epoch ~= tx.epoch
            or live.generation ~= tx.generation or live.simulation ~= tx.simulation then return end
        return live
    end

    local function retire(tx, terminal)
        if mod._skull_cast_receipt ~= tx then return end
        mod._skull_cast_receipt = nil
        mod._skull_last_cast = {serial = tx.serial, kind = tx.kind, pool = tx.pool, terminal = terminal,
            pressed = true, released = tx.release_fixed ~= nil, started = tx.started,
            debit = tx.debit, payment = tx.payment or "UNKNOWN", effect = tx.effect or "UNKNOWN",
            action_terminal = tx.action_terminal, dispatch = tx.dispatch, refund = tx.refund,
            companion_state_observed = tx.companion_state_observed,
            mode = tx.mode, target_id = tx.target_id, stat = tx.stat, stat_before = tx.stat_before,
            stat_after = tx.stat_after, stat_at_native_start=tx.stat_at_native_start,
            companion_terminal=tx.companion_terminal, per_use_reset=tx.per_use_reset,
            objective_readback=tx.objective_readback or "UNKNOWN", help_event=tx.help_event,
            help_component_before=tx.help_component_before, help_component_after=tx.help_component_after,
            objective_causality=tx.objective_causality or "UNKNOWN", objective_events=tx.objective_events,
            press_balance = tx.press_balance, release_balance = tx.release_balance,
            free_at_press = tx.free_at_press, target_at_press = tx.target_at_press,
            anchor_x = tx.anchor_x, anchor_y = tx.anchor_y, anchor_z = tx.anchor_z}
        if tx.kind == "base" then
            mod._skill_trace_end("base", terminal == "action_complete" and "TERMINAL" or "UNCONFIRMED",
                terminal, mod._skull_last_cast.payment .. "/" .. mod._skull_last_cast.effect)
        end
    end

    function mod._skull_objective_stat(achievement, stat, owner, unfinished)
        local advisor=get_mod("PenanceAdvisor")
        local api=advisor and advisor.smart_auto_penance
        if not api or type(api.objective_component19)~="function" then return nil end
        local ok,value=pcall(api.objective_component19,achievement,stat,owner,unfinished~=false)
        return ok and finite(value) and value or nil
    end

    -- One synchronous observation scope shared by the existing order and tag owners.
    -- The callback must still qualify its own native terminal.
    -- R8 audit: shared with another record_private owner of this mod.
    local record_private_r8=type(mod._spc_hook_chain_r8)=="function" and function(fn)
        return mod._spc_hook_chain_r8("StatsManager","record_private","skull_objective15",fn)
    end or function(fn) return mod:hook("StatsManager","record_private",fn) end
    record_private_r8(function(func, manager, event, player, ...)
        local scope=mod._skull_objective_scope15
        if not scope or scope.player~=player or scope.event~=event or scope.recorded
            or scope.argument~=(...) then return func(manager,event,player,...) end
        local tx=scope.tx
        local before=mod._skull_objective_stat(scope.achievement,tx.stat,scope.unit,false)
        local result=func(manager,event,player,...)
        local after=mod._skull_objective_stat(scope.achievement,tx.stat,scope.unit,false)
        scope.recorded=true
        if finite(before) and finite(after) and after==before+1 then
            scope.before,scope.after=before,after
        end
        return result
    end)

    local function empowered(skull)
        local buff = ScriptUnit.has_extension(skull, "buff_system")
        if not buff then return nil end
        return buff:has_buff_using_buff_template(settings.buffs.base_order_ability_buff_name) == true
    end

    local function ready_base(live)
        local skull_buff = ScriptUnit.has_extension(live.skull, "buff_system")
        local ae = live.extension
        return not live.lane.running_action and live.component.current_action_name == "none"
            and skull_buff and empowered(live.skull) == false
            and not skull_buff:has_buff_using_buff_template(settings.buffs.permanent_ability_buff_name)
            and ae:is_ability_resource_regen_paused(GRENADE) == false
            and ae:remaining_ability_charges(GRENADE) > 0 and ae:can_use_ability(GRENADE) == true
    end

    local function new_receipt(kind, live, target)
        local press = live.template.action_inputs.aim_pressed
        local action = live.template.actions[START_ORDER]
        local maximum = NetworkConstants.action_context_id.max
        local context = live.component.action_context_id
        if not (action and press and finite(press.buffer_time) and finite(context) and finite(maximum) and maximum > 0) then
            return
        end
        mod._skull_cast_serial = (mod._skull_cast_serial or 0) + 1
        local refs = setmetatable({unit = live.unit, skull = live.skull, session = live.session,
            extension = live.extension, handler = live.handler, component = live.component,
            ability = live.ability, template = live.template, pool_component = live.pool_component,
            action = action, target = target}, {__mode = "v"})
        local tx = {serial = mod._skull_cast_serial, kind = kind, refs = refs, pool = live.pool,
            epoch = live.epoch, generation = live.generation, simulation = live.simulation,
            aim_context = math.index_wrapper(context + 1, maximum),
            press_fixed = live.fixed, input_deadline = live.fixed + press.buffer_time + 2 * live.step}
        mod._skull_cast_receipt = tx
        return tx
    end

    function mod._skull_base_emit(ctx, target)
        local live = binding("base")
        if not (ctx and live and ctx.unit == live.unit and ctx.companion == live.skull
            and target and HEALTH_ALIVE[target] and ready_base(live) and not mod._skull_cast_receipt
            and live.extension:action_input_is_currently_valid(GRENADE_LANE, "aim_pressed", G_PRESS, live.fixed) == true) then
            return false
        end
        local tx = new_receipt("base", live, target)
        if not tx then return false end
        tx.action_context = tx.aim_context
        tx.press_balance = live.extension:remaining_ability_resource(tx.pool)
        mod._skull_base_fence = tx
        return true
    end

    function mod._skull_base_waiting()
        if mod._skull_cast_receipt then return true end
        local tx = mod._skull_base_fence
        if not tx then return false end
        local live = current(tx)
        local target = mod._current_target
        if not live or tx.cooldown_seen and ready_base(live)
            or target and target ~= tx.refs.target and HEALTH_ALIVE[target] then
            mod._skull_base_fence = nil
            return false
        end
        return true
    end

    local function target_id(unit)
        local state = Managers.state
        local spawner = state and state.unit_spawner
        local id = spawner and unit and spawner:game_object_id(unit)
        return id and id ~= NetworkConstants.invalid_game_object_id and spawner:unit(id) == unit and id or nil
    end

    function mod._skull_cast_press(kind, aim)
        if mod._skull_cast_receipt then return false end
        local live = binding(kind)
        if not live or live.component ~= aim.component or live.handler ~= aim.handler
            or live.component.action_context_id ~= aim.context then return false end
        local target = kind == "heal" and mod._heal_auto_target or mod._flame_auto_target
        local tx = new_receipt(kind, live, target)
        if not tx then return false end
        tx.target_at_press = target_id(target)
        tx.press_balance = live.extension:remaining_ability_resource(tx.pool)
        if kind == "flame" then
            local anchor = deps.unbox_ground(mod._flame_auto_point)
            if anchor then tx.anchor_x, tx.anchor_y, tx.anchor_z = anchor.x, anchor.y, anchor.z end
            tx.mode_at_press = mod._flame_auto_mode
        end
        local buff = live.extension._buff_extension
        tx.free_at_press = buff and (buff:has_keyword("free_ability_use")
            or kind == "flame" and buff:has_keyword("cryptic_servo_skull_flamethrower_uses_no_charge"))
        return true
    end

    function mod._skull_cast_release(kind)
        local tx = mod._skull_cast_receipt
        local live = tx and tx.kind == kind and current(tx)
        local release = live and live.template.action_inputs.aim_released
        if not (release and finite(release.buffer_time) and live.component.current_action_name == "action_aim"
            and live.component.action_context_id == tx.aim_context
            and live.extension:action_input_is_currently_valid(GRENADE_LANE, "aim_released", G_HOLD, live.fixed) == true) then
            return false
        end
        local ude = ScriptUnit.has_extension(live.unit, "unit_data_system")
        if not ude then return false end
        if kind == "heal" then
            local target = mod._heal_auto_target
            local finder = ude:read_component("action_module_ability_target_finder")
            if not (target and HEALTH_ALIVE[target] and finder and finder.target_unit_1 == target) then return false end
            tx.target_id = target_id(target)
            if not tx.target_id then return false end
            tx.refs.target = target
        else
            local point = ude:read_component("action_module_position_finder")
            local mode = deps.skull_field(live.skull, "flamethrower_type")
            if not point or not point.position_valid or not point.position or not rawget(settings.FLAMETHROWER_TYPES, mode) then
                return false
            end
            local position = point.position
            if not (finite(position.x) and finite(position.y) and finite(position.z)) then return false end
            if tx.mode_at_press and settings.FLAMETHROWER_TYPES[tx.mode_at_press] ~= mode then return false end
            tx.x, tx.y, tx.z, tx.mode = position.x, position.y, position.z, mode
        end
        -- Capture only the eligible component before the admitted release.
        -- Dispatch may later see a changed target state; never relabel it.
        if kind=="heal" then
            local target_data=ScriptUnit.has_extension(tx.refs.target,"unit_data_system")
            local state=target_data and target_data:read_component("character_state")
            local help=state and state.state_name
            if help=="hogtied" or help=="knocked_down" or help=="netted" then
                tx.achievement="cryptic_medicae_saves"
                tx.stat="cryptic_servo_skull_medicae_helps_"..help.."_ally"
            end
        else
            tx.achievement="cryptic_flamethrower_kills"
            tx.stat="cryptic_servo_skull_flamethrower_unique_kills_on_single_use"
        end
        tx.stat_before=tx.stat and mod._skull_objective_stat(tx.achievement,tx.stat,live.unit,true)
        local buff = live.extension._buff_extension
        tx.free_at_release = buff and (buff:has_keyword("free_ability_use")
            or kind == "flame" and buff:has_keyword("cryptic_servo_skull_flamethrower_uses_no_charge"))
        tx.release_balance = live.extension:remaining_ability_resource(tx.pool)
        tx.release_fixed = live.fixed
        tx.action_context = math.index_wrapper(tx.aim_context + 1, NetworkConstants.action_context_id.max)
        tx.input_deadline = live.fixed + release.buffer_time + 2 * live.step
        tx.observe_until = deps.now() + 8
        return true
    end

    function mod._skull_cast_settling()
        local tx = mod._skull_cast_receipt
        return tx and tx.release_fixed ~= nil
    end

    function mod._skull_cast_cancel(kind, reason)
        local tx = mod._skull_cast_receipt
        if tx and tx.kind == kind and not tx.release_fixed then retire(tx, reason) end
    end

    function mod._skull_cast_manual()
        local tx = mod._skull_cast_receipt
        if tx then retire(tx, "physical-input") end
    end

    function mod._skull_cast_tick(ctx)
        local tx = mod._skull_cast_receipt
        if not tx then return end
        local live = ctx and current(tx)
        if not live or ctx.unit ~= live.unit or tx.kind == "base" and ctx.companion ~= live.skull then
            retire(tx, "owner-retired")
        elseif tx.kind == "base" then
            if tx.started then
                if empowered(live.skull) then tx.effect = "LOCAL_COMPANION_BUFF" end
                if tx.action_terminal and (tx.effect or tx.action_terminal ~= "action_complete"
                    or live.fixed > tx.terminal_deadline + 0.60) then
                    retire(tx, tx.action_terminal)
                elseif not tx.action_terminal and live.fixed > tx.terminal_deadline then
                    retire(tx, "no-native-terminal")
                end
            elseif live.fixed > tx.input_deadline then
                retire(tx, "no-native-start")
            end
        elseif tx.release_fixed then
            if tx.dispatch then
                local state = deps.skull_field(live.skull, "state")
                if tx.kind == "heal" and state == settings.STATES.inject_ally
                    or tx.kind == "flame" and (state == settings.STATES.flamethrower or state == settings.STATES.flamethrower_shooting) then
                    tx.companion_state_observed = state
                end
            end
            if tx.companion_terminal and tx.action_terminal then
                retire(tx, tx.companion_terminal)
            elseif not tx.started and live.fixed > tx.input_deadline then
                retire(tx, "no-native-start")
            elseif tx.started and not tx.dispatch and tx.action_terminal then
                retire(tx, "native-release-without-matching-dispatch")
            elseif deps.now() > tx.observe_until then
                retire(tx, "companion-terminal-unobserved")
            end
        end
    end

    local function match_start(tx, live, action, settings_arg, t, params)
        local component = live.component
        local input = tx.kind == "base" and G_PRESS or G_HOLD
        local from_t = tx.release_fixed or tx.press_fixed
        return (tx.kind == "base" or tx.release_fixed ~= nil) and not tx.started and settings_arg == tx.refs.action and action._ability == live.ability
            and action._ability_extension == live.extension and live.lane.running_action == action
            and component.current_action_name == START_ORDER and component.start_t == t
            and component.action_context_id == tx.action_context and component.used_input == input
            and params and params.used_input == input and t >= from_t and t <= tx.input_deadline
    end

    local function note_debit(tx, before, after, charge_cost, nominal, scale, flat, free)
        local precision = NetworkConstants.ability_resource_precision
        if not (finite(before) and finite(after) and finite(precision) and precision > 0) then return end
        local delta = before - after
        if free and math.abs(delta) <= 1 / precision then
            tx.payment, tx.debit = "NATIVE_FREE", 0
        elseif not free and finite(charge_cost) and finite(nominal) and finite(scale) and finite(flat) then
            local cost = math.max(0, math.min(before, (nominal * charge_cost + flat) * scale))
            if cost > 0 and math.abs(delta - cost) <= 1 / precision then
                tx.payment, tx.debit = "MATCHING_POOL_DEBIT", delta
            end
        end
    end

    mod:hook("ActionCompanionStartAbility", "start", function(func, action, action_settings, t, time_scale, params, ...)
        local tx = mod._skull_cast_receipt
        local live = tx and tx.refs.action == action_settings and current(tx)
        if not (live and match_start(tx, live, action, action_settings, t, params)) then
            return func(action, action_settings, t, time_scale, params, ...)
        end
        tx.started, tx.terminal_deadline = t, live.component.end_t + live.step * 2
        if tx.kind ~= "base" then return func(action, action_settings, t, time_scale, params, ...) end
        local ae = live.extension
        local before, charge = ae:remaining_ability_resource(tx.pool), ae:get_ability_resource_cost_per_charge(GRENADE)
        local buff = ae._buff_extension
        local stats = buff and buff:stat_buffs()
        local scale = stats and (stats[tx.pool .. "_resource_consumed_modifier"] or 1)
        local multiplier=stats and (stats[tx.pool .. "_resource_consumed_multiplier"] or 1)
        scale=finite(scale) and finite(multiplier) and scale*multiplier or nil
        local flat = stats and (stats[tx.pool .. "_resource_flat_consumed"] or 0)
        local free = buff and buff:has_keyword("free_ability_use")
        local had_buff = empowered(live.skull)
        local result = func(action, action_settings, t, time_scale, params, ...)
        if mod._skull_cast_receipt == tx and current(tx) then
            local nominal = math.min(action._ability_cost_at_start, action._remaining_ability_charges_before_use_at_start)
            note_debit(tx, before, ae:remaining_ability_resource(tx.pool), charge, nominal, scale, flat, free)
            if had_buff == false and empowered(live.skull) then tx.effect = "LOCAL_COMPANION_BUFF" end
            tx.cooldown_seen = ae:is_ability_resource_regen_paused(GRENADE)
                or tx.payment == "MATCHING_POOL_DEBIT"
        end
        return result
    end)

    local function observe_dispatch(func, kind, skull, finder, ae, buff, is_server, invoke)
        local tx = mod._skull_cast_receipt
        local live = tx and tx.kind == kind and tx.started and not tx.dispatch and tx.refs.skull == skull and current(tx)
        if not live or live.extension ~= ae or live.component.action_context_id ~= tx.action_context
            or live.component.start_t ~= tx.started then return invoke(func) end
        if kind == "heal" then
            local target = finder.target_unit_1
            if target ~= tx.refs.target or target_id(target) ~= tx.target_id then return invoke(func) end
            local target_buff = ScriptUnit.has_extension(target, "buff_system")
            tx.had_heal_buff = target_buff and target_buff:has_buff_using_buff_template("cryptic_servo_skull_medicae_buff")
            if is_server then
                local ude = ScriptUnit.has_extension(target, "unit_data_system")
                local state = ude and ude:read_component("character_state")
                local help = state and state.state_name
                local expected=help and "cryptic_servo_skull_medicae_helps_"..help.."_ally"
                if tx.stat~=expected or tx.achievement~="cryptic_medicae_saves" then
                    tx.stat,tx.stat_before=nil,nil
                end
            end
        else
            local position = finder.position
            if not finder.position_valid or not position or not finite(position.x) or not finite(position.y)
                or not finite(position.z) or math.abs(position.x - tx.x) > 0.05
                or math.abs(position.y - tx.y) > 0.05 or math.abs(position.z - tx.z) > 0.05
                or deps.skull_field(skull, "flamethrower_type") ~= tx.mode then return invoke(func) end
            -- The per-use native stat resets on flame start. Retain the
            -- pre-release baseline and separately observe the native start.

        end
        local before, charge = ae:remaining_ability_resource(tx.pool), ae:get_ability_resource_cost_per_charge(GRENADE)
        local stats = buff and buff:stat_buffs()
        local scale = stats and (stats[tx.pool .. "_resource_consumed_modifier"] or 1)
        local multiplier=stats and (stats[tx.pool .. "_resource_consumed_multiplier"] or 1)
        scale=finite(scale) and finite(multiplier) and scale*multiplier or nil
        local flat = stats and (stats[tx.pool .. "_resource_flat_consumed"] or 0)
        local cost = kind == "heal" and settings.ability_charges.inject_ally or settings.ability_charges.flamethrower
        local free = buff and (buff:has_keyword("free_ability_use")
            or kind == "flame" and buff:has_keyword("cryptic_servo_skull_flamethrower_uses_no_charge"))
        local result = invoke(func)
        if mod._skull_cast_receipt == tx and current(tx) then
            local native_state = deps.skull_field(skull, "state")
            local expected = kind == "heal" and settings.STATES.inject_ally or settings.STATES.flamethrower
            tx.dispatch = is_server and native_state == expected and "HOST_COMPANION_ACTIVE" or "LOCAL_NATIVE_BRANCH"
            if free == tx.free_at_release then
                note_debit(tx, before, ae:remaining_ability_resource(tx.pool), charge, cost, scale, flat, free)
            end
        end
        return result
    end

    mod:hook(native_orders, "start_inject_ally_ability", function(func, skull, target, position, ae, is_server)
        if not mod._skull_cast_receipt then return func(skull, target, position, ae, is_server) end
        return observe_dispatch(func, "heal", skull, target, ae, ae._buff_extension, is_server, function(native)
            return native(skull, target, position, ae, is_server)
        end)
    end)

    mod:hook(native_orders, "start_flamethrower_ability", function(func, skull, position, ae, buff, is_server)
        if not mod._skull_cast_receipt then return func(skull, position, ae, buff, is_server) end
        return observe_dispatch(func, "flame", skull, position, ae, buff, is_server, function(native)
            return native(skull, position, ae, buff, is_server)
        end)
    end)

    local function host_behavior(kind, skull, scratchpad, action_data)
        local tx = mod._skull_cast_receipt
        if not tx or tx.kind ~= kind or tx.dispatch ~= "HOST_COMPANION_ACTIVE" or tx.refs.skull ~= skull then return end
        local live = current(tx)
        if not (live and live.session:is_server() and scratchpad and action_data) then return end
        local target = scratchpad.behavior_component and scratchpad.behavior_component.target_unit
        if kind == "heal" and (action_data.optional_leave_function ~= native_orders.finish_inject_ally_ability
            or target ~= tx.refs.target or target_id(target) ~= tx.target_id) then return end
        if kind == "flame" and action_data.optional_leave_function ~= native_orders.finish_flamethrower_ability then return end
        return tx, live, target
    end

    local function note_behavior(kind, skull, scratchpad, action_data)
        local tx, live = host_behavior(kind, skull, scratchpad, action_data)
        if not tx or tx.behavior_seen then return end
        tx.behavior_seen, tx.refs.scratchpad = true, scratchpad
        if kind == "flame" and tx.stat then
            local hooks=action_data.trigger_stat_hooks_for_player_owner
            local owner=scratchpad.owner_player
            if hooks and hooks.action_enter=="hook_cryptic_servo_skull_flame_attack_start"
                and hooks.unique_hit=="hook_cryptic_servo_skull_flame_attack_unique_minion_hit"
                and owner and owner==live.extension._player and owner.player_unit==live.unit then
                tx.stat_at_native_start=mod._skull_objective_stat(tx.achievement,tx.stat,live.unit,false)
                if tx.stat_before~=nil and tx.stat_at_native_start==0 then
                    tx.per_use_reset="NATIVE_ENTER_AND_ZERO_READBACK"
                end
            end
        end
    end

    mod:hook_safe("BtInjectSyringeAction", "enter", function(_, skull, _, _, scratchpad, action_data)
        note_behavior("heal", skull, scratchpad, action_data)
    end)
    mod:hook_safe("BtShootFlamesAction", "enter", function(_, skull, _, _, scratchpad, action_data)
        note_behavior("flame", skull, scratchpad, action_data)
    end)

    -- The native helper writes the exact ally-state statistic only when
    -- the assisted-state input can be acquired. Observe that synchronous
    -- event boundary for the already-owned Medicae behavior, never a new
    -- interaction or generic healing attempt.
    mod:hook("BtInjectSyringeAction", "_revive_ally_if_needed", function(func,self,player,target,scratchpad,t,...)
        local tx=mod._skull_cast_receipt
        local live=tx and tx.kind=="heal" and tx.behavior_seen and tx.refs.scratchpad==scratchpad and current(tx)
        local ude=live and target==tx.refs.target and target_id(target)==tx.target_id
            and ScriptUnit.has_extension(target,"unit_data_system")
        local state=ude and ude:read_component("character_state")
        local name=state and state.state_name
        local stat=name and "cryptic_servo_skull_medicae_helps_"..name.."_ally"
        local exact=live and ude and player and player==live.extension._player and player.player_unit==live.unit
            and tx.stat==stat and tx.stat_before~=nil and not tx.help_event
        local assisted_before=exact and scratchpad._target_ally_assisted_state_input_component
        local previous=mod._skull_objective_scope15
        local scope=exact and not assisted_before and {tx=tx,achievement=tx.achievement,unit=live.unit,
            player=player,event="hook_cryptic_servo_skull_medicae_helps_ally",argument=name}
        mod._skull_objective_scope15=scope or nil
        local result=func(self,player,target,scratchpad,t,...)
        mod._skull_objective_scope15=previous
        if exact and result==true and mod._skull_cast_receipt==tx and current(tx)
            and not assisted_before and scratchpad._target_ally_assisted_state_input_component==ude:write_component("assisted_state_input") then
            tx.help_event="NATIVE_HELP_CALLBACK_OBSERVED"
            tx.help_component_before=scope and scope.before
            tx.help_component_after=scope and scope.after
            if tx.help_component_after then
                tx.objective_causality="ATTRIBUTED_ATTEMPT_EFFECT"
                tx.objective_events=1
            end
        end
        return result
    end)

    mod:hook("BtShootFlamesAction", "_process_hit", function(func,self,scratchpad,action_data,skull,...)
        local tx=mod._skull_cast_receipt
        local scope
        if tx and tx.per_use_reset=="NATIVE_ENTER_AND_ZERO_READBACK" and tx.refs.scratchpad==scratchpad then
            local owned,live=host_behavior("flame",skull,scratchpad,action_data)
            if owned and scratchpad.owner_player==live.extension._player then
                scope={tx=tx,achievement=tx.achievement,unit=live.unit,player=scratchpad.owner_player,
                    event="hook_cryptic_servo_skull_flame_attack_unique_minion_hit"}
            end
        end
        local previous=mod._skull_objective_scope15
        mod._skull_objective_scope15=scope
        local result=func(self,scratchpad,action_data,skull,...)
        mod._skull_objective_scope15=previous
        if scope and scope.recorded and mod._skull_cast_receipt==tx then
            local count=tx.objective_events or 0
            if scope.before==count and scope.after==count+1 then
                tx.objective_events=count+1
            else
                tx.objective_mixed=true
            end
        end
        return result
    end)

    local function host_terminal(kind, skull, scratchpad, action_data, reason)
        local tx, live, target = host_behavior(kind, skull, scratchpad, action_data)
        if not tx or tx.refs.scratchpad ~= scratchpad or tx.companion_terminal then return end
        tx.companion_terminal = reason
        if tx.stat and tx.stat_before ~= nil then
            if kind=="flame" and tx.per_use_reset=="NATIVE_ENTER_AND_ZERO_READBACK" then
                tx.stat_after=mod._skull_objective_stat(tx.achievement,tx.stat,live.unit,false)
                if finite(tx.stat_after) then
                    tx.objective_readback="PER_USE_COMPONENT_OBSERVED"
                    if tx.objective_events and tx.stat_after==tx.objective_events and not tx.objective_mixed then
                        tx.objective_causality="ATTRIBUTED_ATTEMPT_EFFECT"
                    end
                end
            elseif kind=="heal" and tx.help_event=="NATIVE_HELP_CALLBACK_OBSERVED" then
                tx.stat_after=mod._skull_objective_stat(tx.achievement,tx.stat,live.unit,false)
                if finite(tx.help_component_before) and finite(tx.help_component_after)
                    and tx.help_component_after>tx.help_component_before then
                    tx.objective_readback="HELP_COMPONENT_ADVANCED_OBSERVED"
                end
            end
        end
        if kind == "heal" and reason == "done" then
            local buff = ScriptUnit.has_extension(target, "buff_system")
            if tx.had_heal_buff == false and buff and buff:has_buff_using_buff_template(action_data.buff_name) then
                tx.effect = "HOST_MEDICAE_BUFF"
            end
        end
        return tx, live
    end

    mod:hook("BtInjectSyringeAction", "leave", function(func, self, skull, breed, blackboard, scratchpad, action_data, t, reason, ...)
        local tx, live = host_terminal("heal", skull, scratchpad, action_data, reason)
        if not tx or reason == "done" then return func(self, skull, breed, blackboard, scratchpad, action_data, t, reason, ...) end
        local before = live.extension:remaining_ability_resource(tx.pool)
        local result = func(self, skull, breed, blackboard, scratchpad, action_data, t, reason, ...)
        if mod._skull_cast_receipt == tx and current(tx) then
            local after = live.extension:remaining_ability_resource(tx.pool)
            if finite(before) and finite(after) and after > before then tx.refund = after - before end
        end
        return result
    end)

    mod:hook_safe("BtShootFlamesAction", "leave", function(_, skull, _, _, scratchpad, action_data, _, reason)
        host_terminal("flame", skull, scratchpad, action_data, reason)
    end)

    mod:hook("ActionHandler", "_finish_action", function(func, handler, lane, reason, ...)
        local tx = mod._skull_cast_receipt
        local live = tx and tx.started and tx.refs.handler == handler and current(tx)
        if not (live and live.lane == lane and lane.component.action_context_id == tx.action_context
            and lane.component.start_t == tx.started and lane.running_action
            and lane.running_action:action_settings() == tx.refs.action) then
            return func(handler, lane, reason, ...)
        end
        local result = func(handler, lane, reason, ...)
        if mod._skull_cast_receipt == tx and lane.component.previous_action_name == START_ORDER then
            tx.action_terminal = reason
        end
        return result
    end)
end

function M.install(mod, deps)
    install_skull_receipts(mod, deps)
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
        if not mod._skull_cast_press(kind,s) then return false end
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
        local competing19=(action=="grenade_ability_pressed" or action=="grenade_ability_hold"
            or action=="grenade_ability_release" or action=="combat_ability_pressed"
            or action=="action_one_pressed" or action=="action_one_hold" or action=="action_one_release"
            or action=="action_two_pressed" or action=="action_two_hold" or action=="action_two_release"
            or action=="wield_1" or action=="wield_2" or action=="wield_3" or action=="wield_4"
            or action=="sprint" or action=="sprinting" or action=="crouch")
        if competing19 and (mod._order_cancel or mod._flame_auto_stage or mod._heal_auto_stage
            or mod._base_skill_auto_stage or mod._auto_f_request or mod._det_stage
            or mod._launch_heal or mod._suppress_hold or mod._skull_cast_receipt
            or (mod._v47_fallback_gate and mod._v47_fallback_gate.pending) or mod._slide_request
            or now()<=(mod._slide_hold_until or 0)) then
            local core19=get_mod("SmartCombatCore")
            local api19=core19 and core19.smart_api
            local ok,raw=pcall(deps.real_input,service,"weapon_reload_pressed")
            if api19 and api19:reload_protection19(nil,nil,nil,nil,ok and raw or nil) then
                return func(service,action)
            end
        end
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
        mod._skull_cast_receipt, mod._skull_base_fence, mod._skull_last_cast = nil, nil, nil
        mod._order_cancel,mod._order_faulted=nil,nil
        mod._order_aim18=nil
        mod._order_start_slot,mod._order_aim_error_t,mod._order_build_logged_unit=nil,nil,nil
    end
    note("BUILD", "package=4.5.46 atomic-press-hold=true cancel=native-RMB position=ballistic-ground+2 heal-lock=bounded-reacquire flame-attribution=exact-profile")
    return M
end
return M
