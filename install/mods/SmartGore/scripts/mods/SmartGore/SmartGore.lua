-- SmartGore 2.1.6: separate per-profile blood/gib probabilities; native FX only.
local mod = get_mod("SmartGore")
local root = "SmartGore/scripts/mods/SmartGore/"
local Policy = mod:io_dofile(root .. "SmartGore_policy")
local Sources = mod:io_dofile(root .. "SmartGore_sources")
local Balance = mod:io_dofile(root .. "SmartGore_balance")
local Catalog = mod:io_dofile(root .. "SmartGore_effect_catalog")
if type(Policy) ~= "table" or type(Sources) ~= "table" or type(Balance) ~= "table" then
    error("SmartGore: required local modules could not be loaded")
end
if type(Catalog) ~= "table" then Catalog = {} end
local death_ok, MinionDeath = pcall(require,"scripts/utilities/minion_death")
local gib_ok, GibbingSettings = pcall(require,"scripts/settings/gibbing/gibbing_settings")
local hit_ok, HitZone = pcall(require,"scripts/utilities/attack/hit_zone")
local region_ok, RegionConstants = pcall(require,"scripts/settings/region/region_constants")
if not death_ok then MinionDeath = nil end
if not gib_ok or type(GibbingSettings)~="table" then GibbingSettings = {} end
if not hit_ok or type(HitZone)~="table" then HitZone = {} end
if not region_ok or type(RegionConstants)~="table" then RegionConstants = nil end
local blood_templates_ok, BloodTemplates = pcall(require,
    "scripts/managers/minion/minion_gibbing_templates/shared_gibbing_templates")
local native_blood_path
if blood_templates_ok and type(BloodTemplates) == "table" and
    type(BloodTemplates.vfx) == "table" and
    type(BloodTemplates.vfx.blood_splatter) == "table" then
    local path = BloodTemplates.vfx.blood_splatter.particle_effect
    if type(path) == "string" and path:find("content/fx/particles/impacts/flesh/", 1, true) == 1 then
        native_blood_path = path
    end
end

local config
local attempts = setmetatable({}, {__mode="k"})
local blood_attempts = setmetatable({}, {__mode="k"})
local gibbed_victims = setmetatable({}, {__mode="k"})
local elapsed, summary_elapsed, window_start, effects_in_window = 0, 0, 0, 0
local effects_in_frame, logs_in_window, blood_in_window = 0, 0, 0
local counters, skipped, warnings, unknown_profiles = {}, {}, {}, {}
local category_names = {"melee","ranged","grenade","psyker","ability"}
local family_values = {"enabled_v215","intensity_v215","chance_v215",
    "critical_bonus_v215","weakspot_bonus_v215","gib_push_v215","ragdoll_push_v215",
    "gib_type","vfx","sfx","allow_dot","allow_area_v215",
    "light_enabled_v215","heavy_enabled_v215","special_enabled_v215",
    "charged_enabled_v215","unknown_enabled_v215"}

local function add(key)
    counters[key] = (counters[key] or 0) + 1
end
local function safe_log(fmt, ...)
    if type(mod.info) == "function" then
        pcall(mod.info, mod, "SMARTGORE " .. fmt, ...)
    end
end
local function warning(code, why)
    warnings[code] = (warnings[code] or 0) + 1
    local n = warnings[code]
    add("error")
    if n <= 2 or n == 10 or n == 100 then
        safe_log("event=warning code=%s count=%d detail=%s", code, n, tostring(why):sub(1,180))
    end
end
local function read_settings()
    if config then return config end
    local result = {}
    for _, key in ipairs({"gore_enabled_v215","gore_style_v217",
        "blood_splatter_v217","blood_max_per_second_v217",
        "blood_chance_v225","gib_relative_to_blood_v225","enable_for_teammates",
        "enable_for_owned_companions","enable_on_ragdoll_hits","allow_dot_gore","allow_area_gore_v215",
        "max_effects_per_second_v215","max_effects_per_frame","log_mode","add_extra_vfx"}) do
        result[key] = mod:get(key)
    end
    for _, category in ipairs(category_names) do
        local key = "category_" .. category .. "_enabled_v215"
        result[key] = mod:get(key)
    end
    result._family_cached = {}
    config = result
    return result
