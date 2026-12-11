-- SmartGraphics v4.7.10.35: graphics-only sensor with bounded passive memory monitor.
-- During ordinary gameplay: one fixed-size frametime update per frame;
-- neither synchronous I/O nor garbage-collector manipulation is performed.
local mod = get_mod("SmartGraphics")
mod.name = "SmartGraphics"
mod.version = "4.7.10.58"

local rawget,pcall,type,min = rawget,pcall,type,math.min
local gfx = nil
local gameplay = false
local context = "other"
local menu = false
local probe_acc,tick_acc = 0,0
local disabled_sensor = false
local graphics_epoch51=0
local function core_api51()
    local c=type(get_mod)=='function' and get_mod('SmartCombatCore')
    return c and c.is_enabled and c:is_enabled() and c.smart_api or nil
end
local setup_guided = nil
local hooks_installed = false
-- HOTFIX104: bounded scalar FPS evidence, sampled in the already-running
-- graphics monitor update callback. Only one output at mission exit.
local fps104_frames, fps104_seconds, fps104_slow33, fps104_slow50, fps104_slow100, fps104_worst = 0,0,0,0,0,0
-- NEXT34: fixed 1 ms histogram, exact sample count and bounded memory.
-- Quantiles are bucket upper bounds, not GPU timestamps or live CPU measurements.
local fps34_bins, fps34_excluded_long = {}, 0
local fps35_long_seconds,fps35_long_worst=0,0
local wall48=mod:io_dofile("SmartGraphics/scripts/mods/SmartGraphics/SmartGraphicsWall48").new()
local function fps104_reset()
    fps104_frames, fps104_seconds, fps104_slow33, fps104_slow50, fps104_slow100, fps104_worst = 0,0,0,0,0,0
    for i=1,500 do fps34_bins[i]=0 end
    fps34_excluded_long=0
    fps35_long_seconds,fps35_long_worst=0,0
    wall48:reset()
end
local function fps34_quantile(q)
    local target=math.ceil(fps104_frames*q)
    local count=0
    for i=1,500 do
        count=count+(fps34_bins[i] or 0)
        if count>=target then return i end
    end
    return 500
end
local function fps104_report()
    if fps104_frames >= 300 and fps104_seconds > 0 then
        mod:info("SMARTGRAPHICS FPS104 mission sample_frames=%d seconds=%.1f mean_fps=%.1f over33ms=%d over50ms=%d over100ms=%d worst_ms=%.1f exclude_menus=true note=not_1percent_low",
            fps104_frames, fps104_seconds, fps104_frames / fps104_seconds,
            fps104_slow33, fps104_slow50, fps104_slow100, fps104_worst * 1000)
        mod:info("SMARTGRAPHICS FPS34 samples=%d p50_upper_ms=%d p95_upper_ms=%d p99_upper_ms=%d mean_ms=%.3f excluded_over500ms=%d bin_ms=1 source=callback_dt scene=mission menu_excluded=true",
            fps104_frames,fps34_quantile(.50),fps34_quantile(.95),fps34_quantile(.99),
            fps104_seconds*1000/fps104_frames,fps34_excluded_long)
    end
    if fps34_excluded_long>0 then
        local all=fps104_frames+fps34_excluded_long
        local function all_quantile(q)
            local rank=math.ceil(all*q)
            if rank>fps104_frames then return '>500' end
            local count=0
            for i=1,500 do
                count=count+(fps34_bins[i] or 0)
                if count>=rank then return tostring(i) end
            end
            return 'UNKNOWN'
        end
        mod:info("SMARTGRAPHICS FPS37_ALL_QUANTILES samples=%d p50_upper_ms=%s p95_upper_ms=%s p99_upper_ms=%s source=callback_dt long_bucket_not_clipped=true",all,all_quantile(.50),all_quantile(.95),all_quantile(.99))
        mod:info("SMARTGRAPHICS FPS35_STALL count=%d total_ms=%.1f worst_ms=%.1f all_samples=%d all_mean_ms=%.3f source=callback_dt",
            fps34_excluded_long,fps35_long_seconds*1000,fps35_long_worst*1000,
            fps104_frames+fps34_excluded_long,(fps104_seconds+fps35_long_seconds)*1000/(fps104_frames+fps34_excluded_long))
    end
    if wall48.count>0 then
        mod:info("SMARTGRAPHICS WALL48 samples=%d mean_ms=%.3f max_ms=%.3f over100ms=%d over500ms=%d source=Application.time_since_launch callback_interval_not_owner_cpu",
            wall48.count,1000*wall48.total/wall48.count,1000*wall48.worst,wall48.over100,wall48.over500)
    end
    fps104_reset()
