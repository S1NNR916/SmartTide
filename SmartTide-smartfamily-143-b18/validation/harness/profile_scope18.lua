-- Inclusive CPU includes hook overhead. The associated ordinary benchmark or
-- regression run remains separate from this instrumentation.
local scope=assert(arg[4])
local names
local suite
if scope=='reservation' then
 suite='test143.lua'
 arg[4]='bench_reservation'
 names={SmartDefenseCombatDecisions={_reserve_block=true,_sd_expire_reservation_r7=true}}
elseif scope=='fg_cancel_callback' then
 suite='test_fg16.lua'
 arg[4]='fg18_native_overhand_camera_cancel'
 names={['production-grenade_cancel25']={grenade_cancel25=true},['native-action_handler']={native_cancel=true}}
elseif scope=='fg_input_callback' then
 suite='test_fg16.lua'
 arg[4]='fg18_full_zealot_grenade_ability_zealot_throwing_knives'
 names={SmartAbilitiesInputRuntime={runtime=true}}
else error('unsupported profile scope: '..scope) end

local callback_line
if scope=='fg_input_callback' then
 local path=arg[1]..'/mods/SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesInputRuntime.lua'
 local f=assert(io.open(path,'r'))
 local line_number=0
 for line in f:lines() do
  line_number=line_number+1
  if line:find('return function(tx,out,s,ctx,ws,',1,true) then callback_line=line_number;break end
 end
 f:close()
 assert(callback_line,'production input callback definition missing')
end

local totals,frames={},{}
local function hook(event)
 local info=debug.getinfo(2,'fSn')
 if not info or not info.source then return end
 local source=info.source:match('([%a_]+)%.lua$') or info.source:sub(2)
 local by_file=names[source]
 if not by_file then return end
 if callback_line and info.linedefined~=callback_line then return end
 local name=info.name or (callback_line and 'runtime')
 if not name or not by_file[name] then
  if scope=='fg_cancel_callback' then name=source else return end
 end
 local key=source..':'..name..':'..info.linedefined
 local row=totals[key] or {calls=0,returns=0,cpu=0}
 totals[key]=row
 if event=='call' or event=='tail call' then
  row.calls=row.calls+1
  local stack=frames[info.func] or {}
  frames[info.func]=stack
  stack[#stack+1]=os.clock()
 elseif frames[info.func] and #frames[info.func]>0 then
  local stack=frames[info.func]
  row.cpu=row.cpu+os.clock()-stack[#stack]
  row.returns=row.returns+1
  stack[#stack]=nil
 end
end
local run=assert(loadfile(arg[2]..'/'..suite))
debug.sethook(hook,'cr')
local ok,why=pcall(run)
debug.sethook()
local ids={}
for key in pairs(totals) do ids[#ids+1]=key end
table.sort(ids)
for _,key in ipairs(ids) do
 local row=totals[key]
 print(string.format('PROFILE_SCOPE|%s|%s|%d|%d|%.9f',scope,key,row.calls,row.returns,row.cpu))
end
assert(ok,why)
assert(#ids>0,'no matching callsites')
