-- NEXT28: bounded Mortis observations. Native combat owners retain all arithmetic.
local M = {}
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
local function copy(t, seen)
    if type(t)~="table" then return t end
    seen=seen or {}; if seen[t] then return seen[t] end
    local result={};seen[t]=result
    for k,v in pairs(t) do result[k]=copy(v,seen) end
    return result
end

-- Recovery from the user's NEXT28: compare only the same unconditional native
-- stat dimensions. This is reward guidance, never a second combat calculation.
local stat_directions = {
    damage={1,"additive_multiplier"},ranged_damage={1,"additive_multiplier"},
    melee_damage={1,"additive_multiplier"},weakspot_damage={1,"additive_multiplier"},
    critical_strike_chance={1,"value"},critical_strike_damage={1,"additive_multiplier"},
    melee_critical_strike_damage={1,"additive_multiplier"},ranged_critical_strike_damage={1,"additive_multiplier"},
    attack_speed={1,"additive_multiplier"},ranged_attack_speed={1,"additive_multiplier"},
    melee_attack_speed={1,"additive_multiplier"},reload_speed={1,"additive_multiplier"},
    charge_up_time={-1,"additive_multiplier"},warp_charge_amount={-1,"multiplicative_multiplier"},
    warp_charge_dissipation_multiplier={1,"multiplicative_multiplier"},
    damage_taken_multiplier={-1,"multiplicative_multiplier"},damage_taken_modifier={-1,"additive_multiplier"},
    toughness_damage_taken_multiplier={-1,"multiplicative_multiplier"},
}
local static_fields={name=true,class_name=true,buff_category=true,max_stacks=true,max_stacks_cap=true,
    predicted=true,stat_buffs=true}
local function static_vector(template,stat_types,weapon)
    if type(template)~="table" or rawget(template,"class_name")~="buff"
        or rawget(template,"buff_category")~="hordes_buff" or type(rawget(template,"stat_buffs"))~="table"
        or type(stat_types)~="table" then return nil end
    -- Reject unmodelled callbacks, keywords, conditions, duration and overrides.
    -- Missing an effect cannot establish dominance over a different reward.
    for key in pairs(template) do if not static_fields[key] then return nil end end
    local vector,count={},0
    for key,value in pairs(template.stat_buffs) do
        local direction=stat_directions[key]
        if not direction or stat_types[key]~=direction[2] or not finite(value) then return nil end
        if direction[2]=="multiplicative_multiplier" and value<0 then return nil end
        if not (type(weapon)=="string" and weapon:find("forcestaff_",1,true)==1 and key=="reload_speed") then
            count=count+1;if count>16 then return nil end
            vector[key]=value*direction[1]
        end
    end
    return count>0 and vector or nil
end
local function dominates(a,b)
    local strict=false
    for key,value in pairs(a) do
        if b[key]==nil or value<b[key] then return false end
        if value>b[key] then strict=true end
    end
    for key in pairs(b) do if a[key]==nil then return false end end
    return strict
end
function M.recommend(catalog,templates,stat_types,names,observation)
    if type(names)~="table" or #names<2 or #names>8 then return nil,"NO_COMPARABLE_OFFER_SET" end
    if type(catalog)~="table" or type(templates)~="table" or type(stat_types)~="table" then
        return nil,"NATIVE_REWARD_TEMPLATE_UNAVAILABLE"
    end
    observation=observation or {}
    if observation.buff_list_complete~=true then return nil,"BUFF_OBSERVATION_INCOMPLETE" end
    local live={}
    for _,buff in ipairs(observation.buffs or {}) do live[buff.name]=true end
    local vectors={}
    for i,name in ipairs(names) do
        if type(name)~="string" or not catalog[name] then return nil,"NATIVE_REWARD_UNREGISTERED" end
        if live[name] then return nil,"ACTIVE_REWARD_REQUIRES_STACK_EVALUATION" end
        vectors[i]=static_vector(templates[name],stat_types,observation.weapon)
        if not vectors[i] then return nil,"CONDITIONAL_OR_UNMODELLED_REWARD" end
        if i>1 and (templates[name].max_stacks~=templates[names[1]].max_stacks
            or templates[name].max_stacks_cap~=templates[names[1]].max_stacks_cap) then
            return nil,"STACK_RULES_NOT_COMPARABLE"
        end
    end
    for i,vector in ipairs(vectors) do
        local best=true
        for j,other in ipairs(vectors) do
            if i~=j and not dominates(vector,other) then best=false;break end
        end
        if best then return i,"NATIVE_UNCONDITIONAL_STAT_DOMINANCE" end
    end
    return nil,"NO_PROVEN_DOMINANT_OFFER"
