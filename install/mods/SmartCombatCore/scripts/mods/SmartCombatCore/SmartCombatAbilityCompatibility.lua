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
function M.new(player_abilities, ability_templates)
    local api = { cache={} }
    -- HOTFIX145: ask the SAME read-only native validator used by the bot
    -- inventory/ability code. A true result authorizes only the current frame.
    -- In particular wield_chain combat_ability_pressed=0 can be legal during
    -- melee although the ability interrupts the weapon. No action is stopped here.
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
