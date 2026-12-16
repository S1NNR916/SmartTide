-- Community results: vote shares, configurations and the builds behind them.
--
-- Reads a small static shard per weapon family from a CDN, cached to disk so an
-- offline session still shows what it knew last time. Writes go the other way,
-- through database functions, debounced so clicking down a list of stats costs
-- one request rather than five.
--
-- Everything downloaded is PARSED, never executed, and so is the disk cache: it
-- lives in a user-writable directory and is treated as untrusted input even
-- though we wrote it.

local mod = get_mod("god_stat_checker")

-- Read path: one small static file per weapon on a CDN, fetched the first time
-- you open that weapon. No database is involved -- reads never needed one, and
-- pointing thousands of clients at a free-tier database on startup is how you
-- lose the free tier. Sharded per weapon so nothing large is ever downloaded.
local Config = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_config")

-- nil until the service is actually reachable. A placeholder host here is not
-- harmless: every weapon you open fires a real request that can only fail, and
-- those go through the same backend manager the inventory uses to fetch items.
local SERVICE_URL = Config.service_url

if type(SERVICE_URL) == "string" then
	SERVICE_URL = string.gsub(SERVICE_URL, "/+$", "")
end

if SERVICE_URL == "" then
	SERVICE_URL = nil
end

local BASE_URL = SERVICE_URL and (SERVICE_URL .. "/shards/") or nil

local Store = mod:io_dofile("god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_store")

-- Shards are cached to disk so a session with no connection still shows what it
-- knew last time, rather than falling back to bundled data as though nobody had
-- ever voted.
--
-- No expiry. A stale shard beats none, and the network refresh replaces it the
-- moment one arrives -- so the cache is only ever read when the alternative is
-- nothing.
local CACHE_DIR = "shards"

local function cache_path(family)
	return CACHE_DIR .. "/" .. family .. ".json"
end

-- Never build a path out of a value that came off the wire. Shard names come
-- from weapon templates, which are all lower snake case; anything else is not a
-- family and has no business being a filename.
local function cacheable(family)
	return type(family) == "string" and string.match(family, "^[a-z0-9_]+$") ~= nil
end

-- Cached shards are stamped with the service they came from. Point the mod at a
-- different backend and the old cache is not merely out of date, it is another
-- database's answer -- and it would be adopted on open and shown as though it
-- were current. Anything without a matching stamp is discarded.
local function write_cache(family, body)
	if not cacheable(family) or not cjson or not SERVICE_URL then
		return
	end

	pcall(function ()
		Store.write(cache_path(family), cjson.encode({
			source = SERVICE_URL,
			body = body,
		}))
	end)
end

local function read_cache(family)
	if not cacheable(family) or not cjson or not SERVICE_URL then
		return nil
	end

	local success, result = pcall(function ()
		local text = Store.read(cache_path(family))

		-- Decoded, not executed. This file lives in a user-writable directory and
		-- is treated as untrusted input even though we wrote it.
		return text and cjson.decode(text) or nil
	end)

	if not success or type(result) ~= "table" then
		return nil
	end

	-- Written by an older build, or against another service. Either way it is not
	-- an answer to the question we are asking now.
	if result.source ~= SERVICE_URL or type(result.body) ~= "table" then
		return nil
	end

	if type(result.body.buckets) ~= "table" then
		return nil
	end

	return result.body
end

local Community = {}

local data = nil

-- family -> epoch seconds the shard was exported. Used to decide whether your own
-- vote is already counted in it, so folding it in for display cannot double up.
local generated_at = {}

-- Sends waiting to go out, keyed so that changing your mind five times sends one
-- row rather than five. See Community.queue.
local outbox = {}
local outbox_timer = nil

-- family -> "pending" | "done" | "failed", so a weapon is never requested twice
-- in a session and a dead endpoint is not retried on every panel draw.
local requests = {}

-- Seconds since load, accumulated from the update tick. Only used to decide when
-- a held shard is old enough to be worth asking about again.
local elapsed = 0

