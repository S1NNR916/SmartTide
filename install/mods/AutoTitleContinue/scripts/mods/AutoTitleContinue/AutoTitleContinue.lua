-- AutoTitleContinue
-- Version: 1.0.0
-- Purpose: automatically continue past the Darktide title screen only.
-- It does NOT select a character and does NOT start the game from character selection.

local mod = get_mod("AutoTitleContinue")
local title_event = "event_state_title_continue"
local splash_event = "event_state_splash_continue"

-- B18 runtime fix: a previous StateSplash may leave its exact continue
-- registration behind during the mod-loader startup transition. Clean it
-- only once StateTitle actually updates, never while splash is active.
local function cleanup_previous_splash(title)
    if title._autotitlecontinue_splash_cleanup_checked then return end
    local manager = Managers and Managers.event
    local ui = Managers and Managers.ui
    if not manager or type(manager.unregister) ~= "function"
        or type(manager._events) ~= "table" or not ui
        or type(ui.view_active) ~= "function" or ui:view_active("splash_view") then return end
    local context = rawget(title, "_creation_context")
    local splash_class = CLASS and rawget(CLASS, "StateSplash")
    if type(splash_class) ~= "table" then return end
    local registered = manager._events[splash_event]
    if type(registered) == "table" then
        local stale = {}
        for owner, callback_name in pairs(registered) do
            if type(owner) == "table" and callback_name == "_continue_cb" then
                local deleted = rawget(owner, "__deleted") == true
                    and rawget(owner, "__class_name") == "StateSplash"
                -- Native StateSplash returns its next state only after
                -- _continue. StateTitle is already updating and the splash
                -- view is gone, so the matching predecessor is retired.
                local previous = getmetatable(owner) == splash_class and rawget(owner, "_continue") == true
                    and rawget(owner, "_next_state") == getmetatable(title)
                    and context ~= nil and rawget(owner, "_creation_context") == context
                if deleted or previous then stale[#stale + 1] = owner end
            end
        end
        for i = 1, #stale do manager:unregister(stale[i], splash_event) end
        if #stale > 0 then
            mod:info("AUTOTITLE_RUNTIMEFIX1 stale_splash_callbacks_removed=%d", #stale)
        end
    end
    title._autotitlecontinue_splash_cleanup_checked = true
end

mod:hook_safe("StateTitle", "update", cleanup_previous_splash)


local function ready(view, input_service)
    local native_mod_manager=Managers and Managers.mod
    local framework=get_mod("DMF")
    if not native_mod_manager or native_mod_manager._state~="done"
        or not framework or framework.all_mods_were_loaded~=true then return false end
    if view.__deleted or view.closing_view or view._continue_input_name ~= "title_screen_start"
        or not view._world_spawner or type(view._continue) ~= "function" then return false end
    if not input_service or input_service:is_null_service() then return false end
    if Window and type(Window.has_focus) == "function" and not Window.has_focus() then return false end

    local ui = Managers and Managers.ui
    if not ui or not ui:view_active("title_view") or ui:is_view_closing("title_view")
        or ui:view_instance("title_view") ~= view then return false end
    local parent = view._parent
    local title_class = CLASS and rawget(CLASS, "StateTitle")
    if not parent or parent.__deleted or not title_class or getmetatable(parent) ~= title_class
        or parent:state() ~= "idle" then return false end

    local events = Managers.event and Managers.event._events
    local registrations = events and events[title_event]
    local text = view._widgets_by_name and view._widgets_by_name.title_text
    return registrations and registrations[parent] == "_continue_cb"
        and text and text.content ~= nil
end

mod:hook_require("scripts/ui/views/title_view/title_view", function(TitleView)
    mod:hook_safe(TitleView, "on_enter", function(view)
        view._autotitlecontinue_attempted = nil
    end)

    -- Native authentication can reset the same view to idle. Leave retry to
    -- the player until a new title entry.
    mod:hook_safe(TitleView, "event_state_title_reset", function(view)
        view._autotitlecontinue_attempted = true
    end)

    -- Inspect the live view after vanilla update. The on_enter hook may have
    -- arrived after native initialization, and focus may temporarily be lost.
    mod:hook_safe(TitleView, "update", function(view, _, _, input_service)
        if view._continue_triggered then view._autotitlecontinue_attempted = true end
        if view._autotitlecontinue_attempted or not ready(view, input_service) then return end
        view._autotitlecontinue_attempted = true
        mod:info("AUTOTITLE continuation_requested=true")
        view:_continue(true)
    end)
end)
