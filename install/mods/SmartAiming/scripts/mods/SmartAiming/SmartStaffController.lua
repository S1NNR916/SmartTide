-- HOTFIX146 INFERNO: optional native client buff snapshots and source-backed
-- LPM/PPM group strategy, no inferred damage or synthetic server effects.
-- HOTFIX134: native PPM acquisition vs precise LPM; rotating collateral scan; persistent target scan cursors.
-- HOTFIX133: preserve valid committed charge targets; rotate bounded fallback scans and separate manual yield telemetry.
-- HOTFIX132: retarget before cancel; native reach; electric-orb Nurgle totems.
-- HOTFIX121: preserve owned RMB through mouse micro-motion; prefer useful Voidblast blasts.
-- HOTFIX120: cancel unreachable Voidblast ballistic marker before wasting charge;
-- use native Inferno reach and less intrusive Electrokinetic tactical weaving.
-- HOTFIX113: H40 adaptive native LMB/charged-RMB/quell planner; HOTFIX112 baseline retained.
-- Local input admission: raw input is preserved unless a verified root wins the existing decision.
local M = {}
function M.new(shared, cache_value)
    local mod=shared.mod
    local Policy=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartStaffPolicy')
    local HeatPolicy=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartHeatPolicy')
    local Build115=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartH40Build')
    local builds=Build115.new()
    -- HOTFIX119: niezalezny debug staffow, domyslnie aktywny, bez globalnego debugowania aim.
    assert(type(Policy)=='table' and type(Policy.tactic)=='function','SmartStaffPolicy missing')
    assert(type(HeatPolicy)=='table' and type(HeatPolicy.weave_goal)=='function','SmartHeatPolicy missing')
    local FixedFrame=require('scripts/utilities/fixed_frame')
    local action_settings_ok28,action_settings28=pcall(require,'scripts/settings/action/action_handler_settings')
    local gameplay_limits28=action_settings_ok28 and type(action_settings28)=='table'
        and action_settings28.gameplay_time_scale_limits or nil
    local native_handler_ok30,native_handler_data30=pcall(require,'scripts/settings/equipment/weapon_action_handler_data')
    local inverted_kinds30=native_handler_ok30 and type(native_handler_data30)=='table'
        and native_handler_data30.action_kinds_with_inverted_timescale or nil
    -- Native client-visible buff read; failure means UNKNOWN, never burning=true.
    local native_minion_ok,native_minion=pcall(require,'scripts/utilities/minion_state')
    if not native_minion_ok then native_minion=nil end
    -- Source: buff_extension_base.current_stacks/buff_duration_progress and
    -- buff_templates.warp_fire; all optional because client builds can differ.
    local buff_templates_ok,buff_templates=pcall(require,'scripts/settings/buff/buff_templates')
    local warpfire_template=buff_templates_ok and type(buff_templates)=='table'
        and buff_templates.warp_fire or nil
    local input=shared._input_bool
    local read=shared._read_component
    local now=shared._now
    local NativeInput25=mod._native_input146
    local NativeFields146={read_field146=function(component,key)
        if type(component)~='table' then return nil end
        local config=rawget(component,'__config')
        if config and (type(config)~='table' or not config[key]) then return nil end
        local ok,value=pcall(function()return component[key] end)
        if ok then return value end
        return nil
    end}
    local function clock146(v)return type(v)=='number' and v==v and v>=0 and v<math.huge end
    local function native_time146()
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore') or nil
        if core and core.smart_time then return core.smart_time:now('fixed') end
        -- A missing 1.13.0 fixed-frame API is UNKNOWN, never a fabricated ACK.
        if type(FixedFrame)~='table' or type(FixedFrame.get_latest_fixed_time)~='function' then
            return nil
        end
        local ok,value=pcall(FixedFrame.get_latest_fixed_time)
        return ok and clock146(value) and value or nil
    end
    local function native_action_elapsed_next21(wa)
        local clock=native_time146()
        local start=NativeFields146.read_field146(wa,'start_t')
        if not clock146(clock) or not clock146(start) or clock<start then return nil end
        -- Real fixed seconds, matching live_budget. Main began_at remains an
        -- input/ownership watchdog and never proves charge or stream progress.
        return clock-start
    end
    local alive=shared._target_alive
    local breed=shared._breed
    local unit_pos=shared._unit_pos
    local point=shared._candidate_point
    local angle=shared._angle
    local ray=shared._ray_first_hit
    local norm=shared._normalize
    local settings=shared._safe_setting
    local function staff_debug_enabled()
        return settings('smart_staff_debug119', true)==true
    end
    local visible_budget_every=.18
    local blocked_actions={'weapon_reload_hold','weapon_extra_pressed','weapon_extra_hold',
        'weapon_swap','combat_ability_pressed','grenade_ability_pressed'}
    local self={player=nil,name=nil,owner=false,manual=false,fired=false,
        charge_start=nil,next_at=0,charge_fraction=0,began_at=nil,burst_at=nil,confirmed=false,
        next_scan=0,scan_target=nil,scan_count=1,scan_pos=nil,log_times={},
        started_count=0,shot_inputs=0,native_veto=0,safety_veto=0,
        blocked=0,manual_hold=0,primary_long_moving_veto=0,
        interrupted=0,release_count=0,success_observed=0,decision={},
        cool_goal=nil,cool_reason=nil,cool_started=0,cool_requests=0,cool_done=0,
        fallback_scans=0,fallback_hits=0,fallback_cursor=1,group_cursor=1,
        group_scans=0,adaptive_starts=0,
        stable_charge_frames=0,manual_charge_yields=0,
        last_good=nil,last_good_at=0,next_fallback=0,
        primary_inputs=0,primary_ack=0,primary_emitted=0,primary_local_release=0,primary_veto=0,primary_no_ack=0,
        primary_pending=nil,primary_streak=0,secondary_streak=0,
        primary_next_at=0,cool_exit_until=0,mode_primary=0,mode_secondary=0,
        active_build=nil,marker_bad_since=nil,charge_target=nil,
        charge_lost_since=nil,charge_hold_frames=0,charge_recovered=0,charge_retargets=0,
        charge_lost_cancels=0,
        secondary_to_primary=0,primary_to_secondary=0,mode_last='idle',
        -- HOTFIX146 CONTINUE: prevent repeated RMB starts that never enter a native charge.
        charge_native_pending_t=nil,charge_native_no_ack=0,charge_native_veto=0,
        weave_next=0,weave_acks_at=0,weave_requests=0,weave_skips=0,
        hybrid_target=nil,hybrid_first_ack=0,hybrid_ack_unit=nil,
        hybrid_ack_at=nil,hybrid_ack_generation=nil,stream_extensions=0,
        spread_last_ack=0,spread_hints=0,spread_target_switches=0,
        spread_native_starts=0,spread_candidates=nil,spread_candidate_at=0,
        spread_recent=setmetatable({},{__mode='k'}),
        soul_reads=0,soul_cache_hits=0,soul_unknown=0,dot_projected_r12=0,dot_lethal_r12=0}
    self.handler25=nil;self.native_handler25=nil
    self.last_main25=nil;self.last_fixed25=nil
    local marker17
    -- Weak unit keys: cached snapshots cannot retain despawned enemy units.
    self.soul_unit_cache=setmetatable({},{__mode='k'})
    if staff_debug_enabled() then
        mod:info('SMARTSTAFF146 INFERNO strategy=native-LPM-PPM-soulblaze-snapshot group_scan=bounded stream_extension=native_peril_guard manual_slot=priority data=client_observed_not_server_confirmed')
    end
    local function log(event,why,s,peril,detail)
        if not staff_debug_enabled() then return end
        local t=now()
        local key=tostring(event)..'/'..tostring(why)..'/'..tostring(s and s.name or '-')
        if self.log_times[key] and t-self.log_times[key]<(event=='SKIP' and 5 or 1) then return end
        self.log_times[key]=t
        mod:info('SMARTSTAFF121 event=%s staff=%s reason=%s peril=%s detail=%s',
            event,tostring(s and s.name or '-'),tostring(why),tostring(peril),tostring(detail or '-'))
    end
    local function clear_equipment_context()
        self.current_inferno_weapon_ext=nil;self.current_inferno_weapon_cap=nil
        self.handler25=nil;self.native_handler25=nil
        self.soul_unit_cache=setmetatable({},{__mode='k'})
        self.spread_recent=setmetatable({},{__mode='k'})
        self.spread_last_ack=self.primary_emitted
        self.hybrid_target=nil;self.hybrid_ack_unit=nil
        self.hybrid_ack_at=nil;self.hybrid_ack_generation=nil
    end
    local function reset(keep_cooldown)
        mod._fire_cycle.retire_specialized(mod,self.native_primary_request)
        mod._fire_cycle.retire_specialized(mod,self.native_secondary_request)
        self.native_primary_request=nil;self.native_secondary_request=nil
        marker17=nil
        self.owner=false;self.manual=false;self.fired=false
        self.last_native_plan28=nil
        self.charge_forecast_receipt14=nil
        self.charge_forecast_health18=nil
        self.secondary_receipt15=nil
        self.charge_start=nil;self.began_at=nil;self.burst_at=nil;self.channel_started=nil
        self.goal=nil;self.stream_seconds=nil;self.scan_target=nil
        self.scan_pos=nil;self.scan_heading=nil;self.scan_origin28=nil;self.confirmed=false
        self.scan_epoch18=nil;self.scan_context18=nil;self.scan_start18=nil;self.scan_action18=nil
        self.scan_fixed20=nil;self.scan_main20=nil;self.scan_owner20=nil;self.scan_template20=nil;self.scan_fraction20=nil
        self.scan_inferno_summary=nil
        -- Preserve rotating scan positions through soft charge/shot resets.
        -- Otherwise frequent weapon actions repeatedly starve list entries
        -- beyond the first bounded scan window.
        self.last_good=nil;self.last_good_at=0;self.next_fallback=0
        if not keep_cooldown then
            self.fallback_cursor=1;self.group_cursor=1
        end
        self.primary_pending=nil;self.primary_pending_unit=nil
        self.unconfirmed48=nil
        self.active_build=nil;self.marker_bad_since=nil
        self.charge_native_pending_t=nil
        self.spread_candidates=nil;self.spread_candidate_at=0
        if mod._inferno_spread_hint146 and mod._inferno_spread_hint146.owner==self then
            mod._inferno_spread_hint146=nil
        end
        self.charge_target=nil;self.charge_lost_since=nil
        if not keep_cooldown then
            clear_equipment_context()
            self.next_at=0;self.primary_next_at=0;self.cool_exit_until=0;self.weave_next=0
        end
    end
    local function native_valid(ext,action_input,raw_input,expected)
        if not NativeInput25 then NativeInput25=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput') end
        if not NativeInput25 or type(NativeInput25.live_validator)~='function' then return false end
        local wt=ext and ext.weapon_template and ext:weapon_template()
        local wa=self.player and read(self.player,'weapon_action')
        local ft=native_time146()
        if not wt or not wa or not clock146(ft) then return false end
        local validate=NativeInput25.live_validator(wt,wa,ext,self.player,ft)
        local ok,valid,resolved=pcall(validate,action_input,raw_input,expected)
        return ok and valid==true and (not expected or not resolved or resolved==expected)
    end
    local function stats(unit)
        local buffs=unit and ScriptUnit.has_extension(unit,'buff_system')
        if buffs and type(buffs.stat_buffs)=='function' then
            local ok,result=pcall(buffs.stat_buffs,buffs)
            if ok and type(result)=='table' then return result end
        end
        return nil
    end
    local function charge_template(ext,action)
        if not ext or not action or not action.charge_template or
            type(ext._weapon_tweak_template)~='function' then return nil end
        local ok,ct=pcall(ext._weapon_tweak_template,ext,'charge',action.charge_template)
        return ok and type(ct)=='table' and ct or nil
    end
    local function get_templates(ext,wt,s)
        local actions=wt and wt.actions
        return actions and charge_template(ext,actions[s.charge_action]),
            actions and charge_template(ext,actions[s.fire_action])
    end
    local function live_budget(unit,s,ext,wt,current_stats,fraction,current,stream,wa,next_cast)
        wa=wa or read(unit,'weapon_action')
        if not wa or Policy.model(wa.template_name)~=s or not wt or not wt.actions
            or (wt.name and wt.name~=wa.template_name) then return nil,'native_weapon_changed' end
        local ca,fa=wt.actions[s.charge_action],wt.actions[s.fire_action]
        if not ca or not fa then return nil,'native_actions_missing' end
        -- Recovery can start a NEW cast while the current native action is
        -- still its previous fire phase. Never credit its paid costs to the
        -- next action. Callers must still prove the native recovery lane.
        if next_cast and (s.stream or wa.current_action_name~=s.fire_action or current~=0) then
            return nil,'native_next_cast_phase_invalid'
        end
        local charge,fire=get_templates(ext,wt,s)
        local in_charge=not next_cast and wa.current_action_name==s.charge_action
        local in_fire=not next_cast and wa.current_action_name==s.fire_action
        local elapsed=0
        if in_charge or in_fire then
            local clock=native_time146()
            local start=NativeFields146.read_field146(wa,'start_t')
            if not clock146(clock) or not clock146(start) or clock<start then
                return nil,'native-fixed-clock-unavailable'
            end
            elapsed=clock-start
        end
        if in_charge then
            local cc=read(unit,'action_module_charge')
            current=cc and NativeFields146.read_field146(cc,'charge_level')
            if not clock146(current) or current>1 then return nil,'native_charge_level_unknown' end
        end
        local link=ca.allowed_chain_actions and ca.allowed_chain_actions[s.fire_input]
        if not link or link.action_name~=s.fire_action then return nil,'native_chain_missing' end
        local scale=1
        if in_charge then scale=NativeFields146.read_field146(wa,'time_scale') end
        if not clock146(scale) or scale<=0 then return nil,'native_scale_unresolved' end
        local chain=Policy.native_chain_time30(ca,link,scale,inverted_kinds30,s.fire_input)
        if not clock146(chain) then return nil,'native_chain_time_unresolved' end
        local minimum=math.max(tonumber(ca.minimum_hold_time) or 0,chain)
        local pulse_interval
        local cycle=mod._fire_cycle
        if s.name=='inferno' and cycle and type(cycle.live_description)=='function' then
            local ok,description=pcall(cycle.live_description,fa,nil,ext,wa,unit,now(),s.fire_action)
            if ok and description then pulse_interval=description.shot_interval end
            if not ok then self.last_budget_native_error=tostring(description) end
        end
        local opts={charge=charge,fire=fire,stats=current_stats,
            current_fraction=current,target_fraction=fraction,stream_seconds=stream,
            minimum_hold=minimum,elapsed=in_charge and elapsed or 0,in_charge=in_charge,in_fire=in_fire,
            pulse_interval=pulse_interval,fire_delay=fa.fire_time,
            minimum_fire_hold=fa.minimum_hold_time,fire_elapsed=in_fire and elapsed or 0}
        local budget,reason=Policy.runtime_budget(wa.template_name,opts)
        if budget then self.last_budget_source=budget.source;return budget end
        self.last_budget_fallback=reason
        -- Unknown runtime scalars cannot be certified by static policy defaults.
        return nil,reason
    end
    local function read_soulblaze146(enemy,t,owner_r12)
        if not enemy then return {status='STACKS_UNKNOWN',burning=nil} end
        local previous=self.soul_unit_cache[enemy]
        if previous and t>=previous.read_t and t-previous.read_t<=0.20 then
            self.soul_cache_hits=self.soul_cache_hits+1
            return previous
        end
        local result={status='STACKS_UNKNOWN',burning=nil,read_t=t}
        if native_minion and type(native_minion.is_burning)=='function' then
            local ok,v=pcall(native_minion.is_burning,enemy)
            if ok and type(v)=='boolean' then result.burning=v end
        end
        local extension=nil
        if type(ScriptUnit)=='table' and type(ScriptUnit.has_extension)=='function' then
            local ok,value=pcall(ScriptUnit.has_extension,enemy,'buff_system')
            if ok then extension=value end
        end
        if extension and type(extension.current_stacks)=='function' then
            local ok,n=pcall(extension.current_stacks,extension,'warp_fire')
            local cap=warpfire_template and tonumber(warpfire_template.max_stacks_cap
                or warpfire_template.max_stacks)
            if ok and type(n)=='number' and n==n and n>=0 and n<math.huge
                and n==math.floor(n) and (not cap or n<=cap) then
                result.stacks=n;result.status='CLIENT_BUFF_OBSERVED'
            end
        end
        local native_max=warpfire_template and tonumber(warpfire_template.max_stacks_cap
            or warpfire_template.max_stacks)
        if native_max and native_max==native_max and native_max>0
            and native_max<math.huge then result.buff_cap=native_max end
        local duration=warpfire_template and tonumber(warpfire_template.duration)
        if result.stacks and result.stacks>0 and duration and duration>0
            and extension and type(extension.buff_duration_progress)=='function' then
            local ok,progress=pcall(extension.buff_duration_progress,extension,'warp_fire')
            if ok and type(progress)=='number' and progress==progress
                and progress>0 and progress<=1 then
                result.remaining=duration*progress
            end
        end
        -- R12: native warp_fire DoT already applied by current stacks; lethal
        -- within 4 s means more stacks on this unit add no kill value.
        if owner_r12 and result.stacks and result.stacks>0
            and type(shared._warpfire_dot_r12)=='function' then
            local ok,total,hp,ttk=pcall(shared._warpfire_dot_r12,owner_r12,enemy,
                result.stacks,result.remaining)
            if ok and type(total)=='number' and type(hp)=='number' and hp>0 then
                result.dot_ratio_r12=total/hp
                result.dot_ttk_r12=ttk
                result.dot_lethal_r12=type(ttk)=='number' and ttk<=4 or nil
                self.dot_projected_r12=(self.dot_projected_r12 or 0)+1
                if result.dot_lethal_r12 then self.dot_lethal_r12=(self.dot_lethal_r12 or 0)+1 end
            end
        end
        self.soul_reads=self.soul_reads+1
        if result.status=='STACKS_UNKNOWN' then self.soul_unknown=self.soul_unknown+1 end
        self.soul_unit_cache[enemy]=result
        return result
    end
    local function inferno_weapon_stack_cap146(ext)
        if not ext or type(ext.burninating_template)~='function' then return nil end
        local ok,b=pcall(ext.burninating_template,ext)
        local v=ok and type(b)=='table' and tonumber(b.max_stacks) or nil
        if type(v)=='number' and v==v and v>0 and v<math.huge then
            return math.ceil(v)
        end
        return nil
    end
    local function distance3(a,b)
        if a==nil or b==nil then return nil end
        local ok,d=pcall(function() return Vector3.length(a-b) end)
        return ok and type(d)=='number' and d==d and d>=0 and d<math.huge and d or nil
    end
    -- All engine Vector3 operations are fallible across fixed-step transitions.
    -- UNKNOWN geometry is not permission to spend Peril, fire, or credit a pack.
    local function delta3(a,b)
        if a==nil or b==nil then return nil end
        local ok,v=pcall(function() return a-b end)
        if not ok or v==nil then return nil end
        local ok_len,len=pcall(Vector3.length,v)
        if not ok_len or type(len)~='number' or len~=len or len==math.huge
            or len<0.000001 then return nil end
        return v
    end
    local function angle3(a,b)
        if not a or not b then return nil end
        local ok,value=pcall(angle,a,b)
        return ok and type(value)=='number' and value==value
            and value>=0 and value<math.huge and value or nil
    end
    -- NEXT28: cached positions must survive the engine's temporary-vector
    -- generation. Box only on a real scan, never allocate on a cache hit.
    local function unbox28(box)
        if not box then return nil end
        local ok,v=pcall(function()return box:unbox() end)
        return ok and v or nil
    end
    local function store_box28(box,value)
        if value==nil then return nil end
        if box then
            local ok=pcall(function()box:store(value) end)
            if ok then return box end
        end
        local ok,result=pcall(function()return Vector3Box(value) end)
        return ok and result or nil
    end
    -- Bounded and rate-limited collateral scan; only visible hostile units count.
    -- A wall never supplies an extra cluster credit for a secondary attack.
    local function visible_group(player,target,s,origin,fwd,footprint,group_radius,group_limit,group_reach,wa,stop19)
        if group_limit and group_limit<=1 then return 1 end
        -- A multi-target *proxy* (AoE116) is NOT a verified flame cluster.
        -- Previously we returned it before checking any live members/LOS,
        -- producing premature costly RMB charges against geometrically
        -- plausible but actually occluded hordes. Continue into this module's
        -- bounded native enemy-side/LOS scan to earn cluster credit.
        self.last_aoe_proxy146=target and target.aoe116 and target.aoe116.targets or nil
        local t=now()
        local context=NativeFields146.read_field146(wa,'action_context_id')
        local start=NativeFields146.read_field146(wa,'start_t')
        local action=NativeFields146.read_field146(wa,'current_action_name')
        local epoch=mod._targeting_context_epoch18 or 0
        local fixed20=native_time146()
        local charge20=read(player,'action_module_charge')
        local fraction20=charge20 and tonumber(charge20.charge_level)
        -- A lock on the same unit does not mean the same cone: camera rotation
        -- or a charging horde can change the verified collateral count in one
        -- frame. Cache only while orientation and anchor are near the snapshot.
        local anchor_now=unit_pos(target.unit)
        -- Live Vector3 positions are not always subtractable across a fixed-step
        -- transition (confirmed client nil at visible_group:172). An unknown
        -- delta invalidates the cache; it must never abort the input hook.
        local anchor_delta=distance3(anchor_now,unbox28(self.scan_pos))
        local stable_anchor=type(anchor_delta)=='number' and anchor_delta<=.42
        local origin_delta=distance3(origin,unbox28(self.scan_origin28))
        local stable_origin=type(origin_delta)=='number' and origin_delta<=.25
        local ok_yaw,yaw=false,nil
        if self.scan_heading and fwd then
            ok_yaw,yaw=pcall(angle,fwd,unbox28(self.scan_heading))
        end
        local stable_heading=ok_yaw and type(yaw)=='number'
            and yaw==yaw and yaw>=0 and yaw<math.huge and yaw<=math.rad(3.5)
        local cached_group_alive=true
        if s.name=='inferno' and type(self.spread_candidates)=='table' then
            -- A cached flame group can lose a member inside the 180ms reuse
            -- window. Dead enemies are not legal collateral, and must not
            -- justify an expensive charged RMB without fresh LOS verification.
            for i=2,#self.spread_candidates do
                local member=self.spread_candidates[i]
                if not member or not member.unit or not shared._health_alive(member.unit) then
                    cached_group_alive=false
                    break
                end
            end
        end
        if self.scan_target==target.unit and self.name==s.name
            and clock146(context) and (clock146(start) or action=='none' and start==-math.huge)
            and self.scan_epoch18==epoch and self.scan_owner20==player
            and clock146(fixed20) and self.scan_fixed20==fixed20 and self.scan_main20==t
            and self.scan_template20==NativeFields146.read_field146(wa,'template_name') and self.scan_fraction20==fraction20
            and (action~=s.charge_action or clock146(fraction20))
            and self.scan_context18==context and self.scan_start18==start and self.scan_action18==action
            and t<self.next_scan and stable_anchor and stable_heading and stable_origin
            and anchor_delta==0 and origin_delta==0 and yaw==0
            and self.scan_reach28==self.scan_inferno_reach
            and self.scan_cone28==self.scan_inferno_cone
            and self.scan_geometry28==footprint and self.scan_radius28==group_radius
            and self.scan_limit28==group_limit and self.scan_physical_reach28==group_reach
            and cached_group_alive then
            self.group_cache_hits28=(self.group_cache_hits28 or 0)+1
            return self.scan_count
        end
        -- INFERNO146: the native flame broadphase is bounded by current
        -- weapon reach (plus 2m for camera-vs-character height); it is NOT a
        -- replacement for the required individual first-hit LOS checks.
        -- If this optional native system is unavailable keep the previous
        -- rotating scanner without ever crediting unknown enemies.
        if stop19 and stop19() then return nil end
        local units
        if s.name=='inferno' and type(shared._nearby_staff_enemy_units146)=='function' then
            local native_reach=tonumber(self.scan_inferno_reach) or 9.5
            local radius=math.min(20,math.max(1,native_reach+2.0))
            units=shared._nearby_staff_enemy_units146(player,radius,stop19)
        end
        if stop19 and stop19() then return nil end
        if not units then units=shared._enemy_units(player,origin,stop19,false,true) end
        if type(units)~='table' then units={} end
        local anchor=unit_pos(target.unit)
        if not anchor then anchor=point(target) end
        if not anchor then return 1 end
        local group=1
        local soul_summary=nil
        local group_candidates=nil
        if s.name=='inferno' then
            local target_soul=read_soulblaze146(target.unit,t,player)
            target_soul.weapon_cap=self.current_inferno_weapon_cap
            local _,_,target_tags=breed(target.unit)
            target_tags=type(target_tags)=='table' and target_tags or {}
            group_candidates={{unit=target.unit,soulblaze=target_soul,
                distance=distance3(anchor,origin),native_los=true,alive=true,
                elite=target_tags.elite==true,disabler=target_tags.disabler==true,
                boss=target_tags.monster==true or target_tags.boss==true,
                urgent=target.imminent146==true or target.imminent==true}}
            soul_summary={observed=0,unburned=0,unknown=0,elites=0,open36=0,refreshable36=0}
            if target_soul.status=='CLIENT_BUFF_OBSERVED' then
                soul_summary.observed=1
                if target_soul.stacks==0 then soul_summary.unburned=1 end
                local _,kind=Policy.inferno_spread_value36(target_soul)
                if kind=='OPEN' then soul_summary.open36=1 elseif kind=='REFRESH' then soul_summary.refreshable36=1 end
            else soul_summary.unknown=1 end
        end
        local scans=0
        local total=#units
        if total>0 then
            local window=math.min(total,128)
            local cursor=self.group_cursor or 1
            if cursor<1 or cursor>total then cursor=1 end
            self.group_cursor=total>window and ((cursor+window-1)%total)+1 or 1
            self.group_scans=self.group_scans+1
            for j=0,window-1 do
                if stop19 and stop19() then return nil end
                if group_limit and group>=group_limit then break end
                local u=units[((cursor+j-1)%total)+1]
                if u and u~=target.unit and scans<36 and shared._health_alive(u) then
                    local p=unit_pos(u)
                    if p then
                        local same=false
                        local d=distance3(p,anchor)
                        if s.name=='inferno' then
                            local dd=distance3(p,origin)
                            local reach=tonumber(self.scan_inferno_reach) or 9.5
                            local cone=math.rad(tonumber(self.scan_inferno_cone) or 7.5)
                            local dir=dd and dd<=reach and dd>=1 and delta3(p,origin)
                            local error=dir and angle3(fwd,dir)
                            if error and error<=cone then same=true end
                        elseif s.name=='voidstrike' then
                            local dd=distance3(p,origin)
                            if footprint=='line' and dd and dd<=math.min(s.reach,group_reach) and dd>=1 then
                                local offset=delta3(p,origin)
                                local ok_norm,dir=false,nil
                                if offset then ok_norm,dir=pcall(norm,offset) end
                                local error=ok_norm and dir and angle3(dir,fwd)
                                same=error~=nil and error<math.pi/2
                                    and dd*math.sin(error)<=group_radius or false
                            end
                        else
                            same=d and d<=(group_radius or s.radius) or false
                        end
                        -- Expensive native LOS only for geometrically viable
                        -- targets; a large live list must not exhaust the LOS
                        -- budget on distant enemies before examining this pack.
                        if same then
                            scans=scans+1
                            local ok,seen=pcall(ray,origin,p,u,false)
                            if ok and seen==true then
                                group=group+1
                                if soul_summary then
                                    local buff=nil
                                    -- Only current native-ray-verified collateral;
                                    -- bounded to ten snapshots per group scan.
                                    if group<=10 then
                                        buff=read_soulblaze146(u,t,player)
                                        if buff.status=='CLIENT_BUFF_OBSERVED' then
                                            soul_summary.observed=soul_summary.observed+1
                                            if buff.stacks==0 then
                                                soul_summary.unburned=soul_summary.unburned+1
                                            end
                                            buff.weapon_cap=self.current_inferno_weapon_cap
                                            local _,kind=Policy.inferno_spread_value36(buff)
                                            if kind=='OPEN' then soul_summary.open36=soul_summary.open36+1
                                            elseif kind=='REFRESH' then soul_summary.refreshable36=soul_summary.refreshable36+1 end
                                        else
                                            soul_summary.unknown=soul_summary.unknown+1
                                        end
                                    else soul_summary.unknown=soul_summary.unknown+1 end
                                    local ok_breed,_,_,group_tags=pcall(breed,u)
                                    group_tags=ok_breed and type(group_tags)=='table'
                                        and group_tags or {}
                                    if group_tags.elite==true or group_tags.special==true then
                                        soul_summary.elites=soul_summary.elites+1
                                    end
                                    if #group_candidates<20 then
                                        -- Extra candidates beyond the ten buff
                                        -- reads retain STACKS_UNKNOWN, not zero.
                                        local observed=group<=10 and buff or
                                            {status='STACKS_UNKNOWN',burning=nil}
                                        observed.weapon_cap=self.current_inferno_weapon_cap
                                        group_candidates[#group_candidates+1]={unit=u,
                                            soulblaze=observed,distance=distance3(p,origin),
                                            native_los=true,alive=true,
                                            elite=group_tags.elite==true,
                                            disabler=group_tags.disabler==true,
                                            boss=group_tags.monster==true or group_tags.boss==true,
                                            urgent=group_tags.committed_attack==true}
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        if stop19 and stop19() then return nil end
        self.scan_target=target.unit;self.scan_count=group
        self.scan_epoch18=epoch;self.scan_context18=context;self.scan_start18=start;self.scan_action18=action
        self.scan_fixed20=fixed20;self.scan_main20=t;self.scan_owner20=player
        self.scan_template20=NativeFields146.read_field146(wa,'template_name');self.scan_fraction20=fraction20
        self.scan_inferno_summary=soul_summary
        self.spread_candidates=group_candidates
        self.spread_candidate_at=t
        self.scan_pos=store_box28(self.scan_pos,anchor)
        self.scan_heading=store_box28(self.scan_heading,fwd)
        self.scan_origin28=store_box28(self.scan_origin28,origin)
        self.scan_reach28=self.scan_inferno_reach;self.scan_cone28=self.scan_inferno_cone
        self.scan_geometry28=footprint;self.scan_radius28=group_radius
        self.scan_limit28=group_limit;self.scan_physical_reach28=group_reach
        self.next_scan=t+visible_budget_every
        return group
    end
    local function decision(player,unit,s,target,origin,fwd,manual_attack,weapon_ext,weapon_template,wa,peril)
        -- All calls are synchronous within the same controller tick. Reuse its
        -- current native snapshot; do not keep resource state across frames.
        if not wa then wa=read(unit,'weapon_action');peril=(read(unit,'warp_charge') or {}).current_percentage end
        if target and shared._range_plan146 and shared._weapon_aim_profile then
            local profile=shared._weapon_aim_profile(unit)
            local plan=shared._range_plan146(profile)
            if plan.reason=='explicit_manual_limit' and tonumber(target.distance)
                and target.distance>plan.search then return {use=false,primary_ok=false,reason='manual_range_limit146'} end
        end
        if not target or not target.unit or target.smart_melee then
            return {use=false,reason='no_live_enemy'}
        end
        -- Exact registered totem, electric ORB primary ONLY. The destructible
        -- extension verifies health/actor and live native ray; no charged RMB.
        local objective=target.objective==true
        local G=mod._destructible88
        local staff_totem=objective and s.name=='electrokinetic'
            and G and type(G.staff_totem_valid)=='function'
            and G:staff_totem_valid(target.unit)
        if (objective and not staff_totem)
            or (not objective and not alive(target.unit,false)) then
            return {use=false,reason='no_live_enemy'}
        end
        local p=point(target) or unit_pos(target.unit)
        if not p then return {use=false,reason='target_pos_missing'} end
        local d=distance3(p,origin)
        if not d then return {use=false,reason='distance_unknown'} end
        local current_fov = shared._enemy_settings and shared._enemy_settings()
        local user_fov=tonumber(current_fov) or 6
        if type(shared._enemy_fov_deg_for_target)=='function' then
            local ok_fov,value=pcall(shared._enemy_fov_deg_for_target,target)
            if ok_fov and type(value)=='number' and value>0 and value==value then
                user_fov=math.min(user_fov,value)
            end
        end
        local precision_cap=s.name=='voidstrike' and 2.2 or (s.name=='inferno' and 5 or 4.0)
        local primary_fov=math.min(math.max(user_fov,0.1),precision_cap)
        local offset=delta3(p,origin)
        local aim_error=offset and angle3(fwd,offset)
        if not aim_error then return {use=false,primary_ok=false,reason='native_direction_unknown146'} end
        local lead,forecast
        if shared._projectile_aim_point then
            local ok_lead,observed,observed_forecast=
                pcall(shared._projectile_aim_point,target,origin,now())
            if ok_lead then lead,forecast=observed,observed_forecast end
            if lead then
                local lead_offset=delta3(lead,origin)
                local lead_angle=lead_offset and angle3(fwd,lead_offset)
                if not lead_angle then
                    return {use=false,primary_ok=false,reason='native_lead_unknown146'}
                end
                aim_error=lead_angle
            end
        end
        local primary_aligned=aim_error<=(forecast and forecast.angle or primary_fov*math.pi/180)
        -- Explicit first-hit ray: walls and shields cannot be counted as valid targets.
        local ok,vis,first_unit,_,first_zone=pcall(ray,origin,p,target.unit,objective)
        local visible=ok and vis==true
        if staff_totem then
            local primary=Policy.primary_tactic('forcestaff_p3_m1',{
                distance=d,aligned=primary_aligned,primary_aligned=primary_aligned,
                visible=visible,primary_visible=visible,
                staff_totem=true,moving=false})
            return {use=false,reason='totem_primary_only',primary_ok=primary.use==true,
                primary_reason=primary.reason,target_unit=target.unit,target_point=p,
                distance=d,cluster=1,visible=visible,aligned=primary_aligned,
                primary_aligned=primary_aligned,
                staff_totem=true,build=builds:read_live(unit,weapon_ext,now())}
        end
        local bt,breed_name,tags=breed(target.unit)
        tags=type(tags)=='table' and tags or (bt and bt.tags) or {}
        local kind=tostring(breed_name or (bt and bt.name) or ''):lower()
        local mobile_disabler=kind:find('hound',1,true)~=nil
            or kind:find('mutant',1,true)~=nil
            or kind:find('netgunner',1,true)~=nil
        local is_disabler=tags.disabler==true or target.disabler==true or mobile_disabler
        -- The aim ray correctly rejects the Bulwark's *shield* as a bullet
        -- hit. An AoE staff is different: the front-facing shield itself can
        -- be the visible obstruction we deliberately stagger. Only admit this
        -- exception when the first ray hit is the SAME, named Bulwark unit;
        -- never interpret a wall, another unit or a missing ray as a target.
        local shielded_target=kind:find('bulwark',1,true)~=nil
        local shield_front=shielded_target and ok and vis==false
            and first_unit==target.unit and first_zone~=nil
        local motion=mod._tracking_runtime_services and mod._tracking_runtime_services.motion
        local moving=false
        if type(motion)=='function' then
            local ok_motion,value=pcall(mod._tracking_runtime_services.motion,
                mod._tracking_runtime_services,target.unit)
            moving=ok_motion and type(value)=='number' and value>=.03 or false
        end
        local native_reach=nil
        local native_spread=nil
        if s.name=='inferno' and weapon_ext and
            type(weapon_ext.size_of_flame_template)=='function' then
            local ok,flame=pcall(weapon_ext.size_of_flame_template,weapon_ext)
            if ok and type(flame)=='table' then
                native_reach=Policy.inferno_native_reach(flame.range)
                native_spread=tonumber(flame.spread_angle)
            end
        end
        local chain=weapon_template and weapon_template.actions
            and weapon_template.actions[s.charge_action]
            and weapon_template.actions[s.charge_action].chain_settings_targeting
        local native_chain_cone=s.name=='electrokinetic' and type(chain)=='table'
            and tonumber(chain.max_angle) or nil
        local native_chain_radius=s.name=='electrokinetic' and type(chain)=='table'
            and tonumber(chain.radius) or nil
        if s.name=='electrokinetic' then
            local ok_target,value=pcall(function()
                local targeting=require('scripts/utilities/smart_targeting').smart_targeting_template(
                    require('scripts/utilities/fixed_frame').get_latest_fixed_time(),wa,
                    read(unit,'combat_ability_action'),read(unit,'grenade_ability_action'))
                return targeting and targeting.precision_target and targeting.precision_target.max_range
            end)
            -- Initial target admission and collateral jump radius are distinct.
            native_reach=ok_target and tonumber(value) or native_chain_radius
        end
        local secondary_fov=Policy.secondary_alignment_deg(
            wa and wa.template_name,
            user_fov,d,native_spread,native_chain_cone)
        -- Spectator Legit overlay must remain strict; do not expand its
        -- deliberately low acquisition FOV with a staff-specific allowance.
        if mod._spectator80_effective==true then
            secondary_fov=math.min(secondary_fov,user_fov)
        end
        local aligned=aim_error<=secondary_fov*math.pi/180
        local secondary=weapon_template and weapon_template.actions
            and weapon_template.actions[s.fire_action]
        local soul146=s.name=='inferno' and read_soulblaze146(target.unit,now(),unit) or nil
        if soul146 then soul146.weapon_cap=self.current_inferno_weapon_cap end
        local pack={distance=d,aligned=aligned,primary_aligned=primary_aligned,
            target_burning=soul146 and soul146.burning or nil,
            soulblaze=soul146,breakpoint_shots=target.breakpoint_shots,
            peril=peril,
            imminent146=target.imminent146==true or target.imminent==true,
            committed=target.committed==true,
            visible=visible or shield_front,primary_visible=visible,
            native_stop_time=secondary and secondary.stop_time,
            native_reach=native_reach,manual_attack=manual_attack,cluster=1,
            special=tags.special==true,elite=tags.elite==true,
            disabler=is_disabler,mobile_disabler=mobile_disabler,
            shielded_target=shielded_target,shield_front=shield_front,
            heavy_breakpoint=tonumber(target.breakpoint_shots)
                and tonumber(target.breakpoint_shots)>=3 or false,
            control_recent=self.last_stagger_target==target.unit
                and now()-(self.last_stagger_at or -100)>0
                and now()-(self.last_stagger_at or -100)<3.2,
            boss=tags.monster==true or tags.boss==true or target.monster==true,
            moving=moving}
        local group_reach=s.reach
        if s.name=='inferno' then
            group_reach=math.min(s.reach,(native_reach or 9.95)-.45)
        elseif s.name=='electrokinetic' and type(native_reach)=='number'
            and native_reach>2 then
            group_reach=math.min(s.reach,native_reach-0.35)
        end
        self.scan_inferno_reach=group_reach
        if s.name=='electrokinetic' then
            self.scan_electro_reach=group_reach
        end
        if s.name=='inferno' then
            self.scan_inferno_spread=native_spread
            self.scan_inferno_cone=secondary_fov
            self.scan_inferno_native36=type(native_reach)=='number' and native_reach>0
                and type(native_spread)=='number' and native_spread>0 and native_spread<math.huge
            pack.inferno_spread_geometry36=self.scan_inferno_native36
        end
        if s.name=='inferno' and primary_aligned and visible and d<=group_reach then
            local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
            local policy=core and core.smart_survival14608
            local rec=core and core._threat_cache and core._threat_cache[target.unit]
            if policy and policy.preferred and rec and rec.hard_disabler then
                pack.focus_deadline14609=policy.preferred(core,target.unit,now())
            end
        end
        if pack.visible and aligned and d<=group_reach then
            local footprint,radius,limit,reach
            if s.name=='electrokinetic' or s.name=='voidstrike' then
                local aoe=mod._aoe116
                if aoe and type(aoe.staff_secondary_geometry)=='function' then
                    footprint,radius,limit,reach=aoe.staff_secondary_geometry(secondary)
                end
                -- Missing native geometry is no extra contact evidence.
                if not footprint then limit=1 end
            end
            local group
            local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
            local api=core and core.smart_api
            if api and api.run_family_optional then
                local idle=NativeFields146.read_field146(wa,'current_action_name')=='none'
                group=api:run_family_optional(idle and 'SmartStaff.IdleCollateral19' or 'SmartStaff.ActiveCollateral20',.003,function(stop)
                    return visible_group(player,target,s,origin,fwd,footprint,radius,limit,reach,wa,stop)
                end)
            end
            -- Unknown optional collateral is not a verified lone target.
            pack.cluster=group or 1;pack.group_deferred20=group==nil
            if not group then
                self.scan_target=nil;self.spread_candidates=nil;self.scan_inferno_summary=nil;self.scan_owner20=nil
            end
            if group and s.name=='inferno' then
                pack.inferno_group_summary=self.scan_inferno_summary
            end
        end
        local live_build=builds:read_live(unit,weapon_ext,now())
        pack.build=live_build
        local result=Policy.tactic(wa and wa.template_name,pack)
        result.channel_ok=Policy.channel_valid(wa and wa.template_name,pack)
        local primary=Policy.primary_tactic(wa and wa.template_name,pack)
        -- HOTFIX127: bounded native-evidence diagnostics for shield and chain.
        -- No added input; reports only the evaluated tactical option.
        if staff_debug_enabled() and ((shield_front and (s.name=='voidblast' or s.name=='electrokinetic'))
            or (s.name=='electrokinetic' and pack.cluster>=3)) then
            local tick=now()
            if not self.last_tactical_log_at or tick-self.last_tactical_log_at>=2.5 then
                self.last_tactical_log_at=tick
                mod:info('SMARTSTAFF127 event=TACTIC staff=%s breed=%s shield=%s group=%d secondary=%s primary=%s decision=%s',
                    tostring(s.name),kind,tostring(shield_front==true),pack.cluster,
                    tostring(result.use==true),tostring(primary.use==true),tostring(result.reason))
            end
        end
        result.primary_ok=primary.use==true
        result.primary_reason=primary.reason
        result.distance=d
        result.cluster=pack.cluster;result.group_deferred20=pack.group_deferred20==true
        result.visible=visible
        result.aligned=aligned
        result.primary_aligned=primary_aligned
        result.primary_fov=primary_fov
        result.secondary_fov=secondary_fov
        result.elite=pack.elite
        result.special=pack.special
        result.disabler=pack.disabler
        result.mobile_disabler=pack.mobile_disabler
        result.shielded_target=pack.shielded_target
        result.shield_front=pack.shield_front
        result.control_recent=pack.control_recent
        result.breed_name=kind
        result.boss=pack.boss
        result.moving=moving
        result.breakpoint_shots=target.breakpoint_shots
        result.target_unit=target.unit
        result.target_point=p
        result.target_point_box=target.point_box
        result.hit_zone=target.hit_zone
        result.force_headshot=target.force_headshot==true
        result.native_reach=native_reach
        result.soulblaze=soul146
        result.inferno_group_summary=pack.inferno_group_summary
        -- Native equipment/talent snapshot was obtained before policy ranking;
        -- no second read with an inconsistent buff generation this tick.
        result.build=live_build
        -- Reuse the existing bounded native DoT guard and its owner/time
        -- checks. A burning flag or cached stack count cannot suppress input.
        -- Manual actions bypass this choice; urgent threats never wait.
        if s.name=='inferno' and not manual_attack and type(shared._dot_fire_decision146)=='function' then
            local ok,wait,urgent,why=pcall(shared._dot_fire_decision146,target.unit,d)
            if ok and wait==true and urgent~=true then
                result.use=false;result.primary_ok=false;result.channel_ok=false
                result.dot_wait28=true;result.reason=why or 'observed_dot_before_contact'
                return result
            end
        end
        if self.owner and self.charge_target==target.unit and wa
            and wa.current_action_name==s.charge_action then
            result=Policy.continue_committed146(wa.template_name,result,self.goal,self.stream_seconds)
        end
        return result
    end
    -- HOTFIX132. Native first-hit LOS for every fallback. Rank by actual
    -- distance AND central reticle error, not arbitrary enemy array order.
    -- An owned RMB charge may only switch to another valid SECONDARY target.
    -- Bounded scan every 90 ms during charge, 170 ms otherwise; 96 units,
    -- at most 10 current full native LOS/AI checks per scan.
    local function effective_decision(player,unit,s,origin,fwd,ext,wt,require_secondary,force_search,continuing,wa,peril)
        if not wa then wa=read(unit,'weapon_action');peril=(read(unit,'warp_charge') or {}).current_percentage end
        local t=now()
        local target=mod._target
        local d=decision(player,unit,s,target,origin,fwd,false,ext,wt,wa,peril)
        local function useful(x)
            return require_secondary and (x.use==true or (continuing and x.channel_ok==true)) or
                (not require_secondary and (x.use==true or x.primary_ok==true))
        end
        local name=wa and wa.template_name
        local function accept(x,candidate)
            self.last_good=candidate
            self.last_good_at=t
            return Policy.adapt(name,x,peril)
        end
        if useful(d) then return accept(d,target) end
        if self.last_good and t-self.last_good_at<=0.28 then
            local prior=decision(player,unit,s,self.last_good,origin,fwd,false,ext,wt,wa,peril)
            if useful(prior) then return accept(prior,self.last_good) end
        end
        if not force_search and t<self.next_fallback then return d end
        self.next_fallback=t+(require_secondary and .09 or .17)
        self.fallback_scans=self.fallback_scans+1
        local function alternatives20(stop,first_only)
        if stop and stop() then return nil end
        local enemies=shared._enemy_units(player,origin,stop,false,true)
        local shortlist={}
        -- A native enemy list can contain far more than 96 units. Scanning
        -- only entries 1..96 on every pass permanently starved later units.
        -- Rotate the bounded 96-unit window: same per-tick budget, full
        -- coverage across scans. Never relax final native LOS/FOV checks.
        local total=#enemies
        local limit=math.min(total,96)
        local scan_start=(self.fallback_cursor or 1)
        if scan_start<1 or scan_start>total then scan_start=1 end
        self.fallback_cursor=total>limit and
            ((scan_start+limit-1)%total)+1 or 1
        local fov=tonumber(shared._enemy_settings and shared._enemy_settings()) or 6
        local primary_fov=math.min(math.max(fov,0.1),
            s.name=='voidstrike' and 2.2 or (s.name=='inferno' and 5 or 4))
        local reach=require_secondary and s.reach or math.max(s.reach,
            s.name=='electrokinetic' and 29 or s.reach)
        local native_chain=wt and wt.actions and wt.actions[s.charge_action]
            and wt.actions[s.charge_action].chain_settings_targeting
        local native_chain_cone=s.name=='electrokinetic' and type(native_chain)=='table'
            and tonumber(native_chain.max_angle) or nil
        local native_chain_radius=s.name=='electrokinetic' and type(native_chain)=='table'
            and tonumber(native_chain.radius) or nil
        if s.name=='electrokinetic' and require_secondary
            and type(native_chain_radius)=='number' and native_chain_radius>2 then
            reach=math.min(reach,native_chain_radius-0.35)
        end
        if s.name=='inferno' then
            reach=math.min(reach,self.scan_inferno_reach or 9.5)
        end
        for i=0,limit-1 do
            if stop and stop() then return nil end
            local enemy=enemies[((scan_start+i-1)%total)+1]
            if enemy and alive(enemy,false) then
                local p=unit_pos(enemy)
                local dist=p and distance3(p,origin)
                if dist and dist>=1.5 and dist<=reach then
                    local offset=delta3(p,origin)
                    local err=offset and angle3(fwd,offset)
                    local actual_max=Policy.secondary_alignment_deg(name,fov,dist,
                        self.scan_inferno_spread,native_chain_cone)
                    if mod._spectator80_effective==true then
                        actual_max=math.min(actual_max,fov)
                    end
                    local cone=math.rad(require_secondary and actual_max
                        or math.max(primary_fov,actual_max))
                    if err and err<=cone then
                        local _,_,tags=breed(enemy)
                        tags=type(tags)=='table' and tags or {}
                        local priority=(tags.disabler and .16 or 0)
                            +(tags.special and .11 or 0)
                            +(tags.elite and .09 or 0)
                            +(tags.monster and .13 or 0)
                        -- Distances matter: the near valid target is generally
                        -- worth finishing before a farther speculative shot.
                        local score=(err/cone)*.55+(dist/reach)*.45-priority
                        shortlist[#shortlist+1]={unit=enemy,score=score}
                    end
                end
            end
        end
        if stop and stop() then return nil end
        table.sort(shortlist,function(a,b)return a.score<b.score end)
        local best,best_score,best_candidate=nil,nil,nil
        for i=1,math.min(#shortlist,10) do
            if stop and stop() then return nil end
            local candidate={unit=shortlist[i].unit}
            local found=decision(player,unit,s,candidate,origin,fwd,false,ext,wt,wa,peril)
            if useful(found) then
                if first_only then return found,candidate end
                local extra=found.use and math.min(4,found.cluster or 1)*.045 or 0
                local score=shortlist[i].score-extra
                if not best or score<best_score then
                    best,best_score,best_candidate=found,score,candidate
                end
            end
        end
        if stop and stop() then return nil end
        return best,best_candidate
        end
        local best,best_candidate
        if force_search and self.owner and require_secondary then
            best,best_candidate=alternatives20(nil,true)
        else
            local core=get_mod('SmartCombatCore')
            local api=core and core.smart_api
            if api and api.run_family_optional then
                best,best_candidate=api:run_family_optional('SmartStaff.AlternateContact20',.003,function(stop)
                    return alternatives20(stop,false)
                end)
            end
        end
        if best then
            self.fallback_hits=self.fallback_hits+1
            return accept(best,best_candidate)
        end
        -- Nurgle totems use the electric LMB projectile, NEVER the shorter
        -- RMB chain. Verify exact native actor and projectile flight separately.
        local G=mod._destructible88
        if not require_secondary and s.name=='electrokinetic'
            and G and type(G.staff_totem_candidate)=='function' then
            local candidate=G:staff_totem_candidate(origin,fwd,Policy.electro_totem_reach())
            if candidate then
                local found=decision(player,unit,s,candidate,origin,fwd,false,ext,wt,wa,peril)
                if useful(found) then return accept(found,candidate) end
            end
        end
        return d
    end
    local function cancel_cooling()
        if self.cool_goal then
            local guard=get_mod('SmartOverloads')
            if guard and type(guard._sc_cancel_staff_quell112)=='function' then
                pcall(guard._sc_cancel_staff_quell112)
            end
        end
        self.cool_goal=nil;self.cool_reason=nil
    end
    local function request_cooling(s,peril,budget,why,t,desired_goal)
        local guard=get_mod('SmartOverloads')
        if not guard or type(guard._sc_request_staff_quell112)~='function' then return false end
        local goal=self.cool_goal or desired_goal or Policy.recovery_target(
            read(self.player,'weapon_action').template_name,budget,peril,self.active_build)
        if type(goal)~='number' or type(peril)~='number' or peril<=goal then
            cancel_cooling();return false
        end
        local ok,accepted=pcall(guard._sc_request_staff_quell112,goal)
        if not ok or accepted~=true then return false end
        if not self.cool_goal then
            self.cool_started=t
            self.cool_requests=self.cool_requests+1
            log('QUELL','forecast_recovery',s,peril,string.format(
                'goal=%.3f cause=%s',goal,tostring(why)))
        end
        self.cool_goal=goal;self.cool_reason=why
        self.next_at=math.max(self.next_at or 0,t+0.16)
        return true
    end
    local function cooling_tick(s,peril,t)
        if not self.cool_goal then return false end
        if type(peril)~='number' or peril<=self.cool_goal then
            self.cool_done=self.cool_done+1
            log('READY','quell_target_reached',s,peril,
                'goal='..tostring(self.cool_goal))
            cancel_cooling()
            self.next_at=t+0.15
            self.cool_exit_until=t+0.65
            return true
        end
        if not request_cooling(s,peril,nil,self.cool_reason or 'recovery',t) then
            cancel_cooling()
            return false
        end
        return true
    end
    local function permit(unit,s,fraction,current,planned_seconds,ext,wt,peril,manual,wa,next_cast)
        local current_stats=stats(unit)
        if not current_stats or not clock146(peril) or peril>1.2 then
            return false,'peril_or_stats_unknown',nil
        end
        local budget,reason=live_budget(unit,s,ext,wt,current_stats,fraction,current,planned_seconds,wa,next_cast)
        if not budget then return false,reason,nil end
        local allowed,why=Policy.resource_admission(peril,budget.total,budget.lead,get_mod('SmartOverloads'))
        return allowed,why,budget
    end
    local function primary_attack_action(s)
        return s.name=='inferno' and 'action_shoot_flame' or 'rapid_left'
    end
    -- Consult the same predictor as camera tracking immediately before a
    -- synthetic native press. In particular, a late target turn/obstacle must
    -- not release a charge using the earlier tactical decision.
    local function projectile_release_ready(unit,s,d,origin,fwd,wt,secondary,wa)
        local player,current,targeting,physics=shared._direct_local_context()
        local cycle=mod._fire_cycle
        local ext=ScriptUnit.has_extension(unit,'weapon_system')
        local epoch=mod._targeting_context_epoch18 or 0
        local action_name=secondary and s.fire_action or primary_attack_action(s)
        local native,_,slot,equipped=cycle.native_weapon_owner(mod,unit,wa,ext,nil,
            player,targeting,physics)
        local action=wt and wt.actions and wt.actions[action_name]
        local context=native and NativeFields146.read_field146(native,'action_context_id')
        local started=native and NativeFields146.read_field146(native,'start_t')
        local running=native and NativeFields146.read_field146(native,'current_action_name')
        if current~=unit or not native or slot~='slot_secondary' or equipped.weapon_template~=wt
            or Policy.model(native.template_name)~=s or not action or not d or not d.target_unit
            or not clock146(context) or not (clock146(started) or running=='none' and started==-math.huge)
            or secondary and running~=s.charge_action then
            log('SKIP','release_profile_owner_invalid',s,nil,secondary and 'charged_release' or 'primary_release')
            return false
        end
        local mode=cycle.live_description(action,nil,ext,native,unit,nil,action_name)
        if not mode or mode.configuration_unobserved146 or mode.family=='unknown'
            or epoch~=(mod._targeting_context_epoch18 or 0) then
            log('SKIP','release_profile_configuration_unavailable',s,nil,action_name)
            return false
        end
        -- Actual non-projectile Staff actions are owned by their existing native
        -- marker, electrical targeting and flame-cone gates, not a ballistic bolt.
        -- The generation is still verified before that distinction is made.
        local profile={template_name=native.template_name,damage_action=action,damage_action_name=action_name,
            owner_epoch18=epoch,action_context18=context,action_start18=started,
            mode=mode,mode_key=tostring(native.template_name)..'/'..action_name,
            release_now=true}
        if not d.target_point then return false end
        local requested={unit=d.target_unit,hit_zone=d.hit_zone,distance=d.distance,
            point_box=d.target_point_box or Vector3Box(d.target_point),
            disabler=d.disabler==true,force_headshot=d.force_headshot==true}
        if type(shared._projectile_fire_alignment)~='function' then
            return mode.family~='projectile'
        end
        local ok,aligned,forecast,why=pcall(shared._projectile_fire_alignment,
            requested,origin,fwd,now(),profile)
        if not ok or aligned==false then
            log('SKIP',not ok and 'projectile_prediction_error' or ('projectile_'..tostring(why or 'alignment')),
                s,nil,secondary and 'charged_release' or 'primary_release')
        end
        -- A projectile must obtain positive trajectory evidence; nil is the
        -- explicitly delegated non-projectile result, not a projectile permit.
        return ok and (mode.family=='projectile' and (aligned==true
            or aligned==nil and action.track_towards_target
                and requested.projectile_prediction_reason=='native_homing_owner')
            or mode.family~='projectile' and aligned~=false)
    end
    local function primary_cost(unit,s,ext,wt,wa,current_stats)
        if not wa or Policy.model(wa.template_name)~=s or not wt or (wt.name and wt.name~=wa.template_name) then
            return nil,'native_weapon_changed'
        end
        local action=wt.actions and wt.actions[primary_attack_action(s)]
        if not action or action.start_input~='shoot_pressed' then return nil,'native_primary_missing' end
        return Policy.primary_budget(wa.template_name,{fire=charge_template(ext,action),stats=current_stats})
    end
    local function primary_permit(unit,s,ext,wt,peril,wa)
        if not clock146(peril) or peril>1.1 then return false,'primary_meter_unknown',nil end
        wa=wa or read(unit,'weapon_action')
        local cost,reason=primary_cost(unit,s,ext,wt,wa,stats(unit))
        if cost==nil then return false,reason or 'primary_budget_unknown',nil end
        local allowed,why=Policy.resource_admission(peril,cost,0.10,get_mod('SmartOverloads'))
        -- Keep existing recovery reason contract.
        if why=='fallback_peril_cap' then why='primary_fallback_cap' end
        return allowed,why,cost
    end
    -- Generic LMB and staff-specific LMB use this same production gate.
    function self:primary_permit(unit,wa)
        local _,current=shared._direct_local_context()
        if not current or current~=unit or read(unit,'weapon_action')~=wa then
            return false,'native_staff_context_unavailable'
        end
        local s=wa and Policy.model(wa.template_name)
        if not s then return false,'unsupported_staff' end
        local ext=ScriptUnit.has_extension(unit,'weapon_system')
        local wt=ext and ext.weapon_template and ext:weapon_template()
        local warp=read(unit,'warp_charge')
        return primary_permit(unit,s,ext,wt,warp and warp.current_percentage,wa)
    end
    -- The ballistic module writes position, not position_valid. Only consume
    -- a fresh observation from that exact native charge generation. A miss can
    -- still produce a native endpoint; the existing target-distance gate and
    -- visibility checks remain authoritative. Never use a reset vector.
    local function marker_identity17(wa)
        if not wa or wa.template_name~='forcestaff_p1_m1' or wa.current_action_name~='action_charge' then return nil end
        local context=NativeFields146.read_field146(wa,'action_context_id')
        local start=NativeFields146.read_field146(wa,'start_t')
        if not clock146(context) or not clock146(start) then return nil end
        return context,start
    end
    local function marker_action17(unit,world)
        local weapon=ScriptUnit.has_extension(unit,'weapon_system')
        local handler=weapon and weapon._action_handler
        local registered=handler and handler._registered_components
        local lane=registered and registered.weapon_action
        local action=lane and lane.running_action
        local settings=action and action._action_settings
        if action and action._player_unit==unit and action._physics_world==world and settings
            and settings.position_finder_module_class_name=='ballistic_raycast_position_finder' then
            return action
        end
    end
    local function marker_position17(unit,action)
        local data=ScriptUnit.has_extension(unit,'unit_data_system')
        local finder=action._position_finder_module
        if not data or data~=action._unit_data_extension or not finder
            or finder._position_finder_component~=data:write_component('action_module_position_finder') then return nil end
        return NativeFields146.read_field146(data:read_component('action_module_position_finder'),'position')
    end
    local function observe_marker17(action,dt,t)
        local _,unit,_,world=shared._direct_local_context()
        if not world or not action or marker_action17(unit,world)~=action then return end
        marker17=nil
        local wa=read(unit,'weapon_action')
        local context,start=marker_identity17(wa)
        if not context or not clock146(t) or t<start then return end
        local position=marker_position17(unit,action)
        if not position then return end
        local ok,box=pcall(function()
            local n=Vector3.length(position)
            if not clock146(n) or n<=0.000001 then return nil end
            return Vector3Box(position)
        end)
        if ok and box then
            marker17={epoch=mod._targeting_context_epoch18 or 0,context=context,start=start,t=t,box=box}
        end
    end
    if type(mod.hook_safe)=='function' then
        mod:hook_safe('ActionOverloadChargePositionFinder','fixed_update',observe_marker17)
        mod:hook_safe('ActionOverloadChargePositionFinder','finish',function(action)
            if not marker17 then return end
            local _,unit,_,world=shared._direct_local_context()
            if world and marker_action17(unit,world)==action then marker17=nil end
        end)
    end
    function shared._staff_blast_marker17(unit)
        local _,current,_,world=shared._direct_local_context()
        if not world or current~=unit then return nil end
        local action=marker_action17(unit,world)
        if not action then return nil end
        local wa=read(unit,'weapon_action')
        local context,start=marker_identity17(wa)
        if not context then return nil end
        local position=marker_position17(unit,action)
        if not position then return nil end
        local t=native_time146()
        local r=marker17
        if not r or r.epoch~=(mod._targeting_context_epoch18 or 0) or r.context~=context or r.start~=start
            or not clock146(t) or t<r.t or t-r.t>0.05 then return nil end
        local ok,gap=pcall(function()return Vector3.length(position-r.box:unbox())end)
        if ok and clock146(gap) and gap<0.00001 then return position end
        return nil
    end
    local function native_blast_marker_ok(unit,s,fraction,d)
        if s.name~='voidblast' then return true,nil,nil,'not_applicable' end
        -- Never substitute a stale mod._target when fallback targeting selected
        -- a different enemy. Check the SAME live, LOS-verified target as policy.
        local victim=d and d.target_unit
        if not victim or not alive(victim,false) then
            return false,nil,0,'target_unavailable'
        end
        local blast=shared._staff_blast_marker17(unit)
        local aim=d.target_point or unit_pos(victim)
        local body=unit_pos(victim)
        -- The native marker lies on the ground, while target aim can be a
        -- head/weakspot. Use the nearest of those two actual target locations.
        local aim_gap=blast and aim and distance3(blast,aim)
        local body_gap=blast and body and distance3(blast,body)
        local gap=aim_gap and body_gap and math.min(aim_gap,body_gap)
            or aim_gap or body_gap
        local ok,limit,reason=Policy.voidblast_marker_gate(gap,fraction)
        return ok,gap,limit,reason
    end
    -- B14: the existing single-anchor native forecast may refine an already
    -- legal tactical secondary. Never infer collateral damage from cluster size.
    -- An owned charge is compared once at its release boundary, using remaining
    -- native cost/time, not the cost of restarting a new charge.
    local function charge_floor30(ct,st,minimum)
        local function finite(v) return type(v)=='number' and v==v and v>=0 and v<math.huge end
        if not ct or not st or not finite(minimum) or not finite(ct.charge_duration)
            or ct.charge_duration<=0 or not finite(st.charge_up_time) or st.charge_up_time<=0 then return nil end
        local base=ct.min_charge==nil and 0 or ct.min_charge
        local delay=ct.charge_delay==nil and 0 or ct.charge_delay
        if not finite(base) or base>=1 or not finite(delay) then return nil end
        return math.min(1,base+(1-base)*math.max(0,minimum-delay)/(ct.charge_duration*st.charge_up_time))
    end
    local function live_charge_floor30(unit,s,ext,wt,wa)
        local ca=wt.actions[s.charge_action]
        if not ca or wa.current_action_name~=s.charge_action then return nil end
        local link=ca.allowed_chain_actions and ca.allowed_chain_actions[s.fire_input]
        local scale=NativeFields146.read_field146(wa,'time_scale')
        local chain=link and link.action_name==s.fire_action and not link.running_action_state_requirement
            and Policy.native_chain_time30(ca,link,scale,inverted_kinds30,s.fire_input)
        if type(chain)~='number' then return nil end
        local minimum=math.max(ca.minimum_hold_time or 0,s.minimum_hold,chain)
        return charge_floor30(charge_template(ext,ca),stats(unit),minimum)
    end
    local function native_plan28(unit,s,d,ext,wt,wa,peril,committed,stop18)
        if stop18 and stop18() then return nil end
        if type(shared._staff_damage_forecast28)~='function' or type(Policy.plan_native28)~='function'
            or not d or d.dot_wait28==true or not d.target_unit or d.visible~=true
            or (self.owner and not committed) or self.primary_pending or self.fired then return nil end
        local group=(d.cluster or 1)>1
        if group and (not d.use or not committed and Policy.combat_mode(wa.template_name,d,peril,self.primary_streak,self.secondary_streak)~='secondary') then return nil end
        local pn=primary_attack_action(s)
        local action_name=wa and wa.current_action_name
        local elapsed=native_action_elapsed_next21(wa)
        if committed then
            if not self.owner or action_name~=s.charge_action or not elapsed or not d.use then return nil end
        elseif action_name~='none' and not (action_name==pn and elapsed and elapsed>=0.65) then return nil end
        local a=wt.actions[pn]
        local ca=wt.actions[s.charge_action]
        local fa=wt.actions[s.fire_action]
        local st=stats(unit)
        if not a or not ca or not fa or not st then return nil end
        local function scalar(x) return type(x)=='number' and x==x and x>-math.huge and x<math.huge end
        local function handling(action)
            if not action.weapon_handling_template then return {},1 end
            local ok,x=pcall(ext._weapon_tweak_template,ext,'weapon_handling',action.weapon_handling_template)
            if not ok or type(x)~='table' then return nil end
            local scale=x.time_scale or 1
            if not scalar(scale) or scale<=0 then return nil end
            return x,scale
        end
        local function scale_for(action)
            local h,scale=handling(action)
            if not h then return nil end
            local sum,n=0,0
            for _,key in ipairs(action.time_scale_stat_buffs or {}) do
                if st[key]~=nil then
                    if not scalar(st[key]) then return nil end
                    sum=sum+st[key];n=n+1
                end
            end
            scale=scale*(sum-(n-1))
            -- Native kind metadata resolves both ordinary slow actions and
            -- inverted charge chains; missing metadata remains unknown.
            if not scalar(scale) or scale<=0 or (scale<1 and type(inverted_kinds30)~='table') then return nil end
            local limits=NetworkConstants and NetworkConstants.action_time_scale
            if limits and scalar(limits.min) and scalar(limits.max) then
                if type(gameplay_limits28)~='table' then return nil end
                local gameplay_max=gameplay_limits28[action.kind] or limits.max
                if not scalar(gameplay_max) then return nil end
                -- Match ActionHandler's second, action-kind-specific clamp.
                scale=math.max(limits.min,math.min(limits.max,gameplay_max,scale))
            elseif scale~=1 then return nil end
            return scale,h
        end
        local ps,ph=scale_for(a);local fs,fh=scale_for(fa);local cs=scale_for(ca)
        if committed then
            cs=NativeFields146.read_field146(wa,'time_scale')
            if not scalar(cs) or cs<=0 then return nil end
        end
        if not ps or not fs or not cs then return nil end
        local function flight(action)
            if action.kind~='spawn_projectile' then return 0 end
            local p=action.projectile_template
            local l=p and p.locomotion_template
            local spawn=l and l.spawn_projectile_parameters
            local physics=l and l.integrator_parameters
            local speed=spawn and spawn.initial_speed
            if not scalar(speed) or speed<=0 or not physics or physics.gravity~=0
                or physics.drag_coefficient~=0 then return nil end
            return d.distance/speed
        end
        local travel=flight(a)
        local delay=a.fire_time or (ph.fire_rate and ph.fire_rate.fire_time)
        if travel==nil or not scalar(delay) or delay<0 then return nil end
        if stop18 and stop18() then return nil end
        self.native_damage_calls28=(self.native_damage_calls28 or 0)+1
        local ok,damage,hp=pcall(shared._staff_damage_forecast28,unit,d.target_unit,wt,pn,1,d)
        if not ok or not scalar(damage) or damage<=0 or not scalar(hp) or hp<=0 then return nil end
        local fire=charge_template(ext,a)
        local pcost=Policy.primary_budget(wa.template_name,{fire=fire,stats=st})
        if not fire or not scalar(fire.warp_charge_percent) or not scalar(pcost) then return nil end
        local primary_delay=a.kind=='spawn_projectile' and delay/ps or delay
        local link=ca.allowed_chain_actions and ca.allowed_chain_actions[s.fire_input]
        local chain_wait=link and Policy.native_chain_time30(ca,link,cs,inverted_kinds30,s.fire_input)
        local minimum=link and link.action_name==s.fire_action and not link.running_action_state_requirement
            and chain_wait and math.max(ca.minimum_hold_time or 0,chain_wait) or nil
        if not minimum then return nil end
        minimum=math.max(minimum,s.minimum_hold)
        local e={source='native-damage-forecast',hp=hp,peril=peril,
            primary={mode='primary',action_name=pn,entry_action=pn,input='shoot_pressed',
                damage=damage,lead=primary_delay+travel,cast_start=0,cost=pcost},
            secondaries={},scales={[pn]=ps,[s.fire_action]=fs},secondary_lower_bound=minimum,
            inverted_kinds30=inverted_kinds30,anchor_only14=group or committed~=nil,
            minimum_fraction14=committed and committed.goal or (group and d.fraction or nil)}
        local secondary_flight=flight(fa)
        local secondary_delay=fa.kind=='trigger_explosion' and 0 or fa.fire_time
        if secondary_flight~=nil and scalar(secondary_delay) then
            e.secondary_lower_bound=minimum+secondary_delay/fs+secondary_flight
        end
        -- A lethal primary before the earliest native secondary contact
        -- dominates every charge fraction; no extra damage calls are needed.
        local lethal_first=not e.anchor_only14 and damage>=hp and e.primary.lead<=e.secondary_lower_bound
        d.secondary_geometry28=d.aligned==true and d.visible==true
            and d.mobile_disabler~=true and d.moving~=true
            and type(d.distance)=='number' and d.distance>=1.5 and d.distance<=s.reach
        if d.secondary_geometry28 and not lethal_first then
            local flight_time=secondary_flight
            local ct,ft=get_templates(ext,wt,s)
            if flight_time~=nil and ct and ft and scalar(ct.charge_duration)
                and scalar(st.charge_up_time) and ct.charge_duration>0 and st.charge_up_time>0 then
                -- A native chain may become legal only after a nominal partial
                -- goal has already become full. Forecast the charge attainable
                -- at that window, not an impossible fraction below it.
                local floor=charge_floor30(ct,st,minimum)
                if floor==nil then return nil end
                floor=math.max(floor,e.minimum_fraction14 or 0,committed and committed.fraction or 0)
                local previous_fraction
                local effect=shared._staff_effect_forecast28
                local stream_ticks,stream_times,pulse_interval,stop_time
                if s.name=='electrokinetic' and type(effect)=='function' then
                    local stop=fa.stop_time
                    if scalar(stop) then stop_time=stop
                    elseif type(stop)=='table' and stop[1]==stop[2] then stop_time=stop[1] end
                    if not scalar(stop_time) or stop_time<=0 then stop_time=nil end
                    -- ActionChainLightning deals root damage at finish; its
                    -- stop time is native fixed elapsed, not animation scale.
                    if stop_time then e.secondary_lower_bound=minimum+stop_time end
                elseif s.name=='inferno' and type(effect)=='function' then
                    local ok_range,flame=pcall(ext.size_of_flame_template,ext)
                    local ramps=fh and fh.flamer_ramp_up_times
                    local first=fh and fh.fire_rate and fh.fire_rate.fire_time
                    local session=Managers and Managers.state and Managers.state.game_session
                    local step=session and session.fixed_time_step
                    local cycle=mod._fire_cycle
                    if cycle and type(cycle.live_description)=='function' then
                        local good,mode=pcall(cycle.live_description,fa,nil,ext,wa,unit,now(),s.fire_action)
                        pulse_interval=good and mode and mode.shot_interval
                    end
                    if ok_range and type(flame)=='table' and scalar(flame.range) and flame.range>0
                        and d.distance<=flame.range and type(ramps)=='table' and #ramps>0 and #ramps<=8
                        and scalar(first) and first>=0 and scalar(step) and step>0 and step<=0.1
                        and scalar(pulse_interval) and pulse_interval>0
                        and scalar(ft.charge_cost) and ft.charge_cost>0 then
                        stream_ticks={};stream_times={}
                        local elapsed=first+d.distance/flame.range*0.4
                        local cumulative=0
                        for index=1,8 do
                            if stop18 and stop18() then return nil end
                            local interval=ramps[math.min(index,#ramps)]
                            if not scalar(interval) or interval<=0 then break end
                            elapsed=elapsed+interval
                            self.native_damage_calls28=(self.native_damage_calls28 or 0)+1
                            local good,result=pcall(effect,unit,d.target_unit,wt,s.fire_action,1,d,{target_index=index})
                            if not good or not result or not scalar(result.damage_min) or result.damage_min<=0 then break end
                            cumulative=cumulative+result.damage_min
                            stream_ticks[index]=cumulative
                            -- One fixed step covers the native due-time edge.
                            stream_times[index]=math.max(fa.minimum_hold_time or 0,elapsed+step)
                            if cumulative>=hp then break end
                        end
                        if stream_times[1] then e.secondary_lower_bound=minimum+stream_times[1] end
                    end
                end
                -- Three bounded charge candidates; evaluate the actual native
                -- damage helper, not a fabricated damage-per-charge multiplier.
                local options=floor>0 and floor<.35 and {floor,.35,1} or {.35,.65,1}
                for _,requested in ipairs(options) do
                    if stop18 and stop18() then return nil end
                    local fraction=math.max(requested,floor)
                    local release_delay=fa.kind=='trigger_explosion' and 0 or fa.fire_time
                    local duration,sd,upper,semantics=0
                    if s.stream then
                        release_delay=0
                        if stop_time then
                            duration=stop_time
                            self.native_damage_calls28=(self.native_damage_calls28 or 0)+1
                            local good,result=pcall(effect,unit,d.target_unit,wt,s.fire_action,fraction,d,{})
                            if good and result then
                                sd,upper=result.damage_min,result.damage_max
                                semantics='CONDITIONAL_LOWER_BOUND'
                            end
                        elseif stream_ticks then
                            local capacity=fraction/ft.charge_cost
                            for index=1,#stream_ticks do
                                if stream_times[index]>capacity then break end
                                sd=stream_ticks[index];duration=stream_times[index]
                                if sd>=hp then break end
                            end
                            semantics='CONDITIONAL_CONTINUOUS_CONTACT'
                        end
                    elseif fraction~=previous_fraction then
                        self.native_damage_calls28=(self.native_damage_calls28 or 0)+1
                        local good,value=pcall(shared._staff_damage_forecast28,unit,d.target_unit,wt,s.fire_action,fraction,d)
                        if good then sd=value end
                    end
                    local budget=Policy.runtime_budget(wa.template_name,{charge=ct,fire=ft,stats=st,
                        current_fraction=committed and committed.fraction or 0,target_fraction=fraction,
                        minimum_hold=minimum,elapsed=committed and elapsed or 0,in_charge=committed~=nil,
                        stream_seconds=duration,fire_delay=release_delay,pulse_interval=pulse_interval,
                        minimum_fire_hold=fa.minimum_hold_time})
                    if budget and scalar(release_delay) and fraction~=previous_fraction then
                        previous_fraction=fraction
                        if scalar(sd) and sd>0 then
                            local cast=budget.lead-release_delay-duration
                            e.secondaries[#e.secondaries+1]={mode='secondary',action_name=s.fire_action,
                                entry_action=s.charge_action,input='charge',damage=sd,fraction=fraction,
                                damage_max=upper,damage_semantics=semantics,stream_seconds=duration,
                                lead=cast+release_delay/fs+flight_time+duration,cast_start=cast,cost=budget.total}
                        end
                    end
                end
            end
        end
        self.native_forecasts28=(self.native_forecasts28 or 0)+1
        if stop18 and stop18() then return nil end
        e.stop18=stop18
        local plan=Policy.plan_native28(wt,d,e)
        self.last_native_plan28=plan
        return plan,hp
    end
    local function optional_native_plan18(unit,s,d,ext,wt,wa,peril,committed)
        local core=get_mod('SmartCombatCore')
        local api=core and core.smart_api
        if api and api.run_family_optional then
            return api:run_family_optional('SmartAiming.StaffForecast',.003,function(stop)
                local plan,hp=native_plan28(unit,s,d,ext,wt,wa,peril,committed,stop)
                return plan,hp,not stop()
            end)
        end
    end
    -- Physical LMB finishing a synthetic RMB charge is a native action, not a
    -- blanket takeover. Revalidate *now*, after the player's press, against
    -- LOS/FOV/target, current action, peril/buffs, native input validity, and
    -- the remaining stream cost. Reject by releasing only OUR RMB; never touch
    -- or replay the physical LMB.
    local function manual_charge_handoff(handler,unit,wa,s)
        local ext=ScriptUnit.has_extension(unit,'weapon_system')
        local wt=ext and ext.weapon_template and ext:weapon_template()
        if not wt or type(wt.actions)~='table' then return false,'weapon_template_unavailable' end
        local origin,fwd=shared._hook_camera(nil,handler._player,unit)
        if not origin or not fwd then return false,'camera_unavailable' end
        self.current_inferno_weapon_cap=s.name=='inferno' and inferno_weapon_stack_cap146(ext) or nil
        local warp=read(unit,'warp_charge')
        local peril=warp and tonumber(warp.current_percentage)
        local d=decision(unit,unit,s,mod._target,origin,fwd,false,ext,wt,wa,peril)
        if not d.use then return false,'target_'..tostring(d.reason) end
        local charge_comp=read(unit,'action_module_charge')
        local level=charge_comp and tonumber(charge_comp.charge_level)
        local charge_t=get_templates(ext,wt,s)
        local native_duration=s.charge_duration
        if charge_t and charge_t.charge_duration then
            local value=charge_t.charge_duration
            native_duration=(type(value)=='table' and
                (tonumber(value.lerp_basic) or native_duration)) or tonumber(value) or native_duration
        end
        local elapsed=native_action_elapsed_next21(wa)
        if elapsed==nil then return false,'native-fixed-clock-unavailable' end
        if elapsed<s.minimum_hold then return false,'native_minimum_hold' end
        local fraction,measured=Policy.charge_fraction(level,elapsed,native_duration)
        -- Charge already paid: do not count it twice, but always budget the
        -- actual release plus native-bounded stream and network safety margin.
        if not measured then return false,'native_charge_level_unknown' end
        local safe,why,budget=permit(unit,s,fraction,fraction,d.stream_seconds,
            ext,wt,peril,false,wa)
        if not safe then return false,'peril_'..tostring(why),budget end
        if not native_valid(ext,s.fire_input,'action_one_pressed',s.fire_action) then
            return false,'native_charged_fire_unavailable',budget
        end
        local marker_ok,marker_gap,marker_limit,marker_reason=
            native_blast_marker_ok(unit,s,fraction,d)
        if not marker_ok then
            return false,'native_blast_'..tostring(marker_reason)..':'
                ..tostring(marker_gap or 'missing')..'/'..tostring(marker_limit),budget
        end
        return true,'safe_native_manual_handoff',budget,d
    end
    function self:prediction_delay(unit)
        if self.player~=unit or not self.owner or not self.goal then return 0 end
        local _,current=shared._direct_local_context()
        if not current or current~=unit or not self.owner then return 0 end
        local wa=read(unit,'weapon_action')
        local s=wa and Policy.model(wa.template_name)
        if not s or wa.current_action_name~=s.charge_action then return 0 end
        local cc=read(unit,'action_module_charge')
        local level=cc and tonumber(cc.charge_level)
        if not level or level<0 or level>1 then return nil end
        local ext=ScriptUnit.has_extension(unit,'weapon_system')
        local wt=ext and ext.weapon_template and ext:weapon_template()
        local ct=wt and wt.actions and charge_template(ext,wt.actions[s.charge_action])
        local duration=ct and tonumber(ct.charge_duration)
        local buffs=stats(unit)
        local multiplier=buffs and buffs.charge_up_time
        if not clock146(duration) or duration<=0 or not clock146(multiplier) or multiplier<=0 then return nil end
        return math.max(0,self.goal-level)*duration*multiplier
    end
    function self:commitment(unit)
        local _,current=shared._direct_local_context()
        if not current or current~=unit or not self.owner or self.player~=unit or not self.charge_target
            or not alive(self.charge_target,false) then return nil end
        local wa=read(unit,'weapon_action')
        local s=wa and Policy.model(wa.template_name)
        if not s or self.name~=s.name then return nil end
        if wa.current_action_name~=s.charge_action and wa.current_action_name~=s.fire_action then return nil end
        return self.charge_target,wa.template_name
    end
    -- Capture the exact native scope of an admitted secondary request. This is
    -- a receipt, not an ACK: the next native context must confirm the charge.
    local function secondary_request15(wa,ext,handler,fixed,s)
        local context=NativeFields146.read_field146(wa,'action_context_id')
        local previous=NativeFields146.read_field146(wa,'start_t')
        local unit=handler and handler._player and handler._player.player_unit
        local native,native_handler,slot,equipment=mod._fire_cycle.native_weapon_owner(mod,unit,wa,ext,handler)
        if not native or slot~='slot_secondary' or not clock146(fixed) or not clock146(context)
            or (previous~=-math.huge and not clock146(previous))
            or Policy.model(native.template_name)~=s then return nil end
        return {component=native,extension=ext,native_handler=native_handler,
            handler=handler,player=unit,slot=slot,weapon=native.template_name,
            equipment=equipment,epoch=mod._targeting_context_epoch18 or 0,
            before_context=context,before_start=previous,fixed=fixed,action=s.charge_action,raw='action_two_hold'}
    end
    local function secondary_observe15(wa,ext,handler,fixed,s)
        local r=self.secondary_receipt15
        if not r or r.epoch~=(mod._targeting_context_epoch18 or 0)
            or not NativeInput25.primary_receipt_same143(r,wa,ext,handler) then return false end
        local native,native_handler,slot,equipment,_,lane=mod._fire_cycle.native_weapon_owner(
            mod,r.player,wa,ext,handler)
        local action_name=wa.current_action_name
        local running=lane and lane.running_action
        if not native or native~=r.component or native_handler~=r.native_handler
            or slot~=r.slot or equipment~=r.equipment or not running
            or not equipment.actions or equipment.actions[action_name]~=running
            or running._action_settings~=equipment.weapon_template.actions[action_name] then return false end
        local ctx=NativeFields146.read_field146(wa,'action_context_id')
        local start=NativeFields146.read_field146(wa,'start_t')
        local raw=NativeFields146.read_field146(wa,'used_input')
        if not r.charge_context and NativeInput25.primary_root_ack143(r,wa,ext,handler,fixed) then
            r.charge_context=ctx;r.charge_start=start
        end
        if r.charge_context~=nil and wa.current_action_name==s.charge_action then
            return ctx==r.charge_context and start==r.charge_start and raw==r.raw
        end
        if r.charge_context~=nil and wa.current_action_name==s.fire_action then
            local request=self.native_secondary_request
            local generation=request and request.generation
            return generation~=nil and generation.context==ctx and generation.started==start and raw==request.native_input
        end
        return false
    end

    local receipt = {}
    function receipt.primary(wa,ext,handler,s,target,fixed,competing,press_cache,index)
        local cycle=mod._fire_cycle
        local name=primary_attack_action(s)
        local request=cycle.specialized_request(mod,wa,ext,handler,'shoot_pressed',name,'action_one_pressed',
            wa.current_action_name~='none')
        if not request or not cycle.watch_specialized(mod,request,self.native_secondary_request) then return false end
        if competing then
            if not NativeInput25.admit_primary_root143(competing,wa,ext,handler,fixed,name,target) then
                cycle.retire_specialized(mod,request)
                return false
            end
            request.physical_admission={fixed=request.fixed,press=competing.rp,hold=competing.rh,release=competing.rr}
        else
            press_cache[index]=true
        end
        request.emitted=true
        self.native_primary_request=request
        self.primary_pending_unit=target
        self.primary_pending=now()
        return true
    end

    function receipt.secondary(wa,ext,handler,s,service,manual_rmb,press_cache,index)
        local cycle=mod._fire_cycle
        if manual_rmb then
            local held,known=shared._physical_hold(service,'action_two_hold')
            if known~=true or held~=true or NativeFields146.read_field146(wa,'used_input')~='action_two_hold' then
                return false
            end
        elseif not secondary_observe15(wa,ext,handler,native_time146(),s) then
            return false
        end
        local request=cycle.specialized_request(mod,wa,ext,handler,s.fire_input,s.fire_action,'action_one_pressed',true)
        if not request or not cycle.watch_specialized(mod,request) then return false end
        request.physical_charge=manual_rmb
        press_cache[index]=true
        request.emitted=true
        self.native_secondary_request=request
        return true
    end

    function receipt.observe(request,wa,ext,handler,s,t,fixed,primary)
        if not request then return false end
        local cycle=mod._fire_cycle
        local g=request.generation
        local owned=cycle.specialized_owner(mod,request,wa,ext,handler)
        if owned and g and not g.retired then
            if not request.admission_seen then
                request.admission_seen=true
                if primary then
                    self.primary_ack=self.primary_ack+1
                else
                    self.confirmed=true;self.channel_started=t
                    self.secondary_ack=(self.secondary_ack or 0)+1
                end
                log('ACK',primary and 'native_primary_admitted' or 'native_secondary_admitted',s,nil,request.action)
            end
            local flame,paid=false,g.warp_payment_at~=nil and g.warp_before~=nil and g.warp_after~=nil
            local emissions=g.emissions
            for i=1,#emissions do
                local pulse=emissions[i]
                emissions[i]=nil
                if pulse.origin~='native_handoff' then
                    flame=true
                    paid=paid or pulse.warp_before~=nil and pulse.warp_after~=nil
                    self.native_flame_pulses=(self.native_flame_pulses or 0)+1
                end
            end
            if paid and not request.payment_seen then
                request.payment_seen=true
                self.native_warp_payments=(self.native_warp_payments or 0)+1
            end
            local projectile=g.projectile_dispatch_at~=nil
            local local_release=g.projectile_local_release_at~=nil
            local cast=g.local_cast_at~=nil or g.channel_started_at~=nil and g.channel_last_fixed~=nil
            if not request.delivery_seen and not request.handoff and (flame or projectile or local_release or cast) then
                request.delivery_seen=true
                request.recovery_ready=not s.stream or primary
                if primary then
                    if flame or projectile then self.primary_emitted=self.primary_emitted+1 end
                    if local_release and not projectile then self.primary_local_release=self.primary_local_release+1 end
                    self.primary_streak=math.min(6,self.primary_streak+1)
                    self.secondary_streak=0
                    local target=flame and self.primary_pending_unit
                    if s.name=='inferno' and target then
                        self.spread_recent[target]=t
                        self.spread_native_starts=self.spread_native_starts+1
                        if self.hybrid_target==target then
                            self.hybrid_ack_unit=target;self.hybrid_ack_at=t;self.hybrid_ack_generation=g.started
                        end
                    end
                else
                    self.success_observed=self.success_observed+1
                    self.secondary_streak=math.min(6,self.secondary_streak+1)
                    self.primary_streak=0
                end
                log('RELEASE_OBSERVED',flame and 'native_flame_pulse' or projectile and 'host_projectile_dispatch'
                    or local_release and 'local_projectile_release' or g.kind,s,nil,request.action)
            end
            if g.action_terminal or primary and g.terminal then
                self.native_terminals=(self.native_terminals or 0)+1
            elseif NativeFields146.read_field146(wa,'action_context_id')==g.context
                and wa.current_action_name==request.action and wa.start_t==g.started then
                return false
            else
                self.native_terminal_unknown=(self.native_terminal_unknown or 0)+1
            end
        elseif owned and not g and fixed<=request.input_deadline then
            return false
        elseif primary then
            self.primary_no_ack=self.primary_no_ack+1
        else
            self.native_terminal_unknown=(self.native_terminal_unknown or 0)+1
        end
        cycle.retire_specialized(mod,request)
        return true
    end
    function receipt.handoff(wa,ext,handler,reason)
        local request=self.native_primary_request or self.native_secondary_request
        if not mod._fire_cycle.specialized_owner(mod,request,wa,ext,handler) then return false end
        local g=request.generation
        if not g or g.retired or g.action_terminal or wa.action_context_id~=g.context
            or wa.start_t~=g.started or wa.current_action_name~=request.action then return false end
        request.handoff=reason
        self.owner=false;self.burst_at=nil;self.secondary_receipt15=nil
        if mod._inferno_spread_hint146 and mod._inferno_spread_hint146.owner==self then
            mod._inferno_spread_hint146=nil
        end
        return true
    end
    function self:observe_reload20(handler,unit)
        local wa=read(unit,'weapon_action')
        local ext=ScriptUnit.has_extension(unit,'weapon_system')
        local wt=ext and ext.weapon_template and ext:weapon_template()
        local selected=wt and wa and wt.actions and wt.actions[wa.current_action_name]
        if not selected or (selected.kind~='reload_state' and selected.kind~='reload_shotgun') then return end
        local model=Policy.model(wa.template_name)
        local fixed=native_time146()
        local t=now()
        if model and self.player==unit and type(fixed)=='number' and type(t)=='number' then
            if receipt.observe(self.native_primary_request,wa,ext,handler,model,t,fixed,true) then self.native_primary_request=nil end
            if receipt.observe(self.native_secondary_request,wa,ext,handler,model,t,fixed,false) then self.native_secondary_request=nil end
        end
        -- Current native reload owns the weapon; no old charge input or
        -- spread hint may be replayed after its retirement.
        self.owner=false;self.goal=nil;self.burst_at=nil;self.secondary_receipt15=nil
        self.charge_target=nil;self.charge_native_pending_t=nil;self.began_at=nil
        self.scan_target=nil;self.spread_candidates=nil;self.scan_inferno_summary=nil;self.scan_owner20=nil
        if mod._inferno_spread_hint146 and mod._inferno_spread_hint146.owner==self then mod._inferno_spread_hint146=nil end
    end
    function self:tick(handler,cache,service,index,read_input)
        local player,unit=shared._direct_local_context()
        if not handler or not player or handler._player~=player then
            if self.player or self.cool_goal then self:reset_runtime() end
            return false
        end
        local wa=read(unit,'weapon_action')
        local name=wa and tostring(wa.template_name or '') or ''
        local s=Policy.model(name)
        if not s then
            cancel_cooling()
            if self.player then reset() end
            self.player=nil;self.name=nil;return false
        end
        if self.name and self.name~=s.name then cancel_cooling();reset(true) end
        self.name=s.name
        local t=now()
        if self.player~=unit then
            cancel_cooling();reset();self.player=unit;self.next_at=t
        end
        local fixed25=native_time146()
        local ext25=ScriptUnit.has_extension(unit,'weapon_system')
        local native_handler25=ext25 and ext25._action_handler
        local unit_data25=ScriptUnit.has_extension(unit,'unit_data_system')
        if unit_data25 and type(shared._safe_extension_resimulating)=='function' then
            local ok,resim=pcall(shared._safe_extension_resimulating,unit_data25)
            if ok and resim==true then cancel_cooling();reset();return true end
        end
        if not clock146(t) or not clock146(fixed25) then cancel_cooling();reset();return true end
        local rewound25=(self.last_main25 and t<self.last_main25)
            or (self.last_fixed25 and fixed25<self.last_fixed25)
        if (self.handler25 and self.handler25~=handler)
            or (self.native_handler25 and self.native_handler25~=native_handler25)
            or rewound25 then
            cancel_cooling();reset()
        end
        if rewound25 then self.log_times={} end
        self.handler25=handler;self.native_handler25=native_handler25
        self.last_main25=t;self.last_fixed25=fixed25
        if not mod:is_enabled() then cancel_cooling();reset();return false end
        local action=tostring(wa.current_action_name or '')
        if receipt.observe(self.native_primary_request,wa,ext25,handler,s,t,fixed25,true) then
            self.native_primary_request=nil;self.primary_pending=nil;self.primary_pending_unit=nil
        end
        if receipt.observe(self.native_secondary_request,wa,ext25,handler,s,t,fixed25,false) then
            self.native_secondary_request=nil
        end
        local in_charge=action==s.charge_action
        local in_firing=action==s.fire_action
        -- An ACK requires the native weapon action, not merely an RMB cache write.
        if in_charge or in_firing then self.charge_native_pending_t=nil end
        local manual_rmb=input(service,'action_two_hold')==true
        local physical_press=input(service,'action_one_pressed')==true
        local physical_hold=input(service,'action_one_hold')==true
        local physical_release=input(service,'action_one_release')==true
        local physical_lmb=physical_press or physical_hold or physical_release
        local cached_rmb,rmb_cache=cache_value(handler,cache,index,'action_two_hold')
        local cached_lmb,press_cache=cache_value(handler,cache,index,'action_one_pressed')
        local cached_hold=cache_value(handler,cache,index,'action_one_hold')
        -- A cached LMB generated by another mod is NOT a physical press.
        -- Yield to it, but do not extend a synthetic RMB charge on its behalf.
        local foreign_lmb=(cached_lmb or cached_hold) and not physical_lmb
        local competing143,continuation15
        local owned_secondary15=self.owner and NativeInput25 and secondary_observe15(wa,ext25,handler,fixed25,s)
        if self.owner and self.secondary_receipt15 and (in_charge or in_firing) and not owned_secondary15 then
            reset(true);return true -- stale native generation is not ours
        end
        if physical_lmb and owned_secondary15 and not foreign_lmb and not manual_rmb then
            continuation15=NativeInput25.primary_conflict143(shared,cache_value,handler,cache,service,index,false,true)
        end
        if physical_lmb and not foreign_lmb and not manual_rmb and action=='none'
            and not self.owner and not self.primary_pending and not self.cool_goal
            and not self.unconfirmed48 and not cached_rmb and NativeInput25 and NativeInput25.primary_conflict143 then
            competing143=NativeInput25.primary_conflict143(shared,cache_value,handler,cache,service,index)
        end
        local manual_lmb=(physical_lmb or foreign_lmb) and not competing143 and not continuation15
        -- HOTFIX121: a tiny mouse movement trips Aim's 180ms target-release
        -- window. That is an aim correction preference, not a physical RMB
        -- release nor an emergency. Never use it to cancel OUR live charge.
        local fire_blocked=not shared._fire_input_allowed(service)
        local defense_busy=shared._smartdefense_busy(t)
        -- The already-running SmartCombatCore native scanner is the only
        -- attack source. A truly imminent, intersecting attack must not leave
        -- an uninterruptible synthetic Inferno stream queued ahead of Defense.
        local core=get_mod and get_mod('SmartCombatCore')
        local incoming=core and core._active==true and core._summary
            and core._summary.immediate or nil
        local native_urgent=incoming and incoming.unit and incoming.alive~=false
            and incoming.committed==true and incoming.intersects==true
            and type(incoming.last_seen_t)=='number' and t>=incoming.last_seen_t
            and t-incoming.last_seen_t<=0.25
            and type(incoming.tti)=='number' and incoming.tti==incoming.tti
            and incoming.tti>0 and incoming.tti<=0.28 or false
        local companion_busy=shared._companion_owns_view()
        -- HOTFIX146: manual camera takeover must not suppress a legal fresh
        -- staff LPM/PPM admission. Physical LMB/RMB and true defense input
        -- continue to take priority below. No action is authorized by release.
        local interruption_reason=fire_blocked and 'input_context_blocked'
            or defense_busy and 'defense_busy'
            or native_urgent and 'native_imminent_defense_window146'
            or companion_busy and 'companion_view_busy' or nil
        local interrupted=interruption_reason~=nil
        local guard_for_vent=get_mod('SmartOverloads')
        local assisted_quell=self.cool_goal and guard_for_vent and
            (guard_for_vent._sc_quell==true or
            (guard_for_vent._sc_staff_quell112 and guard_for_vent._sc_staff_quell112.active))
        for _,key in ipairs(blocked_actions) do
            if input(service,key)==true then
                interrupted=true;interruption_reason='physical_'..key;break
            end
            -- Synthetic native Quell reload is our acknowledged recovery
            -- request, not a physical reload or a competing automation.
            if not (key=='weapon_reload_hold' and assisted_quell) and
                cache_value(handler,cache,index,key) then
                interrupted=true;interruption_reason='other_input_'..key;break
            end
        end
        if interrupted then
            cancel_cooling()
            if self.owner then
                self.interrupted=self.interrupted+1
                log('CANCEL',interruption_reason or 'input_interrupted',s,nil,action)
            elseif in_charge then
                -- Manual/foreign charge is not ours. Never label a physical
                -- owner's action as an aborted AUTOMATIC charge.
                self.manual_charge_yields=self.manual_charge_yields+1
                log('YIELD',interruption_reason or 'manual_charge_owner',s,nil,action)
            end
            if not receipt.handoff(wa,ext25,handler,interruption_reason or 'staff_interrupted') then reset(true) end
            return in_charge or in_firing or manual_rmb
        end
        -- An unadmitted physical primary still belongs to the player.
        -- Synthetic charge completion requires a
        -- FRESH native safety decision (the previous plan may now be stale).
        if manual_lmb then
            cancel_cooling()
            if physical_press and not foreign_lmb and self.owner
                and in_charge and not manual_rmb then
                local safe,why,budget=manual_charge_handoff(handler,unit,wa,s)
                if safe and rmb_cache then
                    rmb_cache[index]=true
                    self.fired=true;self.owner=false;self.manual=true
                    self.next_at=t+.75
                    log('MANUAL','safe_physical_LMB_finishes_charge',s,nil,
                        budget and string.format('release_budget=%.3f',budget.total) or '-')
                    return true
                end
                self.safety_veto=self.safety_veto+1
                self.interrupted=self.interrupted+1
                log('CANCEL','manual_LMB_handoff_veto',s,nil,tostring(why))
                reset(true);self.next_at=t+.3
                -- Do not produce RMB. Physical LMB remains unchanged.
                return true
            end
            if self.owner then
                self.interrupted=self.interrupted+1
                log('CANCEL',foreign_lmb and 'other_mod_LMB' or 'physical_LMB_override',s,nil,action)
            end
            if not receipt.handoff(wa,ext25,handler,'physical_primary_takeover') then reset(true) end
            return in_charge or in_firing or manual_rmb
        end
        if continuation15 and not NativeInput25.settle_primary_continuation143(continuation15,handler) then
            reset(true);return true
        end
        if self.primary_pending then return true end
        if not rmb_cache or not press_cache then
            reset(true)
            return in_charge or in_firing or manual_rmb
        end
        local ext=ext25
        local wt=ext and ext.weapon_template and ext:weapon_template()
        if ext~=self.current_inferno_weapon_ext then
            self.current_inferno_weapon_ext=ext
            self.soul_unit_cache=setmetatable({},{__mode='k'})
            self.scan_target=nil;self.spread_candidates=nil
            if mod._inferno_spread_hint146 and mod._inferno_spread_hint146.owner==self then
                mod._inferno_spread_hint146=nil
            end
        end
        self.current_inferno_weapon_cap=s.name=='inferno' and inferno_weapon_stack_cap146(ext) or nil
        if not wt or type(wt.actions)~='table' then
            reset(true);return in_charge or in_firing or manual_rmb
        end
        local w=read(unit,'warp_charge')
        local peril=w and tonumber(w.current_percentage)
        local auto_enabled=settings('auto_fire',true)==true
            and shared._trigger_activation_ok19 and shared._trigger_activation_ok19()
        local secondary_enabled=auto_enabled and
            settings('smart_staff68_auto_secondary',true)==true
        if manual_rmb then cancel_cooling() end
        if self.owner and in_charge and not manual_rmb and
            (settings('auto_fire',true)~=true or settings('smart_staff68_auto_secondary',true)~=true) then
            log('CANCEL','automatic_secondary_disabled',s,peril,action)
            reset(true);return true
        end
        local origin,fwd=shared._hook_camera(nil,handler._player,unit)
        if not origin or not fwd then
            if in_charge and owned_secondary15 and not manual_rmb and not self.fired and secondary_enabled then
                local elapsed=native_action_elapsed_next21(wa)
                local cc=read(unit,'action_module_charge')
                local goal=self.goal
                local level=cc and tonumber(cc.charge_level)
                local measured=clock146(level) and level>=0 and level<=1
                local charge_t=charge_template(ext,wt.actions[s.charge_action])
                local duration=charge_t and charge_t.charge_duration
                if type(duration)=='table' then duration=tonumber(duration.lerp_basic) end
                duration=tonumber(duration) or s.charge_duration
                local deadline=s.name=='voidblast' and Policy.voidblast_charge_deadline(goal,duration,level,elapsed) or 3.8
                if elapsed and goal and measured and (level>=goal or elapsed<deadline)
                    and permit(unit,s,goal,level,self.stream_seconds or 0,ext,wt,peril,false,wa) then
                    rmb_cache[index]=true
                    self.charge_hold_frames=self.charge_hold_frames+1
                    log('HOLD','camera_reacquire',s,peril,action)
                    return true
                end
            end
            reset(true);return in_charge or in_firing or manual_rmb
        end
        local unresolved48=self.unconfirmed48
        if unresolved48 then
            local start48=NativeFields146.read_field146(wa,'start_t')
            if not manual_rmb and unresolved48.action==action and unresolved48.start==start48 then
                if not unresolved48.secondary_retry_at then return true end
                if t<unresolved48.secondary_retry_at then
                    -- A charge that never started owns no release. It can
                    -- cool down while a separately admitted primary proceeds.
                    secondary_enabled=false
                else
                    self.unconfirmed48=nil
                end
            else
                self.unconfirmed48=nil
            end
        end
        local channel_owner=in_firing and s.stream and self.owner and not manual_rmb
        local charged_owner=(in_charge or channel_owner) and self.owner and not manual_rmb
        -- Wait for the camera's validated front handoff before starting a
        -- fresh attack. An existing native charge keeps its original target.
        if not self.owner and not manual_rmb and shared._rear_front_pending143
            and shared._rear_front_pending143(mod._target) then return true end
        local d=nil
        -- Keep a native-LOS verified, currently aligned and still useful
        -- committed enemy. A newly ranked enemy should not steal an active
        -- charge from a valid target and restart the aim/charge cycle.
        -- When the committed target fails, search the rotating live list.
        if charged_owner and self.charge_target and alive(self.charge_target,false) then
            local pinned=decision(unit,unit,s,{unit=self.charge_target},
                origin,fwd,false,ext,wt,wa,peril)
            if pinned.use or (channel_owner and pinned.channel_ok) then
                local adapted=Policy.adapt(name,pinned,peril)
                if adapted.use or (channel_owner and adapted.channel_ok) then
                    d=adapted
                    self.stable_charge_frames=self.stable_charge_frames+1
                end
            end
        end
        if not d then
            d=effective_decision(unit,unit,s,origin,fwd,ext,wt,
                charged_owner,false,channel_owner,wa,peril)
        end
        -- Preserve the committed target if it remains actually valid for the
        -- CHARGED action. Otherwise find a different currently visible native
        -- secondary target BEFORE the short cancellation grace expires.
        if in_charge and self.owner and not d.use then
            if self.charge_target and alive(self.charge_target,false) then
                local pinned=decision(unit,unit,s,{unit=self.charge_target},
                    origin,fwd,false,ext,wt,wa,peril)
                if pinned.use then
                    d=Policy.adapt(name,pinned,peril)
                    self.charge_recovered=self.charge_recovered+1
                end
            end
            -- Normal charged fallback scans every 90 ms. Avoid a second
            -- expensive 96-unit pass on every render frame while waiting.
        end
        if in_charge and self.owner and d.use
            and self.charge_target and self.charge_target~=d.target_unit then
            self.charge_retargets=self.charge_retargets+1
            log('RETARGET','charge_live_secondary',s,peril,
                string.format('distance=%.1f group=%d',d.distance or -1,d.cluster or 0))
        end
        -- Track one hybrid LMB opening per actual enemy identity, not a
        -- global streak from an unrelated prior target or a predicted hit.
        if s.name=='inferno' and d.target_unit and d.inferno_strategy=='HYBRID' then
            if self.hybrid_target~=d.target_unit then
                self.hybrid_target=d.target_unit
                self.hybrid_first_ack=self.primary_emitted
                self.hybrid_ack_unit=nil;self.hybrid_ack_at=nil
                self.hybrid_ack_generation=nil
            end
            d.hybrid_need_primary=self.primary_emitted<=self.hybrid_first_ack
                or self.hybrid_ack_unit~=d.target_unit
                or type(self.hybrid_ack_at)~='number'
                or t-self.hybrid_ack_at>1.65
        elseif s.name=='inferno' and d.target_unit~=self.hybrid_target then
            self.hybrid_target=nil;self.hybrid_ack_unit=nil
            self.hybrid_ack_at=nil;self.hybrid_ack_generation=nil
        end
        -- Invalidate our old stream anchor immediately if the native-cone
        -- candidate has disappeared. This is functional aim safety: do not
        -- keep a previously valid PPM hint alive solely until its TTL expires.
        local prior_inferno_hint=mod._inferno_spread_hint146
        if s.name=='inferno' and prior_inferno_hint
            and prior_inferno_hint.owner==self and prior_inferno_hint.kind=='PPM_STREAM'
            and (d.channel_ok~=true or not alive(prior_inferno_hint.unit,false)) then
            mod._inferno_spread_hint146=nil
        end
        -- Execute SPREAD: after a native LPM action starts, request a different
        -- aim anchor only if observed buffs + current verified cone favour it.
        -- Camera scanner uses its OWN fresh admission on the following frame;
        -- this never asserts a hit or mutates the physical input.
        if s.name=='inferno' and d.inferno_strategy=='LPM_SPREAD'
            and self.scan_inferno_native36==true and self.scan_owner20==player
            and self.primary_emitted>self.spread_last_ack and not charged_owner
            and self.scan_target==d.target_unit
            and self.scan_epoch18==(mod._targeting_context_epoch18 or 0)
            and self.scan_context18==NativeFields146.read_field146(wa,'action_context_id')
            and self.scan_start18==NativeFields146.read_field146(wa,'start_t')
            and self.scan_action18==action
            and self.spread_candidates and t-self.spread_candidate_at<=0.25 then
            self.spread_last_ack=self.primary_emitted
            local core20=get_mod("SmartCombatCore")
            local api20=core20 and core20.smart_api
            local chosen
            if api20 and api20.run_family_optional then
                chosen=api20:run_family_optional("SmartStaff.InfernoSpread20",.003,function(stop)
                    return Policy.inferno_spread_next146(self.spread_candidates,
                        d.target_unit,self.spread_recent,t,stop,d.build or self.active_build)
                end)
            end
            if chosen and chosen.unit~=d.target_unit then
                mod._inferno_spread_hint146={unit=chosen.unit,owner=self,
                    weapon=name,kind='LPM_SPREAD',since=t,expires=t+0.48,
                    player_unit=unit,weapon_extension=ext,epoch=mod._targeting_context_epoch18 or 0}
                self.spread_hints=self.spread_hints+1
                log('SPREAD','native_primary_started_next_anchor',s,peril,
                    'input_ack_only_no_contact')
            end
        end
        if auto_enabled and not manual_rmb and not (charged_owner and d.group_deferred20) then
            local plan28,hp=optional_native_plan18(unit,s,d,ext,wt,wa,peril)
            if plan28 then
                d.native_plan28=plan28
                d.native_plan_health18=hp
                if plan28.mode=='secondary' and secondary_enabled
                    and not (s.name=='inferno' and d.inferno_strategy=='LPM_SPREAD' and d.primary_ok==true and not charged_owner) then
                    d.use=true;d.fraction=plan28.fraction;d.stream_seconds=plan28.stream_seconds or 0
                    d.reason='native_ttk_forecast'
                end
            end
        end
        -- Mode selection and commit compare the same live build/resource
        -- projection. The native guard below still decides actual permission.
        -- Only mode selection consumes this preview. A committed charge or
        -- stream already uses a fresh phase-specific permit below. Reuse the
        -- current synchronous weapon component, not a cross-frame cache.
        if d.use and not in_charge and (not in_firing or not s.stream) then
            d.secondary_resource_checked=true
            local current_stats=stats(unit)
            if current_stats then
                d.secondary_budget=live_budget(unit,s,ext,wt,current_stats,d.fraction,0,d.stream_seconds,wa,in_firing)
            end
        end
        self.active_build=d.build or builds:read_live(unit,ext,t)
        -- A newly injected charge can take a few native frames to be accepted.
        -- Preserve the same bounded RMB intent instead of re-issuing a new
        -- charge every render tick while ActionHandler has not entered charge.
        -- Recheck target, live Peril and safety; never synthesize a release here.
        if self.charge_native_pending_t and self.owner and not in_charge and not in_firing then
            local age=t-self.charge_native_pending_t
            local same_target=self.charge_target and alive(self.charge_target,false)
                and d.use and d.target_unit==self.charge_target
            local permitted=false
            if age>=0 and age<=0.32 and secondary_enabled and not manual_rmb and same_target then
                permitted=permit(unit,s,self.goal or d.fraction,0,
                    self.stream_seconds or d.stream_seconds,ext,wt,peril,false,wa)
            end
            if permitted then
                rmb_cache[index]=true
                return true -- one owned request, awaiting the native charge action
            end
            self.charge_native_no_ack=self.charge_native_no_ack+1
            log('NO_ACK','charge_start_unconfirmed',s,peril,
                string.format('age=%.3f action=%s target=%s',math.max(0,age),
                    tostring(action),tostring(same_target==true)))
            reset(true)
            self.unconfirmed48={action=action,start=NativeFields146.read_field146(wa,'start_t'),
                secondary_retry_at=t+.75}
            self.next_at=t+0.24
            return true -- let the native input settle before a different request
        end
        if self.cool_goal and auto_enabled and not manual_rmb then
            -- A new urgent target permits an early exit from the long vent,
            -- provided there is room for a real primary. Do not oscillate.
            local current_stats=stats(unit)
            local p_cost=primary_cost(unit,s,ext,wt,wa,current_stats)
            local resumed=d.primary_ok and type(peril)=='number' and
                peril<=0.78 and t-self.cool_started>=0.32 and
                type(p_cost)=='number' and peril+p_cost+0.065<0.94
            if resumed then
                self.cool_done=self.cool_done+1
                log('READY','combat_early_primary_resume',s,peril,
                    'goal='..tostring(self.cool_goal))
                cancel_cooling()
                self.cool_exit_until=t+0.27
                self.next_at=t+0.12
                return true
            end
            if cooling_tick(s,peril,t) then return true end
        elseif self.cool_goal then
            cancel_cooling()
        end
        local manual_enabled=manual_rmb and settings('smart_staff68_manual_secondary_assist',true)==true
        -- Manual RMB always stays physical; no auto LMB if auto-fire is off unless
        -- the user expressly enabled secondary assistance.
        local assist=(manual_enabled or (self.owner and not manual_rmb) or auto_enabled)
        if not assist then
            if self.owner then reset(true) end
            return in_charge or in_firing or manual_rmb
        end
        if in_firing and self.fired and not self.confirmed and self.native_secondary_request then
            reset(true)
            return true
        end
        if in_firing then
            -- Legal recovery cancel after a native acknowledged single-impact
            -- cast. No swap/block exploit and no timing-only input authorization.
            if self.owner and self.confirmed and not s.stream and auto_enabled and not manual_rmb
                and self.native_secondary_request and self.native_secondary_request.recovery_ready then
                local preferred=Policy.combat_mode(name,d,peril,self.primary_streak,self.secondary_streak)
                if preferred=='secondary' and not secondary_enabled then preferred=d.primary_ok and 'primary' or 'idle' end
                local key=preferred=='secondary' and 'charge' or 'shoot_pressed'
                local raw=preferred=='secondary' and 'action_two_hold' or 'action_one_pressed'
                local fixed_ok,fixed_t=pcall(FixedFrame.get_latest_fixed_time)
                local native_elapsed=fixed_ok and type(fixed_t)=='number'
                    and type(wa.start_t)=='number' and fixed_t-wa.start_t or nil
                if preferred~='idle' and Policy.recovery_lane(name,wt,wa,native_elapsed,key)
                    and native_valid(ext,key,raw,preferred=='secondary' and s.charge_action or primary_attack_action(s)) then
                    local safe=false
                    if preferred=='secondary' and d.use then
                        safe=permit(unit,s,d.fraction,0,d.stream_seconds,ext,wt,peril,false,wa,true)
                    elseif preferred=='primary' and d.primary_ok then
                        safe=primary_permit(unit,s,ext,wt,peril,wa)
                        safe=safe and projectile_release_ready(unit,s,d,origin,fwd,wt,false,wa)
                    end
                    if safe and not mod._fire_ticket then
                        self.recovery_chains=(self.recovery_chains or 0)+1
                        if preferred=='secondary' then
                            local root=secondary_request15(wa,ext,handler,fixed25,s)
                            if not root then return true end
                            self.secondary_receipt15=root
                            rmb_cache[index]=true
                            self.owner=true;self.goal=d.fraction;self.stream_seconds=d.stream_seconds
                            self.began_at=t;self.charge_start=nil;self.fired=false;self.confirmed=false
                            self.burst_at=nil;self.channel_started=nil;self.charge_target=d.target_unit
                            self.charge_lost_since=nil;self.marker_bad_since=nil
                            self.started_count=self.started_count+1;self.next_at=t
                        else
                            if not receipt.primary(wa,ext,handler,s,d.target_unit,fixed25,nil,press_cache,index) then return true end
                            self.owner=false;self.fired=false;self.burst_at=nil
                            self.primary_inputs=self.primary_inputs+1
                            self.primary_next_at=t+.10;self.next_at=t
                        end
                        log('RECOVERY','native_'..key,s,peril,string.format('source=%s elapsed=%.3f',action,native_elapsed))
                        return true
                    end
                end
            end
            -- Only a stream/channel needs RMB held after the first LMB.
            if self.owner and s.stream and not manual_rmb and self.burst_at then
                local elapsed=native_action_elapsed_next21(wa)
                if elapsed==nil then reset(true);return true end
                -- P3 native action self-terminates at stop_time=0.6 seconds;
                -- never budget or request more frames than that native window.
                -- ActionChainLightning compares stop_time directly with
                -- fixed t-start_t. Weapon time_scale is not applied here.
                local planned=Policy.native_stream_window(name,self.stream_seconds or .8,
                    wt.actions[s.fire_action] and wt.actions[s.fire_action].stop_time)
                if s.name=='inferno' and d.channel_ok==true then
                    local extra=Policy.inferno_extend_stream146(d,elapsed,planned)
                    if extra and extra>planned then
                        -- Read live native charge/pulse economics for the extra
                        -- time; no optimistic peril refund, no unverified input.
                        local extended_safe,_,extra_budget=permit(unit,s,self.goal or .6,
                            self.goal or .6,extra-elapsed,ext,wt,peril,false,wa)
                        -- Inferno extension needs an actually observed native
                        -- peril/pulse cost, as do initial admissions.
                        if extended_safe and extra_budget
                            and extra_budget.source=='native-runtime-scalar' then
                            self.stream_seconds=extra;planned=extra
                            self.stream_extensions=self.stream_extensions+1
                        end
                    end
                end
                local left=math.max(0,planned-elapsed)
                local keep=d.channel_ok==true and left>0
                if s.name=='inferno' and keep and d.target_unit
                    and self.charge_target and d.target_unit~=self.charge_target then
                    -- The original anchor may have died. Retarget within the
                    -- current stream, WITHOUT a synthetic release or free LOS.
                    self.charge_target=d.target_unit
                    self.charge_retargets=self.charge_retargets+1
                    mod._inferno_spread_hint146={unit=d.target_unit,owner=self,
                        weapon=name,kind='PPM_STREAM',since=t,expires=t+0.26,
                        player_unit=unit,weapon_extension=ext,epoch=mod._targeting_context_epoch18 or 0}
                    self.spread_target_switches=self.spread_target_switches+1
                end
                local safe,reason=permit(unit,s,self.goal or .6,self.goal or .6,
                    left,ext,wt,peril,false,wa)
                if keep and safe then
                    rmb_cache[index]=true
                else
                    self.release_count=self.release_count+1
                    log('RELEASE',d.use and (safe and 'stream_window_end' or reason) or d.reason,s,peril)
                    if self.native_secondary_request then self.native_secondary_request.draining='staff_native_stop' end
                    self.owner=false;self.burst_at=nil
                    -- After native stream completion, the next start is gated
                    -- by current ActionHandler readiness, not an extra 480ms
                    -- synthetic pause. Other staff recovery is untouched.
                    self.next_at=s.name=='inferno' and t or t+.48
                end
            end
            return true
        end
        if in_charge then
            if self.charge_start~=wa.start_t or not self.began_at then
                local first=self.charge_start==nil and self.owner and not manual_rmb
                local context=NativeFields146.read_field146(wa,'action_context_id')
                self.charge_forecast_receipt14=first and clock146(context) and clock146(wa.start_t)
                    and {component=wa,context=context,start=wa.start_t,handler=native_handler25,weapon=wt,
                        target=self.charge_target,health=self.charge_forecast_health18,checked=false} or nil
                self.charge_start=wa.start_t;self.fired=false;self.began_at=t;self.confirmed=false
                if not manual_rmb and not self.owner then
                    -- User may have started a charge from a different mod or input.
                    -- Never steal that charge unless we own the RMB sequence.
                    return true
                end
            end
            -- A primary-only target is NOT proof that a secondary projectile
            -- or lightning stream can reach it. Never convert it into RMB.
            if not d.use then
                -- A short loss of reticle/target is not a cancellation request.
                -- Keep our RMB for a BOUNDED reacquire window; no LMB is ever
                -- emitted here. Always re-budget live Peril on every frame.
                if self.owner and not manual_rmb then
                    local elapsed=native_action_elapsed_next21(wa)
                    if elapsed==nil then reset(true);return true end
                    if self.fired and self.burst_at and t-self.burst_at<=0.70 then
                        rmb_cache[index]=true
                        return true -- wait for the already issued native LMB ACK
                    end
                    local charge_comp=read(unit,'action_module_charge')
                    local level=charge_comp and tonumber(charge_comp.charge_level)
                    local charge_t=charge_template(ext,wt.actions[s.charge_action])
                    local duration=s.charge_duration
                    if charge_t and charge_t.charge_duration then
                        local x=charge_t.charge_duration
                        duration=(type(x)=='table' and (tonumber(x.lerp_basic) or duration))
                            or tonumber(x) or duration
                    end
                    local fraction,measured=Policy.charge_fraction(level,elapsed,duration)
                    self.charge_lost_since=self.charge_lost_since or t
                    local grace=(s.name=='voidblast' or s.name=='inferno') and 0.48 or 0.32
                    local deadline=s.name=='voidblast'
                        and Policy.voidblast_charge_deadline(self.goal,duration,
                            level,elapsed) or 3.8
                    local safe,why,budget=permit(unit,s,self.goal or 0.70,fraction,
                        self.stream_seconds or 0,ext,wt,peril,false,wa)
                    -- Walking or mouse steering can invalidate the reticle without
                    -- invalidating the admitted native action. Keep that action
                    -- while a live anchor is being reacquired and real charge
                    -- progression/resource admission still permits it. The short
                    -- grace remains for a genuinely lost/dead anchor. Never
                    -- extend the no-progress or no-ACK watchdog.
                    local live_anchor=self.charge_target and alive(self.charge_target,false)
                    local progress_ok=measured and (fraction>=(self.goal or .70) or elapsed<deadline)
                    local reacquire=live_anchor and progress_ok and owned_secondary15 and secondary_enabled
                    if safe and not self.fired and (reacquire or elapsed<deadline
                        and t-self.charge_lost_since<grace) then
                        rmb_cache[index]=true
                        self.charge_hold_frames=self.charge_hold_frames+1
                        log('HOLD','target_reacquire',s,peril,
                            string.format('reason=%s lost=%.2f elapsed=%.2f charge=%.2f',
                                tostring(d.reason),t-self.charge_lost_since,elapsed,fraction))
                        return true
                    end
                    -- One final native-LOS rescan before cancelling an
                    -- otherwise safe and still-charged RMB; never cancel merely
                    -- because cached fallback timer has not elapsed yet.
                    if safe and not self.fired and elapsed<deadline then
                        local last_try=effective_decision(unit,unit,s,origin,fwd,ext,wt,
                            true,true,false,wa,peril)
                        if last_try.use then
                            if self.charge_target~=last_try.target_unit then
                                self.charge_retargets=self.charge_retargets+1
                                log('RETARGET','last_chance_native_secondary',s,peril,
                                    string.format('distance=%.1f',last_try.distance or -1))
                            end
                            self.charge_target=last_try.target_unit
                            self.charge_lost_since=nil
                            self.charge_recovered=self.charge_recovered+1
                            rmb_cache[index]=true
                            return true
                        end
                    end
                    local cause=not safe and ('peril_'..tostring(why))
                        or self.fired and 'native_no_ack'
                        or elapsed>=deadline and 'charge_deadline_no_target'
                        or 'target_lost_grace_expired'
                    self.interrupted=self.interrupted+1
                    self.charge_lost_cancels=self.charge_lost_cancels+1
                    log('CANCEL',cause,s,peril,
                        string.format('reason=%s lost=%.2f charge=%.2f',
                            tostring(d.reason),t-self.charge_lost_since,fraction))
                    reset(true);self.next_at=t+0.20
                    if not safe and auto_enabled then
                        request_cooling(s,peril,budget,why,t)
                    end
                end
                -- Physical RMB and other mods' charges are never modified.
                return true
            end
            self.charge_lost_since=nil
            if self.owner and not manual_rmb then self.charge_target=d.target_unit end
            local elapsed=native_action_elapsed_next21(wa)
            if elapsed==nil then
                if self.owner then reset(true) end
                return true
            end
            if self.fired and self.burst_at and t-self.burst_at>0.75 then
                log('NO_ACK','fire_input_without_native_transition',s,peril,action)
                if self.owner then
                    reset(true)
                    self.unconfirmed48={action=action,start=NativeFields146.read_field146(wa,'start_t')}
                end
                return true
            end
            local charge_comp=read(unit,'action_module_charge')
            local level=charge_comp and charge_comp.charge_level
            local charge_t=charge_template(ext,wt.actions[s.charge_action])
            local native_duration=s.charge_duration
            if charge_t and charge_t.charge_duration then
                local x=charge_t.charge_duration
                native_duration=(type(x)=='table' and (tonumber(x.lerp_basic) or native_duration))
                    or tonumber(x) or native_duration
            end
            local fraction,measured=Policy.charge_fraction(level,elapsed,native_duration)
            -- Preserve the admitted goal until a fresh, same-target native
            -- forecast demonstrates a different useful and affordable charge.
            local goal=self.owner and (self.goal or d.fraction)
                or math.min(self.goal or d.fraction,d.fraction)
            local receipt14=self.charge_forecast_receipt14
            if secondary_enabled and self.owner and not manual_rmb and not self.fired
                and measured and receipt14 and not receipt14.checked
                and receipt14.component==wa and receipt14.context==NativeFields146.read_field146(wa,'action_context_id')
                and receipt14.start==wa.start_t and receipt14.handler==native_handler25 and receipt14.weapon==wt then
                local native_floor=live_charge_floor30(unit,s,ext,wt,wa)
                local healthy_target=receipt14.target==d.target_unit and receipt14.health
                    and not d.group_deferred20 and (d.cluster or 1)==1
                    and native_floor~=nil and fraction>=native_floor and fraction+.01<goal
                local hp=healthy_target and shared._current_health and shared._current_health(d.target_unit)
                local lower=type(hp)=='number' and hp>0 and hp<receipt14.health
                if lower or fraction>=goal and goal<1 then
                    -- One native forecast per generation. A lower goal can
                    -- only follow a real health drop on the same lone target.
                    -- Only consume the one optional refinement receipt when
                    -- actual forecast work was admitted. Native release and
                    -- cancellation below remain independent of this allowance.
                    local plan14,_,attempted18=optional_native_plan18(unit,s,d,ext,wt,wa,peril,
                        {goal=lower and fraction or goal,fraction=fraction})
                    if attempted18 then receipt14.checked=true end
                    if plan14 and plan14.mode=='secondary'
                        and (lower and plan14.fraction+.01<goal
                            or plan14.fraction>math.max(goal,fraction)+.01) then
                        local stream=lower and plan14.stream_seconds
                            or math.max(self.stream_seconds or 0,plan14.stream_seconds or 0)
                        local safe=permit(unit,s,plan14.fraction,fraction,stream,ext,wt,peril,false,wa)
                        if safe then
                            local reason=lower and 'native_health_drop_forecast' or 'native_remaining_effect_forecast'
                            if not lower then self.native_goal_upgrades14=(self.native_goal_upgrades14 or 0)+1 end
                            goal=plan14.fraction;self.stream_seconds=stream
                            log('CHARGE',reason,s,peril,tostring(goal))
                        end
                    end
                end
            end
            self.goal=goal
            local blast_ok,blast_gap,blast_limit,blast_reason=
                native_blast_marker_ok(unit,s,fraction,d)
            if self.owner and not manual_rmb and s.name=='voidblast' and not self.fired then
                if blast_ok then self.marker_bad_since=nil
                else self.marker_bad_since=self.marker_bad_since or t end
                -- The position finder runs every native fixed update from the
                -- current first-person and locomotion components. A moved or
                -- temporarily missing marker is a release veto, not an owner
                -- change. Continue the same legal charge and re-evaluate the
                -- marker with fresh geometry; never cancel simply for a miss.
                -- Retain the prior progress watchdog, not a new duration cap.
                local deadline=Policy.voidblast_charge_deadline(goal,native_duration,
                    measured and fraction or nil,elapsed)
                if elapsed>deadline and (not measured or fraction<goal) then
                    self.interrupted=self.interrupted+1
                    log('CANCEL','ballistic_charge_progress_deadline',s,peril,
                        string.format('target_dist=%.1f marker_gap=%s allowed=%.2f fraction=%.2f goal=%.2f elapsed=%.2f deadline=%.2f',
                            d.distance or -1,tostring(blast_gap or 'missing'),
                            blast_limit or 0,fraction,goal,elapsed,deadline))
                    reset(true);self.next_at=t+0.16
                    return true
                end
            end
            -- Once native charge has started, do not truncate its paid stream
            -- simply because a single-frame group score decreases. Peril and
            -- native admission below can still shorten or abort the stream.
            local planned_stream=self.owner and (self.stream_seconds or d.stream_seconds or 0)
                or (d.stream_seconds or 0)
            self.stream_seconds=planned_stream
            local safe,why,budget=permit(unit,s,goal,fraction,planned_stream,
                ext,wt,peril,manual_rmb,wa)
            if not safe then
                local shortened=(s.name=='inferno' and 0.45 or 0.12)
                if not s.stream then shortened=0 end
                if measured and self.owner and not self.fired and Policy.can_finish_now(name,fraction,elapsed,s.minimum_hold)
                    and (s.name~='voidblast' or fraction>=0.70)
                    and native_valid(ext,s.fire_input,'action_one_pressed',s.fire_action)
                    and (s.name~='voidblast' or blast_ok)
                    and projectile_release_ready(unit,s,d,origin,fwd,wt,true,wa) then
                    local handoff_ok,_,handoff_budget=permit(unit,s,fraction,fraction,
                        shortened,ext,wt,peril,false,wa)
                    if handoff_ok and receipt.secondary(wa,ext,handler,s,service,false,press_cache,index) then
                        rmb_cache[index]=true
                        self.fired=true;self.burst_at=t;self.stream_seconds=shortened
                        self.shot_inputs=self.shot_inputs+1
                        if mod._live_event146 then mod._live_event146('FIRE_REQUEST','staff_short_release',t,peril) end
                        self.next_at=t+0.85
                        log('RELEASE','short_native_handoff',s,peril,
                            string.format('fraction=%.2f cost=%.3f',fraction,
                                handoff_budget and handoff_budget.total or -1))
                        return true
                    end
                end
                self.safety_veto=self.safety_veto+1
                log('CANCEL',why,s,peril,
                    string.format('fraction=%.2f budget=%s',fraction,budget and budget.total or '?'))
                if self.owner then reset(true) end
                if auto_enabled and not manual_rmb then
                    request_cooling(s,peril,budget,why,t)
                end
                self.next_at=math.max(self.next_at or 0,t+0.28)
                return true
            end
            if self.owner and not manual_rmb then rmb_cache[index]=true end
            local native=native_valid(ext,s.fire_input,'action_one_pressed',s.fire_action)
            if native and s.name=='voidblast' and not blast_ok then
                native=false
                log('HOLD','ballistic_marker_reposition',s,peril,
                    string.format('marker_gap=%s allowed=%.2f target_dist=%.1f charge=%.2f goal=%.2f elapsed=%.2f cause=%s',
                        tostring(blast_gap or 'missing'),blast_limit or 0,
                        d.distance or -1,fraction,goal,elapsed,tostring(blast_reason)))
            end
            if not native then self.native_veto=self.native_veto+1 end
            if measured and native and not self.fired and fraction>=goal
                and elapsed>=s.minimum_hold and t>=self.next_at
                and projectile_release_ready(unit,s,d,origin,fwd,wt,true,wa)
                and receipt.secondary(wa,ext,handler,s,service,manual_rmb,press_cache,index) then
                self.fired=true;self.burst_at=t;self.shot_inputs=self.shot_inputs+1
                if mod._live_event146 then mod._live_event146('FIRE_REQUEST','staff_native_release',t,peril) end
                self.stream_seconds=planned_stream
                self.next_at=t+(s.stream and 0.8 or 0.9)
                log('RELEASE','native_fire_input',s,peril,string.format(
                    'fraction=%.2f goal=%.2f cost=%.3f target_dist=%.1f marker_gap=%s marker_allow=%.2f mode=%s',
                    fraction,goal,budget and budget.total or -1,d.distance or -1,
                    tostring(blast_gap or 'not_applicable'),blast_limit or 0,
                    manual_rmb and 'manual_RMB' or 'auto_RMB'))
            elseif not self.fired and (t-(self.began_at or t))>3.8 then
                if self.owner and (not measured or fraction<goal) then
                    self.interrupted=self.interrupted+1;log('CANCEL','charge_progress_timeout',s,peril)
                    reset(true)
                elseif self.owner and not manual_rmb then
                    -- A fully usable native charge is not a failed start.
                    -- Continue bounded live reacquisition/release evaluation;
                    -- the native input legality and Peril gate still veto fire.
                    log('HOLD','charged_release_reacquire',s,peril,action)
                end
            end
            return true
        end
        -- Never introduce synthetic primary during a charged/reload/vent/melee
        -- animation; wait for native cadence instead.
        if action:find('vent',1,true) or action:find('wield',1,true)
            or action:find('shoot',1,true) or action:find('stab',1,true)
            or action:find('sweep',1,true) then
            if self.owner then reset(true) end
            return in_firing or manual_rmb
        end
        if self.owner then reset(true) end
        if manual_rmb then
            self.manual_hold=self.manual_hold+1
            return true -- physical RMB belongs only to the user
        end
        if not auto_enabled then return false end
        -- HOTFIX114: real attack weaving, never single-frame R spam.
        -- Only when the last two LMB attacks have reached their native action
        -- and before the NEXT committed shot; never interrupt high-value CC.
        local weave_required_shots=(s.name=='electrokinetic') and 3 or 2
        if not competing143 and settings('smart_staff114_weave_quell',true)==true
            and t>=self.weave_next and t>=self.cool_exit_until
            and not self.primary_pending
            and (self.primary_emitted+self.primary_local_release-self.weave_acks_at)>=weave_required_shots
            and (s.name~='electrokinetic' or
                (type(peril)=='number' and peril>=0.82))
            and (d.primary_ok or d.use) and not d.disabler then
            local p_cost=primary_cost(unit,s,ext,wt,wa,stats(unit))
            local planned=Policy.combat_mode(name,d,peril,
                self.primary_streak,self.secondary_streak)
            local b=self.active_build or {}
            local goal,why=HeatPolicy.weave_goal({peril=peril,
                ack_since_weave=self.primary_emitted+self.primary_local_release-self.weave_acks_at,
                primary_cost=p_cost,urgent=d.disabler,committed=false,
                secondary_value=planned=='secondary' and secondary_enabled,
                peril_crit=b.peril_crit,shriek_vent=b.shriek_vent,peril_damage=b.peril_damage})
            if goal and request_cooling(s,peril,nil,why,t,goal) then
                self.weave_requests=self.weave_requests+1
                self.weave_acks_at=self.primary_emitted+self.primary_local_release
                self.weave_next=t+(s.name=='electrokinetic' and 2.15 or 1.35)
                self.cool_exit_until=t+0.85
                log('WEAVE','native_gap_quell',s,peril,
                    string.format('goal=%.3f native_primary_releases=%d',goal,self.primary_emitted+self.primary_local_release))
                return true
            elseif goal then
                self.weave_skips=self.weave_skips+1
            end
        end
        if t<self.next_at then return false end
        if not d.use and not d.primary_ok then
            if competing143 then return true end
            self.blocked=self.blocked+1
            log('SKIP',d.reason,s,peril,string.format('distance=%.1f group=%d',
                d.distance or 0,d.cluster or 0))
            -- Between engagements, get ready for the next pack; this never
            -- demands an automatic cast into empty space.
            if type(peril)=='number' and peril>=0.84
                and t>=self.cool_exit_until then
                local b=self.active_build or {}
                local retain=(b.peril_crit or b.shriek_vent or b.peril_damage) and .82 or nil
                if request_cooling(s,peril,nil,'out_of_combat_reserve',t,retain) then return true end
            end
            return false -- preserve the standard objective / primary router
        end
        local preferred,mode_reason=Policy.combat_mode(name,d,peril,
            self.primary_streak,self.secondary_streak)
        if not secondary_enabled and preferred=='secondary' then
            preferred=d.primary_ok and 'primary' or 'idle'
        end
        if preferred=='secondary' and secondary_enabled and d.use then
            self.mode_secondary=self.mode_secondary+1
            local safe,why,budget=permit(unit,s,d.fraction,0,d.stream_seconds,
                ext,wt,peril,false,wa)
            -- Admission must validate the *charge* lane, not just the future
            -- charged LMB release. All four native staff templates use the
            -- `charge` input with physical action_two_hold. When that lane is
            -- unavailable, prefer a legal primary rather than a phantom RMB.
            local cadence_ready=safe and t>=self.primary_next_at
            local native_charge_ready=cadence_ready
                and native_valid(ext,'charge','action_two_hold',s.charge_action)
            if cadence_ready and not native_charge_ready then
                self.native_veto=self.native_veto+1
                self.charge_native_veto=self.charge_native_veto+1
                self.next_at=t+0.08
                log('SKIP','native_charge_not_legal',s,peril,action)
            end
            if native_charge_ready then
                if mod._fire_ticket and mod._fire_ticket.committed then
                    return false -- let an existing native primary complete
                end
                if mod._fire_ticket then mod._fire_ticket=nil end
                if mod._trigger49 and mod._trigger49.pending and mod._trigger49_stop then
                    mod._trigger49_stop()
                end
                local receipt15=secondary_request15(wa,ext,handler,fixed25,s)
                if not receipt15 or competing143 and not NativeInput25.settle_primary_continuation143(competing143,handler) then
                    return true -- unknown scope: preserve the physical sample
                end
                self.secondary_receipt15=receipt15
                rmb_cache[index]=true
                self.owner=true;self.goal=d.fraction;self.stream_seconds=d.stream_seconds
                self.charge_forecast_health18=d.native_plan_health18
                -- Voidblast has no current marker before native preparation.
                -- Keep the admitted target's health for the existing one-shot
                -- forecast refinement once the live marker is available.
                if s.name=='voidblast' and not self.charge_forecast_health18 and shared._current_health then
                    local hp=shared._current_health(d.target_unit)
                    if clock146(hp) and hp>0 then self.charge_forecast_health18=hp end
                end
                self.charge_native_pending_t=t
                self.began_at=t;self.charge_start=nil;self.fired=false;self.confirmed=false
                self.charge_target=d.target_unit;self.charge_lost_since=nil
                self.marker_bad_since=nil
                self.started_count=self.started_count+1
                if mod._live_event146 then mod._live_event146('CHARGE_START','staff_native_charge_request',t,peril) end
                if d.adaptive then self.adaptive_starts=self.adaptive_starts+1 end
                if self.mode_last=='primary' then
                    self.primary_to_secondary=self.primary_to_secondary+1
                end
                self.mode_last='secondary'
                log('CHARGE',mode_reason,s,peril,string.format(
                    'goal=%.2f group=%d dist=%.1f cost=%.3f',d.fraction,
                    d.cluster or 0,d.distance or 0,budget.total))
                return true
            end
            if not safe then
                self.safety_veto=self.safety_veto+1
                log('SKIP',why,s,peril,'secondary_to_primary_fallback')
            end
            -- Do not quell if the cheaper, native LMB is available.
            preferred=d.primary_ok and 'primary' or 'idle'
            if preferred=='idle' then
                if competing143 then return true end
                if t>=self.cool_exit_until and request_cooling(s,peril,budget,
                    'secondary_'..tostring(why),t) then return true end
                return false
            end
        end
        if preferred=='primary' and d.primary_ok then
            self.mode_primary=self.mode_primary+1
            local permitted,why,cost=primary_permit(unit,s,ext,wt,peril,wa)
            if permitted then
                if self.mode_last=='secondary' then
                    self.secondary_to_primary=self.secondary_to_primary+1
                end
                self.mode_last='primary'
                if t<self.primary_next_at or self.primary_pending then return true end
                -- The native graph, not a cooldown guess, decides if this
                -- weapon can produce a primary shot now.
                if not native_valid(ext,'shoot_pressed','action_one_pressed',primary_attack_action(s)) then
                    self.native_veto=self.native_veto+1
                    return false -- generic router can still handle objectives
                end
                local ticket=mod._fire_ticket
                if ticket and (ticket.committed or ticket.objective or ticket.corruptor) then
                    return false -- a running shot or an objective retains its owner
                end
                if not projectile_release_ready(unit,s,d,origin,fwd,wt,false,wa) then
                    self.native_veto=self.native_veto+1
                    return true
                end
                if not receipt.primary(wa,ext,handler,s,d.target_unit,fixed25,competing143,press_cache,index) then
                    return true
                end
                if ticket then mod._fire_ticket=nil end
                self.primary_inputs=self.primary_inputs+1
                -- A confirmed native action and next live parser admission,
                -- not a fixed 100 ms delay, govern the next legal primary.
                self.primary_next_at=t
                log('PRIMARY',mode_reason,s,peril,string.format(
                    'dist=%.1f group=%d cost=%.3f',d.distance or 0,
                    d.cluster or 0,cost or -1))
                return true
            end
            self.primary_veto=self.primary_veto+1
            if competing143 then return true end
            log('SKIP',why,s,peril,'primary_not_safe')
            if why=='venting' and t<self.cool_exit_until then return true end
            if t>=self.cool_exit_until and (why=='forecast_cap'
                or why=='primary_fallback_cap' or why=='venting'
                or why=='overload_or_rescue') then
                local goal=Policy.primary_quell_goal(name,cost,peril,self.active_build)
                if request_cooling(s,peril,nil,
                    'primary_'..tostring(why),t,goal) then return true end
            end
            return false
        end
        return false
    end
    -- HOTFIX85: manual weapon selection has priority over an auto-owned staff
    -- charge. Clearing our owner releases synthetic RMB on the current frame;
    -- never changes a physical RMB or the native wield input.
    function self:manual_weapon_switch()
        cancel_cooling()
        if self.owner then self.interrupted=self.interrupted+1 end
        reset(true)
        clear_equipment_context()
    end

    function self:reset_runtime()
        cancel_cooling()
        reset()
        self.player=nil;self.name=nil;self.last_main25=nil;self.last_fixed25=nil
        self.log_times={}
    end

    function self:summary(reason)
        if not staff_debug_enabled() then return end
        mod:info('SMARTSTAFF134 event=SUMMARY reason=%s retargets=%d recoveries=%d lost_cancel=%d stable_frames=%d manual_yields=%d fallback_cursor=%d group_scans=%d group_cursor=%d recovery_chains=%d',
            tostring(reason),self.charge_retargets,self.charge_recovered,self.charge_lost_cancels,
            self.stable_charge_frames,self.manual_charge_yields,
            self.fallback_cursor or 1,self.group_scans or 0,self.group_cursor or 1,self.recovery_chains or 0)
        local plan28=self.last_native_plan28 or {}
        mod:info('SMARTSTAFF28 event=NATIVE_PLAN_SUMMARY evaluations=%d damage_calls=%d group_cache_hits=%d selected=%s ttk=%s damage_min=%s damage_max=%s semantics=%s admission=REQUIRED_AT_COMMIT result=UNOBSERVED',
            self.native_forecasts28 or 0,self.native_damage_calls28 or 0,self.group_cache_hits28 or 0,
            tostring(plan28.sequence or 'UNKNOWN'),tostring(plan28.ttk or 'UNKNOWN'),
            tostring(plan28.damage or 'UNKNOWN'),tostring(plan28.damage_max or 'UNKNOWN'),
            tostring(plan28.damage_semantics or 'UNKNOWN'))
        mod:info('SMARTSTAFF121 [%s] LMB_input=%d LMB_ack=%d LMB_noack=%d LMB_veto=%d '
            ..'RMB_starts=%d RMB_input=%d RMB_ack=%d RMB_noack=%d RMB_native_veto=%d native_waits=%d safety_veto=%d '
            ..'no_target=%d interrupts=%d releases=%d quell_requests=%d quell_done=%d '
            ..'fallback_scans=%d fallback_hits=%d primary_to_secondary=%d secondary_to_primary=%d '
            ..'weave_requests=%d weave_skips=%d '
            ..'hold_frames=%d pinned_rechecks=%d lost_charge_cancels=%d',
            tostring(reason),self.primary_inputs,self.primary_ack,self.primary_no_ack,self.primary_veto,
            self.started_count,self.shot_inputs,self.secondary_ack or 0,
            self.charge_native_no_ack,self.charge_native_veto,self.native_veto,self.safety_veto,
            self.blocked,self.interrupted,self.release_count,self.cool_requests,self.cool_done,
            self.fallback_scans,self.fallback_hits,self.primary_to_secondary,self.secondary_to_primary,
            self.weave_requests,self.weave_skips,
            self.charge_hold_frames,self.charge_recovered,self.charge_lost_cancels)
        mod:info('SMARTSTAFF146 event=SOULBLAZE_SUMMARY reason=%s native_reads=%d cached_reads=%d unknown_reads=%d peril_vetted_extensions=%d dot_projected_r12=%d dot_lethal_r12=%d spread_switches=%d status=CLIENT_OBSERVATION_ONLY',
            tostring(reason),self.soul_reads or 0,self.soul_cache_hits or 0,
            self.soul_unknown or 0,self.stream_extensions or 0,self.dot_projected_r12 or 0,
            self.dot_lethal_r12 or 0,self.spread_target_switches or 0)
        mod:info('SMARTSTAFF_RECEIPTS reason=%s primary_emitted=%d local_projectile_release=%d secondary_delivered=%d warp_payments=%d flame_pulses=%d terminal=%d terminal_unknown=%d',
            tostring(reason),self.primary_emitted,self.primary_local_release,self.success_observed,self.native_warp_payments or 0,
            self.native_flame_pulses or 0,self.native_terminals or 0,self.native_terminal_unknown or 0)
        mod:info('SMARTSTAFF146 event=GROUP_EXEC_SUMMARY reason=%s lpm_native_start=%d spread_hint=%d ppm_retarget=%d note=NATIVE_INPUT_NOT_CONTACT_OR_DAMAGE',
            tostring(reason),self.spread_native_starts or 0,self.spread_hints or 0,
            self.spread_target_switches or 0)
    end
    return self
end
return M
