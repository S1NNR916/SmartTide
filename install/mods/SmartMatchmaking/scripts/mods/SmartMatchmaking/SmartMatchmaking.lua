local mod = get_mod("SmartMatchmaking")
local unpack_values = table.unpack or unpack
local VERSION = "1.3.6"
local MAX_LINES = 3000
local MAX_ATTEMPT_LINES = 400
local MAX_OBJECTIVES = 8
local U = "UNKNOWN"
local enabled = mod:get("capture_enabled") ~= false and not mod._sf133_migrate_disabled
local clock, sequence, attempt_id, capture_lines, attempt_lines = 0, 0, 0, 0, 0
local active, selected, running, next_sample, last_objectives, last_state, last_roster, last_roster_party, last_vote
local capture_started, pending_run, local_phase = false, nil, "UNKNOWN"
local hook_count, diagnostic_errors, suppressed = 0, 0, 0
local schema_last = {}
local activity_set = {splash_screen=true,title_screen=true,main_menu=true,loading=true,onboarding=true,hub=true,cinematic=true,matchmaking=true,mission=true,training_grounds=true,end_of_round=true}
local state_set = {MATCHMAKING_IN_PROGRESS=true,GAME_SESSION_IN_PROGRESS=true,ACCEPTANCE_VOTE_IN_PROGRESS=true,CANCELLED=true,COMPLETED=true,FAILED=true,ONGOING=true,COMPLETED_ACCEPTED=true,COMPLETED_REJECTED=true,FAILED_TIMEOUT=true,READY=true,PENDING=true,SUCCESS=true,STARTED=true,IN_PROGRESS=true,IDLE=true,COMPLETE=true,ENDED=true}
local boot_set = {idle=true,fetchingserverdetails=true,handshake=true,searching=true,joining=true,ready=true,failed=true}
local vote_set = {start_matchmaking=true,accept_matchmaking=true,mission_vote_matchmaking_immaterium=true,internal_vote_mission_matchmaking_immaterium=true,ONGOING=true,COMPLETED_ACCEPTED=true,COMPLETED_REJECTED=true,FAILED_TIMEOUT=true,CANCELLED=true}
local reason_set = {CANCELLED=true,MATCHMAKING_CANCELLED=true,NO_CHARACTER_SELECTED=true,INVALID_INVITE_CODE=true,PARTY_FULL=true,PARTY_RESET=true,UNDEFINED_ERROR=true,DISCONNECTED_FROM_HOST=true,empty_ticket=true,failed_fetching_server_details=true,missing_cert=true,server_mismatch=true,mission_not_found=true,failed_handshake=true,failed_handshake_timeout=true,failed_found_no_lobby=true,failed_joining_lobby=true}
local social_reason_set = {}
for _, suffix in ipairs({"same_party","invite_pending","party_full","you_are_in_matchmaking","player_in_matchmaking","you_are_in_mission","player_in_mission"}) do social_reason_set["loc_social_party_join_rejection_reason_"..suffix] = true end
local tabs = {[1]="FRIENDS",[2]="RECENT",[3]="HUB",[4]="INVITES",[5]="BLOCKED"}
local function pack(...) return {n=select("#", ...), ...} end
local function obj(v) return type(v)=="table" or type(v)=="userdata" end
local function field(t,k) if obj(t) then return t[k] end end
local function call(t,k,...)
    local f=field(t,k)
    if type(f)=="function" then local ok,v=pcall(f,t,...); if ok then return v end end
end
local function finite(v) return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge end
local function number(v)
    if type(v)=="string" and #v<=32 and v:match("^[%d%.%-+eE]+$") then v=tonumber(v) end
    if finite(v) and math.abs(v)<=1e15 then return v end
end
local function count(v) v=number(v); if v and v>=0 and v<=10000 and v%1==0 then return v end end
local function enum(v,set) if type(v)=="string" and set[v] then return v end; return U end
local function status(v) if v=="" then return "EMPTY" end; return enum(v,state_set) end
local function reason(v) if v==nil then return "UNSPECIFIED" end; return enum(v,reason_set) end
local function scalar(v)
    if type(v)=="boolean" then return v and "true" or "false" end
    if finite(v) then return string.format("%.6g",v) end
    if type(v)=="string" and #v<=180 and v:match("^[%w_%.%-]+$") then return v end
    return U
end
local function native_name(v)
    if type(v)=="string" and #v<=120 and v:match("^[a-z][a-z0-9_]*$") then return v end
    return U
end
local mission_modes = {coop_complete_objective=true,expedition=true,survival=true}
local mode_activity = {hub="hub",hub_singleplay="hub",training_grounds="training_grounds",shooting_range="training_grounds",prologue="prologue",prologue_hub="prologue_hub"}
local function classify_local()
    local state=Managers and Managers.state; local gm=field(state,"game_mode")
    local mode=native_name(call(gm,"game_mode_name"))
    local presence=enum(call(gm,"presence_name"),activity_set)
    local activity=U
    if call(gm,"is_prologue_hub")==true then activity="prologue_hub"
    elseif call(gm,"is_prologue")==true then activity="prologue"
    elseif call(gm,"is_social_hub")==true then activity="hub"
    elseif mission_modes[mode] then activity="mission"
    elseif mode_activity[mode] then activity=mode_activity[mode] end
    return state,mode,activity,presence
