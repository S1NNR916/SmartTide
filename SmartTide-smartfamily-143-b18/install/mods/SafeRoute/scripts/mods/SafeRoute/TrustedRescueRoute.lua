-- HOTFIX92 - trusted rescue route with conservative nav safety and marker fallback.
-- One native navmesh direct query or bounded asynchronous A*, no movement commands.
local M={}
local ok_queries,NavQueries=pcall(require,"scripts/utilities/nav_queries")
if not ok_queries then NavQueries=nil end
local MAX_RANGE=90
local MAX_NODES=96
local MAX_MARKERS=38
local PATH_TIMEOUT=0.9
local REPLAN_INTERVAL=4.0
local ROSTER_INTERVAL=0.45
-- HOTFIX106: bounded 8-10 Hz status/navigation polling instead of 60+ Hz.
-- The expensive full native path safety validation interval is unchanged.
local ACTIVE_UPDATE_INTERVAL=0.08
local IDLE_UPDATE_INTERVAL=0.10
local CORRIDOR_RECHECK_INTERVAL=0.28
local CORRIDOR_MOVE_THRESHOLD=0.55
local VERIFY_INTERVAL=2.8
local MARKER_SPACE=2.0
local function v(p) return p and Vector3(p.x,p.y,p.z) end
local function xyz(p) return p and {x=p.x,y=p.y,z=p.z} end
local function dist(a,b)
    local x,y,z=a.x-b.x,a.y-b.y,(a.z or 0)-(b.z or 0)
    return math.sqrt(x*x+y*y+z*z)
end
local function position(unit)
    if not unit or not Unit or not Unit.world_position then return nil end
    local ok,pos=pcall(Unit.world_position,unit,1)
    return ok and pos and xyz(pos) or nil
end
local function game_time()
    local tm=Managers and Managers.time
    if not tm or not tm.has_timer or not tm:has_timer("gameplay") then return nil end
    local ok,t=pcall(tm.time,tm,"gameplay")
    return ok and t or nil
end
local function valid_unit(u)
    if not u or not ALIVE or not ALIVE[u] then return false end
    return true
end
local player_unit_status
local function help_needed(u)
    if not valid_unit(u) or not ScriptUnit or not ScriptUnit.has_extension then return false end
    if not player_unit_status then
        -- Lazy load avoids permanently failing if the game utility is not
        -- registered at mod initialisation. Reused after the first success.
        local ok, result=pcall(require,"scripts/utilities/attack/player_unit_status")
        if not ok or type(result)~="table" then return false end
        player_unit_status=result
    end
    local ok,result=pcall(function()
        local ext=ScriptUnit.has_extension(u,"unit_data_system")
        local cs=ext and ext:read_component("character_state")
        if not cs then return false end
        local status=player_unit_status
        if status.is_knocked_down and status.is_knocked_down(cs) then return true end
        if status.requires_allied_interaction_help and status.requires_allied_interaction_help(cs) then return true end
        return false
    end)
    return ok and result==true
end
local function human_player(p)
    if not p or type(p.is_human_controlled)~="function" then return false end
    local ok,result=pcall(p.is_human_controlled,p)
    return ok and result==true
end
local function trusted_human22(p)
    local core=get_mod and get_mod("SmartCombatCore")
    local trust=core and core.trusted_players91
    if not human_player(p) or not trust or type(trust.is_trusted_readonly)~="function" then return false end
    local ok,verdict=pcall(trust.is_trusted_readonly,trust,p)
    return ok and verdict==true
