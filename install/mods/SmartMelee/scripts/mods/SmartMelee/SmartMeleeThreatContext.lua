-- Responsibility: 360-degree scene evaluation, armor/pressure, threat and defense evidence
-- Smart Family v4.7.10.47; refactored from original solver part 10, subpart 3 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    -- Cache visibility is bound to the actual local camera pose, not just
    -- target identity and a timer. Copies keep game-owned vector storage from
    -- silently mutating an earlier pose. Pose validity is advisory only.
    function mod._sms.view_snapshot146(origin,forward)
        if not origin or not forward or not Vector3 then return nil end
        local ok,pose=pcall(function()
            local function copy(v)
                local x=type(Vector3.x)=='function' and Vector3.x(v) or v.x
                local y=type(Vector3.y)=='function' and Vector3.y(v) or v.y
                local z=type(Vector3.z)=='function' and Vector3.z(v) or v.z
                return Vector3(x,y,z)
            end
            return {origin=copy(origin),forward=copy(forward)}
        end)
        return ok and pose or nil
    end
    function mod._sms.view_matches146(pose,origin,forward)
        if not pose or not origin or not forward or not Vector3 then return false end
        local ok,same=pcall(function()
            return Vector3.distance(origin,pose.origin)<=.18
                and Vector3.dot(forward,pose.forward)>=.995
        end)
        return ok and same==true
    end

    function mod._sms.nearby_priority_count(center_unit, max_distance)
        local count = 0
        local limit = tonumber(max_distance) or 5.5
        for unit, rec in pairs(mod._threat_cache or {}) do
            if unit ~= center_unit and HEALTH_ALIVE[unit] and type(rec) == "table"
                and (tonumber(rec.distance) or math.huge) <= limit then
                local tags = rec.tags or {}
                if rec.hard_disabler or tags.special or tags.elite or tags.monster
                    or tags.captain or tags.cultist_captain then
                    count = count + 1
                end
            end
        end
        return count
    end

    -- Treat unarmored as a distinct armor class. Substring matching "armored" also
    -- matches "unarmored" and otherwise incorrectly forces Dueller for every horde unit.
    function mod._sms.armor_is_hard(armor_type)
        local armor = string.lower(tostring(armor_type or ""))
        if armor == "" or string.find(armor, "unarmored", 1, true)
            or string.find(armor, "unarmoured", 1, true) then return false end
        return mod._sms._contains_any(armor,
            { "super_armor", "carapace", "armored", "flak", "unyield", "resistant", "void_shield" })
    end

    function mod._sms.target_is_electrocuted(unit)
        if not unit or not HEALTH_ALIVE[unit] then return false end
        local ok_e, ext = pcall(ScriptUnit.has_extension, unit, "buff_system")
        if not ok_e or not ext then return false end
        local ok_v, value = pcall(MinionState.is_electrocuted, ext)
        return ok_v and value == true
    end

    -- v4.5.33: periodically assess every nearby, live enemy, not only the aim assist target.
    -- This is 360-degree spatial analysis; no camera override, state writes or target selection.
    -- Armor comes from Darktide's Armor.armor_type utility for each enemy's torso.
    -- Cache owns counts and its selected priority unit for the bounded scene lifetime.
    function mod._sms.scene_snapshot(status, now)
        now = tonumber(now) or _now()
        local target = status and status.unit or nil
        local previous = mod._smart_melee_scene_cache
        local pctx = _local_player_ctx_raw()
        local player = pctx and pctx.unit or nil
        local origin=player and _unit_position(player) or nil
        local _,forward=_camera(pctx)
        if previous and previous.player==player and previous.target==target
            and now>=previous.at and now<(previous.expire_t or 0)
            and mod._sms.view_matches146(previous.view146,origin,forward) then
            return previous.scene
        end
        local scene = { count = 0, tight_count = 0, slayer = 0, dueller = 0,
            boss = 0, shield = 0, hard = 0, elite = 0, electrocuted = 0,
            closest = 99, weighted_pressure = 0,
            -- 4 m is a sensor radius only. These counters do not extend the
            -- weapon sweep envelope or authorize camera steering/input.
            near_360 = 0, near_front = 0, near_flank = 0, near_rear = 0,
            urgent_rear = 0, nearest_rear = 99, orientation = 'UNKNOWN' }
        mod._smart_melee_scene_cache = {player=player, at=now, target=target, expire_t=now+0.15,
            scene=scene,view146=mod._sms.view_snapshot146(origin,forward)}
        if not player or not HEALTH_ALIVE[player] or not origin then return scene end
        if forward and Vector3 and type(Vector3.dot)=='function' then
            scene.orientation='CAMERA_FORWARD_OBSERVED'
        else
            forward=nil
        end
        local focus = target and HEALTH_ALIVE[target] and _unit_position(target) or nil
        local extension = Managers.state and Managers.state.extension
        local side_sys = extension and extension:system("side_system")
        local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
        local enemies = side and side:relation_units("enemy") or nil
        if not enemies then return scene end
        local core=get_mod('SmartCombatCore')
        local dh=core and core.daemonhost_policy
        local predict=core and core.smart_global_threat146
        local broad=mod._sms.local_neighbours146
        local nearby,nearby_count
        if type(broad)=='function' then
            -- The boolean `broad and broad(...)` expression DISCARDS Lua's
            -- second return value. Capture both returns in a plain call:
            -- the second is the native budget's maximum decision count.
            local ok,units,n=pcall(broad,player,5.6,#enemies,80)
            if ok and type(units)=='table' then nearby=units;nearby_count=n end
        end
        enemies=nearby or enemies
        local total=#enemies
        -- If the native broadphase is unavailable, a cyclic budget samples
        -- the side catalogue without an O(horde_size) armor/health walk.
        -- If the broadphase returns >96 units, rotate that subset as well;
        -- otherwise the exact same rear enemies could starve indefinitely.
        local inspect_count=math.min(total,96)
        if nearby and type(nearby_count)=='number' and nearby_count==nearby_count
            and nearby_count>=0 then
            inspect_count=math.min(inspect_count,math.floor(nearby_count))
        end
        local cursor=mod._smart_melee_scene_cursor146 or 1
        if type(cursor)~='number' or cursor~=cursor or cursor<1 or cursor>total then cursor=1 end
        mod._smart_melee_scene_cursor146=total>inspect_count
            and ((cursor+inspect_count-1)%total)+1 or 1
        scene.scan_limit=inspect_count
        scene.scan_truncated=total>inspect_count
        scene.scan_source=nearby and 'NATIVE_BROADPHASE' or 'BOUNDED_CYCLIC_FALLBACK'
        local best=math.huge
        local best_tier=math.huge
        -- R12 (Havoc 40 guide "hit blue things"): native Disrupt Destiny mark
        -- outline psyker_marked_target, sent to the owner's client.
        local outline_r12=nil
        local es_r12=Managers and Managers.state and Managers.state.extension
        if es_r12 and type(es_r12.system)=='function' then
            local ok_o,o=pcall(es_r12.system,es_r12,'outline_system')
            if ok_o and type(o)=='table' and type(o._unit_extension_data)=='table'
                and type(o.has_outline)=='function' then outline_r12=o end
        end
        for i = 1, inspect_count do
            local unit = enemies[((cursor+i-2)%total)+1]
            if HEALTH_ALIVE[unit] then
                local pos = _unit_position(unit)
                if pos then
                    local d = Vector3.distance(origin, pos)
                    if d <= 5.6 then
                        local breed, name, tags = _breed(unit)
                        tags = tags or {}
                        name = string.lower(tostring(name or ""))
                        local active_host=tags.witch and dh and dh.attackable(unit,breed) == true
                        if not tags.witch or active_host then
                        local armor = nil
                        if unit == target and status and status.armor_type then
                            armor = status.armor_type
                        elseif breed then
                            local ok_armor, v = pcall(Armor.armor_type, unit, breed, "torso", "melee")
                            if ok_armor then armor = v end
                        end
                        armor = string.lower(tostring(armor or ""))
                        local boss = tags.monster or tags.captain or tags.cultist_captain or active_host
                        local shield = string.find(armor, "shield", 1, true) ~= nil
                            or string.find(name, "shield", 1, true) ~= nil
                            or string.find(name, "bulwark", 1, true) ~= nil
                        local hard = mod._sms.armor_is_hard(armor)
                        local elite = tags.elite or tags.special or tags.witch or tags.disabler
                        local weight = math.max(0.30, 1.40 - d * 0.20)
                        if unit == target then weight = weight * 1.65 end
                        scene.count = scene.count + 1
                        if d <= 4.0 then
                            scene.near_360=scene.near_360+1
                            local rec=mod._threat_cache and mod._threat_cache[unit]
                            local tti=rec and rec.target_me==true and predict and predict.remaining146
                                and predict.remaining146(rec,now)
                            local urgent=rec and rec.committed==true and
                                type(tti)=='number' and tti>0 and tti<=.65
                            local bearing=forward and d>0 and Vector3.dot(pos-origin,forward)/d or -1
                            -- NEXT8: the ordinary turn preview is the CLOSEST
                            -- frontal enemy. Rear/flank enemies remain in the 360
                            -- defense sensor; only a genuinely urgent TTI outranks
                            -- the current forward attack. No elite/boss distance override.
                            local tier=(urgent and 0) or (bearing>=.57 and 1) or nil
                            if tier then
                                local score=d+(1-math.max(-1,math.min(1,bearing)))*.08
                                -- A marked frontal enemy wins a near tie (0.6 m).
                                if outline_r12 and outline_r12._unit_extension_data[unit] then
                                    local ok_m,m=pcall(outline_r12.has_outline,outline_r12,unit,'psyker_marked_target')
                                    if ok_m and m==true then score=score-.6 end
                                end
                                if tier<best_tier or (tier==best_tier and score<best) then
                                    best_tier=tier;best=score
                                    scene.priority_unit=unit;scene.priority_score=score
                                    scene.priority_tti=urgent and tti or nil
                                end
                            end
                            if forward then
                                -- Bucketize for READ-ONLY tactical evidence. A
                                -- rear enemy remains visible to the 360 sensor,
                                -- but cannot be hit merely because it was seen.
                                local projection=bearing*d
                                if projection < -0.35*d then
                                    scene.near_rear=scene.near_rear+1
                                    scene.nearest_rear=math.min(scene.nearest_rear,d)
                                    if urgent then
                                        scene.urgent_rear=scene.urgent_rear+1
                                    end
                                elseif projection > 0.35*d then
                                    scene.near_front=scene.near_front+1
                                else
                                    scene.near_flank=scene.near_flank+1
                                end
                            end
                        end
                        if d < scene.closest then scene.closest = d end
                        if focus and Vector3.distance(focus, pos) <= 3.4 then
                            scene.tight_count = scene.tight_count + 1
                        elseif not focus and d <= 3.4 then
                            scene.tight_count = scene.tight_count + 1
                        end
                        if boss then scene.boss = scene.boss + 1 end
                        if shield then scene.shield = scene.shield + 1 end
                        if hard then scene.hard = scene.hard + 1 end
                        if elite then scene.elite = scene.elite + 1 end
                        local is_dueller = boss or hard or shield
                        if is_dueller then
                            scene.dueller = scene.dueller + weight * (boss and 6.5 or (shield and 3.4 or 2.8))
                        elseif elite then
                            -- Ragers/Maniacs still suit Slayer attunement unless armor says otherwise.
                            scene.slayer = scene.slayer + weight * 1.25
                        else
                            scene.slayer = scene.slayer + weight
                        end
                        if d <= 4.5 and (boss or hard or elite or shield) then
                            scene.weighted_pressure = scene.weighted_pressure + weight
                        end
                        if d <= 4.5 and scene.electrocuted < 12 and mod._sms.target_is_electrocuted(unit) then
                            scene.electrocuted = scene.electrocuted + 1
                        end
                        end -- skip passive/alerted Daemonhost in combat scene
                    end
                end
            end
        end
        if nearby then
            for i=#nearby,1,-1 do nearby[i]=nil end
        end
        return scene
    end

    -- One threat-policy owner: preserve the source-specific Berserker
    -- high-pressure exception, but do not ship a second enemy AI module.
    -- Damage and native safety gates remain with the universal planner.
    do
        local M={}

    local function num(v, d)
        v = tonumber(v)
        if v == nil or v ~= v or v == math.huge or v == -math.huge then return d end
        return v
    end
    function M.is_rager(name)
        name = string.lower(tostring(name or ''))
        return name == 'cultist_berzerker' or name == 'renegade_berzerker'
            or name:find('rager', 1, true) ~= nil
    end
    function M.maul_prime(ctx)
        if type(ctx) ~= 'table' or ctx.rager137 ~= true then return false, 'not-rager' end
        if ctx.monster or ctx.captain_like or ctx.disabler then return false, 'other-priority' end
        if ctx.target_electrocuted == true then return false, 'already-controlled' end
        local distance = num(ctx.status and ctx.status.distance, 99)
        if distance < 0 or distance > 2.35 then return false, 'out-of-contact' end
        local hp = num(ctx.target_health, 0)
        if hp < 145 then return false, 'low-health-or-unknown' end
        local tti = num(ctx.imminent_tti, 99)
        -- This is a 2.5-second sticky animation. Never treat it as an instant parry.
        -- The native edge_safety veto remains the final authority for committed hits.
        if tti <= 1.10 then return false, 'imminent-attack' end
        local scene = type(ctx.scene) == 'table' and ctx.scene or {}
        if num(scene.count, 0) > 3 then return false, 'surrounded' end
        if num(ctx.melee_pressure, 0) > 1 then return false, 'multiple-attacks' end
        if ctx.status.reachable ~= true then return false, 'unreachable' end
        return true, 'close-rager-control-window'
    end
    function M.adjust_melee_score137(score, ctx, state, actions)
        score = num(score, nil)
        if score == nil or type(ctx) ~= 'table' or ctx.rager137 ~= true or
           type(state) ~= 'table' or type(actions) ~= 'table' or
           not (state.prediction and state.prediction.exact == true) then return score end
        local first = type(state.path) == 'table' and state.path[1] or nil
        local attack = first and actions[first.action_name] or nil
        if type(attack) ~= 'table' then return score end
        local first_hit = num(attack.damage_window_start, 99)
        local primary_damage = num(state.damage and state.damage[1], 0)
        local hp = num(ctx.target_health, 0)
        if hp <= 0 or primary_damage <= 0 or first_hit > 0.65 then return score end
        -- 2-6% preference for verified quick first contact, plus at most 2% for
        -- real native expected HP removal. Never invent a stagger or ignore safety.
        local quick = math.max(0, math.min(0.06, (0.65 - first_hit) * 0.12))
        local damage = math.max(0, math.min(0.02, primary_damage / hp * 0.02))
        return score * (1 + quick + damage)
    end
        mod._sms.contact_threat137=M
    end

    local function current_defense_record146(w,selected,melee,incoming_fresh141,scan_current,current_now,imminent_tti)
            if not w or not incoming_fresh141 or not melee or not scan_current
                or w.unit~=melee.unit or w.owner_epoch~=(mod._intent_epoch or 0)
                or w.weapon_slot~='slot_primary' then return false end
            local at=type(w.at)=='number' and w.at or nil
            local delay=type(w.response_s)=='number' and w.response_s or nil
            if not at or at~=at or at==math.huge or at==-math.huge
                or not delay or delay~=delay or delay<0 or delay==math.huge
                or current_now<at or current_now-at>0.12
                or not imminent_tti or delay>=imminent_tti then return false end
            -- Each native scan/TTI generation changes the validity of a
            -- forecast. Legacy hand-written fixtures predate generation IDs.
            if w.threat_seen_t~=nil and w.threat_seen_t~=melee.last_seen_t then return false end
            if w.threat_tti~=nil and w.threat_tti~=melee.tti then return false end
            if selected then
                if w.admitted~=true or w.stage=='BLOCK_PLAN_LEGAL' then return false end
                -- Typed current stages must explicitly be selected, and the
                -- owning SmartDefense watch must agree. Legacy untyped
                -- records are accepted only as forecast and DOWNGRADED by
                -- DecisionEngine's no-stage rule (never native success).
                if w.stage~=nil and w.selected~=true then return false end
                if w.stage=='BLOCK_REQUESTED' and w.requested~=true then return false end
                if w.stage~=nil and w.stage~='BLOCK_SELECTED'
                    and w.stage~='BLOCK_REQUESTED'
                    and w.stage~='NATIVE_BLOCK_STARTED' then return false end
                if w.selected==true then
                    local watch=mod._sd_block_watch
                    if not watch or not watch.rec or watch.rec.unit~=w.unit
                        or watch.owner_epoch146~=(mod._intent_epoch or 0)
                        or watch.armed_t~=w.at then return false end
                end
            elseif w.legal~=true or w.stage~='BLOCK_PLAN_LEGAL' then return false end
            return true
        end

    function mod._sms.planning_defense142(now)
        local melee = mod._summary and mod._summary.melee or nil
        local hard=mod._summary and mod._summary.hard
        if not melee and not hard then return nil end
        local current_now=tonumber(now) or _now()
        local incoming_unit141 = melee and melee.unit or nil
        local incoming_fresh141 = melee and type(melee.last_seen_t)=='number'
            and current_now-melee.last_seen_t>=0
            and current_now-melee.last_seen_t<=0.25
        -- After scanner suspension the melee planner must not consume the
        -- historical imminent TTI as an active current deadline.
        local imminent_tti = incoming_fresh141 and melee and melee.target_me
            and melee.committed and melee.intersects and tonumber(melee.tti) or nil
        -- Native TTI is relative to its SCAN timestamp. Subtract its age
        -- before comparing the FIRST SWING with defense/action deadlines.
        -- An expired measurement is UNKNOWN, not an authorisation to attack.
        if imminent_tti then
            local prediction=mod.smart_global_threat146
            if prediction and prediction.remaining146 then
                imminent_tti=prediction.remaining146(melee,current_now)
            elseif melee.tti_domain~=nil and melee.tti_domain~='main' then
                imminent_tti=nil -- a typed native deadline needs its source clock
            else
                imminent_tti=imminent_tti-(current_now-melee.last_seen_t)
            end
            if imminent_tti and (imminent_tti<=0 or imminent_tti>10) then imminent_tti=nil end
        end
        local incoming_proven141 = incoming_fresh141 and melee.safety_veto_proven==true
            and melee.timing_confidence=='exact' and melee.intersects==true
        -- Read-only defense evidence from the SAME SmartDefense owner.  An
        -- available plan and a selected request are different stages; neither
        -- implies ActionHandler start or a successful block.
        local witness=mod._sms_native_block_witness146
        local plan=mod._sms_native_block_plan146
        local scan_t=tonumber(mod._last_scan_t)
        local scan_current=scan_t and scan_t==scan_t and scan_t<math.huge
            and scan_t>-math.huge and current_now>=scan_t and current_now-scan_t<=0.25
        local native_guard=current_defense_record146(witness,true,melee,incoming_fresh141,scan_current,current_now,imminent_tti)
        local native_plan=current_defense_record146(plan,false,melee,incoming_fresh141,scan_current,current_now,imminent_tti)
        local native_response=native_guard and witness.response_s
            or (native_plan and plan.response_s or nil)
        local defense_state=native_guard and (witness.stage or 'LEGACY_PLAN_AVAILABLE')
            or (native_plan and 'BLOCK_PLAN_LEGAL' or 'UNKNOWN')
        local other_left=hard and tonumber(hard.tti)
        local hard_seen=hard and tonumber(hard.last_seen_t)
        if other_left and hard_seen and current_now>=hard_seen
            and current_now-hard_seen<=0.25 then
            local prediction=mod.smart_global_threat146
            if prediction and prediction.remaining146 then other_left=prediction.remaining146(hard,current_now)
            elseif hard.tti_domain~=nil and hard.tti_domain~='main' then other_left=nil
            else other_left=other_left-(current_now-hard_seen) end
        else other_left=nil end
        local other_urgent141 = hard and hard.unit~=incoming_unit141
            and hard.committed==true and hard.intersects==true
            and other_left and other_left>0 and other_left<=1.1 or false
        return {
            imminent_tti = imminent_tti,
            incoming_unit=incoming_unit141, incoming_fresh=incoming_fresh141==true,
            incoming_proven=incoming_proven141==true, other_urgent141=other_urgent141==true,
            defense_admitted=native_guard==true,
            defense_response_time=native_guard and witness.response_s or nil,
            defense_plan_available146=(native_guard or native_plan)==true,
            defense_plan_response_time146=native_response,
            defense_selected146=native_guard and witness.selected==true or false,
            defense_requested146=native_guard and witness.requested==true or false,
            defense_native_started146=native_guard and witness.native_started==true
                and (witness.provenance_required146~=true
                    or witness.provenance_verified146==true) or false,
            defense_request_id146=native_guard and witness.request_id146 or nil,
            defense_provenance_verified146=native_guard
                and witness.provenance_verified146==true or false,
            defense_state146=defense_state,
            defense_witness_weapon146=native_guard and witness.weapon_template or nil,
            defense_plan_weapon146=native_plan and plan.weapon_template or nil,
            defense_witness_epoch146=native_guard and witness.owner_epoch or nil,
            defense_evidence146=native_guard and witness.source or
                (native_plan and plan.source or 'UNKNOWN'),
            incoming_timing_confidence=incoming_fresh141 and melee and melee.timing_confidence or nil,
            incoming_timing_source=incoming_fresh141 and melee and melee.timing_source or nil,
            incoming_horde = incoming_fresh141 == true and melee.is_horde == true and not melee.hard_disabler or false,
        }
    end

    function mod._sms.context(status, now, defense)
        local rec = status and status.unit and mod._threat_cache and mod._threat_cache[status.unit] or nil
        local tags = rec and rec.tags or {}
        local high = status and (status.disabler or status.special or status.elite or status.monster or status.captain) or false
        if rec and (rec.hard_disabler or tags.special or tags.elite or tags.monster
            or tags.captain or tags.cultist_captain) then high = true end
        local rager_name = (rec and rec.name) or (status and status.name)
        local is_rager137 = mod._sms.contact_threat137.is_rager(rager_name)
        local scene = mod._sms.scene_snapshot(status, now)
        local cluster = status and status.unit and mod._sd_enemy_cluster_count(status.unit, 3.4) or 0
        cluster = math.max(cluster, math.min(12, tonumber(scene.tight_count) or 0))
        local captain_like = (status and status.captain == true)
            or (tags and (tags.captain == true or tags.cultist_captain == true)) or false
        local disabler = (status and status.disabler == true) or (rec and rec.hard_disabler == true) or false
        local context={
            defense_state146="UNKNOWN",defense_evidence146="UNKNOWN",
            defense_effect_observed146=false,
            defense_admitted=false,defense_plan_available146=false,
            defense_selected146=false,defense_requested146=false,
            defense_native_started146=false,defense_provenance_verified146=false,
            incoming_fresh=false,incoming_proven=false,incoming_horde=false,other_urgent141=false,
            status = status, rec = rec, tags = tags, scene = scene,
            sensed_360_count=scene.near_360,
            sensed_rear_count=scene.near_rear,
            sensed_rear_urgent=scene.urgent_rear,
            high = high == true,
            rager137 = is_rager137,
            monster = (status and status.monster == true) or (tags and tags.monster == true),
            captain_like = captain_like,
            disabler = disabler,
            cluster = cluster,
            dense = cluster >= CFG.SMART_MELEE_RMB_DENSE_HORDE,
            melee_pressure = mod._summary and tonumber(mod._summary.melee_count) or 0,
            armor_type = status and status.armor_type or nil,
            hard_armor = mod._sms.armor_is_hard(status and status.armor_type),
            hit_zone = status and status.hit_zone or nil,
            target_health = status and status.unit and (mod._sms.forecast_health49 or mod._sms.target_health)(status.unit) or nil,
            target_electrocuted = status and status.unit and mod._sms.target_is_electrocuted(status.unit) or false,
            nearby_priority = status and status.unit and mod._sms.nearby_priority_count(status.unit, 5.5) or 0,
            now = tonumber(now) or _now(),
        }
        if defense==nil then defense=mod._sms.planning_defense142(now) end
        if defense then
            for key,value in pairs(defense) do context[key]=value end
        end
        return context
    end

    function mod._sms.log_value(v)
        return math.log(1 + math.max(0, tonumber(v) or 0))
    end

    -- v4.5.28: score damage by what can still change the outcome.  Once a hit already kills the
    -- selected target, damage above its remaining HP is overkill and contributes exactly zero
    -- additional single-target value. Exact HTK uses the engine DamageCalculation path; if that
    -- runtime estimate is unavailable, the old power-distribution metric remains relative-only.
    function mod._sms.damage_snapshot(features, ctx, action, special_active)
        features = features or {}
        local key = special_active == true and "powered" or "normal"
        local exact_map = ctx and ctx.exact_damage or nil
        local bucket = exact_map and action and exact_map[action] or nil
        local estimated = bucket and tonumber(bucket[key]) or nil
        local raw = estimated and math.max(0, estimated) or math.max(0, tonumber(features.attack) or 0)
        local exact = estimated ~= nil
        local hp = ctx and tonumber(ctx.target_health) or nil
        local useful = raw
        local overkill, hits = 0, nil
        if exact and hp and hp > 0 and raw > 0 then
            useful = math.min(raw, hp)
            overkill = math.max(0, raw - hp)
            hits = math.max(1, math.ceil(hp / raw - 1e-9))
        end
        local phase_unknown,phase_reason=mod._sms.phase_comparison_unknown22(action,special_active,ctx)
        -- Initial-only lethal evidence stays valid; a multi-hit breakpoint
        -- cannot be promoted from an unresolved delayed native phase.
        if phase_unknown and hits~=1 then hits=nil end
        return { raw = raw, useful = useful, overkill = overkill, hits = hits, health = hp, exact = exact,
            phase_unknown22=phase_unknown,phase_reason22=phase_reason }
    end

    function mod._sms.attack_utility(action, special_active, ctx)
        if type(action)~='table' or type(ctx)~='table' then
            return -math.huge,mod._sms.action_features(nil,false,nil),nil
        end
        local cache = ctx and ctx.utility_cache or nil
        local state_key = special_active == true and "powered" or "normal"
        local cached = cache and action and cache[action] and cache[action][state_key] or nil
        if cached then return cached.value, cached.features, cached.damage end
        local f = mod._sms.action_features(action, special_active, ctx and ctx.armor_type or nil)
        if not f.direct and action.kind ~= "push" then return -0.25, f, nil end
        local damage = mod._sms.damage_snapshot(f, ctx, action, special_active)
        local a = mod._sms.log_value(damage.useful)
        local i = mod._sms.log_value(f.impact + f.stagger * 2)
        local ca = mod._sms.log_value(f.cleave_attack)
        local ci = mod._sms.log_value(f.cleave_impact)
        local ar = mod._sms.log_value(f.armor)
        local area = mod._sms.log_value(f.aoe * 3 + 1)
        local has_extra_targets = (tonumber(ctx.cluster) or 0) >= 2
        -- Once the primary target is already dead in one hit, extra armor/impact on that body is not
        -- value. Cleave/area exists only when there is another body to receive it.
        local primary_i = (damage.hits == 1 and not has_extra_targets) and 0 or i
        local primary_ar = (damage.hits == 1) and 0 or ar
        local useful_ca = has_extra_targets and ca or 0
        local useful_ci = has_extra_targets and ci or 0
        local useful_area = has_extra_targets and area or 0
        local powered = mod._sms.log_value((tonumber(f.special_effect) or 0) * 2
            + (tonumber(f.chain_attack) or 0) * 0.35 + (tonumber(f.chain_impact) or 0) * 0.20)
        local value
        if ctx.monster then
            value = a * 2.15 + primary_ar * 0.65 + primary_i * 0.30 + useful_ca * 0.08
        elseif ctx.high then
            value = a * 1.75 + primary_ar * 0.85 + primary_i * 0.55 + useful_ca * 0.18 + useful_ci * 0.18
        elseif ctx.dense then
            value = a * 0.55 + useful_ca * 1.80 + useful_ci * 1.20 + primary_i * 1.05 + useful_area * 0.75
        elseif (ctx.cluster or 0) >= 2 then
            value = a * 0.85 + useful_ca * 1.15 + useful_ci * 0.80 + primary_i * 0.70 + useful_area * 0.35
        else
            value = a * 1.25 + primary_ar * 0.45 + primary_i * 0.35 + useful_ca * 0.15
        end

        -- Powered semantics are valuable only when they can affect another body or create useful
        -- control. A bigger number on the already-dead primary target is deliberately not rewarded.
        if special_active and f.special_variant then
            local extra_targets = math.max(0, (tonumber(ctx.cluster) or 0) - 1)
            if extra_targets > 0 then
                local scale = ctx.dense and 1.40 or 0.85
                value = value + powered * scale * math.min(1.75, 0.50 + extra_targets * 0.25)
            elseif (ctx.incoming_horde or (tonumber(ctx.melee_pressure) or 0) >= 2)
                and (damage.hits == nil or damage.hits > 1) then
                value = value + powered * 0.35
            end
        end
        -- Under ordinary melee pressure, impact/cleave that can actually land before the incoming
        -- hit is useful because it may remove/stagger the attacker and avoid a needless micro-block.
        if ctx.incoming_horde then value = value + primary_i * 0.45 + useful_ci * 0.25 end
        if cache and action then
            local bucket = cache[action]
            if not bucket then bucket = {}; cache[action] = bucket end
            bucket[state_key] = { value = value, features = f, damage = damage }
        end
        return value, f, damage
    end

end
