-- HOTFIX102: conservative, pure Netgunner timing and dodge admission.
local M={}
local function finite(v)
    return type(v)=='number' and v==v and v>-math.huge and v<math.huge
end
-- Source BtShootNetAction sets this only after net collision, exhausted
-- travel, or finished dragging. A following multi-shot episode sets aiming
-- again; there is no sticky timeout or inferred safety from missing data.
function M.recovering(scratchpad)
    return type(scratchpad)=='table' and scratchpad.internal_state=='shot_finished'
end
function M.tti(now,shoot_t,distance,speed)
    if not finite(now) or not finite(shoot_t) or shoot_t<now-1.0
        or shoot_t>now+2.0 then return nil,'no-native-shoot-clock' end
    -- Unknown geometry must not be interpreted as distance zero, i.e. an
    -- immediate confirmed threat. 20m/s is the source-backed default ONLY
    -- when speed is omitted; invalid measured speed fails closed.
    if not finite(distance) or distance<0 then return nil,'invalid-net-distance' end
    if speed~=nil and (not finite(speed) or speed<=0) then
        return nil,'invalid-net-speed'
    end
    local d=math.max(0,distance-1.1)
    local velocity=speed and math.max(10,math.min(45,speed)) or 20
    -- Native BtShootNetAction spawns a 20 m/s net at scratchpad.shoot_t;
    -- this is an estimated impact ETA, not a promise of a projectile collision.
    return math.max(.02,math.min(2.0,shoot_t-now+d/velocity)),'native-trapper-shoot-time'
end
-- Native BtShootNetAction publishes the current sweep origin, direction,
-- remaining travel and net_speed on the host. Use its horizontal lane; a
-- one-metre player allowance is conservative and is not a collision witness.
local envelope
function M.flight(sp, action, player_pos, head_z)
    local shot=sp and sp.shoot_data
    if not shot or not action or not player_pos then return nil end
    local origin,direction=shot.sweep_position,shot.direction
    if not origin or not direction then return nil end
    local ok1,p=pcall(origin.unbox,origin)
    local ok2,v=pcall(direction.unbox,direction)
    if not ok1 or not ok2 or not p or not v then return nil end
    return envelope(p,v,action,shot.available_travel_distance,player_pos,head_z)
end
envelope=function(p,v,action,travel,player_pos,head_z)
    local speed,radius=action.net_speed,action.net_sweep_radius
    if not finite(speed) or speed<=0 or not finite(radius) or radius<=0 or not finite(travel)
        or travel<0 or not finite(player_pos.x) or not finite(player_pos.y)
        or not finite(p.x) or not finite(p.y) or not finite(v.x) or not finite(v.y) then return nil end
    local dx,dy=player_pos.x-p.x,player_pos.y-p.y
    local horizontal=v.x*v.x+v.y*v.y
    if horizontal<0.01 or horizontal>1.001 then return nil end
    local along=(dx*v.x+dy*v.y)/horizontal
    local closest=math.max(0,math.min(travel,along))
    local x,y=dx-closest*v.x,dy-closest*v.y
    if x*x+y*y>(radius+1)^2 then return false end
    if not finite(p.z) or not finite(v.z) or not finite(head_z) or not finite(player_pos.z)
        or head_z<player_pos.z then return nil end
    local z=p.z+closest*v.z
    if z<player_pos.z-radius or z>head_z+radius then return false end
    return true,math.max(0.001,closest/speed)
end
-- The client has no AiBrain shoot_data. Read only the live template's
-- replicated sweep. Persist numbers, never frame-local engine vectors.
function M.replicated(h,point,player,head_z)
    if not h or not h.net or not point or not player or not finite(point.x)
        or not finite(point.y) or not finite(point.z) then return nil end
    local x,y,z=point.x,point.y,point.z
    if h.x then
        local dx,dy,dz=x-h.x,y-h.y,z-h.z
        local len=math.sqrt(dx*dx+dy*dy+dz*dz)
        if len>h.net.max_net_distance then return nil end
        if len>0.001 then
            h.direction={x=dx/len,y=dy/len,z=dz/len}
            h.travel=math.max(0,(h.travel or h.net.max_net_distance)-len)
        end
    end
    h.x,h.y,h.z=x,y,z
    if not h.direction then return nil end
    if (player.x-x)*h.direction.x+(player.y-y)*h.direction.y < -h.net.net_sweep_radius then return false end
    return envelope(point,h.direction,h.net,h.travel,player,head_z)
end
function M.should_dodge(c)
    if type(c)~='table' or c.family~='trapper' or c.action~='shoot_net'
        or c.committed~=true or c.intersects~=true then return false end
    local t=tonumber(c.tti)
    local limit=tonumber(c.limit)
    if not finite(t) or not finite(limit) or t<=0 or limit<0 then return false end
    -- Freshness remains main time. The caller supplies duration age from
    -- the clock named by the scanner, so a paused native net does not age
    -- a second time on main. Old untyped fixtures retain their main contract.
    local age=0
    if c.now~=nil or c.last_seen_t~=nil then
        if not finite(c.now) or not finite(c.last_seen_t)
            or c.now<c.last_seen_t or c.now-c.last_seen_t>0.25 then return false end
        age=c.now-c.last_seen_t
    end
    if c.tti_domain~=nil then
        age=tonumber(c.tti_age)
        if not finite(age) or age<0 then return false end
    end
    t=t-age
    return t>0 and t<=limit
end
function M.direction_value(cross,away)
    -- Net is a thin moving projectile; perpendicular escape outranks an
    -- equally-safe retreat along its lane. Geometry and risk checks run above.
    cross=tonumber(cross)
    away=tonumber(away)
    if not finite(cross) then cross=0 end
    if not finite(away) then away=0 end
    -- Only normalized direction vectors are admissible to this ranking.
    -- NaN/Infinity cannot overpower a grounded escape plan.
    cross=math.max(-1,math.min(1,cross))
    away=math.max(-1,math.min(1,away))
    return 12*math.abs(cross)+1.2*away
end
return M
