-- Core owns the native report lifecycle. IO contributes its measurement before
-- the native enqueue, and keeps its standalone hooks when Core is unavailable.
local M={VERSION=44}
local function reject_write()
    error('attack reports are read-only',2)
end
local function report_view(e,direction,position)
    local index=e
    if direction~=nil or position~=nil then
        index=function(_,key)
            if key=='direction' then return direction end
            if key=='position' then return position end
            return e[key]
        end
    end
    return setmetatable({},{__index=index,__newindex=reject_write,__metatable=false})
end
local function processed_view(e,shot_id)
    return setmetatable({},{
        __index=function(_,key)
            if key=='phase' then return 'NATIVE_REPORT_PROCESSED' end
            if key=='shot_id' then return shot_id end
            return e[key]
        end,
        __newindex=reject_write,__metatable=false,
    })
end
local direct={arc_rifle_p1_m1_damage=true,arc_rifle_p1_m1_damage_braced=true}
local chain={arc_rifle_arc_chain_lightning_link_damage=true,arc_rifle_arc_chain_lightning_link_damage_brace=true}
local dots={bleeding=true,burning=true,phosphor_burning=true,warpfire=true,toxin_variant_1=true,toxin_variant_2=true,toxin_variant_3=true}
local outcome_by_result={
    damaged='DAMAGE_REPORTED',died='KILL_REPORTED',dodged='TARGET_DODGED',
    blocked='BLOCKED',shield_blocked='BLOCKED',shield_absorbed='ABSORBED',
    toughness_absorbed='ABSORBED',toughness_absorbed_melee='ABSORBED',
    toughness_broken='TOUGHNESS_BROKEN',knock_down='KNOCK_DOWN',friendly_fire='FRIENDLY_FIRE',
}
local function finite(x) return type(x)=='number' and x==x and x>-math.huge and x<math.huge end
local function enabled(m) return m and type(m.is_enabled)=='function' and m:is_enabled()==true end
local function mod_of(n) return type(get_mod)=='function' and get_mod(n) or nil end
local function enemy(target)
    local ext=target and ScriptUnit and ScriptUnit.has_extension and ScriptUnit.has_extension(target,'unit_data_system')
    local breed=ext and ext.breed and ext:breed()
    return breed and breed.breed_type=='minion' or false
end
function M.classify(profile,kind,blitz)
    if type(profile)~='string' or profile=='' or profile=='unknown' then return 'unknown' end
    if direct[profile] then return 'arc_direct' end
    if chain[profile] then return 'arc_chain' end
    if dots[profile] then return 'dot' end
    local b=blitz and blitz[profile]
    if b=='servo_skull' or b=='companion' or kind=='companion_dog' then return 'companion_profile' end
    if b then return 'ability' end
    if kind=='melee' then return 'melee_candidate' end
    if kind=='ranged' or kind=='projectile' or kind=='bullet' or kind=='pellet' then return 'ranged_candidate' end
    if kind=='explosion' then return 'explosion' end
    return 'other'
