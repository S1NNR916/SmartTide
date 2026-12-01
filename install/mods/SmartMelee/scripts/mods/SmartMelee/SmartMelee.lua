-- SmartCombatCore is a required module for all Smart* feature controllers.
assert(get_mod("SmartCombatCore"), "SmartMelee requires enabled SmartCombatCore")
-- Independently toggleable SmartSplit feature controller.
-- The authoritative input owner remains SmartCombatCore; no duplicate hooks.
local mod = get_mod("SmartMelee")
if mod and type(mod.info)=="function" then
    mod._smartfamily_release_id='SMARTFAMILY_NEXT22'
    mod:info('SMARTFAMILY_NEXT22 build=NEXT22_20261121 primary=NATIVE_CONTACT_FRONTIER camera=SWEEP_BEFORE_TURN clocks=TYPED_MAIN_GAMEPLAY_FIXED executor=CORE_OWNED_HOLD_RELEASE graph=VALIDATED_DEPENDENCIES telemetry=REQUEST_ACCEPT_NATIVE_CONTACT owners=EXISTING_CORE_DEFENSE_AIM partial=11 live=UNVERIFIED server_effect=UNKNOWN')
end
local function migrate_melee_defaults80()
    local marker = '_smartmelee80_new_defaults_applied'
    if mod:get(marker) == true then return end
    -- Only recognisable previous defaults are migrated; custom settings survive.
    local former = {
        {'smart_melee_aim_fov19', 3, 6},
        {'smart_melee_aim_strength19', 30, 100},
        {'smart_melee_aim_speed19', 10, 720},
    }
    for _, entry in ipairs(former) do
        local current = tonumber(mod:get(entry[1]))
        if current and math.abs(current - entry[2]) < .00001 then
            mod:set(entry[1], entry[3], false)
        end
    end
    mod:set(marker, true, false)
end
migrate_melee_defaults80()
-- HOTFIX102: migrate only the exact old default trio 6 / 100 / 720.
-- Do not change intentional custom values. This never checks bots or observers.
local function migrate_melee_defaults102()
    local marker = '_smartmelee102_defaults_8_100_720'
    if mod:get(marker) == true then return end
    local fov = tonumber(mod:get('smart_melee_aim_fov19'))
    local strength = tonumber(mod:get('smart_melee_aim_strength19'))
    local speed = tonumber(mod:get('smart_melee_aim_speed19'))
    if fov and strength and speed
        and math.abs(fov - 6) < .00001
        and math.abs(strength - 100) < .00001
        and math.abs(speed - 720) < .00001 then
        mod:set('smart_melee_aim_fov19', 8, false)
    end
    mod:set(marker, true, false)
end
migrate_melee_defaults102()

-- NEXT8: upgrade ONLY the exact old untouched slider tuple for the
-- selected Rage/Semi Rage preset. Partially customized settings stay untouched,
-- including manual FOV, strength and both off-FOV rates.
local function migrate_melee_presets_next8()
    local marker='_sm_next8_slider_defaults_migrated'
    if mod:get(marker)==true then return end
    local profile=mod:get('smart_melee_profile14614')
    local prior=profile=='semi_rage' and {9,65,1080,1440,1800}
        or profile=='rage' and {18,100,1080,1440,1800} or nil
    local keys={'smart_melee_aim_fov19','smart_melee_aim_strength19',
        'smart_melee_aim_speed19','smart_melee_rear360_speed14614',
        'smart_melee_rear360_urgent_speed14614'}
    local next_values={prior and prior[1] or 18,50,1600,1600,3000}
    if prior then
        local untouched=true
        for i=1,#keys do
            local v=tonumber(mod:get(keys[i]))
            if v==nil or math.abs(v-prior[i])>1e-5 then untouched=false;break end
        end
        if untouched then
            for i=1,#keys do mod:set(keys[i],next_values[i],false) end
        end
    end
    mod:set(marker,true,false)
end
migrate_melee_presets_next8()

