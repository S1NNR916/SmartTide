-- SmartMelee: bounded Heavy hold adaptation from VERIFIED live buff stacks.
-- Never fabricates damage or buff progress. If unavailable: old hold unchanged.
-- This module does not hook input or read files.
local M = {VERSION = '1.0.0'}
local defs = {
    thrust = { token = 'windup_increases_power', max = 3 },
    crunch = { token = 'ogryn_windup_increases_power', max = 4 },
    slow_and_steady = { token = 'toughness_on_hit_based_on_charge_time_visual_stack_count', max = 3 },
}
local function finite(v)
    v = tonumber(v)
    return v and v == v and v ~= math.huge and v ~= -math.huge and v or nil
end
local function safe_member(t, key)
    if type(t) ~= 'table' then return nil end
    return rawget(t, key)
end
local function valid_name(name, token, family, template)
    if type(name) ~= 'string' or not name:find(token, 1, true) then return false end
    if family == 'thrust' then
        -- If the live buff contains an explicit weapon prefix, do not treat a
        -- different weapon's buff as ours. Current weapon identification is
        -- sometimes abbreviated; ambiguous matches remain untrusted.
        local prefix = name:match('^(.-)windup_increases_power')
        if prefix and prefix ~= '' and prefix ~= 'default_' then
            local weapon = tostring(template or ''):lower()
            if weapon ~= '' and not weapon:find(prefix, 1, true) and not prefix:find(weapon, 1, true) then
                return false
            end
        end
    end
    return true
end
function M.buff_stacks(extension, family, template)
    local def = defs[family]
    if not def or type(extension) ~= 'table' then return nil, nil end
    local stacking = safe_member(extension, '_stacking_buffs')
    local buffs = safe_member(extension, '_buffs') or safe_member(extension, '_buffs_by_index')
    if type(stacking) ~= 'table' or type(buffs) ~= 'table' then return nil, nil end
    local names = {}
    for name in pairs(stacking) do
        if valid_name(name, def.token, family, template) then
            names[name] = true
        end
    end
    if not next(names) then return nil, nil end
    local stacks = nil
    for _, buff in pairs(buffs) do
        if type(buff) == 'table' then
            local template_data = safe_member(buff, '_template')
            local buff_name = safe_member(template_data, 'name')
            if names[buff_name] then
                local context = safe_member(buff, '_template_context')
                local count = finite(context and context.stack_count)
                    or finite(buff.stack_count)
                if count ~= nil and count >= 0 then
                    stacks = math.max(stacks or 0, count)
                end
            end
        end
    end
    if stacks == nil then return nil, nil end
    -- Native Thrust commonly stores one bookkeeping stack in the child.
    if family == 'thrust' then stacks = math.max(0, stacks - 1) end
    return math.min(def.max, stacks), def.max
end
function M.recommended_hold(args)
    if type(args) ~= 'table' then return nil, 'invalid' end
    local baseline = finite(args.hold)
    local elapsed = finite(args.elapsed)
    if not baseline or not elapsed then return baseline, 'unavailable' end
    if args.hard_danger == true or args.manual == true then return baseline, 'danger-or-manual' end
    local rule = args.rule or {}
    local limit = math.min(0.20, math.max(0, finite(rule.max_buff_extension) or 0))
    if limit == 0 or elapsed >= baseline + limit then return baseline, 'bound' end
    local stacks, max_stacks = M.buff_stacks(args.buff_extension, args.family or rule.charge_buff,
        args.weapon_template)
    if stacks == nil then return baseline, 'no-native-proof' end
    if stacks >= max_stacks then return baseline, 'already-charged' end
    -- Never lengthen a short charge selected for ordinary trash enemies.
    if args.durable ~= true then return baseline, 'low-value-target' end
    return math.min(baseline + limit, 1.55), 'verified-stacks-pending'
end
return M
