local mod = get_mod("PenanceAdvisor")

mod.cache_builder = mod.cache_builder or {}
function mod.cache_builder.local_player85(pm)
    local m=Managers
    local current,connection=m and m.player,m and m.connection
    if not current or current.__deleted or pm and current~=pm or type(current._num_players)~="number" or current._num_players<=0
        or not connection or connection.__deleted or type(connection.is_initialized)~="function"
        or type(current.local_player_safe)~="function" then return nil end
    local ready,initialized=pcall(connection.is_initialized,connection)
    if not ready or initialized~=true then return nil end
    local ok,player=pcall(current.local_player_safe,current,1)
    return ok and player and not player.__deleted and not player.remote and player or nil
end
function mod.cache_builder.account_scope85()
    local m=Managers;local backend,save=m and m.backend,m and m.save
    if not backend or backend.__deleted or backend._initialized~=true or not save or save.__deleted then return nil end
    if type(save.save_data_account_id)~="function" or type(backend.authenticated)~="function" or type(backend.account_id)~="function" then return nil end
    local ok,saved=pcall(save.save_data_account_id,save)
    if not ok or type(saved)~="string" or saved=="" or saved=="default" then return nil end
    local ready,auth=pcall(backend.authenticated,backend)
    if not ready or auth~=true then return nil end
    local valid,account=pcall(backend.account_id,backend)
    if not valid or type(account)~="string" or account=="" or account=="default" then return nil end
    return account,saved,backend,save,backend._initialize_promise
end

-- One optional heavy-work grant per native main-timer frame. Contenders
-- publish demand even when denied; a previous-frame request gets a bounded
-- round-robin turn. Transaction settlement never uses this optional gate.
local perf73 = {counts={}, categories={"achievement","inventory","planner","maintenance","shop","owned","discard"},
    requested={},denied_since={},max_denial={},work={},serial=0,cursor=0,probes=0,claimed=false,
    clock_mode="QPC",clock_state="PROBING",clock_reason="NONE",zero_slices=0}
mod.performance73=perf73
function perf73.add(key,n) perf73.counts[key]=(perf73.counts[key] or 0)+(n or 1) end
function perf73.frame_key74()
    local tm=Managers and Managers.time
    if not tm or type(tm.time)~="function" then return nil end
    local ok,t=pcall(tm.time,tm,"main")
    if ok and type(t)=="number" and t==t and math.abs(t)<math.huge then return t,tm end
end
function perf73.schedule_time74()
    local t=perf73.frame_key74()
    if t then return t end
    return Application.time_since_launch()
end
-- Native GameplayInitTimeSlice uses query_performance_counter and
-- time_since_query in milliseconds. This is separate from the main timer.
function perf73.fallback74(reason)
    perf73.clock_reason=reason;perf73.clock_handle=nil;perf73.clock_last=nil
    perf73.zero_slices=0;perf73.clock_state="PROBING"
    if perf73.clock_mode=="QPC" and os and type(os.clock)=="function" then
        perf73.clock_mode="OS_WORK"
    else perf73.clock_mode="COUNT_ONLY";perf73.clock_state="UNAVAILABLE" end
    perf73.clock_start=nil
end
function perf73.clock74()
    local ok,v
    if perf73.clock_mode=="QPC" then
        if perf73.clock_handle==nil then return nil end
        ok,v=pcall(Application.time_since_query,perf73.clock_handle)
    elseif perf73.clock_mode=="OS_WORK" then
        ok,v=pcall(os.clock);if ok and type(v)=="number" then v=v*1000 end
    else return nil end
    if not ok or type(v)~="number" or v~=v or v<0 or v==math.huge then
        perf73.fallback74("INVALID_OR_UNAVAILABLE");return nil
    end
    if perf73.clock_last and v<perf73.clock_last then
        perf73.fallback74("NONMONOTONIC");return nil
    end
    perf73.clock_last=v
    return v
end
function perf73.begin_clock74()
    perf73.clock_last=nil
    if perf73.clock_mode=="QPC" then
        if not Application or type(Application.query_performance_counter)~="function" or type(Application.time_since_query)~="function" then
            perf73.fallback74("QPC_UNAVAILABLE")
        else
            local ok,h=pcall(Application.query_performance_counter)
            if ok and h~=nil then perf73.clock_handle=h else perf73.fallback74("QPC_QUERY_FAILED") end
        end
    end
    perf73.clock_start=perf73.clock74()
end
function perf73.begin_frame74(t,tm)
    if perf73.grant and not perf73.claimed then perf73.add("unused_reserved_turn") end
    perf73.serial=perf73.serial+1;perf73.frame=t;perf73.timer=tm
    perf73.claimed=false;perf73.probes=0;perf73.grant=nil;perf73.pa_began=false
    local n=#perf73.categories
    for step=1,n do
        local i=(perf73.cursor+step-1)%n+1
        local kind=perf73.categories[i]
        if perf73.requested[kind]==perf73.serial-1 then
            perf73.grant=kind;perf73.cursor=i;break
        end
    end
    for _,kind in ipairs(perf73.categories) do
        if perf73.requested[kind]~=perf73.serial-1 then perf73.denied_since[kind]=nil end
    end
end
-- Native loading overlay uses this same UIManager sub-state. Do not start
-- optional hub work during world initialization or reward-report retrieval.
function perf73.hub_ready74()
    local ui=Managers and Managers.ui
    if not ui or type(ui.get_current_sub_state_name)~="function" then return false end
    if ui:get_current_sub_state_name()~="GameplayStateRun" then return false end
    local progression=Managers and Managers.progression
    -- ProgressionManager is created in StateGame.init. A missing manager or
    -- method during a world transition is not evidence that fetching ended.
    if not progression or type(progression.is_fetching_session_report)~="function" then return false end
    local ok,fetching=pcall(progression.is_fetching_session_report,progression)
    return ok and fetching==false
