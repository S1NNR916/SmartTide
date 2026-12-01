-- Focused production coordinator contract test. Native input schema is from
-- pinned generator; native admission and equipment change are controlled
-- boundary observations, not actual grenade emission or a full native route.
local root,hroot,native,scenario=arg[1],arg[2],arg[3],arg[4]
local function read(p)local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local base=root..'/mods/SmartAbilities/scripts/mods/SmartAbilities/'
local code=read(base..'SmartAbilitiesActionCoordinator.lua')
local spec=read(native..'/scripts/settings/equipment/weapon_templates/weapon_template_generators/grenade_weapon_template_generator.lua')
local function balanced(label)
 local x=assert(spec:match(label..' = (%b{})'))
 return assert(load('return '..x))()
end
local tpl={name='frag_grenade',actions={action_aim={stop_input=assert(assert(spec:match('action_aim = (%b{})')):match('stop_input = "([^"]+)"'))}},action_inputs={block_cancel=balanced('block_cancel')}}
local Input=assert(loadfile(base..'SmartAbilitiesInputCommit.lua'))()
local function finite(x)return type(x)=='number' and x==x and x~=math.huge and x~=-math.huge end
local keys={'action_one_hold','action_two_pressed','wield_1','wield_2','wield_previous','quick_wield'}
local cache,lookup={},{}
for i,key in ipairs(keys)do lookup[key]=i;cache[i]={false}end
local h={cache_get=function(c,l,k,i)return c[l[k]][i]end,cache_set=function(c,l,k,i,v)c[l[k]][i]=v;return true end}
local mod={_intent_epoch=3};local finished,requested={},{};local valid=true;local clock=10
local env=setmetatable({mod=mod,finite=finite,h=h,Input144=Input,
 own_weapon=function(ws,d)return ws.template.name==d.weapon end,
 native_now_next21=function()return clock end,ext=function()return {}end,
 call=function(_,method,domain,input,raw,t)
  assert(method=='action_input_is_currently_valid' and domain=='weapon_action' and t==clock)
  requested[#requested+1]={input,raw};return valid
 end,
 finish=function(tx,out,t)finished[#finished+1]={why=out.why,restore=out.restore,t=t} end},{__index=_G})
local a=assert(code:find('    local function grenade_cancel25(',1,true))
local b=assert(code:find('    -- Keep the final commit',a,true))
local cancel=assert(load(code:sub(a,b-1)..'\nreturn grenade_cancel25','@production-grenade_cancel25','t',env))()
local unit={};local ctx={unit=unit};local ws={template=tpl,action_name='action_aim',action_start_t=9.7,action_context_id146=7}
local tx={def={throwable=true,weapon=tpl.name},unit=unit,signature='fixture',input_epoch24=3,_sa_input_issued=true,throw_mode='overhand',previous='slot_primary',phase='aim'}
local s={valid=true,unit=unit,signature='fixture',manual=true,physical_weapon_cancel16=true}
local out={why='manual-takeover',restore=false,completed=false}
local key=scenario:find('quick_wield',1,true) and 'quick_wield' or 'wield_previous'
cache[lookup[key]][1]=true
local function val(k)return cache[lookup[k]][1]end
local function tick(now)
 clock=now;return cancel(tx,out,s,ctx,ws,cache,lookup,1,now,false,false)
end
local first=tick(10)
local initial=first==true and tx._sa_cancel25~=nil and val('action_one_hold') and val(key) and not val('action_two_pressed') and #requested==0
local ok=false;local tail=''
if initial then
 cache[lookup[key]][1]=false;s.manual=false;s.physical_weapon_cancel16=false
 if scenario=='fg16_cancel_generation_handoff' then
  ws.action_context_id146=8;cache[lookup.action_one_hold][1]=true
  tick(10.02);ok=not tx._sa_cancel25 and #finished==1 and finished[1].restore==false and val('action_one_hold') and #requested==0
 elseif scenario=='fg16_cancel_pending_no_restore' then
  valid=false
  for i=1,16 do tick(10+i*.1)end
  ok=tx._sa_cancel25~=nil and val('action_one_hold') and not val('wield_1') and not val('wield_2') and #finished==0
  for _,r in ipairs(requested)do ok=ok and r[1]=='block_cancel' end
 else
  ws.action_name='none';tick(10.02)
  ok=not tx._sa_cancel25 and #finished==1 and finished[1].restore==false and finished[1].why=='manual-takeover' and not val('action_one_hold')
 end
 tail='; pending='..tostring(tx._sa_cancel25~=nil)..'; finished='..#finished..'; hold='..tostring(val('action_one_hold'))..'; native_admission_queries='..#requested
end
print(scenario..'|'..(ok and 'PASS' or 'FAIL')..'|scope=COORDINATOR_INPUT_CONTRACT_ONLY; physical_key='..key..'; initial_owned_hold_preserved='..tostring(initial)..'; native_schema=grenade_weapon_template_generator; emission=NOT_EXECUTED; engine_boundary=CONTROLLED'..tail)
