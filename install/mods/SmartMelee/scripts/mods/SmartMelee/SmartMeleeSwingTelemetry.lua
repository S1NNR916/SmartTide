-- SmartMelee: native swing-end telemetry, with explicit LOCAL owner proof.
-- Hooks are registered once by SmartCombatCore, not by a feature mod.
-- The number of enemies contacted is NOT proof of damage or target armor.
local M = {VERSION = '1.0.0'}
local active = setmetatable({}, {__mode = 'k'})
local routes=setmetatable({}, {__mode='k'})
local local_native=setmetatable({}, {__mode='k'})
local native_seen21=setmetatable({}, {__mode='k'})
local observation_serial21=0
local current44
-- REV2 8.1: bounded recent exact local contacts awaiting the server's later
-- rpc_add_attack_result on a client. Attribution only, never an action gate.
local client143,CLIENT_TTL143,CLIENT_MAX143={},1.5,24
local finishing43=setmetatable({}, {__mode="k"})
local unpack44=unpack or table.unpack
local function pack44(...) return {n=select("#",...),...} end
local weapon_rows,weapon_row_count={},0
local function count_weapon_start(native,template,kind,owner_kind)
    if not native then return end
    local name=type(template)=='table' and template.name
    if type(name)~='string' or #name>96 or not name:match('^[a-z][a-z0-9_]*$') then name='UNKNOWN' end
    local row=weapon_rows[name]
    if not row then
        if weapon_row_count>=16 then name='OTHER';row=weapon_rows[name] end
        if not row then
            row={starts=0,auto_starts=0,manual_starts=0,unknown_starts=0,light=0,heavy=0,special=0,push_follow_up=0,unknown_kind=0,finished=0,auto_finished=0,complete_contacts=0,aborted=0,censored=0,identity_lost=0,replaced=0,invalid_hits=0,finish_unknown=0,auto_aborted=0}
            weapon_rows[name]=row;weapon_row_count=weapon_row_count+1
        end
    end
    native.r3_row=row
    row.starts=row.starts+1
    row[owner_kind]=row[owner_kind]+1
    if kind~='light' and kind~='heavy' and kind~='special' and kind~='push_follow_up' then kind='unknown_kind' end
    row[kind]=row[kind]+1
end
local function end_unresolved(native,reason)
    local row=native and native.r3_row
    if row then row[reason]=row[reason]+1;native.r3_row=nil end
end
local counters = {local_windows = 0, hits = 0, aborted = 0, unattributed = 0,
    local_native_windows_next10=0,local_native_contacts_next10=0,unmatched_native_next10=0,
    reason_counts_next11={}}
function M.owner(self)
    if type(self) ~= 'table' then return nil end
    local ctx = rawget(self, '_action_context') or rawget(self, '_context')
    local ext = rawget(self, '_weapon_extension')
    return rawget(self, '_player_unit') or rawget(self, '_unit')
        or rawget(self, '_owner_unit')
        or (type(ctx) == 'table' and (ctx.player_unit or ctx.unit))
        or (type(ext) == 'table' and rawget(ext, '_unit'))
end
function M.accept(owner, local_unit)
    return owner ~= nil and local_unit ~= nil and owner == local_unit
end
function M.reset()
    current44=nil;finishing43=setmetatable({}, {__mode="k"});client143={}
    weapon_rows={};weapon_row_count=0
    active=setmetatable({}, {__mode='k'});routes=setmetatable({}, {__mode='k'})
    local_native=setmetatable({}, {__mode='k'})
    native_seen21=setmetatable({}, {__mode='k'});observation_serial21=0
    -- Mission boundaries, not a lifetime sum mislabeled as a session count.
    counters={local_windows=0,hits=0,aborted=0,unattributed=0,
        local_native_windows_next10=0,local_native_contacts_next10=0,
        unmatched_native_next10=0,reason_counts_next11={}}
end
function M.summary()
    return {local_windows = counters.local_windows, hits = counters.hits,
        aborted = counters.aborted, unattributed = counters.unattributed,
        local_native_windows_next10=counters.local_native_windows_next10,
        local_native_contacts_next10=counters.local_native_contacts_next10,
        unmatched_native_next10=counters.unmatched_native_next10,
        reason_counts_next11=counters.reason_counts_next11,
        weapon_rows_r3=weapon_rows,
        local_contact_calls143=counters.local_contact_calls143 or 0,
        local_contact_returns143=counters.local_contact_returns143 or 0,
        owned_contact_returns143=counters.owned_contact_returns143 or 0,
        owned_route_contact_returns143=counters.owned_route_contact_returns143 or 0,
        contact_reasons43=counters.contact_reasons43 or {},
        report_reasons43=counters.report_reasons43 or {},
        termination43=counters.termination43 or {},
        observed_contacts43=counters.observed_contacts43 or 0,
        server_effect_next10='UNKNOWN'}
end
-- NEXT11: deterministic *reason*, not a weaker ownership check. Every local
-- native sweep start is classified, including physical actions without intent.
-- Counts are observational only. Do not relabel local hits as AUTO or SERVER.
local function finite21(v)
    return type(v)=='number' and v==v and v>-math.huge and v<math.huge
end
local function context_id21(v)
    return finite21(v) and v>=0 and v==math.floor(v)