end
local function line_fields(fields)
    local keys={}; for k in pairs(fields or {}) do keys[#keys+1]=k end; table.sort(keys)
    local parts={}; for _,k in ipairs(keys) do parts[#parts+1]=k.."="..scalar(fields[k]) end
    return table.concat(parts,"|")
end
local function emit(event,fields,force)
    if not enabled and not force then return end
    if capture_lines>=MAX_LINES or (active and attempt_lines>=MAX_ATTEMPT_LINES and not force) then suppressed=suppressed+1; return end
    sequence=sequence+1; capture_lines=capture_lines+1; if active then attempt_lines=attempt_lines+1 end
    local line=string.format("SMM_DIAG|v=%s|seq=%d|attempt=%d|t=%.3f|event=%s",VERSION,sequence,active and active.id or 0,clock,event)
    local tail=line_fields(fields)
    if tail~="" then line=line.."|"..tail end
    if Log and type(Log.info)=="function" then Log.info("SmartMatchmaking","%s",line) else mod:info("%s",line) end
end
local function protected(tag,fn,...)
    local ok=pcall(fn,...)
    if not ok then
        diagnostic_errors=diagnostic_errors+1
        if diagnostic_errors<=10 then pcall(emit,"DIAG_ERROR",{where=tag,count=diagnostic_errors}) end
    end
end
local function party_manager() return Managers and Managers.party_immaterium end
local function account_id(v)
    if type(v)=="string" and v~="" and v~="no_account_id" then return v end
end
local function party_snapshot(pm,native_party)
    pm=pm or party_manager()
    local local_id=account_id(call(call(pm,"get_myself"),"unique_id"))
    local result={size=U,known=false,local_id=local_id}
    local p=native_party or call(field(pm,"_party_connection"),"party")
    local members=field(p,"members")
    if type(members)~="table" or not local_id or #members<1 or #members>4 then return result end
    local ids={}
    for i=1,#members do
        local id=account_id(field(members[i],"account_id"))
        if not id or ids[id] then return result end
        ids[id]=true
    end
    if not ids[local_id] then return result end
    ids[local_id]=nil
    local party_id=field(p,"party_id")
    if type(party_id)=="string" and party_id~="" then result.party=party_id end
    result.size=#members; result.known=true; result.ids=ids
    return result
end
local function cohort_fields(p)
    local f={party_size=p.size,party_known=p.known,original_size=U,original_teammates_retained=U,original_teammates_missing=U,party_changed=U}
    if active and active.origin and active.origin.known and p.known then
        local origin=active.origin; local kept,missing=0,0
        for id in pairs(origin.ids) do if p.ids[id] then kept=kept+1 else missing=missing+1 end end
        f.original_size=origin.size; f.original_teammates_retained=kept; f.original_teammates_missing=missing
        if type(origin.party)=="string" and type(p.party)=="string" then f.party_changed=origin.party~=p.party end
    end
    return f
end
local function finish(why)
    if not active then return end
    local f=cohort_fields(party_snapshot()); f.reason=why; f.route=active.route; f.duration_s=clock-active.started
    f.hotjoin_ticket_requested=active.hotjoin==true; f.sync_seen=active.sync==true; f.local_gameplay_seen=active.play==true; f.suppressed=suppressed
    emit("ATTEMPT_END",f,true)
    active=nil; running=nil; pending_run=nil; next_sample=nil; attempt_lines=0; last_state=nil; last_roster=nil; last_roster_party=nil; last_vote=nil; last_objectives=nil; schema_last={}
end
local function begin(route,extra)
    if active then finish("NEW_NATIVE_REQUEST") end
    attempt_id=attempt_id+1; attempt_lines=0
    active={id=attempt_id,route=route,origin=party_snapshot(),started=clock}
    last_state=nil; last_roster=nil; last_roster_party=active.origin; last_vote=nil; last_objectives=nil
    local f=cohort_fields(active.origin); f.route=route; f.required_slots=active.origin.size
    for k,v in pairs(extra or {}) do f[k]=v end
    emit("ATTEMPT_BEGIN",f)
end
local function ensure(route) if not active then begin(route) end end
local function cached_presence(info)
    local entry=field(field(info,"_presence"),"_immaterium_entry")
    local kv=field(entry,"key_values")
    local function get(k) return field(field(kv,k),"value") end
    local updated=field(entry,"last_update")
    local initialized=finite(updated) and updated>=0
    local f={activity=U,online=U,remote_party_size=U,remote_mission_members=U,remote_free_slots=U,capacity_for_whole_party=U,capacity_semantics="CACHED_ESTIMATE",previous_companion=field(info,"_last_time_played_with")~=nil,cache_present=type(entry)=="table",cache_initialized=initialized}
    if not initialized then return f end
    f.activity=enum(get("activity_id"),activity_set)
    local online=field(entry,"status")
    if online=="ONLINE" or online=="OFFLINE" then f.online=online=="ONLINE" end
    local np=count(get("num_party_members")); local nm=count(get("num_mission_members"))
    if np and np>=1 and np<=4 then f.remote_party_size=np end
    if nm and nm>=1 and nm<=4 then f.remote_mission_members=nm end
    local used=f.activity=="mission" and f.online==true and nm or nil
    if used and used>=1 and used<=4 then
        f.remote_free_slots=4-used
        local p=party_snapshot(); if p.known then f.capacity_for_whole_party=(4-used)>=p.size end
    end
    return f
end
local function safe_mission_params(id)
    local f={route="MISSION_BOARD"}
    if type(id)=="string" and id:sub(1,3)=="qp:" then
        f.route="QUICKPLAY"
        for entry in id:sub(4):gmatch("[^|]+") do
            local k,v=entry:match("^([a-z]+)=(.+)$")
            if k=="challenge" or k=="resistance" then f[k]=number(v) or U
            elseif k=="auric" then if v=="true" then f.auric=true elseif v=="false" then f.auric=false else f.auric=U end
            elseif entry=="auric" then f.auric=true end
        end
    end
    return f
end
local schema_keys={"status","state","matchmaking_status","isHotJoin","is_hot_join","hotJoin","hot_join","isBackfill","is_backfill","isMissionInProgress","is_mission_in_progress","joinInProgress","join_in_progress","inProgress","in_progress","gameStarted","game_started","missionStarted","mission_started","startedAt","started_at","startTime","start_time","gameStartTime","game_start_time","missionStartTime","mission_start_time","elapsed","elapsedTime","elapsed_time","elapsedSeconds","elapsed_seconds","remainingTime","remaining_time","remainingSeconds","remaining_seconds","started","startTimestamp","start_timestamp","missionElapsedTime","mission_elapsed_time","gameTime","game_time","progress","progression","missionProgress","mission_progress","objectiveProgress","objective_progress","stage","objectiveStage","objective_stage","stageCount","stage_count","backfillWanted","backfill_wanted","backfillAllowed","backfill_allowed","playerCount","player_count","participantCount","participant_count","numPlayers","num_players","maxPlayers","max_players","availableSlots","available_slots","challenge","resistance","auric","start_game_time","end_game_time","expiry_game_time","start","expiry"}
local schema_value_set={challenge=true,resistance=true,auric=true,start_game_time=true,end_game_time=true,expiry_game_time=true}
local schema_set={}; for _,k in ipairs(schema_keys) do schema_set[k]=true end
local function schema(t,path,phase)
    local f={path=path,phase=phase,assignment_observation=active and active.assigned and "ASSIGNED" or "NOT_OBSERVED",present=type(t)=="table",known_fields=0,other_fields=0,progress_semantics="UNVERIFIED",board_times_not_mission_age=true}
    if type(t)=="table" then
        for k in pairs(t) do if schema_set[k] then f.known_fields=f.known_fields+1 else f.other_fields=f.other_fields+1 end end
        for _,k in ipairs(schema_keys) do
            local v=rawget(t,k)
            if v~=nil then
                local n=number(v)
                if k=="status" or k=="state" or k=="matchmaking_status" then f["data_"..k]=status(v)
                elseif schema_value_set[k] and (type(v)=="boolean" or n~=nil) then if type(v)=="boolean" then f["data_"..k]=v else f["data_"..k]=n end
                elseif schema_value_set[k] and (v=="true" or v=="false") then f["data_"..k]=v=="true"
                else f["data_"..k]="PRESENT_"..type(v):upper() end
            end
        end
        local p=rawget(t,"participants"); if type(p)=="table" then f.participants_array_count=#p end
    end
    local signature=line_fields(f)
    if schema_last[path]~=signature then schema_last[path]=signature; emit("SCHEMA",f) end
end
local function mission_data_schema(data,phase)
    local decoded=data
    if type(data)=="string" and #data<=131072 and cjson and type(cjson.decode)=="function" then
        local ok,v=pcall(cjson.decode,data); decoded=ok and v or nil
    end
    schema(decoded,"party_mission_data",phase)
    if type(decoded)=="table" then schema(rawget(decoded,"mission"),"party_mission_data_mission",phase) end
end
local function observe_assignment(session, source)
    if active and not active.assigned and type(session) == "string" and session ~= "" then
        active.assigned = true
        emit("SESSION_ASSIGNED", {source=source, mission_age_proven=false})
    end
end
local function party_state(pm)
    local gs=call(pm,"party_game_state")
    if type(gs)~="table" then return end
    local st=gs.status
    if not active and (st=="MATCHMAKING_IN_PROGRESS" or st=="ACCEPTANCE_VOTE_IN_PROGRESS" or st=="GAME_SESSION_IN_PROGRESS") then ensure("PARTY_NATIVE") end
    if not active then return end
    if st=="GAME_SESSION_IN_PROGRESS" then
        observe_assignment(field(field(gs,"game_session"),"game_session_id"),"PARTY_GAME_STATE")
    end
    local p=gs.params; local m=gs.matchmaking
    local phase=active.play and "AFTER_GAMEPLAY_ENTER" or "BEFORE_GAMEPLAY"
    local f=cohort_fields(party_snapshot(pm)); f.state=status(st); f.matchmaking_status=status(field(m,"matchmaking_status")); f.private_session=U
    local private=field(p,"private_session"); if private==true or private=="true" then f.private_session=true elseif private==false or private=="false" then f.private_session=false end
    local key=line_fields(f)
    if key~=last_state then
        last_state=key; emit("PARTY_GAME_STATE",f)
    end
    schema(gs,"party_game_state",phase)
    schema(m,"party_matchmaking",phase)
    schema(field(gs,"game_session"),"party_game_session",phase)
    schema(p,"party_params",phase)
    mission_data_schema(field(p,"mission_data"),phase)
end
local function roster_changed(previous,current)
    if not previous or not previous.known or not current.known or previous.local_id~=current.local_id then return U end
    if previous.size~=current.size then return true end
    for id in pairs(previous.ids) do
        if not current.ids[id] then return true end
    end
    return false
end
local function roster(pm,event)
    if not active then return end
    local current=party_snapshot(pm,event)
    local changed=roster_changed(last_roster_party,current)
    last_roster_party=current
    local f=cohort_fields(current); local key=line_fields(f)
    if key~=last_roster or changed==true then
        last_roster=key; f.roster_composition_changed=changed; emit("PARTY_ROSTER",f)
    end
end
local objective_event_types = {None=true, mid_event=true, end_event=true}
-- Mission stage observer: native active objective identity plus reviewed documented main-event routes.
-- Optional catalog.numbered schema: evidence_status, total_stages, level, by_objective, optional, stages.
-- No cooperative ordinal entry is admitted from partial traces or audio state labels.
local stage_catalog = {["cm_archives"]={["evac_headers"]={["objective_cm_archives_absconditum_escape"]="loc_objective_cm_archives_absconditum_escape_header"},["mode"]="coop_complete_objective",["phases"]={["objective_cm_archives_absconditum_collect_data"]="FINALE",["objective_cm_archives_absconditum_escape"]="EVACUATION",["objective_cm_archives_absconditum_printing_progress"]="FINALE",["objective_cm_archives_absconditum_start_printing"]="FINALE",["objective_cm_archives_basement"]="MID_EVENT",["objective_cm_archives_basement_first_lockdown"]="MID_EVENT",["objective_cm_archives_basement_mid_section"]="MID_EVENT",["objective_cm_archives_basement_second_lockdown"]="MID_EVENT",["objective_cm_archives_basement_second_mid_section"]="MID_EVENT",["objective_cm_archives_control_end_event"]="FINALE"},["template"]="cm_archives"},["cm_habs"]={["evac_headers"]={},["mode"]="coop_complete_objective",["phases"]={["objective_cm_habs_hab_b_interrogators"]="FINALE",["objective_cm_habs_scan_hab_a"]="MID_EVENT"},["template"]="cm_habs"},["cm_raid"]={["evac_headers"]={["objective_cm_raid_escape"]="loc_objective_cm_raid_escape_header"},["mode"]="coop_complete_objective",["phases"]={["objective_cm_raid_control_drug_lab"]="FINALE",["objective_cm_raid_decode_refraction_field"]="FINALE",["objective_cm_raid_escape"]="EVACUATION",["objective_cm_raid_obscura_survive"]="MID_EVENT"},["template"]="cm_raid"},["core_research"]={["evac_headers"]={["objective_core_research_extract"]="loc_objective_core_research_extract_header"},["mode"]="coop_complete_objective",["phases"]={["objective_core_research_excavation_cables"]="FINALE",["objective_core_research_excavation_decode"]="FINALE",["objective_core_research_excavation_luggables"]="FINALE",["objective_core_research_extract"]="EVACUATION",["objective_core_research_reactivate_transistors"]="FINALE",["objective_core_research_repair_transistor"]="FINALE"},["template"]="core_research"},["dm_forge"]={["evac_headers"]={["objective_dm_forge_extract"]="loc_objective_dm_forge_extract_header"},["mode"]="coop_complete_objective",["phases"]={["objective_dm_forge_clear"]="FINALE",["objective_dm_forge_destroy_corruptor_total"]="FINALE",["objective_dm_forge_extract"]="EVACUATION",["objective_dm_forge_hold_position"]="FINALE",["objective_dm_forge_reactivate_smelter"]="FINALE",["objective_dm_forge_survive"]="FINALE",["objective_dm_forge_wait_for_elevator"]="MID_EVENT"},["template"]="dm_forge"},["dm_propaganda"]={["evac_headers"]={["objective_dm_propaganda_extract"]="loc_objective_dm_propaganda_extract_header"},["mode"]="coop_complete_objective",["phases"]={["objective_dm_propaganda_activate_first_bridge"]="FINALE",["objective_dm_propaganda_activate_second_bridge"]="FINALE",["objective_dm_propaganda_demolition_a"]="FINALE",["objective_dm_propaganda_demolition_b"]="FINALE",["objective_dm_propaganda_demolition_first"]="FINALE",["objective_dm_propaganda_extract"]="EVACUATION",["objective_dm_propaganda_override_antenna_one"]="FINALE",["objective_dm_propaganda_override_antenna_two"]="FINALE",["objective_dm_propaganda_power_door"]="MID_EVENT",["objective_dm_propaganda_reach_second_floor"]="FINALE",["objective_dm_propaganda_rotate_antenna_three"]="FINALE",["objective_dm_propaganda_rotate_antenna_two"]="FINALE",["objective_dm_propaganda_stop_fan"]="MID_EVENT",["objective_dm_propaganda_survive"]="FINALE"},["template"]="dm_propaganda"},["dm_rise"]={["evac_headers"]={["objective_dm_rise_escape"]="loc_objective_dm_rise_escape_header"},["mode"]="coop_complete_objective",["phases"]={["objective_dm_rise_demo_floor_one"]="FINALE",["objective_dm_rise_demo_floor_two"]="FINALE",["objective_dm_rise_enter_platform_two"]="FINALE",["objective_dm_rise_escape"]="EVACUATION",["objective_dm_rise_lockdown"]="MID_EVENT",["objective_dm_rise_lockdown_two"]="MID_EVENT",["objective_dm_rise_power_trains"]="MID_EVENT",["objective_dm_rise_survive"]="FINALE",["objective_dm_rise_survive_two"]="FINALE"},["template"]="dm_rise"},["dm_stockpile"]={["evac_headers"]={["objective_dm_stockpile_escape"]="loc_objective_dm_stockpile_escape_header"},["mode"]="coop_complete_objective",["phases"]={["objective_dm_stockpile_corruptor_event"]="FINALE",["objective_dm_stockpile_escape"]="EVACUATION",["objective_dm_stockpile_purge_system"]="FINALE",["objective_dm_stockpile_wait_elevator"]="MID_EVENT",["objective_dm_stockpile_wait_purge"]="FINALE"},["template"]="dm_stockpile"},["exp_wastes"]={["evac_headers"]={},["mode"]="expedition",["phases"]={},["template"]="expedition_loading"},["fm_armoury"]={["evac_headers"]={["objective_fm_armoury_reach_valkyrie"]="loc_objective_fm_armoury_reach_valkyrie_header"},["mode"]="coop_complete_objective",["phases"]={["objective_fm_armoury_activate_beacon"]="FINALE",["objective_fm_armoury_clear_area"]="FINALE",["objective_fm_armoury_confirm_intel"]="MID_EVENT",["objective_fm_armoury_gauntlet_secure_intel"]="MID_EVENT",["objective_fm_armoury_gauntlet_start"]="MID_EVENT",["objective_fm_armoury_open_roof"]="FINALE",["objective_fm_armoury_reach_valkyrie"]="EVACUATION",["objective_fm_armoury_survive_final"]="FINALE",["objective_fm_armoury_wait_for_roof"]="FINALE"},["template"]="fm_armoury"},["fm_cargo"]={["evac_headers"]={["objective_fm_cargo_reach_valkyrie"]="loc_objective_fm_cargo_reach_valkyrie_header"},["mode"]="coop_complete_objective",["phases"]={["objective_fm_cargo_activate_beacon"]="FINALE",["objective_fm_cargo_clear_area"]="FINALE",["objective_fm_cargo_decode"]="MID_EVENT",["objective_fm_cargo_destroy_aa_guns"]="FINALE",["objective_fm_cargo_reach_valkyrie"]="EVACUATION",["objective_fm_cargo_survive_final"]="FINALE"},["template"]="fm_cargo"},["fm_resurgence"]={["evac_headers"]={["objective_fm_resurgence_extract"]="loc_objective_fm_resurgence_extract_header"},["mode"]="coop_complete_objective",["phases"]={["objective_fm_resurgence_extract"]="EVACUATION"},["template"]="fm_resurgence"},["hm_cartel"]={["evac_headers"]={["objective_hm_cartel_extract"]="loc_objective_hm_cartel_extract_header"},["mode"]="coop_complete_objective",["phases"]={["objective_hm_cartel_deactivate_second_protocol"]="FINALE",["objective_hm_cartel_extract"]="EVACUATION",["objective_hm_cartel_first_interact_deactivate_second_protocol"]="FINALE",["objective_hm_cartel_plant_misinformation_data"]="FINALE",["objective_hm_cartel_scan_bodies"]="MID_EVENT",["objective_hm_cartel_second_interact_deactivate_second_protocol"]="FINALE",["objective_hm_cartel_wait_elevator"]="MID_EVENT"},["template"]="hm_cartel"},["hm_complex"]={["evac_headers"]={["objective_hm_complex_escape"]="loc_objective_hm_complex_escape_header"},["mode"]="coop_complete_objective",["phases"]={["objective_hm_complex_elevator_event_survive"]="MID_EVENT",["objective_hm_complex_escape"]="EVACUATION",["objective_hm_complex_final_event_running"]="FINALE"},["template"]="hm_complex"},["hm_strain"]={["evac_headers"]={["objective_hm_strain_extract"]="loc_objective_hm_strain_extract_header"},["mode"]="coop_complete_objective",["phases"]={["objective_hm_strain_call_elevator"]="MID_EVENT",["objective_hm_strain_demo_one"]="MID_EVENT",["objective_hm_strain_demo_two"]="MID_EVENT",["objective_hm_strain_extract"]="EVACUATION",["objective_hm_strain_override_pressure"]="FINALE",["objective_hm_strain_override_pressure_2"]="FINALE",["objective_hm_strain_override_pressure_3"]="FINALE",["objective_hm_strain_survive"]="MID_EVENT",["objective_hm_strain_wait_elevator"]="MID_EVENT"},["template"]="hm_strain"},["km_enforcer"]={["evac_headers"]={},["mode"]="coop_complete_objective",["phases"]={["objective_km_enforcer_eliminate_target"]="FINALE",["objective_km_enforcer_twins_eliminate_twins"]="FINALE",["objective_km_enforcer_wait_for_mechanism"]="MID_EVENT"},["template"]="km_enforcer"},["km_enforcer_twins"]={["evac_headers"]={},["mode"]="coop_complete_objective",["phases"]={["objective_km_enforcer_eliminate_target"]="FINALE",["objective_km_enforcer_twins_eliminate_twins"]="FINALE",["objective_km_enforcer_wait_for_mechanism"]="MID_EVENT"},["template"]="km_enforcer"},["km_heresy"]={["evac_headers"]={},["mode"]="coop_complete_objective",["phases"]={["objective_km_heresy_disrupt_ritual"]="FINALE",["objective_km_heresy_eliminate_target"]="FINALE",["objective_km_heresy_kill_monster"]="FINALE",["objective_km_heresy_kill_summoners"]="FINALE",["objective_km_heresy_survive_mid"]="MID_EVENT"},["template"]="km_heresy"},["km_station"]={["evac_headers"]={},["mode"]="coop_complete_objective",["phases"]={["objective_km_station_decoder"]="MID_EVENT",["objective_km_station_eliminate_target"]="FINALE"},["template"]="km_station"},["lm_cooling"]={["evac_headers"]={["objective_lm_cooling_escape"]="loc_objective_lm_cooling_escape_header"},["mode"]="coop_complete_objective",["phases"]={["objective_lm_cooling_clear"]="FINALE",["objective_lm_cooling_decrypt"]="MID_EVENT",["objective_lm_cooling_escape"]="EVACUATION",["objective_lm_cooling_machine"]="FINALE",["objective_lm_cooling_reactor"]="FINALE",["objective_lm_cooling_wait"]="FINALE"},["template"]="lm_cooling"},["lm_rails"]={["evac_headers"]={["objective_lm_rails_escape_valkyrie"]="loc_objective_lm_rails_escape_valkyrie_header"},["mode"]="coop_complete_objective",["phases"]={["objective_lm_rails_collect_cargo"]="FINALE",["objective_lm_rails_escape_valkyrie"]="EVACUATION",["objective_lm_rails_hack_door"]="MID_EVENT"},["template"]="lm_rails"},["lm_scavenge"]={["evac_headers"]={["objective_lm_scavenge_escape"]="loc_objective_lm_scavenge_escape_header"},["mode"]="coop_complete_objective",["phases"]={["objective_lm_scavenge_decrypt"]="MID_EVENT",["objective_lm_scavenge_deposit_assets"]="FINALE",["objective_lm_scavenge_escape"]="EVACUATION"},["template"]="lm_scavenge"},["op_no_mans_land"]={["evac_headers"]={["objective_op_no_mans_reach_valkyrie"]="loc_objective_op_no_mans_reach_valkyrie_header"},["mode"]="coop_complete_objective",["phases"]={["objective_op_no_mans_reach_valkyrie"]="EVACUATION"},["template"]="op_no_mans_land"},["op_train"]={["evac_headers"]={["objective_flash_train_extract"]="loc_objective_op_extract_header"},["mode"]="coop_complete_objective",["phases"]={["objective_flash_train_extract"]="EVACUATION"},["template"]="op_train"},["psykhanium"]={["evac_headers"]={},["mode"]="survival",["phases"]={},["template"]="psykhanium"},["spillway"]={["evac_headers"]={},["mode"]="coop_complete_objective",["phases"]={},["template"]="spillway"}}
-- BEGIN REVIEWED_ROUTE_132 (generated by build_132.py)
stage_catalog["cm_archives"].numbered={["by_objective"]={["objective_cm_archives_absconditum_collect_data"]=4,["objective_cm_archives_absconditum_escape"]=5,["objective_cm_archives_absconditum_printing_progress"]=4,["objective_cm_archives_absconditum_start_printing"]=4,["objective_cm_archives_archives_deep"]=3,["objective_cm_archives_archives_upper"]=3,["objective_cm_archives_basement"]=2,["objective_cm_archives_basement_deactivate_alarm"]=2,["objective_cm_archives_basement_first_lockdown"]=2,["objective_cm_archives_basement_mid_section"]=2,["objective_cm_archives_basement_second_lockdown"]=2,["objective_cm_archives_basement_second_mid_section"]=2,["objective_cm_archives_basement_start"]=2,["objective_cm_archives_control_end_event"]=4,["objective_cm_archives_outside"]=1},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_cm_archives_absconditum_collect_data"]="loc_objective_cm_archives_absconditum_collect_data_header",["objective_cm_archives_absconditum_escape"]="loc_objective_cm_archives_absconditum_escape_header",["objective_cm_archives_absconditum_printing_progress"]="loc_objective_cm_archives_absconditum_printing_progress_header",["objective_cm_archives_absconditum_start_printing"]="loc_objective_cm_archives_absconditum_start_printing_header",["objective_cm_archives_archives_deep"]="loc_objective_cm_archives_archives_deep_header",["objective_cm_archives_archives_upper"]="loc_objective_cm_archives_archives_upper_header",["objective_cm_archives_basement"]="loc_objective_cm_archives_basement_header",["objective_cm_archives_basement_deactivate_alarm"]="loc_objective_cm_archives_basement_deactivate_alarm_header",["objective_cm_archives_basement_first_lockdown"]="loc_objective_cm_archives_basement_first_lockdown_header",["objective_cm_archives_basement_mid_section"]="loc_objective_cm_archives_basement_mid_section_header",["objective_cm_archives_basement_second_lockdown"]="loc_objective_cm_archives_basement_second_lockdown_header",["objective_cm_archives_basement_second_mid_section"]="loc_objective_cm_archives_basement_second_mid_section_header",["objective_cm_archives_basement_start"]="loc_objective_cm_archives_basement_start_header",["objective_cm_archives_control_end_event"]="loc_objective_cm_archives_control_end_event_header",["objective_cm_archives_outside"]="loc_objective_cm_archives_outside_header"},["level"]="content/levels/throneside/missions/mission_cm_archives",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dostęp do archiwum"},{["name"]="Wentylacja"},{["name"]="Głębokie archiwum"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="cm_archives",["total_stages"]=5}
stage_catalog["cm_habs"].numbered={["by_objective"]={["objective_cm_habs_b_wait"]=4,["objective_cm_habs_cross_street"]=1,["objective_cm_habs_find_first"]=1,["objective_cm_habs_hab_b_interrogators"]=4,["objective_cm_habs_lobby_gate"]=1,["objective_cm_habs_scan_hab_a"]=2,["objective_cm_habs_to_deck"]=5,["objective_cm_habs_to_pipe"]=3},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_cm_habs_b_wait"]="loc_objective_cm_habs_b_wait_poison_header",["objective_cm_habs_cross_street"]="loc_objective_cm_habs_cross_street_header",["objective_cm_habs_find_first"]="loc_objective_cm_habs_find_first_header",["objective_cm_habs_hab_b_interrogators"]="loc_objective_cm_habs_hab_b_interrogators_header",["objective_cm_habs_lobby_gate"]="loc_objective_cm_habs_lobby_gate_header",["objective_cm_habs_scan_hab_a"]="loc_objective_cm_habs_scan_hab_a_header",["objective_cm_habs_to_deck"]="loc_objective_cm_habs_to_deck_header",["objective_cm_habs_to_pipe"]="loc_objective_cm_habs_to_pipe_header"},["level"]="content/levels/transit/missions/mission_cm_habs",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dostęp do Hab Dreyko"},{["name"]="Skanowanie"},{["name"]="Dotarcie do drzewa"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="cm_habs",["total_stages"]=5}
stage_catalog["cm_raid"].numbered={["by_objective"]={["objective_cm_raid_control_drug_lab"]=4,["objective_cm_raid_decode_refraction_field"]=4,["objective_cm_raid_destroy_filtration_tanks"]=4,["objective_cm_raid_escape"]=5,["objective_cm_raid_filtration_tank_final_destruction"]=4,["objective_cm_raid_find_drug_lab"]=3,["objective_cm_raid_find_obscura_den"]=1,["objective_cm_raid_obscura_breaching_charge"]=2,["objective_cm_raid_obscura_den_decode_stage_two"]=2,["objective_cm_raid_obscura_exit"]=2,["objective_cm_raid_obscura_progress_cellar"]=2,["objective_cm_raid_obscura_survive"]=2,["objective_cm_raid_progress_second_floor"]=4,["objective_cm_raid_progress_third_floor"]=4,["objective_cm_raid_start"]=1},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_cm_raid_control_drug_lab"]="loc_objective_cm_raid_drug_lab_header",["objective_cm_raid_decode_refraction_field"]="loc_objective_cm_raid_decode_refraction_field_header",["objective_cm_raid_destroy_filtration_tanks"]="loc_objective_cm_raid_destroy_filtration_tanks_header",["objective_cm_raid_escape"]="loc_objective_cm_raid_escape_header",["objective_cm_raid_filtration_tank_final_destruction"]="loc_objective_cm_raid_filtration_tank_final_destruction_header",["objective_cm_raid_find_drug_lab"]="loc_objective_cm_raid_find_drug_lab_header",["objective_cm_raid_find_obscura_den"]="loc_objective_cm_raid_find_obscura_den_header",["objective_cm_raid_obscura_breaching_charge"]="loc_objective_cm_raid_obscura_breaching_charge_header",["objective_cm_raid_obscura_den_decode_stage_two"]="loc_objective_cm_raid_obscura_den_decode_header",["objective_cm_raid_obscura_exit"]="loc_objective_cm_raid_obscura_exit_header",["objective_cm_raid_obscura_progress_cellar"]="loc_objective_cm_raid_obscura_progress_cellar_header",["objective_cm_raid_obscura_survive"]="loc_objective_cm_raid_obscura_survive_header",["objective_cm_raid_progress_second_floor"]="loc_objective_cm_raid_progress_second_floor_header",["objective_cm_raid_progress_third_floor"]="loc_objective_cm_raid_progress_third_floor_header",["objective_cm_raid_start"]="loc_objective_cm_raid_start_header"},["level"]="content/levels/entertainment/missions/mission_cm_raid",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do kryjówki"},{["name"]="Kryjówka"},{["name"]="Dotarcie do laboratorium"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="cm_raid",["total_stages"]=5}
stage_catalog["core_research"].numbered={["by_objective"]={["objective_core_research_activate_transistors"]=2,["objective_core_research_auxiliary_gen"]=4,["objective_core_research_auxiliary_gen_timer"]=4,["objective_core_research_break_ice"]=3,["objective_core_research_climb_machine"]=3,["objective_core_research_enable_machine"]=3,["objective_core_research_enter_machine"]=3,["objective_core_research_excavation_cables"]=4,["objective_core_research_excavation_decode"]=4,["objective_core_research_excavation_luggables"]=4,["objective_core_research_excavation_produce_steel_stage_01"]=4,["objective_core_research_excavation_produce_steel_stage_02"]=4,["objective_core_research_excavation_produce_steel_stage_03"]=4,["objective_core_research_excavation_produce_steel_stage_04"]=4,["objective_core_research_excavation_start_conveyor"]=4,["objective_core_research_extract"]=5,["objective_core_research_heatshields"]=4,["objective_core_research_heatshields_fake"]=4,["objective_core_research_heatshields_ice"]=4,["objective_core_research_leave_research"]=3,["objective_core_research_locate_power_central"]=1,["objective_core_research_mid_event_dummy"]=2,["objective_core_research_reach_research"]=3,["objective_core_research_reactivate_transistors"]=2,["objective_core_research_repair_transistor"]=2,["objective_core_research_ride_transport"]=3,["objective_core_research_start"]=1,["objective_core_research_transfer_power"]=2,["objective_core_research_transfer_power2"]=2},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_core_research_activate_transistors"]="loc_objective_core_research_activate_transistors_header",["objective_core_research_auxiliary_gen"]="loc_objective_core_research_auxiliary_gen_header",["objective_core_research_auxiliary_gen_timer"]="loc_objective_core_research_auxiliary_gen_header",["objective_core_research_break_ice"]="loc_objective_core_research_break_ice_header",["objective_core_research_climb_machine"]="loc_objective_core_research_climb_machine_header",["objective_core_research_enable_machine"]="loc_objective_core_research_start_machine_header",["objective_core_research_enter_machine"]="loc_objective_core_research_enter_machine_header",["objective_core_research_excavation_cables"]="loc_objective_core_research_excavation_cables_header",["objective_core_research_excavation_decode"]="loc_objective_core_research_excavation_decode_header",["objective_core_research_excavation_luggables"]="loc_objective_core_research_excavation_luggable_header",["objective_core_research_excavation_produce_steel_stage_01"]="loc_objective_core_research_excavation_produce_steel_header",["objective_core_research_excavation_produce_steel_stage_02"]="loc_objective_core_research_excavation_produce_steel_header",["objective_core_research_excavation_produce_steel_stage_03"]="loc_objective_core_research_excavation_produce_steel_header",["objective_core_research_excavation_produce_steel_stage_04"]="loc_objective_core_research_excavation_produce_steel_header",["objective_core_research_excavation_start_conveyor"]="loc_objective_core_research_excavation_start_conveyor_header",["objective_core_research_extract"]="loc_objective_core_research_extract_header",["objective_core_research_heatshields"]="loc_objective_core_research_heatshields_header",["objective_core_research_heatshields_fake"]="loc_objective_core_research_heatshields_header",["objective_core_research_heatshields_ice"]="loc_objective_core_research_heatshields_ice_header",["objective_core_research_leave_research"]="loc_objective_core_research_leave_research_header",["objective_core_research_locate_power_central"]="loc_objective_core_research_locate_power_central_header",["objective_core_research_mid_event_dummy"]="loc_objective_core_research_activate_transistors_header",["objective_core_research_reach_research"]="loc_objective_core_research_reach_research_header",["objective_core_research_reactivate_transistors"]="loc_objective_core_research_reactivate_transistors_header",["objective_core_research_repair_transistor"]="loc_objective_core_research_repair_transistor_header",["objective_core_research_ride_transport"]="loc_objective_core_research_ride_transport_header",["objective_core_research_start"]="loc_objective_core_research_start_header",["objective_core_research_transfer_power"]="loc_objective_core_research_transfer_power_header",["objective_core_research_transfer_power2"]="loc_objective_core_research_transfer_power2_header"},["level"]="content/levels/void/missions/mission_core_research",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do węzła"},{["name"]="Przywrócenie zasilania"},{["name"]="Dotarcie do odlewni"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="core_research",["total_stages"]=5}
stage_catalog["dm_forge"].numbered={["by_objective"]={["objective_dm_forge_activate_smelter"]=4,["objective_dm_forge_call_elevator"]=2,["objective_dm_forge_clear"]=4,["objective_dm_forge_destroy_corruptor_a"]=4,["objective_dm_forge_destroy_corruptor_b"]=4,["objective_dm_forge_destroy_corruptor_c"]=4,["objective_dm_forge_destroy_corruptor_d"]=4,["objective_dm_forge_destroy_corruptor_total"]=4,["objective_dm_forge_extract"]=5,["objective_dm_forge_find_forge"]=3,["objective_dm_forge_find_foundry"]=3,["objective_dm_forge_find_furnace_entrance"]=1,["objective_dm_forge_hold_position"]=4,["objective_dm_forge_leave_start"]=1,["objective_dm_forge_purge_daemonic_growth"]=3,["objective_dm_forge_reactivate_smelter"]=4,["objective_dm_forge_restart_furnace_machinery"]=3,["objective_dm_forge_ride_elevator"]=2,["objective_dm_forge_survive"]=4,["objective_dm_forge_wait_for_elevator"]=2},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_dm_forge_activate_smelter"]="loc_objective_dm_forge_activate_smelter_header",["objective_dm_forge_call_elevator"]="loc_objective_dm_forge_call_elevator_header",["objective_dm_forge_clear"]="loc_objective_dm_forge_clear_header",["objective_dm_forge_destroy_corruptor_a"]="loc_objective_dm_forge_destroy_corruptor_one_header",["objective_dm_forge_destroy_corruptor_b"]="loc_objective_dm_forge_destroy_corruptor_one_header",["objective_dm_forge_destroy_corruptor_c"]="loc_objective_dm_forge_destroy_corruptor_one_header",["objective_dm_forge_destroy_corruptor_d"]="loc_objective_dm_forge_destroy_corruptor_one_header",["objective_dm_forge_destroy_corruptor_total"]="loc_objective_dm_forge_destroy_corruptor_one_header",["objective_dm_forge_extract"]="loc_objective_dm_forge_extract_header",["objective_dm_forge_find_forge"]="loc_objective_dm_forge_find_forge_header",["objective_dm_forge_find_foundry"]="loc_objective_dm_forge_find_foundry_header",["objective_dm_forge_find_furnace_entrance"]="loc_objective_dm_forge_find_furnace_entrance_header",["objective_dm_forge_hold_position"]="loc_objective_dm_forge_survive_header",["objective_dm_forge_leave_start"]="loc_objective_dm_forge_leave_start_header",["objective_dm_forge_purge_daemonic_growth"]="loc_objective_dm_forge_purge_daemonic_growth_header",["objective_dm_forge_reactivate_smelter"]="loc_objective_dm_forge_reactivate_smelter_header",["objective_dm_forge_restart_furnace_machinery"]="loc_objective_dm_forge_restart_furnace_machinery_header",["objective_dm_forge_ride_elevator"]="loc_objective_dm_forge_ride_elevator_header",["objective_dm_forge_survive"]="loc_objective_dm_forge_survive_header",["objective_dm_forge_wait_for_elevator"]="loc_objective_dm_forge_wait_for_elevator_header"},["level"]="content/levels/tank_foundry/missions/mission_dm_forge",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do windy"},{["name"]="Winda"},{["name"]="Dostęp do odlewni"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="dm_forge",["total_stages"]=5}
stage_catalog["dm_propaganda"].numbered={["by_objective"]={["objective_dm_propaganda_activate_first_bridge"]=3,["objective_dm_propaganda_activate_second_bridge"]=3,["objective_dm_propaganda_demolition_a"]=3,["objective_dm_propaganda_demolition_b"]=3,["objective_dm_propaganda_demolition_final"]=3,["objective_dm_propaganda_demolition_first"]=3,["objective_dm_propaganda_enter_dish"]=3,["objective_dm_propaganda_enter_tower"]=2,["objective_dm_propaganda_enter_trenches"]=2,["objective_dm_propaganda_extract"]=4,["objective_dm_propaganda_leave_start"]=1,["objective_dm_propaganda_navigate_dunes"]=1,["objective_dm_propaganda_override_antenna_one"]=3,["objective_dm_propaganda_override_antenna_two"]=3,["objective_dm_propaganda_power_door"]=2,["objective_dm_propaganda_reach_second_floor"]=3,["objective_dm_propaganda_rotate_antenna_one"]=3,["objective_dm_propaganda_rotate_antenna_three"]=3,["objective_dm_propaganda_rotate_antenna_two"]=3,["objective_dm_propaganda_start_shaft"]=2,["objective_dm_propaganda_stop_fan"]=2,["objective_dm_propaganda_survive"]=3},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_dm_propaganda_activate_first_bridge"]="loc_objective_dm_propaganda_activate_first_bridge_header",["objective_dm_propaganda_activate_second_bridge"]="loc_objective_dm_propaganda_activate_second_bridge_header",["objective_dm_propaganda_demolition_a"]="loc_objective_dm_propaganda_demolition_a_header",["objective_dm_propaganda_demolition_b"]="loc_objective_dm_propaganda_demolition_b_header",["objective_dm_propaganda_demolition_final"]="loc_objective_dm_propaganda_demolition_final_header",["objective_dm_propaganda_demolition_first"]="loc_objective_dm_propaganda_demolition_first_header",["objective_dm_propaganda_enter_dish"]="loc_objective_dm_propaganda_enter_dish_header",["objective_dm_propaganda_enter_tower"]="loc_objective_dm_propaganda_enter_tower_header",["objective_dm_propaganda_enter_trenches"]="loc_objective_dm_propaganda_enter_trenches_header",["objective_dm_propaganda_extract"]="loc_objective_dm_propaganda_extract_header",["objective_dm_propaganda_leave_start"]="loc_objective_dm_propaganda_leave_start_header",["objective_dm_propaganda_navigate_dunes"]="loc_objective_dm_propaganda_navigate_dunes_header",["objective_dm_propaganda_override_antenna_one"]="loc_objective_dm_propaganda_override_antenna_one_header",["objective_dm_propaganda_override_antenna_two"]="loc_objective_dm_propaganda_override_antenna_two_header",["objective_dm_propaganda_power_door"]="loc_objective_dm_propaganda_power_door_header",["objective_dm_propaganda_reach_second_floor"]="loc_objective_dm_propaganda_reach_second_floor_header",["objective_dm_propaganda_rotate_antenna_one"]="loc_objective_dm_propaganda_rotate_antenna_one_header",["objective_dm_propaganda_rotate_antenna_three"]="loc_objective_dm_propaganda_rotate_antenna_three_header",["objective_dm_propaganda_rotate_antenna_two"]="loc_objective_dm_propaganda_rotate_antenna_two_header",["objective_dm_propaganda_start_shaft"]="loc_objective_dm_propaganda_start_shaft_header",["objective_dm_propaganda_stop_fan"]="loc_objective_dm_propaganda_stop_fan_header",["objective_dm_propaganda_survive"]="loc_objective_dm_propaganda_survive_header"},["level"]="content/levels/dust/missions/mission_dm_propaganda",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do stacji"},{["name"]="Dostęp do szybu"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="dm_propaganda",["total_stages"]=4}
stage_catalog["dm_rise"].numbered={["by_objective"]={["objective_dm_rise_demo_floor_one"]=4,["objective_dm_rise_demo_floor_two"]=4,["objective_dm_rise_enter_platform"]=3,["objective_dm_rise_enter_platform_two"]=4,["objective_dm_rise_escape"]=5,["objective_dm_rise_lockdown"]=2,["objective_dm_rise_lockdown_two"]=2,["objective_dm_rise_open_depot_doors"]=2,["objective_dm_rise_open_luggables"]=2,["objective_dm_rise_power_trains"]=2,["objective_dm_rise_reach_lockdown_command"]=1,["objective_dm_rise_reach_shaft_depot"]=3,["objective_dm_rise_survive"]=4,["objective_dm_rise_survive_two"]=4},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_dm_rise_demo_floor_one"]="loc_objective_dm_rise_demo_floor_one_header",["objective_dm_rise_demo_floor_two"]="loc_objective_dm_rise_demo_floor_two_header",["objective_dm_rise_enter_platform"]="loc_objective_dm_rise_enter_platform_header",["objective_dm_rise_enter_platform_two"]="loc_objective_dm_rise_enter_platform_two_header",["objective_dm_rise_escape"]="loc_objective_dm_rise_escape_header",["objective_dm_rise_lockdown"]="loc_objective_dm_rise_lockdown_header",["objective_dm_rise_lockdown_two"]="loc_objective_dm_rise_lockdown_two_header",["objective_dm_rise_open_depot_doors"]="loc_objective_dm_rise_open_depot_doors_header",["objective_dm_rise_open_luggables"]="loc_objective_dm_rise_power_trains_header",["objective_dm_rise_power_trains"]="loc_objective_dm_rise_open_luggables_header",["objective_dm_rise_reach_lockdown_command"]="loc_objective_dm_rise_reach_lockdown_command_header",["objective_dm_rise_reach_shaft_depot"]="loc_objective_dm_rise_reach_shaft_depot_header",["objective_dm_rise_survive"]="loc_objective_dm_rise_survive_header",["objective_dm_rise_survive_two"]="loc_objective_dm_rise_survive_two_header"},["level"]="content/levels/transit/missions/mission_dm_rise",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do zajezdni"},{["name"]="Zajezdnia"},{["name"]="Dotarcie do peronów"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="dm_rise",["total_stages"]=5}
stage_catalog["dm_stockpile"].numbered={["by_objective"]={["objective_dm_stockpile_corruptor_event"]=4,["objective_dm_stockpile_enter_hq"]=1,["objective_dm_stockpile_enter_stockpile"]=3,["objective_dm_stockpile_escape"]=5,["objective_dm_stockpile_initiate_clean"]=4,["objective_dm_stockpile_purge_system"]=4,["objective_dm_stockpile_reach_elevator"]=1,["objective_dm_stockpile_ride_elevator"]=2,["objective_dm_stockpile_wait_elevator"]=2,["objective_dm_stockpile_wait_purge"]=4},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_dm_stockpile_corruptor_event"]="loc_objective_dm_stockpile_corruptor_event_header",["objective_dm_stockpile_enter_hq"]="loc_objective_dm_stockpile_enter_hq_header",["objective_dm_stockpile_enter_stockpile"]="loc_objective_dm_stockpile_enter_stockpile_header",["objective_dm_stockpile_escape"]="loc_objective_dm_stockpile_escape_header",["objective_dm_stockpile_initiate_clean"]="loc_objective_dm_stockpile_initiate_clean_header",["objective_dm_stockpile_purge_system"]="loc_objective_dm_stockpile_purge_system_header",["objective_dm_stockpile_reach_elevator"]="loc_objective_dm_stockpile_reach_elevator_header",["objective_dm_stockpile_ride_elevator"]="loc_objective_dm_stockpile_ride_elevator_header",["objective_dm_stockpile_wait_elevator"]="loc_objective_dm_stockpile_wait_elevator_header",["objective_dm_stockpile_wait_purge"]="loc_objective_dm_stockpile_wait_purge_header"},["level"]="content/levels/watertown/missions/mission_dm_stockpile",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do windy"},{["name"]="Winda"},{["name"]="Dotarcie do silosu"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="dm_stockpile",["total_stages"]=5}
stage_catalog["fm_armoury"].numbered={["by_objective"]={["objective_fm_armoury_activate_beacon"]=3,["objective_fm_armoury_brewery"]=2,["objective_fm_armoury_clear_area"]=3,["objective_fm_armoury_confirm_intel"]=1,["objective_fm_armoury_enter_black_market_area"]=2,["objective_fm_armoury_find_stims"]=3,["objective_fm_armoury_gauntlet_secure_intel"]=1,["objective_fm_armoury_gauntlet_start"]=1,["objective_fm_armoury_open_roof"]=3,["objective_fm_armoury_proceed"]=2,["objective_fm_armoury_reach_valkyrie"]=4,["objective_fm_armoury_survive_final"]=3,["objective_fm_armoury_wait_for_roof"]=3},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_fm_armoury_activate_beacon"]="loc_objective_fm_armoury_activate_beacon_header",["objective_fm_armoury_brewery"]="loc_objective_fm_armoury_brewery_header",["objective_fm_armoury_clear_area"]="loc_objective_fm_armoury_clear_area_header",["objective_fm_armoury_confirm_intel"]="loc_objective_fm_armoury_confirm_intel_header",["objective_fm_armoury_enter_black_market_area"]="loc_objective_fm_armoury_enter_black_market_area_header",["objective_fm_armoury_find_stims"]="loc_objective_fm_armoury_find_stims_header",["objective_fm_armoury_gauntlet_secure_intel"]="loc_objective_fm_armoury_secure_intel_header",["objective_fm_armoury_gauntlet_start"]="loc_objective_fm_armoury_gauntlet_start_header",["objective_fm_armoury_open_roof"]="loc_objective_fm_armoury_open_roof_header",["objective_fm_armoury_proceed"]="loc_objective_fm_armoury_proceed_header",["objective_fm_armoury_reach_valkyrie"]="loc_objective_fm_armoury_reach_valkyrie_header",["objective_fm_armoury_survive_final"]="loc_objective_fm_armoury_survive_final_header",["objective_fm_armoury_wait_for_roof"]="loc_objective_fm_armoury_wait_for_roof_header"},["level"]="content/levels/entertainment/missions/mission_fm_armoury",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Pierwsze wydarzenie"},{["name"]="Dotarcie do rynku"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="fm_armoury",["total_stages"]=4}
stage_catalog["fm_cargo"].numbered={["by_objective"]={["objective_fm_cargo_activate_beacon"]=4,["objective_fm_cargo_clear_area"]=4,["objective_fm_cargo_decode"]=2,["objective_fm_cargo_destroy_aa_guns"]=4,["objective_fm_cargo_leave_start"]=1,["objective_fm_cargo_maintenance"]=1,["objective_fm_cargo_open_door"]=3,["objective_fm_cargo_proceed"]=3,["objective_fm_cargo_reach_valkyrie"]=5,["objective_fm_cargo_survive_final"]=4},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_fm_cargo_activate_beacon"]="loc_objective_fm_cargo_activate_beacon_header",["objective_fm_cargo_clear_area"]="loc_objective_fm_cargo_clear_area_header",["objective_fm_cargo_decode"]="loc_objective_fm_cargo_decode_header",["objective_fm_cargo_destroy_aa_guns"]="loc_objective_fm_cargo_destroy_aa_guns_header",["objective_fm_cargo_leave_start"]="loc_objective_fm_cargo_leave_start_header",["objective_fm_cargo_maintenance"]="loc_objective_fm_cargo_maintenance_header",["objective_fm_cargo_open_door"]="loc_objective_fm_cargo_open_door_header",["objective_fm_cargo_proceed"]="loc_objective_fm_cargo_proceed_header",["objective_fm_cargo_reach_valkyrie"]="loc_objective_fm_cargo_reach_valkyrie_header",["objective_fm_cargo_survive_final"]="loc_objective_fm_cargo_survive_final_header"},["level"]="content/levels/tank_foundry/missions/mission_fm_cargo",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do śluzy"},{["name"]="Dekodowanie"},{["name"]="Dotarcie do placu"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="fm_cargo",["total_stages"]=5}
stage_catalog["fm_resurgence"].numbered={["by_objective"]={["objective_fm_resurgence_activate_beacon"]=4,["objective_fm_resurgence_approach"]=3,["objective_fm_resurgence_bridge"]=2,["objective_fm_resurgence_clear"]=4,["objective_fm_resurgence_destroy_aa_guns"]=4,["objective_fm_resurgence_end_event"]=4,["objective_fm_resurgence_extract"]=5,["objective_fm_resurgence_lower"]=2,["objective_fm_resurgence_start"]=1,["objective_fm_resurgence_survive_end"]=4,["objective_fm_resurgence_survive_mid"]=2},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_fm_resurgence_activate_beacon"]="loc_objective_fm_resurgence_activate_beacon_header",["objective_fm_resurgence_approach"]="loc_objective_fm_resurgence_approach_header",["objective_fm_resurgence_bridge"]="loc_objective_fm_resurgence_bridge_header",["objective_fm_resurgence_clear"]="loc_objective_fm_resurgence_clear_header",["objective_fm_resurgence_destroy_aa_guns"]="loc_objective_fm_resurgence_destroy_aa_guns_header",["objective_fm_resurgence_end_event"]="loc_objective_fm_resurgence_end_event_header",["objective_fm_resurgence_extract"]="loc_objective_fm_resurgence_extract_header",["objective_fm_resurgence_lower"]="loc_objective_fm_resurgence_lower_header",["objective_fm_resurgence_start"]="loc_objective_fm_resurgence_start_header",["objective_fm_resurgence_survive_end"]="loc_objective_fm_resurgence_survive_end_header",["objective_fm_resurgence_survive_mid"]="loc_objective_fm_resurgence_survive_mid_header"},["level"]="content/levels/throneside/missions/mission_fm_resurgence",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do mostu"},{["name"]="Most"},{["name"]="Dotarcie do stacji"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="fm_resurgence",["total_stages"]=5}
stage_catalog["hm_cartel"].numbered={["by_objective"]={["objective_hm_cartel_deactivate_second_protocol"]=4,["objective_hm_cartel_elevator"]=2,["objective_hm_cartel_elevator_ride"]=2,["objective_hm_cartel_enter_slum"]=1,["objective_hm_cartel_extract"]=5,["objective_hm_cartel_find_bazaar"]=1,["objective_hm_cartel_find_datacenter"]=3,["objective_hm_cartel_first_interact_deactivate_second_protocol"]=4,["objective_hm_cartel_interact_deactivate_first_protocol"]=4,["objective_hm_cartel_locate_scanner"]=2,["objective_hm_cartel_plant_misinformation_data"]=4,["objective_hm_cartel_scan_bodies"]=2,["objective_hm_cartel_second_interact_deactivate_second_protocol"]=4,["objective_hm_cartel_wait_elevator"]=2},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_hm_cartel_deactivate_second_protocol"]="loc_objective_hm_cartel_deactivate_second_protocol_header",["objective_hm_cartel_elevator"]="loc_objective_hm_cartel_elevator_header",["objective_hm_cartel_elevator_ride"]="loc_objective_hm_cartel_elevator_ride_header",["objective_hm_cartel_enter_slum"]="loc_objective_hm_cartel_enter_slum_header",["objective_hm_cartel_extract"]="loc_objective_hm_cartel_extract_header",["objective_hm_cartel_find_bazaar"]="loc_objective_hm_cartel_find_bazaar_header",["objective_hm_cartel_find_datacenter"]="loc_objective_hm_cartel_find_datacenter_header",["objective_hm_cartel_first_interact_deactivate_second_protocol"]="loc_objective_hm_cartel_first_interact_deactivate_second_protocol_header",["objective_hm_cartel_interact_deactivate_first_protocol"]="loc_objective_hm_cartel_interact_deactivate_first_protocol_header",["objective_hm_cartel_locate_scanner"]="loc_objective_hm_cartel_locate_scanner_header",["objective_hm_cartel_plant_misinformation_data"]="loc_objective_hm_cartel_plant_misinformation_data_header",["objective_hm_cartel_scan_bodies"]="loc_objective_hm_cartel_scan_bodies_header",["objective_hm_cartel_second_interact_deactivate_second_protocol"]="loc_objective_hm_cartel_second_interact_deactivate_second_protocol_header",["objective_hm_cartel_wait_elevator"]="loc_objective_hm_cartel_wait_elevator_header"},["level"]="content/levels/watertown/missions/mission_hm_cartel",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do bazaru"},{["name"]="Skanowanie i winda"},{["name"]="Dotarcie do centrum danych"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="hm_cartel",["total_stages"]=5}
stage_catalog["hm_complex"].numbered={["by_objective"]={["objective_hm_complex_activate_transmission"]=3,["objective_hm_complex_cross"]=1,["objective_hm_complex_elevator_event_survive"]=2,["objective_hm_complex_elevator_office"]=2,["objective_hm_complex_elevator_up"]=2,["objective_hm_complex_enter"]=1,["objective_hm_complex_escape"]=4,["objective_hm_complex_final_event_running"]=3,["objective_hm_complex_locate"]=1},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_hm_complex_activate_transmission"]="loc_objective_hm_complex_activate_transmission_header",["objective_hm_complex_cross"]="loc_objective_hm_complex_cross_header",["objective_hm_complex_elevator_event_survive"]="loc_objective_hm_complex_elevator_event_survive_header",["objective_hm_complex_elevator_office"]="loc_objective_hm_complex_elevator_office_header",["objective_hm_complex_elevator_up"]="loc_objective_hm_complex_elevator_up_header",["objective_hm_complex_enter"]="loc_objective_hm_complex_enter_header",["objective_hm_complex_escape"]="loc_objective_hm_complex_escape_header",["objective_hm_complex_final_event_running"]="loc_objective_hm_complex_final_event_running_header",["objective_hm_complex_locate"]="loc_objective_hm_complex_locate_header"},["level"]="content/levels/throneside/missions/mission_hm_complex",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dostęp do kompleksu"},{["name"]="Przywrócenie zasilania i winda"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="hm_complex",["total_stages"]=4}
stage_catalog["hm_strain"].numbered={["by_objective"]={["objective_hm_strain_call_elevator"]=2,["objective_hm_strain_demo_one"]=2,["objective_hm_strain_demo_two"]=2,["objective_hm_strain_extract"]=5,["objective_hm_strain_leave_start"]=1,["objective_hm_strain_override_pressure"]=4,["objective_hm_strain_override_pressure_2"]=4,["objective_hm_strain_override_pressure_3"]=4,["objective_hm_strain_reach_fuel_depot"]=3,["objective_hm_strain_start_machine"]=2,["objective_hm_strain_survive"]=2,["objective_hm_strain_wait_elevator"]=2},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_hm_strain_call_elevator"]="loc_objective_hm_strain_call_elevator_header",["objective_hm_strain_demo_one"]="loc_objective_hm_strain_demo_one_header",["objective_hm_strain_demo_two"]="loc_objective_hm_strain_demo_two_header",["objective_hm_strain_extract"]="loc_objective_hm_strain_extract_header",["objective_hm_strain_leave_start"]="loc_objective_hm_strain_leave_start_header",["objective_hm_strain_override_pressure"]="loc_objective_hm_strain_override_pressure_header",["objective_hm_strain_override_pressure_2"]="loc_objective_hm_strain_override_pressure_header",["objective_hm_strain_override_pressure_3"]="loc_objective_hm_strain_override_pressure_header",["objective_hm_strain_reach_fuel_depot"]="loc_objective_hm_strain_reach_fuel_depot_header",["objective_hm_strain_start_machine"]="loc_objective_hm_strain_start_machine_header",["objective_hm_strain_survive"]="loc_objective_hm_strain_survive_header",["objective_hm_strain_wait_elevator"]="loc_objective_hm_strain_wait_elevator_header"},["level"]="content/levels/dust/missions/mission_hm_strain",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do rafinerii"},{["name"]="Dostęp do windy"},{["name"]="Dotarcie do magazynu paliwa"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="hm_strain",["total_stages"]=5}
stage_catalog["km_enforcer"].numbered={["by_objective"]={["objective_km_enforcer_activate_mechanism"]=2,["objective_km_enforcer_elevator"]=3,["objective_km_enforcer_eliminate_target"]=4,["objective_km_enforcer_enter_acid_street"]=3,["objective_km_enforcer_find_enforcer"]=3,["objective_km_enforcer_leave_flooded_slum"]=1,["objective_km_enforcer_leave_start"]=1,["objective_km_enforcer_navigate_station"]=3,["objective_km_enforcer_power_mechanism"]=2,["objective_km_enforcer_wait_for_mechanism"]=2},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_km_enforcer_activate_mechanism"]="loc_objective_km_enforcer_activate_mechanism_header",["objective_km_enforcer_elevator"]="loc_objective_km_enforcer_elevator_header",["objective_km_enforcer_eliminate_target"]="loc_objective_km_enforcer_eliminate_target_header",["objective_km_enforcer_enter_acid_street"]="loc_objective_km_enforcer_enter_acid_street_header",["objective_km_enforcer_find_enforcer"]="loc_objective_km_enforcer_find_enforcer_header",["objective_km_enforcer_leave_flooded_slum"]="loc_objective_km_enforcer_leave_flooded_slum_header",["objective_km_enforcer_leave_start"]="loc_objective_km_enforcer_leave_start_header",["objective_km_enforcer_navigate_station"]="loc_objective_km_enforcer_navigate_station_header",["objective_km_enforcer_power_mechanism"]="loc_objective_km_enforcer_power_mechanism_header",["objective_km_enforcer_wait_for_mechanism"]="loc_objective_km_enforcer_wait_for_mechanism_header"},["level"]="content/levels/watertown/missions/mission_km_enforcer",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dostęp do dzielnicy"},{["name"]="Winda"},{["name"]="Dotarcie do więzienia"},{["name"]="Finał"}},["template"]="km_enforcer",["total_stages"]=4}
stage_catalog["km_station"].numbered={["by_objective"]={["objective_km_station_decoder"]=2,["objective_km_station_elevator"]=3,["objective_km_station_eliminate_target"]=4,["objective_km_station_find_target"]=3,["objective_km_station_find_voxarray"]=1,["objective_km_station_leave_start"]=1,["objective_km_station_reach_platform"]=3,["objective_km_station_vox_exit"]=2},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_km_station_decoder"]="loc_objective_km_station_decoder_header",["objective_km_station_elevator"]="loc_objective_km_station_elevator_header",["objective_km_station_eliminate_target"]="loc_objective_km_station_eliminate_target_header",["objective_km_station_find_target"]="loc_objective_km_station_find_target_header",["objective_km_station_find_voxarray"]="loc_objective_km_station_find_voxarray_header",["objective_km_station_leave_start"]="loc_objective_km_station_leave_start_header",["objective_km_station_reach_platform"]="loc_objective_km_station_reach_platform_header",["objective_km_station_vox_exit"]="loc_objective_km_station_vox_exit_header"},["level"]="content/levels/transit/missions/mission_km_station",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do przekaźnika"},{["name"]="Dekodowanie"},{["name"]="Dotarcie do celu"},{["name"]="Finał"}},["template"]="km_station",["total_stages"]=4}
stage_catalog["lm_cooling"].numbered={["by_objective"]={["objective_lm_cooling_clear"]=3,["objective_lm_cooling_decrypt"]=2,["objective_lm_cooling_descend"]=2,["objective_lm_cooling_escape"]=4,["objective_lm_cooling_leave_start"]=1,["objective_lm_cooling_locate"]=1,["objective_lm_cooling_machine"]=3,["objective_lm_cooling_reactor"]=3,["objective_lm_cooling_send_elevator"]=2,["objective_lm_cooling_unlock"]=2,["objective_lm_cooling_wait"]=3},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_lm_cooling_clear"]="loc_objective_lm_cooling_clear_header",["objective_lm_cooling_decrypt"]="loc_objective_lm_cooling_decrypt_header",["objective_lm_cooling_descend"]="loc_objective_lm_cooling_descend_header",["objective_lm_cooling_escape"]="loc_objective_lm_cooling_escape_header",["objective_lm_cooling_leave_start"]="loc_objective_lm_cooling_leave_start_header",["objective_lm_cooling_locate"]="loc_objective_lm_cooling_locate_header",["objective_lm_cooling_machine"]="loc_objective_lm_cooling_machine_header",["objective_lm_cooling_reactor"]="loc_objective_lm_cooling_reactor_header",["objective_lm_cooling_send_elevator"]="loc_objective_lm_cooling_send_elevator_header",["objective_lm_cooling_unlock"]="loc_objective_lm_cooling_unlock_header",["objective_lm_cooling_wait"]="loc_objective_lm_cooling_wait_header"},["level"]="content/levels/tank_foundry/missions/mission_lm_cooling",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do matrycy"},{["name"]="Dostęp do rdzenia"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="lm_cooling",["total_stages"]=4}
stage_catalog["lm_rails"].numbered={["by_objective"]={["objective_lm_rails_collect_cargo"]=4,["objective_lm_rails_deactivate_skyfire"]=4,["objective_lm_rails_descend_elevator_shaft"]=1,["objective_lm_rails_escape_valkyrie"]=5,["objective_lm_rails_find_control_cogitator"]=3,["objective_lm_rails_find_rail_tunnels"]=1,["objective_lm_rails_hack_door"]=2,["objective_lm_rails_open_mid_airlock"]=2,["objective_lm_rails_reach_logistratum"]=3,["objective_lm_rails_through_abandoned_railway"]=3,["objective_lm_rails_through_railways"]=3},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_lm_rails_collect_cargo"]="loc_objective_lm_rails_collect_cargo_header",["objective_lm_rails_deactivate_skyfire"]="loc_objective_lm_rails_deactivate_skyfire_header",["objective_lm_rails_descend_elevator_shaft"]="loc_objective_lm_rails_descend_elevator_shaft_header",["objective_lm_rails_escape_valkyrie"]="loc_objective_lm_rails_escape_valkyrie_header",["objective_lm_rails_find_control_cogitator"]="loc_objective_lm_rails_find_control_cogitator_header",["objective_lm_rails_find_rail_tunnels"]="loc_objective_lm_rails_find_rail_tunnels_header",["objective_lm_rails_hack_door"]="loc_objective_lm_rails_hack_door_header",["objective_lm_rails_open_mid_airlock"]="loc_objective_lm_rails_open_mid_airlock_header",["objective_lm_rails_reach_logistratum"]="loc_objective_lm_rails_reach_logistratum_header",["objective_lm_rails_through_abandoned_railway"]="loc_objective_lm_rails_through_abandoned_railway_header",["objective_lm_rails_through_railways"]="loc_objective_lm_rails_through_railways_header"},["level"]="content/levels/transit/missions/mission_lm_rails",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do tuneli"},{["name"]="Dostęp do podziemi"},{["name"]="Dotarcie do logistratum"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="lm_rails",["total_stages"]=5}
stage_catalog["lm_scavenge"].numbered={["by_objective"]={["objective_lm_scavenge_decrypt"]=2,["objective_lm_scavenge_deposit_assets"]=4,["objective_lm_scavenge_escape"]=5,["objective_lm_scavenge_find_location"]=1,["objective_lm_scavenge_interact_vaults_panel"]=4,["objective_lm_scavenge_leave_start"]=1,["objective_lm_scavenge_lower_platform"]=1,["objective_lm_scavenge_proceed_hangars"]=3,["objective_lm_scavenge_reach_vault"]=3,["objective_lm_scavenge_send_assets"]=4},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_lm_scavenge_decrypt"]="loc_objective_lm_scavenge_decrypt_header",["objective_lm_scavenge_deposit_assets"]="loc_objective_lm_scavenge_deposit_assets_header",["objective_lm_scavenge_escape"]="loc_objective_lm_scavenge_escape_header",["objective_lm_scavenge_find_location"]="loc_objective_lm_scavenge_find_location_header",["objective_lm_scavenge_interact_vaults_panel"]="loc_objective_lm_scavenge_interact_vaults_panel_header",["objective_lm_scavenge_leave_start"]="loc_objective_lm_scavenge_leave_start_header",["objective_lm_scavenge_lower_platform"]="loc_objective_lm_scavenge_lower_platform_header",["objective_lm_scavenge_proceed_hangars"]="loc_objective_lm_scavenge_proceed_hangars_header",["objective_lm_scavenge_reach_vault"]="loc_objective_lm_scavenge_reach_vault_header",["objective_lm_scavenge_send_assets"]="loc_objective_lm_scavenge_send_assets_header"},["level"]="content/levels/dust/missions/mission_lm_scavenge",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do punktu dostępu"},{["name"]="Dekodowanie"},{["name"]="Dotarcie do skarbca"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="lm_scavenge",["total_stages"]=5}
stage_catalog["op_no_mans_land"].numbered={["by_objective"]={["objective_op_no_mans_clear_bastion"]=2,["objective_op_no_mans_collect_coordinates"]=2,["objective_op_no_mans_dead_zone"]=1,["objective_op_no_mans_dead_zone_breaching_charge"]=1,["objective_op_no_mans_land_start"]=1,["objective_op_no_mans_light_flare"]=2,["objective_op_no_mans_locate_basement"]=2,["objective_op_no_mans_reach_valkyrie"]=3,["objective_op_no_mans_ruined_archway"]=1,["objective_op_no_mans_ruined_archway_bridge"]=1,["objective_op_no_mans_trenches"]=1},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_op_no_mans_clear_bastion"]="loc_objective_op_no_mans_clear_bastion_header",["objective_op_no_mans_collect_coordinates"]="loc_objective_op_no_mans_collect_coordinates_header",["objective_op_no_mans_dead_zone"]="loc_objective_op_no_mans_dead_zone_header",["objective_op_no_mans_dead_zone_breaching_charge"]="loc_objective_op_no_mans_dead_zone_breaching_charge_header",["objective_op_no_mans_land_start"]="loc_objective_op_no_mans_land_start_header",["objective_op_no_mans_light_flare"]="loc_objective_op_no_mans_light_flare_header",["objective_op_no_mans_locate_basement"]="loc_objective_op_no_mans_locate_basement_header",["objective_op_no_mans_reach_valkyrie"]="loc_objective_op_no_mans_reach_valkyrie_header",["objective_op_no_mans_ruined_archway"]="loc_objective_op_no_mans_ruined_archway_header",["objective_op_no_mans_ruined_archway_bridge"]="loc_objective_op_no_mans_ruined_archway_bridge_header",["objective_op_no_mans_trenches"]="loc_objective_op_no_mans_trenches_header"},["level"]="content/levels/operations/no_mans_land/missions/mission_op_no_mans_land",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do bastionu"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="op_no_mans_land",["total_stages"]=3}
stage_catalog["op_train"].numbered={["by_objective"]={["objective_flash_train_defuse_bomb_four"]=4,["objective_flash_train_defuse_bomb_one"]=1,["objective_flash_train_defuse_bomb_three"]=4,["objective_flash_train_defuse_bomb_two"]=2,["objective_flash_train_defuse_final_bombs"]=4,["objective_flash_train_eliminate_target"]=5,["objective_flash_train_extract"]=6,["objective_flash_train_stop_train"]=5,["objective_op_train_activate_mechanism"]=3,["objective_op_train_luggable_one"]=3},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_flash_train_defuse_bomb_four"]="loc_objective_op_train_defuse_final_header",["objective_flash_train_defuse_bomb_one"]="loc_objective_op_train_defuse_one_header",["objective_flash_train_defuse_bomb_three"]="loc_objective_op_train_defuse_final_header",["objective_flash_train_defuse_bomb_two"]="loc_objective_op_train_defuse_two_header",["objective_flash_train_defuse_final_bombs"]="loc_objective_op_train_defuse_final_header",["objective_flash_train_eliminate_target"]="loc_objective_op_train_kill_captain_header",["objective_flash_train_extract"]="loc_objective_op_extract_header",["objective_flash_train_stop_train"]="loc_objective_op_stop_train_header",["objective_op_train_activate_mechanism"]="loc_objective_op_train_activate_mechanism_header",["objective_op_train_luggable_one"]="loc_objective_op_train_luggable_one_header"},["level"]="content/levels/operations/train/missions/mission_op_train",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Pierwszy wagon"},{["name"]="Drugi wagon"},{["name"]="Mechanizm"},{["name"]="Kolejne wagony"},{["name"]="Finał"},{["name"]="Ewakuacja"}},["template"]="op_train",["total_stages"]=6}
stage_catalog["km_enforcer_twins"].numbered={["by_objective"]={["objective_km_enforcer_find_enforcer"]=1,["objective_km_enforcer_twins_ambush"]=1,["objective_km_enforcer_twins_elevator"]=2,["objective_km_enforcer_twins_eliminate_twins"]=3},["evidence_status"]="VERIFIED_DOCUMENTED_ROUTE",["headers"]={["objective_km_enforcer_find_enforcer"]="loc_objective_km_enforcer_find_enforcer_header",["objective_km_enforcer_twins_ambush"]="loc_objective_km_enforcer_eliminate_target_header",["objective_km_enforcer_twins_elevator"]="loc_objective_km_enforcer_twins_elevator_header",["objective_km_enforcer_twins_eliminate_twins"]="loc_objective_km_enforcer_twins_eliminate_twins_header"},["level"]="content/levels/watertown_twins/missions/mission_km_enforcer_twins",["optional"]={["objective_twins_ambush"]=true},["stages"]={{["name"]="Dotarcie do bliźniaków"},{["name"]="Winda do kryjówki"},{["name"]="Finał"}},["template"]="km_enforcer",["total_stages"]=3}
-- END REVIEWED_ROUTE_132
-- Named main-objective groups without an ordinal: native definitions and reviewed
-- route evidence establish membership, not a complete ordered level-flow graph.
-- These labels intentionally carry no total or guessed position in the mission.
stage_catalog.km_heresy.reviewed = {
    level="content/levels/entertainment/missions/mission_km_heresy",
    objectives={
        objective_km_heresy_survive_mid={"mid","Przetrwanie wydarzenia","loc_objective_km_heresy_survive_mid_header"},
        objective_km_heresy_kill_monster={"monster","Pokonanie potwora","loc_objective_km_heresy_kill_monster_header"},
        objective_km_heresy_kill_summoners={"summoners","Przyzywacze","loc_objective_km_heresy_kill_summoners_header"},
        objective_km_heresy_disrupt_ritual={"ritual","Przerwanie rytuału","loc_objective_km_heresy_disrupt_ritual_header"},
        objective_km_heresy_clear={"clear","Oczyszczenie obszaru","loc_objective_km_heresy_clear_header"},
        objective_km_heresy_luggable={"carry","Transport ładunku","luggable objective header"},
        objective_km_heresy_eliminate_target={"target","Eliminacja celu","loc_objective_km_heresy_eliminate_target_header"},
    },
}
stage_catalog.spillway.reviewed = {
    level="content/levels/depths/missions/mission_spillway",
    objectives={
        objective_spillway_traversal_depths_chasm={"approach","Dotarcie do posterunku","loc_objective_spillway_traversal_depths_chasm_header"},
        objective_spillway_traversal_dam={"approach","Dotarcie do posterunku","loc_objective_spillway_traversal_dam_header"},
        objective_spillway_midevent_locate_symbol={"symbol","Zdobycie symbolu","loc_objective_spillway_midevent_locate_symbol_header"},
        objective_spillway_midevent_eliminate_target={"symbol","Zdobycie symbolu","loc_objective_spillway_midevent_eliminate_target_header"},
        objective_spillway_midevent_memorize_symbol={"symbol","Zdobycie symbolu","loc_objective_spillway_midevent_memorize_symbol_header"},
        objective_spillway_midevent_activate_bridge={"symbol","Zdobycie symbolu","loc_objective_spillway_midevent_activate_bridge_header"},
        objective_spillway_sewer_labyrinth={"tunnels","Labirynt kanałów","loc_objective_spillway_sewer_labyrinth_header"},
        objective_spillway_decoder_trap_a={"tunnels","Labirynt kanałów","loc_objective_spillway_decoder_header"},
        objective_spillway_decoder_trap_b={"tunnels","Labirynt kanałów","loc_objective_spillway_decoder_header"},
        objective_spillway_second_decoder_trap_a={"tunnels","Labirynt kanałów","loc_objective_spillway_decoder_header"},
        objective_spillway_second_decoder_trap_a_02={"tunnels","Labirynt kanałów","loc_objective_spillway_decoder_header"},
        objective_spillway_second_decoder_trap_a_03={"tunnels","Labirynt kanałów","loc_objective_spillway_decoder_header"},
        objective_spillway_demolition_trap_01={"tunnels","Labirynt kanałów","loc_objective_spillway_demolition_trap_header"},
        objective_spillway_demolition_trap_02={"tunnels","Labirynt kanałów","loc_objective_spillway_demolition_trap_header"},
        objective_spillway_demolition_trap_03={"tunnels","Labirynt kanałów","loc_objective_spillway_demolition_trap_header"},
        objective_spillway_locate_lair={"lair","Dotarcie do kryjówki","loc_objective_spillway_locate_lair_header"},
        objective_spillway_endevent_eliminate_psyker_boss={"boss","Finał","loc_objective_spillway_endevent_eliminate_psyker_boss_header"},
    },
}
local stage_session
-- One participation record, retained across manager replacement in the same native session.
local stage_publication34={}
local stage_chat_channel
local stage_wave_limit
local stage_attach_pending=false
local stage_trace_run,stage_trace_lines=0,0
local STAGE_TRACE_RUN_LIMIT,STAGE_TRACE_CAPTURE_LIMIT=512,2048
-- Separate bounded line budget only; no extra monitor or change to SMM_DIAG limits.
local function stage_trace(st,event,fields)
    if not st or st.mode~="coop_complete_objective" or st.trace_closed then return end
    if stage_trace_lines>=STAGE_TRACE_CAPTURE_LIMIT or st.trace_lines>=STAGE_TRACE_RUN_LIMIT then return end
    if stage_trace_lines==STAGE_TRACE_CAPTURE_LIMIT-1 or st.trace_lines==STAGE_TRACE_RUN_LIMIT-1 then
        event="TRACE_LIMIT"; fields={complete=false}; st.trace_closed=true
    end
    if event=="TRACE_GAP" then st.trace_gap35=(st.trace_gap35 or 0)+1 end
    stage_trace_lines=stage_trace_lines+1; st.trace_lines=st.trace_lines+1
    fields=fields or {}; fields.mission_id=st.mission; fields.variant=st.mission; fields.mode=st.mode
    local catalog=stage_catalog[st.mission]
    fields.objective_template=st.observed_template or U
    fields.expected_template=catalog and catalog.template or U
    local line=string.format("SMM_STAGE|v=%s|run=%d|seq=%d|event=%s|%s",VERSION,st.trace_run,st.trace_lines,event,line_fields(fields))
    if Log and type(Log.info)=="function" then Log.info("SmartMatchmaking","%s",line) else mod:info("%s",line) end
