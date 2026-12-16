-- Generated physical feature source; original execution order is in SmartCombatCore.
local parts = {}
-- Original SmartSupportV44Outer pieces 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
parts[1] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end

    Ammo = require("scripts/utilities/ammo")

    -- The position lookup manager replaces its registration map on lifecycle
    -- changes. Do not pin a mission's native ALIVE table across a reload.
    local globals52 = _G
    ALIVE = setmetatable({}, { __index = function(_, unit)
        local alive = rawget(globals52, "ALIVE")
        if alive then return alive[unit] end
        return unit and Unit.alive(unit)
    end })

    CFG = {
        -- Ammo Crate V4.4.20: a crate is a team resource, so every automatic deployment
        -- requires at least one other human teammate within 12 m.  NORMAL is no longer a
        -- percentage threshold: the owner must be down to one full magazine of TOTAL ammo
        -- (loaded + reserve) or less.  TEAM_NEED is allowed earlier, but only when the owner
        -- is already missing >=25%, at least two nearby humans are missing >=50%, and the
        -- nearby-team average deficit is >=45%.
        AMMO_DEPLOY_TEAM_SELF = 0.25,
        AMMO_DEPLOY_TEAM_AVG = 0.45,
        AMMO_DEPLOY_TEAM_HIGH_DEFICIT = 0.50,
        AMMO_DEPLOY_TEAM_HIGH_COUNT = 2,
        TEAM_RADIUS = 12.0,

        -- Do not burn a carried Ammo Crate beside an existing usable crate or a meaningful
        -- cluster of loose ammo.  NORMAL only needs enough nearby ammo to solve the owner's
        -- emergency; TEAM_NEED requires a larger loose-ammo cluster before it is vetoed.
        AMMO_ALT_RADIUS = 25.0,
        AMMO_ALT_EMERGENCY_RADIUS = 50.0,
        AMMO_ALT_SCAN_INTERVAL = 0.85,
        MED_EXISTING_RADIUS = 6.0,
        MED_TEAM_EFFECTIVE_RADIUS = 3.2,
        MED_FINAL_PREP_AVG = 0.20,
        AMMO_ALT_CRATE_RADIUS = 18.0,
        AMMO_ALT_NORMAL_SMALL = 2,
        AMMO_ALT_NORMAL_LARGE = 1,
        AMMO_ALT_TEAM_SMALL = 4,
        AMMO_ALT_TEAM_LARGE = 2,
        AMMO_ALT_TEAM_MIX_SMALL = 2,
        AMMO_ALT_TEAM_MIX_LARGE = 1,

        -- Medical crate heals green/recoverable HP only; corruption is deliberately excluded.
        MED_DEPLOY_SELF = 0.45,
        MED_DEPLOY_TEAM_SELF = 0.25,
        MED_DEPLOY_TEAM_AVG = 0.40,
        MED_DEPLOY_TEAM_CRITICAL_HP = 0.35,
        MED_DEPLOY_TEAM_CRITICAL_COUNT = 2,
        MEDICAE_RADIUS = 18.0,

        -- Start-only safety. Once a placement/injection edge is committed, normal game authority wins.
        CONSUMABLE_RETRY = 2.5,
        CONSUMABLE_WIELD_TIMEOUT = 1.10,
        CONSUMABLE_USE_TIMEOUT = 1.10,
        CRATE_USE_TIMEOUT = 1.80,
        AMMO_TEAM_GOOD_RADIUS = 8.0,
        CONSUMABLE_RETURN_TIMEOUT = 2.00,
        CONSUMABLE_EQUIP_SETTLE = 0.08,
        CONSUMABLE_ABORT_TTI = 0.75,
        CONSUMABLE_TOTAL_TIMEOUT = 5.0,

        -- V4.4.20 rare-stimm policy.  V4.4.19's value gates were so restrictive that valid
        -- Combat/Celerity/Concentration stimms could survive entire missions unused.  These
        -- values remain fight-value gates; the separate rare-stimm safety window still owns
        -- the actual injection start.
        COMBAT_STIMM_SEVERITY = 7.0,
        CELERITY_STIMM_SEVERITY = 6.0,
        CONCENTRATION_STIMM_SEVERITY = 7.0,
        RARE_STIMM_COOLDOWN = 20.0,
        OFFENSE_RECENT = 2.00,
        BOSS_MIN_REMAINING = 0.35,
        -- V4.5.2: a Power/Combat Stimm must not fire merely because a healthy boss exists
        -- somewhere within 30 m while the player is shooting something else. Boss-burn use
        -- requires very recent offense and the boss inside a generous forward engagement cone.
        COMBAT_STIMM_BOSS_OFFENSE_RECENT = 0.65,
        COMBAT_STIMM_BOSS_AIM_CONE_DEG = 28.0,
        RARE_STIMM_INPUT_QUIET = 0.20,
        RARE_STIMM_DAMAGE_GRACE = 0.30,
        RARE_STIMM_ABORT_TTI = 1.45,
        RARE_STIMM_CLEAR_RADIUS = 3.25,
        -- V4.5.4: the accepted self-use action name changed/varied in 1.13 on some
        -- transactions. Also accept authoritative disappearance of the pocket stimm.
        STIMM_INVENTORY_CONFIRM_GRACE = 0.05,

        -- Advanced Combat Doctrines grants reload speed throughout the stance and for 5 s
        -- after it ends.  Observe a confirmed active->inactive transition and opportunistically
        -- emit one normal reload edge while the post-stance bonus still exists.
        DOCTRINE_END_CONFIRM = 0.15,
        DOCTRINE_RELOAD_WINDOW = 4.50,
        DOCTRINE_RELOAD_MAX_CLIP_FRAC = 0.80,



        DEPLOY_PING_SCAN = 2.0,
        DEPLOY_PING_RADIUS = 6.0,

        -- Reload Sprint Guard resume. Raw sprint input is observed before the guard masks it.
        -- After a natural reload end, one normal sprint edge is re-created only while SHIFT is
        -- still physically held. Releasing SHIFT cancels the resume; sprint can never end reload.
        RELOAD_SPRINT_RAW_FRESH = 0.20,
        RELOAD_SPRINT_RESUME_WINDOW = 0.30,

        -- V4.4.16: never trust weapon_component.reload_state as a long-lived latch.
        -- The real weapon action is authoritative; this tiny grace only bridges action-phase frames.
        RELOAD_GUARD_ACTION_GRACE = 0.18,
        RELOAD_GUARD_INTENT_WINDOW = 0.30,
    }

    local terror84_module = mod:io_dofile("SmartSupport/scripts/mods/SmartSupport/SmartSupportTerror")
    local finale82_module = mod:io_dofile("SmartSupport/scripts/mods/SmartSupport/SmartSupportFinale")
    local resources82_module = mod:io_dofile("SmartSupport/scripts/mods/SmartSupport/SmartSupportResources")
    assert(type(terror84_module) == "table" and terror84_module.analyze, "SmartSupport terror84 unavailable")
    assert(type(finale82_module) == "table" and finale82_module.new, "SmartSupport finale82 unavailable")
    assert(type(resources82_module) == "table" and resources82_module.new, "SmartSupport resources82 unavailable")
    finale82 = finale82_module.new(terror84_module)
    resources82 = resources82_module.new()
    ammo_allocator82 = resources82_module.allocate

    function clamp(v, lo, hi)
        v = tonumber(v) or 0
        if v < lo then return lo end
        if v > hi then return hi end
        return v
    end

    function now()
        local tm = Managers.time
        return tm and tm:time("main") or 0
    end

    function local_player()
        local pm = Managers.player
        return pm and pm:local_player_safe(1) or nil
    end

    function local_unit()
        local p = local_player()
        local u = p and p.player_unit
        return u and ALIVE[u] and u or nil
    end

    function unit_pos(unit)
        if not unit or not ALIVE[unit] then return nil end
        local ok, p = pcall(Unit.world_position, unit, 1)
        return ok and p or nil
    end

    function distance(a, b)
        local pa, pb = unit_pos(a), unit_pos(b)
        if not pa or not pb then return math.huge end
        return Vector3.distance(pa, pb)
    end

    local function shared_api52()
        local core=type(get_mod)=='function' and get_mod('SmartCombatCore')
        return core and (not core.is_enabled or core:is_enabled()) and core.smart_api or false
    end
    local function forecast_distance50(a,b,api)
        if api==nil then api=shared_api52() end
        if api and api.forecast_distance then
            local d=api:forecast_distance(a,b)
            if type(d)=='number' then return d end
        end
        return distance(a,b)
    end

    function unit_data(unit)
        return unit and ScriptUnit.has_extension(unit, "unit_data_system") or nil
    end

    -- Never feed inventory.wielded_slot directly into read_component(). During forced
    -- control states Darktide 1.13 may publish a transient/non-component slot name.
    -- read_component() is strict and raises from PlayerUnitDataExtension when that field
    -- does not exist, which previously produced a SmartDefense input error every frame.
    function stable_weapon_component(ude, slot)
        if not ude or (slot ~= "slot_primary" and slot ~= "slot_secondary") then
            return nil
        end
        local ok, component = pcall(ude.read_component, ude, slot)
        return ok and component or nil
    end

    function inventory(unit)
        local ude = unit_data(unit)
        return ude and ude:read_component("inventory") or nil
    end

    function state_name(unit)
        local ude = unit_data(unit)
        local c = ude and ude:read_component("character_state") or nil
        return c and c.state_name or nil
    end

    function is_disabled(unit)
        local ude = unit_data(unit)
        local c = ude and ude:read_component("character_state") or nil
        if not c then return true end
        local s = tostring(c.state_name or "")
        return s == "dead" or s == "knocked_down" or s == "ledge_hanging" or s == "hogtied" or s == "grabbed"
            or s == "netted" or s == "pounced" or s == "mutant_charged"
    end

    function item_name_is(value, needle)
        if value == nil then return false end
        local s = tostring(value)
        return s == needle or s:find(needle, 1, true) ~= nil
    end

    function large_item_kind(inv)
        local value = inv and inv.slot_pocketable
        if item_name_is(value, "ammo_cache_pocketable") then return "ammo", value end
        if item_name_is(value, "medical_crate_pocketable") then return "medical", value end
        return nil, value
    end

    function small_item_kind(inv)
        local value = inv and inv.slot_pocketable_small
        if item_name_is(value, "syringe_power_boost_pocketable") then return "combat", value end
        if item_name_is(value, "syringe_speed_boost_pocketable") then return "celerity", value end
        if item_name_is(value, "syringe_ability_boost_pocketable") then return "concentration", value end
        if item_name_is(value, "syringe_corruption_pocketable") then return "med", value end
        if item_name_is(value, "syringe_broker_pocketable") then return "broker", value end
        return nil, value
    end

    function players52(api)
        if api==nil then api=shared_api52() end
        if api and api.forecast_players52 then return api:forecast_players52() end
        local pm=Managers and Managers.player
        return pm and pm.players and pm:players() or nil
    end
    function ammo_state(unit,api)
        if api==nil then api=shared_api52() end
        if api and api.forecast_ammo52 then return api:forecast_ammo52(unit,false) end
        if not unit or not ALIVE[unit] or (HEALTH_ALIVE and not HEALTH_ALIVE[unit]) then return nil end
        local ude = unit_data(unit)
        local visual = ScriptUnit.has_extension(unit, "visual_loadout_system")
        if not ude or not visual then return nil end
        local function valid(v) return type(v)=='number' and v>=0 and v<math.huge end
        for i=1,2 do
            local slot=i==1 and 'slot_primary' or 'slot_secondary'
            -- Match the canonical reader: an explicit non-ammunition HUD
            -- template is never a candidate, even if a stale component exists.
            local template,template_ok
            if type(visual.weapon_template_from_slot)=='function' then
                template_ok,template=pcall(visual.weapon_template_from_slot,visual,slot)
            else template_ok=true end
            local hud=type(template)=='table' and template.hud_configuration
            local comp=template_ok and not (type(hud)=='table' and hud.uses_ammunition==false)
                and stable_weapon_component(ude,slot) or nil
            if comp then
                local ok_mr,mr=pcall(Ammo.max_ammo_in_reserve,comp)
                if ok_mr and valid(mr) and mr>0 then
                    local ok_r,r=pcall(Ammo.current_ammo_in_reserve,comp)
                    local ok_c,c=pcall(Ammo.current_ammo_in_clips,comp)
                    local ok_mc,mc=pcall(Ammo.max_ammo_in_clips,comp)
                    if ok_r and ok_c and ok_mc and valid(r) and valid(c) and valid(mc) then
                        local total,maximum=r+c,mr+mc
                        if valid(total) and valid(maximum) and maximum>0 and total>=r and total>=c and maximum>=mr and maximum>=mc then
                            return {id=unit,slot=slot,current=total,max=maximum,missing=clamp(1-total/maximum,0,1),
                                reserve=r,max_reserve=mr,clip=c,max_clip=mc,state='KNOWN'}
                        end
                    end
                end
            end
        end
        return nil
    end

    function health_state(unit,api)
        local ok_h,hp,ok_m,max_hp,ok_p,permanent
        if api==nil then api=shared_api52() end
        if api and api.forecast_health then
            hp,max_hp,permanent=api:forecast_health(unit)
            ok_h,ok_m,ok_p=hp~=nil,max_hp~=nil,permanent~=nil
        elseif api and api.forecast_native then
            hp=api:forecast_native(unit,'health_system','current_health');ok_h=hp~=nil
            max_hp=api:forecast_native(unit,'health_system','max_health');ok_m=max_hp~=nil
            permanent=api:forecast_native(unit,'health_system','permanent_damage_taken');ok_p=permanent~=nil
        else
            local he = unit and ScriptUnit.has_extension(unit, "health_system") or nil
            if not he then return nil end
            ok_h,hp=pcall(he.current_health,he);ok_m,max_hp=pcall(he.max_health,he);ok_p,permanent=pcall(he.permanent_damage_taken,he)
        end
        local function valid(v) return type(v)=='number' and v==v and v>=0 and v<math.huge end
        if not ok_h or not ok_m or not ok_p or not valid(hp) or not valid(max_hp)
            or not valid(permanent) or max_hp<=0 or hp>max_hp or permanent>max_hp then return nil end
        permanent = clamp(permanent, 0, max_hp)
        local green_cap = math.max(0, max_hp - permanent)
        local healable_missing = math.max(0, green_cap - hp)
        return {
            hp = hp,
            max_hp = max_hp,
            permanent = permanent,
            hp_fraction = clamp(hp / max_hp, 0, 1),
            healable_missing = healable_missing,
            healable_missing_fraction = clamp(healable_missing / max_hp, 0, 1),
            corruption_fraction = clamp(permanent / max_hp, 0, 1),
            green_cap_fraction = clamp(green_cap / max_hp, 0, 1),
        }
    end

    function human_teammates_near(center_unit, radius, include_self,api)
        local out = {}
        if api==nil then api=shared_api52() end
        local players = players52(api)
        if not players then return out end
        -- Self identity is not used at all when the caller includes self.
        local lp
        if not include_self then lp=local_player() end
        local human_reader = api and api.forecast_player_human
        for _, p in pairs(players) do
            local u = p and p.player_unit
            if u and (include_self or p ~= lp) then
                local human, handled
                if human_reader then human, handled = human_reader(api,p) end
                if not handled and p.is_human_controlled then
                    local ok_h, v = pcall(p.is_human_controlled, p)
                    human = ok_h and v == true
                end
                if human == true and ALIVE[u] and not is_disabled(u) then
                    local d=center_unit==u and 0 or forecast_distance50(center_unit,u,api)
                    if d<=radius then
                        out[#out + 1] = { player = p, unit = u, distance53=d }
                    end
                end
            end
        end
        return out
    end

    function team_ammo_context(unit)
        local api=shared_api52()
        local own = ammo_state(unit,api)
        if not own then return nil end
        local members = human_teammates_near(unit, CFG.TEAM_RADIUS, true,api)
        local states = {}
        local sum, n, high_deficit, nearby_other, nearby_good_other = 0, 0, 0, 0, 0
        local critical_other = 0
        for i = 1, #members do
            local member_unit = members[i].unit
            local a = member_unit==unit and own or ammo_state(member_unit,api)
            if a then
                states[#states + 1] = a
                sum = sum + a.missing
                n = n + 1
                if a.missing >= CFG.AMMO_DEPLOY_TEAM_HIGH_DEFICIT then high_deficit = high_deficit + 1 end
                if member_unit ~= unit then
                    nearby_other = nearby_other + 1
                    local d = members[i].distance53 or forecast_distance50(unit,member_unit,api)
                    if d <= CFG.AMMO_TEAM_GOOD_RADIUS then nearby_good_other = nearby_good_other + 1 end
                    if a.max_clip > 0 and a.current <= a.max_clip then critical_other = critical_other + 1 end
                end
            end
        end
        return {
            own=own, members=states, count=n, nearby_other=nearby_other,
            nearby_good_other=nearby_good_other, critical_other=critical_other,
            average=n>0 and (sum/n) or own.missing,
            high_deficit=high_deficit,
        }
    end

    function has_med_stimm(unit)
        local inv = inventory(unit)
        return small_item_kind(inv) == "med"
    end

    function improved_med_crate_available()
        -- Native BuffExtension:has_keyword expects BuffSettings.keywords enum value,
        -- not the string name. Resolve lazily and cache in the existing shared env.
        if not BuffSettingsSupport82 then
            local ok, settings = pcall(require, "scripts/settings/buff/buff_settings")
            if ok and type(settings)=="table" then BuffSettingsSupport82 = settings end
        end
        local keyword = BuffSettingsSupport82 and BuffSettingsSupport82.keywords
            and BuffSettingsSupport82.keywords.improved_medical_crate
        if not keyword then return false end
        local players = players52()
        if not players then return false end
        for _, p in pairs(players) do
            local u = p and p.player_unit
            if u and ALIVE[u] then
                local buff = ScriptUnit.has_extension(u,"buff_system")
                if buff and type(buff.has_keyword)=="function" then
                    local ok,has = pcall(buff.has_keyword,buff,keyword)
                    if ok and has == true then return true end
                end
            end
        end
        return false
    end

    function hive_field_active(unit)
        local buff = unit and ScriptUnit.has_extension(unit,"buff_system")
        if not buff or type(buff.has_buff_using_buff_template) ~= "function" then return false end
        local ok,value=pcall(buff.has_buff_using_buff_template,buff,"broker_stimm_field_corruption_buff")
        return ok and value == true
    end

    function team_health_context(unit)
        local api=shared_api52()
        local own = health_state(unit,api)
        if not own then return nil end
        local members = human_teammates_near(unit, CFG.TEAM_RADIUS, true,api)
        local sum,n,critical,nearby_other,nearby_good_other = 0,0,0,0,0
        local healable_players,stimms_covering,corruption,total_healable,hive_protected = 0,0,0,0,0
        for i=1,#members do
            local member_unit=members[i].unit
            local h=member_unit==unit and own or health_state(member_unit,api)
            if h then
                n=n+1
                sum=sum+h.healable_missing_fraction
                corruption=corruption+h.corruption_fraction
                if hive_field_active(member_unit) then hive_protected=hive_protected+1 end
                total_healable=total_healable+h.healable_missing
                if member_unit~=unit then
                    nearby_other=nearby_other+1
                    if (members[i].distance53 or forecast_distance50(unit,member_unit,api))<=CFG.MED_TEAM_EFFECTIVE_RADIUS then
                        nearby_good_other=nearby_good_other+1
                    end
                end
                if h.healable_missing_fraction>=0.15 then
                    healable_players=healable_players+1
                    if has_med_stimm(member_unit) then stimms_covering=stimms_covering+1 end
                end
                if h.hp_fraction<=CFG.MED_DEPLOY_TEAM_CRITICAL_HP and h.healable_missing>0 then
                    critical=critical+1
                end
            end
        end
        return {
            own=own, count=n, nearby_other=nearby_other,
            nearby_good_other=nearby_good_other,
            average_healable_missing=n>0 and sum/n or own.healable_missing_fraction,
            average_corruption=n>0 and corruption/n or own.corruption_fraction,
            critical=critical, healable_players=healable_players,
            stimms_covering=stimms_covering, total_healable=total_healable,
            improved=improved_med_crate_available(),
            hive_field_active=hive_protected>0, hive_field_players=hive_protected,
        }
    end

    function interactee_map()
        local ext = Managers.state and Managers.state.extension
        local system = ext and ext:system("interactee_system") or nil
        return system and rawget(system, "_unit_to_extension_map") or nil
    end

    function deployed_ammo_charges(unit)
        local gs_manager = Managers.state and Managers.state.game_session
        local spawner = Managers.state and Managers.state.unit_spawner
        local game_session = gs_manager and gs_manager:game_session()
        if not game_session or not spawner or not unit or not ALIVE[unit] then return nil end
        local ok_id, game_object_id = pcall(spawner.game_object_id, spawner, unit)
        if not ok_id or not game_object_id then return nil end
        local ok_charges, charges = pcall(GameSession.game_object_field, game_session, game_object_id, "charges")
        if not ok_charges or type(charges) ~= "number" then return nil end
        return charges
    end

    function nearby_ammo_alternatives(unit, radius, t)
        local out = {small=0, large=0, crate=false, crate_charges=0,
            pickups={}, pending=0, checked=0}
        local map = interactee_map()
        if not map then return out end
        resources82:tick(t)
        local candidates = {}
        for target in pairs(map) do
            if target and ALIVE[target] and Unit.has_data(target,"pickup_type") then
                local ptype=Unit.get_data(target,"pickup_type")
                if ptype=="small_clip" or ptype=="large_clip" or ptype=="ammo_cache_deployable" then
                    local d=distance(unit,target)
                    local allowed=ptype=="ammo_cache_deployable" and CFG.AMMO_ALT_CRATE_RADIUS or radius
                    if d<=allowed then candidates[#candidates+1]={unit=target,kind=ptype,d=d} end
                end
            end
        end
        table.sort(candidates,function(a,b) return a.d<b.d end)
        local limit=math.min(#candidates,resources82_module.MAX_PICKUPS)
        for i=1,limit do
            local row=candidates[i]
            local reachable=resources82:reachable(unit,row.unit,radius,t)
            if reachable==nil then
                out.pending=out.pending+1
            elseif reachable then
                out.checked=out.checked+1
                if row.kind=="small_clip" then
                    out.small=out.small+1
                    out.pickups[#out.pickups+1]="small_clip"
                elseif row.kind=="large_clip" then
                    out.large=out.large+1
                    out.pickups[#out.pickups+1]="large_clip"
                else
                    local charges=deployed_ammo_charges(row.unit)
                    if charges and charges>0 then
                        out.crate=true
                        out.crate_charges=math.max(out.crate_charges,charges)
                    end
                end
            end
        end
        return out
    end

    function loose_ammo_blocks_deploy(alt, context, pressure)
        if not alt or not context or not context.members then return false,nil end
        local simulation=ammo_allocator82(context.members,alt.pickups,pressure)
        -- An existing crate is a veto only when its confirmed remaining charges
        -- can serve every person still in critical need.
        if alt.crate and alt.crate_charges>=math.max(1,simulation.critical) then
            return true,simulation
        end
        return simulation.enough,simulation
    end

    -- The deployed medical crate is a distinct network unit template, not an
    -- ordinary pickup. Hive Scum broker-stimm field uses the SAME generic
    -- smart-tag target type and deployable_type, but is NOT a healing crate.
    -- Compare actual native unit-template identity on both host and client.
    function native_medical_crate(unit)
        if not unit or not ALIVE[unit] then return false end
        local spawner=Managers.state and Managers.state.unit_spawner
        local ok,matching=pcall(function()
            local map=spawner and spawner._unit_template_by_unit
            local templates=spawner and spawner._unit_templates
            local actual=map and map[unit]
            local regular=templates and templates.medical_crate_deployable
            local broker=templates and templates.broker_stimm_field_crate_deployable
            if actual and broker and actual==broker then return false end
            return actual~=nil and regular~=nil and actual==regular
        end)
        if ok and matching then return true end
        -- The rare alternate pickup representation has an unambiguous name.
        return Unit.has_data(unit,"pickup_type")
            and Unit.get_data(unit,"pickup_type")=="medical_crate_deployable"
    end

    function available_med_crate_near(unit, t)
        local map=interactee_map()
        if not map then return false end
        local ppos=unit_pos(unit)
        local pending=false
        for target in pairs(map) do
            if native_medical_crate(target)
                and distance(unit,target)<=CFG.MED_EXISTING_RADIUS then
                local reachable=resources82:reachable(unit,target,CFG.MED_EXISTING_RADIUS,t)
                if reachable==true then return true end
                if reachable==nil then pending=true end
            end
        end
        if pending then return nil end
        return false
    end

    function active_medicae_near(unit)
        local map = interactee_map()
        if not map then return false end
        local pending=false
        for target, ie in pairs(map) do
            if target and ALIVE[target] and distance(unit, target) <= CFG.MEDICAE_RADIUS then
                local interaction_type
                if ie and ie.interaction_type then
                    local ok_t, v = pcall(ie.interaction_type, ie)
                    interaction_type = ok_t and v or nil
                end
                local hs = ScriptUnit.has_extension(target, "health_station_system")
                if not hs and ScriptUnit.fetch_component_extension then
                    local ok_h, ext_h = pcall(ScriptUnit.fetch_component_extension, target, "health_station_system")
                    hs = ok_h and ext_h or nil
                end
                if interaction_type == "health_station" or hs then
                    -- Fail open. Presence alone is not enough: only a station with positively
                    -- confirmed charge suppresses a crate. An unknown/empty station never vetoes.
                    local charge
                    if hs then
                        charge = tonumber(rawget(hs, "_charge_amount"))
                        if charge == nil and hs.charge_amount then
                            local ok_c, v = pcall(hs.charge_amount, hs)
                            charge = ok_c and tonumber(v) or nil
                        end
                    end
                    if charge and charge > 0 then
                        local reachable=resources82:reachable(unit,target,CFG.MEDICAE_RADIUS,now())
                        if reachable==true then return true,target,charge end
                        if reachable==nil then pending=true end
                    end
                end
            end
        end
        if pending then return nil end
        return false
    end

    function smart_tag(unit)
        if not unit or not ALIVE[unit] then return false end
        local player_unit = local_unit()
        if not player_unit then return false end
        local ext = Managers.state and Managers.state.extension
        local system = ext and ext:system("smart_tag_system") or nil
        if not system or not system.set_contextual_unit_tag then return false end
        local compat=get_mod("DT13Compat")
        if not compat or not compat.smarttag_context_admit35
            or not compat.smarttag_context_admit35(player_unit,unit,system,false) then return false end
        local ok, result = pcall(system.set_contextual_unit_tag, system, player_unit, unit, false)
        return ok and result ~= false
    end

    function current_weapon_state(unit)
        local ude = unit_data(unit)
        if not ude then return nil end
        local inv = ude:read_component("inventory")
        local slot = inv and inv.wielded_slot
        local comp = stable_weapon_component(ude, slot)
        local action = ude:read_component("weapon_action")
        local weapon_ext = ScriptUnit.has_extension(unit, "weapon_system")
        local template = weapon_ext and weapon_ext:weapon_template() or nil
        local clip, max_clip, reserve = 0, 0, 0
        if comp then
            local ok, v = pcall(Ammo.current_ammo_in_clips, comp); if ok then clip = tonumber(v) or 0 end
            ok, v = pcall(Ammo.max_ammo_in_clips, comp); if ok then max_clip = tonumber(v) or 0 end
            ok, v = pcall(Ammo.current_ammo_in_reserve, comp); if ok then reserve = tonumber(v) or 0 end
        end
        return {
            slot = slot,
            melee = slot == "slot_primary",
            ranged = slot == "slot_secondary",
            component = comp,
            template = template,
            clip = clip,
            max_clip = max_clip,
            reserve = reserve,
            reloading = slot == "slot_secondary" and mod.smart_api
                and mod.smart_api:reload_protection19(unit) == true or false,
            action_name = action and action.current_action_name or nil,
        }
    end

    DOCTRINE_ACTIVE_BUFFS = {
        "cryptic_precision_stance",
        "cryptic_precision_stance_one_charge",
        "cryptic_precision_stance_two_charge",
        "cryptic_precision_stance_two_charges",
        "cryptic_precision_stance_three_charge",
        "cryptic_precision_stance_three_charges",
    }

    function doctrine_active(unit)
        if not unit or not ALIVE[unit] then return false end
        local ae = ScriptUnit.has_extension(unit, "ability_system")
        if not ae then return false end
        local ok_n, name = pcall(ae.equipped_ability_name, ae, "combat_ability")
        if not ok_n or tostring(name or ""):lower() ~= "cryptic_precision_stance" then return false end
        local be = ScriptUnit.has_extension(unit, "buff_system")
        if not be or not be.has_buff_using_buff_template then return false end
        for i = 1, #DOCTRINE_ACTIVE_BUFFS do
            local ok_b, active = pcall(be.has_buff_using_buff_template, be, DOCTRINE_ACTIVE_BUFFS[i])
            if ok_b and active then return true end
        end
        return false
    end

end

-- Original SmartSupportV44Outer pieces 36,37,38,39,40,41
parts[3] = function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function percentile(list, p)
        if type(list) ~= "table" or #list == 0 then return nil end
        local copy = {}
        for i = 1, #list do
            local v = tonumber(list[i])
            if v and v > 0 and v < 120 then copy[#copy + 1] = v end
        end
        if #copy == 0 then return nil end
        table.sort(copy)
        local idx = math.max(1, math.min(#copy, math.ceil(#copy * p)))
        return copy[idx]
    end

    function append_bounded(list, value, limit)
        list[#list + 1] = value
        while #list > limit do table.remove(list, 1) end
    end

    function breed_info(unit)
        local ude = unit_data(unit)
        local breed = ude and ude:breed() or nil
        return breed, breed and breed.name or nil, breed and breed.tags or {}
    end

    -- HOTFIX12: a dormant Daemonhost is not an offensive/boss-burn opportunity,
    -- even though the native breed carries tags.monster. The Arch variant is
    -- recognized by the same native witch tag and strict active-state policy.
    function offensive_boss_target(unit, tags)
        if type(tags) ~= "table" then return false, false end
        if tags.witch then
            local core = get_mod("SmartCombatCore")
            local policy = core and core.daemonhost_policy
            local active = policy and policy.attackable(unit) == true or false
            return active, active
        end
        return tags.monster == true or tags.captain == true
            or tags.cultist_captain == true, false
    end

    function combat_severity(mod, unit)
        local side_sys = Managers.state and Managers.state.extension and Managers.state.extension:system("side_system")
        local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
        local enemies = side and side:relation_units("enemy") or nil
        local ppos = unit_pos(unit)
        if not enemies or not ppos then return { score = 0, horde = 0, elite = 0, special = 0, boss = 0, heavy = 0, melee_close = 0 } end

        local out = { score = 0, horde = 0, elite = 0, special = 0,
            boss = 0, active_daemonhost = 0, heavy = 0, melee_close = 0 }
        for i = 1, #enemies do
            local e = enemies[i]
            if e and ALIVE[e] then
                local ep = unit_pos(e)
                if ep then
                    local d = Vector3.distance(ppos, ep)
                    if d <= 30 then
                        local _, name, tags = breed_info(e)
                        tags = tags or {}
                        local boss, active_host = offensive_boss_target(e, tags)
                        local heavy = name == "chaos_ogryn_executor" or name == "chaos_ogryn_bulwark" or name == "chaos_ogryn_gunner"
                        if boss then
                            out.boss = out.boss + 1
                            if active_host then out.active_daemonhost=out.active_daemonhost+1 end
                            out.score = out.score + (active_host and 13.0 or 7.0)
                        elseif tags.special then
                            out.special = out.special + 1
                            out.score = out.score + 1.75
                        elseif tags.elite then
                            out.elite = out.elite + 1
                            out.score = out.score + (heavy and 2.5 or 1.5)
                            if heavy then out.heavy = out.heavy + 1 end
                        elseif d <= 15 then
                            out.horde = out.horde + 1
                        end
                        if d <= 7.5 and not tags.ranged then out.melee_close = out.melee_close + 1 end
                    end
                end
            end
        end
        if out.horde >= 20 then out.score = out.score + 3.0
        elseif out.horde >= 12 then out.score = out.score + 2.0 end

        -- A disabled nearby human makes a genuinely heavy fight more valuable, but never creates
        -- a stimm-worthy fight by itself.
        local players = players52()
        if players then
            for _, p in pairs(players) do
                local u = p and p.player_unit
                if u and u ~= unit and ALIVE[u] and distance(unit, u) <= 20 and is_disabled(u) then
                    out.score = out.score + 2.0
                    break
                end
            end
        end
        return out
    end

    function boss_has_value(unit)
        local side_sys = Managers.state and Managers.state.extension and Managers.state.extension:system("side_system")
        local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
        local enemies = side and side:relation_units("enemy") or nil
        local ppos = unit_pos(unit)
        if not enemies or not ppos then return false end
        for i = 1, #enemies do
            local e = enemies[i]
            if e and ALIVE[e] then
                local _, _, tags = breed_info(e)
                if offensive_boss_target(e, tags) then
                    local ep = unit_pos(e)
                    if ep and Vector3.distance(ppos, ep) <= 30 then
                        local he = ScriptUnit.has_extension(e, "health_system")
                        local frac = nil
                        if he and he.current_health_percent then
                            local ok, v = pcall(he.current_health_percent, he)
                            frac = ok and tonumber(v) or nil
                        end
                        if frac == nil or frac >= CFG.BOSS_MIN_REMAINING then return true end
                    end
                end
            end
        end
        return false
    end

    function boss_in_active_burn_window(unit)
        local player = local_player()
        local cm = Managers.state and Managers.state.camera
        local vp = player and player.viewport_name
        if not player or not cm or not vp then return false end
        local ok_p, camera_pos = pcall(cm.camera_position, cm, vp)
        local ok_r, camera_rot = pcall(cm.camera_rotation, cm, vp)
        if not ok_p or not ok_r or not camera_pos or not camera_rot then return false end
        local camera_fwd = Quaternion.forward(camera_rot)
        if not camera_fwd then return false end

        local side_sys = Managers.state and Managers.state.extension and Managers.state.extension:system("side_system")
        local side = side_sys and side_sys:get_side_from_name(side_sys:get_default_player_side_name())
        local enemies = side and side:relation_units("enemy") or nil
        if not enemies then return false end
        local cos_gate = math.cos(math.rad(CFG.COMBAT_STIMM_BOSS_AIM_CONE_DEG))
        for i = 1, #enemies do
            local enemy = enemies[i]
            if enemy and ALIVE[enemy] then
                local _, _, tags = breed_info(enemy)
                if offensive_boss_target(enemy, tags) then
                    local ep = unit_pos(enemy)
                    if ep then
                        local delta = ep - camera_pos
                        local dist = Vector3.length(delta)
                        if dist > 0.05 and dist <= 30 then
                            local he = ScriptUnit.has_extension(enemy, "health_system")
                            local frac = nil
                            if he and he.current_health_percent then
                                local ok_h, value = pcall(he.current_health_percent, he)
                                frac = ok_h and tonumber(value) or nil
                            end
                            if (frac == nil or frac >= CFG.BOSS_MIN_REMAINING)
                                and Vector3.dot(camera_fwd, delta / dist) >= cos_gate then
                                return true
                            end
                        end
                    end
                end
            end
        end
        return false
    end

end

return parts
