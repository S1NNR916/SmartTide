-- HOTFIX117: PURE policy; no backend requests or game-state mutation.
-- Physical UUID is the ledger key. A changed Mk is NOT a new item.
local Policy = {}
Policy.MIN_POWER = 400

local function sig(traits)
    local rows = {}
    for i = 1, 2 do
        local t = type(traits) == 'table' and traits[i] or nil
        local id = type(t) == 'table' and t.id or nil
        local rarity = type(t) == 'table' and tonumber(t.rarity) or nil
        if id ~= nil and rarity then rows[#rows+1] = tostring(id) .. ':' .. tostring(rarity) end
    end
    table.sort(rows)
    return table.concat(rows, '|') .. ' (#' .. tostring(#rows) .. ')'
end
Policy.signature = sig

local function same(a, b)
    return type(a) == 'table' and type(b) == 'table'
        and a.id == b.id and tonumber(a.rarity) == tonumber(b.rarity)
end

function Policy.priority(a, b)
    if a.equipped ~= b.equipped then return a.equipped == true end
    if a.power ~= b.power then return a.power > b.power end
    if a.rarity ~= b.rarity then return a.rarity > b.rarity end
    if a.character_id ~= b.character_id then return a.character_id < b.character_id end
    return a.gear_id < b.gear_id
end

-- Return zero or more unique actions. Unchanged targets stay in their ACTUAL
-- slot; a matching trait in the other slot is never moved or repurchased.
function Policy.plan_group(current, targets)
    if type(current) ~= 'table' or #current < 2 or type(targets) ~= 'table' or #targets ~= 2 then
        return nil, 'missing_two_slots_or_targets'
    end
    if not targets[1] or not targets[2] or targets[1].id == targets[2].id then
        return nil, 'invalid_or_duplicate_targets'
    end
    local occupied, wanted, actions = {}, {}, {}
    for i = 1, 2 do
        for j = 1, 2 do
            if not occupied[i] and not wanted[j] and same(current[i], targets[j]) then
                occupied[i], wanted[j] = true, true
            end
        end
    end
    for j = 1, 2 do
        if not wanted[j] then
            local index
            for i = 1, 2 do
                if not occupied[i] and type(current[i]) == 'table'
                    and current[i].id == targets[j].id then index = i; break end
            end
            if not index then
                for i = 1, 2 do if not occupied[i] then index = i; break end end
            end
            if not index then return nil, 'no_free_slot' end
            occupied[index], wanted[j] = true, true
            actions[#actions+1] = { index = index, target = targets[j] }
        end
    end
    return actions
end

function Policy.multiset_matches(current, targets)
    local ops = Policy.plan_group(current, targets)
    return ops ~= nil and #ops == 0
end

function Policy.reserve(wallet, cost, floor)
    if type(wallet) ~= 'table' or type(cost) ~= 'table' or type(floor) ~= 'table' then return false end
    for _, key in ipairs({'credits','plasteel','diamantine'}) do
        local available, price, minimum = tonumber(wallet[key]), tonumber(cost[key]), tonumber(floor[key])
        if not price or price < 0 or price ~= math.floor(price)
           or price>0 and (not available or not minimum or available-price<minimum) then return false end
    end
    return true
end

function Policy.normalized_cost(raw)
    if type(raw) ~= 'table' or #raw == 0 then return nil end
    local cost = {credits=0,plasteel=0,diamantine=0}
    for _, line in ipairs(raw) do
        if type(line) ~= 'table' or cost[line.type] == nil then return nil end
        local amount = tonumber(line.amount)
        if not amount or amount < 0 or amount ~= math.floor(amount) or amount == math.huge then return nil end
        cost[line.type] = cost[line.type] + amount
    end
    return cost
end

-- NEXT34: verify the whole two-slot result, not merely the changed slot.
-- An old journal has only a multiset signature. Recover it only when the
-- other slot is unchanged and the requested target was absent beforehand.
function Policy.intent_readback34(group, actual)
    local intent=group and group.inflight
    if type(intent)~='table' or (intent.index~=1 and intent.index~=2)
        or type(actual)~='table' or not same(actual[intent.index],intent.target)
        or type(actual[3-intent.index])~='table' then return false end
    local current=sig(actual)
    if not current:match(' %(#2%)$') then return false end
    if intent.expected_signature~=nil then
        return type(intent.expected_signature)=='string' and current==intent.expected_signature
            and group.last~=current
    end
    if type(group.last)~='string' or group.last==current then return false end
    local a,b=group.last:match('^([^|]+)|([^|]+) %(#2%)$')
    local other=sig({actual[3-intent.index]}):match('^(.+) %(#1%)$')
    local target=sig({intent.target}):match('^(.+) %(#1%)$')
    return a~=nil and b~=nil and other~=nil and target~=nil
        and (other==a or other==b) and a~=target and b~=target
end
function Policy.reconcile_group(record, kind, actual)
    local before = sig(actual)
    local group = record and record[kind]
    if type(group) ~= 'table' then return false, 'untracked' end
    -- A late readback remains possible after a timeout marked the group blocked.
    -- This is state observation, NOT a fabricated server ACK or a new POST.
    if type(group.inflight) == 'table' then
        if Policy.intent_readback34(group,actual) then
            group.last=before;group.inflight=nil;group.blocked=false;group.block_reason=nil
            group.done=false
            return true, 'previous_post_confirmed'
        end
        group.blocked=true;group.block_reason='unconfirmed_previous_post'
        return false, 'unconfirmed_previous_post'
    end
    if group.blocked then
        if group.block_reason=='manual_edit_detected' then return false,'manual_edit_detected' end
        return false, 'manual_or_ambiguous_previous_mutation'
    end
    if group.last ~= before then
        group.blocked=true;group.block_reason='manual_edit_detected'
        return false, 'manual_edit_detected'
    end
    return true, 'unchanged'
end

function Policy.ensure_group(record, kind, actual)
    if not record[kind] then
        record[kind] = {last = sig(actual), done = false, blocked = false}
    end
    return Policy.reconcile_group(record,kind,actual)
end

function Policy.finished(record)
    return type(record)=='table'
        and type(record.perks)=='table' and record.perks.done == true
        and type(record.traits)=='table' and record.traits.done == true
end

return Policy
