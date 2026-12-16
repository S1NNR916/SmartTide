-- Published builds that ship with the mod.
--
-- Community votes take time to accumulate, and on day one there are none at all
-- -- so without this the expander is empty for every weapon and the panel has
-- nothing to offer anyone. These are real builds already published on
-- gameslantern, loaded lazily the first time a list is opened.
--
-- Distinct from community data on purpose. A vote is what someone told this mod
-- they dump; a published build is what someone actually posted. They are not the
-- same claim, so they are not merged into one number.

local mod = get_mod("god_stat_checker")

local DATA_PATH = "god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_builds"

local Published = {}

local data = nil
local loaded = false

local function load()
	if loaded then
		return
	end

	loaded = true

	-- 140KB of table, only worth paying for if someone opens a list. Failure is
	-- not worth reporting: the panel simply shows nothing extra.
	local success, result = pcall(function ()
		return mod:io_dofile(DATA_PATH)
	end)

	if success and type(result) == "table" and type(result.weapons) == "table" then
		data = result
	end
end

-- Marks share a family, the same way vote shards do.
local function family_of(weapon_template)
	return string.match(weapon_template or "", "^(.-)_m%d+$") or weapon_template
end

-- Builds for this weapon, class and dump stat, most liked first.
--
-- Class-specific by design: a Zealot looking at a combat blade should not be
-- shown a Veteran's build for it, because the reason the stat is dumped is
-- usually the class's talents rather than the weapon.
Published.for_stat = function (weapon_template, archetype, stat)
	load()

	if not data or not weapon_template or not archetype or not stat then
		return {}
	end

	local weapon = data.weapons[weapon_template] or data.weapons[family_of(weapon_template)]
	local by_class = weapon and weapon[archetype]
	local builds = by_class and by_class[stat]

	return builds or {}
end

-- url -> the build's like count on gameslantern. Built once, on demand.
--
-- A build cited in someone's submission is very often one of these, so the
-- community list needs to find its published like count by URL alone -- the
-- shard carries in-app backing only.
local likes = nil

local function like_index()
	load()

	if likes then
		return likes
	end

	likes = {}

	if not data then
		return likes
	end

	for _, by_class in pairs(data.weapons) do
		for _, by_stat in pairs(by_class) do
			for _, builds in pairs(by_stat) do
				for i = 1, #builds do
					local build = builds[i]

					if build.url then
						likes[build.url] = build.up or 0
					end
				end
			end
		end
	end

	return likes
end

-- What gameslantern says about this build, or 0 if it is not one we ship.
Published.likes_for = function (url)
	return url and like_index()[url] or 0
end

-- How many builds are held for this weapon and class across every stat. Used to
-- decide whether saying "none" is honest or just means "none for this stat".
Published.count_for = function (weapon_template, archetype)
	load()

	if not data or not weapon_template or not archetype then
		return 0
	end

	local weapon = data.weapons[weapon_template] or data.weapons[family_of(weapon_template)]
	local by_class = weapon and weapon[archetype]

	if not by_class then
		return 0
	end

	local total = 0

	for _, builds in pairs(by_class) do
		total = total + #builds
	end

	return total
end

return Published