end

local function safe_call(method,...)
    if not gfx or disabled_sensor or type(gfx[method])~="function" then return nil end
    local ok,result=pcall(gfx[method],gfx,...)
    if not ok then
        if type(mod.error)=="function" then
            pcall(mod.error,mod,"SmartGraphics sensor disabled in %s: %s",
                tostring(method),tostring(result))
        end
        -- Fail closed. A broken graphics monitor must NEVER repeatedly stall
        -- gameplay by generating a Lua error on every frame.
        disabled_sensor=true
        -- Never display an automatic alert to the player.
        return nil
    end
    return result
end

local function scene_context()
    if not gameplay then return "other" end
    local managers=rawget(_G,"Managers")
    local ok,result=pcall(function()
        local state=managers and managers.state
        local gm=state and state.game_mode
        if not gm then return "other" end
        if type(gm.is_social_hub)=="function" and gm:is_social_hub() then return "hub" end
        if type(gm.is_prologue_hub)=="function" and gm:is_prologue_hub() then return "hub" end
        local name=type(gm.game_mode_name)=="function" and gm:game_mode_name() or nil
        if name=="hub" or name=="hub_singleplay" or name=="prologue_hub" then return "hub" end
        if name=="shooting_range" or name=="training_grounds" then return "training" end
        if name then return "mission" end
        return "other"
    end)
    return ok and result or "other"
end

local function has_menu()
    local managers=rawget(_G,"Managers")
    local ui=managers and managers.ui
    if not ui then return false end
    if type(ui.has_active_view)=="function" then
        local ok,value=pcall(ui.has_active_view,ui)
        if ok then return value==true end
    end
    return false
end

local function scene_exit()
    graphics_epoch51=graphics_epoch51+1
    local a=core_api51();if a and a.cancel_optional51 then a:cancel_optional51('SmartGraphics','tick') end
    fps104_report()
    -- Finalize only the scalar measurement. Serialization is queued for a
    -- settled Hub, never during level unload / asset streaming.
    if context~="other" then safe_call("frame",0.000001,"other",false) end
    context="other"
    menu=false
    probe_acc,tick_acc=0,0
end

function mod.update(dt)
    if disabled_sensor or not gfx or not gameplay then return end
    if type(dt)~="number" or dt<=0 or dt~=dt or dt==math.huge then return end
    local clipped=min(dt,0.5)
    probe_acc=probe_acc+clipped
    -- Training needs prompt menu detection for a safe pause/retry. Elsewhere
    -- context/menu inspection happens no more than twice per second.
    local interval=context=="training" and 0.1 or 0.5
    if probe_acc>=interval then
        probe_acc=0
        context=scene_context()
        menu=has_menu()
    end
    local app=rawget(_G,"Application")
    local wall_ok,wall_t=false,nil
    if app and type(app.time_since_launch)=="function" then wall_ok,wall_t=pcall(app.time_since_launch) end
    wall48:observe(wall_ok and wall_t or nil,context=="mission" and not menu)
    safe_call("frame",dt,context,menu)
    -- Fixed counters from native dt, independent of the wall clock above.
    -- Skip menu, hub, loading and abnormal long callbacks (>500ms).
    if context == "mission" and not menu and dt <= 0.5 then
        fps104_frames = fps104_frames + 1
        fps104_seconds = fps104_seconds + dt
        local bucket=math.max(1,min(500,math.ceil(dt*1000)))
        fps34_bins[bucket]=(fps34_bins[bucket] or 0)+1
        if dt > .033333 then fps104_slow33 = fps104_slow33 + 1 end
        if dt > .050000 then fps104_slow50 = fps104_slow50 + 1 end
        if dt > .100000 then fps104_slow100 = fps104_slow100 + 1 end
        if dt > fps104_worst then fps104_worst = dt end
    elseif context=="mission" and not menu and dt>0.5 then
        fps34_excluded_long=fps34_excluded_long+1
        fps35_long_seconds=fps35_long_seconds+dt
        fps35_long_worst=math.max(fps35_long_worst,dt)
    end
    tick_acc=tick_acc+clipped
    if tick_acc>=1 then
        tick_acc=tick_acc-1
        local a=context=='mission' and core_api51()
        local epoch=graphics_epoch51
        if a and a.submit_optional51 then
            local submitted=a:submit_optional51('SmartGraphics','tick',function()
            if epoch==graphics_epoch51 and gameplay and not disabled_sensor and mod:is_enabled() and context=='mission' then
                safe_call('tick',context,menu)
            end
            end)
            if not submitted then tick_acc=math.min(1,tick_acc+1) end
        else safe_call('tick',context,menu) end
    end
