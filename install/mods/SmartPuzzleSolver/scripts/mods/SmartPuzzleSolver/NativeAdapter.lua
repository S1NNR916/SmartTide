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
-- HOTFIX8: native Decode generation observations, never a state writer.
function A.decode_identity8(m)
    if A.kind(m)~="decode_symbols" or type(m.player_session_id)~="function"
        or type(m.start_time)~="function" or not m._minigame_unit then return nil end
    return {unit=m._minigame_unit,sid=m:player_session_id(),start=m:start_time()}
end
function A.decode_local_owner8(sid)
    local pm=Managers and Managers.player
    local p=pm and type(pm.local_player_safe)=="function" and pm:local_player_safe(1)
    if sid==nil or not p or p.remote or type(p.session_id)~="function" or p:session_id()~=sid
        or not p.player_unit or not Unit.alive(p.player_unit) then return nil end
    return p.player_unit
end
function A.decode_ready8(m,owner)
    local id=A.decode_identity8(m)
    if not id or A.decode_local_owner8(id.sid)~=owner or owner==nil
        or not A.finite(id.start) or type(m.current_stage)~="function"
        or type(m.current_decode_target)~="function" or type(m.sweep_duration)~="function"
        or type(m.symbols)~="function" then return nil end
    local stage,target,items,stages,sweep=m:current_stage(),m:current_decode_target(),
        m._decode_symbols_items_per_stage,m._stage_amount,m:sweep_duration()
    if not A.finite(stage) or stage%1~=0 or stage<1 or not A.finite(stages) or stages%1~=0 or stage>stages
        or not A.finite(items) or items%1~=0 or items<2 or items*stages>256
        or not A.finite(target) or target%1~=0 or target<1 or target>items
        or not A.finite(sweep) or sweep<=0 then return nil end
    local symbols=m:symbols()
    if type(symbols)~="table" or #symbols~=items*stages then return nil end
    -- Verify the current native stage has a complete actual symbol set.
    for i=(stage-1)*items+1,stage*items do
        local v=symbols[i]
        if not A.finite(v) or v%1~=0 or v<1 or v>items*stages then return nil end
    end
    id.stage,id.target=stage,target
    return id
end
function A.state(m) return m:state(),m:current_stage() end
function A.clock()
    local tm=Managers.time
    return tm and tm:has_timer("gameplay") and tm:time("gameplay") or nil
end
return A
