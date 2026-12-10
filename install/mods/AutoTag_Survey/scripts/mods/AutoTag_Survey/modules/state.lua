-- ###################################################################
-- ##### Runtime state ###############################################
-- ###################################################################
--
-- Every piece of mutable state the mod carries between frames, in one table so
-- the modules that share it are looking at the same copy. That matters here:
-- DMF's io_dofile does not cache, so a module loaded twice would otherwise get
-- its own private set of these. AutoTag_Survey.lua loads this exactly once and hands
-- the result to everything else.

return function()
	local state = {
		cooldown = 0,
		scan_timer = 0,

		-- Unit we asked the server to tag, and how long we still wait for the reply.
		pending_unit = nil,
		pending_timer = 0,

		-- Unit our own tag is currently sitting on (nil when we hold no tag).
		my_tag_unit = nil,

		-- True only for a tag requested by AutoTag itself. Manual player tags are
		-- never removed by the LOS cleanup below.
		my_tag_is_auto = false,

		-- Set when the player tags something by hand and "Override Manual Tag" is
		-- off. Held until that tag goes away.
		manual_hold = false,

		-- Toggled by the pause keybind. Runtime only, never persisted.
		paused = false,

		-- One-shot proof in the log that the update loop reached a live player unit.
		update_confirmed = false,

		-- Reused across every scan. The broadphase fills it in place and leaves
		-- stale entries past the returned count, so it is always walked as
		-- `for i = 1, hits` and never with ipairs or #. survey.lua clears it
		-- before each query as well, but the discipline is what actually
		-- guarantees this - the engine is not obliged to fill contiguously, and
		-- sim.lua scenario 24 recreates the hazard deliberately to prove it.
		scan_results = {},
		-- Reused 360-degree priority candidate buffer (v4.5.20).
		survey_candidates = {},

		survey_timer = 0,

		-- Line-of-sight results, kept briefly so a candidate rejected this scan is
		-- not re-cast on the next one.
		los_cache = {},
		los_cache_timer = 0,

		-- The same question asked from the Servo-Skull's position: can it see
		-- the enemy it has been ordered onto? Cleared on the same timer.
		companion_los_cache = {},

		-- Rays cast so far this scan, shared by the survey and the companion
		-- check so the two cannot between them exceed the per-scan budget.
		-- Reset once per scan by the update loop.
		raycasts_this_scan = 0,

		-- Why the last scan did not tag anything, and how long before the same
		-- reason may be logged again.
		trace_reason = nil,
		trace_timer = 0,
	}

	-- Deliberately leaves `paused` and `update_confirmed` alone: the pause toggle
	-- is the player's explicit choice and should survive a mission change, and the
	-- load-confirmation line is meant to be logged once per session.
	function state.reset()
		state.cooldown = 0
		state.scan_timer = 0
		state.pending_unit = nil
		state.pending_timer = 0
		state.my_tag_unit = nil
		state.my_tag_id = nil
		state.pending_template = nil
		state.pending_baseline_id = nil
        state.pending_baseline35,state.pending_system35=nil,nil
		state.cancel_pending_id5,state.cancel_pending_timer5=nil,0
		state.my_tag_is_auto = false
		state.manual_hold = false
		state.survey_timer = 0
		state.los_cache_timer = 0

		table.clear(state.los_cache)
		table.clear(state.survey_candidates)
		table.clear(state.companion_los_cache)
	end

	return state
end