end

function mod.on_game_state_changed(status,state)
    if state=="StateLoading" and status=="enter" then
        gameplay=false
        scene_exit()
    elseif state=="StateGameplay" and status=="exit" then
        gameplay=false
        scene_exit()
    elseif state=="StateGameplay" and status=="enter" then
        gameplay=true
        context="other"
        menu=false
        probe_acc=0.5
        tick_acc=0
        fps104_reset()
    end
end

function mod.on_load()
    -- No unsolicited chat/info messages, even on game startup.
    safe_call("configure")
end
function mod.on_setting_changed(id)
    if type(id)=="string" and id:sub(1,9)=="graphics_" then
        safe_call("configure")
        if id=="graphics_meatgrinder_mode" and setup_guided
                and mod:get("graphics_meatgrinder_mode")=="auto" then
            setup_guided()
        end
        if id~="graphics_report_key" and id~="graphics_private_notice" then
            safe_call("rearm")
        end
    end
end
function mod.on_disabled()
    graphics_epoch51=graphics_epoch51+1
    local a=core_api51();if a and a.cancel_optional51 then a:cancel_optional51('SmartGraphics','tick') end
    safe_call("shutdown","Disabled",false)
end
function mod.on_unload(exit_game) safe_call("shutdown","Game exit",exit_game==true) end

-- Only engine input interception required by optional controlled calibration.
-- Outside Meat Grinder AUTO the callbacks immediately preserve native input.
setup_guided = function()
    if not gfx or hooks_installed then return end
    local cls=rawget(_G,"CLASS")
    local ok1,ok2,ok3=false,false,false
    if cls and cls.InputService and type(mod.hook)=="function"
            and type(mod.hook_safe)=="function" then
        local function intercepted(func,service,action,...)
            local value=func(service,action,...)
            if disabled_sensor then return value end
            local ok,result=pcall(gfx.filter_input,gfx,service,action,value)
            if ok then return result end
            return value
        end
        local call1,result1=pcall(mod.hook,mod,cls.InputService,"_get",intercepted)
        local call2,result2=pcall(mod.hook,mod,cls.InputService,"_get_simulate",intercepted)
        local call3,result3=pcall(mod.hook_safe,mod,"DefaultPlayerOrientation","pre_update",
            function(owner,_,dt)
                if not disabled_sensor then
                    -- No work unless guided Meat Grinder calibration is active.
                    pcall(gfx.on_orientation,gfx,owner,dt)
                end
            end)
        ok1=call1 and result1~=false
        ok2=call2 and result2~=false
        ok3=call3 and result3~=false
    end
    hooks_installed=ok1 and ok2 and ok3
    safe_call("enable_guided",hooks_installed,
        hooks_installed and "Native input/camera hooks installed"
        or "Native guided hooks not available")
end

local factory=mod:io_dofile("SmartGraphics/scripts/mods/SmartGraphics/SmartGraphics_graphics")
if type(factory)=="function" then
    local ok,instance=pcall(factory,mod)
    if ok and type(instance)=="table" then
        gfx=instance
        mod._smartgraphics_controller=gfx
        -- OFF is the default. Do not hook game input/camera until the user
        -- explicitly chooses AUTO or starts a manual Meat Grinder benchmark.
        if type(mod.get)=="function" and mod:get("graphics_meatgrinder_mode")=="auto" then
            setup_guided()
        end
    elseif type(mod.info)=="function" then
        -- Console-only diagnostic. No popups or automatic player chat.
        pcall(mod.info,mod,"SmartGraphics graphics library unavailable")
    end
end

