-- SmartGraphics v4.7.10.33. Bounded passive memory diagnostics.
-- No files, scanning, profiling, or full GC. Only integer counters and sampled
-- scalar values; unsupported native RAM/VRAM providers are recorded as N/A.
return function(api)
    local M = {}
    local floor,max,min = math.floor,math.max,math.min
    local collect=api and api.collect or rawget(_G,"collectgarbage")
    local get_native=api and api.native or function() return rawget(_G,"Memory") end
    local clock=api and api.clock or nil
    local interval=20
    local cleanup_mode="hub"
    local hub_threshold=384
    local critical_threshold=768
    local phase="other"
    local seconds=0
    local since_sample=0
    local last_lua=nil
    local last_hub_lua=nil
    local hub_over=0
    local hub_step_cooldown=0
    local hub_steps=0
    local total_steps=0
    local disabled_gc=false
    local since_mission=false
    local critical_over=0
    local emergency_cooldown=0
    local mission=nil
    local finished=nil
    local latest={lua_mb=nil,ram_native=nil,vram_used=nil,vram_budget=nil}
    local events={}

    local function f3(v)
        if type(v)~="number" then return "N/A" end
        return string.format("%.3f",v)
    end
    local function enqueue(kind,reason,heap)
        if #events>=6 then return end
        events[#events+1]={kind=kind,reason=reason,lua=heap}
    end
    local function number_call(obj,name)
        if type(obj)~="table" or type(obj[name])~="function" then return nil end
        local ok,result=pcall(obj[name])
        if ok and type(result)=="number" and result==result
                and result>=0 and result<1e15 then return result end
        return nil
    end
    local function read_lua()
        if type(collect)~="function" then return nil end
        local ok,kb=pcall(collect,"count")
        if ok and type(kb)=="number" and kb==kb and kb>=0 then
            return kb/1024 -- Lua reports KiB; output MiB
        end
        return nil
    end
    local function read_sample()
        local raw=get_native()
        local sample={lua_mb=read_lua(),ram_native=nil,
            vram_used=number_call(raw,"vram_usage"),
            vram_budget=number_call(raw,"vram_budget")}
        -- The game does not guarantee a process-RAM API. Never confuse Lua
        -- heap size or VRAM with resident physical RAM, nor assume its units.
        sample.ram_native=number_call(raw,"process_memory_usage")
        return sample
    end
    function M:configure(cfg)
        cfg=cfg or {}
        interval=max(15,min(30,tonumber(cfg.interval) or 20))
        cleanup_mode=cfg.cleanup_mode=="off" and "off"
            or (cfg.cleanup_mode=="hub_critical" and "hub_critical" or "hub")
        hub_threshold=max(256,min(1536,tonumber(cfg.hub_threshold_mb) or 384))
        critical_threshold=max(hub_threshold+128,
            min(2048,tonumber(cfg.critical_threshold_mb) or 768))
    end
    local function start_mission()
        -- One scalar baseline, not a scan and not a disk operation.
        local baseline=read_lua() or last_lua
        if baseline then last_lua=baseline end
        mission={start=baseline,ending=baseline,peak=baseline,
            max_rise=0,stalls=0,stalls_in_interval=0,stalls_max_ms=0,gc_possible=0,
            samples=0,ram_native=nil,vram_used=nil,vram_budget=nil,
            critical_warned=false}
        since_mission=false
        critical_over=0
    end
    local function finish_mission()
        if not mission then return end
        local m=mission
        local finish=read_lua()
        if finish then
            m.ending=finish;m.peak=max(m.peak or finish,finish)
            last_lua=finish
        end
        finished={start=m.start,ending=m.ending,peak=m.peak,
            max_rise=m.max_rise,stalls=m.stalls,max_stall_ms=m.stalls_max_ms,
            gc_possible=m.gc_possible,samples=m.samples,ram_native=m.ram_native,
            vram_used=m.vram_used,vram_budget=m.vram_budget}
        mission=nil
        since_mission=true
        hub_over=0;hub_steps=0
    end
    function M:scene(next_phase)
        if next_phase==phase then return end
        if phase=="mission" then finish_mission() end
        phase=next_phase
        since_sample=0
        if phase=="mission" then start_mission() end
        if phase~="hub" then hub_over=0 end
    end
    function M:stalled(dt)
        if phase=="mission" and mission and type(dt)=="number" and dt>=0.25 then
            mission.stalls=mission.stalls+1
            mission.stalls_in_interval=mission.stalls_in_interval+1
            mission.stalls_max_ms=max(mission.stalls_max_ms,dt*1000)
        end
    end
    local function collect_step(amount)
        if disabled_gc or type(collect)~="function" then return false end
        -- LuaJIT/engine remains the owner of its collector. Never call
        -- collectgarbage('collect'), 'restart', 'stop', or tune global policies.
        local before=nil
        if type(clock)=="function" then
            local c,value=pcall(clock)
            if c and type(value)=="number" then before=value end
        end
        local ok=pcall(collect,"step",amount)
        if before and type(clock)=="function" then
            local c,after=pcall(clock)
            if c and type(after)=="number" and after-before>0.004 then
                disabled_gc=true
                enqueue("GC_DISABLED","step_exceeded_4ms_cpu",last_lua)
            end
        end
        if not ok then disabled_gc=true;enqueue("GC_DISABLED","step_api_error",last_lua) end
        if ok then total_steps=total_steps+1 end
        return ok
    end
    function M:tick(dt,menu,hub_stable,may_clean)
        if type(dt)~="number" or dt<=0 then dt=1 end
        dt=min(dt,2)
        seconds=seconds+dt
        since_sample=since_sample+dt
        hub_step_cooldown=max(0,hub_step_cooldown-dt)
        emergency_cooldown=max(0,emergency_cooldown-dt)
        if since_sample>=interval or (last_lua==nil and since_sample>=1) then
            since_sample=0
            local now=read_sample()
            latest=now
            local value=now.lua_mb
            if value then
                if phase=="mission" and mission then
                    local m=mission
                    if m.start==nil then m.start=value end
                    if last_lua then
                        m.max_rise=max(m.max_rise,value-last_lua)
                        -- Correlation only: no claim of confirmed engine GC.
                        if last_lua-value>=16 and m.stalls_in_interval>0 then
                            m.gc_possible=m.gc_possible+1
                        end
                    end
                    m.stalls_in_interval=0
                    m.ending=value
                    m.peak=max(m.peak or value,value)
                    if value>=critical_threshold and not m.critical_warned then
                        m.critical_warned=true
                        enqueue("MEMORY_CRITICAL","mission_heap_above_threshold",value)
                    end
                    m.samples=m.samples+1
                    m.ram_native=now.ram_native
                    m.vram_used=now.vram_used
                    m.vram_budget=now.vram_budget
                elseif phase=="hub" then
                    if since_mission and value>=hub_threshold then
                        hub_over=hub_over+1
                    else
                        hub_over=0
                        if value<hub_threshold*0.88 then hub_steps=0 end
                    end
                    last_hub_lua=value
                end
                last_lua=value
            end
        end
        if menu or not last_lua then return end
        if phase=="hub" and since_mission and cleanup_mode~="off"
                and hub_stable and may_clean and hub_over>=2
                and hub_step_cooldown<=0 and hub_steps<16 and not disabled_gc then
            if collect_step(16) then
                hub_steps=hub_steps+1
                hub_step_cooldown=4
                if hub_steps==1 then enqueue("GC_STEP_HUB","sustained_threshold",last_lua) end
            end
        end
        if phase=="mission" and cleanup_mode=="hub_critical"
                and last_lua>=critical_threshold then
            critical_over=critical_over+dt
            if critical_over>=interval and emergency_cooldown<=0
                    and not disabled_gc then
                -- An extremely rare emergency; a single tiny incremental
                -- step is allowed, never a full blocking collection.
                if collect_step(8) then
                    emergency_cooldown=30
                    enqueue("GC_STEP_CRITICAL","mission_emergency",last_lua)
                end
            end
        elseif phase=="mission" then
            critical_over=0
        end
    end
    function M:take_mission()
        local s=finished;finished=nil
        if not s then return nil end
        local delta=s.start and s.ending and (s.ending-s.start) or nil
        return {f3(s.start),f3(s.ending),f3(s.peak),f3(delta),
            f3(s.max_rise),s.stalls,f3(s.max_stall_ms),s.gc_possible,
            s.samples,s.ram_native or "N/A",s.vram_used or "N/A",
            s.vram_budget or "N/A","GC_ASSOCIATION_UNVERIFIED"}
    end
    function M:pop_event()
        if #events==0 then return nil end
        return table.remove(events,1)
    end
    function M:status()
        return {phase=phase,samples=mission and mission.samples or 0,
            lua_mb=latest.lua_mb,ram_native=latest.ram_native,
            vram_used=latest.vram_used,vram_budget=latest.vram_budget,
            hub_over=hub_over,hub_steps=hub_steps,total_steps=total_steps,
            disabled_gc=disabled_gc,cleanup_mode=cleanup_mode,
            hub_threshold_mb=hub_threshold,critical_threshold_mb=critical_threshold}
    end
    return M
end
