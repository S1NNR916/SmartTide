local root=assert(arg[1])
local function check(x,msg) assert(x,msg) end
local fixtures={
 ["./../mods/__runtimefix_test/ok.lua"]="return {ok=true}",
 ["./../mods/__runtimefix_test/bom.lua"]="\239\187\191return 42",
 ["./../mods/__runtimefix_test/syntax.lua"]="local = invalid",
 ["./../mods/__runtimefix_test/runtime.lua"]="error('fixture runtime failure')",
 ["./../mods/__runtimefix_test/args.lua"]="local arg = ...; return arg.value",
 ["./../mods/__runtimefix_test/nil.lua"]="return nil",
 ["./../mods/__runtimefix_test/lines.lua"]=" -- comment\n line one \n\n line two\n",
}
local opened,closed=0,0
local virtual_io={open=function(path,mode)
 local contents=fixtures[path]
 if contents then
  opened=opened+1; local live=true
  return {read=function(_,fmt) assert(live and fmt=='*all');return contents end,
   lines=function() assert(live);return contents:gmatch('[^\n]+') end,
   close=function()assert(live);live=false;closed=closed+1 end}
 end
 return io.open(path,mode)
end, close=function(f)return f:close()end}
local DMF={persistent_table=function()return {}end,deepcopy=function(x)return x end}
DMFMod={}; Mods={lua={io=virtual_io,loadstring=load}}
local mods={DMF=DMF}; function get_mod(name)return mods[name]end
assert(loadfile(root..'/mods/dmf/scripts/mods/dmf/modules/core/io.lua'))()
local messages, errors, hooks={}, {}, {}
local mod=setmetatable({_smart_setting_get=function()return nil end},{__index=DMFMod})
function mod:debug()end
function mod:info(fmt,...) messages[#messages+1]=string.format(fmt,...) end
function mod:error(fmt,...) errors[#errors+1]=string.format(fmt,...) end
function mod:hook_safe(class,method,fn) hooks[class..'.'..method]=fn end
function mod:command()end
local base='__runtimefix_test/'
check(mod:io_dofile(base..'ok').ok,'valid source')
check(mod:io_dofile(base..'bom')==42,'BOM execution')
check(mod:io_read_content(base..'bom')==fixtures['./../mods/'..base..'bom.lua'],'raw BOM preserved')
check(mod:io_exec_with_return('__runtimefix_test','args','lua',{value=123})==123,'argument passing')
check(mod:io_dofile(base..'nil')==nil,'nil return preserved')
check(mod:io_exec('__runtimefix_test','nil')==true,'exec_boolean preserved')
local lines=mod:io_read_content_to_table(base..'lines');check(#lines==2 and lines[1]=='line one' and lines[2]=='line two','read lines')
check(mod:io_dofile(base..'syntax')==false,'compile error result')
check(errors[#errors]:find('Lua compile error',1,true) and errors[#errors]:find('syntax.lua:',1,true),'actual compile diagnostic')
check(not errors[#errors]:find("local 'func'",1,true),'old error absent')
check(mod:io_dofile(base..'runtime')==false,'runtime error result')
check(errors[#errors]:find('fixture runtime failure',1,true),'actual runtime diagnostic')
local ok,why=pcall(function()mod:io_dofile_unsafe(base..'syntax')end)
check(not ok and tostring(why):find('Lua compile error',1,true),'unsafe compile errors still propagate')
check(mod:io_dofile(base..'does_not_exist')==false,'missing source')
check(opened==closed,'every opened fixture handle closed')
print('DMF_LOADER|PASS|opened='..opened..'|closed='..closed..'|compile_error_preserved|runtime_error_preserved|BOM|raw_read|args|missing|unsafe')
local error_count=#errors
mods.SmartCombatCore=mod
mod.smart_emergency58=mod:io_dofile('SmartCombatCore/scripts/mods/SmartCombatCore/SmartEmergency')
local coordinator=mod:io_dofile('SmartAbilities/scripts/mods/SmartAbilities/SmartAbilitiesActionCoordinator')
check(type(coordinator)=='table' and type(coordinator.install)=='function','coordinator module loaded')
coordinator.install(mod,{now=function()return 1 end,camera=function()return nil end,cache_get=function()return false end,cache_set=function()return true end,weapon_state=function()return {}end})
check(mod._sa_install_complete26==true,'complete flag')
check(mod._sa_native_bridge_snapshot146().coordinator_started==true,'native bridge startup flag')
check(type(mod._sa_parse_input)=='function','input callback registered')
local count=0;while debug.getupvalue(mod._sa_parse_input,count+1) do count=count+1 end
check(count==53,'upvalues='..count)
check(#errors==error_count,'no new loader errors during coordinator installation')
check(messages[#messages]=='SMARTABILITIES_RUNTIMEFIX1 coordinator_started=true','startup marker')
mod._smart_setting_get=function(key)if key=='smart_abilities_enabled' then return false end end
check(mod._sa_parse_input({}, {}, 1, 1, {archetype='veteran'}, {})==false,'disabled input path')
print('COORDINATOR_STARTUP|PASS|full_install|upvalues='..count..'|disabled_input_path|native_bridge_ready|no_loader_errors')
-- Execute the actual AutoTitleContinue file with controlled native state/event boundaries.
mods.AutoTitleContinue=mod
function mod:hook_require(path,fn)end
CLASS={StateSplash={}}
local context={}
local stale=setmetatable({_creation_context=context},CLASS.StateSplash)
local deleted={__class_name='StateSplash',__deleted=true}
local unrelated=setmetatable({_creation_context={}},CLASS.StateSplash)
local other_class={_creation_context=context}
local other_cb=setmetatable({_creation_context=context},CLASS.StateSplash)
local event='event_state_splash_continue'
local callbacks={[stale]='_continue_cb',[deleted]='_continue_cb',[unrelated]='_continue_cb',[other_class]='_continue_cb',[other_cb]='_other_cb'}
local calls=0
Managers={event={_events={[event]=callbacks,other_event={[stale]='_continue_cb'}},unregister=function(self,owner,name)
 assert(name==event);self._events[name][owner]=nil;calls=calls+1 end}}
assert(loadfile(root..'/mods/AutoTitleContinue/scripts/mods/AutoTitleContinue/AutoTitleContinue.lua'))()
local cleanup=assert(hooks['StateTitle.update'])
local title={_creation_context=context}
cleanup(title)
check(calls==2 and callbacks[stale]==nil and callbacks[deleted]==nil,'only two stale callbacks removed')
check(callbacks[unrelated]=='_continue_cb' and callbacks[other_class]=='_continue_cb' and callbacks[other_cb]=='_other_cb','unrelated callbacks preserved')
check(Managers.event._events.other_event[stale]=='_continue_cb','other events preserved')
cleanup(title);check(calls==2,'idempotent per title instance')
print('SPLASH_CLEANUP|PASS|removed=2|preserved_unrelated=4|idempotent')
