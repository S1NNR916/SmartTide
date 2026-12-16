-- Load the same specialized fixture with the actual production wield guard
-- initialized as SmartAiming.lua does. The specialized fixture covers native
-- charge, both physical equipment transitions and a fresh Staff action.
local path=arg[2]..'/native_projection/specialized/test_native_ranged143.lua'
local f=assert(io.open(path,'rb'))
local code=f:read('*a')
f:close()
local init="  modfile('SmartAimingTriggerAndLedger')(shared)"
local at,last=assert(code:find(init,1,true))
assert(not code:find(init,last+1,true))
local boot="  mod._wield_guard85=modfile('SmartAimingWeaponSwitch').new()\n"
assert(load(code:sub(1,at-1)..boot..code:sub(at),'@'..path,'t',_G))()
