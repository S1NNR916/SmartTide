-- Exercise the ordinary camera and fixed input path across a native stop.
-- The controlled stun boundary calls the pinned ActionHandler directly.
local file=assert(io.open(arg[2]..'/test_production143.lua','rb'))
local code=file:read('*a')
file:close()
assert(arg[4]=='ranged_full_native_camera_native_generation' or arg[4]=='melee_full_native_camera_native_generation')
local check=[==[
run('ranged_full_native_camera_native_generation',function()
 local w=real_native_camera_world(135,'autogun_p1_m1')
 local f=w.native
 local old=w.camera_target
 local receipt,event,front
 local function tick()
  w.time=f.now()
  w.camera_callback(w.orientation,w.time,1/60,w.service,nil,nil)
  local target=w.mod._target
  if target and target.unit==old and
    (target.rear_handoff_phase146=='VALIDATED_FRONT_HANDOFF' or not target.rear360 and w:error(old)<1.15) then front=true end
  return f:registered_tick({},assert(w.input_callback))
 end
 for _=1,360 do
  tick()
  receipt=w.trigger.pending
  local first=f.started[1]
  if first and receipt and receipt.native_seen and receipt.native_start_t==first.t
     and receipt.before_action_component146==f.wa and receipt.target==old then
   event=first
   break
  end
 end
 if not front or not event then return false,'no validated front admission and native ACK' end
 local old_start,old_context=f.wa.start_t,f.wa.action_context_id
 if event.context~=old_context or event.t~=old_start then return false,'original action identity changed before event' end
 w.blocked[old]=true
 f:set_ray(false)
 f:external_native_stop('stunned')
 local stop=f.finished[#f.finished]
 local stopped=stop and stop.context==old_context and stop.start==old_start and stop.reason=='stunned'
 local quiet=true
 local starts=#f.started
 for _=1,12 do
  local _,raw=tick()
  quiet=quiet and not raw.action_one_pressed and not raw.action_one_hold
 end
 local settled=not w.trigger.pending and f.wa.current_action_name=='none' and #f.started==starts
 if not stopped or not quiet or not settled then
  return false,'native_stop='..tostring(stopped)..'; no_stale_primary='..tostring(quiet)..'; settled='..tostring(settled)
 end
 local target=w:add('next_generation',-135,2)
 w.camera_target=target
 f:set_ray(true)
 local next,why=ranged_camera_transaction(w,target,{},nil,old_context)
 if not next then return nil,why end
 return next.receipt~=receipt and next.event.context~=old_context and next.event.t>old_start
    and next.terminal.context==next.event.context,
  'native_stop='..stop.reason..'; old_context='..old_context..'; old_start='..old_start
  ..'; next_context='..next.event.context..'; next_start='..next.event.t
  ..'; next_terminal='..next.terminal.reason..'; exact_receipts=true; no_stale_primary=true; old_target_alive='..tostring(w.alive[old])
end)
run('melee_full_native_camera_native_generation',function()
 local w=real_native_melee_camera_world(135,'combataxe_p1_m3')
 local m=w.melee_native
 local old=w.camera_target
 local receipt,action,context,start
 local function tick()
  w.time=m.now()
  w.camera_callback(w.orientation,w.time,1/60,w.service,nil,nil)
  m.step()
 end
 for _=1,360 do
  tick()
  local candidate=m.core._smart_melee_request21
  local lock=m.core._smart_melee_charge_lock
  local active=m.e.T.active
  local current=m.template.actions[m.wa.current_action_name]
  local witness=lock and lock.native_witness138
  if active and active.status and active.status.geometry22=='A' and active.status.unit==old
    and lock and lock.request21==candidate and candidate and candidate.accepted_phases21.hold
    and witness and witness.context==m.wa.action_context_id and witness.start==m.wa.start_t
    and current and current.kind=='windup' then
   receipt=candidate;action=m.wa.current_action_name;context=m.wa.action_context_id;start=m.wa.start_t
   break
  end
 end
 if not receipt or not context or context==receipt.pre_context21 then return nil,'exact native camera windup not observed' end
 w.blocked[old]=true
 m.external_native_stop('stunned')
 local native_terminal=m.wa.current_action_name=='none' and m.wa.previous_action_name==action
 local quiet=true
 local starts=#m.started
 for _=1,12 do
  tick()
  quiet=quiet and not m.final_input('action_one_pressed') and not m.final_input('action_one_hold')
 end
 local settled=m.core._smart_melee_charge_lock==nil and m.wa.current_action_name=='none' and #m.started==starts
 if not native_terminal or not quiet or not settled then
  return false,'native_stop='..tostring(native_terminal)..'; no_stale_primary='..tostring(quiet)..'; settled='..tostring(settled)
 end
 local next=w:add('next_generation',135,1.05)
 w.camera_target=next
 local next_context,next_receipt
 w.on_melee_commit=function(r)next_context=m.wa.action_context_id;next_receipt=r end
 local ok,why=native_camera_melee(135,60,w)
 return ok and next_receipt~=receipt and next_context~=context,
  'old_context='..context..'; old_start='..start..'; old_native_stop=stunned; next_context='..tostring(next_context)
  ..'; stale_primary=false; '..why
end,true)
]==]
assert(load(code..'\n'..check,'@b18-camera-generation','t',_G))()
