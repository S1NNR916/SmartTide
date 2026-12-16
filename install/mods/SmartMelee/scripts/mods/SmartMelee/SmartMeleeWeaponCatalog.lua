-- Responsibility: Weapon mechanisms, range queries, action descriptors and native special classification
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function _melee_action_direct_damage(action)
        if type(action) ~= "table" or action.kind == "push" then return false end
        if action.damage_profile ~= nil or action.damage_profiles ~= nil then return true end
        if action.sweeps ~= nil and (action.damage_window_start ~= nil or action.damage_window_end ~= nil) then return true end
        return action.kind == "sweep" and (action.damage_window_start ~= nil or action.sweeps ~= nil)
    end

    function _melee_block_source(ws, now)
        if not ws or not ws.melee or not _is_block_action_name(ws.action_name) then return nil end
        local t = tonumber(now) or _now()
        local physical = mod._physical_rmb_held == true
            and t - (tonumber(mod._physical_rmb_t) or -100) <= CFG.MELEE_COUNTER_BLOCK_INPUT_TTL
        if physical then return "manual" end
        if mod._auto_block_required == true and t < (mod._block_hold_until or 0) then return "smart" end
        return nil
    end

    function _melee_counter_profile(ws, now)
        local timing = _push_timing(ws)
        if not timing or not timing.settings then return nil end
        local actions = ws and ws.template and ws.template.actions or nil
        if type(actions) ~= "table" then return nil end

        local profile = {
            mode = "push_only",
            timing = timing,
            push_action = timing.action_name,
            action_name = nil,
            settings = nil,
            follow_wait = 0,
            reblock_wait = 0,
            follow_kind = nil,
            aim_max_distance = math.max(0.5, tonumber(timing.settings.range) or tonumber(timing.settings.push_radius)
                or tonumber(timing.radius) or CFG.PUSH_DEFAULT_RADIUS) + CFG.MELEE_COUNTER_AIM_EXTRA_RANGE,
        }

        local entry = _chain_entry(timing.settings, "push_follow_up")
        local follow = entry and entry.action_name and actions[entry.action_name] or nil
        if not entry or type(follow) ~= "table" or not _melee_action_direct_damage(follow) then
            return profile
        end
        -- NEXT16: without source-evidenced push+follow+reblock, the
        -- only admissible autonomous action is the original push.
        if mod._sms.native16 then
            local proven=mod._sms.native16.push_follow(ws.template,
                timing.action_name,entry.action_name)
            if proven~=true then return profile end
        end

        -- A counter is accepted only when the direct damaging follow-up exposes a native route
        -- back to block. This is what lets SMART-origin counters be bounded instead of turning
        -- into a permanent offensive state.
        local block_entry = _chain_entry_named(follow, "block", "action_block") or _chain_entry(follow, "block")
        if not block_entry then return profile end

        local scale = tonumber(ws.time_scale) or 1
        if scale <= 0 then scale = 1 end
        profile.mode = "push_attack"
        profile.entry = entry
        profile.action_name = entry.action_name
        profile.settings = follow
        profile.follow_kind = follow.kind
        profile.follow_wait = (tonumber(entry.chain_time) or 0) / scale
        profile.reblock_wait = (tonumber(block_entry.chain_time) or 0) / scale
        local attack_reach = tonumber(follow.range) or tonumber(follow.max_range) or tonumber(follow.reach)
            or tonumber(follow.attack_range) or tonumber(timing.radius) or CFG.PUSH_DEFAULT_RADIUS
        profile.aim_max_distance = math.max(0.5, attack_reach) + CFG.MELEE_COUNTER_AIM_EXTRA_RANGE
        return profile
    end

    -- -------------------------------------------------------------------------
    -- V4.5.30 RMB Smart Melee breakpoint-aware low-GC runtime look-ahead solver
    -- -------------------------------------------------------------------------
    -- Darktide has no separate "combo animation" system.  A melee sequence is the path created
    -- by choosing Light/Heavy (and sometimes weapon-special/push/reset) at each legal chain node.
    -- The live `allowed_chain_actions` graph is therefore the authority.  This solver evaluates
    -- whole short paths, executes only their FIRST real input, then replans from the actual state.

    mod._sms = mod._sms or {}
    -- Four independently named, read-only SmartMelee mechanism modules.
    -- They are owned/executed by SmartCombatCore, never install input hooks.
    mod._sms.weapon_exceptions = mod:io_dofile(
        "SmartMelee/scripts/mods/SmartMelee/SmartMeleeWeaponExceptions")
    mod._sms.action_timing = mod:io_dofile(
        "SmartMelee/scripts/mods/SmartMelee/SmartMeleeActionTiming")
    mod._sms.native16 = mod:io_dofile(
        "SmartMelee/scripts/mods/SmartMelee/SmartMeleeNativeCoverage")
    assert(type(mod._sms.native16)=="table" and mod._sms.native16.VERSION=="NEXT16",
        "NEXT16 native coverage contract unavailable")
    mod._sms.action_timing.coverage16=mod._sms.native16
    mod._sms.action_timing.clock21=mod.smart_time
    mod._sms.action_timing.input_context21=function() return _local_player_ctx_raw() end
    mod._sms.charge_and_buffs = mod:io_dofile(
        "SmartMelee/scripts/mods/SmartMelee/SmartMeleeChargeAndBuffs")
    mod._sms.swing_telemetry = mod:io_dofile(
        "SmartMelee/scripts/mods/SmartMelee/SmartMeleeSwingTelemetry")
    for _, m in ipairs({"weapon_exceptions", "action_timing", "charge_and_buffs", "swing_telemetry"}) do
        assert(type(mod._sms[m]) == "table", "SmartMelee missing mechanism " .. m)
    end
    local Reach20 = mod:io_dofile("SmartMelee/scripts/mods/SmartMelee/SmartMeleeReach")
    local ok_sweep20, sweep20 = pcall(require,"scripts/settings/equipment/action_sweep_settings")
    mod._sms.reach20 = Reach20.new(function(path) return dofile(path) end,
        ok_sweep20 and sweep20 or nil,_now)
    mod._sms.feature_cache = mod._sms.feature_cache or setmetatable({}, { __mode = "k" })
    mod._sms.special_cap_cache = mod._sms.special_cap_cache or setmetatable({}, { __mode = "k" })
    mod._sms.special_effect_cache = mod._sms.special_effect_cache or setmetatable({}, { __mode = "k" })
    mod._sms.weapon_diag_cache = mod._sms.weapon_diag_cache or setmetatable({}, { __mode = "k" })

    function mod._sms.action_reach(action)
        if type(action) ~= "table" then return CFG.SMART_MELEE_RMB_BASE_REACH end
        local absolute = math.max(
            tonumber(action.range) or 0,
            tonumber(action.max_range) or 0,
            tonumber(action.reach) or 0,
            tonumber(action.attack_range) or 0,
            tonumber(action.push_radius) or 0
        )
        local range_mod = tonumber(action.range_mod)
        if range_mod and range_mod > 0 then
            absolute = math.max(absolute, CFG.SMART_MELEE_RMB_BASE_REACH * range_mod)
        end
        if absolute <= 0 then absolute = CFG.SMART_MELEE_RMB_BASE_REACH end
        return math.min(8.0, math.max(1.5, absolute))
    end

    function mod._sms.engage_distance(action)
        return math.min(CFG.SMART_MELEE_RMB_MAX_AIM_RANGE,
            mod._sms.action_reach(action) + CFG.SMART_MELEE_RMB_ATTACK_REACH_PAD)
    end

    function mod._sms.aim_distance(action)
        return math.min(CFG.SMART_MELEE_RMB_MAX_AIM_RANGE,
            mod._sms.action_reach(action) + CFG.SMART_MELEE_RMB_AIM_EXTRA_RANGE)
    end

    -- NEXT22: one source-legal L/H frontier for acquisition. This is not an
    -- ActionHandler admission or an input lease. Normalized native roots have
    -- at most four normal branches in the supplied 120-template source set.
    -- Unknown wider runtime roots remain unavailable rather than losing Heavy
    -- by truncating the first two edges. No native damage call is made here.
    function mod._sms.legal_root_probe_next22(ws,ctx,now)
        local actions=ws and ws.template and ws.template.actions
        local timing=mod._sms.action_timing
        local edges_fn=mod._sms.decision_edges_readonly146 or mod._sms.decision_edges
        if not ws or not ws.melee or ws.slot~='slot_primary' or type(actions)~='table'
            or not timing or not edges_fn or not mod._sms.reach20 then return nil,'native-root-unavailable' end
        local root=ws.action_name
        if not root or not actions[root] then root=actions.action_wield and 'action_wield' or nil end
        if not root then return nil,'native-root-unavailable' end
        local fixed=timing.fixed_time(ws,now)
        local elapsed=timing.native_elapsed21 and timing.native_elapsed21(ws,now)
        -- ActionHandler's idle sentinel has no elapsed action duration. It
        -- is valid only for the exact idle component and a known fixed clock;
        -- the native root probe still resolves the real input hierarchy.
        local idle=mod._sms.initial_native_root140 and mod._sms.initial_native_root140(ws)
            and type(fixed)=='number' and fixed==fixed
            and fixed>-math.huge and fixed<math.huge
        if ws.action~=nil and elapsed==nil and not idle then return nil,'native-clock-unavailable' end
        local scale=tonumber(ws.time_scale) or 1
        if scale~=scale or scale<=0 or scale==math.huge then return nil,'native-time-scale-invalid' end
        local graph=timing.native_root_edges146 and timing.native_root_edges146(actions,root,ws,ctx,fixed,edges_fn)
            or edges_fn(actions,root)
        local result={actions={},root=root,max_reach=0,source_action=ws.action_name,
            source_start_t=ws.action_start_t,source_context_id=ws.action_context_id146}
        local clock_ctx={root_action=root,root_elapsed=(elapsed or 0)*scale,time_scale27=scale}
        local by_action={}
        local overflow=false
        local function collect(normal_only)
          for i=1,#graph do
            local edge=graph[i]
            local action=actions[edge.action_name]
            local normal=not edge._sms_special_lane and (edge.kind=='light' or edge.kind=='heavy')
            if (not normal_only or normal) and type(action)=='table' and action.kind=='sweep' then
                local key=edge.chain_key or (edge.kind=='heavy' and 'heavy_attack' or 'light_attack')
                local parser
                if edge.kind=='light' or edge.kind=='heavy' then
                    parser=timing.native_attack_protocol146(ws.template,key,ctx)==true
                elseif not normal_only and mod._sms.native16 then
                    local settings=timing.observed_input_settings21 and timing.observed_input_settings21(ws.template,key,ctx)
                    parser=mod._sms.native16.inspect(ws.template,key,nil,settings)~=nil
                end
                if parser and edge.start_action then
                    parser=timing.native_attack_protocol146(ws.template,edge.start_chain_key or 'start_attack',ctx)==true
                end
                local start=edge.start_action and actions[edge.start_action]
                local allowed=not timing.native_condition146 or
                    (timing.native_condition146(ws,ctx,action,fixed)~=false
                        and (not start or timing.native_condition146(ws,ctx,start,fixed)~=false))
                if parser and allowed then
                    local reach=mod._sms.reach20:action(action,ws.template)
                    local cost=mod._sms.edge_time(edge,action,clock_ctx,0)
                    if type(reach)=='number' and reach==reach and reach>0 and reach<math.huge
                        and type(cost)=='number' and cost==cost and cost>=0 and cost<math.huge then
                        -- Several native input paths can reach the same
                        -- sweep. Keep its cheapest legal lane without using
                        -- a second slot in the bounded geometry frontier.
                        local id=tostring(edge.kind)..":"..edge.action_name
                        local index=by_action[id]
                        local previous=index and result.actions[index]
                        if not index then
                            if #result.actions>=4 then overflow=true;return end
                            index=#result.actions+1
                            by_action[id]=index
                        end
                        if not previous or cost<previous.remaining then
                            local candidate={action=action,action_name=edge.action_name,
                                kind=edge.kind,edge=edge,reach=reach,remaining=cost,parser_key=key,
                                continuation_only22=not normal}
                            result.actions[index]=candidate
                            result.max_reach=math.max(result.max_reach,reach)
                            if not result.first or cost<result.first.remaining then result.first=candidate end
                        end
                    end
                end
            end
          end
        end
        collect(true)
        if overflow then return nil,'unsupported-native-root-width' end
        -- Preserve source-backed Special/push/powered continuations when the
        -- current root has no normal lane. This is a sensor envelope only:
        -- the existing resource policy, route parser and input owner still
        -- decide whether any such action can be planned or executed.
        if not result.first then collect(false) end
        if overflow then return nil,'unsupported-native-root-width' end
        if not result.first then return nil,'no-source-legal-native-sweep' end
        return result
    end

    function mod._sms.status(now,ws,ctx)
        local ok, sa = pcall(get_mod, "SmartAiming")
        if not ok or not sa or (sa.is_enabled and not sa:is_enabled()) then return nil, "unavailable" end
        -- Older fixtures/compatible Aiming versions retain their status API.
        -- When the typed frontier API exists, a rejected/stale frontier must
        -- never fall back to the unbound legacy reticle target.
        if type(sa.smartmelee_candidates_next22)=='function'
            and type(mod._sms.primary_target_next22)=='function' then
            ctx=ctx or (type(_local_player_ctx_raw)=='function' and _local_player_ctx_raw())
            if ctx and ctx.unit and not ctx.player and type(_local_player_ctx_raw)=='function' then
                local local_ctx=_local_player_ctx_raw()
                if local_ctx and local_ctx.unit==ctx.unit then ctx=local_ctx end
            end
            ws=ws or (ctx and type(_weapon_state)=='function' and _weapon_state(ctx))
            if ws and ctx and ctx.unit then
                local valid,snapshot,reason=pcall(sa.smartmelee_candidates_next22,now,ws,ctx.unit)
                if not valid or not snapshot then return nil,reason or 'no-current-candidate-frontier' end
                return mod._sms.primary_target_next22(snapshot,ws,ctx,now,sa)
            end
            return nil,'native-context-unavailable'
        end
        local provider = sa.smartdefense_melee_target_status
        if type(provider) ~= "function" then return nil, "unavailable" end
        local ok_s, status = pcall(provider, now)
        if not ok_s or type(status) ~= "table" then return nil, "no-target" end
        local t = tonumber(status.t)
        local observed_age=t and (tonumber(now) or _now())-t
        if not observed_age or observed_age~=observed_age or observed_age<0
            or observed_age>CFG.SMART_MELEE_RMB_AIM_STATUS_TTL then return nil,"stale" end
        if status.unit ~= nil and not HEALTH_ALIVE[status.unit] then return nil, "dead" end
        return status, nil
    end

    function mod._sms.chain_entries(settings, key)
        local out = {}
        local allowed = settings and settings.allowed_chain_actions
        local value = allowed and allowed[key]
        if type(value) ~= "table" then return out end
        if value.action_name then
            out[1] = value
            return out
        end
        for i = 1, #value do
            local entry = value[i]
            if type(entry) == "table" and type(entry.action_name) == "string" then
                out[#out + 1] = entry
            end
        end
        return out
    end

    function mod._sms.numeric_mean(value, depth, seen)
        local tv = type(value)
        if tv == "number" then return value, 1 end
        if tv ~= "table" or (depth or 0) > 4 then return 0, 0 end
        seen = seen or {}
        if seen[value] then return 0, 0 end
        seen[value] = true
        local total, count = 0, 0
        for _, v in pairs(value) do
            local n, c = mod._sms.numeric_mean(v, (depth or 0) + 1, seen)
            total, count = total + n, count + c
        end
        seen[value] = nil
        return total, count
    end

    function mod._sms.mean(value)
        local total, count = mod._sms.numeric_mean(value, 0, {})
        return count > 0 and total / count or 0
    end

    function mod._sms.profile_features(profile, armor_type)
        if type(profile) ~= "table" then
            return { attack = 0, impact = 0, cleave_attack = 0, cleave_impact = 0, armor = 0, stagger = 0 }
        end
        -- Primary victim only. DamageProfile.target_settings picks the
        -- default when index 1 is absent. Armor falls back per armor key.
        local targets = profile.targets
        local first = targets and (targets[1] or targets.default_target) or {}
        local pd = first.power_distribution or profile.power_distribution or {}
        local cd = profile.cleave_distribution or {}
        local adm = profile.armor_damage_modifier or profile.armor_damage_modifier_melee or {}
        local attack_armor = adm.attack
        local override = first.armor_damage_modifier and first.armor_damage_modifier.attack
        local armor_value = armor_type and override and override[armor_type]
        if armor_value == nil and armor_type ~= nil and type(attack_armor) == "table" then
            armor_value = attack_armor[armor_type]
        elseif armor_type == nil and override then
            attack_armor = override
        end
        local armor_score = armor_value ~= nil and mod._sms.mean(armor_value) or mod._sms.mean(attack_armor)
        -- DamageProfile treats an absent armor modifier as neutral rather than zero damage.
        if armor_score <= 0 and attack_armor == nil then armor_score = 1 end
        local stagger = 0
        if profile.stagger_override == "heavy" then stagger = stagger + 2
        elseif profile.stagger_override == "medium" then stagger = stagger + 1
        elseif profile.stagger_override ~= nil then stagger = stagger + 0.4 end
        if profile.stagger_category == "melee" then stagger = stagger + 0.5
        elseif profile.stagger_category == "explosion" then stagger = stagger + 1.8 end
        return {
            attack = mod._sms.mean(pd.attack),
            impact = mod._sms.mean(pd.impact),
            -- This is only the relative cleave prior. The contact model
            -- saturates at 10. Native math.huge means unlimited victims,
            -- never infinite utility or zero secondary contact probability.
            cleave_attack = math.min(mod._sms.mean(cd.attack), 10),
            cleave_impact = math.min(mod._sms.mean(cd.impact), 10),
            armor = armor_score,
            stagger = stagger,
        }
    end

    function mod._sms._contains_any(text, words)
        text = string.lower(tostring(text or ""))
        for i = 1, #words do
            if string.find(text, words[i], 1, true) then return true end
        end
        return false
    end

    function mod._sms.action_descriptor(action, action_name)
        if type(action) ~= "table" then return string.lower(tostring(action_name or "")) end
        return string.lower(table.concat({
            tostring(action_name or ""), tostring(action.kind or ""), tostring(action.damage_type or ""),
            tostring(action.anim_event or ""), tostring(action.anim_event_3p or ""),
            tostring(action.start_input or ""), tostring(action.stop_input or ""),
        }, "|"))
    end

    -- Some post-1.12 melee templates keep their powered/revved profile in a named action field
    -- instead of exposing it as the second return value from Action.damage_template().  Inspect
    -- only damage-profile fields whose key explicitly describes an active/special state; this is
    -- data-driven and does not depend on a weapon-name allowlist.
    function mod._sms.named_special_profile(action)
        if type(action) ~= "table" then return nil end
        local preferred = {
            "damage_profile_special_active", "damage_profile_special", "damage_profile_powered",
            "damage_profile_energised", "damage_profile_energized", "damage_profile_charged",
            "damage_profile_revved", "damage_profile_active",
        }
        for i = 1, #preferred do
            local value = action[preferred[i]]
            if type(value) == "table" then return value end
        end
        for key, value in pairs(action) do
            if type(value) == "table" then
                local k = string.lower(tostring(key))
                if string.find(k, "damage_profile", 1, true)
                    and mod._sms._contains_any(k, { "special", "active", "power", "energi", "charg", "rev" }) then
                    return value
                end
            end
        end
        return nil
    end

    function mod._sms.control_only_special(edge, action, features)
        if not edge or (edge.kind ~= "special" and edge.kind ~= "special_hold") then return false end
        if not features or features.direct ~= true then return false end
        local desc = mod._sms.action_descriptor(action, edge.action_name)
        return mod._sms._contains_any(desc, {
            "punch", "bash", "weapon_butt", "butt", "kick", "shove", "smack", "uppercut",
        })
    end

    function mod._sms.has_attack_continuation(action)
        local allowed = type(action) == "table" and action.allowed_chain_actions or nil
        if type(allowed) ~= "table" then return false end
        return allowed.start_attack ~= nil or allowed.light_attack ~= nil or allowed.heavy_attack ~= nil
            or allowed.push_follow_up ~= nil
    end

    function mod._sms.action_special_effect_score(action)
        if type(action) ~= "table" then return 0 end
        local score = 0
        if mod._sms.named_special_profile(action) ~= nil then score = score + 1.5 end
        if action.damage_type_special_active ~= nil and action.damage_type_special_active ~= action.damage_type then
            score = score + 2.0
        end
        if action.trigger_chain_while_special_active_only == true then score = score + 1.5 end
        if action.weapon_chain_lightning_template ~= nil then score = score + 2.0 end
        if action.chain_damage_settings ~= nil then score = score + 2.5 end
        if action.activate_special_on_required_ammo == true then score = score + 1.0 end
        if action.activate_special_during_sweep == true then score = score + 2.25 end
        if action.activate_special_during_windup == true then score = score + 1.75 end
        local semantic_hits = 0
        for key, value in pairs(action) do
            local k = string.lower(tostring(key))
            if value ~= nil and string.find(k, "special_active", 1, true) then semantic_hits = semantic_hits + 1 end
        end
        score = score + math.min(1.5, semantic_hits * 0.25)
        return math.min(10.0, score)
    end

    function mod._sms.weapon_special_effect_score(actions)
        local cached = mod._sms.special_effect_cache[actions]
        if cached ~= nil then return cached end
        local best, count = 0, 0
        for _, action in pairs(actions or {}) do
            local score = mod._sms.action_special_effect_score(action)
            if score > 0 then
                best = math.max(best, score)
                count = count + 1
            end
        end
        local total = math.min(12.0, best + math.min(2.0, math.max(0, count - 1) * 0.20))
        mod._sms.special_effect_cache[actions] = total
        return total
    end

    function mod._sms.is_transonic_mode_template(ctx)
        local name = string.lower(tostring(ctx and ctx.template_name or ""))
        return string.find(name, "transonic_sword_transonic_knife", 1, true) ~= nil
    end

    function mod._sms.is_arc_maul_template(ctx)
        local name = string.lower(tostring(ctx and ctx.template_name or ""))
        return string.find(name, "powermaul_p3", 1, true) ~= nil
            or string.find(name, "arc_maul", 1, true) ~= nil
    end

    function mod._sms.is_mechanicus_power_sword_template(ctx)
        local name = string.lower(tostring(ctx and ctx.template_name or ""))
        return string.find(name, "powersword_p3", 1, true) ~= nil
    end

    function mod._sms.is_shock_maul_p1_template(ctx)
        local name = string.lower(tostring(ctx and ctx.template_name or ""))
        return string.find(name, "powermaul_p1", 1, true) ~= nil
    end

    function mod._sms.is_shock_maul_p2_template(ctx)
        local name = string.lower(tostring(ctx and ctx.template_name or ""))
        return string.find(name, "powermaul_p2", 1, true) ~= nil
    end

    function mod._sms.is_shock_maul_template(ctx)
        local name = string.lower(tostring(ctx and ctx.template_name or ""))
        return mod._sms.is_shock_maul_p1_template(ctx)
            or mod._sms.is_shock_maul_p2_template(ctx)
            or string.find(name, "shockmaul", 1, true) ~= nil
            or string.find(name, "shock_maul", 1, true) ~= nil
    end

end