end
local function stage_clear(instance,reason)
    local st=stage_session
    if st and (not instance or st.instance==instance) then
        stage_session=nil
        pcall(stage_trace,st,"RUN_END",{reason=reason or "CONTEXT_END",baseline_seen=st.ready_observed==true,
            complete_from_start=false,entry_witness=st.entry_witness35 or U,trace_gaps=st.trace_gap35 or 0,
            extraction_seen=st.trace_evac35==true,last_set=st.set_id or 0})
    end
end
local function stage_enter(instance,mode,mission,origin)
    if stage_session and stage_session.instance==instance then return end
    stage_clear(nil,"INSTANCE_REPLACED")
    stage_trace_run=stage_trace_run+1
    local st={instance=instance,mode=mode,mission=mission,dirty=true,trace_run=stage_trace_run,trace_lines=0,op_order=0}
    stage_session=st
    pcall(stage_trace,st,"RUN_BEGIN",{origin=origin or "NATIVE_ENTER",complete_from_start=false})
end
local function stage_dirty()
    if stage_session and local_phase=="mission" then stage_session.dirty=true end
end
local function stage_send(text)
    -- DMF echo can use popup fallback / user-selected notification channels.
    -- Use the same local-only chat primitive, without those fallbacks or a network call.
    local elements=call(Managers and Managers.ui,"ui_constant_elements")
    local chat=call(elements,"element","ConstantElementChat")
    local add=field(chat,"_add_message")
    if type(add)~="function" then return false end
    if not stage_chat_channel then
        local ok,constants=pcall(require,"scripts/foundation/managers/chat/chat_manager_constants")
        if ok then
            local tag=field(field(constants,"ChannelTag"),"PRIVATE")
            if type(tag)=="string" then stage_chat_channel={tag=tag} end
        end
    end
    if not stage_chat_channel then return false end
    local before=field(chat,"_last_message_index")
    pcall(add,chat,text,"SmartMatchmaking",stage_chat_channel)
    local after=field(chat,"_last_message_index")
    local entry=field(field(chat,"_messages"),after)
    -- Native insertion, not just successful pcall; not proof of rendered pixels.
    return type(after)=="number" and after~=before and type(entry)=="table"
        and entry.author_name=="SmartMatchmaking" and entry.message_text==text
        and entry.channel_tag==stage_chat_channel.tag and field(field(chat,"_message_widgets"),after)~=nil
