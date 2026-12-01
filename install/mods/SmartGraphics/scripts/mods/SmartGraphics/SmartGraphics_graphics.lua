-- SmartGraphics Smart Graphics: measured, map-aware bidirectional search.
-- v4.7.10.58 / Lua 5.1 and LuaJIT. Graphics-only, no legacy GC.
-- Guided Meat Grinder: Ingame actions are neutralized immediately on entry
-- (including the countdown); Escape/menu always release the player's controls.
-- Measured camera: 360 degrees LEFT, then 360 RIGHT in each identical window.
-- Native preset order is user-selected: each baseline is immediately followed
-- by its CUSTOM sweep. No mandatory LOW/MEDIUM/HIGH ordering.
-- There is no official Very Low preset. Texture writes remain forbidden.
-- HOTFIX17: opt-in reversible AUTO trials in Hub; mission evidence remains observational.
-- Frame samples are measured in missions. The TSV journal and its A/B model
-- snapshots stay together inside the game's APPDATA\Fatshark\Darktide\console_logs.
-- This is a dedicated file, never appended to the game console_log itself.
return function(mod)
    local M = {}
    M.pending17={marks={},samples={}}
    function M:mark17(id,kind,extra)
        if M.integration17 then M.integration17:mark(id,kind,extra) else
            M.pending17.marks[#M.pending17.marks+1]={id,kind,extra}
            if #M.pending17.marks>256 then table.remove(M.pending17.marks,1) end
        end
    end
    function M:observe17(s)
        if M.integration17 then M.integration17:observe(s) else
            M.pending17.samples[#M.pending17.samples+1]=s
            if #M.pending17.samples>16 then table.remove(M.pending17.samples,1) end
        end
    end
    function M:mutators17()
        if M.mutator17 then return M.mutator17() end
        local ok,v=pcall(function()
            local mgr=rawget(_G,"Managers");local m=mgr and mgr.state and mgr.state.mutator
            return m and m.all_activated_mutators and m:all_activated_mutators()
        end)
        if not ok or type(v)~="table" then return "unknown",false end
        local names={};for k,x in pairs(v) do
            if type(k)=="string" then names[#names+1]=k
            elseif type(x)=="string" then names[#names+1]=x
            elseif type(x)=="table" and type(x.name)=="string" then names[#names+1]=x.name
            else return "unknown",false end
        end
        table.sort(names);return #names>0 and table.concat(names,",") or "none",true
    end
    local floor,max,min,abs = math.floor,math.max,math.min,math.abs
    local fmt = string.format
    local BIN_MS, BUCKETS = 0.25,1000
    local Histogram50=mod:io_dofile("SmartGraphics/scripts/mods/SmartGraphics/SmartGraphicsHistogram50")
    local MIN_FRAMES,MIN_SEC,MIN_P999 = 6000,120,10000
    local HUB_QUIET,CONTEXT_WARMUP = 4,5
    -- Bounded IO starts after a short, genuinely quiet Hub. In-mission IO remains forbidden.
    local HUB_BACKGROUND_QUIET = 8
    local HUB_STALL_BACKOFF = 25 -- repeated >500 ms Hub stalls veto background model work
    local PERF={short_frames=900,short_seconds=20,max_events=2048,
        flush_events=32,flush_bytes=4096,import_rows=16,model_rows=12,max_bytes=524288}
    local HUB_REPORT_IMPORT_TIMEOUT=90 -- write a partial report if import is slow
    local SAVE_KEY = "graphics_auto_trial_backup_v4710"
    local CAL_DONE_PREFIX = "graphics_meatgrinder_completed_v471022_"
    local CAL_TIER_DONE_PREFIX = "graphics_meatgrinder_tier_completed_v471035_"
    local CAL_SWEEP_TAG = "CAMERA_360L_360R_V27"
    local CAL_SNAKE_TAG = "CAMERA_SNAKE_360L_360R_V27"
    local CAL_PAIR_TAG = "CAMERA_PAIR_360L_360R_V27"
    local CAL_STATIC_TAG = "STATIONARY_ABBA"
    local CAL_SWEEP_TWOPI = math.pi*2
    local CAL_CAMERA_TIMEOUT = 3
    local CAL_INPUT_TIMEOUT = 3
    local CAL_ESCAPE_ACTIONS = {
        escape=true, cancel=true, toggle_menu=true, pause_menu=true,
        ingame_menu=true, system_menu=true, open_menu=true, menu=true,
        chat=true, chat_message=true, open_chat=true, chat_input=true,
    }
    local CAL_TEXTURES = {"low", "medium", "high"}
    local FILE_NAME = "SmartGraphics_graphics.tsv"
    local ALL_IDS = {"lod_object_multiplier","ambient_occlusion_quality",
        "volumetric_fog_quality","light_quality","gi_quality","ssr_quality"}
    local QUALITY = {"low","medium","high","extreme"}
    local QUALITY_CATALOG = {
        lod_object_multiplier={group="render_settings",numeric=true,min=1.0,weight=1.8},
        ambient_occlusion_quality={group="master_render_settings",levels=QUALITY,min="low",weight=2.5},
        volumetric_fog_quality={group="master_render_settings",levels=QUALITY,min="low",weight=2.5},
        light_quality={group="master_render_settings",levels=QUALITY,min="low",weight=3.5},
        gi_quality={group="master_render_settings",levels={"low","high"},min="low",weight=3.0},
        ssr_quality={group="master_render_settings",levels={"medium","high"},min="medium",weight=1.8},
    }
    -- Monitored even if changes cannot be reverted safely, are subjective, or
    -- require restart. Do not turn boolean visual features off automatically.
    local OBSERVED = {
        {"master_render_settings","texture_quality"},
        {"master_render_settings","dof_quality"},
        {"master_render_settings","lens_flare_quality"},
        {"render_settings","lod_scatter_density"},
        {"render_settings","bloom_enabled"},
        {"render_settings","skin_material_enabled"},
        {"render_settings","motion_blur_enabled"},
        {"render_settings","lens_quality_enabled"},
        {"render_settings","lens_quality_color_fringe_enabled"},
        {"render_settings","lens_quality_distortion_enabled"},
        {"render_settings","rough_transparency_enabled"},
        {"performance_settings","max_ragdolls"},
        {"performance_settings","max_blood_decals"},
        {"performance_settings","max_footstep_decals"},
        {"performance_settings","max_impact_decals"},
        {"performance_settings","decal_lifetime"},
        {"gore_settings","gibbing_enabled"},
        {"render_settings","vertical_fov"},
    }
    local PROTECTED = {
        {"master_render_settings","ray_tracing_quality"},
        {"master_render_settings","rt_reflections_quality"},
        {"master_render_settings","rtxgi_quality"},
        {"master_render_settings","dlss_master"},
        {"master_render_settings","dlss"},
        {"master_render_settings","dlss_g"},
        {"master_render_settings","dlss_models"},
        {"master_render_settings","fsr"},
        {"master_render_settings","fsr2"},
        {"master_render_settings","fsr3"},
        {"master_render_settings","ffx_frame_gen"},
        {"master_render_settings","xess"},
        {"render_settings","upscaling_quality"},
        {"render_settings","dlss_enabled"},
        {"render_settings","dlss_g_enabled"},
        {"render_settings","fsr2_enabled"},
        {"render_settings","ffx_frame_gen_enabled"},
        {"render_settings","xess_enabled"},
        {"screen_resolution",nil},
        {"vsync",nil},
    }
    local options={mode="advise",strategy="quality_first",target=60,
        low_ratio=0.8,low01_ratio=0.5,max_hitches=3,max_lod=5,allowed={}}
    local game_options,options_checked=nil,false
    local observed_list=nil
    local active_context="other"
    local current,last=nil,nil
    local last_by_context={}
    -- One pending report across loading screens; never report initial hub entry.
    local auto_hub_report_source=nil
    local last_auto_hub_report_source=nil
    local last_auto_hub_report_error=nil
    local baseline,trial_samples={},{}
    local baseline_signature=nil
    local pending=nil
    local stopped_by_user=false
    local hub_seconds=0
    local auto_writes=0
    local MAX_WRITES=28
    local last_decision="oczekiwanie na pomiary"
    local last_applied=nil
    local attempted={}
    local unsupported={}
    local warned_recovery=false
    local sample_history={}
    local texture_profiles={}
    local learned={}
    local calibration=nil
    local guided_runtime="legacy" -- Enable only after both native hooks were installed.
    local guided_reason=""
    local cal_menu_open=false
    local cal_history={}
    local cal_last_status="Brak aktywnej kalibracji"
    local cal_seconds,cal_settle=8,2
    local cal_pair_limit=5
    local cal_refine_min_fps=2
    local mission_archive,bridge_statistics={},{}
    local mission_counter=0
    local cal_spec_list={
        {id="lod_object_multiplier",group="render_settings",kind="slider",scene="ENVIRONMENT"},
        {id="ambient_occlusion_quality",group="master_render_settings",kind="choice",scene="ENVIRONMENT"},
        {id="volumetric_fog_quality",group="master_render_settings",kind="choice",scene="ENVIRONMENT"},
        {id="light_quality",group="master_render_settings",kind="choice",scene="ENVIRONMENT"},
        {id="gi_quality",group="master_render_settings",kind="choice",scene="RT_SCENE_DEPENDENT"},
        {id="ssr_quality",group="master_render_settings",kind="choice",scene="REFLECTION_DEPENDENT"},
        {id="dof_quality",group="master_render_settings",kind="choice",scene="TARGET_DEPENDENT"},
        {id="lens_flare_quality",group="master_render_settings",kind="choice",scene="LIGHT_DEPENDENT"},
        {id="lod_scatter_density",group="render_settings",kind="slider",scene="ENVIRONMENT"},
        {id="bloom_enabled",group="render_settings",kind="boolean",scene="ENVIRONMENT"},
        {id="skin_material_enabled",group="render_settings",kind="boolean",scene="TARGET_DEPENDENT"},
        {id="rough_transparency_enabled",group="render_settings",kind="boolean",scene="ENVIRONMENT"},
    }
    local CAL_AUTO_DELAY=10
    local cal_autostart=false -- OFF by default; AUTO opt-in, missions unaffected
    local training_seconds,training_auto_attempted=0,false
    local import_notice_bucket=-1
    -- The supplied modpack mutes DMF log-to-chat globally. Private calibration
    -- notices are inserted into the game's local chat element only.
    -- No chat managers loaded: automatic diagnostics never open chat.
    local model_observations=0
    local learning=nil
    local learning_restored=false
    -- The memory sensor is independent of file I/O and keeps scalar counters
    -- only. Its incremental GC path can NEVER request a full collection.
    local memory=nil
    if mod and type(mod.io_dofile)=="function" then
        local ok,factory=pcall(mod.io_dofile,mod,
            "SmartGraphics/scripts/mods/SmartGraphics/SmartGraphics_memory")
        if ok and type(factory)=="function" then
            local mods=rawget(_G,"Mods")
            local clock=mods and mods.lua and mods.lua.os and mods.lua.os.clock
            local created,value=pcall(factory,{clock=clock})
            if created and type(value)=="table" then memory=value end
        end
    end
    local io_attempted=false
    local report_io,report_os,report_path=nil,nil,nil
    local io_error=nil
    -- Only fixed-size per-frame statistics run during missions. The append
    -- rt.journal is an in-memory FIFO, written only in a quiet Hub, never while
    -- a benchmark or combat is being measured. The queue is bounded.
    local rt={journal={},head=1,tail=0,dropped=0,bytes=0,
        flushes=0,written=0,failed=false,checkpoint_requested=false,
        engine=nil,engine_trusted=false,last_phase="UNKNOWN",last_option=nil,
        option_token=nil,io_fault=false,selection_pending=nil,
        hub_stall_backoff=0,learning_boot_attempted=false,
        pending_mission_summary=nil,mission_sig_check=0,
        preset_prefix="graphics_meatgrinder_preset_v471028_",
        preset_profile_prefix="graphics_meatgrinder_profile_v471028_",
        custom_prefix="graphics_meatgrinder_custom_v471028_",
        native_presets={"low","medium","high"},training_guard=false,
        training_guard_seconds=0,baseline_unflushed={}}
    local emitted_once={}

    local function txt(v)
        if v==nil then return "n/d" end
        if type(v)=="number" then return fmt("%.4g",v) end
        if type(v)=="boolean" then return v and "true" or "false" end
        return tostring(v)
    end
    local function clean(v)
        return txt(v):gsub("[\t\r\n]","_")
    end
    local function timestamp()
        local mods17=rawget(_G,"Mods")
        local oslib=report_os or (mods17 and mods17.lua and mods17.lua.os)
        if oslib and type(oslib.date)=="function" then
            local ok,v=pcall(oslib.date,"!%Y-%m-%dT%H:%M:%SZ")
            if ok and v then return v end
        end
        return "unknown_time"
    end
    local function init_io()
        if io_attempted then return end
        io_attempted=true
        local mods=rawget(_G,"Mods")
        local lua=mods and mods.lua
        report_io=lua and lua.io
        report_os=lua and lua.os
        if not report_io or type(report_io.open)~="function"
                or not report_os or type(report_os.getenv)~="function" then
            io_error="DMF Mods.lua.io/os not available"
            return
        end
        local ok,appdata=pcall(report_os.getenv,"APPDATA")
        if not ok or type(appdata)~="string" or appdata=="" then
            io_error="APPDATA unavailable; cannot write to Darktide console_logs"
            return
        end
        -- Darktide creates console_logs when it starts. Never silently fall back
        -- to another directory: the journal and learning model must share one path.
        report_path=appdata .. "\\Fatshark\\Darktide\\console_logs\\" .. FILE_NAME
    end
    -- Configuration dictionary per bounded journal epoch: one full signature
    -- per DISTINCT map/texture/renderer, then tiny mission references.
    rt.profile_dictionary={};rt.profile_dictionary_epoch=nil
    function M:profile_id(map,texture,protected,signature)
        local key=tostring(map).."|"..tostring(texture).."|"..tostring(protected)
            .."|"..tostring(signature)
        local a,b=13,7
        for i=1,#key do
            local byte=key:byte(i)
            a=(a*31+byte)%2147483647
            b=(b*37+byte)%2147483629
        end
        return fmt("%08x-%08x",a,b)
    end
    local function journal_queue_len()
        return rt.tail-rt.head+1
    end
    local function line_event(kind,...)
        init_io()
        if not report_path then return false end
        local cols={clean(kind),timestamp()}
        for i=1,select("#",...) do cols[#cols+1]=clean(select(i,...)) end
        local row=table.concat(cols,"\t").."\n"
        if journal_queue_len()>=PERF.max_events or rt.bytes+#row>PERF.max_bytes then
            -- Bound both record count and actual byte size. Never spill
            -- synchronously to disk during a mission to save measurements.
            rt.dropped=rt.dropped+1
            rt.failed=true
            stopped_by_user=true
            io_error="FPS journal buffer full; Auto disabled, measurements incomplete"
            return false
        end
        rt.tail=rt.tail+1
        rt.journal[rt.tail]={line=row,kind=kind,cols=cols}
        rt.bytes=rt.bytes+#row
        return true
    end
    function M:record_mission_profile(bucket)
        if not bucket or bucket.config_logged then return end
        -- The preset label does not change rendering when all native values
        -- are identical. Keep only one dictionary definition for that renderer.
        local canonical=(bucket.started_signature or ""):gsub(
            "master_render_settings%.graphics_quality=[^;]*;?","")
        local id=M:profile_id(bucket.started_map,bucket.started_texture,
            bucket.started_protected,canonical)
        if not rt.profile_dictionary[id] then
            line_event("MISSION_PROFILE_DEF_V34",id,bucket.started_map,
                bucket.started_texture,bucket.started_protected,canonical)
            rt.profile_dictionary[id]=true
        end
        line_event("MISSION_CONFIG_REF_V34",bucket.mission_token,id)
        bucket.config_logged=true
    end
    local function journal_flush(on_exit)
        if ((active_context~="hub" or calibration) and not on_exit)
                or not report_path or rt.head>rt.tail or rt.io_fault then return false end
        -- On actual game shutdown the journal and checkpoint use different
        -- files. A checkpoint offset predates these appended records, so the
        -- next boot can safely replay them from the journal tail. Never let
        -- a half-written model snapshot prevent the final bounded flush.
        if not on_exit and learning and learning:is_ready()
                and not learning_restored then
            -- Do not mutate Lua hash tables while cooperative legacy cache
            -- export is iterating them with next(). Queue is bounded.
            return false
        end
        if not on_exit and learning and type(learning.checkpoint_busy)=="function"
                and learning:checkpoint_busy() then return false end
        -- No more than ~8 KiB / 40 rows / one open-close per idle tick.
        local n,bytes=0,0
        for i=rt.head,rt.tail do
            local row=rt.journal[i]
            if n>=PERF.flush_events or (n>0 and bytes+#row.line>PERF.flush_bytes) then break end
            bytes=bytes+#row.line;n=n+1
        end
        if n==0 then return false end
        local lines={}
        for i=rt.head,rt.head+n-1 do lines[#lines+1]=rt.journal[i].line end
        local ok,file=pcall(report_io.open,report_path,"a")
        if not ok or not file then
            rt.failed=true;io_error="Cannot append FPS journal to console_logs"
            return false
        end
        local committed_offset17
        local success=pcall(function()
            local wrote,err=file:write(table.concat(lines))
            if not wrote then error(err or "journal write") end
            if file.seek then committed_offset17=file:seek("end") end
            local closed,close_err=file:close()
            if closed==nil then error(close_err or "journal close") end
        end)
        if not success then
            rt.failed=true;rt.io_fault=true
            stopped_by_user=true
            io_error="Ambiguous journal batch write: Auto paused to avoid duplicate records"
            return false
        end
        -- Observe ONLY committed rows. Replay cannot count queued rows twice.
        for i=rt.head,rt.head+n-1 do
            local row=rt.journal[i]
            if row.kind=="MISSION_RESULT_V33" then
                M:mark17(row.cols[3],"journal",{offset=committed_offset17,
                    epoch=learning and learning:journal_epoch_id() or "legacy"})
            end
            if learning then
                local valid,reason=pcall(learning.observe,learning,row.kind,row.cols)
                if not valid then io_error="Learning observer: "..tostring(reason) end
            end
            rt.bytes=rt.bytes-#row.line
            rt.journal[i]=nil
        end
        rt.head=rt.head+n
        rt.written=rt.written+n;rt.flushes=rt.flushes+1
        if rt.head>rt.tail then
            rt.head=1;rt.tail=0;rt.bytes=0
        end
        return true
    end
    local function journal_preflight()
        init_io()
        if not report_path then return false end
        local ok,f=pcall(report_io.open,report_path,"a")
        if not ok or not f then
            io_error="Journal preflight failed";return false
        end
        local closed=pcall(f.close,f)
        return closed
    end
    local function say(message)
        -- Diagnostic events are journalled only. No chat, overlay or toast.
        line_event("NOTICE",message)
    end
    local function cal_chat(message)
        -- Used by explicitly invoked status commands, never broadcast.
        cal_last_status=tostring(message)
    end
    function M:attach_local_chat(_) return false end
    local function notice_once(key,message)
        if emitted_once[key] then return end
        emitted_once[key]=true
        line_event("UNSUPPORTED",key,message)
    end
    local function read_setting(group,id)
        local app=rawget(_G,"Application")
        if not app or type(app.user_setting)~="function" then return nil end
        local ok,value
        if id==nil then ok,value=pcall(app.user_setting,group)
        else ok,value=pcall(app.user_setting,group,id) end
        if ok then return value end
    end
    -- Snapshot at mod bootstrap. If the user selects a different preset or
    -- texture tier within the same process, we cannot prove that restart-only
    -- resources were actually reloaded. Refuse a falsely labelled baseline.
    rt.boot_preset=read_setting("master_render_settings","graphics_quality")
    rt.boot_texture=read_setting("master_render_settings","texture_quality")
    local function read_value(id)
        local cfg=QUALITY_CATALOG[id]
        if not cfg then return nil end
        local value=read_setting(cfg.group,id)
        if cfg.numeric then
            if type(value)=="number" and value==value then return value end
        elseif type(value)=="string" then
            for i=1,#cfg.levels do
                if cfg.levels[i]==value then return value end
            end
        end
        return nil
    end
    local function equal(id,a,b)
        if id=="lod_object_multiplier" and type(a)=="number" and type(b)=="number" then
            return abs(a-b)<0.045
        end
        return a==b
    end
    local function native_settings()
        if options_checked then return game_options end
        options_checked=true
        local ok,module=pcall(require,"scripts/settings/options/render_settings")
        if ok and type(module)=="table" and type(module.settings_by_id)=="table" then
            game_options=module.settings_by_id
        else
            notice_once("native_api","No verified native render_settings module; monitor only")
        end
        return game_options
    end
    local function tracked_options()
        if observed_list then return observed_list end
        observed_list={}
        local seen={}
        local function add(group,id)
            local key=group.."."..txt(id)
            if not seen[key] then seen[key]=true;observed_list[#observed_list+1]={group,id} end
        end
        for i=1,#ALL_IDS do
            local id=ALL_IDS[i]; add(QUALITY_CATALOG[id].group,id)
        end
        for i=1,#OBSERVED do add(OBSERVED[i][1],OBSERVED[i][2]) end
        for i=1,#PROTECTED do add(PROTECTED[i][1],PROTECTED[i][2]) end
        local native=native_settings()
        if native then
            for id,item in pairs(native) do
                if type(id)=="string" and type(item)=="table"
                        and (item.save_location=="render_settings"
                            or item.save_location=="master_render_settings"
                            or item.save_location=="performance_settings"
                            or item.save_location=="gore_settings") then
                    add(item.save_location,id)
                end
                -- HOTFIX17: a preset writes subordinate native settings too.
                -- Include these in signatures so readback/rollback cannot overlook a custom child value.
                if type(item)=="table" then
                    for _,choice in ipairs(item.options or {}) do
                        for group,values in pairs(choice.values or {}) do
                            if (group=="render_settings" or group=="master_render_settings"
                                or group=="performance_settings" or group=="gore_settings") and type(values)=="table" then
                                for key in pairs(values) do if type(key)=="string" then add(group,key) end end
                            end
                        end
                    end
                end
            end
        end
        table.sort(observed_list,function(a,b)
            return a[1].."."..txt(a[2]) < b[1].."."..txt(b[2])
        end)
        return observed_list
    end
    local function scalar_string(v)
        if type(v)=="table" then
            if type(v[1])=="number" and type(v[2])=="number" then
                return txt(v[1]).."x"..txt(v[2])
            end
            return "[table]"
        end
        return txt(v)
    end
    local function readonly_signature()
        if not rt.engine then
            local app=rawget(_G,"Application")
            local values={}
            for _,name in ipairs({"build","version"}) do
                local fn=app and app[name]
                if type(fn)=="function" then
                    local ok,v=pcall(fn)
                    if ok and (type(v)=="string" or type(v)=="number")
                            and tostring(v)~="" then
                        values[#values+1]=name.."="..clean(v)
                        rt.engine_trusted=true
                    end
                end
            end
            local gamebuild=rawget(_G,"GameBuildSettings")
            if type(gamebuild)=="table" then
                for _,name in ipairs({"build","version"}) do
                    local v=gamebuild[name]
                    if type(v)=="string" or type(v)=="number" then
                        values[#values+1]="game_"..name.."="..clean(v)
                        rt.engine_trusted=true
                    end
                end
            end
            rt.engine=#values>0 and table.concat(values,",") or "GAME_BUILD_NOT_EXPOSED"
        end
        local fields={"fps_model_revision=26","engine="..rt.engine}
        for i=1,#PROTECTED do
            local v=PROTECTED[i]
            fields[#fields+1]=v[1].."."..txt(v[2]).."="..scalar_string(read_setting(v[1],v[2]))
        end
        return table.concat(fields,";")
    end
    local function signature()
        local watch=tracked_options()
        local fields={}
        for i=1,#watch do
            local entry=watch[i]
            fields[i]=entry[1].."."..txt(entry[2]).."="..scalar_string(read_setting(entry[1],entry[2]))
        end
        return table.concat(fields,";")
    end
    local function remaining_signature(exclude)
        local fields={}
        local watch=tracked_options()
        for i=1,#watch do
            local entry=watch[i]; local id=entry[2]
            if not exclude[id] then
                fields[#fields+1]=entry[1].."."..txt(id).."="..scalar_string(read_setting(entry[1],id))
            end
        end
        return table.concat(fields,";")
    end
    local function current_map()
        local name,challenge,havoc="unknown","unknown","none"
        local ok,result=pcall(function()
            local mgr=rawget(_G,"Managers")
            local mission=mgr and mgr.state and mgr.state.mission
            if mission and type(mission.mission_name)=="function" then
                return mission:mission_name()
            end
        end)
        if ok and type(result)=="string" and #result>0 then name=result end
        ok,result=pcall(function()
            local mgr=rawget(_G,"Managers")
            local d=mgr and mgr.state and mgr.state.difficulty
            if d and type(d.get_challenge)=="function" then return d:get_challenge() end
        end)
        if ok and (type(result)=="number" or type(result)=="string") then
            challenge=txt(result)
        end
        ok,result=pcall(function()
            local mgr=rawget(_G,"Managers")
            local gm=mgr and mgr.state and mgr.state.game_mode
            local mode=gm and gm.game_mode and gm:game_mode()
            local extension=mode and mode.extension and mode:extension("havoc")
            return extension and extension.get_current_rank and extension:get_current_rank()
        end)
        if ok and type(result)=="number" then havoc=txt(result) end
        return clean(name).."~"..clean(challenge).."~"..clean(havoc)
    end
    local function context_key(s)
        return clean(s.map).."|"..clean(s.texture).."|"..clean(s.protected)
    end
    local function bucket_new(context)
        local mission=context=="mission"
        if mission then mission_counter=mission_counter+1 end
        local mutators,known=M:mutators17()
        return {mutators17=mutators,mutators_known17=known,context=context,count=0,seconds=0,stutters=0,long_stalls=0,
            max_ms=0,long_stall_max_ms=0,bins={},slow_ms={},warm=0,invalid=false,
            mission_token=mission and (timestamp().."_"..mission_counter) or nil,
            window_number=0,window=nil,config_logged=false,
            started_signature=mission and signature() or nil,
            started_map=mission and current_map() or nil,
            started_texture=mission and txt(read_setting("master_render_settings","texture_quality")) or nil,
            started_protected=mission and readonly_signature() or nil}
    end
    current=bucket_new("other")
    local function summary(bucket)
        if bucket.invalid or bucket.count<300 or bucket.seconds<=0 then return nil end
        local p99,p999=Histogram50.quantiles(bucket,BIN_MS,BUCKETS,bucket.count>=MIN_P999)
        return {mission_token=bucket.mission_token,config_logged=bucket.config_logged,
            mutators17=bucket.mutators17,mutators_known17=bucket.mutators_known17,
            context=bucket.context,count=bucket.count,seconds=bucket.seconds,
            avg=bucket.count/bucket.seconds,low1=p99 and 1000/p99 or nil,
            low01=p999 and 1000/p999 or nil,hitch_min=(bucket.stutters+bucket.long_stalls)*60/bucket.seconds,
            hitches=bucket.stutters+bucket.long_stalls,long_stalls=bucket.long_stalls,
            max_ms=max(bucket.max_ms,bucket.long_stall_max_ms),p99=p99,p999=p999,
            signature=bucket.started_signature or signature(),
            map=bucket.started_map or "unknown",texture=bucket.started_texture or "n/d",
            protected=bucket.started_protected or readonly_signature()}
    end
    local function mission_window(bucket,dt,ms,flush)
        if not bucket or bucket.context~="mission" then return end
        local w=bucket.window
        if not w and flush then return end
        if not w then
            w={context="mission_window",count=0,seconds=0,stutters=0,
                long_stalls=0,max_ms=0,long_stall_max_ms=0,bins={},slow_ms={},
                warm=0,invalid=false,start_sec=bucket.seconds-dt,
                started_signature=bucket.started_signature,
                started_map=bucket.started_map,
                started_texture=bucket.started_texture,
                started_protected=bucket.started_protected}
            bucket.window=w
        end
        if not flush then
            w.count=w.count+1
            w.seconds=w.seconds+dt
            w.max_ms=max(w.max_ms,ms)
            if ms>250 then
                w.slow_ms[#w.slow_ms+1]=ms
                if ms>=500 then
                    w.long_stalls=w.long_stalls+1
                    w.long_stall_max_ms=max(w.long_stall_max_ms,ms)
                end
            else
                local idx=min(BUCKETS,max(1,floor(ms/BIN_MS)+1))
                w.bins[idx]=(w.bins[idx] or 0)+1
            end
            if ms>=50 and ms<500 then w.stutters=w.stutters+1 end
        end
        if w.seconds>=30 or flush then
            if w.seconds>=10 and w.count>=300 then
                local sample=summary(w)
                if sample then
                    bucket.window_number=bucket.window_number+1
                    -- Names refer ONLY to measured frametime pressure. Do not
                    -- fabricate an enemy/horde label without verified game API.
                    local reference_ms=1000/max(1,bucket.count/max(0.01,bucket.seconds))
                    local window_ms=1000/max(1,sample.avg)
                    local pressure=window_ms/max(0.01,reference_ms)
                    local phase=sample.hitches>0 and "FRAME_HITCHES_OBSERVED"
                        or (pressure>=1.15 and "FRAME_HEAVY_OBSERVED"
                            or (pressure<=0.85 and "FRAME_LIGHT_OBSERVED"
                                or "FRAME_NORMAL_OBSERVED"))
                    rt.last_phase=phase
                    -- Complete settings are stored ONCE. Every subsequent
                    -- window is a short reference (typically <250 bytes),
                    -- rather than another 2.5-KB renderer configuration.
                    if not bucket.config_logged then
                        M:record_mission_profile(bucket)
                    end
                    line_event("MISSION_WINDOW_V26",bucket.mission_token,
                        bucket.started_map,bucket.started_texture,bucket.window_number,
                        phase,fmt("%.4f",pressure),fmt("%.4f",sample.avg),
                        fmt("%.4f",sample.low1 or 0),sample.count,
                        fmt("%.2f",sample.seconds),"@"..bucket.mission_token,
                        "OBSERVATIONAL; PROFILE_REF_V34")
                end
            end
            bucket.window=nil
        end
    end
    local function format_summary(s)
        if not s then return "no valid sample" end
        return fmt("map=%s texture=%s AVG=%.2f 1pct=%.2f 0.1pct=%s hitches/min=%.2f frames=%d sec=%.0f",
            s.map,s.texture,s.avg,s.low1 or 0,s.low01 and fmt("%.2f",s.low01) or "not_measured",
            s.hitch_min,s.count,s.seconds)
    end
    local function qualified(s)
        return s and s.context=="mission" and s.seconds>=MIN_SEC and s.count>=MIN_FRAMES
            and s.low01~=nil and s.map~="unknown" and not s.map:find("~unknown",1,true)
    end
    local function floors_ok(s)
        return qualified(s) and s.avg>options.target
            and s.low01>=max(30,options.target*options.low01_ratio)
            and s.low1>=options.target*options.low_ratio
            and s.hitch_min<=options.max_hitches
    end
    -- Compare whole scene profiles ONLY when all settings except texture
    -- match. Texture levels are human-controlled and require a restart.
    local function signature_without_texture(s)
        return (s or ""):gsub("master_render_settings%.texture_quality=[^;]*;?", "")
    end
    -- A completed texture tier is valid only for this full render profile.
    -- Changing AO, DLSS, output resolution, etc. invalidates the completion
    -- marker; individual measurements are still reused by their own exact key.
    local function bench_signature_from(full)
        return (full or ""):gsub("master_render_settings%.graphics_quality=[^;]*;?","")
    end
    local function bench_signature()
        return bench_signature_from(signature())
    end
    function M.calibration_write_set18(id)
        local excluded={["master_render_settings.graphics_quality"]=true}
        local native=native_settings()
        local def=native and native[id]
        if def and type(def.save_location)=="string" then
            excluded[def.save_location.."."..id]=true
        end
        for _,choice in ipairs(def and def.options or {}) do
            for group,values in pairs(choice.values or {}) do
                if (group=="render_settings" or group=="master_render_settings"
                    or group=="performance_settings" or group=="gore_settings") and type(values)=="table" then
                    for key in pairs(values) do excluded[group.."."..key]=true end
                end
            end
        end
        return excluded
    end
    local function bench_remaining_from(full,id)
        local parts={}
        local excluded=M.calibration_write_set18(id)
        for piece in ((full or "")..";"):gmatch("(.-);") do
            local field=piece:match("^(.-)=")
            if piece~="" and not excluded[field] then parts[#parts+1]=piece end
        end
        return table.concat(parts,";")
    end
    -- The preset gate uses only render environment and protected settings.
    -- Presets inherently vary their advanced configuration and sometimes
    -- textures: comparing their complete signatures would never match.
    function M:preset_token()
        -- The game may legitimately change Motion Blur with a native preset.
        -- Keep such advanced differences in the per-preset profile signature,
        -- not in the gate common to ALL three native preset measurements.
        local data="P28|"..CAL_SWEEP_TAG.."|"..readonly_signature()
            .."|fov="..scalar_string(read_setting("render_settings","vertical_fov"))
        local h=31
        for i=1,#data do h=(h*131+data:byte(i))%2147483647 end
        return fmt("P28_%08x",h)
    end
    local function cal_profile_token()
        local data="v27|"..guided_runtime.."|"..readonly_signature().."|"
            ..signature_without_texture(bench_signature())
        local h=7
        for i=1,#data do h=(h*131+data:byte(i))%2147483647 end
        return fmt("S27_%08x",h)
    end
    local function texture_profile_key(s)
        return clean(s.map).."|"..clean(s.protected).."|"..signature_without_texture(s.signature)
    end
    -- Runtime caches are also bounded: keeping only the TSV small would not
    -- prevent growth during months of uninterrupted play.
    function M:cache_admit(cache,limit)
        local count=0
        for _ in pairs(cache) do count=count+1 end
        if count>=limit then
            local oldest=next(cache)
            if oldest then cache[oldest]=nil end
        end
    end
    local function texture_observation(s, from_disk)
        if s.context~="mission" or not qualified(s) then return end
        local key=texture_profile_key(s)
        local profiles=texture_profiles[key]
        if not profiles then
            M:cache_admit(texture_profiles,96)
            profiles={};texture_profiles[key]=profiles
        end
        local level=s.texture
        local a=profiles[level]
        if not a then
            a={n=0,avg=0,low1=0,low01=0,map=s.map,texture=level}
            profiles[level]=a
        end
        a.n=a.n+1
        a.avg=a.avg+(s.avg-a.avg)/a.n
        a.low1=a.low1+(s.low1-a.low1)/a.n
        a.low01=a.low01+(s.low01-a.low01)/a.n
        if from_disk then return end
        -- Cross-restart data from different encounters is NOT an experiment.
        -- Require >=2 independent qualifying mission samples per texture.
        if a.n>=2 then
            for other,b in pairs(profiles) do
                if other~=level and b.n>=2 then
                    line_event("TEXTURE_OBSERVATION",s.map,other,level,
                        fmt("%.4f",a.avg-b.avg),
                        fmt("%.4f",a.low1-b.low1),
                        fmt("%.4f",a.low01-b.low01),
                        b.n,a.n,"CORRELATION_NOT_CAUSAL")
                end
            end
        end
    end
    local function step(id,up)
        local cfg=QUALITY_CATALOG[id]
        local old=read_value(id)
        if not cfg or old==nil then return nil end
        if cfg.numeric then
            local value=floor((old+(up and .2 or -.2))*10+.5)/10
            local lower=cfg.min
            local higher=options.max_lod
            if value<lower or value>higher or equal(id,old,value) then return nil end
            return old,value
        end
        local levels=cfg.levels
        local pos=nil
        for i=1,#levels do if levels[i]==old then pos=i;break end end
        if not pos then return nil end
        local next_index=pos+(up and 1 or -1)
        if next_index<1 or next_index>#levels then return nil end
        local min_index=1
        for i=1,#levels do if levels[i]==cfg.min then min_index=i;break end end
        if next_index<min_index then return nil end
        return old,levels[next_index]
    end
    local function native_choice(id,value)
        local cfg=QUALITY_CATALOG[id]
        local opts=native_settings()
        local template=opts and opts[id]
        if not cfg or not template or type(template.on_activated)~="function"
                or template.require_restart==true or template.disabled==true then return nil end
        if type(template.validation_function)=="function" then
            local ok,valid=pcall(template.validation_function)
            if not ok or valid==false then return nil end
        end
        if cfg.numeric then
            if template.type~="slider" or type(value)~="number" then return nil end
            if type(template.min_value)=="number" and value<template.min_value then return nil end
            if type(template.max_value)=="number" and value>template.max_value then return nil end
            if type(template.on_value_changed_function)~="function" then return nil end
            return template
        end
        if type(template.options)~="table" then return nil end
        for i=1,#template.options do
            local o=template.options[i]
            if o.id==value and o.require_restart==false
                    and type(o.values)=="table" and type(o.values.render_settings)=="table" then
                -- No hidden changes to upscaling/FG/RT/texture or other masters.
                for group,values in pairs(o.values) do
                    if group~="render_settings" then
                        if group~="master_render_settings" or type(values)~="table" then return nil end
                        for k in pairs(values) do if k~=id then return nil end end
                    end
                end
                return template
            end
        end
        return nil
    end
    local function preserves_enabled(id,old,new)
        local cfg=QUALITY_CATALOG[id]
        if cfg.numeric then return true end
        local opts=native_settings()
        local template=opts and opts[id]
        if not template or type(template.options)~="table" then return false end
        local before,after
        for i=1,#template.options do
            local o=template.options[i]
            if o.id==old then before=o.values and o.values.render_settings end
            if o.id==new then after=o.values and o.values.render_settings end
        end
        if type(before)~="table" or type(after)~="table" then return false end
        for k,v in pairs(before) do
            if v==true and after[k]~=true then
                notice_once(id..":"..new,"Would disable an enabled visual feature: "..k)
                return false
            end
        end
        for k,v in pairs(after) do
            if v==false and read_setting("render_settings",k)==true then
                notice_once(id..":"..new..":"..k,"Would disable active custom visual feature")
                return false
            end
        end
        return true
    end
    local function apply_native(id,value)
        if equal(id,read_value(id),value) then return true end
        local t=native_choice(id,value)
        if not t then return false,"native setting not safe/available" end
        local ok,err=pcall(t.on_activated,value,t)
        if not ok then return false,tostring(err) end
        if not equal(id,read_value(id),value) then return false,"native value did not change" end
        return true
    end
    local function encode_changes(changes)
        local fields={"PAIR2"}
        for i=1,#changes do
            local ch=changes[i]
            fields[#fields+1]=ch.id
            fields[#fields+1]=txt(ch.old)
            fields[#fields+1]=txt(ch.new)
        end
        return table.concat(fields,"|")
    end
    local function split_pipe(s)
        local result={}
        for val in (s.."|"):gmatch("(.-)|") do result[#result+1]=val end
        return result
    end
    local function parse_backup(text)
        if type(text)~="string" or text=="" then return nil end
        local p=split_pipe(text)
        local changes={}
        local start
        if p[1]=="PAIR2" then
            if #p~=4 and #p~=7 then return nil end
            start=2
        elseif #p==3 then start=1
        else return nil end
        for i=start,#p,3 do
            local id=p[i]
            local cfg=QUALITY_CATALOG[id]
            if not cfg or p[i+1]==nil or p[i+2]==nil then return nil end
            local old=cfg.numeric and tonumber(p[i+1]) or p[i+1]
            local new=cfg.numeric and tonumber(p[i+2]) or p[i+2]
            if old==nil or new==nil then return nil end
            changes[#changes+1]={id=id,old=old,new=new}
        end
        return #changes>0 and changes or nil
    end
    local function backup_write(changes)
        if not mod or type(mod.set)~="function" or type(mod.get)~="function" then return false end
        local record=encode_changes(changes)
        local ok=pcall(mod.set,mod,SAVE_KEY,record,false)
        if not ok then return false end
        local verify,value=pcall(mod.get,mod,SAVE_KEY)
        return verify and value==record
    end
    local function backup_clear()
        if mod and type(mod.set)=="function" then pcall(mod.set,mod,SAVE_KEY,"",false) end
    end
    local function rollback(reason)
        if not pending then return false end
        local changes=pending.changes
        -- If a user changed any affected option, do not overwrite their choice.
        for i=1,#changes do
            local ch=changes[i];local actual=read_value(ch.id)
            if not equal(ch.id,actual,ch.new) and not equal(ch.id,actual,ch.old) then
                stopped_by_user=true
                last_decision="Manual setting change; automatic rollback suspended"
                line_event("ROLLBACK_CONFLICT",last_decision,ch.id,actual)
                return false
            end
        end
        local all_ok=true
        for i=#changes,1,-1 do
            local ch=changes[i]
            if not equal(ch.id,read_value(ch.id),ch.old) then
                local ok,err=apply_native(ch.id,ch.old)
                if not ok then all_ok=false;line_event("ROLLBACK_ERROR",ch.id,err) end
                auto_writes=auto_writes+1
            end
        end
        if not all_ok then
            last_decision="Rollback delayed; backup retained for next hub"
            return false
        end
        pending=nil
        trial_samples={}
        baseline={}
        baseline_signature=nil
        backup_clear()
        hub_seconds=-3600
        last_decision="Rolled back: "..reason
        line_event("ROLLBACK",reason,encode_changes(changes))
        say(last_decision)
        return true
    end
    local function recover_backup()
        if pending or not mod or type(mod.get)~="function" then return end
        local ok,saved=pcall(mod.get,mod,SAVE_KEY)
        if not ok or type(saved)~="string" or saved=="" then return end
        if saved:sub(1,6)=="CALG3|" then
            local bits=split_pipe(saved)
            local spec=nil
            for i=1,#cal_spec_list do
                if cal_spec_list[i].id==bits[2] then spec=cal_spec_list[i];break end
            end
            if not spec or #bits<4 then
                stopped_by_user=true
                notice_once("cal_backup_invalid","Unknown calibration backup, manual review required")
                return
            end
            local function convert(v)
                if spec.kind=="slider" then return tonumber(v) end
                if spec.kind=="boolean" then
                    if v=="true" then return true end
                    if v=="false" then return false end
                    return nil
                end
                return v
            end
            local original=convert(bits[3])
            local actual=read_setting(spec.group,spec.id)
            local known=original~=nil and actual==original
            for i=4,#bits do
                if convert(bits[i])~=nil and actual==convert(bits[i]) then known=true end
            end
            if not known or original==nil then
                stopped_by_user=true
                notice_once("cal_backup_conflict","Calibration backup value conflict; restore manually")
                return
            end
            if actual~=original then
                local template=native_settings() and native_settings()[spec.id]
                if not template or type(template.on_activated)~="function" then
                    stopped_by_user=true
                    notice_once("cal_recovery_failed","Native setter unavailable; manual rollback needed")
                    return
                end
                local call_ok=pcall(template.on_activated,original,template)
                if not call_ok or read_setting(spec.group,spec.id)~=original then
                    stopped_by_user=true
                    notice_once("cal_recovery_failed","Cannot restore saved calibration baseline")
                    return
                end
            end
            backup_clear()
            line_event("CAL_RECOVERY","CALG3",spec.id,"RESTORED",txt(original))
            return
        end
        local changes=parse_backup(saved)
        if not changes then
            stopped_by_user=true
            notice_once("backup_invalid","Invalid old trial backup; Auto disabled until investigated")
            return
        end
        pending={changes=changes,recovery=true}
        if not warned_recovery then
            say("Recovering incomplete graphics trial in hub")
            warned_recovery=true
        end
        rollback("startup recovery")
    end
    local function key_changes(changes)
        local fields={}
        for i=1,#changes do
            local ch=changes[i]
            fields[#fields+1]=ch.id..":"..txt(ch.old)..">"..txt(ch.new)
        end
        return table.concat(fields,"+")
    end
    local function id_exclude(changes)
        local excluded={}
        for i=1,#changes do excluded[changes[i].id]=true end
        return excluded
    end
    local function model_key(map,texture,protected,chg_key,rest)
        return clean(map).."|"..clean(texture).."|"..clean(protected)
            .."|"..clean(chg_key).."|"..clean(rest)
    end
    local function store_cost(key,d_avg,d_low,d_low01,write,info)
        local m=learned[key]
        if not m then
            M:cache_admit(learned,192)
            m={n=0,avg=0,low=0,low01=0};learned[key]=m
        end
        m.n=m.n+1
        local da=d_avg-m.avg
        m.avg=m.avg+da/m.n
        m.m2_avg=(m.m2_avg or 0)+da*(d_avg-m.avg)
        local dl=d_low-m.low
        m.low=m.low+dl/m.n
        m.m2_low=(m.m2_low or 0)+dl*(d_low-m.low)
        local d01=d_low01-m.low01
        m.low01=m.low01+d01/m.n
        m.m2_low01=(m.m2_low01 or 0)+d01*(d_low01-m.low01)
        model_observations=model_observations+1
        if write then
            line_event("COST",key,fmt("%.4f",d_avg),fmt("%.4f",d_low),fmt("%.4f",d_low01),info or "AB")
        end
    end
    -- Sweep and stationary measurements are two DIFFERENT experiments.
    -- Historic v20 rows remain readable, but must never satisfy v21 sweep jobs.
    local function cal_history_key(texture,id,old,new,remaining,protected,method)
        method=method or (guided_runtime=="enabled" and CAL_SWEEP_TAG or CAL_STATIC_TAG)
        return table.concat({method,clean(texture),clean(id),clean(old),clean(new),
            clean(remaining),clean(protected)},"|")
    end
    local function cal_learn(texture,id,old,new,remaining,protected,delta,method)
        local key=cal_history_key(texture,id,old,new,remaining,protected,method)
        local a=cal_history[key]
        if not a then
            M:cache_admit(cal_history,512)
            a={n=0,mean=0};cal_history[key]=a
        end
        a.n=a.n+1
        local d=delta-a.mean
        a.mean=a.mean+d/a.n
        a.m2=(a.m2 or 0)+d*(delta-a.mean)
        return a
    end
    local function restore_learning()
        if not learning or learning_restored or not learning:is_ready() then return end
        local exported=type(learning.export_legacy_chunked)=="function"
            and learning:export_legacy_chunked(8) or learning:export_legacy()
        if not exported then return end
        cal_history=exported.cal_history
        learned=exported.learned
        texture_profiles=exported.texture_profiles
        bridge_statistics=exported.bridge_statistics
        mission_archive=exported.mission_archive
        model_observations=0
        for _,a in pairs(learned) do model_observations=model_observations+a.n end
        learning_restored=true
    end
    local function load_history()
        init_io()
        if not report_path then return end
        if mod and type(mod.io_dofile)=="function" then
            local ok,factory=pcall(mod.io_dofile,mod,
                "SmartGraphics/scripts/mods/SmartGraphics/SmartGraphics_learning")
            if ok and type(factory)=="function" then
                local ok_instance,instance=pcall(factory,{io=report_io,path=report_path,defer_checkpoint_on_import=true,
                    on_mission_observed=function(token,valid) M:mark17(token,"ingested",{ok=valid}) end})
                if ok_instance and type(instance)=="table"
                        and type(instance.open)=="function" then
                    learning=instance
                    local begun,ready=pcall(instance.open,instance)
                    local details=begun and instance:status() or nil
                    if begun and (ready or (details and not details.model_error
                            and details.original_file_size>0)) then
                        restore_learning()
                        return
                    end
                    learning=nil
                end
            end
        end
        io_error="SmartGraphics learning library unavailable; observational TSV remains enabled"
    end
    -- Opening and decoding model snapshots at mod bootstrap competes with
    -- game asset loading. Start only from a settled Hub, or before explicitly
    -- requested Meat Grinder AUTO calibration.
    local function quality_value(id,value)
        local cfg=QUALITY_CATALOG[id]
        if not cfg then return 0 end
        if cfg.numeric then return (type(value)=="number" and value or 0)*cfg.weight end
        for i=1,#cfg.levels do
            if cfg.levels[i]==value then return (i-1)*cfg.weight end
        end
        return 0
    end
    local function quality_change(changes)
        local score=0
        for i=1,#changes do
            local c=changes[i]
            score=score+quality_value(c.id,c.new)-quality_value(c.id,c.old)
        end
        return score
    end
    local function candidates()
        local up,down={},{}
        for i=1,#ALL_IDS do
            local id=ALL_IDS[i]
            if options.allowed[id] then
                for j=1,2 do
                    local is_up=j==1
                    if (options.strategy~="top_down" or not is_up)
                            and (options.strategy~="raise_only" or is_up) then
                        local old,new=step(id,is_up)
                        if old~=nil and new~=nil and native_choice(id,new)
                                and preserves_enabled(id,old,new) then
                            local c={id=id,old=old,new=new}
                            if is_up then up[#up+1]=c else down[#down+1]=c end
                        elseif old~=nil and new~=nil then
                            notice_once(id..":"..txt(new),"Unsafe native transition omitted")
                        end
                    end
                end
            end
        end
        local result={}
        for i=1,#up do result[#result+1]={changes={up[i]},type="up"} end
        for i=1,#down do result[#result+1]={changes={down[i]},type="down"} end
        if options.strategy=="quality_first" then
            for i=1,#down do
                for j=1,#up do
                    if down[i].id~=up[j].id then
                        local changes={down[i],up[j]}
                        local eligible=true
                        -- No two writes may own the same native output flag.
                        local native=native_settings()
                        local seen={}
                        for c=1,2 do
                            local item=changes[c]
                            local opt=native and native[item.id]
                            if opt and type(opt.options)=="table" then
                                for k=1,#opt.options do
                                    local x=opt.options[k]
                                    if x.id==item.new and x.values and x.values.render_settings then
                                        for flag in pairs(x.values.render_settings) do
                                            if seen[flag] then eligible=false end
                                            seen[flag]=true
                                        end
                                    end
                                end
                            end
                        end
                        if eligible then result[#result+1]={changes=changes,type="trade"} end
                    end
                end
            end
        end
        return result
    end
    local function baseline_valid()
        if #baseline<2 then return false end
        if baseline_signature~=signature() then return false end
        -- Before any auto write we need >=2 qualified missions from ONE
        -- comparable map/difficulty/texture/protected renderer profile.
        local counts={}
        for i=1,#baseline do
            local sample=baseline[i]
            if qualified(sample) then
                local key=context_key(sample)
                counts[key]=(counts[key] or 0)+1
                if counts[key]>=2 then return true end
            end
        end
        return false
    end
    local function candidate_prediction(baseline_sample,c)
        local ck=key_changes(c.changes)
        local other=remaining_signature(id_exclude(c.changes))
        local model=learned[model_key(baseline_sample.map,baseline_sample.texture,
            baseline_sample.protected,ck,other)]
        if model and model.n>=2 then return model.avg,"DIRECT" end
        if learning and learning:is_ready() then
            local value,source=learning:predict(baseline_sample.map,
                baseline_sample.texture,baseline_sample.protected,
                baseline_sample.signature,c.changes)
            if value then return value,source end
        end
        if #c.changes~=2 then return nil end
        local summed=0
        for i=1,2 do
            local ch=c.changes[i]
            local single_key=key_changes({ch})
            local rest=remaining_signature({[ch.id]=true})
            local single=learned[model_key(baseline_sample.map,baseline_sample.texture,
                baseline_sample.protected,single_key,rest)]
            if not single or single.n<2 then return nil end
            summed=summed+single.avg
        end
        return summed,"ADDITIVE_UNCERTAIN"
    end
    local function choose_candidate()
        local pool=candidates()
        local sig=signature()
        local all_healthy=floors_ok(baseline[#baseline]) and floors_ok(baseline[#baseline-1])
        local best,best_score,best_prediction=nil,-1e9,nil
        local tried_singles=0
        for i=1,#pool do
            local c=pool[i]
            if #c.changes==1 and attempted[sig.."@"..key_changes(c.changes)] then
                tried_singles=tried_singles+1
            end
        end
        for i=1,#pool do
            local c=pool[i]
            local ck=key_changes(c.changes)
            local key=sig.."@"..ck
            if not attempted[key] then
                local q=quality_change(c.changes)
                local eligible=true
                if not all_healthy and c.type=="up" then eligible=false end
                if c.type=="trade" and tried_singles<3 then eligible=false end
                if options.strategy=="top_down" and all_healthy then eligible=false end
                if options.strategy=="raise_only" and not all_healthy then eligible=false end
                local predicted=nil
                local sum,n,mission_evidence=0,0,0
                -- Predicted cost is used to rank/prune candidates, not to accept them.
                -- Only evidence from THE SAME map, texture, other options, and
                -- RT/FG/upscaler configuration participates in the prediction.
                for j=1,#baseline do
                    local s=baseline[j]
                    if s.signature==sig then
                        local est,source=candidate_prediction(s,c)
                        if est then
                            sum=sum+est;n=n+1
                            if source~="MG_SCREENING_ONLY" and source~="MG_PAIR_SCREENING_ONLY" then
                                mission_evidence=mission_evidence+1
                            end
                        end
                    end
                end
                if n>0 then predicted=sum/n end
                if predicted and mission_evidence>0 then
                    -- Prevent predicted sub-60 candidates, but leave a safety
                    -- margin for noise and don't extrapolate to other maps.
                    for j=max(1,#baseline-1),#baseline do
                        if baseline[j].avg+predicted < options.target-1 then
                            if q>=0 then eligible=false end
                        end
                    end
                    -- Do not pay in both FPS and image quality if previous
                    -- same-map tests already established a losing transition.
                    if q<0 and predicted < -0.5 then eligible=false end
                end
                if eligible then
                    -- MG data ranks experiments; it is NEVER a substitute for
                    -- measured in-mission floor validation.
                    if mission_evidence==0 and predicted then
                        predicted=max(-4,min(4,predicted))
                    end
                    local score
                    if all_healthy then
                        -- Quality benefit first, but FPS is not ignored. Try
                        -- trades after a few measured singles to learn effects.
                        score=q*4+(predicted or 0)*.65
                        if c.type=="trade" then
                            score=score+(tried_singles>=3 and 6 or -5)
                        elseif c.type=="down" then score=score-7 end
                        if predicted==nil then score=score+1 end
                    else
                        score=(predicted or 0)*1.8-q*.3
                        if c.type=="down" then score=score+6 end
                        if c.type=="trade" then score=score+(tried_singles>=2 and 3 or -6) end
                    end
                    -- Make deterministic ties, no RNG or AI guessing tiers.
                    score=score-i*.00001
                    if score>best_score then best,best_score,best_prediction=c,score,predicted end
                end
            end
        end
        return best,best_prediction
    end
    -- Observational bridge: only same mission/difficulty, texture, protected
    -- renderer and exactly one changed option. Different encounters still
    -- cannot establish causality. Archive is bounded and survives via SAMPLE.
    local function mission_signature_delta(a,b)
        local ka,kb={},{}
        for v in ((a or "")..";"):gmatch("(.-);") do
            if v~="" then local k,x=v:match("^(.-)=(.*)$");if k then ka[k]=x end end
        end
        for v in ((b or "")..";"):gmatch("(.-);") do
            if v~="" then local k,x=v:match("^(.-)=(.*)$");if k then kb[k]=x end end
        end
        local id,old,new,count=nil,nil,nil,0
        for k,v in pairs(ka) do
            if not kb[k] then return nil end
            if v~=kb[k] and k~="master_render_settings.graphics_quality" then
                count=count+1
                id=k:match("%.([^%.]+)$");old=v;new=kb[k]
            end
        end
        for k in pairs(kb) do if ka[k]==nil then return nil end end
        if count~=1 then return nil end
        return id,old,new
    end
    local function mission_bridge(s)
        if not qualified(s) then return end
        local key=s.map.."|"..s.texture.."|"..s.protected
        local archived=mission_archive[key]
        if not archived then
            M:cache_admit(mission_archive,24)
            archived={}
        end
        for i=#archived,1,-1 do
            local prev=archived[i]
            local id,old,new=mission_signature_delta(prev.signature,s.signature)
            if id and prev.avg>0 and s.avg>0 and prev.count>=MIN_FRAMES then
                local d_fps=s.avg-prev.avg
                local d_ms=1000/s.avg-1000/prev.avg
                line_event("MISSION_PAIR",s.map,s.texture,id,old,new,
                    fmt("%.4f",d_fps),fmt("%.5f",d_ms),
                    fmt("%.4f",s.low1-prev.low1),fmt("%.4f",s.low01-prev.low01),
                    prev.count,s.count,"OBSERVATIONAL_NOT_CAUSAL")
                local rest=bench_remaining_from(prev.signature,id)
                local m=cal_history[cal_history_key(s.texture,id,old,new,rest,s.protected,CAL_SNAKE_TAG)]
                local direction=1
                if not m or m.n==0 then
                    m=cal_history[cal_history_key(s.texture,id,new,old,rest,s.protected,CAL_SNAKE_TAG)]
                    direction=-1
                end
                if m and m.n>0 then
                    local mg=m.mean*direction
                    local mg_ms=1000/math.max(1,prev.avg+mg)-1000/math.max(1,prev.avg)
                    local stat_key=s.map.."|"..s.texture.."|"..id.."|"..old..">"..new
                    local v=bridge_statistics[stat_key]
                    if not v then
                        M:cache_admit(bridge_statistics,64)
                        v={n=0,mg=0,mission=0};bridge_statistics[stat_key]=v
                    end
                    v.n=v.n+1
                    v.mg=v.mg+(mg-v.mg)/v.n
                    v.mission=v.mission+(d_fps-v.mission)/v.n
                    line_event("MG_MISSION_BRIDGE",s.map,s.texture,id,old,new,
                        fmt("%.4f",mg),fmt("%.4f",d_fps),
                        fmt("%.5f",mg_ms),fmt("%.5f",d_ms),
                        v.n,"OBSERVATIONAL_NOT_CAUSAL")
                end
                -- Compare a few recent sessions, not hundreds of nearly
                -- identical pairings and not cross-map or cross-difficulty.
                break
            end
        end
        archived[#archived+1]=s
        if #archived>2 then table.remove(archived,1) end
        mission_archive[key]=archived
    end
    local function mission_option_snapshot(s)
        local token=s.mission_token or rt.mission_completed_token or "UNKNOWN"
        local mem=s.memory17 or rt.pending_mission_memory
        local used=mem and mem[11] or "N/A"
        local budget=mem and mem[12] or "N/A"
        local qualification=qualified(s) and "QUALIFIED" or "OBSERVATIONAL"
        local queued17=line_event("MISSION_RESULT_V33",token,
            fmt("%.4f",s.avg),fmt("%.4f",s.low1 or 0),
            s.low01 and fmt("%.4f",s.low01) or "N/A",
            fmt("%.4f",s.hitch_min),s.count,fmt("%.2f",s.seconds),
            qualification,used,budget)
        M:mark17(token,"queued",{ok=queued17})
        if mem then
            line_event("MISSION_MEMORY_V33",token,
                mem[1],mem[2],mem[3],mem[4],mem[5],mem[6],
                mem[7],mem[8],mem[9],mem[10],mem[11],mem[12],mem[13])
            rt.pending_mission_memory=nil
        end
    end
    local function add_sample(s)
        if not s then return end
        if s.context=="mission" then
            local token=s.mission_token or rt.mission_completed_token or "UNKNOWN"
            if not s.config_logged then
                M:record_mission_profile({mission_token=token,started_map=s.map,
                    started_texture=s.texture,started_protected=s.protected,
                    started_signature=s.signature,config_logged=false})
                rt.mission_completed_has_config=true
            end
        end
        if s.context~="mission" then
            line_event("SAMPLE",s.map,s.texture,s.protected,s.signature,
                fmt("%.4f",s.avg),fmt("%.4f",s.low1 or 0),
                s.low01 and fmt("%.4f",s.low01) or "NA",
                fmt("%.4f",s.hitch_min),s.count,s.seconds,"INSUFFICIENT")
            return
        end
        s.qualified17=qualified(s)
        M:mark17(s.mission_token,"measured",{qualification=s.qualified17 and "QUALIFIED" or "OBSERVATIONAL",count=s.count,seconds=s.seconds})
        mission_option_snapshot(s)
        M:observe17(s)
        if not qualified(s) then return end
        texture_observation(s,false)
        mission_bridge(s)
        -- Never run full model analysis or checkpoint serialization on the
        -- mission exit / loading transition. Hub-only background worker does it.
        rt.checkpoint_requested=true
        local key=context_key(s).."|"..s.signature
        local list=sample_history[key]
        if not list then
            M:cache_admit(sample_history,64)
            list={};sample_history[key]=list
        end
        list[#list+1]=s
        if #list>5 then table.remove(list,1) end
        if pending then
            if s.signature~=pending.signature then
                stopped_by_user=true
                last_decision="Configuration changed during trial; Auto paused"
                line_event("CONFLICT",last_decision)
                return
            end
            local matched=0
            for i=1,#pending.baseline do
                if context_key(s)==context_key(pending.baseline[i]) then matched=matched+1 end
            end
            if matched>=2 then trial_samples[#trial_samples+1]=s end
        else
            if baseline_signature~=s.signature then
                if baseline_signature~=nil then
                    stopped_by_user=true
                    last_decision="Manual graphics edit; rearm optimizer to continue"
                    line_event("MANUAL_CHANGE",baseline_signature,s.signature)
                end
                baseline_signature=s.signature
                baseline={}
            end
            baseline[#baseline+1]=s
            if #baseline>16 then table.remove(baseline,1) end
        end
    end
    local function comparable_baseline(s)
        local selected={}
        if not pending then return nil end
        for i=1,#pending.baseline do
            local b=pending.baseline[i]
            if context_key(b)==context_key(s) then selected[#selected+1]=b end
        end
        if #selected==0 then return nil end
        local a={avg=0,low1=0,low01=0,hitch_min=0}
        for i=1,#selected do
            local b=selected[i]
            a.avg=a.avg+b.avg;a.low1=a.low1+b.low1
            a.low01=a.low01+b.low01;a.hitch_min=a.hitch_min+b.hitch_min
        end
        for k,v in pairs(a) do a[k]=v/#selected end
        return a
    end
    local function compare_trial()
        if not pending or pending.recovery or #trial_samples<2 then return end
        local ch=pending.changes
        local avg_gain,low_gain,low01_gain,hitch_gain=0,0,0,0
        local count=0
        local all_healthy=true
        local per_map={}
        for i=1,#trial_samples do
            local s=trial_samples[i]
            local before=comparable_baseline(s)
            if before then
                count=count+1
                avg_gain=avg_gain+s.avg-before.avg
                low_gain=low_gain+s.low1-before.low1
                low01_gain=low01_gain+s.low01-before.low01
                hitch_gain=hitch_gain+s.hitch_min-before.hitch_min
                all_healthy=all_healthy and floors_ok(s)
                per_map[#per_map+1]={map=s.map,texture=s.texture,
                    protected=s.protected,avg=s.avg-before.avg,
                    low=s.low1-before.low1,low01=s.low01-before.low01}
            end
        end
        if count<2 then return end
        avg_gain=avg_gain/count;low_gain=low_gain/count
        low01_gain=low01_gain/count;hitch_gain=hitch_gain/count
        local quality_gain=quality_change(ch)
        local baseline_healthy=true
        for i=1,#pending.baseline do baseline_healthy=baseline_healthy and floors_ok(pending.baseline[i]) end
        -- Pareto-inspired score: improvements in stable frametime count,
        -- and quality has a meaningful price; no fictitious fixed FPS cost.
        local utility=quality_gain*1.6+avg_gain*.3+low01_gain*.38+low_gain*.12-hitch_gain*1.0
        local keep=false
        if baseline_healthy then
            keep=all_healthy and utility>0.3
                and (avg_gain>=-max(3,options.target*.075))
                and low01_gain>=-max(3,options.target*.095)
        else
            -- When below floors, allow a measured improvement to retain even
            -- if more safe reductions are needed on subsequent sessions.
            keep=(all_healthy or avg_gain>=2 or low01_gain>=2)
                and utility>0.15 and avg_gain>=-1 and low01_gain>=-1
        end
        local chkey=key_changes(ch)
        local excluded=id_exclude(ch)
        local other=pending.remaining
        -- Each map's signed result is learned separately. The next candidate
        -- for another map cannot reuse it as a universal cost.
        for i=1,#per_map do
            local m=per_map[i]
            store_cost(model_key(m.map,m.texture,m.protected,chkey,other),m.avg,m.low,m.low01,
                true,keep and "ACCEPTED" or "REJECTED")
        end
        attempted[pending.old_signature.."@"..chkey]=true
        line_event("VERDICT",chkey,fmt("%.3f",quality_gain),fmt("%.3f",avg_gain),
            fmt("%.3f",low_gain),fmt("%.3f",low01_gain),fmt("%.3f",utility),
            keep and "ACCEPT" or "REJECT",count)
        if not keep then
            last_decision=fmt("Rejected %s: AVG %+.2f, 0.1pct %+.2f, quality %+.2f",
                chkey,avg_gain,low01_gain,quality_gain)
            rollback(last_decision)
            return
        end
        last_decision=fmt("Accepted %s: AVG %+.2f, 0.1pct %+.2f, quality %+.2f",
            chkey,avg_gain,low01_gain,quality_gain)
        last_applied={changes=ch,avg_delta=avg_gain,low01_delta=low01_gain,quality_delta=quality_gain}
        baseline=trial_samples
        baseline_signature=pending.signature
        trial_samples={}
        pending=nil
        backup_clear()
        hub_seconds=-3600
        say(last_decision)
    end
    local function vram_high()
        local m=rawget(_G,"Memory")
        if m and type(m.vram_usage)=="function" and type(m.vram_budget)=="function" then
            local a,u=pcall(m.vram_usage)
            local b,budget=pcall(m.vram_budget)
            return a and b and type(u)=="number" and type(budget)=="number"
                and budget>0 and u/budget>=.9
        end
        return false
    end
    local function auto_hub()
        if options.mode~="auto" or stopped_by_user or hub_seconds<HUB_QUIET then return end
        if pending then
            if pending.recovery then rollback("recovery")
            elseif pending.failed then rollback("failed apply retry")
            elseif pending.signature~=signature() then
                stopped_by_user=true
                line_event("CONFLICT","Manual change while trial active; original values not overwritten")
            else compare_trial() end
            return
        end
        if auto_writes>=MAX_WRITES then
            last_decision="This session's safety write budget is exhausted"
            return
        end
        if not baseline_valid() then return end
        local c,prediction=choose_candidate()
        if not c then last_decision="No more safe untested candidate combinations";return end
        local positive=quality_change(c.changes)>0
        if positive and vram_high() then last_decision="VRAM >=90pct, quality increase deferred";return end
        if not backup_write(c.changes) then
            last_decision="Cannot verify persistent rollback backup; Auto remains read-only"
            line_event("ERROR",last_decision)
            return
        end
        local old_signature=signature()
        pending={changes=c.changes,type=c.type,old_signature=old_signature,
            remaining=remaining_signature(id_exclude(c.changes)),baseline={},signature=nil}
        for i=1,#baseline do pending.baseline[i]=baseline[i] end
        local all_ok=true
        local err=""
        for i=1,#c.changes do
            local ch=c.changes[i]
            local ok,message=apply_native(ch.id,ch.new)
            auto_writes=auto_writes+1
            if not ok then all_ok=false;err=tostring(message);break end
        end
        if not all_ok then
            pending.failed=true
            line_event("APPLY_ERROR",key_changes(c.changes),err)
            rollback("failed native apply: "..err)
            return
        end
        pending.signature=signature()
        trial_samples={}
        hub_seconds=-3600
        last_decision="TEST "..key_changes(c.changes).."; compare next matched-map missions"
        line_event("TEST",key_changes(c.changes),c.type,prediction or "NO_MODEL",pending.old_signature,pending.signature)
        say(last_decision)
    end
    -- Interactive, local-only Meat Grinder calibration. One texture tier is
    -- measured per game launch; texture changes are never made by this module.
    -- Each other setting is varied in isolation as A/B/B/A (two measurements
    -- per state) with a settling interval after changes. Results are screening
    -- estimates for this scene, NOT a 0.1pct LOW guarantee for real missions.
    local CAL_WINDOWS={"A1","B1","B2","A2"}
    local function cal_guided()
        return guided_runtime=="enabled"
    end
    -- The orientation object belongs to the LOCAL player. Never rotate a
    -- different object's view after a scene change or player respawn.
    local function cal_restore_camera(c,context)
        if not c or not c.camera then return end
        local cam=c.camera
        if context=="training" and cam.orientation
                and type(cam.orientation.yaw)=="number"
                and type(cam.orientation.pitch)=="number" then
            cam.orientation.yaw=cam.yaw
            cam.orientation.pitch=cam.pitch
        end
        c.camera=nil
    end
    -- Menu/Escape is a PAUSE, not an abort. Keep completed windows and the
    -- rollback backup, but discard the interrupted partial window. No frame
    -- measured during a menu or the ten-second resume countdown is credited.
    local function cal_pause(c,reason)
        if not c then return end
        if c.paused then
            -- A second menu opening during the resume countdown starts a
            -- fresh ten seconds after THAT menu, never just the remainder.
            if (c.resume_wait or 0)<CAL_AUTO_DELAY then
                c.resume_wait=CAL_AUTO_DELAY
                line_event("CAL_PAUSE_RESET_V29",c.texture,reason,
                    "RESUME_COUNTDOWN_RESTARTED")
            end
            return
        end
        c.paused=true
        c.resume_wait=CAL_AUTO_DELAY
        c.timer=0
        c.phase="settle"
        c.window_data={frames=0,seconds=0,slow_frames=0}
        c.camera_wait=0;c.input_wait=0
        c.camera_stall=0;c.input_stall=0
        c.last_camera_frames=c.camera_frames or 0
        c.last_input_calls=c.input_calls or 0
        local win=c.windows and c.windows[c.window]
        line_event("CAL_PAUSE_V29",c.texture,c.kind or "custom",
            c.index or 1,win and win.label or "?",reason,
            "RETRY_SAME_WINDOW_AFTER_10S")
        cal_chat("PAUZA: po zamknieciu menu kamera wroci na start; "
            .."odczekam 10 s i powtorze przerwane okno. "
            .."Zakonczone pomiary pozostaja zapisane.")
    end
    function M:enable_guided(ok,reason)
        if calibration then return false end
        guided_runtime=ok and "enabled" or "unavailable"
        guided_reason=reason or "no native guided hooks"
        -- No boot-time journal entry. On an untouched installation the first
        -- Hub visit must require NO disk I/O at all.
        return ok==true
    end
    -- Used only from DefaultPlayerOrientation.pre_update, AFTER game update.
    -- InputService still reads the actual player input, which is masked below.
    function M:on_orientation(orientation_owner,main_dt)
        local c=calibration
        if not c or c.paused or not cal_guided() or active_context~="training"
                or cal_menu_open then return end
        -- A non-local orientation callback must not rotate another unit.
        -- Reject only when BOTH identities are actually exposed by the API;
        -- do not invent a player identity from an unknown orientation object.
        local pm=rawget(_G,"Managers")
        pm=pm and pm.player
        local ok_player,player=false,nil
        if pm and type(pm.local_player_safe)=="function" then
            ok_player,player=pcall(pm.local_player_safe,pm,1)
        end
        local owner_unit=orientation_owner and (orientation_owner._unit
            or orientation_owner._player_unit or orientation_owner._owner_unit)
        local local_unit=ok_player and player and player.player_unit
        if owner_unit and local_unit and owner_unit~=local_unit then
            if not c.camera_owner_rejected then
                c.camera_owner_rejected=true
                line_event("CAL_CAMERA_NONLOCAL_REJECT_V41",c.texture,
                    "owner_and_local_unit_differ")
            end
            return
        end
        local o=orientation_owner and orientation_owner._orientation
        if not o or type(o.yaw)~="number" or type(o.pitch)~="number" then return end
        if not c.camera then
            c.camera={orientation=o,yaw=o.yaw,pitch=o.pitch}
            line_event("CAL_CAMERA_CAPTURE",c.texture,fmt("original_yaw=%.5f",o.yaw),
                fmt("original_pitch=%.5f",o.pitch),"reference_yaw=0",
                "reference_pitch=0","sweep_deg=360LEFT_360RIGHT")
        elseif c.camera.orientation~=o then
            c.runtime_error="The native player orientation changed during a test"
            return
        end
        local sweep=0
        if not c.paused and c.phase=="measure" then
            local u=min(1,max(0,c.timer/max(0.001,cal_seconds)))
            -- Two complete rotations inside the MEASURE window, not during
            -- settling: left 360, then right 360 back to the same yaw.
            if u<=0.5 then sweep=-2*CAL_SWEEP_TWOPI*u
            else sweep=-CAL_SWEEP_TWOPI+2*CAL_SWEEP_TWOPI*(u-0.5) end
        end
        -- Absolute orientation for every window AND every new visit. Without
        -- it, a user facing a different wall produces an unrelated benchmark.
        o.yaw=sweep%CAL_SWEEP_TWOPI
        o.pitch=0
        c.camera_frames=(c.camera_frames or 0)+1
    end
    -- Only player GAMEPLAY actions are intercepted. Chat, menus and OS shortcuts
    -- remain usable. Both InputService._get and _get_simulate are hooked.
    -- HOTFIX23 read-only ownership handshake. No state change, export or I/O.
    function M:owns_combat_input23()
        return calibration~=nil and not calibration.paused and cal_guided()
            and active_context=="training" and not cal_menu_open
    end
    function M:filter_input(service,action,value)
        local c=calibration
        -- HOTFIX18: countdown/import/completed tiers never own player input.
        if not c or c.paused or not cal_guided()
                or active_context~="training" or cal_menu_open
                or not service or service.type~="Ingame" then
            return value
        end
        if c then c.input_calls=(c.input_calls or 0)+1 end
        local key=tostring(action)
        if CAL_ESCAPE_ACTIONS[key] or key:find("chat",1,true) then
            if value==true and (CAL_ESCAPE_ACTIONS[key] and key~="chat"
                    and key~="chat_message" and key~="open_chat" and key~="chat_input") then
                -- Escape is forwarded to the native menu. It pauses the
                -- benchmark; only explicit STOP and true errors may abort.
                if c then cal_pause(c,"ESC_OR_MENU")
                elseif rt.training_guard then
                    training_seconds=0
                    rt.training_guard_seconds=0
                    line_event("CAL_COUNTDOWN_RETRY_V29","ESC_BEFORE_START")
                end
            end
            return value
        end
        local ok,neutral=pcall(service.get_default,service,action)
        if ok and neutral~=nil then return neutral end
        -- Unknown action types must never be guessed: abort at the next tick.
        if c then c.runtime_error="Cannot safely neutralize input: "..key
        else rt.training_guard=false;training_auto_attempted=true end
        -- Prefer inert primitives if the native mapping cannot expose a default.
        if type(value)=="boolean" then return false end
        if type(value)=="number" then return 0 end
        return value
    end
    local function cal_allowed_context(context)
        return context=="training" or context=="hub"
    end
    local function cal_get_saved(key)
        if not mod or type(mod.get)~="function" then return nil end
        local ok,value=pcall(mod.get,mod,key)
        return ok and value or nil
    end
    local function cal_set_saved(key,value)
        if not mod or type(mod.set)~="function" or type(mod.get)~="function" then return false end
        local ok=pcall(mod.set,mod,key,value,false)
        if not ok then return false end
        local checked,actual=pcall(mod.get,mod,key)
        return checked and actual==value
    end
    -- Every factory preset gets its own exact base profile and texture tier.
    -- A CUSTOM step is not interchangeable with CUSTOM of a different preset.
    -- No stage can be declared complete merely because another tier happened
    -- to have the same label or produced a similar FPS.
    function M:preset_valid_record(name)
        local value=cal_get_saved(rt.preset_prefix..name)
        local profile=cal_get_saved(rt.preset_profile_prefix..name)
        local prefix=M:preset_token().."|"
        return type(value)=="string" and value:sub(1,#prefix)==prefix
            and type(profile)=="string" and profile:find("|",1,true)~=nil
    end
    -- Cached diagnostic baseline belongs to the native renderer footprint,
    -- including texture and protected configuration, NOT to the preset label.
    -- No duplicate camera benchmark for a visually identical renderer.
    function M:reuse_identical_baseline(name)
        if not learning or not learning:is_ready() or not learning.baseline_seen then
            return false
        end
        local texture=txt(read_setting("master_render_settings","texture_quality"))
        local protected=readonly_signature()
        local profile=texture.."|"..cal_profile_token()
        local fps=rt.baseline_unflushed[M:preset_token().."|"..profile]
            or learning:baseline_seen(texture,protected,bench_signature())
        if not fps then return false end
        local known=cal_get_saved(rt.preset_profile_prefix..name)
        if known==profile and M:preset_valid_record(name) then return true end
        if cal_set_saved(rt.preset_profile_prefix..name,profile)
                and cal_set_saved(rt.preset_prefix..name,
                    M:preset_token().."|"..texture.."|"..fmt("%.3f",fps)) then
            line_event("PRESET_REUSED_V35",name,texture,
                "IDENTICAL_NATIVE_RENDERER",fmt("%.3f",fps))
            return true
        end
        return false
    end
    function M:tier_completed(tier)
        local marker=cal_get_saved(CAL_TIER_DONE_PREFIX..tier)
        local evidence=false
        if learning and learning:is_ready() and learning.has_tier_baseline then
            evidence=learning:has_tier_baseline(tier,readonly_signature())
        end
        -- Newly measured baselines are buffered until the first quiet Hub.
        for key in pairs(rt.baseline_unflushed) do
            if type(marker)=="string" and key:sub(1,#marker+1)==marker.."|"
                    and key:find("|"..tier.."|",1,true) then evidence=true;break end
        end
        if marker==M:preset_token() and evidence then return true end
        for i=1,#rt.native_presets do
            local name=rt.native_presets[i]
            local profile=cal_get_saved(rt.preset_profile_prefix..name)
            if type(profile)=="string" and profile:sub(1,#tier+1)==tier.."|"
                    and evidence and M:preset_custom_done(name) then return true end
        end
        return false
    end
    function M:preset_custom_done(name)
        if not M:preset_valid_record(name) then return false end
        local expected=cal_get_saved(rt.preset_profile_prefix..name)
        local done=cal_get_saved(rt.custom_prefix..name)
        return done==expected or done=="UNAVAILABLE|"..expected
    end
    -- Preset label is independent of the ACTUAL texture_quality. A native
    -- LOW/MEDIUM/HIGH benchmark remains a native baseline. An already-custom
    -- renderer gets its own independently measured baseline per texture tier
    -- and full configuration signature; it is NEVER mislabelled as a factory
    -- preset. Neither texture nor graphics preset is switched by this gate.
    function M:custom_baseline_name(texture)
        return "custom_"..texture
    end
    function M:valid_baseline_evidence(texture,profile)
        local fps=rt.baseline_unflushed[M:preset_token().."|"..profile]
        if not fps and learning and learning:is_ready()
                and learning.baseline_seen then
            fps=learning:baseline_seen(texture,readonly_signature(),bench_signature())
        end
        return fps ~= nil and fps ~= false
    end
    -- Prefer the selected native preset if present. For a genuine CUSTOM,
    -- first reuse a matching verified native baseline (if one exists), then
    -- consider the dedicated CUSTOM_<texture> profile.
    function M:next_stage(selected)
        selected=selected or read_setting("master_render_settings","graphics_quality")
        local selected_native=false
        for i=1,#rt.native_presets do
            if selected==rt.native_presets[i] then selected_native=true;break end
        end
        if selected_native then
            local here=txt(read_setting("master_render_settings","texture_quality"))
                .."|"..cal_profile_token()
            -- Settings alone are not evidence after the user erases TSV/A/B.
            -- A genuine model baseline or the just-finished local benchmark
            -- must exist before accepting any saved preset marker.
            local evidenced=M:valid_baseline_evidence(
                txt(read_setting("master_render_settings","texture_quality")),here)
            if not evidenced then return "preset",selected end
            if not M:preset_valid_record(selected)
                    or cal_get_saved(rt.preset_profile_prefix..selected)~=here then
                M:reuse_identical_baseline(selected)
            end
            if not M:preset_valid_record(selected)
                    or cal_get_saved(rt.preset_profile_prefix..selected)~=here then
                return "preset",selected
            end
            if not M:preset_custom_done(selected) then return "custom",selected end
        elseif selected=="custom" then
            local texture=read_setting("master_render_settings","texture_quality")
            if texture~="low" and texture~="medium" and texture~="high" then
                return "wait",nil -- unsafe/unknown native texture tier
            end
            local here=texture.."|"..cal_profile_token()
            -- A native baseline whose renderer footprint is EXACTLY this
            -- custom configuration may finish its pending custom sweep.
            for i=1,#rt.native_presets do
                local name=rt.native_presets[i]
                if M:preset_valid_record(name)
                        and cal_get_saved(rt.preset_profile_prefix..name)==here
                        and M:valid_baseline_evidence(texture,here)
                        and not M:preset_custom_done(name) then
                    return "custom",name
                end
            end
            local name=M:custom_baseline_name(texture)
            M:reuse_identical_baseline(name)
            -- A completion marker is trusted only with exact renderer baseline evidence.
            if cal_get_saved(CAL_DONE_PREFIX..texture)==cal_profile_token()
                    and M:valid_baseline_evidence(texture,here) then
                local complete=true
                for _,tier in ipairs(CAL_TEXTURES) do if not M:tier_completed(tier) then complete=false end end
                return complete and "complete" or "wait",nil
            end
            local matching=M:preset_valid_record(name)
                and cal_get_saved(rt.preset_profile_prefix..name)==here
            if not matching or not M:valid_baseline_evidence(texture,here) then
                return "custom_baseline",name
            end
            if not M:preset_custom_done(name) then return "custom",name end
        end
        -- Only the three distinct texture tiers are mandatory. Native preset
        -- names may share one renderer and must not force duplicate tests.
        for i=1,#CAL_TEXTURES do
            if not M:tier_completed(CAL_TEXTURES[i]) then return "wait",nil end
        end
        return "complete",nil
    end
    function M:preset_missing()
        local missing={}
        for i=1,#CAL_TEXTURES do
            local tier=CAL_TEXTURES[i]
            if not M:tier_completed(tier) then missing[#missing+1]=tier end
        end
        return missing
    end
    function M:log_preset_summary()
        local entries={}
        local common_texture=nil
        for i=1,#rt.native_presets do
            local id=rt.native_presets[i]
            local value=cal_get_saved(rt.preset_prefix..id)
            local marker,tier,fps=type(value)=="string"
                and value:match("^([^|]+)|([^|]+)|([^|]+)$")
            fps=tonumber(fps)
            if not marker or marker~=M:preset_token() or not fps then return end
            if not common_texture then common_texture=tier
            elseif common_texture~=tier then common_texture="MIXED" end
            entries[#entries+1]=id.."="..fmt("%.3f",fps).."fps@"..tier
        end
        line_event("PRESET_COMPARISON_V27",table.concat(entries,";"),
            common_texture=="MIXED" and "DIFFERENT_TEXTURES_NOT_COMPARABLE"
                or "SAME_TEXTURE_SCREENING_ONLY",
            "NON_SIMULTANEOUS_MEAT_GRINDER_RUNS; NOT_MISSION_0_1_LOW")
    end
    -- Only the known, independently reversible visual options may be modified.
    -- Every other native setting is inventoried but never changed by a test.
    local function cal_spec(id)
        for i=1,#cal_spec_list do
            if cal_spec_list[i].id==id then return cal_spec_list[i] end
        end
        return nil
    end
    local function cal_read(spec)
        return read_setting(spec.group,spec.id)
    end
    local function cal_eq(a,b)
        if type(a)=="number" and type(b)=="number" then
            return abs(a-b)<0.0009
        end
        return a==b
    end
    local function cal_template(spec)
        if not spec then return nil,"no spec" end
        local opts=native_settings()
        local t=opts and opts[spec.id]
        if not t or t.save_location~=spec.group
                or type(t.on_activated)~="function" or t.require_restart==true
                or t.disabled==true or (t.disable_rules and #t.disable_rules>0) then
            return nil,"native API, restart or dependency restrictions"
        end
        if type(t.validation_function)=="function" then
            local ok,valid=pcall(t.validation_function)
            if not ok or valid==false then return nil,"native validation rejected" end
        end
        if spec.kind=="slider" then
            if t.type~="slider" or type(t.on_value_changed_function)~="function"
                    or type(t.min_value)~="number" or type(t.max_value)~="number"
                    or t.max_value<=t.min_value then return nil,"not a safe slider" end
        elseif spec.kind=="choice" then
            if type(t.options)~="table" then return nil,"not an enumerated choice" end
        elseif spec.kind=="boolean" then
            if type(cal_read(spec))~="boolean" then return nil,"boolean missing" end
        end
        return t
    end
    local function cal_option_safe(spec,value)
        local t,why=cal_template(spec)
        if not t then return false,why end
        if spec.kind=="slider" then
            if type(value)~="number" or value<t.min_value-0.0001
                    or value>t.max_value+0.0001 then return false,"outside range" end
        elseif spec.kind=="boolean" then
            if type(value)~="boolean" then return false,"not boolean" end
        else
            local found=false
            for i=1,#t.options do
                local opt=t.options[i]
                if opt.id==value then
                    if opt.require_restart~=false or type(opt.values)~="table"
                            or type(opt.values.render_settings)~="table" then
                        return false,"restart or unknown render payload"
                    end
                    for grp,values in pairs(opt.values) do
                        if grp~="render_settings" then
                            if grp~="master_render_settings" or type(values)~="table"
                                    then return false,"foreign write group" end
                            for k in pairs(values) do
                                if k~=spec.id then return false,"writes another master value" end
                            end
                        end
                    end
                    found=true
                    break
                end
            end
            if not found then return false,"unknown native value" end
        end
        return true
    end
    function M.calibration_payload_matches18(spec,value)
        local t=native_settings() and native_settings()[spec.id]
        if not t or spec.kind~="choice" then return true end
        for _,choice in ipairs(t.options or {}) do
            if choice.id==value then
                for group,values in pairs(choice.values or {}) do
                    if type(values)=="table" then
                        for key,expected in pairs(values) do
                            if not cal_eq(read_setting(group,key),expected) then
                                return false,group.."."..key
                            end
                        end
                    end
                end
                return true
            end
        end
        return false,"unknown-payload"
    end
    local function cal_apply(spec,value)
        local safe,reason=cal_option_safe(spec,value)
        if not safe then return false,reason end
        if cal_eq(cal_read(spec),value) then return true end
        local t=native_settings()[spec.id]
        local ok,err=pcall(t.on_activated,value,t)
        if not ok then return false,tostring(err) end
        if not cal_eq(cal_read(spec),value) then return false,"native did not apply value" end
        local matched,field=M.calibration_payload_matches18(spec,value)
        if not matched then return false,"native child readback failed: "..tostring(field) end
        return true
    end
    local function cal_job_remaining(job,full)
        local result=bench_signature_from(full)
        if job.kind=="pair" then
            for i=1,#job.changes do
                local ch=job.changes[i]
                result=bench_remaining_from(result,ch.id)
            end
            return result:gsub(";;+",";")
        end
        return bench_remaining_from(result,job.id)
    end
    local function cal_persist_group(job)
        if not mod or type(mod.set)~="function" or type(mod.get)~="function" then
            return false
        end
        if job.kind=="pair" then return backup_write(job.changes) end
        local record={"CALG3",job.id,txt(job.old)}
        for i=1,#job.targets do record[#record+1]=txt(job.targets[i]) end
        local saved=table.concat(record,"|")
        local ok=pcall(mod.set,mod,SAVE_KEY,saved,false)
        if not ok then return false end
        local verified,value=pcall(mod.get,mod,SAVE_KEY)
        return verified and value==saved
    end
    local function cal_restore_original(c,context)
        if not c or not c.active_changes then return true end
        if not cal_allowed_context(context) then
            return false,"Waiting for safe training/hub scene to restore setting"
        end
        local job=c.jobs and c.jobs[c.index]
        for i=#c.active_changes,1,-1 do
            local change=c.active_changes[i]
            local spec=cal_spec(change.id)
            local actual=spec and cal_read(spec)
            local known=cal_eq(actual,change.old) or cal_eq(actual,change.new)
            if job and job.kind~="pair" then
                for j=1,#job.targets do
                    if cal_eq(actual,job.targets[j]) then known=true end
                end
            end
            if not known then return false,"Manual edit or unknown value: "..change.id end
            if not cal_eq(actual,change.old) then
                local ok,reason=cal_apply(spec,change.old)
                if not ok then return false,"Restore failed: "..txt(reason) end
            end
        end
        if bench_signature()~=c.original_signature
                or readonly_signature()~=c.protected then
            return false,"Renderer differs from initial profile; rollback backup kept"
        end
        c.active_changes=nil
        c.active_change=nil
        backup_clear()
        return true
    end
    local function cal_abort(reason,context)
        training_auto_attempted=true
        rt.training_guard=false
        local c=calibration
        if not c then return end
        local restored,restore_reason=cal_restore_original(c,context)
        cal_restore_camera(c,context)
        line_event("CAL_ABORT",c.texture,c.index or 0,#c.jobs,reason,
            restored and "RESTORED" or "NEEDS_MANUAL_REVIEW",restore_reason or "")
        calibration=nil
        if not restored then
            stopped_by_user=true
            cal_chat("Kalibracja przerwana: "..reason..". Nie udalo sie bezpiecznie przywrocic: "
                ..txt(restore_reason)..". Sprawdz ustawienia i zapisany rollback.")
        else
            cal_chat("Kalibracja przerwana: "..reason.."; ustawienia przywrocone.")
        end
    end
    -- v22: one symmetric sweep per OPTION, not one A/B/B/A per VALUE.
    -- Active test settings are always restored. Mission data is observational.
    local function cal_level_values(spec,original)
        local t,why=cal_template(spec)
        if not t then return nil,why end
        if original==nil then return nil,"current value unavailable" end
        if not cal_option_safe(spec,original) then
            return nil,"original value is not safely reversible"
        end
        local canonical,field=M.calibration_payload_matches18(spec,original)
        if not canonical then return nil,"custom child differs from native preset: "..tostring(field) end
        local values={}
        if spec.kind=="choice" then
            for i=1,#t.options do
                local value=t.options[i].id
                if not cal_eq(value,original) and cal_option_safe(spec,value) then
                    values[#values+1]=value
                end
            end
        elseif spec.kind=="boolean" then
            values[1]=not original
        elseif spec.kind=="slider" then
            -- Coarse grid at 0/25/50/75/100%, rounded to native step size.
            -- Original remains the only baseline, even if not on the grid.
            local step=t.step_size_value or 0.01
            if type(step)~="number" or step<=0 then step=0.01 end
            for i=0,4 do
                local x=t.min_value+(t.max_value-t.min_value)*i/4
                local v=t.min_value+floor((x-t.min_value)/step+0.5)*step
                v=max(t.min_value,min(t.max_value,v))
                local duplicated=cal_eq(original,v)
                for j=1,#values do if cal_eq(values[j],v) then duplicated=true end end
                if not duplicated and cal_option_safe(spec,v) then
                    values[#values+1]=v
                end
            end
        end
        return values
    end
    local function cal_history_for(texture,spec,old,new,remaining,protected)
        return cal_history[cal_history_key(texture,spec.id,old,new,
            remaining,protected,CAL_SNAKE_TAG)]
    end
    local function cal_make_group(texture,protected,spec,stage,values,force)
        local old=cal_read(spec)
        local base_signature=bench_signature()
        local remaining=bench_remaining_from(base_signature,spec.id)
        local missing={}
        local reused=0
        for i=1,#values do
            local value=values[i]
            local history=cal_history_for(texture,spec,old,value,remaining,protected)
            if not force and history and history.n>0 then
                reused=reused+1
                line_event("CAL_REUSE",texture,spec.id,old,value,
                    fmt("%.3f",history.mean),"method="..CAL_SNAKE_TAG)
            else
                missing[#missing+1]=value
            end
        end
        if #missing==0 then return nil,reused end
        return {kind="single",id=spec.id,spec=spec,old=old,targets=missing,
            stage=stage,scene=spec.scene,remaining=remaining},reused
    end
    local function cal_refinement_values(texture,spec,original,remaining,protected)
        if spec.kind~="slider" then return {} end
        local t=cal_template(spec)
        if not t then return {} end
        local step=t.step_size_value or 0.01
        if step<=0 then step=0.01 end
        local coarse=cal_level_values(spec,original) or {}
        local levels={{value=original,delta=0}}
        for i=1,#coarse do
            local h=cal_history_for(texture,spec,original,coarse[i],remaining,protected)
            if h and h.n>0 then
                levels[#levels+1]={value=coarse[i],delta=h.mean}
            end
        end
        table.sort(levels,function(a,b) return a.value<b.value end)
        local chosen={}
        for i=2,#levels do
            local a,b=levels[i-1],levels[i]
            local width=b.value-a.value
            local delta=abs(b.delta-a.delta)
            local midpoint=t.min_value+floor(((a.value+b.value)/2-t.min_value)/step+0.5)*step
            midpoint=max(t.min_value,min(t.max_value,midpoint))
            -- Expand only where the coarse change is measurable, up to 4
            -- midpoints. Otherwise avoid hundreds of indistinguishable levels.
            if delta+0.01>=cal_refine_min_fps and width>=step*2.5 and midpoint>a.value+step*0.5
                    and midpoint<b.value-step*0.5 then
                chosen[#chosen+1]={value=midpoint,priority=delta}
            end
        end
        table.sort(chosen,function(a,b) return a.priority>b.priority end)
        local result={}
        for i=1,min(4,#chosen) do result[#result+1]=chosen[i].value end
        table.sort(result)
        return result
    end
    local function cal_collect_jobs(texture,protected,force)
        local groups,skipped,reused,eligible={},0,0,0
        local requested={}
        for i=1,#cal_spec_list do
            local spec=cal_spec_list[i]
            requested[spec.id]=true
            local original=cal_read(spec)
            local values,why=cal_level_values(spec,original)
            if not values then
                skipped=skipped+1
                line_event("CAL_SKIP",texture,spec.id,why or "unsupported")
            else
                local group,n=cal_make_group(texture,protected,spec,"COARSE",values,force)
                eligible=eligible+#values
                reused=reused+n
                if group then groups[#groups+1]=group end
                -- When a coarse scan is already on disk, refine missing
                -- values without repeating the initial coarse scan.
                if not group and spec.kind=="slider" then
                    local remaining=bench_remaining_from(bench_signature(),spec.id)
                    local extra=cal_refinement_values(texture,spec,original,remaining,protected)
                    local fine,r=cal_make_group(texture,protected,spec,"REFINE",extra,force)
                    eligible=eligible+#extra
                    reused=reused+r
                    if fine then groups[#groups+1]=fine end
                end
            end
        end
        -- Inventory ALL options visible through native API, including those
        -- requiring a restart, external renderer changes, or live gameplay.
        local native=native_settings()
        if native then
            for id,template in pairs(native) do
                if type(id)=="string" and type(template)=="table"
                        and template.save_location and not requested[id] then
                    local class="MONITOR_ONLY"
                    if id=="texture_quality" or template.require_restart==true then
                        class="RESTART_REQUIRED"
                    elseif id:find("dlss",1,true) or id:find("fsr",1,true)
                            or id:find("xess",1,true) or id:find("frame_gen",1,true)
                            or id:find("ray",1,true) or id:find("rtx",1,true)
                            or id:find("reflection_denoiser",1,true) then
                        class="PROTECTED_RENDERER"
                    elseif id:find("ragdoll",1,true) or id:find("decal",1,true)
                            or id=="gibbing_enabled" then
                        class="LIVE_COMBAT_SCENE_REQUIRED"
                    elseif id:find("motion_blur",1,true) or id:find("fov",1,true)
                            or id:find("resolution",1,true) or id:find("lens_quality",1,true) then
                        class="VISIBILITY_OR_INPUT_PREFERENCE"
                    end
                    line_event("CAL_INVENTORY",texture,id,template.save_location,
                        scalar_string(read_setting(template.save_location,id)),class)
                end
            end
        end
        return groups,skipped,reused,eligible
    end
    local function cal_windows_for(job)
        local windows={{label="A1",values={}}}
        if job.kind=="pair" then
            windows[2]={label="B1",values=job.changes}
            windows[3]={label="B2",values=job.changes}
        else
            for i=1,#job.targets do
                windows[#windows+1]={label=string.char(65+i).."1",value=job.targets[i]}
            end
            for i=#job.targets,1,-1 do
                windows[#windows+1]={label=string.char(65+i).."2",value=job.targets[i]}
            end
        end
        windows[#windows+1]={label="A2",values={}}
        return windows
    end
    local function cal_new_window(c)
        c.phase="settle"; c.timer=0
        c.window_data={frames=0,seconds=0,slow_frames=0}
    end
    local function cal_record_frame(dt,context,menu)
        local c=calibration
        if not c or context~="training" or menu or c.paused
                or dt<=0 or dt>1 then return end
        if cal_guided() then
            if not c.camera then
                c.camera_wait=(c.camera_wait or 0)+min(dt,0.5)
                return
            end
            if (c.input_calls or 0)==0 then
                c.input_wait=(c.input_wait or 0)+min(dt,0.5)
                return
            end
            if c.last_camera_frames==(c.camera_frames or 0) then
                c.camera_stall=(c.camera_stall or 0)+min(dt,0.5)
            else c.camera_stall=0 end
            c.last_camera_frames=c.camera_frames or 0
            if c.last_input_calls==(c.input_calls or 0) then
                c.input_stall=(c.input_stall or 0)+min(dt,0.5)
            else c.input_stall=0 end
            c.last_input_calls=c.input_calls or 0
        end
        c.timer=c.timer+dt
        if c.phase=="measure" then
            local w=c.window_data
            w.frames=w.frames+1;w.seconds=w.seconds+dt
            if dt>=0.05 then w.slow_frames=w.slow_frames+1 end
        end
    end
    local function cal_begin_window(c)
        local job=c.jobs[c.index]
        local win=c.windows[c.window]
        if not job or not win then return false,"Window outside test plan" end
        local changes={}
        if job.kind=="pair" and #win.values>0 then
            for i=1,#job.changes do
                local ch=job.changes[i]
                changes[#changes+1]={id=ch.id,old=ch.old,new=ch.new}
            end
        elseif job.kind=="single" and win.value~=nil then
            changes={{id=job.id,old=job.old,new=win.value}}
        end
        if #changes>0 and not c.active_changes then
            if not cal_persist_group(job) then
                return false,"Cannot verify persistent rollback backup"
            end
        end
        -- Every native setting is written only after the rollback rt.journal.
        if #changes>0 then
            c.active_changes=changes
            c.active_change=changes[1] -- old diagnostic/early release compatibility
            for i=1,#changes do
                local ch=changes[i]
                local spec=cal_spec(ch.id)
                local ok,reason=cal_apply(spec,ch.new)
                if not ok then return false,"Native apply "..ch.id..": "..txt(reason) end
            end
        elseif c.active_changes then
            local restored,why=cal_restore_original(c,"training")
            if not restored then return false,why end
        end
        cal_new_window(c)
        return true
    end
    local function cal_result_fps(w)
        if not w or w.frames<60 or w.seconds<=0 then return nil end
        return w.frames/w.seconds
    end
    local function cal_finish(c)
        if bench_signature()~=c.original_signature or readonly_signature()~=c.protected then
            return cal_abort("The graphics profile changed during calibration","training")
        end
        local success=c.rejected==0 and not rt.failed and c.completed>0 and c.eligible>0
        if success then
            cal_set_saved(CAL_DONE_PREFIX..c.texture,cal_profile_token())
            cal_set_saved(CAL_TIER_DONE_PREFIX..c.texture,M:preset_token())
            if c.origin_preset then
                local expected=cal_get_saved(rt.preset_profile_prefix..c.origin_preset)
                if expected==c.texture.."|"..cal_profile_token() then
                    success=cal_set_saved(rt.custom_prefix..c.origin_preset,expected)
                else success=false end
            end
        end
        line_event("CUSTOM_PRESET_END_V28",c.origin_preset or "unknown",
            c.texture,success and "COMPLETE" or "PENDING_RETRY",
            "profile="..cal_profile_token())
        line_event("CAL_FINISH",c.texture,"completed="..c.completed,
            "rejected="..c.rejected,"skipped="..c.skipped,
            "groups="..#c.jobs,"levels="..c.total_targets,
            "scene="..CAL_SNAKE_TAG)
        local tier=c.texture
        local cameras=c.camera_frames or 0
        local input_reads=c.input_calls or 0
        cal_restore_camera(c,"training")
        calibration=nil
        rt.training_guard=false
        line_event("CAL_INPUT_RELEASE",tier,"camera_frames="..cameras,
            "input_reads="..input_reads)
        rt.checkpoint_requested=true
        cal_chat(fmt("KONIEC: tekstury %s, %d pomiarow zapisanych, %d odrzuconych. "
            .."Grafika i sterowanie odblokowane.",tier,c.completed,c.rejected))
        local next_kind,next_preset=M:next_stage()
        if not success then
            cal_chat("CUSTOM niepelny lub niestabilny; kolejne wejscie wznowi "
                .."brakujace pomiary bez utraty historii.")
        elseif next_kind=="complete" then
            cal_chat("Wszystkie PRESET/CUSTOM ukonczone. "
                .."Wyniki i ranking zapisane; zadne zmiany w misjach.")
            M:log_preset_summary()
            else
                local missing=table.concat(M:preset_missing(),",")
                cal_chat("Biezacy profil jest gotowy. Pozostale poziomy tekstur: "
                    ..missing..". Mozesz zachowac CUSTOM; zmien tekstury RECZNIE "
                    .."i zrestartuj gre, jesli wymagane.")
            end
    end
    local function cal_quality_order(spec,value)
        local t=cal_template(spec)
        if not t then return nil end
        if spec.kind=="slider" then
            if type(value)~="number" then return nil end
            return (value-t.min_value)/max(0.001,t.max_value-t.min_value)*3
        end
        if spec.kind~="choice" then return nil end
        for i=1,#t.options do if t.options[i].id==value then return i end end
        return nil
    end
    local function cal_pair_plan(c)
        if cal_pair_limit<=0 then return end
        -- No automatic visual preference ordering for DOF/lens flares.
        local suited={lod_object_multiplier=true,ambient_occlusion_quality=true,
            volumetric_fog_quality=true,light_quality=true,ssr_quality=true,
            lod_scatter_density=true,gi_quality=true}
        local positive,negative={},{}
        for i=1,#cal_spec_list do
            local spec=cal_spec_list[i]
            if suited[spec.id] then
                local old=cal_read(spec)
                local values=cal_level_values(spec,old) or {}
                local remaining=bench_remaining_from(c.original_signature,spec.id)
                for j=1,#values do
                    local new=values[j]
                    local model=cal_history_for(c.texture,spec,old,new,remaining,c.protected)
                    if model and model.n>0 then
                        local a,b=cal_quality_order(spec,old),cal_quality_order(spec,new)
                        if a and b and a~=b then
                            local entry={id=spec.id,old=old,new=new,quality=b-a,delta=model.mean}
                            if entry.quality>0 then positive[#positive+1]=entry
                            else negative[#negative+1]=entry end
                        end
                    end
                end
            end
        end
        local ranked={}
        for i=1,#positive do
            for j=1,#negative do
                local up,down=positive[i],negative[j]
                if up.id~=down.id then
                    local projected=up.delta+down.delta
                    local q=up.quality+down.quality
                    if projected>=-4 and q>0 then
                        local key=up.id..":"..txt(up.old)..">"..txt(up.new)
                            .."+"..down.id..":"..txt(down.old)..">"..txt(down.new)
                        local score=q*2+projected*.4
                        ranked[#ranked+1]={key=key,up=up,down=down,score=score,
                            predicted=projected}
                    end
                end
            end
        end
        table.sort(ranked,function(a,b) return a.score>b.score end)
        local count=0
        local seen={}
        for i=1,#ranked do
            local pick=ranked[i]
            local uk=pick.up.id.."+"..pick.down.id
            if not seen[uk] and count<cal_pair_limit then
                seen[uk]=true
                local changes={{id=pick.up.id,old=pick.up.old,new=pick.up.new},
                    {id=pick.down.id,old=pick.down.old,new=pick.down.new}}
                local job={kind="pair",changes=changes,targets={true},stage="PAIR",
                    id=pick.key,old="baseline",predicted=pick.predicted,
                    scene="TRADEOFF"}
                job.remaining=cal_job_remaining(job,c.original_signature)
                local prior=learning and learning:is_ready() and learning:measured_pair(
                    c.texture,job.id,job.remaining,c.protected)
                if prior and prior.n>0 then
                    line_event("CAL_PAIR_REUSE",c.texture,job.id,
                        "samples="..prior.n,"delta_fps="..fmt("%.4f",prior.mean))
                else
                    count=count+1
                    c.jobs[#c.jobs+1]=job
                    c.total_targets=c.total_targets+1
                end
            end
        end
        line_event("CAL_PAIR_PLAN",c.texture,count,"max_pairs="..cal_pair_limit,
            "predictions_require_direct_validation")
    end
    local function cal_append_refinement(c,job)
        if job.kind~="single" or job.stage~="COARSE"
                or job.spec.kind~="slider" then return end
        local extras=cal_refinement_values(c.texture,job.spec,job.old,
            job.remaining,c.protected)
        local fine=cal_make_group(c.texture,c.protected,job.spec,"REFINE",extras,false)
        if fine then
            c.jobs[#c.jobs+1]=fine
            c.total_targets=c.total_targets+#fine.targets
            line_event("CAL_REFINE_PLAN",c.texture,job.id,#fine.targets,
                "new_groups="..#c.jobs)
        end
    end
    local function cal_advance(c)
        local job=c.jobs[c.index]
        c.measured[c.window]=c.window_data
        if c.window<#c.windows then
            c.window=c.window+1
            local ok,reason=cal_begin_window(c)
            if not ok then return cal_abort(reason,"training") end
            return
        end
        local a=cal_result_fps(c.measured[1])
        local z=cal_result_fps(c.measured[#c.windows])
        local drift=(a and z) and abs(a-z)/max(1,a,z) or 1
        if c.kind=="preset" then
            -- Both paths are read-only baselines. CUSTOM is verified using its
            -- OWN real setting signature and never reported as native HIGH.
            local is_custom=c.profile_name~=nil
            local name=c.profile_name or c.preset
            local valid=a and z and drift<=0.06
                and bench_signature()==c.original_signature
                and readonly_signature()==c.protected
                and read_setting("master_render_settings","graphics_quality")==c.preset
                and read_setting("master_render_settings","texture_quality")==c.texture
            if valid then
                local fps=(a+z)/2
                local profile=c.texture.."|"..cal_profile_token()
                local saved=cal_set_saved(rt.preset_profile_prefix..name,profile)
                    and cal_set_saved(rt.preset_prefix..name,
                        M:preset_token().."|"..c.texture.."|"..fmt("%.3f",fps))
                if not saved then valid=false end
            end
            line_event(is_custom and "CUSTOM_BASELINE_V41" or "PRESET_BASELINE_V27",
                name,c.texture,txt(a),txt(z),txt(drift),
                valid and "VALID" or "UNVERIFIED",c.original_signature,
                c.protected,CAL_SWEEP_TAG)
            cal_restore_camera(c,"training")
            calibration=nil;training_auto_attempted=true
            rt.checkpoint_requested=true
            if valid then
                local observed=c.texture.."|"..cal_profile_token()
                local baseline_key=M:preset_token().."|"..observed
                if not rt.baseline_unflushed[baseline_key] then
                    M:cache_admit(rt.baseline_unflushed,24)
                end
                rt.baseline_unflushed[baseline_key]=(a+z)/2
                -- Never inherit a stale CUSTOM completion marker from a
                -- previously measured renderer; only the matching signature
                -- is allowed to count as completed.
                if mod and type(mod.set)=="function" then
                    pcall(mod.set,mod,rt.custom_prefix..name,"",false)
                end
                cal_chat((is_custom and "CUSTOM bazowy " or "Preset ")
                    ..string.upper(name).." zmierzony: AVG "
                    ..fmt("%.2f",(a+z)/2).." FPS. "
                    .."Rozpoczynam testy A/B/B/A w tej samej wizycie Meat Grinder.")
                rt.training_guard=true
                M:calibrate("after_preset")
            else
                rt.training_guard=false
                cal_chat("Baza "..string.upper(name)
                    .." niestabilna lub niepotwierdzona; ponow pomiar.")
            end
            return
        end
        local base=(a and z) and (a+z)/2 or nil
        local is_stable=base~=nil and drift<=0.09
        local count=job.kind=="pair" and 1 or #job.targets
        for i=1,count do
            local first=c.measured[i+1]
            local last=c.measured[#c.windows-i]
            local b1,b2=cal_result_fps(first),cal_result_fps(last)
            local d=(b1 and b2) and abs(b1-b2)/max(1,b1,b2) or 1
            local stable=is_stable and b1~=nil and b2~=nil and d<=0.08
                and drift<=0.06
            local new=job.kind=="pair" and job.id or job.targets[i]
            if stable then
                -- Two candidate observations and two baselines. If their
                -- dispersion exceeds the measured effect, treat as uncertain.
                local noise=max(abs(a-z),abs(b1-b2))*0.5
                if noise>1 and abs((b1+b2)/2-base)<noise*1.5 then
                    stable=false
                    line_event("CAL_UNCERTAIN_V26",c.texture,job.id,txt(new),
                        fmt("%.3f",noise),"RETEST_NEXT_VISIT")
                end
            end
            if not stable then
                c.rejected=c.rejected+1
                line_event("CAL_REJECT",c.texture,job.id,txt(new),
                    "base_drift="..fmt("%.4f",drift),"repeat_drift="..fmt("%.4f",d),
                    "stage="..job.stage)
            else
                local value=(b1+b2)/2
                local delta=value-base
                if job.kind=="pair" then
                    line_event("CAL_PAIR_RESULT",c.texture,job.id,
                        fmt("%.4f",base),fmt("%.4f",value),fmt("%.4f",delta),
                        fmt("%.4f",job.predicted),c.protected,job.remaining,
                        CAL_PAIR_TAG,"DIRECT_VALIDATION")
                else
                    local history=cal_learn(c.texture,job.id,job.old,new,
                        job.remaining,c.protected,delta,CAL_SNAKE_TAG)
                    line_event("CAL_RESULT",c.texture,job.id,job.old,txt(new),
                        fmt("%.4f",base),fmt("%.4f",value),fmt("%.4f",delta),
                        fmt("%.5f",1000/base),fmt("%.5f",1000/value),
                        fmt("%.5f",1000/value-1000/base),
                        (first.frames+last.frames+c.measured[1].frames+
                            c.measured[#c.windows].frames),job.remaining,c.protected,
                        CAL_SNAKE_TAG,job.stage,job.scene)
                    line_event("CAL_DIAGNOSTICS_V23",c.texture,job.id,
                        job.stage,txt(job.old),txt(new),
                        fmt("%.4f",a),fmt("%.4f",z),
                        fmt("%.4f",b1),fmt("%.4f",b2),
                        fmt("%.5f",drift),fmt("%.5f",d),
                        c.measured[1].frames,c.measured[#c.windows].frames,
                        first.frames,last.frames,
                        "CONTROLLED_SHORT_SAMPLE_NOT_0.1PCT")
                    line_event("CAL_AVERAGE",c.texture,job.id,txt(new),
                        history.n,fmt("%.4f",history.mean),job.scene)
                    if job.scene~="ENVIRONMENT" and abs(delta)<0.5 then
                        line_event("CAL_SCENE_WARNING",c.texture,job.id,txt(new),
                            "NEAR_ZERO_EFFECT; MAY_REQUIRE_A_DIFFERENT_SCENE",job.scene)
                    end
                end
                c.completed=c.completed+1
                cal_chat(fmt("[%d/%d] %s -> %s: %+.2f FPS (%s).",
                    c.completed+c.rejected,c.total_targets,job.id,txt(new),delta,job.stage))
            end
        end
        -- Always complete one group at original quality before next group.
        local restored,reason=cal_restore_original(c,"training")
        if not restored then return cal_abort(reason,"training") end
        cal_append_refinement(c,job)
        c.index=c.index+1
        if c.index>#c.jobs and not c.pairs_queued then
            c.pairs_queued=true
            cal_pair_plan(c)
        end
        if c.index>#c.jobs then return cal_finish(c) end
        c.windows=cal_windows_for(c.jobs[c.index])
        c.window=1;c.measured={}
        local nextjob=c.jobs[c.index]
        cal_chat(fmt("Grupa %d/%d: %s (%s, %d nowych wartosci).",
            c.index,#c.jobs,nextjob.id,nextjob.stage,#nextjob.targets))
        local ok,err=cal_begin_window(c)
        if not ok then cal_abort(err,"training") end
    end
    local function cal_tick(context,menu)
        local c=calibration
        if not c then return end
        if context~="training" then return cal_abort("Opuszczono Meat Grinder",context) end
        if c.runtime_error then return cal_abort("Blad API: "..c.runtime_error,context) end
        if menu or c.paused then return end
        if cal_guided() then
            if (c.camera_wait or 0)>CAL_CAMERA_TIMEOUT
                    or (c.camera_stall or 0)>CAL_CAMERA_TIMEOUT
                    or (c.input_wait or 0)>CAL_INPUT_TIMEOUT
                    or (c.input_stall or 0)>CAL_INPUT_TIMEOUT then
                return cal_abort("Brak bezpiecznej obslugi kamery/input",context)
            end
        end
        local job=c.jobs[c.index]
        if not job then return cal_abort("Pusty etap",context) end
        if readonly_signature()~=c.protected
                or (c.kind=="preset" and bench_signature()~=c.original_signature)
                or (c.kind~="preset" and cal_job_remaining(job,signature())~=job.remaining) then
            return cal_abort("Zmieniono inne ustawienia",context)
        end
        local win=c.windows[c.window]
        if job.kind=="preset" then
            if read_setting("master_render_settings","graphics_quality")~=c.preset then
                return cal_abort("Zmiana natywnego presetu podczas benchmarku",context)
            end
        elseif job.kind=="single" then
            local expected=job.old
            if win.value~=nil then expected=win.value end
            if not cal_eq(cal_read(job.spec),expected) then
                return cal_abort("Reczna zmiana badanej opcji",context)
            end
            local matched,field=M.calibration_payload_matches18(job.spec,expected)
            if not matched then return cal_abort("Zmiana parametru potomnego: "..tostring(field),context) end
        else
            for i=1,#job.changes do
                local ch=job.changes[i]
                local expected=(#win.values>0) and ch.new or ch.old
                local matched=M.calibration_payload_matches18(cal_spec(ch.id),expected)
                if not matched or not cal_eq(cal_read(cal_spec(ch.id)),expected) then
                    return cal_abort("Reczna zmiana badanej pary",context)
                end
            end
        end
        if c.phase=="settle" and c.timer>=cal_settle then
            c.phase="measure";c.timer=0
            c.window_data={frames=0,seconds=0,slow_frames=0}
        elseif c.phase=="measure" and c.timer>=cal_seconds then
            cal_advance(c)
        end
    end
    function M:calibrate(action)
        if action=="stop" then
            training_auto_attempted=true
            rt.training_guard=false
            if calibration then cal_abort("Stop na zadanie gracza",active_context)
            else cal_chat("Kalibracja zatrzymana; sterowanie odblokowane") end
            return
        end
        if action=="status" then
            if calibration then
                local c=calibration
                local w=c.windows and c.windows[c.window]
                cal_chat(fmt("Postep: grupa %d/%d, poziom %d/%d, tekstury %s, okno %s (%s%s).",
                    c.index,#c.jobs,c.completed+c.rejected,c.total_targets,
                    c.texture,w and w.label or "?",c.phase,
                    c.paused and (", PAUZA: "..fmt("%.1fs",c.resume_wait or 10)) or ""))
            else
                local status={}
                local completed=cal_profile_token()
                for i=1,#CAL_TEXTURES do
                    local tier=CAL_TEXTURES[i]
                    status[#status+1]=tier.."="..(M:tier_completed(tier)
                        and "GOTOWE" or "BRAK")
                end
                local kind,name=M:next_stage()
                cal_chat("Kolejny etap: "..(name and (string.upper(kind)
                    .." "..string.upper(name)) or "KOMPLET")
                    .."; Tekstury: "..table.concat(status,", ")
                    .."; Meat Grinder "..(cal_autostart and "AUTO" or "OFF")
                    .."; /smartgraphics_calibrate_repeat ponawia CUSTOM")
            end
            return
        end
        if calibration then
            cal_chat("Kalibracja trwa. /smartgraphics_calibrate_stop przerywa.")
            return
        end
        if learning and not learning:is_ready() then
            cal_chat("Trwa import historii SmartGraphics; poczekaj przed kalibracja.")
            return
        end
        training_auto_attempted=true
        if active_context~="training" then
            cal_chat("Kalibracja tylko w Meat Grinder/Psykhanium")
            return
        end
        if not cal_guided() then
            cal_chat("Kalibracja zablokowana: brak zweryfikowanych hookow kamery i sterowania")
            line_event("CAL_BLOCKED","GUIDED_UNAVAILABLE",guided_reason)
            return
        end
        if pending or (type(cal_get_saved(SAVE_KEY))=="string"
                and cal_get_saved(SAVE_KEY)~="") then
            cal_chat("Nie mozna zaczac: niezamkniety zapis rollback")
            return
        end
        init_io()
        if not report_path or not journal_preflight()
                or not line_event("CAL_PREFLIGHT","snake_v26","training") then
            cal_chat("Brak pliku raportu, odmowa zmiany grafiki: "..txt(io_error))
            return
        end
        local texture=read_setting("master_render_settings","texture_quality")
        line_event("CAL_DETECTED_PROFILE_V41",
            "graphics_quality="..txt(read_setting("master_render_settings","graphics_quality")),
            "texture_quality="..txt(texture),
            "signature="..bench_signature(),"origin=ACTUAL_USER_SETTINGS")
        local known=false
        for i=1,#CAL_TEXTURES do if CAL_TEXTURES[i]==texture then known=true end end
        if not known then
            cal_chat("Tekstury nieznane: brak bezpiecznej kalibracji. Zmien recznie i zrestartuj gre.")
            return
        end
        local protected=readonly_signature()
        local native_preset=read_setting("master_render_settings","graphics_quality")
        local preset_known=false
        for i=1,#rt.native_presets do
            if native_preset==rt.native_presets[i] then preset_known=true end
        end
        -- Strict native progression, with a CUSTOM sweep after EACH preset.
        local stage,origin=M:next_stage()
        if stage=="complete" and action=="repeat" then
            local here=texture.."|"..cal_profile_token()
            if native_preset=="custom" then
                local candidate=M:custom_baseline_name(texture)
                if M:preset_valid_record(candidate)
                        and cal_get_saved(rt.preset_profile_prefix..candidate)==here
                        and M:valid_baseline_evidence(texture,here) then
                    stage="custom";origin=candidate
                end
            else
                for i=1,#rt.native_presets do
                    local candidate=rt.native_presets[i]
                    if cal_get_saved(rt.preset_profile_prefix..candidate)==here then
                        stage="custom";origin=candidate;break
                    end
                end
            end
        end
        if stage=="complete" then
            line_event("PRESET_SUITE_COMPLETE_V35",CAL_SWEEP_TAG,
                "ORDER_INDEPENDENT_THREE_TEXTURE_TIERS")
            M:log_preset_summary()
            cal_chat("Wszystkie trzy poziomy tekstur i ich CUSTOM sa ukonczone. "
                .."Nic nie powtarzam; wyniki zachowane w TSV.")
            rt.training_guard=false
            return
        end
        if stage=="wait" then
            local missing=table.concat(M:preset_missing(),",")
            line_event("PRESET_WAIT_V41",txt(native_preset),
                "ACTUAL_TEXTURE="..txt(texture),"MISSING_TEXTURES="..missing,
                "caller="..txt(action),"context="..txt(active_context))
            if not emitted_once["PRESET_WAIT_TEXTURE_V41"] then
                emitted_once["PRESET_WAIT_TEXTURE_V41"]=true
                if mod and type(mod.info)=="function" then
                    pcall(mod.info,mod,
                        "SmartGraphics: current=%s, texture_quality=%s, missing texture tiers=%s. Do not guess the native preset from CUSTOM.",
                        txt(native_preset),txt(texture),missing)
                end
            end
            cal_chat("Aktualny profil zostal sprawdzony; brakuje poziomow tekstur: "
                ..(missing~="" and missing or "brak")
                ..". Zmien je RECZNIE i uruchom gre ponownie, jesli potrzebne. "
                .."CUSTOM jest dozwolony dla kazdego poziomu tekstur.")
            rt.training_guard=false
            return
        end
        if stage=="preset" or stage=="custom_baseline" then
            local custom=(stage=="custom_baseline")
            local required_preset=custom and "custom" or origin
            if native_preset~=required_preset then
                line_event("PRESET_WAIT_V28",origin,txt(native_preset),"PLAYER_SELECTION_REQUIRED")
                cal_chat("Nieprawidlowy profil dla pomiaru "..string.upper(origin)
                    ..". Nie zmieniam ustawien automatycznie.")
                rt.training_guard=false
                return
            end
            if (rt.boot_texture~=nil and rt.boot_texture~=texture)
                    or (rt.boot_preset~=nil and rt.boot_preset~=native_preset) then
                line_event("PRESET_WAIT_V28",origin,
                    "CHANGED_SINCE_GAME_START","RESTART_BEFORE_VALID_BASELINE")
                cal_chat("Preset lub tekstury zmieniono po starcie gry. "
                    .."Uruchom gre ponownie przed pomiarem.")
                rt.training_guard=false
                return
            end
            local c={kind="preset",preset=required_preset,
                profile_name=custom and origin or nil,texture=texture,
                protected=protected,original_signature=bench_signature(),
                jobs={{kind="preset",id=(custom and "custom_baseline_" or "native_preset_")..origin}},
                index=1,window=1,phase="settle",timer=0,measured={},
                completed=0,rejected=0,window_data={},input_calls=0,camera_frames=0,
                camera_wait=0,input_wait=0}
            c.windows={{label="P1",values={}},{label="P2",values={}}}
            calibration=c
            line_event(custom and "CUSTOM_BASELINE_BEGIN_V41" or "PRESET_BEGIN_V28",
                origin,texture,"window_seconds="..cal_seconds,
                "pattern="..CAL_SWEEP_TAG,"then_custom_same_visit=true",
                "no_preset_writes=true","origin=MEASURED_CURRENT_SETTINGS")
            cal_chat((custom and "CUSTOM / tekstury " or "Natywny preset ")
                ..string.upper(origin)
                ..": dwukrotny obrot 360 lewo + 360 prawo; "
                .."potem testy A/B/B/A. ESC pauzuje; /smartgraphics_calibrate_stop konczy.")
            local ok,reason=cal_begin_window(c)
            if not ok then cal_abort(reason,"training") end
            return
        end
        local expected=cal_get_saved(rt.preset_profile_prefix..origin)
        local here=texture.."|"..cal_profile_token()
        if expected~=here or (native_preset~=origin and native_preset~="custom")
                or (rt.boot_texture~=nil and rt.boot_texture~=texture)
                or not M:valid_baseline_evidence(texture,here) then
            line_event("CUSTOM_WAIT_V28",origin,texture,txt(native_preset),
                "SOURCE_PROFILE_OR_RESTART_NOT_VERIFIED")
            cal_chat("CUSTOM "..string.upper(origin)
                .." oczekuje na oryginalne ustawienia tego presetu "
                .."i potwierdzony poziom tekstur. Nie testuje innego profilu "
                .."pod jego nazwa; wybierz preset i zrestartuj gre jesli wymagane.")
            rt.training_guard=false
            return
        end
        line_event("CUSTOM_STAGE_BEGIN_V28",origin,texture,here,
            "FOLLOWING_NATIVE_BASELINE_OR_RESUME")
        local groups,skipped,reused,eligible=cal_collect_jobs(texture,protected,action=="repeat")
        if #groups==0 then
            local tagged=cal_get_saved(CAL_DONE_PREFIX..texture)==cal_profile_token()
            local proven=tagged or (eligible>0 and reused==eligible)
            local stage_status="UNVERIFIED"
            if proven then
                cal_set_saved(CAL_DONE_PREFIX..texture,cal_profile_token())
                cal_set_saved(CAL_TIER_DONE_PREFIX..texture,M:preset_token())
                if cal_set_saved(rt.custom_prefix..origin,expected) then
                    stage_status="REUSED"
                end
            elseif eligible==0 then
                -- No verified safe graphics option in this game build. Report
                -- the absence instead of inventing measurements, but allow the
                -- next native preset to be checked separately.
                if cal_set_saved(rt.custom_prefix..origin,"UNAVAILABLE|"..expected) then
                    cal_set_saved(CAL_DONE_PREFIX..texture,
                        "UNAVAILABLE|"..cal_profile_token())
                    cal_set_saved(CAL_TIER_DONE_PREFIX..texture,M:preset_token())
                    stage_status="UNAVAILABLE"
                end
            end
            line_event("CUSTOM_PRESET_END_V28",origin,texture,stage_status,
                "eligible="..eligible,"reused="..reused,"skipped="..skipped)
            line_event("CAL_FINISH",texture,stage_status,
                "eligible="..eligible,"reused="..reused,"skipped="..skipped)
            rt.training_guard=false
            local next_kind,next_name=M:next_stage()
            if stage_status=="REUSED" then
                cal_chat("CUSTOM "..string.upper(origin)
                    ..": zapisane pomiary zostaly wykorzystane bez powtorek.")
            elseif stage_status=="UNAVAILABLE" then
                cal_chat("CUSTOM "..string.upper(origin)
                    ..": brak bezpiecznych opcji w obecnym API. "
                    .."Nie sfalszowano pomiarow; sprawdz raport CAL_SKIP.")
            else
                cal_chat("CUSTOM "..string.upper(origin)
                    ..": brak pelnego potwierdzenia; konieczne ponowienie.")
            end
            if next_kind=="complete" then M:log_preset_summary()
            else
                cal_chat("Pozostale tekstury: "..table.concat(M:preset_missing(),",")
                    ..". CUSTOM LOW/MEDIUM/HIGH sa mierzone niezaleznie. "
                    .."Restart tylko gdy wymagany.")
            end
            return
        end
        local c={texture=texture,origin_preset=origin,protected=protected,
            original_signature=bench_signature(),
            jobs=groups,skipped=skipped,reused=reused,eligible=eligible,
            index=1,window=1,phase="settle",timer=0,measured={},
            completed=0,rejected=0,active_change=nil,active_changes=nil,
            window_data={},input_calls=0,camera_frames=0,camera_wait=0,
            input_wait=0,pairs_queued=false,total_targets=0}
        for i=1,#groups do c.total_targets=c.total_targets+#groups[i].targets end
        c.windows=cal_windows_for(groups[1])
        calibration=c
        line_event("CAL_BEGIN",texture,"preset="..origin,
            "groups="..#groups,"levels="..c.total_targets,
            "seconds="..cal_seconds,"settle="..cal_settle,"pattern="..CAL_SNAKE_TAG,
            "camera=360LEFT_360RIGHT","input=locked_only_active_calibration","reused="..reused)
        cal_chat(fmt("CUSTOM %s START: tekstury %s; %d grup, %d nowych poziomow. "
            .."Kamera 360 w lewo, potem 360 w prawo. ESC pauzuje.",
            string.upper(origin),texture,#groups,c.total_targets))
        local initial_preset=read_setting("master_render_settings","graphics_quality")
        if initial_preset and initial_preset~="custom" then
            cal_chat("Uwaga: natywne przestawianie suwakow moze zmienic etykiete presetu "
                .."na CUSTOM. Wartosci efektow sa przywracane.")
            line_event("CAL_PRESET_NOTE",initial_preset,"native edits can label preset CUSTOM")
        end
        cal_chat(fmt("[1/%d] %s: %d wartosci; A1 ... B1 ... B2 ... A2.",
            #groups,groups[1].id,#groups[1].targets))
        local ok,reason=cal_begin_window(c)
        if not ok then cal_abort(reason,"training") end
    end
    function M:configure()
        local function get(id,default)
            if not mod or type(mod.get)~="function" then return default end
            local ok,value=pcall(mod.get,mod,id)
            if ok and value~=nil then return value end
            return default
        end
        local mode=get("graphics_mode","advise")
        if mode~="monitor" and mode~="advise" and mode~="auto" then mode="advise" end
        options.mode=mode
        local strategy=get("graphics_strategy","quality_first")
        if strategy~="quality_first" and strategy~="top_down" and strategy~="raise_only" then
            strategy="quality_first"
        end
        options.strategy=strategy
        options.target=max(30,min(240,tonumber(get("graphics_target_fps",60)) or 60))
        options.low_ratio=max(.6,min(1,(tonumber(get("graphics_low_pct",80)) or 80)/100))
        options.low01_ratio=max(.5,min(1,(tonumber(get("graphics_low01_pct",50)) or 50)/100))
        options.max_hitches=max(0,min(30,tonumber(get("graphics_max_hitches",3)) or 3))
        options.max_lod=max(1,min(5,tonumber(get("graphics_max_lod",5)) or 5))
        options.allowed={
            lod_object_multiplier=get("graphics_auto_lod",true)==true,
            ambient_occlusion_quality=get("graphics_auto_ao",true)==true,
            volumetric_fog_quality=get("graphics_auto_fog",true)==true,
            light_quality=get("graphics_auto_light",true)==true,
            gi_quality=get("graphics_auto_gi",true)==true,
            ssr_quality=get("graphics_auto_ssr",true)==true,
        }
        cal_autostart=get("graphics_meatgrinder_mode","off")=="auto"
        if memory then
            memory:configure({
                interval=get("graphics_memory_sample_seconds",20),
                cleanup_mode=get("graphics_memory_cleanup","hub"),
                hub_threshold_mb=get("graphics_memory_hub_threshold_mb",384),
                critical_threshold_mb=get("graphics_memory_critical_mb",768),
            })
        end
        -- Full circles need enough measurement time not to create an
        -- artificial ultra-fast camera benchmark. Two 360s = >=8 seconds.
        cal_seconds=max(8,min(25,tonumber(get("graphics_calibration_seconds",8)) or 8))
        cal_settle=max(2,min(10,tonumber(get("graphics_calibration_settle",2)) or 2))
        cal_pair_limit=max(0,min(8,floor(tonumber(get("graphics_calibration_pair_limit",5)) or 5)))
        cal_refine_min_fps=max(1,min(10,tonumber(get("graphics_calibration_refine_min_fps",2)) or 2))
    end
    function M:frame(dt,context,menu)
        if type(dt)~="number" or dt<=0 or dt~=dt then return end
        cal_menu_open=menu==true
        if context~="mission" and context~="hub" and context~="training" then context="other" end
        -- A game menu may temporarily hide the game-mode context. Preserve a
        -- paused training benchmark only WHILE that menu is open; a real
        -- transition to Hub/other without a menu still aborts and unlocks.
        if menu and context=="other" and active_context=="training"
                and (calibration or rt.training_guard) then
            context="training"
        end
        -- Menu/focus changes invalidate a controlled A/B/B/A sample; do not
        -- silently continue measuring a now-different renderer state.
        if calibration and cal_menu_open then
            cal_pause(calibration,"MENU_OPEN")
        elseif rt.training_guard and cal_menu_open then
            -- A menu before the first test resets the autostart countdown.
            training_seconds=0
            rt.training_guard_seconds=0
        end
        if calibration and calibration.paused and not menu
                and context=="training" then
            -- HOTFIX18: paused/countdown input and camera remain free.
            -- The same measurement window starts from scratch after countdown.
            local c=calibration
            c.resume_wait=max(0,(c.resume_wait or CAL_AUTO_DELAY)-min(dt,0.5))
            if c.resume_wait<=0 then
                c.paused=false
                c.timer=0;c.phase="settle"
                c.window_data={frames=0,seconds=0,slow_frames=0}
                c.camera_wait=0;c.input_wait=0
                c.camera_stall=0;c.input_stall=0
                c.last_camera_frames=c.camera_frames or 0
                c.last_input_calls=c.input_calls or 0
                local win=c.windows and c.windows[c.window]
                line_event("CAL_RETRY_V29",c.texture,c.kind or "custom",
                    c.index or 1,win and win.label or "?",
                    "SAME_WINDOW_RESTARTED_FROM_BEGINNING")
                cal_chat("WZNOWIONO: powtarzam przerwane okno od jego poczatku.")
            end
        end
        cal_record_frame(dt,context,menu)
        if active_context~=context then
            if context=="training" then
                training_seconds=0
                training_auto_attempted=false
                import_notice_bucket=-1
                rt.training_guard=cal_autostart and cal_guided()
                rt.training_guard_seconds=0
                if cal_autostart then
                    cal_chat("Meat Grinder AUTO: sprawdzam zapisane pomiary; sterowanie wolne. "
                        .."Blokada tylko podczas rzeczywistej kalibracji. "
                        .."ESC pauzuje pomiar i oddaje sterowanie.")
                end
            else
                training_seconds=0
                training_auto_attempted=false
                rt.training_guard=false
            end
            if calibration and context~="training" then
                cal_abort("Opuszczono Meat Grinder",context)
            end
            if active_context=="mission" then mission_window(current,0,0,true) end
            if memory then
                memory:scene(context)
                if active_context=="mission" then
                    rt.pending_mission_memory=memory:take_mission()
                end
            end
            -- Keep the last finished scene through a loading context. If a
            -- new mission/training starts before hub, the old report expires.
            if context=="mission" or context=="training" then
                auto_hub_report_source=nil
            elseif active_context=="mission" or active_context=="training" then
                auto_hub_report_source=active_context
            end
            local s=summary(current)
            if s then
                last=s;last_by_context[active_context]=s
                if active_context=="mission" then
                    -- Queue the previous finished mission in memory BEFORE another
                    -- one replaces its single pending slot. This performs no disk
                    -- IO during level loading or combat and preserves all queued
                    -- missions for the next quiet Hub/shutdown flush.
                    if rt.pending_mission_summary then
                        local previous=rt.pending_mission_summary
                        rt.pending_mission_summary=nil
                        add_sample(previous)
                    end
                    s.memory17=rt.pending_mission_memory
                    M:mark17(s.mission_token,"measured",{qualification=qualified(s) and "QUALIFIED" or "OBSERVATIONAL",count=s.count,seconds=s.seconds})
                    rt.pending_mission_summary=s
                    rt.mission_completed_token=current.mission_token
                    rt.mission_completed_has_config=current.config_logged
                end
            end
            active_context=context
            current=bucket_new(context)
            hub_seconds=0
            if context=="hub" then rt.hub_stall_backoff=0;rt.checkpoint_retry17=0;rt.checkpoint_retry_after17=0 end
        end
        if context=="hub" then
            -- Repeated second-long Lua stalls mean this is NOT an idle Hub.
            -- Keep recording data, but suspend expensive model replay/ranking
            -- until the runtime has been stable for a continuous 25 seconds.
            if dt>=0.5 then
                rt.hub_stall_backoff=HUB_STALL_BACKOFF
            elseif rt.hub_stall_backoff>0 then
                rt.hub_stall_backoff=max(0,rt.hub_stall_backoff-dt)
            end
            if menu then hub_seconds=0 else hub_seconds=hub_seconds+min(dt,.5) end
        elseif context=="training" and not menu and dt<=0.5 then
            training_seconds=training_seconds+dt
            if rt.training_guard and not calibration then
                rt.training_guard_seconds=rt.training_guard_seconds+dt
                if rt.training_guard_seconds>45 then
                    rt.training_guard=false;training_auto_attempted=true
                    cal_chat("Przekroczono czas oczekiwania na kalibracje. "
                        .."Sterowanie odblokowane, ponow wejscie do Meat Grinder.")
                end
            end
        end
        if context=="other" or menu then return end
        if dt>5 then return end
        -- Keep real 0.5-5s stalls; censor only impossible/loading transitions.
        current.warm=current.warm+min(dt,.5)
        if current.warm<CONTEXT_WARMUP then return end
        local ms=dt*1000
        if ms>250 then
            current.slow_ms[#current.slow_ms+1]=ms
            if ms>=500 then
                current.long_stalls=current.long_stalls+1
                current.long_stall_max_ms=max(current.long_stall_max_ms,ms)
            end
        else
            local index=min(BUCKETS,max(1,floor(ms/BIN_MS)+1))
            current.bins[index]=(current.bins[index] or 0)+1
        end
        current.count=current.count+1
        current.seconds=current.seconds+dt
        current.max_ms=max(current.max_ms,ms)
        if ms>=50 and ms<500 then current.stutters=current.stutters+1 end
        if context=="mission" then
            if memory and dt>=0.25 then memory:stalled(dt) end
            if not current.invalid then mission_window(current,dt,ms,false) end
        end
    end
    function M:tick(context,menu)
        if not rt.learning_boot_attempted and not menu
                and ((context=="hub" and hub_seconds>=HUB_BACKGROUND_QUIET
                        and rt.hub_stall_backoff<=0)
                    or (context=="training" and training_seconds>=CAL_AUTO_DELAY)) then
            rt.learning_boot_attempted=true
            load_history()
        end
        if menu and context=="other" and active_context=="training"
                and (calibration or rt.training_guard) then
            context="training"
        end
        -- Deliberately do not import journals, checkpoint models or touch
        -- filesystem while playing or in controlled Meat Grinder windows.
        if ((context=="hub" and hub_seconds>=HUB_BACKGROUND_QUIET
                    and rt.hub_stall_backoff<=0)
                or (context=="training" and not calibration))
                and not menu and learning and not learning:is_ready() then
            -- Before calibration: tiny, bounded history import is permitted;
            -- once controlled measurements begin, no model I/O is allowed.
            local rows=context=="hub" and PERF.import_rows or 24
            local success=pcall(learning.resume,learning,rows)
            if not success then
                last_decision="Cannot restore persistent FPS model; Auto disabled"
                stopped_by_user=true
            else
                restore_learning()
            end
        end
        if learning and learning:is_ready() and not learning_restored
                and not menu and not calibration
                and ((context=="hub" and hub_seconds>=HUB_BACKGROUND_QUIET
                        and rt.hub_stall_backoff<=0)
                    or context=="training") then
            restore_learning()
        end
        if calibration then cal_tick(context,menu) end
        if context=="mission" and not menu and current.started_signature then
            rt.mission_sig_check=rt.mission_sig_check+1
            if rt.mission_sig_check>=60 then
                rt.mission_sig_check=0
                local mut17,known17=M:mutators17()
                if current.mutators_known17 and (not known17 or mut17~=current.mutators17) then
                    current.mutators_known17=false -- keep observation; exclude changing mutators from AUTO cohorts
                end
                if (current.started_map and current.started_map~=current_map())
                        or current.started_signature~=signature() then
                    current.invalid=true
                    stopped_by_user=true
                    last_decision="Map/graphics changed in mission; sample invalid"
                    line_event("CONFLICT",last_decision)
                end
            end
        end
        if context=="training" and not menu and not calibration and not pending then
            recover_backup()
        end
        if context=="training" and not menu and learning and not learning:is_ready()
                and training_seconds>=CAL_AUTO_DELAY then
            local bucket=floor((training_seconds-CAL_AUTO_DELAY)/15)
            if bucket>import_notice_bucket then
                import_notice_bucket=bucket
                local status=learning:status()
                cal_chat("Import historii graficznej trwa ("..status.imported
                    .." rekordow odczytanych). Start testow po zakonczeniu importu.")
            end
        end
        if context=="training" and not menu and cal_autostart
                and not calibration and not training_auto_attempted
                and rt.learning_boot_attempted
                and (not learning or (learning:is_ready() and learning_restored))
                and training_seconds>=CAL_AUTO_DELAY then
            -- This is one attempt per entry, after startup recovery and warmup.
            -- A missing tier is queued automatically; previously recorded
            -- transitions are reused, never benchmarked again by default.
            training_auto_attempted=true
            M:calibrate("auto")
        end
        if context=="hub" and not menu and hub_seconds>=HUB_QUIET then
            if rt.pending_mission_summary then
                local completed=rt.pending_mission_summary
                rt.pending_mission_summary=nil
                add_sample(completed)
            end
            if auto_hub_report_source then
                -- Silent, once per actual hub return, after mission finalization
                -- and model import. Do this before the next auto-hub edit.
                local source=auto_hub_report_source
                auto_hub_report_source=nil
                local ok,err=pcall(M.report,M,true,source)
                if ok then
                    last_auto_hub_report_source=source
                    last_auto_hub_report_error=nil
                else
                    last_auto_hub_report_error=tostring(err)
                    line_event("AUTO_HUB_REPORT_ERROR",source,tostring(err))
                end
            end
            -- A single tiny batch keeps the per-mission TSV durable from 4s
            -- of quiet Hub; analysis starts from 8s and remains incremental.
            journal_flush()
            if not pending then recover_backup() end
            if pending then rollback("recover legacy graphics trial") end
            M:tick17(false)

        end
        if context=="hub" and not menu and hub_seconds>=HUB_BACKGROUND_QUIET
                and rt.hub_stall_backoff<=0 then
            local flushed=journal_flush()
            if rt.selection_pending and rt.head>rt.tail
                    and learning and learning:is_ready()
                    and type(learning.begin_selection)=="function" then
                learning:begin_selection(rt.selection_pending.map,
                    rt.selection_pending.protected)
                rt.selection_pending=nil
            end
            if learning and learning:is_ready() and type(learning.pump_selection)=="function" then
                local finished,answer=learning:pump_selection(24)
                if finished and answer then
                    local selected=0
                    for _,kind in ipairs({"quality","balanced","performance"}) do
                        local pick=answer.picks[kind]
                        if pick then
                            local a=pick.model
                            -- Ranking already resides in model A/B; avoid
                            -- copying entire renderer signature into journal.
                            selected=selected+0
                            selected=selected+1
                        end
                    end
                    if selected==0 then
                        -- No unsolicited alert or duplicate trace.
                    end
                    local texture=answer.texture_result
                    if texture then
                        -- Texture recommendation is stored in the model only.
                    end
                end
            end
            if learning and learning:is_ready()
                    and type(learning.checkpoint_async)=="function" then
                local busy=type(learning.checkpoint_busy)=="function"
                    and learning:checkpoint_busy()
                -- Finish a snapshot already started even if additional events
                -- arrived after the snapshot boundary.
                if busy or rt.head>rt.tail then
                    if not busy and (rt.checkpoint_requested or flushed
                        or (learning.needs_checkpoint and learning:needs_checkpoint()))
                        and hub_seconds>=(rt.checkpoint_retry_after17 or 0) then
                        learning:checkpoint_async(false)
                        rt.checkpoint_requested=false
                    end
                    if type(learning.pump_checkpoint)=="function" then
                        learning:pump_checkpoint(PERF.model_rows)
                        local cs17=learning:status()
                        if cs17.model_error and not cs17.checkpoint_busy and not rt.checkpoint_requested
                            and (rt.checkpoint_retry17 or 0)<3 then
                            rt.checkpoint_retry17=(rt.checkpoint_retry17 or 0)+1
                            rt.checkpoint_retry_after17=hub_seconds+5
                            rt.checkpoint_requested=true
                        end
                        if M.integration17 then M.integration17:tick(report_io,report_path,learning:status(),true,false) end
                    end
                end
                -- When the bounded journal reaches 256 KiB, two complete
                -- model checkpoints are committed BEFORE it is truncated.
                if type(learning.compact_step)=="function" then
                    learning:compact_step(rt.head>rt.tail)
                    if type(learning.journal_epoch_id)=="function" then
                        local epoch=learning:journal_epoch_id()
                        if rt.profile_dictionary_epoch==nil then rt.profile_dictionary_epoch=epoch
                        elseif rt.profile_dictionary_epoch~=epoch then
                            rt.profile_dictionary_epoch=epoch
                            rt.profile_dictionary={} -- next mission writes a fresh DEF
                        end
                    end
                end
            end
        end
        if context=="hub" and not menu and hub_seconds>=HUB_BACKGROUND_QUIET
                and rt.hub_stall_backoff<=0 then M:tick17(true) end
        -- One passive Lua-heap read and optional native RAM/VRAM counters
        -- every 15-30 seconds. Only stable Hub may run thresholded GC steps.
        if memory then
            local idle=context=="hub" and hub_seconds>=45
                and rt.hub_stall_backoff<=0 and rt.head>rt.tail
                and (not learning or (learning:is_ready() and learning_restored
                    and not learning:checkpoint_busy()
                    and not learning:selection_busy()))
            memory:tick(1,menu,idle,idle)
            if context=="hub" and hub_seconds>=HUB_QUIET then
                local event=memory:pop_event()
                if event then
                    line_event("MEM_EVENT_V33",event.kind,event.reason,
                        event.lua or "N/A","INCREMENTAL_ONLY")
                end
            end
        end
        if context~="hub" then hub_seconds=0 end
    end
    local function short_auto_report(source,s)
        -- Mission result and memory summary already exist once in TSV.
        -- Reporting them again after Hub load would just duplicate data.
        if source=="mission" and s then
            rt.selection_pending={map=s.map,protected=s.protected}
        end
        rt.checkpoint_requested=true
        return true
    end
    function M:report(silent,source)
        -- Manual /smartgraphics_report keeps its existing behavior. Auto hub reports
        -- are file-only and describe the scene that actually just ended.
        local s=last_by_context.mission
        if source=="training" then s=last_by_context.training end
        if active_context=="mission" and not source then
            local live=summary(current)
            if live then s=live end
        end
        local path=report_path or "NO FILE AVAILABLE"
        if source=="mission" or source=="training" then
            return short_auto_report(source,s)
        end
        if active_context=="mission" or active_context=="training" then
            -- Explicit manual reports cannot run expensive model rankings
            -- during gameplay. Keep only a small deferred marker.
            return line_event("REPORT_DEFERRED_V26",active_context,
                "Detailed reports are available in Hub only")
        end
        line_event("REPORT_BEGIN","Mode="..options.mode,"Strategy="..options.strategy,
            "AVG_gt="..txt(options.target),"0.1pct_min="..txt(max(30,options.target*options.low01_ratio)),
            "1pct_min="..txt(options.target*options.low_ratio))
        line_event("REPORT_SAMPLE",format_summary(s))
        line_event("REPORT_IO_V26","queue="..journal_queue_len(),
            "bytes="..rt.bytes,"written="..rt.written,
            "flushes="..rt.flushes,"dropped="..rt.dropped,
            "errors="..txt(io_error),
            "I_O_HUB_ONLY; DURING_MISSION_MEM_ONLY")
        line_event("REPORT_SEARCH","baseline="..#baseline,"matched_trials="..#trial_samples,
            "writes="..auto_writes,"pending="..(pending and key_changes(pending.changes) or "none"),
            "decision="..last_decision)
        if s and s.context=="mission" then
            line_event("REPORT_QUALITY","Status="..(floors_ok(s) and "ABOVE_FLOORS" or "BELOW_OR_UNCERTAIN"),
                "texture="..s.texture)
        elseif source=="training" then
            line_event("REPORT_QUALITY","NOT_APPLICABLE_TO_MEAT_GRINDER_SCREENING")
            line_event("REPORT_CAL_LAST_STATUS",cal_last_status)
        end
        for i=1,#ALL_IDS do
            local id=ALL_IDS[i]
            line_event("REPORT_OPTION",id,read_value(id) or "OFF/UNKNOWN",options.allowed[id] and "AUTO_SAFE" or "MONITOR")
        end
        local watch=tracked_options()
        for i=1,#watch do
            local v=watch[i]
            if not QUALITY_CATALOG[v[2]] then
                local klass="MONITOR_ONLY"
                if v[2]=="texture_quality" then klass="RESTART_REQUIRED; manually change then restart" end
                line_event("REPORT_WATCH",v[1].."."..txt(v[2]),scalar_string(read_setting(v[1],v[2])),klass)
            end
        end
        local opts=native_settings()
        if opts then
            for id,item in pairs(opts) do
                if type(item)=="table" and type(item.options)=="table" then
                    for i=1,#item.options do
                        if item.options[i].require_restart==true then
                            line_event("REPORT_RESTART_REQUIRED",id,item.options[i].id)
                        end
                    end
                end
            end
        end
        if last_applied then
            line_event("REPORT_LAST_ACCEPT",key_changes(last_applied.changes),
                last_applied.avg_delta,last_applied.low01_delta,last_applied.quality_delta)
        end
        local cal_n=0
        for key,a in pairs(cal_history) do
            line_event("REPORT_CALIBRATION_AVERAGE",key,"samples="..a.n,
                "mean_delta_fps="..fmt("%.4f",a.mean),"MEAT_GRINDER_SCREENING")
            cal_n=cal_n+1
            if cal_n>=24 then break end
        end
        for i=1,#CAL_TEXTURES do
            local texture=CAL_TEXTURES[i]
            line_event("REPORT_CAL_TEXTURE",texture,
                cal_get_saved(CAL_DONE_PREFIX..texture)==cal_profile_token()
                    and "COMPLETE" or "NOT_COMPLETED_FOR_THIS_PROFILE")
        end
        line_event("REPORT_AUTOCAL","autostart="..txt(cal_autostart),
            "snake_method="..CAL_SNAKE_TAG,"sample_seconds="..cal_seconds,
            "settle_seconds="..cal_settle,"pair_budget="..cal_pair_limit,
            "refine_min_delta_fps="..cal_refine_min_fps,
            "delay_sec="..CAL_AUTO_DELAY,"guidance="..guided_runtime,
            "input_lock_from_training_entry="..txt(cal_guided()),
            "camera_sweep_deg=-360/+360",
            "attempted_this_visit="..txt(training_auto_attempted))
        line_event("REPORT_NOTE","CAL_RESULT ABBA screening only; do not infer 0.1pct LOW from short samples")
        line_event("REPORT_MODEL","Number of empirical cost observations="..txt(model_observations),
            "Empirical deltas are per map/difficulty/texture/other settings")
        local shown_models=0
        for key,model in pairs(learned) do
            if shown_models>=24 then break end
            line_event("REPORT_COST",key,"n="..txt(model.n),
                "delta_AVG="..fmt("%.3f",model.avg),
                "delta_1pct="..fmt("%.3f",model.low),
                "delta_0.1pct="..fmt("%.3f",model.low01))
            shown_models=shown_models+1
        end
        for profile_key,by_level in pairs(texture_profiles) do
            for level,profile in pairs(by_level) do
                line_event("REPORT_TEXTURE",profile.map,level,
                    fmt("%.3f",profile.avg),fmt("%.3f",profile.low1),
                    fmt("%.3f",profile.low01),profile.n,profile_key,
                    "PASSIVE_ONLY_RESTART_REQUIRED")
            end
        end
        local bcnt=0
        for key,value in pairs(bridge_statistics) do
            line_event("REPORT_MG_MISSION_BRIDGE",key,"pairs="..value.n,
                "mg_fps_delta="..fmt("%.3f",value.mg),
                "mission_fps_delta="..fmt("%.3f",value.mission),
                "OBSERVATIONAL_NOT_CAUSAL")
            bcnt=bcnt+1
            if bcnt>=12 then break end
        end
        line_event("REPORT_SCENE_NOTE","Only same-map/difficulty/texture, matched renderer, exact-single-option pairs are considered")
        line_event("REPORT_NOTE","Manual texture changes are OBSERVATIONAL, not controlled within-session A/B")
        line_event("REPORT_NOTE","Missing 0.1pct LOW means no decision; 10000+ frames required")
        if learning then
            local model_sample=(source=="training" and last_by_context.mission) or s
            local map=model_sample and model_sample.map or current_map()
            local protected=model_sample and model_sample.protected or readonly_signature()
            local success,err=pcall(learning.report,learning,line_event,map,protected)
            if not success then line_event("MODEL_REPORT_ERROR",tostring(err)) end
        end
        line_event("REPORT_END")
        if not silent then
            local message="Smart Graphics: "..format_summary(s)
                .."; "..last_decision.."; file: "..path
            if io_error then message=message.."; ERROR: "..io_error end
            if mod and type(mod.echo)=="function" then pcall(mod.echo,mod,message) end
            return message -- manual command can display this even if global DMF chat logging is muted
        end
    end
    function M:texture_recommendation()
        if not learning or not learning:is_ready() then
            cal_chat("Model tekstur: historia jeszcze niedostepna lub w trakcie importu.")
            return nil
        end
        local r=learning:recommend_textures()
        if not r.best then
            cal_chat("Model tekstur: brak porownywalnych prob Low/Medium/High. "
                .."Potrzeba min. 3 dlugich misji na poziom i tych samych ustawien poza teksturami.")
        else
            local state=r.verified and "REKOMENDACJA" or "WSTEPNA OBSERWACJA"
            cal_chat(state..": tekstury "..string.upper(r.best.level)
                .." (map="..r.paired_maps..", misji="..r.best.samples
                .."). Zmiana tylko recznie i z restartem gry.")
        end
        return r
    end
    function M:flush_in_hub()
        if active_context~="hub" or calibration then return false end
        return journal_flush()
    end
    function M:shutdown(reason,exit_game)
        training_auto_attempted=true
        rt.training_guard=false
        if calibration then
            cal_abort(reason or "SmartGraphics unloaded/disabled",active_context)
        end
        -- Only the actual game-exit hook may flush outside the Hub.
        if exit_game == true then
            if active_context=="mission" then
                mission_window(current,0,0,true)
                rt.mission_completed_token=current.mission_token
                rt.mission_completed_has_config=current.config_logged
                local finished=summary(current)
                if finished then rt.pending_mission_summary=finished end
            end
            if rt.pending_mission_summary then
                local completed=rt.pending_mission_summary
                rt.pending_mission_summary=nil
                add_sample(completed)
            end
            -- Maximum journal is 512 KiB; bounded 128 x 4-KiB flushes
            -- cover it on clean game exit, including several quick missions.
            -- Finish any in-flight iterator before journal observers mutate models.
            if learning and learning:is_ready() and learning:checkpoint_busy() then
                for _=1,256 do
                    if not learning:checkpoint_busy() then break end
                    local ok=pcall(learning.pump_checkpoint,learning,64)
                    if not ok then break end
                end
            end
            for i=1,128 do
                if journal_queue_len()==0 or rt.io_fault then break end
                local ok,wrote=pcall(journal_flush,true)
                if not ok or not wrote then break end
            end
            if learning and learning:is_ready() and not rt.io_fault and journal_queue_len()==0 then
                local ok=pcall(learning.checkpoint_async,learning,false)
                if ok then
                    for _=1,256 do
                        if not learning:checkpoint_busy() then break end
                        local step_ok=pcall(learning.pump_checkpoint,learning,64)
                        if not step_ok then break end
                    end
                end
                local status=learning:status()
                if mod and type(mod.info)=="function" then
                    pcall(mod.info,mod,"SMARTGRAPHICS18 EXIT checkpoint_verified=%s busy=%s generation=%s error=%s",
                        tostring(status.checkpoint_verified),tostring(status.checkpoint_busy),
                        tostring(status.generation),tostring(status.model_error))
                end
            end
        end
        if learning and type(learning.close)=="function" then
            pcall(learning.close,learning)
        end
        -- Input filter is conditional on `calibration`: after clearing it
        -- ALL engine actions immediately pass through untouched.
    end
    function M:rearm()
        if calibration then cal_abort("Zmieniono opcje SmartGraphics",active_context) end
        rt.training_guard=false
        -- Do not remove a persisted unfinished pair; it must be rolled back.
        baseline={};trial_samples={};baseline_signature=nil
        stopped_by_user=false;hub_seconds=0
        last_decision="Rearmed; collecting comparable mission samples"
    end
    function M:tick17(allow_auto)
        if active_context~="hub" or cal_menu_open or calibration or hub_seconds<HUB_QUIET
            or rt.hub_stall_backoff>0 then return end
        if not M.integration17 then
            local ok,lib=pcall(mod.io_dofile,mod,"SmartGraphics/scripts/mods/SmartGraphics/SmartGraphicsIntegration")
            if not ok or type(lib)~="table" then M.pending17.error=tostring(lib);return end
            M.mutator17=lib.mutators
            M.integration17=lib.new({signature=signature,protected=readonly_signature,read=read_setting,
                options=options,ids=ALL_IDS,catalog=QUALITY_CATALOG,step=step,native_choice=native_choice,
                preserves=preserves_enabled,apply=apply_native,estimate=candidate_prediction,event=line_event,
                load=function(name) return mod:io_dofile("SmartGraphics/scripts/mods/SmartGraphics/"..name) end})
            for _,e in ipairs(M.pending17.marks) do M.integration17:mark(e[1],e[2],e[3]) end
            for _,v in ipairs(M.pending17.samples) do M.integration17:observe(v) end
            M.pending17.marks={};M.pending17.samples={}
        end
        local ready=allow_auto and not stopped_by_user and not pending and not rt.io_fault and rt.head>rt.tail
            and learning and learning:is_ready() and learning_restored and not learning:checkpoint_busy()
            and not learning:status().model_error
        M.integration17:tick(report_io,report_path,learning and learning:status(),true,ready==true)
        local a=M.integration17:report().auto
        if a and a.decision then last_decision="AUTO17: "..a.decision end
    end
    function M:learning_report17()
        local r=M.integration17 and M.integration17:report() or {pending_events=#M.pending17.marks,error=M.pending17.error}
        r.schema=1;r.mode=options.mode;r.context=active_context;r.queued=journal_queue_len()
        r.model=learning and learning:status() or nil
        r.pending_mission=rt.pending_mission_summary~=nil
        r.checkpoint_pending=rt.checkpoint_requested==true
        r.export_ready=active_context=="hub" and hub_seconds>=HUB_BACKGROUND_QUIET and r.queued==0
            and not r.pending_mission and not r.checkpoint_pending and r.model and r.model.ready and not r.model.checkpoint_busy
            and not r.model.model_error and r.model.checkpoint_verified==true
        return r
    end
    function M:auto_status17()
        local r=M:learning_report17();local a=r.auto or {};local d=r.durability or {};local m=d.latest or {}
        return fmt("AUTO17 mode=%s decision=%s tested=%s accepted=%s reverted=%s backup_generation=%s | mission=%s measured=%s TSV=%s model_generation=%s verified=%s error=%s",
            tostring(options.mode),tostring(a.decision or "Hub required"),tostring(a.stats and a.stats.tested or 0),
            tostring(a.stats and a.stats.accepted or 0),tostring(a.stats and a.stats.rolled_back or 0),tostring(a.backup_generation),
            tostring(m.id or "none"),tostring(m.measured==true),tostring(m.tsv_written==true),tostring(m.checkpoint_generation),
            tostring(m.checkpoint_verified==true),tostring(a.error or d.ledger_error or r.error or "none"))
    end
    function M:auto_rollback17()
        if not M.integration17 then return "AUTO17: waiting for backup initialization in quiet Hub." end
        return M.integration17:request_rollback()
    end
    function M:status()
        init_io()
        local model_state=learning and learning:status() or nil
        local queued=journal_queue_len()
        local line=fmt("SMARTGRAPHICS STATUS context=%s active=%s menu=%s hub_quiet=%.1fs pending_mission=%s queued=%d flushed=%d dropped=%d io_fault=%s model_ready=%s file=%s error=%s",
            tostring(active_context),tostring(current and current.context),tostring(cal_menu_open),
            tonumber(hub_seconds) or 0,tostring(rt.pending_mission_summary~=nil),
            queued,rt.written or 0,rt.dropped or 0,tostring(rt.io_fault),
            tostring(learning and learning:is_ready()),tostring(report_path or "unavailable"),
            tostring(io_error or "none"))
        line=line..fmt(" checkpoint_pending=%s checkpoint_busy=%s checkpoint_generation=%s journal_imported=%s model_error=%s",
            tostring(rt.checkpoint_requested),
            tostring(model_state and model_state.checkpoint_busy or false),
            tostring(model_state and model_state.generation or "n/a"),
            tostring(model_state and model_state.imported or "n/a"),
            tostring(model_state and model_state.model_error or "none"))
        line=line.." | "..M:auto_status17()
        if mod and type(mod.info)=="function" then mod:info("%s",line) end
        return line
    end
    function M:get_state()
        return {learning17=M:learning_report17(),mode=options.mode,strategy=options.strategy,pending=pending,
            training_seconds=training_seconds,cal_autostart=cal_autostart,
            meatgrinder_mode=cal_autostart and "auto" or "off",
            training_guard=rt.training_guard,preset_missing=M:preset_missing(),
            guided_runtime=guided_runtime,cal_menu_open=cal_menu_open,
            training_auto_attempted=training_auto_attempted,
            last=last,current=summary(current),baseline_count=#baseline,
            trial_count=#trial_samples,stopped_by_user=stopped_by_user,
            decision=last_decision,attempted=attempted,learned=learned,
            auto_writes=auto_writes,report_path=report_path,report_error=io_error,
            last_applied=last_applied,calibration=calibration,
            journal_pending=journal_queue_len(),journal_dropped=rt.dropped,
            hub_stall_backoff=rt.hub_stall_backoff,
            journal_written=rt.written,engine_identity=rt.engine,
            engine_identity_trusted=rt.engine_trusted,
            auto_hub_report_pending=auto_hub_report_source,
            last_auto_hub_report_source=last_auto_hub_report_source,
            last_auto_hub_report_error=last_auto_hub_report_error,
            cal_history=cal_history,cal_status=cal_last_status,
            memory=memory and memory:status() or nil,
            model=learning and learning:status() or nil}
    end
    M:configure()
    return M
end
