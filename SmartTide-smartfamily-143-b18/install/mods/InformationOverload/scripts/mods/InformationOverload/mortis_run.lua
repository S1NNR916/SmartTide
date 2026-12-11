-- Native Mortis admission and the isolated tracker for the current attempt.
local mod=get_mod("information_overload")
local base="InformationOverload/scripts/mods/InformationOverload/"
local Team=mod:io_dofile(base.."team_damage")
local History=mod:io_dofile(base.."mortis_history")
local M={}

function M.matches(mode,mission)
 return mode=="survival"and mission~=nil and not mission.is_hub
  and mission.game_mode_name=="survival"and mission.mission_type=="horde"
end

local function progress()
 local manager=Managers.state and Managers.state.game_mode
 local mode=manager and manager.game_mode and manager:game_mode()
 local waves=mode and mode.get_total_waves_completed and mode:get_total_waves_completed()
 local arena=mode and mode._current_island
 if type(waves)~="number"or waves<0 then waves=nil end
 return waves,type(arena)=="string"and arena~=""and arena or nil
end

local function squad_member(m,id,player)
 local own=tostring(id)==tostring(m.context.character)
 local damage=m.team_damage and m.team_damage.members
 local party=m.party_records and m.party_records.members
 local member=party and party[id]
 local measured=damage and damage[id]and Team.summary(m.team_damage,id,"total")
 return {name=player.name,class=player.class,personal=own,
  account_id=player.account_id,steam_id=player.steam_id,
  steam_name=player.steam_name,left=player.left,
  kills=own and m.kills or member and member.kills and member.kills.total,
  damage=measured and measured.useful,support=m.support and m.support[id]}
end

local function snapshot(m,tracked)
 local c=m.context
 local current={mission_name=c.mission_name,mission_display_name=c.mission_display_name,
  mission_instance=c.mission_instance,native_session_id=c.native_session_id,native_mode=c.native_mode,arena=c.mortis_arena,
  character=c.character,character_name=c.character_name,class=c.class,started_at=m.started_at,
  difficulty=c.difficulty,patch=c.patch,result=m.mortis_outcome,waves_completed=c.mortis_waves,
  tracked_seconds=tracked,full=m.full,kills=m.kills,squad={}}
 for id,player in pairs(c.operative_roster or {})do current.squad[id]=squad_member(m,id,player)end
 local own=tostring(c.character)
 local player=current.squad[own] or squad_member(m,own,{name=c.character_name,class=c.class})
 current.squad[own],current.damage=player,player.damage
 -- The same compact collector snapshots that feed the native end-screen overlay.
 for _,k in ipairs({"team_damage","party_records","enemy_kill_counts","support","kill_categories","incidents",
  "pickup_pairs","pickup_states","friendly_fire_pairs","lethality_events","combat_timeline"})do current[k]=m[k]end
 current.damage_by_source,current.record_values=m.damage,m.record_values
 return current
end

function M.new(Records,storage,Saved)
 local active,detached,owner,owner_context
 local R={matches=M.matches,
  history=History.new(storage,function(text)mod.io_notify(text)end)}
 function R.current()return active end
 function R.owner()return owner end
 function R.changed(c,manager)
  if not active then return false end
  if owner~=manager or c.mode~="mortis"then return true end
  local old=owner_context
  if not old then return false end
  if tostring(old.character)~=tostring(c.character)then return true end
  if History.same_run(old,c)then return false end
  return (old.mission_instance and c.mission_instance and old.mission_instance~=c.mission_instance)
   or (old.native_session_id and c.native_session_id and old.native_session_id~=c.native_session_id)
 end
 function R.tracked(m,clock)
  local elapsed=m.mortis_tracked or 0
  return elapsed+(m.mortis_clock and math.max(0,clock-m.mortis_clock)or 0)
 end
 function R.enter(context,manager,clock)
  if not active then
   if detached and History.same_run(detached.mission.context,context)then
    active=detached.tracker
    active.mission=detached.mission
    active.session_key=detached.session_key
    active.mission.mortis_clock=clock
    active.mission.resumed=true
   else
    active=Records.new()
   end
   detached=nil
   owner=manager
  end
  local m=active.mission
  owner_context=m and m.context or owner_context or context
  return active
 end
 function R.observe(m,c)
  local own=m.context
  own.mission_instance=own.mission_instance or c.mission_instance
  own.native_session_id=own.native_session_id or c.native_session_id
  local waves,arena=progress()
  if waves then own.mortis_waves=math.max(waves,own.mortis_waves or waves)end
  own.mortis_arena=arena or own.mortis_arena
  c.patch,c.class,c.difficulty=own.patch,own.class,own.difficulty
  owner_context=own
 end
 function R.leave(clock)
  if not active then return end
  local m=active.mission
  if m and (m.context.mission_instance or m.context.native_session_id)and not m.mortis_outcome then
   m.mortis_tracked=R.tracked(m,clock)
   m.mortis_clock=nil
   -- Transient observations are tied to the departed gameplay managers.
   m.departure_snapshot=nil
   m.ammo_seen={}
   m.boss_seen,m.boss_credit_seen,m.boss_operative_seen=nil,nil,nil
   detached={tracker=active,mission=m,session_key=active.session_key}
  end
  active:boundary()
  active,owner,owner_context=nil,nil,nil
 end
 function R.record(m,tracked)
  local run=snapshot(m,tracked)
  Saved.trim(run,false)
  R.history.add(run)
 end
 function R.clear()active,detached,owner,owner_context=nil,nil,nil,nil end
 return R
end
return M