end

-- This is a provenance envelope, not another damage/modifier calculator.
-- A base or unproven value cannot become effective just by passing through here.
function M.value(value, kind, included)
    local allowed={BASE_VALUE=true,NATIVE_EFFECTIVE_VALUE=true,PREDICTED_VALUE=true}
    if not finite(value) or not allowed[kind] then
        return {value=value,kind="UNKNOWN_PROVENANCE",modifier="UNKNOWN_PROVENANCE",modified=false}
    end
    local known=included==true or kind=="NATIVE_EFFECTIVE_VALUE"
    return {value=value,kind=kind,modified=false,
        modifier=known and "MODIFIER_ALREADY_INCLUDED" or
            included==false and "MODIFIER_NOT_YET_INCLUDED" or "UNKNOWN_PROVENANCE",
        requires_native_owner=not known,effect="UNOBSERVED"}
end

-- The native buff extension has already combined local/team/Pet stacks. The
-- witness only invalidates an existing consumer cache; it supplies no damage.
-- Ignore time-dependent presentation fields so identical observations do not
-- force a new plan every poll. Preserve distinct instances and legal stacks.
local function combat_snapshot30(observation,previous)
    if observation.stats_provenance~="NATIVE_EFFECTIVE_VALUE;MODIFIER_ALREADY_INCLUDED" then
        return nil,"UNKNOWN_PROVENANCE"
    end
    if observation.buff_list_complete~=true or observation.stats_complete==false
        or type(observation.stats)~="table" or type(observation.buffs)~="table" then
        return nil,"NATIVE_CONTEXT_INCOMPLETE"
    end
    local count,stats_changed=0,previous==nil
    for key,value in pairs(observation.stats) do
        count=count+1
        if count>512 then return nil,"NATIVE_STATS_BOUND_EXCEEDED" end
        if type(key)~="string" or #key>256 or not finite(value) then return nil,"NATIVE_STAT_INVALID" end
        if previous and previous.stats[key]~=value then stats_changed=true end
    end
    local stat_count=count
    if previous and stat_count~=previous.stat_count then stats_changed=true end
    count=0
    local buff_order_changed=previous==nil
    for key,buff in pairs(observation.buffs) do
        count=count+1
        if count>256 then return nil,"NATIVE_BUFF_BOUND_EXCEEDED" end
        if type(key)~="number" or key~=math.floor(key) or key<1 or type(buff)~="table"
            or type(buff.name)~="string" or #buff.name>256 or not finite(buff.stacks) or buff.stacks<0 then
            return nil,"NATIVE_BUFF_INVALID"
        end
        local instance_type=type(buff.instance)
        if not ((instance_type=="number" and finite(buff.instance))
            or (instance_type=="string" and #buff.instance<=256)) then return nil,"NATIVE_INSTANCE_UNKNOWN" end
        if buff.proc_active~=nil and type(buff.proc_active)~="boolean" then return nil,"NATIVE_PROC_STATE_INVALID" end
        local old=previous and previous.buffs[key]
        if not old or old.name~=buff.name or old.instance~=buff.instance or old.stacks~=buff.stacks
            or old.proc_active~=buff.proc_active then buff_order_changed=true end
    end
    local buff_count=count
    if previous and buff_count~=previous.buff_count then buff_order_changed=true end
    if not stats_changed and not buff_order_changed then return previous,"NATIVE_EFFECTIVE_CONTEXT",false end
    -- Stable native scans compare numbers directly and allocate no witness.
    -- Canonicalize buff identity only when order/content changed; collection
    -- order alone must not cause a cache miss in combat consumers.
    local signature=previous and previous.buff_signature
    if buff_order_changed then
        local parts={}
        for _,buff in pairs(observation.buffs) do
            local instance_type=type(buff.instance)
            local instance=instance_type=="number" and string.format("%.17g",buff.instance) or buff.instance
            parts[#parts+1]="b:"..#buff.name..":"..buff.name..":"..instance_type..":"..#instance..":"..instance
                ..":"..string.format("%.17g",buff.stacks)..":"..tostring(buff.proc_active)
        end
        table.sort(parts);signature=table.concat(parts,"|")
    end
    local result={stats={},buffs={},stat_count=stat_count,buff_count=buff_count,buff_signature=signature}
    for key,value in pairs(observation.stats)do result.stats[key]=value end
    for key,buff in pairs(observation.buffs)do
        result.buffs[key]={name=buff.name,instance=buff.instance,stacks=buff.stacks,proc_active=buff.proc_active}
    end
    return result,"NATIVE_EFFECTIVE_CONTEXT",stats_changed or not previous or signature~=previous.buff_signature
end

function M.new(ports)
    local self={}
    local current={mode="inactive",status="NOT_OBSERVED",buffs={},bots={},stats={}}
    local events,serial,last_t,last_generation,game_id,unit_id,next_read={},0,nil,nil,nil,nil,0
    local pending,offered,offered_names,attempted=nil,nil,nil,setmetatable({},{__mode="k"})
    local offered_key,offered_seen_t=nil,nil
    local planner_revision30,planner_snapshot30=0,nil
    local planner_key31=nil
    local manager31,character31,family_fence31=nil,nil,nil
    local first31={status="FIRST_CHOICE_PENDING",effect="UNOBSERVED"}
    local function policy31()
        local value=type(ports.choice_mode31)=="function" and ports.choice_mode31() or nil
        if value=="MANUAL_ALL" or value=="SUGGEST_ONLY" or value=="FIRST_CHOICE_MANUAL_THEN_AUTO"
            or value=="AUTO_ALL_EXPLICIT_OPT_IN" then return value end
        return type(ports.auto_choose)=="function" and ports.auto_choose()==true and "LEGACY_DOMINANCE_AUTO" or "MANUAL_ALL"
    end
    local function automatic31()
        local policy=policy31()
        if policy=="AUTO_ALL_EXPLICIT_OPT_IN" or policy=="LEGACY_DOMINANCE_AUTO" then return true end
        return policy=="FIRST_CHOICE_MANUAL_THEN_AUTO" and first31.status=="FIRST_CHOICE_EFFECTIVE"
            and current.family==first31.family and current.buff_list_complete==true
            and (current.family_provenance31=="LOCAL_NATIVE_REPLICA" or current.family_provenance31=="HOST_NATIVE_HANDLER")
    end
    local function note(status,reason,t)
        serial=serial+1
        events[#events+1]={id=serial,status=status,reason=reason,t=t,time_domain="main",generation=last_generation}
        if #events>32 then table.remove(events,1) end
        if ports.debug then ports.debug(status,reason) end
    end
    local function clock()
        local t,g=ports.now()
        if not finite(t) or t<0 or g==nil then return nil end
        return t,g
    end
    function self:reset(reason)
        if current.mode~="inactive" or pending then note("CONTEXT_CLEARED",reason,last_t) end
        current={mode="inactive",status=reason or "RESET",buffs={},bots={},stats={}}
        last_t,last_generation,game_id,unit_id,next_read=nil,nil,nil,nil,0
        pending,offered,offered_names=nil,nil,nil
        offered_key,offered_seen_t=nil,nil
        planner_snapshot30=nil;planner_key31=nil
        manager31,character31,family_fence31=nil,nil,nil
        first31={status="FIRST_CHOICE_PENDING",effect="UNOBSERVED"}
        -- Keep the weak notification fence across a clock reset/temporary
        -- observation loss. An uncertain dispatch must not become retryable.
    end
    local function amounts(buffs,name)
        local instances,stacks=0,0
        local seen,unidentified={},false
        for _,b in ipairs(buffs or {}) do
            if b.name==name then
                if not finite(b.stacks) or b.stacks<0 or b.stacks~=math.floor(b.stacks) then return nil end
                local id=b.instance or b.instance_id
                if id==nil then
                    if instances>0 then return nil end
                    unidentified=true
                elseif unidentified then return nil end
                if id~=nil and seen[id]~=nil then
                    if seen[id]~=b.stacks then return nil end
                else
                    if id~=nil then seen[id]=b.stacks end
                    instances,stacks=instances+1,stacks+b.stacks
                end
            end
        end
        return instances,stacks
    end
    local function read_offer(game)
        local n=ports.offer(game)
        if type(n)~="table" or n.is_choice_notification~=true or type(n.buffs)~="table" then return nil end
        local names={}
        if #n.buffs<1 or #n.buffs>8 then return nil end
        for i,name in ipairs(n.buffs) do
            local registry=n.is_buff_family==true and ports.families or ports.catalog
            if type(name)~="string" or not registry or not registry[name] then return nil end
            names[i]=name
        end
        return n,names
    end
    function self:update(force)
        local mode,game=ports.mode()
        if not ports.enabled() or mode~="survival" or not game then
            if current.mode~="inactive" then self:reset("NOT_MORTIS") end
            return false
        end
        local t,g=clock()
        if not t then self:reset("CLOCK_UNKNOWN");return false end
        local player=ports.player(force)
        local unit=player and player.unit
        if not unit then self:reset("PLAYER_UNKNOWN");return false end
        local manager,character
        if type(ports.identity31)=="function" then manager,character=ports.identity31(game,player) end
        local character_changed=character31~=nil and character~=character31
        local clock_changed=(last_generation~=nil and g~=last_generation) or (last_t and t<last_t)
        if clock_changed or (game_id and game_id~=game) or (unit_id and unit_id~=unit)
            or (manager31 and manager31~=manager) or character_changed then
            -- The same native manager must receive fresh local replication after
            -- a character/clock epoch change before old family data is usable.
            local fence=(character_changed or clock_changed) and manager31==manager and current.family_receipt31 or nil
            self:reset("NATIVE_CONTEXT_CHANGED")
            family_fence31=fence
        end
        manager31,character31=manager,character
        last_t,last_generation,game_id,unit_id=t,g,game,unit
        if not force and t<next_read then return false end
        next_read=t+.25
        local observation=ports.observe(game,player)
        if type(observation)~="table" then self:reset("OBSERVATION_UNKNOWN");return false end
        observation.mode,observation.t,observation.time_domain,observation.generation="survival",t,"main",g
        observation.status="NATIVE_CONTEXT_OBSERVED"
        observation.value_contract="NATIVE_OWNERS_APPLY_MODIFIERS_ONCE"
        observation.synergy_status="NATIVE_BUILD_REWARD_GUIDANCE_NO_EXTRA_DAMAGE"
        observation.buffs=observation.buffs or {};observation.bots=observation.bots or {};observation.stats=observation.stats or {}
        observation.choice_mode31=policy31()
        if family_fence31~=nil then
            if observation.family==nil or observation.family_receipt31~=family_fence31 then family_fence31=nil
            else observation.family=nil;observation.family_provenance31="AWAITING_CURRENT_EPOCH_REPLICATION" end
        end
        local trusted_family=observation.family_provenance31=="LOCAL_NATIVE_REPLICA" or observation.family_provenance31=="HOST_NATIVE_HANDLER"
        local family_data=trusted_family and ports.families and ports.families[observation.family]
        if family_data then
            if first31.family~=observation.family or first31.status=="FIRST_CHOICE_PENDING" or first31.status=="FIRST_CHOICE_USER_SELECTED" then
                first31.family=observation.family;first31.status="FIRST_CHOICE_NATIVE_CONFIRMED"
                first31.origin=first31.origin or "NATIVE_RESTORED_LOCAL_STATE"
                first31.confirmation=observation.family_provenance31
                note(first31.status,observation.family,t)
            end
            if observation.buff_list_complete==true then
                local native_effect=false
                for _,buff in ipairs(observation.buffs)do
                    for _,pool in ipairs({family_data.priority_buffs or {},family_data.buffs or {}})do
                        for _,name in ipairs(pool)do
                            if name==buff.name then local n,stacks=amounts(observation.buffs,name);if n and stacks>0 then native_effect=true end end
                        end
                    end
                end
                if native_effect and first31.status~="FIRST_CHOICE_EFFECTIVE" then
                    first31.status="FIRST_CHOICE_EFFECTIVE";first31.effect="NATIVE_FAMILY_BUFF_INSTANCE_OBSERVED"
                    note(first31.status,observation.family,t)
                end
            end
        end
        observation.first_choice31=copy(first31)
        observation.charge_loops31={}
        local active_names={};for _,buff in ipairs(observation.buffs)do active_names[buff.name]=true end
        local loop_buffs={combat_ability={"hordes_buff_cryptic_chordclaw_kills_replenish_charge","hordes_buff_combat_ability_cooldown_on_kills"},
            grenade_ability={"hordes_buff_broker_missile_launcher_special_kill_restores_grenade","hordes_buff_psyker_recover_knife_on_knife_kill",
                "hordes_buff_grenade_replenishment_over_time","hordes_buff_grenade_explosion_kill_replenish_grenades"}}
        for kind,names in pairs(loop_buffs)do
            local charge=observation.resources31 and observation.resources31[kind]
            local previous=current.resources31 and current.resources31[kind]
            local ability_id=observation.build31 and observation.build31[kind]
            -- Charge counts belong to a specific equipped ability pool. A
            -- build switch in the same unit/epoch is not regeneration.
            if type(ability_id)~="string" or ability_id=="" or not current.build31
                or current.build31[kind]~=ability_id or not finite(previous) or previous<0 then previous=nil end
            local active=false;local source
            for _,name in ipairs(names)do if active_names[name]then active=true;source=name;break end end
            local valid=finite(charge) and charge>=0
            local delta=valid and finite(previous) and charge-previous or nil
            observation.charge_loops31[kind]={active=active and observation.buff_list_complete==true,ability_id=ability_id,
                charges=valid and charge or nil,previous_charges=finite(previous) and previous or nil,delta=delta,source_buff=source,
                comparison=previous~=nil and "SAME_ABILITY_NATIVE_READBACK" or "NO_PRIOR_MATCHING_ABILITY_READBACK",
                confirmation=valid and "NATIVE_CHARGE_READBACK" or "NATIVE_CHARGE_UNAVAILABLE",kill_confirmation="UNOBSERVED"}
        end
        local build=observation.build31 or {};local keyparts={tostring(observation.class),tostring(observation.family),
            tostring(build.combat_ability),tostring(build.grenade_ability),tostring(build.primary),tostring(build.secondary)}
        local talentkeys={};for key in pairs(build.talents or {})do talentkeys[#talentkeys+1]=key end;table.sort(talentkeys)
        for _,key in ipairs(talentkeys)do keyparts[#keyparts+1]=key..":"..tostring(build.talents[key])end
        local context_key=table.concat(keyparts,"|")
        local witness,revision_reason,changed=combat_snapshot30(observation,planner_snapshot30)
        if witness then
            if changed or planner_key31~=context_key then planner_revision30=planner_revision30+1 end
            planner_key31=context_key
            planner_snapshot30=witness
            observation.planner_revision30=planner_revision30
        else
            planner_snapshot30=nil
            observation.planner_revision30=nil
        end
        observation.planner_revision_reason30=revision_reason
        local previous_offer=offered
        offered,offered_names=read_offer(game)
        local key=offered_names and table.concat(offered_names,"|") or nil
        if offered~=previous_offer or key~=offered_key then offered_seen_t=offered and t or nil end
        offered_key=key
        observation.offers=copy(offered_names or {})
        observation.offer_is_family=offered and offered.is_buff_family==true or false
        local policy=policy31()
        if type(ports.rank31)=="function" and policy~="LEGACY_DOMINANCE_AUTO" and policy~="MANUAL_ALL" then
            if observation.offer_is_family and policy=="FIRST_CHOICE_MANUAL_THEN_AUTO" then
                observation.recommendation_reason="FIRST_FAMILY_REQUIRES_MANUAL_CHOICE"
            else
                observation.recommended_index,observation.recommendation_reason,observation.ranking31=ports.rank31(offered_names,observation,observation.offer_is_family)
            end
            observation.recommendation_scope="CURRENT_NATIVE_OFFER_QUALITATIVE_BUILD_AND_VERIFIED_PENANCE"
        else
            if observation.offer_is_family then observation.recommendation_reason="FAMILY_VALUE_REQUIRES_MANUAL_CHOICE"
            else observation.recommended_index,observation.recommendation_reason=M.recommend(ports.catalog,ports.templates,ports.stat_types,offered_names,observation) end
            observation.recommendation_scope="UNCONDITIONAL_NATIVE_STAT_DOMINANCE_ONLY"
        end
        if pending and offered and (pending.offer~=offered or pending.key~=offered_key)
            and not pending.family then
            local receipt=observation.reward_receipts31 and observation.reward_receipts31[pending.name] or 0
            if receipt<=(pending.receipt_before or 0) then
                note("OFFER_CHANGED","PREVIOUS_REQUEST_UNCONFIRMED;NO_RETRY",t)
                pending=nil
            end
        end
        if current.wave~=observation.wave then note("WAVE_OBSERVED",tostring(observation.wave),t) end
        if pending then
            observation.choice=copy(pending.public)
            local new_receipt=observation.reward_receipts31 and observation.reward_receipts31[pending.name] or 0
            if new_receipt>(pending.receipt_before or 0) then
                pending.public.server_confirmation="NATIVE_REWARD_RECEIPT_OBSERVED"
                observation.choice=copy(pending.public)
            end
            if observation.alive~=true then
                pending.public.status="CHOICE_RESULT_UNKNOWN";pending.public.reason="PLAYER_NOT_ALIVE"
                observation.choice=copy(pending.public);pending=nil
            elseif t>pending.deadline then
                pending.public.status="CHOICE_RESULT_UNKNOWN";pending.public.reason="NO_CORRELATED_NATIVE_DELTA"
                observation.choice=copy(pending.public);note(pending.public.status,pending.public.reason,t);pending=nil
            elseif pending.family and observation.family==pending.name and pending.previous_family~=pending.name then
                pending.public.status="FAMILY_SELECTION_OBSERVED"
                pending.public.reason=trusted_family and "NATIVE_FAMILY_READBACK;NOT_A_DAMAGE_EFFECT" or "FAMILY_OBSERVATION_UNVERIFIED;NOT_AUTO_AUTHORIZATION"
                observation.choice=copy(pending.public);note(pending.public.status,pending.name,t);pending=nil
            elseif observation.buff_list_complete==true and not pending.family then
                local count,stacks=amounts(observation.buffs,pending.name)
                if count and pending.count and (count>pending.count or stacks>pending.stacks) then
                    pending.public.status="ACTIVE_BUFF_DELTA_OBSERVED"
                    pending.public.reason="NATIVE_INSTANCE_OR_STACK_INCREASE;CAUSALITY_UNCONFIRMED"
                    pending.public.effect="NATIVE_ACTIVE_BUFF_DELTA"
                    if pending.public.server_confirmation=="NATIVE_REWARD_RECEIPT_OBSERVED" then pending.public.reason="NATIVE_RECEIPT_AND_ACTIVE_BUFF_DELTA" end
                    observation.choice=copy(pending.public);note(pending.public.status,pending.name,t);pending=nil
                end
            end
        elseif current.choice then
            observation.choice=copy(current.choice)
            -- Native buff replication and the reward notification are distinct
            -- network paths. A late receipt can complete an already observed
            -- effect without retrying or assigning another reward.
            local choice=observation.choice
            local receipt=observation.reward_receipts31 and observation.reward_receipts31[choice.name] or 0
            if choice.status=="ACTIVE_BUFF_DELTA_OBSERVED" and choice.server_confirmation=="UNKNOWN"
                and receipt>(choice.receipt_before31 or 0) then
                choice.server_confirmation="NATIVE_REWARD_RECEIPT_OBSERVED"
                choice.reason="NATIVE_ACTIVE_BUFF_DELTA_AND_LATE_RECEIPT"
                note("LATE_NATIVE_REWARD_RECEIPT_OBSERVED",choice.name,t)
            end
        end
        current=observation
        -- Explicit opt-in; the existing native chooser performs a second fresh
        -- read and all original admission/identity/uncertain-dispatch fences.
        if not force and current.recommended_index and automatic31()
            and offered_seen_t and t-offered_seen_t>=1
            and not pending and not attempted[offered] then
            self:choose(current.recommended_index,true)
        end
        return true
    end
    function self:choose(index,automatic)
        -- Revalidate the actual notification and native player before dispatch.
        if not finite(index) or index~=math.floor(index) then return false,"INVALID_INDEX" end
        if not self:update(true) then return false,"CONTEXT_UNAVAILABLE" end
        if not offered or not offered_names[index] then return false,"OFFER_UNAVAILABLE" end
        if pending or attempted[offered] then return false,"ALREADY_REQUESTED_OR_UNKNOWN" end
        if automatic and (not automatic31()
            or current.recommended_index~=index or (current.offer_is_family and policy31()~="AUTO_ALL_EXPLICIT_OPT_IN")
            or not offered_seen_t or last_t-offered_seen_t<1) then
            return false,"AUTOMATIC_CHOICE_NOT_AUTHORIZED_OR_STABLE"
        end
        if current.alive~=true or current.wave_in_progress~=false or current.buff_list_complete~=true
            or not ports.admission(game_id,unit_id,offered) then return false,"NATIVE_CHOICE_NOT_READY" end
        local names=table.concat(offered_names,"|")
        local check,live_names=read_offer(game_id)
        if check~=offered or not live_names or table.concat(live_names,"|")~=names then return false,"OFFER_CHANGED" end
        local count,stacks=amounts(current.buffs,offered_names[index])
        if not offered.is_buff_family and count==nil then return false,"NATIVE_BUFF_READBACK_AMBIGUOUS" end
        local public={status="CHOICE_REQUESTED",name=offered_names[index],index=index,
            t=last_t,time_domain="main",generation=last_generation,effect="UNOBSERVED",server_confirmation="UNKNOWN",
            receipt_before31=current.reward_receipts31 and current.reward_receipts31[offered_names[index]] or 0}
        pending={name=offered_names[index],count=count,stacks=stacks,deadline=last_t+20,
            family=offered.is_buff_family==true,previous_family=current.family,public=public,
            offer=offered,key=offered_key,
            receipt_before=current.reward_receipts31 and current.reward_receipts31[offered_names[index]] or 0}
        attempted[offered]=true
        current.choice=copy(public)
        note("CHOICE_REQUESTED",public.name,last_t)
        local ok,accepted=pcall(ports.choose,index)
        if not ok or accepted~=true then
            pending.public.status="CHOICE_RESULT_UNKNOWN";pending.public.reason="DISPATCH_UNCERTAIN"
            current.choice=copy(pending.public)
            return false,"DISPATCH_UNCERTAIN"
        end
        return true,"CHOICE_REQUESTED"
    end
    function self:manual_choice31(index,notification,random)
        if not finite(index) or index~=math.floor(index) or not self:update(true) then return false end
        if offered~=notification or not offered_names or not offered_names[index] then return false end
        attempted[notification]=true
        local name=offered_names[index];local count,stacks=amounts(current.buffs,name)
        if offered.is_buff_family==true then
            first31={status="FIRST_CHOICE_USER_SELECTED",family=name,effect="UNOBSERVED",
                origin=random and "NATIVE_TIMER_SELECTION" or "USER_NATIVE_SELECTION"}
            current.first_choice31=copy(first31)
            note(first31.status,first31.origin,last_t)
        end
        local public={status="CHOICE_REQUESTED",name=name,index=index,t=last_t,time_domain="main",generation=last_generation,
            owner=random and "NATIVE_TIMER" or "USER",effect="UNOBSERVED",server_confirmation="UNKNOWN",
            receipt_before31=current.reward_receipts31 and current.reward_receipts31[name] or 0}
        pending={name=name,count=count,stacks=stacks,deadline=last_t+20,family=offered.is_buff_family==true,
            previous_family=current.family,public=public,offer=offered,key=offered_key,
            receipt_before=current.reward_receipts31 and current.reward_receipts31[name] or 0}
        current.choice=copy(public)
        note("MANUAL_CHOICE_OBSERVED",name,last_t)
        return true
    end
    function self:adaptation31(expected_unit,expected_now)
        local revision,reason=self:planner_revision(expected_unit,expected_now)
        if not revision then return nil,reason end
        return {active=true,unit=unit_id,observed_at=current.t,time_domain="main",epoch=last_generation,revision=revision,
            class=current.class,family=current.family,build=copy(current.build31 or {}),objectives=copy(current.objectives31 or {}),
            charge_loops=copy(current.charge_loops31 or {}),value_contract="NATIVE_OWNERS_APPLY_MODIFIERS_ONCE"},"NATIVE_ADAPTATION_CONTEXT"
    end
    function self:snapshot() return copy(current) end
    function self:events() return copy(events) end
    function self:planner_revision(expected_unit,expected_now)
        -- Read-only: never starts a scan or changes input, rewards or stats.
        if current.mode~="survival" or not ports.enabled() then return nil,"NOT_MORTIS" end
        local mode,game=ports.mode()
        if mode~="survival" or game~=game_id then return nil,"NATIVE_CONTEXT_CHANGED" end
        local p=ports.player()
        if not expected_unit or expected_unit~=unit_id or not p or p.unit~=unit_id then
            return nil,"PLAYER_CHANGED"
        end
        if type(ports.identity31)=="function" then
            local manager,character=ports.identity31(game,p)
            if manager~=manager31 or character~=character31 then return nil,"NATIVE_IDENTITY_CHANGED" end
        end
        local now,generation=clock()
        if not now or generation~=last_generation or not last_t or now<last_t then
            return nil,"CLOCK_OR_GENERATION_CHANGED"
        end
        if not finite(expected_now) or not finite(current.t) or expected_now<current.t or expected_now>now
            or now-current.t>.50 or expected_now-current.t>.50 then return nil,"CONTEXT_NOT_CURRENT" end
        if not current.planner_revision30 then return nil,current.planner_revision_reason30 or "NATIVE_CONTEXT_INCOMPLETE" end
        return current.planner_revision30,"NATIVE_EFFECTIVE_CONTEXT"
    end
    return self
end
return M
