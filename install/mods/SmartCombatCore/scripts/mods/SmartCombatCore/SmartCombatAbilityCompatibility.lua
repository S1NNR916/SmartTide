-- SmartCombatCore: template-driven compatibility between ability F/G and live weapon actions.
-- Pure, read-only. Never starts/cancels an ability; unknown properties fail closed.
-- `block_weapon_actions=false` is permission for weapon use DURING an ability,
-- not proof that an ability can be started during every phase of a heavy windup.
local M = {}
local function safe_table(v) return type(v) == 'table' and v or nil end
local function safe_key(t, key)
    if type(t) ~= 'table' or type(key) ~= 'string' then return nil end
    local ok, value = pcall(function() return t[key] end)
    return ok and value or nil
end
local function find_activation(tmpl, slot)
    local meta = safe_table(tmpl and tmpl.ability_meta_data)
    local act = safe_table(meta and meta.activation)
    local metadata_input = act and act.action_input
    local actions = safe_table(tmpl and tmpl.actions)
    if not actions then return nil,'activation-actions-missing' end
    local root_keys={}
    local roots=safe_table(tmpl and tmpl.action_input_hierarchy)
    local inputs=safe_table(tmpl and tmpl.action_inputs)
    for _,node in ipairs(roots or {}) do
        local name=node.input
        local def=inputs and inputs[name]
        local first=def and type(def.input_sequence)=='table' and def.input_sequence[1]
        -- NEXT24: some native abilities (Force Field) declare the physical
        -- F/G press directly instead of the wielded-input alias. A literal
        -- root must belong to the requested slot; profile-only reads may
        -- inspect either F/G root but never authorize an input themselves.
        if type(name)=='string' and type(first)=='table'
            and first.value==true and (first.input_alias=='wielded_input_pressed'
                or ((first.input=='combat_ability_pressed' or first.input=='grenade_ability_pressed')
                    and (slot==nil or first.input==slot..'_pressed'))) then
            root_keys[name]=true
        end
    end
    -- Two native actions may share ONE valid press root: Veteran and Arbites
    -- expose aim/instant actions with identical action.start_input. This is
    -- NOT a multi-root conflict. Keep a conservative action classification.
    local action_keys={}
    local unique_root,unique_count=nil,0
    for _,action in pairs(actions) do
        if type(action)=='table' and root_keys[action.start_input] then
            local key=action.start_input
            local group=action_keys[key]
            if not group then
                group={};action_keys[key]=group
                unique_root=key;unique_count=unique_count+1
            end
            group[#group+1]=action
        end
    end
    local chosen_root
    if type(metadata_input)=='string' and action_keys[metadata_input] then
        chosen_root=metadata_input
    elseif unique_count==1 then
        chosen_root=unique_root
    else
        return nil,unique_count>1 and 'native-root-ambiguous' or 'native-root-missing'
    end
    local group=action_keys[chosen_root]
    if not group or #group==0 then return nil,'native-root-missing' end
    local selected=group[1]
    local function risk(action)
        if action.stop_current_action == true or action.auto_wield_slot ~= nil then return 4 end
        if action.block_weapon_actions == true or action.total_time == math.huge
           or action.stop_input ~= nil or action.allowed_chain_actions ~= nil then return 3 end
        if action.block_weapon_actions == false then return 1 end
        return 2
    end
    for i=2,#group do
        if risk(group[i])>risk(selected) then selected=group[i] end
    end
    return selected,#group>1 and 'native-shared-valid-root' or 'native-root-unique'
end
local function classify_action(action, action_input)
    if not action then return { mode='unknown', reason=action_input or 'no-action' } end
    local kind = tostring(action.kind or '')
    if action.stop_current_action == true or action.auto_wield_slot ~= nil then
        return { mode='interrupting', reason='native-stop-or-autowield', kind=kind }
    end
    if action.block_weapon_actions == true or action.total_time == math.huge
        or action.stop_input ~= nil or action.allowed_chain_actions ~= nil then
        return { mode='sequenced', reason='native-channel-or-chain', kind=kind }
    end
    if action.block_weapon_actions == false then
        return { mode='parallel_candidate', reason='native-does-not-block-weapon', kind=kind }
    end
    return { mode='unknown', reason='native-no-action-compatibility', kind=kind }
end
-- B18 H: selected native action equipment semantics, distinct from native
-- admission. The pinned concrete action classes and lunge state own switches.
local dedicated_slots12={combat_ability="slot_combat_ability",grenade_ability="slot_grenade_ability",
    pocketable_ability="slot_pocketable_small"}
local no_switch_kinds12={shout_aim=true,veteran_shout_aim=true,veteran_immediate_use=true,
    adamant_shout=true,ogryn_shout=true,psyker_shout=true,directional_dash_aim=true,
    targeted_dash_aim=true,activate_force_shield=true,cryptic_discharge=true,
    order_companion=true,companion_start_ability=true,servo_skull_order_target_finder=true,
    cryptic_chordclaw=true}
local quick_items12={zealot_throwing_knives="content/items/weapons/player/zealot_throwing_knives",
    broker_flash_grenade="content/items/weapons/player/grenade_quick_flash",
    broker_flash_grenade_improved="content/items/weapons/player/grenade_quick_flash"}
local function equipment_transition12(selected,template,slot,lunges)
    local dedicated=dedicated_slots12[slot]
    local destination,source
    local function add(dest,why)
        if dest==nil then return true end
        if destination and destination~=dest then return false end
        destination,source=dest,why
        return true
    end
    if selected.inventory_item_name then
        if not dedicated or not add(dedicated,"native-equip-ability-item") then return nil end
    end
    if not selected.ability_template then
        if destination then return destination,source end
        if slot=="grenade_ability" and quick_items12[selected.name]
            and quick_items12[selected.name]==selected.inventory_item_reference then
            return "none","native-quick-action-current-weapon"
        end
        return nil
    end
    if not template or type(template.actions)~="table" then return nil end
    local tweak=safe_table(selected.ability_template_tweak_data) or {}
    -- Check the entire selected native graph once per selected configuration.
    -- In particular Veteran's shared press root reaches the concrete action
    -- on release, so inspecting only the root misses its actual transition.
    local found=false
    for _,action in pairs(template.actions) do
        if type(action)~="table" then return nil end
        found=true
        local kind=action.kind
        local dest,why
        if kind=="stance_change" then
            dest=tweak.auto_wield_slot or action.auto_wield_slot
            why="native-stance-effective-auto-wield"
        elseif kind=="dauntless_syringe" and selected.name=="dauntless_syringe"
            and selected.ability_template=="dauntless_syringe_ability" and dedicated
            and selected.inventory_item_name=="content/items/weapons/player/dauntless_syringe_p1_m1"
            and action.auto_wield_slot==nil then
            dest,why=dedicated,"native-dauntless-syringe-item"
        elseif kind=="veteran_combat_ability" then
            dest=tweak.wield_secondary_slot and "slot_secondary" or nil
            why="native-veteran-concrete-wield-secondary"
        elseif kind=="cryptic_precision_stance_toggle" and selected.ability_template=="cryptic_precision_stance" then
            dest="slot_secondary";why="native-precision-inactive-start"
        elseif kind=="cryptic_chordclaw_charge" and selected.ability_template=="cryptic_chordclaw"
            and selected.inventory_item_name and dedicated=="slot_combat_ability" then
            dest=dedicated;why="native-claw-dedicated-item"
        elseif kind=="character_state_change" and action.state_name=="lunging" then
            local params=next(tweak) and tweak or action.state_params
            local lunge=safe_key(lunges,params and params.lunge_template_name)
            if not lunge then return nil end
            dest=lunge.slot_to_wield
            why="native-selected-lunge-slot"
            if dest=="slot_unarmed" and not lunge.keep_slot_wielded_on_lunge_end then
                why="native-temporary-unarmed-lunge-return"
            elseif dest=="slot_unarmed" then return nil end
        elseif not no_switch_kinds12[kind] then return nil
        elseif action.auto_wield_slot~=nil then return nil end
        if dest and dest~="slot_primary" and dest~="slot_secondary" and dest~=dedicated
            and not (dest=="slot_unarmed" and why=="native-temporary-unarmed-lunge-return") then return nil end
        if not add(dest,why) then return nil end
    end
    if not found then return nil end
    return destination or "none",source or "native-no-ordinary-slot-transition"
end
function M.new(player_abilities, ability_templates)
    local api = { cache={}, slot_cache12={} }
    local ok_lunges,lunges=pcall(require,"scripts/settings/lunge/lunge_templates")
    if not ok_lunges then lunges=nil end
    -- The selected native object and live registered lane, not the public ID
    -- alone, identify the configuration. Cache only immutable graph metadata.
    function api:equipment_transition12(ability_id,slot,ae)
        local expected=safe_key(player_abilities,ability_id)
        local selected=ae and ae:equipped_abilities()[slot]
        if not expected or not selected or selected.name~=ability_id or ae:ability_name(slot)~=ability_id then
            return nil,"native-slot-transition-unknown12"
        end
        local template=safe_key(ability_templates,selected.ability_template)
        if selected.ability_template then
            local native=ae._abilities and ae._abilities[slot.."_action"]
            if not template or not native or native.ability~=selected or native.ability_template~=template then
                return nil,"native-slot-transition-unknown12"
            end
        end
        if selected.inventory_item_name and ae:get_slot_name(slot)~=dedicated_slots12[slot] then
            return nil,"native-dedicated-slot-unverified12"
        end
        local tweak=selected.ability_template_tweak_data
        local cached=self.slot_cache12[slot]
        if cached and cached.selected==selected and cached.template==template and cached.tweak==tweak
            and cached.auto_wield==(tweak and tweak.auto_wield_slot)
            and cached.wield_secondary==(tweak and tweak.wield_secondary_slot)
            and cached.lunge==(tweak and tweak.lunge_template_name)
            and cached.item==selected.inventory_item_name and cached.reference==selected.inventory_item_reference then
            return cached.destination,cached.reason,selected,template
        end
        local destination,reason=equipment_transition12(selected,template,slot,lunges)
        self.slot_cache12[slot]=destination and {selected=selected,template=template,tweak=tweak,
            auto_wield=tweak and tweak.auto_wield_slot,wield_secondary=tweak and tweak.wield_secondary_slot,
            lunge=tweak and tweak.lunge_template_name,item=selected.inventory_item_name,
            reference=selected.inventory_item_reference,destination=destination,reason=reason} or nil
        return destination,reason or "native-slot-transition-unknown12",selected,template
    end
    -- Automation-only gate. Neither this nor the metadata classifier is a
    -- native permission check, and neither is installed on physical F/G.
    function api:automation_slot12(ability_id,slot,unit,ae,we,ws,previous,stop)
        if not unit or not ae or ae._unit~=unit or ae._is_local_unit~=true
            or not we or we._unit~=unit or we._is_local_unit~=true then
            return false,"native-slot-owner-unknown12"
        end
        local dest,reason,selected,template=self:equipment_transition12(ability_id,slot,ae)
        if not dest then return false,reason end
        local data=we._unit_data_extension
        if not data or data.is_resimulating or ae._unit_data_extension~=data then
            return false,"native-slot-owner-unknown12"
        end
        -- Only this exact active native toggle has a no-switch stop branch.
        if stop==true then
            local active=ae._ability_components and ae._ability_components[slot]
            if ability_id=="cryptic_precision_stance" and selected.ability_template=="cryptic_precision_stance"
                and active and active.active==true then return true,"native-precision-stop-no-switch12" end
            return false,"native-slot-stop-unknown12"
        end
        local inventory=data:read_component("inventory")
        local current=inventory and inventory.wielded_slot
        if current~="slot_primary" and current~="slot_secondary" then
            return false,"automation-not-ordinary-slot12"
        end
        if (dest=="slot_primary" or dest=="slot_secondary") and dest~=current then
            return false,"automation-slot-mismatch12:"..dest
        end
        local read=data:read_component("weapon_action")
        local handler=we._action_handler
        local lane=handler and handler._registered_components and handler._registered_components.weapon_action
        local weapon=we._weapons and we._weapons[current]
        local wt=weapon and weapon.weapon_template
        if not read or not lane or lane.component~=data:write_component("weapon_action")
            or handler._unit~=unit or handler._unit_data_extension~=data or handler._weapon_extension~=we
            or we._inventory_component~=inventory or we._weapon_action_component~=read
            or not wt or read.slot_name~=current or read.template_name~=wt.name
            or ws and (ws.slot~=current or ws.template~=wt or ws.action~=read
                or ws.action_context_id146~=read.action_context_id or ws.action_start_t~=read.start_t) then
            return false,"native-slot-owner-unknown12"
        end
        if previous then
            local refs=previous.refs
            if not refs or previous.destination~=dest or previous.slot~=current
                or refs.unit~=unit or refs.ability~=ae or refs.selected~=selected or refs.template~=template
                or refs.weapon~=weapon or refs.weapon_extension~=we or refs.inventory~=inventory
                or refs.data~=data or refs.handler~=handler or refs.read~=read then
                return false,"automation-slot-changed-before-commit12"
            end
            -- Ordinary-affinity plans cannot authorize an unrelated new
            -- weapon action. Dedicated items retain the native current-frame
            -- admission checks and legitimate preparation/continuation.
            if (dest=="slot_primary" or dest=="slot_secondary")
                and (previous.context~=read.action_context_id or previous.started~=read.start_t) then
                return false,"automation-slot-action-changed-before-commit12"
            end
            return true,reason
        end
        return true,reason,{destination=dest,slot=current,context=read.action_context_id,started=read.start_t,
            refs=setmetatable({unit=unit,ability=ae,selected=selected,template=template,weapon=weapon,
                weapon_extension=we,inventory=inventory,data=data,handler=handler,read=read},{__mode="v"})}
    end
    -- HOTFIX145: ask the SAME read-only native validator used by the bot
    -- inventory/ability code. A true result authorizes only the current frame.
    -- In particular wield_chain combat_ability_pressed=0 can be legal during
    -- melee although the ability interrupts the weapon. No action is stopped here.
    -- Exact no-switch branches: the native boolean validator can also accept
    -- an unrelated wield or stop-input transition. Resolve its selected action.
    local function quick_branch49(id,slot,ae,we,t,raw)
        local selected=ae and ae:equipped_abilities()[slot]
        if not selected or selected.name~=id or selected.inventory_item_reference~=quick_items12[id]
            or selected.only_uses_charges~=true or selected.usage_cost_type~="charges"
            or ae:ability_type_by_ability_name(id)~=slot then return false end
        local inv=we._inventory_component
        local equipped=inv and inv.wielded_slot
        if equipped~="slot_primary" and equipped~="slot_secondary" then return false end
        local weapon=we._weapons and we._weapons[equipped]
        local actions=weapon and weapon.weapon_template and weapon.weapon_template.actions
        local handler=we._action_handler
        local lane=handler and handler._registered_components and handler._registered_components.weapon_action
        if not actions or not lane or not lane.component then return false end
        local params=we:condition_func_params(equipped)
        if not params or params.ability_extension~=ae then return false end
        local name,settings
        local running=lane.running_action
        if running then
            local current=running:action_settings()
            local chain=current and current.allowed_chain_actions and current.allowed_chain_actions.wield
            local c=lane.component
            if not chain or type(c.start_t)~="number" or type(c.time_scale)~="number" or c.time_scale<=0 then return false end
            local elapsed=t-c.start_t
            if elapsed<0 then return false end
            local accepted
            accepted,name,settings=handler:_validate_chain_action(chain,t,elapsed,c.time_scale,actions,
                params,raw,running:running_action_state(t,elapsed))
            if not accepted then return false end
        else
            name,settings=handler:_valid_action_from_action_input(actions,"wield",t,0,params,raw)
        end
        local knife=id=="zealot_throwing_knives"
        local expected=knife and "grenade_ability_zealot_throwing_knives" or "grenade_ability_quick_flash_grenade"
        local projectile=knife and "zealot_throwing_knives" or "quick_flash_grenade"
        return name==expected and settings==actions[expected] and settings.kind=="spawn_projectile"
            and settings.start_input=="wield" and settings.consume_ability_usage_cost==true
            and settings.uninterruptible==true and settings.projectile_template.name==projectile
            and settings.ability_type_func(nil,params)==slot
            and settings.override_origin_slot_func(nil,params)==ae:ability_slot_by_ability_name(id)
    end
    function api:can_start(ability_id, slot, ability_extension, weapon_extension, fixed_t)
        local def=safe_key(player_abilities,ability_id)
        -- This shared check protects ALL archetypes. Native readiness is only
        -- meaningful for a known ability slot and a finite, current frame.
        -- Do not pass NaN/Inf or a malformed slot to a native input validator.
        if not def then return nil,'native-definition-unavailable' end
        if (slot~='combat_ability' and slot~='grenade_ability')
            or type(fixed_t)~='number' or fixed_t~=fixed_t
            or fixed_t==math.huge or fixed_t==-math.huge then
            return nil,'native-slot-or-clock-unavailable'
        end
        local extension,component,input,used
        if def.inventory_item_name or (def.inventory_item_reference and not def.ability_template) then
            extension,component,input,used=weapon_extension,'weapon_action','wield',slot..'_pressed'
        else
            local template=safe_key(ability_templates,def.ability_template)
            -- Ability metadata alone is not authorization: in some classes
            -- it refers to an obsolete input or an auxiliary aim action.
            -- Resolve the unique current native activation START from the
            -- first hierarchy tier. No legal root => no synthetic F/G.
            local native_start,why=find_activation(template,slot)
            if not native_start then
                return nil,'native-activation-unresolved:'..tostring(why)
            end
            input=native_start.start_input
            extension,component=ability_extension,slot..'_action'
        end
        if not input or not extension or type(extension.action_input_is_currently_valid)~='function' then
            return nil,'native-validator-unavailable'
        end
        local ok,result=pcall(extension.action_input_is_currently_valid,
            extension,component,input,used,fixed_t)
        if not ok or type(result)~='boolean' then return nil,'native-validator-unavailable' end
        if result and quick_items12[ability_id] then
            local checked,exact=pcall(quick_branch49,ability_id,slot,ability_extension,weapon_extension,fixed_t,used)
            if not checked then return nil,"native-quick-branch-unknown49" end
            if exact~=true then return false,"native-quick-branch-mismatch49" end
            return true,"native-quick-branch-legal49"
        end
        return result,result and 'native-action-legal145' or 'native-action-window-closed145' 
    end
    function api:profile(ability_id)
        if type(ability_id) ~= 'string' then return {mode='unknown',reason='invalid-id'} end
        local definition = safe_key(player_abilities, ability_id)
        local template_name = definition and definition.ability_template
        local template = safe_key(ability_templates, template_name)
        -- Switching archetype talents, loadout, or the equipped F/G variant
        -- may replace the ability template while keeping its public ID.
        -- Never reuse an old permissive parallel/interrupting classification.
        local cached = self.cache[ability_id]
        if cached and cached.template_object==template
            and cached.template_name==template_name then return cached.profile end
        local action, why = find_activation(template)
        local p = classify_action(action, why)
        p.ability = ability_id
        p.template = template_name
        -- Do not cache an unknown result: native script tables may become available later.
        if p.mode ~= 'unknown' then
            self.cache[ability_id]={profile=p,template_object=template,
                template_name=template_name}
        else
            self.cache[ability_id]=nil
        end
        return p
    end
    function api:allow_during_weapon_action(ability_id, weapon_action, slot)
        local p=self:profile(ability_id)
        if slot ~= 'combat_ability' and slot ~= 'grenade_ability' then return false,p end
        if not weapon_action or type(weapon_action) ~= 'table' then return false,p end
        local kind = tostring(weapon_action.kind or '')
        if kind == 'reload' or kind == 'wield' or kind == 'unwield'
            or string.find(kind,'reload',1,true) or string.find(kind,'equip',1,true) then
            return false,p
        end
        -- HOTFIX96: narrowly recognize the REAL Chordclaw charge/release
        -- action graph in 1.13.4.  A ranged shooting action is not a blanket
        -- prohibition on equipping F; native readiness, actor and geometric
        -- gates still decide whether the game can accept that input.
        -- Do NOT grant this bypass to melee windups, reloading, channeling,
        -- grenade/equipment actions or unverified F ability templates.
        if slot=='combat_ability' and ability_id=='cryptic_chordclaw'
            and string.find(kind,'shoot',1,true) ~= nil then
            local def=safe_key(player_abilities,ability_id)
            local template=safe_key(ability_templates,def and def.ability_template)
            local actions=safe_table(template and template.actions)
            local charge=safe_table(actions and actions.action_charge)
            local chain=safe_table(charge and charge.allowed_chain_actions)
            local release=safe_table(chain and chain.aim_released)
            local activated=safe_table(actions and actions.action_activate)
            local inputs=safe_table(template and template.action_inputs)
            if charge and charge.kind=='cryptic_chordclaw_charge'
                and charge.start_input=='aim_pressed'
                and release and release.action_name=='action_activate'
                and activated and activated.kind=='cryptic_chordclaw'
                and inputs and inputs.aim_pressed ~= nil then
                return true,{mode='native-claw-ranged-transition96',
                    reason='verified-claw-action-graph',ability=ability_id}
            end
        end
        return p.mode == 'parallel_candidate',p
    end
    return api
end
return M
