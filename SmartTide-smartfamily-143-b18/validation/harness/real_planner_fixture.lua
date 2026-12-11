-- Engine boundaries for the inherited 141 native parser / ActionHandler harness.
-- The same inputs are used for both builds. Health and damage are fixture data.
return function(e, native_require, registry, loadmod)
    local native_config = setmetatable({require=native_require}, {__index=e.s})
    local config_requires = {
        'scripts/utilities/nav_queries', 'scripts/utilities/attack/block',
        'scripts/settings/damage/attack_settings', 'scripts/utilities/attack/damage_calculation',
        'scripts/utilities/attack/damage_profile', 'scripts/utilities/attack/armor',
        'scripts/utilities/fixed_frame', 'scripts/utilities/health',
        'scripts/utilities/attack/player_unit_status', 'scripts/utilities/minion_state',
    }
    for _,path in ipairs(config_requires) do registry[path]=registry[path] or {} end
    registry['scripts/utilities/action/action']=native_require('scripts/utilities/action/action')
    local audit=_G.SF143_HARNESS
    if audit then
        local A=registry['scripts/utilities/action/action']
        for _,name in ipairs({'num_damage_templates','damage_template','power_level'}) do audit.wrap(A,name,'Action') end
    end
    local get_feature=get_mod
    get_mod=function(name)
        if name=='SmartCombatCore' then return e.mod end
        if name=='SmartDefense' then return get_feature('SmartMelee') end
        return get_feature(name)
    end
    loadmod('SmartCombatCore','SmartCombatThreatConfig_01')(native_config)
    for k,v in pairs(e.s.CFG) do native_config.CFG[k]=v end
    e.s.CFG=native_config.CFG
    e.s.PI=native_config.PI
    math.round=function(n)return math.floor(n+.5)end
    local config2=setmetatable({}, {__index=e.s})
    loadmod('SmartCombatCore','SmartCombatThreatConfig_02')(config2)
    local hp, distance, powered_factor, heavy_factor = 350, 1.15, 1.35, 1
    -- Identify Heavy destinations from the equipped native chain graph; the
    -- factor is a controlled damage-estimator sample, not a game stat change.
    local heavy_actions={}
    for _,action in pairs(e.ws.template.actions) do
        for key,entries in pairs(action.allowed_chain_actions or {}) do
            if key=='heavy_attack' or key=='heavy_attack_special' then
                local list=entries.action_name and {entries} or entries
                for _,entry in ipairs(list) do
                    if entry.action_name and e.ws.template.actions[entry.action_name] then heavy_actions[e.ws.template.actions[entry.action_name]]=true end
                end
            end
        end
    end
    local breed={name='fixture_horde',hit_zone_weakspot_types={head='weakspot'},tags={}}
    e.s._breed=function(unit) if unit==e.target then return breed end end
    e.s._unit_data=function(unit) return ScriptUnit.has_extension(unit,'unit_data_system') end
    e.mod._sd_enemy_cluster_count=function() return 1 end
    e.s._local_player_ctx_raw=function() return e.ctx end
    e.s._camera=function() return e.s._unit_position(e.unit),{x=1,y=0,z=0} end
    local pos_mt={__sub=function(a,b) return {x=a.x-b.x,y=a.y-b.y,z=a.z-b.z} end}
    e.s._unit_position=function(unit) return setmetatable({x=unit==e.target and distance or 0,y=0,z=0},pos_mt) end
    Vector3.dot=function(a,b) return a.x*b.x+a.y*b.y+a.z*b.z end
    Vector3.zero=function() return {x=0,y=0,z=0} end
    e.mod.warning=function()end
    if os.getenv("PLAN_TRACE") then e.mod.info=function(_,fmt,...) print(string.format(fmt,...)) end end
    e.mod.smart_time.now=function()return e.now end
    e.mod.smart_time.native_elapsed=function(_,ws)
        local start=ws.action_start_t
        if type(start)=='number' and start>=0 and start<=e.now then return e.now-start end
    end
    e.s._safe_normalize=function(v)
        local length=Vector3.length(v)
        if length>0 then return {x=v.x/length,y=v.y/length,z=v.z/length} end
    end
    loadmod('SmartCombatCore','SmartCombatThreatEvidence_01')(e.s)
    loadmod('SmartCombatCore','SmartCombatThreatEvidence_03')(e.s)
    e.mod.smart_api.solver_limits=function()end
    e.mod.smart_api.has_risk_planner=function()return false end
    e.mod.smart_api.learning_policy=function()return 0 end
    e.s.require=native_require
    registry['scripts/settings/equipment/weapon_templates/weapon_templates']={[e.ws.template_name]=e.ws.template}
    e.s.Health={current_health=function(unit) if unit==e.target then return hp end;return e.fixture_hp and e.fixture_hp[unit] end}
    e.s.Armor={armor_type=function(unit) if unit==e.target or e.fixture_hp and e.fixture_hp[unit] then return 'unarmored' end end}
    local parts=loadmod('SmartMelee','SmartMeleeCombatDecisions')
    parts[10](e.s)
    parts[20](e.s)
    e.T=e.mod._melee_trigger23

    local sms=e.sms
    if audit and type(sms._damage_type_for)=='function' then audit.wrap(sms,'_damage_type_for','SmartMelee') end
    e.mod._smart_melee_moveset_cache={}
    local production_status=sms.status
    sms.status=function()
        if e.status_available then
            return {unit=e.target,name='fixture_horde',t=e.now,
                distance=distance,reachable=distance<=2,armor_type='unarmored',
                hit_zone='torso',reticle_checked=true,reticle_hit_zone='torso'}
        end
    end
    -- Animation assets, C++ health, collision and damage scalar are absent.
    -- Reach is positive only for actions with a source sweep damage window.
    sms.reach20.action=function(_,action,template)
        if template==e.ws.template and action.kind=='sweep' and action.damage_window_start then return 2 end
    end
    sms.estimate_action_damage=function(action,powered,context,opts)
        local target=context and context.status and context.status.unit
        local observed_hp=target==e.target and hp or e.fixture_hp and e.fixture_hp[target]
        if not e.damage_available or not observed_hp
            or observed_hp<=0 or action.kind~='sweep' or type(action.damage_window_start)~='number' then return nil end
        local value=(35+120*action.damage_window_start)*(heavy_actions[action] and heavy_factor or 1)
        local active_profile=action.damage_type_special_active or action.damage_profile_special_active
        local bonus=powered and active_profile and powered_factor or 1
        return value*bonus*(context.hit_zone=='head' and 1.15 or 1)
    end
    sms.target_health=function(unit) if unit==e.target then return hp end;return e.fixture_hp and e.fixture_hp[unit] end
    e.damage_available=true
    return {
        production_status=production_status,
        set_hp=function(value) hp=value end,
        set_distance=function(value) distance=value end,
        set_powered_factor=function(value) powered_factor=value end,
        set_heavy_factor=function(value) heavy_factor=value end,
    }
end
