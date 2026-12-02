-- AutoTitleContinue
-- Version: 1.0.0
-- Purpose: automatically continue past the Darktide title screen only.
-- It does NOT select a character and does NOT start the game from character selection.

local mod = get_mod("AutoTitleContinue")

-- B18 runtime fix: a previous StateSplash may leave its exact continue
-- registration behind during the mod-loader startup transition. Clean it
-- only once StateTitle actually updates, never while splash is active.
local function cleanup_previous_splash(title)
    if title._autotitlecontinue_splash_cleanup_checked then return end
    local manager = Managers and Managers.event
    if not manager or type(manager.unregister) ~= "function"
        or type(manager._events) ~= "table" then return end
    local context = rawget(title, "_creation_context")
    local splash_class = CLASS and rawget(CLASS, "StateSplash")
    if type(splash_class) ~= "table" then return end
    local event_name = "event_state_splash_continue"
    local registered = manager._events[event_name]
    if type(registered) == "table" then
        local stale = {}
        for owner, callback_name in pairs(registered) do
            if type(owner) == "table" and callback_name == "_continue_cb" then
                local deleted = rawget(owner, "__deleted") == true
                    and rawget(owner, "__class_name") == "StateSplash"
                local previous = getmetatable(owner) == splash_class
                    and context ~= nil and rawget(owner, "_creation_context") == context
                if deleted or previous then stale[#stale + 1] = owner end
            end
        end
        for i = 1, #stale do manager:unregister(stale[i], event_name) end
        if #stale > 0 then
            mod:info("AUTOTITLE_RUNTIMEFIX1 stale_splash_callbacks_removed=%d", #stale)
        end
    end
    title._autotitlecontinue_splash_cleanup_checked = true
end

mod:hook_safe("StateTitle", "update", cleanup_previous_splash)


-- Arm the automatic continue after TitleView has fully entered.
-- We intentionally do not call _continue() directly from on_enter.
-- StateTitle opens TitleView and registers event_state_title_continue during the same
-- startup flow; executing on the first TitleView update avoids depending on exact
-- event-registration timing.
mod:hook_require("scripts/ui/views/title_view/title_view", function(TitleView)
mod:hook_safe(TitleView, "on_enter", function(self)
    if self._continue_triggered then
        return
    end

    self._autotitlecontinue_pending = true
end)

-- This hook runs after TitleView's normal update for the frame.
-- It performs the same internal transition as pressing the title-screen continue key,
-- but without synthesizing keyboard input.  Passing true suppresses the click sound.
mod:hook_safe(TitleView, "update", function(self)
    if not self._autotitlecontinue_pending then
        return
    end

    self._autotitlecontinue_pending = false

    if not self._continue_triggered and type(self._continue) == "function" then
        self:_continue(true)
    end
end)
end)