end
function stage_publication34.status(st,reason)
    if st.status34~=reason then
        st.status34=reason
        pcall(stage_trace,st,"STAGE_STATUS",{status=reason})
    end
    if reason~="CONFIRMED_CURRENT_STAGE" then
        st.pending_key34=nil; st.chat_retry_at=nil; st.chat_retries=nil
    end
end
function stage_publication34.bind(st)
    local connection=Managers and Managers.connection
    local sid=call(connection,"session_id")
    local matched=call(connection,"matched_game_session_id")
    local player=call(Managers and Managers.player,"local_player_safe",1)
    local char=call(player,"character_id")
    if type(sid)~="string" or sid=="" or type(char)~="string" or char=="" or st.mission==U then return end
    if type(matched)~="string" or matched=="" then matched=nil end
    local identity=matched or sid
    local previous=stage_publication34.participation
    if previous and previous.identity==identity and previous.mission==st.mission and previous.mode==st.mode and previous.character==char then
        st.participation34=previous
        if not st.participation_bound34 then
            st.last_key=previous.last_key or st.last_key; st.last_section=previous.last_section or st.last_section
            st.last_ordinal=previous.last_ordinal or st.last_ordinal
        end
    else
        previous={identity=identity,mission=st.mission,mode=st.mode,character=char,
            first_inserted=st.first_inserted34==true,last_key=st.last_key,last_section=st.last_section,last_ordinal=st.last_ordinal}
        stage_publication34.participation=previous
        st.participation34=previous
    end
    st.participation_bound34=true; st.native_session34=sid; st.matched_session34=matched
    return previous