end
local function get_target(own_unit,player_pos,range)
    local pm=Managers and Managers.player
    local core=get_mod and get_mod("SmartCombatCore")
    local trust=core and core.trusted_players91
    if not (pm and pm.players and trust and own_unit and player_pos) then return nil end
    local ok,players=pcall(pm.players,pm)
    if not ok or type(players)~="table" then return nil end
    local choice,best=nil,math.huge
    for _,p in pairs(players) do
        local u=p.player_unit
        -- Skip bots before touching replicated character components.
        -- For real humans, only consult the whitelist when aid is needed.
        if u and u~=own_unit and human_player(p) and help_needed(u)
            and trusted_human22(p) then
            local pos=position(u)
            local d=pos and dist(player_pos,pos)
            if d and d<=range and d<best then
                choice={player=p,unit=u,pos=pos,d=d}
                best=d
            end
        end
    end
    return choice
end
local function nav_world()
    local m=Managers and Managers.state and Managers.state.nav_mesh
    if not m or not m.nav_world then return nil end
    local ok,w=pcall(m.nav_world,m)
    return ok and w or nil
end
local function level_world22()
    local wm=Managers and Managers.world
    if wm and wm.has_world and wm:has_world("level_world") then return wm:world("level_world") end
end
local function physics_world()
    local wm=Managers and Managers.world
    if not (wm and wm.has_world and wm:has_world("level_world")) then return nil end
    local ok,world=pcall(wm.world,wm,"level_world")
    if not ok or not world then return nil end
    local fine,pw=pcall(World.physics_world,world)
    return fine and pw or nil
end
local function projected(nav,p)
    if not (nav and NavQueries and NavQueries.position_on_mesh) then return nil end
    local ok,q=pcall(NavQueries.position_on_mesh,nav,v(p),1.5,2.0)
    if not ok or not q then return nil end
    local pos=xyz(q)
    if dist(pos,p)>2.0 or math.abs(pos.z-p.z)>1.7 then return nil end
    return pos
end
local function physical_clear(pw,a,b)
    if not pw then return false end
    local length=dist(a,b)
    if length<0.10 then return true end
    local dir=Vector3((b.x-a.x)/length,(b.y-a.y)/length,(b.z-a.z)/length)
    local ok,hit=pcall(PhysicsWorld.raycast,pw,Vector3(a.x,a.y,a.z+0.7),
        dir,length,"closest","collision_filter","filter_minion_mover")
    return ok and (hit==nil or hit==false)
end
local function segment_distance(pos,a,b)
    local dx,dy=b.x-a.x,b.y-a.y
    local denom=dx*dx+dy*dy
    if denom<0.001 then return dist(pos,a) end
    local f=math.max(0,math.min(1,((pos.x-a.x)*dx+(pos.y-a.y)*dy)/denom))
    local px,py=a.x+f*dx,a.y+f*dy
    local ddx,ddy=pos.x-px,pos.y-py
    return math.sqrt(ddx*ddx+ddy*ddy)
end
local function near_polyline(pos,route)
    if not route or #route<2 then return false end
    for i=1,#route-1 do
        if segment_distance(pos,route[i],route[i+1])<=2.2 then return true end
    end
    return false
