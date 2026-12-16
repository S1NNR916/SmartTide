-- HOTFIX92 - conservative, bounded validation of player-walkable rescue routes.
-- Reject paths that need unsupported jumps, drops, moving supports or links
-- that are not currently connected. Never changes the environment.
local M = {}
local MAX_SAMPLES = 80
local SAMPLE_SPACE = 2.0
local MAX_GROUND_OFFSET = 0.65
local MAX_STEP_UP = 0.95
local MAX_STEP_DOWN = 0.95
local MAX_SLOPE = 0.82

local function dist(a,b)
    local x,y,z=a.x-b.x,a.y-b.y,a.z-b.z
    return math.sqrt(x*x+y*y+z*z)
end
local function lerp(a,b,ratio)
    return {x=a.x+(b.x-a.x)*ratio,
            y=a.y+(b.y-a.y)*ratio,
            z=a.z+(b.z-a.z)*ratio}
end
local function near(a,b)
    return a and b and dist(a,b) <= MAX_GROUND_OFFSET
end
local function floor_support(pw,p,vec)
    if not PhysicsWorld or type(PhysicsWorld.raycast) ~= "function" then return false end
    local ok,hit,at=pcall(PhysicsWorld.raycast,pw,
        vec(p.x,p.y,p.z+0.70),vec(0,0,-1),1.75,
        "closest","collision_filter","filter_minion_mover")
    if not ok or not hit or not at then return false end
    return math.abs(at.z-p.z) <= MAX_GROUND_OFFSET
end
local function nav_point(nav,queries,p,vec)
    if not (queries and type(queries.position_on_mesh) == "function") then return nil end
    local ok,n=pcall(queries.position_on_mesh,nav,vec(p.x,p.y,p.z),0.85,0.85)
    if not ok or not n or not near(p,n) then return nil end
    return {x=n.x,y=n.y,z=n.z}
end
local function can_walk_both(nav,queries,a,b,vec)
    if not queries or type(queries.ray_can_go) ~= "function" then return false end
    -- Reverse is deliberately also required: this filters one-way drops,
    -- jump links and questionable dynamic nav connections conservatively.
    local ok1,r1=pcall(queries.ray_can_go,nav,vec(a.x,a.y,a.z),vec(b.x,b.y,b.z),nil,0.85,0.85)
    if not ok1 or r1 ~= true then return false end
    local ok2,r2=pcall(queries.ray_can_go,nav,vec(b.x,b.y,b.z),vec(a.x,a.y,a.z),nil,0.85,0.85)
    return ok2 and r2 == true
end

function M.validate(nav,pw,path,queries,vec,physical_clear,limit)
    if not nav or not pw or type(path) ~= "table" or #path < 2
        or not vec then return false,"no_navmesh" end
    limit = math.min(MAX_SAMPLES,math.max(1,tonumber(limit) or MAX_SAMPLES))
    local sampled=0
    local last_end_raw,last_end_nav=nil,nil
    for j=1,#path-1 do
        local a,b=path[j],path[j+1]
        if not (a and b and a.z and b.z) then return false,"bad_waypoint" end
        local length=dist(a,b)
        local count=math.max(1,math.ceil(length/SAMPLE_SPACE))
        -- The previous segment's end was already projected and validated
        -- during this same pass. Do not query its identical start twice.
        local shared_end=last_end_raw and dist(last_end_raw,a)<0.001
        local previous=shared_end and last_end_nav or nav_point(nav,queries,a,vec)
        if not previous or (not shared_end and not floor_support(pw,previous,vec)) then
            return false,"unsupported_ground"
        end
        for i=1,count do
            sampled=sampled+1
            if sampled>limit then return false,"safety_budget" end
            local current=nav_point(nav,queries,lerp(a,b,i/count),vec)
            if not current or not floor_support(pw,current,vec) then
                return false,"unsupported_ground"
            end
            local dz=current.z-previous.z
            local dx=current.x-previous.x
            local dy=current.y-previous.y
            local horizontal=math.sqrt(dx*dx+dy*dy)
            if dz > MAX_STEP_UP or dz < -MAX_STEP_DOWN
                or math.abs(dz) > horizontal*MAX_SLOPE+0.12 then
                return false,"jump_or_drop"
            end
            if not can_walk_both(nav,queries,previous,current,vec) then
                return false,"one_way_or_disconnected"
            end
            if physical_clear and physical_clear(pw,previous,current) ~= true then
                return false,"physical_obstacle"
            end
            previous=current
        end
        last_end_raw=b
        last_end_nav=previous
    end
    return true,"verified"
end
M.MAX_SAMPLES=MAX_SAMPLES
return M
