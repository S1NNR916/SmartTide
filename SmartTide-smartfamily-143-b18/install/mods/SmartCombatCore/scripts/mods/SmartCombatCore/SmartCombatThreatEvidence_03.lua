-- Smart Family v4.7.10.47; original part 3, subpart 3 (order preserved).
return function(shared)
    local _ENV = shared
    if setfenv then setfenv(1, shared) end
    function _current_action_settings(ws)
        local template = ws and ws.template
        local actions = template and template.actions
        return actions and ws.action_name and actions[ws.action_name] or nil
    end

    function _chain_entry(settings, key)
        local allowed = settings and settings.allowed_chain_actions
        local v = allowed and allowed[key]
        if type(v) == "table" and v.action_name then return v end
        if type(v) == "table" and #v > 0 then
            for i = 1, #v do
                if type(v[i]) == "table" and v[i].action_name then return v[i] end
            end
        end
        return nil
    end

    function _chain_entry_named(settings, key, preferred_action)
        local allowed = settings and settings.allowed_chain_actions
        local v = allowed and allowed[key]
        if type(v) ~= "table" then return nil end
        if v.action_name then
            if not preferred_action or v.action_name == preferred_action then return v end
            return nil
        end
        if #v > 0 then
            local fallback
            for i = 1, #v do
                local entry = v[i]
                if type(entry) == "table" and entry.action_name then
                    if entry.action_name == preferred_action then return entry end
                    fallback = fallback or entry
                end
            end
            return preferred_action and nil or fallback
        end
        return nil
    end

    -- NEXT21: ActionHandler writes start_t during fixed_update. A plausible
    -- main/gameplay difference is not proof of a matching clock. Return the
    -- legacy SCALED action seconds, with nil when native time is unavailable.
    function _sd_weapon_action_elapsed(ws, now)
        if not ws then return nil end
        local clock=mod.smart_time
        local elapsed
        if clock then
            elapsed=clock:native_elapsed(ws)
        else
            -- Source-only adapters predating the service still use fixed time.
            local ext=Managers and Managers.state and Managers.state.extension
            if ext and type(ext.latest_fixed_t)=='function' then
                local ok,t=pcall(ext.latest_fixed_t,ext)
                local start=tonumber(ws.action_start_t)
                if ok and type(t)=='number' and t==t and t<math.huge
                    and start and start==start and start>=0 and t>=start then elapsed=t-start end
            end
        end
        local scale=tonumber(ws.time_scale) or 1
        if elapsed==nil or scale~=scale or scale<=0 or scale==math.huge then return nil end
        return elapsed*scale
    end

    function _can_chain(ws, key, now)
        if not ws or not ws.template then return false end
        local settings = _current_action_settings(ws)
        if not settings then
            return key == "block" and ws.melee
        end
        local entry = _chain_entry(settings, key)
        if not entry then return false end
        local timing146=mod._sms and mod._sms.action_timing
        if timing146 and timing146.native_admission146 then
            local pc146=type(_local_player_ctx_raw)=='function' and _local_player_ctx_raw() or nil
            local fixed146
            if mod.smart_time then fixed146=mod.smart_time:now('fixed')
            else
                local ok146,clock146=pcall(require,'scripts/utilities/fixed_frame')
                if ok146 and type(clock146.get_latest_fixed_time)=='function' then
                    local ok,t=pcall(clock146.get_latest_fixed_time);if ok then fixed146=t end
                end
            end
            local legal146,why146=timing146.native_admission146(ws,pc146,key,entry.action_name,fixed146)
            if legal146==false then
                mod._smart_melee_native_veto146=why146
                return nil,entry
            end
        end
        local elapsed = _sd_weapon_action_elapsed(ws, now)
        if timing146 and timing146.native_chain_window146 then
            local raw=({block='action_two_hold',push='action_one_pressed',
                light_attack='action_one_release',heavy_attack='action_one_hold',
                special_action='weapon_extra_pressed',special_action_hold='weapon_extra_hold'})[key]
            local real=timing146.real_elapsed and timing146.real_elapsed(ws,elapsed) or elapsed
            local legal=timing146.native_chain_window146(ws,entry,raw,real)
            return legal==true
        end
        local chain_time = tonumber(entry.chain_time)
        if not chain_time then return type(entry.chain_time)~='table' end
        return elapsed ~= nil and elapsed + 0.015 >= chain_time
    end

    function _chain_wait(ws, key, now, preferred_action, finish_after137)
        if not ws or not ws.template then return nil, nil end
        local settings = _current_action_settings(ws)
        if not settings then return nil, nil end
        local entry = preferred_action and _chain_entry_named(settings, key, preferred_action) or _chain_entry(settings, key)
        if not entry then return nil, nil end
        local timing146=mod._sms and mod._sms.action_timing
        if finish_after137~=nil then
            -- For finish only: now-legal is not equivalent to legal after the
            -- last damage frame. A forecast is not a native input permit.
            if not timing146 or not timing146.finish_chain_wait137 then return nil,entry end
            local pc146=type(_local_player_ctx_raw)=='function' and _local_player_ctx_raw() or nil
            return timing146.finish_chain_wait137(ws,entry,pc146,key,preferred_action,finish_after137,now,_fixed_step()),entry
        end
        if timing146 and timing146.native_admission146 then
            local pc146=type(_local_player_ctx_raw)=='function' and _local_player_ctx_raw() or nil
            local fixed146
            if mod.smart_time then fixed146=mod.smart_time:now('fixed')
            else
                local ok146,clock146=pcall(require,'scripts/utilities/fixed_frame')
                if ok146 and type(clock146.get_latest_fixed_time)=='function' then
                    local ok,t=pcall(clock146.get_latest_fixed_time);if ok then fixed146=t end
                end
            end
            local legal146,why146=timing146.native_admission146(ws,pc146,key,preferred_action,fixed146)
            if legal146==false then
                mod._smart_melee_native_veto146=why146
                return nil,entry
            end
        end
        local elapsed_scaled = _sd_weapon_action_elapsed(ws, now)
        if elapsed_scaled == nil then return nil, entry end
        local scale = math.max(0.1, tonumber(ws.time_scale) or 1)
        if timing146 and timing146.native_chain_window146 then
            local raw=({block='action_two_hold',push='action_one_pressed',
                light_attack='action_one_release',heavy_attack='action_one_hold',
                start_attack='action_one_hold',special_action='weapon_extra_pressed',
                special_action_hold='weapon_extra_hold',
                light_attack_special='weapon_extra_release',
                heavy_attack_special='weapon_extra_hold',
                push_follow_up='action_one_hold'})[key]
            local real=timing146.real_elapsed and timing146.real_elapsed(ws,elapsed_scaled)
                or elapsed_scaled/scale
            local legal,remaining=timing146.native_chain_window146(ws,entry,raw,real)
            return legal==true and 0 or (legal==false and remaining or nil),entry
        end
        local chain_time = tonumber(entry.chain_time)
        if not chain_time then
            return type(entry.chain_time)=='table' and nil or 0,entry
        end
        return math.max(0, chain_time - elapsed_scaled) / scale, entry
    end

    function _block_action_settings(ws)
        local actions = ws and ws.template and ws.template.actions
        return actions and actions.action_block or nil
    end

    function _block_minimum_hold(ws)
        local settings = _block_action_settings(ws)
        return settings and tonumber(settings.minimum_hold_time) or 0
    end

    function _block_angle_allows(ctx, ws, enemy)
        if not ws or not ws.melee or not ws.template then return false end
        local _, forward = _camera(ctx)
        local ppos, epos = _unit_position(ctx.unit), _unit_position(enemy)
        if not forward or not ppos or not epos then return false end
        -- Native Block._get_block_angles selects melee-specific, then default,
        -- then {inner=.33*pi, outer=pi}. The old flat ba.outer lookup ignored
        -- block_angles.melee/default and could admit an illegal rear guard.
        local attack_type = (AttackSettings and AttackSettings.attack_types
            and AttackSettings.attack_types.melee) or "melee"
        local configured = ws.template.block_angles
        local angles = type(configured)=="table" and
            (configured[attack_type] or configured.default or configured) or nil
        local outer = type(angles)=="table" and (angles.outer or angles.outer_angle) or PI
        if type(outer)~="number" or outer~=outer or outer<0 or outer>PI then return false end
        local delta = epos - ppos
        -- Native Block._calculate_block_angle uses FLAT direction; vertical
        -- differences between stairs/floors must not invent a guard sector.
        local flat = Vector3 and type(Vector3.flat)=="function" and Vector3.flat(delta) or delta
        local to_enemy = _safe_normalize(flat)
        if not to_enemy then return true end
        local forward_flat = Vector3 and type(Vector3.flat)=="function" and Vector3.flat(forward) or forward
        local f = _safe_normalize(forward_flat)
        if not f then return false end
        local angle = _angle_between(f,to_enemy)
        return type(angle)=="number" and angle==angle and angle<=outer+0.01
    end

    function _is_heavy_uncertain(rec)
        if not rec then return true end
        if rec.tags and rec.tags.monster then return true end
        if rec.name == "chaos_ogryn_executor" then return true end
        local a = tostring(rec.action or "")
        return a:find("overhead", 1, true) ~= nil or a:find("slam", 1, true) ~= nil
    end

    function _damage_profile_from_rec(rec)
        if not rec then return nil end
        local ad = rec.action_data
        if type(ad) == "table" then
            if type(ad.damage_profile) == "table" then return ad.damage_profile end
            if type(ad.attack) == "table" and type(ad.attack.damage_profile) == "table" then return ad.attack.damage_profile end
        end
        local sp = rec.scratchpad
        if type(sp) == "table" then
            if type(sp.damage_profile) == "table" then return sp.damage_profile end
            if type(sp.attack) == "table" and type(sp.attack.damage_profile) == "table" then return sp.attack.damage_profile end
        end
        return nil
    end

    function _blockability_proven(ctx, ws, rec)
        if not ws or not ws.melee or not rec or rec.family ~= "melee" then return false end
        if not _block_angle_allows(ctx, ws, rec.unit) then return false end
        local dp = _damage_profile_from_rec(rec)
        if type(dp) == "table" then
            local buff_ext = ScriptUnit.has_extension(ctx.unit, "buff_system")
            local ok, blockable = pcall(Block.attack_is_blockable, dp, ctx.unit, ws.template, buff_ext)
            if ok then return blockable == true end
        end
        -- Remote horde attacks often reach the client without a usable damage_profile even
        -- though the live melee weapon can block them normally. Fail-soft only for ordinary
        -- horde swings inside the current block angle; elites/monsters/overheads still require
        -- an explicit profile so an unknown unblockable attack never masquerades as a safe block.
        -- Aggressive fail-soft: normal elite/special melee swings are blockable in vanilla even
        -- when a remote client lacks the damage_profile. Still refuse monsters, known overheads
        -- and other heavy/uncertain attacks. The real weapon block angle is checked above.
        -- Never infer protection against an unknown elite/special/disabler attack.
        -- Those require a real blockable native damage profile or an alternative dodge.
        local tags=rec.tags or {}
        return rec.intersects == true and not (tags.monster or tags.elite or
            tags.special or tags.disabler or tags.captain) and not _is_heavy_uncertain(rec)
    end

    -- V4.5.24 Smart Melee attack-before-block exception.  This is deliberately narrow:
    -- only an ordinary horde attacker may be considered neutralized by an ALREADY RUNNING melee
    -- sweep whose live damage window occurs before the proven incoming impact.  We do not assume
    -- stagger against elites, specials, captains, monsters or disablers.  That keeps the original
    -- "obvious damage" guarantee while avoiding needless micro-blocks when our swing is about to
    -- hit the trash mob first.
end
