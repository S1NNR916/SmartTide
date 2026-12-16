-- HOTFIX90 - native pillar cover overlay and bounded asynchronous navmesh routes.
-- Does not issue movement commands. Optional boundary guard is isolated in get("move")
-- and OFF by default. No continuous map scans or continuous A* restarts.
local mod = get_mod("prophet_safe_zone")
local S = mod.psz
local G = S.cover_geometry
local ok_queries, NavQueries = pcall(require,"scripts/utilities/nav_queries")
if not ok_queries then NavQueries = nil end

local N = {}
local TWO_PI = math.pi*2
local COVER_MARGIN = 0.28
local ROUTE_MAX_NODES = 96
local ROUTE_MAX_LEN = 75
local ASTAR_TIMEOUT = 0.9
local ASTAR_LIMIT = 7
local SAMPLE_COUNT = 10 -- HOTFIX105: shading tessellation only, NOT the cover collision or route geometry
local state = {
    key = nil, shapes = {}, sample = {}, edge_quads = {}, goal = nil, fallback = nil,
    route = nil, route_len = nil, candidate_jobs = nil, job_index = 1,
    pending = nil, used_astar = 0, plan_origin = nil, plan_t = -100,
    retry_t = 0, inside = false, threat = false, center = nil,
    cover = nil, last_pos = nil, world_gui_disabled = false,
    warning_until = 0, was_inside = false, overlay_world = nil,
    marker_ids = {}, marker_element = nil, marker_generation = 0,
    marker_route_ref = nil, marker_progress = nil,
}

-- Same native HUD marker definition, 2 m spacing and green as SafeRoute.
local function marker_element95()
    local ui = Managers and Managers.ui
    local hud = ui and ui.get_hud and ui:get_hud()
    return hud and hud:element("HudElementWorldMarkers") or nil
end
local function clear_route_markers95()
    local ev = Managers and Managers.event
    if ev and state.marker_element == marker_element95() then
        for _, id in pairs(state.marker_ids) do
            pcall(ev.trigger,ev,"remove_world_marker",id)
        end
    end
    state.marker_generation=state.marker_generation+1
    state.marker_ids={}
    state.marker_route_ref=nil
    state.marker_progress=nil
    state.marker_element=nil
end
local function finite(n)
    return type(n)=="number" and n==n and n~=math.huge and n~=-math.huge
end
local function vcopy(v)
    return v and {x=v.x,y=v.y,z=v.z or 0} or nil
end
local function vec(v)
    return Vector3(v.x,v.y,v.z or 0)
end
local function distance(a,b)
    return G.euclid(a,b)
end
local function nav_world()
    local m = Managers and Managers.state and Managers.state.nav_mesh
    if not m or not m.nav_world then return nil end
    local ok,w=pcall(m.nav_world,m)
    return ok and w or nil
end
local function phys_world()
    local world = S.level_world and S.level_world()
    if not world then return nil end
    local ok,pw=pcall(World.physics_world,world)
    return ok and pw or nil
end
local function projected(nav,p)
    if not (nav and NavQueries and NavQueries.position_on_mesh) then return nil end
    local ok,r=pcall(NavQueries.position_on_mesh,nav,vec(p),1.5,2.0)
    if not ok or not r then return nil end
    if math.abs(r.x-p.x)>0.25 or math.abs(r.y-p.y)>0.25 then return nil end
    if math.abs(r.z-p.z)>2.0 then return nil end
    return vcopy(r)
end
local function physical_clear(pw,a,b)
    if not pw then return false end
    local dx,dy,dz=b.x-a.x,b.y-a.y,b.z-a.z
    local len=math.sqrt(dx*dx+dy*dy+dz*dz)
    if len<0.12 then return true end
    local ok,hit=pcall(PhysicsWorld.raycast,pw,Vector3(a.x,a.y,a.z+0.75),
        Vector3(dx/len,dy/len,dz/len),len,"closest","collision_filter","filter_minion_mover")
    return ok and (hit==nil or hit==false)