end
function stage_publication34.clock(st)
    local participation=st.participation34
    if st.first_inserted34 or participation and participation.first_inserted then return "DONE" end
    local io=get_mod("information_overload")
    if not io or call(io,"is_enabled")~=true then return "UNAVAILABLE" end
    if not participation then return "WAIT" end
    local collector=field(io,"io_collectors")
    -- The collector itself validates the current native mission manager and
    -- selects ordinary/Solo/Mortis through its existing api.tracker().
    local m=call(collector,"mission_clock_snapshot35")
    if type(m)~="table" or m.mission_name~=st.mission or m.character~=participation.character
        or m.terminal==true then return "WAIT" end
    local matched=st.matched_session34
    local native=st.native_session34
    if matched and m.mission_instance~=matched then return "WAIT" end
    if not matched and (m.mode~="mortis" or m.native_session_id~=native) and m.solo~=true then return "WAIT" end
    if m.mode=="mortis" and m.native_session_id~=native then return "WAIT" end
    local sync=m.sync_seconds
    local origin=m.timing_origin
    local approximate=false
    if origin==nil and m.full==false then origin=7; approximate=true end
    local anchor=m.sync_session==native and (not matched or m.sync_session==matched)
        and m.sync_source=="AdaptiveClockHandlerClient.rpc_sync_clock" and finite(sync) and sync>=0 and sync<=86400
    if not participation.entry_kind then
        -- A restored record is not an original local-entry witness.
        if m.resumed==true then return "UNAVAILABLE" end
        if m.full==true then
            -- Full tracker is useful participation evidence, but NOT proof
            -- that every objective activation was captured from the start.
            participation.entry_kind="EARLY"
            st.entry_witness35="IO_FULL_TRACKER"
        elseif anchor and finite(origin) and origin>=0 and origin<=sync then
            participation.entry_elapsed=sync-origin
            participation.entry_kind=participation.entry_elapsed>60 and "LATE" or "EARLY"
            participation.entry_approximate=approximate
            st.entry_witness35=participation.entry_kind=="LATE" and "SYNC_LATE_ENTRY" or "SYNC_EARLY_ENTRY"
        else return "WAIT" end
    else
        st.entry_witness35=st.entry_witness35 or (participation.entry_kind=="LATE" and "RETAINED_LATE_ENTRY" or "RETAINED_EARLY_ENTRY")
    end
    if not st.entry_traced35 then
        st.entry_traced35=true
        pcall(stage_trace,st,"ENTRY_WITNESS",{kind=st.entry_witness35,elapsed=participation.entry_elapsed or U,
            approximate=participation.entry_approximate==true,complete_from_start=false})
    end
    if participation.entry_kind~="LATE" then return participation.entry_kind end
    -- Same current tracker, current gameplay time and qualified origin.
    if not finite(origin) or origin<0 then return "WAIT" end
    local seconds=m.seconds
    if not finite(seconds) or seconds<0 or seconds>86400 then return "WAIT" end
    local gameplay=call(Managers and Managers.time,"time","gameplay")
    if not finite(gameplay) or math.abs(seconds-(gameplay-origin))>1 then return "WAIT" end
    local n=math.floor(seconds); local hours=math.floor(n/3600)
    local minutes=math.floor(n/60)%60; local secs=n%60
    local text=hours>0 and string.format("%d:%02d:%02d",hours,minutes,secs) or string.format("%02d:%02d",minutes,secs)
    return "LATE",(approximate or participation.entry_approximate) and ("~"..text) or text