end
function M.intent_reason_next11(intent,component,template,epoch,now,native_auto_completed,diagnostic21)
    if type(intent)~='table' then return 'no-intent' end
    if not intent.event_id then return 'no-confirmed-input-write' end
    if intent.input_source23 and intent.input_source23~='melee_trigger'
        and not (diagnostic21=='manual-proof' and intent.input_source23=='physical_lmb'
            and intent.manual_witness21==true) then
        return 'manual-input-not-automatic'
    end
    if intent.observed then return 'already-observed' end
    if epoch~=nil and epoch~=intent.epoch146 then return 'epoch-mismatch' end
    if type(component)~='table' then return 'native-component-missing' end
    if component.current_action_name~=intent.action and diagnostic21~='mismatch-only' then return 'action-mismatch' end
    if template~=intent.template_ref then return 'template-mismatch' end
    if not finite21(intent.pre_start) or not finite21(component.start_t) then
        return 'start-time-unavailable'
    end
    if component.start_t<=intent.pre_start then return 'no-new-native-start' end
    -- NEXT13: ActionInputParser records RAW_INPUT for the completed native
    -- input_sequence. A Light/Heavy HOLD may complete on its declared RELEASE;
    -- requiring exactly the last Core cache write loses valid native starts.
    -- Do not accept arbitrary inputs: this allow-list is derived from the
    -- *selected weapon template's* own action_input sequence at request time.
    if not (type(intent.native_raw_inputs_next13)=='table'
            and intent.native_raw_inputs_next13[component.used_input]==true) and
        not (component.used_input=='NO_RAW_INPUT'
            and intent.native_auto_complete_next13==true
            and native_auto_completed==true) then
        return 'raw-input-mismatch'
    end
    if not context_id21(intent.pre_context) then return 'pre-context-unavailable' end
    if not context_id21(component.action_context_id) then return 'native-context-unavailable' end
    if component.action_context_id==intent.pre_context then return 'context-unchanged' end
    if not finite21(now) or not finite21(intent.start) then return 'time-unavailable' end
    if now<intent.start then return 'clock-before-request' end
    if now-intent.start>1.6 then return 'intent-expired' end
    return 'matched'
end

-- Native kind comes from the equipped source graph's parser key, never a
-- substring in an animation/action name. Conflicting routes remain UNKNOWN.
function M.native_kind21(template,from,actual)
    local actions=template and template.actions
    if type(actions)~='table' or type(actual)~='string' then return 'UNKNOWN' end
    local kinds={light_attack='light',heavy_attack='heavy',light_attack_special='light',
        heavy_attack_special='heavy',special_action='special',special_action_hold='special',
        push_follow_up='push_follow_up'}
    local found,ambiguous
    local function scan(action)
        for key,kind in pairs(kinds) do
            local value=action and action.allowed_chain_actions and action.allowed_chain_actions[key]
            if type(value)=='table' then
                local list=value.action_name and {value} or value
                for _,entry in ipairs(list) do
                    if type(entry)=='table' and entry.action_name==actual then
                        if found and found~=kind then ambiguous=true end
                        found=kind
                    end
                end
            end
        end
    end
    if from and actions[from] then scan(actions[from])
    else for _,action in pairs(actions) do if type(action)=='table' then scan(action) end end end
    return not ambiguous and found or 'UNKNOWN'
end

local function mismatch_candidate21(pending,last,component,template,epoch,now,auto_completed)
    local candidate,count=nil,0
    local function scan(intent)
        if type(intent)=='table' and intent.input_source23=='melee_trigger'
            and component and component.current_action_name~=intent.action
            and M.intent_reason_next11(intent,component,template,epoch,now,auto_completed,'mismatch-only')=='matched'
            and M.native_kind21(template,intent.pre_action21,component.current_action_name)~='UNKNOWN' then
            count=count+1;candidate=intent
        end
    end
    if type(pending)=='table' then for _,intent in ipairs(pending) do scan(intent) end end
    if type(last)=='table' and not last._queued_next14 then scan(last) end
    return count==1 and candidate or nil
end

-- Select the newest source-proven, confirmed, *automatic* intent that can
-- explain this exact native ActionHandler start. A single last_intent loses
-- fast combos when the next plan is issued before the previous sweep begins.
function M.select_native_intent_next14(pending,last,component,template,epoch,now,native_auto_completed)
    local best,best_at,best_reason=nil,nil,'no-confirmed-automatic-intent'
    local matches=0
    local function scan(intent)
        if type(intent)~='table' or intent.input_source23~='melee_trigger' then return end
        local reason=M.intent_reason_next11(intent,component,template,epoch,now,native_auto_completed)
        if reason=='matched' then
            matches=matches+1
            local t=tonumber(intent.start) or -math.huge
            if not best_at or t>best_at then best=intent;best_at=t end
        elseif best_reason=='no-confirmed-automatic-intent' then
            best_reason=reason
        end
    end
    if type(pending)=='table' then for i=1,#pending do scan(pending[i]) end end
    if type(last)=='table' and not last._queued_next14 then scan(last) end
    -- Two distinct confirmed requests for an indistinguishable native action
    -- cannot be safely assigned to one ActionHandler start. Do not fabricate
    -- an AUTO acknowledgement based only on the newest request timestamp.
    if matches>1 then return nil,'ambiguous-native-start' end
    return best,best and 'matched' or best_reason
end

local function main_time()
    local time = Managers and Managers.time
    if time and type(time.time)=='function' then
        local ok, now=pcall(time.time,time,'main')
        if ok and type(now)=='number' then return now end
    end
    return nil
