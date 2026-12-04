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
        primary_fixed25=nil,secondary_receipt18=nil,
        handler25=nil,native_handler25=nil,last_main25=nil,last_fixed25=nil,
        primary_pre_action=nil,primary_pre_start=nil,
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
    local function cancel_vent()
        if self.vent_goal then
            local guard=vent_guard()
            if guard and type(guard._sc_cancel_plasma_vent114)=='function' then
                pcall(guard._sc_cancel_plasma_vent114)
            end
        end
        self.vent_goal=nil
    end
    local function reset(clear_timer)
        self.owns_brace=false;self.started=0;self.goal=.87;self.manual_rmb=false
        self.brace_receipt18=nil
        self.last_native_plan28=nil
        self.primary_pending=nil;self.secondary_pending=nil
        self.primary_receipt143=nil
        self.unconfirmed48=nil
        self.primary_fixed25=nil;self.secondary_receipt18=nil
        self.primary_pre_action=nil;self.primary_pre_start=nil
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
            visible=false,aligned=false}
        if not target or not target.unit or target.objective or target.smart_melee or
            not shared._target_alive(target.unit,false) then return c end
        local origin,forward=shared._hook_camera(nil,player,unit)
        if not origin or not forward then return c end
        -- Same central first-hit/weakspot policy as every other native SmartAim
        -- shot. A wall or barely visible silhouette is not enough.
        if type(shared._fire_alignment)~='function' then return c end
        local ok,aligned=pcall(shared._fire_alignment,target,origin,forward)
        c.visible=ok and aligned==true
        c.aligned=c.visible
        c.live=c.visible
        if not c.visible then return c end
        if shared._dot_fire_decision146 then
            local wait,urgent=shared._dot_fire_decision146(target.unit,target.distance)
            if wait then c.live=false;c.visible=false;c.aligned=false;return c end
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
    local function native_plan28(unit,wt,ext,slot,c)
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
            if not number(scale) or scale<1 then return end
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
            for _,fraction in ipairs({.35,.65,1}) do
                add('secondary',charged,'action_shoot_charged',cc,sf,fraction,link.chain_time,'brace','action_charge')
            end
        end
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
        local ok,accepted,reason=pcall(guard._sc_request_plasma_vent114,goal)
        if not ok or accepted~=true then
            self.refused_vents=self.refused_vents+1
            log('VENT_DENIED',ok and reason or 'guard_exception',heat,why)
            return false
        end
        if not self.vent_goal then
            self.requested_vents=self.requested_vents+1
            log('VENT','planned_safe_cooling',heat,
                'goal='..tostring(goal)..' cause='..tostring(why))
        end
        self.vent_goal=goal
        self.last_vent_at=t
        return true
    end
    local function manual_secondary_supported(wt)
        local a=wt and wt.actions
        local charge=a and a.action_charge
        local link=charge and charge.allowed_chain_actions and charge.allowed_chain_actions.shoot_braced
        local input=wt and wt.action_inputs and wt.action_inputs.shoot_braced
        local seq=input and input.input_sequence
        return charge and charge.start_input=='brace' and charge.stop_input=='brace_release'
            and type(link)=='table' and link.action_name=='action_shoot_charged'
            and type(seq)=='table' and #seq==1 and seq[1].input=='action_one_pressed'
            and seq[1].value==true and not seq[1].input_setting
            and a.action_shoot_charged and a.action_shoot_charged.use_charge==true
    end
    local function manual_charged_valid(unit,wt,wa,ext)
        if not NativeInput then NativeInput=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartAimingNativeInput') end
        if not NativeInput or not NativeInput.live_validator then return false end
        local ok_t,fixed_t=pcall(FixedFrame.get_latest_fixed_time)
        if not ok_t or type(fixed_t)~='number' then return false end
        local validate=NativeInput.live_validator(wt,wa,ext,unit,fixed_t)
        local ok,valid,resolved=pcall(validate,'shoot_braced','action_one_pressed','action_shoot_charged')
        return ok and valid==true and (resolved==nil or resolved=='action_shoot_charged')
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
    local function new_action_observed(wa,action,wanted,clock,old_action,old_clock,pending,fixed,limit)
        if not finite_clock25(clock) or not finite_clock25(pending) or not finite_clock25(fixed)
            or fixed<pending or clock<pending or clock>fixed+0.00001
            or clock-pending>limit then return false end
        -- Native ActionHandler._finish_action preserves start_t and moves the
        -- finished name to previous_action_name. This is still start evidence,
        -- never proof of a projectile, contact, damage or a server result.
        local finished=action=='none' and NativeInput and NativeInput.read_field146
            and NativeInput.read_field146(wa,'previous_action_name')==wanted
        if action~=wanted and not finished then return false end
        if finite_clock25(old_clock) then return clock>old_clock+0.000001 end
        return old_action~=wanted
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
        -- The braced shot can already be native when held physical RMB
        -- becomes a manual override of subsequent automation.
        local secondary=self.secondary_pending and self.secondary_receipt18
        if secondary and NativeInput.primary_root_ack143(secondary,wa,ext,handler,fixed)
            and math.abs(action_start-secondary.fixed)<0.00001
            and NativeInput.read_field146(wa,'previous_action_name')=='action_charge'
            and secondary.epoch==(mod._targeting_context_epoch18 or 0) then
            self.charged_ack=self.charged_ack+1
            self.secondary_pending=nil;self.secondary_receipt18=nil
            self.brace_receipt18=nil
            log('ACK','native_charged_shot',nil)
        end
        local auto_on=setting('auto_fire',true)==true
            and setting('smart_plasma114_combat',true)==true
            and shared._trigger_activation_ok19 and shared._trigger_activation_ok19()
        local wt=ext and ext.weapon_template and ext:weapon_template()
        local heat,slot=current_heat(unit)
        if not slot or type(heat)~='number' or heat~=heat then
            self.veto=self.veto+1;reset(false);return true end
        local physical_lmb=physical(service,'action_one_pressed') or physical(service,'action_one_hold')
        local physical_rmb=physical(service,'action_two_pressed') or physical(service,'action_two_hold')
        local physical_extra=physical(service,'weapon_extra_hold') or
            physical(service,'weapon_extra_pressed')
        local physical_other=physical(service,'weapon_reload_pressed') or
            physical(service,'weapon_reload_hold') or
            physical(service,'combat_ability_pressed') or
            physical(service,'grenade_ability_pressed')
        local cached_lmb,press_cache=cache_value(handler,cache,index,'action_one_pressed')
        local cached_rmb,brace_cache=cache_value(handler,cache,index,'action_two_hold')
        local brace_input=physical_rmb or cached_rmb or cache_value(handler,cache,index,'action_two_pressed')
        local cached_extra=cache_value(handler,cache,index,'weapon_extra_hold')
        local brace=self.brace_receipt18
        self.owns_brace=false
        local brace_rejected=false
        if brace then
            local context=NativeInput.read_field146(wa,'action_context_id')
            local target=mod._target and mod._target.unit
            if brace_input or not NativeInput.primary_receipt_same143(brace,wa,ext,handler)
                or brace.epoch~=(mod._targeting_context_epoch18 or 0) or brace.target~=target
                or brace.target_id~=target_id18(target) or not shared._target_alive(target,false) then
                self.brace_receipt18=nil;brace=nil;brace_rejected=true
            elseif not brace.root_context and NativeInput.primary_root_ack143(brace,wa,ext,handler,fixed) then
                brace.root_context=context;brace.root_start=action_start
            end
            if brace and brace.root_context then
                self.owns_brace=action==brace.action and context==brace.root_context
                    and action_start==brace.root_start and NativeInput.read_field146(wa,'used_input')==brace.raw
                if not self.owns_brace then self.brace_receipt18=nil;brace=nil;brace_rejected=true end
            elseif brace and (t>brace.deadline or action~=brace.before_action or context~=brace.before_context
                or NativeInput.read_field146(wa,'start_t')~=brace.before_start) then
                self.brace_receipt18=nil;brace=nil;brace_rejected=true
            end
        end
        -- Physical RMB chooses this native secondary mode. Its narrowly scoped
        -- LMB assistance neither owns nor releases RMB, including toggle_ads.
        local rmb_assist=auto_on and physical_rmb and action=='action_charge'
            and setting('smart_plasma114_charged',true)==true and manual_secondary_supported(wt)
        if rmb_assist and not self.manual_rmb then log('RMB','native_manual_charge',heat) end
        if self.manual_rmb and not rmb_assist then log('CANCEL','manual_rmb_ended',heat) end
        self.manual_rmb=rmb_assist==true
        local cached_hold=cache_value(handler,cache,index,'action_one_hold')
        local hard_manual=physical_extra or physical_other
            or (brace_input and not rmb_assist)
            or (cached_extra and not self.vent_goal)
        local competing143
        local continuation143
        local receipt=self.primary_pending and self.primary_receipt143
        local owned_root143,owned_shot143=false,false
        if auto_on and receipt and NativeInput.primary_receipt_same143(receipt,wa,ext,handler)
            and t-self.primary_pending<=1.9 then
            local context=NativeInput.read_field146(wa,'action_context_id')
            if not receipt.root_context and NativeInput.primary_root_ack143(receipt,wa,ext,handler,fixed) then
                receipt.root_context=context;receipt.root_start=action_start
            end
            owned_root143=receipt.root_context~=nil and action==receipt.action
                and context==receipt.root_context and action_start==receipt.root_start
                and NativeInput.read_field146(wa,'used_input')==receipt.raw
            owned_shot143=receipt.root_context~=nil and action=='action_shoot'
                and NativeInput.read_field146(wa,'previous_action_name')=='action_charge_direct'
                and context~=nil and context~=receipt.root_context
                and NativeInput.read_field146(wa,'used_input')=='NO_RAW_INPUT'
                and finite_clock25(action_start) and action_start>=receipt.root_start and action_start<=fixed
            -- Once the observed charge has a native identity, a different
            -- instance cannot inherit its receipt even if its name repeats.
            if receipt.root_context and not owned_root143 and not owned_shot143 then
                reset(false);return true
            end
            if physical_lmb and not hard_manual and not physical_rmb and not cached_rmb
                and (owned_root143 or owned_shot143) then
                continuation143=NativeInput.primary_conflict143(shared,cache_value,handler,cache,service,index)
            end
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
            if self.brace_receipt18 or self.vent_goal or self.manual_rmb
                or self.secondary_pending or self.primary_pending then
                reset(false)
            end
            return true
        end
        if not press_cache or not brace_cache then
            self.veto=self.veto+1;reset(false);return true end
        if continuation143 and owned_root143 then
            if not NativeInput.settle_primary_continuation143(continuation143,handler) then
                reset(false);return true
            end
        end
        -- Physical input and all existing ownership vetoes have already run.
        -- Request clocks and observed action starts both use the fixed domain.
        if self.secondary_pending and t-self.secondary_pending>1.0 then
            self.unconfirmed48={action=action,start=action_start}
            self.secondary_pending=nil;self.secondary_lock=t+2;self.next_at=t+.25
            self.secondary_receipt18=nil
            self.brace_receipt18=nil;self.owns_brace=false
            log('NO_ACK','charged_shot_timeout',nil)
        end
        if not auto_on then
            if self.brace_receipt18 or self.vent_goal or self.primary_pending or self.secondary_pending then reset(false) end
            return false
        end
        if brace_rejected and not rmb_assist then
            self.secondary_lock=t+1.3
            return true
        end
        if brace and not brace.root_context then
            if native_valid(ext,'brace',brace.raw,brace.action) then
                brace_cache[index]=true
            else
                self.brace_receipt18=nil
                self.secondary_lock=t+1.3
            end
            return true
        end
        if self.primary_pending then
            local receipt=self.primary_receipt143
            local exact_ack=not receipt
            if receipt then
                if not NativeInput.primary_receipt_same143(receipt,wa,ext,handler) then
                    reset(false);return true
                end
                -- Already qualified against the current native component,
                -- context, clock and real auto-chain above. No second start.
                exact_ack=owned_shot143
            end
            if exact_ack and new_action_observed(wa,action,'action_shoot',action_start,
                self.primary_pre_action,self.primary_pre_start,self.primary_fixed25,fixed,1.9) then
                self.primary_ack=self.primary_ack+1;self.primary_pending=nil;self.primary_receipt143=nil
                self.primary_fixed25=nil
                self.primary_pre_action=nil;self.primary_pre_start=nil
                log('ACK','native_quick_shot',heat)
            elseif t-self.primary_pending>1.9 then
                self.primary_missed=self.primary_missed+1
                self.unconfirmed48={action=action,start=action_start}
                self.primary_pending=nil;self.primary_receipt143=nil;self.next_at=t+.25
                self.primary_fixed25=nil
                self.primary_pre_action=nil;self.primary_pre_start=nil
                log('NO_ACK','quick_shot_timeout',heat)
            end
        end
        -- An accepted input is not an observed native action. Never replace
        -- its receipt with a new request while it is unresolved.
        if self.primary_pending or self.secondary_pending then
            if self.secondary_pending and self.owns_brace then brace_cache[index]=true end
            return true
        end
        local unresolved=self.unconfirmed48
        if unresolved then
            if unresolved.action==action and unresolved.start==action_start then return true end
            self.unconfirmed48=nil
        end
        local guard=vent_guard()
        local native_vent=action=='action_vent' or action=='action_vent_override'
        if self.vent_goal then
            local continuing=guard and guard._sc_plasma_vent==true
            local plan=guard and guard._sc_plasma_vent114
            if heat<=self.vent_goal then
                self.completed_vents=self.completed_vents+1
                log('READY','heat_target_reached',heat)
                cancel_vent();self.next_at=t+.18
                -- Do not interrupt a native uninterruptible action. Wait for
                -- the actual end of the mandatory >=1s plasma vent.
                if native_vent then return true end
            elseif continuing or native_vent or (plan and plan.active) then
                if not request_vent(unit,heat,self.vent_goal,'continue',t) then
                    cancel_vent()
                end
                return true
            else
                cancel_vent()
            end
        end
        -- A native plasma vent is uninterruptible for one second. Never
        -- synthesize a shot until it has actually finished.
        if native_vent or action:find('reload',1,true) or action:find('wield',1,true) then
            return true
        end
        if not wt or type(wt.actions)~='table' then
            self.unsupported=self.unsupported+1;return true end
        local ammo=ammo_available(unit)
        if not ammo or ammo<=0 then log('VETO','ammo_empty',heat);return true end
        local p_cost,s_cost=costs(unit,wt,ext)
        if not p_cost or not s_cost then log('VETO','heat_cost_unknown',heat);return true end
        local ctx=target_context(handler._player,unit,heat,ammo,p_cost,s_cost)
        ctx.state=slot.overheat_state
        ctx.allow_secondary=setting('smart_plasma114_charged',true)==true
        ctx.build=builds:read(unit,ext,t)
        if action=='action_charge' then
            if not self.owns_brace and not rmb_assist then return true end
            if self.secondary_pending or t<self.next_at or t<self.secondary_lock then return true end
            local level=read(unit,'action_module_charge')
            local fraction=level and tonumber(level.charge_level)
            if not fraction or fraction~=fraction or fraction<0 or fraction>1 then
                log('VETO','charge_unknown',heat);return true
            end
            if rmb_assist then
                if not Cycle then Cycle=mod:io_dofile('SmartAiming/scripts/mods/SmartAiming/SmartFireCycle') end
                local buffs=ScriptUnit.has_extension(unit,'buff_system')
                local resources=Cycle and Cycle.resources and Cycle.resources(
                    wt.actions.action_shoot_charged,wt,slot,Ammo,buffs,{charge_level=fraction})
                if not resources or (not resources.no_ammo_cost and (resources.magazine or 0)<1) then
                    log('VETO','native_charged_ammo',heat,fraction);return true
                end
            end
            local _,remaining=costs(unit,wt,ext,fraction)
            local safe,why=guard_attack(unit,heat,remaining or s_cost,.20)
            if not ctx.live or not safe or (not rmb_assist and (t-self.started)>3.4)
                or (rmb_assist and not Policy.manual_secondary(ctx)) then
                self.charged_aborted=self.charged_aborted+1
                if not rmb_assist then self.secondary_lock=t+2.1;self.next_at=t+.35 end
                log('CANCEL',not ctx.live and 'target_not_verified' or why,heat)
                self.brace_receipt18=nil
                self.owns_brace=false
                return true -- RMB released, never fake a charged shot
            end
            if not rmb_assist then brace_cache[index]=true end
            if fraction>=self.goal and (rmb_assist and manual_charged_valid(unit,wt,wa,ext)
                or not rmb_assist and native_valid(ext,'shoot_braced','action_one_pressed','action_shoot_charged')) then
                local request=native_request18(wa,ext,handler,fixed,'action_shoot_charged','action_one_pressed',mod._target and mod._target.unit)
                if not request then return true end
                if mod._trigger49 and mod._trigger49.pending and mod._trigger49_stop then mod._trigger49_stop() end
                mod._fire_ticket=nil
                press_cache[index]=true
                self.charged_in=self.charged_in+1
                self.secondary_pending=t
                self.secondary_receipt18=request
                self.next_at=t+.95
                log('INPUT',rmb_assist and 'manual_rmb_shoot_braced' or 'native_braced_fire',heat,string.format('fraction=%.2f',fraction))
            else
                log('WAIT',fraction<self.goal and 'charge_not_ready' or 'native_chain_not_ready',heat,fraction)
            end
            return true
        end
        if action=='action_charge_direct' or action=='action_shoot'
            or action=='action_shoot_charged' then return true end
        if t<self.next_at then return true end
        local plan28=native_plan28(unit,wt,ext,slot,ctx)
        if plan28 then
            ctx.native_plan28=plan28
            if plan28.mode=='secondary' then s_cost=plan28.cost;ctx.secondary_cost=s_cost end
        end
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
            if safe and native_valid(ext,'brace','action_two_hold','action_charge') then
                if competing143 then return true end
                local request=native_request18(wa,ext,handler,fixed,'action_charge','action_two_hold',mod._target and mod._target.unit)
                if not request then return true end
                if mod._trigger49 and mod._trigger49.pending and mod._trigger49_stop then
                    mod._trigger49_stop()
                end
                if mod._fire_ticket then mod._fire_ticket=nil end
                brace_cache[index]=true
                request.deadline=t+.30
                self.brace_receipt18=request
                self.goal=plan28 and plan28.mode=='secondary' and plan28.fraction or .87;self.started=t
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
                local root_sample143=competing143 or (NativeInput and NativeInput.primary_conflict143
                    and NativeInput.primary_conflict143(shared,cache_value,handler,cache,service,index,true))
                local receipt143=root_sample143 and NativeInput.admit_primary_root143(root_sample143,wa,ext,handler,fixed,'action_charge_direct',mod._target and mod._target.unit)
                if competing143 and not receipt143 then return true end
                if not receipt143 then
                    receipt143=native_request18(wa,ext,handler,fixed,'action_charge_direct','action_one_pressed',mod._target and mod._target.unit)
                    if not receipt143 then return true end
                    press_cache[index]=true
                end
                self.primary_receipt143=receipt143
                if mod._trigger49 and mod._trigger49.pending and mod._trigger49_stop then
                    mod._trigger49_stop()
                end
                if mod._fire_ticket then mod._fire_ticket=nil end
                self.primary_in=self.primary_in+1;self.primary_pending=t
                self.primary_fixed25=fixed
                self.primary_pre_action=action;self.primary_pre_start=action_start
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
        mod:info('SMARTPLASMA114 [%s] quick_input=%d quick_ack=%d quick_no_ack=%d '
            ..'charged_input=%d charged_ack=%d charged_aborted=%d vent_requests=%d '
            ..'vent_completed=%d vent_denied=%d veto=%d manual=%d last=%s',
            tostring(reason),self.primary_in,self.primary_ack,self.primary_missed,
            self.charged_in,self.charged_ack,self.charged_aborted,self.requested_vents,
            self.completed_vents,self.refused_vents,self.veto,self.manual,tostring(self.reason))
    end
    return self
end
return M
