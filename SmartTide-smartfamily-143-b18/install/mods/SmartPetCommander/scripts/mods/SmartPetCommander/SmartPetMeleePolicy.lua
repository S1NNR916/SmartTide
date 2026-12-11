-- Modpack 4.5.47. Pure decisions + read-only adapters; no damage/resource edits.
local M = {}
local VALID_F_REASON={['offense-horde']=true,['offense-mixed-pack']=true,['offense-aoe-crisis']=true,
 ['offense-boss']=true,['offense-elite-pack']=true,['reload-panic']=true,['empty-mag-panic']=true,
 ['defence-collapse']=true,['emitter-ranged-crisis']=true,['committed-disabler']=true,
 ['captain-void-shield-exploit']=true}
local MinionState47
local function controlled47(unit)
    if not MinionState47 then
        local loaded,api=pcall(require,"scripts/utilities/minion_state")
        MinionState47=loaded and api or {}
    end
    local ok,value=pcall(MinionState47.is_staggered,unit)
    if ok and value then return true end
    local buff=ScriptUnit.has_extension(unit,'buff_system')
    if buff and MinionState47.is_electrocuted then
        local good,yes=pcall(MinionState47.is_electrocuted,buff)
        if good and yes then return true end
    end
    local ei=get_mod('enemies_improved')
    local entry=ei and ei.enemy_cache and ei.enemy_cache[unit]
    return entry and entry.staggered and entry.stagger_timer and ei.get_time
        and entry.stagger_timer>ei.get_time() or false
end
M.config = { reserve_f=1, reserve_skull=1, helper_radius=15,
    max_record_age=0.40, horde_count=12, horde_near=6, horde_pressure=3,
    mixed_count=6, mixed_priority=2, crisis_pressure=4, crisis_toughness=0.35 }
local function number(x, fallback)
    x=tonumber(x)
    if not x or x~=x or x==math.huge or x==-math.huge then return fallback end
    return x
end
function M.f_cost(charges)
    charges=math.max(0,number(charges,0))
    local whole=math.floor(charges+0.000001)
    local spend=math.min(whole,3)
    return spend, math.max(0,whole-spend)
end
function M.f_allowed(charges, emergency)
    local spend,remaining=M.f_cost(charges)
    return spend>=1 and (remaining>=M.config.reserve_f or emergency==true),spend,remaining
end
function M.capped_discharge(ae,unit,charges,summary)
    if not ae or not unit or number(charges,0)<3 or number(summary and summary.active_disablers,0)>0 then return false end
    local ok,allowed=pcall(function()
        local pool=ae:get_target_ability_resource_pool('combat_ability')
        local equipped=ae:equipped_abilities()
        local def=equipped and equipped.combat_ability
        if type(pool)~='string' or not def or def.ability_group~='cryptic_discharge'
            or def.only_uses_charges or charges~=ae:max_ability_charges(pool)
            or ae:is_ability_resource_regen_paused(pool)~=false then return false end
        local buff=ScriptUnit.has_extension(unit,'buff_system')
        local stats=buff and buff:stat_buffs()
        local drain=number(ae:get_ability_resource_cost_per_second(pool),nil)
        local rate=number(def.resource_regen_per_second,nil)
        if not stats or not drain or not rate then return false end
        local flat=number(stats[pool..'_resource_flat_regen'],0)
        local factor=number(stats[pool..'_resource_regen_modifier'],1)
        local multiplier=number(stats[pool..'_resource_regen_multiplier'],nil)
        if stats[pool..'_resource_regen_multiplier']==nil then multiplier=1 end
        return multiplier~=nil and (rate+flat)*factor*multiplier>drain
    end)
    return ok and allowed==true
end
function M.skull_allowed(charges, rescue)
    charges=math.floor(math.max(0,number(charges,0))+0.000001)
    return charges>=1 and (rescue==true or charges-1>=M.config.reserve_skull)
end
function M.emergency(s, p)
    s,p=s or {},p or {}
    if s.is_dodging or s.is_sliding then return false end
    local pressure=number(p.pressure_total,0)
    local danger=number(p.pressure_danger,0)
    return pressure>=4 and ((s.recent_damage==true and number(s.toughness,1)<=0.25)
        or (number(s.health,1)<=0.25 and danger>=1 and number(s.toughness,1)<=0.35))
