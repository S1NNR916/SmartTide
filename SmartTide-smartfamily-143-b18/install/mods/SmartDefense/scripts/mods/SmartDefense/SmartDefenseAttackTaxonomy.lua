-- Generated physical feature source; original execution order is in SmartCombatCore.
local parts = {}
-- Original SmartSupportV44Outer pieces 42
parts[4] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    CFG.FAMILY_PROFILE_SETTING = "SmartDefense_AttackFamilyProfiles_v1"
    CFG.FAMILY_PROFILE_SAVE_INTERVAL = 10.0
    CFG.FAMILY_BIAS_MIN = -0.025
    CFG.FAMILY_BIAS_MAX = 0.045
    CFG.FAMILY_MIN_SAMPLES = 4
    CFG.FAMILY_FAIL_STEP = 0.006
    CFG.FAMILY_EARLY_SUCCESS_THRESHOLD = 0.235
    CFG.FAMILY_RELAX_AFTER = 8
    CFG.FAMILY_RELAX_STEP = 0.001
    CFG.FAMILY_MATCH_WINDOW = 0.70
    function attack_family(rec)
        if not rec then return "unknown" end
        if rec.family ~= "melee" then return tostring(rec.family or "other") end
        local name = tostring(rec.name or ""):lower()
        local action = tostring(rec.action or ""):lower()
        local native = tostring(rec.native_action_name or rec.action_name or
            rec.native_attack_type or rec.action or ""):lower()
        local native_kind = tostring(rec.native_action_kind or ""):lower()
        local tags = type(rec.tags)=="table" and rec.tags or {}
        if tags.monster or tags.captain or tags.cultist_captain or tags.witch then return "boss_melee" end
        -- Native breed IDs are *berzerker*, not rager. Keep per-family
        -- defensive timing calibration for both actual Rager variants.
        if name:find("rager", 1, true) or name:find("berzerker", 1, true) then return "rager_combo" end
        if name:find("ogryn", 1, true) or name:find("crusher", 1, true) or name:find("bulwark", 1, true) then return "ogryn_heavy" end
        -- Source-observed metadata is considered only when the record
        -- represents a fresh, attributable attack. Unknown stays unknown.
        local source_observed=rec.native_observed==true or (rec.committed==true
            and type(rec.action_start_t)=="number" and rec.action_start_t==rec.action_start_t
            and rec.action_start_t~=math.huge and rec.action_start_t~=-math.huge)
        -- Core already carries the current AiBrain scratchpad and action data.
        -- BtMeleeAttackAction stores the selected variant in attack_event and
        -- multiple_attacks; it does not produce the optional observer aliases
        -- above. Bind that variant to the known current leaf and its native
        -- timing table before using it for defensive calibration.
        local sp=type(rec.scratchpad)=='table' and rec.scratchpad or nil
        local data=type(rec.action_data)=='table' and rec.action_data or nil
        local event=sp and sp.attack_event
        if rec.committed==true and rec.action_known==true
            and (action=='melee_attack' or (mod and mod._sd_native_melee_leaf23 and mod._sd_native_melee_leaf23(action)))
            and sp and sp.finished_attack~=true and type(event)=='string' and data then
            local timings=data.attack_anim_damage_timings
            local sweeps=data.attack_sweep_damage_timings
            if (type(timings)=='table' and timings[event]~=nil)
                or (type(sweeps)=='table' and sweeps[event]~=nil) then
                source_observed=true
                native=event:lower()
                if sp.multiple_attacks==true then native_kind='multi_hit' end
            end
        end
        if source_observed then
            if native_kind=="overhead" or native_kind=="heavy_overhead"
                or native:find("overhead",1,true) or native:find("attack_heavy_down",1,true)
                or native:find("attack_down",1,true) or native:find("attack_slam",1,true) then
                return "heavy_overhead"
            end
            if native_kind=="combo" or native_kind=="multi_hit"
                or native:find("combo",1,true) or native:find("multi_attack",1,true) then
                return "multi_hit_combo"
            end
        end
        -- A label stored in an unconfirmed observer record is not a native
        -- attack-start witness. Only classify its explicit action label if the
        -- producer attests that the action was actually observed.
        if source_observed or rec.action_observed==true then
            if action:find("overhead", 1, true) or action:find("slam", 1, true)
                or action:find("heavy", 1, true) then return "heavy_overhead" end
            if action:find("combo", 1, true) or action:find("multi", 1, true) then return "multi_hit_combo" end
        end
        if rec.is_horde then return "horde_fast" end
        if tags.elite or tags.special then return "elite_melee" end
        return "normal_melee"
    end

end

return parts
