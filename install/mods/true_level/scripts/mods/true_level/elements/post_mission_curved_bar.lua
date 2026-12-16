-- Post-mission Curved Total presentation. Uses raw server-provided character
-- progression from the existing session report; never edits XP or backend state.
return function(mod, ref)
    local curved_xp = mod:io_dofile("true_level/scripts/mods/true_level/curved_xp")
    if type(curved_xp) ~= "table" or type(curved_xp.level_from_xp) ~= "function" then
        return
    end

    local function finite_nonnegative_number(value)
        local n = tonumber(value)
        if type(n) ~= "number" or n ~= n or n < 0 or n == math.huge then
            return nil
        end
        return n
    end

    local function local_character_identity(view)
        local player = nil
        if view and type(view._player) == "function" then
            local ok, resolved = pcall(view._player, view)
            if ok then
                player = resolved
            end
        end
        if not player then
            local manager = Managers and Managers.player
            local connection=Managers and Managers.connection
            if manager and not manager.__deleted and type(manager._num_players)=="number" and manager._num_players>0
                and connection and not connection.__deleted and type(connection.is_initialized)=="function"
                and connection:is_initialized() and type(manager.local_player_safe)=="function" then
                local ok, resolved = pcall(manager.local_player_safe, manager, 1)
                if ok then
                    player = resolved
                end
            end
        end
        if not player or player.__deleted or player.remote then
            return nil, nil
        end
        local character_id = nil
        if type(player.character_id) == "function" then
            local ok, value = pcall(player.character_id, player)
            if ok then
                character_id = value
            end
        end
        if not character_id and type(player.profile) == "function" then
            local ok, profile = pcall(player.profile, player)
            if ok and profile then
                character_id = profile.character_id
            end
        end
        local account_id = nil
        if type(player.account_id) == "function" then
            local ok, value = pcall(player.account_id, player)
            if ok then
                account_id = value
            end
        end
        return character_id, account_id
    end

    local function raw_xp_for_local_character(view, report)
        -- EndPlayerView receives report.character, not the parent report.
        -- The parent (with .eor) is held by Managers.progression.
        local complete_report = report
        if not complete_report or not complete_report.eor then
            local progression_manager = Managers and Managers.progression
            if progression_manager and type(progression_manager.session_report) == "function" then
                local ok, resolved = pcall(progression_manager.session_report, progression_manager)
                if ok then
                    complete_report = resolved
                end
            end
        end
        local eor = complete_report and complete_report.eor
        local participants = eor and eor.team and eor.team.participants
        if type(participants) ~= "table" then
            return nil, nil
        end
        local character_id, account_id = local_character_identity(view)
        if not character_id and not account_id then
            return nil, nil
        end

        for i = 1, #participants do
            local participant = participants[i]
            if type(participant) == "table" then
                local character_match = character_id and participant.characterId == character_id
                local account_match = account_id and participant.accountId == account_id
                -- Never borrow XP from a different account/character.
                if character_match or account_match then
                    local progression = participant.progression
                    if type(progression) == "table" then
                        for j = 1, #progression do
                            local stats = progression[j]
                            if type(stats) == "table" and stats.type == "character"
                                and (not character_id or stats.id == character_id or character_match) then
                                local starting_xp = finite_nonnegative_number(stats.startXp)
                                local ending_xp = finite_nonnegative_number(stats.currentXp)
                                if starting_xp and ending_xp and ending_xp >= starting_xp then
                                    return starting_xp, ending_xp
                                end
                            end
                        end
                    end
                end
            end
        end
        return nil, nil
    end

    local function update_visuals(view, earned_xp)
        if not mod.is_enabled_feature(ref) then
            return
        end
        local report = view and view._session_report
        local settings = report and report.experience_settings
        local thresholds = settings and settings.experience_table
        local cap = finite_nonnegative_number(settings and settings.max_level)
        local gain = finite_nonnegative_number(earned_xp)
        local widgets = view and view._widgets_by_name
        if not cap or type(thresholds) ~= "table" or not gain or not widgets then
            return
        end
        cap = math.floor(cap)
        if cap < 2 or cap > 100 then
            return
        end
        local cap_xp = finite_nonnegative_number(thresholds[cap])
        local prior_xp = finite_nonnegative_number(thresholds[cap - 1])
        if not cap_xp or not prior_xp or cap_xp <= prior_xp then
            return
        end

        -- ProgressionManager._cap_xp modifies report.starting_experience, but
        -- the raw eor.team.participants[].progression[] retains startXp/currentXp.
        local start_xp, end_xp = raw_xp_for_local_character(view, report)
        if not start_xp then
            if view and not view._curved_eor_raw_missing_logged then
                view._curved_eor_raw_missing_logged = true
                mod:warning("TrueLevel EOR: raw character XP absent; preserving vanilla XP display")
            end
            return
        end
        if start_xp < cap_xp then
            return
        end
        local actual_award = end_xp - start_xp
        local animated_gain = math.min(gain, actual_award)
        local xp_over_cap = math.max(0, math.floor(start_xp + animated_gain - cap_xp))
        local level, progress_xp, next_cost = curved_xp.level_from_xp(xp_over_cap, cap, cap_xp - prior_xp)
        if not level or not next_cost or next_cost <= 0 then
            return
        end
        local current = widgets.current_level_text
        local next_one = widgets.next_level_text
        local progress_text = widgets.character_progress_text
        local bar = widgets.progress_bar
        local gain_widget = widgets.experience_gain
        if not current or not current.content or not next_one or not next_one.content
            or not progress_text or not progress_text.content or not bar or not bar.content then
            return
        end
        local progress = math.max(0, math.min(1, progress_xp / next_cost))
        current.content.text = tostring(level)
        next_one.content.text = tostring(level + 1)
        if type(Localize) == "function" then
            local ok, translated = pcall(Localize, "loc_eor_xp_bar_progression_text", true,
                {experience = progress_xp, experience_for_next_level = next_cost})
            if ok and type(translated) == "string" then
                progress_text.content.text = translated
            else
                progress_text.content.text = string.format("%d / %d XP", progress_xp, next_cost)
            end
        else
            progress_text.content.text = string.format("%d / %d XP", progress_xp, next_cost)
        end
        bar.content.progress = progress
        if gain_widget and gain_widget.content then
            gain_widget.content.progress = progress
        end
        view._curved_eor_level33 = level
        view._curved_eor_progress33 = progress
    end

    mod:hook_safe(CLASS.EndPlayerView, "_update_experience_bar", function(self, new_experience)
        local ok, err = pcall(update_visuals, self, new_experience)
        if not ok and not self._curved_eor_error33 then
            self._curved_eor_error33 = true
            mod:warning("TrueLevel EOR Curved Total skipped: %s", tostring(err))
        end
    end)
end