end
local function sample_polyline(points)
    local out,acc={},0
    local travelled=0
    for i=1,#points-1 do
        local a,b=points[i],points[i+1]
        local length=dist(a,b)
        if length>0.001 then
            local at=MARKER_SPACE-(acc%MARKER_SPACE)
            while at<length and #out<MAX_MARKERS-1 do
                local f=at/length
                out[#out+1]={x=a.x+(b.x-a.x)*f,y=a.y+(b.y-a.y)*f,z=a.z+(b.z-a.z)*f}
                at=at+MARKER_SPACE
            end
            acc=acc+length
        end
    end
    if #out<MAX_MARKERS then out[#out+1]=points[#points] end
    return out
end

function M.new(mod,marker_template)
    local NavSafety92=mod:io_dofile("SafeRoute/scripts/mods/SafeRoute/TrustedRescueNavSafety")
    assert(type(NavSafety92)=="table" and type(NavSafety92.validate)=="function", "NavSafety92 missing")
    local s={target=nil,target_pos=nil,route=nil,route_len=0,astar=nil,
        started=0,last_plan=-100,retry_after=0,origin=nil,markers={},element=nil,
        shown_key=nil,shown_mode=nil,world=nil,marker_generation=0,
        last_verify=-100,next_roster=0,cached_target=nil,nav_ref=nil,
        next_update=0,last_update=nil,last_corridor_check=-100,
        last_corridor_pos=nil,screen_gui22=nil,screen_world22=nil,own22=nil,hud22=nil}
    local function marker_element()
        local ui=Managers and Managers.ui
        local hud=ui and ui.get_hud and ui:get_hud()
        return hud and hud:element("HudElementWorldMarkers") or nil
    end
    local function retire_screen22()
        local gui,world=s.screen_gui22,s.screen_world22
        s.screen_gui22,s.screen_world22=nil,nil
        if gui and world and level_world22()==world then pcall(World.destroy_gui,world,gui) end
    end
    function s:draw_hud22(prophet,warning)
        if not mod:is_enabled() or mod:get("trusted_rescue_route91")==false
            or not self.target or not self.cached_target or self.target~=self.cached_target.unit
            or not game_time() or self.world~=level_world22() or self.hud22~=marker_element() then
            retire_screen22();return
        end
        local world=self.world
        if not world or not self.hud22 then retire_screen22();return end
        if self.screen_world22~=world then retire_screen22();self.screen_world22=world end
        if not self.screen_gui22 then self.screen_gui22=World.create_screen_gui(world,"immediate") end
        local gui=self.screen_gui22
        if not gui then return end
        local width,height=Gui.resolution()
        local scale=height/1080
        local count_size=prophet and tonumber(prophet:get("countdown_size")) or 30
        local count_position=prophet and tonumber(prophet:get("countdown_position")) or 30
        local font_size=math.max(1,math.floor((count_size+1)*scale*1.10))
        local font="content/ui/fonts/proxima_nova_bold"
        local lo,hi=Gui.slug_text_extents(gui,"URATUJ",font,font_size)
        local x=(width-(hi.x-lo.x))/2
        local y=height*count_position/100
        -- Draw immediately below the actual warning and its optional bar.
        if warning then y=y+font_size*1.45+(warning.bar and 8*scale or 0) end
        Gui.slug_text(gui,"URATUJ",font,font_size,Vector3(x,y,900),nil,
            Color(255,90,230,110),"shadow",Color(200,0,0,0))
    end
    local function remove_markers()
        s.marker_generation=s.marker_generation+1
        local ev=Managers and Managers.event
        if ev and s.element==marker_element() then
            for _,id in pairs(s.markers) do
                pcall(ev.trigger,ev,"remove_world_marker",id)
            end
        end
        s.markers={}
        s.shown_key=nil
        s.shown_mode=nil
    end
    local function abort_astar()
        if s.astar and GwNavAStar and GwNavAStar.destroy then
            pcall(GwNavAStar.destroy,s.astar)
        end
        s.astar=nil
    end
    local function invalidate()
        abort_astar()
        remove_markers()
        s.route=nil
        s.route_len=0
        s.origin=nil
        s.last_plan=-100
        s.retry_after=0
        s.nav_ref=nil
        s.last_corridor_check=-100
        s.last_corridor_pos=nil
    end
    function s:reset()
        invalidate()
        retire_screen22()
        s.target=nil
        s.target_pos=nil
        s.element=nil
        s.cached_target=nil
        s.next_roster=0
        s.next_update=0
        s.last_update=nil
        s.world,s.own22,s.hud22=nil,nil,nil
    end
    local function show_markers()
        local element=marker_element()
        if not element then remove_markers();return end
        if s.element~=element then
            s.markers={}
            s.shown_key=nil
            s.shown_mode=nil
            s.element=element
        end
        local mode=s.route and "route" or "point"
        if not s.target_pos or (s.shown_key==s.target and s.shown_mode==mode) then return end
        if not (Managers.event and Managers.event.trigger) then return end
        remove_markers()
        element._marker_templates=element._marker_templates or {}
        element._marker_templates[marker_template.name]=marker_template
        local dots=mode=="route" and sample_polyline(s.route) or {s.target_pos}
        local generation=s.marker_generation
        local icon=mode=="route" and "content/ui/materials/hud/interactions/icons/location"
            or "content/ui/materials/hud/interactions/icons/attention"
        for i=1,#dots do
            local key=i
            local p=dots[i]
            local data={color=mode=="route" and {90,230,110} or {240,195,80},
                icon=icon,size=i==#dots and 63 or 42, trusted_rescue22=true,
                check_line_of_sight=mode=="route",max_distance=90,
                label=i==#dots and "URATUJ" or ""}
            pcall(Managers.event.trigger,Managers.event,"add_world_marker_position",marker_template.name,
                Vector3(p.x,p.y,p.z+0.55),function(id)
                    if generation==s.marker_generation then
                        s.markers[key]=id
                    else
                        local ev=Managers and Managers.event
                        if ev and ev.trigger and element==marker_element() then pcall(ev.trigger,ev,"remove_world_marker",id) end
                    end
                end,data)
        end
        s.shown_key=s.target
        s.shown_mode=mode
    end
    local function set_route(route,length,nav,pw)
        if not route or #route<2 or length>MAX_RANGE*1.3 then return false end
        local ok=NavSafety92.validate(nav,pw,route,NavQueries,Vector3,physical_clear)
        if not ok then return false end
        s.route=route
        s.route_len=length
        s.nav_ref=nav
        s.last_verify=game_time() or 0
        remove_markers()
        return true
    end
    local function begin_route(from,to,t)
        invalidate()
        s.origin=from
        s.last_plan=t
        s.retry_after=t+REPLAN_INTERVAL
        local nav=nav_world()
        local pw=physics_world()
        if not (nav and pw) then return end
        local a,b=projected(nav,from),projected(nav,to)
        if not a or not b or dist(a,b)>MAX_RANGE*1.3 then return end
        if NavQueries and NavQueries.ray_can_go then
            local ok,pass=pcall(NavQueries.ray_can_go,nav,v(a),v(b),nil,0.9,1.0)
            if ok and pass==true and physical_clear(pw,a,b) then
                if set_route({a,b},dist(a,b),nav,pw) then return end
            end
        end
        if not (GwNavAStar and GwNavAStar.create and GwNavAStar.start) then return end
        local ok,astar=pcall(GwNavAStar.create)
        if ok and astar then
            local started, accepted=pcall(GwNavAStar.start,astar,nav,v(a),v(b),nil)
            if started and accepted~=false then
                s.astar=astar
                s.started=t
                s.astar_from=a
                s.astar_to=b
            elseif GwNavAStar.destroy then pcall(GwNavAStar.destroy,astar) end
        end
    end
    local function finish_route(t)
        if not s.astar then return end
        if t-s.started>PATH_TIMEOUT then abort_astar();return end
        local a=s.astar
        local ok,done=pcall(GwNavAStar.processing_finished,a)
        if not ok then abort_astar();return end
        if not done then return end
        local fine,found=pcall(GwNavAStar.path_found,a)
        if fine and found then
            local yes,n=pcall(GwNavAStar.node_count,a)
            if yes and n and n>=1 and n<=MAX_NODES then
                local path={s.astar_from}
                local previous=s.astar_from
                local length=0
                local pw=physics_world()
                local valid=pw~=nil
                for i=1,n do
                    local good,node=pcall(GwNavAStar.node_at_index,a,i)
                    local pos=good and node and xyz(node)
                    if not pos or not physical_clear(pw,previous,pos) then valid=false;break end
                    length=length+dist(previous,pos)
                    if length>MAX_RANGE*1.3 then valid=false;break end
                    if dist(previous,pos)>0.12 then path[#path+1]=pos end
                    previous=pos
                end
                if valid and physical_clear(pw,previous,s.astar_to) then
                    length=length+dist(previous,s.astar_to)
                    path[#path+1]=s.astar_to
                    set_route(path,length,nav_world(),pw)
                end
            end
        end
        abort_astar()
    end
    function s:update()
        if mod:get("trusted_rescue_route91")==false then self:reset();return end
        local t=game_time()
        if not t then self:reset();return end
        local world,hud=level_world22(),marker_element()
        if not world or not hud then self:reset();return end
        if s.world~=world or s.hud22~=hud or (s.last_update and t < s.last_update) then self:reset() end
        s.world,s.hud22=world,hud
        if t < s.next_update then return end
        s.last_update=t
        s.next_update=t+(s.target and ACTIVE_UPDATE_INTERVAL or IDLE_UPDATE_INTERVAL)
        local pm=Managers and Managers.player
        local own=nil
        if pm and pm.local_player_safe then
            local ok,p=pcall(pm.local_player_safe,pm,1)
            if ok then own=p end
        end
        local own_unit=own and own.player_unit
        local pos=position(own_unit)
        if not pos or not valid_unit(own_unit) then self:reset();return end
        if s.own22 and s.own22~=own_unit then self:reset() end
        s.own22,s.world,s.hud22=own_unit,world,hud
        local max_range=math.min(MAX_RANGE,math.max(15,tonumber(mod:get("trusted_rescue_route_range91")) or 80))
        if t>=s.next_roster then
            s.cached_target=get_target(own_unit,pos,max_range)
            s.next_roster=t+ROSTER_INTERVAL
        end
        local target=s.cached_target
        if not target then
            if s.target or s.astar or s.route or next(s.markers) then self:reset() end
            return
        end
        local live_pos=position(target.unit)
        if not live_pos or dist(pos,live_pos)>max_range or not valid_unit(target.unit)
            or target.player.player_unit~=target.unit or not help_needed(target.unit)
            or not trusted_human22(target.player) then
            self:reset()
            return
        end
        target.pos=live_pos
        if s.target~=target.unit then
            self:reset()
            s.own22,s.world,s.hud22=own_unit,world,hud
            s.target=target.unit
            s.target_pos=target.pos
            s.cached_target=target
            s.next_roster=t+ROSTER_INTERVAL
        end
        if s.target_pos and dist(s.target_pos,target.pos)>1.8 then
            invalidate()
            s.target_pos=target.pos
        end
        if s.astar then finish_route(t) end
        -- Corridor math can inspect up to 96 segments: only repeat after
        -- visible movement or a short expiry, never on every render frame.
        if s.route and t-s.last_plan>1.2
            and (t-s.last_corridor_check>=CORRIDOR_RECHECK_INTERVAL
                or not s.last_corridor_pos
                or dist(pos,s.last_corridor_pos)>=CORRIDOR_MOVE_THRESHOLD) then
            s.last_corridor_check=t
            s.last_corridor_pos=pos
            if not near_polyline(pos,s.route) then invalidate() end
        end
        if s.route and t-s.last_verify>=VERIFY_INTERVAL then
            s.last_verify=t
            local nav=nav_world()
            local pw=physics_world()
            -- Recheck supporting ground and bidirectional walkability as
            -- moving platforms and temporary bridges may disappear.
            if not nav or nav~=s.nav_ref or not pw
                or not NavSafety92.validate(nav,pw,s.route,NavQueries,Vector3,physical_clear) then
                invalidate()
                s.retry_after=t+REPLAN_INTERVAL
            end
        end
        if not s.route and not s.astar and t>=s.retry_after then
            begin_route(pos,target.pos,t)
        end
        -- Even when no verified route exists, show only the teammate marker.
        show_markers()
    end
    return s
end
return M
