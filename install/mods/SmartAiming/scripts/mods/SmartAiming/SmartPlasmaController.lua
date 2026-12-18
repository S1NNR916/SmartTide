-- HOTFIX114: Native plasma tactical LMB / valuable charged RMB / health-safe vent.
-- Single owner in SmartAiming's existing input hook, no extra input hooks.
-- Never rewrites physical keys or the weapon template; fail closed on unknown data.
local M={}
function M.new(shared,cache_value)
    local mod=shared.mod
    local Policy=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartHeatPolicy')
    assert(Policy and type(Policy.choose)=='function','SmartHeatPolicy missing')
    local FixedFrame=require('scripts/utilities/fixed_frame')
    local action_settings_ok28,action_settings28=pcall(require,'scripts/settings/action/action_handler_settings')
    local gameplay_limits28=action_settings_ok28 and type(action_settings28)=='table'
        and action_settings28.gameplay_time_scale_limits or nil
    local Ammo=require('scripts/utilities/ammo')
    local Build115=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartH40Build')
    local builds=Build115.new()
    local DEBUG115=true -- HOTFIX146: event-only, per-reason 2s rate limit
    local NativeInput=mod._native_input146
    local Cycle=mod._fire_cycle
    local read=shared._read_component
    local now=shared._now
    local physical=shared._input_bool
    local setting=shared._safe_setting
    local self={unit=nil,weapon=nil,owns_brace=false,started=0,goal=.87,
        next_at=0,secondary_lock=0,last_vent_at=0,vent_goal=nil,
        primary_pending=nil,secondary_pending=nil,
        handler25=nil,native_handler25=nil,last_main25=nil,last_fixed25=nil,
        primary_in=0,primary_ack=0,primary_missed=0,
        charged_in=0,charged_ack=0,charged_aborted=0,
        requested_vents=0,completed_vents=0,refused_vents=0,
        veto=0,manual=0,unsupported=0,last_log={},reason='-',
        last_pack_unit=nil,next_pack_at=0,pack_size=1,manual_rmb=false }
    local function log(event,why,heat,detail)
        if not DEBUG115 then return end
        local t=now()
        local key=event..'/'..tostring(why)
        if self.last_log[key] and t-self.last_log[key]<2 then return end
        self.last_log[key]=t
        mod:info('SMARTPLASMA114 event=%s weapon=%s why=%s heat=%s detail=%s',
            tostring(event),tostring(self.weapon),tostring(why),
            tostring(heat),tostring(detail or '-'))
    end
    local function vent_guard()
        local guard=get_mod('SmartOverloads')
        if not guard or type(guard.is_enabled)~='function' then return nil end
        local ok,on=pcall(guard.is_enabled,guard)
        return ok and on==true and guard or nil
    end
    local function cancel_vent(settling)
        if self.vent_plan_id then
            local guard=get_mod('SmartOverloads')
            if guard and type(guard._sc_cancel_plasma_vent114)=='function' then
                pcall(guard._sc_cancel_plasma_vent114,self.vent_plan_id,settling==true)
            end
        end
        if settling then
            self.vent_settling=true
        else
            self.vent_goal=nil;self.vent_plan_id=nil;self.vent_settling=nil
        end
    end
    local function reset(clear_timer)
        if self.native_brace_request then
            self.charge_unconfirmed04=(self.charge_unconfirmed04 or 0)+1
            log('RETIRE','context_or_controller_reset',nil)
        end
        Cycle.retire_specialized(mod,self.native_primary_request)
        Cycle.retire_specialized(mod,self.native_secondary_request)
        Cycle.retire_specialized(mod,self.native_brace_request)
        self.native_primary_request=nil;self.native_secondary_request=nil;self.native_brace_request=nil
        self.owns_brace=false;self.started=0;self.goal=.87;self.manual_rmb=false
        self.brace_receipt18=nil;self.brace_write04=nil;self.manual_charge04=nil
        self.last_native_plan28=nil
        self.primary_pending=nil;self.secondary_pending=nil
        self.unconfirmed48=nil
        self.last_pack_unit=nil;self.next_pack_at=0;self.pack_size=1
        cancel_vent()
        if clear_timer then self.next_at=0;self.secondary_lock=0 end
    end
    local function finite_clock25(value)
        return type(value)=='number' and value==value and value>=0 and value<math.huge
    end
    local function fixed_clock25()
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore') or nil
        if core and core.smart_time then
            local value=core.smart_time:now('fixed')
            return finite_clock25(value) and value or nil
        end
        if type(FixedFrame.get_latest_fixed_time)~='function' then return nil end
        local ok,value=pcall(FixedFrame.get_latest_fixed_time)
        return ok and finite_clock25(value) and value or nil
    end
    local function native_valid(ext,input,raw,expected)
        if not NativeInput then NativeInput=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput') end
        if not NativeInput or type(NativeInput.live_validator)~='function' then return false end
        local wt=ext and ext.weapon_template and ext:weapon_template()
        local wa=self.unit and read(self.unit,'weapon_action')
        local fixed=fixed_clock25()
        if not wt or not wa or not fixed then return false end
        local validate=NativeInput.live_validator(wt,wa,ext,self.unit,fixed)
        local ok,result,resolved=pcall(validate,input,raw,expected)
        if expected=='action_charge' or expected=='action_shoot_charged' then
            return ok and result==true and resolved==expected
        end
        return ok and result==true and (not expected or not resolved or resolved==expected)
    end
    local function template_charge(ext,action)
        if not action or not action.charge_template or not ext or
            type(ext._weapon_tweak_template)~='function' then return nil end
        local ok,result=pcall(ext._weapon_tweak_template,ext,'charge',action.charge_template)
        return ok and type(result)=='table' and result or nil
    end
    local function costs(unit,wt,ext,already)
        local buffs=ScriptUnit.has_extension(unit,'buff_system')
        if not buffs or type(buffs.stat_buffs)~='function' then return nil,nil end
        local ok,stats=pcall(buffs.stat_buffs,buffs)
        if not ok or type(stats)~='table' then return nil,nil end
        local a=wt.actions
        if not a.action_charge_direct or not a.action_shoot or
            not a.action_charge or not a.action_shoot_charged then return nil,nil end
        local primary=Policy.cost('primary',{
            stats=stats,charge=template_charge(ext,a.action_charge_direct),
            fire=template_charge(ext,a.action_shoot)})
        local secondary=Policy.cost('secondary',{
            stats=stats,charge=template_charge(ext,a.action_charge),
            fire=template_charge(ext,a.action_shoot_charged),fraction=math.max(self.goal,tonumber(already) or 0),
            already_charged=already or 0})
        return primary,secondary
    end
    -- All braced input commits use the actual selected native shot and fraction.
    -- Keep ordinary direct-charge cost and vent paths unchanged.
    local function braced_quote04(unit,wt,ext,slot,fraction,already,wait)
        if not NativeInput or not NativeInput.plasma_brace_route04 then return end
        local shot,root=NativeInput.plasma_brace_route04(wt)
        if not shot or not root or not Cycle or not Cycle.resources then return end
        local buff=ScriptUnit.has_extension(unit,'buff_system')
        if not buff or type(buff.stat_buffs)~='function' then return end
        local ok,stats=pcall(buff.stat_buffs,buff)
        local charge,fire=template_charge(ext,root),template_charge(ext,shot)
        if not ok or not charge or not fire or type(stats)~='table'
            or not finite_clock25(stats.charge_up_time) or stats.charge_up_time<=0
            or not finite_clock25(stats.overheat_amount)
            or not finite_clock25(stats.overheat_over_time_amount)
            or not finite_clock25(stats.overheat_immediate_amount)
            or (stats.overheat_immediate_amount_critical_strike~=nil
                and not finite_clock25(stats.overheat_immediate_amount_critical_strike)) then return end
        local cost,_,_,source=Policy.cost('secondary',{stats=stats,charge=charge,fire=fire,
            fraction=fraction,already_charged=already or 0})
        if source~='native-time-integration' then return end
        local extra=Policy.charge_wait_cost04(charge,stats,wait or 0)
        if not extra then return end
        local ok_resource,resources=pcall(Cycle.resources,shot,wt,slot,Ammo,buff,{charge_level=fraction})
        if not ok_resource or not resources or not finite_clock25(resources.ammo_per_shot)
            or (not resources.no_ammo_cost and (resources.magazine or 0)<1) then return end
        return cost+extra,resources
    end
    local function current_heat(unit)
        local inv=read(unit,'inventory')
        local slot=inv and inv.wielded_slot and read(unit,inv.wielded_slot)
        local heat=slot and tonumber(slot.overheat_current_percentage)
        return heat,slot
    end
    local function ammo_available(unit)
        local slot=read(unit,'slot_secondary')
        if not slot or not Ammo or type(Ammo.current_ammo_in_clips)~='function' then
            return nil end
        local ok,ammo=pcall(Ammo.current_ammo_in_clips,slot)
        return ok and type(ammo)=='number' and ammo or nil
    end
    local function guard_attack(unit,heat,cost,lead)
        if type(heat)~='number' or type(cost)~='number' or heat~=heat or cost~=cost
            or heat<0 or heat>1 or cost<0 or cost==math.huge then return false,'unknown_cost' end
        if heat+cost+.065>=.95 then return false,'standalone_heat_budget' end
        local guard=vent_guard()
        if guard then
            if type(guard._sc_auto_attack_allowed67)~='function' then
                return false,'no_safety_api' end
            local ok,yes,why=pcall(guard._sc_auto_attack_allowed67,'plasma',cost,lead)
            if not ok or yes~=true then return false,ok and tostring(why) or 'guard_error' end
        end
        return true,'budget_safe'
    end
    local function plasma_m2_group(player,target,origin)
        if self.weapon~='plasmagun_p1_m2' then return 1 end
        -- The shared scorer uses already FIRST-HIT-validated hostile anchors.
        -- Treat a native armor-conditional splash or native line as a possible
        -- cluster only if the current action supplied a source-backed profile.
        -- A predicted target count is NOT confirmed kills or penetration.
        if target and target.aoe116 and target.aoe116.evidence
            and type(target.aoe116.source)=='string'
            and target.aoe116.source:find('native-',1,true)==1
            and (tonumber(target.aoe116.targets) or 0)>=2 then
            return math.min(8,target.aoe116.targets)
        end
        local t=now()
        if self.last_pack_unit==target.unit and t<self.next_pack_at then
            return self.pack_size
        end
        -- No source-verified group geometry on this candidate. Do not turn
        -- proximity in the rotating entity list into fictitious splash hits.
        self.last_pack_unit=target.unit;self.next_pack_at=t+.20
        self.pack_size=1
        return 1
    end
    local function target_context(player,unit,heat,ammo,p_cost,s_cost)
        local target=mod._target
        local c={weapon=self.weapon,heat=heat,ammo=ammo,primary_cost=p_cost,
            secondary_cost=s_cost,state='idle',allow_secondary=true,live=false,
            target_valid04=false,visible=false,aligned=false}
        if not target or not target.unit or target.objective or target.smart_melee or
            not shared._target_alive(target.unit,false) then return c end
        c.target_valid04=true;c.target04=target.unit
        local origin,forward=shared._hook_camera(nil,player,unit)
        if not origin or not forward then c.alignment_reason04='camera_unavailable';return c end
        -- Same central first-hit/weakspot policy as every other native SmartAim
        -- shot. A wall or barely visible silhouette is not enough.
        if type(shared._fire_alignment)~='function' then return c end
        local ok,aligned,why=pcall(shared._fire_alignment,target,origin,forward)
        c.alignment_reason04=ok and why or 'alignment_unavailable'
        c.visible=ok and aligned==true
        c.aligned=c.visible
        c.live=c.visible
        if not c.visible then return c end
        if shared._dot_fire_decision146 then
            local wait,urgent=shared._dot_fire_decision146(target.unit,target.distance)
            if wait then c.live=false;c.visible=false;c.aligned=false;c.alignment_reason04='native_effect_wait';return c end
            c.urgent=urgent==true
        end
        local breed=shared._breed(target.unit)
        local tags=breed and breed.tags or {}
        c.disabler=target.disabler==true or tags.disabler==true
        c.urgent=c.urgent or target.rescue_focus==true or c.disabler==true
        c.elite=tags.elite==true or tags.special==true
        c.crusher=tostring(breed and breed.name or ''):find('crusher',1,true)~=nil
        c.boss=tags.monster==true or tags.boss==true or target.monster==true
        c.high_health=tonumber(target.target_health) and tonumber(target.target_health)>1000
            or (tonumber(target.breakpoint_shots) or 0)>=3
        c.moving=target.moving==true
        c.cluster=tonumber(target.cluster) or plasma_m2_group(player,target,origin)
        c.group_native_evidence=target.aoe116~=nil
            and type(target.aoe116.source)=='string'
            and target.aoe116.source:find('native-',1,true)==1
            and type(target.aoe116.evidence)=='table'
            and target.aoe116.evidence.native_collision=='NOT_REPLAYED_BY_LOCAL_SCORER'
        c.breakpoint_shots=tonumber(target.breakpoint_shots)
        return c
    end
    local function native_plan28(unit,wt,ext,slot,c,stop)
        if stop() then return nil end
        local target=mod._target
        if type(shared._plasma_damage_forecast28)~='function' or type(Policy.plan_native28)~='function'
            or not target or not target.unit or c.live~=true or (c.cluster or 1)>1
            or target.moving==true then return nil end
        local buffs=ScriptUnit.has_extension(unit,'buff_system')
        local ok,stats=pcall(function()return buffs:stat_buffs()end)
        if not ok or type(stats)~='table' then return nil end
        local function number(x)return type(x)=='number' and x==x and x>-math.huge and x<math.huge end
        local up=stats.charge_up_time
        if not number(up) or up<=0 then return nil end
        local direct,charge=wt.actions.action_charge_direct,wt.actions.action_charge
        local quick,charged=wt.actions.action_shoot,wt.actions.action_shoot_charged
        if not direct or not charge or not quick or not charged then return nil end
        local dc,cc=template_charge(ext,direct),template_charge(ext,charge)
        local qf,sf=template_charge(ext,quick),template_charge(ext,charged)
        if not dc or not cc or not qf or not sf then return nil end
        local link=charge.allowed_chain_actions and charge.allowed_chain_actions.shoot_braced
        if not link or link.action_name~='action_shoot_charged' or link.running_action_state_requirement
            or not number(link.chain_time) then return nil end
        local options={};local hp
        local function add(mode,action,name,ct,ft,requested,minimum,input,entry)
            if stop() then return end
            local duration,min_charge,delay=ct.charge_duration,ct.min_charge or 0,ct.charge_delay or 0
            if not number(duration) or duration<=0 or not number(min_charge) or min_charge<0
                or min_charge>=1 or not number(delay) or delay<0 then return end
            local fraction=math.min(1,math.max(requested,min_charge+(1-min_charge)
                *math.max(0,minimum-delay)/(duration*up)))
            local hold=math.max(minimum,delay+(fraction-min_charge)/(1-min_charge)*duration*up)
            local okh,h=pcall(ext._weapon_tweak_template,ext,'weapon_handling',action.weapon_handling_template)
            local fire=h and h.fire_rate and h.fire_rate.fire_time
            if not okh or type(h)~='table' or not number(fire) or fire<0 then return end
            local scale=h.time_scale or 1;local sum,n=0,0
            for _,key in ipairs(action.time_scale_stat_buffs or {}) do
                if stats[key]~=nil then if not number(stats[key]) then return end;sum=sum+stats[key];n=n+1 end
            end
            scale=scale*(sum-(n-1))
            if not number(scale) or scale<=0 then return end
            local limits=NetworkConstants and NetworkConstants.action_time_scale
            if not limits or not number(limits.min) or not number(limits.max) then return end
            if type(gameplay_limits28)~='table' then return end
            local gameplay_max=gameplay_limits28[action.kind] or limits.max
            if not number(gameplay_max) then return end
            scale=math.max(limits.min,math.min(limits.max,gameplay_max,scale))
            local cost,_,_,source=Policy.cost(mode,{charge=ct,fire=ft,stats=stats,fraction=fraction})
            if source~='native-time-integration' or not number(cost) then return end
            local resource=Cycle and Cycle.resources and Cycle.resources(action,wt,slot,Ammo,buffs,{charge_level=fraction})
            if not resource or not number(resource.ammo_per_shot) or
                (not resource.no_ammo_cost and (resource.magazine or 0)<1) then return end
            for _,old in ipairs(options) do if old.mode==mode and old.fraction==fraction then return end end
            self.native_damage_calls28=(self.native_damage_calls28 or 0)+1
            local good,damage,health=pcall(shared._plasma_damage_forecast28,unit,target.unit,wt,name,fraction,
                {visible=true,hit_zone=target.hit_zone,distance=target.distance})
            if not good or not number(damage) or damage<=0 or not number(health) or health<=0 then return end
            if hp and hp~=health then return end;hp=health
            options[#options+1]={mode=mode,action_name=name,entry_action=entry,input=input,
                damage=damage,fraction=fraction,cost=cost,ammo=resource.ammo_per_shot,
                lead=hold+fire/scale,cast_start=hold,
                recovery=math.max(action.total_time/scale,mode=='secondary' and .95 or .38)}
        end
        add('primary',quick,'action_shoot',dc,qf,dc.fully_charged_charge_level or 1,0,'shoot_charge','action_charge_direct')
        local primary=options[1]
        local lethal_first=primary and hp and primary.damage>=hp
            and primary.lead<=link.chain_time
        if c.allow_secondary==true and not lethal_first then
            -- DEV38: requested 0 resolves to the earliest legal brace release
            -- (native chain_time floor) at its actual charge fraction; equal
            -- fractions are deduplicated by add().
            for _,fraction in ipairs({0,.35,.65,1}) do
                add('secondary',charged,'action_shoot_charged',cc,sf,fraction,link.chain_time,'brace','action_charge')
            end
        end
        if stop() then return nil end -- retain existing conservative legal choice
        self.native_forecasts28=(self.native_forecasts28 or 0)+1
        local plan=Policy.plan_native28(wt,c,{source='native-plasma-forecast',hp=hp,options=options})
        self.last_native_plan28=plan
        return plan
    end
    local function vent_safe(unit,heat,urgent,action,ext)
        local health=ScriptUnit.has_extension(unit,'health_system')
        local tough=ScriptUnit.has_extension(unit,'toughness_system')
        local hp=nil
        local ratio=nil
        if health and type(health.current_health_percent)=='function' then
            local ok,value=pcall(health.current_health_percent,health)
            if ok then hp=tonumber(value) end
        end
        if tough and type(tough.current_toughness_percent)=='function' then
            local ok,value=pcall(tough.current_toughness_percent,tough)
            if ok then ratio=tonumber(value) end
        end
        local valid=ext and native_valid(ext,'vent','weapon_extra_hold')
        return Policy.vent_eligible({heat=heat,health_pct=hp,
            toughness_pct=ratio,automatic=true,
            venting_enabled=setting('smart_plasma114_heat_weave',true)==true,
            action_supported=valid==true,urgent=urgent==true,
            player_action=false,charging=action=='action_charge',
            shooting=action=='action_shoot' or action=='action_shoot_charged'
        })
    end
    local function request_vent(unit,heat,goal,why,t)
        local guard=vent_guard()
        if not guard or type(guard._sc_request_plasma_vent114)~='function' then
            self.refused_vents=self.refused_vents+1
            return false
        end
        if t<self.last_vent_at+1.2 and not self.vent_goal then return false end
        local ok,accepted,reason,plan_id,effective_goal=pcall(guard._sc_request_plasma_vent114,goal)
        if not ok or accepted~=true or plan_id==nil or not finite_clock25(effective_goal) then
            self.refused_vents=self.refused_vents+1
            log('VENT_DENIED',ok and reason or 'guard_exception',heat,why)
            return false
        end
        if not self.vent_goal then
            self.requested_vents=self.requested_vents+1
            log('VENT','planned_safe_cooling',heat,
                'goal='..tostring(goal)..' cause='..tostring(why))
        end
        self.vent_goal=effective_goal
        self.vent_plan_id=plan_id
        self.last_vent_at=t
        return true
    end
    local function manual_secondary_supported(wt)
        return NativeInput.plasma_brace_route04(wt)~=nil
    end
    -- Native weapon action start clock, not an action name, proves a NEW
    -- quick/charged shot transaction. A prior shot with the same name may
    -- still be active after another synthetic request; never ACK it twice.
    local function action_clock(wa)
        if not wa then return nil end
        -- Native weapon_action component (player_unit_data_component_config)
        -- exposes start_t, not current_action_start_t. The latter is absent
        -- from live components and would silently suppress every shot ACK.
        local ok,value=pcall(function()return wa.start_t end)
        if not ok then return nil end
        return type(value)=='number' and value==value
            and value~=math.huge and value~=-math.huge and value or nil
    end
    local function target_id18(unit)
        local state=Managers and Managers.state
        local spawner=state and state.unit_spawner
        return spawner and unit and spawner:game_object_id(unit) or nil
    end
    local function native_request18(wa,ext,handler,fixed,action,raw,target)
        local context=NativeInput.read_field146(wa,'action_context_id')
        local start=NativeInput.read_field146(wa,'start_t')
        local slot=ext and NativeInput.read_field146(ext._inventory_component,'wielded_slot')
        if not ext or not ext._action_handler or slot~='slot_secondary' or not target
            or context==nil or (start~=-math.huge and not finite_clock25(start)) then return nil end
        return {component=wa,extension=ext,native_handler=ext._action_handler,handler=handler,
            player=handler._player.player_unit,slot=slot,weapon=wa.template_name,action=action,raw=raw,
            before_context=context,before_start=start,before_action=wa.current_action_name,
            fixed=fixed,target=target,target_id=target_id18(target),epoch=mod._targeting_context_epoch18 or 0}
    end
    local receipt = {}
    function receipt.root(wa,ext,handler,key,action,raw,shot,chain_key)
        local template=ext and ext:weapon_template()
        local root=template and template.actions and template.actions[action]
        local link=root and root.allowed_chain_actions and root.allowed_chain_actions[chain_key]
        if not link or link.action_name~=shot then return end
        local request=Cycle.specialized_request(mod,wa,ext,handler,key,action,raw,wa.current_action_name~='none')
        if not request or not Cycle.watch_specialized(mod,request) then return end
        request.plasma_shot_name=shot;request.plasma_shot_key=chain_key
        return request
    end
    function receipt.braced(wa,ext,handler,service,manual_rmb)
        local parent=self.native_brace_request
        local root=parent and parent.plasma_root
        if manual_rmb then
            local registered,_,slot,equipped,_,lane=Cycle.native_weapon_owner(mod,self.unit,wa,ext,handler)
            if not registered or slot~='slot_secondary' or not equipped.actions
                or not lane.running_action or lane.running_action~=equipped.actions.action_charge then return end
            local held,known=shared._physical_hold(service,'action_two_hold')
            local pressed,pressed_known=shared._physical_hold(service,'action_two_pressed')
            local raw=NativeInput.read_field146(wa,'used_input')
            if not (known and held and (raw=='action_two_hold' or raw=='action_two_pressed')
                or pressed_known and pressed and raw=='action_two_pressed') then
                return
            end
        elseif not root or root.context~=wa.action_context_id or root.start~=wa.start_t
            or not Cycle.specialized_owner(mod,parent,wa,ext,handler) then
            return
        end
        local request=Cycle.specialized_request(mod,wa,ext,handler,'shoot_braced','action_shoot_charged','action_one_pressed',true)
        if not request then return end
        if not manual_rmb then
            if mod._specialized_weapon_request~=parent or parent.shot_request then return end
            parent.shot_request=request
        elseif not Cycle.watch_specialized(mod,request) then
            return
        end
        request.route=manual_rmb and 'physical_brace_assist' or 'owned_brace_release'
        return request
    end
    function receipt.match_start(wa,request,generation)
        return generation and wa.current_action_name==request.action
            and wa.action_context_id==generation.context and wa.start_t==generation.started
            and wa.used_input==request.native_input
    end
    function receipt.in_flight(parent,wa,ext,handler)
        if not Cycle.specialized_owner(mod,parent,wa,ext,handler) then return false end
        local root=parent.plasma_root
        local shot=parent.shot_request or parent
        if shot.generation then return receipt.match_start(wa,shot,shot.generation) end
        return root and wa.current_action_name==parent.action and wa.action_context_id==root.context
            and wa.start_t==root.start and wa.used_input==parent.native_input or false
    end
    function receipt.observe(parent,wa,ext,handler,fixed,primary)
        if not parent then return false end
        local request=parent.shot_request or parent
        local generation=request.generation
        local owned=Cycle.specialized_owner(mod,parent,wa,ext,handler)
        if owned and generation and not generation.retired then
            if not request.admission_seen then
                request.admission_seen=true
                if request.route=='native_stun_release' then
                    self.forced_ack04=(self.forced_ack04 or 0)+1
                elseif primary then self.primary_ack=self.primary_ack+1
                elseif request.emitted and request.native_input=='action_one_pressed' then
                    self.charged_ack=self.charged_ack+1
                end
                log('ACK',request.route or 'native_direct_chain',nil,request.action)
            end
            local emissions=generation.emissions
            for i=1,#emissions do
                local shot=emissions[i]
                emissions[i]=nil
                if shot.origin=='native_handoff' then
                    self.handoff_emitted=(self.handoff_emitted or 0)+1
                else
                    self.native_emitted=(self.native_emitted or 0)+1
                    if shot.ammo_debit~=nil then
                        self.native_payments=(self.native_payments or 0)+1
                        self.native_ammo_debit=(self.native_ammo_debit or 0)+shot.ammo_debit
                    end
                    if shot.heat_before~=nil and shot.heat_after~=nil then
                        self.native_heat_payments=(self.native_heat_payments or 0)+1
                    end
                end
            end
            if generation.terminal then
                self.native_terminals=(self.native_terminals or 0)+1
                return true
            end
            if receipt.match_start(wa,request,generation) then return false end
        elseif owned and not generation then
            local root=parent.plasma_root
            local terminal=root and root.terminal04
            if not primary and terminal and request==parent then
                if not parent.terminal_counted04 then
                    parent.terminal_counted04=true
                    if terminal.new_kind=='shoot_hit_scan' then
                        self.charge_foreign_terminal04=(self.charge_foreign_terminal04 or 0)+1
                        log('ROOT_END','native_successor_unattributed',nil,terminal.reason)
                    elseif parent.handoff then
                        self.charge_handoff04=(self.charge_handoff04 or 0)+1
                        log('ROOT_END','native_handoff_terminal',nil,terminal.reason)
                    else
                        self.charged_aborted=self.charged_aborted+1
                        log('CANCEL',parent.cancel_reason04 or 'native_charge_terminal',nil,terminal.reason)
                    end
                end
                return true
            end
            local drain_deadline=parent.drain_deadline04
            if (not drain_deadline or fixed<=drain_deadline)
                and (fixed<=request.input_deadline or request==parent and receipt.in_flight(parent,wa,ext,handler)) then
                return false
            end
        end
        if primary then self.primary_missed=self.primary_missed+1
        else self.charge_unconfirmed04=(self.charge_unconfirmed04 or 0)+1 end
        if owned and request.emitted and wa.current_action_name=='action_charge' then
            self.unconfirmed48={action=wa.current_action_name,start=wa.start_t}
        end
        log('UNCONFIRMED',generation and 'native_terminal_unknown' or 'native_shot_unobserved',nil,request.action)
        return true
    end
    function receipt.handoff(wa,ext,handler)
        local parent=self.native_primary_request or self.native_brace_request or self.native_secondary_request
        if not parent or not receipt.in_flight(parent,wa,ext,handler) then return false end
        parent.handoff='plasma_input_relinquished'
        if parent.action=='action_charge' and not parent.drain_deadline04 then
            local fixed=fixed_clock25()
            if fixed then parent.drain_deadline04=fixed+3.4 end
        end
        if parent.shot_request then parent.shot_request.handoff=parent.handoff end
        self.brace_receipt18=nil;self.brace_write04=nil;self.owns_brace=false
        return true
    end
    function receipt.cancel_brace04(wa,ext,handler,reason,t,heat)
        local parent=self.native_brace_request
        if parent and receipt.in_flight(parent,wa,ext,handler) then
            if not parent.cancel_reason04 then
                parent.cancel_reason04=reason
                local fixed=fixed_clock25()
                if fixed then parent.drain_deadline04=fixed+.60 end
                log('WITHDRAW',reason,heat)
            end
            self.native_secondary_request=parent;self.secondary_pending=t
        elseif parent then
            self.charge_unconfirmed04=(self.charge_unconfirmed04 or 0)+1
            Cycle.retire_specialized(mod,parent);self.native_brace_request=nil
            log('UNCONFIRMED',reason,heat)
        end
        self.brace_receipt18=nil;self.brace_write04=nil;self.owns_brace=false
        self.secondary_lock=t+2.1;self.next_at=t+.35
    end
    function receipt.write_brace04(values,index,fixed)
        if not values or not self.brace_receipt18 then return false end
        values[index]=true
        self.brace_write04={values=values,index=index,fixed=fixed,owner=self.brace_receipt18}
        return true
    end
    function receipt.vent(wa,ext,handler,heat,t,fixed)
        if not self.vent_plan_id then return false end
        local guard=vent_guard()
        local plan=guard and guard._sc_plasma_vent114
        if not plan or plan.plan_id~=self.vent_plan_id then cancel_vent();return false end
        local request=plan.receipt
        local g=request and request.generation
        if request and not Cycle.specialized_owner(mod,request,wa,ext,handler) then
            cancel_vent()
            return false
        end
        if g and g.action_terminal then
            if g.vent_goal_reached and (g.vent_ticks or 0)>0 and not request.handoff then
                self.completed_vents=self.completed_vents+1
                log('READY','owned_vent_goal_and_terminal',heat)
            else
                log('VENT_END','native_vent_goal_unconfirmed',heat)
            end
            cancel_vent();self.next_at=t+.18
            return false
        end
        local native_vent=wa.current_action_name=='action_vent' or wa.current_action_name=='action_vent_override'
        if native_vent and (not g or not receipt.match_start(wa,request,g)) then
            log('VENT_NATIVE',wa.current_action_name=='action_vent_override' and 'native_override' or 'foreign_vent',heat)
            cancel_vent()
            return true
        end
        if g and not receipt.match_start(wa,request,g) then
            cancel_vent()
            return false
        end
        if heat<=self.vent_goal then
            if not self.vent_settling then
                self.vent_heat_targets=(self.vent_heat_targets or 0)+1
                log('VENT_TARGET',g and 'heat_goal_reached' or 'heat_goal_without_native_vent',heat)
                cancel_vent(true)
            end
        end
        if self.vent_settling then
            if native_vent or request and not g and fixed<=request.input_deadline then return true end
            cancel_vent()
            return false
        end
        if native_vent or plan.active or guard._sc_plasma_vent==true then
            return true,true
        end
        cancel_vent()
        return false
    end
    function self:observe_reload20(handler,unit)
        local wa=read(unit,'weapon_action')
        local ext=ScriptUnit.has_extension(unit,'weapon_system')
        local wt=ext and ext.weapon_template and ext:weapon_template()
        local selected=wt and wa and wt.actions and wt.actions[wa.current_action_name]
        if not selected or (selected.kind~='reload_state' and selected.kind~='reload_shotgun') then return end
        local fixed=fixed_clock25()
        if self.unit==unit and fixed then
            local brace=self.native_brace_request
            if brace and brace.plasma_root and (brace.plasma_root.terminal04
                or brace.shot_request and brace.shot_request.generation) then
                self.native_secondary_request=brace
            end
            if receipt.observe(self.native_primary_request,wa,ext,handler,fixed,true) then
                Cycle.retire_specialized(mod,self.native_primary_request);self.native_primary_request=nil;self.primary_pending=nil
            end
            if receipt.observe(self.native_secondary_request,wa,ext,handler,fixed,false) then
                Cycle.retire_specialized(mod,self.native_secondary_request);self.native_secondary_request=nil;self.native_brace_request=nil;self.secondary_pending=nil
            end
            if self.native_brace_request and not self.native_secondary_request then
                receipt.cancel_brace04(wa,ext,handler,'native_reload20',now(),nil)
            end
        end
        self.owns_brace=false;self.brace_receipt18=nil;self.brace_write04=nil
    end
    function self:tick(handler,cache,service,index)
        local player,unit=shared._direct_local_context()
        if not handler or not player or handler._player~=player then
            if self.unit then reset(true) end
            self.unit=nil;self.weapon=nil
            return false
        end
        local wa=read(unit,'weapon_action')
        local weapon=wa and tostring(wa.template_name or '') or ''
        if not Policy.supported(weapon) then
            if self.unit then reset(true) end
            self.unit=nil;self.weapon=nil
            return false
        end
        if self.unit~=unit or self.weapon~=weapon then
            reset(true);self.unit=unit;self.weapon=weapon
        end
        local t=now()
        local fixed=fixed_clock25()
        local ext=ScriptUnit.has_extension(unit,'weapon_system')
        local native_handler=ext and ext._action_handler
        local unit_data=ScriptUnit.has_extension(unit,'unit_data_system')
        local resim=false
        if unit_data and type(shared._safe_extension_resimulating)=='function' then
            local ok,value=pcall(shared._safe_extension_resimulating,unit_data)
            resim=ok and value==true
        end
        -- Re-simulation replays native input history. It cannot create a new
        -- autonomous input or acknowledge an outstanding real-frame request.
        if resim then reset(true);return true end
        if not finite_clock25(t) or not fixed then reset(true);return true end
        local rewound=(self.last_main25 and t<self.last_main25)
            or (self.last_fixed25 and fixed<self.last_fixed25)
        local changed=(self.handler25 and self.handler25~=handler)
            or (self.native_handler25 and self.native_handler25~=native_handler)
            or rewound
        if changed then reset(true) end
        if rewound then self.last_vent_at=0;self.last_log={} end
        self.handler25=handler;self.native_handler25=native_handler
        self.last_main25=t;self.last_fixed25=fixed
        if not mod:is_enabled() then reset(true);return false end
        local action=tostring(wa.current_action_name or '')
        local action_start=action_clock(wa)
        local brace_watch=self.native_brace_request
        if brace_watch and brace_watch.plasma_root then
            if not brace_watch.root_counted04 and Cycle.specialized_owner(mod,brace_watch,wa,ext,handler) then
                brace_watch.root_counted04=true
                self.charge_root_ack04=(self.charge_root_ack04 or 0)+1
                log('ROOT','native_brace_admitted',nil,brace_watch.plasma_root.context)
            end
            if brace_watch.plasma_root.terminal04
                or brace_watch.shot_request and brace_watch.shot_request.generation then
                self.native_secondary_request=brace_watch
                self.secondary_pending=self.secondary_pending or t
            end
        end
        if receipt.observe(self.native_primary_request,wa,ext,handler,fixed,true) then
            Cycle.retire_specialized(mod,self.native_primary_request)
            self.native_primary_request=nil;self.primary_pending=nil
        end
        if receipt.observe(self.native_secondary_request,wa,ext,handler,fixed,false) then
            Cycle.retire_specialized(mod,self.native_secondary_request)
            self.native_secondary_request=nil;self.native_brace_request=nil
            self.secondary_pending=nil;self.brace_receipt18=nil;self.brace_write04=nil
        end
        local auto_on=setting('auto_fire',true)==true
            and setting('smart_plasma114_combat',true)==true
            and shared._trigger_activation_ok19 and shared._trigger_activation_ok19()
        local wt=ext and ext.weapon_template and ext:weapon_template()
        local heat,slot=current_heat(unit)
        if not slot or type(heat)~='number' or heat~=heat then
            self.veto=self.veto+1;reset(false);return true end
        local vent_in_flight,renew_vent=receipt.vent(wa,ext,handler,heat,t,fixed)
        local physical_lmb=physical(service,'action_one_pressed') or physical(service,'action_one_hold')
        local held_rmb,known_hold=shared._physical_hold(service,'action_two_hold')
        local pressed_rmb,known_press=shared._physical_hold(service,'action_two_pressed')
        local physical_rmb=held_rmb or pressed_rmb
        local rmb_known04=known_hold and known_press
        if not rmb_known04 and action~='action_charge' and not self.brace_receipt18 then
            physical_rmb=physical(service,'action_two_pressed') or physical(service,'action_two_hold')
        end
        local physical_extra=physical(service,'weapon_extra_hold') or
            physical(service,'weapon_extra_pressed')
        local physical_other=physical(service,'weapon_reload_pressed') or
            physical(service,'weapon_reload_hold') or
            physical(service,'combat_ability_pressed') or
            physical(service,'grenade_ability_pressed')
        local cached_lmb,press_cache=cache_value(handler,cache,index,'action_one_pressed')
        local cached_rmb,brace_cache=cache_value(handler,cache,index,'action_two_hold')
        local owned_write=self.brace_write04
        local own_cached04=owned_write and owned_write.owner==self.brace_receipt18
            and owned_write.values==brace_cache and owned_write.index==index and owned_write.fixed==fixed
        local brace_input=physical_rmb or (cached_rmb and not own_cached04)
            or cache_value(handler,cache,index,'action_two_pressed')
        local cached_extra=cache_value(handler,cache,index,'weapon_extra_hold')
        local brace=self.brace_receipt18
        self.owns_brace=false
        local brace_rejected=false
        if brace then
            local context=NativeInput.read_field146(wa,'action_context_id')
            local parent=self.native_brace_request
            if not parent or not Cycle.specialized_owner(mod,parent,wa,ext,handler)
                or not NativeInput.primary_receipt_same143(brace,wa,ext,handler)
                or brace.epoch~=(mod._targeting_context_epoch18 or 0) then
                self.brace_receipt18=nil;self.brace_write04=nil;brace=nil;brace_rejected=true
            else
                local root=parent.plasma_root
                if not brace.root_context and root and action==brace.action
                    and context==root.context and action_start==root.start
                    and NativeInput.read_field146(wa,'used_input')==brace.raw then
                    brace.root_context=context;brace.root_start=action_start
                end
                if brace.root_context then
                    self.owns_brace=action==brace.action and context==brace.root_context
                        and action_start==brace.root_start and NativeInput.read_field146(wa,'used_input')==brace.raw
                    if not self.owns_brace then
                        self.brace_receipt18=nil;self.brace_write04=nil;brace=nil
                        -- A successor already under observation must not be retired.
                        if not self.secondary_pending then
                            self.native_secondary_request=parent;self.secondary_pending=t
                        end
                    end
                elseif t>brace.deadline or action~=brace.before_action or context~=brace.before_context
                    or NativeInput.read_field146(wa,'start_t')~=brace.before_start then
                    self.brace_receipt18=nil;self.brace_write04=nil;brace=nil;brace_rejected=true
                end
            end
        end
        -- Physical RMB chooses this native secondary mode. Its narrowly scoped
        -- LMB assistance neither owns nor releases RMB. Toggle ADS retains
        -- native manual control; a toggle press may be a stop, not a hold.
        local toggle_ads,toggle_values=cache_value(handler,cache,index,'toggle_ads')
        local manual_hold04=rmb_known04 and held_rmb and toggle_values
            and type(toggle_values[index])=='boolean' and not toggle_ads
        local rmb_assist=auto_on and manual_hold04 and not self.owns_brace
            and not self.native_brace_request and action=='action_charge'
            and setting('smart_plasma114_charged',true)==true and manual_secondary_supported(wt)
        -- Manual assistance never creates/renews an artificial RMB hold.
        if rmb_assist and (not self.manual_charge04 or self.manual_charge04.start~=action_start
            or self.manual_charge04.context~=wa.action_context_id) then
            self.manual_charge04={start=action_start,context=wa.action_context_id,reason=nil}
        end
        if rmb_assist and not self.manual_rmb then log('RMB','native_manual_charge',heat) end
        if self.manual_rmb and not rmb_assist then log('MANUAL_END','manual_rmb_assistance_ended',heat) end
        if not rmb_assist then self.manual_charge04=nil end
        self.manual_rmb=rmb_assist==true
        local cached_hold=cache_value(handler,cache,index,'action_one_hold')
        local hard_manual=physical_extra or physical_other
            or (brace_input and not rmb_assist)
            or ((self.owns_brace or brace or rmb_assist) and not rmb_known04)
            or (cached_extra and not self.vent_goal)
        local competing143
        local continuation143
        local owned_quick=receipt.in_flight(self.native_primary_request,wa,ext,handler)
        if auto_on and owned_quick and not self.native_primary_request.handoff
            and physical_lmb and not hard_manual and not physical_rmb and not cached_rmb then
            continuation143=NativeInput.primary_conflict143(shared,cache_value,handler,cache,service,index)
        end
        if auto_on and physical_lmb and not hard_manual and not physical_rmb and not cached_rmb
            and action=='none' and not self.brace_receipt18 and not self.vent_goal
            and not self.primary_pending and not self.secondary_pending and not self.unconfirmed48
            and NativeInput and NativeInput.primary_conflict143 then
            competing143=NativeInput.primary_conflict143(shared,cache_value,handler,cache,service,index)
        end
        local manual=hard_manual or ((physical_lmb or cached_lmb or cached_hold) and not competing143 and not continuation143)
        if manual or not shared._fire_input_allowed(service) or shared._smartdefense_busy(t)
            or shared._companion_owns_view() or t<(mod._release_until or 0) then
            if manual then
                self.manual=self.manual+1
                log('MANUAL','physical_or_other_owner',heat)
            else log('VETO','focus_ui_defense_or_view',heat) end
            if vent_in_flight and self.vent_goal then
                local plan=vent_guard()
                plan=plan and plan._sc_plasma_vent114
                if plan and plan.receipt and manual then plan.receipt.handoff='physical_vent_takeover' end
                cancel_vent(true)
            elseif self.native_brace_request and not manual then
                receipt.cancel_brace04(wa,ext,handler,'mandatory_defense_ui_or_view',t,heat)
            elseif receipt.handoff(wa,ext,handler) then
                if self.native_brace_request then
                    self.native_secondary_request=self.native_brace_request
                    self.secondary_pending=self.secondary_pending or t
                end
            elseif self.brace_receipt18 or self.vent_goal or self.manual_rmb
                or self.secondary_pending or self.primary_pending then
                reset(false)
            end
            return true
        end
        if not press_cache or not brace_cache then
            self.veto=self.veto+1;reset(false);return true end
        if continuation143 and owned_quick then
            if not NativeInput.settle_primary_continuation143(continuation143,handler) then
                reset(false);return true
            end
        end
        if not auto_on then
            if vent_in_flight and self.vent_goal then cancel_vent(true);return true end
            if self.native_brace_request then
                receipt.cancel_brace04(wa,ext,handler,'automatic_charge_disabled',t,heat)
                return true
            end
            if receipt.handoff(wa,ext,handler) then
                if self.native_brace_request then
                    self.native_secondary_request=self.native_brace_request
                    self.secondary_pending=self.secondary_pending or t
                end
                return true
            end
            if self.brace_receipt18 or self.vent_goal or self.primary_pending or self.secondary_pending then reset(false) end
            return false
        end
        if self.primary_pending or self.secondary_pending then
            if self.secondary_pending and self.owns_brace and self.native_brace_request
                and self.native_brace_request.shot_request and not self.native_brace_request.handoff
                and not self.native_brace_request.cancel_reason04 then
                local request=self.native_brace_request.shot_request
                local level=read(unit,'action_module_charge')
                local fraction=level and tonumber(level.charge_level)
                local quote,resource
                if finite_clock25(fraction) and fraction<=1 and fixed<=request.input_deadline then
                    quote,resource=braced_quote04(unit,wt,ext,slot,fraction,fraction,.10)
                end
                if resource and guard_attack(unit,heat,quote,.10) then
                    receipt.write_brace04(brace_cache,index,fixed)
                else
                    receipt.cancel_brace04(wa,ext,handler,'pending_commit_heat_or_deadline',t,heat)
                end
            end
            return true
        end
        if brace_rejected then
            if self.native_brace_request then
                self.charge_unconfirmed04=(self.charge_unconfirmed04 or 0)+1
                log('UNCONFIRMED','brace_root_owner_or_admission_lost',heat)
            end
            Cycle.retire_specialized(mod,self.native_brace_request)
            self.native_brace_request=nil
            if not rmb_assist then self.secondary_lock=t+1.3;return true end
        end
        if brace and not brace.root_context then
            local quote,resource=braced_quote04(unit,wt,ext,slot,self.goal,0,.10)
            if resource and guard_attack(unit,heat,quote,.30)
                and native_valid(ext,'brace',brace.raw,brace.action) then
                receipt.write_brace04(brace_cache,index,fixed)
            else
                receipt.cancel_brace04(wa,ext,handler,'brace_root_no_longer_legal',t,heat)
            end
            return true
        end
        local unresolved=self.unconfirmed48
        if unresolved then
            if unresolved.action==action and unresolved.start==action_start then return true end
            self.unconfirmed48=nil
        end
        local native_vent=action=='action_vent' or action=='action_vent_override'
        if renew_vent and not request_vent(unit,heat,self.vent_goal,'continue',t) then
            if native_vent then cancel_vent(true) else cancel_vent() end
        end
        -- A native plasma vent is uninterruptible for one second. Never
        -- synthesize a shot until it has actually finished.
        if vent_in_flight or native_vent or action:find('reload',1,true) or action:find('wield',1,true) then
            return true
        end
        if not wt or type(wt.actions)~='table' then
            self.unsupported=self.unsupported+1;return true end
        local ammo=ammo_available(unit)
        local p_cost,s_cost=costs(unit,wt,ext)
        local ctx=target_context(handler._player,unit,heat,ammo,p_cost,s_cost)
        ctx.state=slot.overheat_state
        ctx.allow_secondary=setting('smart_plasma114_charged',true)==true
        if action=='action_charge' then
            if not self.owns_brace and not rmb_assist then return true end
            if self.secondary_pending or t<self.next_at or (not rmb_assist and t<self.secondary_lock) then return true end
            local level=read(unit,'action_module_charge')
            local fraction=level and tonumber(level.charge_level)
            local cap=level and tonumber(level.max_charge)
            local function reject(reason)
                if rmb_assist then
                    local m=self.manual_charge04
                    if m and m.reason~=reason then
                        m.reason=reason
                        self.manual_reject04=(self.manual_reject04 or 0)+1
                        log('ASSIST_WAIT',reason,heat,fraction)
                    end
                else
                    receipt.cancel_brace04(wa,ext,handler,reason,t,heat)
                end
            end
            if not ctx.allow_secondary or ctx.state=='exploding' or ctx.state=='lockout'
                or ctx.state=='soft_lockout' or not finite_clock25(fraction) or fraction>1
                or not finite_clock25(cap) or cap<=0 or cap>1 or fraction>cap then
                reject('charge_or_resource_state_invalid');return true
            end
            local ready=native_valid(ext,'shoot_braced','action_one_pressed','action_shoot_charged')
            local goal=math.min(cap,rmb_assist and .87 or self.goal)
            local current_cost,current_resource=braced_quote04(unit,wt,ext,slot,fraction,fraction,0)
            local safe_now,why_now=guard_attack(unit,heat,current_cost,.20)
            local wait_cost,wait_resource=braced_quote04(unit,wt,ext,slot,math.max(goal,fraction),fraction,.20)
            local safe_wait,why_wait=guard_attack(unit,heat,wait_cost,.20)
            if not rmb_assist then
                if not brace or not finite_clock25(self.started) or t-self.started>3.4 then
                    reject('charge_continuation_expired');return true
                end
                if not ctx.target_valid04 then
                    -- An alive original target may temporarily disappear from
                    -- acquisition. Do not retain a dead/recycled native unit.
                    if not shared._target_alive(brace.target,false)
                        or brace.target_id~=target_id18(brace.target) then
                        reject('genuine_target_loss');return true
                    end
                    brace.wait_since04=brace.wait_since04 or t
                elseif not ctx.live then
                    brace.wait_since04=brace.wait_since04 or t
                else
                    if brace.target~=ctx.target04 then
                        brace.target=ctx.target04;brace.target_id=target_id18(ctx.target04)
                        log('REACQUIRE','current_target_realigned',heat)
                    end
                    brace.wait_since04=nil
                end
                -- Allow a bounded temporary alignment/acquisition gap. Before
                -- readiness, alignment is not evidence that the charge is lost.
                if brace.wait_since04 and (not ctx.target_valid04 or ready)
                    and t-brace.wait_since04>.45 then
                    reject('target_reacquisition_expired');return true
                end
            end
            -- DEV38: a legal release at the CURRENT native charge that already
            -- kills the single planned target is the same outcome as the later
            -- goal for less heat and time. One native forecast per 0.05 charge
            -- step; group/cluster plans keep their goal.
            local lethal38=false
            if not rmb_assist and brace and ready and ctx.live and safe_now and current_resource
                and fraction<goal and (tonumber(ctx.cluster) or 1)<=1
                and type(shared._plasma_damage_forecast28)=='function' then
                do
                    local target=mod._target
                    local step=math.floor(fraction*20)
                    if target and target.unit==ctx.target04
                        and (brace.lethal_step38~=step or brace.lethal_unit38~=target.unit) then
                        brace.lethal_step38=step;brace.lethal_unit38=target.unit
                        local okf,damage,health=pcall(shared._plasma_damage_forecast28,unit,target.unit,wt,
                            'action_shoot_charged',fraction,{visible=true,hit_zone=target.hit_zone,distance=target.distance})
                        brace.lethal38=okf and finite_clock25(damage) and finite_clock25(health)
                            and health>0 and damage>=health*1.05 or false
                    end
                end
                lethal38=brace.lethal38==true and brace.lethal_unit38==ctx.target04
                if lethal38 then self.goal=fraction;self.early_release38=(self.early_release38 or 0)+1 end
            end
            -- If the previous goal is unaffordable but a current legal shot
            -- is safe, prefer that partial charge over accumulating more heat.
            local commit=ready and ctx.live and safe_now and current_resource
                and (fraction>=goal or lethal38 or not safe_wait or not wait_resource)
                and (not rmb_assist or Policy.manual_secondary(ctx))
            if commit then
                local lhold,lknown=shared._physical_hold(service,'action_one_hold')
                local lpress,pknown=shared._physical_hold(service,'action_one_pressed')
                if not (lknown and pknown) or lhold or lpress then reject('physical_lmb_priority');return true end
                local request=receipt.braced(wa,ext,handler,service,rmb_assist)
                if not request then reject('native_receipt_unavailable');return true end
                if mod._trigger49 and mod._trigger49.pending and mod._trigger49_stop then mod._trigger49_stop() end
                mod._fire_ticket=nil
                if not rmb_assist then receipt.write_brace04(brace_cache,index,fixed) end
                press_cache[index]=true
                self.charged_in=self.charged_in+1
                self.secondary_pending=t
                request.emitted=true
                self.native_secondary_request=rmb_assist and request or self.native_brace_request
                self.next_at=t+.95
                log('INPUT',rmb_assist and 'manual_rmb_shoot_braced' or 'native_braced_fire',heat,
                    string.format('fraction=%.3f ammo=%s remaining_heat=%.4f',fraction,tostring(current_resource.ammo_per_shot),current_cost))
                return true
            end
            if not safe_wait or not wait_resource then
                reject(not wait_resource and 'native_charged_resource_unavailable' or why_wait or why_now);return true
            end
            if not rmb_assist then receipt.write_brace04(brace_cache,index,fixed) end
            local why=not ctx.target_valid04 and 'target_reacquisition'
                or not ctx.live and (ctx.alignment_reason04 or 'temporary_alignment')
                or not ready and 'native_chain_not_ready' or 'charge_goal_wait'
            if rmb_assist then
                local m=self.manual_charge04
                if m and m.reason~=why then m.reason=why;self.manual_reject04=(self.manual_reject04 or 0)+1 end
            end
            log('WAIT',why,heat,fraction)
            return true
        end
        if not ammo or ammo<=0 then log('VETO','ammo_empty',heat);return true end
        if not p_cost or not s_cost then log('VETO','heat_cost_unknown',heat);return true end
        ctx.build=builds:read(unit,ext,t)
        if action=='action_charge_direct' or action=='action_shoot'
            or action=='action_shoot_charged' then return true end
        if t<self.next_at then return true end
        local fallback_goal04=.87
        if ctx.allow_secondary and ctx.live then
            for _,candidate in ipairs({.87,.65,.35}) do
                local quoted,resources=braced_quote04(unit,wt,ext,slot,candidate,0,0)
                if resources and quoted and guard_attack(unit,heat,quoted,2.3) then
                    fallback_goal04=candidate;s_cost=quoted;ctx.secondary_cost=quoted
                    ctx.secondary_resource_ok04=true;break
                end
            end
        end
        local plan28
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local api=core and core.smart_api
        if api and api.begin_family_optional then
            local stop,finish=api:begin_family_optional('SmartAiming.Plasma',.003)
            local ok,value=pcall(native_plan28,unit,wt,ext,slot,ctx,stop)
            local valid=finish()
            if ok and valid~=false then plan28=value end
        end
        if plan28 and plan28.mode=='secondary' then
            local quoted,resources=braced_quote04(unit,wt,ext,slot,plan28.fraction,0,0)
            if not resources or not quoted or not guard_attack(unit,heat,quoted,2.3) then
                plan28=nil
            else
                s_cost=quoted;ctx.secondary_cost=quoted
            end
        end
        if plan28 then ctx.native_plan28=plan28 end
        local choice,why,goal=Policy.choose(ctx)
        self.reason=why
        if choice=='vent' then
            if competing143 then return true end
            local eligible=vent_safe(unit,heat,ctx.urgent,action,ext)
            if eligible and request_vent(unit,heat,goal,why,t) then return true end
            -- Guard denied unsafe vent; stop, wait for native passive cooling.
            return true
        end
        -- Repeated cooldown veto of a charged shot must NOT create a silent
        -- two-second dead zone: switch immediately to an affordable LMB.
        if choice=='secondary' and t<self.secondary_lock then choice='primary' end
        if choice=='secondary' and t>=self.secondary_lock then
            local safe,reason=guard_attack(unit,heat,s_cost,2.3)
            -- The native parser substitutes a press for a hold in toggle ADS.
            -- Do not fake a hold-mode root when its selected parser expects a
            -- physical toggle press. Manual toggle remains native-owned.
            local toggle_ads,toggle_cache=cache_value(handler,cache,index,'toggle_ads')
            if safe and rmb_known04 and toggle_cache and type(toggle_cache[index])=='boolean' and not toggle_ads
                and native_valid(ext,'brace','action_two_hold','action_charge') then
                if competing143 then return true end
                local request=native_request18(wa,ext,handler,fixed,'action_charge','action_two_hold',mod._target and mod._target.unit)
                if not request then return true end
                if mod._trigger49 and mod._trigger49.pending and mod._trigger49_stop then
                    mod._trigger49_stop()
                end
                if mod._fire_ticket then mod._fire_ticket=nil end
                local native_request=receipt.root(wa,ext,handler,'brace','action_charge','action_two_hold',
                    'action_shoot_charged','shoot_braced')
                if not native_request then return true end
                native_request.emitted=true
                self.native_brace_request=native_request
                request.deadline=t+.30
                self.brace_receipt18=request
                self.goal=plan28 and plan28.mode=='secondary' and plan28.fraction or fallback_goal04;self.started=t
                receipt.write_brace04(brace_cache,index,fixed)
                log('CHARGE','valuable_heavy_target',heat,why)
                return true
            end
            self.veto=self.veto+1;self.secondary_lock=t+1.25
            -- Critical: a failed secondary falls back to a safe primary.
            choice='primary'
        end
        if choice=='primary' then
            local safe,reason=guard_attack(unit,heat,p_cost,.40)
            if safe and native_valid(ext,'shoot_charge','action_one_pressed','action_charge_direct') then
                local request=receipt.root(wa,ext,handler,'shoot_charge','action_charge_direct','action_one_pressed',
                    'action_shoot','charged_enough')
                if not request then return true end
                if competing143 then
                    if not NativeInput.admit_primary_root143(competing143,wa,ext,handler,fixed,'action_charge_direct',
                        mod._target and mod._target.unit) then
                        Cycle.retire_specialized(mod,request)
                        return true
                    end
                    request.physical_admission={fixed=request.fixed,press=competing143.rp,
                        hold=competing143.rh,release=competing143.rr}
                else
                    press_cache[index]=true
                end
                request.emitted=true
                self.native_primary_request=request
                if mod._trigger49 and mod._trigger49.pending and mod._trigger49_stop then mod._trigger49_stop() end
                if mod._fire_ticket then mod._fire_ticket=nil end
                self.primary_in=self.primary_in+1;self.primary_pending=t
                self.next_at=t+.38
                log('PRIMARY','native_quick_shot',heat,why)
                return true
            end
            self.veto=self.veto+1
            if competing143 then return true end
            if heat>=.57 and vent_safe(unit,heat,ctx.urgent,action,ext) then
                local goal=math.max(.30,math.min(
                    (ctx.build and (ctx.build.plasma_heat_power or
                        ctx.build.plasma_heat_crit)) and .63 or .49,
                    .92-p_cost-.08))
                request_vent(unit,heat,goal,'primary_blocked_'..tostring(reason),t)
            end
            return true
        end
        return true
    end
    function self:manual_weapon_switch()
        reset(false)
    end
    function self:reset_runtime()
        reset(true)
        self.unit=nil;self.weapon=nil;self.handler25=nil;self.native_handler25=nil
        self.last_main25=nil;self.last_fixed25=nil;self.last_log={}
    end
    function self:summary(reason)
        if not DEBUG115 then return end
        mod:info('SMARTPLASMA_RECEIPTS reason=%s emitted=%d handoff=%d ammo_payments=%d ammo_debit=%d heat_samples=%d terminals=%d vent_heat_targets=%d',
            tostring(reason),self.native_emitted or 0,self.handoff_emitted or 0,self.native_payments or 0,
            self.native_ammo_debit or 0,self.native_heat_payments or 0,self.native_terminals or 0,self.vent_heat_targets or 0)
        mod:info('SMARTPLASMA_HOTFIX4 reason=%s root_ack=%d forced_ack=%d native_handoff_terminal=%d foreign_terminal=%d unconfirmed=%d manual_assist_reason_changes=%d',
            tostring(reason),self.charge_root_ack04 or 0,self.forced_ack04 or 0,self.charge_handoff04 or 0,
            self.charge_foreign_terminal04 or 0,self.charge_unconfirmed04 or 0,self.manual_reject04 or 0)
        mod:info('SMARTPLASMA114 [%s] quick_input=%d quick_ack=%d quick_no_ack=%d '
            ..'charged_input=%d charged_ack=%d charged_aborted=%d vent_requests=%d '
            ..'vent_completed=%d vent_denied=%d veto=%d manual=%d last=%s',
            tostring(reason),self.primary_in,self.primary_ack,self.primary_missed,
            self.charged_in,self.charged_ack,self.charged_aborted,self.requested_vents,
            self.completed_vents,self.refused_vents,self.veto,self.manual,tostring(self.reason))
        mod:info('SMARTPLASMA_DEV38 reason=%s native_plans=%d native_damage_calls=%d early_lethal_release=%d',
            tostring(reason),self.native_forecasts28 or 0,self.native_damage_calls28 or 0,self.early_release38 or 0)
    end
    return self
end
return M