-- HOTFIX146_14: separate persistent melee profile controller. Never reads,
-- edits or synchronises SmartAiming's settings. The preset definitions match
-- SmartAimProfiles.lua exactly; rear speeds are independent manual tuning.
local MELEE_PRESETS14614={legit={1.6,20,360},semi_rage={9,50,1600},rage={18,50,1600}}
local MELEE_KEYS14614={'smart_melee_aim_fov19','smart_melee_aim_strength19','smart_melee_aim_speed19'}
local CUSTOM_KEYS14614={'_sm14614_custom_fov','_sm14614_custom_strength','_sm14614_custom_speed'}
local profile_busy14614=false
local function melee_bound14614(value,default,min,max)
    local n=tonumber(value)
    if not n or n~=n or n==math.huge or n==-math.huge then n=default end
    return math.max(min,math.min(max,n))
end
local function melee_values14614()
    return {melee_bound14614(mod:get(MELEE_KEYS14614[1]),18,.1,18),
        melee_bound14614(mod:get(MELEE_KEYS14614[2]),50,0,100),
        melee_bound14614(mod:get(MELEE_KEYS14614[3]),1600,120,3000)}
end
local function melee_custom14614(save,values)
    if save then
        values=values or melee_values14614()
        for i=1,3 do mod:set(CUSTOM_KEYS14614[i],values[i],false) end
        return values
    end
    local v={}
    local d={18,50,1600}
    for i=1,3 do
        if mod:get(CUSTOM_KEYS14614[i])==nil then
            return melee_custom14614(true,melee_values14614())
        end
        v[i]=melee_bound14614(mod:get(CUSTOM_KEYS14614[i]),d[i],
            i==1 and .1 or i==2 and 0 or 120,i==1 and 18 or i==2 and 100 or 3000)
    end
    return v
end
local function melee_apply14614(values,with_speed)
    profile_busy14614=true
    local current=melee_values14614()
    for i=1,with_speed and 3 or 2 do
        if math.abs(current[i]-values[i])>1e-6 then mod:set(MELEE_KEYS14614[i],values[i],false) end
    end
    profile_busy14614=false
end
local function melee_init_profiles14614()
    local marker='_sm14614_initialized'
    if mod:get(marker)==true then
        local selection=mod:get('smart_melee_profile14614')
        if selection=='custom' then melee_custom14614(false)
        elseif MELEE_PRESETS14614[selection] then
            melee_custom14614(false)
            melee_apply14614(MELEE_PRESETS14614[selection],false)
        else
            mod:set('smart_melee_profile14614','custom',false)
            melee_custom14614(true)
        end
        return
    end
    local prior=melee_values14614()
    melee_custom14614(true,prior)
    local profile=mod:get('smart_melee_profile14614')
    -- Pre-profile 146_13 has no saved selection. Preserve any non-default
    -- legacy sliders, rather than force Rage onto an intentional custom FOV.
    local legacy=(math.abs(prior[1]-8)<1e-5 and math.abs(prior[2]-100)<1e-5
        and math.abs(prior[3]-720)<1e-5)
    local fresh=(math.abs(prior[1]-18)<1e-5 and math.abs(prior[2]-50)<1e-5
        and math.abs(prior[3]-1600)<1e-5)
    if not legacy and not fresh and profile=='rage' then
        profile='custom';mod:set('smart_melee_profile14614','custom',false)
    end
    if MELEE_PRESETS14614[profile] and profile~='custom' then
        -- The exact 146_13 default 8/100/720 is a legacy default, not an
        -- explicit user rate; only this exact triple may migrate to 1080.
        melee_apply14614(MELEE_PRESETS14614[profile],legacy)
    end
    mod:set(marker,true,false)
end
melee_init_profiles14614()
function mod.on_setting_changed(id)
    if profile_busy14614 then return end
    if id=='smart_melee_profile14614' then
        local choice=mod:get(id)
        if choice=='custom' then melee_apply14614(melee_custom14614(false),true)
        elseif MELEE_PRESETS14614[choice] then
            -- Explicit Semi Rage / Rage selection applies the five slider
            -- defaults shown in the UI. The rear360 enable/disable toggle is
            -- NEVER changed; restoring an existing profile does not rewrite
            -- independently tuned slider values.
            melee_apply14614(MELEE_PRESETS14614[choice],choice~='legit')
            if choice=='semi_rage' or choice=='rage' then
                if tonumber(mod:get('smart_melee_rear360_speed14614'))~=1600 then
                    mod:set('smart_melee_rear360_speed14614',1600,false)
                end
                if tonumber(mod:get('smart_melee_rear360_urgent_speed14614'))~=3000 then
                    mod:set('smart_melee_rear360_urgent_speed14614',3000,false)
                end
            end
        end
    elseif id==MELEE_KEYS14614[1] or id==MELEE_KEYS14614[2]
        or id==MELEE_KEYS14614[3] then
        melee_custom14614(true)
        if id~=MELEE_KEYS14614[3] and mod:get('smart_melee_profile14614')~='custom' then
            mod:set('smart_melee_profile14614','custom',false)
        end
    end
