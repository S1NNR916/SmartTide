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
local ids={}
for file,names in pairs(defs) do
 local f=assert(io.open(arg[1]..'/mods/SmartMelee/scripts/mods/SmartMelee/'..file..'.lua'))
 local i=0
 for line in f:lines() do
  i=i+1
  local name=line:match('function%s+mod%._sms%.([%w_]+)%s*%(') or line:match('local%s+function%s+([%w_]+)%s*%(')
  if names[name] then ids[file..':'..i]=file..'.'..name..':'..i end
 end
 f:close()
end
local running,stats={},{}
local function hook(event)
 local info=debug.getinfo(2,'fS')
 if not info or not info.source then return end
 local file=info.source:match('/mods/SmartMelee/scripts/mods/SmartMelee/([%w_]+)%.lua$')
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
_G.SF_PROFILE_BEGIN14=function()debug.sethook(hook,'cr')end
_G.SF_PROFILE_END14=function()debug.sethook()end
local ok,err=pcall(assert(loadfile(arg[2]..'/test143.lua')))
debug.sethook();local elapsed=os.clock()-begin
local keys={};for k in pairs(stats)do keys[#keys+1]=k end;table.sort(keys)
for _,k in ipairs(keys)do local r=stats[k];print(string.format('PROFILE|%s|%s|%d|%d|%.9f',target,k,r.calls,r.returns,r.cpu))end
print(string.format('PROFILE_TOTAL|%s|%.9f',target,elapsed))
if not ok then error(err) end
