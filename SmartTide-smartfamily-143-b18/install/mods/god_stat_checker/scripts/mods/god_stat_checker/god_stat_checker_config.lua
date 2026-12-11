-- Where the mod talks to. One place to look, and one host to change.
--
-- There is no API key here any more, and that is not an oversight. The service
-- is ours: it validates every field itself, rate limits by address, and its
-- database is not reachable from the internet at all. A key shipped inside a mod
-- is public the moment anyone opens the file, so it never protected anything --
-- it was only ever there because Supabase required one.

return {
	-- Both halves of the API live under this host.
	--
	--   GET  <service>/shards/<weapon_family>.json   community results
	--   POST <service>/api/submit_vote               your vote
	--   POST <service>/api/withdraw_vote             taking it back
	--   POST <service>/api/upvote_build              backing a build
	--
	-- Set to nil to run entirely on the bundled recommendations, which is a
	-- perfectly good way to use the mod and exactly what happens when the service
	-- is unreachable anyway.
	service_url = "https://darktide.pollbot.win",
}