end
function mod.smartmelee_profile14614_status()
    return {selected=mod:get('smart_melee_profile14614'),values=melee_values14614(),
        custom=melee_custom14614(false),rear_speed=mod:get('smart_melee_rear360_speed14614'),
        urgent_speed=mod:get('smart_melee_rear360_urgent_speed14614'),
        independent_of_smarta=true}
end
local function core()
    local ok, value = pcall(get_mod, "SmartCombatCore")
    return ok and value or nil
end
function mod.smartcombat_status()
    local rt = core()
    return { feature = "SmartMelee", maturity = "ALPHA", specials_maturity = "ALPHA", enabled = mod:is_enabled(),
        core_ready = rt ~= nil and rt._active == true }
end
mod.on_disabled = function()
    local rt = core()
    if rt and type(rt._smart_feature_disabled) == "function" then
        rt._smart_feature_disabled("SmartMelee")
    end
end

-- HOTFIX19 runtime diagnostics: estimates are not server-confirmed damage.
local private_chat19
mod:hook_safe("ConstantElementChat","_handle_input",function(chat)
    if chat and type(chat._add_message)=="function" then private_chat19=chat end
end)
function mod.smartmelee_priority_candidate146(player_unit,now)
    local c=core()
    if mod:is_enabled() and c and c._sms and c._sms.priority_candidate146 then
        return c._sms.priority_candidate146(player_unit,now)
    end
end