end
function M.forecast(records,t,radius)
    local f={candidates=0,engaged=0,near=0,pressure=0,priority=0,horde=0,
        special=0,elite=0,boss=0,ranged=0,excluded=0,by_breed={}}
    radius=number(radius,12)
    for _,r in pairs(records or {}) do
        local d=number(r.distance,math.huge)
        local age=t-number(r.last_seen_t,-math.huge)
        if age>=-0.01 and age<=M.config.max_record_age and d<=radius and r.alive~=false then
            f.candidates=f.candidates+1
            if r.aoe_engaged and not r.aoe_excluded then
                local tags=r.tags or {}
                f.engaged=f.engaged+1
                f.by_breed[r.name or 'unknown']=(f.by_breed[r.name or 'unknown'] or 0)+1
                if r.has_los and d<=8 then f.near=f.near+1 end
                if r.has_los and d<=4.5 then f.pressure=f.pressure+1 end
                if tags.special then f.special=f.special+1 end
                if tags.elite then f.elite=f.elite+1 end
                if tags.monster or tags.captain or tags.cultist_captain then f.boss=f.boss+1 end
                if tags.special or tags.elite then f.priority=f.priority+1 end
                if r.is_horde then f.horde=f.horde+1 end
                if r.ranged then f.ranged=f.ranged+1 end
            else f.excluded=f.excluded+1 end
        end
    end
    return f
end
function M.offense(f,s,p)
    f,s,p=f or {},s or {},p or {}
    local close=math.max(number(f.pressure,0),number(p.pressure_total,0))
    local crisis=close>=M.config.crisis_pressure and (s.recent_damage==true
        or number(s.toughness,1)<=M.config.crisis_toughness or number(s.health,1)<=0.35)
    local dense=number(f.horde,0)>=M.config.horde_count and number(f.near,0)>=M.config.horde_near
        and close>=M.config.horde_pressure
    local mixed=number(f.priority,0)>=M.config.mixed_priority and number(f.near,0)>=M.config.mixed_count
        and close>=2
    -- Being on ranged neither qualifies nor vetoes a cast. A weapon buff alone never qualifies.
    if crisis and number(f.near,0)>=4 and (number(f.priority,0)>=1 or number(f.horde,0)>=8) then
        return true,'offense-aoe-crisis',true
    end
    if dense then return true,'offense-horde',crisis end
    if mixed then return true,'offense-mixed-pack',crisis end
    return false,nil,crisis
end
function M.helper_within(target_position,helpers,radius)
    if not target_position then return nil end
    radius=number(radius,M.config.helper_radius)
    for _,h in ipairs(helpers or {}) do
        if h.capable and h.position then
            local dx=h.position.x-target_position.x
            local dy=h.position.y-target_position.y
            local dz=h.position.z-target_position.z
            if dx*dx+dy*dy+dz*dz<=radius*radius then return true,h.unit end
        end
    end
    return false
