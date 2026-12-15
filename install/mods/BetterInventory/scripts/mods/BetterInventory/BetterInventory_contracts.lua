local Contracts = {}
local unpack_values = table.unpack or unpack

local function supported_object(object)
	local object_type = type(object)

	return object_type == "table" or object_type == "userdata"
end

local function read_member(object, member_name)
	return object[member_name]
end

local function invoke_method(object, method_name, ...)
	if not supported_object(object) or type(method_name) ~= "string" then
		return "unavailable", "method unavailable"
	end

	local lookup_ok, method = pcall(read_member, object, method_name)

	if not lookup_ok or type(method) ~= "function" then
		return "unavailable", lookup_ok and "method unavailable" or method
	end

	local call_results = {pcall(method, object, ...)}

	if not call_results[1] then
		return "error", call_results[2]
	end

	return "ok", unpack_values(call_results, 2)
end

-- Centralize guarded calls into Darktide/private or optional-mod APIs. Callers
-- still choose the conservative fallback; this module only owns invocation
-- safety and method binding.
Contracts.safe_call = function(method, ...)
	if type(method) ~= "function" then
		return false, "method unavailable"
	end

	return pcall(method, ...)
end

Contracts.safe_method = function(object, method_name, ...)
	if not supported_object(object) or type(method_name) ~= "string" then
		return false, "method unavailable"
	end

	local lookup_ok, method = pcall(read_member, object, method_name)

	if not lookup_ok or type(method) ~= "function" then
		return false, lookup_ok and "method unavailable" or method
	end

	local call_results = {pcall(method, object, ...)}

	if not call_results[1] then
		return false, call_results[2]
	end

	return true, unpack_values(call_results, 2)
end

-- Typed capability results keep a real `false` return distinct from an absent
-- optional method and from a method that threw. Callers may select domain
-- defaults without collapsing these states into one generic false/no-op path.
Contracts.read_only = function(object, method_name, ...)
	return invoke_method(object, method_name, ...)
end

Contracts.mutation = function(object, method_name, ...)
	return invoke_method(object, method_name, ...)
end

Contracts.ui = function(object, method_name, ...)
	return invoke_method(object, method_name, ...)
end

Contracts.registry_refresh_required = function(object, method_name, ...)
	local status, value, detail = invoke_method(object, method_name, ...)

	if status ~= "ok" then
		-- A missing/broken settings registry must refresh dependencies
		-- conservatively; an explicit successful false remains meaningful.
		return true, status, detail or value
	end

	return value ~= false, status, value
end

-- Native 1.14.2 lifecycle. pcall handles Lua errors, not a C access violation.
-- BackendManager initializes its C interface before authenticated_sub is valid.
local function native_identity85(value)
    if type(value)=="number" and value>=0 and value<math.huge and value==math.floor(value) then value=tostring(value) end
    if type(value)=="string" and value~="" and value~="default" and not value:find("[%c]") then return value end
end
function Contracts.account_scope85()
    local m=Managers
    local backend,save=m and m.backend,m and m.save
    if not backend or backend.__deleted or backend._initialized~=true or not save or save.__deleted
        or type(backend.authenticated)~="function" or type(backend.account_id)~="function"
        or type(save.save_data_account_id)~="function" then return nil,nil end
    local saved_ok,saved=pcall(save.save_data_account_id,save)
    saved=saved_ok and native_identity85(saved)
    if not saved then return nil,nil end
    local auth_ok,authenticated=pcall(backend.authenticated,backend)
    if not auth_ok or authenticated~=true then return nil,nil end
    local ok,account=pcall(backend.account_id,backend)
    account=ok and native_identity85(account)
    if not account then return nil,nil end
    -- Keep save and backend identities distinct. The initialization Promise
    -- changes on native logout/re-authentication even on the same manager.
    return saved,account,backend,save,backend._initialize_promise
end
function Contracts.local_player85(expected_manager)
    local m=Managers
    local pm,connection=m and m.player,m and m.connection
    if not pm or pm.__deleted or expected_manager and pm~=expected_manager
        or type(pm._num_players)~="number" or pm._num_players<=0
        or not connection or connection.__deleted or type(connection.is_initialized)~="function"
        or type(pm.local_player_safe)~="function" then return nil end
    local ready,initialized=pcall(connection.is_initialized,connection)
    if not ready or initialized~=true then return nil end
    local ok,player=pcall(pm.local_player_safe,pm,1)
    return ok and player and not player.__deleted and not player.remote and player or nil
end

return Contracts