-- family -> the `elapsed` at which its shard arrived.
local fetched_at = {}

-- family -> the `elapsed` of the last ATTEMPT, whether or not it worked.
--
-- The staleness test reads THIS, not fetched_at. Keyed on arrival, a request
-- that failed left fetched_at untouched, so the shard stayed forever stale and
-- the refresh branch below re-fired on every panel draw -- clearing the "failed"
-- marker each time, so nothing ever throttled it. One dead service plus one
-- cached shard was an unbounded request loop through the same backend manager
-- the inventory fetches items with.
local attempted_at = {}

-- How long a shard is treated as current. Other people are voting while you have
-- the inventory open; without this the panel shows whatever it downloaded when
-- the game started and nothing else, for the whole session.
local REFRESH_AFTER = 60

-- Families whose disk cache has already been looked for. A hit is remembered in
-- `data`; a miss needs its own record, or the panel reopens the same absent file
-- every time it redraws.
local cache_read = {}

Community.reset = function ()
	data = nil
	requests = {}
	cache_read = {}
	generated_at = {}
	fetched_at = {}
	attempted_at = {}
	-- The outbox survives on purpose. reset() runs from on_setting_changed for
	-- EVERY setting -- including the display-toggle keybind -- and clearing it
	-- discarded queued votes cast in the previous twenty seconds; a queued gear
	-- submission was lost outright, since the payload is its only carrier.
end

-- Ask the CDN for one weapon's shard. Everything about this is best-effort: no
-- network, no server, a bad payload or the setting being off all leave the panel
-- running on bundled data with nothing said.
-- Bumped whenever held community data changes. The verdict cache keys on it,
-- which is what makes the ranking LIVE: a fresh shard invalidates every cached
-- verdict, so the list order, the ladder colours and the card all move the
-- moment new numbers arrive instead of at the next relog.
local revision = 0

Community.revision = function ()
	return revision
end

local function adopt_shard(family, body)
	data = data or { weapons = {} }
	data.weapons = data.weapons or {}
	data.weapons[family] = body.buckets
	generated_at[family] = tonumber(body.generated_at) or 0
	fetched_at[family] = elapsed
	revision = revision + 1

	-- The panel owns the redraw; it hooks this to repaint what is on screen.
	if Community.on_data_changed then
		pcall(Community.on_data_changed)
	end
end

local function request_shard(family)
	if requests[family] or not mod.settings.share_votes then
		return
	end

	-- Whatever was cached last time, up front. The request below replaces it if
	-- one arrives; if none does, this is the difference between showing the
	-- community's answer and pretending there isn't one.
	--
	-- Once per family per session. A hit populates `data` and this is never
	-- reached again, but a MISS would otherwise reopen the same absent file on
	-- every panel draw -- and the panel redraws on every click.
	if not cache_read[family] then
		cache_read[family] = true

		local cached = read_cache(family)

		if cached then
			adopt_shard(family, cached)
		end
	end

	if not BASE_URL then
		return
	end

	if not Managers or not Managers.backend or not Managers.backend.url_request then
		requests[family] = "failed"
		attempted_at[family] = elapsed

		return
	end

	requests[family] = "pending"
	-- Stamped HERE, once, rather than on each outcome below: everything past
	-- this point is an attempt, and the failure paths are exactly the ones that
	-- must not be allowed to skip it.
	attempted_at[family] = elapsed

	local success = pcall(function ()
		Managers.backend:url_request(BASE_URL .. family .. ".json"):next(function (response)
			local body = response and response.body

			-- Downloaded data is PARSED, never executed. url_request hands back a
			-- decoded table, so nothing here ever runs as code.
			if type(body) == "table" and type(body.buckets) == "table" then
				adopt_shard(family, body)
				write_cache(family, body)

				requests[family] = "done"
			else
				requests[family] = "failed"
			end
		end):catch(function ()
			requests[family] = "failed"
		end)
	end)

	if not success then
		requests[family] = "failed"
	end
end