end
function M.new(core,blitz,opts)
    opts=opts or {};local now=opts.now or function() return Managers and Managers.time and Managers.time:time('main') or 0 end
    local get=opts.get_mod or mod_of;local is_enemy=opts.is_enemy or enemy
    local seq,generation=0,0;local bins,stats,ring,head={},{},{},0
    local personal,incidents,incoming={},{},{}
    local bus=opts.bus
    local pending,pending_shots=setmetatable({},{__mode='k'}),setmetatable({},{__mode='k'})
    local add_registered,process_registered=false,false
    local api={}
    local function inc(k) stats[k]=(stats[k] or 0)+1 end
    local function consume(label,fn,...)
        if type(fn)~='function' then return nil end
        local ok,a,b,c=pcall(fn,...)
        if not ok then
            inc('errors_'..label)
            if stats['errors_'..label]==1 and core.warning then
                pcall(core.warning,core,'SMARTDAMAGE44 consumer=%s error=%s',label,tostring(a))
            end
            return nil
        end
        return a,b,c
    end
    function api:io_active()
        local io=get('information_overload')
        return enabled(io) and io._smart_damage44_adapter~=nil
    end
    function api:owns_reports()
        return add_registered and enabled(core)
    end
    function api:owns_processed()
        return process_registered and enabled(core)
    end
    function api:subscribe(owner,callback)
        return bus and bus:subscribe_sync(owner,'attack_added',callback)
    end
    function api:subscribe_processed(owner,callback)
        return bus and bus:subscribe_sync(owner,'attack_processed',callback)
    end
    function api:clear_pending()
        pending=setmetatable({},{__mode='k'})
        pending_shots=setmetatable({},{__mode='k'})
    end
    function api:reset()
        self:clear_pending()
        generation=generation+1;bins={};stats={};ring={};head=0;personal={};incidents={};incoming={}
    end
    local function observe(channel,profile,target,attacker,weak,damage,result,kind,eff,crit,measurement,owner,record,direction,position,shot_witness,profiles,manager_is_server)
        if core.smart_api and core.smart_api.invalidate_forecast then
            consume('invalidate',core.smart_api.invalidate_forecast,core.smart_api,target)
        end
        -- No native event UUID: a new serial is allocated per real add callback,
        -- not per profile/target/damage tuple. Two identical real hits stay distinct.
        seq=seq+1;inc('native_add');inc(channel=='IO' and 'io_add' or 'fallback_add')
        local name=type(profile)=='table' and profile.name or nil
        local reported=finite(damage) and damage>0
        local positive=reported and (result=='damaged' or result=='died')
        local m=type(measurement)=='table' and measurement or nil
        local target_enemy=m and m.enemy==true or not m and is_enemy(target)==true
        local local_hit=owner~=nil and attacker==owner
        local source=M.classify(name,kind,profiles or blitz)
        local useful,overkill,quality
        if m and reported and m.unknown==0 and m.total==damage and finite(m.useful) and finite(m.overkill)
            and m.useful>=0 and m.overkill>=0 and math.abs(m.useful+m.overkill-damage)<=math.max(.0001,damage*1e-8) then
            useful,overkill,quality=m.useful,m.overkill,m.quality or 'io_health_cache'
        end
        local outcome=outcome_by_result[result] or 'UNKNOWN'
        if outcome=='DAMAGE_REPORTED' and damage==0 then outcome='ZERO_REPORTED_DAMAGE' end
        local e={id=seq,generation=generation,t=now(),profile=name or 'unknown',profile_ref=profile,
            victim=target,attacker=attacker,owner=owner,enemy=target_enemy,positive=positive,
            local_hit=local_hit,source=source,damage=damage,result=result,attack_type=kind,
            outcome=outcome,phase='NATIVE_REPORT_ADDED',report_quality='observed',
            weakspot=weak,critical=crit,efficiency=eff,useful=useful,overkill=overkill,
            armor=m and m.armor,shield=m and m.shield==true,health_before=m and m.health_before,
            hp_quality=useful~=nil and 'estimated' or 'unknown',hp_reason=quality or (channel=='IO' and 'io_measurement_unknown' or 'io_unavailable'),
            channel=channel,origin='UNKNOWN',
            report_manager_role143=manager_is_server==true and 'HOST_MANAGER'
                or manager_is_server==false and 'CLIENT_MANAGER' or 'UNKNOWN'}
        if channel=='IO' and m and m.personal==true and reported then
            personal.reports=(personal.reports or 0)+1;personal.reported=(personal.reported or 0)+damage
            if useful~=nil then personal.useful=(personal.useful or 0)+useful;personal.overkill=(personal.overkill or 0)+overkill
            else personal.unknown=(personal.unknown or 0)+damage end
            if e.shield then personal.shield_reported=(personal.shield_reported or 0)+damage end
            if not target_enemy then personal.unresolved_target_reports=(personal.unresolved_target_reports or 0)+1 end
        end
        if owner and target==owner and not local_hit and reported then
            if positive then
                if core._sd_burster_event17 and attacker then
                    core._sd_burster_event17(attacker,"BURSTER_INCOMING_DAMAGE",channel,damage)
                end
                core._incoming17={owner=owner,attacker=attacker,t=e.t,epoch=core._intent_epoch,source=channel}
                core._force_scan=true
            end
            incoming.reports=(incoming.reports or 0)+1;incoming.reported=(incoming.reported or 0)+damage
        end
        if local_hit and target_enemy and reported then
            local b=bins[source];if not b then b={reports=0,reported=0,useful=0,overkill=0,unknown=0,shield_reported=0};bins[source]=b end
            b.reports=b.reports+1;b.reported=b.reported+damage
            if useful~=nil then b.useful=b.useful+useful;b.overkill=b.overkill+overkill else b.unknown=b.unknown+damage end
            if e.shield then b.shield_reported=b.shield_reported+damage end
            inc('local_enemy_damage')
        end
        -- Only exact observed melee action/profile proof may resolve the legacy
        -- automatic melee learner. Raw profile names alone do not prove AUTO.
        local learn=core.smart_learning
        if local_hit and target_enemy and positive and source=='melee_candidate' and enabled(get('SmartMelee')) then
            local recorder=core._sms and core._sms.record_melee_report
            local matched,intent,origin=consume('melee',recorder,target,attacker,weak,damage,kind,e)
            if matched==true and type(intent)=='table' then
                e.origin=origin=='AUTO_CLIENT_RPC_CORRELATED' and origin or 'AUTO_NATIVE_SWEEP_CORRELATED';e.action_id=intent.event_id
                e.decision_id=intent.decision_id22 or intent.decision_id or intent.decision_id21
                e.action_name=intent.action;e.primary=intent.target==target;e.intent=intent;inc('melee_correlated')
                if origin=='AUTO_CLIENT_RPC_CORRELATED' then inc('melee_correlated_client') end
                local b=bins[source];b.auto_reports=(b.auto_reports or 0)+1;b.auto_reported=(b.auto_reported or 0)+damage
                if useful~=nil then b.auto_useful=(b.auto_useful or 0)+useful;b.auto_overkill=(b.auto_overkill or 0)+overkill
                else b.auto_unknown=(b.auto_unknown or 0)+damage end
            elseif origin=='MANUAL' then
                e.origin='MANUAL';inc('melee_manual')
            end
        end
        if learn and (target_enemy or owner and target==owner) then
            consume('learning',learn.attack_report,target,attacker,weak,damage,result,kind,owner,e)
        end
        e.intent=nil
        if local_hit and target_enemy and positive then
            consume('ability',core._sa_effect73_report,e.profile,target,attacker,damage,result,e)
        end
        if target_enemy and positive then
            local pet=get('SmartPetCommander')
            if enabled(pet) then consume('pet',pet._smart_damage44_consume,e) end
        end
        local weapon_consumer=core._smart_damage44_weapon_consume
        if type(weapon_consumer)=='function' and enabled(get('SmartWeaponReports')) then consume('weapon',weapon_consumer,e) end
        if bus then
            if record and process_registered and bus:has_sync('attack_processed') then
                -- Indexed by the engine's bounded ring without retaining its
                -- temporary vectors or passing the mutable slot to consumers.
                pending[record]=e
                pending_shots[record]=shot_witness
            end
            bus:emit_sync('attack_added',report_view,e,direction,position)
        end
        if local_hit and target_enemy and positive then
            -- Bounded scalar diagnostic tail only; no target/attacker references exported.
            head=head%128+1;ring[head]={id=e.id,generation=e.generation,t=e.t,profile=e.profile,source=e.source,origin=e.origin,
                action_id=e.action_id,decision_id=e.decision_id,reported=e.damage,useful=e.useful,overkill=e.overkill,quality=e.hp_reason,armor=e.armor}
        end
        return e
    end
    local function adapter()
        local io=get('information_overload')
        return enabled(io) and io._smart_damage44_adapter or nil
    end
    local function local_owner()
        if core.smart_api and core.smart_api.forecast_local_player then
            local player=core.smart_api:forecast_local_player()
            return player and player.player_unit or nil
        end
        local player_manager=Managers and Managers.player
        local player=player_manager and player_manager.local_player_safe and player_manager:local_player_safe(1)
        return player and player.player_unit or nil
    end
    local function matches(slot,profile,target,attacker,damage,result,kind)
        return slot and slot.damage_profile==profile and slot.attacked_unit==target
            and slot.attacking_unit==attacker and slot.damage==damage
            and slot.attack_result==result and slot.attack_type==kind
    end
    local function after_native_add(manager,profile,target,attacker,direction,position,weak,damage,result,kind,eff,crit,observer,measurement,write_index,slot,shot_witness,epoch,...)
        if epoch==generation and enabled(core) then
            if manager._write_index==write_index or not matches(slot,profile,target,attacker,damage,result,kind) then slot=nil end
            local owner=consume('owner',observer and observer.owner or local_owner)
            consume('observe',observe,observer and 'IO' or 'NATIVE_FALLBACK',
                profile,target,attacker,weak,damage,result,kind,eff,crit,measurement,owner,slot,direction,position,
                shot_witness,observer and observer.profiles,manager._is_server)
        end
        if observer then
            consume('io_after',observer.after,manager,profile,target,attacker,weak,damage,result,kind,measurement)
        end
        return ...
    end
    function api:install_hooks()
        if not add_registered then
            add_registered=core:hook('AttackReportManager','add_attack_result',function(func,manager,profile,target,attacker,direction,position,weak,damage,result,kind,eff,crit,...)
                if not enabled(core) then
                    return func(manager,profile,target,attacker,direction,position,weak,damage,result,kind,eff,crit,...)
                end
                local observer=adapter()
                local measurement
                if observer then
                    measurement=consume('io_before',observer.before,profile,target,attacker,weak,damage,result,kind,eff,crit)
                end
                local write_index=manager._write_index
                local slot=manager._ring_buffer and manager._ring_buffer[write_index]
                local shot_witness=consume('shot_witness',core._smart_damage44_shot_witness,attacker,target,profile,kind)
                local epoch=generation
                return after_native_add(manager,profile,target,attacker,direction,position,weak,damage,result,kind,eff,crit,
                    observer,measurement,write_index,slot,shot_witness,epoch,
                    func(manager,profile,target,attacker,direction,position,weak,damage,result,kind,eff,crit,...))
            end)~=false
        end
        if not process_registered then
            process_registered=core:hook_safe('AttackReportManager','_process_attack_result',function(_,slot)
                if not enabled(core) or not slot then return end
                local e=pending[slot]
                local witness=pending_shots[slot]
                pending[slot]=nil
                pending_shots[slot]=nil
                if e and matches(slot,e.profile_ref,e.victim,e.attacker,e.damage,e.result,e.attack_type) then
                    local shot_id
                    if witness and witness.confirmed and witness.damage==e.damage and witness.result==e.result then
                        shot_id=witness.id
                    elseif witness and witness.client_rpc143 and witness.confirmed then
                        -- Server damage may differ from the local prediction.
                        shot_id=witness.id;e.shot_provenance143='CLIENT_RPC_AFTER_EXACT_LOCAL_HIT'
                        inc('ranged_client_rpc')
                    end
                    bus:emit_sync('attack_processed',processed_view,e,shot_id)
                elseif e then
                    inc('slot_mismatch')
                end
                local observer=adapter()
                if observer then consume('io_processed',observer.processed,slot) end
            end)~=false
        end
    end
    -- IO calls this only at the already deduplicated personal state transition.
    -- An observed incapacity is not proof a particular defensive action failed.
    function api:incident(event)
        if event~='mutant_charged' and event~='dog_pounced' and event~='trapper_netted' and event~='knocked_down' and event~='died' then return end
        incidents[event]=(incidents[event] or 0)+1
    end
    function api:summary()
        local tail={};local n=#ring;for i=1,n do local k=(head-n+i-1)%128+1;tail[i]=ring[k] end
        return {schema=44,source='IO.team_damage.Compact.hit',generation=generation,last_serial=seq,counters=stats,by_source=bins,io_personal=personal,incidents=incidents,incoming=incoming,tail=tail,
            semantics='Client IO health-cache estimates; unknown remains unknown; no server causal proof'}
    end
    function api:diagnostics()
        local copy={}
        for k,v in pairs(stats) do copy[k]=v end
        return copy
    end
    return api
end
function M.install(core)
    if not core.smart_damage44 then
        local base='SmartCombatCore/scripts/mods/SmartCombatCore/'
        core._smart_shared_events=core._smart_shared_events or core:io_dofile(base..'SmartCombatEventBus').new()
        core.smart_damage44=M.new(core,nil,{bus=core._smart_shared_events})
    end
    core.smart_damage44:install_hooks()
    return core.smart_damage44
end
return M