end
local function stage_publish(st,key,text,section)
    if not key or type(text)~="string" or text=="" then return end
    stage_publication34.status(st,"CONFIRMED_CURRENT_STAGE")
    if st.last_key==key then return end
    if section and st.last_section==section and st.last_key==section..":evac" and key==section then return end
    if st.attempt_key34~=key then
        st.attempt_key34=key; st.chat_attempts34=0; st.clock_wait_until34=clock+4
    end
    if st.pending_key34~=key then
        st.pending_key34=key; st.chat_retry_at=nil
    end
    if (st.chat_attempts34 or 0)>=5 then return end
    local clock_kind,elapsed=stage_publication34.clock(st)
    if clock_kind=="WAIT" and clock<st.clock_wait_until34 then
        st.chat_retry_at=math.min(clock+1,st.clock_wait_until34); return
    end
    local suffix=clock_kind=="LATE" and elapsed and (" | Czas misji: "..elapsed) or ""
    st.chat_attempts34=(st.chat_attempts34 or 0)+1
    if stage_send(text..suffix) then
        st.last_key=key; st.last_section=section; st.first_inserted34=true
        local participation=st.participation34
        if participation then
            participation.last_key=key; participation.last_section=section; participation.first_inserted=true
            participation.last_ordinal=st.last_ordinal
        end
        st.chat_retry_at=nil; st.chat_retries=nil; st.pending_key34=nil
        local i,n=string.match(key,"^ordinal:(%d+)/(%d+)$")
        pcall(stage_trace,st,"LOCAL_STAGE_PUBLISHED",{stage=i or U,total=n or U,receipt="LOCAL_CHAT_INSERTED",clock=clock_kind,suffix=suffix~=""})
    elseif st.chat_attempts34<5 then
        st.chat_retry_at=clock+1
    end
    -- Retry only the currently resolved native stage, never queued text.
end
local function stage_prepare(state,mode,label)
    local st=stage_session
    if not st or label=="EXIT" or local_phase~="mission" or mode~=st.mode then return end
    st.dirty=false
    local mission_manager=field(state,"mission")
    local spawner=field(state,"unit_spawner")
    local gm=field(state,"game_mode")
    local sys=call(field(state,"extension"),"system","mission_objective_system")
    if not mission_manager or not spawner or not gm or (mode~="survival" and not sys) then
        stage_publication34.status(st,"NATIVE_SYNC_PENDING"); return
    end
    local mission=native_name(call(mission_manager,"mission_name"))
    if mission==U and st.mission~=U then stage_publication34.status(st,"NATIVE_SYNC_PENDING"); return end
    local connection=Managers and Managers.connection
    local current_session=call(connection,"session_id")
    local current_matched=call(connection,"matched_game_session_id")
    local replaced=mission~=U and st.mission~=U and mission~=st.mission
        or st.native_session34 and current_session and st.native_session34~=current_session
        or st.matched_session34 and current_matched and st.matched_session34~=current_matched
        or st.mission_manager and st.mission_manager~=mission_manager
        or st.spawner and st.spawner~=spawner or st.gm and st.gm~=gm
        or st.objective_system34 and st.objective_system34~=sys
    if replaced then
        -- Reconnect can replace the native managers underneath a Run. Wait
        -- for the replacement's own sync and exact Run mission identity.
        local running_mission=native_name(field(field(st.instance,"_shared_state"),"mission_name"))
        if mission==U or running_mission~=mission or call(spawner,"is_hot_join_sync_complete")~=true then
            stage_publication34.status(st,"MISSION_CONTEXT_REPLACED"); return
        end
        local instance=st.instance
        stage_clear(instance,"NATIVE_CONTEXT_REPLACED")
        stage_enter(instance,mode,mission,"NATIVE_CONTEXT_REATTACH")
        st=stage_session
        st.dirty=false
    end
    st.mission=mission; st.mission_manager=mission_manager; st.spawner=spawner; st.gm=gm; st.objective_system34=sys
    stage_publication34.bind(st)
    stage_publication34.clock(st) -- capture entry anchor, never derive entry from delayed stage detection
    -- Native server readiness or client completion, not the matchmaking attempt flag.
    if call(spawner,"is_hot_join_sync_complete")~=true then
        st.ready_observed=false
        stage_publication34.status(st,"NATIVE_SYNC_PENDING"); return
    end
    local template=call(mission_manager,"mission")
    st.observed_template=native_name(field(template,"objectives"))
    local catalog=stage_catalog[mission]
    local known=catalog and catalog.mode==mode and field(template,"objectives")==catalog.template and field(template,"game_mode_name")==mode
    local numbered=known and catalog.numbered
    local reviewed=known and catalog.reviewed
    if reviewed and reviewed.level~=field(template,"level") then stage_publication34.status(st,"UNMAPPED_OBJECTIVE"); return end
    -- An ordinal catalogue must be tied to the exact variant, not the shared objective template.
    if type(numbered)~="table" or (numbered.evidence_status~="VERIFIED_NATIVE_GRAPH" and numbered.evidence_status~="VERIFIED_COMPLETE_TRACE" and numbered.evidence_status~="VERIFIED_DOCUMENTED_ROUTE") or
        type(numbered.level)~="string" or numbered.level~=field(template,"level") or type(numbered.total_stages)~="number" or not count(numbered.total_stages) or numbered.total_stages<1 then numbered=nil end
    if numbered and numbered.evidence_status=="VERIFIED_DOCUMENTED_ROUTE" and (numbered.template~=st.observed_template or type(numbered.headers)~="table") then numbered=nil end
    if numbered then reviewed=nil end
    return {session=st,mode=mode,mission=mission,game_mode=call(gm,"game_mode"),catalog=known and catalog or nil,phases=known and catalog.phases or nil,spawner=spawner,
        finale=false,mid=false,evac=false,conflict=false,exp_count=0,numbered=numbered,reviewed=reviewed,main_set={},main_count=0}
end
local function stage_visible(o)
    return call(o,"use_hud")==true and call(o,"hide_widget")==false and call(o,"locally_added")==false and call(o,"is_side_mission")==false
end
local function stage_exp_extraction_group(s,sys,o,name)
    local group=count(call(o,"group_id"))
    if group==nil or call(sys,"active_objective",name,group)~=o then return false end
    local section=call(s.game_mode,"current_section")
    local level=field(section,"extraction_level")
    if not level then return false end
    -- 1.14 packs level/sublevel identity through the objective system.
    -- A global explicit override is accepted only in the actual extraction section.
    if group==0 then return call(sys,"get_override_group_id_from_objective",name)==0 end
    local level_group=count(call(sys,"get_objective_group_id_from_level",level,"level"))
    local sub_group=count(call(sys,"get_objective_group_id_from_level",level,"sub_level"))
    return group==level_group or group==sub_group
end
local function stage_coop_group(sys,o,name)
    local raw=count(call(o,"group_id"))
    if raw==nil or call(sys,"active_objective",name,raw)~=o then return end
    if raw==0 then return raw end
    if call(sys,"get_override_group_id_from_objective",name)==raw then return raw end
    -- Locality overrides are now possible. Do not silently drop a visible
    -- unknown group and then publish a stage based on only part of the set.
end
local function stage_observe_objective(s,sys,o,row)
    if not s.catalog or s.mode=="survival" then return end
    local name=row and row.objective or native_name(call(o,"name"))
    if s.mode=="expedition" then
        if name=="expedition_location" then
            -- This is a native whole-location counter, not a percent or minigame stage.
            if call(o,"group_id")~=0 or call(sys,"active_objective",name,0)~=o or call(o,"objective_category")~="overarching" or not stage_visible(o) then return end
            s.exp_count=s.exp_count+1
            if row then
                s.exp_current=count(row.increment); s.exp_total=count(row.max_increment)
            else
                s.exp_current=count(call(o,"incremented_progression")); s.exp_total=count(call(o,"max_incremented_progression"))
            end
        elseif name=="objective_expedition_clear_extraction" or name=="objective_expedition_enter_valkyrie" then
            if stage_visible(o) and stage_exp_extraction_group(s,sys,o,name) then s.evac=true end
        end
        return
    end
    if not s.phases or not stage_visible(o) or call(o,"objective_category")~="default" then return end
    local group=stage_coop_group(sys,o,name); if group==nil then s.conflict=true; return end
    local definition=call(sys,"objective_definition",name)
    if name==U or not definition or field(definition,"objective_category")~="default" then s.conflict=true; return end
    if s.numbered and field(s.numbered.optional,name)==true then return end
    if s.main_set[name]==nil then s.main_set[name]=group; s.main_count=s.main_count+1
    elseif s.main_set[name]~=group then s.conflict=true end
    if s.reviewed then
        local member=s.reviewed.objectives[name]
        if not member or field(definition,"header")~=member[3] then
            s.reviewed_unknown=true
        elseif s.reviewed_key and s.reviewed_key~=member[1] then
            s.reviewed_conflict=true
        else
            s.reviewed_key=member[1]; s.reviewed_name=member[2]
        end
        return
    end
    if s.numbered then
        local index=count(field(s.numbered.by_objective,name))
        local documented=s.numbered.evidence_status=="VERIFIED_DOCUMENTED_ROUTE"
        if index and index>=1 and index<=s.numbered.total_stages then
            if documented and field(s.numbered.headers,name)~=field(definition,"header") then s.number_unmapped=true
            elseif s.stage_index and s.stage_index~=index then s.number_conflict=true else s.stage_index=index end
        else s.number_unmapped=true end
        -- A native end_event may be an early repair event. In a documented route,
        -- the reviewed objective membership, not generic event/escape audio, decides ordinal.
        if documented then return end
    end
    local phase=s.phases[name]
    if not phase then return end
    local event=row and row.event_type or call(o,"event_type")
    if phase=="FINALE" and event=="end_event" and field(definition,"event_type")==event then s.finale=true
    elseif phase=="MID_EVENT" and event=="mid_event" and field(definition,"event_type")==event then s.mid=true
    elseif phase=="EVACUATION" and field(definition,"header")==s.catalog.evac_headers[name] and field(definition,"music_wwise_state")=="escape_event" and call(o,"music_wwise_state")=="escape_event" then s.evac=true
    else s.conflict=true end
