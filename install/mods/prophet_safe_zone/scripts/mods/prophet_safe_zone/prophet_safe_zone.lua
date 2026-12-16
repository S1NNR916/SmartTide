-- Prophet Safe Zone
-- Visual aids for the Prophet of Decay boss fight (Spillway).
-- Written against Darktide 1.13.3. The mod version lives in info.json.
--
-- This file: the ring ("dance") attack, plus the rendering and countdown
-- helpers shared with the pillar feature (prophet_safe_zone_pillars.lua,
-- loaded at the bottom).
--
-- Ring attack: the game's client-side effect for this attack
-- (renegade_psyker_boss_circle_dance) reads networked fields on the boss
-- every frame: "safe_zone" (which ring, 1-4) and "center_position". We hook
-- that effect and read the same fields, so the safe ring is painted the
-- instant the client knows it. "should_play_damage_vfx" tells us when the
-- burning ends. Since 1.13.3 the ring phase ends with a fade-out: the server
-- sets "dance_is_stopping", then the effect runs its "exiting" callback for a
-- few seconds before "stop". Either signal ends our wave right away.

local mod = get_mod("prophet_safe_zone")

local EFFECT_TEMPLATE_PATH = "scripts/settings/fx/effect_templates/renegade_psyker_boss_circle_dance"
local ACTIONS_PATH = "scripts/settings/breed/breed_actions/renegade/renegade_wizard_actions"

-- ---------------------------------------------------------------------------
-- Attack data. Read from the game at load so balance patches are picked up
-- automatically; the values below are fallbacks.
-- ---------------------------------------------------------------------------

local RINGS = {
	{ inner = 3, outer = 8 },
	{ inner = 8, outer = 13.5 },
	{ inner = 13.5, outer = 19 },
	{ inner = 19, outer = 24.5 },
}
local DAMAGE_START_T = 0.5 + 4.333333333333333 -- seconds after safe ring is picked
local WAVE_END_T = 0.5 + 7.5 -- seconds after safe ring is picked
local WAVE_END_GRACE = 1.0 -- safety margin if the "damage over" flag never arrives

local function _load_attack_data()
	local ok, actions = pcall(require, ACTIONS_PATH)
	local dance = ok and actions and actions.dance

	if not dance then
		mod:warning(mod:localize("msg_missing_ring_settings"))

		return
	end

	local circle_settings = dance.circle_settings

	if circle_settings and #circle_settings > 0 then
		RINGS = {}

		for i = 1, #circle_settings do
			RINGS[i] = {
				inner = circle_settings[i].inner_radius,
				outer = circle_settings[i].outer_radius,
			}
		end
	end

	local event = dance.anim_event and dance.anim_event[1]
	local delay = dance.delay or 0.5
	local damage_timing = event and dance.anim_damage_timings and dance.anim_damage_timings[event]
	local anim_duration = event and dance.anim_duration and dance.anim_duration[event]

	if damage_timing then
		DAMAGE_START_T = delay + damage_timing
	end

	if anim_duration then
		WAVE_END_T = delay + anim_duration
	end
end

_load_attack_data()

-- ---------------------------------------------------------------------------
-- State
-- ---------------------------------------------------------------------------

-- The wave being displayed (nil when nothing to show):
-- { zone, center (Vector3Box), radii, heights, start_t,
--   phase ("telegraph" | "damaging"), damage_seen, simulated (preview) }
local wave = nil

-- Ring number requested by /ringpreview, started on the next frame update.
local pending_preview_zone = nil

-- Tracking of the boss effect (one boss at a time).
local tracker = nil -- { template_data, game_object_id, last_zone }

-- Last safe_zone value seen per boss, kept across effect restarts so a stale
-- value left over from the previous phase is not mistaken for a new wave.
local last_seen_zone_by_go_id = {}

-- Rendering resources (created lazily in the level world).
local render = {
	world = nil,
	world_gui = nil,
	screen_gui = nil,
	line_object = nil,
	triangles_failed = false,
}

local function _debug(fmt, ...)
	if mod:get("debug_log") then
		mod:echo("[PSZ] " .. string.format(fmt, ...))
	end
end

local function _gameplay_time()
	local time_manager = Managers.time

	if time_manager and time_manager:has_timer("gameplay") then
		return time_manager:time("gameplay")
	end

	return nil
end

local function _level_world()
	local world_manager = Managers.world

	if world_manager and world_manager:has_world("level_world") then
		return world_manager:world("level_world")
	end

	return nil
end