-- The most specific bucket we hold for this weapon, class and difficulty. Falls
-- back from mark to family the same way the built-in recommendations do.
-- Marks share a shard. The dump stat can differ between them, but splitting the
-- votes that finely would leave most buckets too small to say anything.
Community.family_of = function (weapon_template)
	-- Not every template carries a mark suffix, and the ones that do not are
	-- their own family rather than having none. Treating that as "no family"
	-- meant they never requested a shard at all.
	return string.match(weapon_template, "^(.-)_m%d+$") or weapon_template
end

Community.get = function (weapon_template, archetype, mode)
	if not weapon_template then
		return nil
	end

	-- Deliberately not `if not data then return end`. Nothing is held before the
	-- first download, and the download only happens below -- so bailing out on an
	-- empty table means a shard is never requested and the live path never starts.
	local family = Community.family_of(weapon_template)
	local by_mark = data and data.weapons[weapon_template]
	local by_family = data and data.weapons[family]

	if not by_mark and not by_family then
		-- Nothing held for this weapon yet. Ask for it, and carry on without --
		-- the answer arrives on a later frame if it arrives at all.
		request_shard(family)

		return nil
	end

	-- Held, but old enough to be worth asking again. The current answer is
	-- returned either way: a refresh must never blank the panel while it runs.
	--
	-- Measured from the last ATTEMPT, so a service that is down backs off for
	-- REFRESH_AFTER exactly like one that answered.
	if (elapsed - (attempted_at[family] or fetched_at[family] or 0)) > REFRESH_AFTER then
		requests[family] = nil

		request_shard(family)
	end

	local key = (archetype or "-") .. "|" .. (mode or "-")

	-- VOTES ARE PER MARK. Marks in a family often want different dump stats,
	-- and the live shards aggregate votes by family -- so serving the family's
	-- numbers for a mark let a sibling's voters reorder THIS mark's ladder.
	-- Only a bucket held under the full template counts as vote data; a mark
	-- with no bucket of its own shows zero votes and falls back to curated
	-- advice, never to the family's totals.
	if by_mark then
		return by_mark[key]
	end

	local bucket = by_family[key]

	if not bucket then
		return nil
	end

	-- The family bucket survives ADVISORY ONLY, because the live shards are
	-- family-keyed and the non-vote parts stay honest at family scope: the
	-- configurations carry their own per-mark counts (the panel's mark filter
	-- reads those), and build citations are per stat. The vote counts are
	-- exactly the part that must not leak, so they are stripped, not carried.
	return {
		configs = bucket.configs,
		build_votes = bucket.build_votes,
		stat_builds = bucket.stat_builds,
		family_advisory = true,
	}
end

-- Adopt a shard as though it had just arrived from the service, stored under
-- `family` exactly like a fetch would store it. The seam the harness drives
-- vote-bucket selection through; the live path lands in the same function.
Community.adopt = function (family, body)
	if type(family) ~= "string" or type(body) ~= "table"
		or type(body.buckets) ~= "table" then
		return
	end

	adopt_shard(family, body)
end

local ARCHETYPES = {
	veteran = true, zealot = true, psyker = true, ogryn = true,
	adamant = true, broker = true, cryptic = true,
}

-- The only value this mod ever sends: difficulty was retired as an axis, one
-- pool per class. The server still accepts the legacy names so old builds keep
-- working; this build has no reason to produce them.
local MODES = { all = true }

