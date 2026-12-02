local dir=assert(arg[1], 'SmartPuzzleSolver directory required')
local original=arg[2]
local native_require=require
local api,overlay
local mod={}
function mod:io_dofile(name)
    local rel=assert(name:match('SmartPuzzleSolver/scripts/mods/SmartPuzzleSolver/(.+)'))
    local value=assert(loadfile(dir..'/'..rel..'.lua'))()
    if rel=='ScannerOverlay' then
        local new=value.new
        value.new=function(a) api=a;overlay=new(a);return overlay end
    end
    return value
end
function mod:hook_require() end
function mod:hook_safe() end
function mod:command() end
function mod:info() end
function mod:get() return nil end
function mod:persistent_table() return {} end
function get_mod(name) if name=='SmartPuzzleSolver' then return mod end end
function require(name)
    if name=='scripts/settings/minigame/minigame_settings' then return {} end
    if name=='scripts/settings/outline/outline_settings' then return {PropOutlineExtension={scanning_confirm={},scanning={}}} end
    return native_require(name)
end
local mt={}
local function vec(x,y,z) return setmetatable({x=x,y=y,z=z},mt) end
mt.__sub=function(a,b) return vec(a.x-b.x,a.y-b.y,a.z-b.z) end
Vector3={length=function(v) return math.sqrt(v.x*v.x+v.y*v.y+v.z*v.z) end}
Vector3.normalize=function(v) local n=Vector3.length(v);return vec(v.x/n,v.y/n,v.z/n) end
local target,other,world={},{},{}
local actor,foreign={},{}
local normal=vec(0.707105,-0.707109,0)
local from=vec(0,0,0)
local ext={center_poisition=function() return vec(27.0193,0,0) end}
local forbidden,actor_calls,ray_calls=0,0,0
Actor={unit=function(a)
    actor_calls=actor_calls+1
    if a==actor then return target elseif a==foreign then return other end
    forbidden=forbidden+1;error('native boundary violation: non-Actor')
end}
local hit,dist,hits
PhysicsWorld={raycast=function(w,origin,direction,length,mode,filter,name)
    assert(w==world and origin==from and filter=='collision_filter')
    ray_calls=ray_calls+1
    if mode=='closest' then
        assert(name=='filter_interactable_line_of_sight_check')
        -- Native closest: bool, position, distance, normal, actor.
        return hit,vec(19,0,0),dist,normal,foreign
    end
    assert(mode=='all' and name=='filter_interactable_overlap')
    -- Native all tuple: position, distance, normal, actor.
    return hits
end}
local function tuple(d,a) return {vec(d,0,0),d,normal,a} end
local function load_main(path) api=nil;assert(loadfile(path))();assert(api and overlay) end
if original then
    load_main(original)
    hit,dist,hits=true,19.35588,{tuple(26.0919,actor)}
    forbidden=0;assert(api.visible(target,ext,from,world)==nil and forbidden==1)
    print('BASELINE_CRASH_PATH_REPRODUCED=PASS|closest_normal_reaches_Actor.unit=1|simulated_native_guard')
end
load_main(dir..'/SmartPuzzleSolver.lua')
local count=0
local function check(name,expected,h,d,rows)
    hit,dist,hits=h,d,rows;forbidden,actor_calls,ray_calls=0,0,0
    local actual=api.visible(target,ext,from,world)
    assert(actual==expected,name..': expected '..tostring(expected)..' got '..tostring(actual))
    assert(forbidden==0,name..': non-Actor reached native boundary')
    count=count+1;print('PASS|'..name..'|visibility='..tostring(actual)..'|actor_calls='..actor_calls..'|rays='..ray_calls)
end
check('REPORTED_CRASH_BLOCKED',false,true,19.35588,{tuple(26.0919,actor)})
check('CLEAR_LINE',true,false,nil,{tuple(26.0919,actor)})
check('BLOCKER_BEHIND_TARGET',true,true,26.9,{tuple(26.0919,actor)})
check('EQUAL_DISTANCE_NATIVE_RULE',true,true,26.0919,{tuple(26.0919,actor)})
check('NEAREST_TARGET_UNSORTED',true,true,20,{tuple(26,actor),tuple(15,foreign),tuple(18,actor)})
check('NO_TARGET_IDENTITY',nil,false,nil,{tuple(18,foreign)})
check('EMPTY_OVERLAP',nil,false,nil,{})
check('MISSING_OVERLAP',nil,false,nil,nil)
check('MISSING_ACTOR',nil,false,nil,{tuple(20,nil)})
check('INVALID_CLOSEST_DISTANCE',nil,true,0/0,{tuple(20,actor)})
check('NEGATIVE_CLOSEST_DISTANCE',nil,true,-1,{tuple(20,actor)})
check('INVALID_OVERLAP_DISTANCE',nil,false,nil,{tuple(0/0,actor)})
check('INVALID_HIT_FLAG',nil,'bad',20,{tuple(21,actor)})
check('NO_CLOSEST_HIT_NIL',true,nil,nil,{tuple(20,actor)})
assert(api.visible(target,ext,nil,world)==nil)
assert(api.visible(target,ext,from,nil)==nil)
assert(api.visible(target,{center_poisition=function() return from end},from,world)==nil)
print('PASS|MISSING_WORLD_OR_ORIGIN_AND_ZERO_LENGTH')
-- Real ScannerOverlay integration, same visible callback, simulated engine.
local epoch={};local ensured,cleared=0,0
api.collect=function() return {[target]=true} end
api.zone_active=function() return true end
api.zone_identity=function() return nil end
api.alive=function() return true end
api.active=function() return ext,true end
api.prepare=function() return from,world end
api.ensure=function() ensured=ensured+1;return true,'TOKEN_LAYER_VISIBLE' end
api.clear=function() cleared=cleared+1 end
hit,dist,hits=false,nil,{tuple(26,actor)}
overlay:update(1,epoch,true);assert(ensured==1 and overlay.owned[target]==ext)
hit,dist=true,19.35
overlay:update(1.3,epoch,true);assert(cleared==1 and not overlay.owned[target] and overlay.states[target]=='LOS_BLOCKED')
hit,dist=false,nil
overlay:update(1.6,epoch,true);assert(ensured==2 and overlay.owned[target]==ext)
hits={}
overlay:update(1.9,epoch,true);assert(cleared==2 and not overlay.owned[target] and overlay.states[target]=='VISIBILITY_UNKNOWN')
assert(forbidden==0)
print('PASS|OVERLAY_VISIBLE_BLOCKED_RECOVERY_UNKNOWN')
print('RESULT=PASS|CASES='..(count+4)..'|LUA='.._VERSION..'|LIVE_GAME=NOT_TESTED')