end
local function stage_main_set(s,available)
    local st=s.session
    if s.mode~="coop_complete_objective" or not s.catalog or not available then return end
    if s.evac then st.trace_evac35=true end
    local names={}; for name in pairs(s.main_set) do names[#names+1]=name end; table.sort(names)
    local signature=table.concat(names,";")
    local members={}; for i,name in ipairs(names) do members[i]=name..":"..s.main_set[name] end
    local trace_signature=table.concat(members,";")
    if not st.ready_observed or trace_signature~=st.last_trace_set then
        local baseline=not st.ready_observed
        st.ready_observed=true; st.last_trace_set=trace_signature; st.set_id=(st.set_id or 0)+1
        pcall(stage_trace,st,"MAIN_SET",{set_id=st.set_id,members=#names,origin=baseline and "READY_BASELINE" or "POST_READY",complete_history=false,scope_complete=not s.conflict,entry_witness=st.entry_witness35 or U,trace_gaps=st.trace_gap35 or 0})
        for i,name in ipairs(names) do
            pcall(stage_trace,st,"MAIN_MEMBER",{set_id=st.set_id,member=i,objective_id=name,group_id=s.main_set[name]})
        end
    end
    s.main_signature=signature
end
local function stage_resolve(s,available)
    local st=s.session
    if stage_session~=st or local_phase~="mission" then return end
    if not s.catalog then stage_publication34.status(st,"UNMAPPED_OBJECTIVE"); return end
    if s.mode=="survival" then
        local wave=count(call(s.game_mode,"get_current_wave"))
        local island=count(call(s.game_mode,"get_islands_completed"))
        if not stage_wave_limit then
            local ok,settings=pcall(require,"scripts/settings/hordes_mode_settings")
            if ok then stage_wave_limit=count(field(settings,"waves_per_island")) end
        end
        if wave and wave>0 and island and stage_wave_limit and stage_wave_limit>0 and wave<=stage_wave_limit then
            stage_publish(st,"wave:"..island..":"..wave,"Etap misji: Fala "..wave.."/"..stage_wave_limit)
        else stage_publication34.status(st,"NATIVE_SYNC_PENDING") end
        return
    elseif s.mode=="expedition" then
        local n,total=s.exp_current,s.exp_total
        local index=count(call(s.game_mode,"current_location_index"))
        if available and s.exp_count==1 and n and total and n>0 and n<=total and index==n then
            local section="exp:"..n.."/"..total
            stage_publish(st,section..(s.evac and ":evac" or ""),"Etap misji: "..n.."/"..total..(s.evac and " - Ewakuacja" or ""),section)
        else stage_publication34.status(st,available and "AMBIGUOUS_STAGE" or "NATIVE_SYNC_PENDING") end
        return
    end
    stage_main_set(s,available)
    if not available then stage_publication34.status(st,"NATIVE_SYNC_PENDING"); return end
    if s.main_count==0 then stage_publication34.status(st,"NO_CURRENT_OBJECTIVE"); return end
    if s.conflict or s.number_conflict or s.reviewed_conflict then
        stage_publication34.status(st,"OVERLAPPING_TRANSITION"); return
    end
    local numbered=s.numbered
    if not numbered or s.number_unmapped or not s.stage_index then
        stage_publication34.status(st,not numbered and s.reviewed_key and not s.reviewed_unknown and "AMBIGUOUS_STAGE" or "UNMAPPED_OBJECTIVE"); return
    end
    if st.last_ordinal and s.stage_index<st.last_ordinal then
        -- Only an independently observed reset may retire the previous ordinal.
        stage_publication34.status(st,"AMBIGUOUS_STAGE"); return
    end
    local info=field(numbered.stages,s.stage_index)
    local name=field(info,"name")
    if type(name)~="string" or name=="" then stage_publication34.status(st,"UNMAPPED_OBJECTIVE"); return end
    local key="ordinal:"..s.stage_index.."/"..numbered.total_stages
    local text="Etap misji: "..s.stage_index.."/"..numbered.total_stages.." - "..name
    st.last_ordinal=s.stage_index; st.last_known_main=s.main_signature
    if st.participation34 then st.participation34.last_ordinal=s.stage_index end
    stage_publish(st,key,text)
end
local function stage_objective_changed(_,name)
    local st=stage_session
    if not st or local_phase~="mission" then return end
    if st.mode=="coop_complete_objective" or (st.mode=="expedition" and (name=="expedition_location" or name=="objective_expedition_clear_extraction" or name=="objective_expedition_enter_valkyrie")) then stage_dirty() end
end
local function stage_active_get(sys,name,group)
    local f=field(sys,"active_objective")
    if type(f)~="function" then return false end
    return pcall(f,sys,name,group)
end
local function stage_objective_meta(sys,o,name,group)
    if not o or call(o,"locally_added")~=false or call(o,"name")~=name then return end
    local raw_group=count(call(o,"group_id"))
    if raw_group==nil or raw_group~=group or call(sys,"active_objective",name,group)~=o then return end
    local definition=call(sys,"objective_definition",name)
    local category=native_name(call(o,"objective_category"))
    if not definition or field(definition,"objective_category")~=category or (category~="default" and category~="overarching" and category~="side_mission") then return end
    local hud=call(o,"use_hud")
    if type(hud)~="boolean" then return end
    return {objective_id=name,group_id=raw_group,requested_group_id=group,objective_category=category,event_type=enum(call(o,"event_type"),objective_event_types),
        header=native_name(field(definition,"header")),use_hud=hud,visible=stage_visible(o)}
end
local function stage_trace_before(method,sys,name,group)
    local st=stage_session
    if not st or st.mode~="coop_complete_objective" or local_phase~="mission" or native_name(name)==U then return end
    if method~="reset_mission_objective" and (st.trace_closed or st.trace_lines>=STAGE_TRACE_RUN_LIMIT
        or stage_trace_lines>=STAGE_TRACE_CAPTURE_LIMIT) then return end
    local state=Managers and Managers.state
    local mm,spawner,gm=field(state,"mission"),field(state,"unit_spawner"),field(state,"game_mode")
    if not mm or not spawner or not gm or call(mm,"mission_name")~=st.mission or (st.mission_manager and st.mission_manager~=mm) or (st.spawner and st.spawner~=spawner) or (st.gm and st.gm~=gm) or call(field(state,"extension"),"system","mission_objective_system")~=sys then return end
    local catalog=stage_catalog[st.mission]; local template=call(mm,"mission")
    st.observed_template=native_name(field(template,"objectives"))
    if not catalog or field(template,"objectives")~=catalog.template or field(template,"game_mode_name")~=st.mode then return end
    if group==nil then group=method=="start_mission_objective" and call(sys,"get_override_group_id_from_objective",name) or nil; group=group or 0 end
    group=count(group); if not group then return end
    local ok,before=stage_active_get(sys,name,group)
    if not ok then stage_trace(st,"TRACE_GAP",{reason="ACTIVE_READ_BEFORE",objective_id=name}); return end
    st.op_order=st.op_order+1
    local ready=call(spawner,"is_hot_join_sync_complete")==true
    if not ready then st.ready_observed=false end
    return {st=st,sys=sys,mm=mm,spawner=spawner,gm=gm,name=name,group=group,before=before,meta=stage_objective_meta(sys,before,name,group),order=st.op_order,
        origin=ready and st.ready_observed and "POST_READY" or "PRE_BASELINE"}
end
local function stage_trace_after(method,tx)
    if not tx or stage_session~=tx.st or local_phase~="mission" then return end
    local state=Managers and Managers.state
    if field(state,"mission")~=tx.mm or field(state,"unit_spawner")~=tx.spawner or field(state,"game_mode")~=tx.gm or call(field(state,"extension"),"system","mission_objective_system")~=tx.sys then return end
    local ok,after=stage_active_get(tx.sys,tx.name,tx.group)
    if not ok then stage_trace(tx.st,"TRACE_GAP",{reason="ACTIVE_READ_AFTER",objective_id=tx.name,op_order=tx.order}); return end
    local event,meta
    if method=="start_mission_objective" then
        if not tx.before and after then event="ACTIVE"; meta=stage_objective_meta(tx.sys,after,tx.name,tx.group) end
    elseif method=="end_mission_objective" or method=="reset_mission_objective" then
        if tx.before and tx.before~=after then event=method=="end_mission_objective" and "COMPLETED" or "RESET"; meta=tx.meta end
    elseif method=="set_objective_show_ui" and tx.before and tx.before==after and tx.meta then
        local current=stage_objective_meta(tx.sys,after,tx.name,tx.group)
        if current and current.use_hud~=tx.meta.use_hud then event="VISIBILITY"; meta=current end
    end
    if event=="RESET" and after==nil and meta and meta.visible and tx.st.last_ordinal then
        local catalog=stage_catalog[tx.st.mission]
        local route=catalog and catalog.numbered
        local template=call(tx.mm,"mission")
        if route and route.level==field(template,"level") and route.by_objective[tx.name]==tx.st.last_ordinal
            and (not route.headers or route.headers[tx.name]==meta.header) then
            tx.st.last_ordinal=nil
            if tx.st.participation34 then tx.st.participation34.last_ordinal=nil end
        end
    end
    if event and not meta then
        stage_trace(tx.st,"TRACE_GAP",{reason="OBJECTIVE_META_UNKNOWN",objective_id=tx.name,op_order=tx.order})
    elseif event and meta then
        meta.origin=tx.origin; meta.op_order=tx.order
        meta.replacement=tx.before~=nil and after~=nil and tx.before~=after
        stage_trace(tx.st,event,meta)
    end
end
local function stage_wave_changed()
    if stage_session and stage_session.mode=="survival" then stage_dirty() end
end

local function observe_objectives(state,mode,label,force,stage_only)
    local stage_ok,stage=pcall(stage_prepare,state,mode,label)
    if not stage_ok then stage=nil end
    if stage_only and not stage then return end
    if stage_only and mode=="survival" then pcall(stage_resolve,stage,true); return end
    local sys=call(field(state,"extension"),"system","mission_objective_system")
    local objectives=call(sys,"active_objectives")
    local entry = not stage_only and label == "SYNC"
    local check_finale = entry and mode == "coop_complete_objective"
    if type(objectives)~="table" then
        if stage then pcall(stage_resolve,stage,false) end
        if stage_only then return end
        if entry then emit("ENTRY_OBJECTIVES",{main_end_event=U}) end
        emit("OBJECTIVES",{available=false}); return
    end
    local main_end_event = U
    local rows=not stage_only and {} or nil; local n=0
    for o in pairs(objectives) do
        n=n+1
        local event_type
        local r
        if not stage_only and (n <= MAX_OBJECTIVES or (check_finale and main_end_event == U)) then
            event_type = enum(call(o,"event_type"),objective_event_types)
            if check_finale and event_type == "end_event" and call(o,"is_side_mission") == false then
                main_end_event = "OBSERVED"
            end
        end
        if not stage_only and n<=MAX_OBJECTIVES then
            r={event_type=event_type,objective=native_name(call(o,"name")),kind=native_name(call(o,"objective_type")),group=count(call(o,"group_id")) or U,stage=count(call(o,"stage")) or U,stage_count=count(call(o,"stage_count")) or U,objective_progress=number(call(o,"progression")) or U,increment=number(call(o,"incremented_progression")) or U,max_increment=number(call(o,"max_incremented_progression")) or U,backfill_off_definition=U}
            local b=call(o,"turn_off_backfill"); if type(b)=="boolean" then r.backfill_off_definition=b end
            if call(o,"has_second_progression")==true then r.second_progress=number(call(o,"second_progression")) or U end
            rows[#rows+1]=r
        end
        if stage and not pcall(stage_observe_objective,stage,sys,o,r) then stage=nil end
    end
    if stage then pcall(stage_resolve,stage,true) end
    if stage_only then return end
    if entry then
        emit("ENTRY_OBJECTIVES",{main_end_event=main_end_event})
    end
    table.sort(rows,function(a,b) return line_fields(a)<line_fields(b) end)
    local sigs={}; for _,r in ipairs(rows) do sigs[#sigs+1]=line_fields(r) end
    local signature=tostring(n)..":"..table.concat(sigs,";")
    if force or signature~=last_objectives then
        last_objectives=signature; emit("OBJECTIVES",{available=true,count=n,shown=#rows})
        for _,r in ipairs(rows) do emit("OBJECTIVE",r) end
    end
end
local function snapshot(label,force)
    if not active then return end
    local party=party_snapshot()
    local f=cohort_fields(party); f.label=label; f.clock_semantics="LOCAL_FRAME_TIME"
    f.local_gameplay_seen=active.play==true; f.sync_seen=active.sync==true
    local state,mode,activity,presence=classify_local()
    f.mode=mode; f.native_mode=mode; f.presence_activity=presence; f.local_phase=local_phase
    f.local_activity=running and activity or (local_phase=="loading" or local_phase=="score") and local_phase or activity
    f.activity=f.local_activity
    f.mission=native_name(call(field(state,"mission"),"mission_name"))
    if f.mission==U and running then f.mission=running.mission end
    f.mission_age_proven=false; f.loading_duration_s=active.loading_duration or U
    f.sync_duration_s=active.sync_duration or U; f.local_elapsed_s=U
    local tm=Managers and Managers.time
    if running and call(tm,"has_timer","gameplay")==true then f.native_gameplay_clock_s=number(call(tm,"time","gameplay")) or U else f.native_gameplay_clock_s=U end
    local nc=running and count(call(Managers and Managers.connection,"num_members")) or nil; f.connected_members=nc or U
    f.local_human_roster_count=U; f.original_teammates_in_local_mission=U; f.local_mission_identity_complete=U
    f.local_human_present=U
    if running and f.activity=="mission" then
        local humans=call(Managers and Managers.player,"human_players")
        if type(humans)=="table" then
            local n,matched,complete=0,0,true; local seen={}
            for _,player in pairs(humans) do
                n=n+1; local id=account_id(call(player,"account_id"))
                if not id or seen[id] then complete=false
                else
                    seen[id]=true
                    if active.origin.known and active.origin.ids[id] then matched=matched+1 end
                end
            end
            local local_present=seen[party.local_id]==true
            if local_present or (party.local_id and complete) then f.local_human_present=local_present end
            f.local_human_roster_count=n; f.local_mission_identity_complete=complete and local_present
            if active.origin.known and f.local_mission_identity_complete then f.original_teammates_in_local_mission=matched end
        end
    end
    f.total_mission_progress=U; f.linear_path_fraction=U
    if running and f.activity=="mission" then
        local path=field(state,"main_path")
        if call(path,"path_type")=="linear" and call(path,"is_main_path_available")==true and call(path,"is_main_path_ready")==true then
            local side_system=call(field(state,"extension"),"system","side_system")
            local side=call(side_system,"get_side_from_name","heroes")
            local side_id=count(field(side,"side_id"))
            if side_id and side_id>0 and call(path,"ahead_unit",side_id) then
                local frac=number(call(path,"furthest_travel_percentage",side_id))
                if frac and frac>=0 and frac<=1 then f.linear_path_fraction=frac end
            end
        end
    end
    if running then f.local_elapsed_s=clock-running.started end
    emit("SNAPSHOT",f)
    if not running or f.activity~="mission" then return end
    observe_objectives(state,mode,label,force,false)
end
-- B18 HOTFIX5: DMF generic_hook/create_hook return no success receipt.
-- Never submit a method name that a resolved class does not expose. For a
-- delayed class, retry resolution in the existing update, not in every HUD call.
local hook_reg5 = {entries={}, next_retry=0}
function hook_reg5.set(entry, status)
    if entry.status == status then return end
    entry.status = status
    if status == "UNSUPPORTED" or status == "FAILED" then
        protected("HOOK",emit,"HOOK_REGISTER_STATUS",{class=entry.cls,method=entry.method,status=status})
    end
end
function hook_reg5.observe(entry)
    if not entry.observed then
        entry.observed = true
        if not entry.registered then entry.registered=true; hook_count=hook_count+1 end
        hook_reg5.set(entry,"OBSERVED")
    end
end
function hook_reg5.try(entry)
    local cls = rawget(_G,entry.cls) or (CLASS and rawget(CLASS,entry.cls))
    if type(cls) ~= "table" then hook_reg5.set(entry,"DEFERRED"); return end
    local method = cls[entry.method]
    if type(method) ~= "function" then hook_reg5.set(entry,"UNSUPPORTED"); return end
    local api = entry.kind == "safe" and mod.hook_safe or mod.hook
    if type(api) ~= "function" then hook_reg5.set(entry,"FAILED"); return end
    local function handler(...)
        hook_reg5.observe(entry)
        return entry.handler(...)
    end
    local ok = pcall(api,mod,cls,entry.method,handler)
    if not ok then hook_reg5.set(entry,"FAILED"); return end
    -- With this pinned DMF, a new wrapper proves that create_hook ran;
    -- an already-shared wrapper gives no per-mod registry receipt. Keep the
    -- latter explicitly UNCONFIRMED until this exact callback is observed.
    if type(cls[entry.method]) == "function" and cls[entry.method] ~= method then
        entry.registered=true; hook_count=hook_count+1
        hook_reg5.set(entry,"REGISTERED")
    else
        hook_reg5.set(entry,"REQUESTED_UNCONFIRMED")
    end
end
function hook_reg5.add(cls,method,kind,handler)
    local entry={cls=cls,method=method,kind=kind,handler=handler}
    hook_reg5.entries[#hook_reg5.entries+1]=entry
    hook_reg5.try(entry)
end
function hook_reg5.retry()
    if clock < hook_reg5.next_retry then return end
    hook_reg5.next_retry=clock+0.25
    for _,entry in ipairs(hook_reg5.entries) do
        if entry.status == "DEFERRED" then hook_reg5.try(entry) end
    end
end
function hook_reg5.summary()
    local result={hooks_requested=#hook_reg5.entries,hooks_registered=hook_count,hooks_observed=0,
        hooks_deferred=0,hooks_unsupported=0,hooks_failed=0,hooks_unconfirmed=0}
    for _,entry in ipairs(hook_reg5.entries) do
        if entry.observed then result.hooks_observed=result.hooks_observed+1 end
        local key=entry.status=="DEFERRED" and "hooks_deferred" or entry.status=="UNSUPPORTED" and "hooks_unsupported"
            or entry.status=="FAILED" and "hooks_failed" or entry.status=="REQUESTED_UNCONFIRMED" and "hooks_unconfirmed"
        if key then result[key]=result[key]+1 end
    end
    return result
end
local function safe_hook(cls,method,handler)
    hook_reg5.add(cls,method,"safe",function(...) if enabled then protected(method,handler,...) end end)
end
local function before_hook(cls,method,handler)
    hook_reg5.add(cls,method,"normal",function(func,...)
        if enabled then protected(method,handler,...) end
        return func(...)
    end)
end
before_hook("PartyImmateriumManager","wanted_mission_selected",function(_,id,private)
    local f=safe_mission_params(id); local route=f.route; f.private_requested=private==true; begin(route,f)
end)
safe_hook("PartyImmateriumManager","_handle_party_game_state_update_event",party_state)
safe_hook("PartyImmateriumManager","_handle_party_update_event",roster)
safe_hook("PartyImmateriumManager","_handle_party_vote_update_event",function(pm,event)
    local vote=event or call(pm,"party_vote_state")
    local typ=enum(field(vote,"type"),vote_set); local st=enum(field(vote,"state"),vote_set)
    if not active and (typ~="start_matchmaking" or st~="ONGOING") then return end
    local initiator=U
    local started_by=account_id(field(vote,"started_by_account_id"))
    if started_by then
        local party=party_snapshot(pm)
        if started_by==party.local_id then initiator="LOCAL_PLAYER"
        elseif party.known and party.ids[started_by] then initiator="PARTY_MEMBER" end
    end
    if not active then
        local route=initiator=="LOCAL_PLAYER" and "PARTY_LOCAL_VOTE" or initiator=="PARTY_MEMBER" and "PARTY_MEMBER_VOTE" or "PARTY_NATIVE_VOTE"
        ensure(route)
    end
    local f={vote_type=typ,vote_state=st,vote_initiator=initiator}
    local key=line_fields(f)
    if key~=last_vote then last_vote=key; emit("PARTY_VOTE",f) end
end)
safe_hook("PartyImmateriumManager","_mission_matchmaking_aborted",function(_,why) if active then emit("MATCHMAKING_ABORT",{reason=reason(why)}); finish("MATCHMAKING_ABORT") end end)
safe_hook("PartyImmateriumManager","_on_join_party",function(pm,reconnect) if active then local f=cohort_fields(party_snapshot(pm)); f.reconnect=reconnect==true; emit("PARTY_JOINED",f) end end)
safe_hook("PartyImmateriumManager","_on_join_party_error",function(_,why) if active then emit("PARTY_JOIN_ERROR",{reason=reason(why)}); finish("PARTY_JOIN_ERROR") end end)
safe_hook("PartyImmateriumManager","_hot_join_ticket",function() ensure("NATIVE_HOTJOIN"); active.hotjoin=true; emit("HOTJOIN_TICKET_REQUEST",{confirmed_join=false,progress=U}) end)
safe_hook("Matchmaker","fetch_queue_ticket_mission",function(_,id,_,private) if active then local f=safe_mission_params(id); f.private_requested=private==true; emit("NATIVE_MISSION_TICKET_REQUEST",f) end end)
safe_hook("Matchmaker","fetch_queue_ticket_mission_hotjoin",function() if active then active.hotjoin=true; emit("NATIVE_HOTJOIN_TICKET_REQUEST",{confirmed_join=false}) end end)
before_hook("SocialMenuRosterView","cb_show_popup_menu_for_player",function(self,info)
    if mod:get("social_enabled")==false or self._popup_menu then return end
    selected={info=info,tab=tabs[self._current_list_index] or U,last=nil}
    local f=cached_presence(info); f.tab=selected.tab; f.native_join_allowed=U; emit("SOCIAL_SELECTED",f)
end)
hook_reg5.add("SocialService","can_join_party","normal",function(func,self,info,...)
        local result=pack(func(self,info,...))
        if enabled and selected and selected.info==info and mod:get("social_enabled")~=false then
            protected("SOCIAL_ELIGIBILITY",function()
                local f=cached_presence(info); f.tab=selected.tab; if type(result[1])=="boolean" then f.native_join_allowed=result[1] else f.native_join_allowed=U end
                f.native_reason=result[2]==nil and "UNSPECIFIED" or enum(result[2],social_reason_set)
                local k=line_fields(f); if selected.last~=k then selected.last=k; emit("SOCIAL_ELIGIBILITY",f) end
            end)
        end
        return unpack_values(result,1,result.n)
end)
safe_hook("SocialMenuRosterView","_remove_popup_menu",function() selected=nil end)
safe_hook("SocialMenuRosterView","destroy",function() selected=nil end)
before_hook("SocialMenuRosterView","cb_join_players_party",function(self,info)
    local tab=tabs[self._current_list_index] or U; local f={tab=tab}
    if mod:get("social_enabled")~=false then f=cached_presence(info); f.tab=tab end
    f.whole_party_transfer_guaranteed=false; begin("SOCIAL_JOIN",f)
end)
before_hook("MultiplayerSessionManager","party_immaterium_join_server",function(_,session)
    ensure("PARTY_SESSION_JOIN")
    observe_assignment(session,"SESSION_JOIN")
    emit("MISSION_SESSION_JOIN_REQUEST",cohort_fields(party_snapshot()))
end)
safe_hook("SessionBootBase","_set_state",function(self,new_state)
    if field(self,"_matched_game_session_id")~=nil and field(self,"_party_id")~=nil then
        if not active and new_state=="fetchingserverdetails" then ensure("PARTY_SESSION_BOOT") end
        if active then emit("SESSION_BOOT",{state=enum(new_state,boot_set)}) end
    end
end)
before_hook("PartyImmateriumMissionSessionBoot","_start_handshaking",function(self)
    ensure("PARTY_SESSION_BOOT")
    observe_assignment(field(self,"_matched_game_session_id"),"SESSION_BOOT")
    local d=field(self,"_server_details")
    schema(d,"server_details","BEFORE_GAMEPLAY"); local sd=field(d,"serverDetails"); schema(sd,"server_details_nested","BEFORE_GAMEPLAY"); schema(field(sd,"properties"),"server_properties","BEFORE_GAMEPLAY"); schema(field(d,"info"),"server_info","BEFORE_GAMEPLAY"); schema(field(d,"gameSession"),"server_game_session","BEFORE_GAMEPLAY"); schema(field(d,"sessionSettings"),"server_session_settings","BEFORE_GAMEPLAY")
end)
safe_hook("PartyImmateriumMissionSessionBoot","_failed",function(_,why) if active then emit("SESSION_BOOT_FAILED",{reason=reason(why)}); finish("BOOT_FAILED") end end)
local function enter_run(self,from_pending)
    local ss=field(self,"_shared_state")
    local _,mode,activity,presence=classify_local()
    local mission=native_name(field(ss,"mission_name"))
    if mission==U then mission=native_name(call(field(Managers and Managers.state,"mission"),"mission_name")) end
    if running and running.instance==self then return end
    if activity=="hub" then
        stage_clear()
        local_phase="hub"; if active then finish("HUB_ENTER") end; running=nil; pending_run=nil; next_sample=nil; return
    end
    if activity~= "mission" then
        stage_clear()
        local_phase=activity
        if activity==U and not from_pending then
            pending_run={instance=self,deadline=clock+10,next_check=clock+1}
        end
        if enabled and not from_pending then emit("LOCAL_STATE",{native_mode=mode,local_activity=activity,presence_activity=presence}) end
        if activity~=U then pending_run=nil end
        return
    end
    stage_attach_pending=false
    stage_enter(self,mode,mission)
    pending_run=nil; ensure("LOCAL_MISSION_ENTER"); running={instance=self,started=clock,mission=mission}; active.play=true; local_phase="mission"; next_sample=clock+5; last_objectives=nil
    if active.loading_at then active.loading_duration=clock-active.loading_at end
    emit("GAMEPLAY_ENTER",{mission=mission,activity=activity,local_activity=activity,native_mode=mode,presence_activity=presence,challenge=number(field(ss,"challenge")) or U,resistance=number(field(ss,"resistance")) or U}); snapshot("ENTER",true)
    if active.sync and not active.sync_snapshot then active.sync_snapshot=true; snapshot("SYNC",true) end
end
safe_hook("StateLoading","on_enter",function()
    stage_clear(nil,"LOADING")
    local_phase="loading"; pending_run=nil
    if active then active.loading_at=clock; emit("LOADING",cohort_fields(party_snapshot())) end
end)
safe_hook("GameplayStateRun","on_enter",function(self) enter_run(self,false) end)
local function stage_reattach(self)
    if not stage_attach_pending then return end
    if stage_session then stage_attach_pending=false; return end
    -- Begin the bounded retry only when the existing native Run update occurs.
    if stage_attach_pending==true then stage_attach_pending={deadline=clock+10,next_check=clock} end
    local pending=stage_attach_pending
    if clock>pending.deadline then stage_attach_pending=false; return end
    if clock<pending.next_check then return end
    pending.next_check=clock+1
    local state,mode,activity=classify_local()
    if activity~="mission" then
        if activity~=U then stage_attach_pending=false end
        return
    end
    local mission=native_name(call(field(state,"mission"),"mission_name"))
    local shared=field(self,"_shared_state")
    if mission==U or native_name(field(shared,"mission_name"))~=mission then return end
    stage_attach_pending=false
    stage_enter(self,mode,mission,"REATTACH")
    local_phase="mission"
    -- No synthetic matchmaking attempt; the existing stage observer consumes the same native data.
end
safe_hook("GameplayStateRun","update",function(self)
    if stage_attach_pending then protected("STAGE_REATTACH",stage_reattach,self) end
end)
safe_hook("GameplayStateRun","rpc_sync_clock",function(self,_,time,offset)
    if stage_session and stage_session.instance==self then stage_dirty() end
    if not active or active.clock_sync then return end
    active.clock_sync=true; active.clock_sync_at=clock; emit("CLOCK_SYNC",{native_clock_s=number(time) or U,native_gameplay_clock_s=number(time) or U,offset=number(offset) or U,mission_age_proven=false})
end)
-- 1.14 native synchronization RPC; observed completion is not inferred from hook availability.
safe_hook("UnitSpawnerManager","rpc_hot_join_sync_complete",function(self)
    if call(self,"is_hot_join_sync_complete")~=true then return end
    stage_dirty()
    if active and not active.sync then
        active.sync=true
        if active.clock_sync_at then active.sync_duration=clock-active.clock_sync_at end
        emit("NATIVE_SYNC_COMPLETE",{ongoing_mission_proven=false,sync_duration_s=active.sync_duration or U})
        if running and not active.sync_snapshot then active.sync_snapshot=true; snapshot("SYNC",true) end
    end
end)
before_hook("GameplayStateRun","on_exit",function(self)
    if pending_run and pending_run.instance==self then pending_run=nil end
    stage_clear(self,"GAMEPLAY_EXIT")
    if running and running.instance==self then
        if active then snapshot("EXIT",true); emit("GAMEPLAY_EXIT",cohort_fields(party_snapshot())) end
        running=nil; next_sample=nil; local_phase=U
    end
end)
safe_hook("StateVictoryDefeat","on_enter",function(self)
    stage_clear(nil,"VICTORY_DEFEAT")
    if active then emit("ROUND_RESULT",{result=enum(field(self,"_end_result"),{won=true,lost=true,defeat=true,victory=true,failed=true,aborted=true})}) end
end)
safe_hook("StateGameScore","on_enter",function(self)
    stage_clear(nil,"SCORE")
    local_phase="score"; pending_run=nil
    if active then emit("ROUND_SCORE",{mission=native_name(field(self,"_played_mission"))}) end
end)
-- Read-only change signals. Coalesced once in the existing update callback.
for _,method in ipairs({"start_mission_objective","end_mission_objective","reset_mission_objective","set_objective_show_ui"}) do
    local method=method
    hook_reg5.add("MissionObjectiveSystem",method,"normal",function(func,...)
            if not enabled then return func(...) end
            local sys,name,group=...
            local tx_ok,tx=pcall(stage_trace_before,method,sys,name,group)
            local result=pack(func(...))
            -- Never swallow or repeat the native call. Diagnostics cannot change its results.
            if tx_ok and tx then protected("STAGE_TRACE",stage_trace_after,method,tx) end
            protected("STAGE_DIRTY",stage_objective_changed,sys,name)
            return unpack_values(result,1,result.n)
    end)
end
safe_hook("MissionObjectiveSystem","rpc_update_mission_objective_increment",function(self,_,name_id)
    if stage_session and stage_session.mode=="expedition" and field(field(NetworkLookup,"mission_objective_names"),name_id)=="expedition_location" then stage_dirty() end
end)
safe_hook("MissionObjectiveSystem","propagate_objective_increment",function(self,o)
    if stage_session and stage_session.mode=="expedition" and call(o,"name")=="expedition_location" then stage_dirty() end
end)
for _,method in ipairs({"_load_location_by_index","rpc_load_and_spawn_location","rpc_expedition_on_location_setup"}) do
    safe_hook("ExpeditionGenerationHandler",method,function()
        if stage_session and stage_session.mode=="expedition" then stage_dirty() end
    end)
end
for _,method in ipairs({"on_wave_started","rpc_client_hordes_set_progress_data","on_island_completed"}) do
    safe_hook("GameModeSurvival",method,stage_wave_changed)
end
safe_hook("UIConstantElements","_add_element",function(self,definition)
    if field(definition,"class_name")=="ConstantElementChat" then stage_dirty() end
end)
function mod.update(dt)
    if finite(dt) and dt>=0 then clock=clock+dt end
    hook_reg5.retry()
    if not enabled then return end
    if pending_run and clock>=pending_run.next_check then
        if clock>pending_run.deadline then pending_run=nil
        else local p=pending_run; p.next_check=clock+1; protected("PENDING_ENTER",enter_run,p.instance,true) end
    end
    if active then
        if clock-active.started>3600 then protected("TTL",finish,"CAPTURE_TIMEOUT"); running=nil
        elseif running and clock>=(next_sample or 0) then
            local interval=number(mod:get("sample_interval")) or 15; interval=math.max(5,math.min(60,interval)); next_sample=clock+interval
            protected("PERIODIC",snapshot,"PERIODIC",false)
        end
    end
    local stage=stage_session
    if stage and (stage.dirty or clock>=(stage.chat_retry_at or math.huge)) then
        stage.dirty=false
        if stage.chat_retry_at and clock>=stage.chat_retry_at then stage.chat_retry_at=nil end
        protected("MISSION_STAGE",function()
            local state,mode,activity=classify_local()
            if activity=="mission" then observe_objectives(state,mode,"STAGE_CHANGE",false,true) end
        end)
    end
end
local function reset_capture()
    stage_clear(nil,"CAPTURE_RESET")
    stage_attach_pending=false
    active=nil; selected=nil; running=nil; pending_run=nil; next_sample=nil; local_phase=U; last_state=nil; last_roster=nil; last_roster_party=nil; last_vote=nil; last_objectives=nil; attempt_lines=0; capture_lines=0; suppressed=0; diagnostic_errors=0; schema_last={}
end
local function start_capture(restart)
    if capture_started and enabled and not restart then return end
    if capture_started and enabled and restart then finish("USER_RESTART") end
    reset_capture(); enabled=true; capture_started=true; stage_attach_pending=true
    local fields=hook_reg5.summary()
    fields.policy="READ_ONLY"; fields.line_limit=MAX_LINES; fields.attempt_limit=MAX_ATTEMPT_LINES
    emit("CAPTURE_START",fields)
end
local function stop_capture()
    if enabled then finish("USER_STOP"); emit("CAPTURE_STOP",{diagnostic_errors=diagnostic_errors,suppressed=suppressed},true) end
    enabled=false; capture_started=false; reset_capture()
end
function mod.on_enabled() if not mod._sf133_migrate_disabled and mod:get("capture_enabled")~=false then protected("ENABLE",start_capture) end end
function mod.on_disabled() protected("DISABLE",stop_capture) end
function mod.on_setting_changed(id) if id=="capture_enabled" then if mod:get(id)==true then protected("SETTING",start_capture) else protected("SETTING",stop_capture) end elseif id=="social_enabled" and mod:get(id)==false then selected=nil end end
function mod.on_unload() protected("UNLOAD",stop_capture) end
mod:command("smm_diag","SmartMatchmaking diagnostics: start / stop / status / snapshot",function(arg)
    if arg=="start" then protected("COMMAND_START",start_capture,true); mod:echo("SmartMatchmaking: capture ON (local log only)")
    elseif arg=="stop" then protected("COMMAND_STOP",stop_capture); mod:echo("SmartMatchmaking: capture OFF")
    elseif arg=="snapshot" then if enabled then protected("COMMAND_SNAPSHOT",function() ensure("MANUAL_SNAPSHOT"); snapshot("MANUAL",true) end) end
    else
        local h=hook_reg5.summary()
        mod:echo("SmartMatchmaking: %s | registered: %d/%d | observed: %d | deferred: %d | unsupported: %d | failed: %d | unconfirmed: %d | attempt: %d | lines: %d | errors: %d",enabled and "ON" or "OFF",h.hooks_registered,h.hooks_requested,h.hooks_observed,h.hooks_deferred,h.hooks_unsupported,h.hooks_failed,h.hooks_unconfirmed,active and active.id or 0,capture_lines,diagnostic_errors)
    end
end)
if enabled then protected("STARTUP",start_capture) end