end
local function load_family_settings(settings, family)
    if settings._family_cached[family] then return end
    settings._family_cached[family] = true
    for _, suffix in ipairs(family_values) do
        local key = "family_" .. family .. "_" .. suffix
        settings[key] = mod:get(key)
    end
end
local function valid_unit(unit)
    if not unit then return false end
    if Unit and type(Unit.alive) == "function" then
        local ok, living = pcall(Unit.alive, unit)
        return ok and living == true
    end
    return false
end
local function extension(unit, system)
    if not valid_unit(unit) or not ScriptUnit or
       type(ScriptUnit.has_extension) ~= "function" then return nil end
    local ok, result = pcall(ScriptUnit.has_extension, unit, system)
    return ok and result or nil
end
local function is_valid_target(unit)
    if not valid_unit(unit) then return false,'no_breed' end
    local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
    local api=core and core.smart_api
    local ok,breed
    if api and api.forecast_native and (not core.is_enabled or core:is_enabled()) then
        ok,breed=pcall(api.forecast_native,api,unit,'unit_data_system','breed')
    else
        local data=extension(unit,'unit_data_system')
        if not data or type(data.breed)~='function' then return false,'no_breed' end
        ok,breed=pcall(data.breed,data)
    end
    if not ok or type(breed)~='table' then return false,'no_breed' end
    local tags = breed.tags or {}
    if breed.breed_type ~= "minion" and tags.minion ~= true then
        return false, "not_minion"
    end
    if tags.boss or tags.monster or tags.monstrosity or tags.captain or
       breed.has_scripted_death_sequence then
        return false, "boss_or_scripted_veto"
    end
    return true
end
local function local_player_unit()
    if not Managers or not Managers.player or
        type(Managers.player.local_player) ~= "function" then return nil end
    local ok, player = pcall(Managers.player.local_player, Managers.player, 1)
    return ok and player and player.player_unit or nil
end
local function permitted_attacker(attacker, settings, owner)
    if not valid_unit(attacker) then return false end
    owner = owner or local_player_unit()
    if attacker == owner then return true end
    if settings.enable_for_owned_companions ~= false and valid_unit(owner)
        and ScriptUnit and type(ScriptUnit.has_extension)=="function" then
        local ok, spawner=pcall(ScriptUnit.has_extension,owner,"companion_spawner_system")
        if ok and spawner and type(spawner.companion_units)=="function" then
            local good, units=pcall(spawner.companion_units,spawner)
            if good and type(units)=="table" then
                for _, unit in pairs(units) do
                    if unit==attacker then return true end
                end
            end
        end
    end
    if not settings.enable_for_teammates or not Managers or not Managers.player then return false end
    if type(Managers.player.player_by_unit) ~= "function" then return false end
    local ok, player = pcall(Managers.player.player_by_unit, Managers.player, attacker)
    return ok and player ~= nil and player.player_unit == attacker
end
local function allowed_by_game()
    if DEDICATED_SERVER or not Application or
       type(Application.user_setting) ~= "function" then return false, "not_client" end
    local ok, enabled = pcall(Application.user_setting,"gore_settings","gibbing_enabled")
    if not ok then return false, "gore_setting_unknown" end
    if enabled == nil and type(GameParameters)=="table" then
        enabled = GameParameters.gibbing_enabled
    end
    if enabled ~= true then return false, "game_gore_off" end
    if not Managers or not Managers.account or
       type(Managers.account.region_has_restriction) ~= "function" or
       not RegionConstants or not RegionConstants.restrictions then
        return false, "region_unknown"
    end
    local restriction = RegionConstants.restrictions.gibbing
    if not restriction then return false, "region_unknown" end
    local check, restricted = pcall(Managers.account.region_has_restriction,Managers.account,restriction)
    if not check or restricted ~= false then return false, "region_veto" end
    return true
