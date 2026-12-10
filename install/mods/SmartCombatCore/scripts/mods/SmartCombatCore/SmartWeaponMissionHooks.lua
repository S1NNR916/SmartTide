-- HOTFIX21 passive native observers. Original calls, returns, damage and inputs preserved.
local M={}
local unpack=unpack or table.unpack
local function pack(...) return {n=select('#',...),...} end
local function call(obj,name,...)
    local fn=obj and obj[name];if type(fn)~='function' then return nil end
    local ok,v=pcall(fn,obj,...);if ok then return v end
end
local function finite(n) return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
local function clock() return call(Managers and Managers.time,'time','main') or 0 end
local function ext(u,k) if u and ScriptUnit and ScriptUnit.has_extension then
    local ok,v=pcall(ScriptUnit.has_extension,u,k);if ok then return v end end end
local function comp(u,k) return call(ext(u,'unit_data_system'),'read_component',k) end
local function hash(s)
    local h=2166136261
    for i=1,#s do h=(h*33+s:byte(i))%4294967291 end
    return string.format('%08x',h)
end
local function str(s) if type(s)=='string' then return s:sub(1,160) end end
local function canonical(v,d)
    d=d or 0;if d>5 then return '' end
    if type(v)~='table' then return type(v)=='string' and v or (finite(v) or type(v)=='boolean') and tostring(v) or '' end
    local keys={};for k in pairs(v) do if type(k)=='string' or type(k)=='number' then keys[#keys+1]=k end end
    table.sort(keys,function(a,b)return tostring(a)<tostring(b) end)
    local out={};for i=1,math.min(128,#keys) do local k=keys[i];out[#out+1]=tostring(k)..'='..canonical(v[k],d+1) end
    return table.concat(out,';')
end
local function target_info(unit)
    local b=call(ext(unit,'unit_data_system'),'breed')
    if not b then return {breed='unknown',category='unknown',enemy=nil} end
    local tags=b.tags or {}
    if b.breed_type~='minion' then return {breed=b.name or 'non_minion',category='other',enemy=false} end
    local cat=(tags.monster or tags.boss or tags.captain) and 'boss'
        or tags.special and 'special' or tags.elite and 'elite' or 'horde'
    return {breed=b.name or 'unknown',category=cat,enemy=true}
end
local function profiles(t,out,depth,seen)
    if type(t)~='table' or (depth or 0)>6 then return end
    seen=seen or {};if seen[t] then return end;seen[t]=true
    local count=0
    for k,v in pairs(t) do
        count=count+1;if count>512 then break end
        local key=tostring(k)
        if key:find('damage_profile',1,true) then
            if type(v)=='table' and type(v.name)=='string' then out[v.name]=true
            elseif type(v)=='string' then out[v]=true end
        elseif type(v)=='table' and not key:find('sweep',1,true) and not key:find('matrix',1,true) then
            profiles(v,out,(depth or 0)+1,seen)
        end
    end
end
local function phase(settings,name,template)
    local k=tostring(settings and settings.kind or ''):lower();name=tostring(name or ''):lower()
    if k:find('reload',1,true) or name:find('reload',1,true) or k:find('vent',1,true) then return 'reload',false,true end
    if k=='windup' or k:find('charge',1,true) then return 'windup',true,false end
    if k=='sweep' or k:find('shoot',1,true) or k:find('flamer',1,true) or k:find('chain_lightning',1,true)
        or k:find('smite',1,true) then return 'attack',true,false end
    if name:find('special',1,true) and (k:find('toggle',1,true) or k:find('activate',1,true) or name=='action_special_activate' or name=='action_special_deactivate') then
        if template and tostring(template.name):find('transonic_sword_transonic_knife',1,true) then return 'stance',false,true end
        return 'activation',false,true
    end
    if k:find('block',1,true) or name:find('block',1,true) then return 'block',false,false end
    if name:find('special',1,true) then
        if template and (template.alternate_weapon_template or tostring(template.name):find('transonic_sword_transonic_knife',1,true)) then return 'stance',false,true end
        return 'activation',false,true
    end
    if k:find('wield',1,true) or name:find('wield',1,true) then return 'swap',false,true end
    if k:find('aim',1,true) or name:find('aim',1,true) then return 'aim',false,false end
    return 'recovery',false,false
end
M.hash=hash;M.target_info=target_info;M.phase=phase
function M.install(core,hook_owner)
    assert(hook_owner and hook_owner~=core, "SmartWeaponReports requires an independent DMF hook owner")
    if core._weapon_missions21 then
        assert(core._weapon_missions21.ready, "Telemetry initialization incomplete; restart required")
        return core._weapon_missions21
    end
    local Factory=core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartWeaponMissionMetrics')
    local Stream=core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartWeaponMissionExport')
    local metrics=Factory.new()
    local api={metrics=metrics,errors=0,hook_status={},pending_reports={},weapons={},scene=false,scene_name=nil}
    core._weapon_missions21=api
    local stream=Stream.new(core);api.stream=stream
    local feedback22
    local ok22,service22=pcall(function()
        return core:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartOutcomeBridge').install(core)
    end)
    if ok22 then feedback22=service22
    else core:warning('SMARTOUTCOME22 unavailable; weapon reporting unchanged: %s',tostring(service22)) end
    local actions=setmetatable({},{__mode='k'})
    local contacts=setmetatable({},{__mode='k'})
    local recent_profiles={}
    local active_attack,active_emission=nil,nil
    local shells=setmetatable({},{__mode='k'})
    local inv_cache,known_names,unit_cache={}, setmetatable({},{__mode='k'}),nil
    local weapon_cache=setmetatable({},{__mode="k"})
    local info_cache=setmetatable({},{__mode="k"})
    local function info(u)
        local value=target_info(u)
        if u and value.enemy~=nil then info_cache[u]=value end
        return (u and info_cache[u]) or value
    end
    local next_inventory=0;local next_tick=0;local next_ensure=0;local next_metadata=0
    local player_cached,player_at=nil,-100
    local function player()
        local now=clock()
        if not player_cached or now<player_at or now-player_at>.25 then
            player_cached=call(Managers and Managers.player,'local_player_safe',1);player_at=now
        end
        return player_cached
    end
    local function owner() local p=player();return p and p.player_unit end
    local function valid_action(a)
        if not metrics.run or not a or a._is_local_unit~=true or a._player_unit~=owner() then return false end
        local r=a._unit_data_extension and a._unit_data_extension.is_resimulating
        if type(r)=='function' then r=call(a._unit_data_extension,'is_resimulating') end
        return not r
    end
    local function safely(fn,...)
        local r=pack(pcall(fn,...))
        if not r[1] then
            api.errors=api.errors+1
            if metrics.run then metrics.run.coverage.observer_errors=metrics.run.coverage.observer_errors+1 end
            if api.errors<=5 then core:warning('SMARTWEAPON21 observer skipped: %s',tostring(r[2])) end
            return nil
        end
        return unpack(r,2,r.n)
    end
    local function build_meta()
        local p=player();local profile=call(p,'profile') or {}
        return {archetype=type(profile.archetype)=='table' and profile.archetype.name or str(profile.archetype) or 'unknown',
            talent_signature=hash(canonical(profile.talents or {})),level=profile.current_level}
    end
    local function identify(w,slot)
        if not metrics.run or not w or (slot~='slot_primary' and slot~='slot_secondary') then return nil end
        local cached=weapon_cache[w]
        if cached and cached.item==w.item and cached.template==w.weapon_template and clock()-cached.at<=1 and metrics.rows[cached.key] then return cached.key end
        local item=w.item or {};local template=w.weapon_template or {}
        local name=template.name or item.weapon_template or 'unknown_weapon'
        if type(name)~='string' then name='unknown_weapon' end
        local details={name=str(item.name),rarity=item.rarity,power_level=item.power_level,
            item_level=item.item_level,base_stats=item.base_stats,traits=item.traits,perks=item.perks}
        -- Export only a fingerprint of inventory metadata; no account/player identifiers.
        local sig=hash(canonical(details));local gear=item.gear_id or item.id
        local gear_identity=gear and tostring(gear) or nil
        local gref=gear_identity and hash(gear_identity) or hash(tostring(w.weapon_unit or w))
        local build=build_meta()
        local key=slot..'|'..name..'|'..gref..'|'..sig..'|'..build.talent_signature..'|'..tostring(build.archetype)
        if not api.weapons[key] then
            local meta={key=key,slot=slot,kind=slot=='slot_primary' and 'melee' or 'ranged',
                template=name,item_name=str(item.name),gear_ref=gref,gear_ref_quality=gear and 'native-id-hash' or 'session-object-hash',
                configuration_signature=sig,build=build,rarity=finite(item.rarity) and item.rarity or nil}
            if not metrics:register(meta) then return nil end
            -- Telemetry needs the identity for matching, never the full item
            -- snapshot or a copy of the complete template's profile list.
            api.weapons[key]={meta=meta,gear_identity=gear_identity,slot=slot}
        end
        weapon_cache[w]={key=key,item=w.item,template=w.weapon_template,at=clock()}
        known_names[item]=key
        return key
    end
    local function action_name(a,s)
        local name=a._weapon_action_component and a._weapon_action_component.current_action_name
        local list=a._weapon_template and a._weapon_template.actions
        if name and list and list[name]==s then return name end
        for k,v in pairs(list or {}) do if v==s then return k end end
        return name or (s and s.name) or 'unknown_action'
    end
    local function focus()
        local aim=type(get_mod)=='function' and get_mod('SmartAiming')
        local t=aim and aim._target
        local u=t and not t.objective and t.unit or core._smart_melee_target_unit
        return info(u).category
    end
    local function origin(a)
        local t=clock();local it=core._smart_melee_last_intent
        if a and a._wielded_slot=='slot_primary' and type(it)=='table' and
            it.action==action_name(a,a._action_settings) and finite(it.start) and t-it.start>=0 and t-it.start<2 then
            return 'automation_linked'
        end
        local aim=type(get_mod)=='function' and get_mod('SmartAiming')
        local auth=aim and aim._shot_auto_authorization13
        if auth and finite(auth.t) and t-auth.t>=0 and t-auth.t<.15 and auth.player==owner() and a and a._weapon_template and auth.weapon==a._weapon_template.name then return 'automation_linked' end
        return 'manual_or_unmatched'
    end
    local function certificate(a)
        if not valid_action(a) then return nil end
        local k=identify(a._weapon,a._wielded_slot)
        return k and {key=k,action=action_name(a,a._action_settings),origin=origin(a),focus_category=focus(),t=clock(),slot=a._wielded_slot} or nil
    end
    function api:observe_native_emission(action,receipt)
        if not metrics.run or not hook_owner:is_enabled() or not valid_action(action) then return end
        local key=identify(action._weapon,receipt.slot)
        if not key then return end
        local metric=receipt.origin=='native_handoff' and 'exact_handoff_emissions' or 'exact_owned_emissions'
        metrics:count(key,metric)
        if receipt.ammo_debit~=nil then
            metrics:count(key,'exact_ammo_payment_events')
            metrics:count(key,'exact_ammo_debit',receipt.ammo_debit)
        end
        if receipt.native_stat then metrics:count(key,'exact_native_stat_events') end
    end
    local function emit_profiles(key,ps,t,action,from,focus_cat)
        for p in pairs(ps) do
            recent_profiles[p]=recent_profiles[p] or {}
            recent_profiles[p][key]={t=t,action=action,origin=from,focus_category=focus_cat}
        end
    end
    local function refresh_inventory(force)
        local now=clock();if not metrics.run or not force and now<next_inventory then return end
        next_inventory=now+1
        local unit=owner();if not unit then return end
        local we=ext(unit,'weapon_system');local ws=we and we._weapons
        if not ws then return end
        for _,slot in ipairs({'slot_primary','slot_secondary'}) do
            inv_cache[slot]=identify(ws[slot],slot)
        end
        unit_cache=unit
    end
    local function contact(victim,profile,key,typ,ctx)
        if not key or not victim or type(profile)~='string' then return end
        local list=contacts[victim]
        if not list then list={};contacts[victim]=list end
        local id=profile..'|'..tostring(typ)..'|'..key..'|'..tostring(ctx and ctx.action)
        if not list[id] then
            local c=0;for _ in pairs(list) do c=c+1 end
            if c>=32 then contacts[victim]={};list=contacts[victim];metrics.run.coverage.contact_window_resets=(metrics.run.coverage.contact_window_resets or 0)+1 end
        end
        list[id]={key=key,t=clock(),profile=profile,typ=typ,action=ctx and ctx.action,origin=ctx and ctx.origin,focus_category=ctx and ctx.focus_category}
        if active_emission and active_emission.key==key and info(victim).enemy==true then active_emission.hit=true end
    end
    local function item_key(item,slot)
        if not item then return nil end
        if known_names[item] then return known_names[item] end
        local id=item.gear_id or item.id
        local identity=id and tostring(id) or nil
        local found
        for k,w in pairs(api.weapons) do
            if (not slot or w.slot==slot) and identity and identity==w.gear_identity then
                if found and found~=k then return nil end;found=k
            end
        end
        return found
    end
    local function resolve(e)
        if e.exact and e.exact.exclude_reason then return nil,e.exact.exclude_reason end
        if e.exact and api.weapons[e.exact.key] then return e.exact.key,'native_item_context',e.exact end
        local found,ctx,historical
        for _,v in pairs(contacts[e.victim] or {}) do
            if v.profile==e.profile and v.typ==e.attack_type then
                if historical and historical~=v.key then return nil,'ambiguous_weapon' end
                historical=v.key
                if math.abs(e.t-v.t)<=2 then
                    if ctx and ctx.action~=v.action then ctx={origin='manual_or_unmatched'} else ctx=v end
                    found=v.key
                end
            end
        end
        if found then return found,'local_contact_profile',ctx end
        -- No inference from CURRENT wielded weapon. Server-only projectile results
        -- may use a unique profile previously emitted by a native weapon action.
        if e.attack_type=='melee' or e.attack_type=='ranged' or e.attack_type=='arc' or e.attack_type=='explosion' then
            found=nil;ctx=nil;historical=nil
            for k,v in pairs(recent_profiles[e.profile] or {}) do
                if historical and historical~=k then return nil,'ambiguous_profile' end
                historical=k
                if e.t-v.t>=-.25 and e.t-v.t<=8 then found=k;ctx=v end
            end
            if found then return found,'unique_emitted_profile',ctx end
        end
        return nil,'no_weapon_proof'
    end
    local function accept(e,force)
        local key,reason,ctx=resolve(e)
        if not key and not force then return false end
        if ctx then e.action=ctx.action;e.origin=ctx.origin;e.focus_category=ctx.focus_category end
        metrics:report(e,key,reason)
        return true
    end
    local function drain(force)
        local now=clock();local work=0
        for i=#api.pending_reports,1,-1 do
            if force or work<32 then
                local e=api.pending_reports[i];work=work+1
                if accept(e,force or now-e.t>=1.5) then table.remove(api.pending_reports,i) end
            end
        end
    end
    function api:metadata()
        local state=Managers and Managers.state or {};local gm=state.game_mode
        local mode=call(gm,'game_mode');local hv=call(mode,'extension','havoc')
        local muts=call(state.mutator,'all_activated_mutators');local names={}
        -- Challenge/resistance may appear after StateGameplay.on_enter.
        -- Read native DifficultyManager directly and refresh on each periodic
        -- sample. 1.13.4 source confirms get_challenge/get_resistance.
        local challenge=call(state.difficulty,'get_challenge')
        local resistance=call(state.difficulty,'get_resistance')
        local circumstance=call(state.circumstance,'circumstance_name')
        if type(muts)=='table' then for k,v in pairs(muts) do
            local x=type(k)=='string' and k or type(v)=='string' and v or type(v)=='table' and v.name
            if type(x)=='string' then names[#names+1]=x end
        end;table.sort(names) end
        local context={name=api.scene_name or call(state.mission,'mission_name') or core._state_mission_name,
            mode=call(gm,'game_mode_name') or 'unknown',
            difficulty=challenge or 'unknown',resistance=resistance or 'unknown',
            circumstance=circumstance or 'unknown',
            maelstrom=(type(circumstance)=='string' and
                (circumstance:find('flash_mission_',1,true)==1 or
                 circumstance:find('high_flash_mission_',1,true)==1)) or false,
            havoc_rank=call(hv,'get_current_rank'),modifiers=names,modifiers_known=type(muts)=='table',
            result=gm and gm._end_conditions_met_outcome or 'unknown_or_left',
            build=tostring(rawget(_G,'BUILD') or 'unknown'),join_coverage='observed_since_local_scene_entry',
            native_stagger_available=call(state.game_session,'is_server')==true}
        -- One read-only context shared by the combat owners. A named
        -- circumstance is not permission to manufacture a WIR mutator.
        for i=1,#names do
            if names[i]=='mutator_waves_of_specials' then context.special_waves14609=true end
        end
        core._mission_context14608=context
        return context
    end
    local function real_mission(meta)
        local name=meta.name;local mode=meta.mode
        if type(name)~='string' or name=='' then return nil end
        if name=='hub_ship' or name=='hub_singleplay' or name=='prologue_hub' or name:find('training',1,true)
            or name:find('shooting_range',1,true) or name:sub(1,3)=='tg_' then return false end
        if mode=='hub' or mode=='hub_singleplay' or mode=='prologue_hub' or mode=='training_grounds' or mode=='shooting_range' then return false end
        local missions=rawget(_G,'Missions');if missions and missions[name] and missions[name].is_hub then return false end
        return true
    end
    function api:ensure()
        if metrics.run or not self.scene or clock()<next_ensure then return end
        next_ensure=clock()+.5
        local meta=self:metadata();if real_mission(meta)~=true then return end
        meta.id=stream:next_id();meta.started_utc=os and os.date and os.date('!%Y-%m-%dT%H:%M:%SZ') or 'unknown'
        metrics:begin(meta,clock())
        if feedback22 then feedback22:begin(meta) end
        self.weapons={};known_names=setmetatable({},{__mode='k'});inv_cache={};recent_profiles={};contacts=setmetatable({},{__mode='k'});actions=setmetatable({},{__mode='k'});weapon_cache=setmetatable({},{__mode='k'});info_cache=setmetatable({},{__mode='k'})
        self.pending_reports={};shells=setmetatable({},{__mode='k'});next_inventory=0;next_tick=0;next_metadata=0
        refresh_inventory(true)
        core:info('SMARTWEAPON21 BEGIN mission=%s map=%s mode=%s difficulty=%s resistance=%s circumstance=%s havoc=%s evidence=NATIVE_INITIAL_SNAPSHOT',
            meta.id,tostring(meta.name),meta.mode,tostring(meta.difficulty),
            tostring(meta.resistance),tostring(meta.circumstance),tostring(meta.havoc_rank or 'none'))
    end
    function api:finish(reason)
        if not metrics.run then return end
        drain(true)
        if feedback22 then
            local shots22=core._smart_effectiveness and core._smart_effectiveness.shots
            if shots22 and shots22.flush then safely(shots22.flush,true) end
            metrics.run.learning_feedback22=feedback22:finish()
        end
        for _,c in pairs(shells) do metrics:count(c.key,'ranged_outcome_unknown') end
        shells=setmetatable({},{__mode='k'})
        local fresh=self:metadata()
        if fresh.name==metrics.run.mission.name then for k,v in pairs(fresh) do
            if k~='result' or v~='unknown_or_left' then metrics.run.mission[k]=v end
        end end
        metrics.run.mission.ended_utc=os and os.date and os.date('!%Y-%m-%dT%H:%M:%SZ') or 'unknown'
        metrics.run.hook_status=self.hook_status
        local r=metrics:finish(clock(),reason)
        stream:enqueue(r)
        core:info('SMARTWEAPON21 MEASURED mission=%s weapons=%d damage=%.1f attributed=%.1f unknown=%.1f',r.mission.id,#r.weapons,
            r.coverage.all_local_damage,r.coverage.attributed_damage,r.unattributed.reported_damage)
        self.pending_reports={};actions=setmetatable({},{__mode='k'});contacts=setmetatable({},{__mode='k'});recent_profiles={}
        active_attack=nil;active_emission=nil;api.weapons={};weapon_cache=setmetatable({},{__mode='k'});known_names=setmetatable({},{__mode='k'});info_cache=setmetatable({},{__mode='k'})
    end
    local function hook(name,method,fn,safe)
        local h=safe and hook_owner.hook_safe or hook_owner.hook
        local label=(type(name)=='string' and name or 'Attack')..'.'..method
        local observer=fn
        fn=function(...)
            if metrics.run then
                local c=metrics.run.coverage; c.observed_hooks=c.observed_hooks or {}
                c.observed_hooks[label]=(c.observed_hooks[label] or 0)+1
            end
            return observer(...)
        end
        local ok,r=pcall(h,hook_owner,name,method,fn)
        api.hook_status[label]=ok and r~=false and 'registered_or_deferred' or 'failed'
        if not ok or r==false then core:warning('SMARTWEAPON21 missing observer %s: %s',label,tostring(r)) end
    end
    hook('StateGameplay','on_enter',function(_self,_parent,params)
        api.scene=true;api.scene_name=params and params.mission_name;player_cached=nil;next_ensure=0;safely(api.ensure,api)
    end,true)
    hook('StateGameplay','on_exit',function() safely(api.finish,api,'state_gameplay_exit');api.scene=false;api.scene_name=nil end,true)
    hook('GameModeManager','_set_end_conditions_met',function(_,outcome)
        if metrics.run then metrics.run.mission.result=tostring(outcome) end
    end,true)
    -- Initial HP is the only valid starting baseline for enemies with no earlier report.
    -- On remote clients this snapshot can lag the server: all derived values remain ESTIMATES.
    hook('ActionWeaponBase','start',function(a,s)
        safely(function()
            if not valid_action(a) then return end
            local c=certificate(a);if not c then return end
            local ph,off,over=phase(s,c.action,a._weapon_template)
            c.phase=ph;c.focus=focus();c.started=clock();actions[a]=c
            metrics:action(c.key,c.action,ph,c.focus,c.started,off,over)
            -- Windup/reload/aim is not proof of an emitted shot. Actual shooting
            -- hooks and the native sweep start publish attribution profiles.
        end)
    end,true)
    hook('ActionWeaponBase','finish',function(a)
        safely(function() local c=actions[a];if c and metrics.run and valid_action(a) then metrics:finish_action(c.key,clock()) end end)
    end,true)
    hook('ActionSweep','_reset_sweep_component',function(a)
        safely(function()
            local c=certificate(a);if not c then return end
            c.swing=true;c.completed=false;actions[a]=c;metrics:count(c.key,'swings_started')
            local p=call(a,'_damage_profile',1)
            if p and p.name then emit_profiles(c.key,{[p.name]=true},clock(),c.action,c.origin,c.focus_category) end
        end)
    end,true)
    hook('ActionSweep','_exit_damage_window',function(a,t,hits,aborted)
        safely(function()
            local c=actions[a];if not c or not c.swing or c.completed or not valid_action(a) then return end
            c.completed=true
            if aborted then metrics:count(c.key,'swings_aborted')
            elseif finite(hits) and hits>=0 then
                metrics:count(c.key,'swings_complete');metrics:count(c.key,'swing_contacts',hits)
                metrics:count(c.key,hits>0 and 'swings_contact' or 'swings_no_contact')
            end
        end)
    end,true)
    local Attack=require('scripts/utilities/attack/attack')
    hook(Attack,'execute',function(func,victim,profile,...)
        if not metrics.run then return func(victim,profile,...) end
        local args=pack(...);local a={}
        for i=1,args.n,2 do if type(args[i])=='string' then a[args[i]]=args[i+1] end end
        local local_owner=owner()
        local ours=local_owner and (a.attacking_unit==local_owner or a.attacking_unit_owner_unit==local_owner)
        local ctx
        if ours then
            safely(function()
                local k=item_key(a.item,a.slot_name)
                if not k and not a.item and active_emission and a.attacking_unit==local_owner and (a.attack_type=='ranged' or a.attack_type=='melee') then k=active_emission.key end
                if not k and (a.item or a.slot_name and a.slot_name~='slot_primary' and a.slot_name~='slot_secondary') then
                    ctx={exclude_reason='native_non_weapon_source'}
                end
                if k then
                    ctx={key=k,action=active_emission and active_emission.action,origin=active_emission and active_emission.origin or 'manual_or_unmatched',focus_category=active_emission and active_emission.focus_category or focus()}
                    contact(victim,profile and profile.name,k,a.attack_type,ctx)
                end
            end)
        end
        local previous=active_attack;active_attack=ctx
        local ret=pack(pcall(func,victim,profile,unpack(args,1,args.n)))
        active_attack=previous
        if ours and ctx and ctx.key and ret[1] and ret[5]=='stagger' and call(Managers.state and Managers.state.game_session,'is_server')==true then
            safely(metrics.count,metrics,ctx.key,'native_staggers')
        end
        if not ret[1] then error(ret[2],0) end
        return unpack(ret,2,ret.n)
    end,false)
    -- Shared IO report owner calls this synchronously; active Attack.execute context is still scoped.
    core._smart_damage44_weapon_consume=function(evidence)
        local profile,victim,attacker,weak,damage,result,typ,crit=evidence.profile_ref,evidence.victim,evidence.attacker,evidence.weakspot,evidence.damage,evidence.result,evidence.attack_type,evidence.critical
        safely(function()
            if not metrics.run then return end
            local local_owner=evidence.owner;if not local_owner then return end
            -- HOTFIX61: native contact evidence for Shock Maul, read-only and
            -- registered in the EXISTING attack-report hook (no new hook clash).
            -- A timely hit near auto injection is only CORRELATION, not causal
            -- proof; manual weapon-special use is never mislabelled as auto.
            if attacker==local_owner and core._shockmaul61 and finite(damage) and damage>0
                and (result=='damaged' or result=='died')
                and (typ=='melee' or tostring(typ or ''):find('melee',1,true)) then
                local wa=comp(local_owner,'weapon_action')
                local tn=wa and tostring(wa.template_name or '') or ''
                if tn:find('powermaul',1,true) then
                    local sh=core._shockmaul61
                    sh.native_hit_reports=(sh.native_hit_reports or 0)+1
                    local pn=profile and tostring(profile.name or '') or ''
                    if pn:find('shock',1,true) or pn:find('electro',1,true) then
                        sh.shock_profile_hits=(sh.shock_profile_hits or 0)+1
                    end
                    if core._sms and type(core._sms.target_is_electrocuted)=='function' then
                        local ok,yes=pcall(core._sms.target_is_electrocuted,victim)
                        if ok and yes then sh.electrocuted_on_hit=(sh.electrocuted_on_hit or 0)+1 end
                    end
                    local dt=clock()-(tonumber(sh.last_auto_t) or -1000)
                    if dt>=0 and dt<=1.6 then
                        sh.auto_temporal_hits=(sh.auto_temporal_hits or 0)+1
                    end
                end
            end
            if attacker~=local_owner then
                if finite(damage) and damage>0 and (result=='damaged' or result=='died') then
                    metrics:other_damage(victim,clock())
                end
                if victim==local_owner and metrics.state then
                    local k=metrics.state.key
                    if finite(damage) and damage>0 then metrics:count(k,'incoming_reported_damage_while_equipped',damage) end
                    if result=='blocked' then metrics:count(k,'incoming_blocks_while_equipped') end
                    metrics:signal(k,clock())
                end
                return
            end
            local info=info(victim)
            local e={profile=evidence.profile,victim=victim,enemy=evidence.enemy and true or info.enemy,breed=info.breed,
                category=info.category,t=clock(),damage=damage,result=result,attack_type=typ,weakspot=weak,critical=crit,
                hp_quality=evidence.hp_quality,hp_reason=evidence.hp_reason,
                effective_hp=evidence.useful,overkill_estimate=evidence.overkill,
                useful=evidence.useful,overkill=evidence.overkill,
                damage_source=evidence.source,report_id=evidence.id,proof_origin=evidence.origin,
                exact=active_attack}
            if evidence.source=="ability" or evidence.source=="companion_profile" or evidence.source=="dot" then
                e.exact={exclude_reason="non_weapon_"..evidence.source}
            end
            if not accept(e,e.exact and e.exact.exclude_reason~=nil) then
                if #api.pending_reports>=256 then accept(table.remove(api.pending_reports,1),true) end
                api.pending_reports[#api.pending_reports+1]=e
            end
        end)
    end
    api.hook_status['AttackReportManager.add_attack_result']='shared_IO_damage44'
    local function shooting(cls,kind)
        hook(cls,'_shoot',function(func,a,...)
            local args=pack(...);local c=safely(certificate,a)
            if not c then return func(a,unpack(args,1,args.n)) end
            local compat=get_mod('DT13Compat')
            local shot=kind~='channel' and compat and type(compat.shot_arguments6)=='function'
                and safely(compat.shot_arguments6,cls,a,unpack(args,1,args.n)) or nil
            if kind~='channel' and not shot then
                if shells[a] then shells[a]=nil end
                safely(metrics.count,metrics,c.key,'ranged_outcome_unknown')
                return func(a,unpack(args,1,args.n))
            end
            local cfg=shot and shot.config;local begin=true
            if kind=='pellet' then
                local cp=a._action_shoot_pellets_component
                begin=cp and cp.num_pellets_fired==0 and shells[a]==nil
                if begin then shells[a]=c end
                c=shells[a] or c
            end
            if begin then
                safely(metrics.count,metrics,c.key,kind=='channel' and 'channel_emissions' or 'shots_emitted')
                safely(metrics.signal,metrics,c.key,clock())
            end
            safely(function()local ps={};profiles(cfg,ps);profiles(a._action_settings,ps);emit_profiles(c.key,ps,clock(),c.action,c.origin,c.focus_category) end)
            local prev=active_emission;active_emission=c
            local ret=pack(pcall(func,a,unpack(args,1,args.n)))
            active_emission=prev
            if kind=='hitscan' then
                if ret[1] then
                    safely(metrics.count,metrics,c.key,'ranged_contact_complete')
                    safely(metrics.count,metrics,c.key,c.hit and 'ranged_contact_hit' or 'ranged_no_contact')
                else safely(metrics.count,metrics,c.key,'ranged_outcome_unknown') end
            elseif kind=='projectile' and begin then safely(metrics.count,metrics,c.key,'ranged_outcome_unknown') end
            if not ret[1] then error(ret[2],0) end
            return unpack(ret,2,ret.n)
        end,false)
    end
    shooting('ActionShootHitScan','hitscan');shooting('ActionShootProjectile','projectile');shooting('ActionShootPellets','pellet')
    shooting('ActionShootFlamerGas','channel');shooting('ActionShootFlamerGasBurst','channel')
    hook('ActionShootPellets','_process_hits',function(func,a,...)
        local c=shells[a]
        if not c then return func(a,...) end
        local args=pack(...);local prev=active_emission
        local compat=get_mod('DT13Compat')
        if not compat or type(compat.pellet_completion6)~='function'
            or not safely(compat.pellet_completion6,a,unpack(args,1,args.n)) then
            shells[a]=nil;safely(metrics.count,metrics,c.key,'ranged_outcome_unknown')
            return func(a,unpack(args,1,args.n))
        end
        active_emission=c
        local ret=pack(pcall(func,a,unpack(args,1,args.n)));active_emission=prev;shells[a]=nil
        if ret[1] then
            safely(metrics.count,metrics,c.key,'ranged_contact_complete')
            safely(metrics.count,metrics,c.key,c.hit and 'ranged_contact_hit' or 'ranged_no_contact')
        else safely(metrics.count,metrics,c.key,'ranged_outcome_unknown') end
        if not ret[1] then error(ret[2],0) end
        return unpack(ret,2,ret.n)
    end,false)
    hook('ActionShootPellets','server_correction_occurred',function(a)
        if shells[a] then safely(metrics.count,metrics,shells[a].key,'ranged_outcome_unknown');shells[a]=nil end
    end,true)
    hook('ActionShoot','_spend_ammunition',function(func,a,dt,t,charge,cfg,...)
        local c=safely(certificate,a)
        local before=c and call(a,'_current_ammo',cfg)
        local ret=pack(func(a,dt,t,charge,cfg,...))
        if c then
            local after=call(a,'_current_ammo',cfg)
            if finite(before) and finite(after) and after<=before then safely(metrics.count,metrics,c.key,'ammo_spent',before-after) end
        end
        return unpack(ret,1,ret.n)
    end,false)
    local old_update=core.update
    core.update=function(dt)
        local ret;if old_update then ret=old_update(dt) end
        safely(function()
            api:ensure();local now=clock()
            if metrics.run and now>=next_tick then
                next_tick=now+.10;refresh_inventory(false);drain(false)
                if feedback22 then feedback22:tick(false) end
                if now>=next_metadata then
                    next_metadata=now+5;local fresh=api:metadata()
                    for k,v in pairs(fresh) do if v~='unknown' and v~='unknown_or_left' then metrics.run.mission[k]=v end end
                end
                local inventory=comp(owner(),'inventory');local slot=inventory and inventory.wielded_slot
                local key=slot and inv_cache[slot]
                local state=comp(owner(),'character_state')
                local state_name=state and state.state_name
                local disabled=state_name and state_name~='walking' and state_name~='sprinting' and state_name~='dodging' and state_name~='sliding' and state_name~='jumping' and state_name~='falling' and state_name~='ladder_climbing'
                if not key then metrics:set_state(nil,nil,nil,now)
                elseif disabled then metrics:advance(now);metrics.engaged_until=-1;metrics:set_state(key,'disabled',nil,now)
                elseif metrics.state and metrics.state.key==key and metrics.state.phase~='disabled' then
                    metrics:advance(now);metrics.state.focus=focus()
                else metrics:set_state(key,'idle',focus(),now) end
            end
            local mode=not metrics.run and call(Managers and Managers.state and Managers.state.game_mode,'game_mode_name')
            local hub=mode=='hub' or mode=='hub_singleplay' or mode=='prologue_hub'
            local ui=Managers and Managers.ui;local menu=call(ui,'has_active_view')
            stream:tick(dt,hub and not metrics.run and menu==false)
        end)
        return ret
    end
    local old_change=core.on_game_state_changed
    core.on_game_state_changed=function(status,name,...)
        if name=='StateGameplay' and status=='exit' then
            safely(api.finish,api,'scene_exit');api.scene=false;api.scene_name=nil;player_cached=nil;shells=setmetatable({},{__mode='k'})
        end
        local ret;if old_change then ret=old_change(status,name,...) end
        if name=='StateGameplay' and status=='enter' then api.scene=true;next_ensure=0;safely(api.ensure,api) end
        return ret
    end
    local old_unload=core.on_unload
    core.on_unload=function(...)
        safely(api.finish,api,'client_unload_partial');safely(stream.flush_all,stream)
        if old_unload then return old_unload(...) end
    end
    function api:export() return stream:summary() end
    if core.smart_learning then
        local prev=core.smart_learning.export_data
        core.smart_learning.export_data=function(...)
            local data=prev(...);if type(data)=='table' then data.weapon_missions21=api:export() end;return data
        end
        core.smart_learning_export=core.smart_learning.export_data
    end
    local chat_element
    hook('ConstantElementChat','_handle_input',function(element) chat_element=element end,true)
    function api.reply22(text)
        if chat_element and type(chat_element._add_message)=='function' then
            local ok,c=pcall(require,'scripts/foundation/managers/chat/chat_manager_constants')
            if ok and c and c.ChannelTag and c.ChannelTag.PRIVATE then
                for i=1,#text,160 do pcall(chat_element._add_message,chat_element,text:sub(i,i+159),'[SmartOutcome]',c.ChannelTag.PRIVATE) end
                return true
            end
        end
        return false
    end
    core:command('smartweapon_status','Read-only weapon report status',function()
        local s=stream:summary()
        core:info('SMARTWEAPON21 STATUS active=%s pending=%d saved=%d errors=%d',tostring(metrics.run~=nil),s.pending,s.exported,api.errors)
        -- Chat remains quiet automatically. Manual status is always available in log.
        local text=string.format('SmartWeapon: active=%s pending=%d exported=%d errors=%d',tostring(metrics.run~=nil),s.pending,s.exported,api.errors)
        if chat_element and type(chat_element._add_message)=='function' then
            local ok,c=pcall(require,'scripts/foundation/managers/chat/chat_manager_constants')
            if ok and c and c.ChannelTag and c.ChannelTag.PRIVATE then pcall(chat_element._add_message,chat_element,text,'[SmartWeapon]',c.ChannelTag.PRIVATE) end
        else core:echo('%s',text) end
    end)
    api.ready=true
    core:info('SMARTFAMILY HOTFIX22 build=4.7.10.62 evidence-gated online outcomes; prior models preserved')
    core:info('SMARTWEAPON21 build=4.7.10.62 per-mission reports + guarded online outcome learning; no native input changes')
    return api
end
return M
