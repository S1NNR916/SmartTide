local mod = get_mod("havoc_headcount")

mod.version = "1.0.0"

-- Deny sound for the blocked press; a missing module just mutes the guard
local sounds_ok, UISoundEvents = pcall(require, "scripts/settings/ui/ui_sound_events")

-- ############################################################################
-- Settings snapshot (mod:get clones tables, so cache and rebuild on change)
-- ############################################################################

local settings_cache = nil

local function get_settings()
	if not settings_cache then
		settings_cache = {
			min_players = mod:get("min_players") or 4,
			host_guard = mod:get("host_guard") ~= false,
			member_auto_decline = mod:get("member_auto_decline") == true,
		}
	end

	return settings_cache
end

mod.on_setting_changed = function()
	settings_cache = nil
end

-- HOTFIX50: user requested auto-decline disabled on existing installations too.
-- Run only once. Subsequent manual changes in Mod Options remain respected.
mod.on_all_mods_loaded = function()
    local migration = mod:persistent_table("hf50_havoc_settings_migration")
    if type(migration) == "table" and migration.auto_decline_disabled ~= true then
        mod:set("member_auto_decline", false)
        migration.auto_decline_disabled = true
        settings_cache = nil
    end
end

-- ############################################################################
-- Party size
-- ############################################################################

-- 1 + other members == #all_members() (party_immaterium_manager.lua), without
-- touching the manager's shared scratch table. nil when the manager is not up,
-- which disables both guards rather than false-blocking.
local function party_member_count()
	local ok, count = pcall(function()
		return 1 + Managers.party_immaterium:num_other_members()
	end)

	return ok and count or nil
end

-- ############################################################################
-- Host guard: confirm short-handed play presses on the Havoc terminal
-- ############################################################################

-- Pre-hook so the press can be swallowed. The vanilla button gate only enforces
-- the backend min_participants (below a full party), so a player leaving right
-- before the press otherwise starts the mission with no warning
-- (havoc_play_view.lua _cb_on_mission_start / _update_can_play).
mod:hook(CLASS.HavocPlayView, "_cb_on_mission_start", function(func, self)
	local settings = get_settings()

	if not mod:is_enabled() or not settings.host_guard then
		return func(self)
	end

	-- vanilla swallows the press on these; don't pop a confirm on a dead button
	if not self.can_start_mission or self._widgets_by_name.play_button.content.hotspot.disabled then
		return func(self)
	end

	-- resuming an already-running mission is never guarded - that attempt was
	-- spent at the original start (havoc_play_view.lua resolves
	-- ongoing_mission_id instead of activating a new mission)
	local havoc_order = self._parent and self._parent.havoc_order

	if havoc_order and havoc_order.ongoing_mission_id then
		return func(self)
	end

	local count = party_member_count()

	if not count or count >= settings.min_players then
		return func(self)
	end

	if sounds_ok then
		self:_play_sound(UISoundEvents.havoc_terminal_deny_mission)
	end

	Managers.event:trigger("event_show_ui_popup", {
		type = "warning",
		title_text_unlocalized = mod:localize("confirm_title"),
		description_text_unlocalized = mod:localize("confirm_desc", count, settings.min_players),
		options = {
			{
				text = mod:localize("confirm_start_anyway"),
				no_localization = true,
				template_type = "terminal_button_small",
				close_on_pressed = true,
				callback = function()
					if not self._destroyed then
						func(self)
					end
				end,
			},
			{
				text = mod:localize("confirm_cancel"),
				no_localization = true,
				template_type = "terminal_button_small",
				close_on_pressed = true,
				hotkey = "back",
				callback = function() end,
			},
		},
	})
end)

-- ############################################################################
-- Member guard: auto-decline short-handed Havoc start votes
-- ############################################################################

local function try_auto_decline(self)
	local settings = get_settings()

	if not mod:is_enabled() or not settings.member_auto_decline then
		return
	end

	-- _has_voted is vanilla's own re-vote guard; the extra flag stops repeat
	-- casts/notifications if a cast fails and the view lingers while closing
	if self._has_voted or self._hh_auto_declined then
		return
	end

	-- havoc only: normal missions backfill through matchmaking, havoc does not
	-- (quickplay votes carry no mission_data and are skipped here too)
	local mission_data = self._mission_data

	if not mission_data or mission_data.category ~= "havoc" then
		return
	end

	local count = party_member_count()

	if not count or count >= settings.min_players then
		return
	end

	self._hh_auto_declined = true

	self:cb_on_decline_mission_pressed()

	Managers.event:trigger("event_add_notification_message", "alert", {
		text = mod:localize("auto_decline_notification", count, settings.min_players),
	})
end

-- on_enter catches votes that arrive with the party already short; the update
-- re-check catches a member leaving while the prompt is open and unanswered
mod:hook_safe(CLASS.MissionVotingView, "on_enter", try_auto_decline)
mod:hook_safe(CLASS.MissionVotingView, "update", try_auto_decline)
