-- ###################################################################
-- ##### Tagging #####################################################
-- ###################################################################
--
-- The one place that asks the game to place a tag. Everything upstream only
-- decides which unit deserves one.

return function(AP)
    local mod = AP.mod
    local S = AP.state
    local util = AP.util
    local settings = AP.settings
    local companion = AP.companion

    local COMPANION_ORDER_TEMPLATES = {
        enemy_companion_target = true,
        servo_skull_enemy_companion_target = true,
    }

    local function is_companion_order_template(template)
        if not template then
            return false
        end

        if COMPANION_ORDER_TEMPLATES[template.name] then
            return true
        end

        -- Cross-version fallback: the companion order uses the dedicated companion
        -- world-marker type even if Fatshark renames the underlying tag template.
        return template.marker_type == "unit_threat_companion"
    end

    -- True only when THIS player already owns a companion attack-order tag on the
    -- target. A normal threat ping may coexist on another enemy, but replacing the
    -- companion-order tag on the same unit would cancel the dog/skull command.
    local function is_own_companion_order(player_unit, target_unit)
        local compat = util.compatibility()
        if not compat then return false end
        if not compat.smarttag_list31 then return false end
        local status, entries = compat.smarttag_list31(target_unit)
        if status ~= "TAGGED" then return false end
        for i=1,#entries do
            local ok,owner,template=compat.smarttag_details5(entries[i].tag)
            if ok and owner==player_unit and is_companion_order_template(template) then return true end
        end
        return false
    end

    local function cancel_exact_plain5(tag_system, player_unit, target_unit, tag_id)
        local compat=util.compatibility()
        if not compat or not compat.smarttag_match33 or S.my_tag_id~=tag_id
            or S.my_tag_unit~=target_unit or not S.my_tag_is_auto then return false end
        local status,id,tag=compat.smarttag_match33(target_unit,tag_system,player_unit,"enemy_over_here",tag_id)
        if status~="TAGGED" or id~=tag_id then return false end
        local known,cancelable=compat.smarttag_call5(tag,"is_cancelable")
        if not known or cancelable~=true then return false end
        -- A request return is not a native cancellation receipt. Throttle the
        -- same pending ID; re-read actual state before any new automatic tag.
        if S.cancel_pending_id5 == tag_id and (S.cancel_pending_timer5 or 0)>0 then return false end
        if type(tag_system.cancel_tag) ~= "function" then return false end
        S.cancel_pending_id5, S.cancel_pending_timer5 = tag_id, 2
        local called, result = pcall(tag_system.cancel_tag, tag_system, tag_id, player_unit)
        if not called or result == false then return false end
        local after=compat.smarttag_exact31(target_unit,tag_system,tag_id)
        return after == "EMPTY"
    end
    local function cancel_own_plain_tag(player_unit, target_unit)
        local compat = util.compatibility()
        local tag_system = util.smart_tag_system()
        if not compat or not tag_system or not player_unit or S.my_tag_unit ~= target_unit or not S.my_tag_is_auto then return false end
        if not compat.smarttag_exact31 then return false end
        local status, tag_id, tag = compat.smarttag_exact31(target_unit,tag_system,S.my_tag_id)
        if status ~= "TAGGED" or tag_id ~= S.my_tag_id then return false end
        local ok, owner, template = compat.smarttag_details5(tag)
        local cancel_known,cancelable=compat.smarttag_call5(tag,"is_cancelable")
        -- Only this mod's remembered plain tag; a native teammate or
        -- companion tag on the same target does not authorize cancellation.
        if not ok or owner ~= player_unit or is_companion_order_template(template)
            or template.name~="enemy_over_here" or not cancel_known or cancelable~=true then return false end
        return cancel_exact_plain5(tag_system, player_unit, target_unit, tag_id)
    end

    -- How long we wait for the server to confirm a tag we requested before we
    -- assume the request was dropped. Tags are created locally on the host, but a
    -- client only gets its SmartTag object back after a round trip.
    local PENDING_TIMEOUT = 2.0

    -- Places (or replaces) our tag on target_unit.
    --
    -- The game only lets a request through when the target has no tag yet, unless
    -- the template is flagged can_override (veteran tag, companion order). For a
    -- plain "enemy_over_here" we therefore have to cancel our own tag first, or the
    -- server silently drops the request - which is why re-pinging the same enemy
    -- used to do nothing at all.
    local function tag_unit(player_unit, target_unit)
        local compat = util.compatibility()
        local tag_system = util.smart_tag_system()
        if not compat or not tag_system then return false end
        local baseline=compat.smarttag_snapshot35 and compat.smarttag_snapshot35(target_unit,tag_system)
        if not baseline or type(tag_system.set_contextual_unit_tag)~="function" then return false end
        if S.my_tag_unit then
            local owner,current_status,current_id=util.tag_owner(S.my_tag_unit,S.my_tag_id)
            if current_status~="EMPTY" and (current_status~="TAGGED" or owner~=player_unit
                or current_id~=S.my_tag_id or not S.my_tag_is_auto) then return false end
        end

        -- Never replace our own dog/skull command with a plain AutoTag ping. The
        -- companion-order marker already tells the squad about this enemy, and keeping
        -- the order is more valuable than duplicating the visual ping.
        if is_own_companion_order(player_unit, target_unit) then
            util.trace("target already has our companion order; preserving it")

            return false
        end

        local tag_extension = compat.smarttag_extension5(target_unit)

        if not tag_extension then
            util.trace("target has no smart_tag_system extension")

            return false
        end

        local alternate = companion.use_order(player_unit)
        local read_ok, template = compat.smarttag_call5(tag_extension, "contextual_tag_template", player_unit, alternate)
        if not read_ok then return false end

        -- A companion order resolves to no template at all when the game does not
        -- consider this a commandable companion, and the game answers with silence
        -- rather than an error. Fall back to the plain threat ping so a mismatch
        -- here can never stop the mod tagging altogether.
        if not template and alternate then
            util.trace("no companion-order template, falling back to a normal ping")

            alternate = false
            read_ok, template = compat.smarttag_call5(tag_extension, "contextual_tag_template", player_unit, false)
            if not read_ok then return false end
        end

        if type(template) ~= "table" or type(template.name) ~= "string" then
            util.trace("game returned no tag template for this target")

            return false
        end

        -- Native contextual set does not perform the HUD's per-ID interaction.
        -- Never use it to bypass disallowed_by_own_tags or remove a teammate's
        -- tag. Native group eviction is permitted only for this exact old
        -- automatic tag, never a manual or other feature's reservation.
        local cap_known,capacity=compat.smarttag_call5(tag_extension,"can_add_tag")
        if not cap_known or capacity~=true then return false end
        for _,entry in pairs(baseline.by_id) do
            if not entry.owner or entry.template==template.name
                or entry.owner==player_unit and (entry.group=="double_tag"
                    or template.disallowed_by_own_tags and template.disallowed_by_own_tags[entry.template]) then return false end
        end
        local owner_ext=compat.smarttag_extension5(player_unit)
        local known,ids=compat.smarttag_call5(owner_ext,"owned_tag_ids")
        if not known or type(ids)~="table" then return false end
        local group_settings=require("scripts/settings/smart_tag/smart_tag_settings").groups[template.group]
        if not group_settings or type(group_settings.limit)~="number" then return false end
        local group_count,seen,n=0,{},0
        for k,id in pairs(ids) do
            if type(k)~="number" or k<1 or k>128 or k%1~=0 or type(id)~="number"
                or id<0 or id>=math.huge or id%1~=0 or seen[id] then return false end
            seen[id]=true;n=n+1
            local status,tag=compat.smarttag_by_id5(tag_system,id)
            local ok,owner,existing=compat.smarttag_details5(tag)
            if status~="TAGGED" or not ok or owner~=player_unit then return false end
            if existing.group==template.group then
                group_count=group_count+1
                if group_count>=group_settings.limit and (not S.my_tag_is_auto or S.my_tag_id~=id
                    or compat.smarttag_exact31(S.my_tag_unit,tag_system,id)~="TAGGED") then return false end
            end
        end
        for i=1,n do if ids[i]==nil then return false end end
        -- Supported breed groups have a limit of one. Do not predict eviction
        -- for an unreviewed larger group when its capacity is exhausted.
        if group_count>=group_settings.limit and (group_settings.limit~=1 or group_count~=1) then return false end

        if mod:get("diagnostics") then
            -- `spawned` is the number that actually matters: should_have_companion
            -- is true for a Cryptic even with no skull out, and it is a missing
            -- skull that makes the game hand back no companion template.
            local units = companion.companion_units(player_unit)

            util.diag_echo(string.format("template=%s spawned=%d can_order=%s alternate=%s",
                tostring(template.name), units and #units or 0,
                tostring(companion.can_tag_order(player_unit)), tostring(alternate)))
        end

        if not compat.smarttag_same35(target_unit,tag_system,baseline) then return false end
        local known_now,template_now=compat.smarttag_call5(tag_extension,"contextual_tag_template",player_unit,alternate)
        if not known_now or template_now~=template then return false end
        local cap_now,can_add=compat.smarttag_call5(tag_extension,"can_add_tag")
        if not cap_now or can_add~=true then return false end
        -- The init hook fires before native registration. Record the entire
        -- baseline ID set, not a guessed single previous tag.
        local baseline_ids={}
        for id in pairs(baseline.by_id) do baseline_ids[id]=true end
        S.pending_unit = target_unit
        S.pending_timer = PENDING_TIMEOUT
        S.pending_template = template.name
        S.pending_baseline_id = nil
        S.pending_baseline35=baseline_ids
        S.pending_system35=tag_system

        local called, result = pcall(tag_system.set_contextual_unit_tag, tag_system, player_unit, target_unit, alternate)
        if not called or result == false then
            S.pending_unit, S.pending_timer, S.pending_template, S.pending_baseline_id = nil, 0, nil, nil
            S.pending_baseline35,S.pending_system35=nil,nil
            return false
        end
        return true
    end

    return {
        tag_unit = tag_unit,
        is_companion_order_template = is_companion_order_template,
        is_own_companion_order = is_own_companion_order,
        cancel_own_plain_tag = cancel_own_plain_tag,
    }
end
