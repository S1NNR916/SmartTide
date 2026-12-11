-- File access under the game's own data directory.
--
-- Lives beside the game's other mod data in APPDATA rather than in the mod
-- folder, which gets replaced on update.
--
-- Everything written here is data, never code. Files in a user-writable directory
-- are treated as untrusted input on the way back in: parsed, never executed.

local mod = get_mod("god_stat_checker")
local DMF = get_mod("DMF")

-- Same access pattern scoreboard-ii uses for its run history.
local _io = DMF:persistent_table("_io")

_io.initialized = _io.initialized or false

if not _io.initialized then
	_io = DMF.deepcopy(Mods.lua.io)
end

local _os = DMF:persistent_table("_os")

_os.initialized = _os.initialized or false

if not _os.initialized then
	_os = DMF.deepcopy(Mods.lua.os)
end

local ROOT = "Fatshark/Darktide/god_stat_checker/"

local Store = {}

Store.io = _io
Store.os = _os

Store.base = function ()
	local appdata = _os.getenv("APPDATA")
		or _os.getenv("XDG_DATA_HOME")
		or (_os.getenv("HOME") and _os.getenv("HOME") .. "/.local/share")

	if not appdata then
		return nil
	end

	return appdata .. "/" .. ROOT
end

local function is_windows_path(path)
	return type(path) == "string" and string.match(path, "^%a:[/\\]") ~= nil
end

-- Quoting that matches the shell actually being handed the string.
--
-- This used to backslash-escape the double quote -- POSIX escaping, handed to
-- cmd.exe, which has no such escape and would have taken it literally. It never
-- mattered because a Windows path cannot contain a quote at all, which is also
-- why dropping the character is the correct answer rather than a lossy one.
-- Getting it wrong is not a security problem here (the path comes from APPDATA,
-- not from anything a player types) but a path the shell mis-parses means the
-- directory is never created and every vote silently fails to save.
local function shell_quote(path)
	if is_windows_path(path) then
		return '"' .. string.gsub(path, '"', "") .. '"'
	end

	-- Single quotes protect everything in a POSIX shell except a single quote,
	-- which has to be closed, escaped and reopened.
	return "'" .. string.gsub(path, "'", "'\\''") .. "'"
end

-- Creates the directory if it is not already there. `sub` is an optional
-- subdirectory below the mod's own.
Store.ensure_directory = function (sub)
	local path = Store.base()

	if not path then
		return nil
	end

	if sub then
		path = path .. sub .. "/"
	end

	-- rename onto itself is the cheap existence probe for a directory
	if _os.rename(path, path) then
		return path
	end

	local quoted = shell_quote(path)

	_os.execute(is_windows_path(path) and ("mkdir " .. quoted) or ("mkdir -p " .. quoted))

	return _os.rename(path, path) and path or nil
end

Store.read = function (relative_path)
	local base = Store.base()

	if not base then
		return nil
	end

	local file = _io.open(base .. relative_path, "r")

	if not file then
		return nil
	end

	local contents = file:read("*a")

	file:close()

	return contents
end

Store.write = function (relative_path, contents)
	local sub = string.match(relative_path, "^(.*)/[^/]+$")

	if not Store.ensure_directory(sub) then
		return false
	end

	local file = _io.open(Store.base() .. relative_path, "w")

	if not file then
		return false
	end

	file:write(contents)
	file:close()

	return true
end

-- Written beside the target and renamed over it, the same discipline as the
-- vote store's save: opening the real file with "w" truncates first, so a
-- crash mid-write would lose every record in it, not just the change.
Store.write_atomic = function (relative_path, contents)
	local sub = string.match(relative_path, "^(.*)/[^/]+$")

	if not Store.ensure_directory(sub) then
		return false
	end

	local path = Store.base() .. relative_path
	local temp_path = path .. ".tmp"
	local file = _io.open(temp_path, "w")

	if not file then
		return false
	end

	file:write(contents)
	file:close()

	-- Only a complete file replaces the old one.
	--
	-- REQUIRED, not optional. This used to be `if _os.rename then ... end`
	-- followed by an unconditional `return true`, so a runtime without rename
	-- reported a successful save while the target was never touched and the
	-- data sat in an orphaned .tmp. A write that did not happen must not answer
	-- yes -- the callers use this to decide the player's vote is safely on disk.
	if not _os.rename then
		return false
	end

	_os.remove(path)

	if not _os.rename(temp_path, path) then
		return false
	end

	return true
end

return Store
