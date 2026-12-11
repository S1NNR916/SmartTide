-- HOTFIX13: measured native-shot cohorts. No UI, input injection, hit markers,
-- RPCs, invented misses or hit-only calibration. A local completed hitscan is
-- local collision evidence, NOT proof of a server-confirmed damage outcome.
local M={VERSION='1.0.0',SCHEMA=2}
local MAX_CONTEXTS,MAX_PENDING,MAX_SAMPLES=512,96,1024
local SETTLE_TIME,REPORT_TTL=1.25,3.0
local function num(x,d)
    x=tonumber(x)
    return x and x==x and x~=math.huge and x~=-math.huge and x or d
end
local function clamp(x,a,b) return math.max(a,math.min(b,num(x,a))) end
local function tok(v,n) return tostring(v or 'unknown'):gsub('[^%w_%.%-]','_'):sub(1,n or 32) end
local function copy(t) local o={} for k,v in pairs(t or {}) do o[k]=v end return o end
local function inc(t,k,n) t[k]=(t[k] or 0)+(n or 1) end
local function is_auto(s) return s=='auto_trigger' or s=='auto_legacy' end
local function observed_auto(p)
    return is_auto(p.ctx.origin) or p.ctx.origin=='auto_charge_native'
end
local function trainable(c)
    return (is_auto(c.origin) or c.origin=='manual_assisted')
        and (c.phase=='settled' or (is_auto(c.origin) and c.phase=='trigger_verified'))
        and c.visible==true and c.live==true
        and c.weapon~='unknown' and c.zone~='unknown' and c.domain~='unknown'
