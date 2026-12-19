local mod=get_mod("SmartPuzzleSolver")
local prefix="SmartPuzzleSolver/scripts/mods/SmartPuzzleSolver/"
local A=mod:io_dofile(prefix.."NativeAdapter")
local settings=require("scripts/settings/minigame/minigame_settings")
local registry={}
for k,name in pairs({balance="Balance",decode_symbols="DecodeSymbols",decode_search="DecodeSearch",frequency="Frequency",drill="Drill",expedition_map="ExpeditionMap"}) do
    registry[k]=mod:io_dofile(prefix.."solvers/"..name)(A,settings)
end
local fences=type(mod.persistent_table)=="function" and mod:persistent_table("next42_native_fences") or {}
fences.puzzles=fences.puzzles or setmetatable({}, {__mode="k"})
fences.servo=fences.servo or setmetatable({}, {__mode="k"})
fences.decode_generations8=fences.decode_generations8 or setmetatable({}, {__mode="k"})
fences.search_generations65=fences.search_generations65 or setmetatable({}, {__mode="k"})
local session=mod:io_dofile(prefix.."Session").new(A,registry,settings,fences.puzzles,fences.decode_generations8,fences.search_generations65)
local function commander() return get_mod("SmartPetCommander") end
local servo=mod:io_dofile(prefix.."ServoAdapter").new({
    request=function(target,owner)
        local p=commander()
        if p and p:is_enabled() and p.prefer_servo_hack_for_data_interrogator then
            return p.prefer_servo_hack_for_data_interrogator(target,owner)
        end
        return false
    end,
    status=function(target,owner,serial)
        local p=commander()
        if p and p:is_enabled() and p.puzzle_handoff_status39 then
            return p.puzzle_handoff_status39(target,owner,serial)
        end
        return "UNAVAILABLE"
    end,
    observe=function(target,owner)
        local p=commander()
        return p and p:is_enabled() and p.puzzle_decoder_observation42 and p.puzzle_decoder_observation42(target,owner) or "UNAVAILABLE"
    end,
    release=function(target,owner,serial)
        local p=commander()
        if p and p.release_puzzle_handoff39 then return p.release_puzzle_handoff39(target,owner,serial) end
        return false
    end,
},fences.servo)
local enabled=false
local perf={on=false,frames=0,total=0,max=0,over1=0,bins={}}
local function record_cpu(seconds)
    local ms=seconds*1000;perf.frames=perf.frames+1;perf.total=perf.total+ms
    perf.max=math.max(perf.max,ms);if ms>1 then perf.over1=perf.over1+1 end
    local bin=math.min(1000,math.floor(ms*100));perf.bins[bin]=(perf.bins[bin] or 0)+1
end
local options={}
local function old_conflict()
    local old=get_mod("AuspexHelper")
    return old and old:is_enabled()
end
local gate_report_r8,last_gate_report_r8,last_rejected_report_r8
local function gate_summary_r8(reason,kind,event,current,counts)
    local stage=current and current.stage
    local interesting=kind~=nil or (reason~="STATE_NOT_MINIGAME" and reason~="NO_LOCAL_PLAYER"
        and reason~="LOCAL_UNIT_UNAVAILABLE" and reason~="STATE_MACHINE_UNKNOWN" and reason~="DISABLED")
    if not interesting and not event then gate_report_r8=nil;return end
    gate_report_r8={reason=reason,kind=kind,stage=stage,pending=current and (current.pending~=nil or current.move_pending~=nil) or false,counts=counts}
    local now=A.clock()
    local rejected_due=not kind and A.finite(now) and (not last_rejected_report_r8
        or now<last_rejected_report_r8 or now-last_rejected_report_r8>=1)
    if event or rejected_due then
        if rejected_due then last_rejected_report_r8=now end
        -- Immediate begin/end; rate-limited rejected local context plus
        -- accumulated transition counters. No session identifiers.
        mod:info("Puzzle39 R8 event=%s kind=%s stage=%s gate=%s decisions=%d presses=%d moves=%d ack=%d complete=%d",
            tostring(event or "GATE"),tostring(kind or "UNKNOWN"),tostring(stage),reason,session.decisions,
            session.presses,session.move_requests,session.acknowledged,session.completed)
    end
