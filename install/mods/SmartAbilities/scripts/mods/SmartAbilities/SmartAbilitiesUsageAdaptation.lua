-- Generated physical feature source; original execution order is in SmartCombatCore.
local parts = {}
-- Original SmartSupportV44Inner pieces 7
parts[3] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function ability_profiles()
        return profiles(CFG.ABILITY_PROFILE_SETTING, "_v44_ability_profiles")
    end

end

-- Original SmartSupportV44Inner pieces 11,12
parts[6] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- Keep the existing main clock and native-start observer. Runtime windows
    -- belong to one ability/build; reset/rewind invalidates timestamps without
    -- discarding the persisted, bounded interval model.
    local usage_time24, usage_list24
    local function usage_scope24(t)
        if type(t)~='number' or t~=t or t<=-math.huge or t>=math.huge then return false end
        local list=mod._v44_recent_ability_uses
        if usage_list24~=list or (usage_time24 and t<usage_time24) then
            mod._v44_ability_recent_by_key24={}
            mod._v44_ability_last_use_by_key={}
            mod._v44_last_ability_use_t=nil
            if usage_time24 and t<usage_time24 then
                list={};mod._v44_recent_ability_uses=list
            end
        end
        if type(list)~='table' then list={};mod._v44_recent_ability_uses=list end
        mod._v44_ability_recent_by_key24=mod._v44_ability_recent_by_key24 or {}
        usage_time24,usage_list24=t,list
        return true
    end
    function mod._v44_note_ability_use(source)
        local t = now()
        if not usage_scope24(t) then return end
        local unit = local_unit()
        local st = ability_state(unit)
        if not st then return end
        local key = ability_profile_key(mod, t, st.name)
        local last=mod._v44_ability_last_use_by_key and mod._v44_ability_last_use_by_key[key]
        if last and t>=last and t-last<0.25 then return end
        local revision = tostring(rawget(_G, "LOCAL_CONTENT_REVISION") or "Unknown")
        local p = ability_profiles()[key]
        if not p or tostring(p.revision or "") ~= revision then
            p = { intervals = {}, uses = 0, ability = st.name, revision = revision }
            ability_profiles()[key] = p
        end

        -- `Managers.time:time("main")` is session-relative. Never persist that timestamp:
        -- after a game restart it could be larger than the new session clock and make a stale
        -- build look as if its ability had just been consumed. Persist only bounded intervals;
        -- keep the last-use timestamp in a mission/session-local map.
        mod._v44_ability_last_use_by_key = mod._v44_ability_last_use_by_key or {}
        local previous_t = mod._v44_ability_last_use_by_key[key]
        if previous_t and t > previous_t then
            append_bounded(p.intervals, t - previous_t, CFG.ABILITY_PROFILE_MAX_INTERVALS)
        end
        mod._v44_ability_last_use_by_key[key] = t
        -- Remove the legacy persisted session timestamp on the next legitimate observation.
        if p.last_use_t ~= nil then p.last_use_t = nil end
        p.uses = (tonumber(p.uses) or 0) + 1
        p.last_source = tostring(source or "accepted-action")
        mod._v44_last_ability_use_t = t
        append_bounded(mod._v44_recent_ability_uses, t, 32)
        -- Only one active build needs a recent window. A different ability
        -- must not inherit the previous build's rapid-consumption evidence.
        if mod._v44_ability_recent_key24~=key then
            mod._v44_ability_recent_by_key24={}
            mod._v44_ability_recent_key24=key
        end
        local recent=mod._v44_ability_recent_by_key24[key] or {}
        mod._v44_ability_recent_by_key24[key]=recent
        append_bounded(recent,t,32)
        mark_profiles_dirty("ability")
        bump("ability_uses")
    end

    function ability_usage_value(t, st)
        if not st then return false, "no-ability" end
        if not usage_scope24(t) then return false,"ability-time-unavailable" end
        local key = ability_profile_key(mod, t, st.name)
        local p = ability_profiles()[key]
        local revision = tostring(rawget(_G, "LOCAL_CONTENT_REVISION") or "Unknown")
        if p and tostring(p.revision or "") ~= revision then p = nil end
        local recent = 0
        local uses=mod._v44_ability_recent_by_key24[key] or {}
        for i = #uses, 1, -1 do
            local ut = tonumber(uses[i])
            if ut and ut<=t and t-ut<=CFG.ABILITY_RECENT_USE_WINDOW then recent=recent+1
            elseif ut and t-ut>CFG.ABILITY_RECENT_USE_WINDOW then break end
        end
        local med = p and percentile(p.intervals, 0.50) or nil
        local session_last = mod._v44_ability_last_use_by_key and mod._v44_ability_last_use_by_key[key] or nil
        local last_age = session_last and t >= session_last and (t - session_last) or math.huge
        local active_consumer = recent >= CFG.ABILITY_RECENT_USE_MIN
            or ((p and (tonumber(p.uses) or 0) >= 4) and med and med <= CFG.ABILITY_FAST_INTERVAL and last_age <= CFG.ABILITY_LAST_USE_MAX)
        if not active_consumer then return false, "ability-not-consumed-often" end

        if st.max_charges and st.max_charges > 1 then
            local frac = st.max_charges > 0 and st.charges / st.max_charges or 1
            if frac > CFG.ABILITY_CHARGE_FRACTION_MAX then return false, "charges-not-low" end
            if st.charges >= st.max_charges then return false, "charges-full" end
            return true, "charge-economy"
        end
        if (st.remaining or 0) < CFG.ABILITY_CLASSIC_CD_MIN then return false, "cooldown-too-small" end
        return true, "cooldown-economy"
    end

end

return parts