end
local function skip(reason, source)
    skipped[reason] = (skipped[reason] or 0) + 1
    add("skipped")
    local settings = config
    if settings and settings.log_mode == "verbose" and logs_in_window < 6 then
        logs_in_window = logs_in_window + 1
        safe_log("event=skip reason=%s family=%s kind=%s variant=%s",
            tostring(reason),source and source.family or "unknown",
            source and source.kind or "unknown",source and source.variant or "unknown")
    end
end
local function refresh_window()
    if elapsed - window_start >= 1 then
        window_start = elapsed
        effects_in_window = 0
        blood_in_window = 0
        logs_in_window = 0
    end
end
local function take_budget(settings)
    refresh_window()
    local per_second = math.floor(Policy.number(settings.max_effects_per_second_v215, 3, 1, 8))
    local per_frame = math.floor(Policy.number(settings.max_effects_per_frame, 1, 1, 4))
    if effects_in_window >= per_second or effects_in_frame >= per_frame then return false end
    effects_in_window = effects_in_window + 1
    effects_in_frame = effects_in_frame + 1
    return true
end
local function level_world()
    if not Managers or not Managers.world or
       type(Managers.world.world) ~= "function" then return nil end
    local ok, world = pcall(Managers.world.world,Managers.world,"level_world")
    return ok and world or nil
end
local function position_for_effect(unit, provided)
    if provided then return provided end
    if not valid_unit(unit) or not Unit or type(Unit.world_position) ~= "function" then return nil end
    local node = 1
    if type(Unit.has_node)=="function" and type(Unit.node)=="function" then
        local ok, head = pcall(Unit.has_node,unit,"j_head")
        if ok and head then
            local valid, result = pcall(Unit.node,unit,"j_head")
            if valid and result then node = result end
        end
    end
    local ok, result = pcall(Unit.world_position,unit,node)
    return ok and result or nil
end
-- The resource comes from the game's own SharedGibbingTemplates; never
-- guess FX names, call damage APIs or alter the native damage profile.
local function spawn_blood_on_confirmed_kill(profile, victim, attacker, position,
    attack_type, damage, result, weakspot, critical, source, owner)
    if result ~= "died" or type(damage) ~= "number" or damage <= 0 then return end
    local settings = read_settings()
    if settings.gore_enabled_v215 == false or settings.blood_splatter_v217 ~= true or
       not native_blood_path or not valid_unit(victim) or blood_attempts[victim] or
       gibbed_victims[victim] or not permitted_attacker(attacker, settings, owner) then return end
    if not is_valid_target(victim) or not allowed_by_game() then return end
    -- An explicitly disabled known family/category must stay disabled.
    local new_probability = settings.blood_chance_v225 ~= nil
    local blood_chance = new_probability
        and Policy.number(settings.blood_chance_v225, 35, 0, 100) or 100
    if source then
        load_family_settings(settings, source.family)
        local values = Policy.select(settings, source, critical == true,
            weakspot == true, Balance[source.family])
        if not values then return end
        blood_chance = values.blood_chance or blood_chance
        -- Burning, poison and electric kills already have their own native effects.
        local bloodless = {
            flame=true, staff_inferno=true, staff_electro=true,
            psyker_smite=true, grenade_fire=true, grenade_smoke=true,
        }
        if bloodless[source.family] then return end
    else
        -- Unknown IDs are ONLY eligible for one small blood particle, never a gib.
        -- Require a direct physical attack; never infer damage from unknown AoE.
        if attack_type ~= "melee" and attack_type ~= "ranged" then return end
        local name = type(profile)=="table" and tostring(profile.name or ""):lower() or ""
        if name:find("fire",1,true) or name:find("burn",1,true) or
           name:find("toxin",1,true) or name:find("smoke",1,true) or
           name:find("electric",1,true) or name:find("lightning",1,true) then return end
    end
    local limit = math.floor(Policy.number(settings.blood_max_per_second_v217, 4, 0, 4))
    if limit <= 0 then return end
    -- Reserve a single native kill roll per victim; a second attack report
    -- must never turn one missed probability into an automatic success.
    blood_attempts[victim] = true
    add("blood_eligible")
    if new_probability and math.random(1, 10000) > math.floor(blood_chance * 100) then
        add("blood_roll_skipped")
        return
    end
    refresh_window()
    local per_frame = math.floor(Policy.number(settings.max_effects_per_frame, 1, 1, 4))
    if blood_in_window >= limit or effects_in_frame >= per_frame then
        add("blood_budget_denied")
        return
    end
    owner = owner or local_player_unit()
    local location = position_for_effect(victim, position)
    if not owner or not location or not Unit or type(Unit.world_position) ~= "function" or
       not Vector3 or type(Vector3.distance) ~= "function" then return end
    local ok_pos, owner_position = pcall(Unit.world_position, owner, 1)
    if not ok_pos or not owner_position then return end
    local ok_dist, distance = pcall(Vector3.distance, owner_position, location)
    if not ok_dist or type(distance) ~= "number" or distance ~= distance or
       distance < 0 or distance > 25 then return end
    local world = level_world()
    if not world or not World or type(World.create_particles) ~= "function" then return end
    -- The victim is already reserved before the probability roll.
    local created, particle = pcall(World.create_particles, world, native_blood_path, location)
    if not created or not particle then
        warning("blood_native_fx", particle)
        return
    end
    blood_in_window = blood_in_window + 1
    effects_in_frame = effects_in_frame + 1
    add("blood_created")
