-- Instrument the existing bench cases, not a second decision fixture.
-- CPU is inclusive measured CPU with debug-hook overhead; not benchmark CPU.
local target=assert(arg[4],'existing test143 benchmark ID required')
local defs={
 SmartMeleeSpecialSemantics={runtime_special_state=true},
 SmartMeleeNativeActionGraph={runtime_moveset_signature=true},
 SmartMeleeThreatContext={planning_defense142=true},
 SmartMeleePlanLifecycle={update_plan=true},
 SmartMeleeCombatPlanner={build_plan=true},
 SmartMeleeActivationPolicy={activation_marginal=true},
 SmartMeleeChainSearch={preferred_special_edge=true},
}
local lines={
 SmartMeleePlanLifecycle={
  ['defense_key=table.concat({']='defense_key',
  ['local state_key = table.concat({']='state_key',
  ['return mod._smart_melee_plan,mod._smart_melee_plan_reason142']='positive_cache',
  ['mod._smart_melee_plan_cache_negative_hits142=']='negative_cache',
 },
 SmartMeleeTargetGeometry={['local class,reason,yaw=aim.smartmelee_geometry_next22(']='geometry_rebind'},
 SmartMeleeTrigger={
  ['committed_plan=existing.plan']='existing_commitment',
  ['committed_plan=locked.plan']='existing_commitment',
 },
 SmartDefenseCombatDecisions={['local id,start=ws.action_context_id146,ws.action_start_t']='guard_active'},
}
local ids,markers={},{}
local files={}
for file in pairs(defs) do files[file]=true end
for file in pairs(lines) do files[file]=true end
for file in pairs(files) do
 local module=file=='SmartDefenseCombatDecisions' and 'SmartDefense' or 'SmartMelee'
 local f=assert(io.open(arg[1]..'/mods/'..module..'/scripts/mods/'..module..'/'..file..'.lua'))
 local i=0
 for line in f:lines() do
  i=i+1
  local name=line:match('function%s+mod%._sms%.([%w_]+)%s*%(') or line:match('local%s+function%s+([%w_]+)%s*%(')
  if defs[file] and defs[file][name] then ids[file..':'..i]=file..'.'..name..':'..i end
  for anchor,marker in pairs(lines[file] or {}) do
   if line:find(anchor,1,true) then markers[file..':'..i]='source_marker.'..marker..':'..i end
  end
 end
 f:close()
end
local running,stats={},{}
local function hook(event,line)
 local info=debug.getinfo(2,'fS')
 if not info or not info.source then return end
 local file=info.source:match('/mods/Smart[%w_]+/scripts/mods/Smart[%w_]+/([%w_]+)%.lua$')
 if event=='line' then
  local marker=file and markers[file..':'..line]
  if marker then
   local row=stats[marker] or {calls=0,returns=0,cpu=0}
   row.calls=row.calls+1;stats[marker]=row
  end
  return
 end
 local id=file and ids[file..':'..info.linedefined]
 if not id then return end
 local stack=running[info.func] or {};running[info.func]=stack
 local row=stats[id] or {calls=0,returns=0,cpu=0};stats[id]=row
 if event=='call' or event=='tail call' then
  row.calls=row.calls+1;stack[#stack+1]=os.clock()
 elseif event=='return' and #stack>0 then
  row.returns=row.returns+1;row.cpu=row.cpu+os.clock()-stack[#stack];stack[#stack]=nil
 end
end
local begin=os.clock()
local line_cases={bench_full_update_plan=true,bench_positive_plan_cache=true,bench_no_plan_cache=true,
 bench_existing_commitment=true,bench_guard_active=true}
_G.SF_PROFILE_BEGIN14=function()debug.sethook(hook,line_cases[target] and 'crl' or 'cr')end
_G.SF_PROFILE_END14=function()debug.sethook()end
local ok,err=pcall(assert(loadfile(arg[2]..'/test143.lua')))
debug.sethook();local elapsed=os.clock()-begin
local keys={};for k in pairs(stats)do keys[#keys+1]=k end;table.sort(keys)
for _,k in ipairs(keys)do local r=stats[k];print(string.format('PROFILE|%s|%s|%d|%d|%.9f',target,k,r.calls,r.returns,r.cpu))end
print(string.format('PROFILE_TOTAL|%s|%.9f',target,elapsed))
if not ok then error(err) end
