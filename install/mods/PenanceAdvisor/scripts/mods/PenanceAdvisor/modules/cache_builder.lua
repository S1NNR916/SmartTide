local mod = get_mod("PenanceAdvisor")

mod.cache_builder = mod.cache_builder or {}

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
local revision66, shared66 = 0, nil
function mod.cache_builder.note_change66()
    revision66=revision66+1
end
local function local_identity66(player)
    local am=Managers and Managers.achievements
    local pm=Managers and Managers.player
    local backend=Managers and Managers.backend
    if not player or player.remote or not pm or not backend then return nil,"NATIVE_DATA_UNAVAILABLE" end
    local ok,identity=pcall(function()
        if pm:local_player_safe(1)~=player or not backend:authenticated() then return nil end
        local account=player:account_id()
        local cid=player:character_id()
        local local_id=player:local_player_id()
        if type(account)~="string" or account=="" or backend:account_id()~=account
            or type(cid)~="string" or cid=="" or local_id~=1 then return nil end
        local profile=player:profile()
        if type(profile)~="table" or profile.character_id~=cid then return nil end
        local record=am and am._players and am._players[local_id]
        local defs=am and am:achievement_definitions()
        return {player=player,account=account,cid=cid,profile=profile,manager=am,record=record,definitions=defs}
    end)
    if not ok or not identity then return nil,"NATIVE_DATA_UNAVAILABLE" end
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
function mod.cache_builder.ready_record66(player)
    local identity,status=local_identity66(player)
    return status=="READY" and identity.record or nil,status,identity
end
local function identity_equal66(a,b)
    if a==nil and b==nil then return true end
    return a and b and a.player==b.player and a.account==b.account and a.cid==b.cid
        and a.manager==b.manager and a.record==b.record and a.definitions==b.definitions
end
local function profile_key66(profile)
    local archetype=profile.archetype
    local parts={tostring(profile.current_level),tostring(profile.talent_points),tostring(profile.expertise_points),
        tostring(type(archetype)=="table" and archetype.name or archetype)}
    local rows={}
    for key,value in pairs(profile.selected_nodes or {}) do
        rows[#rows+1]=tostring(key)..":"..(type(value)=="table" and (tostring(value.tier)..":"..tostring(value.choice)) or tostring(value))
    end
    for slot,id in pairs(profile.loadout_item_ids or {}) do rows[#rows+1]=tostring(slot)..":"..tostring(id) end
    table.sort(rows)
    parts[#parts+1]=table.concat(rows,"|")
    return table.concat(parts,"#")
end
local function time66() return Application.time_since_launch() end

mod.cache_builder.invalidate_reward_profiles = function ()
	reward_profile_cache_by_id = nil
	mod.cache_builder.note_change66()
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

local function reverse_meta_by_child_id_for(definitions)
	if reverse_meta_by_child_id_cache and reverse_meta_cache_definitions == definitions then
		return reverse_meta_by_child_id_cache
	end

	reverse_meta_by_child_id_cache = mod.dependency_graph.build_reverse_meta_index(definitions)
	reverse_meta_cache_definitions = definitions

	return reverse_meta_by_child_id_cache
end

local function completed_sets_equal(a, b)
	for id, value in pairs(a) do
		if b[id] ~= value then
			return false
		end
	end
	for id, value in pairs(b) do
		if a[id] ~= value then return false end
	end

	return true
end

local function propagation_index_for(definitions, completed_by_id, reverse_meta_by_child_id)
	if propagation_cache_is_blocked_by_id and propagation_cache_definitions == definitions and propagation_cache_completed_by_id and completed_sets_equal(propagation_cache_completed_by_id, completed_by_id) then
		return propagation_cache_is_blocked_by_id, propagation_cache_reverse_dependents_by_id
	end

	local is_blocked_by_id, reverse_dependents_by_id = mod.dependency_graph.build_propagation_index(definitions, completed_by_id, reverse_meta_by_child_id)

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

-- Shared account/operative-qualified runtime. Rebuild on actual native state
-- transitions, progress events, changed profile/filter, or bounded TTL.
function mod.cache_builder.rebuild(player, options)
    if options and options.simulate_new_account then
        return build_runtime66(player,options,nil,"EXPLICIT_NEW_ACCOUNT_SIMULATION")
    end
    local ready,status,identity=mod.cache_builder.ready_record66(player)
    local t=time66()
    local cache=shared66
    local same=cache and identity_equal66(cache.identity,identity) and cache.status==status
    if same and cache.revision==revision66 and t>=cache.checked and t-cache.checked<0.5 then return cache.runtime end
    local key=identity and profile_key66(identity.profile) or "unknown"
    if same and cache.key==key and cache.revision==revision66 and t>=cache.built and t-cache.built<4 then
        cache.checked=t;return cache.runtime
    end
    -- With no exact identity do not accidentally consume a different player's
    -- progress or carry over a previously ready runtime.
    local runtime=build_runtime66(identity and player or nil,nil,ready,status)
    runtime.character66=identity and identity.cid or nil
    runtime.generation66=revision66
    runtime.live_ready66=ready~=nil
    shared66={identity=identity,status=status,key=key,revision=revision66,checked=t,built=t,runtime=runtime}
    local c=runtime.counts66
    local diagnostic=table.concat({status,c.total,c.done,c.open,c.unknown},":")
    if not cache or not same or cache.diagnostic~=diagnostic then
        mod:info("SMART POKUTY66 readiness=%s definitions=%d completed=%d open=%d unknown=%d",status,c.total,c.done,c.open,c.unknown)
    end
    shared66.diagnostic=diagnostic
    return runtime
end
function mod.cache_builder.refresh_state66(player,state)
    local runtime=mod.cache_builder.rebuild(player)
    if state.runtime==runtime then return false end
    state.runtime=runtime
    state.archetype_name=nil;state.equipped_weapon_patterns=nil;state.active_talents=nil
    if runtime.character66 then mod.player_context.resolve_player(player,state) end
    return true
end
