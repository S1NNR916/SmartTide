-- NEXT27: bounded Poxburster decision/observation helper. SmartDefense owns
-- this policy; Core still owns every input. No hooks, world scan, camera write,
-- clock offset, predicted knockback distance, or fabricated contact/survival.
local M = {}
local BREED = "chaos_poxwalker_bomber"
local MAX_EPISODES = 16
local function number(v)
    return type(v) == "number" and v == v and v > -math.huge and v < math.huge
end
local function positive(v) return number(v) and v > 0 end

function M.install(s)
    local mod = s.mod
    if mod._sd_burster27 then return true end
    local ok_e, explosions = pcall(s.require, "scripts/settings/damage/explosion_templates")
    local ok_d, dodges = pcall(s.require, "scripts/settings/dodge/archetype_dodge_templates")
    local ok_b, breeds = pcall(s.require, "scripts/settings/breed/breed_actions")
    local ok_x, native_explosion = pcall(s.require, "scripts/utilities/attack/explosion")
    local ok_h, hit_zone = pcall(s.require, "scripts/utilities/attack/hit_zone")
    local blast = ok_e and type(explosions) == "table" and explosions.poxwalker_bomber
    local approach = ok_b and type(breeds) == "table" and breeds[BREED] and breeds[BREED].approach
    if not blast or not positive(blast.radius) or not positive(blast.close_radius)
        or not ok_d or type(dodges) ~= "table" or not dodges.default
        or not approach or not positive(approach.stagger_duration_modifier_during_lunge) then
        return false, "native-burster-settings-unavailable"
    end
    local state = { episodes = {}, count = 0, sequence = 0, active = nil }
    mod._sd_burster27 = state
    local function enabled()
        return not mod._smart_feature_enabled or mod._smart_feature_enabled("SmartDefense") == true
    end
    local function context(ctx, ws, now)
        local clock = mod.smart_time
        local gameplay = clock and clock:now("gameplay")
        local fixed = clock and clock:now("fixed")
        local ext = ctx and s.ScriptUnit.has_extension(ctx.unit, "weapon_system")
        local ude = ctx and s._unit_data(ctx.unit)
        if not ctx or not ws or not ws.template or not clock or not number(now)
            or not number(gameplay) or not number(fixed) or not ext or not ext._action_handler
            or ude and ude.is_resimulating == true then return nil end
        return { player = ctx.unit, template = ws.template, slot = ws.slot, handler = ext._action_handler,
            epoch = mod._intent_epoch or 0, generation = clock:generation(),
            simulation = clock:simulation_generation(), at = now, gameplay = gameplay, fixed = fixed }
    end
    local function same(a, b)
        return a and b and a.player == b.player and a.template == b.template and a.slot == b.slot
            and a.handler == b.handler and a.epoch == b.epoch and a.generation == b.generation
            and a.simulation == b.simulation and b.at >= a.at and b.fixed >= a.fixed
    end
    local function exact(rec)
        return rec and rec.unit and rec.family == "burster" and rec.name == BREED
            and rec.breed and rec.breed.name == BREED
    end
    local function fresh(rec, now)
        if not exact(rec) or rec.alive == false or not s.HEALTH_ALIVE[rec.unit]
            or not number(rec.last_seen_t) or now < rec.last_seen_t or now - rec.last_seen_t > .25 then return false end
        local policy = mod.smart_tactics141
        return not policy or not policy.current_threat146 or policy.current_threat146(rec, now) == true
    end
    local function episode(rec, c)
        local old = state.episodes[rec.unit]
        if old and (not same(old.context, c) or c.at - old.at > 3) then
            if state.active == old then state.active = nil end
            state.episodes[rec.unit] = nil; state.count = state.count - 1; old = nil
        end
        if not old then
            if state.count >= MAX_EPISODES then
                local oldest, oldest_at
                for unit, e in pairs(state.episodes) do
                    if e ~= state.active and (not oldest_at or e.at < oldest_at) then oldest, oldest_at = unit, e.at end
                end
                if oldest then state.episodes[oldest] = nil; state.count = state.count - 1 end
            end
            state.sequence = state.sequence + 1
            old = { id = state.sequence, unit = rec.unit, context = c, at = c.at, events = {}, escape_requests = 0 }
            state.episodes[rec.unit] = old; state.count = state.count + 1
        end
        old.rec, old.last_at = rec, c.at
        return old
    end
    local function event(e, name, reason, details)
        local key = name == "BURSTER_DEFENSE_SELECTED" and name .. ":" .. tostring(e.response) or name
        if e.events[key] then return end
        e.events[key] = true
        if mod._sd_bump then mod._sd_bump("burster27_" .. name) end
        if mod.info then
            mod:info("SDBURSTER17 id=%d phase=%s event=%s action=%s reason=%s damage=%s avoided=UNKNOWN",
                e.id,e.phase or "UNKNOWN",name,e.response or "UNKNOWN",reason,
                tostring(details and details.damage or "UNKNOWN"))
        end
        local owner = type(s.get_mod) == "function" and s.get_mod("SmartDefense")
        if not owner or type(owner.get) ~= "function" or owner:get("debug") ~= true
            or not mod._sg_flight_event then return end
        local row = { schema = 27, decision_id = e.id, episode_id = e.id, unit_local_id = e.id,
            state = name, family = "burster", native_action = e.rec.action or "UNKNOWN",
            native_phase = e.phase or "UNKNOWN", at = e.last_at, at_domain = "main",
            timestamp_domain = "gameplay", timestamp_source = e.tti_source or "UNKNOWN",
            input_epoch = e.context.epoch, clock_generation = e.context.generation,
            simulation_generation = e.context.simulation, weapon = e.weapon or "UNKNOWN",
            player_action = e.action_name or "UNKNOWN", input_owner = "SmartCombatCore",
            selected = e.response or "NO_SAFE_ACTION_PROVEN", reason = reason,
            tti = e.tti, core_input = e.accepted and "ACCEPTED" or "NOT_OBSERVED",
            native_started = e.native_started == true, contact_observed = false,
            outcome = "UNKNOWN", damage_avoided = "UNKNOWN" }
        for key, value in pairs(details or {}) do row[key] = value end
        mod._sg_flight_event(string.format("SD27 episode=%d state=%s response=%s reason=%s result=UNKNOWN",
            e.id, name, row.selected, reason), row)
    end
    function mod._sd_burster_event17(unit,name,reason,damage)
        local e=state.episodes[unit]
        local t=s._now()
        if e and t>=e.last_at and t-e.last_at<=approach.fuse_timer+.25
            and e.context.generation==mod.smart_time:generation() then
            event(e,name,reason,damage and {damage=damage})
        end
    end
    local function observe(rec, c, e)
        local bb = s.BLACKBOARDS and s.BLACKBOARDS[rec.unit]
        local death, stagger = bb and bb.death, bb and bb.stagger
        local sp = rec.scratchpad
        local fuse = death and death.fuse_timer
        local phase = "UNKNOWN"
        if rec.action == "explode" then phase = "EXPLOSION_OBSERVED"
        elseif death and death.staggered_during_lunge == true then phase = "EXPLOSION_ARMED"
        elseif positive(fuse) and fuse > c.gameplay and fuse - c.gameplay <= approach.fuse_timer + .10 then
            phase = "LUNGE_COMMITTED"
        elseif type(sp) == "table" and sp.state == "lunging" and positive(sp.lunge_duration)
            and sp.lunge_duration > c.gameplay then phase = "LUNGE_COMMITTED"
        elseif rec.timing_source=="precommit-burster-approach136" and rec.intersects then phase="APPROACH_INTERCEPT"
        elseif rec.action == "approach" and not rec.committed then phase = "APPROACHING"
        elseif not rec.committed then phase = "NO_THREAT" end
        e.phase, e.tti, e.tti_source = phase, s._remaining_defense_tti14617(rec, c.at), rec.timing_source
        event(e, "BURSTER_OBSERVED", "existing-threat-sensor")
        if positive(fuse) and fuse > c.gameplay then
            e.fuse, e.fuse_left = fuse, fuse - c.gameplay
            event(e, "BURSTER_FUSE_OBSERVED", "native-death-fuse-gameplay")
        else e.fuse_left = nil end
        -- A replicated stagger-end can precede the fuse. The native leave
        -- hook triggers the explosion; a 1.5 s fuse is never a minimum delay.
        local stagger_end = type(sp) == "table" and sp.stagger_time
        e.stagger_left = phase == "EXPLOSION_ARMED" and positive(stagger_end)
            and stagger_end > c.gameplay and stagger_end - c.gameplay or nil
        if e.stagger_left and (not e.fuse_left or e.stagger_left < e.fuse_left) then
            e.tti, e.tti_source = e.stagger_left, "native-stagger-end-gameplay"
        end
        if phase == "LUNGE_COMMITTED" then event(e, "BURSTER_THREAT_COMMITTED", "native-current-lunge-or-fuse") end
        if phase == "EXPLOSION_ARMED" then event(e, "BURSTER_EXPLOSION_ARMED", "native-staggered-during-lunge") end
        if phase == "EXPLOSION_OBSERVED" then event(e, "BURSTER_EXPLOSION_OBSERVED", "native-explode-action-observed") end
        return phase, stagger
    end
    local function manual(now)
        return mod._physical_rmb_held == true or mod._physical_lmb_held == true
            or mod._physical_special_held == true or mod._physical_dodge_held == true
            or mod._sg_ui_guard_active and mod._sg_ui_guard_active() == true
            or not enabled()
    end
    local function explosion_position(unit)
        local data = breeds[BREED].explode
        local node_name = data and data.explode_position_node
        if not node_name or not s.Unit or not s.Unit.node or not s.Unit.world_position then return nil end
        local ok, pos = pcall(function()
            local node = s.Unit.node(unit, node_name)
            return node and s.Unit.world_position(unit, node)
        end)
        return ok and pos or nil
    end
    local function blast_geometry(ctx, rec)
        if not ok_x or not native_explosion or not native_explosion.radii or not ok_h or not hit_zone
            or not hit_zone.get_actor_names or not s.Unit or not s.Unit.actor or not s.Actor or not s.Actor.position then return nil end
        local ok, radius, center, origin = pcall(function()
            local ude = s._unit_data(ctx.unit)
            local breed = ude and ude.breed and ude:breed()
            if not breed then return nil end
            local names = hit_zone.get_actor_names(ctx.unit, hit_zone.hit_zone_names.center_mass)
            local actor = names and names[1] and s.Unit.actor(ctx.unit, names[1])
            if not actor then return nil end
            local buff = s.ScriptUnit.has_extension(rec.unit, "buff_system")
            local stats = buff and buff:stat_buffs()
            -- BtChaosPoxwalkerExplodeAction passes attack_type=nil and does
            -- not apply the optional owner buffs to this explosion.
            local native_radius = native_explosion.radii(blast, 1, nil, nil, stats, rec.breed)
            local half = (breed.broadphase_radius or 1) * .5
            return native_radius + half, s.Actor.position(actor), explosion_position(rec.unit)
        end)
        if ok and positive(radius) and center and origin then return radius, center, origin end
        return nil
    end
    -- Mirror the live native distance/speed arithmetic, with a bounded walk of
    -- the native speed curve. This is an unobstructed motion projection, never
    -- observed movement or a promise that the character will survive a blast.
    local function dodge_projection(ctx, ds)
        local wt = ds and ds.weapon_dodge_template
        local base = dodges[ctx.archetype] or dodges.default
        local buff = s.ScriptUnit.has_extension(ctx.unit, "buff_system")
        local stats = buff and buff.stat_buffs and buff:stat_buffs()
        local ude = s._unit_data(ctx.unit)
        local sweep = ude and ude:read_component("action_sweep")
        if not ds or ds.native_ready23 ~= true or not wt or not stats
            or not positive(ds.next_factor) or sweep and sweep.is_sticky == true then return nil end
        local scale, multiplier, speed = wt.distance_scale, stats.dodge_distance_modifier, stats.dodge_speed_multiplier
        local base_distance = wt.base_distance or base.base_distance
        local speed_modifier = wt.speed_modifier or 1
        local curve = wt.dodge_speed_at_times or base.dodge_speed_at_times
        if not positive(scale) or not positive(multiplier) or not positive(speed)
            or not positive(base_distance) or not positive(speed_modifier) or type(curve) ~= "table" or #curve < 2 then return nil end
        local unbuffed = scale * ds.next_factor
        local distance = base_distance * unbuffed * multiplier
        local travel, t = 0, 0
        local dt = type(s._fixed_step) == "function" and s._fixed_step() or nil
        if not positive(dt) or dt > .05 or distance > 12 then return nil end
        for _ = 1, 128 do
            t = t + dt
            local index = #curve
            for i = 2, #curve do if curve[i].time_in_dodge >= t / unbuffed then index = i - 1; break end end
            local a, b = curve[index], curve[index + 1]
            if not a or not positive(a.speed) or not number(a.time_in_dodge) then return nil end
            local v = a.speed
            if b then
                if not positive(b.speed) or not number(b.time_in_dodge) or b.time_in_dodge <= a.time_in_dodge then return nil end
                local av, bv = a.speed > 4 and a.speed * unbuffed or a.speed, b.speed > 4 and b.speed * unbuffed or b.speed
                v = av + (bv - av) * ((t / unbuffed - a.time_in_dodge) / (b.time_in_dodge - a.time_in_dodge))
            end
            travel = travel + v * speed_modifier * ds.next_factor * multiplier * speed * dt
            if travel >= distance then return distance, t end
        end
        return nil
    end
    local function escape(ctx, rec, now)
        -- A native-ready movement state does not authorize an automatic
        -- escape when the user disabled the existing Dodge owner.
        if type(s._opt) ~= "function" or not s._opt("auto_dodge", true) then
            return nil, "auto-dodge-disabled-or-unknown"
        end
        local ds = s._dodge_state(ctx)
        if not ds or ds.native_ready23 ~= true or ds.dodging or ds.sliding
            or not number(ds.cooldown_eta) or ds.cooldown_eta > 0 then return nil, "native-dodge-unavailable" end
        local distance, duration = dodge_projection(ctx, ds)
        if not distance and mod._sd_dodge_travel57 then
            local _,nominal=mod._sd_dodge_travel57(ctx,ds)
            if positive(nominal) then distance=nominal end
        end
        if not distance then return nil, "native-dodge-projection-unknown" end
        local ppos, epos = s._unit_position(ctx.unit), s._unit_position(rec.unit)
        local f, r = s._camera_basis(ctx)
        local axes = mod._move_input
        local adapter = mod._sd_dodge_axes138
        if not ppos or not epos or not f or not r or not axes or not adapter or not adapter.preflight
            or not number(mod._move_input_t) or now < mod._move_input_t
            or now - mod._move_input_t > s.CFG.MOVE_CAPTURE_TTL then return nil, "current-movement-unknown" end
        local x, y = s._move_xy(axes)
        if not number(x) or not number(y) then return nil, "invalid-physical-movement" end
        local physical = math.abs(x) + math.abs(y) > .08
        local choices = physical and {{ x = x, y = y }} or {{ x = -1, y = 0 }, { x = 1, y = 0 }, { x = 0, y = -1 }}
        local current = s.Vector3.distance(s._horizontal(ppos), s._horizontal(epos))
        local safe_radius, center, origin = blast_geometry(ctx, rec)
        local best, score
        for _, choice in ipairs(choices) do
            local planned = not physical and choice or nil
            if adapter.preflight(axes, planned) == true then
                local dir = s._safe_normalize(s._horizontal(r * choice.x + f * choice.y))
                local dest = dir and ppos + dir * distance
                local radius = dest and s.Vector3.distance(s._horizontal(dest), s._horizontal(epos))
                if radius and radius > current and s._path_clear(ppos, dir, distance) then
                    local risk = s._dodge_destination_risk97(ctx, dest, rec)
                    -- Do not plan an escape INTO a second current bomber's
                    -- blast. Reuse only the bounded existing threat records.
                    local checked = 0
                    for enemy, other in pairs(mod._threat_cache or {}) do
                        if checked >= 32 then break end
                        checked = checked + 1
                        if enemy ~= rec.unit and exact(other) and other.committed and fresh(other, now) then
                            local pos = s._unit_position(enemy)
                            if pos and s.Vector3.distance(s._horizontal(dest), s._horizontal(pos)) < blast.radius
                                and s.Vector3.distance(s._horizontal(dest), s._horizontal(pos))
                                    < s.Vector3.distance(s._horizontal(ppos), s._horizontal(pos)) then risk = math.huge end
                        end
                    end
                    local value = radius * 4 - risk
                    if risk < math.huge and (not score or value > score) then
                        local projected = center and origin and s.Vector3.distance(
                            s._horizontal(center + dir * distance), s._horizontal(origin))
                        best, score = { x = choice.x, y = choice.y, physical = physical, distance = distance,
                            duration = duration, end_radius = radius, current_radius = current,
                            safe_projection = safe_radius and projected and projected > safe_radius + .15 or false,
                            blast_radius = safe_radius, result = "UNKNOWN" }, value
                    end
                end
            end
        end
        return best, best and "native-outward-path" or "no-outward-native-path"
    end
    local function other_urgent(rec, now, exposure)
        local top = mod._summary and mod._summary.immediate
        if top and top.unit ~= rec.unit and top.committed and top.intersects then
            local left = s._remaining_defense_tti14617(top, now)
            return positive(left) and left <= exposure
        end
        return false
    end
    local function contact_time(timing, ws)
        if not timing then return nil end
        if timing.settings and timing.settings.kind == "push" then
            -- ActionPush.fixed_update uses exactly this native default. The
            -- old general planner's .20 s estimate is not a contact witness.
            local value = timing.settings.damage_time
            if value == nil then value = 0 end
            if number(value) and value >= 0 then return value end
            return nil
        end
        return timing.damage_time
    end
    function mod._sd_burster_radial27(ctx, rec, now)
        if not fresh(rec, now) or not rec.committed or rec.intersects ~= true then return false end
        local gameplay = mod.smart_time and mod.smart_time:now("gameplay")
        local bb = s.BLACKBOARDS and s.BLACKBOARDS[rec.unit]
        local fuse = bb and bb.death and bb.death.fuse_timer
        local active=state.active
        local pulse=active and active.unit==rec.unit and (active.stagger_observed or active.native_started)
            and now>=active.accepted_at and now-active.accepted_at<=approach.fuse_timer
        if not pulse and rec.timing_source~="precommit-burster-approach136" and
            (not number(gameplay) or not number(fuse) or fuse <= gameplay
            or fuse - gameplay > approach.fuse_timer + .10) then return false end
        local ppos, epos = s._unit_position(ctx.unit), s._unit_position(rec.unit)
        -- Target selection does not protect a second player from a radial
        -- native blast. This is threat evidence, never a successful dodge.
        return ppos and epos and s.Vector3.distance(ppos, epos) <= blast.radius or false
    end
    function mod._sd_burster_plan27(ctx, ws, rec, now, timing)
        local result = { response = "NO_SAFE_ACTION_PROVEN", reason = "native-context-unknown", result = "UNKNOWN" }
        local c = context(ctx, ws, now)
        if not c or not exact(rec) then return result end
        local e = episode(rec, c)
        e.weapon = ws.template_name or ws.template.name
        local phase, stagger = observe(rec, c, e)
        result.phase, result.episode_id = phase, e.id
        local out,why
        local function finish(response, reason)
            if response=="DODGE" and not out then
                response,reason="NO_LEGAL_RESPONSE",reason.."/"..tostring(why)
            elseif response=="DODGE" and not out.safe_projection then
                reason="reduce-exposure/"..reason
            end
            result.response, result.reason = response, reason
            e.response = response
            event(e, "BURSTER_DEFENSE_SELECTED", reason, { selected = response, safe_projection = result.escape_proven == true })
            return result
        end
        if not fresh(rec, now) then return finish("NO_SAFE_ACTION_PROVEN", "stale-or-dead-threat") end
        if manual(now) then return finish("NO_SAFE_ACTION_PROVEN", "manual-ui-or-disabled") end
        if not rec.committed or rec.intersects ~= true then return finish("NO_THREAT", "no-committed-intersection") end
        out, why = escape(ctx, rec, now)
        result.escape, result.escape_proven = out, out and out.safe_projection == true
        if phase == "EXPLOSION_OBSERVED" then return finish("NO_SAFE_ACTION_PROVEN", "explosion-already-observed") end
        if phase == "EXPLOSION_ARMED" or e.accepted or stagger and (tonumber(stagger.num_triggered_staggers) or 0) > 0
            or mod._burster_push_attempted98 and mod._burster_push_attempted98[rec.unit] then
            return finish(out and "DODGE" or "NO_SAFE_ACTION_PROVEN", out and "armed-or-previous-push-escape-only" or why)
        end
        if out and out.safe_projection and positive(out.duration) and positive(e.tti) and out.duration<e.tti then
            return finish("DODGE", "outward-projection-before-impact")
        end
        -- A pending dodge is neither a native movement nor a promise of safety.
        -- Compare the current contact independently of a later escape.
        local proof = timing and s._burster_push_profile_proven97(timing) == true
        result.native_profile = proof
        if (phase ~= "LUNGE_COMMITTED" and phase~="APPROACH_INTERCEPT") or not proof then
            return finish("DODGE", "push-profile-or-incoming-phase-unavailable")
        end
        local contact = contact_time(timing, ws)
        -- A native-admitted immediate ranged Push has no windup field.
        local wait = timing and (timing.start_wait or 0)
        if not number(wait) or wait < 0 or not number(contact) or contact < 0 then return finish("DODGE", "push-contact-time-unknown") end
        local left = s._remaining_defense_tti14617(rec, now)
        local step = s._fixed_step()
        local attack = wait + contact + step
        local velocity = type(s._enemy_velocity) == "function" and s._enemy_velocity(rec.unit)
        local ppos, epos = s._unit_position(ctx.unit), s._unit_position(rec.unit)
        local incoming = ppos and epos and s._safe_normalize(s._horizontal(ppos - epos))
        local closing = incoming and velocity and s.Vector3.dot(s._horizontal(velocity), incoming)
        -- Native push can itself arm a fuse. Do not start one against a
        -- stationary, passing, recovering or already staggered bomber. A
        -- whole dodge need not fit *inside* the shortened stagger.
        if not (number(closing) and closing>.5) then return finish("DODGE","no-incoming-motion") end
        if not positive(left) or attack>=left or e.fuse_left and attack>=e.fuse_left then
            return finish("DODGE","contact-after-impact")
        end
        if other_urgent(rec,now,attack) then return finish("DODGE","earlier-other-threat") end
        if out and out.duration and e.fuse_left and out.duration<e.fuse_left
            and attack+out.duration>=e.fuse_left and out.end_radius>blast.close_radius then
            return finish("DODGE","push-would-spend-remaining-escape-time")
        end
        if ws.ranged then
            if not s._ranged_push_geometry25(ctx, timing, rec.unit) then return finish("DODGE", "native-ranged-contact-unavailable") end
        elseif not s._target_in_push_cone(ctx, timing, rec.unit, 0) or not s._geometry_clear(ppos, epos) then
            return finish("DODGE", "native-melee-contact-unavailable")
        end
        return finish(out and "PUSH_THEN_ESCAPE" or "PUSH", "incoming-contact-reassess-after-push")
    end
    function mod._sd_burster_commit27(ctx, ws, rec, now, timing)
        local plan = mod._sd_burster_plan27(ctx, ws, rec, now, timing)
        return plan.response == "PUSH_THEN_ESCAPE" or plan.response == "PUSH"
    end
    function mod._sd_burster_push_input27(ctx, ws, rec, now, timing)
        local c = context(ctx, ws, now)
        if not c or not exact(rec) then return end
        local e = episode(rec, c)
        if e.accepted then return end
        e.accepted, e.accepted_at, e.context = true, now, c
        e.pre_action, e.pre_start, e.pre_context = ws.action_name, ws.action_start_t, ws.action_context_id146
        e.action_name = timing and timing.action_name
        e.contact_action = timing and timing.route and timing.route.contact_action or e.action_name
        e.contact_time = contact_time(timing, ws)
        e.contact_kind = timing and timing.settings and timing.settings.kind
        e.contact_end_native = timing and timing.settings and
            (e.contact_kind == "push" and (timing.settings.damage_time or 0) or timing.settings.damage_window_end)
        e.response, e.weapon = e.response or "PUSH", ws.template_name or ws.template.name
        local bb = s.BLACKBOARDS and s.BLACKBOARDS[rec.unit]
        e.pre_staggers = bb and bb.stagger and tonumber(bb.stagger.num_triggered_staggers)
        state.active = e
        event(e, "BURSTER_PUSH_REQUESTED", "existing-core-push-transaction")
        event(e, "BURSTER_PUSH_INPUT_ACCEPTED", "core-cache-write-only")
    end
    function mod._sd_burster_tick27(ctx, ws, now)
        local e = state.active
        if not e then
            -- The existing arbiter calls this after UI/skill admission. A
            -- proven ranged Push must be compared BEFORE the ordinary Dodge
            -- fallback; otherwise a ready dodge makes the route unreachable.
            local rec = mod._summary and (mod._summary.burster or mod._summary.direct_dodge)
            local c = exact(rec) and context(ctx, ws, now)
            if c and fresh(rec, now) then
                local phase, stagger = observe(rec, c, episode(rec, c))
                local pending = mod._ranged_push_context25
                local age = now - (mod._ranged_push_request_t or now)
                local lifetime = s.CFG.RANGED_PUSH_REQUEST_TTL
                if pending and pending.stage == "hold" then
                    age = number(pending.hold_main_t) and now - pending.hold_main_t or -1
                    lifetime = pending.hold_budget
                end
                if ws.ranged and mod._ranged_push_request and mod._ranged_push_unit == rec.unit
                    and pending and pending.player == c.player and pending.template == c.template
                    and pending.slot == c.slot and pending.handler == c.handler and pending.epoch == c.epoch
                    and pending.generation == c.generation and pending.simulation == c.simulation
                    and age >= 0 and positive(lifetime) and age <= lifetime
                    and not manual(now) and rec.committed and rec.intersects
                    and (phase=="LUNGE_COMMITTED" or phase=="APPROACH_INTERCEPT") and not other_urgent(rec, now, .24)
                    and not (stagger and (tonumber(stagger.num_triggered_staggers) or 0) > 0) then
                    -- Preserve the ORIGINAL finite Core lease. A second render
                    -- scan must not arm a competing Dodge before the parser
                    -- accepts/rejects the already selected ranged transaction.
                    return true
                end
                if ws.ranged and not manual(now) and rec.committed and rec.intersects
                    and s._request_ranged_push(ctx, ws, rec) then return true end
            end
            return false
        end
        local c = context(ctx, ws, now)
        if not same(e.context, c) or manual(now) or now - e.accepted_at > 2.1 then
            event(e, "BURSTER_RESULT_UNKNOWN", "owner-context-ended"); state.active = nil; return false
        end
        e.last_at = now
        local rec = mod._threat_cache and mod._threat_cache[e.unit] or e.rec
        local phase, stagger = observe(rec, c, e)
        local radius, center, origin = blast_geometry(ctx, rec)
        if radius and s.Vector3.distance(s._horizontal(center), s._horizontal(origin)) > radius + .15 then
            event(e, "BURSTER_SAFE_DISTANCE_OBSERVED", "native-center-mass-outside-expanded-explosion-radius",
                { future_safety = "UNKNOWN", damage_avoided = "UNKNOWN" })
            state.active = nil; return false
        end
        if phase == "EXPLOSION_OBSERVED" or not s.HEALTH_ALIVE[e.unit] then
            event(e, "BURSTER_RESULT_UNKNOWN", "explosion-or-target-loss-no-survival-attribution")
            state.active = nil; return false
        end
        local changed = number(ws.action_context_id146) and number(e.pre_context) and ws.action_context_id146 ~= e.pre_context
            or number(ws.action_start_t) and number(e.pre_start) and ws.action_start_t > e.pre_start
        local active_action = ws.action_name == e.contact_action
        if active_action and changed then
            e.native_started = true
            event(e, "BURSTER_NATIVE_PUSH_STARTED", "fresh-native-action-context")
        end
        local local_stagger = stagger and number(e.pre_staggers) and number(stagger.num_triggered_staggers)
            and stagger.num_triggered_staggers > e.pre_staggers and stagger.attacker_unit == ctx.unit
            and stagger.staggered_by_melee_push == true
        if local_stagger then
            e.stagger_observed = true
            event(e, "BURSTER_STAGGER_OBSERVED", "target-native-stagger-from-local-player")
        end
        local ude = s._unit_data(ctx.unit)
        local pushed = ude and ude:read_component("action_push")
        local elapsed = e.native_started and mod.smart_time:native_elapsed(ws, c.fixed)
        local window_done = elapsed and positive(ws.time_scale) and number(e.contact_end_native)
            and elapsed * ws.time_scale > e.contact_end_native + s._fixed_step() * ws.time_scale
        -- has_pushed is native processing evidence, NOT a per-target hit.
        local native_processed = e.native_started and e.contact_kind == "push" and pushed and pushed.has_pushed == true
        local attack_done = e.native_started and not active_action
        if not e.stagger_observed and not native_processed and not window_done and not attack_done then
            if other_urgent(rec, now, e.tti or 0) then
                event(e, "BURSTER_RESULT_UNKNOWN", "earlier-urgent-defense-preempts-push"); state.active = nil; return false
            end
            if not e.native_started and (now-e.accepted_at>.24 or positive(e.tti) and e.tti<=s._fixed_step()*2) then
                mod._force_scan=true
                event(e, "BURSTER_RESULT_UNKNOWN", "native-push-start-not-observed"); state.active = nil; return false
            end
            return true -- retain this finite sequence; never cancel before contact window
        end
        if not fresh(rec, now) then mod._force_scan = true; return false end
        if other_urgent(rec, now, e.tti or 0) then return false end
        if not e.stagger_observed then event(e, "BURSTER_RESULT_UNKNOWN", "push-contact-unobserved-escape-still-required") end
        event(e, "BURSTER_ESCAPE_REQUIRED", "push-does-not-neutralize-explosion")
        if mod._sd_dodge_acknowledged18 and mod._sd_dodge_acknowledged18(e.last_dodge_request,now) then
            event(e, "BURSTER_NATIVE_DODGE_STARTED", "native-dodge-state-for-own-escape-request")
        end
        local ds = s._dodge_state(ctx)
        if ds.dodging or ds.sliding then return true end
        if mod._dodge_request and mod._dodge_request_unit==rec.unit then return true end
        local out = escape(ctx, rec, now)
        local request_rec = rec
        if positive(e.stagger_left) or positive(e.fuse_left) or e.stagger_observed or native_processed then
            -- The scanner's older fuse is not the earlier native stagger-end.
            -- Pass a bounded derived observation through the SAME Dodge API;
            -- its optional argument is a maximum decision window, not a TTI.
            request_rec = {}
            for key, value in pairs(rec) do request_rec[key] = value end
            local remaining=approach.fuse_timer-(now-e.accepted_at)
            if not positive(remaining) and not positive(e.tti) then state.active=nil;return false end
            request_rec.tti=e.tti or remaining
            request_rec.tti_seen_t,request_rec.tti_domain=c.gameplay,"gameplay"
            request_rec.timing_source=e.tti and e.tti_source or "post-push-exposure-estimate"
            request_rec.committed,request_rec.intersects=true,true
            if not mod._sd_burster_radial27(ctx,request_rec,now) then return false end
        end
        if out and s._request_dodge(ctx, request_rec, request_rec.tti) and mod._sd_dodge_receipt18 then
            local sequence=mod._sd_dodge_receipt18.sequence
            if e.last_dodge_request~=sequence then
                e.escape_requests = e.escape_requests + 1; e.last_dodge_request = sequence
            end
            event(e, "BURSTER_ESCAPE_REQUESTED", "existing-native-dodge-owner")
            return true
        end
        return false
    end
    -- The existing Dodge owner uses this same geometry choice at request time.
    -- Other families, historical settings and the normal camera remain intact.
    local previous_choose = s._choose_dodge_direction
    s._choose_dodge_direction = function(ctx, rec, backward)
        if exact(rec) then
            local out = escape(ctx, rec, s._now())
            if out then return { x = out.x, y = out.y } end
            return nil
        end
        return previous_choose(ctx, rec, backward)
    end
    local previous_block_tick = s._sd_block_runtime_tick
    s._sd_block_runtime_tick = function(now, ctx, ws, emergency_preempts)
        if not emergency_preempts and state.active and mod._sd_burster_tick27(ctx, ws, now) then return true end
        return previous_block_tick(now, ctx, ws, emergency_preempts)
    end
    mod._sd_burster_escape27 = escape
    return true
end
return M