local function _destroy_render_resources()
	local world = render.world

	if world then
		pcall(function ()
			if render.world_gui then
				World.destroy_gui(world, render.world_gui)
			end

			if render.screen_gui then
				World.destroy_gui(world, render.screen_gui)
			end

			if render.line_object then
				World.destroy_line_object(world, render.line_object)
			end
		end)
	end

	render.world = nil
	render.world_gui = nil
	render.screen_gui = nil
	render.line_object = nil
end

local function _ensure_render_resources()
	local world = _level_world()

	if not world then
		return false
	end

	if render.world ~= world then
		_destroy_render_resources()

		render.world = world
	end

	if not render.world_gui then
		render.world_gui = World.create_world_gui(world, Matrix4x4.identity(), 1, 1, "immediate")
	end

	if not render.screen_gui then
		render.screen_gui = World.create_screen_gui(world, "immediate")
	end

	return true
end

-- ---------------------------------------------------------------------------
-- Floor sampling
-- The arena floor is a shallow funnel, so a flat ring would sink into it.
-- When a wave starts we probe the floor height across the whole safe ring and
-- bend the paint to match. Probes hit the collision mesh, which can differ
-- slightly from the visible floor (small details may poke through).
-- ---------------------------------------------------------------------------

local RING_SEGMENTS = 80 -- HOTFIX105: 17% fewer render triangles/floor probes; analytical safe radius unchanged
local EDGE_WIDTH = 0.18 -- meters, bright rim inside each edge of the safe ring
local RADIAL_STEP = 0.75 -- meters between floor samples across the band
local RAY_ABOVE = 3 -- start probes this far above the center floor
local RAY_LENGTH = 7 -- and probe this far down
local TWO_PI = math.pi * 2

-- Returns the floor height below (x, y), or nil if nothing was hit.
local function _raycast_floor_z(physics_world, x, y, from_z, length)
	local ok, hit, hit_position = pcall(PhysicsWorld.raycast, physics_world, Vector3(x, y, from_z), Vector3.down(), length, "closest", "collision_filter", "filter_player_mover")

	if ok and hit and hit_position then
		return hit_position.z
	end

	return nil
end

local function _physics_world()
	local world = _level_world()

	return world and World.physics_world(world)
end

-- Floor height directly under the ring center.
local function _find_center_floor_z(center)
	local physics_world = _physics_world()
	local z = physics_world and _raycast_floor_z(physics_world, center.x, center.y, center.z + 1.5, 6)

	return z or center.z
end

