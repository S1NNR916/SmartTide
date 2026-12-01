-- Native 1.13.4 contracts. Read-only. No game state writes or native action dispatch.
local A={}
local class_types={MinigameBalance="balance",MinigameDecodeSymbols="decode_symbols",MinigameDecodeSearch="decode_search",MinigameFrequency="frequency",MinigameDrill="drill",MinigameExpeditionMap="expedition_map",MinigameScan="scan",MinigameNone="none"}
function A.finite(v) return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
function A.clamp(v,lo,hi) return math.max(lo,math.min(hi,v)) end
function A.xy(p)
    local t=type(p)
    return (t=="table" or t=="userdata" or t=="cdata") and A.finite(p.x) and A.finite(p.y)
end
function A.kind(m)
    if type(m)~="table" or rawget(m,"__deleted") then return nil end
    local cls=getmetatable(m)
    return class_types[m.__class_name or (type(cls)=="table" and cls.__class_name)]
end
function A.local_context(handler)
    local pm=Managers.player
    local p=pm and pm.local_player_safe and pm:local_player_safe(1)
    if not p or p.remote then return nil,nil,nil,nil,"NO_LOCAL_PLAYER" end
    if handler and handler._player~=p then return nil,nil,nil,nil,"WRONG_LOCAL_OWNER" end
    local u=p.player_unit
    if not u or not Unit.alive(u) then return nil,nil,nil,nil,"LOCAL_UNIT_UNAVAILABLE" end
    local csm=ScriptUnit.has_extension(u,"character_state_machine_system")
    if not csm then return nil,nil,nil,nil,"STATE_MACHINE_UNKNOWN" end
    if csm:current_state_name()~="minigame" then return nil,nil,nil,nil,"STATE_NOT_MINIGAME" end
    local cs=csm:current_state()
    local m=cs and cs:minigame()
    if not m then return nil,nil,nil,nil,"MINIGAME_NOT_AVAILABLE" end
    if not A.kind(m) then return nil,nil,nil,nil,"UNKNOWN_NATIVE_TYPE" end
    if not cs:_is_wielding_minigame_device() then return nil,nil,nil,nil,"DEVICE_NOT_WIELDED" end
    local sid,msid=p:session_id(),m:player_session_id()
    if sid==nil or msid==nil then return nil,nil,nil,nil,"SESSION_ID_UNKNOWN" end
    if msid~=sid then return nil,nil,nil,nil,"SESSION_ID_MISMATCH" end
    return m,u,cs,p,"CONTEXT_READY"
end
function A.state(m) return m:state(),m:current_stage() end
function A.clock()
    local tm=Managers.time
    return tm and tm:has_timer("gameplay") and tm:time("gameplay") or nil
end
return A