end
local function nav_direct(nav,pw,a,b)
    if not (NavQueries and NavQueries.ray_can_go) then return false end
    local ok,can=pcall(NavQueries.ray_can_go,nav,vec(a),vec(b),nil,0.9,1.0)
    return ok and can==true and physical_clear(pw,a,b)
end
local function destroy_astar()
    if state.pending and state.pending.astar and GwNavAStar and GwNavAStar.destroy then
        pcall(GwNavAStar.destroy,state.pending.astar)
    end
    state.pending=nil
end
local function reset_plan()
    clear_route_markers95()
    destroy_astar()
    state.route=nil
    state.route_len=nil
    state.goal=nil
    state.candidate_jobs=nil
    state.job_index=1
    state.used_astar=0
    state.plan_origin=nil
end
local function reset()
    reset_plan()
    state.key=nil
    state.shapes={}
    state.sample={}
    state.edge_quads={}
    state.fallback=nil
    state.inside=false
    state.was_inside=false
    state.threat=false
    state.center=nil
    state.cover=nil
    state.last_pos=nil
    state.warning_until=0
    state.world_gui_disabled=false
    state.overlay_world=nil
end
N.reset=reset

local function color(alpha)
    return Color(alpha,90,230,110)
end
local function ray_floor(pw,x,y,z)
    if not pw then return z end
    local ok,hit,pos=pcall(PhysicsWorld.raycast,pw,
        Vector3(x,y,z+2.5),Vector3.down(),6,"closest",
        "collision_filter","filter_player_mover")
    return ok and hit and pos and pos.z or z
