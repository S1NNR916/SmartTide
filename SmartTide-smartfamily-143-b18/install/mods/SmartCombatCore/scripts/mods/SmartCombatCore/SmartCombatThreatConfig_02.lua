-- Smart Family v4.7.10.47; original part 1, subpart 2 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    HOUNDS = { chaos_hound = true, chaos_hound_mutator = true, chaos_armored_hound = true }
    mod._sd_ragers = mod._sd_ragers or { renegade_berzerker = true, cultist_berzerker = true }
    TRAPPERS = { renegade_netgunner = true }
    MUTANTS = { cultist_mutant = true, cultist_mutant_mutator = true }
    BURSTERS = { chaos_poxwalker_bomber = true }
    SNIPERS = { renegade_sniper = true }
    SNIPER_LOCK_GRACE = 0.30
    SNIPER_BEAM_LOSS_TTI = 0.14
    FLAMERS = { renegade_flamer = true, renegade_flamer_mutator = true, cultist_flamer = true }
    BOMBERS = { renegade_grenadier = true, cultist_grenadier = true }
    GUNNERS = { renegade_gunner = true, cultist_gunner = true }
    REAPERS = { chaos_ogryn_gunner = true }
    PLASMA = { renegade_plasma_gunner = true }
    SHOTGUNNERS = { renegade_shocktrooper = true, cultist_shocktrooper = true }
    OGRYN_MELEE = {
        chaos_ogryn_bulwark = true,
        chaos_ogryn_executor = true,
        chaos_ogryn_houndmaster = true,
    }

    DIRECT_DODGE = {}
    for k in pairs(MUTANTS) do DIRECT_DODGE[k] = true end
    for k in pairs(BURSTERS) do DIRECT_DODGE[k] = true end
    for k in pairs(SNIPERS) do DIRECT_DODGE[k] = true end

    -- SmartSplit 4.7.10.36: one authoritative input engine; independent DMF feature flags.
    -- No hard-coded profile tuning is modified during this architectural split.
    _smart_owners = {
        ["auto_ranged_special135"] = "SmartAiming",
        ["auto_block"] = "SmartDefense",
        ["adaptive_block_timing"] = "SmartDefense",
        ["smart_chat_guard"] = "SmartDefense",
        ["auto_parry"] = "SmartDefense",
        ["protect_manual_attack"] = "SmartDefense",
        ["push_safety_veto"] = "SmartDefense",
        ["defense_counter_while_blocking"] = "SmartDefense",
        ["defense_auto_horde_push"] = "SmartDefense",
        ["deferred_push"] = "SmartDefense",
        ["auto_ranged_push"] = "SmartDefense",
        ["deferred_push_ttl"] = "SmartDefense",
        ["auto_dodge"] = "SmartDefense",
        ["auto_slide_forward"] = "SmartDefense",
        ["dodge_tti"] = "SmartDefense",
        ["disabler_dodge_tti"] = "SmartDefense",
        ["auto_voltaic"] = "SmartAbilities",
        ["cooperate_with_smartpet"] = "SmartDefense",
        ["attack_family_learning"] = "SmartDefense",
        ["SmartDefense_BlockTimingProfiles_v1"] = "SmartDefense",
        ["SmartDefense_AttackFamilyProfiles_v1"] = "SmartDefense",
        ["SmartAbilities_UsageProfiles_v1"] = "SmartAbilities",
        ["defense_learning_mode"] = "SmartDefense",
        ["flight_recorder"] = "SmartDefense",
        ["decision_recorder"] = "SmartDefense",
        ["debug"] = "SmartDefense",
        ["smart_melee_lmb_combo"] = "SmartMelee",
        ["smart_melee_trigger23"] = "SmartMelee",
        ["smart_melee_aggressive_v49"] = "SmartMelee",
        ["smart_melee_shivs_auto_throw"] = "SmartMelee",
        ["smart_abilities_enabled"] = "SmartAbilities",
        ["smart_ability_reserve_last"] = "SmartAbilities",
        ["smart_penance_ability_focus"] = "SmartAbilities",
        ["smart_penance_camera_aim"] = "SmartAbilities",
        ["smart_arbites_shout"] = "SmartAbilities",
        ["smart_arbites_charge"] = "SmartAbilities",
        ["smart_arbites_stance"] = "SmartAbilities",
        ["smart_arbites_drone"] = "SmartAbilities",
        ["smart_arbites_grenade"] = "SmartAbilities",
        ["smart_arbites_mine"] = "SmartAbilities",
        ["smart_chordclaw"] = "SmartAbilities",
        ["smart_force_field"] = "SmartAbilities",
        ["smart_arc_grenade"] = "SmartAbilities",
        ["smart_veteran_f"] = "SmartAbilities",
        ["smart_veteran_g"] = "SmartAbilities",
        ["smart_zealot_f"] = "SmartAbilities",
        ["smart_zealot_g"] = "SmartAbilities",
        ["smart_psyker_f"] = "SmartAbilities",
        ["smart_psyker_g"] = "SmartAbilities",
        ["smart_ogryn_f"] = "SmartAbilities",
        ["smart_ogryn_g"] = "SmartAbilities",
        ["smart_broker_f"] = "SmartAbilities",
        ["smart_broker_g"] = "SmartAbilities",
        ["auto_med_stimm"] = "SmartSupport",
        ["reload_sprint_guard"] = "SmartSupport",
        ["smart_auto_deploy_crates"] = "SmartSupport",
        ["smart_rare_stimms"] = "SmartSupport",
    }
    _smart_feature_cache = {}
    function _smart_feature(name)
        local m = _smart_feature_cache[name]
        if m == nil then
            local ok, found = pcall(get_mod, name)
            if not ok or not found then return nil end
            m = found
            _smart_feature_cache[name] = m
        end
        return m
    end
    function mod._smart_feature_enabled(name)
        local feature = _smart_feature(name)
        return feature ~= nil and type(feature.is_enabled) == "function"
            and feature:is_enabled() == true
    end
    function mod._smart_setting_get(key)
        local owner = _smart_owners[key] or "SmartDefense"
        local feature = _smart_feature(owner)
        if not feature then return nil end
        -- For a disabled feature, force off only its primary activation controls.
        -- All other numeric/profile data remain readable for lossless reactivation.
        if not mod._smart_feature_enabled(owner) and
            ((owner == "SmartMelee" and (key == "smart_melee_trigger23" or key == "smart_melee_lmb_combo" or key == "smart_melee_aggressive_v49"
                or key == "smart_melee_shivs_auto_throw")) or
             (owner == "SmartAbilities" and (key == "smart_abilities_enabled" or key == "auto_voltaic")) or
             (owner == "SmartSupport" and (key == "auto_med_stimm" or key == "reload_sprint_guard"
                or key == "smart_auto_deploy_crates" or key == "smart_rare_stimms")) or
             (owner == "SmartDefense" and _smart_owners[key] == "SmartDefense" and
                type(feature.get) == "function" and type(feature:get(key)) == "boolean")) then
            return false
        end
        return feature:get(key)
    end
    function mod._smart_setting_set(key, value)
        local owner = _smart_owners[key] or "SmartDefense"
        local feature = _smart_feature(owner)
        if feature then feature:set(key, value) end
    end
    function mod._smart_feature_disabled(name)
        -- Drop pending *synthetic* requests. Never overwrite native input or game state.
        if name == "SmartDefense" then
            mod._auto_block_required = false
            mod._auto_block_active = false
            mod._block_hold_until = 0
            mod._parry_request = false
            mod._dodge_request = false
            mod._slide_request = false
            if _cancel_ranged_push25 then
                _cancel_ranged_push25(_now())
            else
                mod._ranged_push_request,mod._ranged_push_unit,mod._ranged_push_context25=false,nil,nil
            end
            mod._auto_push_request = false
            mod._pending_push = nil
            mod._dodge_move_override = nil
            mod._dodge_force_move = false
            mod._input_veto_until = 0
            mod._v47_hard_veto_deadlines={};mod._v47_hard_veto_until=0;mod._v47_other_veto_until=0
            mod._v47_block_veto134=0;mod._v47_pending_veto134=0;mod._v47_independent_veto134=0
            mod._voltaic_request = false
            mod._doctrine_request = false
            mod._doctrine_stop_request = false
        elseif name == "SmartMelee" then
            if mod._melee_trigger23 then mod._melee_trigger23:reset("feature-disabled") end
            mod._smart_melee_rmb_mode = false
            mod._smart_melee_plan = nil
            mod._smart_melee_plan_signature = nil
            if mod._sms and mod._sms.cancel_special_post135 then mod._sms.cancel_special_post135("context-reset",false)
            else mod._smart_melee_special_post=nil end
            mod._smart_melee_special_hold_until = 0
            mod._smart_melee_special_hold_action = nil
            mod._smart_melee_target_unit = nil
            if mod._shivs_cancel then mod._shivs_cancel("SmartMelee-disabled", false, _now()) end
            mod._smart_melee_aim_action = nil
            mod._smart_melee_aim_max_distance = nil
            mod._smart_melee_manual_guard_latch = false
            mod._smart_melee_force_normal_attack = false
            mod._smart_melee_force_normal_template = nil
        elseif name == "SmartAbilities" then
            if mod._sa_context_lost then mod._sa_context_lost() end
        elseif name == "SmartSupport" then
            -- Existing committed consumable transactions are finished/cancelled by their
            -- unchanged transaction machines. Disabling forbids only *new* transactions.
            mod._v44_reload_sprint_resume_pending = false
            mod._v44_doctrine_reload_pending = false
            mod._v44_doctrine_reload_until = 0
        end
    end

end