end

local function spawn_fx(unit, position, values, settings, family)
    local chosen = values.add_extra_vfx
    if chosen == "use_global" then
        chosen = settings.add_extra_vfx or "off"
    end
    if chosen == nil or chosen == "off" then return end
    local effect = Catalog[chosen]
    if type(effect) ~= "table" or type(effect.vfx) ~= "string" then
        warning("vfx_unknown",chosen)
        return
    end
    local world = level_world()
    local location = position_for_effect(unit,position)
    if not world or not location or not World or
       type(World.create_particles) ~= "function" or not Quaternion or
       type(Quaternion.look) ~= "function" or not Vector3 or
       type(Vector3.up) ~= "function" then
        add("fx_unavailable")
        return
    end
    local rot_ok, rotation = pcall(function() return Quaternion.look(Vector3.up()) end)
    if not rot_ok then add("fx_unavailable");return end
    local ok, particle = pcall(World.create_particles,world,effect.vfx,location,rotation)
    if not ok or not particle then
        warning("vfx_spawn",particle)
        return
    end
    add("fx_created")
    if effect.radius_variable_name and type(effect.radius)=="number" and
       type(World.find_particles_variable)=="function" and
       type(World.set_particles_variable)=="function" and Vector3 then
        local ok_var, variable = pcall(World.find_particles_variable,world,effect.vfx,effect.radius_variable_name)
        if ok_var and variable then
            local size_ok,vec = pcall(Vector3,effect.radius,effect.radius,effect.radius)
            if size_ok and vec then pcall(World.set_particles_variable,world,particle,variable,vec) end
        end
    end
    if not values.enable_sfx or not WwiseWorld or
        type(WwiseWorld.make_auto_source) ~= "function" or
        type(WwiseWorld.trigger_resource_event) ~= "function" or
        not Managers or not Managers.world or
        type(Managers.world.wwise_world) ~= "function" then return end
    local w_ok, audio = pcall(Managers.world.wwise_world,Managers.world,world)
    if not w_ok or not audio then add("sfx_unavailable");return end
    -- At most one local sound per effect; prevents audio spam for area kills.
    for _, element in ipairs(effect.sfx or {}) do
        local sound = type(element)=="table" and element.event_name or element
        if type(sound)=="string" and sound~="" then
            local source_ok, source = pcall(WwiseWorld.make_auto_source,audio,location)
            if source_ok and source then
                local played, result = pcall(WwiseWorld.trigger_resource_event,audio,sound,source)
                if played and result~=false then add("sfx_created")
                else warning("sfx_spawn",result) end
            end
            break
        end
    end