end
local function build_shapes(center, teeth, cover)
    state.shapes={}
    state.sample={}
    state.edge_quads={}
    -- Physics world is stable for this one geometry build. Avoid 30+ repeated
    -- manager lookups and pcall on every static pillar reshuffle.
    local pw=phys_world()
    for i=1,#teeth do
        local sh=G.tooth(center,teeth[i])
        if sh then
            state.shapes[#state.shapes+1]=sh
            local strips={}
            for j=0,SAMPLE_COUNT do
                local along=0.75+(cover.length-1.5)*j/SAMPLE_COUNT
                local hw=G.half_width(along,cover,COVER_MARGIN)
                local row={}
                for k=1,3 do
                    local lateral=(k-2)*hw
                    local point=G.point(sh,along,lateral)
                    point.z=ray_floor(pw,point.x,point.y,sh.z)+0.10
                    row[#row+1]=point
                end
                strips[#strips+1]=row
            end
            state.sample[#state.sample+1]=strips
            -- Keep numeric edge vertices between frames; engine Vector3 values
            -- are constructed only in the actual Gui.triangle draw callback.
            -- This avoids per-frame table allocations for every rim segment.
            local edges={}
            local w=0.16
            for j=1,#strips-1 do
                local a,b=strips[j],strips[j+1]
                local sides={}
                for k=1,2 do
                    local index=k==1 and 1 or 3
                    local sign=k==1 and -1 or 1
                    local from,to=a[index],b[index]
                    local dx,dy=sign*sh.vx*w,sign*sh.vy*w
                    local outer_from={x=from.x+dx,y=from.y+dy,z=from.z+0.012}
                    local outer_to={x=to.x+dx,y=to.y+dy,z=to.z+0.012}
                    sides[k]={from,outer_from,outer_to,to}
                end
                edges[j]=sides
            end
            state.edge_quads[#state.edge_quads+1]=edges
        end
    end
end
local function signature(center,teeth)
    local chunks={string.format("%.1f:%.1f",center.x,center.y)}
    for i=1,#teeth do
        local p=teeth[i]
        chunks[#chunks+1]=string.format("%.2f,%.2f,%.2f",p.x,p.y,p.z or 0)
    end
    table.sort(chunks)
    return table.concat(chunks,"|")
end
local function covered(x,y,margin)
    for i=1,#state.shapes do
        if G.inside(x,y,state.shapes[i],state.cover,margin or 0) then return true end
    end
    return false
end
-- Closest projection onto the polyline, not the closest *waypoint*.
-- On a long, straight path the nearest waypoint may be many metres away.
local function nearest_segment(p,route)
    if not route or #route<2 then return nil,math.huge,nil end
    local best_i,best_d2,best_proj=nil,math.huge,nil
    for i=1,#route-1 do
        local a,b=route[i],route[i+1]
        local dx,dy=b.x-a.x,b.y-a.y
        local len2=dx*dx+dy*dy
        if len2>0.001 then
            local alpha=math.max(0,math.min(1,
                ((p.x-a.x)*dx+(p.y-a.y)*dy)/len2))
            local x,y=a.x+alpha*dx,a.y+alpha*dy
            local px,py=p.x-x,p.y-y
            local d2=px*px+py*py
            if d2<best_d2 then
                best_i,best_d2=i,d2
                best_proj={x=x,y=y,z=a.z+alpha*(b.z-a.z)}
            end
        end
    end
    return best_i,math.sqrt(best_d2),best_proj
end
local function within_route(p,route)
    local _,distance_to_polyline=nearest_segment(p,route)
    return distance_to_polyline<=2.1
end

local function choose_fallback(p)
    local goals=G.candidates(p.x,p.y,state.center,state.last_teeth,state.cover,0.45)
    state.fallback=goals[1]
end
local function set_best_route(points,length,goal)
    if #points<2 or not finite(length) or length>ROUTE_MAX_LEN then return end
    if not state.route or length<state.route_len-0.1 then
        state.route=points
        state.route_len=length
        state.goal=vcopy(goal)
    end
end
local function start_plan(p,t)
    reset_plan()
    state.plan_t=t
    state.plan_origin=vcopy(p)
    state.retry_t=t+5.0
    choose_fallback(p)
    local nav=nav_world()
    local pw=phys_world()
    if not nav or not pw then return end
    local start=projected(nav,p)
    if not start then return end
    local candidates=G.candidates(p.x,p.y,state.center,state.last_teeth,state.cover,0.45)
    local pending_candidates={}
    local direct_tests=0
    for i=1,#candidates do
        local c=candidates[i]
        if i>54 then break end
        -- Do not query absurdly far away when arena nav data isn't loaded.
        if c.dist2<=ROUTE_MAX_LEN*ROUTE_MAX_LEN then
            local dest=projected(nav,c)
            if dest and covered(dest.x,dest.y,0.36) then
                local length=distance(start,dest)
                if not state.route or length<state.route_len then
                    direct_tests=direct_tests+1
                    if nav_direct(nav,pw,start,dest) then
                        set_best_route({start,dest},length,dest)
                    elseif #pending_candidates<14 then
                        pending_candidates[#pending_candidates+1]={start=start,goal=dest,optimistic=length}
                    end
                end
            end
        end
    end
    table.sort(pending_candidates,function(a,b)return a.optimistic<b.optimistic end)
    state.candidate_jobs=pending_candidates
end
local function finish_astar(now)
    local j=state.pending
    if not j then return end
    local astar=j.astar
    local ok,finished=pcall(GwNavAStar.processing_finished,astar)
    if not ok or now-j.started>ASTAR_TIMEOUT then destroy_astar();return end
    if not finished then return end
    local good,found=pcall(GwNavAStar.path_found,astar)
    if good and found then
        local done,count=pcall(GwNavAStar.node_count,astar)
        if done and count and count>=2 and count<=ROUTE_MAX_NODES then
            local pts={vcopy(j.start)}
            local total=0
            local last=j.start
            local verified=true
            local pw=phys_world()
            for i=1,count do
                local okp,wp=pcall(GwNavAStar.node_at_index,astar,i)
                local node=okp and wp and vcopy(wp)
                if not node then verified=false;break end
                local step=distance(last,node)
                total=total+step
                if total>ROUTE_MAX_LEN or not physical_clear(pw,last,node) then
                    verified=false;break
                end
                if step>0.15 then pts[#pts+1]=node end
                last=node
            end
            if verified then
                local enddist=distance(last,j.goal)
                total=total+enddist
                if total<=ROUTE_MAX_LEN and physical_clear(pw,last,j.goal) then
                    pts[#pts+1]=vcopy(j.goal)
                    set_best_route(pts,total,j.goal)
                end
            end
        end
    end
    destroy_astar()
end
local function step_astar(t)
    if not (GwNavAStar and GwNavAStar.create and GwNavAStar.start) then return end
    if state.pending then finish_astar(t);return end
    if state.used_astar>=ASTAR_LIMIT then return end
    local candidates=state.candidate_jobs or {}
    local nav=nav_world()
    if not nav then return end
    while state.job_index<=#candidates do
        local c=candidates[state.job_index]
        state.job_index=state.job_index+1
        if not state.route or c.optimistic<state.route_len-0.1 then
            local ok,astar=pcall(GwNavAStar.create)
            if ok and astar then
                local oks=pcall(GwNavAStar.start,astar,nav,vec(c.start),vec(c.goal),nil)
                if oks then
                    state.pending={astar=astar,started=t,start=c.start,goal=c.goal}
                    state.used_astar=state.used_astar+1
                    return
                end
                if GwNavAStar.destroy then pcall(GwNavAStar.destroy,astar) end
            end
        end
    end
end
local function draw_quad(gui,a,b,c,d,paint)
    Gui.triangle(gui,vec(a),vec(b),vec(c),1,paint)
    Gui.triangle(gui,vec(a),vec(c),vec(d),1,paint)
end
local function paint_cover(render)
    if not mod:get("show_cover_area") or state.world_gui_disabled then return end
    local gui=render.world_gui
    local main=color(48)
    local rim=color(155)
    local ok=pcall(function()
        for i=1,#state.sample do
            local rows=state.sample[i]
            for j=1,#rows-1 do
                local a,b=rows[j],rows[j+1]
                draw_quad(gui,a[1],a[2],b[2],b[1],main)
                draw_quad(gui,a[2],a[3],b[3],b[2],main)
                -- Reuse the edge strips calculated when the pillar layout
                -- changed; do not allocate four temporary tables per frame.
                local edge_pair=state.edge_quads[i][j]
                local left,right=edge_pair[1],edge_pair[2]
                draw_quad(gui,left[1],left[2],left[3],left[4],rim)
                draw_quad(gui,right[1],right[2],right[3],right[4],rim)
            end
        end
    end)
    if not ok then
        state.world_gui_disabled=true
        mod:warning(mod:localize("msg_cover_paint_failed"))
    end
end
-- HOTFIX95: HUD dots, no ground-space green strips. A marker is created
-- only from a navmesh + physics verified route; never guess through walls.
local function paint_route(render,p)
    if not mod:get("show_safe_route") or not state.route then
        if state.marker_route_ref then clear_route_markers95() end
        return
    end
    local route=state.route
    local segment_index,off,projection=nearest_segment(p,route)
    if not segment_index or off>2.1 or not projection then
        if state.marker_route_ref then clear_route_markers95() end
        return
    end
    local remaining=distance(projection,route[segment_index+1])
    for i=segment_index+1,#route-1 do
        remaining=remaining+distance(route[i],route[i+1])
    end
    state.remaining_len=remaining
    local element=marker_element95()
    if not element or not Managers or not Managers.event then
        if state.marker_route_ref then clear_route_markers95() end
        return
    end
    -- Refresh only after ~2 m of progress or route/HUD replacement.
    local progress_bucket=math.floor(remaining/2.0)
    if state.marker_route_ref==route and state.marker_element==element
        and state.marker_progress==progress_bucket then return end
    clear_route_markers95()
    local safe_route=get_mod and get_mod("SafeRoute")
    local ok_template,template=pcall(function()
        return element._marker_templates and element._marker_templates["SafeRoute_marker"]
            or safe_route and safe_route:io_dofile("SafeRoute/scripts/mods/SafeRoute/SafeRoute_marker")
    end)
    if not ok_template or type(template)~="table" or not template.name then return end
    element._marker_templates=element._marker_templates or {}
    element._marker_templates[template.name]=template
    local points={projection}
    for i=segment_index+1,#route do points[#points+1]=route[i] end
    local dots={}
    local total=0
    local spacing=2.0
    for i=1,#points-1 do
        local a,b=points[i],points[i+1]
        local length=distance(a,b)
        if length>0.01 then
            local at=spacing-(total%spacing)
            while at<=length and #dots<37 do
                local k=at/length
                dots[#dots+1]={x=a.x+(b.x-a.x)*k,
                    y=a.y+(b.y-a.y)*k,z=a.z+(b.z-a.z)*k}
                at=at+spacing
            end
            total=total+length
        end
    end
    if #dots<38 and remaining>0.5 then dots[#dots+1]=route[#route] end
    local generation=state.marker_generation
    state.marker_route_ref=route
    state.marker_element=element
    state.marker_progress=progress_bucket
    for i=1,#dots do
        local key=i
        local point=dots[i]
        local data={color={90,230,110},size=28, -- floor(26*1.10)
            icon="content/ui/materials/hud/interactions/icons/location",
            label="",check_line_of_sight=true,max_distance=90}
        pcall(Managers.event.trigger,Managers.event,"add_world_marker_position",
            template.name,Vector3(point.x,point.y,point.z+0.60),function(id)
                if generation==state.marker_generation and marker_element95()==element then
                    state.marker_ids[key]=id
                else
                    local ev=Managers and Managers.event
                    if ev then pcall(ev.trigger,ev,"remove_world_marker",id) end
                end
            end,data)
    end
end

local function draw_status(render,t,p)
    if not render.screen_gui then return end
    local msg, tint
    if state.warning_until>t and mod:get("warn_leaving_cover") then
        msg=mod:localize("hud_leaving_cover")
        tint=Color(255,255,160,80)
    elseif state.inside and mod:get("show_cover_status") and state.threat then
        msg=mod:localize("hud_in_cover")
        tint=Color(235,60,240,130)
    elseif not state.inside and state.threat and mod:get("show_cover_status") then
        msg=mod:localize("hud_find_cover")
        tint=Color(240,255,204,100)
    end
    if msg then
        local gui=render.screen_gui
        local width,height=Gui.resolution()
        local scale=height/1080
        local size=math.max(16,math.floor(19*scale*1.10)) -- rounded down
        local min,max=Gui.slug_text_extents(gui,msg,S.font,size)
        local x=(width-(max.x-min.x))/2
        local y=height*0.67
        Gui.slug_text(gui,msg,S.font,size,Vector3(x,y,S.text_layer),nil,tint,"shadow",Color(210,0,0,0))
    end
    if mod:get("show_route_eta") and not state.inside and state.route_len
        and state.route and within_route(p,state.route) and state.warning_until<=t then
        local dist=math.max(0,state.remaining_len or state.route_len)
        local eta=dist/4.5
        local line=string.format(mod:localize("hud_route_eta"),math.floor(dist+0.5),eta)
        local gui=render.screen_gui
        local width,height=Gui.resolution()
        local size=math.max(1,math.floor(17*height/1080*1.10))
        local min,max=Gui.slug_text_extents(gui,line,S.font,size)
        Gui.slug_text(gui,line,S.font,size,Vector3((width-(max.x-min.x))/2,height*0.72,S.text_layer),nil,Color(225,90,235,125),"shadow",Color(210,0,0,0))
    end
end

function N.update(t,player_pos,center,teeth,cover,danger,render)
    if not player_pos or not center or #teeth==0 then
        if state.key~=nil then reset() end
        return
    end
    local key=signature(center,teeth)
    if key~=state.key or state.overlay_world~=(render and render.world) then
        reset()
        state.key=key
        state.overlay_world=render and render.world
        state.center=vcopy(center)
        state.last_teeth=teeth
        state.cover=cover
        build_shapes(center,teeth,cover)
    end
    state.threat=danger==true
    local was=state.inside
    state.inside=covered(player_pos.x,player_pos.y,0)
    if was and not state.inside and state.threat then
        state.warning_until=t+0.8
    end
    state.last_pos=vcopy(player_pos)
    if state.inside then
        if state.route or state.pending then reset_plan() end
    elseif state.threat and mod:get("show_safe_route") then
        if not state.plan_origin
            or (state.route and not within_route(player_pos,state.route) and t>=state.plan_t+1.5)
            or (not state.route and not state.pending and t>=state.retry_t) then
            start_plan(player_pos,t)
        end
        step_astar(t)
    else
        reset_plan()
        if not state.fallback then choose_fallback(player_pos) end
    end
    if render and state.threat then
        paint_cover(render)
        if not state.inside then paint_route(render,player_pos) end
        draw_status(render,t,player_pos)
    end
end
function N.in_cover() return state.inside end
function N.threat() return state.threat end
function N.has_route() return state.route~=nil end
function N.guidance_goal() return state.goal or state.fallback end
function N.current() return state end

-- Optional input boundary guard: OFF by default. Never auto-walks the player.
-- Only suppresses input predicted to leave confirmed protection. Sprint and
-- dodge bypass the guard so the user can always escape an emergency.
local INPUT_PATH="scripts/extension_systems/input/player_unit_input_extension"
mod:hook_require(INPUT_PATH,function(klass)
    if not klass or klass.__psz90_boundary_hooked then return end
    klass.__psz90_boundary_hooked=true
    mod:hook(klass,"get",function(func,self,action)
        local value=func(self,action)
        if action~="move" or mod:get("lock_cover_movement")~=true then return value end
        if not state.inside or not state.threat or not state.center then return value end
        local pl=Managers.player and Managers.player:local_player(1)
        if not pl or self._player~=pl or not state.last_pos then return value end
        if not value or not finite(value.x) or not finite(value.y) then return value end
        if value.x*value.x+value.y*value.y<0.001 then return value end
        local human=self._human_unit_input
        if human and human.get then
            for _,k in ipairs({"dodge","jump","sprint","sprint_hold"}) do
                local ok,pressed=pcall(human.get,human,k)
                if ok and pressed==true then return value end
            end
        end
        local unit=pl.player_unit
        if not unit or not Unit.alive(unit) then return value end
        local camera=Managers.state and Managers.state.camera
        local ok,rotation
        if camera and pl.viewport_name then
            ok,rotation=pcall(camera.camera_rotation,camera,pl.viewport_name)
        end
        if not ok or not rotation then
            ok,rotation=pcall(Unit.world_rotation,unit,1)
        end
        if not ok or not rotation then return value end
        local f=Quaternion.forward(rotation)
        local len=math.sqrt(f.x*f.x+f.y*f.y)
        if len<0.001 then return value end
        local fx,fy=f.x/len,f.y/len
        local wx=fy*value.x+fx*value.y
        local wy=-fx*value.x+fy*value.y
        local px=state.last_pos.x+wx*0.8
        local py=state.last_pos.y+wy*0.8
        if not covered(px,py,0.25) then
            return Vector3(0,0,0)
        end
        return value
    end)
end)

return N