-- The table's CHECK constraints, restated here. Not because the server needs the
-- help -- it rejects a bad row either way -- but because a row it rejects is a
-- vote silently lost, and a malformed one is worth catching where we can still
-- see why.
local function valid_payload(payload)
	if type(payload) ~= "table" then
		return false
	end

	if not string.match(payload.install_id or "", "^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$") then
		return false
	end

	if not string.match(payload.weapon or "", "^[a-z0-9_]+$") or #payload.weapon > 64 then
		return false
	end

	-- One or two stats, sent as a set. A withdrawal carries none -- but it is
	-- still a real request with a real key, so it falls THROUGH to the archetype
	-- and mode gate below rather than being waved past it.
	--
	-- This used to `return payload.withdraw == true` here, which meant no
	-- withdrawal was ever checked against ARCHETYPES or MODES at all. Withdrawal
	-- payloads are rebuilt from pending_withdrawals(), whose archetype is parsed
	-- straight out of a key in a user-writable text file -- so a hand-edited or
	-- truncated votes.txt produced a request the server rejects forever, with
	-- the local tombstone never clearing and the whole point of these checks
	-- (catching a bad row where we can still see why) defeated.
	local stats = payload.stats
	local is_withdrawal = payload.withdraw == true

	if not is_withdrawal then
		if type(stats) ~= "table" or #stats < 1 or #stats > 2 then
			return false
		end

		for i = 1, #stats do
			if type(stats[i]) ~= "string"
				or not string.match(stats[i], "^loc_[a-z0-9_]+$")
				or #stats[i] > 84 then
				return false
			end
		end
	end

	if not ARCHETYPES[payload.archetype or ""] or not MODES[payload.mode or ""] then
		return false
	end

	-- Same pattern the paste field accepts, deliberately -- a stricter one here
	-- would drop the whole vote for a link the form already said yes to.
	if payload.build_url and not string.match(payload.build_url, "^https://darktide%.gameslantern%.com/builds/[%w%-]+") then
		return false
	end

	return true
end

