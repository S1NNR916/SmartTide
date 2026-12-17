-- Simulated replicated observations. No host scratchpad or network writes.
local function module(owner,file)
    return assert(loadfile(arg[1].."/mods/"..owner.."/scripts/mods/"..owner.."/"..file..".lua"))()
end
local trap=module('SmartDefense','SmartDefenseTrapper')
local p={x=0,y=0,z=0}
local h={net={net_speed=20,net_sweep_radius=.5,max_net_distance=14}}
assert(trap.replicated(h,{x=8,y=0,z=1},p,1.8)==nil)
local hit,t=trap.replicated(h,{x=6,y=0,z=1},p,1.8)
assert(hit and math.abs(t-.3)<.001)
assert(trap.should_dodge{family='trapper',action='shoot_net',committed=true,intersects=hit,
    tti=t,limit=.45,now=3,last_seen_t=2.95,tti_domain='main',tti_age=.05})
assert(trap.replicated(h,{x=5,y=3,z=1},p,1.8)==false)
local window=module('SmartDefense','SmartDefenseDisablerWindow')
local mut={family='mutant',action_known=true,phase='charging',distance=2,vertical=0,
    speed=9,closing=9,corridor=true,target_me=false}
assert(window.classify(mut))
mut.closing=-9
assert(not window.classify(mut))
mut.action='idle';mut.closing=9
assert(not window.classify(mut))
mut.action=nil;mut.family='hound';mut.phase='starting';mut.facing=true
assert(window.classify(mut))
mut.corridor=false
assert(not window.classify(mut))
print('PASS replicated sweep, crossing / departing disablers, incompatible leaf')
local burst=module('SmartDefense','SmartDefenseBursterWindow')
local b='chaos_poxwalker_bomber'
local data={explosion_templates={poxwalker_bomber={radius=6,close_radius=3}},
    archetype_dodge_templates={default={}},breed_actions={[b]={approach={fuse_timer=1.5,stagger_duration_modifier_during_lunge=.175}}}}
local m={smart_time={now=function() return 1 end,generation=function() return 1 end,simulation_generation=function() return 1 end},
    _dodge_next_t=2}
local attacker,owner,handler={},{},{}
local v={__sub=function(a,b) return a.x-b.x end}
local s={mod=m,require=function(name) return data[name:match('([^/]+)$')] end,
    HEALTH_ALIVE={[attacker]=true},BLACKBOARDS={[attacker]={death={fuse_timer=2}}},
    ScriptUnit={has_extension=function() return {_action_handler=handler} end},
    _unit_data=function()end,_now=function()return 1 end,_fixed_step=function()return .016 end,
    _unit_position=function(u)return setmetatable({x=u==owner and 2 or 0},v)end,
    _safe_normalize=function(x)return x/2 end,_horizontal=function(x)return x end,
    _enemy_velocity=function()return 3 end,Vector3={dot=function(x,y)return x*y end},
    _dodge_state=function()return {native_ready23=false} end,_opt=function()return true end,
    _target_in_push_cone=function()return true end,_geometry_clear=function()return true end,
    _burster_push_profile_proven97=function()return true end,_remaining_defense_tti14617=function(rec)return rec.tti end}
assert(burst.install(s))
local rec={name=b,unit=attacker,family='burster',breed={name=b},committed=true,intersects=true,last_seen_t=1,tti=.5}
local ctx,ws,timing={unit=owner},{melee=true,template={},slot='slot_primary'},{settings={kind='push'}}
local function plan()return m._sd_burster_plan27(ctx,ws,rec,1,timing).response end
assert(plan()=='PUSH')
s.BLACKBOARDS[attacker].death={}
rec.timing_source='precommit-burster-approach136'
assert(plan()=='PUSH')
s._geometry_clear=function()return false end
assert(plan()=='NO_LEGAL_RESPONSE')
ws.melee=false;ws.ranged=true;s._ranged_push_geometry25=function()return true end
assert(plan()=='PUSH')
rec.tti=.005
assert(plan()=='NO_LEGAL_RESPONSE')
rec.tti=.5
s._enemy_velocity=function()return -3 end
assert(plan()=='NO_LEGAL_RESPONSE')
m._physical_lmb_held=true
assert(not m._sd_burster_commit27(ctx,ws,rec,1,timing))
print('PASS burster melee/ranged, no dodge, cover, elapsed contact, outgoing, manual')
local zone=module("SmartAiming","SmartAimingZonePolicy")
local policy=module("SmartAiming","SmartAimPriority")
local old={unit=attacker,hit_zone="torso",node_name="j_spine",threat_tier146=0}
local lock={player=owner,unit=attacker,key=zone.point_key25(old),mode="hip",template="crossbow_p1_m1",at=1,epoch=4}
local wp={template_name=lock.template,mode_key="hip",mode={cadence="single"}}
local challenger={unit={},threat_tier146=0,offense_rank14613=1}
local function same()return zone.single17(lock,old,wp,owner,4,1.8,challenger,policy)end
assert(same())
challenger.offense_rank14613=9
assert(not same())
challenger.offense_rank14613=0
wp.mode_key="ads"
assert(not same())
lock.mode="ads"
assert(same())
old.hit_zone="arm"
assert(not same())
old.hit_zone="torso"
wp.mode.cadence="auto"
assert(not same())
wp.mode.cadence="charged"
assert(not same())
assert(policy.offensive_class14613{name="renegade_rifleman",preventive17=true}==1)
assert(policy.offensive_class14613{name="renegade_rifleman",preventive17=true,
    native_ranged_action14613=true,native_ranged_los14613=true,native_target_role14613='LOCAL_CONFIRMED'}==3)
print('PASS single aim point, hip/ADS boundary, urgent handoff and prevention')