mod:command("smartmelee_plan_status","Selected native combo / damage / charge forecast",function()
    local c=core();local p=c and c._smart_melee_plan or {};local d=p.decision_engine or {};local f=p.first or {}
    local pred=d.first_prediction or {};local ctx=p.context or {};local observed=c and c._last_charge_evidence19 or {}
    local path={};for _,e in ipairs(p.sequence or {}) do path[#path+1]=tostring(e.action_name) end
    local text=string.format("SmartMelee19 target=%s combo=%s first_hp_est=%s group_dps_est=%s ttk_est=%s hold=%s windup_stacks_est=%s charges=%s continued=%s last_observed_stacks=%s; estimates, not confirmed hits",
        tostring(ctx.status and ctx.status.name or '-'),table.concat(path,'>'),tostring(pred.primary or '-'),
        tostring(d.expected_dps or '-'),tostring(d.target_ttk or '-'),tostring(f._sms_charge_hold or '-'),
        tostring(f._sms_future_stacks19 or '-'),tostring(ctx.special_charges or '-'),tostring(d.continued19),tostring(observed.observed or 'unknown'))
    local charge26=p.power_charge26
    if charge26 then
        text=text..string.format(" | CHARGE26 real_hold=%s tier=%s hp_damage_est=%s hits_est=%s reason=%s; native-sweep log confirms actual action",
            tostring(charge26.hold),tostring(charge26.stacks),tostring(charge26.damage),tostring(charge26.hits),tostring(charge26.reason))
    end
    local aim=get_mod("SmartAiming")
    local gate=aim and aim._melee_gate20 or {}
    text=text..string.format(" | melee_aim20=%s range_m=%s physical_lmb_only=%s",tostring(gate.reason or 'not-sampled'),
        tostring(gate.range or 'unknown'),tostring(gate.lmb_only))
    local perf=d.stats or {}
    text=text..string.format(" | COMBO32 expanded=%s/%s projected=%s/%s budget_limited=%s normal_baseline=%s",
        tostring(perf.expanded or '-'),tostring(perf.expansion_limit or '-'),
        tostring(perf.evaluated or '-'),tostring(perf.projection_limit or '-'),
        tostring(perf.budget27 or false),tostring(d.baseline_status28 or '-'))
    mod:info("%s",text)
    if private_chat19 then local ok,k=pcall(require,"scripts/foundation/managers/chat/chat_manager_constants")
        if ok and k.ChannelTag then pcall(private_chat19._add_message,private_chat19,text,"[SmartMelee]",k.ChannelTag.PRIVATE) end
    end
end)

-- HOTFIX23 read-only, local diagnostics. No automatic chat messages.
-- Read-only, on-demand view of bounded native START/WINDOW/RECOVERY evidence.
-- This does not log player IDs, victim units or per-frame world state.
mod:command('smartmelee_native_lifecycle146','Last 24 native melee special transitions (local only)',function()
    local c=core()
    local f=c and c._sms and c._sms.special_lifecycle_snapshot146
    local snapshot=type(f)=='function' and f() or {events={},counters={}}
    local events=snapshot.events or {}
    mod:info('SMARTMELEE_NATIVE146 events=%d pending=%s direct_pending=%s contact=UNKNOWN damage=UNKNOWN',
        #events,tostring(snapshot.pending),tostring(snapshot.direct_pending))
    for i=1,#events do
        local e=events[i]
        mod:info('SMARTMELEE_NATIVE146 stage=%s weapon=%s action=%s t=%.3f',
            tostring(e.stage),tostring(e.weapon),tostring(e.action),tonumber(e.at) or 0)
    end
end)

mod:command("smartmelee_trigger_status","Melee trigger permission and safety reasons",function()
    local c=core();local t=c and c._melee_trigger23
    local d=t and t:summary() or {};local s=d.stats or {}
    local text=string.format("SmartMelee23 trigger=%s active=%s reason=%s eligible_frames=%s executor_frames=%s cancel_requests=%s errors=%s; not hit counters",
        tostring(d.enabled==true),tostring(d.active==true),tostring(d.reason or "unavailable"),
        tostring(s.eligible_frames or 0),tostring(s.executor_frames or 0),tostring(s.cancels_requested or 0),tostring(s.errors or 0))
    mod:info("%s",text)
    if private_chat19 then local ok,k=pcall(require,"scripts/foundation/managers/chat/chat_manager_constants")
        if ok and k.ChannelTag then pcall(private_chat19._add_message,private_chat19,text,"[SmartMelee]",k.ChannelTag.PRIVATE) end
    end
end)
mod:info("SMARTFAMILY HOTFIX32 build=4.7.10.72 powersword-p3=COMBO32-bounded-continuation+resource-budget+real-charge-clock paired=STANCE32 melee_input=unified-LMB-trigger contact=native-sweep-volume trigger=controlled-setting owner=existing-Core learning=existing-HOTFIX22")

-- HOTFIX33: explicit read-only funnel: targets -> Core-eligible -> camera-steered.
mod:command('smartmelee_aim_status','Melee camera aim reasons (read only)',function()
    local aim=get_mod('SmartAiming')
    local a=aim and aim._melee_aim_diag33 or {}
    local s=aim and aim._stats or {}
    local g=aim and aim._melee_gate20 or {}
    local c=core()
    local src=c and c._smart_melee_aim_source33 or {}
    local r={}
    for name,value in pairs(a.rejected or {}) do r[#r+1]={key=name,count=value} end
    table.sort(r,function(x,y) return x.count>y.count end)
    local top={}
    for i=1,math.min(5,#r)do top[#top+1]=r[i].key..':'..tostring(r[i].count) end
    local text=string.format('MeleeAim33 sensor_frames=%s assist_frames=%s checks=%s plan_eligible=%s applied=%s last_gate=%s raw_lmb=%s core_mode=%s top_rejects=%s',
        tostring(s.melee_target_sensor_frames or 0),tostring(s.melee_counter_assist_frames or 0),
        tostring(a.checks or 0),tostring(a.allowed or 0),tostring(a.applied or 0),
        tostring(g.reason or '-'),tostring(src.physical),tostring(c and c._smart_melee_rmb_mode),
        table.concat(top,','))
    mod:info('%s',text)
    if private_chat19 then local ok,k=pcall(require,'scripts/foundation/managers/chat/chat_manager_constants')
        if ok and k.ChannelTag then pcall(private_chat19._add_message,private_chat19,text,'[SmartMelee]',k.ChannelTag.PRIVATE) end
    end
end)
mod:command('smartmelee_sweep43_status','HOTFIX43 melee group swing and focus diagnostics',function()
    local aim=get_mod('SmartAiming')
    local g=aim and aim._melee_sweep43 or {}
    local stats=g.stats or {}
    local gate=aim and aim._melee_gate20 or {}
    local diag=aim and aim._melee_aim_diag33 or {}
    local msg=string.format('SWEEP43 crowd_scans=%s precision_scans=%s normal_scans=%s turns=%s group_applied=%s group_yields=%s side_yields=%s budget_yields=%s no_gain=%s protected=%s last_gate=%s groups=%s; predicts coverage only, not server hits',
        tostring(stats.crowd or 0),tostring(stats.precision or 0),tostring(stats.normal or 0),
        tostring(stats.turns or 0),tostring(diag.group_applied or 0),tostring(diag.group_yield or 0),
        tostring(stats.side_pressure or 0),tostring(stats.budget_yield or 0),tostring(stats.no_gain or 0),tostring(stats.protected or 0),
        tostring(gate.reason or '-'),tostring(gate.group_count or '-'))
    mod:info('%s',msg)
    if private_chat19 then
        local ok,k=pcall(require,'scripts/foundation/managers/chat/chat_manager_constants')
        if ok and k.ChannelTag then pcall(private_chat19._add_message,private_chat19,msg,'[SmartMelee]',k.ChannelTag.PRIVATE) end
    end
end)
mod:info('SMARTFAMILY HOTFIX43 build=4.7.10.83 melee=swept-group-coverage+manual-elite-focus+native-range; no forced locomotion')
mod:info('HOTFIX146_27 MELEE: native action value over timed lock; gentle normal turns, urgent confirmed rear defense only; manual mouse first; no weapon switch')
mod:info('SMARTMELEE_STAGE5_NEXT release=HOTFIX146_27_NEXT source=Darktide_1.13.4 owner=SmartMelee/CoreInputCache sprint_release=CORE_NEXT6_CONTRACT_LIVE_UNVERIFIED no_second_hook=true action_start=observed_only contact=UNKNOWN effect=UNKNOWN')
-- NEXT2 build fingerprint: source-only transactional and sensor repairs.
-- This marker is diagnostic; it does not declare native hit/effect verification.
mod:info('SMARTFAMILY_NEXT9 build=NEXT9_20261120 planner=BEAM_FIRST_KIND_DIVERSITY+DISTINCT_NATIVE_CHARGE_VARIANTS next8=STABLE speed_slider=HONORED_AFTER_OWNER_APPROVAL shield_exposed_same_unit=RAY_GATED kill_objective=EXPECTED_TTK_AND_MULTI_TARGET core=NEXT6_PRESERVED defense=UNCHANGED evidence=OFFLINE_TESTED live=UNVERIFIED server_effect=UNKNOWN')
mod:info('SMARTFAMILY_NEXT10 build=NEXT10_20261120 planner=NATIVE_ARMOR_TIMELINE_3_TARGETS+ROOT_FAIR_BUDGET+POWERSWORD_GROUP core=NATIVE_MELEE_REPORT_BRIDGE diagnostics=LOCAL_NATIVE_VS_AUTO_VS_DAMAGE defense=UNCHANGED evidence=OFFLINE_TESTED live=UNVERIFIED server_effect=UNKNOWN')
    mod:info('SMARTFAMILY_NEXT12 build=NEXT12_20261120 planner=GROUP_CLEAR_TTK+NO_FALSE_GROUP_CLEAR+TERMINAL_PRUNE hp_breakpoints=HALF_HP evidence=OFFLINE_ONLY server_effect=UNKNOWN')
mod:info('SMARTFAMILY_NEXT13 planner=ARMOR_GATED_FAST_TIE correlation=PARSER_DECLARED_RAW+OBSERVED_START+REPORT_WINDOW aiming=RAY_VERIFIED_HEAD_TTK evidence=OFFLINE_ONLY live=UNVERIFIED')
mod:info('SMARTFAMILY_NEXT14 build=4.7.10.84 correlation=EXACT_NATIVE_USED_INPUTS+BOUNDED_INTENT_LEDGER+MANUAL_VETO diagnostics=UNMATCHED_FIX aim=UNKNOWN_HP_EXPECTED_DPS+HEAD_TTK evidence=OFFLINE_TESTED live=UNVERIFIED')
mod:info('SMARTFAMILY_NEXT15 build=4.7.10.85 planner=OUTCOME_WISE_EXPECTED_HP+BOUNDED_EVALUATIONS+SCENE_CACHE_REVALIDATION+NEAREST_CLEAVE native_reports=AMBIGUOUS_FAIL_CLOSED diagnostics=LIGHT_HEAVY_COUNTERFACTUAL evidence=OFFLINE_TESTED live=UNVERIFIED')
mod:info('SMARTFAMILY_NEXT11 build=NEXT11_20261120 planner=LETHAL_BREAKPOINT_NO_OVERKILL+FRESH_FINISHER_HP+NATIVE_HOLD_COMMIT aiming=HP_REPLAN_RELIABLE_HITZONE telemetry=STRICT_REASONS proof=OFFLINE_TESTED live=UNVERIFIED server_effect=UNKNOWN')
-- NEXT4 read-only, on-demand local route evidence. This command cannot send
-- combat input or change other modules. The optional setting controls live logs;
-- the 48-entry local ring is always bounded for post-action inspection.
mod:command('smartmelee_next4_live_status','NEXT4 local parser/action evidence (up to 16 events)',function()
    local c=core()
    local snapshot=c and c._sms and c._sms.next4_live_diagnostics
        and c._sms.next4_live_diagnostics() or nil
    if not snapshot then
        mod:info('SMARTMELEE_NEXT4_LIVE unavailable: Core has not loaded SmartMelee route component')
        return
    end
    local events=snapshot.events or {}
    mod:info('SMARTMELEE_NEXT4_LIVE build=%s enabled=%s buffered=%d capacity=%s captured=%s evicted=%s logged=%s native_start=OBSERVED_ONLY contact=LOCAL_ONLY server_effect=UNKNOWN',
        tostring(snapshot.build),tostring(snapshot.enabled),#events,
        tostring(snapshot.capacity),tostring(snapshot.captured),
        tostring(snapshot.evicted),tostring(snapshot.logged))
    for i=math.max(1,#events-15),#events do
        local e=events[i]
        mod:info('SMARTMELEE_NEXT4_LIVE event_id=%s stage=%s template=%s action=%s key=%s input=%s owner=%s evidence=%s reason=%s effect=UNKNOWN decision_id=%s plan_generation=%s source_generation=%s source_main=%s epoch=%s geometry=%s selected_action=%s native_reach=%s candidate_count=%s proposed_target=%s previous_target=%s target_distance=%s reticle_distance=%s target_angle=%s los=%s first_surface=%s needs_turn=%s actual_yaw=%s manual_override=%s defense_veto=%s observed_contact_target=UNKNOWN',
            tostring(e.event_id),tostring(e.stage),tostring(e.template),
            tostring(e.action),tostring(e.parser_key),tostring(e.parser_raw),
            tostring(e.owner),tostring(e.evidence),tostring(e.reason),
            tostring(e.decision_id22 or 'UNKNOWN'),tostring(e.plan_generation22 or 'UNKNOWN'),
            tostring(e.source_generation22 or 'UNKNOWN'),tostring(e.source_at22 or 'UNKNOWN'),
            tostring(e.epoch22 or 'UNKNOWN'),tostring(e.geometry22 or 'UNKNOWN'),
            tostring(e.selected_action22 or 'UNKNOWN'),tostring(e.native_reach22 or 'UNKNOWN'),
            tostring(e.candidate_count22 or 'UNKNOWN'),tostring(e.target_id22 or 'UNKNOWN'),
            tostring(e.previous_target_id22 or 'UNKNOWN'),tostring(e.target_distance22 or 'UNKNOWN'),
            tostring(e.reticle_distance22 or 'UNKNOWN'),tostring(e.target_angle22 or 'UNKNOWN'),
            tostring(e.los22 or 'UNKNOWN'),tostring(e.first_surface22),tostring(e.needs_turn22),
            tostring(e.actual_yaw22 or 'UNKNOWN'),tostring(e.manual_override22 or 'UNKNOWN'),
            tostring(e.defense_veto22 or 'UNKNOWN'))
    end
end)

mod:command('smartmelee_sprint26_status','Read-only sprint/native-state evidence and external ownership blocker',function()
    local c=core()
    local t=c and c._melee_trigger23
    local d=t and t:summary() or {}
    local s=d.sprint or {}
    mod:info('SMARTMELEE_SPRINT26 detected=%s exit_requests=%s confirmed=%s native_started=%s contacts=%s server_effects=%s last_reason=%s contract=%s',
        tostring(s.detected or 0),tostring(s.exit_requests or 0),
        tostring(s.exit_confirmed or 0),tostring(s.native_started or 0),
        tostring(s.contacts or 0),tostring(s.server_effects or 0),
        tostring(s.reason or 'UNKNOWN'),tostring(s.exit_owner_contract or 'UNKNOWN'))
    for _,e in ipairs(s.events or {}) do
        mod:info('SMARTMELEE_SPRINT26 stage=%s t=%s reason=%s',tostring(e.stage),
            tostring(e.at),tostring(e.reason))
    end
end)
-- The previously printed default-trigger=OFF line is historic and not the
-- live setting. Show the actual saved toggles when the mod starts.
mod:info('SMARTMELEE14627 STARTUP profile=%s auto_trigger_setting=%s auto_combo_setting=%s aim_setting=%s lmb_only=%s; native_attack_start=NOT_YET_OBSERVED',
    tostring(mod:get('smart_melee_profile14614')),
    tostring(mod:get('smart_melee_trigger23')),
    tostring(mod:get('smart_melee_lmb_combo')),
    tostring(mod:get('smart_melee_aim19')),
    tostring(mod:get('smart_melee_aim_lmb_only20')))
mod:command('smartmelee_value14627_status','Read-only native melee turn and trigger diagnosis',function()
    local c=core();local a=get_mod('SmartAiming')
    local t=c and c._melee_trigger23
    local report=t and t:summary() or {};local stats=report.stats or {}
    local blocked=report.blocked or {};local reasons={}
    for reason,count in pairs(blocked) do reasons[#reasons+1]={reason=reason,count=count} end
    table.sort(reasons,function(x,y) return x.count>y.count end)
    local top={}
    for i=1,math.min(6,#reasons) do
        top[#top+1]=reasons[i].reason..':'..tostring(reasons[i].count)
    end
    local focus=a and a._melee_close360_identity14624
    local assist=a and a._melee_aim_diag33 or {}
    mod:info('SMARTMELEE14627 STATUS release=146_27 enabled=%s auto_trigger_setting=%s auto_combo_setting=%s aim_enabled=%s trigger=%s reason=%s native_eligible=%s executor_frames=%s owned_input=%s gentle_or_urgent_turns=%s emergency_turns=%s mouse_yields=%s focus_lane=%s value_reason=%s native_group_handoffs=%s focus_visible=%s top_denies=%s',
        tostring(mod:is_enabled()),tostring(mod:get('smart_melee_trigger23')),
        tostring(mod:get('smart_melee_lmb_combo')),tostring(mod:get('smart_melee_aim19')),
        tostring(report.enabled),tostring(report.reason),tostring(stats.eligible_frames or 0),
        tostring(stats.executor_frames or 0),tostring(stats.owned_input_frames or 0),
        tostring(a and a._melee_close360_turns14624 or 0),
        tostring(a and a._melee_value14627_emergency_turns or 0),
        tostring(a and a._melee_value14627_manual_yields or 0),
        tostring(a and a._melee_close360_last_lane14625 or '-'),
        tostring(a and a._melee_value14627_last_reason or '-'),
        tostring(assist.group_native_handoff14627 or 0),
        tostring(focus and focus.unit~=nil),table.concat(top,','))
    local plan_reasons={}
    for reason,count in pairs(report.plan_reasons or {}) do
        plan_reasons[#plan_reasons+1]=reason..':'..tostring(count)
    end
    table.sort(plan_reasons)
    mod:info('SMARTMELEE142 PLAN_CACHE hits=%d negative_hits=%d final_no_plan=%s',
        tonumber(c and c._smart_melee_plan_cache_hits135) or 0,
        tonumber(c and c._smart_melee_plan_cache_negative_hits142) or 0,table.concat(plan_reasons,','))
end)

mod:info('SMARTFAMILY HOTFIX33 build=4.7.10.73 native-LMB-aim-handoff=true EOR-curved=true pre30-spare-block=true P3-planner=COMBO32-preserved')
mod:info('SMARTFAMILY HOTFIX35 build=4.7.10.75 melee-aim-fov-max=18 default-profile=RAGE melee-motion-calibration-default=ON melee-lmb-only-default=OFF saved-settings-preserved=true')