-- An empty Lua table is indistinguishable from an empty object once encoded, and
-- Postgres will not take {} for a text[]. Drop empty lists rather than send one,
-- and drop over-long entries rather than have the whole row rejected for them.
local function clean_list(list, max_entries, max_length, pattern)
	if type(list) ~= "table" or #list == 0 then
		return nil
	end

	local out = {}

	for i = 1, math.min(#list, max_entries) do
		local entry = list[i]

		if type(entry) == "string" and entry ~= "" and #entry <= max_length
			and (not pattern or string.match(entry, pattern)) then
			out[#out + 1] = entry
		end
	end

	return #out > 0 and out or nil
end

-- How long to sit on a vote before sending it. Generous, because nothing is lost
-- by waiting: the vote is written to disk with a pending flag the moment it is
-- cast, and anything still unsent is picked up on the next launch. Reading down a
-- list of stats and changing your mind four times costs one request.
local SEND_DELAY = 20

-- Called with the payload once the server has accepted it, so the pending flag
-- can be cleared. Set by the main script -- this module has no business knowing
-- about local storage.
Community.on_sent = nil
Community.on_withdrawn = nil
-- Same contract for a build backing: called with the payload once the service
-- confirms, so the pending flag can be cleared. Backing used to be the one
-- write with no confirmation path at all.
Community.on_backed = nil

-- Hold a vote briefly instead of sending it straight away, and keep only the
-- latest per bucket. Every click is a whole extra round trip otherwise, and
-- reading down a list of stats is a normal way to use this panel.
Community.queue = function (payload)
	if not mod.settings.share_votes or type(payload) ~= "table" then
		return
	end

	-- Same key the server upserts on, so the coalescing here and the merge there
	-- agree about what counts as the same vote. A withdrawal shares the key with
	-- the vote it cancels, so voting then changing your mind inside the window
	-- sends one request, not two -- and a withdrawal followed by a new vote sends
	-- only the vote.
	local key = table.concat({
		tostring(payload.weapon), tostring(payload.archetype), tostring(payload.mode),
	}, "|")

	-- Coalescing keeps the newest intent but must not DROP what only the older
	-- payload carried: a gear submission overwritten by a bare quick-vote within
	-- the send window lost its blessings, reasons and build link permanently --
	-- the resend path rebuilds bare payloads only. The stat set is the newest
	-- one (replace-the-set); the gear rides along if the newcomer has none.
	local held = outbox[key]

	if held and not payload.withdraw and not held.withdraw then
		if payload.gear_stat == nil and held.gear_stat ~= nil then
			local still_picked = false

			for i = 1, #(payload.stats or {}) do
				if payload.stats[i] == held.gear_stat then
					still_picked = true

					break
				end
			end

			if still_picked then
				-- The submission's gear rides along INTACT -- gear, reasons and
				-- link belong together. Taking the quick vote's blessings here
				-- attached whatever weapon that row was built for to the queued
				-- submission's stat.
				payload.gear_stat = held.gear_stat
				payload.blessings = held.blessings
				payload.perks = held.perks
				payload.reasons = held.reasons
				payload.build_url = held.build_url
			end
		end
	end

	outbox[key] = payload
	outbox_timer = SEND_DELAY
end

-- Take a vote back. Same queue and the same key, so it cancels a send that has
-- not gone out yet instead of racing it.
Community.queue_withdrawal = function (install_id, weapon, archetype, mode)
	Community.queue({
		withdraw = true,
		install_id = install_id,
		weapon = weapon,
		archetype = archetype,
		mode = mode,
		-- A withdrawal names no stat; valid_payload allows that only because the
		-- withdraw flag is set.
	})
end

-- Backing a build, or taking that back. Not queued: it is a single deliberate
-- press with no equivalent of clicking down a list, and it targets a different
-- row than any pending vote, so there is nothing to coalesce with.
Community.upvote_build = function (payload)
	if not mod.settings.share_votes then
		return
	end

	Community.call("upvote_build", {
		install_id = payload.install_id,
		build_url = payload.build_url,
		weapon = payload.weapon,
		archetype = payload.archetype,
		mode = payload.mode,
		remove = payload.remove and true or false,
	}, function ()
		-- Only the service reaching back proves it happened -- the same rule the
		-- vote path has always followed, and the reason a backing cast while
		-- offline is no longer lost the moment the request fails.
		if Community.on_backed then
			pcall(Community.on_backed, payload)
		end
	end)
end

-- Send whatever is waiting, now.
Community.flush = function ()
	if not next(outbox) then
		return
	end

	local pending = outbox

	outbox = {}
	outbox_timer = nil

	for _, payload in pairs(pending) do
		Community.submit(payload)
	end
end

-- Driven from the mod's update event, so it ticks whether or not a panel is open
-- -- a vote must not sit unsent just because you closed the inventory.
-- Forget what we hold for this weapon, so the next panel draw asks again. Called
-- once the service confirms a write: your own submission appearing is the only
-- feedback that it worked.
Community.invalidate = function (weapon_template)
	local family = Community.family_of(weapon_template or "")

	requests[family] = nil
	fetched_at[family] = nil
	-- MUST be cleared alongside the other two. The staleness test reads this
	-- now, so leaving it set would hold the re-fetch off for REFRESH_AFTER --
	-- and this function exists precisely because a confirmed write has to be
	-- visible immediately. Your own submission appearing is the only feedback
	-- that it worked.
	attempted_at[family] = nil
end

Community.tick = function (dt)
	elapsed = elapsed + (dt or 0)

	if not outbox_timer then
		return
	end

	outbox_timer = outbox_timer - (dt or 0)

	if outbox_timer <= 0 then
		Community.flush()
	end
end

-- Send one vote up. Fire and forget: nothing in the panel waits on it, and a
-- failure is invisible because the vote is already saved locally either way.
--
-- Upsert rather than insert, keyed on (install_id, weapon, archetype, mode), so
-- changing your mind edits your vote instead of stacking another one.
-- POST one of the service's endpoints.
--
-- Fire and forget, like everything else on this path: the vote is already on disk
-- and nothing in the panel waits on the response. `on_success` runs only when the
-- service confirms, which is what lets the local record stop owing the send.
Community.call = function (fn, body, on_success)
	if not SERVICE_URL then
		return
	end

	if not Managers or not Managers.backend or not Managers.backend.url_request then
		return
	end

	pcall(function ()
		Managers.backend:url_request(SERVICE_URL .. "/api/" .. fn, {
			method = "POST",
			headers = {
				["Content-Type"] = "application/json",
			},
			-- A bare table, not a list of one. The engine encodes whatever it is
			-- given, and a Lua sequence is not reliably distinguishable from a map
			-- once it gets there -- and an rpc body has to be an object, since its
			-- keys are matched against the function's parameter names. An unknown
			-- key makes PostgREST report the function as not found rather than
			-- ignore it, so only real parameters go in.
			body = body,
		}):next(function ()
			if on_success then
				pcall(on_success)
			end
		end):catch(function (err)
			-- Nothing is said in game: the vote is already recorded locally and a
			-- popup about a failed background request would only be noise. The log
			-- is where you find out why, which matters because the row is otherwise
			-- rejected in silence.
			mod:error("%s failed for %s: %s", fn,
				tostring(body and body.weapon), tostring(err and err.body or err))
		end)
	end)
end

Community.submit = function (payload)
	if not mod.settings.share_votes then
		return
	end

	if not valid_payload(payload) then
		-- Loud. This is the mod's own bug or a corrupted setting, and silently
		-- requeueing it every launch forever is how it stays unfixed.
		mod:error("vote payload failed validation for %s and was not sent",
			tostring(payload and payload.weapon))

		return
	end

	local weapon, archetype, mode = payload.weapon, payload.archetype, payload.mode

	-- A withdrawal names no stat and carries no detail -- it is only the key of
	-- the row to remove.
	if payload.withdraw then
		Community.call("withdraw_vote", {
			install_id = payload.install_id,
			weapon = weapon,
			archetype = archetype,
			mode = mode,
		}, function ()
			mod:info("vote withdrawn: %s / %s / %s", weapon, archetype, mode)

			if Community.on_withdrawn then
				pcall(Community.on_withdrawn, payload)
			end
		end)

		return
	end

	payload.blessings = clean_list(payload.blessings, 4, 48)
	payload.perks = clean_list(payload.perks, 4, 64)

	-- Complete pairs or nothing, RE-CHECKED after cleaning: an over-long perk
	-- sentence dropped above would turn a gated 2+2 loadout back into the
	-- half-loadout arithmetic the gate exists to prevent.
	if not payload.blessings or #payload.blessings ~= 2
		or not payload.perks or #payload.perks ~= 2 then
		payload.blessings = nil
		payload.perks = nil
		payload.gear_stat = nil
	end
	payload.reasons = clean_list(payload.reasons, 8, 47, "^reason_[a-z_]+$")
	payload.withdraw = nil

	Community.call("submit_vote", payload, function ()
		mod:info("picks sent: %s / %s / %s -> %s",
			weapon, archetype, mode, table.concat(payload.stats or {}, ", "))

		-- Only now is it safe to stop owing this vote.
		if Community.on_sent then
			pcall(Community.on_sent, payload)
		end
	end)
end

-- Your own vote counted into the bucket, until the export catches up.
--
-- Shards are a snapshot taken every few hours, so a vote you just cast is not in
-- the one you hold -- clicking would move nothing on screen until the next
-- publish, which reads as broken. The shard carries the time it was generated, so
-- once it does include your vote this stops adding it and the number does not
-- jump.
--
-- Returns a copy. The held shard is never mutated: it has to stay a faithful
-- record of what the server said.
-- Your own picks reconciled into the bucket, until the export catches up.
--
-- `confirmed` is the LIST the server was last known to hold for this bucket, from
-- the local record -- not necessarily what you hold now. Adding your picks
-- without taking those back out counts one person twice, and after changing your
-- mind it counts them twice under two different stats.
--
-- Lists rather than single stats because one person may back two: there is a real
-- case for genuinely preferring a second dump stat, and forcing a single answer
-- threw that away.
--
-- Returns a copy. The held shard is never mutated: it has to stay a faithful
-- record of what the server said.
Community.with_local_vote = function (bucket, exported_at, picks, picked_at,
		confirmed, confirmed_at)
	picks = type(picks) == "table" and picks or {}
	confirmed = type(confirmed) == "table" and confirmed or {}

	-- Does the published shard already include what we sent? Only if an export
	-- ran after the send landed.
	local shard_has_ours = #confirmed > 0
		and exported_at ~= nil
		and confirmed_at ~= nil
		and confirmed_at > 0
		and confirmed_at <= exported_at

	if #picks == 0 and not shard_has_ours then
		return bucket
	end

	-- Already counted, and unchanged since. Anything below would take our picks
	-- out and put the same ones straight back.
	if shard_has_ours and #confirmed == #picks then
		local same = true
		local held = {}

		for i = 1, #confirmed do
			held[confirmed[i]] = true
		end

		for i = 1, #picks do
			if not held[picks[i]] then
				same = false

				break
			end
		end

		if same then
			return bucket
		end
	end

	local votes = {}
	local total = 0

	if bucket and type(bucket.votes) == "table" then
		-- Coerced at the boundary: these are downloaded numbers, and a string
		-- here threw in the max/subtract arithmetic below.
		for stat, count in pairs(bucket.votes) do
			votes[stat] = tonumber(count) or 0
		end

		total = tonumber(bucket.total) or 0
	end

	-- Out with whatever the shard is counting for us...
	if shard_has_ours then
		for i = 1, #confirmed do
			local stat = confirmed[i]

			votes[stat] = math.max((votes[stat] or 0) - 1, 0)
			total = math.max(total - 1, 0)

			if votes[stat] == 0 then
				votes[stat] = nil
			end
		end
	end

	-- ...and in with what we actually hold. Absent when the picks were cleared,
	-- which is the whole point of doing these separately.
	for i = 1, #picks do
		votes[picks[i]] = (votes[picks[i]] or 0) + 1
		total = total + 1
	end

	return {
		total = total,
		votes = votes,
		configs = bucket and bucket.configs or {},
		-- Carried through: this copy replaces the bucket everywhere downstream,
		-- and dropping it would silently zero every build's backing.
		build_votes = bucket and bucket.build_votes or nil,
		-- Same trap, one field over: the per-stat citations. Dropped here, a
		-- vote would make every cited build vanish for exactly as long as your
		-- local overlay applies.
		stat_builds = bucket and bucket.stat_builds or nil,
		-- So the panel can say the number includes you rather than implying a
		-- crowd agrees, which at a total of one it plainly does not.
		includes_local_vote = true,
	}
end

-- In-app backers for one build, in this bucket. Separate from the configuration
-- lists because a build can be backed without anyone having described a setup
-- around it -- which is every build the mod ships with.
Community.build_votes = function (bucket, url)
	if not bucket or type(bucket.build_votes) ~= "table" or not url then
		return 0
	end

	return tonumber(bucket.build_votes[url]) or 0
end

-- When the shard held for this weapon was exported, or nil if none is held.
-- Anything you did after this is not in it yet.
Community.exported_at = function (weapon_template)
	return generated_at[Community.family_of(weapon_template or "")]
end

-- Whole percent of the vote a stat holds in this bucket, or nil when there is
-- nothing to report.
Community.share = function (bucket, stat)
	if type(bucket) ~= "table" then
		return nil
	end

	-- Coerced, not trusted: these came out of downloaded JSON, and a string
	-- where a number belongs threw from OUTSIDE the expansion pcall -- taking
	-- the whole detail section with it.
	local total = tonumber(bucket.total)

	if type(bucket.votes) ~= "table" or not total or total <= 0 then
		return nil
	end

	local count = tonumber(bucket.votes[stat])

	if not count or count <= 0 then
		return nil
	end

	return math.floor(count / total * 100 + 0.5), count
end

-- Configurations that dump a given stat, most run first.
Community.configs_for = function (bucket, stat)
	if not bucket or not bucket.configs then
		return {}
	end

	local matching = {}

	for i = 1, #bucket.configs do
		local config = bucket.configs[i]

		if config.stat == stat then
			matching[#matching + 1] = config
		end
	end

	table.sort(matching, function (a, b)
		return (a.count or 0) > (b.count or 0)
	end)

	return matching
end

return Community
