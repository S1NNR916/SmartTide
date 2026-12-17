-- HOTFIX13: one Core-owned native evidence pipeline, independent of any HUD.
-- Observes original functions exactly once, preserves args/returns and errors.
-- No shooting rotations, RNG, damage, cadence, ammo or RPCs are modified.
local M={}
local unpack=unpack or table.unpack
local function pack(...) return {n=select('#',...),...} end
local function finite(n) return type(n)=='number' and n==n and n~=math.huge and n~=-math.huge end
-- R6: shared `_shoot` functions go through the Core hook multiplexer so
-- SmartAbilities settlement hooks under the same DMF identity cannot replace
-- this observer (DMF keeps one hook per mod and function).
local function mux_hook146(core,class,method,key,fn)
    if type(core._smart_hook_mux146)=='function' then return core._smart_hook_mux146('hook',class,method,key,fn) end
    return core:hook(class,method,fn)
end
function M.install(core,model,aim)
    if not model or not aim or type(aim._native_shot_context13)~='function' then return false end
    if core._smart_native_shots13 then
        local rebind=core._smart_native_shots13.rebind
        if type(rebind)=='function' then rebind(model,aim) end
        return true
    end
    local HitScan=require('scripts/utilities/attack/hit_scan')
    local RangedAction=require('scripts/utilities/action/ranged_action')
    local active=nil
    local report_scope=nil
    local generation=0
    local shells=setmetatable({},{__mode='k'})
    local stats={errors=0,resim_skips=0,remote_skips=0}
    -- REV2 8.1: on a client the server's report arrives later through
    -- rpc_add_attack_result (native Attack.execute adds reports only on the
    -- server). Keep a bounded list of exact local hits for that pairing.
    -- Attribution only; no shot, cadence or decision depends on it.
    local client_hits,CLIENT_TTL,CLIENT_MAX={},1.5,32
    local function main_now()
        local tm=Managers and Managers.time
        local ok,t=pcall(function() return tm and tm:time('main') end)
        return ok and finite(t) and t or nil
    end
    local function is_client()
        local session=Managers and Managers.state and Managers.state.game_session
        if not session or type(session.is_server)~='function' then return false end
        local ok,server=pcall(session.is_server,session)
        return ok and server==false
    end
    local function safe(fn,...)
        local out=pack(pcall(fn,...))
        if not out[1] then
            stats.errors=stats.errors+1
            if stats.errors<=3 then core:warning('SMARTHIT13 observation skipped: %s',tostring(out[2])) end
            return nil
        end
        return unpack(out,2,out.n)
    end
    local function local_action(action)
        if not action or action._is_local_unit~=true or not action._player_unit then stats.remote_skips=stats.remote_skips+1;return false end
        local p=action._player
        if p and (p.remote==true or type(p.is_human_controlled)=='function' and not safe(p.is_human_controlled,p)) then return false end
        local ude=action._unit_data_extension
        if ude then
            local resim=ude.is_resimulating
            if type(resim)=='function' then resim=safe(resim,ude) end
            if resim~=false then stats.resim_skips=stats.resim_skips+1;return false end
        else return false end
        return true
    end
    local function decode6(class,action,...)
        local compat=get_mod('DT13Compat')
        if compat and type(compat.shot_arguments6)=='function' then return safe(compat.shot_arguments6,class,action,...) end
    end
    local function start(action,kind,shot)
        if not shot then return nil end
        local c,m=safe(aim._native_shot_context13,action,kind,shot.config,shot.charge)
        if not c or not m then return nil end
        return safe(model.begin,c,m)
    end
    local function alive(unit)
        if not unit then return false end
        local h=rawget(_G,'HEALTH_ALIVE');local a=rawget(_G,'ALIVE')
        if a and a[unit]==false or h and h[unit]==false then return false end
        if a and a[unit]==true or h and h[unit]==true then return true end
        local u=rawget(_G,'Unit')
        if u and type(u.alive)=='function' then return safe(u.alive,unit)==true end
        return nil
    end
    core:hook(HitScan,'process_hits',function(func,...)
        if not active or active.kind~='hitscan' or active.generation~=generation then return func(...) end
        local args=pack(...)
        local a=active
        local ours=a and a.kind=='hitscan' and args[4]==a.p.owner
        local previous_trace=ours and a.in_trace
        if ours then a.in_trace=true;stats.hs_trace_ours_r4=(stats.hs_trace_ours_r4 or 0)+1
        else stats.hs_trace_other_r4=(stats.hs_trace_other_r4 or 0)+1 end
        local r=pack(pcall(func,unpack(args,1,args.n)))
        if ours then
            a.in_trace=previous_trace
            if r[1] then a.traces=a.traces+1 else a.failed=true end
        end
        if not r[1] then error(r[2],0) end
        return unpack(r,2,r.n)
    end)
    core:hook(RangedAction,'execute_attack',function(func,...)
        if not active or not active.in_trace then return func(...) end
        local args=pack(...)
        local a=active
        local ours=a.generation==generation and args[2]==a.p.owner
        local previous=report_scope
        local scope=ours and {id=a.p.id,owner=args[2],target=args[3],profile=args[10],generation=generation} or nil
        report_scope=scope
        local r=pack(pcall(func,unpack(args,1,args.n)))
        report_scope=previous and previous.generation==generation and previous or nil
        if not r[1] then error(r[2],0) end
        if ours and a.generation==generation then
            local witness=scope.witness
            if witness and not scope.ambiguous then
                witness.confirmed=true
                witness.damage=r[2]
                witness.result=r[3]
            end
            local profile=args[10]
            stats.hs_exec_ours_r4=(stats.hs_exec_ours_r4 or 0)+1
            local now=type(profile)=='table' and args[3] and is_client() and main_now()
            if not now then stats.hs_client_skip_r4=(stats.hs_client_skip_r4 or 0)+1 end
            if now then
                if #client_hits>=CLIENT_MAX then table.remove(client_hits,1) end
                client_hits[#client_hits+1]={id=a.p.id,owner=args[2],target=args[3],name=profile.name,t=now,generation=generation}
            end
            safe(model.contact,a.p,args[3],args[9],r[3],r[2],r[5],args[17],r[4],
                type(profile)=='table' and profile.name or nil,args[1],args[13])
        end
        return unpack(r,2,r.n)
    end)
    mux_hook146(core,'ActionShootHitScan','_shoot','native_shots13',function(func,action,...)
        local shot=local_action(action) and decode6('ActionShootHitScan',action,...)
        local p=start(action,'hitscan',shot)
        -- R4 live log: ranged auto attribution stayed 0 with no unpaired
        -- reports. Count each stage so the next log names the missing step.
        stats.hs_calls_r4=(stats.hs_calls_r4 or 0)+1
        if shot then stats.hs_decoded_r4=(stats.hs_decoded_r4 or 0)+1 end
        if not p then return func(action,...) end
        stats.hs_started_r4=(stats.hs_started_r4 or 0)+1
        local previous=active
        local a={p=p,kind='hitscan',traces=0,generation=generation};active=a
        local r=pack(pcall(func,action,...))
        active=previous and previous.generation==generation and previous or nil
        if a.generation==generation then
            if r[1] then safe(model.started146,p,'hitscan_native_shoot')
            else safe(model.cancel146,p,'hitscan_native_exception') end
            safe(model.complete,p,{native_complete=r[1] and a.traces==1 and not a.failed,
                unknown=not r[1],target_invalid=alive(p.target)~=true})
        end
        if not r[1] then error(r[2],0) end
        return unpack(r,2,r.n)
    end)
    mux_hook146(core,'ActionShootPellets','_shoot','native_shots13',function(func,action,...)
        local comp=action and action._action_shoot_pellets_component
        local shot=local_action(action) and decode6('ActionShootPellets',action,...)
        if not shot then
            local old=action and shells[action]
            if old then safe(model.complete,old,{native_complete=false,unknown=true});shells[action]=nil end
            return func(action,...)
        end
        if comp and comp.num_pellets_fired==0 then
            -- Start once for the whole shell. Mid-shell hot reloads stay UNKNOWN.
            shells[action]=start(action,'pellet_shell',shot)
        end
        local r=pack(pcall(func,action,...))
        local p=shells[action]
        if p then
            if r[1] then safe(model.started146,p,'pellet_native_shoot')
            else safe(model.cancel146,p,'pellet_native_exception');shells[action]=nil end
        end
        if not r[1] then error(r[2],0) end
        return unpack(r,2,r.n)
    end)
    core:hook('ActionShootPellets','_process_hits',function(func,action,...)
        local p=shells[action]
        if not p or not local_action(action) then return func(action,...) end
        local args=pack(...);local previous=active
        local compat=get_mod('DT13Compat')
        local config=compat and type(compat.pellet_completion6)=='function'
            and safe(compat.pellet_completion6,action,unpack(args,1,args.n))
        if not config then
            shells[action]=nil;safe(model.complete,p,{native_complete=false,unknown=true})
            return func(action,...)
        end
        local shot_generation=generation
        safe(model.started146,p,'native_pellet_process_hits')
        active={p=p,kind='pellet_shell',in_trace=true,generation=generation}
        local r=pack(pcall(func,action,unpack(args,1,args.n)))
        active=previous and previous.generation==generation and previous or nil;shells[action]=nil
        -- Native maps have not yet been cleared by _shoot. They are observations
        -- of the completed shell, not one independent success per pellet.
        local count=action._num_hits_per_unit and action._num_hits_per_unit[p.target]
        local special=action._inventory_slot_component and action._inventory_slot_component.special_active
        local template=config and ((special and config.shotshell_special) or config.shotshell)
        -- num_pellets_fired is advanced by another native update, AFTER _shoot.
        -- Use the exact native template count at completed _process_hits.
        local total=template and template.num_pellets
        local coverage=finite(count) and finite(total) and total>0 and math.min(1,count/total) or nil
        if shot_generation==generation then
            if r[1] then safe(model.pellets146,p,action._num_hits_per_unit,total) end
            safe(model.complete,p,{native_complete=r[1],unknown=not r[1],coverage=coverage,target_invalid=alive(p.target)~=true})
        end
        if not r[1] then error(r[2],0) end
        return unpack(r,2,r.n)
    end)
    core:hook_safe('ActionShootPellets','server_correction_occurred',function(action)
        local p=shells[action]
        if p then
            safe(model.complete,p,{native_complete=false,unknown=true})
            shells[action]=nil
        end
    end)
    mux_hook146(core,'ActionShootProjectile','_shoot','native_shots13',function(func,action,...)
        local shot=local_action(action) and decode6('ActionShootProjectile',action,...)
        local p=start(action,'projectile',shot)
        if not p then return func(action,...) end
        local shot_generation=generation
        local r=pack(pcall(func,action,...))
        if p and shot_generation==generation then
            if r[1] then safe(model.started146,p,'projectile_native_launch')
            else safe(model.cancel146,p,'projectile_native_exception') end
            safe(model.complete,p,{native_complete=false,unknown=true})
        end
        if not r[1] then error(r[2],0) end
        return unpack(r,2,r.n)
    end)
    core._smart_damage44_shot_witness=function(attacker,target,profile,kind)
        local scope=report_scope
        if scope and scope.generation==generation and kind=='ranged'
            and scope.owner==attacker and scope.target==target and scope.profile==profile then
            -- Only a unique report inside the direct native call is eligible.
            -- The witness is confirmed with the native result on call return.
            if scope.witness then
                scope.ambiguous=true
                return nil
            end
            scope.witness={id=scope.id}
            return scope.witness
        end
        if scope or kind~='ranged' or type(profile)~='table' or not target then return nil end
        -- Client report via RPC: oldest unused exact local hit on the same
        -- victim with the same damage profile name inside a short window.
        local now=#client_hits>0 and main_now()
        if not now then return nil end
        local keep,found={},nil
        for i=1,#client_hits do
            local h=client_hits[i]
            local age=now-h.t
            if not h.used and h.generation==generation and age<=CLIENT_TTL then
                keep[#keep+1]=h
                if not found and age>=0 and h.owner==attacker and h.target==target and h.name==profile.name then found=h end
            end
        end
        client_hits=keep
        if not found then stats.client_unpaired143=(stats.client_unpaired143 or 0)+1;return nil end
        found.used=true
        stats.client_paired143=(stats.client_paired143 or 0)+1
        return {id=found.id,confirmed=true,client_rpc143=true}
    end
    local function on_processed(e)
        if not aim:is_enabled() then return end
        local special=e.attack_type=='explosion' and e.profile=='nurgle_head_parasite_nurgle_explosion_2026'
        if not special and (not e.local_hit or e.attack_type~='ranged' or e.source=='ability' or e.source=='companion_profile' or e.source=='dot' or e.source=='arc_chain') then return end
        local data={attacker=e.attacker,victim=e.victim,attack_type=e.attack_type,profile=e.profile,
            result=e.result,damage=e.damage,weakspot=e.weakspot,critical=e.critical,efficiency=e.efficiency,
            report_id=e.id,shot_id=e.shot_id,useful=e.useful,overkill=e.overkill,damage_quality=e.hp_reason}
        if e.attack_type=='explosion' then safe(model.explosion_report146,data)
        else safe(model.report,data) end
    end
    core.smart_damage44:subscribe_processed('SmartCombatCore',on_processed)
    local function reset()
        generation=generation+1;active=nil;report_scope=nil;shells=setmetatable({},{__mode='k'});client_hits={}
    end
    core._smart_native_shots13={stats=stats,reset=reset,rebind=function(current_model,current_aim)
        if model~=current_model or aim~=current_aim then
            reset();model=current_model;aim=current_aim
        end
    end}
    core:info('SMARTHIT13 native evidence: shot/complete-trace/direct-zone + separate server reports; HUD untouched')
    return true
end
return M
