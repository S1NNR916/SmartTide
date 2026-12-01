-- HOTFIX22: bridges existing native observers to bounded live corrections.
-- No hook owner, input, RPC, new damage calculation or disk writer here.
local M={}
local function finite(x) return type(x)=='number' and x==x and x~=math.huge and x~=-math.huge end
local function shallow(t) local r={};for k,v in pairs(t or {}) do r[k]=v end;return r end
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
function M.install(core)
    if core._smart_outcomes22 then return core._smart_outcomes22 end
    local Model=core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartOutcomeModel')
    local C=core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartOutcomeContext')
    local function now() return C.call(Managers and Managers.time,'time','main') or 0 end
    local model=Model.new(core,{now=now})
    local api={model=model,context=C}
    local mission,serial=nil,0
    local swings={};local last_clock=0;local snapshot_cache={}
    local function enabled() return C.call(core,'get','outcome_learning22')~=false end
    local function applying() return enabled() and C.call(core,'get','outcome_apply22')~=false end
    local function alive(u)
        local h=C.ext(u,'health_system');local v=C.call(h,'is_alive')
        if type(v)=='boolean' then return v end
        local a=rawget(_G,'ALIVE');local b=rawget(_G,'HEALTH_ALIVE')
        return u and not (a and a[u]==false) and b and b[u]==true or false
    end
    function api:active() return mission~=nil and enabled() end
    local function local_player()
        if core.smart_api and core.smart_api.forecast_local_player then return core.smart_api:forecast_local_player() end
        return C.call(Managers and Managers.player,'local_player_safe',1)
    end
    function api:snapshot(slot,unit,fresh)
        local t=now();local entry=snapshot_cache[slot]
        local we=C.ext(unit,'weapon_system');local w=we and we._weapons and we._weapons[slot]
        if not w then return nil,nil end
        if not fresh and entry and t>=entry.t and t-entry.t<.08 and entry.weapon==w and entry.unit==unit then
            return entry.id,entry.buffs
        end
        local player=local_player()
        if not player or player.player_unit~=unit then return nil,nil end
        local id,buffs=C.identity(w,C.call(player,'profile')),C.buffs(unit)
        snapshot_cache[slot]={t=t,id=id,buffs=buffs,weapon=w,unit=unit}
        return id,buffs
    end
    local function local_unit()
        local p=local_player()
        return p and p.player_unit
    end
    function api:begin(meta)
        mission=shallow(meta);swings={};snapshot_cache={};last_clock=now();model.begin(meta.id)
    end
    function api:apply_melee(ctx,edge,powered,pred,capped_moments64)
        if not self:active() or not pred or not pred.exact or not finite(pred.native_body22) then return pred end
        local id,buffs=self:snapshot('slot_primary',local_unit())
        local context=C.melee(id,buffs,ctx,edge,powered,mission)
        if not context then return pred end
        local data={context=context,target=ctx.status.unit,template=ctx.template_name,action=edge.action_name,
            at=now(),body=pred.native_body22,head=pred.native_head22,weak=pred.native_weak22,
            weak_zone=pred.weak_zone22,prior=pred.camera_alignment,
            predicted_stacks=edge._sms_future_stacks19,predicted_charge=edge._sms_charge_level,
            predicted_powered=powered==true,requested_hold=edge._sms_charge_hold,
            health=ctx.target_health,base_primary=pred.primary,correction_applied=false}
        -- The model calls are synchronous; one settings snapshot per projection.
        local apply=applying()
        local body,br=model.estimate('melee_damage',C.zone(context,'torso'),data.body,apply)
        local head,hr,weak,wr
        if finite(data.head) and data.head>0 then head,hr=model.estimate('melee_damage',C.zone(context,'head'),data.head,apply) end
        if finite(data.weak) and data.weak>0 then weak,wr=model.estimate('melee_damage',C.zone(context,data.weak_zone),data.weak,apply) end
        local prob,pr=model.estimate('melee_contact',C.zone(context,'primary'),data.prior,apply)
        data.shadow={torso=br.candidate,head=hr and hr.candidate,weak=wr and wr.candidate,contact=pr.candidate}
        data.applied={torso=body,head=head,weak=weak,contact=prob}
        local primary=pred.primary
        local active_correction=apply and (br.applied or hr and hr.applied or wr and wr.applied or pr.applied)
        local ratio=1
        local variance_changed=false
        -- A raw-damage ratio is not a useful-HP ratio. Re-evaluate each
        -- calibrated zone at the same residual HP, then mix distributions
        -- if the existing combined +/-15% authority bound is reached.
        -- Cold/shadow, unknown prior and missing production math stay no-op.
        if active_correction and finite(primary) and primary>0 and finite(data.prior)
            and type(capped_moments64)=='function' then
            local target=ctx.targets and ctx.targets[1]
            local hp=target and tonumber(target.hp)
            if not finite(hp) then hp=tonumber(ctx.target_health) end
            if not finite(hp) then hp=nil end
            local ph=tonumber(pred.head_probability) or 0
            local pw=tonumber(pred.weak_probability22) or 0
            local candidate,variance=capped_moments64(body,head,weak,ph,pw,hp,prob or data.prior)
            local old_variance=pred.target_variance_next18 and pred.target_variance_next18[1]
            if finite(candidate) and candidate>=0 and finite(variance) and variance>=0 then
                local bounded=clamp(candidate,primary*.85,primary*1.15)
                local alpha=candidate==primary and 1 or clamp((bounded-primary)/(candidate-primary),0,1)
                if finite(old_variance) and old_variance>=0 then
                    -- Law of total variance for the bounded mixture. This
                    -- is a forecast, not a new measured contact or damage.
                    local delta=candidate-primary
                    local corrected_variance=(1-alpha)*old_variance+alpha*variance
                        +alpha*(1-alpha)*delta*delta
                    pred.target_variance_next18[1]=corrected_variance
                    variance_changed=math.abs(corrected_variance-old_variance)>1e-7
                end
                ratio=bounded/primary
                if bounded~=primary then
                    pred.expected=pred.expected-primary+bounded
                    pred.primary=bounded
                    if pred.target_damage then pred.target_damage[1]=bounded end
                end
            end
        elseif active_correction and finite(primary) and finite(data.prior)
            and type(capped_moments64)~='function' then
            -- Historical four-argument API for older external callers. The
            -- bundled planner supplies the canonical moment calculation above.
            local hp=finite(ctx.target_health) and ctx.target_health or math.huge
            local ph=tonumber(pred.head_probability) or 0;local pw=tonumber(pred.weak_probability22) or 0
            local mean=body*(1-ph-pw)+(head or data.body)*ph+(weak or data.body)*pw
            local base_mean=data.body*(1-ph-pw)+(data.head or data.body)*ph+(data.weak or data.body)*pw
            local original_raw=base_mean*data.prior
            ratio=clamp(original_raw>0 and mean*(prob or data.prior)/original_raw or 1,.85,1.15)
            if ratio~=1 then
                local bounded=math.min(hp,primary*ratio)
                pred.expected=pred.expected-primary+bounded;pred.primary=bounded
                if pred.target_damage then pred.target_damage[1]=bounded end
            end
        end
        data.correction_applied=math.abs(ratio-1)>1e-7 or variance_changed;data.factor=ratio
        pred._outcome22=data
        return pred
    end
    function api:arm_melee(ws,edge,plan)
        if not self:active() or not ws or not edge then return end
        local d=plan and plan.decision_engine
        local p=d and d.first_prediction;local e=p and p._outcome22
        if not e or e.action~=edge.action_name or e.template~=(ws.template_name or ws.template and ws.template.name) then model.note('melee_unmodeled_intent');return end
        if now()<e.at or now()-e.at>.35 or not alive(e.target) then model.note('melee_stale_prediction');return end
        local proposal=shallow(e)
        proposal.armed_at=now()
        proposal.mission=mission.id
        model.note('melee_intents')
        return proposal
    end
    function api:swing_begin(intent,action)
        local a=intent.outcome22
        local t=now()
        if not self:active() or not a or a.mission~=mission.id or a.action~=intent.action
            or intent.target~=a.target or not intent.event_id or intent.observed~=1
            or intent.input_source23~='melee_trigger' or t<a.armed_at or t-a.armed_at>.5 then return nil end
        local id,buffs=self:snapshot('slot_primary',action._player_unit,true)
        if id~=a.context.identity or buffs~=a.context.buffs or not alive(a.target) then
            model.note('melee_context_changed');return nil
        end
        if #swings>=96 then
            local old=table.remove(swings,1)
            old.finalized=true
            model.note('pending_limit_unknown')
        end
        serial=serial+1
        local normal,powered
        if type(action._damage_profile)=='function' then
            local valid,p1,p2=pcall(action._damage_profile,action,1)
            if valid then normal=p1 and p1.name;powered=p2 and p2.name or normal end
        end
        local s={normal_profile=normal,powered_profile=powered,id=tostring(serial),
            event_id=intent.event_id,mission=mission.id,target=a.target,proposal=a,
            started=t,contacts={},enemy_contacts=0,report_count=0,complete=false,
            -- Normal attacks do not need a powered charge certificate: older
            -- zero-stack metadata censored almost every real normal-damage sample.
            -- Powered attacks still require a live matching native charge.
            charge_verified=(not a.predicted_powered and (a.predicted_charge==nil or a.predicted_charge==0)
                and (a.predicted_stacks==nil or a.predicted_stacks==0))
                or (a.predicted_charge==nil and a.predicted_stacks==nil)}
        if a.predicted_powered and a.predicted_stacks~=nil then
            local e=core._last_charge_evidence19
            s.charge_verified=e and finite(e.at) and now()>=e.at and now()-e.at<.25 and
                finite(e.observed) and e.observed==a.predicted_stacks or false
        end
        swings[#swings+1]=s
        if a.correction_applied then model.note('melee_corrected_native_actions') end
        model.note('melee_native_actions');return s
    end
    function api:contact(s,victim,profile,target_index,zone,charge,powered)
        if not self:active() or not s or s.mission~=mission.id or s.complete or s.aborted
            or s.finalized or not victim then return end
        local p=s.contacts[victim]
        if not p then
            p={count=0}
            s.contacts[victim]=p
            local b
            if core.smart_api and core.smart_api.forecast_native then
                b=core.smart_api:forecast_native(victim,'unit_data_system','breed')
            else
                b=C.call(C.ext(victim,'unit_data_system'),'breed')
            end
            local kind=b and b.breed_type
            -- Mirrors the four native Breed.count_as_character enum values;
            -- this is reconciliation with the native counter, not a new damage classifier.
            p.native_character=kind=='minion' or kind=='player'
                or kind=='living_prop' or kind=='objective_prop'
            p.breed_known=kind~=nil
            p.live_count=0
        end
        local health=rawget(_G,'HEALTH_ALIVE')
        if not health or (health[victim] and not p.breed_known) then
            s.trace_unknown=true
        elseif p.native_character and health[victim] then
            p.live_count=p.live_count+1
            s.enemy_contacts=s.enemy_contacts+1
        end
        p.count=p.count+1
        p.target_index=target_index
        p.actual_charge=charge
        p.profile=profile
        if type(powered)=='boolean' then
            p.powered_verified=powered==s.proposal.predicted_powered
        elseif s.normal_profile and s.powered_profile and s.normal_profile~=s.powered_profile then
            p.powered_verified=profile==(s.proposal.predicted_powered and s.powered_profile or s.normal_profile)
            if p.powered_verified then model.note('melee_native_profile_power_proof32') end
        end
        p.zone=type(zone)=='string' and zone or nil
        if p.count>1 then p.multi=true end
    end
    function api:swing_end(s,hits,aborted)
        if not s or s.complete or s.finalized or not mission or s.mission~=mission.id then return end
        s.complete=not s.aborted and not aborted and finite(hits) and hits>=0
        s.aborted=not s.complete
        s.ended=now()
        s.trace_complete=s.complete and not s.trace_unknown and s.enemy_contacts==hits
        s.target_alive_end=alive(s.target)
    end
    function api:report(e,s,event_id)
        if not self:active() or not s or s.mission~=mission.id or s.complete or s.aborted
            or s.finalized or not event_id or s.event_id~=event_id or e.attack_type~='melee'
            or e.victim~=s.target or not finite(e.id) then return end
        local contact=s.contacts[e.victim]
        if not contact or contact.profile~=e.profile then return end
        if s.report and s.report.id==e.id then return end
        s.report_count=s.report_count+1
        if s.report_count==1 then
            s.report={id=e.id,result=e.result,damage=e.damage,useful=e.useful,overkill=e.overkill,
                critical=e.critical,weakspot=e.weakspot}
        else
            s.report=nil
            model.note('multiple_reports_censored')
        end
    end
    local function finalize(s)
        if s.finalized then return end;s.finalized=true
        if not enabled() then model.note('disabled_pending');return end
        local a=s.proposal;local contact=s.contacts[s.target]
        local live_contact=contact and contact.live_count>0
        if s.trace_complete and not s.aborted and (live_contact or (not contact and s.target_alive_end))
            and finite(a.prior) and a.prior>0 and a.prior<=1 then
            model.observe('melee_contact',C.zone(a.context,'primary'),a.prior,live_contact and 1 or 0,
                {mission=s.mission,id='M'..s.id,verified=true,proof='native_complete_target_contact',shadow=a.shadow.contact})
        else model.note('melee_contact_unknown') end
        local r=s.report
        local charge_ok=s.charge_verified or a.predicted_powered and a.predicted_stacks==nil and finite(a.predicted_charge)
            and contact and finite(contact.actual_charge) and math.abs(contact.actual_charge-a.predicted_charge)<.01
        if not s.complete or not contact or not live_contact or contact.multi or s.report_count~=1 or not r or
            not charge_ok or not contact.powered_verified or contact.profile~=(a.predicted_powered and s.powered_profile or s.normal_profile) or contact.target_index~=1 or r.result~='damaged' or r.critical~=false or not finite(r.damage) or r.damage<=0
            or not finite(r.useful) or r.useful<=0 or r.overkill~=0 or math.abs(r.damage-r.useful)>1e-5 then
            model.note('melee_damage_censored');return
        end
        local zone=contact.zone;local base,shadow
        if zone=='torso' then base=a.body;shadow=a.shadow.torso
        elseif zone=='head' then base=a.head;shadow=a.shadow.head
        elseif zone and zone==a.weak_zone then base=a.weak;shadow=a.shadow.weak end
        if not finite(base) or base<=0 then model.note('melee_zone_unmodeled');return end
        if zone=='head' and r.weakspot~=true or zone=='torso' and r.weakspot~=false then model.note('melee_zone_conflict');return end
        model.observe('melee_damage',C.zone(a.context,zone),base,r.useful,
            {mission=s.mission,id='M'..s.id,verified=true,proof='unique_nonlethal_same_zone_report',
                critical=false,lethal=false,same_zone=true,shadow=shadow})
    end
    function api:tick(force)
        local t=now()
        if t<last_clock then swings={};model.note('clock_reset_unknown') end;last_clock=t
        for i=#swings,1,-1 do local s=swings[i]
            if force or t-s.started>3.5 then
                if s.complete and s.ended and t-s.ended>=.15 then finalize(s) else model.note('sweep_incomplete_unknown') end
                table.remove(swings,i)
            end
        end
    end
    function api:ranged_context(ctx) return self:active() and C.ranged(ctx,mission) or nil end
    function api:ranged_estimate(ctx,raw)
        local c=self:ranged_context(ctx)
        if not c then return raw,nil end
        local value,info=model.estimate('ranged_damage',c,raw,applying())
        return value,{context=c,base=raw,shadow=info.candidate,applied=info.applied,mission=mission.id}
    end
    function api:shot_feedback(p)
        local e=p and p.feedback22;if not e or not self:active() or e.mission~=mission.id then return end
        if e.applied then model.note('ranged_corrected_native_shots') end
        local r=p.report_data22;local c=p.contacts[p.target]
        if p.damage_ambiguous22 or p.actual_charge22~=1 or e.context.charge22~=1 or e.context.damage_profile22~=p.profile or p.ctx.domain~='hitscan' or p.excluded or not p.complete or p.unknown or p.conflict or not c or
            c.blocked or c.contacts22~=1 or c.target_index22~=1 or c.charge22~=1 or not c.zones[p.ctx.zone] or not r or r.result~='damaged' or r.critical~=false
            or not finite(r.useful) or r.useful<=0 or r.overkill~=0 or not finite(r.damage) or math.abs(r.damage-r.useful)>1e-5 then
            model.note('ranged_damage_censored');return
        end
        -- A forecast token must describe this exact observed context, not a
        -- cached prediction from a different target/weapon/build/mode. The
        -- canonical report ID is necessary; time and matching damage are not proof.
        local current=C.ranged(p.ctx,mission)
        local token_key=Model.key('ranged_damage',e.context)
        if not token_key or token_key~=Model.key('ranged_damage',current)
            or p.native_started14615~=true or p.ctx.visible~=true or p.ctx.live~=true
            or r.shot_id~=p.id or r.victim~=p.target or r.attacker~=p.owner
            or r.profile~=p.profile or not finite(r.report_id) or r.report_id<=0
            or r.report_id~=math.floor(r.report_id) then
            model.note('ranged_context_or_identity_censored');return
        end
        local n=0;for _ in pairs(c.zones) do n=n+1 end
        if n~=1 then model.note('ranged_multi_zone_censored');return end
        local source=p.ctx.origin
        if not ((source=='auto_trigger' or source=='auto_legacy') and (p.ctx.phase=='trigger_verified' or p.ctx.phase=='settled')
            or source=='manual_assisted' and p.ctx.phase=='settled') then model.note('ranged_manual_unassisted_excluded');return end
        model.observe('ranged_damage',e.context,e.base,r.useful,{mission=e.mission,id='R'..p.id,
            verified=true,proof='unique_nonlethal_same_zone_report',critical=false,lethal=false,same_zone=true,shadow=e.shadow})
    end
    function api:finish()
        self:tick(true);local result=model.finish();mission=nil;swings={};snapshot_cache={};model.flush(true);return result
    end
    function api:summary() local s=model.summary();s.enabled=enabled();s.apply=applying();s.pending_swings=#swings
        s.coverage={melee='primary complete native contact + unique nonlethal same-zone report; ambiguous excluded',
            ranged='existing complete-shot hit chance plus nonlethal same-zone hitscan damage; no cadence change',
            defense='existing native block/hurt learner; no inferred successful dodge',
            abilities='existing execution reliability, not tactical success from weapon DPS',
            pet='existing native target ACK/damage, not weapon damage attribution',
            graphics='separate existing mission/FPS learner, no combat damage training'}
        return s
    end
    function api:export() local s=self:summary();s.model=model.export().model;return s end
    function api:flush(force) self:tick(false);return model.flush(force) end
    local learn=core.smart_learning
    if learn then
        local previous=learn.flush
        learn.flush=function(force) local r=previous and previous(force);api:flush(force);return r end
        local observe=learn.observe
        if observe then learn.observe=function(name,ctx,action,reward,proof)
            local r=observe(name,ctx,action,reward,proof)
            if r then model.feature(name,'evidence_'..tostring(proof)) end;return r
        end end
        for _,method in ipairs({'adjust','rank'}) do local old=learn[method]
            if old then learn[method]=function(name,ctx,action,base,bound)
                local r=old(name,ctx,action,base,bound)
                if finite(r) and finite(base) and math.abs(r-base)>1e-7 then model.feature(name,'existing_correction_used') end
                return r
            end end
        end
    end
    if type(core.command)=='function' then core:command('smartoutcome_status','Read-only online outcome calibration status',function()
        local s=api:summary();local t=s.totals
        local line=string.format('SMARTOUTCOME22 enabled=%s apply=%s contexts=%d ready=%d veto=%d accepted=%d melee_contact=%d melee_damage=%d ranged_damage=%d pending=%d dirty=%s',
            tostring(s.enabled),tostring(s.apply),s.contexts,s.ready_contexts,s.validation_veto_contexts,t.accepted_total or 0,
            t.accepted_melee_contact or 0,t.accepted_melee_damage or 0,t.accepted_ranged_damage or 0,s.pending_swings,tostring(s.dirty))
        core:info('%s',line)
        local w=core._weapon_missions21
        if w and type(w.reply22)=='function' then w.reply22(line) elseif type(core.echo)=='function' then core:echo('%s',line) end
    end) end
    core._smart_outcomes22=api
    return api
end
return M
