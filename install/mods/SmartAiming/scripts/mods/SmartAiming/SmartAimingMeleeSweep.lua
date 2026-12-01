-- HOTFIX43. Melee is a swept VOLUME, not a ranged point-lock.
-- This module only proposes small yaw changes for validated melee swings.
-- No character locomotion, target teleport, forced hits, native weapon mutations,
-- synthetic attacks or claims of server-confirmed contact.
return function(shared)
    local mod=shared.mod
    local G={cache=nil,stats={scans=0,crowd=0,precision=0,normal=0,
        turns=0,protected=0,side_pressure=0,no_gain=0,unavailable=0,budget_yield=0}}
    local RAD=math.pi/180
    local abs,cos,sin,sqrt=math.abs,math.cos,math.sin,math.sqrt
    local function finite(x)
        return type(x)=='number' and x==x and x>-math.huge and x<math.huge
    end
    local function cap(x,lo,hi) return math.max(lo,math.min(hi,x)) end
    local function dot(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
    local function eligible(unit)
        if not shared._health_alive(unit) then return nil end
        local breed,name,tags=shared._breed(unit)
        if not breed then return nil end
        tags=tags or breed.tags or {}
        local core=get_mod('SmartCombatCore')
        if tags.witch then
            local dh=core and core.daemonhost_policy
            if not (dh and type(dh.attackable)=='function' and dh.attackable(unit,breed)) then return nil end
        end
        if shared.CLOSE_BURSTER_NAMES and shared.CLOSE_BURSTER_NAMES[name] then return nil end
        return breed,tags
    end
    local function local_coordinates(fp,world)
        if not fp or not fp.position or not fp.rotation or not Quaternion
            or type(Quaternion.rotate)~='function' or type(Quaternion.inverse)~='function' then return nil end
        local ok,res=pcall(function()
            return Quaternion.rotate(Quaternion.inverse(fp.rotation),world-fp.position)
        end)
        return ok and res or nil
    end
    local function profile_point(unit,breed)
        -- A torso proxy, not an invented weakspot or a guaranteed collision.
        local p=shared._node_pos and (shared._node_pos(unit,'j_spine')
            or shared._node_pos(unit,'j_spine1') or shared._node_pos(unit,'j_hips'))
        if p then return p end
        local root=shared._unit_pos and shared._unit_pos(unit)
        if not root then return nil end
        local height=cap(tonumber(breed.base_height) or 1.8,0.9,3)
        return Vector3(root.x,root.y,root.z+height*.55)
    end
    function G.choose(items,action,template,reach20,limit_deg)
        if type(items)~='table' or #items<3 or not reach20
            or type(reach20.contains24)~='function' then return nil,'insufficient-data' end
        if not action or action.kind~='sweep' then return nil,'no-sweep' end
        local limit=cap(tonumber(limit_deg) or 5,1,6)
        local sample={-limit,-limit*.5,0,limit*.5,limit}
        local started=os.clock()
        local ranked={}
        for _,degrees in ipairs(sample) do
            local a=degrees*RAD
            local c,s=cos(a),sin(a)
            local count,weight=0,0
            for i=1,math.min(#items,8) do
                if os.clock()-started>.0015 then return nil,'geometry-budget-yield' end
                local e=items[i]
                local x,y,z=e.x*c+e.y*s,-e.x*s+e.y*c,e.z
                local ok,hit=pcall(reach20.contains24,reach20,action,template,x,y,z)
                if ok and hit==true then
                    count=count+1;weight=weight+(tonumber(e.weight) or 1)
                end
            end
            ranked[#ranked+1]={angle=degrees,hits=count,weight=weight,
                score=weight-abs(degrees)*.045}
        end
        local base=ranked[3]
        local best=base
        for _,candidate in ipairs(ranked) do
            if candidate.score>best.score+.001 then best=candidate end
        end
        -- Centering must gain at least one additional probable contact; never
        -- turn the view to merely replace one pox with another.
        if best==base or best.hits<2 or best.hits<=base.hits
            or best.weight-base.weight<.72 then return nil,'no-coverage-improvement',base,best end
        return best.angle,'coverage-improvement',base,best
    end
    function G:scan(player,pos,fwd,reach,action,template,now)
        local prev=self.cache
        if prev and prev.player==player and prev.action==action
            and finite(now) and now>=prev.at and now-prev.at<.16 then return prev end
        local result={player=player,action=action,at=now,crowd=false,
            normal=0,priority=0,items={},lateral_threat=false,reason='none'}
        self.cache=result
        self.stats.scans=self.stats.scans+1
        if not pos or not fwd or not finite(reach) or reach<=0 then
            result.reason='missing-range-or-camera';self.stats.unavailable=self.stats.unavailable+1
            return result
        end
        local core=get_mod('SmartCombatCore')
        local dh=core and core.daemonhost_policy
        if dh and type(dh.sleeping_near)=='function' then
            local ok,near=pcall(dh.sleeping_near,player,reach+.5)
            if not ok or near~=false then
                result.reason='protected-witch-nearby';self.stats.protected=self.stats.protected+1
                return result
            end
        end
        local fp=nil
        local ok,ude=pcall(ScriptUnit.has_extension,player,'unit_data_system')
        if ok and ude and type(ude.read_component)=='function' then
            local success,value=pcall(ude.read_component,ude,'first_person')
            if success then fp=value end
        end
        local units=shared._enemy_units and shared._enemy_units(player,pos)
        if type(units)~='table' then result.reason='no-hostile-sensor';return result end
        -- Scan a bounded hostile set. The same relation lookup already drives
        -- the melee target sensor; no new physics rays are emitted here.
        local started=os.clock()
        for i=1,math.min(#units,256) do
            if os.clock()-started>.0015 then
                result.reason='sensor-budget-yield';result.crowd=false
                self.stats.budget_yield=self.stats.budget_yield+1
                return result
            end
            local unit=units[i]
            local breed,tags=eligible(unit)
            if breed then
                local p=profile_point(unit,breed)
                if p then
                    local v=p-pos
                    local d=sqrt(dot(v,v))
                    if d>.15 and d<=reach+.35 then
                        local forward_cos=dot(v,fwd)/d
                        local priority=tags.monster or tags.captain or tags.elite or tags.special
                            or tags.disabler or tags.boss
                        if forward_cos>.45 then
                            if priority then result.priority=result.priority+1
                            else result.normal=result.normal+1 end
                            if #result.items<8 then
                                local local_v=local_coordinates(fp,p)
                                if local_v then
                                    result.items[#result.items+1]={unit=unit,x=local_v.x,
                                        y=local_v.y,z=local_v.z,weight=priority and 1.5 or 1}
                                end
                            end
                        end
                        -- Do not turn to optimize damage while a close enemy
                        -- is on the player's flank and the defense has priority.
                        if d<1.25 and forward_cos<.80 then result.lateral_threat=true end
                    end
                end
            end
        end
        result.crowd=result.normal>=3
        if result.crowd then self.stats.crowd=self.stats.crowd+1
        elseif result.priority>0 then self.stats.precision=self.stats.precision+1
        else self.stats.normal=self.stats.normal+1 end
        result.reason=result.crowd and 'crowd-sweep' or 'single-target'
        return result
    end
    function G:steer(orientation,group,reach20,action,template,config,dt,now)
        if not group or not group.crowd then return false,'not-crowd' end
        if group.lateral_threat then self.stats.side_pressure=self.stats.side_pressure+1
            return false,'side-pressure-yield' end
        if not orientation or not orientation._orientation then return false,'no-orientation' end
        if shared._melee_manual_move14627 and shared._melee_manual_move14627(orientation) then
            return false,'manual-view-yield14627'
        end
        if not group.evaluated then
            group.evaluated=true
            group.angle,group.choice_reason,group.base,group.best=
                G.choose(group.items,action,template,reach20,5)
            group.base_hits=group.base and group.base.hits or 0
            group.best_hits=group.best and group.best.hits or 0
            if not group.angle then
                if group.choice_reason=='geometry-budget-yield' then
                    self.stats.budget_yield=self.stats.budget_yield+1
                else self.stats.no_gain=self.stats.no_gain+1 end
            end
        end
        local change,reason=group.angle,group.choice_reason
        if not finite(change) then return false,reason end
        -- HF14626: group.angle is the TOTAL desired correction for this
        -- cached scan, not a fresh per-frame command. Without subtracting
        -- the already applied turn, a 5-degree request repeats for 10 frames
        -- at 60 FPS and overshoots many times in a crowd.
        local remaining=change-(group.applied_deg14626 or 0)
        if abs(remaining)<=.04 then return false,'sweep-budget-complete14626' end
        local yaw=remaining*RAD
        if shared._manual_override and shared._manual_override(orientation,yaw,0,now) then
            return false,'manual-view-yield' end
        -- NEXT7: bounded group correction uses the same declared melee
        -- slider as single-target correction. The sweep geometry already
        -- bounds total yaw; never introduce a second 90 deg/s speed clamp.
        local speed=cap(tonumber(config.speed) or 90,0,3000)
        local strength=cap((tonumber(config.strength) or 100)/100,0,1)
        local step=cap(yaw*strength,-speed*RAD*math.max(.001,dt),speed*RAD*math.max(.001,dt))
        if abs(step)<1e-5 then return false,'alignment-satisfied' end
        local o=orientation._orientation
        o.yaw=math.mod_two_pi(o.yaw+step)
        group.applied_deg14626=(group.applied_deg14626 or 0)+step/RAD
        self.stats.turns=self.stats.turns+1
        return true,'group-sweep-alignment'
    end
    mod._melee_sweep43=G
    shared._melee_sweep43=G
end