end
function M.breed_text(f)
    local keys={}
    for name in pairs(f.by_breed or {}) do keys[#keys+1]=name end
    table.sort(keys)
    local out={}
    for _,name in ipairs(keys) do out[#out+1]=name..'='..tostring(f.by_breed[name]) end
    return table.concat(out,',')
end
function M.install(mod,deps)
    if mod._v45_policy_install39==M then return end
    mod._v45_policy=M
    local fallback_epoch=0
    local bound_core,bound_generation
    local function retire_provider39()
        local gate=mod._v47_fallback_gate
        if gate then gate:reset() end
        mod._v47_fallback_gate=nil
        mod._v47_fallback_prepared=nil
        mod._v47_f_prepared=nil
        mod._v45_pending_f=nil
        if bound_generation and VALID_F_REASON[mod._auto_f_last_reason] then
            mod._auto_f_request=false
            mod._auto_f_request_t=0
        end
        bound_core,bound_generation=nil,nil
        fallback_epoch=fallback_epoch+1
    end
    -- Do not manufacture a fallback gate from a partially initialized Core.
    -- The generation token changes only when the real Core script finishes.
    function mod._v47_bind_provider39()
        local owner=get_mod("SmartCombatCore")
        local generation=owner and type(owner._startup_provider39)=="function"
            and owner._startup_provider39()
        if owner and type(owner.is_enabled)=="function" and not owner:is_enabled() then generation=nil end
        if bound_core and (owner~=bound_core or generation~=bound_generation) then
            retire_provider39()
        end
        if not generation then return nil end
        if bound_generation~=generation then
            local gate=generation.api.new(function(event,p,detail)
                mod:info('SmartPetF47 %s id=%s ability=%s reason=%s charges_before=%s cost=%s debit=%s payment=%s terminal=%s detail=%s',
                    tostring(event),tostring(p.id),tostring(p.id_name),tostring(p.token and p.token.reason),tostring(p.before),
                    tostring(p.native_cost),tostring(p.observed_debit),tostring(p.payment),tostring(p.terminal),tostring(detail))
            end)
            assert(type(gate)=="table" and type(gate.reset)=="function", "SmartPet real discharge gate missing")
            mod._v47_fallback_gate=gate
            bound_core,bound_generation=owner,generation
            mod:info("SMARTPET_STARTUP39 discharge_provider=READY")
        end
        return owner,mod._v47_fallback_gate,generation.api,generation.clock
    end
    function mod._v45_discharge_forecast(...)
        local _,gate,api=mod._v47_bind_provider39()
        if not gate then return nil end
        return api.effect_forecast(...)
    end
    function mod._v47_release_provider39()
        retire_provider39()
    end
    function mod._v45_reset()
        fallback_epoch=fallback_epoch+1
        if mod._v47_fallback_gate then mod._v47_fallback_gate:reset() end
        mod._v47_fallback_prepared=nil
        mod._v47_f_prepared=nil
        mod._v45_pending_f=nil
        mod._v45_cast_id=0
        mod._v45_log_times={}
    end
    -- Retire a genuine stale gate left by a prior script generation, if any.
    retire_provider39()
    mod._v45_reset()
    function mod._v45_note(key,text,gap)
        local times=mod._v45_log_times or {};mod._v45_log_times=times
        local t=deps.now()
        if gap and t-(times[key] or -100)<gap then return end
        times[key]=t
        mod:info('SmartPet MELEE45 %s %s',tostring(key),tostring(text))
    end
    function mod._v45_forecast(ctx,radius,force)
        if force then mod._threat_tick(deps.game_now(),ctx,true) end
        local current={}
        local scan_t=mod._threat_last_scan_t
        for u,rec in pairs(mod._threat_cache or {}) do
            if HEALTH_ALIVE[u] and not controlled47(u) and scan_t and math.abs((rec.last_seen_t or -100)-scan_t)<0.00001 then
                current[u]=rec
            end
        end
        return M.forecast(current,deps.game_now(),radius)
    end
    function mod._v45_medicae_allowed(target)
        local ok,near,helper=pcall(function()
            if not target or not HEALTH_ALIVE[target] then return nil end
            local tp=mod._unit_root_position(target)
            if not tp or not Managers.player then return nil end
            local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
            local shared=core and (not core.is_enabled or core:is_enabled()) and core.smart_api
            local players
            if shared and shared.forecast_players52 then players=shared:forecast_players52()
            else players=Managers.player:players() end
            if type(players)~='table' then return nil end
            local near,helper=false,nil
            local radius2=M.config.helper_radius*M.config.helper_radius
            for _,p in pairs(players) do
                local u=p.player_unit
                if u and u~=target and HEALTH_ALIVE[u] then
                    local ud=ScriptUnit.has_extension(u,'unit_data_system')
                    local cs=ud and ud:read_component('character_state')
                    if not cs then return nil end -- cannot prove a nearby player is incapable
                    local capable=not deps.status.requires_allied_interaction_help(cs)
                        and not deps.status.is_ledge_hanging(cs)
                    local position=mod._unit_root_position(u)
                    if capable and not position then return nil end
                    -- Fresh position and native character state are mandatory;
                    -- only the live roster is shared. No temporary helper list.
                    if capable and position and not near then
                        local dx,dy,dz=position.x-tp.x,position.y-tp.y,position.z-tp.z
                        if dx*dx+dy*dy+dz*dz<=radius2 then near,helper=true,u end
                    end
                end
            end
            return near,helper
        end)
        if not ok or near==nil then
            mod._v45_note('MEDICAE_HOLD','unknown-helper-state',2)
            return false
        end
        if near then
            mod._v45_note('MEDICAE_HOLD','capable-ally-within-15m target='..tostring(target)..' helper='..tostring(helper),2)
            return false
        end
        return true
    end
    function mod._v45_flame_charge_allowed()
        local ok,allowed=pcall(function()
            local ctx=deps.ctx()
            local ae=ctx and ScriptUnit.has_extension(ctx.unit,'ability_system')
            return ae and M.skull_allowed(ae:remaining_ability_charges('grenade_ability'),false)
        end)
        if not ok or allowed~=true then
            mod._v45_note('PURGATOR_HOLD','shared-last-charge-reserved-for-ally-rescue',2)
            return false
        end
        return true
    end
    function mod._v45_fallback_allowed(reason,player_unit)
        -- Doctrine has the same physical F arbitration and its own native toggle.
        local stop=type(reason)=="string" and reason:sub(1,14)=="doctrine-stop:"
        if stop or type(reason)=="string" and reason:sub(1,9)=="doctrine:" then
            mod._auto_doctrine_staged=mod._auto_doctrine_prepare_input(player_unit,stop)
            return mod._auto_doctrine_staged~=nil
        end
        local _,gate,api,clock=mod._v47_bind_provider39()
        if not gate then return false end
        local now=deps.now()
        local useful=mod._v45_f_final_allowed(reason,player_unit)
        gate:observe(now,player_unit,clock,fallback_epoch,useful)
        if not useful then
            return false
        end
        local token={kind='routine',reason=reason}
        local stamp=gate:allow(now,token) and api.capture(player_unit,clock,fallback_epoch)
        if not stamp then return false end
        mod._v47_fallback_prepared={stamp=stamp,token=token}
        return true
    end
    function mod._v47_fallback_emitted(reason,service)
        if type(reason)=='string' and (reason:sub(1,9)=='doctrine:' or reason:sub(1,14)=='doctrine-stop:') then
            local stamp=mod._auto_doctrine_staged
            mod._auto_doctrine_staged=nil
            if stamp then mod._auto_doctrine_input_emitted(stamp,service) end
            return
        end
        local _,gate=mod._v47_bind_provider39()
        local p=mod._v47_fallback_prepared
        if p and gate then
            p.stamp.legacy_service=service
            local ticket=gate:emitted(deps.now(),p.stamp,p.token)
            mod._v47_f_note_emitted(p.stamp.unit,ticket)
        end
        mod._v47_fallback_prepared=nil
    end
    function mod._v47_f_fallback_input(now,unit,service,raw,cached,manual)
        local _,gate,_,clock=mod._v47_bind_provider39()
        if not gate then return end
        local pending=gate.pending
        local fallback=not mod._smartdefense_active()
        if pending and fallback and (manual or raw==true or cached==true
            and (not pending.legacy_service or pending.legacy_service~=service
                or pending.fixed~=clock:now("fixed"))) then
            gate:takeover(now,manual and "manual-handoff" or "unowned-F")
            fallback_epoch=fallback_epoch+1
        end
        gate:observe(now,fallback and unit or nil,clock,fallback_epoch)
    end
    function mod._v45_f_final_allowed(reason,player_unit)
        if not VALID_F_REASON[reason] then return false end
        local ok,allowed=pcall(function()
            local ctx=deps.ctx()
            if not ctx or ctx.unit~=player_unit then return false end
            if mod._heal_auto_stage or mod._flame_auto_stage or mod._order_cancel then return false end
            local ae=ScriptUnit.has_extension(ctx.unit,'ability_system')
            if not ae or not ae:can_use_ability('combat_ability') then return false end
            local name=ae:ability_name('combat_ability')
            if name~='cryptic_discharge' and name~='cryptic_discharge_base' then return false end
            local charges=ae:remaining_ability_charges('combat_ability')
            local spend=M.f_cost(charges)
            local radius=mod._v45_discharge_forecast(ctx.unit,name=='cryptic_discharge',spend)
            if type(radius)~="number" then return false end
            local f=mod._v45_forecast(ctx,radius,true)
            local summary=mod._threat_summary or {}
            local core=get_mod("SmartCombatCore")
            local dh=core and core.daemonhost_policy
            if not dh or dh.sleeping_near(ctx.unit,radius+1)
                or (summary.burster_distance or math.huge)<=radius then return false end
            local state=mod._auto_f_player_state(ctx)
            local critical=summary.critical
            local emergency=(reason=='committed-disabler' and critical and critical.committed
                and critical.target_me and critical.hard_disabler and (critical.distance or math.huge)<=radius)
                or M.emergency(state,summary)
            local full_offense=reason:find('offense-',1,true)==1 and M.capped_discharge(ae,ctx.unit,charges,summary)
            if not M.f_allowed(charges,emergency or full_offense) then
                mod._v45_note('F_HOLD','reserve-revalidated reason='..tostring(reason)..' charges='..tostring(charges),1)
                return false
            end
            if reason=='offense-horde' or reason=='offense-mixed-pack' or reason=='offense-aoe-crisis' then
                if not M.offense(f,state,summary) then return false end
                if state.is_dodging or state.is_sliding then return false end
            end
            if reason=='offense-boss' and (not summary.offense_boss or f.boss<1) then return false end
            if reason=='offense-elite-pack' and not (f.elite>=2 and f.near>=3 or f.elite>=1 and f.near>=6) then return false end
            -- All defensive reasons are revalidated too, not just their charge reserve.
            local vulnerable=reason=='reload-panic' and state.reloading or reason=='empty-mag-panic' and state.empty_clip
            if reason=='reload-panic' or reason=='empty-mag-panic' then
                if not vulnerable or f.pressure<4 or not (state.recent_damage or state.toughness<=0.65 or f.priority>=1) then return false end
            elseif reason=='defence-collapse' then
                if not state.recent_damage or state.toughness>0.25 or f.pressure<4 or f.priority<2 then return false end
            elseif reason=='emitter-ranged-crisis' then
                if f.ranged<4 or not (state.reloading or state.empty_clip or state.recent_damage or state.toughness<=0.55) then return false end
            elseif reason=='committed-disabler' then
                if not critical or not critical.committed or not critical.target_me or controlled47(critical.unit)
                    or (critical.distance or math.huge)>radius or (critical.tti or math.huge)>0.75
                    or tostring(critical.name):find('mutant',1,true) then return false end
            elseif reason=='captain-void-shield-exploit' then
                local captain=summary.captain_void_shield_exploit
                if not captain or not HEALTH_ALIVE[captain.unit] or (captain.distance or math.huge)>radius or spend<3 then return false end
            elseif type(reason)~='string' or reason:sub(1,8)~='offense-' then return false end
            if state.is_dodging or state.is_sliding then return false end
            local direct=summary.dodge_direct
            if direct and direct.committed then return false end
            mod._v47_f_prepared={t=deps.now(),unit=ctx.unit,reason=reason,charges=charges,spend=spend,
                reserve=charges-spend,forecast=f,emergency=emergency,ranged=state.ranged}
            return true
        end)
        if not ok then mod._v45_note('F_HOLD','final-validation-error',2) end
        return ok and allowed==true
    end
    function mod._v47_f_note_emitted(player_unit,ticket)
        local prepared=mod._v47_f_prepared
        if prepared and prepared.unit==player_unit and ticket and deps.now()-prepared.t<=0.25 then
            ticket.pet_forecast=prepared
        end
        mod._v47_f_prepared=nil
    end
    -- Actual action acceptance is observable locally. Server-only AoE hits are not:
    -- logs deliberately say forecast rather than claiming confirmed target damage.
    function mod._v47_f_note_accepted(ticket)
        local p=ticket.pet_forecast
        ticket.pet_forecast=nil
        if not p then return end
        mod._v45_cast_id=(mod._v45_cast_id or 0)+1
        local f=p.forecast
        mod._v45_note('F_ACCEPTED',string.format('id=%d reason=%s native_cost=%s charges_before=%s reserve_planned=%s held=%s crisis=%s forecast_sphere=%d engaged=%d visible_near=%d elite=%d special=%d boss=%d horde=%d breeds=[%s] actual_hits=server-only',
            mod._v45_cast_id,p.reason,tostring(ticket.native_cost),tostring(p.charges),tostring(p.reserve),
            p.ranged and 'ranged' or 'melee',tostring(p.emergency),f.candidates,f.engaged,f.near,f.elite,f.special,f.boss,f.horde,M.breed_text(f)))
    end
    mod:hook_safe('ActionCrypticDischarge','start',function(self,settings,t,_scale,params)
        local ctx=deps.ctx()
        if not ctx or self._player_unit~=ctx.unit or mod._smartdefense_active() then return end
        local _,gate,_,clock=mod._v47_bind_provider39()
        if not gate then return end
        local ticket=gate:ack(deps.now(),ctx.unit,clock,fallback_epoch,self,settings,t,params)
        if ticket then mod._v47_f_note_accepted(ticket) end
    end)
    mod:hook_safe('ActionCrypticDischarge','finish',function(self,reason,_data,t,_elapsed,settings)
        local ctx=deps.ctx()
        if ctx and self._player_unit==ctx.unit then
            local _,gate,_,clock=mod._v47_bind_provider39()
            if gate then gate:finish(ctx.unit,clock,fallback_epoch,self,settings,t,reason) end
        end
    end)
    mod._v45_policy_install39=M
    if not mod._v47_bind_provider39() then
        mod:warning("SMARTPET_STARTUP39 discharge_provider=DEFERRED")
    end
    mod._v45_note('BUILD','package=4.5.47 F-gate=ack+current-reason F-reserve=1 skull-reserve=1 medicae-helper-radius=15m')
end
return M
