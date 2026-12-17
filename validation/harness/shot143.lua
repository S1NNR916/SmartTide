-- Real 1.14.3 ActionShoot.init and fixed_update with synthetic scene,
-- ammo, animation and dispatch. No hit, damage, network or recoil evidence.
local function noop()end
local function one()return 1 end
local function yes()return true end
local function new()return {}end
local player,unit,physics,world,session={},{},{},{},{}
player.player_unit=unit
local slot={special_active=false}
local wa={current_action_name="hip",template_name="fixture",slot_name="slot_secondary",start_t=1,action_context_id=4,
    used_input="action_one_pressed",time_scale=1}
local read=setmetatable({},{__index=wa})
local shot={num_shots_fired=0,fire_state="waiting_to_shoot",fire_at_time=1.125}
local inv={wielded_slot="slot_secondary"}
local components={weapon_action=wa,action_shoot=shot,inventory=inv,alternate_fire={is_active=false}}
local reads={weapon_action=read,action_shoot=setmetatable({},{__index=shot}),inventory=inv}
local data={read_component=function(_,k)return reads[k] or {}end,write_component=function(_,k)return components[k] or {}end}
local buff={has_keyword=function()return false end}
local ext={_unit=unit,_player=player,_unit_data_extension=data,_world=world,_physics_world=physics,
    _weapon_action_component=read,_inventory_component=inv,charge_template=noop}
local target={_unit=unit,_player=player,_world=world,_weapon_extension=ext}
local function extension(u,k)
    if u==unit then return ({unit_data_system=data,buff_system=buff,weapon_system=ext})[k] end
end
local Shoot={super={init=noop}}
local function clear(t)for k in pairs(t) do t[k]=nil end end
local env=setmetatable({ActionShoot=Shoot,MultiFireModes={single="single",simultaneous="simultaneous"},
    ScriptUnit={extension=extension,has_extension=extension},Managers={state={game_session=session}},
    require=function()return {proc_events={},get_latest_fixed_time=one}end,
    table=setmetatable({clear=clear},{__index=table}),buff_keywords={},ActionModules={charge={new=new}}},{__index=_G})
local file=assert(io.open(arg[2].."/scripts/extension_systems/weapon/actions/action_shoot.lua"))
local src=file:read("*a");file:close()
for _,key in ipairs({"init","fixed_update","_fire_configurations"}) do
    local block=assert(src:match("(ActionShoot%."..key.." = function.-\nend)"))
    assert(load(block,"@ActionShoot."..key,"t",env))()
end
local cycle=assert(loadfile(arg[1].."/mods/SmartAiming/scripts/mods/SmartAiming/SmartFireCycle.lua","t",env))()
local settings={kind="shoot_hit_scan",fire_configuration={hit_scan_template={}},ammunition_usage=1}
local tpl={name="fixture",actions={hip=settings}}
local equipped={actions={},weapon_template=tpl,fx_sources={}}
ext._weapons={slot_secondary=equipped}
local a=setmetatable({_action_settings=settings,_player_unit=unit,_player=player,_weapon_extension=ext,
    _weapon_template=tpl,_inventory_component=inv,_inventory_slot_component=slot,_unit_data_extension=data,
    _weapon=equipped,_smart_targeting_extension=target,_physics_world=physics,_world=world,
    _critical_strike_component={is_active=false},_is_local_unit=true},{__index=Shoot})
equipped.actions.hip=a
Shoot.init(a,{unit_data_extension=data},{weapon=equipped},settings)
assert(a._action_shoot_component==shot and not a._action_component)
local lane={component=wa,running_action=a,id="weapon_action"}
local handler={_registered_components={weapon_action=lane},_unit=unit,_unit_data_extension=data,_weapon_extension=ext}
ext._action_handler=handler
local hooks={}
local function register(_,class,key,fn)hooks[class.."."..key]=fn end
local request={refs={clock={generation=one,simulation_generation=one},session=session,handler={_player=player},
    player=unit,native_player=player,extension=ext,native_handler=handler,component=read,unit_data=data,equipment=equipped},
    clock_generation=1,simulation_generation=1,targeting_epoch=0,action="hip",weapon="fixture",slot="slot_secondary",
    action_context=4,native_input="action_one_pressed",emitted=true,prior_start=0,fixed=1,input_deadline=1.2}
local mod={_trigger49={pending={native_request=request}},is_enabled=yes,hook=register,hook_safe=register}
cycle.install(mod,{context=function()return player,unit,target,physics end,now=one})
local function simulate(class,kind,start_class)
    settings.kind=kind
    request.generation=nil
    shot.num_shots_fired=0;shot.fire_state="waiting_to_shoot";shot.fire_last_t=nil
    local clip,dispatch=3,0
    a._fire_rate_settings=new;a._has_ammo=yes;a._current_ammunition_reserve=one
    a._current_ammo=function()return clip end
    a._update_delta_charge=noop;a._prepare_shooting=function()shot.num_shots_fired=shot.num_shots_fired+1 end
    a._set_fire_state=function(_,t,state)shot.fire_state=state end
    a._next_fire_state=function()return "shot" end
    a._shoot=function()dispatch=dispatch+1 end
    a._spend_ammunition=function(self,...)
        hooks[class.."._spend_ammunition"](function()clip=clip-1 end,self,...)
    end
    a._add_heat=noop;a._pay_warp_charge_cost_immediate=noop;a._trigger_new_charge=noop
    a._handle_shot_concluded_stats=hooks[class.."._handle_shot_concluded_stats"]
    local mode=cycle.live_description(settings,nil,ext,read,unit,nil,"hip")
    assert(mode.next_shot_observed and mode.first_shot_delay==.125)
    local start=hooks[start_class..".start"]
    wa.action_context_id=5;start(a,settings,1);assert(not request.generation)
    wa.action_context_id=4;start(a,settings,1)
    local g=assert(request.generation)
    local fixed=hooks[class..".fixed_update"]
    fixed(Shoot.fixed_update,a,.025,1.1,.1,44)
    assert(#g.emissions==0 and clip==3 and dispatch==0)
    fixed(Shoot.fixed_update,a,.025,1.125,.125,45)
    local r=assert(g.emissions[1])
    assert(r.ammo_debit==1 and r.time==shot.fire_last_t and dispatch==1 and r.shot_concluded)
    fixed(Shoot.fixed_update,a,.025,1.15,.15,46)
    assert(#g.emissions==1 and g.terminal and clip==2 and dispatch==1)
end
simulate("ActionShootHitScan","shoot_hit_scan","ActionShoot")
simulate("ActionShootProjectile","shoot_projectile","ActionShootProjectile")
print("PASS native ActionShoot component, scheduled vs dispatched, stale context, debit and terminal")