-- DMF in this pack suppresses ALL mod:echo() messages in gameplay chat.
-- Only explicitly typed SmartGraphics commands may use a private local reply.
-- Passive frame, mission, calibration and automatic reports remain completely silent.
local manual_chat_element=nil
local manual_chat_channel=nil
local function manual_chat(message)
    if type(message)~="string" or message=="" then return false end
    if not manual_chat_element or type(manual_chat_element._add_message)~="function" then
        if type(mod.info)=="function" then mod:info("SMARTGRAPHICS MANUAL CHAT UNAVAILABLE: %s",message) end
        return false
    end
    if manual_chat_channel==nil then
        local ok,constants=pcall(require,"scripts/foundation/managers/chat/chat_manager_constants")
        if ok and type(constants)=="table" and type(constants.ChannelTag)=="table" then
            manual_chat_channel=constants.ChannelTag.PRIVATE
        end
        if manual_chat_channel==nil then return false end
    end
    -- Avoid one oversized message obscuring the player's chat window.
    local rest=message
    local accepted=false
    for _=1,6 do
        if #rest==0 then break end
        local part=rest:sub(1,175)
        if #rest>175 then
            local tail=part:match("^.*()%s+")
            if tail and tail>75 then part=rest:sub(1,tail-1) end
        end
        local ok=pcall(manual_chat_element._add_message,manual_chat_element,
            part,"[SmartGraphics]",manual_chat_channel)
        accepted=accepted or ok
        rest=rest:sub(#part+1):gsub("^%s+","")
        if not ok then break end
    end
    return accepted
end
if type(mod.hook_safe)=="function" then
    -- Identical game element used by DMF logging; a reference-only passive hook.
    -- No messages are sent from this hook.
    pcall(mod.hook_safe,mod,"ConstantElementChat","_handle_input",
        function(chat)
            if chat and type(chat._add_message)=="function" then
                manual_chat_element=chat
            end
        end)
end

local function command(name,desc,action)
    if type(mod.command)=="function" then
        mod:command(name,desc,function()
            local result=safe_call(action)
            if type(result)=="string" then
                manual_chat(result)
            elseif action=="texture_recommendation" then
                local state=safe_call("get_state")
                manual_chat(type(state)=="table" and tostring(state.cal_status)
                    or "Wynik rekomendacji zapisano w console.log")
            else
                manual_chat("Wynik polecenia zapisano w console.log; status: "..tostring(action))
            end
        end)
    end
end
command("smartgraphics_report","Show an SmartGraphics report in Hub","report")
command("smartgraphics_status","Inspect mission samples, pending writes and IO status without changing settings","status")
command("smartgraphics_auto_status","Inspect AUTO trial and per-mission persistence receipts","auto_status17")
command("smartgraphics_auto_rollback","Request safe rollback of a pending AUTO trial in Hub","auto_rollback17")
function mod.smart_graphics_report17() return safe_call("learning_report17") end
function mod.smart_graphics_integration_status()
    local api=core_api51()
    if not api or type(api.integration_diagnostics)~="function" then return nil end
    local report=api:integration_diagnostics()
    if type(report)~="table" then return nil end
    report.graphics={mission_frame_samples=fps104_frames+fps34_excluded_long,
        callback_samples_over_500ms=fps34_excluded_long,
        callback_mean_ms=fps104_frames>0 and fps104_seconds*1000/fps104_frames or nil,
        callback_p95_upper_ms=fps104_frames>0 and fps34_quantile(.95) or nil}
    return report
end
if type(mod.command)=="function" then
    mod:command("smartgraphics_integration_status","Log read-only Smart Family counters and measured optional CPU",function()
        local status=mod.smart_graphics_integration_status()
        if not status then
            manual_chat("Smart Combat Core diagnostics are unavailable.")
            return
        end
        local function log_fields(label,fields)
            if type(fields)~="table" then return end
            local entries={}
            for key,value in pairs(fields) do
                if type(value)=="number" then entries[#entries+1]=key.."="..tostring(value) end
            end
            table.sort(entries)
            if #entries>0 then mod:info("SMARTGRAPHICS INTEGRATION %s %s",label,table.concat(entries," ")) end
        end
        log_fields("native_read_session_counts",status.native_reads)
        log_fields("roster_session_counts",status.roster)
        log_fields("event_bus_session_counts",status.events)
        log_fields("combat_report_counts",status.report)
        log_fields("graphics_callback_dt",status.graphics)
        local optional=status.optional
        for owner,fields in pairs(optional and optional.owners or {}) do
            log_fields("optional_cpu_seconds_session_"..owner,fields)
        end
        manual_chat("Smart Family integration counters written to console.log.")
    end)
end
-- The calibration entry point accepts an action argument; preserve defaults.
local function calcmd(name,description,action)
    if type(mod.command)=="function" then
        mod:command(name,description,function()
            if (action=="start" or action=="repeat") and setup_guided then
                setup_guided()
            end
            safe_call("calibrate",action)
            local state=safe_call("get_state")
            manual_chat(type(state)=="table" and tostring(state.cal_status)
                or "Stan kalibracji niedostepny; sprawdz console.log")
        end)
    end
end
calcmd("smartgraphics_calibrate","Start/resume Meat Grinder benchmark","start")
calcmd("smartgraphics_calibrate_repeat","Repeat current Meat Grinder benchmark","repeat")
calcmd("smartgraphics_calibrate_status","Show Meat Grinder calibration status","status")
calcmd("smartgraphics_calibrate_stop","Stop Meat Grinder benchmark safely","stop")
command("smartgraphics_texture","Show manual texture recommendation","texture_recommendation")
function mod.graphics_report_key() safe_call("report") end