end
function perf73.begin_update()
    local t,tm=perf73.frame_key74()
    if t==nil then
        -- No qualified native frame: only the PA update can open an epoch.
        -- External callers share it and cannot manufacture extra epochs.
        perf73.begin_frame74(nil,nil);perf73.frame_fallback75=true
        perf73.add("frame_update_fallback")
    elseif t~=perf73.frame or tm~=perf73.timer or perf73.frame_fallback75 then
        perf73.begin_frame74(t,tm);perf73.frame_fallback75=false
    end
    perf73.pa_began=true
end
function perf73.claim(kind)
    perf73.requested[kind]=perf73.serial
    -- Every independent claim is a new work slice. The planner's nested
    -- resume explicitly reuses its already admitted outer operation.
    local t=perf73.schedule_time74()
    if perf73.claimed or perf73.grant and perf73.grant~=kind then
        perf73.add("denied_"..kind)
        local since=perf73.denied_since[kind] or t;perf73.denied_since[kind]=since
        perf73.max_denial[kind]=math.max(perf73.max_denial[kind] or 0,t-since)
        return false
    end
    local denied=perf73.denied_since[kind]
    if denied then perf73.max_denial[kind]=math.max(perf73.max_denial[kind] or 0,t-denied) end
    perf73.claimed=kind;perf73.denied_since[kind]=nil
    for i,name in ipairs(perf73.categories) do if name==kind then perf73.cursor=i;break end end
    perf73.add("grant_"..kind);perf73.begin_clock74()
    return true
end
-- A caller which discovers it is not runnable withdraws only its own
-- demand. A consumed grant remains consumed; no second frame/scheduler.
function perf73.withdraw84(kind)
    perf73.requested[kind]=nil;perf73.denied_since[kind]=nil
    if not perf73.claimed and perf73.grant==kind then perf73.grant=nil end
end
-- BetterInventory calls only for new optional hub passes, never acknowledgements.
-- No shared frame authority: do not fence independent automation indefinitely.
function perf73.claim_external74(kind)
    local t,tm=perf73.frame_key74()
    if t==nil then
        perf73.add("shared_frame_unknown")
        if not perf73.frame_fallback75 or not perf73.pa_began then return false end
    elseif t~=perf73.frame or tm~=perf73.timer or perf73.frame_fallback75 then
        perf73.begin_frame74(t,tm);perf73.frame_fallback75=false
    end
    return perf73.claim(kind)
end
function perf73.tick()
    perf73.probes=perf73.probes+1
    if perf73.probes>=128 then coroutine.yield("SEARCH_INCOMPLETE68");return end
    if perf73.probes==1 or perf73.probes%8==0 then
        local t=perf73.clock74()
        if t and perf73.clock_start and t-perf73.clock_start>=3 then coroutine.yield("SEARCH_INCOMPLETE68") end
    end
end
function perf73.record74(kind,started,mode,atomic)
    local finished=perf73.clock74()
    local w=perf73.work[kind]
    if not w then w={slices=0,measured=0,unmeasured=0,max=0,sum=0,atomic=0,atomic_max=0,atomic_sum=0};perf73.work[kind]=w end
    if atomic then w.atomic=w.atomic+1 else w.slices=w.slices+1;perf73.last_slice_ms74=nil end
    if started and finished and mode==perf73.clock_mode and finished>started then
        local ms=finished-started
        if atomic then w.atomic_max=math.max(w.atomic_max,ms);w.atomic_sum=w.atomic_sum+ms
        else w.measured=w.measured+1;w.max=math.max(w.max,ms);w.sum=w.sum+ms;perf73.last_slice_ms74=ms end
        perf73.clock_state="QUALIFIED";perf73.zero_slices=0
    else
        w.unmeasured=w.unmeasured+1
        if started and finished and mode==perf73.clock_mode and finished==started then
            perf73.zero_slices=perf73.zero_slices+1
            if perf73.zero_slices>=8 then perf73.fallback74("FROZEN_OR_INSUFFICIENT_RESOLUTION") end
        end
    end
end
function perf73.resume(thread,kind)
    local started,mode=perf73.clock74(),perf73.clock_mode
    local ok,a,b=coroutine.resume(thread)
    perf73.record74(kind,started,mode,false)
    return ok,a,b
end
function perf73.atomic_start74() return perf73.clock74(),perf73.clock_mode end
function perf73.atomic_end74(kind,started,mode) perf73.record74(kind,started,mode,true) end
function perf73.status74(reason)
    local t=perf73.schedule_time74()
    if perf73.status~=reason then
        if perf73.status and perf73.status_since then
            local duration=math.max(0,t-perf73.status_since)
            local old=perf73.status
            perf73.status_totals=perf73.status_totals or {}
            perf73.status_totals[old]=(perf73.status_totals[old] or 0)+duration
        end
        perf73.status=reason;perf73.status_since=t
        perf73.add("state_"..reason)
    end
