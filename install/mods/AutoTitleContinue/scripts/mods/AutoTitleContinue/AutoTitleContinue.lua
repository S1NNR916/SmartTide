-- AutoTitleContinue
-- Version: 1.0.0
-- Purpose: automatically continue past the Darktide title screen only.
-- It does NOT select a character and does NOT start the game from character selection.

local mod = get_mod("AutoTitleContinue")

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