end
-- Server/host reports are enqueued inside Attack.execute. RPC reports do
-- not carry the native action identity and cannot resolve this scope later.
-- All evidence stays within this exact synchronous native call. A report
-- arriving after the native return has no contact token, even on a host.
local function count43(bucket,key)
    local rows=counters[bucket]
    if not rows then rows={};counters[bucket]=rows end
    rows[key]=(rows[key] or 0)+1
end
function M.contact44(self,profile,target,t,epoch,clock,owner)
    if not target or type(profile)~='table' or type(profile.name)~='string' or not finite21(t) then return nil end
    if not clock or type(clock.generation)~='function' or type(clock.simulation_generation)~='function' then return nil end
    local generation,simulation=clock:generation(),clock:simulation_generation()
    if generation==nil or simulation==nil or not owner or M.owner(self)~=owner then return nil end
    local component=rawget(self,'_weapon_action_component')
    local template=rawget(self,'_weapon_template')
    local slot=active[self]
    local native=local_native[self]
    if not component or not native or native.owner43~=owner or native.epoch43~=epoch
        or native.generation43~=generation or native.simulation43~=simulation
        or native.template~=template or native.id~=component.action_context_id
        or native.start~=component.start_t or native.action~=component.current_action_name then return nil end
    local intent=slot and slot.id==component.action_context_id
        and slot.native_start==component.start_t and slot.action==component.current_action_name
        and slot.owner_r8==owner and slot.generation_r8==generation and slot.simulation_r8==simulation
        and slot.intent or nil
    if intent and (intent.template_ref~=template or intent.epoch146~=epoch or intent.input_source23~='melee_trigger'
        or intent.observed~=1 or intent.route_receipt139) then intent=nil end
    local manual=native.trace21 and native.trace21.manual_witness21==true
    if not intent and not manual then return nil end
    return {target=target,profile=profile,t=t,epoch=epoch,intent=intent,manual=manual,
        owner=owner,action_ref=self,component=component,template=template,clock=clock,
        generation=generation,simulation=simulation,id=component.action_context_id,
        start=component.start_t,action=component.current_action_name,
        outcome=intent and slot.outcome or nil}
end
function M.match_report44(target,profile,t,epoch)
    local c=current44
    local reason
    if not c then reason='native-contact-not-observed'
    elseif c.target~=target then reason='native-contact-target-mismatch'
    elseif c.profile~=profile then reason='native-contact-profile-mismatch'
    elseif c.epoch~=epoch or not finite21(t) or t<c.t
        or c.clock:generation()~=c.generation or c.clock:simulation_generation()~=c.simulation
        or rawget(c.action_ref,'_weapon_action_component')~=c.component
        or rawget(c.action_ref,'_weapon_template')~=c.template or M.owner(c.action_ref)~=c.owner
        or c.component.action_context_id~=c.id or c.component.start_t~=c.start
        or c.component.current_action_name~=c.action then reason='native-contact-context-retired'
    elseif c.used then reason='native-contact-already-observed' end
    if reason then count43('report_reasons43',reason);return nil,nil,reason end
    c.used=true
    if c.manual then count43('report_reasons43','exact-native-manual-contact');return nil,nil,'exact-native-manual-contact' end
    if not c.intent then count43('report_reasons43','native-contact-unowned');return nil,nil,'native-contact-unowned' end
    count43('report_reasons43','exact-native-contact')
    return c.intent,c.intent.target~=target,'exact-native-contact',c.outcome
