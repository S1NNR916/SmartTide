-- Local vote storage: what you voted for, what is still owed to the server, and
-- which builds you have backed.
--
-- A plain delimited format rather than a Lua table, so that loading it never
-- executes anything -- it lives in a user-writable directory, so it is treated as
-- untrusted input and only ever parsed. Lives beside the game's other mod data in
-- APPDATA rather than in the mod folder, which gets replaced on update.
--
-- Four record types, all optional and order-independent:
--
--   #vote      what you voted for, and whether it still owes the server a send
--   #withdraw  a vote you cleared whose removal the server has not confirmed
--   #backed    a build you backed, and when
--   #detail    the optional extras behind a vote
--
-- Unknown lines are ignored rather than treated as an error, so a file written by
-- a newer version still loads.

local mod = get_mod("god_stat_checker")

-- Path resolution, directory creation and the atomic write all live in the
-- store module. This file used to carry its own copy of every one of them --
-- the APPDATA/XDG lookup, the Windows path probe, the mkdir shell-out, the
-- write-then-rename -- which was two implementations of one thing drifting in
-- parallel, in a mod where a bug in either loses every vote the player cast.
local Store = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_store")

local _os = Store.os

local FILE = "votes.txt"
local FORMAT_VERSION = 1

-- How many stats one person may back for the same weapon, class and difficulty.
-- Matches the cap the database enforces.
local MAX_PICKS = 2

-- Bumped whenever the LOCAL vote state changes. Verdicts key on it the same
-- way they key on the community revision, which is what makes your own vote
-- re-rank the ladder the moment you press it instead of after a server
-- round-trip.
local generation = 0

local Votes = {}

-- key -> { stats = {...}, at, pending, sent = {...}, sent_at }
local votes = {}
-- key -> at. Votes taken back whose removal the server has not confirmed yet.
-- Deleting the vote row would lose that fact, so a tombstone stands in its place
-- until the withdrawal lands.
local withdrawals = {}
-- build key -> { at, pending }. Which builds you have backed; the server cannot
-- tell you. `pending` is owed to the server, exactly like a vote's: backing a
-- build used to be fire-and-forget with no record of whether it landed, so one
-- cast while the service was unreachable showed as backed here forever and was
-- never heard of there.
local backed = {}
-- build key -> { at }. Backings taken back whose removal the server has not
-- confirmed. Same tombstone reasoning as `withdrawals`: deleting the row loses
-- the fact that the server is still holding one.
local unbacked = {}
-- key -> { stat, modes, reasons, blessings, perks, url, at }
local details = {}
local loaded = false

-- Fields are semicolon delimited, so a semicolon inside one would silently shift
-- every field after it. Strip rather than escape: none of these values have any
-- business containing one.
local function clean(text)
	if type(text) ~= "string" then
		return ""
	end

	return (string.gsub(text, "[;\r\n]", " "))
end

