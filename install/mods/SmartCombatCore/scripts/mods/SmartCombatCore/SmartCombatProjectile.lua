-- Native in-flight projectile evidence. Only confirmed enemy owners and measured
-- trajectories can generate dodge candidates. No game-state changes.
local M={}
local function finite(x) return type(x)=='number' and x==x and x>-math.huge and x<math.huge end
local function coords(v)
    if not v then return nil end
    local ok,x,y,z=pcall(function() return v.x,v.y,v.z end)
    if not ok or not finite(x) or not finite(y) or not finite(z) then return nil end
    return {x=x,y=y,z=z}
end
local function sub(a,b) return a.x-b.x,a.y-b.y,a.z-b.z end
local function dot(x,y,z,a,b,c) return x*a+y*b+z*c end
local function template_ok(name)
    name=tostring(name or ''):lower()
    if name=='' or name:find('grenade',1,true) or name:find('mine',1,true)
        or name:find('fire',1,true) or name:find('flame',1,true)
        or name:find('smoke',1,true) or name:find('gas',1,true)
        or name:find('area',1,true) or name:find('explos',1,true)
        or name:find('barrel',1,true) then return false end
    return name:find('bullet',1,true)~=nil or name:find('net',1,true)~=nil
        or name:find('bolt',1,true)~=nil or name:find('dart',1,true)~=nil
        or name:find('projectile',1,true)~=nil or name:find('missile',1,true)~=nil
        or name:find('force_ball',1,true)~=nil
end
function M.new()
    local s={observed=setmetatable({}, {__mode='k'}), blocked=setmetatable({}, {__mode='k'}),
        stats={native=0,trajectories=0,occluded=0,candidates=0,unknown=0,stale=0,trace=0},last_scan=-100}
    function s:reset()
        self.observed=setmetatable({}, {__mode='k'})
        self.blocked=setmetatable({}, {__mode='k'})
        self.last_scan=-100
        self.stats={native=0,trajectories=0,occluded=0,candidates=0,unknown=0,stale=0,trace=0}
    end
    function s:sample(unit,owner,pos,velocity,radius,template,now,active)
        if not unit or not owner or not finite(now) or active==false or not template_ok(template) then return false end
        local p,v=coords(pos),coords(velocity)
        if not p or not v then self.stats.unknown=self.stats.unknown+1;return false end
        local mag2=dot(v.x,v.y,v.z,v.x,v.y,v.z)
        if mag2<81 or mag2>250000 then return false end
        local old=self.observed[unit]
        if old and now-old.t>=0 and now-old.t<0.045 then return false end
        self.observed[unit]={owner=owner,pos=p,vel=v,radius=finite(radius) and math.max(0,math.min(radius,0.75)) or 0.1,
            t=now,name=tostring(template)}
        self.stats.native=self.stats.native+1
        return true
    end
    function s:candidate(now,player_pos,enemy_owner,trace)
        if not finite(now) or type(enemy_owner)~='function' then return nil end
        if now-(self.last_scan or -100)<0.024 then return nil end
        self.last_scan=now
        local p=coords(player_pos)
        if not p then return nil end
        local best,best_tti=nil,1e6
        local inspected=0
        for unit,v in pairs(self.observed) do
            inspected=inspected+1
            if inspected>90 then break end
            local age=now-v.t
            if age<0 or age>0.18 then
                self.observed[unit]=nil;self.blocked[unit]=nil
                self.stats.stale=self.stats.stale+1
            elseif enemy_owner(v.owner)==true then
                local px,py,pz=sub(p,v.pos)
                local vx,vy,vz=v.vel.x,v.vel.y,v.vel.z
                local speed2=dot(vx,vy,vz,vx,vy,vz)
                local impact_t,miss2=1e6,1e6
                -- Player position is at the feet. Predict collision with torso
                -- AND head instead of incorrectly discarding all chest-height shots.
                for _,height in ipairs({0.90,1.45}) do
                    local dz=pz+height
                    local arrival=dot(px,py,dz,vx,vy,vz)/speed2
                    local cx,cy,cz=px-vx*arrival,py-vy*arrival,dz-vz*arrival
                    local residual=cx*cx+cy*cy+cz*cz
                    local remaining=arrival-age
                    if remaining>=0.08 and remaining<=0.60 and residual<miss2 then
                        miss2=residual;impact_t=remaining
                    end
                end
                local envelope=0.56+v.radius
                if impact_t>=0.08 and impact_t<=0.60 and miss2<=envelope*envelope
                    and px*px+py*py+pz*pz<=45*45 then
                    self.stats.trajectories=self.stats.trajectories+1
                    -- Raycast is read-only; accept occlusion ONLY if verified twice
                    -- for the same projectile within its short lifetime.
                    local obstructed=false
                    if type(trace)=='function' then
                        local ok,blocked=pcall(trace,v.pos,p,unit,v.owner)
                        self.stats.trace=self.stats.trace+1
                        if ok and blocked==true then
                            local prev=self.blocked[unit]
                            local count=prev and now-prev.t<=0.16 and prev.n+1 or 1
                            self.blocked[unit]={t=now,n=count}
                            obstructed=count>=2
                        elseif ok and blocked==false then
                            self.blocked[unit]=nil
                        end
                    end
                    if obstructed then self.stats.occluded=self.stats.occluded+1
                    elseif impact_t<best_tti then
                        best_tti=impact_t
                        best={unit=unit,owner=v.owner,tti=impact_t,distance=math.sqrt(px*px+py*py+pz*pz),
                            name='native-inflight-projectile',action='native-inflight',family='ranged',
                            timing_source='native-projectile-velocity',timing_confidence='predicted',
                            spatial_confidence='native-interception',target_me=true,committed=true,
                            intersects=true,relevant=true,dodge_only=true,hard_disabler=false,
                            score=96,closing_speed=math.sqrt(speed2),last_seen_t=now}
                    end
                end
            end
        end
        if best then self.stats.candidates=self.stats.candidates+1 end
        return best
    end
    return s
end
return M
