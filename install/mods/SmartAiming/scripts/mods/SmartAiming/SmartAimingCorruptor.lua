-- HOTFIX15. Native Corruptor objective adapter. No health, AI, ammo or RPC writes.
-- The shared environment is intentionally captured rather than copied.
return function(shared)
    local mod=shared.mod
    local Policy=mod:io_dofile("SmartAiming/scripts/mods/SmartAiming/SmartCorruptorPolicy")
    local G={state=Policy.new(),units={},stats={registered=0,shots=0,errors=0,blocked=0},next_discovery=0}
    mod._growth15=G
    local corruptor_settings=require("scripts/settings/corruptor/corruptor_settings")
    local emerge_seconds=tonumber(corruptor_settings.emerge_done_timing)
    local unpack=unpack or table.unpack
    local function pack(...) return {n=select('#',...),...} end
    local function safe(f,...)
        if type(f)~="function" then return nil end
        local ok,v=pcall(f,...);if ok then return v end;return nil
    end
    local function ext(u,n) return u and safe(ScriptUnit.has_extension,u,n) end
    local function method(o,n,...) return o and safe(o[n],o,...) end
    local function system(n)
        local m=Managers.state and Managers.state.extension
        return method(m,"system",n)
    end
    local function alive(u) return u~=nil and safe(Unit.alive,u)==true end
    local function breed(u)
        local b=method(ext(u,"unit_data_system"),"breed")
        return b and b.name
    end
    local function objective_key(u)
        local e=ext(u,"mission_objective_target_system")
        local n,g=method(e,"objective_name"),method(e,"objective_group_id")
        if type(n)=="string" and n~="default" and g~=nil then return n..":"..tostring(g) end
    end
    function G:enabled()
        return mod:is_enabled() and shared._safe_setting("corrupted_growths",true)==true
    end
    function G:register(u,name)
        if name~="corruptor_body" and name~="corruptor_pustule" then return end
        if not self.units[u] then self.stats.registered=self.stats.registered+1 end
        self.units[u]=self.units[u] or {name=name}
    end
    function G:reset(reason)
        Policy.release(self.state,reason)
        self.units={};self.next_discovery=0;self.cursor=nil
    end
    function G:release(reason) Policy.release(self.state,reason) end
    function G:discover(t)
        if t<self.next_discovery then return end
        self.next_discovery=t+1
        self:valid_group() -- observe completed/despawned root before removing registry entries
        for u in pairs(self.units) do if not alive(u) then self.units[u]=nil end end
        local cs=system("corruptor_system")
        for u in pairs(cs and cs._unit_to_extension_map or {}) do self:register(u,"corruptor_body") end
        local arms=system("corruptor_arm_system")
        for _,e in pairs(arms and arms._unit_to_extension_map or {}) do
            -- Authoritative when hosting; clients use exact native bulb positions below.
            for _,u in pairs(e._target_units or {}) do if alive(u) then self:register(u,"corruptor_pustule") end end
        end
        -- Bounded recovery for already spawned props on mod hot reload/join.
        -- Normal discovery is the native setup hook, not a per-frame world scan.
        local uds=system("unit_data_system")
        local map=uds and uds._unit_to_extension_map
        if type(map)=="table" then
            for _=1,256 do
                local ok,u,e=pcall(next,map,self.cursor)
                if not ok then self.cursor=nil;break end
                self.cursor=u;if not u then break end
                local b=method(e,"breed")
                if b then self:register(u,b.name) end
            end
        end
    end
    function G:group(u)
        local r=self.units[u];if not r then return u end
        if r.group then return r.group end
        local direct=objective_key(u)
        if direct then r.group=direct;return direct end
        if r.name~="corruptor_pustule" then return u end
        local p=safe(Unit.world_position,u,1)
        local arms=system("corruptor_arm_system")
        local found,ambiguous
        for arm,e in pairs(arms and arms._unit_to_extension_map or {}) do
            if alive(arm) then
                local key=objective_key(arm)
                if key then
                    local match=false
                    for _,v in pairs(e._target_units or {}) do if v==u then match=true;break end end
                    if not match and p then
                        for i=1,3 do
                            local node=safe(Unit.node,arm,string.format("j_bulb_%02d",i))
                            local q=node and safe(Unit.world_position,arm,node)
                            if q and Vector3.length_squared(p-q)<=0.36 then match=true;break end
                        end
                    end
                    if match then
                        if found and found~=key then ambiguous=true else found=key end
                    end
                end
            end
        end
        if found and not ambiguous then r.group=found;return found end
        -- Unknown linkage: one unit only. Never merge two Corruptors by proximity.
        return u
    end
    function G:damageable(u)
        if not self:enabled() or not alive(u) then return false end
        local r=self.units[u]
        if not r then self:register(u,breed(u));r=self.units[u] end
        if not r then return false end
        local h=ext(u,"health_system")
        if method(h,"is_alive")~=true or method(h,"is_invulnerable")~=false then return false end
        if r.name=="corruptor_body" then
            local c=ext(u,"corruptor_system")
            -- _current_state is server-only; these eye flags are explicitly RPC replicated.
            if not c or c._eye_is_active~=true or c._eye_is_hidden==true then return false end
            -- PropHealthExtension invulnerability is not replicated to clients.
            -- The eye-active RPC starts exposure BEFORE the native emerge delay.
            -- On late discovery wait a full native interval instead of guessing its age.
            if c._is_server~=true then
                if not emerge_seconds or emerge_seconds<=0 then return false end
                local t=shared._now()
                r.eye_since=r.eye_since or t
                if t-r.eye_since<emerge_seconds then return false end
            end
        end
        return true
    end
    function G:point(u)
        local r=self.units[u];if not r then return nil end
        local actor_name=r.name=="corruptor_body" and "c_eye" or "c_destructible"
        local id=safe(Unit.find_actor,u,actor_name)
        local actor=id and safe(Unit.actor,u,id)
        if actor then
            local p=safe(Actor.position,actor)
            if p then return p end
            local node=safe(Actor.node,actor)
            if node then return safe(Unit.world_position,u,node) end
        end
        if r.name=="corruptor_body" then
            local n=safe(Unit.node,u,"j_eye")
            return n and safe(Unit.world_position,u,n)
        end
        return safe(Unit.world_position,u,1)
    end
    function G:rescue(t,owner)
        local c=get_mod("SmartCombatCore")
        local b=c and c.beast_policy
        if b and b.rescues then
            local map=b:rescues(t,owner)
            return map and next(map)~=nil
        end
        return false
    end
    function G:valid_group()
        if not self.state.group then return true end
        for u,r in pairs(self.units) do
            if r.name=="corruptor_body" and self:group(u)==self.state.group then
                local h=ext(u,"health_system")
                if not alive(u) or method(h,"is_alive")==false then self:release("objective-destroyed");return false end
            end
        end
        return true
    end
    function G:candidate(u,pos,fwd,fov,maxd,t,owner)
        if not self:damageable(u) then return nil end
        local group=self:group(u)
        if Policy.active(self.state,t,owner) and group~=self.state.group then return nil end
        local point=self:point(u);if not point then return nil end
        local delta=point-pos;local d=Vector3.length(delta)
        if d<0.10 or d>maxd then return nil end
        local err=shared._angle(fwd,delta)
        if err>fov then return nil end
        local ok,_,_,zone=shared._ray_first_hit(pos,point,u,true)
        local name=self.units[u].name
        if not ok or not Policy.zone_ok(name,zone) then self.stats.blocked=self.stats.blocked+1;return nil end
        return {unit=u,objective=true,corruptor=true,growth_group=group,
            name=name,kind="growth",point_group="objective",hit_zone=zone,
            point_box=Vector3Box(point),distance=d,error=err,weight=0,
            score=err+d*0.00001,guiding=false}
    end
    function G:evaluate(pos,fwd,fov,maxd,t,owner)
        if not self:enabled() then self:release("disabled");return nil end
        if not (shared._activation_ok(false) or (shared._trigger_activation_ok19 and shared._trigger_activation_ok19())) then return nil end
        if self:rescue(t,owner) then self:release("critical-rescue");return nil end
        self:discover(t);self:valid_group();Policy.active(self.state,t,owner)
        local assist=shared._safe_setting("enemy_assist",true)==true
        if not assist then
            if not shared._safe_setting("auto_fire",false) then return nil end
            local u=shared._shot_first_hit(pos,fwd,maxd)
            return u and self:candidate(u,pos,fwd,fov,maxd,t,owner)
        end
        local best,n=nil,0
        for u in pairs(self.units) do
            n=n+1;if n>128 then break end
            local v=self:candidate(u,pos,fwd,fov,maxd,t,owner)
            if v and (not best or v.score<best.score) then best=v end
        end
        return best
    end
    function G:refresh(target,pos,fwd)
        if not target or not self:enabled() or not (shared._activation_ok(false) or (shared._trigger_activation_ok19 and shared._trigger_activation_ok19())) then return nil end
        local owner=mod._cached_player and mod._cached_player.player_unit
        if self:rescue(shared._now(),owner) then self:release("critical-rescue");return nil end
        local fov=shared._enemy_fov_deg_for_target(target)*math.pi/180*shared.CFG.TARGET_FOV_GRACE
        local maxd=tonumber(shared._safe_setting("max_enemy_distance",55)) or 55
        return self:candidate(target.unit,pos,fwd,fov,maxd,shared._now(),owner)
    end
    function G:select(t,owner,enemy,other,growth)
        return Policy.choose(self.state,t,owner,enemy,other,growth,self:rescue(t,owner))
    end
    function G:fire_ok(target,zone)
        return target and self:damageable(target.unit)
            and (shared._trigger_activation_ok19 and shared._trigger_activation_ok19() or false) and Policy.zone_ok(target.name,zone)
    end
    -- Actual native shot, not pressed LMB, an input ticket or a selection.
    function G:before_shot(action,shot,pellets)
        if not self:enabled() or not action or action._is_local_unit~=true then return nil end
        local owner=action._player_unit
        if not mod._cached_player or mod._cached_player.player_unit~=owner then return nil end
        local ude=action._unit_data_extension
        local resim=ude and ude.is_resimulating
        if type(resim)=="function" then resim=safe(resim,ude) end
        if resim~=false then return nil end
        if pellets then
            local c=action._action_shoot_pellets_component
            if not c or c.num_pellets_fired~=0 then return nil end
        end
        if not shot then return nil end
        local t=shared._now()
        if type(t)~="number" or t~=t or math.abs(t)==math.huge then return nil end
        local _,local_unit,targeting,world=shared._direct_local_context()
        if local_unit~=owner or not targeting or not world or action._physics_world~=world
            or action._smart_targeting_extension~=targeting then return nil end
        self:discover(t)
        local u,_,zone,_,_,_,status=shared._shot_first_hit(shot.position,Quaternion.forward(shot.rotation),
            tonumber(shared._safe_setting("max_enemy_distance",55)) or 55)
        if status~="native_hits_valid" and status~="native_miss" then return nil end
        local snap={owner=owner,t=t,epoch=mod._targeting_context_epoch18,targeting=targeting,world=world}
        if u and self:damageable(u) and self.units[u] and Policy.zone_ok(self.units[u].name,zone) then
            snap.group=self:group(u);snap.unit=u
            return snap.group and snap or nil
        end
        snap.other=true;return snap
    end
    function G:after_shot(snapshot)
        if not snapshot or not self:enabled() or snapshot.epoch~=mod._targeting_context_epoch18 then return end
        local _,owner,targeting,world=shared._direct_local_context()
        if owner~=snapshot.owner or targeting~=snapshot.targeting or world~=snapshot.world then return end
        if snapshot.other then self:release("native-shot-away");return end
        if self:rescue(snapshot.t,snapshot.owner) then self:release("critical-rescue");return end
        if Policy.commit(self.state,snapshot.group,snapshot.owner,snapshot.t) then
            self.stats.shots=self.stats.shots+1
        end
    end
    local original_alive=shared._target_alive
    shared._target_alive=function(u,objective)
        if objective and (G.units[u] or breed(u)=="corruptor_body" or breed(u)=="corruptor_pustule") then
            return G:damageable(u)
        end
        return original_alive(u,objective)
    end
    -- Prop setup is dispatched by the existing Destructibles registration.
    -- Both adapters share SmartAiming's DMF identity; do not register twice.
    mod:hook_safe("CorruptorExtension","set_eye_activated",function(self,active)
        G:register(self._unit,"corruptor_body")
        local r=G.units[self._unit]
        if r then r.eye_since=active==true and shared._now() or nil end
    end)
    for _,class in ipairs({"ActionShootHitScan","ActionShootPellets","ActionShootProjectile"}) do
        local pellets=class=="ActionShootPellets"
        local shot_class=class
        mod:hook(class,"_shoot",function(func,action,...)
            local compat=get_mod("DT13Compat")
            local ok,snapshot=true,nil
            if compat and type(compat.shot_arguments6)=="function" and action and action._is_local_unit==true then
                local decoded,shot=pcall(compat.shot_arguments6,shot_class,action,...)
                if decoded and shot then ok,snapshot=pcall(G.before_shot,G,action,shot,pellets)
                elseif not decoded then ok=false end
            end
            local result=pack(func(action,...)) -- exactly once; errors propagate unchanged
            if ok then
                local passed=pcall(G.after_shot,G,snapshot)
                if not passed then G.stats.errors=G.stats.errors+1 end
            else G.stats.errors=G.stats.errors+1 end
            return unpack(result,1,result.n)
        end)
    end
    if mod.command then mod:command("smartgrowth_status","Native Corruptor selection and shot commitment",function()
        mod:echo("SMARTGROWTH15 enabled=%s group=%s reason=%s native_shots=%d commits=%d releases=%d blocked=%d errors=%d",
            tostring(G:enabled()),tostring(G.state.group),G.state.reason,G.stats.shots,
            G.state.commits,G.state.releases,G.stats.blocked,G.stats.errors)
    end) end
end