end
local function resolve_event(profile,attack_type,attacker,settings)
    local source, reason = Policy.resolve(profile,attack_type,Sources)
    if not source then return nil,nil,reason end
    if not permitted_attacker(attacker,settings) then
        return nil,source,"foreign_or_missing_attacker"
    end
    return source,source,"exact"
end
local function handle_kill(profile,victim,attacker,direction,position,weak,damage,result,critical,source,reason,owner)
    if result ~= "died" then return end
    add("kills_seen")
    local settings = read_settings()
    if settings.gore_enabled_v215 == false then return end
    if not valid_unit(victim) then skip("victim_unavailable");return end
    local is_target, why = is_valid_target(victim)
    if not is_target then skip(why);return end
    if type(damage)~="number" or damage<=0 then skip("no_positive_damage");return end
    if source and not permitted_attacker(attacker,settings,owner) then
        source, reason = nil, "foreign_or_missing_attacker"
    end
    if not source then
        if reason == "unverified_profile" then
            local id = type(profile) == "table" and profile.name or nil
            if type(id) == "string" and #id < 120 then
                unknown_profiles[id] = (unknown_profiles[id] or 0) + 1
            end
        end
        skip(reason)
        return
    end
    load_family_settings(settings,source.family)
    local values, select_reason = Policy.select(settings,source,critical==true,weak==true,Balance[source.family])
    if not values then skip(select_reason,source);return end
    if attempts[victim] then skip("duplicate_victim",source);return end
    local allowed, veto = allowed_by_game()
    if not allowed then skip(veto,source);return end
    local gib_profile, zone, native_veto = Policy.modified_profile(
        profile,"center_mass",values,critical==true,
        GibbingSettings.gibbing_types or {},HitZone.hit_zone_names or {}
    )
    if not gib_profile then skip(native_veto,source);return end
    local visual = extension(victim,"visual_loadout_system")
    local inner = visual and visual._minion_gibbing
    if not visual or type(visual.can_gib)~="function" or
       not inner or type(inner.gib)~="function" then
        skip("native_gib_interface_missing",source)
        return
    end
    local checked, can_gib = pcall(visual.can_gib,visual,zone)
    if not checked or can_gib~=true then skip("native_can_gib_veto",source);return end
    if math.random(1,10000) > math.floor(values.chance * 100) then
        skip("chance",source);return
    end
    if not take_budget(settings) then skip("budget",source);return end
    attempts[victim] = true -- reserve before engine call, reentrancy-safe
    local ok, spawned = pcall(inner.gib,inner,zone,direction,gib_profile,nil,nil,critical)
    -- The vanilla death pipeline may already have gibbed center_mass. For a
    -- direct physical kill, try at most ONE other compatible native hit zone.
    -- Native can_gib/disallowed/already-gibbed checks remain authoritative.
    if ok and not spawned and source.kind == "direct" and
        (source.category == "melee" or source.category == "ranged") and
        settings.gore_style_v217 ~= "classic" then
        local alternate = weak == true and "head" or "upper_left_arm"
        local template = type(inner._template)=="table" and inner._template or nil
        local already = type(inner._gibs)=="table" and inner._gibs[alternate]
        local prevented = type(inner._prevented_gibs)=="table" and inner._prevented_gibs[alternate]
        if template and template[alternate] and not already and not prevented then
            local checked_alt, allowed_alt = pcall(visual.can_gib, visual, alternate)
            if checked_alt and allowed_alt == true then
                local ok_alt, spawned_alt = pcall(inner.gib, inner, alternate, direction,
                    gib_profile, GibbingSettings.gibbing_types and
                    GibbingSettings.gibbing_types.default or nil, nil, critical)
                add("alternate_gib_attempts")
                if ok_alt then spawned = spawned_alt
                else warning("alternate_gib_exception", spawned_alt) end
            end
        end
    end
    if not ok then warning("gib_exception",spawned)
    elseif spawned then gibbed_victims[victim] = true; add("gibs_created")
    else add("gibs_not_spawned") end
    if settings.log_mode=="verbose" and logs_in_window<6 then
        logs_in_window = logs_in_window + 1
        safe_log("event=kill profile=%s family=%s attack=%s type=%s crit=%s weakspot=%s effect=%s",
            tostring(profile.name),source.family,source.variant,source.kind,
            tostring(critical==true),tostring(weak==true),tostring(spawned==true))
    end
    if ok and spawned then spawn_fx(victim,position,values,settings,source.family) end
