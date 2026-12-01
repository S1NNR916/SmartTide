-- v4.7.8: side-effect-free, bounded free-flight forecast for penance airbursts.
-- It does not move the camera, throw a grenade or invoke damage/bounce handlers.
-- Collision checking is injected and MUST fail closed when unavailable.
local M = {}
local function finite(x)
    return type(x) == "number" and x == x and x ~= math.huge and x ~= -math.huge
end
local function valid3(p)
    return type(p) == "table" and finite(p.x) and finite(p.y) and finite(p.z)
end
function M.free_flight(p, v, physics, collision)
    if not valid3(p) or not valid3(v) or type(physics) ~= "table"
        or type(collision) ~= "function" then return nil, "missing-native-parameters" end
    local gravity, drag, radius, fuse = physics.gravity, physics.drag, physics.radius, physics.fuse
    if not finite(gravity) or gravity <= 0 or gravity > 70 or not finite(drag)
        or drag < 0 or drag > 5 or not finite(radius) or radius <= 0 or radius > .5
        or not finite(fuse) or fuse < .2 or fuse > 2.5 then
        return nil, "invalid-native-parameters"
    end
    local result = { x=p.x, y=p.y, z=p.z }
    local speed = math.sqrt(v.x*v.x + v.y*v.y + v.z*v.z)
    if speed < 1 or speed > 100 then return nil, "invalid-initial-velocity" end
    local vel = { x=v.x, y=v.y, z=v.z }
    local steps = math.min(36, math.ceil(fuse / .07))
    local dt = fuse / steps
    for _ = 1, steps do
        local magnitude = math.sqrt(vel.x*vel.x + vel.y*vel.y + vel.z*vel.z)
        local accel = { x=-drag*magnitude*vel.x,
                        y=-drag*magnitude*vel.y,
                        z=-gravity-drag*magnitude*vel.z }
        local next_p = { x=result.x + vel.x*dt + accel.x*dt*dt*.5,
                         y=result.y + vel.y*dt + accel.y*dt*dt*.5,
                         z=result.z + vel.z*dt + accel.z*dt*dt*.5 }
        if not valid3(next_p) then return nil, "invalid-projection" end
        local ok, contact = pcall(collision, result, next_p, radius)
        if not ok or contact == nil then return nil, "collision-check-unavailable" end
        if contact then return nil, "would-bounce-before-detonation" end
        vel = { x=vel.x+accel.x*dt, y=vel.y+accel.y*dt, z=vel.z+accel.z*dt }
        result = next_p
    end
    return result, nil
end
function M.distance_squared(a,b)
    if not valid3(a) or not valid3(b) then return math.huge end
    return (a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2
end
-- Verified native 1.13.4 grenade_weapon_template_generator, handleless
-- generator and mine generator. The underhand graph is NOT an overhand graph
-- with inverted inputs: it requires a held RMB AND a single pressed LMB.
-- This is a pure schema gate, never a synthetic server action.
function M.native_throw_graph(wt, mode)
    if type(wt)~="table" or type(wt.actions)~="table"
        or type(wt.action_inputs)~="table" then return false,"native-template-missing" end
    local overhand=mode=="overhand"
    if not overhand and mode~="underhand" then return false,"unknown-throw-mode" end
    local aim_name=overhand and "action_aim" or "action_aim_underhand"
    local aim_input=overhand and "aim_hold" or "short_hand_aim_hold"
    local release_input=overhand and "aim_released" or "short_hand_throw"
    local throw_name=overhand and "action_throw_grenade" or "action_underhand_throw_grenade"
    local release_edge=overhand and "action_one_hold" or "action_one_pressed"
    local aim=wt.actions[aim_name]
    local throwing=wt.actions[throw_name]
    local chain=aim and aim.allowed_chain_actions and aim.allowed_chain_actions[release_input]
    local inputs=wt.action_inputs
    local aim_edge=inputs[aim_input] and inputs[aim_input].input_sequence
    local throw_edge=inputs[release_input] and inputs[release_input].input_sequence
    local start=type(aim_edge)=="table" and aim_edge[1]
    local finish=type(throw_edge)=="table" and throw_edge[1]
    if type(aim)~="table" or aim.kind~="aim_projectile"
        or aim.start_input~=aim_input or type(throwing)~="table"
        or throwing.kind~="throw_grenade" or not chain
        or chain.action_name~=throw_name or type(start)~="table"
        or type(finish)~="table" then return false,"native-grenade-graph-mismatch" end
    if overhand then
        if start.input~="action_one_pressed" or start.value~=true
            or finish.input~="action_one_hold" or finish.value~=false then
            return false,"overhand-native-input-mismatch" end
    else
        if start.input~="action_two_hold" or start.value~=true
            or finish.input~="action_one_pressed" or finish.value~=true
            or finish.hold_input~="action_two_hold" then
            return false,"underhand-native-input-mismatch" end
    end
    return true,{aim_action=aim_name,release_input=release_input,
        release_edge=release_edge,throw_action=throw_name}
end

-- The weapon_action start_t is a FixedFrame timestamp; it is not measured
-- against the SmartAbilities scheduler's main `now`. The ActionHandler
-- scales action-chain timing using the native weapon time_scale.
function M.native_action_elapsed(fixed_t, native_start_t, scale)
    if not finite(fixed_t) or not finite(native_start_t)
        or not finite(scale) or scale<=0 or scale>10
        or fixed_t<native_start_t-0.02 then return nil end
    return math.max(0,(fixed_t-native_start_t)*scale)
end

-- Use two snapshots of the SAME native weapon_action component, not
-- the main/transaction clock. Native start_t and MainTime.now use
-- different time bases. An unchanged action is not evidence of a new throw.
function M.throw_started_after_release(native_start_t, native_context_id,
                                      pre_release_start_t, pre_release_context_id)
    local same_clock=finite(native_start_t) and finite(pre_release_start_t)
    -- A correction can change the context ID while restoring an old action.
    if same_clock and native_start_t<pre_release_start_t then return false end
    if finite(native_context_id) and finite(pre_release_context_id) then
        return native_context_id~=pre_release_context_id
    end
    return same_clock and native_start_t>pre_release_start_t+0.0005
end
return M
