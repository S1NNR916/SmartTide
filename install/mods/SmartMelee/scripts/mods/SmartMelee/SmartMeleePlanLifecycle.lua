-- Responsibility: Planning cache, state invalidation, plan status and native reach checks
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 11 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    local lifecycle_finite146 = mod._sms._lifecycle_finite146
    -- A cached single-target score cannot remain valid after a second target
    -- is wounded, killed, or leaves the known native scene. This is a bounded
    -- O(2) recheck using the already selected secondary units, not a new
    -- 360-degree scan, physics raycast, or separate input owner.
    function mod._sms.cached_scene_valid_next15(plan)
        local ctx=type(plan)=='table' and plan.context or nil
        local targets=type(ctx)=='table' and ctx.targets or nil
        if type(targets)~='table' then return true end
        for i=2,math.min(3,#targets) do
            local t=targets[i]
            if type(t)=='table' and t.unit~=nil and t.visible~=false then
                if type(HEALTH_ALIVE)=='table' and HEALTH_ALIVE[t.unit]==false then return false end
                local previous=tonumber(t.hp)
                if previous and previous>0 and previous<math.huge then
                    local ok,current=pcall(mod._sms.target_health,t.unit)
                    current=ok and tonumber(current) or nil
                    if not current or current~=current or current<=0 or current==math.huge
                        or current~=previous then return false end
                end
            end
        end
        return true
    end

    function mod._sms.update_plan(ws, status, now)
        -- Count the preparation of this decision against the same deadline.
        -- Cache hits still perform required revalidation and settlement; they
        -- do not allocate a search budget or start another search.
        local cpu45=mod.smart_time and mod.smart_time.cpu_clock and mod.smart_time.cpu_clock() or (os and os.clock)
        local started45=cpu45 and cpu45()
        now = tonumber(now) or _now()
        local special_active = ws and ws.slot_component and ws.slot_component.special_active == true or false
        local special_state = mod._sms.runtime_special_state(ws)
        local template_name = tostring(ws and (ws.template_name or (ws.template and (ws.template.name or ws.template.weapon_template))) or "")
        local actions = ws and ws.template and ws.template.actions or {}
        local ctx_probe = { template_name = template_name }
        if template_name ~= "" and template_name ~= mod._smart_melee_weapon_diag_template then
            mod._smart_melee_weapon_diag_template = template_name
            mod._sms.audit_melee_catalog_once()
            local d = mod._sms.weapon_special_edge_summary(actions)
            local nodes, direct, shaped = 0, 0, 0
            for name, action in pairs(actions) do
                if type(action) == "table" then
                    nodes = nodes + 1
                    if _melee_action_direct_damage(action) then
                        direct = direct + 1
                        if SmartMeleeDecisionEngine.trajectory(action, name) ~= "unknown" then
                            shaped = shaped + 1
                        end
                    end
                end
            end
            mod:info("SMARTMELEE MK runtime_template=%s nodes=%d damage_actions=%d direction_hints=%d coverage_actions=%d/%d live_template=true (technical ID is not UI Mk number)",
                template_name, nodes, direct, shaped, shaped, direct)
            mod:info("SMARTMELEE WEAPON template=%s special_edges=%d direct_specials=%d special_lanes=%d shock_hint=%s",
                template_name, tonumber(d.special_edges) or 0, tonumber(d.direct_specials) or 0,
                tonumber(d.special_lanes) or 0, tostring(d.shock_hint == true))
        end
        local transonic = mod._sms.is_transonic_mode_template(ctx_probe)
        local moveset, moveset_count, moveset_entries = mod._sms.runtime_moveset_signature(ws)
        -- HOTFIX138: be resilient to missing/delayed Shock Maul post helper.
        -- _08 normally registers this first, but replay/mock contexts may not.
        local shock_pending137 = type(mod._sms.shock_direct_post137)=="function"
            and mod._sms.shock_direct_post137(ws, now) or false
        local suppress_special = mod._sms.special_post_policy(ws, now) or shock_pending137
        -- The Transonic graph signature lists both slot-guarded movesets;
        -- the live slot bit is the actual mode.
        local stance_state = transonic and (tostring(moveset)..'|'..tostring(special_active)) or tostring(special_active)
        local observed_hp=status and status.unit and tonumber(mod._sms.target_health(status.unit)) or nil
        local hp_cache_key=observed_hp and observed_hp==observed_hp and observed_hp>=0
            and observed_hp<math.huge and observed_hp or nil
        -- Mortis only supplies a freshness/revision witness. Native damage
        -- already reads effective buffs, so this must never apply a multiplier.
        -- A changed/expired witness invalidates the existing bounded plan cache.
        local mortis_revision30='-'
        local mortis30=type(get_mod)=='function' and get_mod('SmartMortis')
        if mortis30 and type(mortis30.mortis_revision30)=='function' then
            local player30=_local_player_ctx_raw()
            local ok30,value30=pcall(mortis30.mortis_revision30,player30 and player30.unit,now)
            if ok30 and type(value30)=='number' and value30==value30
                and value30>=0 and value30<math.huge then mortis_revision30=value30 end
        end
        local defense=mod._sms.planning_defense142(now)
        local defense_key='-'
        if defense then
            -- Absolute impact is stable across fixed ticks with the same
            -- forecast. Sub-millisecond rounding only removes float noise.
            local impact=defense.imminent_tti and math.floor((now+defense.imminent_tti)*1000+.5)
            defense_key=table.concat({
                tostring(impact),tostring(defense.incoming_unit),
                tostring(defense.incoming_fresh),tostring(defense.incoming_horde),
                tostring(defense.incoming_proven),tostring(defense.other_urgent141),
                tostring(defense.incoming_timing_confidence),tostring(defense.incoming_timing_source),
                tostring(defense.defense_state146),tostring(defense.defense_request_id146),
                tostring(defense.defense_selected146),tostring(defense.defense_requested146),
                tostring(defense.defense_native_started146),tostring(defense.defense_provenance_verified146),
                tostring(defense.defense_witness_weapon146),tostring(defense.defense_plan_weapon146),
                tostring(defense.defense_plan_response_time146),tostring(defense.defense_evidence146),
            },'/')
        end
        local speed_key,speed_handler,speed_remaining
        if mod._sms.native_melee_timing18 then speed_key,speed_handler,speed_remaining=mod._sms.native_melee_timing18() end
        local state_key = table.concat({
            -- HOTFIX135: the same action name may belong to a DIFFERENT Mk.
            -- Never reuse a cached plan across weapon templates.
            tostring(template_name),
            tostring(ws and ws.template or '-'),
            tostring(ws and ws.slot or '-'),
            tostring(ws and ws.action_name or "-"),
            tostring(ws and ws.action_context_id146 or '-'),
            tostring(ws and ws.action_start_t or '-'),
            tostring(ws and ws.clock_generation or '-'),
            tostring(ws and ws.action_simulation_generation or '-'),
            tostring(ws and ws.time_scale or 1),
            speed_key or '-',
            tostring(mod._intent_epoch or 0),
            tostring(mortis_revision30),
            tostring(stance_state),
            tostring(ws and ws.slot_component and ws.slot_component.special_active_start_t or '-'),
            tostring(special_state.heat_state or '-'),
            -- NEXT29: the existing graph witness also checks in-place native
            -- chain timing and downstream links. Its component identity changes
            -- on invalidation even when action names/stance remain identical.
            tostring((tonumber(moveset_count) or 0)>0 and moveset_entries or '-'),
            tostring(special_state.charges or "-"),
            tostring(special_state.required or "-"),
            tostring(status and status.unit or "-"),
            -- Low HP requires exact bucket invalidation after confirmed damage.
            -- Replan at half-meter buckets; execution still checks actual reach.
            tostring(math.floor((tonumber(status and status.distance) or 99)*2)),
            tostring(status and status.armor_type or "-"),
            tostring(status and status.hit_zone or "-"),
            tostring(status and status.reticle_hit_zone or "-"),
            -- Cache invalidation must include native action transitions and sensor certainty.
            -- A sweep planned in windup cannot be re-used in recovery just because the
            -- enemy stayed in the same half-metre range bucket.
            tostring(status and status.action or "-"),
            tostring(status and status.stage or "-"),
            tostring(status and status.reticle_checked == true),
            tostring(status and status.disabler == true),
            tostring(status and status.monster == true),
            tostring(status and status.elite == true),
            tostring(status and status.reachable == true),
            tostring(status and status.action_geometry_key22 or '-'),
            -- Reuse the existing combat-owner scan count instead of polling
            -- the world again. A new horde invalidates the old mono-target plan.
            tostring(mod._summary and mod._summary.melee_count or '-'),
            defense_key,
            tostring(suppress_special),
            tostring(mod._smart_melee_force_normal_attack == true),
        }, "|")

        if transonic then
            local diag_key = table.concat({ template_name, "moveset", tostring(moveset) }, "|")
            if diag_key ~= mod._smart_melee_special_diag_key then
                mod._smart_melee_special_diag_key = diag_key
                mod:info("SMARTMELEE STANCE template=%s graph=%s runtime_special_active=%s",
                    template_name, tostring(moveset), tostring(special_active))
            end
        else
            local diag_key = table.concat({ template_name, tostring(special_active),
                tostring(special_state.required or "-"), tostring(special_state.ready) }, "|")
            if diag_key ~= mod._smart_melee_special_diag_key then
                mod._smart_melee_special_diag_key = diag_key
                local effect = ws and ws.template and mod._sms.weapon_special_effect_score(ws.template.actions or {}) or 0
                if effect > 0 or special_state.charge_gated then
                    mod:info("SMARTMELEE SPECIAL state template=%s active=%s charges=%s required=%s max=%s ready=%s effect=%.2f",
                        template_name, tostring(special_active), tostring(special_state.charges or "-"),
                        tostring(special_state.required or "-"), tostring(special_state.max_charges or "-"),
                        tostring(special_state.ready), tonumber(effect) or 0)
                end
            end
        end

        if mod._smart_melee_plan_cache_key == state_key
            and mod._smart_melee_plan_hp50 == hp_cache_key
            and mod._smart_melee_plan_cache_ready135 == true
            and now >= (tonumber(mod._smart_melee_plan_cached_at135) or now)
            and now < (tonumber(mod._smart_melee_plan_next_t) or 0)
            and mod._sms.cached_scene_valid_next15(mod._smart_melee_plan) then
            mod._smart_melee_plan_cache_hits135=(mod._smart_melee_plan_cache_hits135 or 0)+1
            if not mod._smart_melee_plan then
                mod._smart_melee_plan_cache_negative_hits142=(mod._smart_melee_plan_cache_negative_hits142 or 0)+1
            end
            if status and status.source_generation22 and mod._smart_melee_plan then
                status.plan_generation22=mod._smart_melee_plan.plan_generation22
                if mod._sms.bind_primary_action_next22 then
                    mod._sms.bind_primary_action_next22(status,ws,_local_player_ctx_raw(),now,
                        mod._smart_melee_plan.aim_action,mod._smart_melee_plan.aim_action_name,status.plan_generation22)
                end
                if mod._smart_melee_plan.context then mod._smart_melee_plan.context.status=status end
            end
            return mod._smart_melee_plan,mod._smart_melee_plan_reason142
        end
        -- Report preparation separately: this is required cache/native
        -- identity reconciliation, not proof of planner search CPU.
        local attempts=mod._smart_melee_attempts42 or {count=0,prep_ms=0,max_prep_ms=0}
        attempts.count=attempts.count+1
        if started45 then
            local elapsed=math.max(0,(cpu45()-started45)*1000)
            attempts.prep_ms=attempts.prep_ms+elapsed
            attempts.max_prep_ms=math.max(attempts.max_prep_ms,elapsed)
        end
        mod._smart_melee_attempts42=attempts
        local budget45=mod._sms.plan_budget45 and mod._sms.plan_budget45(started45)
        local plan,reason,deferred42 = mod._sms.build_plan(ws,status,now,suppress_special,defense or false,budget45,
            speed_handler,speed_remaining)
        if not plan then
            local counts=mod._smart_melee_plan_reasons42 or {}
            local key=deferred42 and (reason or 'OPTIONAL_EVALUATION_DEFERRED')
                or reason=='native-root-unavailable' and 'NATIVE_ROOT_UNAVAILABLE'
                or type(reason)=='string' and reason:sub(1,12)=='native-veto:' and 'NATIVE_REJECTED'
                or 'EVALUATED_NO_PLAN'
            counts[key]=(counts[key] or 0)+1
            mod._smart_melee_plan_reasons42=counts
        end
        mod._smart_melee_plan = plan
        mod._smart_melee_plan_reason142 = not plan and reason or nil
        mod._smart_melee_plan_cache_key = state_key
        mod._smart_melee_plan_hp50 = hp_cache_key
        -- Temporary optional denial is not a negative native decision.
        -- Re-evaluate only on the next existing caller opportunity; no loop.
        mod._smart_melee_plan_cache_ready135 = not deferred42
        mod._smart_melee_plan_cached_at135 = now
        mod._smart_melee_plan_next_t = now + (plan and CFG.SMART_MELEE_SOLVER_REPLAN_INTERVAL or deferred42 and 0 or .05)
        if plan then
            mod._smart_melee_plan_generation22=(mod._smart_melee_plan_generation22 or 0)+1
            plan.plan_generation22=mod._smart_melee_plan_generation22
            if status and status.source_generation22 then status.plan_generation22=plan.plan_generation22 end
            if status and status.source_generation22 and mod._sms.bind_primary_action_next22 then
                mod._sms.bind_primary_action_next22(status,ws,_local_player_ctx_raw(),now,
                    plan.aim_action,plan.aim_action_name,plan.plan_generation22)
            end
            mod._smart_melee_aim_action = plan.aim_action_name
            mod._smart_melee_aim_max_distance = plan.aim_action and mod._sms.aim_distance(plan.aim_action) or nil
            local sig = mod._sms.plan_signature(plan)
            if sig ~= mod._smart_melee_plan_signature then
                mod._smart_melee_plan_signature = sig
                local emit_diagnostic = now >= (mod._smart_melee_plan_diag_next_t or 0)
                if emit_diagnostic then
                    mod._smart_melee_plan_diag_next_t = now + 1.0
                local first = plan.first
                if plan.decision_engine then
                    local d = plan.decision_engine
                    local p = d.first_prediction or {}
                    mod:info("SMARTMELEE ENGINE version=%s template=%s first=%s path=%s expected_dps=%.1f utility=%.2f hp_damage=%.1f duration=%.2f head_p=%.2f shape=%s native=%d/%d candidates=%d targets=%d hold=%s charge=%s confidence=%s",
                        tostring(d.engine), template_name, tostring(first and first.action_name or "-"), sig,
                        tonumber(d.expected_dps) or 0, tonumber(d.utility_score) or 0,
                        tonumber(d.expected_damage) or 0, tonumber(d.estimated_duration) or 0,
                        tonumber(p.head_probability) or 0, tostring(p.shape or "unknown"),
                        tonumber(d.native_steps) or 0, tonumber(d.path_steps) or 0,
                        tonumber(d.stats and d.stats.evaluated) or 0,
                        tonumber(d.stats and d.stats.scenes) or 0,
                        tostring(first and first._sms_charge_hold or "-"),
                        tostring(first and first._sms_charge_level or "-"),
                        tostring(p.confidence or "unknown"))
                end
                -- Plan-only counterfactual telemetry. Actual native starts,
                -- contacts and damage remain separately reported by Core.
                local details=plan.decision_engine and plan.decision_engine.stats
                local families=details and details.family_comparison_next15
                if families and (families.light or families.heavy or families.special) then
                    local l,h,sp=families.light,families.heavy,families.special
                    -- R11 4: say why a Light root is absent (native windup past
                    -- its release window, or no legal NEXT22 Light geometry).
                    local light_geo='-'
                    local root_status=plan.context and plan.context.status or status
                    for _,g in pairs(root_status and root_status.action_geometry22 or {}) do
                        if g.kind=='light' and (light_geo=='-' or g.class=='A') then light_geo=tostring(g.class) end
                    end
                    if light_geo=='-' and root_status and root_status.light_turn_r11 then light_geo='B-dropped' end
                    local root_t=_sd_weapon_action_elapsed and _sd_weapon_action_elapsed(ws,now)
                    mod:info('SMARTMELEE CHOICE_NEXT15 winner=%s action=%s light_score=%s light_ttk=%s light_hit=%s heavy_score=%s heavy_ttk=%s heavy_hit=%s special_m02=%s special_score=%s special_ttk=%s debuff_credit_m02=%s evaluated=%s limit_hit=%s risk=%s root=%s@%s light_geo=%s evidence=PROJECTED_NOT_LIVE',
                        tostring(details.winner_kind_next15 or '-'),
                        tostring(first and first.action_name or '-'),
                        l and string.format('%.2f',l.score) or '-',
                        l and tostring(l.lethal_t or '-') or '-',
                        l and tostring(l.first_hit or '-') or '-',
                        h and string.format('%.2f',h.score) or '-',
                        h and tostring(h.lethal_t or '-') or '-',
                        h and tostring(h.first_hit or '-') or '-',
                        sp and tostring(sp.action) or '-',
                        sp and string.format('%.2f',sp.score) or '-',
                        sp and tostring(sp.lethal_t or '-') or '-',
                        tostring(details.debuff_credit_m02 or 0),
                        tostring(details.evaluated or '-'),
                        tostring(details.evaluation_budget_hit_next15==true),
                        tostring(plan.decision_engine.precontact_risk146 or '-'),
                        tostring(ws and ws.action_name or 'none'),
                        type(root_t)=='number' and string.format('%.2f',root_t) or '-',light_geo)
                end
                if first and first._sms_special_lane then
                    local d = first._sms_special_lane_diag or {}
                    mod:info("SMARTMELEE SPECIAL-LANE plan template=%s action=%s kind=%s score=%.2f charges=%s required=%s post=%s reserve=%s bp=%s hits=%s->%s gain=%.2f committed=%s",
                        tostring(plan.context and plan.context.template_name or ""), tostring(first.action_name or "-"),
                        tostring(first.kind or "-"), tonumber(plan.score) or 0,
                        tostring(plan.context and plan.context.special_charges or "-"),
                        tostring(plan.context and plan.context.special_charge_required or "-"),
                        tostring(d.post_charges or "-"), tostring(d.reserve or "-"),
                        tostring(d.breakpoint_gain or 0), tostring(d.normal_hits or "-"), tostring(d.special_hits or "-"),
                        tonumber(d.utility_gain) or 0, tostring(d.committed == true))
                elseif first and (first.kind == "special" or first.kind == "special_hold") then
                    local behavior = first._sms_special_behavior or "unknown"
                    mod:info("SMARTMELEE SPECIAL plan template=%s behavior=%s source=%s action=%s score=%.2f charges=%s required=%s",
                        tostring(plan.context and plan.context.template_name or ""), tostring(behavior),
                        first._sms_direct_m02 and (first._sms_idle_direct_m02 and "engine-m02-idle" or "engine-m02")
                            or "heuristic",
                        tostring(first.action_name or "-"), tonumber(plan.score) or 0,
                        tostring(plan.context and plan.context.special_charges or "-"),
                        tostring(plan.context and plan.context.special_charge_required or "-"))
                end
                if _opt("debug_logging", false) then
                    mod:info("SmartMelee plan score=%.2f special=%s cluster=%d high=%s path=%s",
                        tonumber(plan.score) or 0, tostring(plan.special_active),
                        tonumber(plan.context and plan.context.cluster) or 0,
                        tostring(plan.context and plan.context.high == true), sig)
                end
                end
            end
        end
        return plan,reason
    end

    function mod._sms.reachable_melee_finish(ws,ctx,now)
        local plan=mod._smart_melee_plan
        local status=plan and plan.context and plan.context.status
        local forecast=plan and plan.decision_engine
        local at=mod._smart_melee_plan_cached_at135
        if not (status and status.source_generation22 and status.geometry22=='A'
            and plan.first and (plan.first.kind=='light' or plan.first.kind=='heavy')
            and forecast and forecast.target_ttk_lethal and forecast.target_ttk_kill_step==1
            and forecast.first_prediction and forecast.first_prediction.exact==true
            and type(at)=='number' and now>=at and now-at<=.12
            and mod._sms.primary_context_valid_next22(status,ws,ctx,now)) then return nil end
        local hp=mod._smart_melee_plan_hp50
        local time=forecast.target_ttk
        if type(hp)=='number' and hp>0 and hp<math.huge
            and type(time)=='number' and time>0 and time<math.huge then
            return {unit=status.unit,health=hp,time=time}
        end
    end

    function mod._sms.melee_contact_value146(ws,ctx,now,target,window)
        local plan=mod._smart_melee_plan
        local status=plan and plan.context and plan.context.status
        local result=plan and plan.decision_engine
        local first=result and result.first_prediction
        local at=mod._smart_melee_plan_cached_at135
        if not (status and status.unit==target and status.source_generation22 and status.geometry22=="A"
            and plan.first and (plan.first.kind=="light" or plan.first.kind=="heavy")
            and first and first.exact and (not first.projected_target or first.projected_target==target)
            and lifecycle_finite146(at) and now>=at and now-at<=.12
            and mod._sms.primary_context_valid_next22(status,ws,ctx,now)
            and plan.context.shivs_simulation146==ws.action_simulation_generation
            and mod._sms.cached_scene_valid_next15(plan)) then return end
        local hp=mod._smart_melee_plan_hp50
        local impact=result.first_impact_t141
        if not (lifecycle_finite146(hp) and hp>0 and mod._sms.target_health(target)==hp
            and lifecycle_finite146(impact) and impact>0 and impact<=window) then return end
        local damage=first.target_damage
        local primary=damage and damage[1]
        if not lifecycle_finite146(primary) or primary<=0 then return end
        local collateral=math.max(0,(first.expected or primary)-primary)
        local control=first.control or 0
        local second=result.second_prediction146
        local second_t=result.second_impact146
        local second_damage=second and second.target_damage and second.target_damage[1]
        local continuation=second and second.exact and second.projected_target==target
            and lifecycle_finite146(second_t) and second_t>=impact and second_t<=window
            and lifecycle_finite146(second_damage) and second_damage>0
        if continuation then
            primary=primary+second_damage
            collateral=collateral+math.max(0,(second.expected or second_damage)-second_damage)
            control=math.max(control,second.control or 0)
        end
        return {health=hp,time=impact,damage=math.min(hp,primary),collateral=collateral,control=control,
            cleave=first.cleave,continuation=continuation==true,armor=status.armor_type}
    end

    -- DEV32: exact native finder -> fling shape (Force Sword push follow-up):
    -- target_finder whose conditional action_end input fling_target chains
    -- into a damage_target action. Nothing else is expanded.
    function mod._sms.fling_route_dev32(template,action)
        local actions=type(template)=='table' and template.actions
        if type(actions)~='table' or type(action)~='table' or action.kind~='target_finder' then return nil end
        local auto=action.conditional_state_to_action_input
        local on_end=auto and auto.action_end
        local link=action.allowed_chain_actions and action.allowed_chain_actions.fling_target
        local fling=link and actions[link.action_name]
        if not on_end or on_end.input_name~='fling_target' or type(fling)~='table'
            or fling.kind~='damage_target' then return nil end
        return fling,link.action_name
    end
    -- DEV32: native PrecisionTargetFinder raycasts the view forward up to
    -- precision_target.max_range and accepts a unit whose body box, widened
    -- by within_distance_to_box_x/y (0.7 / 0.2 m), meets the ray, beyond its
    -- half width and in front (dot > 0.7). Pre-admission only; after the
    -- finder starts its native target_unit_1 decides.
    function mod._sms.finder_reach_dev32(ws,action,status)
        local tpl=action and action.smart_targeting_template
        local precision=type(tpl)=='table' and tpl.precision_target
        local max_range=precision and tonumber(precision.max_range)
        if not max_range or max_range<=0 then return false,'native-targeting-template-unknown' end
        local unit=status and status.unit
        if not unit or not HEALTH_ALIVE[unit] or status.reachable~=true or status.hard_wall
            or status.structural_los=='HARD_BLOCKED' then return false,'target-blocked' end
        local ok,result,why=pcall(function()
            local pc=_local_player_ctx_raw()
            local ude=pc and ScriptUnit.has_extension(pc.unit,'unit_data_system')
            local fp=ude and ude:read_component('first_person')
            if not fp or not fp.position or not fp.rotation then return false,'view-unavailable' end
            local breed=_breed(unit)
            if not breed then return false,'breed-unknown' end
            local node=Unit.has_node(unit,'j_spine') and Unit.node(unit,'j_spine')
            local center=node and Unit.world_position(unit,node)
            if not center then return false,'target-pose-unavailable' end
            local offset=center-fp.position
            local length=Vector3.length(offset)
            if length<=0 then return false,'target-pose-unavailable' end
            local half_width=tonumber(breed.half_extent_right) or .3
            local half_height=(tonumber(Breed.height(unit,breed)) or 1.8)*.5
            local distance=length-half_width
            if distance<=half_width or distance>max_range then return false,'outside-native-precision-range' end
            local rotation=fp.rotation
            if Vector3.dot(Quaternion.forward(rotation),offset)/length<=.7 then return false,'outside-native-precision-front' end
            local x=math.abs(Vector3.dot(offset,Quaternion.right(rotation)))
            local y=math.abs(Vector3.dot(offset,Quaternion.up(rotation)))
            if x>half_width+(tonumber(precision.within_distance_to_box_x) or .7)
                or y>half_height+(tonumber(precision.within_distance_to_box_y) or .2) then
                return false,'off-native-precision-ray'
            end
            return true,'native-precision-target'
        end)
        if not ok then return false,'native-precision-error' end
        return result,why
    end

    function mod._sms.follow_reachable(ws, action_name, now)
        if not ws or type(action_name) ~= "string" then return false, "no-action" end
        local actions = ws.template and ws.template.actions
        local action = actions and actions[action_name]
        if type(action) ~= "table" then return false, "unknown-action" end
        if action.kind=='target_finder' then
            local timing=mod._sms.action_timing
            if not timing or not timing.optional_fling_peril146 then return false,'native-peril-unavailable' end
            local safe,why=timing.optional_fling_peril146(ws,_local_player_ctx_raw(),action)
            if safe~=true then return false,why end
            -- DEV32: the finder picks its target along the view ray
            -- (smart_targeting_template), never by sweep reach.
            local status,reason=mod._sms.status(now,ws)
            if reason=='unavailable' then return false,reason end
            if not status or not status.unit then return false,reason or 'no-target' end
            return mod._sms.finder_reach_dev32(ws,action,status)
        end
        local status, reason = mod._sms.status(now,ws)
        if reason == "unavailable" then return false, reason end
        if not status or not status.unit then return false, reason or "no-target" end
        if status.source_generation22 then
            local proof=status.action_geometry22 and status.action_geometry22[action_name]
            if not proof then
                local bound,why=mod._sms.bind_primary_action_next22(status,ws,_local_player_ctx_raw(),now,action,action_name)
                if not bound or bound.geometry22~='A' then return false,why or 'no-current-native-overlap' end
            elseif proof.class~='A' then return false,'no-current-native-overlap' end
        elseif status.action and status.action ~= action_name then return false, "action-lag" end
        return mod._sms.sweep_target146(ws,action,status)
    end

    -- Read live stamina defensively. Darktide patches have moved this state between extension and
    -- unit-data surfaces, so probe only known scalar shapes and require BOTH current and max in
    -- the same units before using it for an economy decision. Failure never blocks normal play.
end