end
local function modify_ragdoll(unit,attacker,profile,attack_type,zone,critical)
    local settings = read_settings()
    if not settings.enable_on_ragdoll_hits or settings.gore_enabled_v215==false then return profile,zone end
    if not valid_unit(unit) or not is_valid_target(unit) then return profile,zone end
    local source = resolve_event(profile,attack_type,attacker,settings)
    if not source then return profile,zone end
    load_family_settings(settings,source.family)
    local values = Policy.select(settings,source,critical==true,false,Balance[source.family])
    if not values then return profile,zone end
    if not allowed_by_game() then return profile,zone end
    local modified,new_zone = Policy.modified_profile(profile,zone,values,critical==true,
        GibbingSettings.gibbing_types or {},HitZone.hit_zone_names or {})
    if not modified then return profile,zone end
    add("ragdoll_modified")
    return modified,new_zone
end

local function observe_kill(profile,victim,attacker,direction,position,weak,damage,result,attack_type,critical,owner)
    if result~="died" then return end
    -- The cosmetic catalog is finer than the Core damage categories. Resolve
    -- a kill once for both gibbing and blood, using the broker's native owner.
    local source, reason = Policy.resolve(profile,attack_type,Sources)
    owner = owner or local_player_unit()
    local ok,err = pcall(handle_kill,profile,victim,attacker,direction,position,
        weak,damage,result,critical,source,reason,owner)
    if not ok then warning("kill_callback",err) end
    -- Cosmetic blood is independent from the exact gib-family catalog: it
    -- improves visibility of real local kills when 1.13.x introduces new IDs.
    local blood_ok, blood_err = pcall(spawn_blood_on_confirmed_kill,
        profile, victim, attacker, position, attack_type, damage, result, weak, critical, source, owner)
    if not blood_ok then warning("blood_callback",blood_err) end
end

local subscribed_bridge
local function shared_kill(report)
    if report.result=="died" and mod:is_enabled() then
        observe_kill(report.profile_ref,report.victim,report.attacker,report.direction,report.position,
            report.weakspot,report.damage,report.result,report.attack_type,report.critical,report.owner)
    end
end
local function disconnect_shared()
    if subscribed_bridge then
        subscribed_bridge:subscribe("SmartGore",nil)
    end
    subscribed_bridge = nil
end
local function connect_shared()
    local core = get_mod("SmartCombatCore")
    local bridge = core and core.smart_damage44
    if bridge ~= subscribed_bridge then
        disconnect_shared()
        if bridge and bridge.subscribe and bridge:subscribe("SmartGore",shared_kill) then
            subscribed_bridge = bridge
        end
    end
    return subscribed_bridge
end
mod.on_all_mods_loaded = connect_shared
mod.on_enabled = connect_shared
mod.on_disabled = disconnect_shared
mod.on_unload = disconnect_shared
connect_shared()

-- Keep standalone behavior when Core is missing, disabled or its hook is
-- still pending. The Core-owned path handles every kill while it owns reports.
mod:hook_safe("AttackReportManager","add_attack_result",function(
    self,profile,victim,attacker,direction,position,weak,damage,result,attack_type,eff,critical
)
    if result~="died" then return end
    local bridge = connect_shared()
    if bridge and bridge.owns_reports and bridge:owns_reports() then return end
    local ok,err=pcall(observe_kill,profile,victim,attacker,direction,position,
        weak,damage,result,attack_type,critical)
    if not ok then warning("kill_callback",err) end
end)