end
local CONTEXT_FIELDS={'weapon','mode','family','armor','zone','distance','stance','motion','spread','origin','phase','domain','target_motion','identity22','buffs22','charge22'}
local SAMPLE_FIELDS={'n','target','zone','weakspot','blocked','miss','zone_miss','other','pellet_sum','pellet_n','brier','brier_n','prior_brier','prior_brier_n','reports','damage','kills','critical','reduced','conflicts','damage_expected','damage_abs_error','damage_eval_n','overkill_censored'}
function M.new(owner,opts)
    opts=opts or {}
    local clock=opts.now or function()
        local m=rawget(_G,'Managers'); local t=m and m.time
        if t and type(t.time)=='function' then local ok,v=pcall(t.time,t,'main'); if ok then return num(v,0) end end
        return 0
    end
    local key='SmartCombatShotCalibration_Evidence45'
    local revision=tok(opts.revision or rawget(_G,'LOCAL_CONTENT_REVISION') or 'unknown',24)
    local db={schema=2,revision=revision,controller='on-target-v13',serial=0,contexts={},totals={}}
    local raw
    if owner and type(owner.get)=='function' then local ok,v=pcall(owner.get,owner,key); if ok then raw=v end end
    if type(raw)=='table' and raw.schema==2 and raw.revision==revision and raw.controller==db.controller then
        db.serial=clamp(raw.serial,0,1e9)
        for k,v in pairs(type(raw.totals)=='table' and raw.totals or {}) do
            if type(k)=='string' and #k<70 then db.totals[k]=clamp(v,0,1e12) end
        end
        local count=0
        for k,v in pairs(type(raw.contexts)=='table' and raw.contexts or {}) do
            if count>=MAX_CONTEXTS then break end
            if type(k)=='string' and #k<440 and type(v)=='table' then
                local r={last=clamp(v.last,0,1e9)}
                for _,f in ipairs(SAMPLE_FIELDS) do r[f]=clamp(v[f],0,1e12) end
                if r.n<=MAX_SAMPLES and r.zone<=r.target and r.target<=r.n then
                    db.contexts[k]=r;count=count+1
                end
            end
        end
    end
    local contexts=0;for _ in pairs(db.contexts) do contexts=contexts+1 end
    local initial_totals=copy(db.totals)
    local pending,by_id={},{}
    local seq,dirty,last_flush=0,false,-20
    local tick
    -- Release146: bounded shot-local evidence; never persist unit IDs or account IDs.
    -- A trace is observational, not a synthetic hit, game event or permission.
    local audit146={}
    local audit_count146=0
    local stage_counts146={PROPOSED=0,NATIVE_STARTED=0,CONTACT_OBSERVED=0,
        DAMAGE_REPORTED=0,KILL_CONFIRMED=0,UNKNOWN=0,CANCELLED=0}
    local stage_order146={PROPOSED=1,NATIVE_STARTED=2,CONTACT_OBSERVED=3,
        DAMAGE_REPORTED=4,KILL_CONFIRMED=5}
    local function stage146(p,new_stage,why)
        if not p or not stage_counts146[new_stage] then return false end
        local old=p.stage146
        if old==new_stage then return false end
        if old and stage_order146[old] and stage_order146[new_stage]
            and stage_order146[new_stage]<stage_order146[old] then return false end
        if (new_stage=='UNKNOWN' or new_stage=='CANCELLED')
            and (old=='DAMAGE_REPORTED' or old=='KILL_CONFIRMED') then return false end
        if old=='CANCELLED' then return false end
        p.stage146=new_stage
        stage_counts146[new_stage]=stage_counts146[new_stage]+1
        audit_count146=audit_count146+1
        local index=(audit_count146-1)%96+1
        local row={id=p.id,stage=new_stage,why=tok(why,48),weapon=tok(p.ctx.weapon,52),
            mode=tok(p.ctx.mode,48),domain=tok(p.ctx.domain,24),
            age=math.max(0,clock()-p.t),predicted_hits=p.predicted_hits146,
            predicted_kills=p.predicted_kills146,contacts=p.contact_count146 or 0,
            damage=p.damage146 or 0,kills=p.kills146 or 0,
            event=p.event_stage146 or 'NONE',blast_victims=p.blast_victims146 or 0,
            blast_kills=p.blast_kills146 or 0,release='HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL'}
        audit146[index]=row
        return true
    end
    local api={VERSION=M.VERSION}
    function api.lifecycle146()
        tick(false)
        local stats=copy(stage_counts146)
        stats.pending=#pending;stats.trace_count=math.min(audit_count146,96)
        return stats
    end
    function api.trace146()
        tick(false)
        local out={}
        local available=math.min(audit_count146,96)
        for i=available-1,0,-1 do
            local index=(audit_count146-i-1)%96+1
            out[#out+1]=copy(audit146[index])
        end
        return out
    end

    local function impact17() return owner and owner._smart_learning_impact end
    local function context(c)
        local p={revision,db.controller}
        for _,f in ipairs(CONTEXT_FIELDS) do p[#p+1]=tok(c[f],f=='weapon' and 52 or 28) end
        return table.concat(p,'|')
    end
    api.context=context
    local function slot(c)
        local k=context(c);local s=db.contexts[k]
        if not s then
            if contexts>=MAX_CONTEXTS then
                local oldest,age
                for id,v in pairs(db.contexts) do if not age or v.last<age then oldest,age=id,v.last end end
                if oldest then db.contexts[oldest]=nil;contexts=contexts-1 end
            end
            s={last=0};for _,f in ipairs(SAMPLE_FIELDS) do s[f]=0 end
            db.contexts[k]=s;contexts=contexts+1
        end
        return s,k
    end
    local function eligible_contacts(p)
        local c=p.contacts[p.target]
        local hit=c~=nil
        local zone=hit and c.zones[p.ctx.zone]==true or false
        return c,hit,zone
    end
    local function finalize(p)
        if p.finalized then return end
        p.finalized=true
        local c,hit,zone=eligible_contacts(p)
        local impact=impact17()
        if p.impact17 and impact then
            local outcome=(not p.complete or p.unknown or p.conflict or not p.target) and 'unknown'
                or (c and c.blocked and 'blocked' or (zone and 'zone_hit' or (hit and 'other_zone_hit' or 'target_miss')))
            impact.resolve(p.impact17,outcome,outcome=='unknown' and 'incomplete-or-conflicting' or 'native-complete-local-trace')
        end
        if not p.complete or p.unknown or p.conflict or not p.target then
            if (p.stage146=='PROPOSED' or p.stage146=='NATIVE_STARTED') then
                stage146(p,'UNKNOWN','native_result_incomplete')
            end
            inc(db.totals,'unknown');dirty=true;return
        end
        inc(db.totals,'local_complete')
        inc(db.totals,hit and 'local_target_hit' or 'local_target_miss')
        inc(db.totals,zone and 'local_zone_hit' or 'local_zone_miss')
        inc(db.totals,'cohort_'..tok(p.ctx.origin))
        if c and c.blocked then inc(db.totals,'local_blocked') end
        if not trainable(p.ctx) then inc(db.totals,'diagnostic_only');dirty=true;return end
        local s,k=slot(p.ctx)
        -- Bounded forgetting keeps adapting instead of freezing after 1024 shots.
        -- Scale pending rollback deltas as well: a late server contradiction must
        -- never subtract an unscaled old observation from the decayed record.
        if s.n>=MAX_SAMPLES then
            for _,f in ipairs(SAMPLE_FIELDS) do s[f]=(s[f] or 0)*.5 end
            for _,old in ipairs(pending) do
                if old.record_slot==s and old.delta then
                    for f,v in pairs(old.delta) do old.delta[f]=v*.5 end
                end
            end
            inc(db.totals,'bounded_forgetting')
        end
        local delta={n=1,target=hit and 1 or 0,zone=zone and 1 or 0,
            weakspot=c and c.weakspot and 1 or 0,blocked=c and c.blocked and 1 or 0,
            miss=hit and 0 or 1,zone_miss=zone and 0 or 1,
            other=p.other and 1 or 0,pellet_sum=p.coverage or 0,pellet_n=p.coverage and 1 or 0}
        if p.prior then
            delta.prior_brier=(p.prior-(zone and 1 or 0))^2;delta.prior_brier_n=1
            delta.brier=((p.predicted or p.prior)-(zone and 1 or 0))^2;delta.brier_n=1
        end
        for f,v in pairs(delta) do inc(s,f,v) end
        db.serial=db.serial+1;s.last=db.serial
        p.record_key=k;p.record_slot=s;p.delta=delta
        inc(db.totals,'calibration_samples');dirty=true
    end
    local function invalidate(p)
        p.conflict=true
        local impact=impact17();if impact and p.impact17 then impact.note('SmartAiming','late_server_contradiction') end
        if p.record_key and p.delta and db.contexts[p.record_key]==p.record_slot then
            local s=db.contexts[p.record_key]
            for f,v in pairs(p.delta) do s[f]=math.max(0,(s[f] or 0)-v) end
            inc(s,'conflicts');p.delta=nil
            db.totals.calibration_samples=math.max(0,(db.totals.calibration_samples or 0)-1)
        end
        inc(db.totals,'server_local_conflict');dirty=true
    end
    tick=function(force)
        local now=clock()
        for i=#pending,1,-1 do
            local p=pending[i]
            if force or now-p.t>=SETTLE_TIME then finalize(p) end
            if force or now-p.t>REPORT_TTL then
                local runtime=owner and owner.smart_runtime_services
                local validator=runtime and runtime.validator
                if validator and p.ctx.policy_variant and p.delta and not p.conflict then
                    local zone_hit=p.delta.zone>0
                    validator:observe('aim:'..p.ctx.weapon,p.ctx.policy_variant,zone_hit,
                        zone_hit and 'local_ranged_trace_zone_contact' or 'local_ranged_trace_zone_miss')
                end
                if owner and owner._smart_outcomes22 and not p.feedback_done22 then
                    p.feedback_done22=true
                    local ok22=pcall(owner._smart_outcomes22.shot_feedback,owner._smart_outcomes22,p)
                    if not ok22 then inc(db.totals,'outcome_bridge_error22') end
                end
                by_id[p.id]=nil
                table.remove(pending,i)
            end
        end
    end
    function api.begin(ctx,meta)
        tick(false);ctx=copy(ctx);meta=meta or {};seq=seq+1
        if #pending>=MAX_PENDING then
            local old=table.remove(pending,1)
            by_id[old.id]=nil
            finalize(old);inc(db.totals,'bounded_evictions')
        end
        ctx.origin=ctx.origin or 'unknown';ctx.phase=ctx.phase or 'unsettled'
        local p={id=seq,t=clock(),ctx=ctx,target=meta.target,owner=meta.owner,
            prior=num(meta.prior,nil),expected=num(meta.expected_damage,nil),
            contacts={},reported={},report_ids={},report_count=0,complete=false,profile=meta.profile,
            excluded=meta.excluded==true,feedback22=meta.outcome22,actual_charge22=meta.actual_charge22}
        -- Pre-outcome prediction: no information from this shot is used in its
        -- own score. Shadow validation never fires additional shots.
        if p.prior then p.predicted=api.estimate(ctx,p.prior,true) end
        local impact=impact17();local m=meta.impact17
        if impact and m and trainable(ctx) and not p.excluded then
            p.impact17=impact.compare('SmartAiming',p.id,m.before,m.after,{native=true,applied=m.applied,
                before_ttk=m.before_ttk,after_ttk=m.after_ttk,comparable_pool='same_verified_zones',await_outcome=true,ttl=3.5})
        elseif impact then impact.note('SmartAiming','native_comparison_unavailable') end
        p.predicted_hits146=num(ctx.predicted_hits146,nil)
        p.predicted_kills146=num(ctx.predicted_kills146,nil)
        p.event_stage146=ctx.event2026_proposed==true and 'HEAD_REQUEST_ONLY' or 'NONE'
        p.explosion_reports146={};p.kills146=0;p.damage146=0
        pending[#pending+1]=p
        by_id[p.id]=p
        stage146(p,'PROPOSED','local_context_before_native_shoot')
        inc(db.totals,'native_shots');dirty=true
        return p
    end
    function api.started146(p,domain)
        if not p or p.native_started14615 or p.stage146=='CANCELLED' then return false end
        p.native_started14615=true
        if observed_auto(p) then
            inc(db.totals,'auto_native_shots14615')
            -- A synchronous authoritative report may arrive inside _shoot.
            if p.damage_reports14615 then
                inc(db.totals,'auto_damage_reports14615',p.damage_reports14615)
                inc(db.totals,'auto_damage14615',p.damage146)
            end
            if p.kills146>0 then inc(db.totals,'auto_kills14615',p.kills146) end
        elseif p.ctx.origin=='unknown' then
            inc(db.totals,'unknown_input_shots14615')
        end
        dirty=true
        return stage146(p,'NATIVE_STARTED',domain or 'native_shoot_returned')
    end
    function api.cancel146(p,reason)
        if not p then return false end
        return stage146(p,'CANCELLED',reason or 'native_start_failed')
    end
    function api.pellets146(p,counts,total)
        if not p or type(counts)~='table' then return false end
        local unique,landed=0,0
        for victim,n in pairs(counts) do
            if p.contacts[victim] and num(n,0)>0 then
                unique=unique+1;landed=landed+math.max(0,math.min(128,num(n,0)))
            end
        end
        p.native_pellet_victims146=unique
        p.native_pellet_contacts146=landed
        p.native_pellet_total146=num(total,nil)
        return true
    end
    function api.contact(p,victim,zone,result,damage,weakspot,critical,efficiency,profile,index22,charge22)
        if not p or p.complete or not victim then return end
        local c=p.contacts[victim]
        if not c then
            c={zones={},damage=0};p.contacts[victim]=c
            -- The native execute_attack callback runs inside _shoot(), BEFORE
            -- its wrapper can observe a successful return. A local contact is
            -- sufficient proof the native action started, not server damage.
            api.started146(p,'native_execute_attack_before_shoot_return')
            if not p.contact_count146 and p.native_started14615 and observed_auto(p) then
                inc(db.totals,'auto_shots_with_contact14615')
            end
            p.contact_count146=(p.contact_count146 or 0)+1
            stage146(p,'CONTACT_OBSERVED','native_execute_attack_local')
        end
        if type(zone)=='string' and zone~='afro' then c.zones[zone]=true end
        c.damage=c.damage+math.max(0,num(damage,0))
        if type(weakspot)=='boolean' then c.weakspot=c.weakspot or weakspot end
        c.blocked=c.blocked or result=='blocked' or result=='shield_blocked' or efficiency=='negated'
        c.profile=type(profile)=='string' and profile or c.profile
        c.result=result;c.critical=critical==true;c.efficiency=efficiency
        c.contacts22=(c.contacts22 or 0)+1;c.target_index22=index22;c.charge22=charge22
        if victim~=p.target then p.other=true end
    end
    function api.complete(p,certificate)
        if not p or p.complete then return false end
        certificate=certificate or {}
        if certificate.native_complete==true then api.started146(p,'native_trace_completed') end
        p.complete=certificate.native_complete==true and not p.excluded
        p.unknown=not p.complete or certificate.unknown==true
        if p.ctx.domain=='pellet_shell' then
            p.coverage=num(certificate.coverage,nil)
            if p.coverage then p.coverage=clamp(p.coverage,0,1) end
        end
        -- No contacts after a target vanished are not evidence of bad aim.
        if certificate.target_invalid==true and not p.contacts[p.target] then p.unknown=true end
        return p.complete and not p.unknown
    end
    function api.report(data)
        if type(data)~='table' or data.attack_type~='ranged' then return false end
        -- The regular model tick owns pruning. The age check below rejects
        -- stale IDs without scanning every pending shot on each report.
        -- Native AttackReportManager can deliver partially resolved units (for
        -- example during despawn or disconnect). nil == nil MUST NOT qualify a
        -- pending shot, and Lua tables cannot be indexed with nil on assignment.
        -- Do not invent a victim or a MISS; retain an explicit UNKNOWN counter.
        if data.victim==nil then
            inc(db.totals,'unknown_reports');inc(db.totals,'reports_missing_victim146')
            dirty=true;return false
        end
        if data.attacker==nil then
            inc(db.totals,'unknown_reports');inc(db.totals,'reports_missing_attacker146')
            dirty=true;return false
        end
        if type(data.profile)~='string' or data.profile=='' then
            inc(db.totals,'unknown_reports');inc(db.totals,'reports_missing_profile146')
            dirty=true;return false
        end
        -- Source identity is captured synchronously inside the native
        -- execute_attack scope and carried with the canonical report ID.
        -- A shared profile, victim and time window can also describe a later
        -- projectile, another shot or a manual action.
        local p=by_id[data.shot_id]
        local contact=p and p.contacts[data.victim]
        local age=p and (clock()-p.t)
        if not (p and p.owner==data.attacker and p.stage146~='CANCELLED'
            and age>=0 and age<=REPORT_TTL and contact and contact.profile==data.profile
            and type(data.report_id)=='number' and num(data.report_id,nil)
            and data.report_id>0) then
            inc(db.totals,'unmatched_reports')
            inc(db.totals,'unknown_reports');dirty=true;return false
        end
        if p.report_ids[data.report_id] then
            inc(db.totals,'repeat_reports');dirty=true;return false
        end
        if p.report_count>=128 then
            p.damage_ambiguous22=true
            inc(db.totals,'report_limit_unknown');dirty=true;return false
        end
        p.report_ids[data.report_id]=true
        p.report_count=p.report_count+1
        local previous=p.reported[data.victim]
        local first_victim_report=previous==nil
        local new_kill=data.result=='died' and previous~=true
        p.reported[data.victim]=previous==true or new_kill
        local damage=num(data.damage,nil)
        local positive=damage~=nil and damage>0 and (data.result=='damaged' or data.result=='died')
        if positive then
            p.damage146=p.damage146+damage
            if type(data.useful)=='number' and type(data.overkill)=='number' then
                inc(db.totals,'io_useful44',data.useful);inc(db.totals,'io_overkill44',data.overkill)
                if p.native_started14615 and observed_auto(p) then
                    inc(db.totals,'auto_io_useful44',data.useful);inc(db.totals,'auto_io_overkill44',data.overkill)
                end
            else inc(db.totals,'io_unknown44',damage) end
            p.damage_reports14615=(p.damage_reports14615 or 0)+1
            if p.native_started14615 and observed_auto(p) then
                inc(db.totals,'auto_damage_reports14615')
                inc(db.totals,'auto_damage14615',damage)
            end
            stage146(p,'DAMAGE_REPORTED','matched_native_ranged_report')
        end
        if new_kill then
            p.kills146=p.kills146+1
            if p.native_started14615 and observed_auto(p) then inc(db.totals,'auto_kills14615') end
            stage146(p,'KILL_CONFIRMED','matched_native_ranged_death')
        end
        if data.victim==p.target then
            if first_victim_report then p.report_data22=copy(data)
            else p.report_data22=nil;p.damage_ambiguous22=true end
            if p.ctx.event2026_proposed and data.weakspot==true and positive
                and p.ctx.event2026_native_head_ray==true then
                p.event_stage146='HEAD_DAMAGE_REPORTED_BLAST_UNKNOWN'
                inc(db.totals,'event_head_damage_reports146')
            end
        end
        inc(db.totals,'matched_reports')
        if positive then inc(db.totals,'server_damage',damage) end
        if new_kill then inc(db.totals,'server_kills') end
        if data.critical then inc(db.totals,'server_critical') end
        if data.weakspot then inc(db.totals,'server_weakspot') end
        if data.efficiency=='reduced' then inc(db.totals,'server_reduced') end
        if data.result=='blocked' or data.result=='shield_blocked' or data.efficiency=='negated' then inc(db.totals,'server_blocked') end
        if p.complete and not p.unknown and data.victim==p.target and contact.contacts22==1
            and type(data.weakspot)=='boolean' and type(contact.weakspot)=='boolean'
            and contact.weakspot~=data.weakspot then invalidate(p) end
        -- Damage/crit/kill evidence is kept separate from the geometrical
        -- Bernoulli denominator; it never turns an UNKNOWN shot into a miss.
        if trainable(p.ctx) and data.victim==p.target then
            local s=slot(p.ctx);inc(s,'reports')
            if positive then inc(s,'damage',damage) end
            if new_kill then inc(s,'kills');inc(s,'overkill_censored') end
            -- Validate the existing native damage model without fitting it to
            -- crits, lethal overkill, shell aggregation or unrelated hit zones.
            if p.ctx.domain=='hitscan' and p.expected and p.expected>0 and not p.conflict
                and first_victim_report and positive and data.result=='damaged' and data.critical==false and not contact.blocked
                and contact.contacts22==1 and contact.zones[p.ctx.zone] then
                inc(s,'damage_expected',p.expected)
                inc(s,'damage_abs_error',math.abs(data.damage-p.expected));inc(s,'damage_eval_n')
            end
            if data.critical then inc(s,'critical') end
            if data.efficiency=='reduced' then inc(s,'reduced') end
        end
        dirty=true;return true
    end
    -- Server explosion reports, when observable by this client, identify the
    -- parasitic TARGET as attacker, not the ranged player. Require source profile,
    -- matched *server* ranged head damage, one unambiguous pending shot and victim.
    -- This proves reported blast damage only; it does not prove the client saw
    -- Explosion.create_explosion itself or any unreported collateral kills.
    function api.explosion_report146(data)
        if type(data)~='table' or data.attack_type~='explosion'
            or data.profile~='nurgle_head_parasite_nurgle_explosion_2026' then return false end
        if data.attacker==nil or data.victim==nil then
            inc(db.totals,'event_blast_unknown_identity146');dirty=true;return false
        end
        local t=clock();tick(false)
        local match,n=nil,0
        for _,p in ipairs(pending) do
            if p.target==data.attacker and p.ctx.event2026_proposed==true
                and (p.event_stage146=='HEAD_DAMAGE_REPORTED_BLAST_UNKNOWN'
                    or p.event_stage146=='EXPLOSION_DAMAGE_REPORTED')
                and t>=p.t and t-p.t<=2.0 then match=p;n=n+1 end
        end
        if n~=1 then
            inc(db.totals,n>1 and 'event_blast_ambiguous146' or 'event_blast_unmatched146')
            dirty=true;return false
        end
        if match.explosion_reports146[data.victim] then
            inc(db.totals,'event_blast_duplicate146');dirty=true;return false
        end
        match.explosion_reports146[data.victim]=true
        local amount=math.max(0,num(data.damage,0))
        match.event_stage146='EXPLOSION_DAMAGE_REPORTED'
        -- This is an authoritative *damage report*, never inferred from the
        -- ranged shot or local candidate geometry.
        match.blast_damage146=(match.blast_damage146 or 0)+amount
        match.blast_victims146=(match.blast_victims146 or 0)+1
        if data.result=='died' then
            match.blast_kills146=(match.blast_kills146 or 0)+1
            inc(db.totals,'event_blast_kills146')
        end
        inc(db.totals,'event_blast_damage_reports146')
        inc(db.totals,'event_blast_damage146',amount)
        stage146(match,data.result=='died' and 'KILL_CONFIRMED' or 'DAMAGE_REPORTED',
            'correlated_server_explosion_report')
        dirty=true
        return true
    end
    function api.estimate(ctx,prior,shadow)
        prior=clamp(prior,.02,.985)
        local c=copy(ctx)
        c.phase=c.phase or (is_auto(c.origin) and 'trigger_verified' or 'settled')
        local s=db.contexts[context(c)]
        if not s or s.n<24 then return prior,s and s.n or 0,'native-prior-insufficient-cohort',nil end
        -- All completed native traces enter the denominator, including failures.
        -- Unlike a hit-only report stream, an all-hit complete cohort is usable.
        local confidence=clamp((s.n-16)/128,0,1)
        local p=(32*prior+s.zone)/(32+s.n)
        p=clamp(prior+clamp(p-prior,-.20,.20)*confidence,.02,.985)
        local validation_fallback=s.brier_n>=64 and s.prior_brier_n>=64
            and s.brier/s.brier_n > s.prior_brier/s.prior_brier_n+.02
        if validation_fallback and not shadow then p=prior end
        local target=(32*prior+s.target)/(32+s.n)
        target=clamp(prior+clamp(target-prior,-.20,.20)*confidence,p,.985)
        return p,s.n,validation_fallback and not shadow and 'prior-shadow-validation-veto' or 'local-native-complete-cohort',
            {target_hit=target,zone_hit=p,validation_fallback=validation_fallback==true,
            local_evidence=true,reports=s.reports,blocked=s.blocked,
            brier=s.brier_n>0 and s.brier/s.brier_n or nil,
            prior_brier=s.prior_brier_n>0 and s.prior_brier/s.prior_brier_n or nil}
    end
    function api.tick() tick(false) end
    function api.reset() tick(true) end
    function api.summary()
        tick(false)
        local s=copy(db.totals)
        for k,v in pairs(db.totals) do s['session_'..k]=math.max(0,v-(initial_totals[k] or 0)) end
        s.schema=2;s.contexts=contexts;s.pending=#pending;s.dirty=dirty
        s.evidence='local-native-collision+identity-matched-native-report'
        s.lifecycle146=copy(stage_counts146)
        s.release146='HOTFIX146_27_VALUE_BASED_MELEE_COOPERATIVE_TURN_IO_PL'
        return s
    end
    function api.quality17()
        tick(false)
        local totals={n=0,target=0,zone=0,brier=0,brier_n=0,prior_brier=0,prior_brier_n=0,
            reports=0,damage_abs_error=0,damage_eval_n=0,conflicts=0}
        local cohorts={}
        for key,s in pairs(db.contexts) do
            local fields={};for x in key:gmatch('[^|]+') do fields[#fields+1]=x end
            local cohort=tostring(fields[12] or 'unknown')..'|'..tostring(fields[7] or 'unknown')
            local row=cohorts[cohort] or {n=0,zone=0,target=0,brier=0,brier_n=0};cohorts[cohort]=row
            for k in pairs(totals) do totals[k]=totals[k]+(s[k] or 0) end
            for k in pairs(row) do row[k]=row[k]+(s[k] or 0) end
        end
        for _,row in pairs(cohorts) do
            row.zone_rate=row.n>0 and row.zone/row.n or nil
            row.brier_mean=row.brier_n>0 and row.brier/row.brier_n or nil
        end
        totals.brier_mean=totals.brier_n>0 and totals.brier/totals.brier_n or nil
        totals.prior_brier_mean=totals.prior_brier_n>0 and totals.prior_brier/totals.prior_brier_n or nil
        totals.damage_mae=totals.damage_eval_n>0 and totals.damage_abs_error/totals.damage_eval_n or nil
        return {aggregate=totals,cohorts=cohorts,
            semantics='pre-outcome predictions; lower Brier is better; bounded-forgetting effective weights, not lifetime unique shots'}
    end
    function api.export_data() tick(false);return db end
    function api.flush(force)
        tick(force==true)
        if not dirty then return true end
        local now=clock()
        if not force and now-last_flush<20 then return false end
        if not owner or type(owner.set)~='function' then return false end
        local ok,result=pcall(owner.set,owner,key,db,false)
        if ok and result~=false then dirty=false;last_flush=now;return true end
        return false
    end
    return api
end
return M
