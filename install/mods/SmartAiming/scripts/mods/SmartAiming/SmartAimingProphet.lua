-- HOTFIX87: native Prophet of Decay breakable projectiles (Spillway).
-- Read-only observer. Never changes native projectile health, flight or input.
-- Exactly two projectile templates are eligible, only after live health,
-- native shooting-ray and mission/activation gates pass.
local M = {}
local KNOWN = {
    renegade_wizard_force_ball_nurgle = true,
    renegade_wizard_force_ball_warp = true,
}
function M.template_known(template, registry)
    if type(template) ~= "table" then return false end
    if type(template.name) == "string" and KNOWN[template.name] then return true end
    if type(registry) == "table" then
        for name in pairs(KNOWN) do
            if registry[name] ~= nil and registry[name] == template then return true end
        end
    end
    return false
end
function M.priority(distance, approach, angle_deg)
    if type(distance) ~= "number" or distance <= 0 or distance > 45
        or type(angle_deg) ~= "number" then return nil end
    -- Incoming or nearby projectiles may beat ordinary boss DPS, but only
    -- after their actual LOS/ray has been validated by the adapter.
    local incoming = type(approach) == "number" and approach > 1.0
    local critical = incoming and distance <= 14
    return angle_deg + math.min(1, distance / 45) * .1
        - (critical and 12 or incoming and distance <= 23 and 4 or 0)
end

function M.install(shared)
    local mod = shared.mod
    local registry
    local ok, value = pcall(require, "scripts/settings/projectile/projectile_templates")
    if ok and type(value) == "table" then registry = value end
    local G = {registry = {}, last_scan = -100, scan_cursor = nil, observed = 0,
        accepted = 0, rejected = 0, MAX_EXAMINE = 256}
    mod._prophet87 = G
    local function safe(fn,...)
        if type(fn) ~= "function" then return nil end
        local good, result = pcall(fn,...)
        if good then return result end
    end
    local function extension(unit,system)
        return unit and ScriptUnit and safe(ScriptUnit.has_extension, unit, system) or nil
    end
    local function live(unit)
        return unit and Unit and safe(Unit.alive,unit) == true
    end
    local function template_of(unit)
        local e=extension(unit,"locomotion_system")
        local template=e and e._projectile_template
        if not M.template_known(template,registry) then
            local d=extension(unit,"projectile_damage_system")
            template=d and d._projectile_template
        end
        return template
    end
    function G:is_orb(unit)
        return live(unit) and M.template_known(template_of(unit),registry)
    end
    function G:healthy(unit)
        if not self:is_orb(unit) then return false end
        local d=extension(unit,"projectile_damage_system")
        if d and (d._marked_for_deletion == true or d._marked_for_deletion_done == true
            or d._is_killed == true) then return false end
        local h=extension(unit,"health_system")
        if not h or safe(h.is_alive,h) ~= true then return false end
        if safe(h.is_invulnerable,h) == true then return false end
        local hp=safe(h.current_health,h)
        return type(hp) ~= "number" or hp > 0
    end
    function G:point(unit)
        if not self:healthy(unit) then return nil end
        -- Projectile origin is authoritative. Do not invent a fixed height
        -- like collectible props, whose physics volumes differ from force balls.
        local actor=Unit and safe(Unit.actor,unit,"destructible_ranged")
        local p=actor and Actor and safe(Actor.position,actor)
        return p or shared._unit_pos(unit)
    end
    function G:scan(t)
        if type(t) ~= "number" or t - self.last_scan < .14 then return end
        self.last_scan=t
        -- Spillway is the only native 1.13.4 mission with these wizard balls.
        -- No projectile registry scans in other maps, hub or Meat Grinder.
        local mission=Managers and Managers.state and Managers.state.mission
        local name=mission and safe(mission.mission_name,mission)
        if name ~= "spillway" then
            self.registry={}
            self.scan_cursor=nil
            return
        end
        local mgr=Managers and Managers.state and Managers.state.extension
        local sys=mgr and safe(mgr.system,mgr,"locomotion_system")
        local map=sys and sys._unit_to_extension_map
        if type(map) ~= "table" then self.registry={} return end
        local found,checked={},0
        local cursor=self.scan_cursor
        while checked < self.MAX_EXAMINE do
            local ok_next,unit,ext=pcall(next,map,cursor)
            if not ok_next then cursor=nil;break end
            if not unit then cursor=nil;break end
            checked=checked+1
            cursor=unit
            if ext and M.template_known(ext._projectile_template,registry)
                and self:healthy(unit) then
                found[unit]=true
            end
        end
        self.scan_cursor=cursor
        for unit in pairs(self.registry) do
            if self:healthy(unit) then found[unit]=true end
        end
        self.registry=found
    end
    function G:evaluate(cam, fwd, fov, maxd)
        local t=shared._now()
        self:scan(t)
        local best, tried=nil,0
        for unit in pairs(self.registry) do
            if tried>=12 then break end
            tried=tried+1
            local p=self:point(unit)
            if p then
                local delta=p-cam
                local distance=Vector3.length(delta)
                local err=distance>.05 and shared._angle(fwd,delta) or math.huge
                if distance>.1 and distance<=math.min(maxd,45) and err<=fov then
                    local velocity
                    local e=extension(unit,"locomotion_system")
                    local vb=e and e._velocity
                    if vb and type(vb.unbox)=="function" then velocity=safe(vb.unbox,vb) end
                    local approach=velocity and Vector3.dot(velocity,Vector3.normalize(cam-p)) or nil
                    -- Only native first shooting hit can admit the projectile.
                    local visible=shared._ray_first_hit(cam,p,unit,true)
                    if visible then
                        local score=M.priority(distance,approach,err*180/math.pi)
                        if score and (not best or score<best.score) then
                            best={unit=unit,point_box=Vector3Box(p),kind="objective",
                                name="prophet_force_ball",point_group="objective",
                                prophet_orb87=true,objective=true,weight=0,
                                distance=distance,error=err,score=score,
                                urgent_orb87=approach and approach>1 and distance<=14 or false}
                        end
                    else self.rejected=self.rejected+1 end
                end
            end
        end
        if best then self.accepted=self.accepted+1 end
        return best
    end
    function G:refresh(target,cam,fwd,fov,maxd)
        if not target or not self:healthy(target.unit) then return nil end
        local p=self:point(target.unit)
        if not p then return nil end
        local delta=p-cam
        local d=Vector3.length(delta)
        if d<.1 or d>math.min(maxd,45) then return nil end
        local err=shared._angle(fwd,delta)
        if err>fov then return nil end
        if not shared._ray_first_hit(cam,p,target.unit,true) then return nil end
        target.point_box:store(p)
        target.distance,target.error=d,err
        return target
    end
    return G
end
return M
