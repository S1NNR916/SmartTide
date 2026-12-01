-- HOTFIX82: bounded read-only pickup accessibility and team ammo sufficiency.
local M = {}
local ok_nav, native_nav = pcall(require, "scripts/utilities/nav_queries")
local NavQueries = ok_nav and native_nav or nil
M.VERSION = 82
M.CACHE_TTL = 2.0
M.MAX_PICKUPS = 16
M.NAV_PATH_MULTIPLIER = 1.5

local function finite(n, default)
    n = tonumber(n)
    if not n or n ~= n or n == math.huge or n == -math.huge then return default end
    return n
end

local function normal_amount(kind, player)
    local fraction = kind == "large_clip" and 0.50 or 0.15
    return math.ceil(fraction * math.max(0, finite(player.max_reserve, 0)))
end

-- One loose pickup belongs to one player. No pickup can be consumed twice.
-- Favor someone still below the expected magazine reserve, then total deficit.
function M.allocate(states, pickups, pressure)
    local members = {}
    for i = 1, #(states or {}) do
        local a = states[i]
        if type(a) == "table" and finite(a.max, 0) > 0 and finite(a.max_clip, 0) > 0 then
            local current = math.max(0, finite(a.current, 0))
            members[#members + 1] = {
                current=current, max=math.max(1, a.max), max_reserve=math.max(0,finite(a.max_reserve,0)),
                max_clip=math.max(1,a.max_clip), id=a.id,
            }
        end
    end
    -- HOTFIX84: forecast uses the mission finale, duration, repetitions and
    -- confirmed difficulty/modifiers. Retain the numeric legacy API for tests.
    local metadata=type(pressure)=="table" and pressure or nil
    local score=metadata and finite(metadata.pressure,1) or finite(pressure,1)
    local upcoming=not metadata or metadata.phase=="approach" or metadata.phase=="final"
    local future=upcoming and score>=1.4
    local duration=metadata and finite(metadata.duration,0) or 0
    local remaining=metadata and metadata.phase=="final"
        and metadata.remaining and finite(metadata.remaining,0) or nil
    if remaining then duration=math.min(duration>0 and duration or remaining,remaining) end
    if remaining and remaining<20 then future=false end
    local repeats=metadata and metadata.terror and metadata.terror.repeating or false
    local min_mags=1.0
    if future then
        min_mags=math.min(3.0,2.0+math.max(0,score-1.4)*0.50
            +(duration>=90 and 0.25 or 0)+(repeats and 0.15 or 0))
    end
    local sorted = {}
    for i = 1, math.min(#(pickups or {}), M.MAX_PICKUPS) do
        local p = pickups[i]
        if p == "small_clip" or p == "large_clip" then sorted[#sorted+1] = p end
    end
    table.sort(sorted, function(a,b) return a == "large_clip" and b ~= "large_clip" end)
    local given = 0
    for i = 1, #sorted do
        local kind = sorted[i]
        local best, best_need, best_gain = nil, -1, 0
        for j = 1, #members do
            local a = members[j]
            local gain = math.min(a.max - a.current, normal_amount(kind,a))
            if gain > 0 then
                local mags = a.current / a.max_clip
                local need = math.max(0, min_mags - mags) * 4 + (1 - a.current/a.max)
                if need > best_need or (need == best_need and gain > best_gain) then
                    best, best_need, best_gain = a, need, gain
                end
            end
        end
        if best and best_gain > 0 then
            best.current = best.current + best_gain
            given = given + 1
        end
    end
    local shortage, critical, need_count = 0, 0, #members
    for i = 1, #members do
        local a = members[i]
        shortage = shortage + (1 - a.current/a.max)
        if a.current <= a.max_clip * min_mags then critical = critical + 1 end
    end
    local average = need_count > 0 and shortage/need_count or 0
    local max_average = future and math.max(0.25,0.34-(score-1.4)*0.08) or 0.45
    return {members=members, average=average, critical=critical,
        used=given, enough=need_count > 0 and critical == 0 and average <= max_average,
        future=future, min_mags=min_mags}
end

local function safe_vec_distance(a,b)
    if not a or not b or not Vector3 then return math.huge end
    local ok,v = pcall(Vector3.distance,a,b)
    return ok and finite(v, math.huge) or math.huge
end

local function copy_components(v)
    return v and {x=tonumber(v.x) or 0,y=tonumber(v.y) or 0,z=tonumber(v.z) or 0} or nil
end
local function components_distance(a,b)
    if not a or not b then return math.huge end
    local x=(a.x or 0)-(b.x or 0)
    local y=(a.y or 0)-(b.y or 0)
    local z=(a.z or 0)-(b.z or 0)
    return math.sqrt(x*x+y*y+z*z)
end
local function components_vector(v)
    return Vector3(v.x,v.y,v.z)
end

local function origin_position(unit)
    if not unit or not Unit or not Unit.world_position then return nil end
    local ok,p = pcall(Unit.world_position,unit,1)
    return ok and p or nil
end

local function nav_world()
    local nav = Managers and Managers.state and Managers.state.nav_mesh
    if not nav or type(nav.nav_world) ~= "function" then return nil end
    local ok,w = pcall(nav.nav_world,nav)
    return ok and w or nil
end

local function physics_world()
    local mgr = Managers and Managers.world
    if not mgr or not mgr.world or not World or not World.physics_world then return nil end
    local ok,world = pcall(mgr.world,mgr,"level_world")
    if not ok or not world then return nil end
    local good,pw = pcall(World.physics_world,world)
    return good and pw or nil
end

local function physical_segment_clear(a,b)
    local world = physics_world()
    if not world or not PhysicsWorld or not PhysicsWorld.raycast or not Vector3 then return false end
    local delta = b - a
    local length = Vector3.length(delta)
    if length < 0.15 then return true end
    local from = a + Vector3(0,0,0.55)
    local to = b + Vector3(0,0,0.55)
    local dir = Vector3.normalize(to - from)
    local ok,hit = pcall(PhysicsWorld.raycast,world,from,dir,length,
        "closest","collision_filter","filter_minion_mover")
    return ok and (hit == false or hit == nil)
end

local function straight_nav_clear(nav,a,b)
    if not NavQueries or type(NavQueries.ray_can_go) ~= "function" then return false end
    local ok,can = pcall(NavQueries.ray_can_go,nav,a,b,nil,0.7,0.7)
    return ok and can == true
end

function M.new()
    local cache = setmetatable({}, {__mode="k"})
    local job = nil
    local state = {}

    local function finish_job(found, t)
        if not job then return end
        local j = job
        if j.astar and GwNavAStar and GwNavAStar.destroy then
            pcall(GwNavAStar.destroy,j.astar)
        end
        cache[j.target] = {
            value=found == true, t=t, origin=j.origin,
            position=j.position, radius=j.radius,
        }
        job = nil
    end

    function state:reset()
        if job and job.astar and GwNavAStar and GwNavAStar.destroy then
            pcall(GwNavAStar.destroy,job.astar)
        end
        job=nil
        cache=setmetatable({}, {__mode="k"})
    end

    function state:tick(t)
        if not job then return end
        if t - job.started > 1.0 then finish_job(false,t); return end
        if not GwNavAStar then finish_job(false,t); return end
        local ok,finished=pcall(GwNavAStar.processing_finished,job.astar)
        if not ok then finish_job(false,t); return end
        if not finished then return end
        local good,path_found=pcall(GwNavAStar.path_found,job.astar)
        if not good or not path_found then finish_job(false,t); return end
        local ok_n,n=pcall(GwNavAStar.node_count,job.astar)
        if not ok_n or not n or n < 2 or n > 80 then finish_job(false,t); return end
        local previous=components_vector(job.origin)
        local length=0
        local confirmed=true
        for i=1,n do
            local ok_p,p=pcall(GwNavAStar.node_at_index,job.astar,i)
            if not ok_p or not p then confirmed=false;break end
            length=length + safe_vec_distance(previous,p)
            if length > job.radius*M.NAV_PATH_MULTIPLIER
                or not physical_segment_clear(previous,p) then confirmed=false;break end
            previous=p
        end
        if safe_vec_distance(previous,components_vector(job.position)) > 2.0
            or not physical_segment_clear(previous,components_vector(job.position)) then confirmed=false end
        finish_job(confirmed,t)
    end

    function state:reachable(source,target,radius,t)
        t=finite(t,0)
        radius=finite(radius,0)
        -- Resolve an asynchronously completed query before inspecting its cache.
        -- Otherwise a finished route is discarded and started again immediately.
        self:tick(t)
        local a,b=origin_position(source),origin_position(target)
        if not a or not b or safe_vec_distance(a,b)>radius then return false end
        local old=cache[target]
        if old and t>=old.t and t-old.t < M.CACHE_TTL
            and components_distance(old.origin,a)<1.0
            and components_distance(old.position,b)<0.75
            and old.radius==radius then
            return old.value
        end
        if job and job.target==target then
            if components_distance(job.origin,a)<1.0
                and components_distance(job.position,b)<0.75
                and job.radius==radius then
                return nil
            end
            -- The source, target or requested range changed while the query ran.
            -- Never accept the old result as proof the new route is open.
            if job.astar and GwNavAStar and GwNavAStar.destroy then
                pcall(GwNavAStar.destroy,job.astar)
            end
            job=nil
        end
        local nav=nav_world()
        if not nav then return false end
        if straight_nav_clear(nav,a,b) and physical_segment_clear(a,b) then
            cache[target]={value=true,t=t,origin=copy_components(a),
                position=copy_components(b),radius=radius}
            return true
        end
        if job then return nil end
        if not GwNavAStar or not GwNavAStar.create or not GwNavAStar.start then return false end
        local ok_create,astar=pcall(GwNavAStar.create)
        if not ok_create or not astar then return false end
        local ok_start=pcall(GwNavAStar.start,astar,nav,a,b,nil)
        if not ok_start then
            if GwNavAStar.destroy then pcall(GwNavAStar.destroy,astar) end
            return false
        end
        job={target=target,position=copy_components(b),origin=copy_components(a),radius=radius,started=t,astar=astar}
        return nil
    end
    return state
end

return M