local function join(list)
	if type(list) ~= "table" then
		return ""
	end

	local parts = {}

	for i = 1, #list do
		parts[#parts + 1] = clean(list[i])
	end

	return table.concat(parts, ",")
end

local function split(text)
	local list = {}

	if type(text) ~= "string" or text == "" then
		return list
	end

	for part in string.gmatch(text, "[^,]+") do
		list[#list + 1] = part
	end

	return list
end

local function file_path()
	local base = Store.base()

	return base and (base .. FILE) or nil
end

local function make_key(template, archetype, mode)
	return table.concat({ template or "-", archetype or "-", mode or "-" }, "|")
end

Votes.load = function ()
	if loaded then
		return
	end

	loaded = true
	votes = {}
	withdrawals = {}
	backed = {}
	unbacked = {}
	-- Reset with the others. This was the one table left behind, harmless only
	-- because nothing ever sets `loaded` back to false -- which is exactly the
	-- kind of assumption that stops holding the day a reload path is added, as
	-- one already has been next door in the overrides module.
	details = {}

	-- The real file, or the temp file a crash left behind mid-swap.
	--
	-- save() writes beside the target and renames over it, so a crash in that
	-- window leaves a COMPLETE .tmp and no target at all. Nothing used to look
	-- for it, which turned the one instant the atomic write exists to protect
	-- into the total loss it was protecting against.
	local contents = Store.read(FILE) or Store.read(FILE .. ".tmp")

	if type(contents) ~= "string" then
		return
	end

	for line in string.gmatch(contents, "[^\r\n]+") do
		-- #vote;template;archetype;mode;stat;timestamp;pending
		--
		-- `pending` is newer than the format, so it is matched separately and
		-- defaults to 0 when absent. Votes written before it existed were sent the
		-- moment they were cast, so "nothing owed" is the right reading of a file
		-- that predates the field.
		local template, archetype, mode, stat, at, pending, sent_stat, sent_at =
			string.match(line,
				"^#vote;([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*)$")

		if not template then
			template, archetype, mode, stat, at, pending =
				string.match(line, "^#vote;([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*)$")
		end

		if not template then
			template, archetype, mode, stat, at =
				string.match(line, "^#vote;([^;]*);([^;]*);([^;]*);([^;]*);([^;]*)$")
		end

		if template and stat ~= "" then
			-- Difficulty was retired: everything now lives in one "all" pool.
			-- A file written before that has up to three records per weapon, one
			-- per difficulty -- folded together here, newest first, capped like
			-- any other pick set. Marked pending so the merged set is resent
			-- once, which is what heals the server's copy too: replace-the-set
			-- makes the resend idempotent.
			local key = make_key(template, archetype, "all")
			local record = {
				-- Comma separated, up to two. A file from before this held a single
				-- name, which splits to a list of one, so older files load.
				stats = split(stat),
				at = tonumber(at) or 0,
				pending = pending == "1",
				-- What the server was last confirmed to hold, and when. A published
				-- shard counts THIS stat -- not necessarily the one you hold now --
				-- so it is what has to come back out before your current vote is
				-- added, or one voter reads as two.
				sent = split(sent_stat or ""),
				sent_at = tonumber(sent_at) or 0,
			}
			-- Any record that arrived under a legacy difficulty owes one resync:
			-- its server row still lives in a bucket nothing reads. Merged or
			-- not -- the single-record case was skipped for a while and those
			-- players' votes never surfaced again.
			if mode ~= "all" then
				record.pending = true
			end

			local existing = votes[key]

			if existing and mode ~= "all" then
				local newer = record.at >= existing.at and record or existing
				local older = newer == record and existing or record
				local merged = { stats = {}, at = newer.at, pending = true,
					sent = newer.sent, sent_at = newer.sent_at }
				local seen_stats = {}

				for _, list in ipairs({ newer.stats, older.stats }) do
					for i = 1, #list do
						if not seen_stats[list[i]] and #merged.stats < MAX_PICKS then
							seen_stats[list[i]] = true
							merged.stats[#merged.stats + 1] = list[i]
						end
					end
				end

				record = merged
			end

			votes[key] = record
		elseif string.match(line, "^#backed;") then
			-- #backed;url;template;archetype;mode;timestamp;pending
			--
			-- `pending` is newer than the format, so it is matched separately
			-- and defaults to 0 when absent -- the same treatment a vote's
			-- pending flag got. A backing written before the field existed was
			-- sent the moment it was cast, so "nothing owed" is the right
			-- reading of a file that predates it.
			local url, b_template, b_archetype, b_mode, b_at, b_pending =
				string.match(line,
					"^#backed;([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*)$")

			if not url then
				url, b_template, b_archetype, b_mode, b_at =
					string.match(line, "^#backed;([^;]*);([^;]*);([^;]*);([^;]*);([^;]*)$")
			end

			if url then
				local b_key = table.concat({ url, b_template, b_archetype, "all" }, "|")
				local at = tonumber(b_at) or 0
				local existing = backed[b_key]

				-- Newest wins, the same fold the withdrawals get.
				if not existing or at >= existing.at then
					backed[b_key] = { at = at, pending = b_pending == "1" }
				end
			end
		elseif string.match(line, "^#unbacked;") then
			-- #unbacked;url;template;archetype;mode;timestamp
			local url, u_template, u_archetype, u_mode, u_at =
				string.match(line, "^#unbacked;([^;]*);([^;]*);([^;]*);([^;]*);([^;]*)$")

			if url then
				local u_key = table.concat({ url, u_template, u_archetype, "all" }, "|")
				local at = tonumber(u_at) or 0

				if not unbacked[u_key] or at >= unbacked[u_key].at then
					unbacked[u_key] = { at = at }
				end
			end
		elseif string.match(line, "^#withdraw;") then
			-- #withdraw;template;archetype;mode;timestamp;sent_stat;sent_at
			local w_template, w_archetype, w_mode, w_at, w_sent, w_sent_at =
				string.match(line,
					"^#withdraw;([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*)$")

			if not w_template then
				w_template, w_archetype, w_mode, w_at =
					string.match(line, "^#withdraw;([^;]*);([^;]*);([^;]*);([^;]*)$")
			end

			if w_template then
				local w_key = make_key(w_template, w_archetype, "all")
				local w_record = {
					at = tonumber(w_at) or 0,
					sent = split(w_sent or ""),
					sent_at = tonumber(w_sent_at) or 0,
				}

				-- Folded like the votes: the newest tombstone wins.
				if not withdrawals[w_key] or w_record.at >= withdrawals[w_key].at then
					withdrawals[w_key] = w_record
				end
			end
		else
			-- #detail;template;archetype;stat;modes;reasons;blessings;perks;url;timestamp
			local d_template, d_archetype, d_stat, modes, reasons, blessings, perks, url, d_at =
				string.match(line,
					"^#detail;([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*);([^;]*)$")

			if d_template and d_stat ~= "" then
				-- Keyed by STAT, matching set_detail -- re-keying everything to
				-- the legacy "-" here made per-stat submissions collapse back to
				-- one on the next launch, the last line in the file winning.
				details[make_key(d_template, d_archetype, d_stat)] = {
					stat = d_stat,
					modes = split(modes),
					reasons = split(reasons),
					blessings = split(blessings),
					perks = split(perks),
					url = url ~= "" and url or nil,
					at = tonumber(d_at) or 0,
				}
			end
		end
	end
end

-- Built in memory and handed to the store's atomic write, which is the same
-- write-beside-then-rename this function used to do for itself. Opening the
-- real file with "w" truncates it first, so a crash mid-write lost EVERY vote,
-- backing and submission rather than just the change being saved -- and save
-- runs on every single toggle.
Votes.save = function ()
	local lines = { "#gsc_votes;" .. FORMAT_VERSION }

	for key, vote in pairs(votes) do
		local template, archetype, mode = string.match(key, "^([^|]*)|([^|]*)|([^|]*)$")

		if template then
			lines[#lines + 1] = string.format(
				"#vote;%s;%s;%s;%s;%d;%d;%s;%d",
				template, archetype, mode, join(vote.stats), vote.at or 0,
				vote.pending and 1 or 0,
				join(vote.sent), vote.sent_at or 0
			)
		end
	end

	for key, record in pairs(backed) do
		local url, template, archetype, mode =
			string.match(key, "^([^|]*)|([^|]*)|([^|]*)|([^|]*)$")

		if url then
			lines[#lines + 1] = string.format(
				"#backed;%s;%s;%s;%s;%d;%d",
				clean(url), template, archetype, mode, record.at or 0,
				record.pending and 1 or 0
			)
		end
	end

	for key, record in pairs(unbacked) do
		local url, template, archetype, mode =
			string.match(key, "^([^|]*)|([^|]*)|([^|]*)|([^|]*)$")

		if url then
			lines[#lines + 1] = string.format(
				"#unbacked;%s;%s;%s;%s;%d",
				clean(url), template, archetype, mode, record.at or 0
			)
		end
	end

	for key, withdrawal in pairs(withdrawals) do
		local template, archetype, mode = string.match(key, "^([^|]*)|([^|]*)|([^|]*)$")

		if template then
			lines[#lines + 1] = string.format(
				"#withdraw;%s;%s;%s;%d;%s;%d",
				template, archetype, mode, withdrawal.at or 0,
				join(withdrawal.sent), withdrawal.sent_at or 0
			)
		end
	end

	for key, detail in pairs(details) do
		local template, archetype = string.match(key, "^([^|]*)|([^|]*)|")

		if template then
			lines[#lines + 1] = string.format(
				"#detail;%s;%s;%s;%s;%s;%s;%s;%s;%d",
				template, archetype, detail.stat,
				join(detail.modes), join(detail.reasons),
				join(detail.blessings), join(detail.perks),
				clean(detail.url or ""), detail.at or 0
			)
		end
	end

	return Store.write_atomic(FILE, table.concat(lines, "\n") .. "\n")
end

-- Everything you back for this bucket, as a list AND as a set, plus when it was
-- last changed.
--
-- Two stats, not one: there is a real case for genuinely preferring a second dump
-- stat on the same weapon, and forcing a single answer threw that away. The
-- timestamp is what lets the panel tell "the published shard already counts me"
-- from "my picks have not been exported yet".
Votes.get = function (template, archetype, mode)
	Votes.load()

	local vote = votes[make_key(template, archetype, mode)]

	if not vote or not vote.stats or #vote.stats == 0 then
		return {}, {}, 0
	end

	local set = {}

	for i = 1, #vote.stats do
		set[vote.stats[i]] = true
	end

	return vote.stats, set, vote.at or 0
end

-- Adds or removes one stat from your picks, capped at two.
--
-- Pressing one you already back removes it. Pressing a third replaces the oldest
-- rather than refusing: a refusal leaves you stuck until you work out which to
-- clear first, and the cap exists to stop one person backing everything, not to
-- make changing your mind awkward.
--
-- Returns the resulting list, so the caller sends the whole SET rather than the
-- change. Replaying an "add" is a bug; replaying a set is a no-op.
--
-- `will_send` records whether this is owed to the server. Sends are held briefly
-- to coalesce rapid changes, so picks can outlive the session that made them --
-- the flag is what lets the next launch finish the job. It is false when sharing
-- is off, deliberately: turning sharing on is consent from that point, not
-- permission to upload what you did while opted out.
Votes.generation = function ()
	return generation
end

Votes.toggle = function (template, archetype, mode, stat, will_send)
	generation = generation + 1

	Votes.load()

	local key = make_key(template, archetype, mode)

	-- What the server holds survives clearing: once the row is gone, the
	-- tombstone is the only record of it. Picking again after a clear used to read
	-- the deleted row, lose that, and then owe no withdrawal when cleared a second
	-- time -- leaving the original rows on the server for good.
	local pending_withdrawal = withdrawals[key]
	local vote = votes[key]
		or (pending_withdrawal and {
			stats = {},
			sent = pending_withdrawal.sent,
			sent_at = pending_withdrawal.sent_at,
		})
		or { stats = {}, sent = {}, sent_at = 0 }

	local stats = {}
	local removed = false

	for i = 1, #(vote.stats or {}) do
		if vote.stats[i] == stat then
			removed = true
		else
			stats[#stats + 1] = vote.stats[i]
		end
	end

	if not removed then
		stats[#stats + 1] = stat

		-- Oldest out. The list is in the order picks were added.
		while #stats > MAX_PICKS do
			table.remove(stats, 1)
		end
	end

	if #stats == 0 then
		votes[key] = nil

		-- Only owed if the server was holding something. The tombstone carries
		-- what it held, because the row that knew is now gone.
		if will_send and vote.sent and #vote.sent > 0 then
			withdrawals[key] = {
				at = _os.time and _os.time() or 0,
				sent = vote.sent,
				sent_at = vote.sent_at or 0,
			}
		end
	else
		-- Voting again cancels a withdrawal that has not gone out: the replace
		-- overwrites the rows anyway, and deleting them afterwards would throw
		-- away the picks that replaced them.
		withdrawals[key] = nil

		votes[key] = {
			stats = stats,
			at = _os.time and _os.time() or 0,
			pending = will_send and true or false,
			sent = vote.sent or {},
			sent_at = vote.sent_at or 0,
		}
	end

	Votes.save()

	return stats
end
-- Called once a vote is known to have reached the server, so the next launch does
-- not send it again.
-- `stats` is the set the server just confirmed -- the payload's, not whatever
-- the record holds NOW. Confirming the current set let a confirm for [A] mark
-- [A,B] as held by the server; a crash before the second flush then stranded
-- B locally forever, with the display's equal-set shortcut hiding it.
Votes.mark_sent = function (template, archetype, mode, stats)
	generation = generation + 1

	Votes.load()

	local vote = votes[make_key(template, archetype, mode)]

	if not vote or not vote.pending then
		return
	end

	-- If the confirmed set is not the CURRENT set, the user changed their picks
	-- while this confirm was in flight. The record stays pending -- the newer
	-- set is still owed -- and `sent` records what the server actually holds.
	local matches = true

	if type(stats) == "table" then
		matches = #stats == #vote.stats

		if matches then
			local held = {}

			for i = 1, #stats do
				held[stats[i]] = true
			end

			for i = 1, #vote.stats do
				if not held[vote.stats[i]] then
					matches = false

					break
				end
			end
		end
	end

	vote.pending = not matches and true or false
	-- Remember what the server now holds. Once an export runs after this moment,
	-- the published counts include those stats, and the panel has to stop adding
	-- them on top.
	vote.sent = type(stats) == "table" and stats or vote.stats
	vote.sent_at = _os.time and _os.time() or 0

	Votes.save()
end

-- What the server was last confirmed to hold for this bucket, and when. nil when
-- it holds nothing: a vote never sent, or one since withdrawn.
Votes.confirmed = function (template, archetype, mode)
	Votes.load()

	local key = make_key(template, archetype, mode)
	local vote = votes[key]

	if vote and vote.sent and #vote.sent > 0 then
		return vote.sent, vote.sent_at or 0
	end

	-- A cleared vote is gone from `votes`, but the server keeps holding it until
	-- the withdrawal lands and an export runs, so the tombstone answers for it in
	-- the meantime.
	local withdrawal = withdrawals[key]

	if withdrawal and withdrawal.sent and #withdrawal.sent > 0 then
		return withdrawal.sent, withdrawal.sent_at or 0
	end

	return {}, 0
end

-- Builds you have backed, so the panel can show which without needing read
-- access to the server -- which it does not have, by design.
--
-- Keyed with the bucket as well as the URL because that is what the server keys
-- on: backing a build for your Zealot says nothing about your Veteran.
local function build_key(url, weapon, archetype, mode)
	return table.concat({ url or "-", weapon or "-", archetype or "-", mode or "-" }, "|")
end

-- Returns whether it is backed, and when -- the timestamp lets the panel tell
-- "the published count already includes me" from "it does not yet", the same way
-- a vote does.
Votes.has_backed = function (url, weapon, archetype, mode)
	Votes.load()

	local record = backed[build_key(url, weapon, archetype, mode)]

	return record ~= nil, record and record.at or 0
end

-- Returns true if the build is now backed, false if the backing was taken away.
--
-- `will_send` records whether this is owed to the server, exactly as it does for
-- a vote: sends can fail or never leave, and the flag is what lets the next
-- launch finish the job. False when sharing is off, deliberately -- turning
-- sharing on is consent from that point, not permission to upload what was done
-- while opted out.
Votes.toggle_backed = function (url, weapon, archetype, mode, will_send)
	Votes.load()

	local key = build_key(url, weapon, archetype, mode)
	local at = _os.time and _os.time() or 0
	local held = backed[key]

	if held then
		backed[key] = nil

		-- A backing the server never received owes no removal: dropping the row
		-- is the whole of it. Only one it was told about needs a tombstone, and
		-- the tombstone is the only record of that once the row is gone.
		if will_send and not held.pending then
			unbacked[key] = { at = at }
		end
	else
		-- Backing again cancels a removal that has not gone out, the same way
		-- voting again cancels a withdrawal: the upvote row is reinstated
		-- anyway, and deleting it afterwards would undo the press.
		unbacked[key] = nil
		backed[key] = { at = at, pending = will_send and true or false }
	end

	Votes.save()

	return backed[key] ~= nil
end

-- Backings and un-backings the server has not confirmed, as one list. Same
-- contract as Votes.pending: the next session finishes what this one started.
Votes.pending_backings = function ()
	Votes.load()

	local list = {}

	local function push(key, remove)
		local url, template, archetype, mode =
			string.match(key, "^([^|]*)|([^|]*)|([^|]*)|([^|]*)$")

		if url then
			list[#list + 1] = {
				url = url,
				template = template,
				archetype = archetype,
				mode = mode,
				remove = remove,
			}
		end
	end

	for key, record in pairs(backed) do
		if record.pending then
			push(key, false)
		end
	end

	for key in pairs(unbacked) do
		push(key, true)
	end

	return list
end

-- Called once the server confirms a backing (or its removal) landed, so the next
-- launch does not send it again.
Votes.mark_backed_sent = function (url, weapon, archetype, mode, removing)
	Votes.load()

	local key = build_key(url, weapon, archetype, mode)

	if removing then
		if unbacked[key] == nil then
			return
		end

		unbacked[key] = nil
	else
		local record = backed[key]

		-- Gone, or already confirmed. A confirm arriving after the player took
		-- the backing back must not resurrect it.
		if not record or not record.pending then
			return
		end

		record.pending = false
	end

	Votes.save()
end

-- Clears a tombstone once the server confirms the row is gone.
Votes.mark_withdrawn = function (template, archetype, mode)
	generation = generation + 1

	Votes.load()

	local key = make_key(template, archetype, mode)

	if withdrawals[key] == nil then
		return
	end

	withdrawals[key] = nil

	Votes.save()
end

-- Withdrawals the server has not confirmed. Same contract as Votes.pending: the
-- next session finishes what this one started.
Votes.pending_withdrawals = function ()
	Votes.load()

	local list = {}

	for key in pairs(withdrawals) do
		local template, archetype, mode = string.match(key, "^([^|]*)|([^|]*)|([^|]*)$")

		if template then
			list[#list + 1] = {
				template = template,
				archetype = archetype,
				mode = mode,
			}
		end
	end

	return list
end

-- Votes written but never confirmed as sent -- the game closed inside the send
-- delay, or the request failed. Returned so the next session can finish them.
Votes.pending = function ()
	Votes.load()

	local list = {}

	for key, vote in pairs(votes) do
		if vote.pending then
			local template, archetype, mode = string.match(key, "^([^|]*)|([^|]*)|([^|]*)$")

			if template then
				list[#list + 1] = {
					template = template,
					archetype = archetype,
					mode = mode,
					stats = vote.stats,
				}
			end
		end
	end

	return list
end

-- The extra context behind a vote: what you were running and why. Optional, one
-- per weapon and class.
-- Keyed per STAT, not per weapon. A detail describes one roll dumping one
-- stat; a different roll of the same weapon dumps elsewhere and is its own
-- submission, not an overwrite of the first. (A legacy "-"-keyed fallback
-- lived here briefly; the loader keys every on-disk record by its real stat,
-- so that key can no longer exist after any load.)
Votes.get_detail = function (template, archetype, stat)
	Votes.load()

	return details[make_key(template, archetype, stat or "-")]
end

Votes.set_detail = function (template, archetype, detail)
	Votes.load()

	-- Keyed by the stat inside the detail, so submissions accumulate per stat.
	local key = make_key(template, archetype, detail and detail.stat or "-")

	if not detail then
		details[key] = nil
	else
		detail.at = _os.time and _os.time() or 0
		details[key] = detail

		-- The pre-per-stat record is superseded the moment a scoped one exists;
		-- left behind it would answer fallback lookups with stale gear.
		if detail.stat then
			details[make_key(template, archetype, "-")] = nil
		end
	end

	Votes.save()
end

-- A random id generated once and kept forever. Not an account and not tied to
-- anything about you -- it exists so the server can tell "this person changed
-- their mind" from "two people agree", and so you can edit your own vote.
Votes.install_id = function ()
	local existing = mod:get("opt_install_id")

	-- Anything that is not a full UUID would be silently refused by the server
	-- forever -- the payload validator drops it and nothing ever said so. The
	-- id is anonymous, so regenerating is strictly better than wedging.
	if type(existing) == "string" and not string.match(existing,
		"^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") then
		existing = nil
	end

	if type(existing) == "string" and #existing > 8 then
		return existing
	end

	-- math.uuid is a Fatshark addition, not standard Lua. It is there in game, but
	-- this runs from a click handler that is not wrapped in anything, so a missing
	-- extension would turn voting into an error rather than a vote.
	local generated

	if math.uuid then
		generated = tostring(math.uuid())
	else
		-- SEEDED FIRST. LuaJIT's generator is deterministic until it is seeded,
		-- so an unseeded fallback hands every affected install the identical
		-- "random" id -- and since the id is the server's only notion of who
		-- cast a vote, all of them would share one row and silently overwrite
		-- each other's picks. Runs once, only on the path where math.uuid is
		-- missing, so the cost to anything else sharing math.random is nil.
		local seed = (_os.time and _os.time() or 0)
			+ math.floor((os and os.clock and os.clock() or 0) * 1000000)

		math.randomseed(seed)

		-- Same shape and the same version 4 markers, so the server's uuid column
		-- accepts it either way.
		local template = "xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx"

		generated = (string.gsub(template, "[xy]", function (c)
			local value = c == "x" and math.random(0, 15) or math.random(8, 11)

			return string.format("%x", value)
		end))
	end

	mod:set("opt_install_id", generated)

	return generated
end

Votes.count = function ()
	Votes.load()

	local n = 0

	for _ in pairs(votes) do
		n = n + 1
	end

	return n
end

Votes.path = file_path

return Votes
