-- NEXT18: immutable residual-health scene for bounded native melee search.
-- Prediction-only: no movement, camera write, input, kill ACK, or cached
-- hit attribution. Both the generic and powered-combo planners use this
-- same per-state scene so the second Light does not see full initial HP.
local M={VERSION='18.1'}
local min,max=math.min,math.max
local function finite(v)
    v=tonumber(v)
    if v and v==v and v~=math.huge and v~=-math.huge then return v end
    return nil
end
local function copy(t)
    local out={}
    for k,v in pairs(t or {}) do out[k]=v end
    return out
end
local function remaining(initial, already)
    local hp=finite(initial)
    if not hp then return nil end
    return max(0,hp-max(0,finite(already) or 0))
end
local function close_front(t)
    return t and t.unit~=nil and t.alive~=false and t.visible==true
        and (finite(t.distance) or math.huge)<=2.9
        and (finite(t.bearing) or -1)>=.985
end
-- returns: view, original_indices, original_primary_index, stable_scene_key.
-- nil view means that projected old primary died and there is no SOURCE-verified
-- neighbour close enough for a continuation; do not invent a rear turn.
function M.snapshot(ctx,state,health,need_text_key)
    if type(ctx)~='table' or type(health)~='table' then return nil end
    if type(state)~='table' or type(state.path)~='table' or (#state.path==0 and not state.committed_credit25) then
        return ctx,nil,1,'root'
    end
    local targets=ctx.targets
    if type(targets)~='table' or #targets==0 then
        -- An unscanned target cannot yield a synthetic second victim.
        return ctx,nil,1,'unscanned'
    end
    -- Same single-target admission, projection and reset contract as the
    -- general path; no candidate list or candidate record for this hot case.
    if #targets==1 then
        local original=targets[1]
        if type(original)~='table' or original.alive==false or original.visible==false then
            return nil,nil,nil,'no-source-verified-continuation'
        end
        local base=finite(health[1]) or finite(original.hp)
        local hp=remaining(base,state.damage and state.damage[1])
        if hp~=nil and hp<=0 then return nil,nil,nil,'no-source-verified-continuation' end
        local view=copy(ctx)
        local target=copy(original)
        target.hp=hp;target.native_hp_next18=base
        view.targets={target}
        view.target_health=hp;view.target_distance=original.distance
        view.head_weakspot=original.head_weakspot==true
        view.hit_zone=original.hit_zone or 'torso'
        view.focus_weakspot_zone=nil;view.reticle_checked=false;view.reticle_hit_zone=nil
        if need_text_key==false then return view,{1},1 end
        return view,{1},1,'1|1:'..(hp and string.format('%.17g',hp) or '?')
    end
    local candidates={}
    for i=1,min(#targets,3) do
        local target=targets[i]
        -- One native unit cannot become a new opponent just because the
        -- broadphase listed it in two slots. Otherwise, after a projected
        -- first kill, its duplicate would be promoted as a phantom victim.
        local duplicate=false
        if type(target)=='table' and target.unit~=nil then
            for j=1,i-1 do
                local previous=targets[j]
                if type(previous)=='table' and previous.unit==target.unit then duplicate=true;break end
            end
        end
        -- Secondary candidates are a swept foreground group, not an
        -- invitation to price back-facing or out-of-reach enemies. R11 7:
        -- the front half-plane matches decision_targets; the native sweep
        -- victim model (or the shape cone prior) prices each one.
        local admitted=i==1 or (target and target.visible==true
            and (finite(target.bearing) or -1)>=0
            and (finite(target.distance) or math.huge)<=3.65)
        if admitted and not duplicate and type(target)=='table'
            and target.alive~=false and target.visible~=false then
            local base=finite(health[i]) or finite(target.hp)
            local hp=remaining(base,state.damage and state.damage[i])
            if hp==nil or hp>0 then
                candidates[#candidates+1]={index=i,target=target,hp=hp,original_hp=base}
            end
        end
    end
    local first
    for _,candidate in ipairs(candidates) do
        if candidate.index==1 then first=candidate;break end
    end
    local focus=1
    if not first then
        -- Live target changes are not yet observed at the next hypothetical
        -- impact; use ONLY a verified close, forward, still-visible neighbour.
        local distance=math.huge
        for _,candidate in ipairs(candidates) do
            if close_front(candidate.target) then
                local d=finite(candidate.target.distance) or math.huge
                if d<distance or (d==distance and candidate.index<focus) then
                    first=candidate;focus=candidate.index;distance=d
                end
            end
        end
        if not first then return nil,nil,nil,'no-source-verified-continuation' end
    end
    local view=copy(ctx)
    local order={focus}
    local reordered={}
    local function add(candidate)
        local target=copy(candidate.target)
        target.hp=candidate.hp
        -- The native damage calculator must see the real observed HP, not
        -- hypothetical residual HP. Only the expected-effective-HP clamp uses
        -- target.hp. This also avoids redundant native cache evaluations.
        target.native_hp_next18=candidate.original_hp
        reordered[#reordered+1]=target
    end
    add(first)
    for _,candidate in ipairs(candidates) do
        if candidate~=first then order[#order+1]=candidate.index;add(candidate) end
    end
    view.targets=reordered
    view.target_health=first.hp
    view.target_distance=first.target.distance
    view.head_weakspot=first.target.head_weakspot==true
    view.hit_zone=first.target.hit_zone or 'torso'
    view.focus_weakspot_zone=nil
    -- A reticle ray from BEFORE an impact is not a verified head-zone
    -- witness AFTER an impact, even on the same unit.
    view.reticle_checked=false
    view.reticle_hit_zone=nil
    if focus~=1 then
        view.status=copy(ctx.status)
        view.status.unit=first.target.unit
        -- Never key learned continuation damage under the previous breed.
        view.status.name=first.target.breed_name
        view.status.distance=first.target.distance
        view.status.hit_zone=view.hit_zone
        view.status.reticle_checked=false
        view.status.reticle_hit_zone=nil
        view.armor_type=first.target.armor_type
    end
    if need_text_key==false then return view,order,focus end
    local parts={tostring(focus)}
    for i,candidate in ipairs(candidates) do
        local hp=candidate.hp
        parts[#parts+1]=tostring(candidate.index)..':'..
            (hp and string.format('%.17g',hp) or '?')
    end
    return view,order,focus,table.concat(parts,'|')
end
return M
