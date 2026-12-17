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
