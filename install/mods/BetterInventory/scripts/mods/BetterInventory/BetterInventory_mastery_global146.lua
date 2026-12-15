-- OFFLINE60: shared, read-only account progression frontier. One canonical
-- physical weapon per owner/Mk; native Mastery tracks are account-scoped.
local M={}
local POWER_CAPS={100,200,300,400,500}
local function nonnegative(v)
    local n=tonumber(v)
    return n and n==n and n~=math.huge and n~=-math.huge and n>=0 and n or nil
end
local function stage_rank(stage)
    for i,cap in ipairs(POWER_CAPS) do if stage=='POWER_'..cap then return i end end
    if stage=='MASTERY_LEVEL_20' then return 6 end
    if stage=='COMPLETE' then return 7 end
    return 0
end
local function verified_levels(mastery)
    if type(mastery)~='table' or type(mastery.milestones)~='table'
        or type(mastery.claimed_level)~='number' or mastery.claimed_level < -1
        or mastery.claimed_level~=math.floor(mastery.claimed_level) then
        return nil,'native_mastery_level_unavailable'
    end
    local xp,level=nonnegative(mastery.current_xp),nonnegative(mastery.mastery_level)
    if xp==nil or level==nil then return nil,'native_mastery_xp_unavailable' end
    local ok,Items=pcall(require,'scripts/utilities/items')
    if not ok or type(Items.get_expertise_multiplier)~='function' then return nil,'native_default_cap_unverified' end
    local good,multiplier=pcall(Items.get_expertise_multiplier)
    if not good or not nonnegative(multiplier) or multiplier<=0 then return nil,'native_default_cap_unverified' end
    local cap,rewards,target20=10*multiplier,{},nil
    local previous=-1
    for idx,milestone in ipairs(mastery.milestones) do
        if type(milestone)~='table' then return nil,'milestone_unverified' end
        local threshold=nonnegative(milestone.xpLimit or milestone.xp_limit)
        local lvl=nonnegative(milestone.level)
        if threshold==nil or lvl~=idx or threshold<previous then return nil,'milestone_xp_unverified' end
        previous=threshold
        if lvl==20 then target20=threshold end
        for _,reward in pairs(type(milestone.rewards)=='table' and milestone.rewards or {}) do
            if type(reward)=='table' and reward.type=='expertise_point' then
                local value=nonnegative(reward.presentation_data and reward.presentation_data.value)
                local native=type(reward.data)=='table' and reward.data.expertise_cap
                if type(native)~='number' or not nonnegative(native) or native<=0
                    or value==nil or value~=native*multiplier then return nil,'native_expertise_reward_unverified' end
                rewards[#rewards+1]={cap=value,level=lvl,xp=threshold}
                if mastery.claimed_level+1>=lvl then cap=math.max(cap,value) end
            end
        end
    end
    if #rewards==0 or target20==nil then return nil,'native_mastery_curve_incomplete' end
    local native_ok,Native=pcall(require,'scripts/utilities/mastery')
    if not native_ok or type(Native.get_current_expertise_cap)~='function' then return nil,'native_cap_unavailable' end
    local cap_ok,native_cap=pcall(Native.get_current_expertise_cap,mastery)
    if not cap_ok or native_cap~=cap then return nil,'native_cap_disagreement' end
    return {cap=cap,xp=xp,level=level,rewards=rewards,xp20=target20,claimed_level=mastery.claimed_level},'verified'
end
function M.claim_pending63(mastery)
    if type(mastery)~='table' or type(mastery.current_xp)~='number' or type(mastery.claimed_level)~='number' then return nil,'native_claim_data_unavailable63' end
    local ok,Native=pcall(require,'scripts/utilities/mastery')
    if not ok then return nil,'native_claim_rules_unavailable63' end
    local good,first,last=pcall(Native.get_levels_to_claim,mastery,mastery.current_xp)
    if not good or type(first)~='number' or type(last)~='number' or first<0 then return nil,'native_claim_range_unavailable63' end
    if first<=last then return {kind='tier',index=first} end
    local read,rewards=pcall(Native.get_unclaimed_rewards,mastery)
    if not read or type(rewards)~='table' then return nil,'native_reward_state_unavailable63' end
    local choices={}
    for index,ids in pairs(rewards) do
        if type(index)~='number' or index<0 or index>mastery.claimed_level or type(ids)~='table' then return nil,'native_reward_identity_unavailable63' end
        for _,id in ipairs(ids) do
            if type(id)~='string' or id=='' then return nil,'native_reward_identity_unavailable63' end
            choices[#choices+1]={kind='reward',index=index,reward=id}
        end
    end
    table.sort(choices,function(a,b)if a.index~=b.index then return a.index<b.index end;return a.reward<b.reward end)
    return choices[1]
end
function M.claim_confirmed63(mastery,intent)
    if type(mastery)~='table' or type(mastery.claimed_level)~='number' or type(intent)~='table' or type(intent.index)~='number' then return false end
    if mastery.claimed_level<intent.index then return false end
    if intent.kind==nil or intent.kind=='tier' then return true end
    local m=mastery.milestones and mastery.milestones[intent.index+1]
    local r=m and m.rewards and m.rewards[intent.reward]
    return intent.kind=='reward' and type(r)=='table' and r.claimed==true
end
function M.analyze(mastery,target)
    local state,why=verified_levels(mastery)
    if not state then return nil,why end
    if target==nil then
        for _,cap in ipairs(POWER_CAPS) do if state.cap<cap then target=cap;break end end
        target=target or 'MASTERY_LEVEL_20'
    end
    local step={stage=type(target)=='number' and 'POWER_'..target or target,
        required_cap=type(target)=='number' and target or nil,current_cap=state.cap,
        current_xp=state.xp,current_level=state.level,claimed_level=state.claimed_level,missing_xp=0}
    local pending,claim_reason=M.claim_pending63(mastery)
    if claim_reason then return nil,claim_reason end
    if pending then
        step.status='AWAIT_NATIVE_CLAIM';step.reason='earned_native_claim_before_spend63';step.claim63=pending
        return step,'verified'
    end
    local milestone
    if type(target)=='number' then
        if state.cap>=target then step.status='CAP_READY';step.reason='native_cap_confirmed';return step end
        for _,reward in ipairs(state.rewards) do
            if reward.cap>=target and (not milestone or reward.level<milestone.level) then milestone=reward end
        end
    elseif target=='MASTERY_LEVEL_20' then
        if state.level>=20 and state.claimed_level>=19 then
            step.stage='COMPLETE';step.status='COMPLETE';step.reason='native_level20_claimed';return step
        end
        milestone={level=20,xp=state.xp20}
    end
    if not milestone then step.status='DEFERRED';step.reason='native_milestone_unavailable';return step end
    step.milestone_level=milestone.level;step.target_xp=milestone.xp
    step.missing_xp=math.max(0,milestone.xp-state.xp)
    step.status=step.missing_xp>0 and 'NEEDS_XP' or 'DEFERRED'
    step.reason=step.missing_xp>0 and 'native_milestone_xp' or 'native_milestone_reached_but_cap_not_confirmed63'
    return step,'verified'
end
function M.reserve_policy(step)
    if type(step)~='table' then return nil end
    if step.stage=='MASTERY_LEVEL_20' then return 'RESERVE_STANDARD' end
    if type(step.required_cap)=='number' then return 'RESERVE_MASTERY_POWER_CAP' end
end
-- Snapshot is supplied by the existing Weapon107 native inventory owner.
-- Never spend for a synthetic/unowned family or advance on unknown coverage.
function M.coverage_summary66(state)
    local out={}
    for key,value in pairs(state and state.coverage66 or {}) do out[#out+1]=key..':'..tostring(value) end
    table.sort(out)
    local detail={}
    for _,row in ipairs(state and state.coverage_details66 or {}) do
        detail[#detail+1]=row.kind..':'..row.reason..':owner='..tostring(row.owner or '?')..':family='..tostring(row.family or '?')
    end
    local reasons={}
    for key,count in pairs(state and state.mastery_reasons96 or {}) do
        reasons[#reasons+1]=tostring(key)..':'..tostring(count)
    end
    table.sort(reasons)
    local families=state and state.mastery_missing100 or {}
    return #out>0 and table.concat(out,',')..' details='..table.concat(detail,'|')
        ..(#reasons>0 and ' mastery_reasons97='..table.concat(reasons,',') or '')
        ..(#families>0 and ' mastery_families100='..table.concat(families,',') or '') or 'SNAPSHOT_UNAVAILABLE'
end
-- Earned rewards do not spend XP, Dockets or material and cannot advance
-- the paid frontier. Qualify through exact native track rules, then the
-- existing strict claim owner reads the authoritative track again.
function M.earned_claims66(tracks)
    local out={}
    for pattern,mastery in pairs(type(tracks)=='table' and tracks or {}) do
        if type(pattern)=='string' then
            local state=M.analyze(mastery,100)
            if state and state.status=='AWAIT_NATIVE_CLAIM' then out[#out+1]={pattern=pattern,claim=state.claim63} end
        end
    end
    table.sort(out,function(a,b)return a.pattern<b.pattern end)
    return out
end
-- Incomplete account coverage is not a paid keeper veto. Reuse the native
-- milestone order inside each known family and service the earliest actionable
-- power wave. This projection does not declare any global wave complete or
-- authorize a joint migration/fodder plan. The native port rechecks the exact
-- current Mk, competing capacity, participants and actual wallet debit.
function M.power100_scope67(tracks,state,current_character)
    if type(tracks)~='table' or type(state)~='table' or type(state.canonical_ids60)~='table'
        or type(state.coverage66)~='table' or state.coverage66.PROGRESSION_LINKS~=0 then return nil end
    local groups={}
    for _,e in ipairs(state.all or {}) do
        local pattern=e.item and e.item.parent_pattern
        if state.canonical_ids60[e.gear_id] and type(pattern)=='string' then
            groups[pattern]=groups[pattern] or {};groups[pattern][#groups[pattern]+1]=e
        end
    end
    local target,power,waves=nil,{},{}
    for pattern,entries in pairs(groups) do
        for _,wave in ipairs(POWER_CAPS) do
            local step=M.analyze(tracks[pattern],wave)
            if not step or step.status~='CAP_READY' then break end
            local pending=false
            local qualified={}
            for _,e in ipairs(entries) do
                if not nonnegative(e.power) or not nonnegative(e.rarity) then pending=true
                elseif e.power<wave or wave>=400 and e.rarity<5 then
                    pending=true
                    local safe=e.strict_godroll==true and e.presets_verified==true
                        and tostring(e.character_id)==tostring(current_character) and not e.pending_replacement
                        and not e.locked and not e.linked_reserved72 and e.native_item61 and e.native_item61.raw98
                    for _,other in ipairs(entries) do
                        if other.pending_replacement and other.character_id==e.character_id and other.template==e.template then safe=false;break end
                    end
                    for _,link in pairs(state.progression_links61 or {}) do
                        if type(link)~='table' or link.old==e.gear_id or link.new==e.gear_id
                            or link.pattern==pattern and tostring(link.owner)==tostring(e.character_id) then safe=false;break end
                    end
                    if safe then qualified[#qualified+1]=e end
                end
            end
            if pending then
                if #qualified>0 then
                    target=not target and wave or math.min(target,wave)
                    for _,e in ipairs(qualified) do power[#power+1]=e;waves[e.gear_id]=wave end
                end
                break -- never advance this family's unfinished native wave
            end
        end
    end
    if not target then return nil end
    table.sort(power,function(a,b)
        if waves[a.gear_id]~=waves[b.gear_id] then return waves[a.gear_id]<waves[b.gear_id] end
        if a.power~=b.power then return a.power<b.power end
        return a.gear_id<b.gear_id
    end)
    return {current_stage='POWER_'..target,target=target,power=power,waves=waves,candidates={},claims={},deferred={},
        total=#power,complete=0,partial67=true,coverage='COMPONENT_ACTIONABLE_POWER'}
end
function M.required_families96(state)
    local required={}
    if type(state)~='table' or type(state.canonical_ids60)~='table' then return required end
    -- Identical canonical family universe to plan(). This is a read-only
    -- lookup, not an economic identity override. Exact track mapping and
    -- full physical qualification remain required before any mutation.
    for _,entry in ipairs(state.all or {}) do
        if state.canonical_ids60[entry.gear_id] then
            local pattern=entry.item and entry.item.parent_pattern
            if type(pattern)=='string' and pattern~='' then required[pattern]=true end
        end
    end
    return required
end
function M.plan(tracks,entries,needed,state,current_character,scope67,reasons100)
    local pair=type(scope67)=='table' and scope67 or nil
    if pair then
        local old=state and state.by_id and state.by_id[pair.old]
        local new=state and state.by_id and state.by_id[pair.new]
        if not old or not new or pair.old==pair.new or pair.owner~=current_character
            or old.character_id~=pair.owner or new.character_id~=pair.owner
            or not old.item or not new.item or old.item.parent_pattern~=pair.pattern
            or new.item.parent_pattern~=pair.pattern or old.template~=new.template
            or not new.strict_godroll or not state.canonical_ids60 or not state.canonical_ids60[pair.new]
            or state.canonical_ids60[pair.old] then return nil,'SELECTED_MIGRATION_PAIR_CHANGED' end
    end
    local function incomplete(why)
        if scope67=='POWER_ONLY67' then
            local partial=M.power100_scope67(tracks,state,current_character)
            if partial then return partial,'qualified_component_power' end
        end
        return nil,why
    end
    if type(state)=='table' and type(state.coverage66)=='table' then
        local missing,seen,reasons,families=0,{},{},{}
        for _,entry in ipairs(state.all or {}) do
            if state.canonical_ids60 and state.canonical_ids60[entry.gear_id] and (not pair or entry.item and entry.item.parent_pattern==pair.pattern) then
                local pattern=entry.item and entry.item.parent_pattern
                if type(pattern)~='string' then missing=missing+1
                elseif not seen[pattern] then
                    seen[pattern]=true
                    local qualified,reason
                    if type(tracks)=='table' and tracks[pattern] then qualified,reason=M.analyze(tracks[pattern],100) end
                    if not qualified then
                        missing=missing+1
                        local key=reason or type(reasons100)=='table' and reasons100[pattern] or 'TRACK_NOT_OBSERVED96'
                        reasons[key]=(reasons[key] or 0)+1
                        if #families<12 then families[#families+1]=pattern..':'..key end
                    end
                end
            end
        end
        state.coverage66.NATIVE_MASTERY_TRACKS=missing
        state.mastery_reasons96=reasons
        table.sort(families);state.mastery_missing100=families
        if missing>0 then return incomplete('CANONICAL_MASTERY_TRACK_UNVERIFIED') end
    end
    if type(tracks)~='table' or type(state)~='table' or type(state.canonical_ids60)~='table' then
        return incomplete('GLOBAL_SCAN_COVERAGE_INCOMPLETE')
    end
    local proof=state.proof119
    if proof then
        if proof.hold or proof.owner~=current_character then return incomplete(proof.hold or 'ASSIGNMENT_OWNER119') end
        for id,who in pairs(proof.weapons) do
            local e=state.by_id[id]
            if not e or not e.shared119 or e.character_id~=who or not e.strict_godroll or not state.canonical_ids60[id] then
                return incomplete('SHARED_KEEPER_AMBIGUOUS119')
            end
        end
    end
    local partial68=state.scan_complete60~=true
    if partial68 and not pair then
        local c=state.coverage66
        if scope67~='POWER_ONLY67' or type(c)~='table' then return incomplete('GLOBAL_SCAN_COVERAGE_INCOMPLETE') end
        for _,kind in ipairs({'ROSTER','GEAR_PAGINATION','GEAR_IDENTITY','CANONICAL_ASSIGNMENTS','PROGRESSION_LINKS','PENDING_MUTATIONS','NATIVE_MASTERY_TRACKS'}) do
            if c[kind]~=0 then return incomplete('GLOBAL_SCAN_COVERAGE_INCOMPLETE') end
        end
        local seen={}
        for _,e in ipairs(state.all or {}) do
            if e.strict_godroll then
                local key=tostring(e.character_id)..'\0'..tostring(e.item.parent_pattern)..'\0'..tostring(e.template)
                if seen[key] and (not seen[key].presets_verified or not e.presets_verified) then
                    return incomplete('CANONICAL_REFERENCE_AMBIGUITY68')
                end
                seen[key]=e
            end
        end
    end
    local groups={}
    for _,entry in ipairs(state.all or {}) do
        if state.canonical_ids60[entry.gear_id] and (not pair or entry.item and entry.item.parent_pattern==pair.pattern) then
            local pattern=entry.item and entry.item.parent_pattern
            if type(pattern)~='string' or not nonnegative(entry.power) or not nonnegative(entry.rarity)
                or type(tracks[pattern])~='table' then return nil,'CANONICAL_MASTERY_TRACK_UNVERIFIED' end
            local g=groups[pattern] or {entries={}};groups[pattern]=g;g.entries[#g.entries+1]=entry
            if not g.entry or tostring(entry.character_id)==tostring(current_character)
                and tostring(g.entry.character_id)~=tostring(current_character) then g.entry=entry end
        end
    end
    local total=0
    for _ in pairs(groups) do total=total+1 end
    if total==0 then return nil,'NO_VERIFIED_CANONICAL_WEAPONS' end
    local function wave(target)
        local plan={proof119=proof,current_stage=type(target)=='number' and 'POWER_'..target or target,
            target=target,candidates={},deferred={},power={},claims={},complete=0,total=total,coverage=pair and 'SELECTED_FAMILY_COMPONENT' or 'OWNED_CANONICAL_VERIFIED'}
        for pattern,g in pairs(groups) do
            local step,why=M.analyze(tracks[pattern],target)
            if not step then return nil,why end
            step.pattern=pattern;step.entry=g.entry;step.entries=g.entries;step.policy=M.reserve_policy(step)
            step.priority=type(needed)=='function' and needed(g.entry)==true or g.entry.equipped==true
            if step.status=='NEEDS_XP' then plan.candidates[#plan.candidates+1]=step
            elseif step.status=='AWAIT_NATIVE_CLAIM' then plan.claims[#plan.claims+1]=step
            elseif step.status=='DEFERRED' then plan.deferred[#plan.deferred+1]=step end
            local pending_power=false
            if type(target)=='number' then
                for _,entry in ipairs(g.entries) do
                    if entry.power<target or target>=400 and entry.rarity<5 then
                        plan.power[#plan.power+1]=entry;pending_power=true
                    end
                end
            end
            if (step.status=='CAP_READY' or step.status=='COMPLETE') and not pending_power then plan.complete=plan.complete+1 end
        end
        local function by_pattern(a,b)return a.pattern<b.pattern end
        table.sort(plan.candidates,by_pattern);table.sort(plan.claims,by_pattern);table.sort(plan.deferred,by_pattern)
        return plan
    end
    if proof and proof.scoped_family121 then
        -- Only free owned XP is selected from this component by select_free119.
        -- Do not advance or report a global paid wave from a partial inventory.
        for pattern in pairs(groups) do if pattern~=proof.scoped_family121 then return nil,'COMPONENT_SCOPE_CHANGED119' end end
        return wave('MASTERY_LEVEL_20')
    end
    for _,target in ipairs(POWER_CAPS) do
        local plan,why=wave(target)
        if not plan then return nil,why end
        if plan.complete<total then
            if scope67~='POWER_ONLY67' then return plan,'verified' end
            local qualified={}
            for _,e in ipairs(plan.power) do
                local pattern=e.item.parent_pattern
                local step=M.analyze(tracks[pattern],target)
                local safe=e.strict_godroll and e.presets_verified and not e.locked and not e.pending_replacement
                    and tostring(e.character_id)==tostring(current_character) and step and step.status=='CAP_READY'
                for _,link in pairs(state.progression_links61 or {}) do
                    if type(link)~='table' or link.old==e.gear_id or link.new==e.gear_id
                        or link.pattern==pattern and tostring(link.owner)==tostring(e.character_id) then safe=false;break end
                end
                if safe then qualified[#qualified+1]=e end
            end
            if #qualified==0 then return incomplete('NO_EXACT_CURRENT_WAVE_KEEPER68') end
            return {current_stage=plan.current_stage,target=target,power=qualified,candidates={},claims={},deferred={},
                total=plan.total,complete=plan.complete,partial67=true,coverage='PARTIAL_PROVED_CURRENT_WAVE_POWER_ONLY68'},'qualified_current_wave_only68'
        end
    end
    if scope67=='POWER_ONLY67' then return incomplete('PARTIAL_SCOPE_NO_MASTERY_SPEND68') end
    local plan,why=wave('MASTERY_LEVEL_20')
    if plan and plan.complete==total then
        if pair then return nil,'SELECTED_FAMILY_MASTERY_COMPLETE' end
        plan.current_stage='COMPLETE'
    end
    return plan,why or 'verified'
end
function M.owned_priority60(plan,state,rules,estimate_xp,qualify,Economy,wallet,reserve,mark_jobs,owner_wallets62)
    if state.proof119 and (plan.proof119~=state.proof119 or plan.proof119.hold) then
        return nil,nil,'ASSIGNMENT_CHANGED119'
    end
    local targets,keepers,by_pattern,donors={},{},{},{}
    local unknown=mark_jobs~=nil and mark_jobs._coverage_unknown69==true
    local all_by_id={}
    for _,entry in ipairs(state.all or {}) do all_by_id[entry.gear_id]=entry end
    for _,row in ipairs(plan.candidates) do targets[row.pattern]=row end
    local reserved71={}
    for old,link in pairs(state.progression_links61 or {}) do
        reserved71[old]=link;reserved71[link.new]=link
        if link.acquired then reserved71[link.acquired]=link end
        if link.linked72 then
            for _,step in ipairs(link.linked72.steps) do reserved71[step.id]=link end
            for _,w in ipairs(link.linked72.fallbacks80 or {}) do reserved71[w.id]=link end
        end
    end
    for _,e in ipairs(state.all or {}) do
        if state.canonical_ids60[e.gear_id] then keepers[e.character_id.."\0"..tostring(e.template)]=e end
    end
    for _,e in ipairs(state.all or {}) do
        local row=targets[e.item and e.item.parent_pattern]
        if row and reserved71[e.gear_id] and reserved71[e.gear_id].old~=e.gear_id then
            -- Purchased keepers are never independent surplus or generic Mk work.
            if not state.canonical_ids60[e.gear_id] and not reserved71[e.gear_id].linked72 then unknown=true end
        elseif row and mark_jobs and mark_jobs[e.gear_id] and not reserved71[e.gear_id] and not e.locked and not e.pending_replacement then
            e.mark_job61=mark_jobs[e.gear_id];donors[#donors+1]=e
        elseif row and not state.canonical_ids60[e.gear_id] then
            local keeper=keepers[e.character_id.."\0"..tostring(e.template)]
            local xp=estimate_xp(rules,e.power,true)
            local link=state.progression_links61 and state.progression_links61[e.gear_id]
            local scoped=keeper and link and link.new==keeper.gear_id and link.owner==e.character_id
                and link.pattern==row.pattern and link.template==e.template and e.ordinary60 and keeper.power>e.power
            if link and (not keeper or keeper.gear_id~=link.new or link.owner~=e.character_id
                or link.pattern~=row.pattern or link.template~=e.template) then
                unknown=true
            elseif keeper and reserved71[keeper.gear_id] and reserved71[keeper.gear_id]~=link then
                unknown=true
            elseif e.locked or e.pending_replacement then
                -- Locked or pending gear is not an executable owned candidate.
                if e.pending_replacement then unknown=true end
            elseif xp and xp>0 then
                if e.donor or e.projected_godroll then
                    -- No actual selected assignment: not an executable donor.
                    -- Preserve possible donor protection in the retirement owner.
                elseif keeper and (e.strict_godroll or e.alternative_godroll or e.ordinary60 and (keeper.power>=300 or scoped)) then
                    if not ((e.strict_godroll or e.alternative_godroll) and e.power>=500 and xp>row.missing_xp) then
                        local q,why
                        if qualify then q,why=qualify(e,keeper,row,rules,xp) end
                        if q then
                            if owner_wallets62 and type(owner_wallets62[e.character_id])~='table' then unknown=true end
                            q.entry61=e;q.keeper61=keeper;q.expected_xp=xp;q.economic_verified=true
                            q.offer={offer_id=e.gear_id};q.owner60=e.character_id;q.source_kind='owned61'
                            local rows=by_pattern[row.pattern] or {};by_pattern[row.pattern]=rows;rows[#rows+1]=q
                        elseif why~='INELIGIBLE' then unknown=true end
                    end
                end
            end
        end
    end
    if qualify and Economy then
        local quotes={}
        for pattern,rows in pairs(by_pattern) do
            table.sort(rows,function(a,b)return a.entry61.gear_id<b.entry61.gear_id end)
            quotes[pattern]=Economy.decide_patience(rows,nil,{required_xp=targets[pattern].missing_xp,wallet=wallet,reserve=reserve,owner_wallets62=owner_wallets62})
        end
        for _,step in ipairs(M.sort_economic(plan.candidates,quotes)) do
            local q=quotes[step.pattern]
            if q and state.proof119 and (unknown or q.entry61.shared119 or q.keeper61.shared119) then
                return nil,nil,'PRIORITY_OR_PARTICIPANT_UNPROVEN119'
            end
            if q then return q.entry61,1,'owned_useful_surplus_selected61',q end
        end
    end
    local donor_quotes={}
    if qualify and Economy then
        for _,e in ipairs(donors) do
            local job=e.mark_job61;local row=targets[e.item.parent_pattern];local rows={}
            local complete=true
            for _,id in ipairs(job.released65 or {}) do
                local old=all_by_id[id]
                if old and old.character_id==e.character_id and old.template==job.template and not old.locked and not old.pending_replacement
                    and not old.donor and not old.projected_godroll and not state.canonical_ids60[id]
                    and (old.ordinary60 and e.power>=300 or old.strict_godroll or old.alternative_godroll) then
                    local xp=estimate_xp(rules,old.power,true)
                    if xp and xp>0 and not ((old.strict_godroll or old.alternative_godroll) and old.power>=500 and xp>row.missing_xp) then
                        local q,why=qualify(old,e,row,rules,xp)
                        if q then
                            q.entry61=old;q.keeper61=e;q.expected_xp=xp;q.economic_verified=true
                            q.offer={offer_id=id};q.owner60=old.character_id;q.source_kind='owned61';rows[#rows+1]=q
                        elseif why~='INELIGIBLE' then complete=false end
                    end
                end
            end
            if complete and #rows>0 then
                donor_quotes[e.gear_id]=Economy.decide_patience(rows,nil,{required_xp=row.missing_xp,wallet=wallet,reserve=reserve,owner_wallets62=owner_wallets62})
            end
        end
    end
    table.sort(donors,function(a,b)
        local qa,qb=donor_quotes[a.gear_id],donor_quotes[b.gear_id]
        if (qa~=nil)~=(qb~=nil) then return qa~=nil end
        if qa and qb then
            if qa.plan_complete60~=qb.plan_complete60 then return qa.plan_complete60==true end
            if qa.plan_complete60~=true then
                local ax=(qa.plan_xp60 or 0)/math.max(1,targets[a.item.parent_pattern].missing_xp)
                local bx=(qb.plan_xp60 or 0)/math.max(1,targets[b.item.parent_pattern].missing_xp)
                if ax~=bx then return ax>bx end
            end
            local ac,bc=qa.milestone_cost60,qb.milestone_cost60
            if ac and bc then for _,k in ipairs({'credits','marks','plasteel','diamantine','waste','count'}) do
                if ac[k]~=bc[k] and type(ac[k])=='number' and type(bc[k])=='number' then return ac[k]<bc[k] end
            end end
        end
        local aj,bj=a.mark_job61,b.mark_job61
        local ac,bc=aj.completion65,bj.completion65
        if ac and bc then for _,k in ipairs({'credits','marks','plasteel','diamantine'}) do
            if ac[k]~=bc[k] and type(ac[k])=='number' and type(bc[k])=='number' then return ac[k]<bc[k] end
        end end
        if aj.coverage65~=bj.coverage65 then return aj.coverage65>bj.coverage65 end
        if a.item.parent_pattern~=b.item.parent_pattern then return a.item.parent_pattern<b.item.parent_pattern end
        return a.gear_id<b.gear_id
    end)
    if donors[1] and mark_jobs~=nil then return donors[1],2,'owned_mark_assignment_requires_reconciliation60' end
    if unknown then return nil,nil,'OWNED_QUALIFICATION_INCOMPLETE61' end
    if mark_jobs==nil then return nil,nil,'MARK_ASSIGNMENT_COVERAGE_UNKNOWN61' end
end
function M.sort_economic(candidates,quotes)
    local result={}
    for _,step in ipairs(candidates or {}) do result[#result+1]=step end
    table.sort(result,function(a,b)
        local ra,rb=stage_rank(a.stage),stage_rank(b.stage)
        if ra~=rb then return ra<rb end
        local qa,qb=quotes and quotes[a.pattern],quotes and quotes[b.pattern]
        local ca,cb=qa and qa.milestone_cost60,qb and qb.milestone_cost60
        if (ca~=nil)~=(cb~=nil) then return ca~=nil end
        if ca and cb then
            if qa.plan_complete60~=qb.plan_complete60 then return qa.plan_complete60==true end
            if qa.plan_complete60~=true and qb.plan_complete60~=true then
                local af=(qa.plan_xp60 or 0)/math.max(1,a.missing_xp)
                local bf=(qb.plan_xp60 or 0)/math.max(1,b.missing_xp)
                if af~=bf then return af>bf end
            end
            for _,k in ipairs({'credits','marks','plasteel','diamantine','waste','count'}) do
                local av,bv=ca[k] or 0,cb[k] or 0
                if av~=bv then return av<bv end
            end
        end
        if a.priority~=b.priority then return a.priority end
        return a.pattern<b.pattern
    end)
    return result
end
M._test={verified_levels=verified_levels,stage_rank=stage_rank}
return M