end
-- A client's damage report is created by the server and arrives after the
-- local predicted contact through rpc_add_attack_result, outside the exact
-- synchronous scope above. Pair it with the oldest unused exact local contact
-- for the same victim, damage profile name and epoch inside a short network
-- window. Lower-confidence attribution; mixed manual/auto candidates stay
-- unresolved.
function M.match_client_report143(target,profile,t,epoch)
    local name=type(profile)=='table' and profile.name or nil
    if not target or type(name)~='string' or not finite21(t) then
        count43('report_reasons43','client-report-invalid143');return nil,nil,'client-report-invalid143'
    end
    local keep,first,mixed={},nil,false
    for i=1,#client143 do
        local c=client143[i]
        local age=t-c.t
        if not c.used and age<=CLIENT_TTL143 and c.epoch==epoch then
            keep[#keep+1]=c
            if age>=0 and c.target==target and c.name==name then
                if not first then first=c elseif (first.manual==true)~=(c.manual==true) then mixed=true end
            end
        end
    end
    client143=keep
    local reason
    if not first then reason='client-no-recent-exact-contact143'
    elseif mixed then reason='client-contact-owner-ambiguous143' end
    if reason then count43('report_reasons43',reason);return nil,nil,reason end
    first.used=true
    if first.manual then count43('report_reasons43','client-manual-contact143');return nil,nil,'exact-native-manual-contact' end
    if not first.intent then count43('report_reasons43','client-contact-unowned143');return nil,nil,'native-contact-unowned' end
    count43('report_reasons43','client-rpc-after-exact-contact143')
    return first.intent,first.intent.target~=target,'client-rpc-after-exact-contact143',first.outcome
end
-- Native prediction replay can start/finish actions but skips real damage.
-- Censor the interrupted observation; do not turn rollback into a miss,
-- a new owned attack, or another training sample.
local function replaying(self)
    local ude=rawget(self,'_unit_data_extension')
    return ude and ude.is_resimulating==true
end
local function censor_replay(self)
    end_unresolved(local_native[self],"censored")
    local slot=active[self]
    if slot and slot.outcome then slot.outcome.aborted=true end
    active[self]=nil;routes[self]=nil;local_native[self]=nil
end
function M.owns_active_sweep_r8(ctx,ws,epoch,clock)
    if not ctx or not ctx.unit or not ws or not ws.melee or ws.slot~='slot_primary' then
        return false,'ownership-scope-mismatch'
    end
    if not finite21(ws.action_start_t) or not context_id21(ws.action_context_id146) then
        return false,'ownership-context-unknown'
    end
    if not clock or type(clock.generation)~='function' or type(clock.simulation_generation)~='function' then
        return false,'ownership-clock-mismatch'
    end
    local generation,simulation=clock:generation(),clock:simulation_generation()
    if generation==nil or ws.clock_generation~=generation then return false,'ownership-clock-mismatch' end
    if simulation==nil or ws.action_simulation_generation~=simulation then return false,'ownership-simulation-mismatch' end
    local reason='no-owned-sweep'
    for action,slot in pairs(active) do
        if slot.owner_r8==ctx.unit then
            local intent=slot.intent
            if replaying(action) then reason='replay'
            elseif slot.generation_r8~=generation then reason='ownership-clock-mismatch'
            elseif slot.simulation_r8~=simulation then reason='ownership-simulation-mismatch'
            elseif not intent or intent.input_source23~='melee_trigger' then reason='ownership-intent-missing'
            elseif intent.epoch146~=epoch then reason='ownership-epoch-mismatch'
            elseif intent.template_ref~=ws.template or rawget(action,'_weapon_template')~=ws.template then reason='ownership-template-mismatch'
            elseif slot.action~=ws.action_name then reason='ownership-action-mismatch'
            elseif slot.native_start~=ws.action_start_t then reason='ownership-start-mismatch'
            elseif slot.id~=ws.action_context_id146 then reason='ownership-context-mismatch'
            elseif M.owner(action)~=ctx.unit then reason='ownership-scope-mismatch'
            else
                local component=rawget(action,'_weapon_action_component')
                local sweep=rawget(action,'_action_sweep_component')
                -- Read the still-current native component, not merely the snapshot
                -- captured before another input owner/action transition.
                if not component or component.current_action_name~=slot.action
                    or component.start_t~=slot.native_start or component.action_context_id~=slot.id then reason='native-action-ended'
                elseif sweep and sweep.sweep_state=='after_damage_window' then reason='native-action-ended'
                else return true,'owned-sweep' end
            end
        end
    end
    return false,reason
end
-- Read-only identity of an already committed, still-live existing swing.
-- No claim of damage, no action/target selection, no manufactured time window.
function M.current_sweep98(unit,template,name,target,epoch,clock,include_finished_window103)
    if not unit or not target or type(template)~='table' or type(template.actions)~='table'
        or type(name)~='string' or not template.actions[name]
        or not clock or type(clock.generation)~='function' or type(clock.simulation_generation)~='function' then return nil end
    local generation,simulation=clock:generation(),clock:simulation_generation()
    if generation==nil or simulation==nil then return nil end
    local match,phase
    for action,slot in pairs(active) do
        local intent=slot.intent
        local component=rawget(action,'_weapon_action_component')
        local sweep=rawget(action,'_action_sweep_component')
        if slot.owner_r8==unit and M.owner(action)==unit and not replaying(action)
            and intent and intent.input_source23=='melee_trigger' and intent.epoch146==epoch
            and intent.target==target and intent.template_ref==template
            and intent.correlation21=='EXACT_CONFIRMED_INPUT_NATIVE_IDENTITY'
            and slot.generation_r8==generation and slot.simulation_r8==simulation
            and rawget(action,'_weapon_template')==template and slot.action==name
            and component and component.current_action_name==name
            and finite21(component.start_t) and context_id21(component.action_context_id)
            and component.start_t==slot.native_start and component.action_context_id==slot.id
            and sweep and (sweep.sweep_state=='before_damage_window' or sweep.sweep_state=='during_damage_window'
                or include_finished_window103 and sweep.sweep_state=='after_damage_window') then
            if match then return nil end
            match,phase=slot,sweep.sweep_state
        end
    end
    return match,phase
end
-- Camera-only lookup for a confirmed automatic swing, including an intent
-- whose original victim has died. Keep all existing native identity checks.
function M.aim_sweep142(unit,epoch,clock)
    for _,slot in pairs(active) do
        local intent=slot.intent
        if slot.owner_r8==unit and intent and intent.input_source23=='melee_trigger'
            and M.current_sweep98(unit,intent.template_ref,slot.action,intent.target,epoch,clock,true)==slot then
            return {template=intent.template_ref,name=slot.action,id=slot.id,started=slot.native_start,
                target=intent.target,slot='slot_primary',automatic=true}
        end
    end
end
function M.install(core, local_unit, current_intent, enabled, detailed_enabled)
    if M.installed then return true end
    if type(core) ~= 'table' or type(core.hook_safe) ~= 'function' then return false, 'no-hook-api' end
    if not M.contact_hook43_registered and type(core.hook)=='function' then
        -- Register by native class name once, allowing DMF to defer creation.
        -- Both existing observers share the same native invocation.
        local ok3,ret3=pcall(core.hook,core,'ActionSweep','_do_damage_to_unit',function(func,self,profile,target,...)
            count43('contact_reasons43','WRAPPER_ENTRY')
            local delegate=core._sa_install_complete26==true and core._sa_claw_contact43
            local function invoke(...)
                if type(delegate)=='function' then return delegate(func,...) end
                return func(...)
            end
            local owner=M.owner(self)
            local observing=enabled()
            local qualified=observing and M.accept(owner,local_unit())
            local reason=not observing and 'DISABLED' or not qualified and 'OWNER_MISMATCH' or nil
            if qualified and replaying(self) then censor_replay(self);qualified=false;reason='RESIMULATION' end
            if reason then count43('contact_reasons43',reason) end
            local previous=current44
            local c,exact,intent
            if qualified then
                counters.local_contact_calls143=(counters.local_contact_calls143 or 0)+1
                local slot=active[self]
                local component=rawget(self,'_weapon_action_component')
                local clock=core.smart_time
                intent=slot and slot.intent
                exact=target~=nil and slot and component and intent and clock
                    and slot.owner_r8==owner and intent.observed==1
                    and intent.input_source23=='melee_trigger' and intent.epoch146==(core._intent_epoch or 0)
                    and intent.template_ref==rawget(self,'_weapon_template')
                    and slot.action==component.current_action_name and slot.native_start==component.start_t
                    and slot.id==component.action_context_id
                    and type(clock.generation)=='function' and type(clock.simulation_generation)=='function'
                    and slot.generation_r8==clock:generation() and slot.simulation_r8==clock:simulation_generation()
                c=M.contact44(self,profile,target,main_time(),core._intent_epoch or 0,clock,owner)
                count43('contact_reasons43',c and 'EXACT_SCOPE' or exact and intent.route_receipt139 and 'ROUTE_SCOPE_EXCLUDED' or 'NO_EXACT_SCOPE')
            end
            current44=c
            if c and rawget(self,'_is_server')==false then
                if #client143>=CLIENT_MAX143 then table.remove(client143,1) end
                client143[#client143+1]={target=target,name=profile.name,t=c.t,epoch=c.epoch,
                    intent=c.intent,manual=c.manual,outcome=c.outcome}
            end
            local feedback=core._smart_outcomes22
            if c and c.outcome and feedback then
                pcall(feedback.contact,feedback,c.outcome,target,profile.name,
                    select(5,...),select(7,...),rawget(self,'_charge_level'),select(11,...))
            end
            local r=pack44(pcall(invoke,self,profile,target,...))
            current44=previous
            if not r[1] then
                if c and c.outcome then c.outcome.aborted=true end
                error(r[2],0)
            end
            if core._sweep_receipt143 and core._sd_sweep_receipt143 then
                pcall(core._sd_sweep_receipt143,"contact",self,target)
            end
            if qualified then
                counters.local_contact_returns143=(counters.local_contact_returns143 or 0)+1
                if exact then
                    counters.owned_contact_returns143=(counters.owned_contact_returns143 or 0)+1
                    if intent.route_receipt139 then
                        counters.owned_route_contact_returns143=(counters.owned_route_contact_returns143 or 0)+1
                    end
                end
            end
            return unpack44(r,2,r.n)
        end)
        M.contact_hook43_registered=ok3 and ret3~=false
        M.contact_hook44=M.contact_hook43_registered
    end
    if not M.contact_hook43_registered then return false, 'hook-contact-failed' end
    local cls = rawget(_G, 'CLASS')
    local action_sweep = type(cls) == 'table' and cls.ActionSweep
    if not action_sweep then return false, 'ActionSweep-unavailable' end
    local ok1, ret1 = pcall(core.hook_safe, core, action_sweep, '_reset_sweep_component', function(self)
        if core._ranged_push_observation25 and core._sd_sweep_receipt143 then
            pcall(core._sd_sweep_receipt143,"start",self)
        end
        if not enabled() then return end
        local owner = M.owner(self)
        if not M.accept(owner, local_unit()) then return end
        if replaying(self) then censor_replay(self);return end
        local component=rawget(self,'_weapon_action_component')
        local template=rawget(self,'_weapon_template')
        local seen=native_seen21[self]
        if seen and component and seen.template==template and seen.action==component.current_action_name
            and seen.start==component.start_t and seen.id==component.action_context_id then return end
        end_unresolved(local_native[self],"replaced")
        active[self]=nil;routes[self]=nil;local_native[self]=nil
        if type(component)=='table' and finite21(component.start_t) and context_id21(component.action_context_id) then
            local clock=core.smart_time
            local_native[self]={action=component.current_action_name,
                start=component.start_t,id=component.action_context_id,template=template,
                owner43=owner,epoch43=core._intent_epoch or 0,
                generation43=clock and type(clock.generation)=='function' and clock:generation(),
                simulation43=clock and type(clock.simulation_generation)=='function' and clock:simulation_generation()}
            native_seen21[self]=local_native[self]
        end
        local tx=core._smart_melee_chain_tx146
        if tx and component and template==tx.template_ref and tx.path[tx.step]
            and tx.path[tx.step].to==tx.goal and component.current_action_name==tx.goal
            and finite21(component.start_t) and context_id21(component.action_context_id)
            and component.start_t>tx.last_native_start then
            routes[self]={tx=tx,name=tx.goal,start=component.start_t,id=component.action_context_id}
        end
        local last_intent,pending=current_intent()
        local now=main_time()
        local intent,reason=M.select_native_intent_next14(
            pending,last_intent,component,template,core._intent_epoch,now,
            rawget(self,'_auto_completed')==true)
        local route_intent=core._sms and core._sms.route_sweep_intent139
            and core._sms.route_sweep_intent139(tx,owner,component,template,now)
        if route_intent then
            local route_reason=M.intent_reason_next11(route_intent,component,template,core._intent_epoch,now,false)
            if route_reason=='matched' then
                if intent or reason=='ambiguous-native-start' then
                    intent=nil;reason='ambiguous-native-start'
                else intent=route_intent;reason='matched' end
            end
        end
        if intent and not intent.route_receipt139 then
            local clock=core.smart_time
            if intent.owner_unit21~=owner or intent.slot21~='slot_primary'
                or not clock or intent.clock_generation21~=clock:generation()
                or intent.simulation_generation21~=clock:simulation_generation() then
                intent=nil;reason='intent-scope-changed'
            elseif not core._sms.fresh_context_r6
                or not core._sms.fresh_context_r6(intent.pre_context,component.action_context_id) then
                intent=nil;reason='intent-native-generation-mismatch'
            end
        end
        local counts=counters.reason_counts_next11
        counts[reason]=(counts[reason] or 0)+1
        if reason~='matched' then
            observation_serial21=observation_serial21+1
            local manual=last_intent and last_intent.manual_witness21==true
                and M.intent_reason_next11(last_intent,component,template,core._intent_epoch,now,
                    rawget(self,'_auto_completed')==true,'manual-proof')=='matched'
                and last_intent.input_source23=='physical_lmb' and last_intent or nil
            local candidate=not manual and mismatch_candidate21(pending,last_intent,component,
                template,core._intent_epoch,now,rawget(self,'_auto_completed')==true) or nil
            local source=manual or candidate
            local observation={event_id=string.format('NW21-%08d',observation_serial21),
                request_id21=source and source.request_id21,
                planned_action21=source and source.planned_action21,planned_kind21=source and source.planned_kind21,
                native_parser_key_next14=source and source.native_parser_key_next14,
                template_name=source and source.template or template and template.name,
                observed_action21=component and component.current_action_name,
                observed_kind21=M.native_kind21(template,source and source.pre_action21,component and component.current_action_name),
                observed_native_start21=component and component.start_t,
                goal=component and component.current_action_name,raw=component and component.used_input,
                manual_witness21=manual~=nil,route_origin='local_native_observation',
                correlation21=candidate and 'DIAGNOSTIC_CANDIDATE_ONLY' or manual and 'PHYSICAL_AND_NATIVE_IDENTITY' or 'UNKNOWN'}
            if source and core._sms and core._sms.copy_target_proof_next22 then
                core._sms.copy_target_proof_next22(observation,source)
            end
            if local_native[self] then local_native[self].trace21=observation end
            count_weapon_start(local_native[self],template,observation.observed_kind21,manual and 'manual_starts' or 'unknown_starts')
            if core._sms and core._sms.trace_swing146 then
                core._sms.trace_swing146(manual and 'MANUAL_NATIVE_STARTED' or candidate and 'UNMATCHED' or 'UNKNOWN',
                    observation,nil,now,nil,candidate and 'planned-action-native-action-mismatch' or reason)
            end
            return
        end
        intent.observed=1
        intent.observed_at_next13=now
        intent.native_context_id_next13=component.action_context_id
        intent.last_native_start=component.start_t
        intent.observed_native_start21=component.start_t
        intent.observed_action21=component.current_action_name
        intent.observed_kind21=M.native_kind21(template,intent.pre_action21,component.current_action_name)
        intent.correlation21='EXACT_CONFIRMED_INPUT_NATIVE_IDENTITY'
        count_weapon_start(local_native[self],template,intent.observed_kind21,'auto_starts')
        core._sms.trace_swing146('NATIVE_START',intent,nil,now,nil,'local ActionSweep start + context + raw')
        local clock=core.smart_time
        local slot={intent=intent,id=component.action_context_id,native_start=component.start_t,action=intent.action,
            owner_r8=owner,generation_r8=clock and type(clock.generation)=='function' and clock:generation(),
            simulation_r8=clock and type(clock.simulation_generation)=='function' and clock:simulation_generation()}
        active[self]=slot
        -- A proven route input owns finish timing, but carries no ordinary
        -- single-target planner learning claim. Use its existing local trace.
        if intent.route_receipt139 then return end
        local feedback=core._smart_outcomes22
        if feedback then
            local ok,swing=pcall(feedback.swing_begin,feedback,intent,self)
            if ok then slot.outcome=swing end
        end
        if core.smart_api then
            slot.outcome_request=core.smart_api:outcome_request('melee',owner,nil,
                {template=intent.template,variant=intent.combat_policy_variant,
                    armor=intent.armor,action=intent.action},3.0)
        end
        local effectiveness=(core.smart_api and core.smart_api:effectiveness())
        if effectiveness and effectiveness.telemetry then
            local d=tonumber(intent.distance) or 99
            effectiveness.telemetry.swing(owner,intent.target,
                {feature='SmartMelee',weapon=intent.template,zone='-',shape=intent.shape,
                    armor=intent.armor,
                    distance=d<2 and '1' or (d<3 and '2' or (d<5 and '3' or '4')),
                    scope='melee_target'},intent.action)
        end
        local lifecycle = (core.smart_api and core.smart_api:lifecycle())
        if lifecycle and type(lifecycle.begin)=='function' then
            local t=main_time()
            if lifecycle:begin(owner,intent,t) and core.smart_api then
                core.smart_api:publish('SmartMelee','action',
                    {type='melee',phase='native_sweep_begin',action=intent.action},.40,t)
            end
        end
    end)
    if not ok1 or ret1 == false then return false, 'hook-reset-failed' end
    -- A native server correction resets the sweep's counters independently
    -- of is_resimulating. The old observation cannot prove a complete trial.
    if type(action_sweep.server_correction_occurred)=='function' then
        core:hook_safe(action_sweep,'server_correction_occurred',function(self)
            if core._sweep_receipt143 and core._sd_sweep_receipt143 then
                pcall(core._sd_sweep_receipt143,"correction",self)
            end
            if active[self] or local_native[self] or routes[self] then censor_replay(self) end
        end)
    end
    if type(action_sweep.finish)=='function' then
        core:hook(action_sweep,'finish',function(func,self,reason,...)
            local previous=finishing43[self]
            finishing43[self]={reason=reason}
            local r=pack44(pcall(func,self,reason,...))
            finishing43[self]=previous
            if active[self] or local_native[self] or routes[self] then
                count43('termination43','NO_OBSERVED_WINDOW_TERMINAL')
                censor_replay(self) -- incomplete observation, not a successful sweep
            end
            if not r[1] then error(r[2],0) end
            if core._sweep_receipt143 and core._sd_sweep_receipt143 then
                pcall(core._sd_sweep_receipt143,"finish",self,reason)
            end
            return unpack44(r,2,r.n)
        end)
    end
    local ok2, ret2 = pcall(core.hook_safe, core, action_sweep, '_exit_damage_window',
        function(self, t, num_hit_enemies, aborted)
            if core._sweep_receipt143 and core._sd_sweep_receipt143 then
                pcall(core._sd_sweep_receipt143,"window",self,num_hit_enemies,aborted)
            end
            if replaying(self) then censor_replay(self);return end
            local route=routes[self];routes[self]=nil
            local native=local_native[self];local_native[self]=nil
            if not enabled() then end_unresolved(native,"censored");active[self]=nil;return end
            local slot = active[self]
            active[self] = nil
            local owner = M.owner(self)
            if not M.accept(owner, local_unit()) then
                end_unresolved(native,"identity_lost")
                counters.unattributed = counters.unattributed + 1
                return
            end
            local component=rawget(self,'_weapon_action_component')
            -- Preserve the historical combined aborted counters/learning gate.
            -- The independent window-terminal classification uses the actual
            -- native flag before the legacy early-window censor is applied.
            local native_abort43=aborted==true
            -- finish() also exits a partially executed damage window. Its
            -- native aborted flag denotes sweep penetration, not interruption.
            -- Match ActionSweep._is_within_damage_window's scaled clock.
            if aborted~=true and slot and component then
                local settings=rawget(self,'_action_settings')
                local scale=component.time_scale
                local end_t=settings and settings.damage_window_end
                local offset=settings and (settings.action_time_offset or 0)
                if finite21(t) and finite21(component.start_t) and finite21(scale) and scale>0
                    and finite21(end_t) and finite21(offset)
                    and t-component.start_t+offset/scale<=end_t/scale then
                    aborted=true
                end
            end
            local native_proven=native and component and
                native.action==component.current_action_name and
                native.start==component.start_t and native.id==component.action_context_id
            local row=native and native.r3_row
            if row then
                native.r3_row=nil
                if not native_proven then row.identity_lost=row.identity_lost+1
                else
                    row.finished=row.finished+1
                    if slot and slot.id==component.action_context_id and slot.native_start==component.start_t
                        and slot.action==component.current_action_name and slot.intent.epoch146==(core._intent_epoch or 0) then
                        row.auto_finished=row.auto_finished+1
                    end
                    local n=tonumber(num_hit_enemies)
                    local settings=rawget(self,'_action_settings')
                    local scale=component.time_scale
                    local ending=settings and settings.damage_window_end
                    local offset=settings and (settings.action_time_offset or 0)
                    local known=finite21(t) and finite21(component.start_t) and finite21(scale) and scale>0 and finite21(ending) and finite21(offset)
                    if aborted==true or (known and t-component.start_t+offset/scale<=ending/scale) then
                        row.aborted=row.aborted+1
                        if slot and slot.id==component.action_context_id and slot.native_start==component.start_t
                            and slot.action==component.current_action_name and slot.intent.epoch146==(core._intent_epoch or 0) then row.auto_aborted=row.auto_aborted+1 end
                    elseif not known then row.finish_unknown=row.finish_unknown+1
                    elseif finite21(n) and n>=0 and n<=255 then row.complete_contacts=row.complete_contacts+n
                    else row.invalid_hits=row.invalid_hits+1 end
                end
            end
            local clock43=core.smart_time
            local terminal_scope43=native_proven and native.owner43==owner and native.template==rawget(self,'_weapon_template')
                and native.epoch43==(core._intent_epoch or 0) and clock43
                and type(clock43.generation)=='function' and type(clock43.simulation_generation)=='function'
                and native.generation43~=nil and native.simulation43~=nil
                and native.generation43==clock43:generation() and native.simulation43==clock43:simulation_generation()
            if native_proven and not terminal_scope43 then count43('termination43','TERMINAL_SCOPE_RETIRED') end
            if native_proven then
                local ending=rawget(self,'_action_settings')
                local scale=component.time_scale
                local last=ending and ending.damage_window_end
                local offset=ending and (ending.action_time_offset or 0)
                local elapsed_known=finite21(t) and finite21(component.start_t) and finite21(scale)
                    and scale>0 and finite21(last) and finite21(offset)
                local past=elapsed_known and t-component.start_t+offset/scale>last/scale
                local finish=finishing43[self]
                local sweep=rawget(self,'_action_sweep_component')
                local reason43
                if finish then
                    if finish.reason=='action_complete' then reason43=not elapsed_known and 'ACTION_END_CLOCK_UNKNOWN' or past and 'NATURAL_ACTION_END' or 'NATIVE_EARLY_ACTION_END'
                    elseif finish.reason=='new_interrupting_action' or finish.reason=='hold_input_released' then reason43='NATIVE_ACTION_INTERRUPTION'
                    else reason43='OTHER_FINISH_REASON_UNKNOWN' end
                elseif sweep and sweep.is_sticky==true then reason43='HIT_STICKY_WINDOW_EXIT'
                elseif native_abort43 and type(self._all_sweeps_aborted)=='function' and self:_all_sweeps_aborted()==true then reason43='PENETRATION_TERMINATION'
                elseif past then reason43='NATURAL_WINDOW_END'
                else reason43='WINDOW_TERMINAL_UNKNOWN' end
                if terminal_scope43 then
                    count43('termination43',reason43)
                    if native_abort43 then count43('termination43','NATIVE_PENETRATION_FLAG') end
                    local n43=tonumber(num_hit_enemies)
                    if finite21(n43) and n43>=0 and n43<=255 then
                        counters.observed_contacts43=(counters.observed_contacts43 or 0)+n43
                    end
                end
                counters.local_native_windows_next10=counters.local_native_windows_next10+1
                local n=tonumber(num_hit_enemies)
                if n and n>=0 and n<=255 and n==n and aborted~=true then
                    counters.local_native_contacts_next10=counters.local_native_contacts_next10+n
                end
                -- active[self] was deliberately cleared above; compare the
                -- saved matched slot, not the already-reset table position.
                if not slot then
                    counters.unmatched_native_next10=counters.unmatched_native_next10+1
                    if n and n>0 and n<=255 and n==n and aborted~=true and native.trace21
                        and core._sms and core._sms.trace_swing146 then
                        core._sms.trace_swing146('CONTACT_OBSERVED',native.trace21,nil,main_time(),nil,
                            'local native contact; automation attribution unknown',n)
                    end
                end
            end
            local kills=rawget(self,'_is_server')==true and rawget(self,'_num_killed_enemies') or nil
            if route and not (slot and slot.intent.route_receipt139) and aborted~=true and component and component.current_action_name==route.name
                and component.start_t==route.start and component.action_context_id==route.id
                and core._sms and core._sms.route_contact146 then
                core._sms.route_contact146(route.tx,route.name,route.start,route.id,num_hit_enemies,main_time(),kills)
            end
            if not slot then return end
            if not component or component.current_action_name~=slot.action
                or component.action_context_id~=slot.id or component.start_t~=slot.native_start
                or slot.intent.epoch146~=(core._intent_epoch or 0) then
                -- Ownership was invalidated before the native end witness.
                -- An incomplete trial is UNKNOWN, never a target-specific miss.
                if slot.outcome then slot.outcome.aborted=true end
                return
            end
            local feedback=core._smart_outcomes22
            if slot.outcome and feedback then
                pcall(feedback.swing_end,feedback,slot.outcome,num_hit_enemies,aborted)
            end
            if aborted~=true then core._sms.swing_outcome146(slot.intent,main_time(),nil,num_hit_enemies,kills) end
            local hits = tonumber(num_hit_enemies)
            if not hits or hits < 0 or hits ~= hits or hits > 255 then return end
            if slot.intent.route_receipt139 then
                counters.local_windows=counters.local_windows+1
                counters.hits=counters.hits+hits
                if aborted==true then counters.aborted=counters.aborted+1 end
                return
            end
            local lifecycle = (core.smart_api and core.smart_api:lifecycle())
            if lifecycle and type(lifecycle.finish)=='function' then
                local t=main_time()
                if lifecycle:finish(owner,slot.action,t,hits,aborted) and core.smart_api then
                    core.smart_api:publish('SmartMelee','outcomes',
                        {type='melee',action=slot.action,contacts=hits,
                         aborted=aborted==true,verified=true},.50,t)
                end
            end
            local effectiveness=(core.smart_api and core.smart_api:effectiveness())
            if effectiveness and effectiveness.telemetry then
                effectiveness.telemetry.sweep_end(owner,slot.action,hits,aborted)
            end
            -- Native local-player sweep can prove any-contact vs no-contact.
            -- It is NOT a claim about target-specific HP damage or weakspots.
            if core.smart_api and slot.outcome_request and aborted~=true then
                local evidence=hits>0 and 'local_sweep_contact' or 'local_sweep_no_contact'
                local resolved,info=core.smart_api:outcome_resolve('melee',owner,nil,hits>0,evidence,slot.action,slot.outcome_request)
                if resolved and info then
                    core.smart_api:observe_validation('melee:'..tostring(info.template)..
                        '|armor:'..tostring(info.armor or 'unknown'),info.variant,hits>0,evidence)
                end
            end
            -- Basic owned-native evidence counters must work with detailed
            -- diagnostic logging disabled. Avoid false zero-sample reports.
            counters.local_windows = counters.local_windows + 1
            counters.hits = counters.hits + hits
            if aborted == true then counters.aborted = counters.aborted + 1 end
            local learn = (core.smart_api and core.smart_api:learning())
            if learn and type(learn.note) == 'function' then
                learn.note('SmartMelee', 'native_sweep_window')
                if hits > 0 then learn.note('SmartMelee', 'native_sweep_contact') end
                if aborted == true then learn.note('SmartMelee', 'native_sweep_aborted') end
            end
        end)
    if not ok2 or ret2 == false then return false, 'hook-exit-failed' end
    M.installed = true
    return true
end
return M