end
local input=mod:io_dofile(prefix.."InputOwner").new(A,session,servo,{
    enabled=function() return enabled and options.enable_mod_override end,
    context=A.local_context,
    observe_gate=gate_summary_r8,
    is_local=function(h)
        local pm=Managers.player;local p=pm and pm.local_player_safe and pm:local_player_safe(1)
        return p and h._player==p
    end,
    kind_enabled=function(k) return options[k]==true end,
    locked_inputs=function() local ui=Managers.ui;return ui and ui:inputs_in_use() end,
    servo_enabled=function()return options.servo end,
    report_error=function(e)mod:warning("SmartPuzzleSolver plan suspended: %s",tostring(e))end,
})
function mod.owns_input39(handler,service)
    return input:owns_native136(handler,service) or (input.scope==service and input.entry~=nil and handler and handler._player and handler._player.player_unit==input.owner)
end
local outline=require("scripts/settings/outline/outline_settings").PropOutlineExtension
local scanner_searching
local added_outlines={}
-- A distinct local outline key, never change the native scanning_confirm definition.
local scanner_key="smartpuzzle_scanning40"
local scanner_style
local style_conflict_reported=false
local function restore_style()
    if outline and outline[scanner_key]==scanner_style then outline[scanner_key]=nil end
    scanner_style=nil
end
local function apply_style()
    if not outline or not outline.scanning_confirm then return end
    if outline[scanner_key]~=nil then
        if not style_conflict_reported then mod:warning("Scanner overlay suspended: outline key is already owned");style_conflict_reported=true end
        return
    end
    style_conflict_reported=false
    scanner_style={}
    for k,v in pairs(outline.scanning_confirm) do scanner_style[k]=v end
    scanner_style.priority=math.max(scanner_style.priority or 1,outline.scanning and outline.scanning.priority or 2)+1
    scanner_style.material_layers={"scanning"}
    scanner_style.override_global_visibility=false
    -- No direct material write: the prop layers are shared with native scanner.
    scanner_style.color=nil
    outline[scanner_key]=scanner_style
end
local function local_player()
    local core=get_mod("SmartCombatCore")
    local api=core and (not core.is_enabled or core:is_enabled()) and core.smart_api
    if api and api.forecast_local_player then return api:forecast_local_player() end
    local pm=Managers.player;return pm and pm.local_player_safe and pm:local_player_safe(1)
end
local function scan_ext(u)
    local e=ScriptUnit.has_extension(u,"mission_objective_zone_scannable_system")
    if not e then return nil,nil end
    if e:is_active() then return e,true end
    return nil,false