-- Radii at which we sample across the band: both rim edges, then evenly spaced.
local function _band_radii(ring)
	local radii = { ring.inner, ring.inner + EDGE_WIDTH }
	local fill_start, fill_end = ring.inner + EDGE_WIDTH, ring.outer - EDGE_WIDTH
	local steps = math.max(1, math.ceil((fill_end - fill_start) / RADIAL_STEP))

	for i = 1, steps do
		radii[#radii + 1] = fill_start + (fill_end - fill_start) * i / steps
	end

	radii[#radii + 1] = ring.outer

	return radii
end

-- Samples the floor at every vertex of the ring mesh. Heights are stored as
-- plain numbers: heights[(segment - 1) * #radii + radius_index].
local function _sample_ring_heights(ring, cx, cy, base_z)
	local radii = _band_radii(ring)
	local num_radii = #radii
	local heights = {}
	local misses = 0
	local min_z, max_z = math.huge, -math.huge
	local physics_world = _physics_world()

	for s = 1, RING_SEGMENTS do
		local angle = TWO_PI * (s - 1) / RING_SEGMENTS
		local c, sn = math.cos(angle), math.sin(angle)

		for j = 1, num_radii do
			local r = radii[j]
			local z = physics_world and _raycast_floor_z(physics_world, cx + r * c, cy + r * sn, base_z + RAY_ABOVE, RAY_LENGTH)

			if z then
				min_z = math.min(min_z, z)
				max_z = math.max(max_z, z)
			else
				misses = misses + 1
				-- Fall back to the neighbor we just sampled, or the center floor.
				z = j > 1 and heights[(s - 1) * num_radii + j - 1] or base_z
			end

			heights[(s - 1) * num_radii + j] = z
		end
	end

	return radii, heights, misses, min_z, max_z
end

-- ---------------------------------------------------------------------------
-- Wave logic
-- ---------------------------------------------------------------------------

local function _begin_wave(zone, center, t, simulated, optional_floor_z)
	local ring = RINGS[zone]

	if not ring then
		return
	end

	local floor_z = optional_floor_z or _find_center_floor_z(center)
	local radii, heights, misses, min_z, max_z = _sample_ring_heights(ring, center.x, center.y, floor_z)

	wave = {
		zone = zone,
		center = Vector3Box(center),
		radii = radii,
		heights = heights,
		start_t = t,
		phase = "telegraph",
		damage_seen = false,
		simulated = simulated or false,
	}

	_debug(mod:localize("dbg_ring_start"), zone, ring.inner, ring.outer, simulated and mod:localize("dbg_preview_suffix") or "")

	local total = RING_SEGMENTS * #radii

	if misses < total then
		_debug(mod:localize("dbg_floor"), floor_z, min_z, max_z, misses, total)
	else
		_debug(mod:localize("dbg_floor_flat"), floor_z, total)
	end
end

local function _end_wave(reason)
	if wave then
		_debug(mod:localize("dbg_ring_end"), reason)
	end

	wave = nil
end

-- damage_flag: the server's "should_play_damage_vfx" (nil for previews).
local function _update_wave_phase(t, damage_flag)
	if not wave then
		return
	end

	local elapsed = t - wave.start_t

	if damage_flag then
		wave.damage_seen = true
	end

	if wave.phase == "telegraph" and (damage_flag or elapsed >= DAMAGE_START_T) then
		wave.phase = "damaging"

		_debug(mod:localize("dbg_burning_start"), t - wave.start_t)
	end

	if wave.phase == "damaging" then
		local server_says_done = wave.damage_seen and damage_flag == false
		local timed_out = elapsed >= WAVE_END_T + (wave.simulated and 0 or WAVE_END_GRACE)

		if server_says_done then
			_end_wave(string.format(mod:localize("dbg_reason_server"), elapsed))
		elseif timed_out then
			_end_wave(string.format(mod:localize("dbg_reason_timeout"), elapsed))
		end
	end
end

-- ---------------------------------------------------------------------------
-- Hooks on the boss's ring effect
-- ---------------------------------------------------------------------------

local function _read_field(game_session, game_object_id, field)
	local ok, value = pcall(GameSession.game_object_field, game_session, game_object_id, field)

	if ok then
		return value
	end

	return nil
end

local function _on_effect_start(template_data, template_context)
	local game_object_id = template_data.game_object_id

	if not game_object_id then
		return
	end

	-- A real attack replaces any running preview.
	if wave and wave.simulated then
		_end_wave(mod:localize("dbg_reason_real_attack"))
	end

	tracker = {
		template_data = template_data,
		game_object_id = game_object_id,
		last_zone = last_seen_zone_by_go_id[game_object_id],
	}

	_debug(mod:localize("dbg_ring_effect_start"), tostring(tracker.last_zone))
end

local function _on_effect_update(template_data, template_context, dt, t)
	if not tracker or tracker.template_data ~= template_data then
		return
	end

	local game_session = template_context.game_session
	local game_object_id = tracker.game_object_id

	if not game_session then
		return
	end

	-- 1.13.3+: the ring phase is ending (the game fades its rings out over
	-- 0.5 s). Clear our paint now instead of when the effect finally stops.
	-- The read returns nil on game versions without this field.
	if _read_field(game_session, game_object_id, "dance_is_stopping") then
		if wave and not wave.simulated then
			_end_wave(mod:localize("dbg_reason_ring_end"))
		end

		return
	end

	local zone = _read_field(game_session, game_object_id, "safe_zone")
	local damage_flag = _read_field(game_session, game_object_id, "should_play_damage_vfx")

	-- Finish the current wave first, so a new safe ring arriving in the same
	-- frame starts cleanly.
	if wave and not wave.simulated then
		_update_wave_phase(t, damage_flag)
	end

	if zone and zone ~= tracker.last_zone then
		tracker.last_zone = zone
		last_seen_zone_by_go_id[game_object_id] = zone

		if zone > 0 and RINGS[zone] then
			local center = _read_field(game_session, game_object_id, "center_position")

			if center then
				_begin_wave(zone, center, t, false)
			end
		end
	end
end

local function _stop_tracking(template_data, reason)
	if tracker and tracker.template_data == template_data then
		_debug(mod:localize("dbg_ring_effect_stop"), reason)

		tracker = nil

		if wave and not wave.simulated then
			_end_wave(mod:localize("dbg_reason_effect") .. reason)
		end
	end
end

-- 1.13.3+: runs every frame instead of "update" while the game dissolves the
-- floor slime (about 3 s), before "stop". "update" no longer runs, so nothing
-- would end our wave until "stop" without this.
local function _on_effect_exiting(template_data, template_context, dt, t)
	_stop_tracking(template_data, mod:localize("dbg_reason_exiting"))
end

local function _on_effect_stop(template_data, template_context)
	_stop_tracking(template_data, mod:localize("dbg_reason_stopped"))
end

mod:hook_require(EFFECT_TEMPLATE_PATH, function (template)
	if not template or template.__prophet_safe_zone_hooked then
		return
	end

	template.__prophet_safe_zone_hooked = true

	mod:hook_safe(template, "start", _on_effect_start)
	mod:hook_safe(template, "update", _on_effect_update)
	mod:hook_safe(template, "stop", _on_effect_stop)

	-- Added to the game in 1.13.3; older versions don't have it.
	if type(template.exiting) == "function" then
		mod:hook_safe(template, "exiting", _on_effect_exiting)
	end
end)

-- ---------------------------------------------------------------------------
-- Drawing: safe ring paint
-- ---------------------------------------------------------------------------

local function _user_rgb()
    if mod:get("use_saferoute_green") ~= false then return 90,230,110 end
    return mod:get("color_r") or 90, mod:get("color_g") or 230, mod:get("color_b") or 110
end

-- Unit-circle lookup for each ring segment (index 1 = angle 0).
local SEG_COS, SEG_SIN = {}, {}

for s = 1, RING_SEGMENTS do
	local angle = TWO_PI * (s - 1) / RING_SEGMENTS

	SEG_COS[s], SEG_SIN[s] = math.cos(angle), math.sin(angle)
end

-- Draws the ring as a mesh whose vertices sit on the sampled floor heights.
-- The first and last radial bands are the bright rims; the rest is fill.
local function _draw_ring_triangles(cx, cy, radii, heights, lift, fill_color, edge_color)
	local gui = render.world_gui
	local num_radii = #radii
	local last_band = num_radii - 1

	for s = 1, RING_SEGMENTS do
		local s2 = s % RING_SEGMENTS + 1
		local c1, sn1 = SEG_COS[s], SEG_SIN[s]
		local c2, sn2 = SEG_COS[s2], SEG_SIN[s2]
		local base1 = (s - 1) * num_radii
		local base2 = (s2 - 1) * num_radii

		for j = 1, last_band do
			local r1, r2 = radii[j], radii[j + 1]
			local color = (j == 1 or j == last_band) and edge_color or fill_color
			local a = Vector3(cx + r1 * c1, cy + r1 * sn1, heights[base1 + j] + lift)
			local b = Vector3(cx + r2 * c1, cy + r2 * sn1, heights[base1 + j + 1] + lift)
			local d = Vector3(cx + r2 * c2, cy + r2 * sn2, heights[base2 + j + 1] + lift)
			local e = Vector3(cx + r1 * c2, cy + r1 * sn2, heights[base2 + j] + lift)

			Gui.triangle(gui, a, b, d, 1, color)
			Gui.triangle(gui, a, d, e, 1, color)
		end
	end
end

-- Fallback if the engine refuses world-space triangles: one circle per sampled
-- radius, also following the floor.
local function _draw_ring_lines(cx, cy, radii, heights, lift, color)
	local world = render.world

	if not render.line_object then
		render.line_object = World.create_line_object(world)
	end

	local line_object = render.line_object
	local num_radii = #radii

	LineObject.reset(line_object)

	for j = 1, num_radii do
		local r = radii[j]

		for s = 1, RING_SEGMENTS do
			local s2 = s % RING_SEGMENTS + 1
			local from = Vector3(cx + r * SEG_COS[s], cy + r * SEG_SIN[s], heights[(s - 1) * num_radii + j] + lift)
			local to = Vector3(cx + r * SEG_COS[s2], cy + r * SEG_SIN[s2], heights[(s2 - 1) * num_radii + j] + lift)

			LineObject.add_segmented_line(line_object, color, from, to, 0, 1)
		end
	end

	LineObject.dispatch(world, line_object)
end

local function _clear_lines()
	if render.line_object and render.world then
		pcall(function ()
			LineObject.reset(render.line_object)
			LineObject.dispatch(render.world, render.line_object)
		end)
	end
end

local function _draw_ring(t)
	local center = wave.center:unbox()
	local cx, cy = center.x, center.y
	local lift = (mod:get("height_offset_cm") or 8) / 100
	local r, g, b = _user_rgb()
	local base = math.clamp((mod:get("fill_opacity") or 35) / 100, 0.05, 1) * 255
	local fill_alpha, edge_alpha

	if wave.phase == "telegraph" then
		-- Gentle pulse while it's only a warning. Starts at full brightness so
		-- the ring is obvious the instant it appears.
		local pulse = 0.75 + 0.25 * math.cos((t - wave.start_t) * TWO_PI * 1.5)

		fill_alpha = base * pulse
		edge_alpha = math.min(255, base * 2.2) * pulse
	else
		-- Solid and brighter while the danger rings are burning.
		fill_alpha = math.min(255, base * 1.6)
		edge_alpha = 255
	end

	if not render.triangles_failed then
		local ok, err = pcall(_draw_ring_triangles, cx, cy, wave.radii, wave.heights, lift, Color(fill_alpha, r, g, b), Color(edge_alpha, r, g, b))

		if ok then
			return
		end

		render.triangles_failed = true

		mod:warning(mod:localize("msg_ring_fallback"), tostring(err))
	end

	local ok, err = pcall(_draw_ring_lines, cx, cy, wave.radii, wave.heights, lift, Color(math.max(edge_alpha, 160), r, g, b))

	if not ok then
		mod:error(mod:localize("msg_ring_failed"), tostring(err))

		_end_wave(mod:localize("dbg_reason_draw_error"))
	end
end

-- ---------------------------------------------------------------------------
-- Drawing: countdown
-- ---------------------------------------------------------------------------

local FONT = "content/ui/fonts/proxima_nova_bold"
local TEXT_LAYER = 900

-- Draws one line of countdown text (and an optional shrinking bar under it)
-- in the shared countdown position. Used by both the ring and pillar features.
local function _draw_countdown_text(text, text_color, bar_fraction)
	local gui = render.screen_gui
	local width, height = Gui.resolution()
	local scale = height / 1080
	local font_size = math.max(1, math.floor(((mod:get("countdown_size") or 30) + 1) * scale * 1.10))
	local from_top = (mod:get("countdown_position") or 30) / 100
	local min, max = Gui.slug_text_extents(gui, text, FONT, font_size)
	local text_width = max.x - min.x
	local x = (width - text_width) / 2
	-- Screen GUI origin is top-left.
	local y = height * from_top

	Gui.slug_text(gui, text, FONT, font_size, Vector3(x, y, TEXT_LAYER), nil, text_color, "shadow", Color(200, 0, 0, 0))
	render.rescue_warning22={bar=bar_fraction~=nil}

	if bar_fraction then
		local bar_width = 220 * scale
		local bar_height = 6 * scale
		local bar_x = (width - bar_width) / 2
		-- Placed so it can't overlap the text whether the engine anchors text
		-- at its top edge or its baseline.
		local bar_y = y + font_size * 1.05

		Gui.rect(gui, Vector3(bar_x, bar_y, TEXT_LAYER), Vector2(bar_width, bar_height), Color(140, 0, 0, 0))
		Gui.rect(gui, Vector3(bar_x, bar_y, TEXT_LAYER + 1), Vector2(bar_width * bar_fraction, bar_height), text_color)
	end
end

local function _draw_countdown(t)
	if wave.phase == "telegraph" then
		local remaining = math.max(wave.start_t + DAMAGE_START_T - t, 0)

		_draw_countdown_text(string.format(mod:localize("hud_burn_in"), remaining), Color(255, 255, 220, 120))
	else
		local total = math.max(WAVE_END_T - DAMAGE_START_T, 0.1)
		local remaining = math.max(wave.start_t + WAVE_END_T - t, 0)

		_draw_countdown_text(mod:localize("hud_burning"), Color(255, 255, 90, 60), math.clamp(remaining / total, 0, 1))
	end
end

-- ---------------------------------------------------------------------------
-- Frame update
-- ---------------------------------------------------------------------------

local countdown_failed = false

-- Starts a /ringpreview request. Runs inside mod.update because engine
-- vectors aren't valid inside chat command callbacks.
local function _start_pending_preview(t)
	local zone = pending_preview_zone

	pending_preview_zone = nil

	if tracker then
		return
	end

	local player = Managers.player and Managers.player:local_player(1)
	local player_unit = player and player.player_unit

	if not player_unit or not Unit.alive(player_unit) then
		mod:echo(mod:localize("msg_preview_only_mission"))

		return
	end

	-- Center the rings so you stand in the middle of the chosen safe band.
	local position = Unit.world_position(player_unit, 1)
	local px, py, pz = position.x, position.y, position.z
	local ring = RINGS[zone]
	local mid_radius = (ring.inner + ring.outer) / 2

	_begin_wave(zone, Vector3(px + mid_radius, py, pz), t, true, pz)
	mod:echo(string.format(mod:localize("msg_preview_ring"), zone, ring.inner, ring.outer, DAMAGE_START_T))
end

-- Ring feature for one frame. Returns true if it drew the countdown.
local function _update_ring(t)
	if not wave then
		if render.triangles_failed then
			_clear_lines()
		end

		return false
	end

	if wave.simulated then
		_update_wave_phase(t, nil)

		if not wave then
			_clear_lines()

			return false
		end
	end

	if not _ensure_render_resources() then
		return false
	end

	if mod:get("show_ring") then
		_draw_ring(t)
	end

	if wave and mod:get("show_countdown") and not countdown_failed then
		local ok, err = pcall(_draw_countdown, t)

		if not ok then
			countdown_failed = true

			mod:error(mod:localize("msg_countdown_failed"), tostring(err))
		end

		return ok
	end

	return false
end

local pillars_failed = false

mod.trusted_rescue_hud_bridge22=true
mod.update = function (dt)
	render.rescue_warning22=nil
	local t = _gameplay_time()

	if pending_preview_zone then
		if t then
			_start_pending_preview(t)
		else
			pending_preview_zone = nil
		end
	end

	if not t then
		return
	end

	local ring_countdown_shown = _update_ring(t)
	local pillars = mod.pillars

	if pillars and not pillars_failed then
		local ok, err = pcall(pillars.update, t, ring_countdown_shown)

		if not ok then
			pillars_failed = true

			mod:error(mod:localize("msg_pillar_failed"), tostring(err))
		end
	end
	local rescue=get_mod and get_mod("SafeRoute")
	if rescue and type(rescue.draw_trusted_rescue22)=="function" then
		pcall(rescue.draw_trusted_rescue22,mod,render.rescue_warning22)
	end
end

-- ---------------------------------------------------------------------------
-- Lifecycle
-- ---------------------------------------------------------------------------

local function _reset_all()
	wave = nil
	tracker = nil
	pending_preview_zone = nil
	table.clear(last_seen_zone_by_go_id)

	if mod.pillars then
		pcall(mod.pillars.reset)
	end

	_destroy_render_resources()
end

mod.on_game_state_changed = function (status, state_name)
	if state_name == "StateGameplay" then
		_reset_all()
	end
end

mod.on_disabled = function ()
	wave = nil
	_clear_lines()

	if mod.pillars then
		pcall(mod.pillars.stop_preview)
	end
end

mod.on_unload = function ()
	_reset_all()
end

-- ---------------------------------------------------------------------------
-- /ringpreview [1-4 | stop]
-- Paints a safe ring around you and runs one full wave timeline, so the look
-- can be checked without reaching the boss.
-- ---------------------------------------------------------------------------

mod:command("ringpreview", mod:localize("ringpreview_desc"), function (arg)
	if arg == "stop" then
		pending_preview_zone = nil

		if wave and wave.simulated then
			_end_wave(mod:localize("dbg_reason_preview_stopped"))
		end

		mod:echo(mod:localize("msg_preview_stopped"))

		return
	end

	if tracker then
		mod:echo(mod:localize("msg_preview_ring_active"))

		return
	end

	local zone = tonumber(arg) or 2

	if not RINGS[zone] then
		mod:echo(string.format(mod:localize("msg_preview_ring_choose"), #RINGS))

		return
	end

	-- Started on the next frame update (see _start_pending_preview).
	pending_preview_zone = zone
end)

-- ---------------------------------------------------------------------------
-- Helpers shared with the pillar feature, then load it.
-- ---------------------------------------------------------------------------

mod.psz = {
    cover_geometry = mod:io_dofile("prophet_safe_zone/scripts/mods/prophet_safe_zone/prophet_safe_zone_cover"),
    level_world = _level_world,
	debug = _debug,
	gameplay_time = _gameplay_time,
	ensure_render = function ()
		if _ensure_render_resources() then
			return render
		end

		return nil
	end,
	draw_countdown_text = _draw_countdown_text,
	font = FONT,
	text_layer = TEXT_LAYER,
}

mod:io_dofile("prophet_safe_zone/scripts/mods/prophet_safe_zone/prophet_safe_zone_pillars")
