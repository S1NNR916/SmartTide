-- P1 REV2 9: shared, light horde context. Context only (HORDE_CONTEXT_ONLY):
-- it never vetoes or starts an action. Consumers may use it to rank
-- comparable options; the current threat always wins (CURRENT_THREAT_FIRST).
--
-- Native 1.14.3 source of the announcement (no server plan, no audio analysis):
-- HordePacing._trigger_pre_stinger -> FxSystem.trigger_wwise_event(2d event,
-- ambisonics) and HordePacing._trigger_stinger -> trigger_wwise_event(3d event,
-- horde position). The host runs trigger_wwise_event; clients receive the same
-- event through FxSystem.rpc_trigger_wwise_event (NetworkLookup.sound_events).
-- PRE_STINGER_DELAYS is 7 s in the native templates; it is a hint, not an
-- assumed arrival time.
local M={}

local ANNOUNCE={
    ["wwise/events/minions/play_signal_horde_poxwalkers_2d"]=true,
    ["wwise/events/minions/play_minion_horde_poxwalker_ambush_2d"]=true,
    ["wwise/events/minions/play_minion_expeditions_horde_signal_2d"]=true,
}
local APPROACH={
    ["wwise/events/minions/play_signal_horde_poxwalkers_3d"]=true,
    ["wwise/events/minions/play_minion_horde_poxwalker_ambush_3d"]=true,
    ["wwise/events/minions/play_minion_expeditions_horde_signal_3d_sml"]=true,
    ["wwise/events/minions/play_minion_expeditions_horde_signal_3d_med"]=true,
}

local ANNOUNCE_TTL=15     -- announcement without a stinger expires
local APPROACH_TTL=30     -- stinger without local presence expires
local PRESENT_NEAR=6      -- enemies within 10 m reported by a consumer
local PRESENT_HOLD=6      -- presence ends after this long without evidence
local AFTER_TTL=5         -- 'ended' / 'expired' stay readable this long

function M.new()
    local st={phase="none",t=-100,announce_t=nil,approach_t=nil,last_present_t=nil,pos=nil}
    local stats={announced=0,approaching=0,present=0,ended=0,expired=0}
    local obj={}
    local function set(phase,t)
        st.phase=phase;st.t=t
        if stats[phase] then stats[phase]=stats[phase]+1 end
    end
    local function advance(t)
        local p=st.phase
        if p=="announced" and t-st.t>ANNOUNCE_TTL then set("expired",t)
        elseif p=="approaching" and t-st.t>APPROACH_TTL then set("expired",t)
        elseif p=="present" and t-(st.last_present_t or st.t)>PRESENT_HOLD then set("ended",t)
        elseif (p=="ended" or p=="expired") and t-st.t>AFTER_TTL then
            st.phase="none";st.t=t;st.announce_t=nil;st.approach_t=nil;st.pos=nil
        end
    end
    function obj:note_event(name,t,position)
        if type(name)~="string" or type(t)~="number" then return end
        if ANNOUNCE[name] then
            advance(t)
            if st.phase~="approaching" and st.phase~="present" then
                st.announce_t=t;set("announced",t)
            end
        elseif APPROACH[name] then
            advance(t)
            st.approach_t=t
            if position then
                local ok,x,y,z=pcall(function() return position.x,position.y,position.z end)
                st.pos=ok and type(x)=="number" and {x=x,y=y,z=z} or nil
            end
            if st.phase~="present" then set("approaching",t) end
        end
    end
    function obj:note_pressure(t,near)
        if type(t)~="number" or type(near)~="number" then return end
        advance(t)
        local p=st.phase
        if near>=PRESENT_NEAR and (p=="announced" or p=="approaching" or p=="present") then
            st.last_present_t=t
            if p~="present" then set("present",t) end
        end
    end
    function obj:phase(t)
        if type(t)=="number" then advance(t) end
        return st.phase
    end
    function obj:get(t)
        if type(t)=="number" then advance(t) end
        return {phase=st.phase,since=st.t,announce_t=st.announce_t,approach_t=st.approach_t,
            position=st.pos and {x=st.pos.x,y=st.pos.y,z=st.pos.z} or nil}
    end
    function obj:summary() return stats end
    function obj:reset_stats() for k in pairs(stats) do stats[k]=0 end end
    function obj:reset()
        st.phase="none";st.t=-100;st.announce_t=nil;st.approach_t=nil;st.last_present_t=nil;st.pos=nil
    end
    return obj
end

-- One registration per Core mod object; DMF hook_safe, no return change.
function M.install_hooks(core,ctx,now)
    if core._smart_horde_hooks_rev2 then return true end
    local lookup=rawget(_G,"NetworkLookup")
    local ok1=pcall(core.hook_safe,core,"FxSystem","trigger_wwise_event",function(_,event_name,position)
        if ANNOUNCE[event_name] or APPROACH[event_name] then ctx:note_event(event_name,now(),position) end
    end)
    local ok2=pcall(core.hook_safe,core,"FxSystem","rpc_trigger_wwise_event",function(_,_,event_id,position)
        local names=lookup and lookup.sound_events or (rawget(_G,"NetworkLookup") or {}).sound_events
        local name=names and names[event_id]
        if ANNOUNCE[name] or APPROACH[name] then ctx:note_event(name,now(),position) end
    end)
    core._smart_horde_hooks_rev2=ok1 and ok2
    return core._smart_horde_hooks_rev2
end

return M