end
local scanner_zones47=mod:io_dofile(prefix.."ScannerZoneSnapshot").new()
local scanner_player_unit,scanner_interactor
local retired_scanner_contexts=setmetatable({},{__mode="k"})
local function report_scanner_r8(scanner,event)
    local targets,owned,visible,priority,eligible=scanner:summary_r8()
    local reasons={}
    for key,count in pairs(scanner.reasons) do reasons[#reasons+1]=key.."="..tostring(count) end
    table.sort(reasons)
    mod:info("SCANNER43 R8 event=%s scans=%d changes=%d visibility_reads=%d ensure=%d targets=%d owned=%d layers_visible=%d native_priority=%d eligible=%d always=%s reasons=%s",
        event,scanner.scans,scanner.changes,scanner.visibility_reads,scanner.ensure_calls,targets,owned,visible,priority,eligible,tostring(options.always),table.concat(reasons,","))
end
local scanner=mod:io_dofile(prefix.."ScannerOverlay").new({
    end_context=function(scanner) report_scanner_r8(scanner,"CONTEXT_END") end,
    alive=function(u)return ALIVE[u]end,
    collect=function(zones)return scanner_zones47:refresh(zones)end,
    zone_active=function(zones)
        local active=scanner_zones47:zone_active(zones)
        if active~=nil then return active end
        if type(zones.any_active_scanning_zone)=="function" then
            local ok,active=pcall(zones.any_active_scanning_zone,zones)
            if ok and type(active)=="boolean" then return active end
        end
    end,
    zone_identity=function(zones,u)return scanner_zones47:zone_identity(zones,u)end,
    zone_still_active=function(zones,old)return scanner_zones47:zone_still_active(zones,old)end,
    belongs=function(zones,u)return scanner_zones47:belongs(zones,u)end,
    transition=function(u,reason)
        if mod:get("scanner_diagnostics43")==true then
            mod:info("SCANNER43 reason=%s",reason)
        end
    end,
    active=scan_ext,
    prepare=function()
        local ie=scanner_interactor
        local fp=ie and ie._first_person_component
        return fp and fp.position,ie and ie._physics_world
    end,
    visible=function(u,e,from,world)
        if not from or not world then return nil end
        -- Same two filters and hit tuple as native Scanning.check_line_of_sight_to_unit.
        -- No camera-cone/scan-action requirement for this presentation-only overlay.
        -- Require positive target identity; absence of a hit is not a visibility receipt.
        local to=e:center_poisition()
        if not to then return nil end
        local delta=to-from;local dist=Vector3.length(delta)
        if not A.finite(dist) or dist<=.001 then return nil end
        local direction=Vector3.normalize(delta)
        local los_hit,_,los_dist=PhysicsWorld.raycast(world,from,direction,dist,"closest","collision_filter","filter_interactable_line_of_sight_check")
        if los_hit~=true and los_hit~=false and los_hit~=nil then return nil end
        if los_hit and (not A.finite(los_dist) or los_dist<0) then return nil end
        local hits=PhysicsWorld.raycast(world,from,direction,dist,"all","collision_filter","filter_interactable_overlap")
        if type(hits)~="table" then return nil end
        local nearest
        for i=1,#hits do
            local h=hits[i]
            if type(h)~="table" then return nil end
            local d,actor=h[2],h[4]
            if not A.finite(d) or d<0 or not actor then return nil end
            if Actor.unit(actor)==u and (not nearest or d<nearest) then nearest=d end
        end
        if not nearest then return nil end
        -- Native Scanning.check_line_of_sight_to_unit compares distances.
        -- Closest raycast return #4 is a Vector3 normal, not an Actor.
        return not (los_hit and los_dist<nearest)
    end,
    ensure=function(u,e,new)
        local em=Managers.state and Managers.state.extension
        if not em or not em:has_system("outline_system") then return end
        local o=em:system("outline_system")
        local ext=o and o._unit_extension_data and o._unit_extension_data[u]
        if not ext or not scanner_style or not ext.settings or ext.settings[scanner_key]~=scanner_style then return end
        local record=added_outlines[u]
        local event
        if record then
            local found=false
            if record.system==o and record.extension==ext and record.scannable==e then
                for _,v in ipairs(ext.outlines or {}) do if v==record.token then found=true;break end end
            end
            if not found then added_outlines[u]=nil;record=nil;event="TOKEN_LOST" end
        end
        if not record then
            -- Refuse to claim a pre-existing token, including one left by another owner.
            for _,v in ipairs(ext.outlines or {}) do if v.name==scanner_key then return false,"FOREIGN_TOKEN",event end end
            o:add_outline(u,scanner_key)
            for _,v in ipairs(ext.outlines or {}) do
                if v.name==scanner_key then added_outlines[u]={system=o,extension=ext,scannable=e,token=v};break end
            end
        end
        record=added_outlines[u]
        if not record then return false,"TOKEN_PENDING",event end
        if event=="TOKEN_LOST" then event="TOKEN_RESTORED" elseif new then event="TOKEN_CREATED" end
        local top=ext.outlines and ext.outlines[1]
        if top~=record.token then return true,"TOKEN_NATIVE_PRIORITY",event end
        if ext.visible_material_layers==top.material_layers then return true,"TOKEN_LAYER_VISIBLE",event end
        return true,"TOKEN_LAYER_HIDDEN",event
    end,
    clear=function(u,e)
        local r=added_outlines[u];added_outlines[u]=nil
        local em=Managers.state and Managers.state.extension
        if not r or r.scannable~=e or not em or not em:has_system("outline_system") then return end
        local o=em:system("outline_system")
        if o~=r.system or not o._unit_extension_data or o._unit_extension_data[u]~=r.extension then return end
        for _,v in ipairs(r.extension.outlines or {}) do
            if v==r.token then o:remove_outline(u,scanner_key);return end
        end
    end,
    forget=function(u,e)
        if added_outlines[u] and added_outlines[u].scannable==e then added_outlines[u]=nil end
    end,
})
local mappings={enable_mod_override="enable_mod_override",enable_world_scans="enable_world_scans",world_scan_always_show="world_scan_always_show",world_scan_through_walls="world_scan_through_walls",world_scan_color_red="world_scan_color_red",world_scan_color_green="world_scan_color_green",world_scan_color_blue="world_scan_color_blue",world_scan_color_alpha="world_scan_color_alpha",world_scan_display_mode="world_scan_display_mode",decode_symbols="enable_decode_autosolve",decode_search="enable_decode_autosolve",drill="enable_drill_autosolve",frequency="enable_frequency_autosolve",balance="enable_balance_autosolve"}
local function migrate()
    if mod:get("migration39_done") then return end
    local dmf=get_mod("DMF")
    local get=dmf and dmf._get_setting_value
    if type(get)~="function" then mod:warning("Legacy settings unavailable; solver disabled until settings checked");mod:set("enable_mod_override",false);return end
    for new,old in pairs(mappings) do
        local v=get("AuspexHelper",old)
        if v~=nil then mod:set(new,v) end
    end
    for new,old in pairs({decode_symbols="enable_decode_minigame",decode_search="enable_decode_minigame",drill="enable_drill_minigame",frequency="enable_frequency_minigame",balance="enable_balance_minigame"}) do
        if get("AuspexHelper",old)==false then mod:set(new,false) end
    end
    local disabled=dmf:get("disabled_mods_list")
    if disabled and disabled.AuspexHelper then mod:set("enable_mod_override",false) end
    mod:set("migration39_done",true)
    mod:info("PUZZLE39 settings migrated: legacy OFF retained; native UI; no practice")
end
local function refresh()
    local function rgb(k,default)
        local v=mod:get(k);return A.finite(v) and A.clamp(v,0,255) or default
    end
    options.enable_mod_override=mod:get("enable_mod_override")~=false
    options.servo=mod:get("servo")~=false
    for k in pairs(registry) do options[k]=mod:get(k)~=false end
    options.world=mod:get("enable_world_scans")~=false
    options.always=mod:get("world_scan_always_show")~=false
    options.through=false -- R7 only native line-of-sight; saved preference unchanged
    options.red,options.green,options.blue=rgb("world_scan_color_red",0),rgb("world_scan_color_green",255),rgb("world_scan_color_blue",110)
    options.display=mod:get("world_scan_display_mode") or "highlight"
end
local next_scanner_poll,last_scanner_clock=0,nil
local function stop_scanner_context()
    scanner:stop();scanner_zones47:reset()
    scanner_player_unit,scanner_interactor=nil,nil
end
local function stop(reason)
    input:stop(reason);stop_scanner_context();added_outlines={};restore_style();scanner_searching=nil
    next_scanner_poll=0;last_scanner_clock=nil
end
mod:hook_require("scripts/managers/player/player_game_states/human_input_handler",function(H)
    mod:hook(H,"fixed_update",function(func,self,...)
        if not perf.on then return input:fixed(func,self,...) end
        -- R18: same Smart Family clock as the combat budgets (sub-ms).
        local core=get_mod("SmartCombatCore");local st=core and core.smart_time
        local clock=st and st.cpu_clock and st.cpu_clock() or os.clock
        local before=clock();local a,b,c=input:fixed(func,self,...);record_cpu(clock()-before);return a,b,c
    end)
    mod:hook(H,"pre_update",function(func,self,...)return input:pre(func,self,...)end)
end)
mod:hook_require("scripts/managers/input/input_service",function(I)
    mod:hook(I,"get_with_filters",function(func,self,k,locked)return input:filter(func,self,k,locked)end)
end)
mod:hook_require("scripts/extension_systems/minigame/minigames/minigame_balance",function(B)
    mod:hook_safe(B,"set_position",function(self,x,y)
        if session.s and session.s.m==self then session:observe_position(self,x,y,A.clock()) end
    end)
end)
-- Match the actual native state simulation, not the earlier parser scope.
local axis_native_scope51
local search_native_scope65
mod:hook_require("scripts/extension_systems/character_state_machine/character_states/player_character_state_minigame",function(C)
    mod:hook(C,"_update_input",function(func,self,t,frame,extension)
        local receipt=input.axis_receipt51
        local valid=receipt and receipt.m==self._minigame and receipt.owner==self._unit
            and receipt.frame==frame and receipt.t==t and self._minigame._is_server==true
        local search=input.search_receipt65
        local search_valid=search and search.m==self._minigame and search.owner==self._unit
            and search.frame==frame and search.t==t and A.kind(self._minigame)=="decode_search"
            and self._unit_data_extension and self._unit_data_extension.is_resimulating==false
        if not valid and not search_valid then return func(self,t,frame,extension) end
        if valid then input.axis_receipt51=nil;axis_native_scope51=receipt end
        if search_valid then input.search_receipt65=nil;search_native_scope65=search end
        local ok,a,b,c=pcall(func,self,t,frame,extension)
        axis_native_scope51=nil;search_native_scope65=nil
        if not ok then error(a,0) end
        return a,b,c
    end)
end)
for _,kind in ipairs({"decode_search","drill"}) do
    mod:hook_require("scripts/extension_systems/minigame/minigames/minigame_"..kind,function(B)
        if type(B.on_axis_set)~="function" then return end
        mod:hook(B,"on_axis_set",function(func,m,t,x,y,...)
            local before=m._last_move
            local r=axis_native_scope51
            local a,b,c=func(m,t,x,y,...)
            if r and r.m==m and r.t==t and m._is_server==true then
                session:native_axis_result51(m,t,x,y,before,m._last_move,r.owner)
            end
            return a,b,c
        end)
    end)
end
mod:hook_require("scripts/extension_systems/minigame/minigames/minigame_drill",function(D)
    mod:hook_safe(D,"setup_game",function(m)session:drill_setup136(m)end)
    mod:hook_safe(D,"set_cursor_position",function(m,x,y,index)session:drill_cursor136(m,x,y,index)end)
    mod:hook_safe(D,"set_searching",function(m,t)session:drill_search136(m,t)end)
end)
mod:hook_require("scripts/extension_systems/minigame/minigames/minigame_base",function(B)
    mod:hook_safe(B,"set_current_stage",function(self,stage)session:stage_ack(self,stage)end)
    mod:hook(B,"action",function(func,m,held,t)
        local r=search_native_scope65
        if not r or r.m~=m or r.t~=t then return func(m,held,t) end
        local before,mistakes=m:current_stage(),m._mistakes
        local value=func(m,held,t)
        local ok,why=pcall(session.search_native_action65,session,m,r,held,value,before,m:current_stage(),mistakes,m._mistakes)
        if ok and why then input:gate_r8(why,"decode_search") end
        return value
    end)
    mod:hook_safe(B,"stop",function(self)
        if A.kind(self)=="decode_symbols" or A.kind(self)=="decode_search" then return end -- derived owner below captures pre-stop identity
        if input.entry==self then input:stop("CONTEXT_EXIT") end
        session:native_stopped(self)
    end)
    mod:hook_safe(B,"start",function(self)
        if A.kind(self)=="decode_symbols" or A.kind(self)=="decode_search" then return end
        if input.entry==self then input:stop("NATIVE_REENTRY") end
        session:native_started(self)
    end)
    mod:hook_safe(B,"complete",function(m)
        if A.kind(m)=="decode_symbols" then session:decode_completed8(m,A.decode_identity8(m)) end
    end)
end)
mod:hook_require("scripts/extension_systems/minigame/minigames/minigame_decode_search",function(D)
    local function pack65(...) return {n=select("#",...),...} end
    for _,method in ipairs({"start","stop"}) do
        local starting=method=="start"
        mod:hook(D,method,function(func,m,...)
            local before=m:player_session_id()
            local result=pack65(func(m,...))
            local ok,changed=pcall(session.search_transition65,session,m,before,starting)
            if ok and changed and input.entry==m then input:stop(starting and "SEARCH_NATIVE_START" or "SEARCH_NATIVE_STOP") end
            return unpack(result,1,result.n)
        end)
    end
end)
mod:hook_require("scripts/extension_systems/minigame/minigames/minigame_decode_symbols",function(D)
    local function pack8(...) return {n=select("#",...),...} end
    local reported8={}
    local function observe8(fn,...)
        local ok,value=pcall(fn,...)
        if ok then return value end
        -- Optional lifecycle evidence is unavailable; original native calls
        -- remain outside the observer error boundary and are never retried.
        if not reported8[fn] then
            reported8[fn]=true
            mod:warning("Decode HOTFIX8 lifecycle observation unavailable: %s",tostring(value))
        end
    end
    if type(D.start)=="function" then
        mod:hook(D,"start",function(func,m,...)
            local before=observe8(A.decode_identity8,m)
            local results=pack8(func(m,...))
            local reentry=observe8(session.native_started,session,m,before)
            if reentry and input.entry==m then input:stop("DECODE_NATIVE_REENTRY") end
            return unpack(results,1,results.n)
        end)
    end
    local function completed8(m) return m:is_completed() end
    if type(D.stop)=="function" then
        mod:hook(D,"stop",function(func,m,...)
            local before=observe8(A.decode_identity8,m)
            local completed=before and observe8(completed8,m)
            local results=pack8(func(m,...))
            local ended=observe8(session.native_stopped,session,m,before,completed)
            if ended and input.entry==m then input:stop("CONTEXT_EXIT") end
            return unpack(results,1,results.n)
        end)
    end
    if type(D.set_start_time)=="function" then
        mod:hook(D,"set_start_time",function(func,m,...)
            local before=observe8(A.decode_identity8,m)
            local results=pack8(func(m,...))
            if before then observe8(session.decode_sync8,session,m,before.start) end
            return unpack(results,1,results.n)
        end)
    end
end)
mod:hook_require("scripts/extension_systems/mission_objective_zone_scannable/mission_objective_zone_scannable_extension",function(E)
    mod:hook_safe(E,"set_active",function(self,active)
        if active then scanner:invalidate() else scanner:on_inactive(self._unit) end
    end)
end)
mod:hook_require("scripts/extension_systems/mission_objective_zone/mission_objective_zone_scan_extension",function(Z)
    if type(Z.activate_zone)=="function" then mod:hook_safe(Z,"activate_zone",function(z)scanner_zones47:activation(z);scanner:invalidate()end)end
    if type(Z._deactivate_zone)=="function" then mod:hook_safe(Z,"_deactivate_zone",function(z)scanner_zones47:activation(z);scanner:invalidate()end)end
end)
mod:hook_require("scripts/extension_systems/mission_objective_zone/mission_objective_zone_system",function(Z)
    mod:hook_safe(Z,"destroy",function(self)
        retired_scanner_contexts[self]=true
        if scanner.epoch==self then stop_scanner_context() end
    end)
    for _,k in ipairs({"activate_zone","register_scannable_unit","rpc_event_mission_objective_zone_activate_zone","rpc_mission_objective_zone_register_scannable_unit"}) do
        if type(Z[k])=="function" then mod:hook_safe(Z,k,function()scanner:invalidate()end)end
    end
end)
mod:hook_require("scripts/extension_systems/interaction/interactor_extension",function(I)
    mod:hook_safe(I,"destroy",function(self)
        retired_scanner_contexts[self]=true
        if scanner_interactor==self then stop_scanner_context() end
    end)
end)
local function set_scanner_searching(owner)
    if scanner_searching==owner then return end
    scanner_searching=owner
    if not options.always then scanner:invalidate() end
end
local function stop_scan_effects(owner)
    if scanner_searching==owner then set_scanner_searching(nil) end
end
mod:hook_safe("AuspexScanningEffects","_run_searching_sfx_loop",function(self)
    local p=local_player()
    if self._is_local_unit and p and self._owner_unit==p.player_unit and ALIVE[self._owner_unit] then
        set_scanner_searching(self)
    end
end)
mod:hook_safe("AuspexScanningEffects","_stop_scan_units_effects",stop_scan_effects)
mod:hook_safe("AuspexScanningEffects","unwield",stop_scan_effects)
mod:hook_safe("AuspexScanningEffects","destroy",stop_scan_effects)
local diagnostic_at,scanner_report_at=nil,nil
local function local_diagnostics_r8()
    local t=A.clock()
    if not A.finite(t) then diagnostic_at=nil;last_gate_report_r8=nil;scanner_report_at=nil;return end
    if diagnostic_at and t>=diagnostic_at and t-diagnostic_at<1 then return end
    diagnostic_at=t
    local report=gate_report_r8
    if report then
        local current=session.s
        local stage=current and current.stage or report.stage
        local key=table.concat({tostring(report.kind),tostring(stage),report.reason,tostring(session.decisions),tostring(session.acknowledged)},"|")
        if key~=last_gate_report_r8 then
            local counts={};for reason,count in pairs(report.counts) do counts[#counts+1]=reason.."="..tostring(count) end;table.sort(counts)
            mod:info("Puzzle39 R8 event=SUMMARY kind=%s stage=%s gate=%s enabled=%s override=%s decisions=%d presses=%d moves=%d ack=%d complete=%d pending=%s gates=%s",
                tostring(report.kind or "UNKNOWN"),tostring(stage),report.reason,tostring(enabled),tostring(options.enable_mod_override),session.decisions,
                session.presses,session.move_requests,session.acknowledged,session.completed,tostring(current and (current.pending~=nil or current.move_pending~=nil) or false),table.concat(counts,","))
            last_gate_report_r8=key
        end
    else last_gate_report_r8=nil end
    if scanner.epoch and (not scanner_report_at or t<scanner_report_at or t-scanner_report_at>=15) then
        scanner_report_at=t;report_scanner_r8(scanner,"PERIODIC")
    end
end
mod.update=function(dt)
    local_diagnostics_r8()
    if not enabled or not options.enable_mod_override then return end
    local active=options.world and (options.always or scanner_searching)
    if not active then
        if scanner.epoch or scanner_style then stop_scanner_context();restore_style() end
        next_scanner_poll=0;last_scanner_clock=nil
        return
    end
    local t=A.clock()
    if not A.finite(t) then
        if scanner.epoch or scanner_style then scanner:suspend("CLOCK_UNKNOWN") end
        next_scanner_poll=0;last_scanner_clock=nil;return
    end
    if last_scanner_clock and t<last_scanner_clock then next_scanner_poll=0;scanner:invalidate() end
    last_scanner_clock=t
    if t<next_scanner_poll and not scanner.dirty then return end
    next_scanner_poll=t+.25
    local em=Managers.state and Managers.state.extension
    local p=local_player();local u=p and p.player_unit
    local alive=u and ALIVE[u]
    if scanner_searching and (scanner_searching._owner_unit~=u or not alive) then
        set_scanner_searching(nil)
        if not options.always then stop_scanner_context();restore_style();return end
    end
    local zones=alive and em and em:has_system("mission_objective_zone_system") and em:system("mission_objective_zone_system")
    local interactor=alive and ScriptUnit.has_extension(u,"interactor_system")
    if not zones or retired_scanner_contexts[zones] or not interactor or interactor._unit~=u or retired_scanner_contexts[interactor] then
        if scanner.epoch or scanner_interactor then stop_scanner_context() end
        scanner.dirty=false;return
    end
    if scanner.epoch~=zones or scanner_player_unit~=u or scanner_interactor~=interactor then
        stop_scanner_context()
        scanner_player_unit,scanner_interactor=u,interactor
    end
    if active and not scanner_style then apply_style() end
    if scanner_style and outline[scanner_key]~=scanner_style then
        scanner:stop();restore_style()
    end
    scanner:update(t,zones,scanner_style~=nil and outline[scanner_key]==scanner_style)
    if not scanner_style then scanner.dirty=false end
end
mod.on_setting_changed=function()
    stop("SETTING_CHANGED");refresh()
end
mod.on_enabled=function()
    migrate()
    -- Explicit 136 user migration: only the always-show preference, once.
    -- Subsequent disable/enable/reload respects a later manual opt-out.
    if mod:get("migration39_done")==true and mod:get("migration136_scanner_always_done")~=true then
        mod:set("world_scan_always_show",true)
        mod:set("migration136_scanner_always_done",true)
    end
    refresh();enabled=not old_conflict()
    if mod:get("world_scan_through_walls")==true then mod:warning("Scanner R7 uses native line of sight; legacy through-wall preference is not applied") end
    if not enabled then mod:warning("AuspexHelper active: SmartPuzzleSolver suspended to prevent duplicate ownership") end
    if options.display~="highlight" then mod:warning("Legacy scanner icon-only/both preference retained; native outline fallback (no additional HUD view)") end
    mod:info("Puzzle40 uses native outline material color; legacy RGB/alpha retained but not applied to shared materials")
end
mod.on_disabled=function()enabled=false;stop("DISABLED")end
mod.on_unload=function()enabled=false;stop("UNLOAD")end
mod.on_game_state_changed=function(status,state)if status=="exit" or state~="StateGameplay" then stop("STATE_CHANGE")end end
mod:command("puzzle40_resume","Resume current manually suspended puzzle / wznowienie",function()
    local m,u=A.local_context()
    if enabled and options.enable_mod_override and m and session:resume(m,u) then
        mod:echo("Puzzle40 resumed; native state will be read again")
    else mod:echo("Puzzle40 resume refused: active unresolved input or no matching context; re-enter puzzle manually") end
end)
mod:command("puzzle39_status","SmartPuzzleSolver counters / diagnostyka",function()
    mod:echo("Puzzle39 decisions=%d presses=%d move=%d ack=%d complete=%d reason=%s scanner_scans=%d changes=%d servo_accept=%d tag=%d cancel=%d fallback=%d",session.decisions,session.presses,session.move_requests,session.acknowledged,session.completed,tostring(session.s and session.s.reason or session.last_reason),scanner.scans,scanner.changes,servo.accepted,servo.tag_confirmed,servo.cancel_requests,servo.fallbacks)
    -- Only inspect the local native board when explicitly requested.
    local current=session.s
    local m=current and current.m or input.entry
    if not m or A.kind(m)~='drill' then return end
    local state,stage=A.state(m)
    local position=m:cursor_position()
    local targets,correct=m:targets(),m:correct_targets()
    local goal=correct and stage and correct[stage]
    local available=goal and targets and targets[stage] and A.xy(targets[stage][goal])
    local selected=m:selected_index()
    local pending=current and (current.move_pending and 'MOVE' or current.pending and 'CONFIRM') or 'NONE'
    local manual=current and current.manual==true
    mod:echo("Puzzle39 drill state=%s stage=%s cursor=%s selected=%s target_available=%s pending=%s expected=%s native_ack_stage=%s mode=%s reason=%s recovery=%s",
        tostring(state),tostring(stage),A.xy(position) and string.format("%.3f,%.3f",position.x,position.y) or 'UNKNOWN',
        tostring(selected),tostring(not not available),tostring(pending),tostring(current and current.move_expected_index),
        tostring(current and current.native_ack_stage),manual and 'MANUAL' or enabled and options.drill and 'AUTO' or 'DISABLED',
        tostring(current and current.reason or session.last_reason),tostring(current and current.recovery))
    mod:echo("Puzzle39 drill clock server=%s search=%s last_move=%s pending_search_before=%s deadline=%s",
        tostring(m._is_server),tostring(m._search_time),tostring(m._is_server and m._last_move or 'REMOTE'),
        tostring(current and current.move_search_before),tostring(current and current.move_deadline))
end)
mod:command("puzzle39_perf","Toggle scoped input timing / pomiar czasu wejscia",function()
    perf.on=not perf.on
    if perf.on then perf.frames=0;perf.total=0;perf.max=0;perf.over1=0;perf.bins={};mod:echo("Puzzle39 input timing ON (native + owner)")
    else
        local function q(f)
            local n=0;for i=0,1000 do n=n+(perf.bins[i] or 0);if n>=math.max(1,math.ceil(perf.frames*f)) then return i==1000 and ">=10" or tostring((i+1)/100) end end;return "NO_SAMPLES"
        end
        mod:echo("Puzzle39 input+native samples=%d mean_ms=%.4f P50<=%s P95<=%s P99<=%s max_ms=%.4f over1ms=%d",perf.frames,perf.total/math.max(1,perf.frames),q(.5),q(.95),q(.99),perf.max,perf.over1)
    end
end)
mod:info("SMARTPUZZLESOLVER NEXT41 native-input owner; native UI; no practice; LIVE_UNVERIFIED")
mod:info("SMARTPUZZLESOLVER_RUNTIMEFIX2 scanner_los=native_distance_only closest_normal_actor=false")
