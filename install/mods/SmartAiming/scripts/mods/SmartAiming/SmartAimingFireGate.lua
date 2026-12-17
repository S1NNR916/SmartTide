-- HOTFIX14 / Darktide 1.13.3. Pure shootability decision, shared by aim and both triggers.
-- This module does not touch input, camera, HUD, magazines or the weapon action graph.
local FireGate = {}
local function finite_nonnegative(v)
    return type(v)=='number' and v==v and v~=math.huge and v~=-math.huge and v>=0
end
local function contains(s,part)
    return string.find(s,part,1,true) ~= nil
end

function FireGate.new(deps)
    return function(unit, expected_template)
        if not deps.is_ranged(unit) or not deps.alive(unit) then return false,'not_ready' end
        local wa=deps.read_component(unit,'weapon_action')
        if not wa then return false,'not_ready' end
        if expected_template and wa.template_name~=expected_template then
            return false,'weapon_changed'
        end
        local ok,wt=pcall(deps.current_weapon_template,wa)
        if not ok or type(wt)~='table' then return false,'not_ready' end
        -- A ranged template can be executing a NATIVE MELEE action (e.g.
        -- arc_rifle_p1_m1.action_bash kind=sweep, autogun_p3_m1.action_bash
        -- kind=sweep, shotgun_p2_m1.action_bash_start kind=windup).
        -- Neither the template's ranged slot nor its action NAME permits
        -- an automatic shoot while the current action is unknown or melee.
        -- Native ActionHandler uses the literal sentinel 'none' for a legal
        -- idle/no-running-action state. It has no entry in wt.actions, yet the
        -- action parser may start a new ranged shot from that state. Reject
        -- *other* unknown action names, never reject the canonical idle state.
        local actions=wt.actions
        if type(actions)~='table' then return false,'native_action_unknown' end
        local action_name=wa.current_action_name
        local current_action=actions[action_name]
        local kind
        if action_name=='none' then
            kind='native_idle'
        elseif type(current_action)=='table' and type(current_action.kind)=='string'
            and current_action.kind~='' then
            kind=current_action.kind
        else
            return false,'native_action_unknown'
        end
        local slot=deps.read_component(unit,'slot_secondary')
        if not slot then return false,'not_ready' end
        -- Clip count only. A prepaid beam can still be firing after the last debit.
        local max_ok,max_ammo=pcall(deps.max_ammo_in_clips,slot)
        if not max_ok or not finite_nonnegative(max_ammo) then return false,'ammo_unknown' end
        if max_ammo>0 then
            local ammo_ok,ammo=pcall(deps.current_ammo_in_clips,slot)
            if not ammo_ok or not finite_nonnegative(ammo) then return false,'ammo_unknown' end
            if ammo<=0 then
                -- ActionShoot spends on pulse one and resets the count on start.
                -- A completed shot, stale pulse or new charge cannot open the gate.
                local shoot=kind=='shoot_beam' and wa.template_name=='meltagun_p1_m1'
                    and current_action.only_consume_ammo_on_first_shot==true
                    and deps.read_component(unit,'action_shoot')
                if not shoot or shoot.fire_state~='waiting_to_shoot'
                    or not finite_nonnegative(shoot.num_shots_fired) or shoot.num_shots_fired<1
                    or not finite_nonnegative(wa.start_t) or not finite_nonnegative(shoot.fire_last_t)
                    or shoot.fire_last_t<wa.start_t then return false,'no_ammo' end
            end
        end
        local state=deps.read_component(unit,'character_state')
        local state_name=state and state.state_name or ''
        if state_name~='' and state_name~='walking' and state_name~='sprinting'
            and state_name~='dodging' and state_name~='sliding' then
            return false,'not_ready'
        end
        -- Requirement J: a legal shoot_pressed interruption remains native
        -- for the player, but is no longer an automatic shooting opportunity.
        if kind=='reload_shotgun' then return false,'reload_wait' end
        if contains(kind,'reload') then return false,'reloading' end
        -- In 1.13.4 many ranged-weapon bashes/pushes are kind=sweep or
        -- kind=windup: checking only for 'bash' in kind admitted them.
        -- A physical button remains fully under the native parser; this
        -- conservative gate applies ONLY to synthetic camera/fire admission.
        if kind=='sweep' or kind=='windup' or kind=='push'
            or kind=='block' or kind=='parry' or kind=='toggle_special'
            or kind=='activate_special' or kind=='reload_state'
            or contains(kind,'wield') or contains(kind,'vent') or contains(kind,'melee')
            or contains(kind,'bash') or contains(kind,'inspect')
            or contains(kind,'ranged_load_special') then
            return false,'not_ready'
        end
        -- During ordinary firing/cooldown retain smooth target tracking; do not
        -- flash the camera gate on/off on every semi-auto cycle. The separate
        -- native trigger already owns the actual decision to submit a shot.
        return true,nil,wa.template_name
    end
end
return FireGate