if MinionDeath and type(MinionDeath.attack_ragdoll)=="function" then
mod:hook(MinionDeath,"attack_ragdoll",function(
    original,unit,direction,profile,damage_type,zone,position,attacker,hit_actor,herding,critical
)
    local ok,new_profile,new_zone = pcall(modify_ragdoll,unit,attacker,profile,nil,zone,critical)
    if not ok then
        warning("ragdoll_callback",new_profile)
        new_profile,new_zone = profile,zone
    end
    -- One and only one original native call; always forwards original critical.
    return original(unit,direction,new_profile,damage_type,new_zone,position,
        attacker,hit_actor,herding,critical)
end)
end

local function reset()
    attempts = setmetatable({}, {__mode="k"})
    blood_attempts = setmetatable({}, {__mode="k"})
    gibbed_victims = setmetatable({}, {__mode="k"})
    counters,skipped,warnings,unknown_profiles={},{},{},{}
    elapsed,summary_elapsed,window_start,effects_in_window=0,0,0,0
    effects_in_frame,logs_in_window,blood_in_window=0,0,0
end
mod.on_setting_changed = function() config=nil end
mod.on_game_state_changed = function(status,state)
    if status=="enter" and (state=="StateLoading" or state=="StateGameplay") then reset() end
end
mod.update = function(dt)
    if type(dt)~="number" or dt<=0 then return end
    elapsed = elapsed + math.min(dt,1)
    summary_elapsed = summary_elapsed + math.min(dt,1)
    effects_in_frame = 0
    refresh_window()
    if summary_elapsed<60 then return end
    summary_elapsed = summary_elapsed - 60
    local settings = read_settings()
    if settings.log_mode~="off" and (counters.kills_seen or 0)>0 then
        safe_log("event=summary kills=%d attempted=%d gibbed=%d failed=%d fx=%d sfx=%d skipped=%d native_ragdoll=%d errors=%d blood=%d blood_budget=%d alt_gib=%d blood_eligible=%d blood_roll_skipped=%d",
            counters.kills_seen or 0,(counters.gibs_created or 0)+(counters.gibs_not_spawned or 0),
            counters.gibs_created or 0,counters.gibs_not_spawned or 0,
            counters.fx_created or 0,counters.sfx_created or 0,counters.skipped or 0,
            counters.ragdoll_modified or 0,counters.error or 0,
            counters.blood_created or 0,counters.blood_budget_denied or 0,
            counters.alternate_gib_attempts or 0,
            counters.blood_eligible or 0,counters.blood_roll_skipped or 0)
        local summary = {}
        for reason,count in pairs(skipped) do summary[#summary+1] = {reason=reason,count=count} end
        table.sort(summary,function(a,b)return a.count>b.count end)
        for index=1,math.min(#summary,4) do
            safe_log("event=skip_summary reason=%s count=%d",summary[index].reason,summary[index].count)
        end
        -- Source package 1.13.4 may not match a running 1.13.0 client.
        -- Report actual missing identifiers, never assign an invented gib type.
        local missing = {}
        for name,count in pairs(unknown_profiles) do
            missing[#missing+1] = {name=name,count=count}
        end
        table.sort(missing,function(a,b) return a.count>b.count end)
        for i=1,math.min(#missing,5) do
            safe_log("event=unknown_profile name=%s count=%d",missing[i].name,missing[i].count)
        end
    end
    counters,skipped,unknown_profiles={},{},{}
end
safe_log("event=loaded version=2.1.6 catalog=1.13.4 source=exact_profile_id style=cinematic blood_base=35 gib_ratio=50 blood_limit=4 blood_native=%s native_api=%s", tostring(native_blood_path ~= nil), tostring(death_ok and gib_ok and hit_ok and region_ok))
