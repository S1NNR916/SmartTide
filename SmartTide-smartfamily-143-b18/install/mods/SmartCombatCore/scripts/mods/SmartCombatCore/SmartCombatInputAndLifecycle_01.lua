-- Smart Family v4.7.10.47; original part 21, subpart 1 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    HARD_INPUT_NAMES = {
        "grenade_ability_pressed", "combat_ability_pressed", "pocketable_ability_pressed",
        "interact", "weapon_reload_pressed",
    }

    function _is_hard_user_override(cache, lookup, index)
        local wield_inputs = PlayerCharacterConstants.wield_inputs or {}
        for i = 1, #wield_inputs do
            local item = wield_inputs[i]
            local name = item and item.input
            if name and _cache_get(cache, lookup, name, index) then return true, name end
        end
        for i = 1, #HARD_INPUT_NAMES do
            local name = HARD_INPUT_NAMES[i]
            if _cache_get(cache, lookup, name, index) then
                -- SmartPet's own synthetic grenade edge during an already active skill is not a user
                -- override. The load order normally means we see physical state first, but this
                -- extra check keeps the handshake correct if hook ordering changes.
                if name == "grenade_ability_pressed" and _skill_active_from_smartpet() then
                    -- synthetic/owned skill: do not classify
                else
                    return true, name
                end
            end
        end
        return false
    end

    function _advance_intent_epoch(reason)
        mod._intent_epoch = (mod._intent_epoch or 0) + 1
        if mod.smartmelee_cancel_contracts_next6 then mod.smartmelee_cancel_contracts_next6() end
        mod._sms_native_block_witness146=nil -- physical intent invalidates selected guard witness
        mod._sms_rear_counter14616=nil
        mod._sms_native_block_plan146=nil -- and any unselected forecast
        mod._smart_melee_normal_pending146=nil
        mod._pending_push=nil
        mod._smart_melee_force_normal_attack=false
        mod._smart_melee_force_normal_template=nil
        mod._smart_melee_plan_cache_key=nil
        mod._smart_melee_plan_next_t=0
        -- Manual intent invalidates an uncommitted defensive parry as well as
        -- offensive special/charge intents. Never replay it after takeover.
        mod._parry_request=false
        mod._parry_target146=nil
        mod._parry_template146=nil
        mod._parry_source146=nil
        mod._smart_melee_last_intent=nil
        mod._smart_melee_pending_intents_next14=nil
        mod._smart_melee_pending_max_next14=0
        if mod.smart_learning and mod.smart_learning.cancel_pending146 then mod.smart_learning.cancel_pending146() end
        local effective146=mod._smart_effectiveness
        if effective146 and effective146.telemetry then effective146.telemetry.reset() end
        local services146=mod.smart_runtime_services
        if services146 and services146.outcomes then services146.outcomes:reset() end
        if mod._sms and mod._sms.cancel_special_post135 then mod._sms.cancel_special_post135("context-reset",false)
        else mod._smart_melee_special_post=nil end
        mod._smart_melee_direct_pending146=nil
        mod._smart_melee_shock_pending137=nil
        mod._smart_melee_release_receipt46=nil
        mod._smart_melee_unresolved_windup146=nil
        mod._smart_melee_charge_lock=nil
        mod._smart_melee_special_hold_until=0
        mod._smart_melee_special_hold_action=nil
        if mod._smart_action_lifecycle then mod._smart_action_lifecycle:reset() end
        if _opt("debug", false) and reason then _dbg("intent epoch %d: %s", mod._intent_epoch, tostring(reason)) end
        return mod._intent_epoch
    end

    function _capture_push_intent(ctx, ws, now, benefits)
        local _, _, rot = _camera(ctx)
        local pending = {
            created_t = now,
            expires_t = now + math.min(0.35, (_opt("deferred_push_ttl", 0.32) or 0.32)),
            slot = ws.slot,
            template = ws.template,
            camera_rotation = rot and QuaternionBox(rot),
            consumed = false,
            epoch = mod._intent_epoch or 0,
            benefits = setmetatable({}, { __mode = "k" }),
        }
        -- Keep only benefits that were PROVEN at the original physical RMB+LMB edge. Merely
        -- standing in the push cone is not enough to replay a delayed input later.
        for unit in pairs(benefits or {}) do
            local rec=mod._threat_cache and mod._threat_cache[unit]
            if rec and rec.action and (rec.action_start_t or rec.started_t or rec._v47_attack_episode) then
                pending.benefits[unit]={action=rec.action,start=rec.action_start_t or rec.started_t,
                    episode=rec._v47_attack_episode}
            end
        end
        mod._pending_push = next(pending.benefits) and pending or nil
    end

    function _pending_push_valid(ctx, ws, now)
        local p = mod._pending_push
        if not p or p.consumed or now < (p.created_t or 0) or now > (p.expires_t or 0) then return false, "expired" end
        if p.epoch ~= (mod._intent_epoch or 0) then return false, "newer-user-intent" end
        if ws.slot ~= p.slot or ws.template ~= p.template then return false, "weapon-changed" end
        local _, _, rot = _camera(ctx)
        if not p.camera_rotation or not rot then return false,"camera-unavailable" end
        local a = Quaternion.forward(p.camera_rotation:unbox())
        local b = Quaternion.forward(rot)
        if _angle_between(a, b) > CFG.PUSH_REPLAY_CAMERA_DELTA then return false, "camera-changed" end
        local timing = _push_timing(ws)
        if not timing then return false, "push-unavailable" end
        if (timing.start_wait or 0) > _fixed_step() * 0.85 + 0.006 then
            return nil, "push-chain-not-ready"
        end

        local beneficial = false
        for unit,receipt in pairs(p.benefits or {}) do
            local rec = mod._threat_cache[unit]
            -- A push is queued on behalf of a *specific incoming attack*.
            -- Its earlier benefit cannot authorize a delayed push after that
            -- attack changes target, misses our hit volume or goes stale.
            local observed=rec and tonumber(rec.last_seen_t)
            local fresh=observed and observed==observed and observed<=now
                and now-observed<=0.25
                and rec.action==receipt.action
                and (not receipt.start or (rec.action_start_t or rec.started_t)==receipt.start)
                and (not receipt.episode or rec._v47_attack_episode==receipt.episode)
            local current=mod.smart_tactics141 and mod.smart_tactics141.current_threat146
            if fresh and type(current)=='function' then
                local ok,valid=pcall(current,rec,now)
                fresh=ok and valid==true
            end
            if rec and fresh and rec.committed and rec.target_me==true and rec.intersects==true
                and type(rec.tti)=='number' and rec.tti>0 and HEALTH_ALIVE[unit]
                and _push_would_neutralize(ctx, timing, rec)
                and (timing.start_wait or 0) + timing.damage_time + CFG.PUSH_SAFETY_MARGIN < rec.tti then
                beneficial = true
                break
            end
        end
        if not beneficial then return false, "no-longer-beneficial" end

        local safety = _push_safety(ctx, ws, now)
        if safety == "unsafe" then return nil, "still-unsafe" end
        return true, "safe-and-still-beneficial"
    end

    function _cancel_pending(reason)
        if mod._pending_push and _opt("debug", false) then _dbg("pending push cancel: %s", tostring(reason)) end
        mod._pending_push = nil
    end

    -- ChatBlock 26.09.24 was analysed as a reference only. Its useful contract is that
    -- HumanGameplay._input_active reveals when UI owns gameplay input and that the show_chat
    -- edge happens one frame before Managers.ui:using_input(). SmartGuard keeps gameplay parsing
    -- alive only so its own proven BLOCK can survive; all ordinary Ingame inputs are neutralized
    -- while UI owns input, so typing never becomes movement/attacks/tags.
    mod:hook("HumanGameplay", "_input_active", function(func, ...)
        local active = func(...)
        local ui = Managers.ui
        local chat_opening = active and ui ~= nil and ui.input_service and ui:input_service():get("show_chat") == true
        local ui_using = ui ~= nil and ui.using_input and ui:using_input() == true or false
        local focused65
        if IS_WINDOWS and Window and type(Window.has_focus)=="function" then
            local ok,value=pcall(Window.has_focus)
            if ok and type(value)=="boolean" then focused65=value end
        end
        if focused65~=nil and focused65~=mod._smart_window_focus65 then
            mod._smart_window_focus65=focused65
            mod._smart_focus_generation65=(mod._smart_focus_generation65 or 0)+1
            -- Invalidate only the previous physical sample. Do not retire a
            -- native action, clock generation, receipt, or user's settings.
            mod._physical_rmb_held=nil;mod._physical_rmb_t=-100
            mod._physical_lmb_held=nil
            if type(mod.info)=="function" then
                mod:info("SMARTFOCUS65 focused=%s generation=%d native_updates=active policy=GAME_LOCAL_ONLY",tostring(focused65),mod._smart_focus_generation65)
            end
        end
        local steam_overlay = HAS_STEAM and Managers.steam and Managers.steam.is_overlay_active and Managers.steam:is_overlay_active() or false
        local imgui=Managers.imgui
        local imgui_using=imgui and imgui.using_input and imgui:using_input() or false
        mod._sg_ui_guard_blocked = chat_opening or ui_using or imgui_using or steam_overlay
        mod._sg_ui_chat_opening = chat_opening

        local cinematic = Managers.state and Managers.state.cinematic
        if cinematic and cinematic.cinematic_active and cinematic:cinematic_active() then
            return false
        end
        if mod._sg_ui_guard_active() then
            return true
        end
        return active
    end)

    -- Patch-adaptive movement/dodge fallback. The user's 1.12 runtime exposes `dodge` in
    -- HumanInputHandler._action_lookup but not `move`, which made a synthetic neutral-direction
    -- dodge unreliable. InputService._get is the same normal player-input layer used by the
    -- game and other DMF mods; it lets SmartDefense provide a short LEFT/RIGHT/BACK vector
    -- without touching movement state or camera orientation. V4.3.34 restricts synthetic BACK
    -- to hard disablers; ordinary threats may only force a geometry-checked lateral dodge.
    function _dodge_request_ttl()
        return mod._dodge_request_hard and CFG.DODGE_HARD_REQUEST_TTL or CFG.DODGE_REQUEST_TTL
    end

    function _dodge_request_window14615(now)
        local age=now-(mod._dodge_request_t or 0)
        local impact=mod._dodge_impact_deadline14615
        return age>=0 and age<=_dodge_request_ttl() and (not impact or now<impact)
            and mod._sd_dodge_request_current18()
    end

    function _dodge_edge_active(now)
        if not _dodge_request_window14615(now) then return false end
        local age = now - (mod._dodge_request_t or 0)
        if not mod._dodge_request_hard then
            -- Ordinary dodge gets two short rising edges, not a held TRUE for the whole TTL.
            -- This improves acceptance during brief attack recovery without making the arbiter
            -- request dodge more often. The horde policy above remains the frequency gate.
            if age < 0.085 then return true end
            if age < 0.125 then return false end
            if age < 0.215 then return true end
            return false
        end
        -- Re-create a real rising edge while a hard disabler is still pending. V4.3.29
        -- held dodge TRUE for ~15 frames; if the first edge landed during an attack/reload
        -- recovery, the following held frames were not a new press. Two tiny release gaps
        -- create up to three legal player-input edges without touching movement state.
        if age >= 0.110 and age < 0.150 then return false end
        if age >= 0.275 and age < 0.315 then return false end
        return true
    end

    mod:hook(CLASS.InputService, "_get", function(func, self, action_name)
        if self.type ~= nil and self.type ~= "Ingame" then return func(self,action_name) end
        if not mod._active or _current_mission_combat_state() ~= true then
            return func(self, action_name)
        end

        mod._v47_release_stale_ownership(_now())
        if mod._sg_ui_guard_active() and self.type == "Ingame" and action_name ~= "voip_push_to_talk" then
            if action_name == "action_two_hold" and mod._auto_block_required then
                local ctx = _local_player_ctx()
                local ws = ctx and _weapon_state(ctx) or nil
                if ws and ws.melee then return true end
            end
            local raw = func(self, action_name)
            return mod._sg_neutral_input(raw)
        end

        -- V4.4.3 Reload Sprint Guard: read the genuine sprint input first, then let V4.4 mask it
        -- during reload. This preserves physical SHIFT-held state so a completed reload can recreate
        -- one normal sprint edge without ever allowing sprint itself to interrupt the reload.
        if mod._v44_input_get and (action_name == "sprint" or action_name == "sprinting"
            or action_name == "sprint_pressed" or action_name == "weapon_reload_pressed") then
            local raw = func(self, action_name)
            if mod.smart_api and action_name=="weapon_reload_pressed" and type(raw)=="boolean" then
                mod.smart_api:reload_protection19(nil,nil,nil,nil,raw)
            end
            local ok_v, override = pcall(mod._v44_input_get, action_name, raw)
            if ok_v and override ~= nil then return override end
            if mod.smartmelee_sprint_input_next6 and
                (action_name=='sprint' or action_name=='sprinting') and mod.smart_api and not mod.smart_api:reload_protection19() then
                local owned=mod.smartmelee_sprint_input_next6(action_name,raw,_now())
                if owned~=nil then return owned end
            end
            return raw
        elseif mod._v44_input_get then
            local ok_v, override = pcall(mod._v44_input_get, action_name, nil)
            if ok_v and override ~= nil then return override end
        end

        -- Native Sprint.sprint_input ALWAYS requests hold_to_sprint first. The
        -- melee-owned exit decision must see that genuine physical setting
        -- even when the optional V4.4 sprint/reload mask is not installed.
        if mod.smartmelee_sprint_input_next6 and action_name=='hold_to_sprint' then
            local raw=func(self,action_name)
            mod.smartmelee_sprint_input_next6(action_name,raw,_now())
            return raw
        end
        if mod.smartmelee_sprint_input_next6 and not mod._v44_input_get
            and (action_name=='sprint' or action_name=='sprinting') then
            local raw=func(self,action_name)
            if mod.smart_api and not mod.smart_api:reload_protection19() then
                local owned=mod.smartmelee_sprint_input_next6(action_name,raw,_now())
                if owned~=nil then return owned end
            end
            return raw
        end

        -- Native 1.14.1 HumanInputHandler builds move from four FLOAT
        -- actions. When its fixed writer exists, never inject a second edge
        -- in the raw getter or overwrite its physical-axes snapshot.
        if action_name=='move' or action_name=='dodge' then
            local raw=func(self,action_name)
            if not mod._dodge_request and action_name=='dodge' then return raw end
            local ctx=_local_player_ctx()
            local handler=ctx and ctx.player and ctx.player.input_handler
            local lookup=handler and handler._action_lookup
            if type(lookup)~='table' then return raw end -- unknown is not a legacy route
            local fixed=type(lookup.dodge)=='number' and type(lookup.move_forward)=='number'
                and type(lookup.move_backward)=='number' and type(lookup.move_left)=='number'
                and type(lookup.move_right)=='number'
            if fixed then return raw end
            -- Positively identified legacy aggregate schema only. A raw
            -- getter cannot atomically pair two separate synthetic actions;
            -- retain physical direction (or native stationary BACK) instead.
            if type(lookup.move)~='number' or type(lookup.dodge)~='number' or type(self.has)~='function' then return raw end
            local function get_known(name)
                local ok,has=pcall(self.has,self,name)
                if not ok or not has then return nil end
                local got,v=pcall(func,self,name)
                if got then return v end
            end
            local move_raw=action_name=='move' and raw or get_known('move')
            local ok_move,x,y=pcall(function() return move_raw.x,move_raw.y end)
            if not ok_move or type(x)~='number' or type(y)~='number'
                or x~=x or y~=y or math.abs(x)>1 or math.abs(y)>1 then return raw end
            local f,b,l,r=get_known('move_forward'),get_known('move_backward'),get_known('move_left'),get_known('move_right')
            local function axis(v) return type(v)=='number' and v>=0 and v<=1 end
            local now=_now()
            if not axis(f) or not axis(b) or not axis(l) or not axis(r) or x==nil or y==nil
                or math.abs(x-(r-l))>.025 or math.abs(y-(f-b))>.025 then
                if action_name=='move' then mod._move_input,mod._move_input_t=nil,-100 end
                return raw
            end
            local physical={x=x,y=y,held14609=f+b+l+r>0,stationary135=get_known('stationary_dodge'),
                diagonal135=get_known('diagonal_forward_dodge'),always135=get_known('always_dodge')}
            mod._move_input,mod._move_input_t=physical,now
            if action_name=='move' then return raw end
            if raw~=false then
                mod._dodge_get_ticket58=nil
                mod._dodge_get_injected_until=-100
                return raw
            end
            if not _dodge_edge_active(now) or now<(mod._dodge_emergency_release_until96 or -100) then return raw end
            local ude=ctx and _unit_data(ctx.unit)
            local sprint=ude and ude:read_component('sprint_character_state')
            if not sprint or sprint.is_sprinting or sprint.is_sprint_jumping then return raw end
            local planned=mod._dodge_move_override
            if planned then
                -- Native stationary Dodge.check supplies BACK with zero
                -- axes; no synthetic movement can be written by this route.
                if physical.held14609 or physical.stationary135~=true or planned.x~=0 or planned.y~=-1 then return raw end
            elseif not mod._sd_dodge_axes138.same_manual_direction14615(mod._dodge_manual_axes14615,physical) then
                return raw
            end
            local safe,why=mod._sd_dodge_commit_geometry57(ctx,physical,planned,'getter')
            if not safe then mod._sd_dodge_terrain_veto57(now,why);return raw end
            if not _dodge_edge_active(_now()) or not mod._sd_dodge_request_current18(ctx) then return raw end
            mod._sd_note_dodge_input18(ctx)
            local receipt=mod._sd_dodge_receipt18
            local clock=mod.smart_time
            mod._dodge_get_ticket58={service=self,sequence=receipt and receipt.sequence,
                at=now,fixed=clock and clock:now('fixed'),epoch=mod._intent_epoch or 0}
            mod._dodge_get_injected_until=now -- exact sample, not a multi-frame ownership lease
            mod._dodge_get_pulses_request=(mod._dodge_get_pulses_request or 0)+1
            mod._sd_bump('dodge_get_pulses')
            mod._sd_bump('dodge58_getter_delivered')
            return true
        end

        local raw=func(self,action_name)
        if mod.smartmelee_sprint_input_next6 and
            (action_name=='sprint' or action_name=='sprinting' or action_name=='hold_to_sprint') then
            if mod.smart_api and not mod.smart_api:reload_protection19() then
                local owned=mod.smartmelee_sprint_input_next6(action_name,raw,_now())
                if owned~=nil then return owned end
            end
        end
        return raw
    end)

end