end
function perf73.report()
    local t=perf73.schedule_time74()
    if t<(perf73.next_report or 0) then return end
    perf73.next_report=t+30
    local ok,heap=pcall(collectgarbage,"count")
    heap=ok and type(heap)=="number" and heap or nil
    if heap then perf73.peak_heap=math.max(perf73.peak_heap or 0,heap) end
    local words={}
    for key,value in pairs(perf73.counts) do words[#words+1]=key.."="..tostring(value) end
    local bi=type(get_mod)=="function" and get_mod("BetterInventory") or nil
    for key,value in pairs(bi and bi._bi_performance74 or {}) do
        if type(value)=="number" then words[#words+1]="bi_"..key.."="..tostring(value) end
    end
    table.sort(words)
    local work={}
    for _,kind in ipairs(perf73.categories) do
        local w=perf73.work[kind]
        if w then
            work[#work+1]=string.format("%s:slices=%d,measured=%d,unmeasured=%d,max=%s,sum=%s,atomic=%d,atomic_max=%s,atomic_sum=%s,denial_max_s=%.3f",
                kind,w.slices,w.measured,w.unmeasured,w.measured>0 and string.format("%.3f",w.max) or "NA",
                w.measured>0 and string.format("%.3f",w.sum) or "NA",w.atomic,w.atomic_max>0 and string.format("%.3f",w.atomic_max) or "NA",
                w.atomic_sum>0 and string.format("%.3f",w.atomic_sum) or "NA",perf73.max_denial[kind] or 0)
        end
    end
    local conflicts=perf73.status_totals or {}
    local wait=perf73.denied_since.planner
    local waiting=wait and math.max(0,t-wait) or 0
    local grants=0
    for _,kind in ipairs(perf73.categories) do grants=grants+(perf73.counts["grant_"..kind] or 0) end
    local elapsed=math.max(0,t-(perf73.status_since or t))
    local read=(conflicts.PENDING_READ_CONFLICT or 0)+(perf73.status=="PENDING_READ_CONFLICT" and elapsed or 0)
    local write=(conflicts.PENDING_WRITE_CONFLICT or 0)+(perf73.status=="PENDING_WRITE_CONFLICT" and elapsed or 0)
    mod:info("SMART POKUTY PERF76 clock=%s qualification=%s fallback=%s op_limit=128 target_ms=3 frames=%d state=%s state_s=%.3f eligible_wait_s=%.3f grants=%d read_conflict_s=%.3f write_conflict_s=%.3f heap_kb=%s heap_peak_sample_kb=%s %s work=[%s]",
        perf73.clock_mode,perf73.clock_state,perf73.clock_reason,perf73.serial,perf73.status or "UNKNOWN",elapsed,waiting,grants,read,write,
        heap and string.format("%.0f",heap) or "NA",perf73.peak_heap and string.format("%.0f",perf73.peak_heap) or "NA",table.concat(words," "),table.concat(work,";"))
end

local reward_profile_cache_by_id = nil
local reward_profile_cache_definitions = nil
local reverse_meta_by_child_id_cache = nil
local reverse_meta_cache_definitions = nil
local propagation_cache_completed_by_id = nil
local propagation_cache_is_blocked_by_id = nil
local propagation_cache_reverse_dependents_by_id = nil
local propagation_cache_definitions = nil

-- The native ready record contains a sparse completion map. Only qualify the
-- exact authenticated local player and current native manager generation.
local revision66, shared66, settings73 = 0, nil, 0
function mod.cache_builder.note_change66(reason)
    revision66=revision66+1
    if reason=="settings" then settings73=settings73+1;perf73.add("invalidation_settings")
    elseif reason=="profile" then perf73.add("invalidation_context")
    else perf73.add("invalidation_native") end
end
-- Reuse the exact identity tuple rather than allocating a new record on
-- every overlay, planner and reconciliation qualification call.
local last_identity73
local function read_identity73(player,pm,backend,am)
    local native_account,saved,current_backend,save,auth=mod.cache_builder.account_scope85()
    if not native_account or current_backend~=backend or mod.cache_builder.local_player85(pm)~=player then return nil end
    local account=player:account_id()
    local cid=player:character_id()
    local local_id=player:local_player_id()
    if type(account)~="string" or account=="" or native_account~=account
        or type(cid)~="string" or cid=="" or local_id~=1 then return nil end
    local profile=player:profile()
    if type(profile)~="table" or profile.character_id~=cid then return nil end
    local record=am and am._players and am._players[local_id]
    local defs=am and am:achievement_definitions()
    local stats=Managers and Managers.stats
    local user=stats and stats._users and stats._users[local_id]
    local data=user and user.data
    local old=last_identity73
    if old and old.player==player and old.account==account and old.cid==cid and old.profile==profile
        and old.manager==am and old.record==record and old.definitions==defs and old.backend==backend
        and old.save85==save and old.saved85==saved and old.auth85==auth
        and old.stats==stats and old.user==user and old.data==data then return old end
    return {player=player,account=account,cid=cid,profile=profile,manager=am,record=record,definitions=defs,
        backend=backend,save85=save,saved85=saved,auth85=auth,stats=stats,user=user,data=data}
end
local function local_identity66(player)
    local am=Managers and Managers.achievements
    local pm=Managers and Managers.player
    local backend=Managers and Managers.backend
    if not player or player.remote or not pm or not backend then last_identity73=nil;return nil,"NATIVE_DATA_UNAVAILABLE" end
    local ok,identity=pcall(read_identity73,player,pm,backend,am)
    if not ok or not identity then last_identity73=nil;return nil,"NATIVE_DATA_UNAVAILABLE" end
    last_identity73=identity
    local record=identity.record
    if not am or not am.player_states or type(record)~="table" or record.remote==true
        or record.account_id~=identity.account or record.id~=1 or record.local_player_id~=1 then
        return identity,"NATIVE_DATA_UNAVAILABLE"
    end
    if record.state~=am.player_states.ready then return identity,"LOADING" end
    if type(record.completed)~="table" or record.promise~=nil or type(identity.definitions)~="table"
        or next(identity.definitions)==nil then return identity,"NATIVE_DATA_UNAVAILABLE" end
    return identity,"READY"
end
local ready_memo74={}
function mod.cache_builder.ready_record66(player,fresh)
    local t,tm=perf73.frame_key74()
    local old=ready_memo74
    if not fresh and t~=nil and old and old.t==t and old.tm==tm and old.player==player and old.revision==revision66 then
        return old.identity.record,"READY",old.identity
    end
    local identity,status=local_identity66(player)
    if status=="READY" and t~=nil then
        ready_memo74.t=t;ready_memo74.tm=tm;ready_memo74.player=player;ready_memo74.revision=revision66;ready_memo74.identity=identity
    else ready_memo74.t=nil;ready_memo74.player=nil;ready_memo74.identity=nil;ready_memo74.tm=nil end
    return status=="READY" and identity.record or nil,status,identity
end
local function identity_equal66(a,b)
    if a==nil and b==nil then return true end
    return a and b and a.player==b.player and a.account==b.account and a.cid==b.cid
        and a.manager==b.manager and a.record==b.record and a.definitions==b.definitions
        and a.backend==b.backend and a.stats==b.stats and a.user==b.user and a.data==b.data
end
-- Only pure achievement projections may cross a replacement of the native
-- stat-data/completion table. All ownership, manager and user identities stay
-- exact. Re-read all scalars and completion rows before republishing.
local function projection_scope82(a,b)
    return a and b and a.player==b.player and a.account==b.account and a.cid==b.cid
        and a.manager==b.manager and a.record==b.record and a.definitions==b.definitions
        and a.backend==b.backend and a.stats==b.stats and a.user==b.user
end
local identity_fields82={
    player="player",account="account",cid="character",manager="manager",record="record",
    definitions="definitions",backend="backend",stats="stats",user="user",data="data",
}
local function invalidation82(cache,identity,status,ready)
    local old=cache and cache.identity
    if not old or not identity then perf73.add("reconcile_identity_unavailable82")
    else
        for field,label in pairs(identity_fields82) do
            if old[field]~=identity[field] then perf73.add("reconcile_identity_"..label.."82") end
        end
    end
    if cache and cache.status~=status then perf73.add("reconcile_readiness82") end
    if cache and ready and cache.completed~=ready.completed then perf73.add("reconcile_completed_table82") end
end
local EMPTY74={}
local function profile_key66(profile,old,compare_only)
    local archetype=profile.archetype
    local class=type(archetype)=="table" and archetype.name or archetype
    local nodes,loadout=profile.selected_nodes or EMPTY74,profile.loadout_item_ids or EMPTY74
    local same=old and old.level==profile.current_level and old.main==profile.talent_points
        and old.spec==profile.expertise_points and old.class==class
    if same then
        for k,v in pairs(nodes) do
            local prior=old.nodes[k]
            if type(v)=="table" then
                if type(prior)~="table" or prior.tier~=v.tier or prior.choice~=v.choice then same=false;break end
            elseif prior~=v then same=false;break end
        end
        if same then for k in pairs(old.nodes) do if nodes[k]==nil then same=false;break end end end
        if same then for k,v in pairs(loadout) do if old.loadout[k]~=v then same=false;break end end end
        if same then for k in pairs(old.loadout) do if loadout[k]==nil then same=false;break end end end
    end
    if same then return old end
    if compare_only then return nil end
    local key={level=profile.current_level,main=profile.talent_points,spec=profile.expertise_points,class=class,nodes={},loadout={}}
    for k,v in pairs(nodes) do key.nodes[k]=type(v)=="table" and {tier=v.tier,choice=v.choice} or v end
    for k,v in pairs(loadout) do key.loadout[k]=v end
    return key
end
local function time66() return Application.time_since_launch() end
function mod.cache_builder.note_profile74(player)
    local cache=shared66
    if cache and cache.key and cache.identity and cache.identity.player==player then
        local profile=player:profile()
        if type(profile)=="table" and profile_key66(profile,cache.key,true)==cache.key then
            ready_memo74.t=nil;ready_memo74.identity=nil;perf73.add("equivalent_profile");return
        end
    end
    ready_memo74.t=nil;ready_memo74.identity=nil
    mod.cache_builder.note_change66("profile")
end
function mod.cache_builder.note_stat74(name,value)
    local cache=shared66
    if cache and cache.observed_stats74 and cache.observed_stats74[name]~=nil
        and type(value)=="number" and cache.observed_stats74[name]==value then
        perf73.add("equivalent_stat_event");return
    end
    mod.cache_builder.note_change66()
end

mod.cache_builder.invalidate_reward_profiles = function ()
	reward_profile_cache_by_id = nil
	mod.cache_builder.note_change66("settings")
end

local function reward_profile_cache_bucket(definitions)
	if not reward_profile_cache_by_id or reward_profile_cache_definitions ~= definitions then
		reward_profile_cache_by_id = {}
		reward_profile_cache_definitions = definitions
	end

	return reward_profile_cache_by_id
end

local function reward_profile_for(definition, cache)
	local cached = cache[definition.id]

	if not cached then
		local reward_group, reward_weight, has_reward = mod.ranking.reward_profile(definition)

		cached = {
			reward_group = reward_group,
			reward_weight = reward_weight,
			has_reward = has_reward,
		}
		cache[definition.id] = cached
	end

	return cached
end

local function reverse_meta_by_child_id_for(definitions,tick)
	if reverse_meta_by_child_id_cache and reverse_meta_cache_definitions == definitions then
		return reverse_meta_by_child_id_cache
	end

	reverse_meta_by_child_id_cache = mod.dependency_graph.build_reverse_meta_index(definitions,tick)
	reverse_meta_cache_definitions = definitions

	return reverse_meta_by_child_id_cache
end

local function completed_sets_equal(a, b,tick)
	for id, value in pairs(a) do
        if tick then tick() end
		if b[id] ~= value then
			return false
		end
	end
	for id, value in pairs(b) do
        if tick then tick() end
		if a[id] ~= value then return false end
	end

	return true
end

local function propagation_index_for(definitions, completed_by_id, reverse_meta_by_child_id,tick)
	if propagation_cache_is_blocked_by_id and propagation_cache_definitions == definitions and propagation_cache_completed_by_id and completed_sets_equal(propagation_cache_completed_by_id, completed_by_id,tick) then
		return propagation_cache_is_blocked_by_id, propagation_cache_reverse_dependents_by_id
	end

	local is_blocked_by_id, reverse_dependents_by_id = mod.dependency_graph.build_propagation_index(definitions, completed_by_id, reverse_meta_by_child_id,tick)

	propagation_cache_completed_by_id = completed_by_id
	propagation_cache_definitions = definitions
	propagation_cache_is_blocked_by_id = is_blocked_by_id
	propagation_cache_reverse_dependents_by_id = reverse_dependents_by_id

	return is_blocked_by_id, reverse_dependents_by_id
end

local function build_runtime66(player, options, ready, status)
	local simulate_new_account = options and options.simulate_new_account
	local runtime = {
		definitions = {},
        readiness66=status or "NATIVE_DATA_UNAVAILABLE",
        counts66={done=0,open=0,unknown=0,total=0},
		priority_score_by_id = {},
		reward_group_by_id = {},
		progress_fraction_by_id = {},
		progress_value_by_id = {},
		progress_target_by_id = {},
		compound_talent_routes_by_id = {},
		rationale_by_id = {},
		completed_by_id = {},
		completion_status_by_id = {},
		completion_reason_by_id = {},
		is_blocked_by_id = {},
		reverse_meta_by_child_id = {},
	}

	if not player then
		mod:debug("(cache_builder) rebuild skipped: no local player available")

		return runtime
	end

	local achievements_manager = Managers.achievements
	local definitions = achievements_manager and achievements_manager:achievement_definitions()

	if not definitions then
		mod:debug("(cache_builder) rebuild skipped: no achievement definitions available")

		return runtime
	end

	runtime.definitions = definitions

	local reward_profile_cache = reward_profile_cache_bucket(definitions)
	local compound = mod.applicability and mod.applicability.unfinished_compound_talent_routes

	for id, definition in pairs(definitions) do
		local is_incomplete
		local completed

		if simulate_new_account then
			is_incomplete = true
			completed = false
			runtime.completion_status_by_id[id] = "OPEN"
			runtime.completion_reason_by_id[id] = "EXPLICIT_NEW_ACCOUNT_SIMULATION"
		else
            local ok_completed,value
            if ready then ok_completed,value=pcall(achievements_manager.achievement_completed,achievements_manager,player,id) end
            if ready and ok_completed and (type(value)=="boolean" or value==nil)
                and ready.completed[id]==value then
                completed=value==true
                is_incomplete=not completed
                runtime.completion_status_by_id[id]=completed and "DONE" or "OPEN"
                runtime.completion_reason_by_id[id]=value==nil and "NATIVE_READY_SPARSE_INCOMPLETE" or "NATIVE_COMPLETION_READBACK"
            else
                runtime.completion_status_by_id[id]="UNKNOWN"
                runtime.completion_reason_by_id[id]=not ready and status or ok_completed and "NATIVE_COMPLETION_UNEXPECTED" or "NATIVE_COMPLETION_READ_ERROR"
            end
		end

        local counts=runtime.counts66
        counts.total=counts.total+1
        local key=string.lower(runtime.completion_status_by_id[id])
        counts[key]=counts[key]+1
		runtime.completed_by_id[id] = completed

		if is_incomplete then
			local profile = reward_profile_for(definition, reward_profile_cache)
			local progress_fraction, progress_value, progress_target = mod.ranking.progress_fraction(definition, player)

			if simulate_new_account then
				progress_fraction = 0
				progress_value = progress_value and 0 or progress_value
			end

			local score = mod.ranking.score_from_reward_weight(profile.reward_weight, progress_fraction)

			runtime.priority_score_by_id[id] = score
			runtime.reward_group_by_id[id] = profile.reward_group
			runtime.progress_fraction_by_id[id] = progress_fraction
			runtime.progress_value_by_id[id] = progress_value
			runtime.progress_target_by_id[id] = progress_target
			if compound then
				runtime.compound_talent_routes_by_id[id] = compound(definition, player, simulate_new_account)
			end
			runtime.rationale_by_id[id] = mod.ranking.rationale(profile.reward_group, profile.has_reward, progress_fraction)
		end
	end

runtime.reverse_meta_by_child_id = reverse_meta_by_child_id_for(definitions)

	local is_blocked_by_id, reverse_dependents_by_id = propagation_index_for(
		definitions,
		runtime.completed_by_id,
		runtime.reverse_meta_by_child_id
	)

	-- Do not mutate the cached dependency index with transient native failures.
	for id, blocked in pairs(is_blocked_by_id) do runtime.is_blocked_by_id[id] = blocked end
	for id, status in pairs(runtime.completion_status_by_id) do
		if status == "UNKNOWN" then runtime.is_blocked_by_id[id] = true end
	end
	runtime.priority_score_by_id = mod.ranking.propagate_scores(runtime.priority_score_by_id, reverse_dependents_by_id)

	for id, blocked in pairs(is_blocked_by_id) do
		if blocked and runtime.rationale_by_id[id] then
			runtime.rationale_by_id[id] = mod.ranking.apply_blocked_prefix(runtime.rationale_by_id[id])
		end
	end

	return runtime
end

-- Live progress is reconciled against the exact native ready record. A scan
-- uses scalar comparisons; only changed rows allocate a delta. Published maps
-- are immutable for callers holding a previous planner frontier.
local fields73={"completed_by_id","completion_status_by_id","completion_reason_by_id",
    "progress_fraction_by_id","progress_value_by_id","progress_target_by_id",
    "compound_talent_routes_by_id","reward_group_by_id","base_score73"}
local function empty73(identity,status)
    local runtime={definitions=identity and identity.definitions or {},readiness66=status,
        character66=identity and identity.cid,live_ready66=false,counts66={done=0,open=0,unknown=0,total=0},
        priority_score_by_id={},is_blocked_by_id={},reverse_meta_by_child_id={},rationale_by_id={}}
    for _,field in ipairs(fields73) do runtime[field]={} end
    if status~="READY" then
        local total=0
        for _ in pairs(runtime.definitions) do total=total+1 end
        runtime.counts66.total=total;runtime.counts66.unknown=total
        local defs=runtime.definitions
        setmetatable(runtime.completion_status_by_id,{__index=function(_,id) if defs[id] then return "UNKNOWN" end end})
        setmetatable(runtime.completion_reason_by_id,{__index=function(_,id) if defs[id] then return status end end})
        setmetatable(runtime.is_blocked_by_id,{__index=function(_,id) if defs[id] then return true end end})
    end
    return runtime
end
local function same_routes73(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" or #a~=#b then return false end
    for i=1,#a do
        if a[i].stat~=b[i].stat or #a[i].talents~=#b[i].talents then return false end
        for j=1,#a[i].talents do if a[i].talents[j]~=b[i].talents[j] then return false end end
    end
    return true
end
local StatDefinitions74=require("scripts/managers/stats/stat_definitions")
-- This graph depends only on the exact native definition table and pinned stat
-- definitions, not the current player or its observed completion values.
local dependency_definitions81, dependency_index81
local function dependencies74(cache,definitions,tick)
    if cache.dependencies74 then return cache.dependencies74 end
    if dependency_definitions81==definitions and dependency_index81 then
        cache.dependencies74=dependency_index81;perf73.add("dependency_index_reuse81");return dependency_index81
    end
    local index={by_id={},stats={}}
    for id,definition in pairs(definitions) do
        tick()
        local kind=definition.type
        local deps={kind=kind}
        if kind=="increasing_stat" then
            local name=definition.stat_name
            local stat=StatDefinitions74[name]
            name=stat and stat.running_stat or name
            if type(name)=="string" then deps.stats={name};index.stats[name]=true else deps.unknown=true end
        elseif kind=="multi_stat" then
            deps.stats={}
            for name in pairs(definition.stats or {}) do deps.stats[#deps.stats+1]=name;index.stats[name]=true;tick() end
        elseif kind=="meta" then deps.children=definition.achievements
        elseif kind~="direct_unlock" and kind~="decreasing_stat" then deps.unknown=true end
        index.by_id[id]=deps
    end
    cache.dependencies74=index
    dependency_definitions81=definitions;dependency_index81=index
    perf73.add("dependency_index_build81")
    return index
end
local function reconcile73(cache,identity,ready,previous,full,observations,reused82)
    local definitions=identity.definitions
    local player,manager=identity.player,identity.manager
    local tick=perf73.tick
    local rewards=reward_profile_cache_bucket(definitions)
    local compound=mod.applicability and mod.applicability.unfinished_compound_talent_routes
    local index=dependencies74(cache,definitions,tick)
    local old_stats=cache.observed_stats74
    -- Observe each native scalar once, not every dependent achievement. Unknown
    -- scalars never qualify unchanged progress; the native handler is retried.
    for name in pairs(index.stats) do
        tick();perf73.add("stat_reads")
        local ok,value=false,nil
        if identity.stats and type(identity.stats.read_user_stat)=="function" then ok,value=pcall(identity.stats.read_user_stat,identity.stats,1,name) end
        observations[name]=ok and type(value)=="number" and value==value and math.abs(value)<math.huge and value or false
        if observations[name]==false then perf73.add("reconcile_unknown_stats82") end
    end
    local delta
    local runtime=full and empty73(identity,"READY") or nil
    local completion_changed,score_changed=false,false
    for id,definition in pairs(definitions) do
        tick();perf73.add("definitions_inspected")
        local value=ready.completed[id]
        local status,reason,done,fraction,progress,target,routes,group,score
        -- Native achievement_completed delegates directly to this exact ready
        -- record's sparse map. Recheck native accessor on changed/unknown rows.
        local expected=value==true and "DONE" or (value==nil or value==false) and "OPEN" or "UNKNOWN"
        local expected_reason=value==nil and "NATIVE_READY_SPARSE_INCOMPLETE" or "NATIVE_COMPLETION_READBACK"
        if not full and not reused82 and expected~="UNKNOWN" and previous.completion_status_by_id[id]==expected
            and previous.completion_reason_by_id[id]==expected_reason and type(ready.completed_at)=="table" then
            done=value==true;status=expected;reason=expected_reason
        else
            local ok,observed=pcall(manager.achievement_completed,manager,player,id)
            if ok and (type(observed)=="boolean" or observed==nil) and ready.completed[id]==observed then
                done=observed==true;status=done and "DONE" or "OPEN"
                reason=observed==nil and "NATIVE_READY_SPARSE_INCOMPLETE" or "NATIVE_COMPLETION_READBACK"
            else status="UNKNOWN";reason=ok and "NATIVE_COMPLETION_UNEXPECTED" or "NATIVE_COMPLETION_READ_ERROR" end
        end
        if status=="OPEN" then
            local deps=index.by_id[id]
            local dirty=full or previous.completion_status_by_id[id]~="OPEN" or deps.unknown or not old_stats
            if not dirty and deps.stats then
                for _,name in ipairs(deps.stats) do
                    if observations[name]==false or old_stats[name]~=observations[name] then dirty=true;break end
                end
            end
            if not dirty and deps.children then
                for child in pairs(deps.children) do
                    local c=ready.completed[child]
                    local old=previous.completion_status_by_id[child]
                    if old==nil or old=="UNKNOWN" or (c~=nil and type(c)~="boolean") or (c==true)~=(old=="DONE") then dirty=true;break end
                end
            end
            if dirty then
                perf73.add("progress_evaluations")
                fraction,progress,target=mod.ranking.progress_fraction(definition,player)
                if compound and (not mod.applicability.has_compound_routes74 or mod.applicability.has_compound_routes74(id)) then
                    perf73.add("compound_calculations");routes=compound(definition,player,false)
                end
            else
                fraction=previous.progress_fraction_by_id[id];progress=previous.progress_value_by_id[id];target=previous.progress_target_by_id[id]
                routes=previous.compound_talent_routes_by_id[id]
                perf73.add("progress_reuse");if routes then perf73.add("compound_reuse") end
            end
            if full or previous.completion_status_by_id[id]~="OPEN" or previous.progress_fraction_by_id[id]~=fraction then
                local reward=reward_profile_for(definition,rewards)
                group=reward.reward_group;score=mod.ranking.score_from_reward_weight(reward.reward_weight,fraction)
            else group=previous.reward_group_by_id[id];score=previous.base_score73[id] end
        end
        if not full and previous.compound_talent_routes_by_id[id]~=routes
            and same_routes73(previous.compound_talent_routes_by_id[id],routes) then
            routes=previous.compound_talent_routes_by_id[id]
        end
        if full then
            runtime.completed_by_id[id]=done;runtime.completion_status_by_id[id]=status;runtime.completion_reason_by_id[id]=reason
            runtime.progress_fraction_by_id[id]=fraction;runtime.progress_value_by_id[id]=progress;runtime.progress_target_by_id[id]=target
            runtime.compound_talent_routes_by_id[id]=routes;runtime.reward_group_by_id[id]=group;runtime.base_score73[id]=score
        elseif previous.completion_status_by_id[id]~=status or previous.completion_reason_by_id[id]~=reason
            or previous.progress_value_by_id[id]~=progress or previous.progress_target_by_id[id]~=target
            or previous.progress_fraction_by_id[id]~=fraction or previous.compound_talent_routes_by_id[id]~=routes
            or previous.base_score73[id]~=score then
            delta=delta or {};delta[id]={done,status,reason,fraction,progress,target,routes,group,score}
            if previous.completed_by_id[id]~=done or previous.completion_status_by_id[id]~=status then completion_changed=true end
            if previous.base_score73[id]~=score then score_changed=true end
        end
    end
    if not full then
        if not delta then return previous,false end
        runtime={}
        for field,value in pairs(previous) do runtime[field]=value end
        local copied={}
        for id,row in pairs(delta) do
            for i,field in ipairs(fields73) do
                if previous[field][id]~=row[i] then
                    if not copied[field] then
                        local map={}
                        for old_id,value in pairs(previous[field]) do map[old_id]=value;tick() end
                        runtime[field]=map;copied[field]=true
                    end
                    runtime[field][id]=row[i]
                end
            end
            tick()
        end
    end
    runtime.live_ready66=true
    if full or completion_changed then
        local counts={total=0,done=0,open=0,unknown=0}
        for _,status in pairs(runtime.completion_status_by_id) do
            counts.total=counts.total+1
            local key=status=="DONE" and "done" or status=="OPEN" and "open" or "unknown"
            counts[key]=counts[key]+1;tick()
        end
        runtime.counts66=counts
        runtime.reverse_meta_by_child_id=reverse_meta_by_child_id_for(definitions,tick)
        local blocked,dependents=propagation_index_for(definitions,runtime.completed_by_id,runtime.reverse_meta_by_child_id,tick)
        runtime.dependents73=dependents;runtime.is_blocked_by_id={}
        for id,value in pairs(blocked) do runtime.is_blocked_by_id[id]=value;tick() end
        for id,status in pairs(runtime.completion_status_by_id) do
            if status=="UNKNOWN" then runtime.is_blocked_by_id[id]=true end;tick()
        end
    end
    if full or score_changed or completion_changed then
        runtime.priority_score_by_id=mod.ranking.propagate_scores(runtime.base_score73,runtime.dependents73,tick)
    end
    runtime.rationale_by_id={}
    -- Presentation strings are generated only for actual tooltip consumers.
    -- The closure retains this snapshot, not an earlier runtime or inventory.
    setmetatable(runtime.rationale_by_id,{__index=function(map,id)
        if runtime.completion_status_by_id[id]~="OPEN" then return nil end
        local reward=rewards[id]
        if not reward then return nil end
        local value=mod.ranking.rationale(reward.reward_group,reward.has_reward,runtime.progress_fraction_by_id[id])
        if runtime.is_blocked_by_id[id] then value=mod.ranking.apply_blocked_prefix(value) end
        rawset(map,id,value);return value
    end})
    return runtime,true
end
local function schedule73(cache,identity,ready,t)
    local key=profile_key66(identity.profile,cache.key)
    local previous=cache.runtime or cache.reuse82
    local reused=cache.runtime==nil and cache.reuse82~=nil
    local full=not previous or cache.settings~=settings73 or reused and cache.key~=key
    if full then previous=nil end
    if reused then
        perf73.add(full and "reconcile_projection_drop82" or "reconcile_projection_reuse82")
    end
    local observations=cache.spare_stats74 or {}
    cache.spare_stats74=nil
    cache.job={identity=identity,ready=ready,completed=ready.completed,key=key,revision=revision66,settings=settings73,full=full,observations=observations,
        thread=coroutine.create(function() return reconcile73(cache,identity,ready,previous,full,observations,reused) end)}
    cache.next_check=t+4
end
function mod.cache_builder.rebuild(player, options)
    if options and options.simulate_new_account then
        return build_runtime66(player,options,nil,"EXPLICIT_NEW_ACCOUNT_SIMULATION")
    end
    local ready,status,identity=mod.cache_builder.ready_record66(player)
    local t=time66()
    local cache=shared66
    if not cache or not identity_equal66(cache.identity,identity) or cache.status~=status
        or ready and cache.completed~=ready.completed then
        perf73.add("invalidation_context")
        invalidation82(cache,identity,status,ready)
        local old=cache
        cache={identity=identity,status=status,completed=ready and ready.completed,next_check=t,
            pending=empty73(identity,status=="READY" and "RECONCILING" or status)}
        -- No native record, user, manager or account replacement can carry
        -- observations across generations. Even within an exact owner this
        -- is only an unpublished calculation input, never a READY cache hit.
        if old and projection_scope82(old.identity,identity) and old.settings==settings73
            and (old.runtime or old.reuse82) and old.observed_stats74
            and old.key and identity.profile and profile_key66(identity.profile,old.key,true)==old.key then
            cache.reuse82=old.runtime or old.reuse82
            cache.observed_stats74=old.observed_stats74;cache.key=old.key;cache.settings=old.settings
            cache.profile_revision73=old.profile_revision73
            cache.spare_stats74=old.job and old.job.observations or old.spare_stats74
            cache.dependencies74=old.dependencies74
        elseif old and (old.runtime or old.reuse82) then perf73.add("reconcile_projection_drop82") end
        if old and old.job then perf73.add("reconcile_cancel81");old.job=nil end
        shared66=cache
    end
    cache.demand=t;cache.identity=identity
    if not ready then return cache.pending end
    local profile_same=cache.key~=nil and profile_key66(identity.profile,cache.key,true)==cache.key
    if not cache.job and t>=(cache.retry_at or 0) and (not cache.runtime or cache.revision~=revision66 or t>=cache.next_check or not profile_same) then
        schedule73(cache,identity,ready,t)
    end
    if cache.runtime and cache.revision==revision66 and profile_same then
        perf73.add("cache_hits");return cache.runtime
    end
    return cache.pending
end
-- Check the actual current native ready record, not just a remembered player.
function mod.cache_builder.published73(player)
    local cache=shared66
    if not cache or not cache.runtime or cache.status~="READY" or cache.revision~=revision66 then return nil end
    local ready,status,identity=mod.cache_builder.ready_record66(player)
    if status=="READY" and identity_equal66(cache.identity,identity) and ready.completed==cache.completed
        and profile_key66(identity.profile,cache.key,true)==cache.key then return cache.runtime end
end
-- Read-only planning can keep its exact frontier during a routine scalar
-- reconciliation. Mutation admission still requires a fully settled fresh record.
function mod.cache_builder.planning74(player,runtime)
    return runtime~=nil and mod.cache_builder.published73(player)==runtime
end
function mod.cache_builder.qualified73(player,runtime)
    local cache=shared66
    if not cache or cache.job or cache.runtime~=runtime or not runtime or cache.revision~=revision66 or time66()>=cache.next_check then return false end
    local ready,status,identity=mod.cache_builder.ready_record66(player,true)
    return status=="READY" and identity_equal66(cache.identity,identity) and ready.completed==cache.completed
        and profile_key66(identity.profile,cache.key,true)==cache.key
end
function mod.cache_builder.pump73()
    local gm=Managers and Managers.state and Managers.state.game_mode
    if gm and type(gm.game_mode_name)=="function" then
        local mode=gm:game_mode_name()
        if (mode=="hub" or mode=="hub_singleplay") and not perf73.hub_ready74() then return end
    end
    local cache=shared66
    if not cache or cache.status~="READY" then return end
    local t=time66()
    if not cache.job then
        if t-(cache.demand or -1000)>10 or t<(cache.retry_at or 0)
            or cache.runtime and cache.revision==revision66 and t<cache.next_check then return end
        local ready,status,identity=mod.cache_builder.ready_record66(cache.identity.player)
        if status~="READY" or not identity_equal66(cache.identity,identity) or ready.completed~=cache.completed then
            -- Rebuild owns the identity transition and pending publication.
            mod.cache_builder.rebuild(cache.identity.player);return
        end
        schedule73(cache,identity,ready,t)
    end
    local job=cache.job
    local ready,status,identity=mod.cache_builder.ready_record66(job.identity.player)
    if status~="READY" or not identity_equal66(identity,job.identity) or ready~=job.ready
        or ready.completed~=job.completed or revision66~=job.revision then
        cache.spare_stats74=job.observations
        cache.job=nil;cache.next_check=0;perf73.add("reconcile_cancel81");return
    end
    if not perf73.claim("achievement") then return end
    local ok,runtime,changed=perf73.resume(job.thread,"achievement")
    if not ok then
        cache.job=nil;cache.next_check=time66()+4;cache.retry_at=cache.next_check;cache.runtime=nil;cache.reuse82=nil
        mod:warning("SMART POKUTY PERF73 achievement reconciliation failed")
        return
    end
    if coroutine.status(job.thread)~="dead" then return end
    cache.job=nil
    -- Verify the profile inputs and ready record again at publication.
    local latest,latest_status,latest_identity=mod.cache_builder.ready_record66(job.identity.player,true)
    if latest_status~="READY" or not identity_equal66(latest_identity,job.identity) or latest~=job.ready
        or latest.completed~=job.completed or revision66~=job.revision or profile_key66(latest_identity.profile,job.key,true)~=job.key then
        cache.spare_stats74=job.observations
        cache.next_check=0;perf73.add("reconcile_cancel81");return
    end
    if cache.key~=job.key then cache.profile_revision73=(cache.profile_revision73 or 0)+1 end
    cache.spare_stats74=cache.observed_stats74;cache.observed_stats74=job.observations
    cache.runtime=runtime;cache.reuse82=nil;cache.key=job.key;cache.revision=job.revision;cache.settings=job.settings;cache.identity=latest_identity;cache.retry_at=nil
    cache.next_check=time66()+4
    perf73.add("reconciliations")
    if not changed then perf73.add("unchanged_reconciliations") end
    if changed then
        runtime.generation66=job.revision
        perf73.add(job.full and "full_achievement" or "incremental")
        local c=runtime.counts66
        mod:debug("SMART POKUTY PERF73 readiness=READY definitions=%d completed=%d open=%d unknown=%d",c.total,c.done,c.open,c.unknown)
    end
end
function mod.cache_builder.refresh_state66(player,state)
    local runtime=mod.cache_builder.rebuild(player)
    local profile_revision=shared66 and shared66.profile_revision73
    if state.runtime==runtime and state.profile_revision73==profile_revision then return false end
    state.runtime=runtime;state.profile_revision73=profile_revision
    state.archetype_name=nil;state.equipped_weapon_patterns=nil;state.active_talents=nil
    if runtime.character66 then mod.player_context.resolve_player(player,state) end
    return true
end
