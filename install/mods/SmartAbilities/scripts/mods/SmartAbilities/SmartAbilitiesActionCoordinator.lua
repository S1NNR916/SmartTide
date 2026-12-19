-- SmartAbilities 4.4.48 + HOTFIX54 (v4.7.10.94). Native geometry, safe G impact recheck.
-- Standard F/G remains camera-neutral; never writes health, resources, inventory or backend.
local M = {}
function M.install(mod, h)
    mod._sa_install_complete26 = false
    mod._sa_cadence140 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesCadence")
    assert(type(mod._sa_cadence140) == "table" and type(mod._sa_cadence140.interval) == "function",
        "HOTFIX140 bounded ability polling policy unavailable")
    local P = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPolicy")
    local Input144 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputCommit")
    assert(type(Input144)=="table" and type(Input144.commit)=="function",
        "HOTFIX144 native input transaction helper missing")
    local Shield96 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesBossShield")
    assert(type(Shield96)=="table" and type(Shield96.classify)=="function", "Boss shield policy unavailable")
    -- Shared, read-only policy decides whether native Until Death covers self.
    if mod.smart_until_death24_policy then P.until_death24 = mod.smart_until_death24_policy end
    local Sensors = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesSensors")
    assert(type(Sensors)=="table" and type(Sensors.read)=="function", "SmartAbilities sensors unavailable")
    local SB = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPenanceBallistics")
    local PV = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesPenanceView")
    local GrenadeTurn14621=mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesGrenadeTurn")
    assert(type(GrenadeTurn14621)=="table" and type(GrenadeTurn14621.step)=="function",
        "HOTFIX146_21 bounded native-camera G turn unavailable")
    local DEBUG_AOE116=false -- opt-in only; no extra gameplay logging in normal use.
    local AoE116=mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesAoE")
    assert(type(AoE116)=="table" and type(AoE116.anchors)=="function", "HOTFIX116 grenade point policy missing")
    local Assail46 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesAssail")
    assert(type(Assail46)=="table" and type(Assail46.step)=="function"
        and type(Assail46.restore_decision)=="function", "HOTFIX46 Assail helper unavailable")
    local Claw38 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesClaw")
    assert(type(Claw38) == "table" and type(Claw38.select_weakspot) == "function",
        "HOTFIX38 Claw weakspot and diagnostic module unavailable")
    local Claw142 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesClawState")
    assert(type(Claw142)=="table" and type(Claw142.observe)=="function"
        and type(Claw142.steer)=="function", "HOTFIX142 native Chordclaw tracker missing")
    local Resource142 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesResource")
    assert(type(Resource142)=="table" and type(Resource142.observe)=="function"
        and type(Resource142.priority_bonus)=="function", "HOTFIX142 resource policy missing")
    local Claw143 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesClawRetarget")
    assert(type(Claw143)=="table" and type(Claw143.window)=="function"
        and type(Claw143.choose)=="function", "HOTFIX143 Chordclaw native retarget policy unavailable")
    local Claw87 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesClawTarget")
    assert(type(Claw87)=="table" and type(Claw87.fallback)=="function"
        and type(Claw87.can_focus_boss)=="function", "HOTFIX87 Chordclaw point policy missing")
    assert(type(P) == "table" and P.step and P.prioritize_emergency71, "SmartAbilities policy missing")
    P.set_resource142(Resource142)
    local Psyker = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartPsykerPlanner")
    P.psyker_planner = Psyker
    local BossBurst86 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesBossBurst")
    assert(type(BossBurst86) == "table" and type(BossBurst86.retry_gap) == "function"
        and type(BossBurst86.fast_scan) == "function", "HOTFIX86 BossBurst policy unavailable")
    local Retry71 = mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesRetry")
    assert(type(Retry71) == "table" and type(Retry71.new) == "function", "SmartAbilities retry module unavailable")
    local retry71 = Retry71.new()
    local Effect73=mod:io_dofile('SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesEffect')
    assert(Effect73 and type(Effect73.new)=='function','SmartAbilities Effect73 unavailable')
    mod._sa_effect73=Effect73.new()
    local observer_owner=setmetatable({},{__mode='v'})
    local observer_bound=false
    local observer_epoch=0
    local function retire_observer_owner()
        observer_owner.targeting,observer_owner.ability=nil,nil
        observer_owner.extensions,observer_owner.session=nil,nil
        observer_bound=false
        observer_epoch=observer_epoch+1
    end
    -- Local, bounded NATIVE evidence trail for F/G across all classes.
    -- No player/unit identifiers, target locations or whitelist values.
    -- Only record a transaction phase transition; no per-frame trace.
    local bridge_ring146={}
    local bridge_counts146={}
    local bridge_seq146=0
    local bridge_detail24=false
    local bridge_saved24={}
    local bridge_status24={ABILITY_SELECTED="ABILITY_PLANNED",ABILITY_SAVED="SAVE",
        INPUT_REQUESTED="INPUT_REQUESTED",NATIVE_INPUT_COMMITTED="INPUT_ACCEPTED",
        INPUT_REJECTED="INPUT_REJECTED",NATIVE_ACTION_OBSERVED="NATIVE_ACTION_STARTED",
        NATIVE_RESOURCE_OBSERVED="RESOURCE_SPENT",LOCAL_PROFILE_OBSERVED="LOCAL_ONLY",
        REGENERATION_OBSERVED="OBSERVED",
        TRANSACTION_FINISHED="CLEANUP"}
    bridge_status24.G_REQUESTED="INPUT_REQUESTED"
    bridge_status24.G_EQUIP_ACCEPTED="INPUT_ACCEPTED"
    bridge_status24.G_ITEM_WIELDED="G_ITEM_WIELDED"
    bridge_status24.G_THROW_INPUT_ACCEPTED="INPUT_ACCEPTED"
    bridge_status24.G_NATIVE_THROW_STARTED="NATIVE_ACTION_STARTED"
    bridge_status24.G_NATIVE_RELEASE_OBSERVED="NATIVE_RELEASE_OBSERVED"
    bridge_status24.G_RESOURCE_SPENT="RESOURCE_SPENT"
    function mod._sa_native_bridge_detail146(enabled)
        if type(enabled)=="boolean" then bridge_detail24=enabled end
        return bridge_detail24
    end
    local function bridge_emit146(stage,tx,at,extra)
        local id=tostring(tx and tx.id or 'unknown')
        if not id:match('^[%w_]+$') or #id>64 then id='unknown' end
        if type(at)~='number' or at~=at or at==math.huge or at==-math.huge then return end
        -- One marker per stage and native transaction. It is assigned when
        -- seen in the observation frame, not synthesized by finish().
        if tx and type(tx._sa144_txid)=='number' then
            tx._sa_bridge_stages146=tx._sa_bridge_stages146 or {}
            if tx._sa_bridge_stages146[stage] then return end
            tx._sa_bridge_stages146[stage]=true
        end
        bridge_seq146=bridge_seq146+1
        if #bridge_ring146>=48 then table.remove(bridge_ring146,1) end
        bridge_ring146[#bridge_ring146+1]={phase=stage,id=id,at=at,
            sequence=bridge_seq146,
            transaction=tx and tx._sa144_txid or 0,
            owner_epoch=(tx and tx._sa_bridge_owner_epoch146) or (mod._intent_epoch or 0),
            observer_epoch=mod._intent_epoch or 0}
        local row=bridge_ring146[#bridge_ring146]
        row.status=bridge_status24[stage] or "UNKNOWN"
        row.time_domain="main"
        if bridge_detail24 then
            row.class=tx and tx.def and tx.def.class or "UNKNOWN"
            row.slot=tx and tx.def and tx.def.slot or "UNKNOWN"
            row.decision=stage=="ABILITY_SAVED" and "SAVE" or "USE_NOW"
            row.reason=tx and (tx._sa_finish_reason24 or tx.reason) or "UNKNOWN"
            row.input_owner="SmartCombatCore/SmartAbilities"
            row.admission=tx and tx._sa_admission24 or "UNKNOWN"
            row.preflight_reason=tx and tx._sa_admission_reason24 or "UNKNOWN"
            row.cooldown=tx and tx._sa_cooldown24
            row.charges=tx and tx._sa_charges24
            row.resource=tx and tx._sa_resource24
            row.resource_pool=tx and tx.pool
            row.target_present=tx and tx.target~=nil or false
            row.native_start=tx and tx._sa_native_start24
            row.native_time_domain="fixed"
            row.clock_generation=tx and tx.clock_generation24
            row.simulation_generation=tx and tx.simulation_generation24
            row.effect="UNKNOWN";row.contact="UNKNOWN";row.server_effect="UNKNOWN"
            if type(extra)=="table" and extra.status=="LOCAL_ONLY" then
                row.effect="LOCAL_ONLY";row.profile=extra.profile;row.damage=extra.damage
                row.automatic_attribution="UNKNOWN"
            end
        end
        bridge_counts146[stage]=(bridge_counts146[stage] or 0)+1
    end
    local function bridge_save24(s,why,id)
        if not bridge_detail24 then return end
        for name,a in pairs(s.abilities or {}) do
            if id==nil or name==id then
                local prior=bridge_saved24[name]
                if not prior or prior.reason~=why or s.now<prior.at or s.now-prior.at>=1 then
                    bridge_saved24[name]={reason=why,at=s.now}
                    bridge_emit146("ABILITY_SAVED",{id=name,def=P.snapshot_definition33(s,name),reason=why,
                        _sa_cooldown24=a.cooldown,_sa_charges24=a.charges,_sa_resource24=a.resource,pool=a.pool},s.now)
                end
            end
        end
    end
    local function bridge_observe146(tx,now)
        if not tx then return end
        if tx.action_observed==true then
            bridge_emit146('NATIVE_ACTION_OBSERVED',tx,now)
        end
        if tx.resource_observed==true then
            bridge_emit146('NATIVE_RESOURCE_OBSERVED',tx,now)
        end
    end
    function mod._sa_native_bridge_snapshot146()
        local rows,counts={},{}
        for i=1,#bridge_ring146 do
            local e=bridge_ring146[i]
            rows[i]={}
            for key,value in pairs(e) do rows[i][key]=value end
        end
        for k,v in pairs(bridge_counts146) do counts[k]=v end
        -- NEXT26 exposes the existing sampled policy counters on demand.
        -- No second logger, per-frame scan, or second set of counters.
        local policies={}
        if bridge_detail24 then
            local ids={}
            for id in pairs(mod._sa143_reach or {}) do
                if P.registry[id] then ids[#ids+1]=id end
            end
            table.sort(ids)
            for i=1,math.min(#ids,56) do
                local id=ids[i]
                local r=mod._sa143_reach[id]
                local row={id=id,reasons={}}
                for _,key in ipairs({"scans","ready","ready_combat","candidates","requests",
                    "input_committed","native_action","native_resource","completed"}) do
                    row[key]=tonumber(r[key]) or 0
                end
                local reasons={}
                for why,count in pairs(r.reasons or {}) do
                    if type(why)=="string" and #why<=96 and why:match("^[%w_%-]+$") then
                        reasons[#reasons+1]={reason=why,count=tonumber(count) or 0}
                    end
                end
                table.sort(reasons,function(a,b)
                    return a.count==b.count and a.reason<b.reason or a.count>b.count
                end)
                for j=1,math.min(#reasons,16) do row.reasons[j]=reasons[j] end
                row.omitted_reason_kinds=math.max(0,#reasons-16)
                policies[#policies+1]=row
            end
        end
        return {events=rows,counters=counts,effects=mod._sa_effect73:summary(),detailed=bridge_detail24,
            coordinator_started=mod._sa_install_complete26==true,policy_samples=policies}
    end
    function mod._sa_effect73_report(profile,victim,attacker,damage,result,report44)
        local effect=mod._sa_effect73
        if not attacker or not effect or #effect.pending==0 or not mod._sa_current_owner18(attacker) then return end
        local at=report44 and report44.t or h.now()
        local _,id,_,local_profile24=effect:hit(profile,victim,observer_epoch,damage,result,at,bridge_detail24,report44)
        if local_profile24 then
            bridge_emit146("LOCAL_PROFILE_OBSERVED",{id=id},at,local_profile24)
        end
    end
    function mod._sa_io_ability_effect(facts)
        local feature=get_mod("SmartAbilities")
        if feature and feature:is_enabled() and facts.effect=="pbb_ammo" and mod._sa_current_owner18()
            and mod._sa_effect73:observe_pbb_ammo(facts.amount) then
            bridge_emit146("REGENERATION_OBSERVED",{id="ogryn_ranged_stance"},h.now())
        end
    end
    local E = mod.smart_emergency58
    assert(type(E)=="table" and type(E.evaluate)=="function", "HOTFIX58 emergency core missing")
    P.emergency58_policy=E
    local function load(path)
        local ok, value = pcall(require, path)
        return ok and value or nil
    end
    local HitZone = load("scripts/utilities/attack/hit_zone")
    local WT = load("scripts/settings/equipment/weapon_templates/weapon_templates")
    local AbilityTemplates24 = load("scripts/settings/ability/ability_templates/ability_templates")
    -- R11: the native table raises ferror from its __index on any missing key,
    -- and item-based abilities (Sister beads, banner, drone, syringe, whip;
    -- Arbites drone; grenades, crates) carry inventory_item_name and no
    -- ability_template. rawget never reaches __index: missing = nil.
    local function ability_template_r11(name)
        return type(name)=="string" and type(AbilityTemplates24)=="table"
            and rawget(AbilityTemplates24,name) or nil
    end
    local PlayerConstants24 = load("scripts/settings/player_character/player_character_constants")
    local TalentSettings26 = load("scripts/settings/talent/talent_settings")
    local FixedFrame = load("scripts/utilities/fixed_frame")
    local function native_now_next21()
        if mod.smart_time then return mod.smart_time:now('fixed') end
        if FixedFrame and type(FixedFrame.get_latest_fixed_time)=='function' then
            local ok,t=pcall(FixedFrame.get_latest_fixed_time)
            if ok and type(t)=='number' and t==t and t>=0 and t<math.huge then return t end
        end
        return nil
    end
    local LT = load("scripts/settings/lunge/lunge_templates")
    local Lunge = load("scripts/utilities/player_state/lunge")
    local Nav = load("scripts/utilities/nav_queries")
    local AP = load("scripts/utilities/aim_projectile")
    local PL = load("scripts/settings/projectile_locomotion/projectile_locomotion_templates")
    local finite = P.finite
    local function call(obj, method, ...)
        if not obj or type(obj[method]) ~= "function" then return nil end
        local ok, a, b, c = pcall(obj[method], obj, ...)
        if ok then return a, b, c end
    end
    local function ext(unit, system)
        if not unit or not ScriptUnit then return nil end
        local ok, e = pcall(ScriptUnit.has_extension, unit, system)
        return ok and e or nil
    end
    local function comp(unit, name) return call(ext(unit, "unit_data_system"), "read_component", name) end
    local function forecast_health49(unit,method)
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local api=core and core.smart_api
        if api and api.forecast_native and (not core.is_enabled or core:is_enabled()) then
            return api:forecast_native(unit,'health_system',method)
        end
        return call(ext(unit,'health_system'),method)
    end
    -- COMPONENT_FIELD_GUARD_BEGIN
    -- PlayerUnitDataExtension read components are STRICT metatable proxies: an
    -- unknown member (e.g. locomotion.velocity) throws at `field.type` instead
    -- of returning nil. Check the native schema before indexing a component.
    -- Only called on sampled ability snapshots / geometry, never on every frame.
    local function native_component_field(component, field_name)
        if component == nil or type(field_name) ~= "string" then return nil end
        if type(component) == "table" then
            local config = rawget(component, "__config")
            if type(config) == "table" and config[field_name] == nil then return nil end
        end
        local ok, value = pcall(function() return component[field_name] end)
        if ok then
            local config=type(component)=="table" and rawget(component,"__config")
            local known=type(component)~="table" or (type(config)=="table" and config[field_name]~=nil)
                or (type(component)=="table" and rawget(component,field_name)~=nil)
            return value,known
        end
        return nil,false
    end
    -- COMPONENT_FIELD_GUARD_END
    -- HOTFIX104: use the same safe client-side life check for Chordclaw
    -- geometry, target-gathering and follow-up F. An absent ALIVE cache
    -- entry is not proof that the engine unit is dead.
    local function native_alive(unit)
        if not unit then return false end
        if ALIVE and ALIVE[unit] == true then return true end
        if ALIVE and ALIVE[unit] == false then return false end
        if not Unit or type(Unit.alive) ~= "function" then return false end
        local ok, live = pcall(Unit.alive, unit)
        return ok and live == true
    end
    local function pos(unit)
        if not native_alive(unit) then return nil end
        local ok, v = pcall(Unit.world_position, unit, 1)
        if ok and v and finite(v.x) and finite(v.y) and finite(v.z) then return v end
    end
    local function xyz(v) return v and { x = v.x, y = v.y, z = v.z } or nil end
    local function vec(v) return Vector3(v.x, v.y, v.z) end
    local function n(v, fallback) return finite(v) and v or fallback end
    local function option(key, default)
        local v = mod._smart_setting_get(key)
        if v == nil then return default end
        return v
    end
    local claw_trace = Claw38.new_recorder(function(message)
        if option("smart_claw_telemetry",true) then mod:info("%s", message) end
    end)
    mod._sa_claw_trace = claw_trace
    local function module(name)
        local ok, m = pcall(get_mod, name)
        return ok and m or nil
    end
    local function world()
        local wm = Managers and Managers.world
        if call(wm, "has_world", "level_world") ~= true then return nil end
        local w = call(wm, "world", "level_world")
        return w and World.physics_world(w) or nil
    end
    function mod._sa_current_owner18(expected_unit,bind)
        local player, unit, targeting = mod._registered_targeting_context18()
        local ability = targeting and ext(unit, 'ability_system')
        local state=Managers and Managers.state
        local extensions=state and state.extension
        local session=state and state.game_session
        if mod._active~=true or not ability then
            if observer_bound then mod._sa_context_lost() end
            return nil
        end
        if observer_bound and (observer_owner.targeting~=targeting or observer_owner.ability~=ability
            or observer_owner.extensions~=extensions or observer_owner.session~=session) then
            mod._sa_context_lost()
        end
        if expected_unit and expected_unit~=unit then return nil end
        if bind then
            observer_bound=true
            observer_owner.targeting,observer_owner.ability=targeting,ability
            observer_owner.extensions,observer_owner.session=extensions,session
        end
        return player,targeting
    end
    local function los(pw, a, b)
        if not pw or not a or not b then return false end
        local delta = b - a
        local distance = Vector3.length(delta)
        if distance < 0.05 then return true end
        local ok, hit = pcall(PhysicsWorld.raycast, pw, a, delta / distance, distance,
            "closest", "types", "statics", "collision_filter", "filter_ray_aim_assist_line_of_sight")
        return ok and not hit
    end
    local function assail_point(unit)
        local origin=pos(unit)
        if not origin then return nil end
        if HitZone and HitZone.get_actor_names and HitZone.hit_zone_center_of_mass then
            local actors=HitZone.get_actor_names(unit,"head")
            if type(actors)=="table" and #actors>0 then
                local head=HitZone.hit_zone_center_of_mass(unit,"head",true)
                if head and finite(head.x) and finite(head.y) and finite(head.z) then return head end
            end
        end
        return origin+Vector3(0,0,1.05)
    end
    local function busy()
        if mod._med_tx or mod._v44_tx or mod._voltaic_request or mod._doctrine_request or mod._doctrine_stop_request then return true end
        local s = module("SmartPetCommander")
        if s then
            if s._det_stage or s._flame_auto_stage or s._heal_auto_stage or s._base_skill_auto_stage then return true end
            if s.smartdefense_skill_state then
                local ok, state = pcall(s.smartdefense_skill_state)
                if not ok or state then return true end
            end
        end
        -- SmartOverloads owns emergency Psyker F only, not ordinary tactical F.
        -- The native input hook can consume this rescue request later in the frame.
        local nmo = module("SmartOverloads")
        if nmo and (nmo._sc_fire_request == true or nmo._sc_quell == true
            or (nmo._sc_risk67 and nmo._sc_risk67.imminent == true)) then return true end
        local al = module("AutoLoot")
        if al and al.smart_action_busy then
            local ok, b = pcall(al.smart_action_busy)
            if not ok or b then return true end
        end
        return false
    end
    local function defense(t)
        if mod._survival_input_due14617 then
            local now=t or h.now()
            local push=mod._pending_push
            local pending=push and not push.consumed and finite(push.expires_t) and now<=push.expires_t
            return pending or mod._survival_input_due14617(now)
        end
        return mod._dodge_request or mod._slide_request or mod._parry_request
            or mod._auto_push_request or mod._ranged_push_request or mod._voltaic_request
            or mod._auto_block_required or mod._pending_push ~= nil
    end
    local manual_keys = {
        "combat_ability_pressed", "combat_ability_hold", "grenade_ability_pressed", "grenade_ability_hold",
        "reload", "weapon_reload_pressed", "weapon_reload_hold", "pocketable_ability_pressed", "pocketable_ability_hold", "interact", "interact_pressed", "interact_hold", "wield_1", "wield_2", "wield_3", "wield_4", "wield_5",
        "wield_3_gamepad", "wield_previous", "wield_next", "wield_scroll_up", "wield_scroll_down", "wield_extra",
        "quick_wield", "weapon_extra_pressed", "dodge", "jump", "show_chat", "tactical_overlay",
        -- R8 audit: "sprint"/"sprinting" left this list. Sprint owns
        -- movement, not F/G: native 1.14.3 admits most activations during
        -- sprint (allowed_during_sprint) and normal_state accepts "sprinting".
        -- Only an activation that natively ends the sprint defers to it
        -- (sprint_conflict_r8); "sprint_pressed" is no native input.
    }
    local rule_names = {
        "cryptic_chordclaw_do_quick_stab_combo", "cryptic_chordclaw_do_horizontal_swipe",
        "cryptic_chordclaw_gives_chordclaw_damage_on_use",
        "cryptic_force_field_increased_duration_and_extra_explosion", "cryptic_force_field_limit_damage_taken",
        "cryptic_force_field_generates_arcs_based_on_hits_blocked",
        "cryptic_force_field_generates_capacitance_based_on_hits_blocked",
        "cryptic_arc_grenade_gives_brittleness", "adamant_stance_elite_kills_stack_damage",
        "adamant_stance_ammo_from_reserve",
    }
    local function signature(ctx, names)
        local profile = call(ctx.player, "profile")
        local talents = profile and profile.talents or {}
        local a = { tostring(ctx.archetype), tostring(names.combat_ability), tostring(names.grenade_ability),
            tostring(names.pocketable_ability) }
        for key, value in pairs(talents) do
            if type(value) ~= "table" then a[#a + 1] = tostring(key) .. "=" .. tostring(value) end
        end
        table.sort(a)
        return table.concat(a, ";")
    end
    local function native_range(ctx, kind, ability, def)
        if kind == "drone" then
            local adamant = TalentSettings26 and TalentSettings26.adamant
            local drone = adamant and adamant.blitz_ability and adamant.blitz_ability.drone
            return drone and finite(drone.range) and drone.range > 0 and drone.range or nil
        end
        if kind == "shout" then
            return ability and ability.ability_template_tweak_data and ability.ability_template_tweak_data.forward_range
        end
        if kind == "charge" or kind == "target_dash" or kind == "ogryn_charge" then
            local native_name = (def and def.lunge) or (kind == "charge" and "adamant_charge")
            local template = native_name and LT and LT[native_name]
            if not template or not Lunge or not Lunge.distance then return nil end
            local buff = ext(ctx.unit, "buff_system")
            local ok1, d1 = pcall(Lunge.distance, template, false, buff)
            local ok2, d2 = pcall(Lunge.distance, template, true, buff)
            if not ok1 or not finite(d1) then return nil end
            if not ok2 or not finite(d2) then d2 = d1 end
            return math.max(d1, d2)
        end
    end
    local veteran_effect_buffs18={
        volley_fire_stance={"veteran_combat_ability_stance_master", "veteran_combat_ability_stance_master_increased_duration"},
        veteran_stealth={"veteran_invisibility"},
    }
    local function active_cast_buff18(unit,native,def)
        local tweak=native and native.ability_template_tweak_data
        local name=tweak and tweak.buff_to_add
        local veteran=def.class=="veteran" and native and veteran_effect_buffs18[native.ability_group]
        if type(name)~="string" and not veteran then return false end
        local buff=ext(unit,"buff_system")
        if type(name)=="string" and call(buff,"has_buff_using_buff_template",name)==true then
            return true,call(buff,"buff_start_time",name)
        end
        -- The Veteran action and its on_combat_ability proc apply these buffs
        -- outside buff_to_add. The ability component alone misses their lifetime.
        if veteran then
            for _,effect in ipairs(veteran) do
                if call(buff,"has_buff_using_buff_template",effect)==true then
                    return true,call(buff,"buff_start_time",effect)
                end
            end
        end
        return false
    end

    local function ability_regen18(extension,equipped,pool,stats)
        local native=equipped and equipped[pool]
        if not native or native.only_uses_charges or not stats then return nil end
        local paused=call(extension,"is_ability_resource_regen_paused",pool)
        local updating=call(extension,"should_update_ability_regen",pool)
        local enabled=call(extension,"ability_enabled",pool)
        if type(paused)~="boolean" or type(updating)~="boolean" or type(enabled)~="boolean" then return nil end
        local percent=native.resource_regen_percent_per_second or 0
        local base=native.resource_regen_per_second or 0
        if not finite(percent) or not finite(base) then return nil end
        local maximum=call(extension,"max_ability_resource",pool)
        local drain=call(extension,"get_ability_resource_cost_per_second",pool)
        local balance=call(extension,"remaining_ability_resource",pool)
        if not finite(maximum) or maximum<0 or not finite(drain)
            or not finite(balance) or balance<0 or balance>maximum+.000001 then return nil end
        local natural=not paused and base+percent*maximum or 0
        local flat=stats[pool.."_resource_flat_regen"] or 0
        local factor=stats[pool.."_resource_regen_modifier"] or 1
        local multiplier=stats[pool.."_resource_regen_multiplier"] or 1
        if finite(flat) and finite(factor) and finite(multiplier) then
            -- Native _update_ability_resources gates the actual slope. At cap
            -- with no drain the post-debit slope can still be useful, but is
            -- not a current credit. Do not promise regeneration on a disabled
            -- pool or across an unknown native pause/resume transition.
            local slope=(natural+flat)*factor*multiplier-drain
            if finite(slope) then
                local current=updating and slope or 0
                if balance>=maximum and current>0 or balance<=0 and current<0 then current=0 end
                local forecast=enabled and (updating or balance>=maximum and drain<=0) and slope or nil
                return forecast,maximum,{current=current,updating=updating,paused=paused,
                    drain=drain,enabled=enabled}
            end
        end
    end

    -- OFFLINE52: only the exact Holy G item can share Faith with an already
    -- active, distinct F ability. Native 1.14.1 checks the selected slot's
    -- active lock and live pool, not blanket combat_ability.active. Unknown
    -- identity, resource or readiness still fails closed at both commits.
    function mod._sa_holy_concurrent52(ae,id,slot)
        if id~="dauntless_holy_grenade" or slot~="grenade_ability"
            or call(ae,"is_ability_active",slot)~=false
            or call(ae,"is_ability_active","combat_ability")~=true then return false end
        local equipped=call(ae,"equipped_abilities")
        local own=equipped and equipped[slot]
        local other=equipped and equipped.combat_ability
        local other_name=call(ae,"equipped_ability_name","combat_ability")
        return own~=nil and own.name==id and own.inventory_item_name=="content/items/weapons/player/grenade_holy"
            and call(ae,"equipped_ability_name",slot)==id and own.usage_cost_type=="resource"
            and own.resource_pool_override=="combat_ability" and own.ability_locked_while_active~=true
            and other~=nil and type(other_name)=="string" and other_name~="none" and other_name~=id
            and other.name==other_name and other.usage_cost_type=="resource"
            and call(ae,"get_target_ability_resource_pool","combat_ability")=="combat_ability"
            and call(ae,"get_target_ability_resource_pool",slot)=="combat_ability"
            and call(ae,"uses_ability_charges",slot)==false
            and call(ae,"ability_enabled",slot)==true and call(ae,"can_use_ability",slot)==true
    end
    local function abilities(ctx)
        local ae = ext(ctx.unit, "ability_system")
        local equipped = call(ae, "equipped_abilities")
        local stats=call(ext(ctx.unit,"buff_system"),"stat_buffs")
        local result, names = {}, {}
        -- Only this Dauntless passive competes with the shared Faith pool.
        -- Current F/G affordability below remains native, not a forecast.
        local passive_corruption51=ctx.archetype=='dauntless'
            and Resource142.passive_corruption51(ctx.unit,ae,TalentSettings26) or nil
        local tx24=mod._sa_tx
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        local shared=core and (not core.is_enabled or core:is_enabled()) and core.smart_api
        local function resource52(method,pool)
            if shared and shared.forecast_ability52 and not tx24 then
                return shared:forecast_ability52(ctx.unit,method,pool,false)
            end
            return call(ae,method,pool)
        end
        for _, slot in ipairs({ "combat_ability", "grenade_ability", "pocketable_ability" }) do
            local id = call(ae, "equipped_ability_name", slot)
            names[slot] = id
            local d = P.resolve_definition33(id,ctx.archetype,slot)
            if d then
                local native = equipped and equipped[slot]
                local pool = call(ae, "get_target_ability_resource_pool", slot)
                local active = call(ae, "is_ability_active", slot)
                local native_active24 = active
                local uses_charges38=call(ae,"uses_ability_charges",slot)
                local resource_kind38=native and uses_charges38==true and "charges"
                    or native and uses_charges38==false and native.usage_cost_type=="resource" and "resource" or nil
                local native_slot24 = (slot=="pocketable_ability" or d.dynamic_slot) and call(ae, "get_slot_name", slot) or nil
                local slot_config24 = PlayerConstants24 and PlayerConstants24.slot_configuration
                    and PlayerConstants24.slot_configuration[native_slot24]
                local pressed24 = slot_config24 and slot_config24.wield_inputs
                    and slot_config24.wield_inputs.pressed
                local native_input_key24 = slot == "pocketable_ability" and type(pressed24) == "table"
                    and pressed24[1] or nil
                -- Sample the native action from input issue through settlement.
                -- Planning captures its pre-input identity at commit.
                local needs_native_action24=tx24 and tx24.id==id and tx24._sa_input_issued==true
                    and not d.weapon
                    and d.kind~="item_quick" and d.kind~="quick_flash"
                local native_action24=needs_native_action24 and comp(ctx.unit,slot.."_action") or nil
                local cast_buff,buff_started=active_cast_buff18(ctx.unit,native,d)
                if cast_buff then
                    active = true -- Native shield / stance still running after the cast animation.
                end
                if d.kind=="item_inject" and call(ext(ctx.unit,"buff_system"),"has_keyword","syringe")==true then
                    active=true
                end
                -- NEXT26: deployed Nuncio uses an externally controlled aura,
                -- not ability_template_tweak_data.buff_to_add. Avoid replacing
                -- an already useful local aura. This is not native start proof:
                -- native_active24 retains the original ability component value.
                if d.kind == "drone" then
                    local buff = ext(ctx.unit, "buff_system")
                    if call(buff, "has_buff_using_buff_template", "adamant_drone_base_buff") == true
                        or call(buff, "has_buff_using_buff_template", "adamant_drone_improved_buff") == true then
                        active = true
                    end
                end
                -- Native item association: F/G item templates are not guaranteed
                -- to share the ability ID or to live in WeaponTemplates directly.
                local native_item = native and (native.inventory_item_reference or native.inventory_item_name)
                local native_item_ok = not d.native_item or native_item == d.native_item
                local prayer_known33,prayer_range33
                if d.kind=="dauntless_prayer" then
                    local buff=ext(ctx.unit,"buff_system")
                    local base=call(buff,"has_buff_using_buff_template","dauntless_prayer")
                    local empowering=call(buff,"has_buff_using_buff_template","dauntless_empowering_prayer")
                    local holy=call(buff,"has_buff_using_buff_template","dauntless_prayer_holy")
                    local healing=call(buff,"has_buff_using_buff_template","dauntless_ability_prayer_healing")
                    prayer_known33=type(base)=="boolean" and type(empowering)=="boolean" and type(holy)=="boolean" and type(healing)=="boolean"
                    local shared_active=call(ae,"is_ability_active","combat_ability")
                    if not prayer_known33 or type(shared_active)~="boolean" then active=nil
                    -- The longer Empowering/Holy variants are not a continuation
                    -- of the base protection. Native active and base buff own
                    -- protection admission; remaining variants are not invented immunity.
                    else active=base or shared_active end
                    local native_prayer=TalentSettings26 and TalentSettings26.dauntless and TalentSettings26.dauntless.abilities.prayer
                    prayer_range33=native_prayer and native_prayer.radius
                end
                local whip143
                if id=="dauntless_whip" then
                    local tpl=WT and WT[d.weapon]
                    local swing=tpl and tpl.actions and tpl.actions.action_whip_left
                    local focused=call(ext(ctx.unit,"talent_system"),"has_special_rule","dauntless_ability_whip_focused_attacks")
                    -- Native has_special_rule returns nil for an absent talent.
                    whip143=swing and (focused and swing.focused_attack or swing)
                end
                if d.dynamic_slot then
                    -- Preserve the shared active guard for Prayer and unknown
                    -- routes. The exact Holy G item has a separate native slot
                    -- admission despite sharing the combat resource pool.
                    local shared_active=call(ae,"is_ability_active","combat_ability")
                    if type(active)~="boolean" or type(shared_active)~="boolean" then active=nil
                    else active=active or (shared_active and not mod._sa_holy_concurrent52(ae,id,slot)) end
                    native_item_ok=native_item_ok and native and native.name==id
                        and native.usage_cost_type=="resource" and native.resource_pool_override=="combat_ability"
                        and pool=="combat_ability" and native_slot24=="slot_"..slot
                        and uses_charges38==false
                end
                local stance_vent
                if id=="psyker_overcharge_stance" and native and native.ability_template==id then
                    local template=ability_template_r11(id)
                    local stance=template and template.actions and template.actions.action_stance_change
                    local rule=stance and stance.vent_warp_charge_special_rule
                    if stance and stance.kind=="stance_change" and type(rule)=="string"
                        and finite(stance.vent_warp_charge) and stance.vent_warp_charge>0
                        and call(ext(ctx.unit,"talent_system"),"has_special_rule",rule)==true then
                        stance_vent=stance.vent_warp_charge
                    end
                end
                local regen,max_resource,renewal44
                if type(pool)=="string" then regen,max_resource,renewal44=ability_regen18(ae,equipped,pool,stats) end
                if resource_kind38=="resource" and type(pool)=="string" then
                    max_resource=call(ae,"max_ability_resource",pool)
                end
                local resource_cost=call(ae,"get_ability_resource_cost_per_use",slot)
                local free_use=call(ext(ctx.unit,"buff_system"),"has_keyword","free_ability_use")
                local payment=Resource142.renewable_throw_payment(id,native,slot,pool,stats,resource_cost)
                if native and native.usage_cost_type=="resource" and finite(resource_cost) and resource_cost>=0 then
                    payment=resource_cost -- native usage payment ignores pool consumption modifiers
                end
                if free_use==true and payment~=nil and payment~=false then payment=0 end
                local pool_enabled103=type(pool)=="string" and call(ae,"ability_enabled",pool)
                local charges,max_charges
                local charge_missing103,charge_cost103,charge_fractional103
                if pool_enabled103==true then
                    if resource_kind38=="charges" then
                        -- Periodic talents can credit a charge independently of the continuous pool forecast.
                        charges=call(ae,"remaining_ability_charges",pool)
                        max_charges=call(ae,"max_ability_charges",pool)
                        charge_fractional103,charge_cost103=call(ae,"get_num_ability_charges_to_use",slot)
                        if renewal44 and renewal44.updating and finite(charges) and finite(max_charges)
                            and charges<max_charges and not native.only_uses_charges then
                            charge_missing103=call(ae,"missing_ability_resource_until_next_charge",slot)
                            if not finite(charge_missing103) or charge_missing103<0 then charge_missing103=nil end
                        end
                    else
                        charges=resource52("remaining_ability_charges",pool)
                        max_charges=resource52("max_ability_charges",pool)
                    end
                    if not finite(charges) or not finite(max_charges) or charges<0
                        or max_charges<0 or charges>max_charges then charges,max_charges=nil,nil end
                end
                local periodic_seconds
                if slot=="grenade_ability" and pool==slot and pool_enabled103==true
                    and native and native.only_uses_charges and resource_kind38=="charges" then
                    local source,period=Resource142.periodic_source(id,TalentSettings26)
                    if source and call(ext(ctx.unit,"buff_system"),"has_buff_using_buff_template",source)==true then
                        periodic_seconds=period
                    end
                end
                -- R8 audit: does THIS activation natively end a sprint? Native
                -- PlayerCharacterStateSprinting._abort_sprint: abort_sprint, or
                -- a kind in ActionHandlerSettings.abort_sprint when abort_sprint
                -- is unset; a character_state_change (lunge) leaves sprinting.
                -- Inspect is never started here. Unknown templates keep the veto.
                local sprint_key_r8=tostring(native and native.ability_template).."|"..tostring(d.weapon)
                local sprint_cache_r8=mod._sa_sprint_conflict_r8 or {}
                mod._sa_sprint_conflict_r8=sprint_cache_r8
                local sprint_conflict_r8=sprint_cache_r8[sprint_key_r8]
                if sprint_conflict_r8==nil then
                    local ok_ahs,ahs=pcall(require,"scripts/settings/action/action_handler_settings")
                    local abort_kinds={}
                    for _,kind in ipairs(ok_ahs and type(ahs)=="table" and type(ahs.abort_sprint)=="table" and ahs.abort_sprint or {}) do
                        if kind~="inspect" and kind~="inspect_3p" then abort_kinds[kind]=true end
                    end
                    local known=false
                    sprint_conflict_r8=false
                    for _,tpl in ipairs({native and ability_template_r11(native.ability_template) or false,
                            d.weapon and WT and WT[d.weapon] or false}) do
                        local actions=type(tpl)=="table" and tpl.actions
                        if type(actions)=="table" then
                            known=true
                            for _,action in pairs(actions) do
                                if type(action)=="table" and action.override_allow_during_sprint~=true
                                    and (action.abort_sprint==true
                                        or (action.abort_sprint==nil and abort_kinds[action.kind])
                                        or action.kind=="character_state_change") then
                                    sprint_conflict_r8=true
                                end
                            end
                        end
                    end
                    if not ok_ahs or not known then sprint_conflict_r8="unknown" end
                    sprint_cache_r8[sprint_key_r8]=sprint_conflict_r8
                end
                result[id] = {
                    sprint_conflict_r8=sprint_conflict_r8~=false,
                    periodic_seconds=periodic_seconds,
                    slot = slot, active = active, native_item_ok = native_item_ok,
                    resolved_definition33=d.dynamic_slot and d or nil,
                    whip_range143=whip143 and whip143.shout_range,
                    whip_dot143=whip143 and whip143.shout_dot,
                    banner_active143=id=="dauntless_banner" and call(ext(ctx.unit,"buff_system"),
                        "has_buff_using_buff_template","dauntless_banner_buff"),
                    drone_radius143=id=="dauntless_buff_drone" and TalentSettings26 and TalentSettings26.dauntless
                        and TalentSettings26.dauntless.abilities.buff_drone.proximity_check_params.proximity_radius,
                    resource_kind33=d.dynamic_slot and resource_kind38 or nil,
                    resource_kind38=resource_kind38,
                    prayer_active_known33=prayer_known33,
                    stance_vent = stance_vent,
                    native_active24 = native_active24, native_slot24 = native_slot24,
                    native_input_key24 = native_input_key24,
                    native_template24 = native and native.ability_template,
                    renewable_native11 = native and not native.only_uses_charges
                        and finite(native.resource_regen_per_second) and native.resource_regen_per_second>0,
                    focus_refill11 = native and native.ability_group=="broker_focus_stance"
                        and native.ability_template=="broker_focus" and native.required_weapon_type=="ranged"
                        and native.ability_template_tweak_data
                        and ((id=="broker_ability_focus" and native.ability_template_tweak_data.buff_to_add=="broker_focus_stance")
                            or (id=="broker_ability_focus_improved" and native.ability_template_tweak_data.buff_to_add=="broker_focus_stance_improved")) or false,
                    action_template24 = native_action24 and native_component_field(native_action24,"template_name"),
                    action_name24 = native_action24 and native_component_field(native_action24,"current_action_name"),
                    previous_action24 = native_action24 and native_component_field(native_action24,"previous_action_name"),
                    action_start24 = native_action24 and native_component_field(native_action24,"start_t"),
                    action_context24 = native_action24 and native_component_field(native_action24,"action_context_id"),
                    action_end24 = native_action24 and native_component_field(native_action24,"end_t"),
                    action_scale24 = native_action24 and native_component_field(native_action24,"time_scale"),
                    cast_buff18 = cast_buff,
                    cast_buff_started18 = buff_started,
                    ready = type(pool)=="string" and call(ae, "can_use_ability", slot) == true,
                    charges = charges,
                    max_charges = max_charges,
                    native_pool_enabled103 = pool_enabled103,
                    native_charge_cost103 = finite(charge_cost103) and charge_cost103 or nil,
                    native_charge_fractional103 = charge_fractional103,
                    native_resource_to_next_charge103 = charge_missing103,
                    -- Continuous pools use live native balance, never a speculative
                    -- forecast (including ordinary non-Dauntless resource G).
                    resource = resource_kind38=="resource" and call(ae,"remaining_ability_resource",pool)
                        or resource_kind38~="resource" and not d.dynamic_slot and resource52("remaining_ability_resource",pool) or nil,
                    pool = pool,
                    cooldown = native and native.cooldown,
                    regen_per_second = regen, max_resource = max_resource,
                    passive_corruption51=pool=='combat_ability' and passive_corruption51 or nil,
                    native_renewal44=renewal44, native_free_use44=free_use,
                    resource_cost = resource_cost,
                    resource_payment = payment,
                    range = prayer_range33 or native_range(ctx, d.kind, native, d), assessment_radius = 3.0,
                }
            end
        end
        local duplicate=names.combat_ability
        if duplicate and duplicate==names.grenade_ability and P.registry[duplicate]
            and P.registry[duplicate].dynamic_slot then result[duplicate]=nil end
        return result, names, ae
    end
    -- Read-only admission at the existing delegated Core input lane. The
    -- shared API owns F/G; native pocketables use the already defined wield
    -- input on weapon_action. Neither path starts an action or writes a cache.
    function mod._sa_automation_slot12(ctx,id,slot,ae,we,ws,previous)
        local compatibility=mod.smart_api and mod.smart_api:ability_compatibility()
        if not ctx or not mod._sa_current_owner18(ctx.unit) or not compatibility
            or type(compatibility.automation_slot12)~="function" then
            return false,"native-slot-owner-unknown12"
        end
        local ok,allowed,why,stamp=pcall(compatibility.automation_slot12,compatibility,
            id,slot,ctx.unit,ae,we,ws,previous,false)
        if not ok then return false,"native-slot-owner-unknown12" end
        return allowed==true,why,stamp
    end
    local function native_admission24(ctx,def,a,ae,we,fixed_t)
        if not def or not finite(fixed_t) then return nil,"native-clock-unavailable" end
        if def.slot == "pocketable_ability" then
            local key = P.activation_input24(def,a)
            if not key or not a or a.native_item_ok ~= true then return nil,"native-pocketable-unresolved" end
            local result = call(we,"action_input_is_currently_valid","weapon_action","wield",key,fixed_t)
            return result, result == true and "native-pocketable-legal" or "native-pocketable-not-admitted"
        end
        local compatibility = mod.smart_api and mod.smart_api:ability_compatibility()
        if not compatibility or type(compatibility.can_start) ~= "function" then
            return nil,"native-validator-unavailable"
        end
        local ok,result,reason=pcall(compatibility.can_start,compatibility,def and a and a.id24 or nil,
            def.slot,ae,we,fixed_t)
        if not ok or type(result)~="boolean" then return nil,reason or "native-validator-unavailable" end
        return result,reason
    end
    local function input(cache, lookup, index, t, ws, ctx)
        local function yes(k) return h.cache_get(cache, lookup, k, index) == true end
        local manual = false
        local manual_key
        for i = 1, #manual_keys do
            if yes(manual_keys[i]) then manual=true;manual_key=manual_keys[i];break end
        end
        local primary_edge=yes("action_one_pressed") or yes("weapon_extra_pressed")
        local secondary_edge=yes("action_two_pressed")
        local edge = primary_edge or secondary_edge
        -- R8 audit: physical sprint intent (native Sprint.sprint_input reads
        -- "sprinting" held or the "sprint" press) and the key behind a
        -- manual refusal, for bounded attribution only.
        mod._sa_sprint_intent_r8=yes("sprinting") or yes("sprint")
        mod._sa_manual_key_r8=manual_key or (primary_edge and (yes("action_one_pressed")
            and "action_one_pressed" or "weapon_extra_pressed")) or (secondary_edge and "action_two_pressed") or nil
        -- Buffered native edges remain authoritative; a later raw false is
        -- not evidence that an earlier physical edge was synthetic.
        local active=mod._sa_tx
        if active and active.def and active.def.throwable and (manual or edge)
            and not active._sa47_manual_sample then
            active._sa47_manual_sample=true
            mod:info("SMARTFG47 id=%s phase=%s input=%s evidence=native-cache",
                tostring(active.id),tostring(active.phase),tostring(manual_key or
                    (yes("action_one_pressed") and "action_one_pressed" or
                    yes("action_two_pressed") and "action_two_pressed" or "weapon_extra_pressed")))
        end
        -- HF66: physical LPM/RMB remains a takeover, except for a genuine
        -- Psyker G channel whose native attacks require these inputs. A
        -- manually-held physical grenade is always player-owned on LPM.
        local tx = mod._sa_tx
        local cofire = not manual and edge and tx and tx.def
            and tx.def.class == "psyker" and tx.def.slot == "grenade_ability"
            and tx.def.throwable ~= true
        local block=mod._physical_rmb_held
        if mod._physical_rmb_t~=t or type(block)~="boolean" then block=yes("action_two_hold") end
        local ranged65=ws and ws.ranged==true and not ws.melee
            and (ws.slot=="slot_primary" or ws.slot=="slot_secondary")
        local carry65=tx and tx.def and tx.def.kind=="item_inject" and tx._sa_ads_carry65==true
        -- A newly pressed RMB after the inherited hold ended is real input.
        -- No new physical edge may be hidden on the Syringe weapon itself.
        if carry65 and not block then tx._sa_ads_carry65=false;carry65=false end
        local syringe_slot65=ctx and call(ext(ctx.unit,"ability_system"),"equipped_ability_name","pocketable_ability")=="broker_ability_syringe"
        local ads_only65=not manual and not primary_edge and not secondary_edge and not yes("action_one_hold") and block
            and ((ranged65 and syringe_slot65 and (not tx or tx.def.kind=="item_inject")) or carry65)
        if manual or (edge and not cofire and not ads_only65) then mod._sa_manual_t = t end
        local equipment_cancel=manual and (yes("wield_previous") or yes("quick_wield") or yes("wield_next")
            or yes("wield_1") or yes("wield_2") or yes("wield_3") or yes("wield_4") or yes("wield_5")
            or yes("wield_extra") or yes("wield_3_gamepad") or yes("wield_scroll_up") or yes("wield_scroll_down"))
        return manual, edge, yes("action_one_hold"), block,
            equipment_cancel,
            yes("action_one_pressed") or yes("action_one_hold") or yes("action_one_release") or yes("action_one_released"),
            yes("combat_ability_pressed") or yes("combat_ability_hold") or yes("combat_ability_release"),
            ads_only65==true,secondary_edge
    end
    local function base_snapshot(ctx, ws, t, manual, edge, attack, block)
        local aa, names, ae = abilities(ctx)
        local cs = comp(ctx.unit, "character_state")
        local state_name = native_component_field(cs, "state_name")
        local forecast = not mod._sa_tx and mod.smart_api
        local sensor = Sensors.read(ctx.unit, ext(ctx.unit,"health_system"), ext(ctx.unit,"toughness_system"),
            ALIVE, function(unit) return Unit.alive(unit) end, forecast)
        local health, tough = sensor.health, sensor.toughness
        local s = {
            valid = sensor.valid,
            sensor_failure = sensor.failure,
            health_source = sensor.health_source, toughness_source = sensor.toughness_source,
            unit = ctx.unit, class = ctx.archetype, now = t, sample_t = t, abilities = aa,
            signature = signature(ctx, names),
            normal_state = state_name == "walking" or state_name == "sprinting",
            native_lunge = state_name == "lunging",
            health = health, toughness = tough, ui = mod._sg_ui_guard_blocked == true,
            busy = busy(), defense = defense(t), manual = manual or edge,
            structural_manual = manual, attack_edge = edge,
            quiet = mod._sa_manual_t and math.max(0, t - mod._sa_manual_t) or 999, attack_hold = attack, block_hold = block,
            smart_melee_lmb = ws.melee == true and attack == true and block ~= true
                and not manual and not edge and mod._physical_lmb_held==true and mod._physical_rmb_t==t
                and mod._smart_melee_rmb_mode==true and mod._smart_melee_aim_source33
                and mod._smart_melee_aim_source33.unit==ctx.unit and mod._smart_melee_aim_source33.physical==true
                and t>=mod._smart_melee_aim_source33.t and t-mod._smart_melee_aim_source33.t<=.18
                and option("smart_melee_lmb_combo", true) == true
                and mod._smart_melee_manual_guard_latch ~= true,
            forward_move = mod._move_input and mod._move_input.y or 0,
            weapon_slot = ws.slot, weapon_action_name = ws.action_name,
            weapon_native_start_t = ws.action_start_t,
            weapon_native_context_id = ws.action_context_id146,
            weapon_clock_generation = ws.clock_generation,
            weapon_template_name = ws.template and ws.template.name,
            ranged_clip = ws.clip,
            ranged_clip_known = type(ws.max_clip)=="number" and ws.max_clip>0
                and type(ws.clip)=="number" and ws.clip==ws.clip,
            grenade_auto_fov14614 = option("smart_grenade_auto_fov",14),
            rules = {}, enemies = {}, forbidden = {}, allies_near = 0, ally_danger = false,
            downed_allies = {}, penance_claw_chain_deadline = mod._sa_claw_chain_until or 0,
            tti = math.huge, backoff = mod._sa_backoff,
        }
        local melee=mod._sms
        if block and ws.slot=="slot_secondary" and not ws.melee then
            s.ranged_aim_held=native_component_field(comp(ctx.unit,"alternate_fire"),"is_active")==true
        end
        if not mod._sa_tx and ctx.archetype=="zealot" and ws.melee and melee
            and melee.native_melee_timing18 and melee.charge_phase139 and mod._smart_melee_charge_lock then
            local _,_,remaining=melee.native_melee_timing18()
            if finite(remaining) and remaining>.25 then
                s.live_dash_speed_commitment18=melee.charge_phase139(mod._smart_melee_charge_lock,ctx,ws,t)
                    =="EXISTING_COMMITMENT"
            end
        end
        -- Read the current Mortis witness once per existing snapshot. Native
        -- resource/admission remains above; only legal candidate ordering uses it.
        local mortis31=type(get_mod)=='function' and get_mod('SmartMortis')
        if mortis31 and type(mortis31.mortis_adaptation31)=='function' then
            local ok31,view31=pcall(mortis31.mortis_adaptation31,ctx.unit,t)
            if ok31 then s.mortis31=view31 end
        end
        local action = ws.template and ws.template.actions and ws.template.actions[ws.action_name]
        local kind = action and action.kind or ""
        s.reloading = ws.reloading==true
        s.reload_protected19 = ws.reload_protected19==true
            or (mod.smart_api and mod.smart_api:reload_protection19(ctx.unit))==true
        -- Preserve native weapon-busy truth. The compatibility service may
        -- admit ONLY verified non-interrupting F/G on this particular action.
        s.weapon_busy = action and kind ~= "idle" and kind ~= "block" and kind ~= "aim" and kind ~= "zoom" and kind ~= "" or false
        s.ability_parallel = {}
        s.native_start_allowed = {}
        s.automation_slot12 = {}
        local compatibility = mod.smart_api and mod.smart_api:ability_compatibility()
        local fixed_t = native_now_next21()
        s.native_fixed_t = fixed_t
        s.input_epoch = mod._intent_epoch or 0
        local clock24 = mod.smart_time
        s.clock_generation = clock24 and clock24:generation() or ws.clock_generation
        s.simulation_generation = clock24 and clock24:simulation_generation()
            or ws.action_simulation_generation
        local we = ext(ctx.unit,"weapon_system")
        -- An already committed transaction observes current native state and
        -- resources below. A new activation is not proposed in these phases,
        -- so its admission would be unused. Never cache an admission: planning
        -- and every activation commit still ask the current native handler.
        local needs_admission24=not mod._sa_tx or mod._sa_tx.phase=="press"
        for id, ability in pairs(aa) do
            ability.id24 = id
            if needs_admission24 and ability and ability.ready and ability.active==false and compatibility then
                local allowed12,reason12,stamp12=mod._sa_automation_slot12(ctx,id,ability.slot,ae,we,ws)
                s.automation_slot12[id]={allowed=allowed12,reason=reason12,stamp=stamp12}
                local native_ok
                if allowed12 and (type(compatibility.can_start)=="function" or ability.slot=="pocketable_ability") then
                    native_ok=native_admission24(ctx,P.snapshot_definition33(s,id),ability,ae,we,fixed_t)
                    s.native_start_allowed[id]=native_ok
                end
                if allowed12 and s.weapon_busy then
                    if native_ok==true then
                        s.ability_parallel[id]=true
                    elseif native_ok==nil then
                        local ok,allowed=pcall(compatibility.allow_during_weapon_action,
                            compatibility,id,action,ability.slot)
                        if ok and allowed==true then s.ability_parallel[id]=true end
                    end
                end
            end
        end
        -- No new class scanner. Only native SmartCombatCore records may set
        -- the tactical F/G deadline; a suspended scan cannot trigger an old
        -- disabler episode. Preserve legacy fixture compatibility if a test
        -- intentionally lacks the typed scanner freshness accessor.
        local threat_api=mod.smart_api
        -- HOTFIX146: P.finite is a BOOLEAN validator, NEVER a timestamp.
        -- Read the genuine SmartCombatCore accessor once and preserve the
        -- numeric value across the freshness test. Missing/broken typed
        -- scanner timestamps fail closed (no stale F/G threat activation).
        local scan_t=nil
        local scan_accessor=threat_api and type(threat_api.threat_scan_time)=='function'
        if scan_accessor then
            local ok,value=pcall(threat_api.threat_scan_time,threat_api)
            if ok and finite(value) and value>=0 then scan_t=value end
        end
        local scan_fresh=scan_t~=nil and finite(t)
            and t>=scan_t and t-scan_t<=0.25
        local records={}
        if scan_fresh and threat_api and type(threat_api.threats)=='function' then
            local ok,value=pcall(threat_api.threats,threat_api)
            if ok and type(value)=='table' then records=value end
        end
        -- Shared fresh-attack ranking, no second scanner or new F/G owner.
        -- The core arbiter remains responsible for all native input gates.
        local core_owner=type(get_mod)=='function' and get_mod('SmartCombatCore') or nil
        local survival_policy=core_owner and core_owner.smart_survival14608
        local survival_choice=scan_fresh and survival_policy
            and survival_policy.select(records,t,16) or nil
        local sw=survival_choice and survival_choice.record
        if sw and survival_choice.action=='DEFEND_OR_INTERRUPT' then
            s.native_survival_threat14608={family=sw.family,tti=survival_choice.tti,
                evidence='FRESH_SHARED_CORE_SCANNER',observed_at=sw.last_seen_t}
        end
        if scan_fresh and survival_policy and survival_policy.preparation then
            local prep=core_owner._summary and core_owner._summary.windup
            s.survival_windup14609=survival_policy.preparation(prep,t)
            local mission=core_owner._mission_context14608
            s.special_waves14609=mission and mission.name==core_owner._state_mission_name
                and mission.modifiers_known and mission.special_waves14609 or false
        end
        local accepted,earliest=0,nil
        if scan_fresh and threat_api and type(threat_api.local_attack_window14617)=='function' then
            earliest,accepted=threat_api:local_attack_window14617(records,t)
        end
        -- Read all bounded scanner records (not just the first 64) without
        -- acquiring enemies or performing a second raycast. A late-position
        -- Mutant/Hound must remain visible to legal emergency F/G planning.
        -- Independently loaded integrations may expose the record API before
        -- the shared time service is bound.
        if accepted==nil or not (threat_api and threat_api.local_attack_window14617) then
            accepted=0
            for i=1,math.min(#records,192) do
                local rec=records[i]
                local observed=rec and rec.last_seen_t
                if finite(observed) and t>=observed and t-observed<=0.25 and rec.alive~=false
                    and not rec.recovering and rec.phase14609~='RECOVERING'
                    and (rec.family~='melee' or rec.native_target_role14613~='ALLY_CONFIRMED')
                    and rec.committed==true and rec.intersects==true and finite(rec.tti)
                    and rec.tti>0 and rec.tti<=10 then
                    local age=t-observed
                    if rec.tti_domain~=nil then
                        local clock=core_owner and core_owner.smart_time or mod.smart_time
                        age=clock and clock:record_elapsed(rec,t) or nil
                    end
                    local remaining=age and rec.tti-age
                    if remaining and remaining>0 then
                        earliest=math.min(earliest or math.huge,remaining)
                        accepted=accepted+1
                    end
                end
            end
        end
        if earliest then s.tti=earliest end
        -- Scalar diagnostic of the actual production ability snapshot. It is
        -- NOT a native ability start, contact or effect confirmation.
        mod._sa_last_threat_timing146={at=t,scan_t=scan_t,
            scan_fresh=scan_fresh,observed_count=#records,
            accepted_count=accepted,tti=accepted>0 and s.tti or nil,
            evidence='CLIENT_NATIVE_THREAT_READ_ONLY'}
        -- Read the native passive state only for Zealot; unknown is not treated as ready.
        local passive24 = mod.smart_until_death24
        if s.class == "zealot" and passive24 and passive24.read then
            s.until_death = passive24:read(s.class, ctx.unit)
        end
        local te, be = ext(ctx.unit, "talent_system"), ext(ctx.unit, "buff_system")
        for i = 1, #rule_names do s.rules[rule_names[i]] = call(te, "has_special_rule", rule_names[i]) == true end
        if s.class=="cryptic" and aa.arc_grenade then
            local gm=Managers and Managers.state and Managers.state.game_mode
            local settings=call(gm,"settings")
            local talents=call(te,"talents")
            -- Native _apply_talents ignores selected talents in disabled or
            -- force-base mode. Require the exact granted passive, not arc kind.
            s.rules.arc_malfunction19=call(gm,"talents_disabled")==false
                and settings~=nil and not settings.force_base_talents
                and type(talents)=="table" and talents.cryptic_arc_grenades_weapon_malfunction~=nil
        end
        -- Exact live secondary ammo and native reload state, not the fallback
        -- zero in the general weapon-state adapter. Only Broker Focus uses it.
        if needs_admission24 and s.class=="broker" and ws.slot=="slot_secondary"
            and (aa.broker_ability_focus or aa.broker_ability_focus_improved) then
            local ammo=mod.smart_api and call(mod.smart_api,"forecast_ammo52",ctx.unit,false)
            s.focus_ammo_known11=ammo and ammo.slot=="slot_secondary" and finite(ammo.clip)
                and finite(ammo.max_clip) and ammo.clip>=0 and ammo.max_clip>0
                and ammo.clip==ws.clip and ammo.max_clip==ws.max_clip or false
            s.focus_reload11=ws.reloading==true or s.reloading==true
            s.focus_equipment11=we and we._weapons and we._weapons.slot_secondary
            s.focus_timing11=nil
            if s.focus_ammo_known11 and not s.focus_reload11 and s.focus_equipment11 then
                local aiming=module("SmartAiming")
                local read_hint=aiming and aiming.smartdefense_enemy_hint
                if type(read_hint)=="function" and call(aiming,"is_enabled")==true then
                    local ok,hint=pcall(read_hint,ctx,ws,nil,t)
                    local age=ok and hint and finite(hint.normal_at135) and t-hint.normal_at135
                    local fire=hint and hint.normal_fire_action137
                    local interval=hint and hint.normal_shot_interval137
                    local focus_template=ability_template_r11("broker_focus")
                    local activation=focus_template and focus_template.actions and focus_template.actions.action_stance_change
                    if age and age>=0 and age<=.12 and hint.normal_template_ref137==ws.template
                        and hint.normal_unit135==ctx.unit and hint.normal_context137==ws.action_context_id146
                        and hint.normal_start137==ws.action_start_t and fire and not fire.use_charge
                        and finite(fire.ammunition_usage) and fire.ammunition_usage>0
                        and finite(interval) and interval>0 and activation and finite(activation.total_time)
                        and activation.total_time>0 and hint.unit and native_alive(hint.unit) then
                        s.focus_timing11={cost=fire.ammunition_usage,interval=interval,
                            activation_time=activation.total_time,target=hint.unit}
                    end
                end
            end
        end
        if needs_admission24 and s.class=="veteran" and s.ranged_clip_known and s.ranged_clip==0
            and s.weapon_slot=="slot_secondary" and not s.weapon_busy and mod.smart_api
            and (aa.veteran_combat_ability_stance or aa.veteran_combat_ability_stance_improved)
            and call(te,"has_special_rule","veteran_combat_ability_reloads_secondary_weapon")==true then
            local ammo=call(mod.smart_api,"forecast_ammo52",ctx.unit,false)
            s.veteran_native_reload_available=ammo and ammo.slot=="slot_secondary"
                and ammo.clip==s.ranged_clip and finite(ammo.reserve) and ammo.reserve>0
        end
        local profile = call(ctx.player, "profile")
        local talents = profile and profile.talents or {}
        local function learned(name)
            local v=talents[name]
            return v==true or type(v)=="number" and v>0
        end
        s.psyker_shriek_improved = s.abilities.psyker_discharge_shout_improved ~= nil
        s.psyker_shriek_soulblaze = learned("psyker_warpfire_on_shout")
        s.psyker_shriek_debuff = learned("psyker_discharge_damage_debuff")
        -- Exact server-only passive from Darktide 1.13.4, not a guessed buff.
        s.rules.cryptic_coherency_toughness_on_ability =
            learned("cryptic_coherency_toughness_on_ability")
        s.rules.adamant_charge_toughness = (tonumber(talents.adamant_charge_toughness) or 0) > 0
            or call(be, "has_buff_using_buff_template", "adamant_charge_toughness_buff") == true
        -- Current Peril, if available, governs Psyker F decisions; nil never
        -- becomes a fabricated zero-risk cast.
        if forecast and forecast.forecast_peril then
            s.peril = forecast:forecast_peril(ctx.unit)
        else
            s.peril = native_component_field(comp(ctx.unit, "warp_charge"), "current_percentage")
        end
        local res
        if forecast and forecast.forecast_ability52 then
            res=forecast:forecast_ability52(ctx.unit,"remaining_ability_resource","combat_ability")
        else
            res=call(ae,"remaining_ability_resource","combat_ability")
        end
        local max = call(ae, "max_ability_resource", "combat_ability")
        s.capacitance_fraction = finite(res) and finite(max) and max > 0 and res / max or nil
        if s.class == "psyker" and option("smart_psyker_g",true) then
            local return_action=ws.template and ws.template.actions and ws.template.actions.action_wield
            s.weapon_return_time=return_action and n(return_action.total_time,0) or 0
            if aa.psyker_throwing_knives and not s.weapon_busy and not mod._sa_tx
                and s.smart_melee_lmb and melee and melee.reachable_melee_finish then
                if not s.reload_protected19 and mod.smart_api and mod.smart_api.run_family_optional then
                    s.assail_melee_alternative=mod.smart_api:run_family_optional("SmartAbilities.AssailMeleeAlternative21",.003,function(stop)
                        if not stop() then return melee.reachable_melee_finish(ws,ctx,t) end
                    end)
                end
            elseif aa.psyker_throwing_knives and s.weapon_slot=="slot_secondary" and not s.weapon_busy
                and s.ranged_clip_known and s.ranged_clip>0 and not mod._sa_tx then
                local aiming=module("SmartAiming")
                local read_hint=aiming and aiming.smartdefense_enemy_hint
                if type(read_hint)=="function" and call(aiming,"is_enabled")==true then
                    local ok,hint=pcall(read_hint,ctx,ws,nil,t)
                    local age=ok and hint and finite(hint.normal_at135) and t-hint.normal_at135
                    if age and age>=0 and age<=.12 and hint.normal_template_ref137==ws.template
                        and hint.normal_unit135==ctx.unit and hint.normal_context137==ws.action_context_id146
                        and hint.normal_start137==ws.action_start_t and hint.normal_fire_action137
                        and hint.normal_fire_action137.ammunition_usage==1 then
                        s.assail_ranged_alternative={unit=hint.unit,damage=hint.native_damage22,
                            interval=hint.normal_shot_interval137,rounds=s.ranged_clip}
                    end
                end
            end
            s.psyker=Psyker.native_snapshot(ctx.unit,WT,we,ext,comp,function(a,b)
                local pw=world()
                if not pw then return false end
                local start=vec({x=a.x,y=a.y,z=a.z+1})
                local delta=vec({x=b.x,y=b.y,z=b.z+1})-start
                local distance=Vector3.length(delta)
                if distance<=.05 then return true end
                return not PhysicsWorld.raycast(pw,start,delta/distance,distance,
                    "any","collision_filter","filter_chain_lightning_line_of_sight")
            end,ws.action_name)
            s.psyker_model_source=s.psyker and s.psyker.source or "legacy-conservative-fallback"
        end
        -- Snapshot retains ONLY scalars/game units, never temporary engine vectors/components.
        return s
    end
    local function native_boss_shield96(unit)
        if not unit then return "unknown" end
        local ue=ext(unit,"unit_data_system")
        local breed=call(ue,"breed")
        local tough=ext(unit,"toughness_system")
        local template=call(tough,"toughness_templates")
            or (breed and breed.toughness_template)
        -- HOTFIX97: the CLIENT husk has no is_invulnerable() method.
        -- Use the exact replicated field consumed by hud_element_boss_health.lua.
        local replicated_invulnerable = nil
        if breed and breed.can_have_invulnerable_toughness == true then
            local state = Managers and Managers.state
            local gs = state and state.game_session
            local spawner = state and state.unit_spawner
            local session = call(gs, "game_session")
            local object_id = call(spawner, "game_object_id", unit)
            if session and object_id and GameSession and GameSession.game_object_field then
                local ok, value = pcall(GameSession.game_object_field,
                    session, object_id, "is_toughness_invulnerable")
                if ok and type(value) == "boolean" then replicated_invulnerable = value end
            end
            -- A boss whose network shield state cannot be inspected is not a safe
            -- automatic spend while its toughness still exists.
            if replicated_invulnerable == nil
                and (tonumber(call(tough, "current_toughness_percent")) or 0) > 0 then
                replicated_invulnerable = true
            end
        end
        local native_name=breed and breed.toughness_template
        local health=ext(unit,"health_system")
        return Shield96.classify(template,
            call(tough,"current_toughness_percent"),
            replicated_invulnerable == true or call(tough,"is_invulnerable") == true
                or call(health,"is_invulnerable") == true,
            native_name)
    end
    local function qualifying_holy_fire33(position,stop)
        if not position or stop and stop() then return nil end
        local state=Managers.state
        local system=call(state and state.extension,"system","liquid_area_system")
        local results={}
        local found=call(system,"find_liquid_areas_in_position",position,results)
        if found~=results then return nil end
        for i=1,math.min(#results,32) do
            if stop and stop() then return nil end
            local liquid=results[i]
            if call(liquid,"area_template_name")=="renegade_grenadier_fire_grenade"
                and call(liquid,"is_position_inside",position)==true then return true end
        end
        -- No matching host evidence is not proof of no fire on a client.
        return nil
    end
    -- OFFLINE52: typed location-only Holy opportunity. Its identity is the
    -- existing real teammate and original native fire witness, never an NPC.
    -- Light checks may run during a view lease; full native liquid reads are
    -- reserved for opportunity / trajectory validation, not orientation ticks.
    function mod._sa_holy_area_anchor52(tx, placement, require_fire, stop)
        if not tx or not tx.def or tx.def.kind~="holy" or tx.strategy~="holy_area_fire49"
            or tx.target~=nil or stop and stop() then return nil end
        local original=tx.anchor
        local a=placement or original
        local recipient=tx.area_recipient49
        local p=recipient and native_alive(recipient) and pos(recipient)
        if not p or not original or not a
            or not finite(p.x) or not finite(p.y) or not finite(p.z)
            or not finite(original.x) or not finite(original.y) or not finite(original.z)
            or a.x~=original.x or a.y~=original.y or a.z~=original.z
            or Vector3.length_squared(p-vec(original))>4 then return nil end
        if require_fire and (qualifying_holy_fire33(p,stop)~=true
            or qualifying_holy_fire33(vec(original),stop)~=true) then return nil end
        return original
    end
    local function gather(ctx, s, pw, selected_options, stop19, reuse21, capture21, defer21)
        s.syringe_ally143=nil
        s.syringe_turn_r7=nil
        s.holy_area49=nil -- never retain a stale liquid witness
        s._grenade_motion25=nil -- refresh only with this bounded sensor snapshot
        local open = selected_options and selected_options.penance_ids or {}
        -- A confirmed, recently seen native boss reserves F even BEFORE it is in
        -- melee range. Do not invent enemy spawns or reserve for dormant Daemonhosts.
        s.boss_seen = false
        s.boss_nearest = nil
        local eye, facing = h.camera(ctx)
        local feet = pos(ctx.unit)
        if not eye or not facing or not feet or not pw then s.valid = false; return end
        s.self_pos=xyz(feet)
        -- Private to a single synchronous default/penance decision. Reuse
        -- scalar observations, not a native permission or a later-frame cache.
        local stamp21={unit=ctx.unit,player=ctx.player,pw=pw,now=s.now,sample=s.sample_t,
            signature=s.signature,abilities=s.abilities,slot=s.weapon_slot,
            template=s.weapon_template_name,action=s.weapon_action_name,
            start=s.weapon_native_start_t,context=s.weapon_native_context_id,
            clock=s.weapon_clock_generation,simulation=s.simulation_generation,
            epoch=s.input_epoch,fixed=s.native_fixed_t,cache=mod._threat_cache,
            ex=eye.x,ey=eye.y,ez=eye.z,fx=facing.x,fy=facing.y,fz=facing.z,
            px=feet.x,py=feet.y,pz=feet.z}
        local same21=reuse21 and reuse21.stamp
        if same21 then
            for k,v in pairs(stamp21) do if reuse21.stamp[k]~=v then same21=false;break end end
            if same21 then
                for k,v in pairs(reuse21.stamp) do if stamp21[k]~=v then same21=false;break end end
            end
        end
        local shared21=same21 and reuse21 or capture21 and {stamp=stamp21,rows={}} or nil
        local state = Managers.state
        local spawner = state and state.unit_spawner
        local gs = call(state and state.game_session, "game_session")
        local friendly_ids = {}
        local players = call(Managers.player, "players") or {}
        local syringe=s.abilities and s.abilities.dauntless_syringe
        local sighted,syringe_precision_r7
        if syringe and syringe.ready and WT then
            local dash=call(ext(ctx.unit,"talent_system"),"has_special_rule","allow_dash")
            local actions=WT.dauntless_syringe and WT.dauntless_syringe.actions
            local aim=actions and (dash and actions.action_aim_lunge or actions.action_aim_close)
            local template=aim and aim.smart_targeting_template
            local precision=template and template.precision_target
            if precision and finite(precision.max_range) and finite(precision.min_range) then
                syringe_precision_r7=precision
                local ok,hit,point,distance,_,actor=pcall(PhysicsWorld.raycast,pw,eye,facing,precision.max_range,
                    "closest","types","both","collision_filter",precision.collision_filter)
                if ok and hit and actor and finite(distance) and distance>=precision.min_range and los(pw,eye,point) then
                    sighted=Actor.unit(actor)
                end
            end
        end
        local holy49=s.abilities and s.abilities.dauntless_holy_grenade
        local prayer=s.abilities and s.abilities.dauntless_prayer
        local prayer_rules=prayer and prayer.ready==true and prayer.active==false and TalentSettings26 and TalentSettings26.dauntless
            and TalentSettings26.dauntless.abilities.prayer
        local prayer_origin,prayer_forward,prayer_recipients
        local prayer_healing38,prayer_tracker38,prayer_time38
        if prayer_rules then
            prayer_healing38=TalentSettings26.dauntless.abilities.prayer_healing
            prayer_tracker38=Resource142.prayer_healing_tracker38(ctx.unit)
            prayer_time38=FixedFrame and type(FixedFrame.get_latest_fixed_time)=="function" and FixedFrame.get_latest_fixed_time()
            if prayer_tracker38~=nil and prayer_healing38 and finite(prayer_time38) then
                prayer.prayer_healing_opportunity38=Resource142.prayer_healing_opportunity38(
                    ctx.unit,ctx.unit,prayer_healing38,prayer_tracker38,prayer_time38)
            end
            local native_players=call(state and state.player_unit_spawn,"alive_players")
            local fp=comp(ctx.unit,"first_person")
            local rot=native_component_field(fp,"rotation")
            local origin=native_component_field(comp(ctx.unit,"locomotion"),"position")
            if type(native_players)=="table" and #native_players<=8 and rot and origin
                and finite(origin.x) and finite(origin.y) and finite(origin.z) then
                local flat=Vector3.flat(Quaternion.forward(rot))
                if Vector3.length_squared(flat)>0 then
                    prayer_origin=origin;prayer_forward=Vector3.normalize(flat);prayer_recipients={}
                    for i=1,#native_players do
                        local p=native_players[i]
                        if p and p.player_unit then prayer_recipients[p.player_unit]=true end
                    end
                end
            end
        end
        for _, player in pairs(players) do
            if stop19 and stop19() then return false end
            local u = player.player_unit
            local v = pos(u)
            if v then
                local id = call(spawner, "game_object_id", u)
                if id then friendly_ids[id] = true end
                -- An actual live teammate in native hostile fire is a useful
                -- area-only opportunity. No enemy ID, synthetic breed, or
                -- penance result is attached. Alternate views retain this exact anchor.
                if holy49 and holy49.ready==true and u~=ctx.unit and native_alive(u) then
                    local delta=v-eye
                    local distance=Vector3.length(delta)
                    if distance>=2 and distance<=20 and Vector3.dot(facing,delta/distance)>=.85
                        and (not s.holy_area49 or distance<s.holy_area49.distance)
                        and qualifying_holy_fire33(v,stop19)==true then
                        s.holy_area49={x=v.x,y=v.y,z=v.z,distance=distance,recipient=u}
                    end
                end
                if u==sighted and u~=ctx.unit and HEALTH_ALIVE and HEALTH_ALIVE[u] and native_alive(u) then
                    local state_name=native_component_field(comp(u,"character_state"),"state_name")
                    s.syringe_ally143={unit=u,down=state_name=="knocked_down",
                        hp=call(ext(u,"health_system"),"current_health_percent")}
                end
                -- R7 plan step: native Syringe targets only the ally under the
                -- crosshair (precision raycast, filter_player_unit, 0.5-3 m
                -- close or 1-21 m lunge). Offer the best visible wounded or
                -- downed ally the camera can turn onto: downed at any angle
                -- (the Syringe forces the assist), below half health within
                -- 120 degrees, otherwise within 60 degrees.
                if syringe_precision_r7 and u~=ctx.unit and u~=sighted
                    and HEALTH_ALIVE and HEALTH_ALIVE[u] and native_alive(u) then
                    local state_r7=native_component_field(comp(u,"character_state"),"state_name")
                    local hp_r7=call(ext(u,"health_system"),"current_health_percent")
                    local down_r7=state_r7=="knocked_down"
                    if down_r7 or finite(hp_r7) and hp_r7<.95 then
                        local node_r7=Unit.has_node(u,"j_spine") and Unit.node(u,"j_spine")
                        local point_r7=node_r7 and Unit.world_position(u,node_r7)
                            or v+Vector3(0,0,down_r7 and .35 or 1.0)
                        local delta_r7=point_r7-eye
                        local dist_r7=Vector3.length(delta_r7)
                        if finite(dist_r7) and dist_r7>=syringe_precision_r7.min_range
                            and dist_r7<=syringe_precision_r7.max_range then
                            local cos_r7=Vector3.dot(facing,delta_r7/dist_r7)
                            local need_r7=down_r7 and -1.01 or finite(hp_r7) and hp_r7<.5 and -.5 or .5
                            local best_r7=s.syringe_turn_r7
                            if cos_r7>=need_r7 and (not best_r7 or down_r7 and not best_r7.down
                                or down_r7==best_r7.down and (hp_r7 or 1)<(best_r7.hp or 1))
                                and los(pw,eye,point_r7) then
                                s.syringe_turn_r7={unit=u,down=down_r7,hp=hp_r7,turn_r7=true}
                            end
                        end
                    end
                end
                if u ~= ctx.unit and Vector3.length(v - feet) <= 12 then
                    s.allies_near = s.allies_near + 1
                    local cs = comp(u, "character_state")
                    local hp = call(ext(u, "health_system"), "current_health_percent")
                    local player_state = native_component_field(cs, "state_name")
                    if (player_state == "knocked_down" or player_state == "netted" or player_state == "pounced" or player_state == "hogtied")
                        or finite(hp) and hp < 0.3 then s.ally_danger = true end
                    if player_state == "knocked_down" or player_state == "netted" or player_state == "pounced" or player_state == "hogtied" then
                        s.downed_allies[#s.downed_allies+1] = xyz(v)
                    end
                end
                local rules=prayer_rules
                local recipient=u~=ctx.unit and prayer_recipients and prayer_recipients[u] and POSITION_LOOKUP[u]
                if recipient and prayer_origin and prayer_forward and rules and finite(rules.radius) and finite(rules.dot)
                    and finite(recipient.x) and finite(recipient.y) and finite(recipient.z)
                    and native_alive(u) and Vector3.length_squared(recipient-prayer_origin)<=rules.radius^2 then
                    local delta=Vector3.flat(recipient-prayer_origin)
                    local dot=Vector3.length_squared(delta)==0 and 1 or Vector3.dot(Vector3.normalize(delta),prayer_forward)
                    local buff=ext(u,"buff_system")
                    if finite(dot) and dot>=rules.dot and buff and buff._is_server==true then
                        local hp=call(ext(u,"health_system"),"current_health_percent")
                        if finite(hp) and hp<.3 and type(buff._buffs_by_index)=="table"
                            and call(buff,"has_buff_using_buff_template","dauntless_prayer")==false then
                            prayer.prayer_ally_pressure33=true
                        end
                        if prayer_tracker38~=nil and prayer_healing38 and finite(prayer_time38) then
                            local chance=Resource142.prayer_healing_opportunity38(ctx.unit,u,
                                prayer_healing38,prayer_tracker38,prayer_time38)
                            if chance=="REVIVE_WINDOW" or chance and not prayer.prayer_healing_opportunity38 then
                                prayer.prayer_healing_opportunity38=chance
                            end
                        end
                    end
                end
            end
        end
        local local_id = call(spawner, "game_object_id", ctx.unit)
        if local_id then friendly_ids[local_id] = true end
        local beast_rescues=mod.beast_policy and mod.beast_policy:rescues(s.now,ctx.unit) or {}
        if next(beast_rescues) then s.ally_danger=true end
        local candidates = {}
        -- Defensive reaction records refresh less frequently than raw input.
        -- A .22s TTL could drop an entire horde from the 0.35s F/G scans.
        -- Reuse only recently seen, living enemies: never revive stale units.
        for unit, rec in pairs(mod._threat_cache or {}) do
            if stop19 and stop19() then return false end
            if native_alive(unit) and finite(rec.last_seen_t)
                and s.now >= rec.last_seen_t and s.now - rec.last_seen_t <= 0.65 then
                local p = pos(unit)
                if p then
                    local distance = Vector3.length(p - feet)
                    local name = tostring(rec.name or "")
                    local is_daemon = name:find("witch", 1, true) or name:find("daemonhost", 1, true)
                    local core=get_mod("SmartCombatCore")
                    local dh=core and core.daemonhost_policy
                    local active_daemon = is_daemon and dh and dh.attackable(unit) == true
                    local forbidden = is_daemon and not active_daemon
                    if forbidden then s.forbidden[#s.forbidden + 1] = xyz(p) end
                    local sniper = name:find("sniper",1,true) ~= nil
                    -- Long Bomb and other ranged Blitzes need more than 25m.
                    -- Keep hard caps and a bounded LOS budget for performance.
                    local brain_enabled = ctx.archetype == "psyker" and s.abilities
                        and s.abilities.psyker_smite ~= nil
                    local max_d = (ctx.archetype == "zealot" and sniper) and 58
                        or brain_enabled and 48
                        or (s.abilities and next(s.abilities) ~= nil and 42 or 25)
                    if distance <= max_d and not forbidden then
                        local tags = rec.tags or {}
                        -- HF66: boss reservation is set ONLY after current
                        -- static LOS is verified below. No F/G for wall bosses.
                        candidates[#candidates + 1] = {unit = unit, rec = rec, p = xyz(p),
                            distance = distance, daemonhost_active = active_daemon == true}
                    end
                end
            end
        end
        local present={}
        for _,entry in ipairs(candidates) do present[entry.unit]=true end
        local native_lock=s.psyker and s.psyker.native_lock_unit
        if native_lock and not present[native_lock] and native_alive(native_lock) then
            local locked_pos=pos(native_lock)
            local locked_breed=call(ext(native_lock,'unit_data_system'),'breed')
            local locked_name=type(locked_breed)=='table' and tostring(locked_breed.name or '') or ''
            local daemon=locked_name:find('witch',1,true) or locked_name:find('daemonhost',1,true)
            local core=get_mod('SmartCombatCore')
            local daemon_policy=core and core.daemonhost_policy
            local active_daemon=daemon and daemon_policy and daemon_policy.attackable(native_lock)==true
            if locked_pos and type(locked_breed)=='table' and (not daemon or active_daemon) then
                -- Native sticky targeting may outlive the threat-cache TTL
                -- and current camera LOS. Read the real lock, never invent a
                -- reticle target or refresh the global threat cache.
                candidates[#candidates+1]={unit=native_lock,p=xyz(locked_pos),
                    distance=Vector3.length(locked_pos-feet),rec={name=locked_breed.name,
                    tags=locked_breed.tags or {},target_me=true},daemonhost_active=active_daemon==true}
                present[native_lock]=true
            end
        end
        for beast in pairs(beast_rescues) do
            if stop19 and stop19() then return false end
            if not present[beast] then
                local p=pos(beast)
                local d=p and Vector3.length(p-feet)
                if d and d<=42 then
                    -- A rescue boss behind world geometry must not reserve F.
                    candidates[#candidates+1]={unit=beast,p=xyz(p),distance=d,
                        rec=mod._threat_cache and mod._threat_cache[beast]
                            or {name="chaos_beast_of_nurgle",tags={monster=true},target_me=false}}
                end
            end
        end
        local function priority(v)
            local t = v.rec.tags or {}
            local value = v.distance <= 8 and 22 - v.distance or 8 - v.distance * .12
            if v.unit==native_lock then value=value+10000 end
            if beast_rescues[v.unit] then value=value+2000 end
            if v.daemonhost_active then value=value+1000 end -- keep within bounded LOS budget
            if P.ogryn_role(v.rec.name) then value=value+14 end
            if ctx.archetype=="psyker" and v.distance<=48 and s.abilities
                and s.abilities.psyker_smite then
                local name=tostring(v.rec.name or ""):lower()
                if P.ogryn_role(name)=="crusher" or P.ogryn_role(name)=="reaper"
                    or name:find("bulwark",1,true) or name:find("mauler",1,true)
                    or t.monster or t.captain then value=value+30 end
            end
            if t.elite or t.special or t.monster or t.captain then value = value + 8 end
            if v.rec.ranged or t.ranged then value = value + 4 end
            -- Only a fresh native target-unit ID and shoot leaf can promote
            -- sniper team rescue. This affects candidate order, NOT F/G
            -- readiness, LOS, native input ownership or effect attribution.
            local age=tostring(v.rec.name or ''):find('sniper',1,true)
            local seen=tonumber(v.rec.last_seen_t)
            local valid=seen and type(s.now)=='number' and s.now>=seen
                and s.now-seen<=0.25
            if age and valid and (v.rec.native_sniper_phase14613=='AIMING_CONFIRMED'
                or v.rec.native_sniper_phase14613=='FIRING_CONFIRMED') then
                if v.rec.native_target_role14613=='LOCAL_CONFIRMED' then value=value+38
                elseif v.rec.native_target_role14613=='ALLY_CONFIRMED' then value=value+32 end
            end
            if ctx.archetype == "zealot" and tostring(v.rec.name or ""):find("sniper",1,true)
                and v.distance >= 41 then value = value + 24 end
            return value
        end
        table.sort(candidates, function(a, b)
            local pa, pb = priority(a), priority(b)
            return pa == pb and a.distance < b.distance or pa > pb
        end)
        local accepted = 0
        local fire_probes33=0
        -- Bounded top-40 priority sampling of the EXISTING cached records.
        -- At most 36 native LOS-verified targets are passed to policy; four
        -- extra entries beyond the old 32 help preserve valuable legal
        -- fire windows in dense hordes. Never a new broadphase scan.
        for i = 1, math.min(#candidates, 40) do
            if stop19 and stop19() then return false end
            local item = candidates[i]
            local rec, p = item.rec, vec(item.p)
            local tags = rec.tags or {}
            local engaged = rec.target_me == true or rec.committed == true
            if rec.native_target_role14613=='ALLY_CONFIRMED'
                and type(rec.last_seen_t)=='number' and s.now>=rec.last_seen_t
                and s.now-rec.last_seen_t<=0.25
                and (rec.native_sniper_phase14613=='AIMING_CONFIRMED'
                     or rec.native_sniper_phase14613=='FIRING_CONFIRMED') then
                engaged=true
            end
            if not engaged and gs and spawner and GameSession then
                local id = call(spawner, "game_object_id", item.unit)
                if id then
                    local ok, target = pcall(function()
                        if not GameSession.game_object_exists(gs, id) then return nil end
                        if GameSession.has_game_object_field and not GameSession.has_game_object_field(gs, id, "target_unit_id") then return nil end
                        return GameSession.game_object_field(gs, id, "target_unit_id")
                    end)
                    engaged = ok and friendly_ids[target] == true
                end
            end
            -- General tactical abilities should react to imminent local
            -- enemies even BEFORE their first attack is committed. Defense
            -- simulation remains separate and keeps stricter timing rules.
            if not engaged and item.distance <= 10 then engaged = true end
            if item.daemonhost_active or beast_rescues[item.unit] then engaged=true end -- native, not target-id guess
            local enemy_name = tostring(rec.name or ""):lower()
            local ogryn_role = P.ogryn_role(enemy_name)
            local shooter = rec.ranged == true or tags.ranged == true
                or enemy_name:find("gunner",1,true) ~= nil
                or enemy_name:find("rifleman",1,true) ~= nil
                or enemy_name:find("shooter",1,true) ~= nil
                or enemy_name:find("sniper",1,true) ~= nil
                or ogryn_role == "reaper"
            if not engaged and item.distance <= 26 and
                (tags.elite or tags.special or tags.monster or shooter) then
                engaged = true
            end
            -- Exact open objectives may require BEFORE-aggro targets (airburst
            -- horde 8..40m and long-range sniper). No global long-distance auto G.
            if not engaged and ctx.archetype == "veteran"
                and open.veteran_2_unbounced_grenade_kills == true
                and item.distance >= 8 and item.distance <= 40 then
                engaged = true
            end
            if not engaged and ctx.archetype == "zealot"
                and open.zealot_2_stagger_sniper_with_grenade_distance == true
                and enemy_name:find("sniper",1,true) ~= nil
                and item.distance >= 41 and item.distance <= 56 then
                engaged = true
            end
            if engaged then
                local target = p + Vector3(0, 0, 1)
                local delta = target - eye
                local length = Vector3.length(delta)
                local name, action = tostring(rec.name or ""):lower(), tostring(rec.action or ""):lower()
                local hound = name:find("chaos_hound",1,true) ~= nil
                    or name:find("pox_hound",1,true) ~= nil
                    or name:find("poxhound",1,true) ~= nil
                local pounce = hound and (comp(item.unit, "pounce") or comp(item.unit, "pounce_state"))
                local airborne = pounce and pounce.started_leap == true
                local preparing = hound and (action:find("pounce",1,true) ~= nil
                    or action:find("leap",1,true) ~= nil)
                local prior21=shared21 and same21 and shared21.rows[item.unit]
                local reused21=prior21 and prior21.rec==rec and prior21.action==action
                    and prior21.x==p.x and prior21.y==p.y and prior21.z==p.z
                    and prior21.daemonhost_active==item.daemonhost_active
                    and native_alive(item.unit)
                local whip_dot,whip_forward
                if s.abilities.dauntless_whip then
                    local flat=Vector3.flat(facing)
                    local offset=Vector3.flat(p-feet)
                    local f,l=Vector3.length(flat),Vector3.length(offset)
                    if f>0 then
                        whip_forward=Vector3.dot(flat/f,offset)
                        whip_dot=l>0 and whip_forward/l or 1
                    end
                end
                local e = {
                    whip_dot=whip_dot,whip_forward=whip_forward,
                    unit = item.unit, name = name, alive = true, engaged = true,
                    visible = reused21 and prior21.visible or (not reused21 and los(pw, eye, target)) or false,
                    beast_rescue = beast_rescues[item.unit]~=nil,
                    x = p.x, y = p.y, z = p.z, distance = item.distance,
                    dot = length > 0 and Vector3.dot(facing, delta / length) or 1,
                    elite = tags.elite == true, special = tags.special == true,
                    crusher = ogryn_role == "crusher",
                    bulwark = name:find("bulwark",1,true) ~= nil,
                    mauler = name:find("mauler",1,true) ~= nil,
                    reaper = ogryn_role == "reaper",
                    health_fraction = nil, health = nil,
                    monster = tags.monster == true or tags.captain == true
                        or item.daemonhost_active == true,
                    daemonhost_active = item.daemonhost_active == true,
                    ogryn = tags.ogryn == true or name:find("ogryn",1,true) ~= nil
                        or ogryn_role ~= nil
                        or name:find("bulwark",1,true) ~= nil,
                    ranged = rec.ranged == true or tags.ranged == true
                        or name:find("gunner",1,true) ~= nil
                        or name:find("rifleman",1,true) ~= nil
                        or name:find("shooter",1,true) ~= nil
                        or name:find("shotgunner",1,true) ~= nil
                        or name:find("sniper",1,true) ~= nil
                        or ogryn_role == "reaper",
                    hard = rec.hard_disabler == true,
                    sniper = name:find("sniper",1,true) ~= nil,
                    -- Reuse fresh native 146_13 Core evidence. A gunner found
                    -- near a teammate is NOT automatically aiming at them.
                    native_target_role14613=rec.native_target_role14613,
                    native_sniper_phase14613=rec.native_sniper_phase14613,
                    native_sample_t14614=rec.last_seen_t,
                    hound = hound == true, pouncing = airborne == true,
                    preparing_pounce = preparing == true,
                    controlled = action:find("stagger", 1, true) ~= nil or action:find("stun", 1, true) ~= nil,
                    forbidden = name:find("poxwalker_bomber", 1, true) ~= nil,
                }
                if reused21 then
                    e.health_fraction,e.health=prior21.health_fraction,prior21.health
                    e.tox_covered11,e.boss_shield_state=prior21.tox_covered11,prior21.boss_shield_state
                    e._extra21=prior21.extra21==true
                end
                if not defer21 and not e._extra21 then
                    e.health_fraction=forecast_health49(item.unit,"current_health_percent")
                    e.health=forecast_health49(item.unit,"current_health")
                end
                if not defer21 and not e._extra21 and s.abilities and s.abilities.broker_tox_grenade and e.visible then
                    local covered=call(ext(item.unit,"buff_system"),"has_buff_using_buff_template",
                        "broker_tox_grenade_in_liquid_buff")
                    if type(covered)=="boolean" then e.tox_covered11=covered end
                end
                -- R5: the Whip's electrocution (dauntless_whip_electrocution,
                -- keyword electrocuted, max_stacks_cap 1, no refresh) cannot be
                -- reapplied while active; the policy prices it from this read.
                if not defer21 and s.abilities and s.abilities.dauntless_whip
                    and type(e.distance)=="number" and e.distance<=8 then
                    local shocked=call(ext(item.unit,"buff_system"),"has_keyword","electrocuted")
                    if type(shocked)=="boolean" then e.electrocuted=shocked end
                end
                if not defer21 then e._extra21=true end
                if not reused21 and e.monster then
                    e.boss_shield_state=native_boss_shield96(item.unit)
                end
                if shared21 and capture21 then
                    shared21.rows[item.unit]={rec=rec,action=action,x=p.x,y=p.y,z=p.z,
                        daemonhost_active=item.daemonhost_active,visible=e.visible,
                        health_fraction=e.health_fraction,health=e.health,tox_covered11=e.tox_covered11,
                        boss_shield_state=e.boss_shield_state,extra21=e._extra21==true}
                end
                if e.visible or item.unit==native_lock then
                    -- No new independent scan: inspect at most four current
                    -- visible hostile anchors for the open native objective.
                    if e.visible and not defer21 and fire_probes33<4 and not e.forbidden
                        and open.dauntless_holy_grenade_extinguish_fire==true and s.abilities.dauntless_holy_grenade
                        and s.abilities.dauntless_holy_grenade.ready==true then
                        fire_probes33=fire_probes33+1
                        e.holy_fire33=qualifying_holy_fire33(p,stop19)
                    end
                    if e.visible and item.distance <= 42 and (e.monster or tags.boss == true or e.beast_rescue) then
                        s.boss_seen = true
                        s.boss_nearest = math.min(s.boss_nearest or item.distance, item.distance)
                    end
                    s.enemies[#s.enemies + 1] = e
                    accepted = accepted + 1
                    if accepted >= 36 then break end
                end
            end
        end
        if stop19 and stop19() then return false end
        -- P1 REV2 9: presence evidence for the shared horde context and its
        -- current phase for ranking only (HORDE_CONTEXT_ONLY, never a veto).
        local horde_api_rev2=mod.smart_api
        if horde_api_rev2 and horde_api_rev2.horde_note_pressure_rev2 then
            local near_rev2=0
            for i=1,#s.enemies do
                local d=s.enemies[i].distance
                if type(d)=="number" and d<=10 then near_rev2=near_rev2+1 end
            end
            pcall(horde_api_rev2.horde_note_pressure_rev2,horde_api_rev2,s.now,near_rev2)
            local ok_rev2,phase_rev2=pcall(horde_api_rev2.horde_phase_rev2,horde_api_rev2,s.now)
            s.horde_rev2=ok_rev2 and phase_rev2 or nil
        end
        if mod.beast_policy then mod.beast_policy:decorate(s) end
        return true,shared21
    end

    local function enrich_gather21(s,shared21,stop)
        -- The baseline threat scan is needed to classify real urgency, current
        -- LOS and boss shield safety. Extra health/effect forecasts are only
        -- read for an actual urgent selection or the shared ordinary scope.
        for _,e in ipairs(s.enemies or {}) do
            if stop and stop() then return false end
            if not e._extra21 then
                if not native_alive(e.unit) then return false end
                e.health_fraction=forecast_health49(e.unit,"current_health_percent")
                e.health=forecast_health49(e.unit,"current_health")
                if s.abilities and s.abilities.broker_tox_grenade and e.visible then
                    local covered=call(ext(e.unit,"buff_system"),"has_buff_using_buff_template",
                        "broker_tox_grenade_in_liquid_buff")
                    if type(covered)=="boolean" then e.tox_covered11=covered end
                end
                e._extra21=true
                local row=shared21 and shared21.rows[e.unit]
                if row then
                    row.health_fraction,row.health=e.health_fraction,e.health
                    row.tox_covered11,row.extra21=e.tox_covered11,true
                end
            end
        end
        return not stop or not stop()
    end

    local function forbidden_near(s, p, radius)
        for i = 1, #s.forbidden do if P.distance_squared(s.forbidden[i], p) < radius * radius then return true end end
        local core=module("SmartCombatCore")
        local dh=core and core.daemonhost_policy
        return not dh or dh.sleeping_near(p,radius)
    end
    local function target_present(s, unit, retain_native_lock)
        for i = 1, #s.enemies do
            local e=s.enemies[i]
            if e.unit==unit and (P.usable(e) or retain_native_lock and s.psyker
                and s.psyker.native_lock_unit==unit) then return e end
        end
    end
    local function corridor(ctx, s, def, pw, virtual_rotation)
        if not Nav or not LT or not Lunge then return false end
        local distance = native_range(ctx, def.kind, nil, def)
        if not finite(distance) or distance < 0 or distance > 24 then return false end
        -- Bound the FULL native lunge, including a target dying before the game consumes it.
        distance = distance + 0.6
        local feet = pos(ctx.unit)
        local _, dir = h.camera(ctx)
        if virtual_rotation then dir = Quaternion.forward(virtual_rotation) end
        if not feet or not dir then return false end
        dir = Vector3(dir.x, dir.y, 0)
        local len = Vector3.length(dir)
        if len < 0.5 then return false end
        dir = dir / len
        local side = Vector3(-dir.y, dir.x, 0)
        local nm = Managers.state and Managers.state.nav_mesh
        local nw, tl = call(nm, "nav_world"), call(nm, "client_traverse_logic")
        if not nw or not tl then return false end
        local start = Nav.position_on_mesh(nw, feet, 0.3, 0.4, tl)
        if not start then return false end
        local previous = start
        for j = 1, math.ceil(distance / 0.65) do
            local d = math.min(distance, j * 0.65)
            local center = feet + dir * d
            local projected = Nav.position_on_mesh(nw, center, 0.35, 0.4, tl)
            if not projected or math.abs(projected.z - previous.z) > 0.4 then return false end
            if not Nav.ray_can_go(nw, previous, projected, tl, 0.35, 0.4) then return false end
            for _, offset in ipairs({ -0.35, 0.35 }) do
                local edge = Nav.position_on_mesh(nw, center + side * offset, 0.35, 0.4, tl)
                if not edge or math.abs(edge.z - projected.z) > 0.35
                    or not Nav.ray_can_go(nw, projected, edge, tl, 0.35, 0.4) then return false end
            end
            if forbidden_near(s, xyz(projected), 4) then return false end
            local hits = PhysicsWorld.linear_sphere_sweep(pw, previous + Vector3(0, 0, 0.9),
                projected + Vector3(0, 0, 0.9), 0.3, 1, "types", "statics",
                "collision_filter", "filter_ray_aim_assist_line_of_sight")
            if hits and hits[1] then return false end
            previous = projected
        end
        return true
    end
    local function throw_template(def, ws, mode)
        local wt = ws and ws.template or WT and WT[def.weapon]
        if not wt or not wt.actions then return nil end
        local overhand = mode == "overhand"
        local verified, graph = SB.native_throw_graph(wt, mode)
        if verified ~= true then return nil end
        local a = wt.actions[graph.aim_action]
        local loco = a.projectile_locomotion_template and PL and PL[a.projectile_locomotion_template]
            or wt.projectile_template and wt.projectile_template.locomotion_template
        if type(loco) == "string" then loco = PL and PL[loco] end
        local chain_key = overhand and "aim_released" or "short_hand_throw"
        local chain = a.allowed_chain_actions and a.allowed_chain_actions[chain_key]
        local minimum = math.max(n(a.minimum_hold_time, 0), n(chain and chain.chain_time, 0)) + 0.06
        return loco, a, minimum
    end
    local function special_fuse(tx, wt)
        local verified = tx.strategy == "airburst" and 1.7 or
            tx.strategy == "sniper_40m" and 1.5 or nil
        if not verified then return nil end
        local native = wt and wt.projectile_template
        local fuse = native and native.damage and native.damage.fuse
        local native_fuse = fuse and fuse.fuse_time
        if not finite(native_fuse) or native_fuse <= 0 or math.abs(native_fuse-verified) > .20 then
            return nil
        end
        return native_fuse -- Native 1.13.4 nested projectile fuse; UNKNOWN fails closed.
    end
    local function grenade_cluster25(s,anchor,radius,flight,stop21)
        if not finite(flight) or flight<=0 then return P.cluster(s,anchor,radius,nil,stop21) end
        -- Final value filter, not a second target scanner. Reuse the existing
        -- bounded candidates and sample each current native velocity once per
        -- sensor snapshot, including repeated camera trajectory probes.
        local sampled=s._grenade_motion25
        if not sampled then sampled={};s._grenade_motion25=sampled end
        return P.cluster(s,anchor,radius,function(e,point,rr)
            if not e.unit then return true end
            local velocity=sampled[e.unit]
            if velocity==nil then
                local current=call(ext(e.unit,"locomotion_system"),"current_velocity")
                if current and finite(current.x) and finite(current.y) and finite(current.z) then
                    velocity={x=current.x,y=current.y,z=current.z}
                else velocity=false end
                sampled[e.unit]=velocity
            end
            -- Unknown motion stays unknown and retains the baseline current
            -- contact test. Prediction can only REMOVE an existing candidate;
            -- it never creates value from a hypothetical approaching enemy.
            if velocity==false then return true end
            local dx=e.x+velocity.x*flight-point.x
            local dy=e.y+velocity.y*flight-point.y
            local dz=e.z+velocity.z*flight-point.z
            return dx*dx+dy*dy+dz*dz<=rr
        end,stop21)
    end
    local function grenade_aim_owned18(tx,ws,fixed)
        local before=tx._sa_grenade_aim18
        if not before or not finite(fixed) or not finite(ws.action_start_t)
            or not finite(ws.action_context_id146) then return false end
        local expected=tx.throw_mode=="overhand" and "action_aim" or "action_aim_underhand"
        local weapon=ext(tx.unit,'weapon_system')
        local component=comp(tx.unit,'weapon_action')
        if not weapon or weapon._action_handler~=before.handler or component~=before.component
            or ws.slot~="slot_"..tx.def.slot or not ws.template or ws.template.name~=tx.def.weapon
            or ws.action_name~=expected or ws.action_start_t<before.fixed-.000001
            or ws.action_start_t>fixed+.000001 or ws.action_context_id146==before.context
            or native_component_field(component,'current_action_name')~=expected
            or native_component_field(component,'used_input')~=before.raw
            or native_component_field(component,'action_context_id')~=ws.action_context_id146
            or native_component_field(component,'start_t')~=ws.action_start_t then return false end
        if before.aim_context then
            return before.aim_context==ws.action_context_id146 and before.aim_start==ws.action_start_t
        end
        before.aim_context,before.aim_start=ws.action_context_id146,ws.action_start_t
        return true
    end

    local function grenade_continuation_anchor18(tx, ws, fixed)
        local anchor=tx.anchor
        if not anchor or not finite(anchor.x) or not finite(anchor.y) or not finite(anchor.z)
            or tx.phase~="aim" or tx.manual_wielded or tx.penance_id or tx.beast_rescue
            or tx.emergency58 or tx.strategy=="airburst" or tx.strategy=="sniper_40m"
            or not AoE116.eligible(tx.def.kind) then return nil end
        if grenade_aim_owned18(tx,ws,fixed) then return anchor end
    end

    local function projectile(ctx, s, tx, ws, pw, current, virtual_rotation, placement, elapsed, stop21)
        if stop21 and stop21() then return false end
        if not AP or not WT then return false end
        local target=target_present(s,tx.target)
        local replenishing_rock=tx.strategy=="replenishing_rock"
        if replenishing_rock and not P.replenishing_rock_target(tx.def,target,s.abilities[tx.id]) then return false end
        local retry=tx._sa_grenade_continuation18
        local area_only49=tx.def.kind=="holy" and tx.strategy=="holy_area_fire49"
        local anchor=placement or (current and retry and retry.placement)
            or target or area_only49 and tx.anchor or current and grenade_continuation_anchor18(tx,ws,native_now_next21())
        if area_only49 then
            if not anchor or not mod._sa_holy_area_anchor52(tx,anchor,true,stop21) then return false end
        end
        if not anchor then return false end
        local loco, aim_action, hold = throw_template(tx.def, current and ws or nil, tx.throw_mode)
        local params = loco and loco.integrator_parameters
        if not params or not aim_action.throw_type then return false end
        local radius, mass, gravity = params.radius, params.mass, params.gravity
        if not finite(radius) or radius <= 0 or radius > 0.5 or not finite(mass) or mass <= 0 or not finite(gravity) or gravity <= 0 then return false end
        local fp = comp(ctx.unit, "first_person")
        local fp_position = native_component_field(fp, "position")
        local fp_rotation = native_component_field(fp, "rotation")
        if not fp_position or not fp_rotation then return false end
        local rot = virtual_rotation or fp_rotation
        local charged = elapsed or ((tx.strategy == "airburst" or tx.strategy == "sniper_40m")
            and math.max(hold, .94) or hold)
        local a = (current and not virtual_rotation) and comp(ctx.unit, "action_aim_projectile")
            or AP.aim_parameters(fp_position, rot, rot, loco, aim_action.throw_type, charged)
        local aim_position = native_component_field(a, "position")
        local aim_direction = native_component_field(a, "direction")
        local aim_speed = native_component_field(a, "speed")
        if not aim_position or not aim_direction or not finite(aim_speed) or aim_speed < 0.1 then return false end
        local start, valid = AP.check_throw_position(aim_position, fp_position, loco, radius, pw)
        if not valid then return false end
        local p, v = start, aim_direction * aim_speed
        local trajectory = loco.trajectory_parameters and loco.trajectory_parameters[aim_action.throw_type]
        local inherit = trajectory and trajectory.inherit_owner_velocity_percentage
        if finite(inherit) and inherit > 0 then
            local movement = comp(ctx.unit, "locomotion")
            -- Native component config uses velocity_current, NOT velocity.
            -- Unknown fields are rejected before strict native __index runs.
            local velocity = native_component_field(movement, "velocity_current")
            if not velocity or not finite(velocity.x) or not finite(velocity.y) or not finite(velocity.z) then return false end
            v = v + velocity * inherit
        end
        local acc = Vector3(0, 0, 0)
        local drag = 0
        if params.drag_coefficient then
            if not finite(params.drag_coefficient) or not finite(params.air_density) then return false end
            drag = 0.5 * params.drag_coefficient * math.pi * radius * radius * params.air_density / mass
        end
        if tx.strategy == "airburst" or tx.strategy == "sniper_40m" then
            local wt = current and ws.template or WT[tx.def.weapon]
            local fuse = special_fuse(tx, wt)
            if not fuse or not params.collision_types or not params.collision_filter then return false end
            local forecast = SB.free_flight(xyz(p), xyz(v),
                { gravity=gravity, drag=drag, radius=radius, fuse=fuse },
                function(first, second, r)
                    if stop21 and stop21() then return true end -- abandon only optional virtual probe
                    local hits = PhysicsWorld.linear_sphere_sweep(pw, vec(first), vec(second), r, 1,
                        "types", params.collision_types, "collision_filter", params.collision_filter)
                    return hits ~= nil and hits[1] ~= nil
                end)
            if not forecast or forbidden_near(s, forecast, 14) then return false end
            local e = target_present(s, tx.target)
            if not e then return false end
            if tx.strategy == "airburst" then
                -- Airburst BEFORE first contact. All five targets must be inside
                -- a small conservative zone. Kills are checked by the server.
                local group = grenade_cluster25(s, forecast, 4, fuse,stop21)
                return not group.incomplete20 and group.total >= 5 and group.unstaggered >= 5
                    and math.abs(forecast.z - e.z) <= 4
                    and P.distance_squared(e, forecast) <= 20.25
            end
            -- Buying Time: sniper must be beyond 40m at the actual check.
            -- We require >=41m at both plan and release; no blind long throw.
            return e.sniper == true and e.distance >= 41
                and P.distance_squared(e, forecast) <= 12.25
        end
        -- Side-effect-free, bounded first-contact forecast. NOT the native damage/bounce
        -- integrator (which can invoke damage/suppression callbacks). Only flat, slow
        -- underhand arrivals are accepted; timed grenades may still bounce after impact.
        local dt = 0.025
        for segment25 = 1, 100 do
            if stop21 and stop21() then return false end
            local next_p = p + v * dt + acc * (0.5 * dt * dt)
            local next_a = v * (-drag * Vector3.length(v)) - Vector3(0, 0, gravity)
            local next_v = v + (acc + next_a) * (0.5 * dt)
            if not params.collision_types or not params.collision_filter then return false end
            local hits = PhysicsWorld.linear_sphere_sweep(pw, p, next_p, radius, 1,
                "types", params.collision_types, "collision_filter", params.collision_filter)
            local hit = hits and hits[1]
            if hit then
                if not hit.position or not hit.normal then return false end
                -- HF66: a krak/rock direct projectile contact on the ACTUAL
                -- selected visible boss is not a flat-ground bounce. Native
                -- PhysicsWorld hit.actor gives Actor.unit(hit.actor); accepting
                -- side normals as ground would be unsafe for frag/fire grenades.
                local target_direct=target_present(s,tx.target)
                if target_direct and target_direct.unit and hit.actor
                    and (tx.def.kind=="krak" or tx.def.kind=="rock")
                    and Actor and type(Actor.unit)=="function" then
                    local ok_actor, hit_unit=pcall(Actor.unit,hit.actor)
                    if ok_actor and hit_unit==target_direct.unit then
                        local impact=xyz(hit.position)
                        if not forbidden_near(s,impact,15) then
                            local group=P.cluster(s,impact,3,nil,stop21)
                            if group.incomplete20 then return false end
                            -- A direct Rock hit against a verified sniper
                            -- or specialist is valuable even without a boss.
                            -- Exact native collision AND the existing safety
                            -- gates remain mandatory; no contact is invented.
                            if P.direct_impact_worthy14614(tx.def,group,target_direct,s) then
                                return true
                            end
                        end
                        return false
                    end
                end
                if replenishing_rock then return false end
                if hit.normal.z < 0.9 then return false end
                -- An overhand grenade uses native ~20 m/s launch speed; the
                -- old short-throw bounce gate (12 m/s) rejected virtually
                -- every legitimate long throw. Retain a tighter landing zone.
                local horizontal=math.sqrt(next_v.x * next_v.x + next_v.y * next_v.y)
                if horizontal > (tx.throw_mode=="overhand" and 23 or 12) then return false end
                local impact = xyz(hit.position)
                local group = grenade_cluster25(s, impact, 3, segment25*dt,stop21)
                if group.incomplete20 then return false end
                if forbidden_near(s, impact, 15) then return false end
                -- An admitted ordinary area throw can retain its original
                -- location if the live first contact still has a safe group.
                local emergency_close=tx.emergency58 and E.worthy_impact(tx.def.kind,s.emergency58,
                    group, s.self_pos and math.sqrt(P.distance_squared(s.self_pos,impact)) or math.huge)
                if P.distance_squared(anchor, impact)>
                    (tx.throw_mode=="overhand" and 4.00 or 12.25)
                    and not emergency_close then return false end
                if tx.beast_rescue then
                    local cap=s.beast_caps and s.beast_caps[tx.id] and s.beast_caps[tx.id][tx.target]
                    -- Use only the native close blast whose impact was projected.
                    -- A first ground contact is still a forecast, not a server hit.
                    return cap and target.beast_rescue and not target.controlled
                        and P.distance_squared(target,impact)<=(math.max(0,cap.close_radius or 0)*.85)^2
                end
                local valuable = group.high >= 2 or group.total >= (tx.def.kind == "mine" and 8 or 7)
                    or (tx.def.kind == "arc" and s.rules.cryptic_arc_grenade_gives_brittleness and group.boss > 0 and group.total >= 3)
                    or (tx.def.kind == "mine" and s.ally_danger and group.high >= 1)
                    or (tx.penance_id == "adamant_cluster_of_enemies_killed_with_grenade"
                        and group.total >= 3 and group.unstaggered >= 3
                        and (group.soft >= 3 or group.weakened >= 3
                            or (group.total >= 4 and group.soft >= 2)))
                    or (P.rescue_pressure(s,impact,3)>=3 and group.unstaggered>=2 and group.total>=2)
                    or group.crusher>=2 or group.reaper>=2 or (group.boss>=1 and group.total>=2)
                    or P.boss_grenade_worthy66(tx.def,group,target,s)
                    or (tx.penance_id == "cryptic_weapon_malfunction_on_elite_ranged" and group.ranged_elites >= 1 and group.unstaggered >= 1)
                -- HOTFIX54: the EXACT same non-Skitarii/non-Psyker tactical
                -- group can pass only after real first-contact geometry. Never
                -- bypass collision, LOS, last-charge reserve or Daemonhost veto.
                if tx.def.kind=="holy" then
                    valuable=P.holy_worthy33(s,group)
                    if tx.strategy=="holy_fire33" or area_only49 then
                        if qualifying_holy_fire33(hit.position,stop21)~=true then return false end
                        -- A verified qualifying liquid is useful even if the
                        -- already selected group is staggered. All preceding
                        -- current target, first-contact and safety gates stand.
                        return true -- forecast, NOT a liquid-clear receipt
                    end
                else
                    valuable = valuable or P.impact_worthy54(tx.def, s, group)
                        or (tx.strategy=="renewable_group" and P.renewable_group(tx.def,group))
                end
                -- HOTFIX58: emergency only after the SAME native ground-contact sweep,
                -- surface normal, forbidden-enemy and target-validity checks.
                valuable = valuable or emergency_close
                if tx.def.kind=="tox" then
                    if group.total>0 and group.tox_known11==group.total and group.tox_new11==0 then
                        return false
                    end
                    -- Identical marginal effect predicate at live native impact.
                    local fresh=P.tox_fresh_opportunity11(group,s)
                    if tx.tox_fresh_last11 and not fresh then return false end
                    valuable=valuable or fresh
                end
                return valuable and group.unstaggered > 0
            end
            p, v, acc = next_p, next_v, next_a
        end
        return false
    end
    -- Chordclaw is a native, close heavy-melee strike. The old implementation
    -- treated it as Zealot Dash, requiring a full NavMesh lunge corridor for
    -- the WRONG movement template. That silently rejected most safe targets.
    -- Instead validate the real target, camera-facing cone, short reach,
    -- prohibited enemies and static line-of-sight. No fake hits or auto-lunge.
    local function claw_strike(ctx, s, plan, pw, virtual_rotation)
        local e = target_present(s, plan.target)
        if not e or not e.unit or not native_alive(e.unit) then return false end
        local feet = pos(ctx.unit)
        local eye, forward = h.camera(ctx)
        if not feet or not eye or not forward then return false end
        if virtual_rotation then forward = Quaternion.forward(virtual_rotation) end
        if forbidden_near(s, xyz(feet), 5) or
            forbidden_near(s, { x = e.x, y = e.y, z = e.z }, 5) then return false end
        local point = plan._claw_point and vec(plan._claw_point)
            or vec({ x = e.x, y = e.y, z = e.z + .9 })
        local delta = point - eye
        local length = Vector3.length(delta)
        if length <= .05 then return false end
        local dot = Vector3.dot(forward, delta / length)
        if not P.claw_reach_ok(e, dot,
            s.rules and s.rules.cryptic_chordclaw_do_horizontal_swipe == true) then return false end
        return los(pw, eye, point)
    end
    local function geometry(ctx, s, plan, ws, pw, current, virtual_rotation, stop21)
        if stop21 and stop21() then return false end
        if not pw then return false end
        -- The target can cross the player's configured SmartAiming FOV between
        -- scheduling and actual G release. Physical G stays user-owned; never
        -- synthesize an off-camera grenade / projectile.
        local sticky_brain=plan.def and plan.def.kind=='item_brain' and s.psyker
            and s.psyker.native_lock_unit==plan.target
        if plan.manual_wielded and plan.target and not sticky_brain then
            local selected=target_present(s,plan.target)
            if not selected or not selected.visible or not finite(selected.dot)
                or selected.dot < (tonumber(s.smart_g_fov_dot) or .997) then
                return false
            end
        end
        if plan.beast_rescue then
            local e=target_present(s,plan.target)
            local cap=s.beast_caps and s.beast_caps[plan.id] and s.beast_caps[plan.id][plan.target]
            if not e or not e.beast_rescue or not cap or not e.visible
                or e.distance>cap.range or e.distance<(cap.min_distance or 0) or e.dot<(cap.dot or -1) then return false end
        end
        if plan.def.quick then
            if plan.def.kind=="quick_flash" and not
                P.quick_blitz_target14614(plan.def,s,plan.target) then return false end
            -- An item-based instant throw has no supported ballistic integrator
            -- here. Only exact forward visible clusters may trigger it.
            local e = target_present(s, plan.target)
            local dot = e and e.dot or -1
            if e and virtual_rotation then
                local eye = select(1, h.camera(ctx))
                local delta = eye and vec({x=e.x,y=e.y,z=e.z+1}) - eye
                local len = delta and Vector3.length(delta)
                if not len or len < .1 then return false end
                dot = Vector3.dot(Quaternion.forward(virtual_rotation), delta / len)
            end
            local rescue=plan.emergency58 and s.emergency58 and s.emergency58.rank==2
            local min_dot=rescue and .94 or (plan.def.class=="broker" and .978 or .985)
            return e ~= nil and dot >= min_dot
                and e.distance >= (rescue and 2.0 or 3.0) and e.distance <= 14
                and not forbidden_near(s, {x=e.x,y=e.y,z=e.z}, 14)
        end
        if plan.def.kind == "item_inject" then
            local feet = pos(ctx.unit)
            return feet ~= nil and not forbidden_near(s, xyz(feet), 8)
        end
        if plan.target and plan.def and
            (plan.def.throwable or plan.def.quick or plan.def.kind=="claw"
                or plan.def.kind=="target_dash" or plan.def.kind=="item_missile"
                or plan.def.kind=="item_brain") then
            local victim=target_present(s,plan.target)
            if victim and victim.monster and not Shield96.shield_efficient(plan.def) and
                (Shield96.blocked(victim.boss_shield_state)
                or Shield96.blocked(native_boss_shield96(victim.unit))) then
                return false
            end
        end
        if plan.def.throwable then return projectile(ctx, s, plan, ws, pw, current, virtual_rotation,nil,nil,stop21) end
        if plan.def.kind == "item_brain" then
            -- Always recheck the actual selected heavy (not just a generic
            -- live enemy). The sensor's line of sight was ray-verified.
            return P.brain_live_eligible135(target_present(s,plan.target,true),s)
        end
        if plan.def.kind=="item_quick" then
            -- Zealot knives use native G on the CURRENT weapon; the initial
            -- target can die/move between planning and native commit. A
            -- generic world-position veto did not check this at all.
            local e=target_present(s,plan.target)
            return e~=nil and P.quick_blitz_target14614(plan.def,s,plan.target)
                and not forbidden_near(s,{x=e.x,y=e.y,z=e.z},12)
        end
        if plan.def.kind == "item_assail" then
            local e = target_present(s,plan.target)
            if not e then return false end
            if forbidden_near(s,{x=e.x,y=e.y,z=e.z},12) then return false end
            local eye=h.camera(ctx)
            local point=assail_point(e.unit)
            if not (pw and eye and point) then return false end
            local delta=point-eye
            local distance=Vector3.length(delta)
            if distance<=.05 then return false end
            -- Closest returns (hit, position, distance, normal, actor).
            -- Resolve the live contact from this exact query and filter.
            local hit,_,_,_,actor=PhysicsWorld.raycast(pw,eye,delta/distance,distance+.15,
                "closest","types","both","collision_filter","filter_player_character_shooting_magic_projectile")
            return hit==true and actor~=nil and Actor.unit(actor)==e.unit
        end
        if plan.def.kind == "claw" then
            return claw_strike(ctx, s, plan, pw, virtual_rotation)
        end
        if plan.def.kind == "charge" or plan.def.kind == "target_dash"
            or plan.def.kind == "ogryn_charge" then
            return target_present(s, plan.target) ~= nil and corridor(ctx, s, plan.def, pw, virtual_rotation)
        end
        local feet = pos(ctx.unit)
        return feet ~= nil and not forbidden_near(s, xyz(feet), plan.def.kind == "shout" and 22 or 15)
    end
    local function opts(snapshot)
        local o = { smart_abilities_enabled = option("smart_abilities_enabled", true),
            smart_ability_reserve_last = option("smart_ability_reserve_last", true),
            smart_penance_camera_aim = option("smart_penance_camera_aim", true),
            smart_psyker_g_autotarget = false, -- Legacy fallback remains reticle-only; native planning uses the existing bounded lease.
            smart_psyker_g_auto_v225 = option("smart_psyker_g_auto_v225", true),
            smart_claw_boss_reserve = option("smart_claw_boss_reserve", true),
            smart_claw_boss_dps = option("smart_claw_boss_dps", true),
            smart_claw_weakspot_lock = option("smart_claw_weakspot_lock", true),
            smart_ability_proactive142 = option("smart_ability_proactive142",true),
            penance_ids = {}, profile = "default", shield96 = Shield96 }
        o.smart_emergency_defense = option("smart_emergency_defense", true)
        -- Respect actual SmartAiming auto-fire FOV (half-angle in degrees).
        local aiming = module("SmartAiming")
        local fov
        if aiming and type(aiming.get)=="function" then
            local ok, value = pcall(aiming.get, aiming, "enemy_autofire_fov")
            if ok then fov = tonumber(value) end
        end
        fov = math.min(18,math.max(.5,fov or 3))
        o.manual_g_fov_dot=math.cos(math.rad(fov))
        -- Physical grenades use independent, wider camera cones. Psyker Blitz
        -- continues to respect SmartAiming's configured FOV.
        o.grenade_manual_fov=math.min(35,math.max(5,tonumber(option("smart_grenade_manual_fov",24)) or 24))
        o.grenade_auto_fov=math.min(25,math.max(3,tonumber(option("smart_grenade_auto_fov",14)) or 14))
        o.grenade_manual_dot=math.cos(math.rad(o.grenade_manual_fov))
        o.grenade_auto_dot=math.cos(math.rad(o.grenade_auto_fov))
        o.smart_grenade_smart_aim=option("smart_grenade_smart_aim",true) ~= false
        if snapshot then
            local held=snapshot.manual_assist_id and P.snapshot_definition33(snapshot,snapshot.manual_assist_id)
            snapshot.smart_g_fov_dot=held and held.throwable and o.grenade_manual_dot
                or o.manual_g_fov_dot
            snapshot.grenade_manual_dot=o.grenade_manual_dot
            snapshot.grenade_auto_dot=o.grenade_auto_dot
        end
        for _, d in pairs(P.registry) do o[d.setting] = option(d.setting, true) end
        if not option("smart_penance_ability_focus", true) or not snapshot then return o end
        local advisor = module("PenanceAdvisor")
        local penance = advisor and advisor.smart_auto_penance
        if not penance or type(penance.is_runtime_active) ~= "function" or
            type(penance.runtime_target_active) ~= "function" then return o end
        local ok, active = pcall(penance.is_runtime_active)
        if not ok or active ~= true then
            mod._sa_penance_cache = nil
            return o
        end
        local cache = mod._sa_penance_cache
        -- 1.5s bounded live reads; never reuse across characters, builds or class.
        if not cache or cache.unit ~= snapshot.unit or cache.signature ~= snapshot.signature
            or cache.class ~= snapshot.class or cache.built_at18==nil
            or snapshot.now < cache.built_at18 or snapshot.now >= cache.expires then
            mod._sa_penance_cache=nil
            local api=mod.smart_api
            if not api or not api.run_family_optional then return o end
            cache=api:run_family_optional('SmartAbilities.PenanceEligibility',.003,function(stop)
                local fresh={unit=snapshot.unit,signature=snapshot.signature,class=snapshot.class,
                    built_at18=snapshot.now,expires=snapshot.now+1.5,ids={}}
                for id,link in pairs(P.penance_links or {}) do
                    if stop() then return nil end
                    if link.class==snapshot.class and not link.unsupported then
                        local valid,open=pcall(penance.runtime_attempt_available or penance.runtime_target_active,id)
                        if valid and open==true then fresh.ids[id]=true end
                    end
                end
                return fresh
            end)
            if not cache then return o end
            mod._sa_penance_cache=cache
        end
        -- Smart Pokuty is an overlay, never a separate combat/build profile.
        o.penance_ids = cache.ids
        o.penance_overlay = next(cache.ids) ~= nil
        o.profile = "default"
        return o
    end
    local function bump(key)
        mod._sa_stats = mod._sa_stats or {}
        mod._sa_stats[key] = (mod._sa_stats[key] or 0) + 1
    end
    local function ability_61(id,field)
        if not id then return end
        mod._sa_by_id61=mod._sa_by_id61 or {}
        local key=tostring(id)
        local rec=mod._sa_by_id61[key] or {started=0,finished=0,native_action=0,native_resource=0,unknown=0}
        mod._sa_by_id61[key]=rec
        rec[field]=(rec[field] or 0)+1
    end
    local function sa_reason(reason, id)
        reason = tostring(reason or "unknown")
        local key = id and (tostring(id) .. ":" .. reason) or reason
        mod._sa_reasons = mod._sa_reasons or {}
        mod._sa_reasons[key] = (mod._sa_reasons[key] or 0) + 1
    end
    local function sa_top_reasons(limit)
        local all = {}
        for why, times in pairs(mod._sa_reasons or {}) do
            all[#all + 1] = {why=why, times=times}
        end
        table.sort(all, function(a,b)
            return a.times == b.times and a.why < b.why or a.times > b.times
        end)
        local out = {}
        for i=1,math.min(#all,limit or 8) do
            out[i] = all[i].why .. ":" .. tostring(all[i].times)
        end
        return table.concat(out, ",")
    end
    -- HOTFIX143: sampled opportunity/rejection and native transaction funnel.
    -- This is updated at the EXISTING ability decision cadence; no new hook or
    -- game-world scans. Native damage/effect attribution remains Effect73-only.
    local function ability_reach143(id)
        if type(id)~="string" or not P.registry[id] then return nil end
        mod._sa143_reach=mod._sa143_reach or {}
        local r=mod._sa143_reach[id]
        if not r then
            r={scans=0,ready=0,ready_combat=0,candidates=0,requests=0,
                input_committed=0,native_action=0,native_resource=0,completed=0,
                reasons={}}
            mod._sa143_reach[id]=r
        end
        return r
    end
    local function sample_reach143(s,plans,rejected)
        if type(s)~="table" then return end
        local listed={}
        for _,plan in ipairs(plans or {}) do
            if plan.id then listed[plan.id]=(listed[plan.id] or 0)+1 end
        end
        local combat=type(s.enemies)=="table" and #s.enemies>0
        for id,a in pairs(s.abilities or {}) do
            local r=ability_reach143(id)
            if r then
                r.scans=r.scans+1
                if a.ready then
                    r.ready=r.ready+1
                    if combat then r.ready_combat=r.ready_combat+1 end
                end
                if listed[id] then r.candidates=r.candidates+listed[id] end
                local why=rejected and rejected[id]
                if why then
                    r.reasons[why]=(r.reasons[why] or 0)+1
                end
            end
        end
    end
    -- R8 audit: bounded attribution of the physical key behind an F/G
    -- manual-input refusal or manual-takeover (fixed native key names).
    function mod._sa_note_manual_key_r8(phase)
        local t=mod._sa_manual_keys_r8 or {}
        mod._sa_manual_keys_r8=t
        local k=tostring(phase)..":"..tostring(mod._sa_manual_key_r8 or "none")
        if t[k]==nil then
            local n=0
            for _ in pairs(t) do n=n+1 end
            if n>=48 then return end
        end
        t[k]=(t[k] or 0)+1
    end
    -- R9: bounded "ability window" request. Published only when the best
    -- worthwhile F/G of this scan is rejected solely because the current
    -- native weapon action cannot be interrupted. SmartMelee starts no new
    -- offensive chain for the lease, so the native chain point frees up; the
    -- defense owners are untouched. A lease that produced no transaction
    -- cools that ability for 2 s.
    function mod._sa_window_publish_r9(id, unit, now)
        if type(id)~="string" or not unit or type(now)~="number" then return false end
        local cool=mod._sa_window_cool_r9 or {}
        mod._sa_window_cool_r9=cool
        local req=mod._sa_window_request_r9
        if req and now>=req.until_t then
            mod._sa_window_request_r9=nil
            if not req.served then cool[req.id]=now+2.0;bump("ability_window_expired_r9") end
            req=nil
        end
        if now<(cool[id] or 0) then return false end
        if req and req.id==id and req.unit==unit then return true end
        mod._sa_window_request_r9={id=id,unit=unit,t=now,until_t=now+0.8}
        bump("ability_window_requested_r9")
        return true
    end
    function mod._sa_window_served_r9(id)
        local req=mod._sa_window_request_r9
        if req and req.id==id then
            req.served=true;mod._sa_window_request_r9=nil
            bump("ability_window_served_r9")
        end
    end
    local function sa_report(now, force)
        if not force and now-(mod._sa_report_t or now)<30 then return end
        mod._sa_report_t = now
        local a = mod._sa_stats or {}
        local keys_r8=mod._sa_manual_keys_r8
        if keys_r8 and next(keys_r8)~=nil then
            local parts={}
            for k,v in pairs(keys_r8) do parts[#parts+1]=k.."="..tostring(v) end
            table.sort(parts)
            mod:info("SMARTMANUAL_R8 %s (physical key behind F/G manual-input refusal or manual-takeover)",
                table.concat(parts,","))
        end
        if (a.ability_window_requested_r9 or 0)>0 then
            mod:info("SMARTWINDOW_R9 requested=%d served=%d expired=%d (F/G blocked only by the weapon action; melee yields the next chain window)",
                a.ability_window_requested_r9 or 0,a.ability_window_served_r9 or 0,a.ability_window_expired_r9 or 0)
        end
        mod:info("SmartAbilities 4.4.44 [diagnostic] profile=%s scans=%d ready=%d enemies=%d candidates=%d started=%d F/G=%d native=%d/%d top=%s",
            tostring(mod._sa_profile or "default"), a.scans or 0,
            a.ready_scans or 0, a.visible_enemies or 0,
            a.candidate_scans or 0, a.started or 0, a.ability_edges or 0,
            a.native_action_observed or 0, a.native_resource_change_observed or 0,
            sa_top_reasons(8))
        mod:info("SMARTELITE140 ability_high_charge_fast_scans=%d native_action=%d input_edges=%d",
            tonumber(a.elite140_high_charge_fast_scans) or 0,
            tonumber(a.native_action_observed) or 0,
            tonumber(a.ability_edges) or 0)
        if mod._sa_last_vital_source then
            local v=mod._sa_last_vital_source
            mod:info("SmartAbilities VITALS 4.4.44 health=%s toughness=%s valid=%s failure=%s (unknown fractions never force emergency casts)",
                tostring(v.health),tostring(v.toughness),tostring(v.valid),tostring(v.failure))
        end
    end
    local function claw_reason(reason)
        mod._sa_claw_reasons = mod._sa_claw_reasons or {}
        reason = tostring(reason or "unknown")
        mod._sa_claw_reasons[reason] = (mod._sa_claw_reasons[reason] or 0) + 1
    end
    local function claw_top_reasons()
        local items = {}
        for why, count in pairs(mod._sa_claw_reasons or {}) do
            items[#items + 1] = { why = why, count = count }
        end
        table.sort(items, function(x, y)
            return x.count == y.count and x.why < y.why or x.count > y.count
        end)
        local result = {}
        for i = 1, math.min(#items, 6) do
            result[i] = items[i].why .. ":" .. tostring(items[i].count)
        end
        return table.concat(result, ",")
    end
    local function claw_note(reason, now)
        bump("claw_scans")
        if reason == "candidate" then bump("claw_candidates") end
        claw_reason(reason)
        -- One bounded summary per 30s, not one log per combat frame.
        if now - (mod._sa_claw_last_report_t or now) >= 30 then
            mod._sa_claw_last_report_t = now
            local s = mod._sa_stats or {}
            mod:info("SmartAbilities CLAW104 [live] scans=%d candidates=%d started=%d confirmed=%d geometry_veto=%d remote_alive_fallback=%d top=%s",
                s.claw_scans or 0, s.claw_candidates or 0, s.claw_started or 0,
                s.claw_confirmed or 0, s.claw_geometry_veto or 0,
                s.claw104_remote_alive_fallback or 0, claw_top_reasons())
        end
    end
    local function own_weapon(ws, def)
        if not def or not ws or not ws.template then return false end
        if def.dynamic_slot or def.throwable then
            return ws.slot=="slot_"..def.slot and WT and ws.template==WT[def.weapon]
                and ws.template.name==def.weapon
        end
        if ws.template == (WT and WT[def.weapon]) or ws.template.name == def.weapon then return true end
        -- Only exact native item-defined ability slots may use an alternate
        -- template name (e.g. quick Flash or pocketable syringe).
        local native_slot24 = PlayerConstants24 and PlayerConstants24.ability_configuration
            and PlayerConstants24.ability_configuration[def.slot] or ("slot_" .. def.slot)
        if not def.native_item or ws.slot ~= native_slot24 then return false end
        local actions = ws.template.actions
        if def.kind == "item_inject" then
            return type(actions) == "table" and actions.action_use_self ~= nil
        end
        return type(actions) == "table"
    end
    local function native_item_actions(ws, mode)
        local w = ws and ws.template
        local actions, inputs = w and w.actions or {}, w and w.action_inputs or {}
        if type(actions) ~= "table" or type(inputs) ~= "table" then return false end
        if mode == "inject" then
            -- Generated by syringe_pocketable_weapon_template_generator.lua.
            -- auto_use=true makes the use_self input FALSE, not TRUE.
            local a = actions.action_use_self
            local i = inputs.use_self
            local edge = i and i.input_sequence and i.input_sequence[1]
            return a and a.start_input == "use_self" and edge
                and edge.input == "action_one_pressed" and edge.value == false
        end
        if mode == "quick" then
            for name, a in pairs(actions) do
                if type(name) == "string" and type(a) == "table"
                    and (name:find("throw",1,true) or name:find("quick",1,true)) then
                    local inp = inputs[a.start_input]
                    local seq = inp and inp.input_sequence
                    if seq and seq[1] and seq[1].input == "action_one_pressed"
                        and seq[1].value ~= false then return true end
                end
            end
        end
        return false
    end
    local function validated_item_template(def, a, ws)
        if not def then return false end
        if a and a.native_item_ok == false then return false end
        -- These quick G actions live on the CURRENT primary/secondary weapon's
        -- native action graph. They do not equip a separate grenade weapon.
        if def.kind == "quick_flash" or def.kind == "item_quick" then
            local action_name = def.kind == "quick_flash"
                and "grenade_ability_quick_flash_grenade"
                or "grenade_ability_zealot_throwing_knives"
            local current = ws and ws.template
            local action = current and current.actions and current.actions[action_name]
            return a ~= nil and a.native_item_ok == true and
                (ws.slot == "slot_primary" or ws.slot == "slot_secondary") and
                type(action) == "table" and action.kind == "spawn_projectile" and
                action.start_input == "wield" and action.consume_ability_usage_cost==true
                and type(action.ability_type_func)=="function"
                and type(action.override_origin_slot_func)=="function"
        end
        if def.dynamic_slot then
            local w=WT and WT[def.weapon]
            local actions=w and w.actions
            if not a or a.native_item_ok~=true or not actions then return false end
            if def.faith_action then return P.faith_graph143(def,w) end
            if def.kind=="dauntless_prayer" then
                local wield,pray=actions.action_wield,actions.action_pray
                local chain=wield and wield.allowed_chain_actions and wield.allowed_chain_actions.channel
                local end_input=wield and wield.conditional_state_to_action_input and wield.conditional_state_to_action_input.action_end
                return pray and pray.kind=="dauntless_prayer" and pray.consume_ability_usage_cost==true
                    and pray.consume_usage_cost_at_start==true and chain and chain.action_name=="action_pray"
                    and end_input and end_input.input_name=="channel"
            elseif def.kind=="holy" then
                local fuse=w.projectile_template and w.projectile_template.damage and w.projectile_template.damage.fuse
                return fuse and fuse.explosion_template and fuse.explosion_template.name=="dauntless_holy_grenade"
                    and fuse.explosion_template.clear_liquid==true
                    and SB.native_throw_graph(w,"overhand")==true and SB.native_throw_graph(w,"underhand")==true
            end
            return false
        end
        -- Deferred template verification after native equip for item variants.
        if def.native_item and a and a.native_item_ok == true then return true end
        -- Normal native F does NOT have a weapon template. Do not veto it.
        if def.kind == "item_quick" then return true end
        if def.quick or def.kind == "item_inject" then return false end
        if not def.weapon then return not def.throwable end
        if not WT or not WT[def.weapon] then return false end
        local w = WT[def.weapon]
        local actions, inputs = w.actions or {}, w.action_inputs or {}
        if def.kind == "item_relic" then
            return actions.action_wield and actions.action_zealot_channel and inputs.channel
        elseif def.kind == "item_stimm" then
            return actions.action_wield and actions.action_release and inputs.ability_released
        elseif def.kind == "item_shield" then
            return actions.action_wield and actions.action_aim_force_field
                and actions.action_place_force_field and inputs.aim_force_field and inputs.place_force_field
        elseif def.kind == "item_brain" then
            return actions.action_charge_target_sticky and actions.action_use_power
                and inputs.charge_power_sticky and inputs.charge_power_sticky.input_sequence
                and inputs.charge_power_sticky.input_sequence[1]
                and inputs.charge_power_sticky.input_sequence[1].input == "action_one_hold"
        elseif def.kind == "item_chain" then
            return actions.action_charge and actions.action_spread_charged and inputs.charge_heavy
                and inputs.shoot_heavy_hold and inputs.charge_heavy.input_sequence
                and inputs.charge_heavy.input_sequence[1]
                and inputs.charge_heavy.input_sequence[1].input == "action_two_hold"
        elseif def.kind == "item_missile" then
            local pressed = inputs.shoot_charge and inputs.shoot_charge.input_sequence
            local released = inputs.shoot_charge_released and inputs.shoot_charge_released.input_sequence
            return actions.action_wield and actions.action_charge_direct
                and actions.action_charge_direct.start_input == "shoot_charge"
                and actions.action_shoot_hip_blast and actions.action_shoot_hip
                and pressed and pressed[1] and pressed[1].input == "action_one_pressed"
                and pressed[1].value == true
                and released and released[1] and released[1].input == "action_one_hold"
                and released[1].value == false
        elseif def.kind == "item_assail" then
            return actions.action_wield and inputs.shoot
                and inputs.shoot.input_sequence and inputs.shoot.input_sequence[1]
                and inputs.shoot.input_sequence[1].input == "action_one_pressed"
        end
        return true
    end
    local function validated_assail_zoom_template(def)
        local w=WT and def and WT[def.weapon]
        local inputs=w and w.action_inputs
        local zoom=inputs and inputs.zoom and inputs.zoom.input_sequence
        local shot=inputs and inputs.zoom_shoot and inputs.zoom_shoot.input_sequence
        local function has(seq,key)
            if type(seq) ~= "table" then return false end
            for i=1,#seq do
                if type(seq[i])=="table" and seq[i].input==key and seq[i].value~=false then return true end
            end
            return false
        end
        return (has(zoom,"action_two_hold") or has(zoom,"action_two_pressed"))
            and has(shot,"action_one_pressed")
    end
    local function schema(cache, lookup, index, def, a, throw_mode, ws, strategy)
        local activation24 = P.activation_input24(def,a)
        if not activation24 then return false end
        local keys = { activation24 }
        if def.kind=="dauntless_syringe" then keys[#keys+1]="action_one_pressed" end
        if def.throwable then
            if throw_mode == "overhand" then
                keys[#keys + 1] = "action_one_pressed"
                keys[#keys + 1] = "action_one_hold"
                if not throw_template(def, nil, "overhand") then return false end
            else
                keys[#keys + 1] = "action_one_pressed"
                keys[#keys + 1] = "action_two_pressed"
                keys[#keys + 1] = "action_two_hold"
                -- The native underhand throw has a DIFFERENT input hierarchy:
                -- RMB must remain held when LMB is pressed, not released.
                local wt=WT and WT[def.weapon]
                if not wt or SB.native_throw_graph(wt,"underhand")~=true then
                    return false
                end
            end
        end
        if def.hold_release or def.faith_action=="place_predicted_unit" or def.kind == "item_shield" then keys[#keys + 1] = def.slot .. "_hold" end
        if def.kind == "item_assail" or (def.quick and def.kind ~= "quick_flash") then
            keys[#keys + 1] = "action_one_pressed"
            if def.kind == "item_assail" and strategy == "assail_aimed" then
                keys[#keys + 1] = "action_two_pressed"
                keys[#keys + 1] = "action_two_hold"
            end
        end
        if def.kind == "item_brain" or def.kind == "item_missile" then keys[#keys + 1] = "action_one_hold" end
        if def.kind == "item_missile" then keys[#keys + 1] = "action_one_pressed" end
        if def.kind == "item_chain" then
            keys[#keys + 1] = "action_one_pressed"
            keys[#keys + 1] = "action_one_hold"
            keys[#keys + 1] = "action_two_hold"
        end
        if not validated_item_template(def, a, ws) then return false end
        if def.kind == "item_assail" and strategy == "assail_aimed"
            and not validated_assail_zoom_template(def) then return false end
        for _, key in ipairs(keys) do
            if not lookup[key] or not cache[lookup[key]] or cache[lookup[key]][index] == nil then return false end
        end
        return true
    end
    -- A Purgator-style, single-snap orientation handoff for a CONFIRMED unfinished
    -- penance. One bounded turn, no following/locking the player's camera every frame.
    -- A physical look input after the commit makes the user's view authoritative.
    local REAL_LOOK_KEYS = {
        "look_raw", "look", "look_ranged", "look_ranged_alternate_fire",
        "look_controller", "look_controller_improved", "look_controller_lunging", "look_controller_ranged",
    }
    mod._sa_look_seq = 0
    mod._sa_look_t = -100
    local function capture_look(cache, lookup, index, t)
        for i=1,#REAL_LOOK_KEYS do
            local key=REAL_LOOK_KEYS[i]
            if lookup and lookup[key] and PV.input_moved(h.cache_get(cache,lookup,key,index),key) then
                mod._sa_look_seq=(mod._sa_look_seq or 0)+1
                mod._sa_look_t=t
                return true
            end
        end
        return false
    end
    -- Look is not an action in HumanInputHandler's native fixed-step cache.
    -- Sample only the current local orientation's physical axis rules, not
    -- simulated get() or filtered synthetic movement. No additional hook.
    function mod._sa_capture_physical_look47(service,t)
        if not service or not service._actions or call(service,"is_null_service")~=false then return end
        local gamepad=Managers and Managers.input and call(Managers.input,"is_using_gamepad")==true
        for _,key in ipairs(gamepad and {"look_raw","look_raw_controller"} or {"look_raw"}) do
            local rule=service._actions[key]
            if rule and not rule.filter then
                local ok,value=pcall(function()
                    local out=rule.default_func()
                    local meta=InputService and InputService.ACTION_TYPES and InputService.ACTION_TYPES[rule.type]
                    if not meta or type(meta.combine_func)~="function" then return nil end
                    for _,cb in ipairs(rule.callbacks or {}) do out=meta.combine_func(out,cb()) end
                    return out
                end)
                if ok and PV.input_moved(value,key) then
                    mod._sa_look_seq=(mod._sa_look_seq or 0)+1
                    mod._sa_look_t=t
                    return true
                end
            end
        end
        return false
    end
    local function active_penance(id)
        -- Penance priority and camera automation are separate options.
        -- Disabling camera rotation must NOT disable the ordinary special
        -- penance strategy whenever the player manually lines up the cast.
        if not option("smart_abilities_enabled",true)
            or not option("smart_penance_ability_focus",true) then return false end
        local advisor = module("PenanceAdvisor")
        local p = advisor and advisor.smart_auto_penance
        if not p or type(p.is_runtime_active) ~= "function"
            or type(p.runtime_target_active) ~= "function" then return false end
        local ok, active = pcall(p.is_runtime_active)
        return ok and active == true and PV.is_penance_live(p.runtime_target_active,id)
    end
    local function view_release(tx, now, reason, completed)
        local v=mod._sa_view
        if not v or (tx and v.tx~=tx) then return end
        if not v.restore then
            if v.tx then v.tx._sa68_view_release_reason=reason or "release-requested" end
            v.restore=true
            v.restore_t=(now or h.now())+.06
            -- Never restore a cancelled, superseded or uncommitted view.
            v.restore_permitted47=completed==true and v.stage=="snapped"
        end
        if not v.saved_yaw or not v.restore_permitted47 then mod._sa_view=nil end
    end
    mod._sa_release_view=view_release
    local function smartpet_camera_busy()
        local skull=module("SmartPetCommander")
        return skull ~= nil and (skull._flame_auto_stage ~= nil
            or skull._heal_auto_stage ~= nil or skull._flame_snap_commit_pending == true
            or skull._flame_view_restore_pending == true or skull._heal_view_restore_pending == true)
    end
    local function penance_turn_limit(id)
        if id=="cryptic_chordclaw_kills_combo"
            or id=="adamant_cluster_of_enemies_killed_with_grenade" then
            return math.pi
        end
        return 1.40
    end
    -- HF66: the same native, bounded snap/trajectory validator serves both
    -- exact Pokuty objectives and normal valuable grenade throws. They have
    -- separate user settings and only work on visible targets.
    local function view_allowed66(tx)
        if not tx or not tx.def then return false end
        if tx._smart_grenade66 == true then
            return tx.def.throwable == true and option("smart_grenade_smart_aim",true) ~= false
        end
        return option("smart_penance_camera_aim",true) ~= false
            and active_penance(tx.penance_id)
    end
    local function view_turn_limit66(tx)
        if tx and tx._smart_grenade66 then
            -- The FOV sliders control ordinary acquisition, not the physical
            -- camera's possible self-aim turn. Auto G can use the full circle;
            -- manually wielded G retains the user's narrower assist envelope.
            if not tx.manual_wielded then return math.pi end
            local name="smart_grenade_manual_fov"
            return math.rad(math.min(35,math.max(3,tonumber(option(name,24)) or 24)))
        end
        return penance_turn_limit(tx and tx.penance_id)
    end
    -- HOTFIX46: autonomous but bounded Assail reticle guidance. Does not
    -- manipulate projectile hits, enemy targeting or abilities directly.
    local function assail_preflight(ctx,s,plan,pw,now)
        if not plan.assail_autotarget then return nil end
        if mod._sa_claw_focus or mod._sa_view or mod._sa_assail_focus or smartpet_camera_busy()
            or mod._sg_ui_guard_blocked then
            return false,"assail-camera-busy-or-manual-look"
        end
        -- R20: a moving mouse is not a veto. Fire Assail without camera
        -- guidance; the native target finder aims from the player's view.
        if now-(mod._sa_look_t or -100)<.10 then
            plan.assail_autotarget=false
            bump("assail-look-native-finder-r20")
            return nil
        end
        if plan.def and plan.def.kind=='item_brain' and s.psyker
            and s.psyker.native_lock_unit==plan.target then
            return {ctx=ctx,unit=plan.target,stage='ready',request_seq=mod._sa_look_seq,
                deadline=now+.95,created=now,native_lock=true}
        end
        local e=target_present(s,plan.target)
        local eye,_,rotation=h.camera(ctx)
        if not e or not eye or not rotation or not pw then return false,"assail-camera-unavailable" end
        local shard=plan.def and plan.def.kind=="item_assail"
        local ep=shard and assail_point(e.unit) or vec({x=e.x,y=e.y,z=e.z+1.05})
        if not los(pw,eye,ep) then return false,"assail-target-occluded" end
        local yaw,pitch=PV.bearing(xyz(eye),xyz(ep),0)
        if not yaw or not pitch then return false,"assail-native-bearing-unavailable" end
        local cy,cp=Quaternion.yaw(rotation),Quaternion.pitch(rotation)
        if not Assail46.step(cy,cp,yaw,pitch,.016) then
            return false,"assail-turn-over-limit"
        end
        return {ctx=ctx,unit=plan.target,stage="align",request_seq=mod._sa_look_seq,shard=shard,
            deadline=now+.95, created=now, last_t=now-.016, yaw=yaw,pitch=pitch},nil
    end
    local function assail_focus_update(orientation,now)
        local v=mod._sa_assail_focus
        if not v then return end
        local tx=v.tx
        if not mod._active or not orientation or not Assail46.finite(orientation.yaw)
            or not Assail46.finite(orientation.pitch) or mod._sg_ui_guard_blocked
            or mod._sa_claw_focus or mod._sa_view or smartpet_camera_busy()
            or (mod._sa_look_seq or 0) ~= v.request_seq then
            v.aborted="manual-look-or-camera-preempted"
            mod._sa_assail_focus=nil
            return
        end
        if tx and mod._sa_tx ~= tx then mod._sa_assail_focus=nil;return end
        if tx and tx.def.kind=="item_brain" and tx.psyker_native_lock then
            v.stage="ready" -- the engine owns sticky targeting; no camera tug through walls
            return
        end
        if not tx and (not v.follow_until or now>v.follow_until) then
            local ws
            if h.weapon_state and v.ctx then
                local ok,cur=pcall(h.weapon_state,v.ctx)
                if ok then ws=cur end
            end
            local action=ws and tostring(ws.action_name or "") or ""
            local native_rapid=ws and ws.slot=="slot_grenade_ability"
                and ws.template and ws.template.name=="psyker_throwing_knives"
                and action:find("action_rapid",1,true)~=nil
            if native_rapid and now-(v.created or now)<2.2 then
                v.follow_until=now+.12
            else
                mod._sa_assail_focus=nil; return
            end
        end
        if tx and now>v.deadline and v.stage~="ready" then
            v.aborted="camera-alignment-timeout"
            mod._sa_assail_focus=nil; return
        end
        -- No persistent lock-on: sampling and steering only the original target,
        -- at most 0.3 seconds after a confirmed release. A manual mouse or
        -- controller look cancels even that brief assistance immediately.
        local target=v.shard and assail_point(v.unit) or pos(v.unit)
        local eye=select(1,h.camera(v.ctx))
        if not target or not eye then
            v.aborted="target-gone";mod._sa_assail_focus=nil;return
        end
        -- Native static LOS is sampled at most once per 85 ms. A target
        -- disappearing behind geometry immediately cancels further guidance
        -- at the next bounded probe, not a speculative wall-target lock.
        local point=v.shard and target or target+Vector3(0,0,1.05)
        if not v.last_los_t or now-v.last_los_t>=.085 then
            v.last_los_t=now
            local pw=world()
            if not pw or not los(pw,eye,point) then
                v.aborted="native-los-lost";mod._sa_assail_focus=nil;return
            end
        end
        local ty,tp=PV.bearing(xyz(eye),xyz(point),0)
        if not ty then
            v.aborted="bearing-lost";mod._sa_assail_focus=nil;return
        end
        local cy,cp,ready=Assail46.step(orientation.yaw,orientation.pitch,ty,tp,now-(v.last_t or now-.016))
        if not cy then
            v.aborted="turn-over-limit";mod._sa_assail_focus=nil;return
        end
        v.last_t=now
        orientation.yaw,orientation.pitch=cy,cp
        if v.stage=='ready' and not ready then v.deadline=now+.95 end
        v.stage=ready and "ready" or "align"
        if ready and not v.ready_reported then
            v.ready_reported=true
            bump("assail_camera_aligned")
        end
    end
    -- HOTFIX38 native weakspot solver. Uses only the breed's declared zones,
    -- HitZone actors, and the actual Unit head node. Never forges a weakspot or hit.
    local function claw_native_weakspot(unit, eye, pw, boss, fallback_only)
        if not unit then return nil, "native-target-missing" end
        if not eye then return nil, "native-eye-missing" end
        if not pw then return nil, "native-physics-world-missing" end
        if not native_alive(unit) then return nil, "native-target-not-alive" end
        local breed = call(ext(unit,"unit_data_system"), "breed")
        if not breed then return nil, "native-breed-unavailable" end
        local function point_for(zone)
            local point
            if HitZone and type(HitZone.get_actor_names) == "function"
                and type(HitZone.hit_zone_center_of_mass) == "function" then
                local ok_a, actors = pcall(HitZone.get_actor_names, unit, zone)
                if ok_a and type(actors) == "table" and #actors > 0 then
                    local ok_p, p = pcall(HitZone.hit_zone_center_of_mass, unit, zone, true)
                    if ok_p then point = p end
                end
            end
            if not point and zone == "head" and Unit then
                local ok_has, has = pcall(Unit.has_node, unit, "j_head")
                if ok_has and has then
                    local ok_n, node = pcall(Unit.node, unit, "j_head")
                    if ok_n and node then
                        local ok_p, p = pcall(Unit.world_position, unit, node)
                        if ok_p then point = p end
                    end
                end
            end
            if point and finite(point.x) and finite(point.y) and finite(point.z) then
                return point
            end
        end
        local function visible(p) return los(pw, eye, p) end
        local hit = not fallback_only and Claw38.select_weakspot(breed, point_for, visible) or nil
        -- HOTFIX94: requiring a declared WEAKSPOT for every melee activation
        -- vetoed ALL seven automatic candidates in the 2026-11-03 session.
        -- A physical Chordclaw may legitimately hit a visible body zone.
        -- Fallback uses ONLY declared HitZone actors with actual static LOS;
        -- never guess coordinates, ignore cover or fabricate a hit.
        if not hit then
            hit = Claw87.fallback(breed, point_for, visible)
        end
        if hit then return hit, nil end
        return nil, "no-visible-native-zone"
    end
    local function claw_within_turn(from_yaw, from_pitch, yaw, pitch, boss)
        if not (PV.finite(from_yaw) and PV.finite(from_pitch)
            and PV.finite(yaw) and PV.finite(pitch)) then return false end
        local limit = boss and Claw87.boss_yaw_limit or 1.20
        local max_pitch = boss and Claw87.boss_pitch_limit or 1.12
        return PV.angle_gap(from_yaw,yaw) <= limit
            and math.abs(from_pitch-pitch) <= max_pitch
    end
    local function claw_preflight(ctx, s, plan, pw)
        local e = plan and target_present(s, plan.target)
        local eye, _, rotation = h.camera(ctx)
        if not e or not eye or not rotation then return nil, "target-or-camera-unavailable" end
        if not ALIVE or ALIVE[e.unit] ~= true then
            bump("claw104_remote_alive_fallback")
        end
        -- Aggressive boss camera assistance starts ONLY after the native F
        -- candidate has passed readiness and <=3.4m range. No pre-aim at 42m.
        if e.monster and not Claw87.can_focus_boss(plan,e,
            s.abilities and s.abilities.cryptic_chordclaw) then
            return nil, "claw87-not-ready-or-out-of-range"
        end
        if e.monster and (Shield96.blocked(e.boss_shield_state)
            or Shield96.blocked(native_boss_shield96(e.unit))) then
            return nil, "boss-shield-reserved96"
        end
        local hit, why = claw_native_weakspot(plan.target, eye, pw, e.monster)
        if not hit then return nil, why end
        local yaw, pitch = PV.bearing(xyz(eye), xyz(hit.point), 0)
        if not yaw then return nil, "weakspot-direction-unavailable" end
        local original_yaw, original_pitch = Quaternion.yaw(rotation), Quaternion.pitch(rotation)
        local limit = Claw38.turn_limit(e)
        if not claw_within_turn(original_yaw, original_pitch, yaw, pitch, e.monster) then
            return nil, "weakspot-turn-exceeds-limit"
        end
        plan._claw_point = xyz(hit.point)
        local native_rot = Quaternion.from_yaw_pitch_roll(yaw, pitch, 0)
        local ok, valid = pcall(geometry, ctx, s, plan, nil, pw, false, native_rot)
        if (not ok or valid ~= true) and hit.weakspot ~= false then
            -- If the weakspot is unreachable for a real melee strike,
            -- use another declared visible body actor, even for non-bosses.
            local fallback = claw_native_weakspot(plan.target,eye,pw,true,true)
            if fallback then
                local fy,fp=PV.bearing(xyz(eye),xyz(fallback.point),0)
                if fy and claw_within_turn(original_yaw,original_pitch,fy,fp,e.monster) then
                    plan._claw_point=xyz(fallback.point)
                    local rot=Quaternion.from_yaw_pitch_roll(fy,fp,0)
                    local good,res=pcall(geometry,ctx,s,plan,nil,pw,false,rot)
                    if good and res==true then
                        hit,yaw,pitch=fallback,fy,fp
                        ok,valid=true,true
                    end
                end
            end
        end
        if not ok or valid ~= true then return nil, "claw87-native-geometry-veto" end
        return {zone=hit.zone, point=xyz(hit.point),yaw=yaw,pitch=pitch,
            initial_yaw=original_yaw,initial_pitch=original_pitch,turn_limit=limit,
            fallback_selected=hit.weakspot==false,
            unit=plan.target, boss=e.monster==true, ctx=ctx}
    end
    local function claw142_release(reason, now)
        local v=mod._sa_claw_focus
        if not v then return end
        local st=mod._sa142_stats or {}
        mod._sa142_stats=st
        st["focus_end_"..tostring(reason or "unknown")]=(st["focus_end_"..tostring(reason or "unknown")] or 0)+1
        if v.native_confirmed then
            st.native_sequences=(st.native_sequences or 0)+1
        else
            st.unconfirmed_sequences=(st.unconfirmed_sequences or 0)+1
        end
        if option("smart_claw_telemetry",true) and v.issued_at then
            mod:info("SMARTCLAW144 retargets=%d checks=%d prepared=%s last_phase=%s timing_source=%s observed_delay_ms=%.1f result=%s",
                v.retarget_count or 0,v.retarget_checks or 0,
                tostring(v.retarget_prepared_for or "none"),
                tostring(v.native_phase or "none"),
                tostring(v.native_action_start_t and "native" or "observed-fallback"),
                1000*(tonumber(v.native_seen_delay) or 0),
                tostring(v.retarget_result or "none"))
            mod:info("SMARTCLAW143 retargets=%d checks=%d result=%s",
                v.retarget_count or 0,v.retarget_checks or 0,tostring(v.retarget_result or "none"))
            local seen=v.seen_stabs or {}
            local hit=v.hit_phases or {}
            mod:info("SMARTCLAW142 end=%s source=%s phase=%s native=%s stab1=%s stab2=%s stab3=%s hit1=%s hit2=%s hit3=%s life=%.3f",
                tostring(reason),tostring(v.source or "auto"),tostring(v.native_phase or "none"),
                tostring(v.native_confirmed==true),tostring(seen.stab1==true),tostring(seen.stab2==true),
                tostring(seen.stab3==true),tostring(hit.stab1==true),tostring(hit.stab2==true),
                tostring(hit.stab3==true),math.max(0,(now or h.now())-(v.issued_at or now or 0)))
        end
        mod._sa_claw_focus=nil
    end
    -- Preselection is pure targeting work and may occur in the *previous*
    -- stab's recovery, but no target ownership or camera change occurs then.
    -- At the next native stab the candidate is rechecked from scratch.
    local function claw143_collect(v,now,feet)
        local options={}
        local scanned=0
        for unit,rec in pairs(mod._threat_cache or {}) do
            scanned=scanned+1
            if scanned>160 then break end
            if unit~=v.unit and native_alive(unit) and type(rec)=="table"
                and finite(rec.last_seen_t) and now>=rec.last_seen_t
                and now-rec.last_seen_t<=.42 then
                local name=tostring(rec.name or "")
                local forbidden=name:find("daemonhost",1,true)
                    or name:find("witch",1,true)
                local p=pos(unit)
                local d=p and Vector3.length(p-feet)
                if not forbidden and finite(d) and d<=3.1 and #options<16
                    and not Shield96.blocked(native_boss_shield96(unit)) then
                    options[#options+1]={unit=unit,distance=d,
                        fresh_age=now-rec.last_seen_t,alive=true,visible=true,
                        elite=name:find("rager",1,true)~=nil
                            or name:find("berzerker",1,true)~=nil or rec.elite==true,
                        disabler=name:find("hound",1,true)~=nil
                            or name:find("mutant",1,true)~=nil,
                        boss=rec.monster==true}
                end
            end
        end
        return options
    end
    -- Executed ONLY after an observed native stab2/3 transition with a dead
    -- original target; never synthesizes another attack or reset.
    local function claw143_retarget(v,now)
        local can,why=Claw143.window(v,now)
        if not can then return false,why end
        v.retarget_checks=(v.retarget_checks or 0)+1
        -- A target that dies during stab1/stab2 can be preselected without
        -- rotating the camera before the next legal native phase. Revalidate
        -- its current native geometry at the actual transition.
        if not v.ctx then return false,"missing-context" end
        local pw=world()
        local eye=select(1,h.camera(v.ctx))
        local feet=pos(v.ctx.unit)
        if not pw or not eye or not feet then return false,"missing-native-geometry" end
        local options=v.retarget_prepared
        if not options or not finite(v.retarget_prepared_t)
            or now-v.retarget_prepared_t>.65 then
            options=claw143_collect(v,now,feet)
            if not options then return false,"no-fresh-combat-cache" end
        end
        v.retarget_prepared=nil
        v.retarget_prepared_t=nil
        local nvalid=0
        -- A prepared candidate is NOT proof of a hit. Re-fetch true position,
        -- native enemy health and LOS at the beginning of stab2/stab3.
        for i=1,#options do
            local c=options[i]
            local rec=mod._threat_cache and mod._threat_cache[c.unit]
            local p=pos(c.unit)
            local d=p and Vector3.length(p-feet)
            c.alive=native_alive(c.unit)
            c.visible=c.alive
            c.fresh_age=rec and finite(rec.last_seen_t)
                and now>=rec.last_seen_t and now-rec.last_seen_t or math.huge
            c.distance=finite(d) and d or math.huge
            c.native_zone=false;c.native_los=false
            if c.alive and c.fresh_age<=.42 and c.distance<=3.1 then
                nvalid=nvalid+1
            end
        end
        -- Costly native actor and static LOS queries only on short-range
        -- survivors, with an absolute cap per transition.
        local candidate_count=math.min(#options,12)
        for i=1,candidate_count do
            local c=options[i]
            local hit=claw_native_weakspot(c.unit,eye,pw,c.boss)
            if hit then
                local yaw,pitch,distance=PV.bearing(xyz(eye),xyz(hit.point),0)
                if yaw and finite(distance) then
                    c.yaw,c.pitch=yaw,pitch
                    c.point=xyz(hit.point)
                    c.zone=hit.zone
                    c.native_zone=true
                    c.native_los=true -- claw_native_weakspot checked static LOS
                end
            end
        end
        local winner,result=Claw143.choose(v,now,options)
        if winner and Claw143.commit(v,winner,now) then
            bump("claw143_native_retargets")
            v.retarget_result="native-"..tostring(v.native_phase)
            -- Preserve the already-running action; no F, LMB, or RMB is sent.
            return true,"native-next-stab"
        end
        v.retarget_attempt_phase=v.last_native_action
        v.retarget_result=result or "no-legal-target"
        bump("claw143_retarget_missed")
        return false,v.retarget_result
    end
    local function claw_focus_update(orientation, now, owner)
        local v=mod._sa_claw_focus
        if not v then return end
        -- The hook can serve more than one player orientation; never steer
        -- a remote/spectator actor. Core remains the only owner of this lease.
        local owner_unit=owner and (owner._unit or owner._player_unit
            or (owner._player and owner._player.player_unit))
        if owner_unit and v.ctx and v.ctx.unit and owner_unit~=v.ctx.unit then return end
        if not orientation or not PV.finite(orientation.yaw) or not PV.finite(orientation.pitch)
            or mod._active~=true or mod._sg_ui_guard_blocked==true
            or defense() or smartpet_camera_busy() then
            claw142_release("safety-or-context-lost",now)
            return
        end
        local running=Claw142.owned(v)
        if running then
            local dt=now-(v.last_camera_t or now-.016)
            if finite(dt) and dt>0 and dt<=.20 then v.frame_dt=dt end
            -- Read the actual local weapon action on orientation frames; no
            -- dependency on whether parse_input ran earlier in this frame.
            local ws=v.last_ws
            if h.weapon_state and v.ctx then
                local ok, fresh=pcall(h.weapon_state,v.ctx)
                if ok and fresh then ws=fresh end
            end
            local keep,why=Claw142.observe(v,now,ws,native_now_next21())
            if not keep then claw142_release(why,now); return end
        elseif Claw38.lock_expired(now,v,true,false,false,false)
            or (v.stage=="pending" and now>v.deadline) then
            claw142_release("preflight-timeout",now)
            return
        end
        -- An already committed native stab sequence may continue even when
        -- stab1 or stab2 killed its original target. Wait for the *next* stab
        -- action; never rotate in the middle of the old damage window.
        if not native_alive(v.unit) then
            local changed=false
            if running then changed=claw143_retarget(v,now) end
            if not changed then
                local phase=v.native_phase
                if running and (phase=="stab1" or phase=="stab2") then
                    -- Prepare at most once per previous native stab, avoiding
                    -- a fresh 160-entry scan inside a 75ms damage window.
                    if v.retarget_prepared_for~=v.last_native_action then
                        local feet=pos(v.ctx and v.ctx.unit)
                        if feet then
                            v.retarget_prepared=claw143_collect(v,now,feet)
                            v.retarget_prepared_t=now
                            v.retarget_prepared_for=v.last_native_action
                            bump("claw144_prepared")
                        end
                    end
                    v.last_camera_t=now
                    return
                end
                claw142_release("target-dead-no-legal-retarget",now)
                return
            end
        end
        if not v.last_probe_t or now-v.last_probe_t >= .045 then
            v.last_probe_t=now
            local eye=select(1,h.camera(v.ctx))
            local pw=world()
            local hit=eye and pw and claw_native_weakspot(v.unit,eye,pw,v.boss,v.fallback_selected)
            if not hit then claw142_release("los-or-native-zone-lost",now); return end
            local yaw,pitch,dist=PV.bearing(xyz(eye),xyz(hit.point),0)
            if not yaw or (Claw142.owned(v) and dist>4.0)
                or (not Claw142.owned(v) and
                    not claw_within_turn(v.initial_yaw,v.initial_pitch,yaw,pitch,v.boss)) then
                claw142_release("target-out-of-reach-or-turn",now)
                return
            end
            v.yaw,v.pitch=yaw,pitch
            v.point=xyz(hit.point)
            v.zone=hit.zone
        end
        if not PV.finite(v.yaw) or not PV.finite(v.pitch) then return end
        -- During the confirmed native combo, steer from the LAST OWNED
        -- orientation, independent of physical mouse delta. Native geometry
        -- and bounded angular speed remain authoritative. No input filtering.
        if Claw142.owned(v) then
            local dy=now-(v.last_camera_t or now-.016)
            local cy,cp,why=Claw142.steer(v,orientation.yaw,orientation.pitch,
                v.yaw,v.pitch,dy)
            if not cy then claw142_release(why or "invalid-steer",now); return end
            orientation.yaw,orientation.pitch=cy,cp
        else
            orientation.yaw,orientation.pitch=v.yaw,v.pitch
            v.last_out_yaw,v.last_out_pitch=v.yaw,v.pitch
        end
        v.last_camera_t=now
        -- Once a native F edge was emitted the lease stays in STRIKE, otherwise
        -- a normal scan could start another F/G transaction before the attack ends.
        if v.stage=="pending" or v.stage=="locked" then
            if v.stage~="locked" then v.first_locked_t=now end
            v.stage="locked"
        end
        v.last_snap_t=now
    end
    -- Uses the same DefaultPlayerOrientation orientation fields and saved-view
    -- semantics as SmartPet Purgator. Penance remains one snap / mouse-cancellable.
    local function knife_release18(stamp, shooting, start_t, fixed_t)
        local at=native_component_field(shooting,"shooting_end_time")
        local count=native_component_field(shooting,"num_shots")
        return finite(at) and finite(count) and finite(stamp.shot_t) and finite(stamp.shots)
            and finite(start_t) and finite(fixed_t) and at>stamp.shot_t and count~=stamp.shots
            and at>=start_t and at<=fixed_t
    end

    local function knife_view18(tx, ctx, ws)
        local aim=tx._sa_native_stamp24.knife_aim
        if not aim or aim.look_seq~=mod._sa_look_seq then return nil end
        return {tx=tx,ctx=ctx,stage="committed_knife",yaw=aim.yaw,pitch=aim.pitch,
            limit=aim.limit,request_seq=aim.look_seq,context=ws.action_context_id146,start_t=ws.action_start_t}
    end

    local function track_knife18(v, orientation, self)
        local tx=v.tx
        local clock=mod.smart_time
        if mod._sa_tx~=tx or mod._sa_look_seq~=v.request_seq
            or mod._sg_ui_guard_blocked==true or smartpet_camera_busy() or busy() or defense()
            or option("smart_grenade_smart_aim",true)==false
            or tx.input_epoch24~=(mod._intent_epoch or 0)
            or clock and (tx.clock_generation24~=clock:generation()
                or tx.simulation_generation24~=clock:simulation_generation()) then return false end
        local action=comp(tx.unit,"weapon_action")
        if native_component_field(action,"current_action_name")~="grenade_ability_zealot_throwing_knives"
            or native_component_field(action,"start_t")~=v.start_t
            or native_component_field(action,"action_context_id")~=v.context
            or knife_release18(tx._sa_native_stamp24,comp(tx.unit,"shooting_status"),v.start_t,native_now_next21()) then
            return false
        end
        local eye=select(1,h.camera(v.ctx))
        local target=pos(tx.target)
        if not eye or not target or not los(world(),eye,target+Vector3(0,0,.9)) then return false end
        local yaw,pitch,distance=PV.bearing(xyz(eye),xyz(target),.9)
        if not yaw or distance<3 or distance>22
            or not PV.within(v.yaw,v.pitch,yaw,pitch,v.limit)
            or not PV.within(orientation.yaw,orientation.pitch,yaw,pitch,v.limit)
            or not GrenadeTurn14621.pitch_reachable(pitch,self._min_pitch,self._max_pitch) then return false end
        orientation.yaw,orientation.pitch=yaw,pitch
        return true
    end

    local function track_grenade18(v,orientation,self,now)
        local tx=v.tx
        local aim=tx._sa_grenade_aim18
        local clock=mod.smart_time
        v.grenade_aligned=nil
        if not aim or not aim.aim_context or tx.phase~="aim" or not view_allowed66(tx)
            or mod._sa_look_seq~=v.snap_seq or mod._sg_ui_guard_blocked==true or busy() or defense()
            or mod._sa_claw_focus or mod._sa_assail_focus or smartpet_camera_busy()
            or tx.input_epoch24~=(mod._intent_epoch or 0)
            or clock and (tx.clock_generation24~=clock:generation()
                or tx.simulation_generation24~=clock:simulation_generation()) then return end
        local action=comp(tx.unit,"weapon_action")
        if native_component_field(action,"action_context_id")~=aim.aim_context
            or native_component_field(action,"start_t")~=aim.aim_start
            or native_component_field(action,"template_name")~=tx.def.weapon then return end
        local target_yaw,target_pitch=v.yaw,v.pitch
        if tx.strategy=="holy_area_fire49" and not mod._sa_holy_area_anchor52(tx,nil,false) then return end
        if not v.continuation then
            local eye=select(1,h.camera(v.ctx))
            local target=pos(tx.target)
            local yaw,pitch=PV.bearing(xyz(eye),xyz(target),.75)
            if not yaw then return end
            target_yaw,target_pitch=v.yaw+yaw-v.target_yaw,v.pitch+pitch-v.target_pitch
        end
        -- Refine the original validated arc inside its local envelope. The
        -- input lane still checks the current native trajectory before release.
        if PV.angle_gap(v.yaw,target_yaw)>.35 or PV.angle_gap(target_pitch,v.pitch)>.35
            or not GrenadeTurn14621.pitch_reachable(target_pitch,self._min_pitch,self._max_pitch) then return end
        local dt=math.max(0,math.min(.05,now-(v.last_turn_t or now)))
        v.last_turn_t=now
        local new_yaw,new_pitch,speed,ready=GrenadeTurn14621.step(orientation.yaw,orientation.pitch,
            target_yaw,target_pitch,dt,v.grenade_turn_speed,v.grenade_urgent,self._min_pitch,self._max_pitch)
        if new_yaw then
            orientation.yaw,orientation.pitch=new_yaw,new_pitch
            v.last_yaw47,v.last_pitch47=new_yaw,new_pitch
            v.grenade_turn_speed=speed
            v.grenade_aligned=ready
        end
    end

    -- R6: DefaultPlayerOrientation.pre_update is shared with the SmartMelee
    -- Shivs view under the same DMF identity; DMF kept only one of them.
    local function register6(cls,method,fn)
        if type(mod._smart_hook_mux146)=="function" then
            return mod._smart_hook_mux146("hook_safe",cls,method,"abilities_view",fn)
        end
        return mod:hook_safe(cls,method,fn)
    end
    -- R7 plan step: Syringe camera turn. The native aim action (target_ally)
    -- selects only the ally hit by the camera ray, so while that action runs
    -- the camera is steered onto the chosen ally's torso and finishes with an
    -- exact snap. Physical look, another camera owner, UI, a lost line of
    -- sight or the deadline release it; nothing is restored afterwards.
    mod._sa_syringe_turn_r7=function(owner,now)
        local tx=mod._sa_tx
        local turn=tx and tx.def and tx.def.kind=="dauntless_syringe" and tx.syringe_turn_r7
        if type(turn)~="table" or turn.released or tx.phase~="item-wield" then return end
        local o=owner and owner._orientation
        turn.request_seq=turn.request_seq or mod._sa_look_seq or 0
        turn.deadline=turn.deadline or now+1.6
        local why
        if not o or not PV.finite(o.yaw) or not PV.finite(o.pitch) then why="orientation-invalid"
        elseif not mod._active or mod._sg_ui_guard_blocked then why="inactive-or-ui"
        elseif mod._sa_view or mod._sa_claw_focus or mod._sa_assail_focus or smartpet_camera_busy() then why="camera-owner"
        elseif (mod._sa_look_seq or 0)~=turn.request_seq then why="physical-look"
        elseif now>turn.deadline then why="deadline"
        elseif not tx.target or not (HEALTH_ALIVE and HEALTH_ALIVE[tx.target]) then why="ally-gone" end
        local eye,point
        if not why then
            eye=select(1,h.camera({player=owner._player,unit=tx.unit}))
            local node=Unit.has_node(tx.target,"j_spine") and Unit.node(tx.target,"j_spine")
            point=node and Unit.world_position(tx.target,node) or pos(tx.target)
            if not eye or not point then why="geometry-unavailable" end
        end
        if not why and (not turn.los_t or now-turn.los_t>=.085) then
            turn.los_t=now
            local pw=world()
            if not pw or not los(pw,eye,point) then why="los-lost" end
        end
        local ty,tp
        if not why then
            ty,tp=PV.bearing(xyz(eye),xyz(point),0)
            if not ty or not tp then why="bearing-unavailable" end
        end
        if why then
            turn.released=why
            bump("syringe_turn_release_r7:"..why)
            return
        end
        local dy,dp=Assail46.delta(o.yaw,ty),Assail46.delta(o.pitch,tp)
        local dt=math.max(.008,math.min(.05,now-(turn.last_t or now-.016)))
        turn.last_t=now
        local rate=14*dt
        local sy,sp=dy,dp
        if math.abs(dy)>rate or math.abs(dp)>rate then
            local scale=rate/math.max(math.abs(dy),math.abs(dp))
            sy,sp=dy*scale,dp*scale
        elseif not turn.aligned then
            turn.aligned=true
            bump("syringe_turn_aligned_r7")
        end
        local pitch=Assail46.delta(0,o.pitch)+sp
        if PV.finite(owner._min_pitch) then pitch=math.max(owner._min_pitch,pitch) end
        if PV.finite(owner._max_pitch) then pitch=math.min(owner._max_pitch,pitch) end
        o.yaw=(o.yaw+sy)%(2*math.pi)
        o.pitch=pitch%(2*math.pi)
    end
    register6("DefaultPlayerOrientation", "pre_update", function(self,main_t,main_dt,input_service)
        if mod._sa_tx or mod._sa_assail_focus or mod._sa_claw_focus or mod._sa_view then
            local tx=mod._sa_tx or (mod._sa_view and mod._sa_view.tx)
            local player,targeting=mod._sa_current_owner18(tx and tx.unit)
            if not player or not self or self._player~=player or self._smart_targeting_extension~=targeting then return end
            mod._sa_capture_physical_look47(input_service,h.now())
        end
        if mod._sa_tx and mod._sa_tx.syringe_turn_r7 then
            local ok,err=pcall(mod._sa_syringe_turn_r7,self,h.now())
            if not ok then
                mod._sa_tx.syringe_turn_r7.released="error"
                mod:warning("SmartAbilities R7 Syringe turn fail-closed: %s",tostring(err))
            end
        end
        if mod._sa_assail_focus then
            local ok,err=pcall(assail_focus_update,self and self._orientation,h.now())
            if not ok then
                mod._sa_assail_focus=nil
                mod:warning("SmartAbilities HOTFIX46 ASSAIL focus fail-closed: %s",tostring(err))
            end
        end
        if mod._sa_claw_focus then
            local orientation=self and self._orientation
            local ok, err=pcall(claw_focus_update,orientation,h.now(),self)
            if not ok then
                claw142_release("camera-error",h.now())
                if option("smart_claw_telemetry",true) then
                    mod:warning("CLAW38 AIM fail-closed: %s",tostring(err))
                end
            end
        end
        local v=mod._sa_view
        if not v then return end
        local now=h.now()
        local o=self and self._orientation
        if not o or not PV.finite(o.yaw) or not PV.finite(o.pitch) then
            if v.tx then v.tx._sa68_view_release_reason="native-orientation-invalid" end
            bump("view_restore_retired47")
            mod._sa_view=nil
            return
        end
        if not mod._active then
            -- Leaving the mission invalidates orientation ownership entirely.
            if v.tx then v.tx._sa68_view_release_reason="mission-inactive" end
            mod._sa_view=nil
            return
        end
        if v.restore then
            if now < (v.restore_t or 0) then return end
            local tx,clock=v.tx,mod.smart_time
            local same=tx and clock and mod._sa_tx==nil and v.restore_permitted47
                and v.orientation47==o and v.orientation_owner47==self
                and tx.input_epoch24==(mod._intent_epoch or 0)
                and tx.clock_generation24==clock:generation()
                and tx.simulation_generation24==clock:simulation_generation()
                and not mod._sg_ui_guard_blocked and not busy() and not defense()
                and not smartpet_camera_busy() and not mod._sa_assail_focus and not mod._sa_claw_focus
                and PV.restore_allowed(v.snap_seq,mod._sa_look_seq)
                and PV.aligned(o.yaw,o.pitch,v.last_yaw47,v.last_pitch47,.012)
                and PV.finite(v.saved_yaw) and GrenadeTurn14621.pitch_reachable(v.saved_pitch,self._min_pitch,self._max_pitch,0)
            if same then
                local before_yaw,before_pitch=o.yaw,o.pitch
                o.yaw,o.pitch=v.saved_yaw%(2*math.pi),v.saved_pitch%(2*math.pi)
                bump("penance_view_restored")
                mod:info("SMARTVIEW47 owner=SmartAbilities tx=%s restore=applied yaw=%s->%s pitch=%s->%s",tostring(tx.id),tostring(before_yaw),tostring(o.yaw),tostring(before_pitch),tostring(o.pitch))
            else
                bump("view_restore_retired47")
                mod:info("SMARTVIEW47 owner=SmartAbilities tx=%s restore=retired reason=ownership-or-view-changed",tostring(tx and tx.id))
            end
            mod._sa_view=nil
            return
        end
        if v.stage == "committed_knife" then
            if not track_knife18(v,o,self) then
                v.tx._knife_view_finished18=true
                mod._sa_view=nil
            end
            return
        end
        if v.stage == "snapped" and (mod._sa_tx ~= v.tx or not mod._active) then
            view_release(v.tx,now,"snapped-owner-changed")
            return
        end
        if v.stage=="snapped" and (v.target_yaw or v.continuation) then
            track_grenade18(v,o,self,now)
            return
        end
        if v.stage ~= "await_snap" then return end
        local release_reason
        if mod._sa_tx ~= v.tx then release_reason="owner-changed"
        elseif not mod._active then release_reason="mission-inactive"
        elseif not view_allowed66(v.tx) then release_reason="view-disabled"
        elseif mod._sg_ui_guard_blocked==true then release_reason="ui"
        elseif smartpet_camera_busy() then release_reason="pet-camera-owner"
        elseif h.now() > v.deadline then release_reason="deadline"
        elseif (mod._sa_look_seq or 0) ~= v.request_seq then release_reason="physical-look" end
        if release_reason then
            view_release(v.tx,now,release_reason)
            return
        end
        if not ((v.tx and v.tx._smart_grenade66 and not v.tx.manual_wielded
                and PV.throw_envelope(o.yaw,o.pitch,v.yaw,v.pitch,view_turn_limit66(v.tx)))
            or (not (v.tx and v.tx._smart_grenade66 and not v.tx.manual_wielded)
                and PV.within(o.yaw,o.pitch,v.yaw,v.pitch,view_turn_limit66(v.tx)))) then
            view_release(v.tx,now,"native-view-outside-envelope")
            return
        end
        if v.tx and v.tx._smart_grenade66 and not v.tx.manual_wielded
            and not GrenadeTurn14621.pitch_reachable(v.pitch,
                self._min_pitch,self._max_pitch) then
            -- The previous build regarded arrival at a CLAMPED camera pitch
            -- as completed native aim even if the validated throw arc needed
            -- an unreachable pitch. Retry the next finite native trajectory
            -- probe instead of issuing G on a different ballistic arc.
            v.tx._aim_stage='search'
            v.tx._aim_last_probe=now
            mod._sa_view=nil
            bump('grenade_native_pitch_probe_skip14623')
            return
        end
        if v.tx and v.tx._smart_grenade66 and not v.tx.manual_wielded then
            -- The physical-look sequence above vetoes this existing lease
            -- in the same frame. Quiet auto-G keeps its bounded smooth turn.
            if not v.saved_yaw then v.saved_yaw,v.saved_pitch=o.yaw,o.pitch end
            -- A GC/low-FPS stall is not a manual cancellation; consume at
            -- most one guarded steering substep and recheck native readiness.
            local dt=math.max(0,math.min(.2,now-(v.last_turn_t or now)))
            v.last_turn_t=now
            local yaw,pitch,speed,ready=GrenadeTurn14621.step(o.yaw,o.pitch,
                v.yaw,v.pitch,dt,v.grenade_turn_speed,v.grenade_urgent,
                self._min_pitch,self._max_pitch)
            if not yaw then view_release(v.tx,now,"native-turn-unavailable");return end
            v.grenade_turn_speed=speed
            o.yaw,o.pitch=yaw,pitch
            v.last_yaw47,v.last_pitch47=yaw,pitch
            v.orientation47,v.orientation_owner47=o,self
            if not ready then return end -- native align first, never speculative G
        else
            v.saved_yaw,v.saved_pitch=o.yaw,o.pitch
            if not PV.finite(v.yaw) or not GrenadeTurn14621.pitch_reachable(v.pitch,self._min_pitch,self._max_pitch,0) then
                view_release(v.tx,now,"native-view-invalid47")
                return
            end
            o.yaw,o.pitch=v.yaw%(2*math.pi),v.pitch%(2*math.pi)
            v.last_yaw47,v.last_pitch47=o.yaw,o.pitch
            v.orientation47,v.orientation_owner47=o,self
        end
        v.snap_seq=mod._sa_look_seq
        v.stage="snapped"
        v.snapped_t=now
        bump("penance_view_snap")
    end)
    local function next_penance_aim(tx, ctx, s, ws, pw, now)
        local e=target_present(s,tx.target)
        local area_only52=tx.def.kind=="holy" and tx.strategy=="holy_area_fire49"
        if area_only52 then
            e=mod._sa_holy_area_anchor52(tx,nil,false)
            if not e then return false,"holy-area-recipient-retired52" end
        end
        local eye=select(1,h.camera(ctx))
        if not e or not eye or not pw then return false,"penance-target-not-visible" end
        local kind=tx.def.kind
        local offset=tx.def.throwable and .75 or (kind=="claw" and .70 or 1.05)
        local _,_,cam_rot=h.camera(ctx)
        if not cam_rot then return false,"native-camera-unavailable" end
        local cam_yaw,cam_pitch=Quaternion.yaw(cam_rot),Quaternion.pitch(cam_rot)
        local target={x=e.x,y=e.y,z=e.z}
        local pitch_probe=tx._aim_probe or 1
        if tx.def.throwable then
            -- HOTFIX116: try at most three pack-centered points, exactly one
            -- native trajectory and first-contact validation per update tick.
            -- Strict last-grenade, manual-look, collision, rescue/penance safety
            -- and native view ownership are intentionally unchanged.
            -- Rebuild a stale anchor set once per transaction, never extend
            -- the original transaction deadline or replace the selected target.
            if tx._smart_grenade66 and not tx.manual_wielded and not tx.penance_id
                and tx._aoe116_origin11 and not tx._aoe116_refreshed11
                and P.distance_squared(e,tx._aoe116_origin11)>1 then
                tx._aoe116_anchors=nil;tx._aim_probe=1;pitch_probe=1
                tx._aoe116_refreshed11=true
            end
            if not tx._aoe116_anchors then
                tx._aoe116_origin11={x=e.x,y=e.y,z=e.z}
                if not area_only52 and tx._smart_grenade66 and not tx.penance_id and AoE116.eligible(kind) then
                    tx._aoe116_anchors=AoE116.optional_anchors18(mod.smart_api,e,s.enemies or {},kind,3)
                else
                    tx._aoe116_anchors={{x=e.x,y=e.y,z=e.z,kind='target'}}
                end
            end
            local per_point=#PV.throw_pitches+1
            local point_index=math.floor((pitch_probe-1)/per_point)+1
            if point_index>#tx._aoe116_anchors then return false,"no-safe-native-throw-arc" end
            target=tx._aoe116_anchors[point_index]
            local pitch_index=(pitch_probe-1)%per_point+1
            pitch_probe=pitch_index
            tx._aim_probe=(tx._aim_probe or 1)+1
        end
        local yaw,pitch,dist=PV.bearing(xyz(eye),target,offset)
        if not yaw or dist>70 then return false,"penance-target-out-of-range" end
        if tx.def.throwable then
            -- Preserve the current human-selected pitch as the first probe.
            -- All subsequent probes are from the fixed bounded native arc set.
            pitch=pitch_probe==1 and cam_pitch or PV.throw_pitches[pitch_probe-1]
        end
        local auto_throw=tx._smart_grenade66 and not tx.manual_wielded
        if not ((auto_throw and PV.throw_envelope(cam_yaw,cam_pitch,yaw,pitch,view_turn_limit66(tx)))
            or (not auto_throw and PV.within(cam_yaw,cam_pitch,yaw,pitch,view_turn_limit66(tx)))) then
            -- Pitch probes remain legal only when yaw itself is feasible.
            -- Otherwise fail promptly, preserving human camera ownership.
            if PV.angle_gap(cam_yaw,yaw)>view_turn_limit66(tx) then
                return false,"penance-turn-over-limit"
            end
            if tx.def.throwable then
                return nil,"penance-pitch-out-of-range"
            end
            return false,"penance-pitch-out-of-range"
        end
        local rot=Quaternion.from_yaw_pitch_roll(yaw,pitch,0)
        local ok,valid
        if tx.def.throwable and not tx.manual_wielded and not tx.emergency58 and not tx.beast_rescue then
            if mod.smart_api and mod.smart_api.run_family_optional then
                valid=mod.smart_api:run_family_optional("SmartAbilities.GrenadeViewProbe21",.003,function(stop)
                    return geometry(ctx,s,tx,ws,pw,false,rot,stop)==true
                end)
            end
            if valid==nil then return nil,"optional-budget21" end
            ok=true
        else ok,valid=pcall(geometry,ctx,s,tx,ws,pw,false,rot) end
        if not ok or valid ~= true then
            if tx.def.throwable then return nil end
            return false,"native-aim-veto"
        end
        mod._sa_view={tx=tx,stage="await_snap",yaw=yaw,pitch=pitch,
            request_seq=mod._sa_look_seq,
            deadline=now+((tx._smart_grenade66 and not tx.manual_wielded) and 1.15 or .42),
            last_turn_t=now,grenade_turn_speed=0,
            grenade_urgent=(tx._smart_grenade66 and not tx.manual_wielded
                and e.distance and e.distance<=4.0) == true}
        if tx._smart_grenade66 and not tx.manual_wielded and not tx.penance_id then
            local view=mod._sa_view
            view.ctx=ctx
            if area_only52 then
                -- Fixed approved location; no target tracking from a nil NPC.
                view.continuation=true
            else
                view.target_yaw,view.target_pitch=PV.bearing(xyz(eye),e,.75)
            end
        end
        tx._aim_stage="await_snap"
        tx._aim_yaw,tx._aim_pitch=yaw,pitch
        return nil
    end
    local function continue_grenade18(tx,ctx,s,ws,pw,now,fixed,elapsed)
        local original=grenade_continuation_anchor18(tx,ws,fixed)
        local area_only52=tx.def.kind=="holy" and tx.strategy=="holy_area_fire49"
        if area_only52 and not mod._sa_holy_area_anchor52(tx,original,false) then return false end
        local stamp=tx._sa_native_stamp24
        local view=mod._sa_view
        if not original or not pw or not finite(elapsed) or not stamp
            or stamp.grenade_look_seq~=mod._sa_look_seq or not view_allowed66(tx)
            or (view and (view.tx~=tx or view.restore or view.stage~="snapped"))
            or mod._sa_claw_focus or mod._sa_assail_focus or smartpet_camera_busy() then return false end
        local eye,_,rotation=h.camera(ctx)
        if not eye or not rotation then return false end
        local state=tx._sa_grenade_continuation18
        if not state then
            local yaw,pitch=Quaternion.yaw(rotation),Quaternion.pitch(rotation)
            local pitches={pitch}
            for _,candidate in ipairs(PV.throw_pitches) do
                if math.abs(candidate-pitch)>.035 and math.abs(candidate-pitch)<=.35 then pitches[#pitches+1]=candidate end
                if #pitches>=4 then break end
            end
            local target=target_present(s,tx.target) or original
            local anchors=area_only52 and {original}
                or AoE116.optional_anchors18(mod.smart_api,target,s.enemies,tx.def.kind,3,true)
            state={yaw=yaw,pitch=pitch,pitches=pitches,anchors=anchors,
                index=1,deadline=math.min(now+.60,tx.phase_t+2),next_probe=now}
            tx._sa_grenade_continuation18=state
            return true -- the current native trajectory already consumed this tick's geometry probe
        end
        if now>=state.deadline then return false end
        if state.placement then
            state.placement=nil -- the freshly read native trajectory still missed; try the next candidate
            return true
        end
        if now<state.next_probe then return true end
        local count=#state.pitches
        local placement=state.anchors[math.floor((state.index-1)/count)+1]
        if not placement then return false end
        local pitch=state.pitches[(state.index-1)%count+1]
        local yaw=PV.bearing(xyz(eye),placement,.75)
        state.next_probe=now+.045
        if not yaw or PV.angle_gap(state.yaw,yaw)>.35 then state.index=state.index+1;return true end
        local candidate=Quaternion.from_yaw_pitch_roll(yaw,pitch,0)
        local accepted21
        if mod.smart_api and mod.smart_api.run_family_optional then
            accepted21=mod.smart_api:run_family_optional("SmartAbilities.GrenadeAlternate21",.003,function(stop)
                return projectile(ctx,s,tx,ws,pw,true,candidate,placement,elapsed,stop)==true
            end)
        end
        if accepted21==nil then return true end -- existing bounded deadline, never a release permit
        state.index=state.index+1
        if not accepted21 then return true end
        view=view or {tx=tx,stage="snapped",snap_seq=mod._sa_look_seq,ctx=ctx}
        view.yaw,view.pitch,view.continuation=yaw,pitch,true
        view.grenade_aligned,view.last_turn_t=false,now
        mod._sa_view=view
        state.placement=placement
        return true
    end
    local function capture_native24(tx,ctx,a,ws,fixed_t,s)
        if tx.id == "cryptic_chordclaw" and tx.def.kind == "claw" then
            -- Capture the weapon identity before the owned F edge. The native
            -- Chordclaw activation (and cost) lives in this component.
            return {fixed_t=fixed_t, ordinary=false, claw27=true, unit=ctx.unit,
                start_t=ws.action_start_t, context=ws.action_context_id146,
                template=ws.template and ws.template.name}
        end
        local ordinary = not tx.def.weapon and tx.def.kind ~= "item_quick"
            and tx.def.kind ~= "quick_flash"
        local component = comp(ctx.unit, ordinary and tx.def.slot .. "_action" or "weapon_action")
        local quick=tx.def.kind=="item_quick" or tx.def.kind=="quick_flash"
        local shooting=(quick or tx.def.kind=="drone") and comp(ctx.unit,"shooting_status") or nil
        local knife_aim
        if shooting and tx.def.kind=="item_quick" then
            local _,_,rotation=h.camera(ctx)
            if rotation then
                knife_aim={yaw=Quaternion.yaw(rotation),pitch=Quaternion.pitch(rotation),
                    look_seq=mod._sa_look_seq,limit=math.acos(math.min(1,math.max(.987,n(s.smart_g_fov_dot,.987))))}
            end
        end
        local stamp={fixed_t=fixed_t, ordinary=ordinary,
            start_t=native_component_field(component,"start_t"),
            context=native_component_field(component,"action_context_id"),
            template=ordinary and a and a.native_template24 or nil,
            shots=native_component_field(shooting,"num_shots"),
            shot_t=native_component_field(shooting,"shooting_end_time"),
            grenade_look_seq=tx.def.throwable and mod._sa_look_seq or nil,
            knife_slot=quick and shooting and ws.slot or nil,
            knife_weapon=quick and shooting and ws.template or nil,knife_aim=knife_aim}
        if tx.def.kind=="item_shield" then
            local weapon=ext(ctx.unit,"weapon_system")
            stamp.handler=weapon and weapon._action_handler
            stamp.component=component
            stamp.source_weapon=ws.template
        end
        return stamp
    end
    local function ordinary_native_started24(tx,a,fixed_t)
        local before=tx._sa_native_stamp24
        if not before or before.ordinary ~= true or tx._sa_input_issued ~= true or not a
            or not finite(before.fixed_t) or not finite(fixed_t)
            or not finite(a.action_start24) or a.action_start24 < before.fixed_t - .000001
            or a.action_start24 > fixed_t + .000001
            or type(before.template) ~= "string" or before.template ~= a.native_template24
            or a.action_template24 ~= before.template then return false end
        local changed=finite(before.context) and finite(a.action_context24)
            and before.context ~= a.action_context24
        if finite(before.context) and finite(a.action_context24) and not changed then return false end
        if not changed and not (finite(before.start_t) and a.action_start24 > before.start_t) then return false end
        if finite(before.start_t) and a.action_start24 < before.start_t then return false end
        local template=ability_template_r11(before.template)
        local name=a.action_name24 ~= "none" and a.action_name24 or a.previous_action24
        local action=template and template.actions and template.actions[name]
        -- ActionHandler retains start_t/context and previous_action_name after
        -- _finish_action. This catches a short native activation between polls
        -- without promoting an aim animation, buff, resource edge or input.
        local started=type(action)=="table" and action.consume_ability_usage_cost==true
        local running=a.action_name24~="none"
        if started and changed and running and finite(a.action_end24) and a.action_end24>a.action_start24 then
            local stamp=tx._sa_native_deadline18
            if not stamp or stamp.context~=a.action_context24 or stamp.start~=a.action_start24 or stamp.name~=name then
                tx._sa_native_deadline18={context=a.action_context24,start=a.action_start24,name=name,
                    ends=a.action_end24}
            end
        end
        local terminal=false
        if started and changed and not running and finite(a.action_end24) and a.action_end24<=fixed_t+.000001 then
            local stamp=tx._sa_native_deadline18
            -- The pinned ordinary ability handler has no per-kind duration overrides.
            local ends=stamp and stamp.context==a.action_context24 and stamp.start==a.action_start24
                and stamp.name==name and stamp.ends
                or finite(action.total_time) and finite(a.action_scale24) and a.action_scale24>0
                    and a.action_start24+action.total_time/a.action_scale24
            terminal=finite(ends) and a.action_end24+.000001>=ends
        end
        local applied=started and changed and action.consume_usage_cost_at_start==true and a.cast_buff18==true
            and (action.kind=="stance_change" or action.kind=="veteran_combat_ability")
            and finite(a.cast_buff_started18) and a.cast_buff_started18>=a.action_start24-.000001
            and a.cast_buff_started18<=fixed_t+.000001
        return started, terminal, applied
    end
    local function quick_native_started24(tx,ws,fixed_t)
        local before=tx._sa_native_stamp24
        local started,context=ws.action_start_t,ws.action_context_id146
        if not before or before.ordinary~=false or tx._sa_input_issued~=true
            or not finite(before.fixed_t) or not finite(fixed_t) or not finite(started)
            or started<before.fixed_t-.000001 or started>fixed_t+.000001
            or finite(before.start_t) and started<before.start_t then return false end
        if finite(before.context) and finite(context) then return context~=before.context end
        return finite(before.start_t) and started>before.start_t
    end
    local function quick_flash18(tx,ctx,ws,fixed)
        if tx.def.kind~="quick_flash" and tx.def.kind~="item_quick" then return false,false end
        local action=comp(ctx.unit,"weapon_action")
        local name=tx.def.kind=="item_quick" and "grenade_ability_zealot_throwing_knives"
            or "grenade_ability_quick_flash_grenade"
        local running=ws.action_name==name
        local before=tx._sa_native_stamp24
        if not before or ws.slot~=before.knife_slot or ws.template~=before.knife_weapon
            or not quick_native_started24(tx,ws,fixed)
            or not (running or ws.action_name=="none" and native_component_field(action,"previous_action_name")==name)
            or native_component_field(action,"used_input")~=tx.native_input_key24 then return false,false end
        local shot=comp(ctx.unit,"shooting_status")
        local count,t=native_component_field(shot,"num_shots"),native_component_field(shot,"shooting_end_time")
        local setting=ws.template.actions and ws.template.actions[name]
        local scale=ws.time_scale
        local release=finite(before.shots) and finite(count) and count==before.shots+1
            and finite(t) and t<=fixed+.000001 and setting and finite(setting.fire_time)
            and finite(scale) and scale>0 and t+.018>=ws.action_start_t+setting.fire_time/scale
        return release==true,running and setting and setting.uninterruptible==true
    end
    local function resource_spent18(tx,a)
        return a and type(tx.pool)=="string" and a.pool==tx.pool
            and (finite(a.charges) and finite(tx.charges_before) and a.charges<tx.charges_before
                or finite(a.resource) and finite(tx.resource_before) and a.resource<tx.resource_before-.01)
    end
    local function deployment_observed18(tx,ctx,ws,fixed,spent)
        local kind=tx.def.kind
        if (kind~="drone" and kind~="item_stimm") or ctx.unit~=tx.unit then return false end
        if not spent and not tx.resource_observed then return false end
        if ws.slot~="slot_combat_ability" or not own_weapon(ws,tx.def)
            or not quick_native_started24(tx,ws,fixed) or not finite(ws.action_context_id146)
            or not finite(ws.time_scale) or ws.time_scale<=0 then return false end
        local name=ws.action_name
        local action=ws.template.actions and ws.template.actions[name]
        if not action or action.consume_ability_usage_cost~=true then return false end
        local delay=kind=="drone" and action.fire_time or action.place_time
        if not finite(delay) or not FixedFrame or type(FixedFrame.clamp_to_fixed_time)~="function" then return false end
        local fixed_ok, trigger=pcall(FixedFrame.clamp_to_fixed_time,delay/ws.time_scale)
        if not fixed_ok or not finite(trigger) then return false end
        if kind=="drone" then
            if (name~="action_instant_release_drone" and name~="action_release_drone")
                or action.kind~="spawn_projectile" or not finite(action.fire_time) then return false end
            local stamp=tx._sa_native_stamp24
            local shooting=comp(ctx.unit,"shooting_status")
            local shot_time=native_component_field(shooting,"shooting_end_time")
            -- The weapon extension may clear the streak count during equip.
            -- ActionSpawnProjectile stamps the native payment frame itself.
            return finite(shot_time) and finite(stamp.shot_t)
                and shot_time>stamp.shot_t and shot_time<=fixed+.000001
                and math.abs(shot_time-ws.action_start_t-trigger)<.00001
        end
        if name~="action_release" or action.kind~="place_deployable" then return false end
        local placement=comp(ctx.unit,"action_place")
        local place_start=native_component_field(placement,"can_place_time")
        -- Stimm Field consumes its ability charge inside _place_unit. A
        -- can-place sample alone, or the release animation, cannot settle it.
        return finite(place_start) and place_start>=ws.action_start_t-.000001
            and native_component_field(placement,"can_place")==true and fixed+.000001>=place_start+trigger
    end
    local function syringe_use_observed18(tx,ctx,ws,fixed)
        if tx.def.kind~="item_inject" or ctx.unit~=tx.unit then return false end
        if tx._sa_syringe_used18 then return true end
        if ws.slot~=tx.native_slot24 or ws.action_name~="action_use_self"
            or not ws.template or ws.template.name~=tx.def.weapon
            or not native_item_actions(ws,"inject") or not quick_native_started24(tx,ws,fixed) then return false end
        local settings=ws.template.actions.action_use_self
        local weapon=ext(ctx.unit,"weapon_system")
        local handler=weapon and weapon._action_handler
        local data=handler and handler._registered_components and handler._registered_components.weapon_action
        local running=data and data.running_action
        -- Native ActionUseSyringe sets _did_use on the actual self-use frame.
        -- The policy also requires the separate debit from this exact pool.
        local used=running and running._action_settings==settings and running._player_unit==ctx.unit
            and settings.kind=="use_syringe" and settings.self_use==true
            and settings.consume_ability_usage_cost==true and running._ability_type==tx.def.slot
            and running._did_use==true or false
        if used then tx._sa_syringe_used18=true end
        return used
    end
    local function syringe_offense18(s,ctx,stop21)
        local id="broker_ability_syringe"
        local ability=s.abilities[id]
        if not ability or ability.ready~=true or ability.active~=false
            or ability.renewable_native11~=true or not finite(ability.charges)
            or ability.charges<=0 then return false end
        local talent=ext(ctx.unit,"talent_system")
        for name,data in pairs(TalentSettings26 and TalentSettings26.broker_stimm or {}) do
            if stop21 and stop21() then return false end
            local stats=data.buff_data and data.buff_data.stat_buffs
            if stats and ((stats.power_level_modifier or 0)>0 or (stats.attack_speed or 0)>0) then
                local tier=call(talent,"buff_template_tier",name)
                if finite(tier) and tier>0 then return true end
            end
        end
        return false
    end
    local function throw_observation18(tx,ctx,ws,fixed)
        if not tx.def.throwable or not own_weapon(ws,tx.def) or not finite(fixed)
            or not finite(tx.throw_release_fixed25) or not finite(ws.action_start_t)
            or ws.action_start_t<tx.throw_release_fixed25-.000001 or ws.action_start_t>fixed+.000001
            or not SB.throw_started_after_release(ws.action_start_t,ws.action_context_id146,
                tx.throw_release_native_start_t,tx.throw_release_native_context_id) then return false,false end
        local expected=tx.throw_mode=="overhand" and "action_throw_grenade" or "action_underhand_throw_grenade"
        if ws.action_name~=expected then return false,false end
        local weapon=ext(ctx.unit,"weapon_system")
        local handler=weapon and weapon._action_handler
        local data=handler and handler._registered_components and handler._registered_components.weapon_action
        local running=data and data.running_action
        local action=ws.template.actions and ws.template.actions[expected]
        -- The native local spawn path clears this marker before payment. The
        -- server projectile and damage remain separate observations.
        return true, running and running._action_settings==action and running._weapon_template==ws.template
            and running._player_unit==ctx.unit and finite(action and action.spawn_at_time)
            and running._spawn_at_time==nil
    end
    local function settle_before_yield18(tx,s,ctx,ws)
        local a=s.abilities[tx.id]
        local fixed=native_now_next21()
        local spent=resource_spent18(tx,a)
        local _,terminal,applied=ordinary_native_started24(tx,a,fixed)
        local _,thrown=throw_observation18(tx,ctx,ws,fixed)
        local committed=terminal or applied or thrown or tx._sa_throw_release_observed25
            or syringe_use_observed18(tx,ctx,ws,fixed)
            or deployment_observed18(tx,ctx,ws,fixed,spent)
            or quick_flash18(tx,ctx,ws,fixed)
        return (committed or tx._sa_settlement19 and tx._sa_settlement19.terminal) and P.settle_native_activation18(tx,{
            valid=s.valid,unit=s.unit,signature=s.signature,now=s.now,input_epoch=s.input_epoch,
            clock_generation=s.clock_generation,simulation_generation=s.simulation_generation,
            confirmed_activation18=true,resource_spent=spent,
            native_receipt19=mod._sa_settlement19 and mod._sa_settlement19.read(tx),
        })
    end
    local function effect73_open(tx,now)
        if not tx or tx._effect73_opened or not tx.id or not tx.unit
            or tx.action_observed ~= true or not mod._sa_current_owner18(tx.unit) or mod._sa_tx~=tx then return end
        if tx.def.throwable then
            local receipt=mod._sa_settlement19 and mod._sa_settlement19.read(tx)
            if not receipt or receipt.throw_dispatch~=true then return end
        elseif tx.def.kind=="drone" or tx.def.kind=="quick_flash" or tx.def.kind=="item_quick"
            or tx.def.kind=="item_stimm" or tx.def.kind=="item_inject" then
            local receipt=mod._sa_settlement19 and mod._sa_settlement19.read(tx)
            if not receipt or not (receipt.projectile_local_dispatch or receipt.deployment_host or receipt.syringe_used) then return end
        end
        tx._effect73_opened=mod._sa_effect73:open(tx.id,now,observer_epoch)
    end
    local function finish(tx, out, now)
        -- INPUT / native start / server-specific damage / recovery are
        -- independent evidence levels. A finished animation is not a hit.
        if tx then
            -- R4 live log 2026-12-17: every Whip finished unconfirmed or as
            -- manual-takeover although Faith fell (100 -> 81 after the press);
            -- the fast unconfirmed retry then whipped the same Hound again.
            -- action_whip_left pays at start (consume_usage_cost_at_start), so
            -- a debit of the combat pool after our issued input is a paid use.
            -- It only selects the normal retry gap; it is not a hit receipt.
            -- R6 live log: the Buff Drone shows the same pattern (Faith
            -- 57.6 -> 11.1 after our press, finish "unconfirmed");
            -- action_place has consume_ability_usage_cost.
            if tx.def and (tx.def.kind=="dauntless_whip" or tx.def.kind=="dauntless_buff_drone")
                and tx._sa_input_issued==true
                and tx.resource_observed~=true and type(tx.balance_seen142)=="number"
                and type(tx.resource_before)=="number" and tx.balance_seen142<tx.resource_before-.01 then
                tx.resource_observed=true
                bump(tx.def.kind=="dauntless_whip" and "whip_paid_unverified_r4" or "drone_paid_unverified_r6")
            end
            tx._sa_finish_reason24=out and out.why or "UNKNOWN"
            if out and out.why=="manual-takeover" and mod._sa_note_manual_key_r8 then mod._sa_note_manual_key_r8("takeover") end
            if mod._sa_settlement19 then mod._sa_settlement19.summary(tx) end
            -- Fallback for a same-frame abort; dedup prevents re-attributing
            -- observations that were already recorded at P.step().
            bridge_observe146(tx,now)
            bridge_emit146('TRANSACTION_FINISHED',tx,now)
        end
        effect73_open(tx,now)
        local impact17=mod.smart_learning and mod.smart_learning.impact
        if DEBUG_AOE116 and tx and tx.def and tx.def.throwable and tx._sa_input_issued ~= true then
            mod:info("SMARTGRENADE100 no-input id=%s reason=%s phase=%s aim=%s target=%s elapsed=%.3f",
                tostring(tx.id),tostring(out and out.why or "unknown"),
                tostring(tx._before_done_phase or tx.phase),tostring(tx._aim_stage),
                tostring(tx.target),math.max(0,now-(tx.started or now)))
        end
        local reach143=tx and ability_reach143(tx.id)
        if tx and tx._sa144_txid then
            mod:info("SMARTTX144 tx=%d event=finish id=%s reason=%s native_action=%s resource=%s elapsed=%.3f input_issued=%s charges_observed=%s balance_observed=%s effect=SEPARATE_OBSERVATION",
                tx._sa144_txid,tostring(tx.id),tostring(out and out.why or 'unknown'),
                tostring(tx.action_observed==true),tostring(tx.resource_observed==true),
                math.max(0,now-(tx.started or now)),tostring(tx._sa_input_issued==true),
                tostring(tx.charges_seen142 or 'UNKNOWN'),tostring(tx.balance_seen142 or 'UNKNOWN'))
            mod:info("SMARTTX145 tx=%d event=outcome id=%s completed=%s reason=%s",
                tx._sa144_txid,tostring(tx.id),tostring(out.completed==true),tostring(out.why))
        end
        if reach143 then
            reach143.finished=(reach143.finished or 0)+1
            if out.completed==true then reach143.completed=reach143.completed+1 end
            if tx.action_observed then reach143.native_action=reach143.native_action+1 end
            if tx.resource_observed then reach143.native_resource=reach143.native_resource+1 end
            local reason=tostring(out and out.why or "unknown")
            reach143.reasons["finish:"..reason]=(reach143.reasons["finish:"..reason] or 0)+1
        end
        if tx and tx._impact17 and impact17 then
            local native=tx.action_observed or tx.resource_observed
            impact17.resolve(tx._impact17,native and 'native_activation' or
                (out and out.why=='resource-unavailable' and 'resource_veto' or 'unknown'),
                tx.action_observed and 'native-ability-action' or (tx.resource_observed and 'native-resource-change' or 'no-tactical-proof'))
        end
        if mod.smart_api then mod.smart_api:ability_finish(tx,out) end
        if mod.smart_api and tx then
            mod.smart_api:publish('SmartAbilities','abilities',{
                id=tostring(tx.id or 'unknown'),phase='finished',
                native_action=tx.action_observed==true,
                resource_edge=tx.resource_observed==true,
                reason=tostring(out and out.why or 'unknown')},.70,now)
        end
        if mod.smart_learning and tx and tx.id then
            if tx.action_observed or tx.resource_observed then
                if Effect73.supported(tx.id) then
                    -- A native input is a reliability signal, not tactical success.
                    -- Positive tactical evidence arrives separately from the exact
                    -- weapon/ability damage profile reported by the game.
                    mod.smart_learning.observe('SmartAbilities', tx._smart_learning_context,
                        tx.id, tx.action_observed and 0.08 or 0.04,
                        tx.action_observed and 'native_execution_only' or 'native_resource_only')
                else
                    -- For Relic, shields, stealth, taunt, drone and other effects
                    -- without a trustworthy native outcome sensor, remain UNKNOWN.
                    mod.smart_learning.note('SmartAbilities', 'native_activation_effect_not_proven')
                end
            elseif out and out.why == 'resource-unavailable' then
                -- A native resource veto is observable execution reliability,
                -- not evidence that the strategic F/G decision was harmful.
                mod.smart_learning.observe('SmartAbilities', tx._smart_learning_context,
                    tx.id, -0.5, 'native_resource_veto')
            else
                -- 'unconfirmed', interrupts, manual takeover and geometry vetoes
                -- are UNKNOWN, never automatic tactical failures.
                mod.smart_learning.note('SmartAbilities', 'unconfirmed_tx')
            end
        end
        bump(out.why or "finished")
        ability_61(tx.id,'finished')
        if tx.action_observed then ability_61(tx.id,'native_action') end
        if tx.resource_observed then ability_61(tx.id,'native_resource') end
        if not tx.action_observed and not tx.resource_observed then ability_61(tx.id,'unknown') end
        sa_reason("finish-" .. tostring(out.why or "unknown"), tx.id)
        if tx.id == "cryptic_chordclaw" then
            -- HOTFIX138: one concise record per actual transaction, keeping
            -- candidate/edge/native execution distinct. Zero frame-spam.
            local camera138=mod._sa_claw_focus
            mod:info("SMARTF138 result=%s phase=%s input_edge=%s native_action=%s native_resource=%s focus=%s first_locked_age=%.3f elapsed=%.3f",
                tostring(out and out.why or "unknown"), tostring(tx._before_done_phase or tx.phase),
                tostring(tx._claw_edge_issued==true or tx._sa_input_issued==true),
                tostring(tx.action_observed==true),tostring(tx.resource_observed==true),
                tostring(camera138 and camera138.stage or "none"),
                camera138 and camera138.first_locked_t and math.max(0,now-camera138.first_locked_t) or -1,
                math.max(0,now-(tx.started or now)))
            bump("claw_finished")
            local receipt19=tx._sa_settlement19
            if receipt19 and receipt19.kind=="cryptic_chordclaw_activation"
                and receipt19.local_activation and receipt19.ability_paid then
                bump("claw_confirmed")
                if tx.penance_id == "cryptic_chordclaw_kills_combo" then
                    -- Native activation confirmed, NOT a verified elite kill.
                    -- Maintain only a bounded opportunity chain.
                    -- One real ten-second window: subsequent native casts
                    -- do not silently extend it into an unbounded chain.
                    if not mod._sa_claw_chain_until or now >= mod._sa_claw_chain_until then
                        mod._sa_claw_chain_until=now+10
                    end
                    bump("claw_penance_chain_attempt")
                end
            end
            claw_reason("finish-" .. tostring(out.why or "unknown"))
        end
        if tx.action_observed then bump("native_action_observed") end
        if tx.resource_observed then bump("native_resource_change_observed") end
        -- Only count concrete burst/impact attempts. A stance activation is
        -- not proof of the kills/weakspots that the achievement actually needs.
        local objective=tx.penance_progress_id or tx.penance_confirmable and tx.penance_id
        if objective and tx.penance_progress_before and tx._sa_input_issued==true
            and tx.action_observed and out.completed and tx._sa_penance_admitted_at19 then
            local advisor = get_mod("PenanceAdvisor")
            local penance = advisor and advisor.smart_auto_penance
            if penance and type(penance.note_attempt) == "function" then
                local ok,noted=pcall(penance.note_attempt,objective,tx.penance_progress_before,{
                    objective=objective,admitted=true,native_action=true,execution_reported=true,
                    settlement=tx._sa_settlement19 and tx._sa_settlement19.completed==true
                        and "LOCAL_NATIVE_ROUTE_SETTLED19" or "UNKNOWN_UNQUALIFIED_ROUTE19",
                    serial=tx._sa144_txid,started=tx._sa_penance_admitted_at19,route=tx.id,
                    effect_instance=tx._sa_settlement19 and tx._sa_settlement19.effect_instance,
                    owner_token=tostring(tx.unit),slot=tx.def.slot})
                tx._sa_penance_noted19=ok and noted==true
            end
        end
        mod._sa_last = { id = tx.id, reason = out.why, at = now, action_observed = tx.action_observed,
            resource_observed = tx.resource_observed, strategy=tx.strategy,
            shards_issued=tx.assail_shots or 0 }
        -- Persist reason counters for the next full console log. Equipping G
        -- is never reported as a successful Assail attack by itself.
        sa_reason("txn:"..tostring(out.why or "unknown"),tx.id)
        if tx.manual_wielded and (tx.def.class=="psyker" or tx.def.throwable) then
            mod:info("SMARTABILITY65 manual-G-result id=%s why=%s native=%s spent=%s",
                tostring(tx.id),tostring(out.why),tostring(tx.action_observed),
                tostring(tx.resource_observed))
        end
        if tx.def.kind=="item_missile" then
            -- Equip/charge animation is not proof of a projectile. Report the
            -- observed native shoot_projectile action separately from resource use.
            bump("missile_transactions79")
            if out.why=="launcher-native-projectile-confirmed" then
                bump("missile_native_shots79")
            else
                bump("missile_unconfirmed79")
            end
            mod:info("SMARTABILITY79 MISSILE result=%s projectile_action=%s resource_change=%s backblast=%s",
                tostring(out.why),tostring(tx.action_observed==true),
                tostring(tx.resource_observed==true),tostring(tx.missile_blast_seen==true))
        end
        if tx.def.kind=="item_assail" then
            local focus=mod._sa_assail_focus
            if focus and focus.tx==tx then
                if (tx.action_observed or tx.resource_observed)
                    and out.why~="manual-takeover" then
                    focus.tx=nil
                    focus.follow_until=now+.28
                else
                    mod._sa_assail_focus=nil
                end
            end
            bump("assail_transactions")
            if tx.action_observed or tx.resource_observed then bump("assail_native_confirmed")
            else bump("assail_no_native_confirmation") end
            mod:info("SmartAbilities HOTFIX46 ASSAIL result=%s mode=%s shots=%d native_action=%s resource=%s",
                tostring(out.why),tostring(tx.strategy),tx.assail_shots or 0,
                tostring(tx.action_observed==true),tostring(tx.resource_observed==true))
        end
        local retry_gap86 = BossBurst86.retry_gap(tx, out)
        -- A confirmed paid native return can remove the artificial success
        -- gap. A cancellation or unknown terminal is not a rearm witness.
        local paid_return44=tx.def.dynamic_slot and mod._sa_settlement19
            and mod._sa_settlement19.paid_return44(tx) and tx.action_observed==true
        if paid_return44 then retry_gap86=0 end
        local retry_after, misses71 = retry71:finish(tx.id, now, retry_gap86,
            tx._sa_input_issued == true, tx.action_observed or tx.resource_observed, out.why)
        if paid_return44 then
            mod._sa_backoff[tx.id]=nil
        else
            mod._sa_backoff[tx.id] = math.max(mod._sa_backoff[tx.id] or 0,
                retry_after or (now + retry_gap86))
        end
        if tx.boss_burst86 and retry_gap86 < tx.def.gap then
            bump("claw86_boss_native_fast_rearm")
        end
        if misses71 > 0 and tx._sa_input_issued == true
            and not tx.action_observed and not tx.resource_observed then
            bump("native_unconfirmed_retry71")
        end
        if tx.def.kind~="item_assail" and mod._sa_assail_focus and mod._sa_assail_focus.tx==tx then
            mod._sa_assail_focus=nil
        end
        local psyker_auto_g = tx.def.class == "psyker" and tx.def.slot == "grenade_ability"
            and tx.manual_wielded ~= true
        local human_takeover = out.why == "manual-takeover"
            or out.why == "context-or-build-changed"
            or out.why == "physical-look-takeover"
            or out.why == "assail-aim-user-takeover"
            or out.why == "reload-protected19"
            or tx._sa_reload_retired20==true
        local restore_after_auto_g = psyker_auto_g and tx.equip_requested and not human_takeover
        local return_assail = tx.def.kind == "item_assail" and tx.equip_requested
            and not human_takeover
        if not tx.manual_wielded and (out.restore or return_assail or restore_after_auto_g)
            and (tx.previous == "slot_primary" or tx.previous == "slot_secondary")
            and not human_takeover then
            -- Only the mod-owned equip is restored. A physical weapon-switch,
            -- manual G or manual attack always supersedes this lease.
            mod._sa_restore = { unit = tx.unit, signature = tx.signature, def = tx.def,
                previous = tx.previous,
                until_t = now + (tx.def.kind=="item_brain" and 5.0 or 3.0),
                tries = 0, last_edge = -100, ads_carry65=tx._sa_ads_carry65==true }
        end
        view_release(tx,now,out.why,out.completed==true and not human_takeover)
        if tx and tx._claw_aim and mod._sa_claw_focus
            and mod._sa_claw_focus.tx == tx then
            if tx._claw_edge_issued ~= true then
                -- Preflight/aim failure must not leave the player's camera owned.
                mod._sa_claw_focus = nil
            else
                -- F has been sent: preserve a native phase observed before
                -- this transaction finished. Never reset native->strike.
                if mod._sa_claw_focus.stage~="native" then
                    mod._sa_claw_focus.stage="strike"
                end
            end
        end
        if mod._sa_settlement19 then mod._sa_settlement19.retain(tx,now) end
        mod._sa_tx = nil
    end
    function mod._sa_reset()
        if mod._sa_settlement19 then
            mod._sa_settlement19.retire()
            mod._sa_settlement19.retire_children12()
        end
        retire_observer_owner()
        bridge_saved24={}
        if mod._sa_effect73 then mod._sa_effect73:reset() end
        mod._sa_emergency_history58=nil
        mod._sa_emergency_log58=nil
        mod._sa_economy142_state=nil
        mod._sa_focus_wait11=nil
        mod._sa142_stats={}
        mod._sa_view=nil
        claw142_release("mission-reset",h.now())
        mod._sa_boss_reserved_now = false
        claw_trace:flush(h.now(),"mission-reset")
        mod._sa_claw_local_unit = nil
        mod._sa_last_manual_claw_pressed = false
        mod._sa_tx, mod._sa_restore = nil, nil
        mod._sa_assail_focus=nil
        mod._sa_last_threat_timing146=nil
        mod._sa_next_scan, mod._sa_manual_t = 0, h.now()
        mod._sa_penance_cache = nil
        mod._sa_claw_chain_until = nil
        retry71 = Retry71.new()
        mod._sa_backoff, mod._sa_stats, mod._sa_last, mod._sa_rejected = {}, {}, nil, nil
        mod._sa_by_id61={}
        mod._sa_manual_keys_r8=nil
        mod._sa_window_request_r9,mod._sa_window_cool_r9=nil,nil
        mod._sa143_reach={}
        mod._sa144_next_tx=0
        mod._sa_claw_reasons, mod._sa_claw_last_report_t = {}, h.now()
        mod._sa_reasons, mod._sa_report_t = {}, h.now()
        mod._sa_last_vital_source = nil
        mod._sa_profile = "default"
        mod._sa_penance_overlay = false
    end
    function mod._sa_log_summary(reason)
        local s = mod._sa_stats or {}
        mod:info("SmartAbilities 4.4.48 [%s] F/G=%d LMB=%d native_action=%d native_resource=%d unconfirmed=%d preempted=%d errors=%d",
            tostring(reason), s.ability_edges or 0, s.throw_edges or 0, s.native_action_observed or 0,
            s.native_resource_change_observed or 0, s.unconfirmed or 0, s.preempted or 0, s.errors or 0)
        local released_r7={}
        for k,v in pairs(s) do
            if type(k)=="string" and k:sub(1,24)=="syringe_turn_release_r7:" then
                released_r7[#released_r7+1]=k:sub(25)..":"..tostring(v)
            end
        end
        table.sort(released_r7)
        mod:info("SMARTSYRINGE_R7 [%s] turn_aligned=%d turn_released=%s whip_paid_unverified=%d drone_paid_unverified=%d",
            tostring(reason),s.syringe_turn_aligned_r7 or 0,
            #released_r7>0 and table.concat(released_r7,",") or "none",
            s.whip_paid_unverified_r4 or 0,s.drone_paid_unverified_r6 or 0)
        sa_report(h.now(),true)
        local gate43={}
        for k,v in pairs(mod._sa_reasons or {}) do
            if k:sub(1,12)=="ADMISSION43_" then gate43[#gate43+1]=k..":"..tostring(v) end
        end
        table.sort(gate43)
        mod:info("SMARTABILITIES ADMISSION43 parse_calls=%d scans=%d gates=%s",s.parse_calls43 or 0,s.scans or 0,table.concat(gate43,","))
        if mod._sa_settlement19 and mod._sa_settlement19.prayer_summary44 then mod._sa_settlement19.prayer_summary44(reason) end
        if (s.passive51_intervals or 0)>0 then
            mod:info('SMARTFAITH51 passive_intervals=%d eligible=%d funded=%d payments=%d debit=%.3f host_heal_callbacks=%d host_heal=%.3f unobserved_heal=%d',
                s.passive51_intervals,s.passive51_eligible or 0,s.passive51_funded or 0,s.passive51_payments or 0,
                s.passive51_debit or 0,s.passive51_host_heal_callbacks or 0,s.passive51_host_heal or 0,s.passive51_unobserved_heal or 0)
        end
        local active143={}
        for id,record in pairs(mod._sa143_reach or {}) do
            if record.scans>0 then active143[#active143+1]=id end
        end
        table.sort(active143)
        for i=1,#active143 do
            local id=active143[i]
            local r=mod._sa143_reach[id]
            local worst,why=0,"none"
            local reason_keys={}
            for key in pairs(r.reasons) do reason_keys[#reason_keys+1]=key end
            table.sort(reason_keys)
            for _,k in ipairs(reason_keys) do
                local count=r.reasons[k]
                if count>worst then worst,why=count,k end
            end
            local economy=mod._sa_economy142_state and mod._sa_economy142_state[id]
            local ready_seconds_known=economy~=nil and finite(economy.ready_combat_total)
            local ready_seconds=ready_seconds_known and economy.ready_combat_total or 0
            local ready_seconds_scope="sampled-current-context"
            if not ready_seconds_known and finite(r.last_ready_combat_total681) then
                ready_seconds_known=true
                ready_seconds=r.last_ready_combat_total681
                ready_seconds_scope="sampled-last-context"
            end
            mod:info("SMARTFG144 id=%s ready_seconds=%.3f scans=%d ready_samples=%d ready_combat_samples=%d candidates=%d requests=%d input=%d native_action=%d native_resource=%d completed=%d top_reason=%s:%d ready_seconds_known=%s ready_seconds_scope=%s",
                id,ready_seconds,r.scans,r.ready,r.ready_combat,r.candidates,
                r.requests,r.input_committed,r.native_action,r.native_resource,r.completed,
                tostring(why),worst,tostring(ready_seconds_known),ready_seconds_scope)
            for _,k in ipairs(reason_keys) do
                mod:info("SMARTFG144_REASON id=%s reason=%s count=%d",id,k,r.reasons[k])
            end
            -- Preserve the HOTFIX143 log reader's backward-compatible summary.
            mod:info("SMARTFG143 id=%s scans=%d ready=%d ready_combat=%d candidate=%d request=%d input=%d native_action=%d native_resource=%d completed=%d top_reject=%s:%d",
                id,r.scans,r.ready,r.ready_combat,r.candidates,r.requests,
                r.input_committed,r.native_action,r.native_resource,r.completed,
                tostring(why),worst)
        end
        if mod._sa_effect73 then
            mod._sa_effect73:expire(h.now())
            local es=mod._sa_effect73:summary()
            mod:info('SMARTABILITY_EFFECT73 [%s] native=%d local_profile_windows=%d reported_hits=%d unique_targets=%d local_damage=%.2f local_kills=%d unknown=%d unsupported_profiles=%d pending=%d ambiguous=%d auto_attribution=UNKNOWN server=UNKNOWN',
                tostring(reason),es.native,es.confirmed,es.reports,es.targets,es.damage,
                es.kills,es.unknown,es.unsupported,es.pending,es.ambiguous)
        end
        local reliability71=retry71:summary()
        mod:info("SMARTABILITY71 [%s] confirmed=%d unconfirmed_input=%d interrupted=%d no_input=%d unreliable_abilities=%d emergency_F_priority=%d",
            tostring(reason), reliability71.confirmed, reliability71.unconfirmed,
            reliability71.interrupted, reliability71.no_input, reliability71.unreliable_abilities,
            s.emergency_f_priority71 or 0)
        local ids={}
        for k in pairs(mod._sa_by_id61 or {}) do ids[#ids+1]=k end
        table.sort(ids)
        if #ids==0 then
            mod:info("SMARTABILITY61 [%s] no_auto_ability_transactions manual_FG=not_attributed",tostring(reason))
        end
        for i=1,math.min(#ids,18) do
            local id=ids[i]
            local r=mod._sa_by_id61[id]
            mod:info("SMARTABILITY61 [%s] id=%s started=%d finished=%d native_action=%d native_resource=%d unknown=%d physical_FG=not_attributed",
                tostring(reason),id,r.started or 0,r.finished or 0,r.native_action or 0,r.native_resource or 0,r.unknown or 0)
        end
        if option("smart_claw_telemetry",true) then
            local d=claw_trace:status()
            mod:info("CLAW38 SUMMARY [%s] total=%d auto=%d manual=%d boss=%d damage_reports=%d",
                tostring(reason),d.total,d.automatic,d.manual,d.boss_activations,d.reported_hits)
        end
        local ready142=mod._sa_economy142_state or {}
        for id,entry in pairs(ready142) do
            local def142=P.registry[id]
            if def142 and def142.slot=="combat_ability"
                and (entry.ready_combat_total or 0)>0 then
                local counts=(mod._sa_by_id61 or {})[id] or {}
                mod:info("SMARTF142 id=%s ready_combat_s=%.2f current_combat_ready_s=%.2f F_edges=%d native_actions=%d native_resources=%d",
                    tostring(id),entry.ready_combat_total or 0,entry.combat_ready_s or 0,
                    counts.f_input_edge or 0, counts.native_action or 0,
                    counts.native_resource or 0)
            end
        end
        if (s.claw_scans or 0) > 0 then
            mod:info("SmartAbilities CLAW 4.4.41 [%s] scans=%d candidates=%d started=%d confirmed=%d geometry_veto=%d top=%s",
                tostring(reason), s.claw_scans or 0, s.claw_candidates or 0,
                s.claw_started or 0, s.claw_confirmed or 0,
                s.claw_geometry_veto or 0, claw_top_reasons())
        end
    end
    function mod.smart_ability_penance_map_status(id)
        local link = type(id) == "string" and P.penance_links[id]
        if not link then return nil end
        local abilities = {}
        for i = 1, #link.abilities do abilities[i] = link.abilities[i] end
        return { mapped = true, supported = not link.unsupported,
            reason = link.unsupported, class = link.class, ability_ids = abilities,
            direct_attempt = link.confirmable == true }
    end
    function mod.smart_abilities_status()
        return { version = "4.4.48-HF46", profile = "default",
            assail_focus = mod._sa_assail_focus and mod._sa_assail_focus.stage,
            restore = mod._sa_restore and { previous=mod._sa_restore.previous,
                tries=mod._sa_restore.tries },
            claw38 = claw_trace:status(),
            claw38_boss_reserved = mod._sa_boss_reserved_now == true,
            claw38_focus = mod._sa_claw_focus and mod._sa_claw_focus.stage,
            claw142_phase = mod._sa_claw_focus and mod._sa_claw_focus.native_phase,
            resource142 = mod._sa_economy142_state,
            claw142_counters = mod._sa142_stats,
            smart_pokuty_active = mod._sa_penance_overlay == true,
            active = mod._sa_tx and mod._sa_tx.id,
            phase = mod._sa_tx and mod._sa_tx.phase, last = mod._sa_last,
            counters = mod._sa_stats, rejected = mod._sa_rejected,
            reasons = mod._sa_reasons, reliability71 = retry71:summary() }
    end
    function mod._sa_context_lost(local_claw_unit)
        if mod._sa_settlement19 then
            mod._sa_settlement19.retire()
            mod._sa_settlement19.retire_children12()
        end
        retire_observer_owner()
        bridge_saved24={}
        if mod._sa_tx and mod.smart_api then
            mod.smart_api:ability_finish(mod._sa_tx,{why="context-lost24",completed=false})
        end
        if mod._sa_effect73 then mod._sa_effect73:reset() end
        -- The former view belongs to a lost player or action context. A
        -- queued restore would write its orientation into a later owner.
        mod._sa_view=nil
        claw142_release("context-lost",h.now())
        -- Context loss may happen before the mission summary. Preserve only
        -- the last sampled context's scalar in the existing reach record.
        -- Never keep old units, build, pool, live economy or decision credit.
        if mod._sa_economy142_state and mod._sa143_reach then
            for id, economy in pairs(mod._sa_economy142_state) do
                local record=mod._sa143_reach[id]
                if record then
                    record.last_ready_combat_total681=finite(economy.ready_combat_total)
                        and economy.ready_combat_total or nil
                end
            end
        end
        mod._sa_economy142_state=nil
        mod._sa_focus_wait11=nil
        mod._sa_emergency_history58=nil
        claw_trace:flush(h.now(),"context-lost")
        mod._sa_claw_local_unit=local_claw_unit
        mod._sa_last_manual_claw_pressed=false
        mod._sa_tx, mod._sa_restore = nil, nil
        mod._sa_next_scan = 0
        mod._sa_backoff = {}
        retry71 = Retry71.new()
        mod._sa_assail_focus=nil
        mod._sa_last_threat_timing146=nil
        mod._sa_claw_chain_until=nil
        mod._sa_manual_t = h.now()
        mod._sa_penance_cache = nil
    end
    local function fresh_shield_action18(tx,ws,fixed,action_name)
        local before=tx._sa_native_stamp24
        if tx.def.kind~="item_shield" or tx._sa_input_issued~=true or not before
            or ws.slot~="slot_combat_ability" or not own_weapon(ws,tx.def) or ws.action_name~=action_name
            or not finite(fixed) or not finite(before.fixed_t) or not finite(before.context)
            or not finite(ws.action_start_t) or ws.action_start_t<before.fixed_t-.000001
            or ws.action_start_t>fixed+.000001 then return false end
        local weapon=ext(tx.unit,"weapon_system")
        local component=comp(tx.unit,"weapon_action")
        local contexts=NetworkConstants and NetworkConstants.action_context_id
        if not weapon or not before.handler or weapon._action_handler~=before.handler
            or not component or component~=before.component or not contexts
            or native_component_field(component,"slot_name")~=ws.slot
            or native_component_field(component,"template_name")~=ws.template.name
            or native_component_field(component,"current_action_name")~=action_name
            or native_component_field(component,"action_context_id")~=ws.action_context_id146
            or native_component_field(component,"start_t")~=ws.action_start_t then return false end
        local previous=native_component_field(component,"previous_action_name")
        local transition=native_component_field(component,"transition_type")
        local raw=native_component_field(component,"used_input")
        if action_name=="action_wield" then
            -- The F edge starts the previous weapon's unwield before the
            -- shield template starts its own weapon_action generation.
            local actions=before.source_weapon and before.source_weapon.actions
            local unwield=actions and actions[previous]
            local target_slot=native_component_field(comp(tx.unit,"action_unwield"),"slot_to_wield")
            if not unwield or unwield.kind~="unwield" or target_slot~=ws.slot
                or transition~="on_slot_wielded" or raw~="NO_RAW_INPUT"
                or ws.action_context_id146~=math.index_wrapper(before.context+2,contexts.max) then return false end
            before.wield_context,before.wield_start=ws.action_context_id146,ws.action_start_t
            return true
        end
        return previous=="action_wield" and transition=="chain"
            and (raw=="NO_RAW_INPUT" or raw=="combat_ability_hold")
            and before.wield_context~=nil and ws.action_start_t>=before.wield_start
            and ws.action_context_id146==math.index_wrapper(before.wield_context+1,contexts.max)
    end
    local function shield_aim_owned18(tx,ws,fixed)
        if ws.action_name=="action_wield" then
            return false,fresh_shield_action18(tx,ws,fixed,"action_wield")
        end
        if not fresh_shield_action18(tx,ws,fixed,"action_aim_force_field") then return false end
        local current=tx._sa_shield_aim18
        if current then return current.start==ws.action_start_t and current.context==ws.action_context_id146 end
        local before=tx._sa_native_stamp24
        tx._sa_shield_aim18={start=ws.action_start_t,context=ws.action_context_id146,
            handler=before.handler,component=before.component,template=ws.template}
        return true
    end
    local function shield_placement18(tx,s,ctx,ws,fixed)
        if not shield_aim_owned18(tx,ws,fixed) then return false end
        local placement=comp(ctx.unit,"action_place")
        local position=native_component_field(placement,"position")
        local valid=native_component_field(placement,"aiming_place")==true
            and native_component_field(placement,"can_place")==true
            and position~=nil and finite(position.x) and finite(position.y) and finite(position.z)
            and not forbidden_near(s,xyz(position),15)
        if not valid or tx.def.weapon~="psyker_force_field" then return valid end
        -- The native aim component supplies the current plane, including rotation.
        -- A plane between the owner and the shooters is a placement opportunity.
        local rotation=native_component_field(placement,"rotation")
        return rotation~=nil and P.wall_opportunity(s,tx.capped_shield,position,Quaternion.forward(rotation))~=nil
    end
    local function shield_release_observed18(tx,ctx,ws,fixed,resource_spent)
        local release=tx._sa_shield_release18
        if not release then return false end
        local weapon=ext(ctx.unit,"weapon_system")
        local component=comp(ctx.unit,"weapon_action")
        local contexts=NetworkConstants and NetworkConstants.action_context_id
        if not weapon or weapon._action_handler~=release.handler
            or component~=release.component or not contexts then return false end
        local current=ws.slot=="slot_combat_ability" and ws.template==release.template
            and ws.action_name=="action_place_force_field" and finite(fixed) and finite(ws.action_start_t)
            and ws.action_start_t>=release.fixed-.000001 and ws.action_start_t<=fixed+.000001
            and ws.action_context_id146==math.index_wrapper(release.context+1,contexts.max)
            and native_component_field(component,"previous_action_name")=="action_aim_force_field"
            and native_component_field(component,"used_input")=="combat_ability_hold"
        if current then
            local handler=weapon._action_handler
            local data=handler and handler._registered_components and handler._registered_components.weapon_action
            local action=data and data.running_action
            if action and action._player_unit==ctx.unit and action._weapon_template==ws.template
                and action._action_settings==ws.template.actions.action_place_force_field
                and action._placed_unit==true then tx._sa_shield_place_seen18=true end
        end
        -- A placement action start plus a resource edge is not a placement.
        -- Only latch actual placement from this owned native action.
        return tx._sa_shield_place_seen18==true
    end
    local function missile_stage18(tx,ctx,ws,fixed)
        local request=tx._sa_missile_charge18
        local weapon=ext(ctx.unit,"weapon_system")
        local action=comp(ctx.unit,"weapon_action")
        local contexts=NetworkConstants and NetworkConstants.action_context_id
        if not request or ctx.unit~=tx.unit or not weapon or not contexts
            or not request.handler or not request.component
            or weapon._action_handler~=request.handler or action~=request.component
            or not finite(fixed) or not finite(ws.action_start_t) or not finite(ws.action_context_id146)
            or ws.action_start_t<request.fixed-.000001 or ws.action_start_t>fixed+.000001 then return end
        local context,start=ws.action_context_id146,ws.action_start_t
        if request.shot_context then
            local previous=native_component_field(action,"previous_action_name")
            if ws.action_name=="none" and context==request.shot_context and start==request.shot_start
                and previous=="action_shoot_hip" and finite(native_component_field(action,"end_t"))
                and native_component_field(action,"end_t")>=request.shot_fire
                and native_component_field(action,"end_t")<=fixed+.000001
                or ws.action_name=="action_unwield_to_previous" and previous=="action_shoot_hip"
                and context==math.index_wrapper(request.shot_context+1,contexts.max)
                and start>=request.shot_fire and ws.template==request.template then
                request.terminal=true
            end
            if request.terminal then return "terminal" end
        end
        if not own_weapon(ws,tx.def) or ws.slot~="slot_"..tx.def.slot or ws.template~=request.template then return end
        if ws.action_name=="action_charge_direct" and context~=request.context then
            if not request.charge_context and native_component_field(action,"used_input")=="action_one_pressed" then
                request.charge_context,request.charge_start=context,start
            end
        elseif ws.action_name=="action_shoot_hip_blast" and request.charge_context
            and context~=request.charge_context and start>=request.charge_start
            and native_component_field(action,"previous_action_name")=="action_charge_direct" then
            if not request.blast_context then request.blast_context,request.blast_start=context,start end
            if request.blast_context==context and request.blast_start==start then return "blast" end
        elseif ws.action_name=="action_shoot_hip" and request.release_fixed
            and context~=request.blast_context and start>=request.release_fixed-.000001
            and native_component_field(action,"previous_action_name")=="action_shoot_hip_blast" then
            local shoot=comp(ctx.unit,"action_shoot")
            local count=native_component_field(shoot,"num_shots_fired")
            local fire=native_component_field(shoot,"fire_last_t")
            local registered=weapon._action_handler._registered_components
            local lane=registered and registered.weapon_action
            local running=lane and lane.running_action
            if context~=math.index_wrapper(request.blast_context+1,contexts.max) or not running
                or running._player_unit~=ctx.unit or running._weapon_template~=request.template
                or running._action_settings~=request.template.actions.action_shoot_hip then return end
            if finite(count) and count==1 and finite(fire) and fire>=start and fire<=fixed+.000001 then
                request.shot_context,request.shot_start,request.shot_fire=context,start,fire
                return "shot"
            end
        end
    end
    -- Retain the exact owned throw or placement hold until the native cancel
    -- or the player's equipment transition actually ends that aim action.
    local function grenade_cancel25(tx,out,s,ctx,ws,cache,lookup,index,now,attack,block)
        -- A fresh Dodge owns locomotion, not this grenade's throw edge. Cancel
        -- our own overhand aim alongside it, then let the existing Core hook
        -- continue to its Defense writer in this same frame. Other defensive
        -- weapon inputs and physical controls retain their existing handoff.
        local dodge_handoff25=false
        if s.defense and mod._dodge_request==true and not mod._slide_request
            and not mod._parry_request and not mod._auto_push_request
            and not mod._ranged_push_request and not mod._voltaic_request
            and not mod._auto_block_required and mod._pending_push==nil
            and type(mod._survival_input_due14617)=="function" then
            local ok25,due25=pcall(mod._survival_input_due14617,now)
            dodge_handoff25=ok25 and due25==true
        end
        local pending=tx and tx._sa_cancel25
        local shield=tx and tx.def.kind=="item_shield"
        local hold_key=shield and "combat_ability_hold" or "action_one_hold"
        local action_name=shield and "action_aim_force_field" or "action_aim"
        local cancel_input=shield and "cancel" or "block_cancel"
        local physical_owner=shield and s.physical_f25 or not shield and s.physical_primary25
        local external_input=s.manual or s.ui or s.busy or block or attack or s.physical_weapon_cancel16
        local defense_handoff=s.defense
        local allow_cancel_edge=not external_input and (not s.defense or dodge_handoff25 or shield)
        local weapon=ext(ctx.unit,'weapon_system')
        local component=comp(ctx.unit,'weapon_action')
        local fixed=native_now_next21()
        if not pending then
            local shield_equip=shield and (tx.phase=="item-wield" or tx._before_done_phase=="item-wield")
                and fresh_shield_action18(tx,ws,fixed,"action_wield")
            local aim=tx and (shield and tx._sa_shield_aim18 or tx._sa_grenade_aim18)
            local previously_owned=aim and (shield and aim.context~=nil or not shield and aim.aim_context~=nil)
            if not tx or not (shield or tx.def.throwable and tx.throw_mode=="overhand")
                or not out or out.completed or not own_weapon(ws,tx.def)
                or not (ws.action_name==action_name or shield_equip) or tx._sa_input_issued~=true
                or not weapon or not weapon._action_handler or not component or not finite(fixed)
                or physical_owner or tx.throw_release_fixed25~=nil or tx._sa_shield_release18~=nil
                or (not previously_owned and tx.input_epoch24~=nil and tx.input_epoch24~=(mod._intent_epoch or 0))
                or not finite(ws.action_start_t) or not finite(ws.action_context_id146) then return nil end
            if shield and not shield_equip and not shield_aim_owned18(tx,ws,fixed) then return nil end
            if not shield and not grenade_aim_owned18(tx,ws,fixed) then return nil end
            local actions=ws.template and ws.template.actions
            local action=actions and actions[action_name]
            if shield_equip then
                local equip=actions and actions.action_wield
                local chains=equip and equip.allowed_chain_actions
                local normal=chains and chains.aim_force_field
                if not normal or normal.action_name~=action_name then return nil end
            end
            local definition=ws.template and ws.template.action_inputs and ws.template.action_inputs[cancel_input]
            local edge=definition and definition.input_sequence and definition.input_sequence[1]
            local valid_chain=action and (shield and action.allowed_chain_actions
                and action.allowed_chain_actions.cancel and action.allowed_chain_actions.cancel.action_name=="action_cancel"
                or not shield and action.stop_input==cancel_input)
            if not valid_chain or not edge
                or edge.input~="action_two_pressed" or edge.value~=true
                or (not shield and edge.hold_input~=hold_key) then return nil end
            pending={started=now,last_edge=-100,out=out,slot=ws.slot,template=ws.template,
                component=component,handler=weapon._action_handler,equip_wait18=shield_equip==true,
                native_start16=ws.action_start_t,native_context16=ws.action_context_id146}
            tx._sa_cancel25=pending;tx.phase="cancel-grenade25"
            view_release(tx,now,"native-release-cancel-pending")
        end
        if external_input then
            pending.manual_handoff=true
            pending.out.restore=false
        end
        local clock=mod.smart_time
        local context_ok=s.valid and s.unit==tx.unit and s.signature==tx.signature
            and not physical_owner and weapon and weapon._action_handler==pending.handler
            and component==pending.component and ws.slot==pending.slot and ws.template==pending.template
            and finite(fixed) and now>=pending.started and fixed>=pending.native_start16
            and (tx.clock_generation24==nil or not clock or tx.clock_generation24==clock:generation())
            and (tx.simulation_generation24==nil or not clock or tx.simulation_generation24==clock:simulation_generation())
        local still_aim=own_weapon(ws,tx.def) and ws.action_name==action_name
        local same_equip=pending.equip_wait18 and own_weapon(ws,tx.def) and ws.action_name=="action_wield"
            and ws.action_start_t==pending.native_start16 and ws.action_context_id146==pending.native_context16
        if context_ok and pending.equip_wait18 and still_aim
            and shield_aim_owned18(tx,ws,fixed) and ws.action_start_t>=pending.native_start16
            and ws.action_context_id146~=pending.native_context16 then
            pending.equip_wait18=false
            pending.native_start16,pending.native_context16=ws.action_start_t,ws.action_context_id146
        end
        if still_aim then
            context_ok=context_ok and native_component_field(component,'current_action_name')==action_name
                and native_component_field(component,'start_t')==pending.native_start16
                and native_component_field(component,'action_context_id')==pending.native_context16
                and ws.action_start_t==pending.native_start16 and ws.action_context_id146==pending.native_context16
        end
        if not context_ok or not (still_aim or same_equip) then
            tx._sa_cancel25=nil;tx.held_inputs145={}
            local result=pending.out
            result.completed=false
            if pending.manual_handoff or physical_owner then
                result.why="manual-takeover";result.restore=false
            elseif context_ok and not still_aim then
                if shield then
                    local action=comp(ctx.unit,"weapon_action")
                    local previous=native_component_field(action,"previous_action_name")
                    local cancelled=not pending.equip_wait18
                        and (ws.action_name=="action_cancel" or previous=="action_cancel")
                    result.why=cancelled and "native-placement-cancel-observed18" or "native-placement-owner-ended18"
                else
                    local action=ws.action_name
                    local old=native_component_field(component,'previous_action_name')
                    local native_throw=action=="action_throw_grenade" and old==action_name
                        and finite(ws.action_start_t) and ws.action_start_t>pending.native_start16
                        and ws.action_start_t<=fixed and ws.action_context_id146~=pending.native_context16
                    local holy=tx._sa_holy_precast71
                    local stopped=tx.id=="dauntless_holy_grenade" and holy
                        and holy.status=="NATIVE_AIM_STOP_UNPAID71" and holy.context==pending.native_context16
                        and holy.start==pending.native_start16 and finite(holy.ended) and holy.ended<=fixed
                    result.why=native_throw and "native-grenade-throw-during-cancel25"
                        or stopped and "native-holy-aim-stop-unpaid71" or "native-grenade-owner-ended25"
                end
            else
                result.why="grenade-cancel-handoff25"
                result.restore=false
            end
            finish(tx,result,now)
            return false
        end
        local inputs={[hold_key]=true}
        -- A timeout without stop ACK cannot authorize aim_released: that is
        -- a THROW. Keep this one explicitly owned cancellation lease, with
        -- same-frame manual/Defense handoff, until native aim actually ends.
        -- The existing authorized previous-slot return is a bounded retry;
        -- it is never a new tactical auto-weapon switch.
        if still_aim and now-pending.started>.75 and not defense_handoff and not pending.manual_handoff then
            pending.unconfirmed=true
            local previous=tx.previous=="slot_primary" and "wield_1"
                or tx.previous=="slot_secondary" and "wield_2"
            if previous and finite(fixed) and now-(pending.last_restore25 or -100)>=.20
                and call(weapon,"action_input_is_currently_valid","weapon_action",
                    "wield",previous,fixed)==true then
                inputs[previous]=true
            end
        end
        -- Releasing F during native shield equip selects the engine's instant
        -- placement. Retain the admitted hold until normal aim can be cancelled.
        if still_aim and allow_cancel_edge and not inputs.wield_1 and not inputs.wield_2
            and now-pending.last_edge>=.10
            and call(weapon,"action_input_is_currently_valid","weapon_action",
                cancel_input,"action_two_pressed",fixed)==true then
            inputs.action_two_pressed=true
        end
        local committed=Input144.commit(inputs,cache,lookup,index,h.cache_get,h.cache_set)
        if committed then
            tx.held_inputs145={[hold_key]=true}
            if inputs.action_two_pressed then pending.last_edge=now end
            if inputs.wield_1 or inputs.wield_2 then pending.last_restore25=now end
            return not (defense_handoff or external_input)
        end
        -- A failed optional cancel edge must not drop the independently
        -- writable owned hold and accidentally turn cleanup into a throw.
        local retained=Input144.commit({[hold_key]=true},cache,lookup,index,h.cache_get,h.cache_set)
        if retained then
            pending.unconfirmed=true;tx.held_inputs145={[hold_key]=true}
            return not (defense_handoff or external_input)
        end
        tx._sa_cancel25=nil;tx.held_inputs145={}
        finish(tx,{why="native-grenade-cancel-input-refused25",completed=false,restore=false},now)
        return false
    end

    -- Keep the final commit in its own closure, below the LuaJIT/5.1
    -- upvalue limit. Runtime observations are passed at the same call site.
    -- Concrete native witnesses share the existing coordinator transaction.
    -- Installation is passive and does not change action/input ownership.
    mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesNativeSettlement").install(mod)
    local CommitRuntime26=mod:io_dofile("SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime")
    assert(type(CommitRuntime26)=="table" and type(CommitRuntime26.bind)=="function",
        "SmartAbilities native input runtime unavailable")
    local commit_runtime26=CommitRuntime26.bind({
        bridge_observe146=bridge_observe146,
        effect73_open=effect73_open,
        grenade_cancel25=grenade_cancel25,
        h=h,
        Input144=Input144,
        finish=finish,
        P=P,
        native_now_next21=native_now_next21,
        bridge_emit146=bridge_emit146,
        native_admission24=native_admission24,
        ext=ext,
        comp=comp,
        native_component_field=native_component_field,
        finite=finite,
        call=call,
        capture_native24=capture_native24,
        mod=mod,
        ability_reach143=ability_reach143,
        bump=bump,
        ability_61=ability_61,
        option=option,
        claw_trace=claw_trace,
    })

    -- B18 runtime fix: group stable helper references once, not per input.
    -- Keep mutable state in its original upvalues; no change to execution order.
    local parse_helpers18 = {
        sa_reason = sa_reason,
        sa_report = sa_report,
        bridge_save24 = bridge_save24,
        claw_note = claw_note,
        claw_reason = claw_reason,
        sample_reach143 = sample_reach143,
        ability_reach143 = ability_reach143,
        quick_native_started24 = quick_native_started24,
        ordinary_native_started24 = ordinary_native_started24,
        quick_flash18 = quick_flash18,
        syringe_use_observed18 = syringe_use_observed18,
        deployment_observed18 = deployment_observed18,
        syringe_offense18 = syringe_offense18,
        throw_observation18 = throw_observation18,
        resource_spent18 = resource_spent18,
        settle_before_yield18 = settle_before_yield18,
        knife_release18 = knife_release18,
        knife_view18 = knife_view18,
        grenade_continuation_anchor18 = grenade_continuation_anchor18,
        grenade_aim_owned18 = grenade_aim_owned18,
        continue_grenade18 = continue_grenade18,
        shield_aim_owned18 = shield_aim_owned18,
        shield_placement18 = shield_placement18,
        shield_release_observed18 = shield_release_observed18,
        missile_stage18 = missile_stage18,
    }

    function mod._sa_parse_input(cache, lookup, index, now, ctx, ws)
        bump("parse_calls43")
        if not ctx then parse_helpers18.sa_reason("ADMISSION43_NO_CONTEXT");return false end
        if not mod._sa_current_owner18(ctx.unit,true) then parse_helpers18.sa_reason("ADMISSION43_NATIVE_OWNER_UNREADY");return false end
        if not ws then parse_helpers18.sa_reason("ADMISSION43_WEAPON_CONTEXT_UNREADY");return false end
        local passive19,paid_return44
        if mod._sa_settlement19 then passive19,paid_return44=mod._sa_settlement19.poll(now,ctx.unit) end
        if paid_return44 and retry71:rearm_native44(paid_return44,now) then
            mod._sa_backoff[paid_return44]=nil
        end
        capture_look(cache,lookup,index,now)
        -- READ ONLY capture: native input and weapon actions, even if the normal
        -- F/G scheduler is throttled or disabled. No damage/charge manipulation.
        if ctx and ctx.archetype == "cryptic" then
            mod._sa_claw_local_unit=ctx.unit
            if option("smart_claw_telemetry",true) then
                local key=lookup and lookup.combat_ability_pressed
                local pressed=key and h.cache_get(cache,lookup,"combat_ability_pressed",index)==true
                if pressed and not mod._sa_last_manual_claw_pressed
                    and now-(mod._sa_claw_auto_issued_t or -100)>0.12 then
                    local ae=ext(ctx.unit,"ability_system")
                    if call(ae,"ability_name","combat_ability")=="cryptic_chordclaw" then
                        claw_trace:start(now,"manual",nil,false,nil)
                    end
                end
                mod._sa_last_manual_claw_pressed=pressed==true
                local holding=lookup and lookup.combat_ability_hold
                    and h.cache_get(cache,lookup,"combat_ability_hold",index)==true
                claw_trace:hold(now,holding==true)
                if ws and ws.slot=="slot_combat_ability"
                    and ws.template and ws.template.name=="cryptic_transonic_claw" then
                    claw_trace:action(now,tostring(ws.action_name or ""))
                end
                claw_trace:tick(now)
            end
        end
        local manual, edge, attack, block, physical_cancel16, physical_primary25, physical_f25, ads_only65,secondary_edge65 = input(cache, lookup, index, now,ws,ctx)
        -- The raw player weapon-switch sample precedes synthetic return work.
        -- It supersedes every automatic camera/return lease, not native input.
        if physical_cancel16 or physical_f25 then mod._sa_focus_wait11=nil end
        if physical_cancel16 then
            mod._sa_restore=nil
            local owner16=mod._sa_tx
            if owner16 then owner16._sa_physical_cancel16=true end
            if mod._sa_view and mod._sa_view.tx then
                mod._sa_view.tx._sa68_view_release_reason="physical-weapon-cancel16"
                mod._sa_view=nil
            end
            if mod._sa_assail_focus and mod._sa_assail_focus.tx then mod._sa_assail_focus=nil end
            if mod._sa_claw_focus and mod._sa_claw_focus.tx then mod._sa_claw_focus=nil end
        end
        -- Optional and OFF by default. Assist a physical Chordclaw F only if
        -- SmartAiming has a fresh, explicitly identified melee target. Never
        -- auto-pick an unrelated unit, and never synthesize another F edge.
        if ctx and ctx.archetype=="cryptic" and not mod._sa_claw_focus
            and option("smart_claw_manual_tracking",false)
            and lookup and lookup.combat_ability_pressed
            and h.cache_get(cache,lookup,"combat_ability_pressed",index)==true then
            local aim_mod=module("SmartAiming")
            local selected=aim_mod and aim_mod._melee_target_status
            if selected and selected.unit and now-(selected.t or -100)<=.18
                and native_alive(selected.unit) then
                local manual_s=base_snapshot(ctx,ws,now,true,true,attack,block)
                local manual_pw=world()
                if manual_s.valid and not manual_s.ui and not manual_s.defense and manual_pw then
                    gather(ctx,manual_s,manual_pw,opts(manual_s))
                    local plan={target=selected.unit}
                    local focus=claw_preflight(ctx,manual_s,plan,manual_pw)
                    if focus then
                        mod._sa_claw_focus={tx=nil,source="manual",stage="strike",
                            issued_at=now,ctx=ctx,unit=focus.unit,boss=focus.boss,
                            zone=focus.zone,point=focus.point,yaw=focus.yaw,pitch=focus.pitch,
                            initial_yaw=focus.initial_yaw,initial_pitch=focus.initial_pitch,
                            fallback_selected=focus.fallback_selected,
                            last_out_yaw=focus.yaw,last_out_pitch=focus.pitch}
                        local active_rec=claw_trace.active
                        if active_rec and active_rec.source=="manual" then
                            active_rec.target=selected.unit
                            claw_trace:describe(tostring(selected.name or "manual-native-target"))
                        end
                        bump("claw142_manual_target_acquired")
                    end
                end
            end
        end
        if mod._sa_claw_focus and Claw142.owned(mod._sa_claw_focus) then
            local v=mod._sa_claw_focus
            v.last_ws=ws
            local keep,why=Claw142.observe(v,now,ws,native_now_next21())
            if not keep then claw142_release(why,now) end
        end
        local abilities_enabled=option("smart_abilities_enabled",true)
        if not abilities_enabled and not mod._sa_tx then
            parse_helpers18.sa_reason("ADMISSION43_SETTING_DISABLED")
            mod._sa_context_lost(ctx.archetype=="cryptic" and ctx.unit or nil)
            return false
        end
        if not ({ veteran=true, zealot=true, psyker=true, ogryn=true, adamant=true, broker=true, cryptic=true, dauntless=true })[ctx.archetype] then
            parse_helpers18.sa_reason("ADMISSION43_UNSUPPORTED_ARCHETYPE")
            mod._sa_context_lost(); return false
        end
        if mod._sa_view and mod._sa_view.restore and not mod._sa_tx then parse_helpers18.sa_reason("ADMISSION43_VIEW_RESTORE");return false end
        if mod._sa_claw_focus and Claw142.owned(mod._sa_claw_focus)
            and not mod._sa_tx then parse_helpers18.sa_reason("ADMISSION43_CLAW_FOCUS");return false end
        if not mod._sa_tx and passive19 then parse_helpers18.sa_reason("ADMISSION43_PASSIVE_SETTLEMENT");return false end
        if not mod._sa_tx and not mod._sa_restore and now < (mod._sa_next_scan or 0) then parse_helpers18.sa_reason("ADMISSION43_CADENCE");return false end
        local s = base_snapshot(ctx, ws, now, manual, edge, attack, block)
        local current_tx65 = mod._sa_tx
        -- OFFLINE65: only Syringe can inherit ranged RMB across the native
        -- pocketable transition. Other F/G decisions keep prior RMB policy.
        s.syringe_ads65=ads_only65 and (not current_tx65 or current_tx65.def.kind=="item_inject")
        if current_tx65 and current_tx65.def.kind=="item_inject" and s.syringe_ads65 then
            s.manual=manual;s.block_hold=false
        end
        -- HF66 action-specific LPM/RMB arbitration:
        -- Psyker Assail/Smite/Brain G: cooperative native attack/channel.
        -- Manual grenade: LPM is a user throw, never stolen by the automation.
        -- F/melee/other weapons: attack click is genuine manual takeover.
        if current_tx65 and edge and not manual and current_tx65.def
            and current_tx65.def.slot=="grenade_ability"
            and current_tx65.def.class=="psyker"
            and current_tx65.def.throwable ~= true then
            s.manual=false
        end
        -- R8 audit: a physical sprint takes over only an issued activation
        -- that natively ends the sprint; others keep native sprint admission.
        s.sprint_intent_r8=mod._sa_sprint_intent_r8==true
        if s.sprint_intent_r8 and not s.manual and current_tx65 and current_tx65.def then
            local rec_r8=s.abilities and s.abilities[current_tx65.id]
            if not rec_r8 or rec_r8.sprint_conflict_r8~=false then
                s.manual=true;mod._sa_manual_key_r8="sprint-conflict"
            end
        end
        if ws.slot == "slot_grenade_ability" and type(ws.template)=="table" then
            for id, a in pairs(s.abilities or {}) do
                local d=P.snapshot_definition33(s,id)
                if d and d.slot=="grenade_ability" and d.class==s.class
                    and d.weapon and own_weapon(ws,d) then
                    s.manual_assist_id=id
                    if d.throwable then
                        s.smart_g_fov_dot=s.grenade_manual_dot or s.smart_g_fov_dot
                    end
                    break
                end
            end
        end
        mod._sa_last_vital_source={health=s.health_source,toughness=s.toughness_source,
            valid=s.valid,failure=s.sensor_failure}
        local tx, restore = mod._sa_tx, mod._sa_restore
        local reload20,why20=true,"reload-owner-unavailable20"
        if mod.smart_api then reload20,why20=mod.smart_api:reload_protection19(ctx.unit,cache,lookup,index) end
        local admitted_reload20=why20=="reload_state" or why20=="reload_shotgun"
        -- Native reload protection is not shared with AutoLoot. Also keep
        -- an explicit request/hold fence for Syringe before every input path.
        local syringe65=tx and tx.def.kind=="item_inject" or restore and restore.def.kind=="item_inject"
            or (not tx and not restore and call(ext(ctx.unit,"ability_system"),"equipped_ability_name","pocketable_ability")=="broker_ability_syringe")
        local requested65=h.cache_get(cache,lookup,"weapon_reload_pressed",index)==true
            or h.cache_get(cache,lookup,"weapon_reload_hold",index)==true
            or h.cache_get(cache,lookup,"reload",index)==true
        if syringe65 and (requested65 or ws.reloading==true) then reload20=true end
        if tx and admitted_reload20 then tx._sa_reload_retired20=true end
        if reload20 or (tx and tx._sa_reload_retired20) then
            parse_helpers18.sa_reason("ADMISSION43_RELOAD_OR_RETIRING_OWNER")
            -- Poll/settle existing native observations above, but emit no
            -- ability, equip, hold/release, or restore input for a reload.
            -- Do not treat a deferred new candidate as a failed cast.
            mod._sa_focus_wait11=nil
            if tx then
                local settled=parse_helpers18.settle_before_yield18(tx,s,ctx,ws)
                if settled then finish(tx,settled,now)
                elseif tx._sa_input_issued~=true and (not tx.equip_requested or tx._sa_reload_retired20) then
                    finish(tx,{why="reload-protected19",restore=false,completed=false},now)
                elseif tx._sa_reload_retired20 and type(tx.deadline)=="number" and now>=tx.deadline then
                    -- Use the original transaction bound, not a new delay.
                    -- Retain the existing F03 receipt owner via finish().
                    finish(tx,{why="reload-native-retired-unconfirmed20",restore=false,completed=false},now)
                end
            end
            -- A genuine new reload proves an ordinary weapon is current.
            -- Do not resume a stale synthetic restore after it retires.
            if restore and (admitted_reload20 or ws.slot==restore.previous) then mod._sa_restore=nil end
            return false
        end
        s.physical_weapon_cancel16=physical_cancel16==true
        s.physical_primary25=physical_primary25
        s.physical_f25=physical_f25
        if mod._sa_focus_wait11 and (s.manual or s.ui or s.busy or s.defense or not s.valid
            or not Resource142.focus_wait_owner11(mod._sa_focus_wait11,s)) then
            mod._sa_focus_wait11=nil
        end
        if tx and tx.def.kind=="item_shield" and physical_f25 then s.manual=true end
        if tx and not tx._sa_cancel25 and (physical_cancel16 or s.manual or s.ui or s.defense or s.busy
            or tx.input_epoch24~=nil and tx.input_epoch24~=(mod._intent_epoch or 0)) then
            local settled=parse_helpers18.settle_before_yield18(tx,s,ctx,ws)
            if settled then finish(tx,settled,now);return false end
            local cancel16={why=s.manual and "manual-takeover" or "preempted",restore=false,completed=false}
            local retained16=grenade_cancel25(tx,cancel16,s,ctx,ws,cache,lookup,index,now,attack,block)
            if retained16~=nil then return retained16==true end
            if physical_cancel16 then finish(tx,cancel16,now);return false end
        end
        if tx and tx._sa_cancel25 then
            return grenade_cancel25(tx,nil,s,ctx,ws,cache,lookup,index,now,attack,block)==true
        end
        if not tx and not restore and mod._sa_assail_focus then
            -- Finish a ~280 ms native projectile guidance lease before
            -- starting a new F/G request. SmartOverloads emergency F remains
            -- independent and can still preempt through its own owner.
            return false
        end
        if restore then
            if restore.def.kind=="item_inject" and restore.ads_carry65 and not block then restore.ads_carry65=false end
            if restore.def.kind=="item_inject" and restore.ads_carry65 and block and not secondary_edge65
                and not manual and not attack and not physical_primary25 and not edge and own_weapon(ws,restore.def) then
                s.block_hold=false;s.manual=false
            end
            local psyker_restore = restore.def.class == "psyker"
                and restore.def.slot == "grenade_ability"
            if restore.def.kind ~= "item_assail" and not psyker_restore then
                -- Preserve the existing restoration rules for other classes.
                if s.manual or s.ui or not s.valid or s.unit~=restore.unit
                    or s.signature~=restore.signature or now>restore.until_t
                    or not own_weapon(ws,restore.def) then
                    mod._sa_restore=nil
                elseif s.normal_state and not s.busy and not s.defense
                    and s.tti>.8 and s.quiet>.22 then
                    local key=restore.previous=="slot_primary" and "wield_1"
                        or restore.previous=="slot_secondary" and "wield_2"
                    if key and not tostring(ws.action_name or ""):find("throw",1,true)
                        and h.cache_set(cache,lookup,key,index,true) then
                        mod._sa_restore=nil; bump("restore_edges");return true
                    end
                end
                return false
            end
            if s.manual or s.ui or not s.valid or s.unit~=restore.unit
                or s.signature~=restore.signature then
                parse_helpers18.sa_reason("restore-manual-or-context-cancelled",restore.def.kind)
                mod._sa_restore=nil
                return false
            end
            local safe=s.normal_state and not s.busy and not s.defense
                and s.tti>.8 and s.quiet>.22
                and not tostring(ws.action_name or ""):find("throw",1,true)
            local verdict,name=Assail46.restore_decision(restore.previous,ws.slot,safe,
                restore.tries,now,restore.until_t,restore.last_edge,
                restore.def.kind=="item_brain" and 6 or nil)
            if verdict=="confirmed" then
                bump("restore_native_confirmed")
                mod._sa_restore=nil
            elseif verdict=="expired" or verdict=="cancel" then
                bump("restore_unconfirmed")
                parse_helpers18.sa_reason("restore-"..verdict,restore.def.kind)
                mod._sa_restore=nil
            elseif verdict=="press" and name and h.cache_set(cache,lookup,name,index,true) then
                restore.tries=(restore.tries or 0)+1
                restore.last_edge=now
                bump("restore_edges")
                return true
            end
            return false
        end
        if tx then
            local why
            if not abilities_enabled or option(tx.def.setting,true)==false then
                why="setting-off"
            elseif tx.penance_id and not active_penance(tx.penance_id) then
                why="smart-penance-disabled-or-completed"
            end
            if why then
                local settled=parse_helpers18.settle_before_yield18(tx,s,ctx,ws)
                if settled then finish(tx,settled,now);return false end
                local out={why=why,restore=abilities_enabled and tx.def.throwable,completed=false}
                local retained=grenade_cancel25(tx,out,s,ctx,ws,cache,lookup,index,now,attack,block)
                if retained~=nil then return retained end
                finish(tx,out,now)
                return false
            end
        end
        local pw
        if not tx then
            bump("scans")
            -- This is one real sampled decision, not an input-spam loop.
            local claw_equipped = s.abilities.cryptic_chordclaw ~= nil
            local active_opts = opts(s)
            mod._sa_profile = "default"
            mod._sa_penance_overlay = active_opts.penance_overlay == true
            -- The normal scheduler keeps exactly its own cadence, regardless
            -- of the Smart Pokuty toggle. No profile trade-off in combat.
            local interval140 = mod._sa_cadence140.interval(s)
            mod._sa_next_scan = now + interval140
            if interval140 < 0.22 then bump("elite140_high_charge_fast_scans") end
            parse_helpers18.sa_report(now,false)
            local has_ready = false
            for id,ability in pairs(s.abilities) do
                if (ability.ready == true and ability.active == false)
                    or (id == s.manual_assist_id and
                        (not finite(ability.charges) or ability.charges > 0 or ability.max_charges==0)) then
                    has_ready = true; break
                end
            end
            -- R9: a busy weapon no longer ends the scan here. Policy rejects
            -- each ability that cannot start during this native action, but
            -- still prices it, so a worthwhile one can ask SmartMelee for the
            -- next native chain window (_sa_window_publish_r9).
            if not s.valid or not s.normal_state or s.ui or s.manual or s.busy
                or s.defense or s.quiet < 0.08 then
                local why = not s.valid and "invalid-context" or not s.normal_state and "not-normal-state"
                    or s.ui and "ui" or s.manual and "manual-input" or s.busy and "external-busy"
                    or s.defense and "defense"
                    or s.reloading and "reloading" or "recent-manual-input"
                parse_helpers18.sa_reason(why)
                if why=="manual-input" and mod._sa_note_manual_key_r8 then mod._sa_note_manual_key_r8("refuse") end
                parse_helpers18.bridge_save24(s,why)
                if why == "invalid-context" then
                    parse_helpers18.sa_reason("native-vitals:" .. tostring(s.sensor_failure or "unknown"))
                end
                mod._sa_economy142_state=Resource142.observe(mod._sa_economy142_state,s,now,false)
                if claw_equipped then parse_helpers18.claw_note(why, now) end
                return false
            end
            if not has_ready then
                -- Sample the already-read unavailable state so the economy
                -- cannot carry stale readiness across an observed cooldown.
                mod._sa_economy142_state=Resource142.observe(mod._sa_economy142_state,s,now,false)
                parse_helpers18.sa_reason("no-ready-native-ability")
                parse_helpers18.bridge_save24(s,"no-ready-native-ability")
                if claw_equipped then parse_helpers18.claw_note("native-not-ready",now) end
                return false
            end
            bump("ready_scans")
            -- A native local melee sweep can defer non-critical new F/G by <=180 ms.
            -- Existing transactions, protective F, manual input and defense are untouched.
            local lifecycle = (mod.smart_api and mod.smart_api:lifecycle())
            local sweep_defer = lifecycle and (tonumber(s.tti) or 0) > 1.50
                and lifecycle:defer_optional(now, s.unit, "SmartAbilities", false)
            pw = world()
            -- Always evaluate the unchanged combat policy FIRST. The special
            -- penance rules are only allowed to add a CONFIRMABLE opportunity
            -- after the baseline candidates, never to replace combat targeting,
            -- its safety thresholds or its limited-charge reservations.
            local base_opts = {}
            for key,value in pairs(active_opts) do base_opts[key] = value end
            base_opts.penance_ids = {}
            base_opts.penance_overlay = false
            base_opts.smart_penance_camera_aim = false
            base_opts.profile = "default"
            -- IMPORTANT: ON/OFF must produce the exact same DEFAULT enemy
            -- snapshot. Penance-specific pre-aggro targets are acquired only
            -- into their own temporary snapshot, never into the combat one.
            local gathered21,shared21=gather(ctx,s,pw,base_opts,nil,nil,active_opts.penance_overlay==true,true)
            -- Boss-only shorter polling interval while native F is ready.
            -- The full, expensive candidate and physics checks stay unchanged.
            if BossBurst86.fast_scan(s, base_opts) then
                mod._sa_next_scan = now + 0.12
            end
            if base_opts.smart_emergency_defense ~= false and s.valid and s.normal_state then
                s.emergency58, mod._sa_emergency_history58=E.evaluate(s,mod._sa_emergency_history58)
                if s.emergency58 and s.emergency58.rank>=1 then
                    bump("emergency58_pressure_scans")
                    if now-(mod._sa_emergency_log58 or -100)>=10 then
                        mod._sa_emergency_log58=now
                        mod:info("SMARTEMERGENCY58 grade=%s why=%s close=%s high=%s shooters=%s hp=%.2f tough=%.2f",
                            tostring(s.emergency58.level),tostring(s.emergency58.reason),
                            tostring(s.emergency58.close),tostring(s.emergency58.high),
                            tostring(s.emergency58.shooters),s.health,s.toughness)
                    end
                end
            else
                s.emergency58={rank=0,level="none",valid=false}
            end
            mod._sa_boss_reserved_now=active_opts.smart_claw_boss_reserve ~= false
                and P.claw_boss_in_engagement(s, 6.0)
            mod._sa_stats.visible_enemies = (mod._sa_stats.visible_enemies or 0) + #s.enemies
            if #s.enemies == 0 then parse_helpers18.sa_reason("no-visible-tactical-enemies") end
            mod._sa_economy142_state=Resource142.observe(mod._sa_economy142_state,
                s,now,#s.enemies>0)
            local default_plans,rejected={},{}
            local urgent_ids21={}
            if gathered21 and not s.reload_protected19 then
                local urgent_plans,urgent_rejected={},{}
                local urgent_ready21=false
                for id,a in pairs(s.abilities or {}) do
                    local def=P.snapshot_definition33(s,id)
                    if def and (a.ready==true and a.active==false or s.manual_assist_id==id)
                        and P.urgent_candidate21(s,id,def) then urgent_ready21=true;break end
                end
                if urgent_ready21 and enrich_gather21(s,shared21,nil) then
                    urgent_plans,urgent_rejected=P.candidates(s,base_opts,nil,function(id,def)
                        return P.urgent_candidate21(s,id,def)
                    end,true)
                end
                for _,plan in ipairs(urgent_plans) do
                    urgent_ids21[plan.id]=true;default_plans[#default_plans+1]=plan
                end
                for id,why in pairs(urgent_rejected or {}) do rejected[id]=why end
                if not s.manual_assist_id and mod.smart_api and mod.smart_api.run_family_optional then
                    local function ordinary_work_rev2(stop)
                        if not enrich_gather21(s,shared21,stop) then return nil end
                        if #s.enemies>0 and base_opts.smart_ability_proactive142~=false and not stop() then
                            s.syringe_offense18=parse_helpers18.syringe_offense18(s,ctx,stop)
                        end
                        return P.candidates(s,base_opts,stop,function(id) return not urgent_ids21[id] end)
                    end
                    local ordinary,ordinary_rejected=mod.smart_api:run_family_optional("SmartAbilities.OrdinaryForecast20",.003,ordinary_work_rev2)
                    -- REV2 8: the ordinary F/G forecast is basic autonomous
                    -- combat, not optional work. When the shared optional
                    -- allowance has denied it for 0.5 s, run it once outside
                    -- that allowance with its own 1.5 ms CPU cap; a capped
                    -- (partial) result is discarded exactly as in the budget.
                    local tm_rev2=Managers and Managers.time
                    local got_rev2,now_rev2=pcall(function() return tm_rev2 and tm_rev2:time('main') end)
                    now_rev2=got_rev2 and type(now_rev2)=='number' and now_rev2==now_rev2 and now_rev2 or nil
                    if ordinary then
                        mod._sa_ordinary_ok_rev2=now_rev2
                    elseif now_rev2 and os and type(os.clock)=='function' then
                        local last=mod._sa_ordinary_ok_rev2
                        local tried=mod._sa_ordinary_guard_rev2
                        if (not last or now_rev2<last or now_rev2-last>=.5)
                            and (not tried or now_rev2<tried or now_rev2-tried>=.5) then
                            mod._sa_ordinary_guard_rev2=now_rev2
                            local st18=mod.smart_time
                            local clock=st18 and st18.cpu_clock and st18.cpu_clock() or os.clock
                            local t0=clock()
                            local function capped(stop_any) return clock()-t0>=.0015 end
                            local ok,a,b=pcall(ordinary_work_rev2,capped)
                            if ok and a and not capped() then
                                ordinary,ordinary_rejected=a,b
                                mod._sa_ordinary_ok_rev2=now_rev2
                                bump('ordinary_budget_guard_rev2')
                            else
                                bump('ordinary_budget_guard_capped_rev2')
                            end
                        end
                    end
                    if ordinary then
                        for _,plan in ipairs(ordinary) do default_plans[#default_plans+1]=plan end
                        for id,why in pairs(ordinary_rejected or {}) do rejected[id]=why end
                    else
                        s.syringe_offense18=nil
                        rejected.global="optional-budget21"
                    end
                end
            else rejected.global="reload-or-invalid-context21" end
            table.sort(default_plans,function(a,b) return a.score==b.score and a.id<b.id or a.score>b.score end)
            -- R9: only when nothing startable outranks it, ask for the next
            -- native chain window and rescan soon inside the bounded lease.
            local window_r9=s.weapon_window_r9
            if window_r9 and (not default_plans[1] or default_plans[1].score<window_r9.score)
                and mod._sa_window_publish_r9 and mod._sa_window_publish_r9(window_r9.id,ctx.unit,now) then
                mod._sa_next_scan=math.min(mod._sa_next_scan or now,now+0.06)
            end
            if bridge_detail24 then
                for id,why in pairs(rejected or {}) do parse_helpers18.bridge_save24(s,tostring(why),id) end
            end
            if P.prioritize_survival14608 then
                local promoted=P.prioritize_survival14608(default_plans,s)
                if promoted>0 then bump('survival14608_protective_native_candidates') end
            end
            if s.psyker then mod._sa_psyker_damage_error=s.psyker.last_damage_error end
            parse_helpers18.sample_reach143(s,default_plans,rejected)
            local baseline_plans17={}
            if mod.smart_api and mod.smart_api.run_family_optional then
                local bonuses=mod.smart_api:run_family_optional("SmartAbilities.ResourceRanking21",.003,function(stop)
                    local out={}
                    for i,plan in ipairs(default_plans) do
                        if stop() then return nil end
                        if not urgent_ids21[plan.id] and option("smart_ability_proactive142",true) then
                            out[i]=Resource142.priority_bonus(plan,s)
                        end
                    end
                    return out
                end)
                if bonuses then
                    for i,bonus in pairs(bonuses) do
                        default_plans[i].score=default_plans[i].score+bonus
                        if bonus>0 then bump("f_economy142_positive")
                        elseif bonus<0 then bump("g_economy142_reserve") end
                    end
                    table.sort(default_plans,function(a,b) return a.score>b.score end)
                end
            end
            for i,c in ipairs(default_plans) do baseline_plans17[i]=c end
            if mod.smart_learning and #default_plans > 1 and mod.smart_api and mod.smart_api.run_family_optional then
                local ranking=mod.smart_api:run_family_optional("SmartAbilities.LearningRanking21",.003,function(stop)
                local out={}
                for i,candidate in ipairs(default_plans) do
                    if stop() then return nil end
                    local learning_context = {
                        evidence_policy = 'emission_origin_next24',
                        class = s.class, kind = candidate.kind, ability = candidate.id,
                        hp = mod.smart_learning.bucket(s.health, {0.35,0.7}),
                        toughness = mod.smart_learning.bucket(s.toughness, {0.35,0.7}) }
                    local rank=urgent_ids21[candidate.id] and candidate.score or mod.smart_learning.rank('SmartAbilities',
                        learning_context,candidate.id,candidate.score,3)
                    out[i]={context=learning_context,rank=rank}
                end
                return out
                end)
                if ranking then
                    for i,row in ipairs(ranking) do
                        default_plans[i]._learning_context=row.context
                        default_plans[i]._learning_rank=row.rank
                    end
                    table.sort(default_plans,function(a,b)
                        return a._learning_rank==b._learning_rank and a.id<b.id or a._learning_rank>b._learning_rank
                    end)
                end
            end
            local plans = default_plans
            if active_opts.penance_overlay and mod.smart_api and mod.smart_api.run_family_optional then
                local extra=mod.smart_api:run_family_optional("SmartAbilities.PenanceOpportunity19",.003,function(stop)
                    local snapshot={}
                    for key,value in pairs(s) do
                        if stop() then return nil end
                        snapshot[key]=value
                    end
                    snapshot.enemies={};snapshot.forbidden={};snapshot.allies_near=0
                    snapshot.ally_danger=false;snapshot.downed_allies={}
                    if not gather(ctx,snapshot,pw,active_opts,stop,shared21,false) then return nil end
                    local penance_plans=P.candidates(snapshot,active_opts,stop)
                    if stop() then return nil end
                    for _,plan in ipairs(penance_plans) do plan._penance_snapshot=snapshot end
                    return P.merge_default_with_penances(default_plans,penance_plans,
                        active_opts.penance_ids,s.ally_danger,stop)
                end)
                if extra then
                    plans=extra
                    if #plans>#default_plans then bump("verified_penance_opportunities") end
                end
            end
            shared21=nil
            local ranked71 = P.prioritize_emergency71(plans, s, active_opts)
            if ranked71 ~= plans then
                plans = ranked71
                bump("emergency_f_priority71")
            end
            if sweep_defer then
                -- A native parallel candidate may be evaluated during an
                -- ordinary melee window. All other F/G retain the old 180ms
                -- sweep gate, and critical Defense F is a separate owner.
                local compatible={}
                for _,candidate in ipairs(plans) do
                    if s.ability_parallel[candidate.id] == true or (not s.weapon_busy and s.native_start_allowed[candidate.id]==true) then
                        compatible[#compatible+1]=candidate
                    end
                end
                plans=compatible
                if #plans==0 then
                    parse_helpers18.sa_reason("melee-sweep-handoff")
                    return false
                end
            end
            if mod._sa_focus_wait11 then
                local still_useful=false
                for _,p in ipairs(plans) do
                    if p.id==mod._sa_focus_wait11.id then still_useful=true;break end
                end
                if not still_useful then mod._sa_focus_wait11=nil end
            end
            if #default_plans > 0 then bump("candidate_scans") end
            for id,reason in pairs(rejected) do
                if id=="global" then parse_helpers18.sa_reason(reason) else parse_helpers18.sa_reason(reason,id) end
            end
            mod._sa_rejected = rejected
            if claw_equipped then
                parse_helpers18.claw_note(rejected.cryptic_chordclaw or rejected.global or "candidate", now)
            end
            -- First 3 DEFAULT candidates. Up to 3 additional exact, verified
            -- penance actions may be tried only after those fail native checks.
            for ci = 1, math.min(#plans, 6) do
                local plan = plans[ci]
                local plan_snapshot = plan._penance_snapshot or s
                local guarded_boss=plan.target and target_present(plan_snapshot,plan.target)
                local shield_veto96=guarded_boss and guarded_boss.monster and
                    not Shield96.shield_efficient(plan.def) and
                    (Shield96.blocked(guarded_boss.boss_shield_state)
                        or Shield96.blocked(native_boss_shield96(guarded_boss.unit))) and
                    (plan.def.throwable or plan.def.quick or plan.def.kind=="claw"
                        or plan.def.kind=="target_dash" or plan.def.kind=="item_brain"
                        or plan.def.kind=="item_missile")
                local penance_open=not plan.penance_id or active_penance(plan.penance_id)
                local claw_aim_requested=plan.id=="cryptic_chordclaw"
                    and active_opts.smart_claw_weakspot_lock ~= false
                local grenade_view66=not claw_aim_requested and plan.def.throwable == true
                    and active_opts.smart_grenade_smart_aim == true
                    and not plan.penance_id and (target_present(plan_snapshot,plan.target) ~= nil
                        or mod._sa_holy_area_anchor52(plan,nil,false)~=nil)
                local requested_view=not claw_aim_requested and penance_open
                    and (PV.eligible(plan,active_opts.smart_penance_camera_aim) or grenade_view66)
                local native_direct_geometry=false
                if not claw_aim_requested and plan.def.throwable == true and requested_view
                    and now-(mod._sa_last_direct_grenade95 or -100) >= .28 then
                    mod._sa_last_direct_grenade95=now
                    local ok_direct,valid_direct=pcall(geometry,
                        ctx,plan_snapshot,plan,ws,pw,false)
                    native_direct_geometry=ok_direct and valid_direct == true
                end
                -- A throw that is already safe in the current native view
                -- MUST NOT enter the extra snap state: it can issue G now.
                local use_view=requested_view and not native_direct_geometry
                    and ((plan.id~="broker_tox_grenade" and plan.def.throwable==true
                        and active_opts.smart_grenade_smart_aim==true)
                        or now-(mod._sa_look_t or -100) >= .25)
                    and not mod._sa_view and not smartpet_camera_busy()
                local slot_ok12,slot_why12=P.slot_affinity12(s,plan.id,plan.def)
                local valid_schema=slot_ok12 and schema(cache, lookup, index, plan.def, s.abilities[plan.id],
                    plan.throw_mode, ws,plan.strategy)
                local claw_aim,claw_why
                if valid_schema and penance_open and claw_aim_requested then
                    claw_aim,claw_why=claw_preflight(ctx,plan_snapshot,plan,pw)
                end
                local geometry_good=claw_aim_requested and claw_aim~=nil
                    or not claw_aim_requested and (use_view or native_direct_geometry
                        or geometry(ctx, plan_snapshot, plan, ws, pw, false))
                local assail_focus,assail_why
                if valid_schema and geometry_good and plan.def.class=="psyker"
                    and plan.assail_autotarget then
                    assail_focus,assail_why=assail_preflight(ctx,plan_snapshot,plan,pw,now)
                end
                if assail_focus==false then geometry_good=false end
                -- Never fire until a real, visible, native weakspot has been
                -- chosen and the transient camera orientation is confirmed.
                if valid_schema and penance_open and not shield_veto96
                    and not (requested_view and not use_view and not native_direct_geometry)
                    and geometry_good then
                    if plan.id=="broker_ability_focus" or plan.id=="broker_ability_focus_improved" then
                        local defer,record,why=Resource142.focus_timing11(mod._sa_focus_wait11,s,plan)
                        mod._sa_focus_wait11=record
                        parse_helpers18.sa_reason(why,plan.id)
                        if defer then return false end -- no input or firing suppression
                    end
                    tx = P.begin(plan, plan_snapshot)
                    if not tx then parse_helpers18.sa_reason("automation-slot-begin-retired12",plan.id);return false end
                    if tx.def.kind=="item_inject" then
                        tx._sa_ads_carry65=s.syringe_ads65==true and block==true
                        if tx._sa_ads_carry65 then bump("syringe_ads_qualified65") end
                    end
                    if plan.id=="broker_ability_focus" or plan.id=="broker_ability_focus_improved" then
                        mod._sa_focus_wait11=nil
                    end
                    local reach143=parse_helpers18.ability_reach143(tx.id)
                    if reach143 then reach143.requests=reach143.requests+1 end
                    if grenade_view66 or (plan.def.throwable==true
                        and active_opts.smart_grenade_smart_aim==true and use_view) then
                        tx._smart_grenade66=true
                        if DEBUG_AOE116 then
                            mod:info("SMARTGRENADE66 start id=%s mode=%s fov=%s target_kind=%s",
                                tostring(tx.id),tostring(tx.manual_wielded and "manual" or "auto"),
                                tostring(tx.manual_wielded and active_opts.grenade_manual_fov or active_opts.grenade_auto_fov),
                                tx.strategy=="holy_area_fire49" and "qualified-area" or "enemy")
                        end
                    end
                    if tx.manual_wielded then
                        mod:info("SMARTABILITY65 manual-G-handoff id=%s fov_dot=%.5f kind=%s",
                            tostring(tx.id),tonumber(s.smart_g_fov_dot) or 0,tostring(tx.def.kind))
                    end
                    if assail_focus then
                        assail_focus.tx=tx
                        tx.psyker_native_lock=assail_focus.native_lock==true
                        tx.assail_aim_seq=assail_focus.request_seq
                        mod._sa_assail_focus=assail_focus
                        bump("assail_camera_prepared")
                    end
                    if claw_aim then
                        tx._claw_aim=true
                        tx._claw_point=claw_aim.point
                        tx._claw_zone=claw_aim.zone
                        mod._sa_claw_focus={tx=tx,stage="pending",ctx=ctx,unit=claw_aim.unit,
                            zone=claw_aim.zone,point=claw_aim.point,yaw=claw_aim.yaw,pitch=claw_aim.pitch,
                            initial_yaw=claw_aim.initial_yaw,initial_pitch=claw_aim.initial_pitch,
                            turn_limit=claw_aim.turn_limit,created=now,deadline=now+.46,
                            until_t=now+.70,boss=claw_aim.boss,
                            fallback_selected=claw_aim.fallback_selected}
                    end
                    local impact17=mod.smart_learning and mod.smart_learning.impact
                    if impact17 and not plan.penance_id then
                        -- Read-only counterfactual on the same DEFAULT candidates. Penance
                        -- overlay is not attributed to learning. At most three extra gates.
                        local before17,complete17
                        if mod.smart_api and mod.smart_api.run_family_optional then
                            before17,complete17=mod.smart_api:run_family_optional("SmartAbilities.Counterfactual21",.003,function(stop)
                                for bi,c in ipairs(baseline_plans17) do
                                    if bi>3 or stop() then return nil,false end
                                    if c==plan then return c,true end
                                    if not sweep_defer or s.ability_parallel[c.id]==true or (not s.weapon_busy and s.native_start_allowed[c.id]==true) then
                                        local clone={};for k,v in pairs(c) do clone[k]=v end
                                        if schema(cache,lookup,index,c.def,s.abilities[c.id],c.throw_mode,ws,c.strategy)
                                            and geometry(ctx,s,clone,ws,pw,false,nil,stop) then return c,true end
                                    end
                                end
                                return nil,false
                            end)
                        end
                        if before17 and complete17 then
                            local function key17(p) return tostring(p.id)..'|'..tostring(p.strategy)..'|'..tostring(p.target) end
                            local applied17=false
                            for _,p in ipairs(baseline_plans17) do if p._learning_rank and p._learning_rank~=p.score then applied17=true;break end end
                            tx._impact17=impact17.compare('SmartAbilities',tostring(s.class)..'|'..tostring(plan.target),
                                key17(before17),key17(plan),{applied=applied17,
                                    comparable_pool='same_default_native_gates',await_outcome=true,ttl=12})
                        else impact17.note('SmartAbilities','comparison_unavailable') end
                    elseif impact17 then impact17.note('SmartAbilities','penance_overlay_not_learning') end
                    tx._smart_learning_context = plan._learning_context or {
                        evidence_policy = 'emission_origin_next24',
                        class = plan_snapshot.class, kind = plan.kind, ability = plan.id,
                        hp = mod.smart_learning and mod.smart_learning.bucket(plan_snapshot.health, {0.35,0.7}) or 'unknown',
                        toughness = mod.smart_learning and mod.smart_learning.bucket(plan_snapshot.toughness, {0.35,0.7}) or 'unknown' }
                    bump("started")
                    mod._sa144_next_tx=(mod._sa144_next_tx or 0)+1
                    tx._sa144_txid=mod._sa144_next_tx
                    tx._sa_bridge_owner_epoch146=mod._intent_epoch or 0
                    if bridge_detail24 then
                        local planned_ability24=plan_snapshot.abilities and plan_snapshot.abilities[plan.id]
                        tx._sa_cooldown24=planned_ability24 and planned_ability24.cooldown
                        tx._sa_charges24=planned_ability24 and planned_ability24.charges
                        tx._sa_resource24=planned_ability24 and planned_ability24.resource
                    end
                    bridge_emit146('ABILITY_SELECTED',tx,now)
                    mod:info("SMARTTX144 tx=%d event=request id=%s kind=%s target=%s t=%.3f class=%s template=%s strategy=%s pool=%s charges_before=%s balance_before=%s",
                        tx._sa144_txid,tostring(tx.id),tostring(tx.def.kind),
                        tostring(tx.target or 'none'),now,tostring(plan_snapshot.class or tx.def.class),
                        tostring(plan_snapshot.weapon_template_name or 'UNKNOWN'),tostring(tx.strategy),
                        tostring(tx.pool),tostring(tx.charges_before or 'UNKNOWN'),tostring(tx.resource_before or 'UNKNOWN'))
                    ability_61(tx.id,'started')
                    if plan.id == "cryptic_chordclaw" then bump("claw_started") end
                    if use_view then
                        if tx.id=="broker_tox_grenade" and not tx.manual_wielded then
                            local weapon=ext(ctx.unit,"weapon_system")
                            tx._aim_owner11=setmetatable({equipment=weapon and weapon._weapons
                                and weapon._weapons[ws.slot],template=ws.template},{__mode="v"})
                            tx._aim_slot11=ws.slot
                        end
                        tx._aim_stage="search"
                        tx._aim_probe=1
                        tx._aim_start_seq=mod._sa_look_seq
                    end
                    if mod.smart_api then mod.smart_api:ability_begin(tx) end
                    if mod.smart_api then
                        mod.smart_api:publish('SmartAbilities','abilities',
                            {id=tostring(tx.id or 'unknown'),phase='requested',verified=false},.40,now)
                    end
                    if mod._sa_window_served_r9 then mod._sa_window_served_r9(tx.id) end
                    mod._sa_tx = tx; break
                else
                    local why = shield_veto96 and "boss-shield-reserved96"
                        or not slot_ok12 and slot_why12
                        or not valid_schema and "input-schema-veto"
                        or not penance_open and "penance-no-longer-active"
                        or claw_aim_requested and (claw_why or "native-weakspot-veto")
                        or (requested_view and not use_view) and "physical-look-veto"
                        or assail_why or "geometry-veto"
                    rejected[plan.id] = why
                    parse_helpers18.sa_reason(why, plan.id)
                    mod._sa_backoff[plan.id] = now + 0.35
                    if plan.id == "cryptic_chordclaw" then
                        bump("claw_geometry_veto")
                        -- Keep the precise native veto in the 30-second
                        -- summary so the next log reveals whether a target,
                        -- a HitZone actor, the turn, or LOS still blocked F.
                        parse_helpers18.claw_reason(why)
                        if now-(mod._claw95_last_veto_log or -100)>=2.0 then
                            mod._claw95_last_veto_log=now
                            mod:info("CLAW95 candidate blocked reason=%s boss=%s distance=%.2f zone=%s",
                                tostring(why),tostring(plan_snapshot and plan_snapshot.boss_seen),
                                tonumber(target_present(plan_snapshot,plan.target) and
                                    target_present(plan_snapshot,plan.target).distance) or -1,
                                tostring(plan._claw_zone))
                        end
                    end
                end
            end
            if not tx then
                parse_helpers18.sa_reason("all-candidates-vetoed")
                return false
            end
        end
        if tx._claw_aim and tx._claw_edge_issued~=true then
            local v=mod._sa_claw_focus
            if not v or v.tx~=tx or option("smart_claw_weakspot_lock",true)==false
                or s.manual or s.ui or s.busy or s.defense or not s.valid then
                finish(tx,{why="claw38-native-aim-preempted",restore=false},now)
                return false
            end
            -- HOTFIX138: repeated pre_update refreshes last_snap_t each
            -- frame. A gate based on last_snap_t can starve F indefinitely.
            -- Wait 8ms from FIRST confirmed native orientation ownership.
            if v.stage~="locked" or now-(v.first_locked_t or now)<.008 then
                if now>v.deadline+.14 then
                    finish(tx,{why="claw38-orientation-timeout",restore=false},now)
                end
                return false
            end
            local _,_,r=h.camera(ctx)
            if not r or not PV.within(Quaternion.yaw(r),Quaternion.pitch(r),
                v.yaw,v.pitch,.11) then
                if now>v.deadline+.14 then
                    finish(tx,{why="claw38-native-orientation-unconfirmed",restore=false},now)
                end
                return false
            end
            tx._claw_point=v.point
            tx._claw_zone=v.zone
        end
        if tx._aim_stage and tx._aim_stage ~= "ready" then
            local v=mod._sa_view
            -- L1219: in "search" no camera snap is committed yet. Physical
            -- look there is not a takeover: re-base the sequence, keep probing
            -- the player's own view, and defer any snap while the mouse moves.
            if tx._aim_stage=="search" and (not v or v.tx~=tx)
                and (mod._sa_look_seq or 0)~=(tx._aim_start_seq or -1) then
                tx._aim_start_seq=mod._sa_look_seq
                tx._aim_look_hold_l1219=now
                bump("grenade-search-look-rebased-l1219")
            end
            -- R20: a physical look before the committed snap lands is not a
            -- takeover either (R18). Drop the pending snap, re-search from
            -- the player's new view; the snap waits while the mouse moves.
            if tx._aim_stage=="await_snap" and view_allowed66(tx) and not tx._sa_input_issued
                and (mod._sa_look_seq or 0)~=(tx._aim_start_seq or -1) then
                view_release(tx,now,"physical-look-before-snap-r20")
                tx._aim_stage="search";tx._aim_probe=1;tx._aoe116_anchors=nil
                tx._aim_yaw=nil;tx._aim_pitch=nil
                tx._aim_start_seq=mod._sa_look_seq
                tx._aim_look_hold_l1219=now
                bump("grenade-await-snap-look-research-r20")
                return false
            end
            local preempt47=s.manual and "manual-takeover"
                or s.ui and "aim-ui-preempted47" or s.busy and "aim-busy-preempted47"
                or s.defense and "aim-defense-preempted47" or not s.valid and "aim-context-invalid47"
                or not view_allowed66(tx) and "aim-view-disabled47"
            -- R20: mouse movement is never an action blocker. A look after the
            -- snap (or after the aim input) ends camera steering only; the
            -- throw continues and every release revalidates from the player's view.
            if not preempt47 and (mod._sa_look_seq or 0)~=(tx._aim_start_seq or -1) then
                tx._aim_start_seq=mod._sa_look_seq
                if not tx._look_free_r18 then tx._look_free_r18=true;bump("grenade-aim-look-continue-r20") end
            end
            if preempt47 then
                finish(tx,{why=preempt47,restore=false},now)
                return false
            end
            if tx.unit~=s.unit or tx.signature~=s.signature or tx.input_epoch24~=s.input_epoch
                or tx.clock_generation24~=s.clock_generation or tx.simulation_generation24~=s.simulation_generation then
                finish(tx,{why="native-aim-owner-retired11",restore=false},now)
                return false
            end
            if tx._aim_owner11 then
                local weapon=ext(ctx.unit,"weapon_system")
                local equipped=weapon and weapon._weapons and weapon._weapons[ws.slot]
                if ws.slot~=tx._aim_slot11 or not equipped or equipped~=tx._aim_owner11.equipment
                    or ws.template~=tx._aim_owner11.template then
                    finish(tx,{why="native-aim-equipment-retired11",restore=false},now)
                    return false
                end
            end
            if now>=tx.deadline then
                finish(tx,{why="native-grenade-aim-deadline",restore=false},now)
                return false
            end
            if tx._aim_stage == "search" then
                -- Do not overwrite another owner or an unfinished restoration.
                if v then return false end
                if now - (tx._aim_last_probe or -100) < .025 then return false end
                tx._aim_last_probe=now
                pw=pw or world()
                gather(ctx,s,pw,opts(s))
                if tx.def.throwable then
                    local ok_direct, direct_safe=pcall(geometry,ctx,s,tx,ws,pw,false)
                    if ok_direct and direct_safe==true then
                        -- New native view has become safe without camera takeover.
                        -- Keep player view intact; the next input tick will
                        -- revalidate the same throw before emitting G.
                        tx._aim_stage="ready"
                        tx._aim_yaw=nil
                        tx._aim_pitch=nil
                        bump("grenade100-current-view-verified")
                        return false
                    end
                end
                -- L1219: no snap against an active mouse; current view stays probed.
                if now-(mod._sa_look_t or -100)<.25 or now-(tx._aim_look_hold_l1219 or -100)<.25 then
                    return false
                end
                local result,why=next_penance_aim(tx,ctx,s,ws,pw,now)
                if result == false then
                    if tx.def.throwable==true and tx._smart_grenade66 and not tx.penance_id
                        and not tx.manual_wielded and not tx._sa_input_issued and not tx._aim_mode_retry11
                        and why=="no-safe-native-throw-arc" then
                        local alternate=tx.throw_mode=="overhand" and "underhand" or "overhand"
                        if schema(cache,lookup,index,tx.def,s.abilities[tx.id],alternate,ws,tx.strategy) then
                            tx.throw_mode=alternate;tx._aim_mode_retry11=true
                            tx._aim_probe=1;tx._aoe116_anchors=nil
                            bump("tox-native-alternate-arc11")
                            return false
                        end
                    end
                    finish(tx,{why=why or "penance-aim-unavailable",restore=false},now)
                end
                return false
            end
            if tx._aim_stage == "await_snap" then
                if not v or v.tx ~= tx or v.restore then
                    mod:info("SMARTFG68_DETAIL id=%s reason=penance-snap-veto view=%s release=%s",
                        tostring(tx.id),not v and "missing" or v.tx~=tx and "foreign" or "restoring",
                        tostring(tx._sa68_view_release_reason or "UNKNOWN"))
                    if tx.id=="broker_tox_grenade" and tx._smart_grenade66 and not tx.penance_id
                        and not tx.manual_wielded and not tx._sa_input_issued and not tx._aim_retry11
                        and (not v or v.tx==tx) and not smartpet_camera_busy()
                        and (tx._sa68_view_release_reason=="native-view-outside-envelope"
                            or tx._sa68_view_release_reason=="deadline") then
                        tx._aim_retry11=true;tx._aim_stage="search"
                        tx._aim_yaw=nil;tx._aim_pitch=nil;tx._aoe116_anchors=nil;tx._aim_probe=1
                        bump("grenade-native-view-reacquire47")
                        return false
                    end
                    finish(tx,{why="penance-snap-veto",restore=false},now)
                    return false
                end
                if v.stage ~= "snapped" then
                    if now > (v.deadline or now)+.05 then
                        finish(tx,{why="native-orientation-hook-timeout",restore=false},now)
                    end
                    return false
                end
                if now - (v.snapped_t or now) < .025 then return false end
                local _,_,r=h.camera(ctx)
                if not r or not (tx.def.throwable and PV.aligned(Quaternion.yaw(r),Quaternion.pitch(r),
                    v.yaw,v.pitch,.07) or not tx.def.throwable and PV.within(Quaternion.yaw(r),Quaternion.pitch(r),v.yaw,v.pitch,.07)) then
                    if now - v.snapped_t > .24 then
                        finish(tx,{why="penance-native-view-not-confirmed",restore=false},now)
                    end
                    return false
                end
                tx._aim_stage="ready"
            end
        end
        if tx._aim_stage == "ready" then
            if tx.phase=="press" and tx._aim_owner11 then
                local weapon=ext(ctx.unit,"weapon_system")
                local equipped=weapon and weapon._weapons and weapon._weapons[ws.slot]
                if ws.slot~=tx._aim_slot11 or not equipped or equipped~=tx._aim_owner11.equipment
                    or ws.template~=tx._aim_owner11.template then
                    finish(tx,{why="native-aim-equipment-retired11",restore=false},now)
                    return false
                end
            end
            local view=mod._sa_view
            local look_takeover=view and view.tx==tx and view.stage=="snapped"
                and mod._sa_look_seq~=view.snap_seq
            -- R18: a physical look after the snap ends camera steering only
            -- (track/restore already stop on the new sequence). The action
            -- continues and every release revalidates from the player's view.
            if look_takeover and view_allowed66(tx) then
                if not tx._look_free_r18 then tx._look_free_r18=true;bump("look-after-snap-revalidate-r18") end
                look_takeover=false
            end
            if look_takeover or not view_allowed66(tx) then
                local out={why=look_takeover and "physical-look-takeover"
                    or "penance-completed-or-deactivated",restore=false,completed=false}
                local retained=grenade_cancel25(tx,out,s,ctx,ws,cache,lookup,index,now,attack,block)
                if retained~=nil then return retained end
                finish(tx,out,now)
                return false
            end
        end
        local a = s.abilities[tx.id]
        local own = tx.def.weapon and own_weapon(ws, tx.def) or false
        local action = ws.template and ws.template.actions and ws.template.actions[ws.action_name]
        local fixed_now = native_now_next21()
        local native_elapsed=SB.native_action_elapsed(fixed_now,ws.action_start_t,
            n(ws.time_scale,1))
        -- Unsupported/missing fixed clock cannot prove a ready native action.
        -- In particular do not subtract native start_t from main `now`.
        local elapsed=native_elapsed or 0
        local min_hold
        if tx.def.throwable then local ignored1, ignored2; ignored1, ignored2, min_hold = throw_template(tx.def, own and ws or nil, tx.throw_mode) end
        local aim_required = (tx.strategy == "airburst" or tx.strategy == "sniper_40m")
            and math.max(n(min_hold, 0), .94) or min_hold
        local grenade_aim_owned=tx.def.throwable and tx.phase=="aim"
            and parse_helpers18.grenade_aim_owned18(tx,ws,fixed_now)
        if tx.def.throwable and tx.phase=="aim" and not grenade_aim_owned
            and ((tx._sa_grenade_aim18 and tx._sa_grenade_aim18.aim_context)
                or (tx.manual_wielded and not tx._sa_grenade_aim18)) then
            finish(tx,{why="native-grenade-aim-owner-changed18",restore=false,completed=false},now)
            return false
        end
        local aim_ready = own and ws.action_name == (tx.throw_mode == "overhand"
            and "action_aim" or "action_aim_underhand")
            and grenade_aim_owned
            and finite(aim_required) and elapsed >= aim_required
        local shield_aim_owned
        if tx.def.kind=="item_shield" and tx.phase=="item-wield" and own then
            local shield_equip_owned
            shield_aim_owned,shield_equip_owned=parse_helpers18.shield_aim_owned18(tx,ws,fixed_now)
            if not shield_aim_owned and not shield_equip_owned then
                finish(tx,{why="native-shield-aim-owner-changed18",restore=false,completed=false},now)
                return false
            end
        end
        local missile_stage=tx.def.kind=="item_missile" and parse_helpers18.missile_stage18(tx,ctx,ws,fixed_now)
        local missile_receipt=tx.def.kind=="item_missile" and tx._sa_missile_charge18
        if missile_stage=="shot" and missile_receipt and a and a.pool==missile_receipt.release_pool
            and type(a.pool)=="string" and finite(a.charges) and finite(missile_receipt.release_charges)
            and a.charges==missile_receipt.release_charges-1 then
            missile_receipt.pool_delta_observed19=true -- Not an exact payment receipt.
        end
        local fresh_throw,throw_released18=parse_helpers18.throw_observation18(tx,ctx,ws,fixed_now)
        if tx.def.throwable then
            if own and bridge_detail24 then bridge_emit146("G_ITEM_WIELDED",tx,now) end
            if fresh_throw then
                if bridge_detail24 then bridge_emit146("G_NATIVE_THROW_STARTED",tx,now) end
                if throw_released18 then
                    tx._sa_throw_release_observed25=true
                    if mod._sa_view and mod._sa_view.tx==tx then
                        tx._sa68_view_release_reason="native-throw-release16"
                        mod._sa_view=nil
                    end
                    tx._aim_stage=nil
                    if bridge_detail24 then bridge_emit146("G_NATIVE_RELEASE_OBSERVED",tx,now) end
                end
            end
        end
        local quick_ready = own and tx.def.quick and native_item_actions(ws, "quick")
        local inject_ready = own and tx.def.kind == "item_inject" and native_item_actions(ws, "inject")
        local function next_native_input(name, used)
            local we=ext(ctx.unit,"weapon_system")
            if not we or type(we.action_input_is_currently_valid)~="function" then return nil end
            if not fixed_now then return nil end
            return call(we,"action_input_is_currently_valid","weapon_action",name,used,fixed_now)
        end
        local grenade_aim25 = tx.def.throwable and tx.phase=="wield"
        local next_name = grenade_aim25 and (tx.throw_mode=="overhand" and "aim_hold" or "short_hand_aim_hold")
            or tx.def.kind=="item_brain" and
            (ws.action_name=="action_charge_target" and "charge_power_lock_on" or "charge_power_sticky")
            or tx.def.kind=="item_chain" and (tx.strategy=="smite_light" and "shoot_light_pressed" or "charge_heavy")
            or tx.def.kind=="item_missile" and "shoot_charge"
            or tx.def.kind=="item_assail" and (tx.strategy=="assail_aimed" and "zoom" or "shoot")
        local next_legal
        if own and type(next_name)=="string" then
            next_legal=next_native_input(next_name,grenade_aim25
                and (tx.throw_mode=="overhand" and "action_one_pressed" or "action_two_hold") or nil)
        end
        -- The ActionHandler checks chain_time, native running state and the
        -- current weapon action, not merely the elapsed Lua timer. A measured
        -- FALSE blocks release, while missing API stays UNKNOWN/fallback.
        local throw_release_legal
        if tx.def.throwable and tx.phase=="aim" and own then
            local overhand=tx.throw_mode=="overhand"
            local expected=overhand and "action_aim" or "action_aim_underhand"
            local view=mod._sa_view
            if ws.action_name==expected then
                throw_release_legal=next_native_input(
                    overhand and "aim_released" or "short_hand_throw",
                    overhand and "action_one_hold" or "action_one_pressed")
                if view and view.tx==tx and (view.target_yaw or view.continuation)
                    and view.grenade_aligned~=true then
                    throw_release_legal=false
                end
            end
        end
        -- A start animation is not the fire event. Both Assail and Brain Burst
        -- have nonzero native fire_time; do not restore the weapon before it.
        local fire_ready = action and native_elapsed~=nil and native_elapsed >= n(action.fire_time,
            n(action.place_time,n(action.use_time,n(action.spawn_at_time,0))))
        local resource_spent=parse_helpers18.resource_spent18(tx,a)
        -- Same-pool samples only. A changed balance is not evidence that
        -- this transaction caused the debit or hit the selected target.
        if a and a.pool==tx.pool and tx.pool and ctx.unit==tx.unit then
            if finite(a.charges) then tx.charges_seen142=a.charges end
            if finite(a.resource) then tx.balance_seen142=a.resource end
        end
        if tx.def.throwable and resource_spent and bridge_detail24 then
            bridge_emit146("G_RESOURCE_SPENT",tx,now)
        end
        local knife_started=tx.def.kind=="item_quick"
            and ws.action_name=="grenade_ability_zealot_throwing_knives"
            and parse_helpers18.quick_native_started24(tx,ws,fixed_now)
            and ws.slot==tx._sa_native_stamp24.knife_slot and ws.template==tx._sa_native_stamp24.knife_weapon
        local knife_released=knife_started
            and parse_helpers18.knife_release18(tx._sa_native_stamp24,comp(ctx.unit,"shooting_status"),ws.action_start_t,fixed_now)
        if knife_released then
            if mod._sa_view and mod._sa_view.tx==tx then mod._sa_view=nil end
            tx._knife_view_finished18=true
        elseif knife_started and not tx._knife_view_finished18
            and (not mod._sa_view or mod._sa_view.tx==tx and mod._sa_view.stage=="snapped" and not mod._sa_view.restore)
            and not s.manual and not s.ui and not s.defense and not s.busy and s.valid and tx.target
            and not mod._sa_claw_focus and not mod._sa_assail_focus and not smartpet_camera_busy()
            and option("smart_grenade_smart_aim",true)~=false then
            local view=parse_helpers18.knife_view18(tx,ctx,ws)
            if view then mod._sa_view=view else tx._knife_view_finished18=true end
        end
        local ordinary_observed24,ordinary_terminal18,effect_applied18=parse_helpers18.ordinary_native_started24(tx,a,fixed_now)
        local flash_release18,flash_running18=parse_helpers18.quick_flash18(tx,ctx,ws,fixed_now)
        local syringe_used18=parse_helpers18.syringe_use_observed18(tx,ctx,ws,fixed_now)
        local deployed18=parse_helpers18.deployment_observed18(tx,ctx,ws,fixed_now,resource_spent)
        local action_observed = tx.def.kind == "claw" and Claw142.activation_observed27(tx,ctx,ws,fixed_now,s)
            or ordinary_observed24
            or deployed18
            or tx.def.kind == "item_relic" and own and ws.action_name == "action_zealot_channel"
            or tx.def.kind == "item_shield" and parse_helpers18.shield_release_observed18(tx,ctx,ws,fixed_now,resource_spent)
            or tx.def.kind == "item_assail" and own and (tostring(ws.action_name):find("action_rapid", 1, true) ~= nil) and fire_ready
            or tx.def.kind == "item_brain" and own and ws.action_name == "action_use_power" and fire_ready
            or tx.def.kind == "item_chain" and own and (not s.psyker or fire_ready) and (ws.action_name == "action_spread_charged" or tx.strategy=="smite_light" and ws.action_name=="action_spread")
            or missile_stage=="shot" or missile_stage=="terminal"
            or tx.def.quick and own and tostring(ws.action_name):find("throw", 1, true) ~= nil
            or syringe_used18
            -- G quick items animate on the currently wielded weapon (not an
            -- invented grenade item). Observe the actual native action, then
            -- wait for ACK/resource consumption as usual.
            or flash_running18 or flash_release18
            or knife_released
        -- An adopted channel is identified by its native action generation,
        -- never by comparing the native start with the main transaction time.
        local continued_channel=tx.adopted_native_action and tx.def.kind=='item_chain'
            and action_observed and P.same_adopted_native_next21(tx,ws)
        if continued_channel then action_observed=false end
        if tx.def.kind=="item_relic" and own and ws.action_name=="action_zealot_channel" then
            tx.native_channel_end145=now+math.max(0,n(action and action.total_time,0)-elapsed)/math.max(.25,n(ws.time_scale,1))
        end
        -- active is authoritative. An aim/wield animation by itself is NOT success.
        local o = {
            valid = s.valid and (s.normal_state or tx.phase == "observe" and s.native_lunge
                or ((tx.phase == "item-wield" or tx.phase == "observe" or tx.phase == "item-channel"
                    or tx.phase == "item-charge" or tx.phase == "item-channel-release"
                    or tx.phase == "item-channel-terminal19"
                    or tx.phase == "assail-aim" or tx.phase == "assail-rapid-verify") and
                    (tx.def.faith_action or tx.def.kind == "item_shield" or tx.def.kind == "item_relic" or tx.def.kind == "drone"
                    or tx.def.kind == "item_stimm" or tx.def.kind == "item_assail"
                    or tx.def.kind == "item_brain" or tx.def.kind == "item_chain"
                    or tx.def.kind == "item_missile" or tx.def.quick or tx.def.kind == "item_inject")
                    and (ws.slot == "slot_combat_ability" or ws.slot == "slot_grenade_ability"
                        or ws.slot == tx.native_slot24))), unit = s.unit, signature = s.signature, now = now,
            input_epoch = s.input_epoch, clock_generation = s.clock_generation,
            simulation_generation = s.simulation_generation, native_fixed_t = fixed_now,
            manual = s.manual, ui = s.ui, external_busy = s.busy, defense = s.defense,
            structural_manual18=s.structural_manual or s.block_hold,
            schema_ok = schema(cache, lookup, index, tx.def, a, tx.throw_mode, ws,tx.strategy), ready = a and a.ready == true,
            resource_spent = resource_spent, action_observed = action_observed,
            syringe_target143=own and tx.def.kind=="dauntless_syringe"
                and native_component_field(comp(ctx.unit,"action_module_target_finder"),"target_unit_1") or nil,
            native_receipt19=mod._sa_settlement19.read(tx),
            owned_native_action24=ordinary_observed24==true,
            owned_native_terminal18=ordinary_terminal18==true,
            confirmed_activation18=ordinary_terminal18 or effect_applied18 or flash_release18 or syringe_used18 or deployed18
                or tx._sa_throw_release_observed25,
            quick_flash_running18=flash_running18,
            channel_continuation_observed=continued_channel==true,
            missile_pool_delta19=missile_receipt and missile_receipt.pool_delta_observed19==true,
            missile_terminal19=missile_stage=="terminal",
            sequence_interrupted = tx.native_channel_end145 and not own and now+.08<tx.native_channel_end145,
            native_start_allowed = s.native_start_allowed and s.native_start_allowed[tx.id],
            native_busy = s.native_lunge or ordinary_observed24 and not ordinary_terminal18
                and a.action_name24~="none" or ((ws.slot ~= "slot_primary" and ws.slot ~= "slot_secondary")
                and tx.def.kind ~= "item_assail"),
            brain_precharging=own and ws.action_name=="action_charge_target",
            own_weapon = own, wield_ready = own and (next_legal==true or tx.def.throwable~=true
                and next_legal==nil and (not action or action.kind ~= "wield") and elapsed >= 0.05),
            aim_ready = aim_ready, item_aim_ready = false,
            quick_ready = quick_ready == true, inject_ready = inject_ready == true,
            assail_charges = a and a.charges,
            assail_safe = finite(s.peril) and (s.psyker~=nil or s.peril <= .82) and s.tti > .7,
            assail_zoom_ready = own and tostring(ws.action_name or ""):find("zoom",1,true) ~= nil
                and tostring(ws.action_name or ""):find("rapid",1,true) == nil
                and next_native_input("zoom_shoot","action_one_pressed")==true,
            assail_zoom_timeout = math.max(.9,n(action and action.allowed_chain_actions
                and action.allowed_chain_actions.zoom_shoot
                and action.allowed_chain_actions.zoom_shoot.chain_time,.5)/math.max(.25,n(ws.time_scale,1))+.35),
            assail_action_t = own and tostring(ws.action_name or ""):find("action_rapid",1,true)
                and ws.action_start_t or nil,
            assail_fire_timeout = math.max(.9,n(action and action.fire_time,.25)/math.max(.25,n(ws.time_scale,1))+.4),
            assail_repeat_timeout = math.max(1.5,n(action and action.total_time,.8)/math.max(.25,n(ws.time_scale,1))+.4),
            assail_repeat_ready = own and (not action or action.kind=="idle"
                or action.kind=="zoom" or tostring(ws.action_name or ""):find("action_rapid",1,true)~=nil
                and next_native_input(tx.strategy=="assail_aimed" and "zoom_shoot" or "shoot","action_one_pressed")==true),
            safe_peril = tx.def.kind ~= "item_brain" and tx.def.kind ~= "item_chain"
                or (finite(s.peril) and s.peril <= (s.psyker and .94 or .84)),
            channel_timeout = 3.5 / math.max(.25,n(ws.time_scale,1)) + .5,
            charge_timeout = 2.5 / math.max(.25,n(ws.time_scale,1)) + .5,
            item_fire_observed = action_observed and (tx.def.kind == "item_brain"
                or tx.def.kind == "item_chain" or tx.def.kind == "item_missile"),
            item_charge_ready = own and ws.action_name == "action_charge"
                and (next_native_input("shoot_heavy_hold","action_one_pressed")==true),
            item_blast_ready = missile_stage=="blast"
                and next_native_input("shoot_charge_released","action_one_hold")==true,
            throw_observed = fresh_throw==true, throw_release_legal=throw_release_legal,
            native_action_start_t=ws.action_start_t,
            native_action_context_id=ws.action_context_id146,
            opportunity = true, geometry_ok = true,
            release_safe = s.tti > 0.85 and not s.defense,
        }
        if (tx.phase == "press" or (tx.phase == "aim" and aim_ready and throw_release_legal==true)
            or ((tx.phase == "assail-aim" or tx.phase == "assail-rapid-verify") and tx.def.kind=="item_assail")
            or (tx.phase == "item-wield" and (tx.def.kind == "item_shield" or tx.def.kind == "item_assail"
                or tx.def.kind == "item_brain" or tx.def.kind == "item_chain" or tx.def.kind == "item_missile"))
            or tx.phase == "item-channel" or tx.phase == "item-charge" or tx.phase == "item-channel-release") and not s.manual and not s.ui and not s.busy and not s.defense and s.valid then
            pw = pw or world()
            if #s.enemies == 0 then gather(ctx, s, pw, opts(s)) end
            if tx.emergency58 and option("smart_emergency_defense",true) and s.valid then
                s.emergency58,mod._sa_emergency_history58=E.evaluate(s,mod._sa_emergency_history58)
            end
            o.opportunity = s.valid and (not tx.target or target_present(s, tx.target) ~= nil
                or tx.def.throwable and parse_helpers18.grenade_continuation_anchor18(tx,ws,fixed_now)~=nil)
            if tx.def.faith_action and tx.phase=="press" then
                local reason,_,target=P.faith_opportunity143(s,tx.def,a,P.count(s,8,-1),P.count(s,22,-1))
                o.opportunity=reason~=nil and (not tx.target or target and target.unit==tx.target)
            end
            if tx.def.kind=="holy" and tx.strategy=="holy_area_fire49" then
                o.opportunity=s.valid and mod._sa_holy_area_anchor52(tx,nil,true)~=nil
            end
            if tx.def.kind=="ranged_stance" and tx.phase=="press" then
                if tx.def.class=="veteran" then
                    o.opportunity=P.veteran_stance_window14614(s,tx.capped_stance)~=nil
                else
                    o.opportunity=P.nonveteran_stance_window14614(tx.def,s,tx.capped_stance)~=nil
                end
            elseif tx.def.kind=="item_brain" then
                local e=tx.target and target_present(s,tx.target,true)
                if (tx.phase=="press" or tx.phase=="item-wield")
                    and tx.manual_wielded~=true then
                    local chosen=P.brain_live_target135(s,tx.target)
                    if chosen and chosen.unit~=tx.target then
                        tx.target=chosen.unit
                        tx.anchor={x=chosen.x,y=chosen.y,z=chosen.z}
                        e=chosen
                        bump("brain_retargets135")
                        parse_helpers18.sa_reason("brain-before-native-retarget135",tx.id)
                    else
                        e=chosen
                    end
                end
                o.opportunity=P.brain_live_eligible135(e,s)
                if not o.opportunity then
                    parse_helpers18.sa_reason("brain-heavy-target-lost135",tx.id)
                end
            end
            tx.psyker_native_lock=false
            if tx.def.kind=="item_brain" and tx.phase=="item-channel" and own then
                -- The native Smite action resolves its OWN target after G is
                -- wielded. Never sustain the channel on a verified non-heavy
                -- native lock, even when our original candidate was heavy.
                local finder=comp(ctx.unit,"action_module_target_finder")
                local locked,lock_known=native_component_field(finder,"target_unit_1")
                local sticky=action and ((action.sticky_targeting==true and action.target_locked==true)
                    or ws.action_name=="action_use_power")
                -- Reticle targeting_data is not the sticky lock. Never manufacture
                -- lock retention after native invalidation or target death.
                local live_hp=sticky and locked and native_alive(locked)
                    and call(ext(locked,"health_system"),"current_health")
                if finite(live_hp) and live_hp>0 then
                    tx.target=locked
                    o.brain_native_locked=true
                    tx.psyker_native_lock=true
                    o.opportunity=true
                elseif sticky and lock_known then
                    o.opportunity=false
                end
            end
            if tx.def.kind=="item_shield" and (tx.phase=="press" or tx.phase=="item-wield") then
                if tx.def.weapon=="psyker_force_field" then
                    o.opportunity=P.wall_opportunity(s,tx.capped_shield)~=nil
                elseif tx.phase=="item-wield" then
                    o.opportunity=P.dome_live_opportunity135(s)
                end
                o.item_aim_ready=o.opportunity and shield_aim_owned
                    and parse_helpers18.shield_placement18(tx,s,ctx,ws,fixed_now)
                    and next_native_input("place_force_field","combat_ability_hold")==true
                if not o.opportunity then parse_helpers18.sa_reason("shield-pressure-passed135",tx.id) end
            end
            if tx.target and (tx.def.throwable or tx.def.quick or tx.def.kind=="claw"
                or tx.def.kind=="target_dash" or tx.def.kind=="item_brain"
                or tx.def.kind=="item_missile") then
                local enemy=target_present(s,tx.target)
                if enemy and enemy.monster and not Shield96.shield_efficient(tx.def) and
                    Shield96.blocked(native_boss_shield96(enemy.unit)) then
                    o.opportunity=false
                    parse_helpers18.sa_reason("boss-shield-before-native-input96",tx.id)
                end
            end
            if tx.def.kind == "item_assail" then
                local following=tx.phase=='assail-rapid-verify'
                local reserve=tx.assail_reserve==true
                local followup_cap=s.psyker and following and Psyker.assail_followup_capacity(s,tx.strategy,reserve) or nil
                local acknowledged=tx.assail_shot_confirmed145 or P.assail_native_shot24(tx,o)
                local paid=tx.assail_shot_cost_observed or finite(o.assail_charges)
                    and finite(tx.assail_previous_charges) and o.assail_charges<tx.assail_previous_charges
                local next_target
                if s.psyker and following and acknowledged and paid
                    and tx.assail_followup_choice_shot~=tx.assail_shots
                    and (tx.assail_shots or 0)<(tx.assail_burst or 1) then
                    local followup
                    next_target,followup=Psyker.assail_followup(s,tx.strategy,reserve)
                    tx.assail_burst=math.min(tx.assail_burst or 1,(tx.assail_shots or 0)+(followup and followup.available or 0))
                    tx.assail_followup_choice_shot=tx.assail_shots
                end
                if next_target and next_target.unit~=tx.target then
                    -- Only the existing bounded camera lease can align the
                    -- next shard. A physical look sequence is never reset.
                    if (mod._sa_look_seq or 0)==(tx.assail_aim_seq or -1) then
                        local focus=mod._sa_assail_focus
                        if focus and focus.tx==tx then
                            focus.unit=next_target.unit;focus.stage='align'
                            focus.last_los_t=nil;focus.deadline=now+.95
                            focus.ready_reported=nil
                        else
                            local lease=assail_preflight(ctx,s,{assail_autotarget=true,def=tx.def,
                                target=next_target.unit},pw,now)
                            if type(lease)=='table' then lease.tx=tx;mod._sa_assail_focus=lease end
                        end
                        tx.target=next_target.unit
                        tx.anchor={x=next_target.x,y=next_target.y,z=next_target.z}
                        bump('assail_native_followup_retargets')
                    end
                end
                local last_shard_value=tx.assail_last_value and (tx.assail_shots or 0)==0
                local live_pool=s.abilities[tx.id]
                local renewable=not last_shard_value or (live_pool and finite(live_pool.charges)
                    and (live_pool.charges>1 or P.assail_renewable_last(live_pool)))
                o.opportunity=s.valid and renewable and P.assail_live_target(s,tx.strategy,tx.target,
                    tx.assail_autotarget,last_shard_value,following or o.assail_zoom_ready,followup_cap) ~= nil
            end
            local virtual
            if tx._aim_stage == "ready" and tx.phase == "press"
                and not tx.def.throwable and tx._aim_yaw and tx._aim_pitch then
                virtual=Quaternion.from_yaw_pitch_roll(tx._aim_yaw,tx._aim_pitch,0)
            elseif tx._claw_aim and tx.phase=="press" and mod._sa_claw_focus
                and mod._sa_claw_focus.tx==tx then
                local v=mod._sa_claw_focus
                tx._claw_point=v.point
                virtual=Quaternion.from_yaw_pitch_roll(v.yaw,v.pitch,0)
            end
            local retry=grenade_aim_owned and tx._sa_grenade_continuation18
            o.geometry_ok = o.brain_native_locked==true or ((not retry or retry.placement)
                and o.opportunity and geometry(ctx, s, tx, ws, pw,tx.phase == "aim",virtual) or false)
            if grenade_aim_owned and o.opportunity and o.release_safe and not o.geometry_ok then
                if parse_helpers18.continue_grenade18(tx,ctx,s,ws,pw,now,fixed_now,native_elapsed) then
                    o.throw_release_legal=false -- retain the owned hold while the bounded native arc search advances
                elseif retry and not retry.placement then
                    o.geometry_ok=geometry(ctx,s,tx,ws,pw,true)==true
                end
            end
            if s.psyker and tx.def.kind=="item_chain" then
                local channeling=tx.phase=='item-channel-release'
                local age=math.max(0,n(elapsed,now-tx.phase_t))
                local e,v,mode,n
                if channeling then
                    e,v,mode,n=Psyker.smite_continuation(s,tx.strategy,age)
                else
                    -- A started heavy charge keeps the selected heavy lane;
                    -- no replanning to light can license heavy LMB release.
                    e,v,mode,n=Psyker.smite(s,tx.target,nil,tx.strategy,true)
                end
                o.opportunity=e~=nil
                o.smite_control_count=n or 0
                o.smite_control_value=v or 0
                o.smite_continue=e~=nil and (n and n>=2 or s.ally_danger or e.special or e.crusher)
                o.smite_native_model=true
                if e and mod._sa_assail_focus and mod._sa_assail_focus.tx==tx then
                    local focus=mod._sa_assail_focus
                    if focus.unit~=e.unit then
                        focus.unit=e.unit;focus.stage='align';focus.last_los_t=nil
                        focus.deadline=now+.95
                    end
                    tx.target=e.unit
                    tx.anchor={x=e.x,y=e.y,z=e.z}
                    -- Geometry used above belonged to the old anchor. Every
                    -- continuation/release must validate the selected one.
                    o.geometry_ok=geometry(ctx,s,tx,ws,pw,false)==true
                end
            end
            if s.psyker and tx.def.kind=="item_assail" then
                local mode=s.psyker[tx.strategy]
                o.assail_safe=o.assail_safe and Psyker.assail_capacity(s,mode,s.abilities[tx.id])>0
            end
            if s.psyker and tx.def.kind=="item_brain" and s.psyker.brain then
                local brain=s.psyker.brain
                local fraction=native_component_field(comp(ctx.unit,"action_module_charge"),"charge_level")
                local remaining=brain.duration*(1-math.min(1,math.max(0,n(fraction,0))))
                o.safe_peril=o.safe_peril and s.peril+brain.rate*remaining+brain.fire_cost<=.94
                tx.brain_charge_timeout=math.max(tx.brain_charge_timeout or 0,brain.duration+brain.startup+.85)
                o.channel_timeout=tx.brain_charge_timeout
            end
        end
        if s.manual or s.ui or not s.valid then mod._sa_restore = nil end
        -- R20: mouse movement is never an action blocker. A look after any
        -- F/G snap ends camera steering; the action continues from the
        -- player's view (penance-bound views keep their own rule).
        if mod._sa_view and mod._sa_view.tx==tx and mod._sa_view.stage=="snapped"
            and mod._sa_look_seq ~= mod._sa_view.snap_seq and not tx._look_free_r18 and view_allowed66(tx) then
            tx._look_free_r18=true;bump("ability-look-after-snap-continue-r20")
        end
        if mod._sa_view and mod._sa_view.tx==tx and mod._sa_view.stage=="snapped"
            and mod._sa_look_seq ~= mod._sa_view.snap_seq and not (tx._look_free_r18 and view_allowed66(tx)) then
            local out={why="physical-look-takeover",restore=false,completed=false}
            local retained=grenade_cancel25(tx,out,s,ctx,ws,cache,lookup,index,now,attack,block)
            if retained~=nil then return retained end
            finish(tx,out,now)
            return false
        end
        local focus=mod._sa_assail_focus
        if tx.def.class=="psyker" and tx.assail_autotarget then
            local user_look=(mod._sa_look_seq or 0)~=(tx.assail_aim_seq or -1)
            -- R20: the player's look is not a takeover of Assail. The camera
            -- focus yields and the native target finder aims from the new view.
            if user_look then
                mod._sa_assail_focus=nil;tx.assail_autotarget=false;focus=nil
                tx.assail_aim_seq=mod._sa_look_seq
                bump("assail-look-native-finder-r20")
            elseif not focus or focus.tx~=tx then
                mod._sa_assail_focus=nil
                finish(tx,{why=user_look and "assail-aim-user-takeover"
                    or "assail-focus-lost",restore=not user_look},now)
                return false
            end
            if focus then
            if tx.def.kind=="item_assail" and tx.strategy=="assail_aimed" then
                local finder=comp(ctx.unit,"action_module_target_finder")
                local selected=native_component_field(finder,"target_unit_1")
                if selected~=tx.target then
                    o.assail_zoom_ready=false;o.assail_repeat_ready=false
                end
            end
            o.assail_aim_ready=focus.stage=="ready"
            o.psyker_aim_ready=o.assail_aim_ready
            if not o.psyker_aim_ready and now>(focus.deadline or tx.phase_t+.95) then
                finish(tx,{why="psyker-alignment-timeout",restore=false},now)
                return false
            end
            end
        end
        if tx.def.throwable==true and tx.phase=="press" and not tx._sa_input_issued
            and tx._smart_grenade66 and not tx.penance_id and not tx.manual_wielded
            and not tx._aim_commit_retry11 and o.ready and o.native_start_allowed==true
            and o.opportunity and not o.geometry_ok and not s.manual and not s.ui
            and not s.busy and not s.defense and not smartpet_camera_busy()
            and now<tx.deadline and (mod._sa_look_seq or 0)==(tx._aim_start_seq or -1) then
            tx._aim_commit_retry11=true;tx._aim_stage="search"
            tx._aim_probe=1;tx._aoe116_anchors=nil;tx._aim_yaw=nil;tx._aim_pitch=nil
            view_release(tx,now,"native-current-view-reacquire11")
            bump("grenade-native-commit-reacquire47")
            return false
        end
        local input_phase25=tx.phase
        local grenade_phase25=tx.def.throwable and input_phase25
        local out = P.step(tx, o)
        if out.why=="preflight-veto" then
            mod:info("SMARTFG68_DETAIL id=%s reason=preflight-veto ready=%s native_start_allowed=%s opportunity=%s geometry_ok=%s",
                tostring(tx.id),tostring(o.ready),tostring(o.native_start_allowed),
                tostring(o.opportunity),tostring(o.geometry_ok))
        end
        if tx.def.throwable and out.completed==true
            and tx._sa_throw_release_observed25~=true then
            out.completed=false
            out.why="throw-start-only-unconfirmed25"
        end
        if bridge_detail24 then
            tx._sa_cooldown24=a and a.cooldown
            tx._sa_charges24=a and a.charges
            tx._sa_resource24=a and a.resource
            if action_observed then
                tx._sa_native_start24=(tx._sa_native_stamp24 and tx._sa_native_stamp24.ordinary)
                    and a and a.action_start24 or ws.action_start_t
            end
        end
        return commit_runtime26(tx,out,s,ctx,ws,cache,lookup,index,now,attack,block,a,input_phase25,grenade_phase25,own,next_name,bridge_detail24)
    end
    -- Safe, on-demand diagnostic commands. These only read client-side counters.
    if type(mod.command)=="function" then
        mod:command("claw38_status", "HOTFIX38 read-only Chordclaw and boss reservation status", function()
            local d=claw_trace:status()
            mod:info("CLAW38 STATUS total=%d auto=%d manual=%d boss=%d hits=%d boss_reserved=%s focus=%s",
                d.total,d.automatic,d.manual,d.boss_activations,d.reported_hits,
                tostring(mod._sa_boss_reserved_now==true),
                tostring(mod._sa_claw_focus and mod._sa_claw_focus.stage or "none"))
            mod:info("CLAW38 STATUS last=%s",tostring(d.last or "none"))
            mod:info("CLAW38 STATUS rejects=%s",claw_top_reasons())
        end)
        mod:command("claw38_trace", "HOTFIX38 last 20 read-only Chordclaw native traces", function()
            if #claw_trace.last==0 then
                mod:info("CLAW38 TRACE empty: use Chordclaw in mission")
                return
            end
            for i=1,#claw_trace.last do mod:info("%s",claw_trace.last[i]) end
        end)
    end
    local function claw_attack_report(report)
        if not report.local_hit or report.attacker~=mod._sa_claw_local_unit
            or not option("smart_claw_telemetry",true)
            or report.result~="damaged" and report.result~="died" then return end
        local profile_name=report.profile
        if type(profile_name)=="string" and profile_name:sub(1,10)=="chordclaw_"
            and mod._sa_current_owner18(report.attacker) then
            claw_trace:hit(h.now(),report.victim,profile_name,report.damage,report.weakspot,report.critical)
            local v=mod._sa_claw_focus
            local phase=Claw142.hit_phase(v,report.victim,report.damage)
            if phase then
                local st=mod._sa142_stats or {}
                mod._sa142_stats=st
                st["native_hit_"..phase]=(st["native_hit_"..phase] or 0)+1
            end
        end
    end
    local evidence=mod.smart_damage44
    if evidence and evidence.subscribe then
        evidence:subscribe("SmartAbilities",claw_attack_report)
    end
    mod._sa_reset()
    mod._sa_install_complete26 = true
    mod:info("SMARTABILITIES_RUNTIMEFIX1 coordinator_started=true")
end
return M
