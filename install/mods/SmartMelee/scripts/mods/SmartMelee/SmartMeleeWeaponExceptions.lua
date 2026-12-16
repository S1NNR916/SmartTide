-- SmartMelee: read-only classification of live weapon/action exceptions.
-- Inspired by mechanisms studied in Skitarius 2.2.7; independently implemented.
-- Never invents a legal transition, never changes the action graph or inputs.
local M = {VERSION = '1.0.0'}
local function lower(v) return tostring(v or ''):lower() end
local function contains(h, n) return h:find(n, 1, true) ~= nil end
function M.classify(template, current_action, edge)
    local name = lower(template)
    local action = type(current_action) == 'table' and current_action or {}
    local kind = lower(action.kind)
    local rule = {
        family = 'generic', charge_buff = nil, max_buff_extension = 0,
        special_lane = type(edge) == 'table' and edge._sms_special_lane == true,
        has_native_chain = type(action.allowed_chain_actions) == 'table',
        has_sweep_window = action.damage_window_start ~= nil or action.sweeps ~= nil,
    }
    if contains(name, 'powersword_p3') then
        rule.family = 'mechanicus_power_sword'
        -- Existing SmartMelee has a bespoke, tested p3 charge/stance policy.
        rule.max_buff_extension = 0
    elseif contains(name, 'thunder_hammer') or contains(name, 'thunderhammer') then
        rule.family = 'thunder_hammer'
        rule.charge_buff = 'thrust'
        rule.max_buff_extension = 0.20
    elseif contains(name, 'ogryn_hammer') or contains(name, 'ogryn_club') then
        rule.family = 'ogryn_blunt'
        rule.charge_buff = 'crunch'
        rule.max_buff_extension = 0.20
    else
        -- For other weapons, Thrust is only detected from live, weapon-specific
        -- stacking-buff evidence; names alone are insufficient evidence.
        rule.charge_buff = 'thrust'
        rule.max_buff_extension = 0.16
    end
    if kind ~= 'windup' and kind ~= 'block_windup' then rule.max_buff_extension = 0 end
    if rule.special_lane and rule.family == 'mechanicus_power_sword' then
        rule.max_buff_extension = 0
    end
    return rule
end
function M.check_action(actions, name)
    return type(name) == 'string' and type(actions) == 'table'
        and type(actions[name]) == 'table'
end
-- ALPHA: classify actual native action semantics, never infer tactical merit.
function M.native_special_class146(action)
    if type(action)~='table' then return 'unknown' end
    local kind=tostring(action.kind or '')
    if kind:find('flashlight',1,true) or kind:find('inspect',1,true)
        or kind:find('wield',1,true) or kind=='dummy' then return 'utility' end
    if kind:find('parry',1,true) then return 'parry' end
    -- Native ActionWeaponThrow derives from ActionSpawnProjectile. It is a
    -- known projectile special, independently owned by DualShivsThrow.
    if kind=='weapon_throw' then return 'projectile' end
    if kind=='toggle_special' or kind=='toggle_special_with_block' then return 'toggle' end
    if kind:find('activate_special',1,true) then return 'activation' end
    -- A special-prefixed windup is a CHAIN START, not an autonomous
    -- weapon buff. Its actual release must be routed via the paired
    -- light/heavy action after the native start_attack_special.
    if kind=='windup' or kind=='block_windup' then return 'attack_windup' end
    if kind:find('charge',1,true) then return 'charge' end
    if action.damage_profile or action.damage_profiles or action.sweeps then return 'direct' end
    if kind=='block' or kind=='push' then return 'guard' end
    if action.activation_time~=nil then return 'activation' end
    return 'unknown'
end
-- ActionWeaponShout dispatches a sphere on the server. With a native
-- action_end release, one hold sample starts it. Sustaining that sample can
-- chain a second paid shout instead of returning to the normal attack.
function M.sphere_shout142(ws,ctx,action,alive)
    local template=ws.template
    local slot=ws.slot_component
    if not ctx or ctx.weapon_template~=template or not template
        or template.weapon_special_class~="WeaponSpecialHitChargesDecreaseWithTime"
        or not slot or slot.special_active~=false or not ws.melee
        or (ws.action_name~="none" and ws.action_name~="action_wield")
        or not action or action.kind~="weapon_shout" or action.start_input~="special_action"
        or not action.damage_profile or action.ignore_activation_charges
        or ctx.suppress_special or ctx.force_normal_attack or ctx.defense_admitted
        or ctx.other_urgent141 or ctx.imminent_tti or not ctx.status or not ctx.status.reachable
        or not alive or not alive[ctx.status.unit] then return false end
    local auto=action.conditional_state_to_action_input
    local release=action.allowed_chain_actions and action.allowed_chain_actions.special_action_release
    local terminal=release and template.actions[release.action_name]
    if not auto or not auto.action_end or auto.action_end.input_name~="special_action_release"
        or not terminal or terminal.kind~="dummy" then return false end
    local cost=template.weapon_special_tweak_data and template.weapon_special_tweak_data.num_charges_to_consume_on_activation
    local count=slot.num_special_charges
    local maximum=slot.max_num_special_charges
    if not (type(cost)=="number" and cost>0 and type(count)=="number" and count>=cost
        and type(maximum)=="number" and maximum>=count and maximum<math.huge
        and type(action.shout_at_time)=="number" and action.shout_at_time>=0
        and type(action.total_time)=="number" and action.total_time>action.shout_at_time
        and action.total_time<math.huge) then return false end
    local ext=ws.weapon_extension19
    if not ext or not ext._weapon_tweak_template or not action.weapon_shout_template then return false end
    local ok,shape=pcall(ext._weapon_tweak_template,ext,"weapon_shout",action.weapon_shout_template)
    local radius=ok and shape and shape.shape=="sphere" and shape.close_radius
    local distance=ctx.status.distance
    if not (type(radius)=="number" and radius>0 and radius<math.huge
        and type(distance)=="number" and distance>0 and distance<=radius) then return false end
    if ctx.high and (count==maximum or ctx.hard_armor or ctx.status.elite or ctx.disabler) then return true end
    for i=2,math.min(4,#(ctx.targets or {})) do
        local row=ctx.targets[i]
        if row.unit~=ctx.status.unit and alive[row.unit] and row.visible==true and type(row.distance)=="number"
            and row.distance>0 and row.distance<=radius then return true end
    end
    return false
end
function M.native_profile146(template)
    local result={maturity='ALPHA',actions={},specials={},counts={},source='native-action-graph'}
    if type(template)~='table' then return result end
    local special_inputs={}
    for key,definition in pairs(template.action_inputs or {}) do
        for _,step in ipairs(definition.input_sequence or {}) do
            if type(step.input)=='string' and step.input:find('weapon_extra_',1,true) then special_inputs[key]=true end
        end
    end
    local function add(name)
        local action=template.actions and template.actions[name]
        if not action then return end
        local class=M.native_special_class146(action)
        result.specials[name]=class
    end
    for name,action in pairs(template.actions or {}) do
        local kind=tostring(action.kind or 'unknown')
        result.actions[name]=kind;result.counts[kind]=(result.counts[kind] or 0)+1
        if special_inputs[action.start_input] then add(name) end
        for input,chain in pairs(action.allowed_chain_actions or {}) do
            if special_inputs[input] and type(chain)=='table' then
                if chain.action_name then add(chain.action_name)
                else for _,link in ipairs(chain) do add(link.action_name) end end
            end
        end
    end
    return result
end
return M
