-- HOTFIX107: weapon-only account-wide, staged and reserve-protected empowerment.
-- Does not touch Curio acquisition/consecration or the GodRoll purchase transport.
-- One native crafting POST at a time; every POST has fresh backend ownership,
-- item, Mastery, wallet and cost verification followed by authoritative readback.
local Promise = require("scripts/foundation/utilities/promise")
local Items = require("scripts/utilities/items")
local Mastery = require("scripts/utilities/mastery")
local MasterItems = require("scripts/backend/master_items")
local CraftingSettings = require("scripts/settings/item/crafting_settings")
local MechanicusSettings = require("scripts/settings/item/crafting_mechanicus_settings")

local Weapon107 = {}
local Global60=get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_mastery_global146")
local Profiles60=get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_curio_profiles")
local ReplacementPolicy = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_godroll_replacement_policy")
-- Lua 5.1/LuaJIT exports unpack globally; Lua 5.3+ moved it to table.unpack.
local unpack_args = table.unpack or unpack
-- HOTFIX130: visible, low-volume stage telemetry even if the optional
-- verbose diagnostics switch is disabled.
local function status130(mod, message)
    if mod and type(mod.info) == "function" then
        mod:info("[WEAPON130] " .. tostring(message))
    end
end
local MIN_POWER = 0
local Safety59 = get_mod("BetterInventory"):io_dofile("BetterInventory/scripts/mods/BetterInventory/BetterInventory_cleanup_safety28")
local function h40_power_ready59(H40,mod,entry)
    if H40.trait_only_hold59(entry) and entry.strict_godroll==true
        and Safety59.h40_pending_reason34(mod,entry.character_id,entry.gear_id)==nil then return true end
    return H40.is_ready_for_empower(mod,entry.gear_id,entry.item)
end
local CHECKPOINT = 400
local MAX_OPERATIONS_PER_PASS = 64
-- HOTFIX131: the 64-operation limit is per *batch*, not per Morningstar stay.
local H40_SCAN_ITEMS_PER_BATCH = 96
local Reserve124 = get_mod("BetterInventory"):io_dofile(
    "BetterInventory/scripts/mods/BetterInventory/BetterInventory_resource_reserve124")
local FLOOR = Reserve124.floor()
local SLOT_NAMES = { "slot_primary", "slot_secondary" }
local TACTICAL_PATH = "god_stat_checker/scripts/mods/god_stat_checker/god_stat_checker_tactical_hotfix51_en"

local function weapon(item)
    return type(item) == "table" and (item.item_type == "WEAPON_MELEE" or item.item_type == "WEAPON_RANGED")
end

local function gear_id(value)
    if type(value) == "string" then return value end
    if type(value) ~= "table" then return nil end
    local id = value.gear_id or value.gearId or value.uuid
    return id ~= nil and tostring(id) or nil
end

local function finite(value)
    local n = tonumber(value)
    return n and n == n and n ~= math.huge and n ~= -math.huge and n or nil
end

local function displayed_power(item)
    if not weapon(item) or type(Items.expertise_level) ~= "function" then return nil end
    local ok, value, verified = pcall(Items.expertise_level, item, true)
    local n = ok and verified==true and finite(value) or nil
    return n and math.floor(n + 0.5) or nil
end

local function tier_source()
    if type(get_mod) ~= "function" then return nil end
    local ok, external = pcall(get_mod, "god_stat_checker")
    if not ok or type(external) ~= "table" or type(external.is_enabled) ~= "function" then return nil end
    local enabled, active = pcall(external.is_enabled, external)
    if not enabled or active ~= true or type(external.io_dofile) ~= "function" then return nil end
    local loaded, provider = pcall(external.io_dofile, external, TACTICAL_PATH)
    if loaded and type(provider) == "table" and type(provider.get) == "function" then return provider end
    return nil
end

local function tier_for(provider, entry)
    if not provider or not entry or not entry.item then return 0 end
    local ok, data = pcall(provider.get, entry.item.weapon_template, entry.archetype)
    local level = ok and data and data.tier and finite(data.tier.level) or nil
    return level and math.floor(level) or 0
end

local function higher_priority(a, b)
    if a.power ~= b.power then return a.power > b.power end
    if a.rarity ~= b.rarity then return a.rarity > b.rarity end
    if a.tier ~= b.tier then return a.tier > b.tier end
    if a.character_id ~= b.character_id then return a.character_id < b.character_id end
    return a.gear_id < b.gear_id
end

local function best_copy(left,right)
    return ReplacementPolicy.better_entry46(left,right)
end
local function canonical_ids46(state)
    local groups,used,out={},{},{}
    for _,e in ipairs(state and state.all or {}) do
        if e.strict_godroll==true and e.item and e.template and e.character_id then
            local key=tostring(e.character_id).."\0"..tostring(e.item.parent_pattern).."\0"..e.template
            local g=groups[key] or {};groups[key]=g;g[#g+1]=e
            if e.equipped then used[e.gear_id]=true end
        end
    end
    for _,g in pairs(groups) do
        local winner=#g==1 and g[1] or ReplacementPolicy.canonical43(g,used)
        if winner then out[winner.gear_id]=true end
    end
    return out
end

local function add_slot_ids(ids, loadout)
    if type(loadout) ~= "table" then return end
    for _, slot in ipairs(SLOT_NAMES) do
        local id = gear_id(loadout[slot])
        if id then ids[id] = true end
    end
end

local function read_equipped_ids(profile)
    local ids = {}
    add_slot_ids(ids, profile and profile.loadout)
    add_slot_ids(ids, profile and profile.loadout_item_ids)
    local character_id = profile and (profile.character_id or profile.characterId)
    local save = Managers and Managers.save
    if not character_id or not save or type(save.character_data) ~= "function" then
        return ids, false
    end
    local ok, data = pcall(save.character_data, save, character_id)
    if not ok or type(data) ~= "table" then return ids, false, nil end
    -- Native Items.is_favorite returns nil for an absent map. A qualified
    -- saved character record with no favorite field is an empty map.
    local favorites = data.favorite_items==nil and {} or type(data.favorite_items)=='table' and data.favorite_items or nil
    local presets = data.profile_presets
    -- No profile_presets field is a legitimate empty set for a fresh character.
    if presets~=nil and type(presets)~='table' then return ids,false,favorites end
    presets=presets or {}
    for key,preset in pairs(presets) do
        if type(preset)=='table' then
            for _,field in ipairs({'loadout','loadout_item_ids','penance_advisor_manual_weapons','penance_advisor_auto_weapons',
                'penance_advisor_manual_curios','penance_advisor_auto_curios'}) do
                if preset[field]~=nil and type(preset[field])~='table' then return ids,false,favorites end
                add_slot_ids(ids,preset[field])
            end
        elseif key~='profile_presets_version' or type(preset)~='number' then return ids,false,favorites end
    end
    if data.loadout_vault~=nil then
        if type(data.loadout_vault)~='table' or type(data.loadout_vault.entries)~='table' then return ids,false,favorites end
        for _,backup in pairs(data.loadout_vault.entries) do
            if type(backup)~='table' or type(backup.slots)~='table' then return ids,false,favorites end
            add_slot_ids(ids,backup.slots)
        end
    end
    return ids,type(favorites)=='table',favorites
end

-- A snapshot covers every backend profile AND that character's own saved presets.
-- Unlike ProfileUtils.get_profile_presets(), this works for inactive operatives.
local function snapshot(result, curio_store, build_inventory, provider, pending, mod, proof)
    if type(result) ~= "table" or type(result.profiles) ~= "table" or type(result.gear) ~= "table" then
        return nil, "incomplete_account_snapshot"
    end
    if proof and proof.scoped_family121 then
        -- This is a read-only component snapshot. Exact native rows are
        -- revalidated by projection_current119 before any selected mutation.
        local scoped={};for k,v in pairs(result) do scoped[k]=v end
        scoped.gear={}
        for id in pairs(proof.rows) do scoped.gear[id]=result.gear[id] end
        result=scoped
    end
    local all, by_id, equipped_by_mk = {}, {}, {}
    local resolved98={} -- exact identity is distinct from economic qualification
    local no_preset_data,unknown,enabled_count = 0,0,0
    local seen_owners,owner_archetypes,all_owners={},{},{}
    local coverage={ROSTER=0,GEAR_PAGINATION=0,GEAR_IDENTITY=0,NATIVE_MASTERY_TRACKS=0,
        CANONICAL_ASSIGNMENTS=0,SAVED_REFERENCES=0,PENDING_MUTATIONS=0,PROGRESSION_LINKS=0,
        STORE_OFFERS="NOT_EVALUATED_HERE",TRAIT_TARGETS="SEPARATE_TRAIT_OWNER"}
    local details={}
    local function gap(kind,reason,owner,family)
        coverage[kind]=coverage[kind]+1
        if #details<24 then details[#details+1]={kind=kind,reason=reason,owner=owner,family=family} end
    end
    if result.owner_scoped66 then gap('ROSTER','OWNER_ONLY_SNAPSHOT') end
    -- Index only exact raw owner aliases once. Ownerless/unknown rows are
    -- still independently audited in the account-wide coverage pass below.
    local rows96={}
    for key,raw in pairs(result.gear) do
        if type(raw)=='table' then
            local first,second=raw.characterId,raw.character_id
            if proof and not first and not second then first=proof.weapons[key] end
            if first then local id=tostring(first);rows96[id]=rows96[id] or {};rows96[id][key]=raw end
            if second and second~=first then local id=tostring(second);rows96[id]=rows96[id] or {};rows96[id][key]=raw end
        end
    end
    for ordinal, profile in ipairs(result.profiles) do
        local character_id = profile and (profile.character_id or profile.characterId)
        if not character_id then gap('ROSTER','OWNER_IDENTITY_UNKNOWN',ordinal)
        elseif all_owners[tostring(character_id)] then gap('ROSTER','DUPLICATE_OWNER',ordinal)
        else all_owners[tostring(character_id)]=ordinal end
        if character_id and (not mod or Profiles60.profile_is_enabled(mod,profile)==true) then
            character_id = tostring(character_id)
            enabled_count=enabled_count+1
            -- Duplicate roster identity is tracked above, not as a gear fault.
            seen_owners[character_id]=true
            local equipped, presets_ok, favorites = read_equipped_ids(profile)
            if not presets_ok then no_preset_data=no_preset_data+1;gap('SAVED_REFERENCES','PRESET_OR_FAVORITE_READ_UNVERIFIED',ordinal) end
            local inventory = build_inventory(curio_store, result, character_id,nil,rows96[character_id] or {},proof)
            local archetype = profile.archetype
            archetype = type(archetype) == "table" and archetype.name or archetype
            owner_archetypes[character_id]=archetype
            if type(archetype)~="string" then gap('ROSTER','ARCHETYPE_UNVERIFIED',ordinal) end
            if type(inventory)~='table' or not inventory.profile or type(inventory.all)~='table' then
                gap('GEAR_IDENTITY','OWNER_INVENTORY_UNVERIFIED',ordinal)
            elseif inventory.physical_complete100==false
                or inventory.physical_complete100==nil and inventory.complete80==false then
                gap('GEAR_IDENTITY','OWNER_INVENTORY_INCOMPLETE80',ordinal)
            end
            for _, entry in ipairs(inventory and inventory.all or {}) do
                local item = entry.item
                local id = tostring(entry.gear_id)
                local power
                if entry.power_verified98~=nil then
                    if entry.power_verified98==true then power=finite(entry.item_level) end
                else power=displayed_power(item) end
                if weapon(item) then
                    local family=type(item.parent_pattern)=='string' and item.parent_pattern or 'UNKNOWN'
                    if type(entry.gear_id)=='string' and entry.raw98 and rawget(item,'__gear_id')==id then
                        if resolved98[id]~=nil then resolved98[id]=false
                        else resolved98[id]={entry=entry,owner=character_id} end
                    end
                    if not power or type(entry.verdict)~='table' or not entry.gear_id then
                        gap('GEAR_IDENTITY',entry.grade_reason98 or 'POWER_OR_FIVE_STAT_VERDICT_UNVERIFIED',ordinal,family)
                    end
                    if pending and pending[id] then gap('PENDING_MUTATIONS','PENDING_REPLACEMENT',ordinal,family) end
                end
                if weapon(item) and power then
                    local current = {
                        gear_id = id, character_id = character_id, item = item,
                        profile = profile, archetype = archetype, power = power,
                        rarity = tonumber(item.rarity) or 0, template = item.weapon_template,
                        equipped = equipped[id] == true, presets_verified = presets_ok,
                        favorite_verified = type(favorites)=='table',
                        favorite = type(favorites)=='table' and favorites[id]==true or false,
                        shared119=proof and proof.weapons[id]~=nil or false,
                        locked = entry.locked==true or proof and proof.weapons[id]~=nil or false,
                        quality61 = entry.quality,
                        native_item61 = entry,
                        -- A nil verdict is NOT a negative GodRoll verdict.
                        verdict_verified = type(entry.verdict)=='table',
                        ordinary60 = type(entry.verdict)=='table' and entry.verdict.status=='not_god'
                            and entry.verdict.better_mark==nil and entry.quality~=nil,
                        strict_godroll = type(entry.verdict) == "table"
                            and entry.verdict.status == "god" and tonumber(entry.verdict.matched_index) == 1,
                        alternative_godroll = type(entry.verdict)=='table'
                            and (entry.verdict.status=='god_alt' or entry.verdict.status=='god' and tonumber(entry.verdict.matched_index) ~= 1),
                        projected_godroll = type(entry.verdict)=='table' and entry.verdict.better_mark~=nil,
                        saved_loadout = equipped[id] == true,
                        donor = type(entry.verdict)=='table' and entry.verdict.better_mark~=nil,
                        pending_replacement = pending and pending[id]==true or false,
                    }
                    current.tier = tier_for(provider, current)
                    all[#all + 1] = current
                    if by_id[id] then gap('GEAR_IDENTITY','DUPLICATE_PHYSICAL_GEAR',ordinal,item.parent_pattern) end
                    by_id[id] = current
                    if current.equipped then
                        local by_mark = equipped_by_mk[character_id] or {}
                        equipped_by_mk[character_id] = by_mark
                        if type(current.template) == "string" then by_mark[current.template] = true end
                    end
                end
            end
        end
    end
    -- Native gear includes account-owned cosmetics and other non-weapons.
    -- A resolved non-weapon is not a missing weapon owner. Unresolved data
    -- still holds the paid frontier; never infer type from an opaque ID.
    local definitions_ok,definitions=pcall(MasterItems.get_cached)
    local classify=definitions_ok and type(definitions)=='table' and curio_store.known_non_weapon80
    for key,raw in pairs(result.gear) do
        local owner=type(raw)=='table' and (raw.characterId or raw.character_id)
        if proof and not owner then owner=proof.weapons[key] end
        local ordinal=owner and all_owners[tostring(owner)]
        local alias=type(raw)=='table' and raw.character_id
        local conflict=type(raw)=='table' and raw.characterId and alias and raw.characterId~=alias
        if not owner or seen_owners[tostring(owner)] or not ordinal or conflict and (seen_owners[tostring(alias)] or not all_owners[tostring(alias)]) then
            local id=type(raw)=='table' and (raw.uuid or raw.gear_id or raw.gearId or key)
            local existing=type(id)=='string' and by_id[id]
            local witnessed=existing and rawget(existing.item,'__gear')
            local identity=type(id)=='string' and resolved98[id]
            local exact_identity=identity and not conflict and identity.owner==tostring(owner)
                and identity.entry.raw98==raw and rawget(identity.entry.item,'__gear_id')==id
                and rawget(identity.entry.item,'__temp_overrides')==nil
            local exact=exact_identity or existing and not conflict and existing.character_id==tostring(owner)
                and (witnessed==raw or mod and type(mod.penance_same_gear97)=='function' and mod.penance_same_gear97(witnessed,raw))
                and rawget(existing.item,'__gear_id')==id and rawget(existing.item,'__temp_overrides')==nil
            local nonweapon=classify and classify(raw,definitions)
            if conflict and not nonweapon then
                gap('GEAR_IDENTITY','CONFLICTING_OWNER_FIELDS96',ordinal)
            elseif not exact and not nonweapon then
                local ok,item,resolved=pcall(curio_store.godroll_resolve_gear_item,raw,key)
                if not ok or not item or not resolved or type(item.item_type)~='string' then
                    gap('GEAR_IDENTITY','NATIVE_MASTER_ITEM_UNRESOLVED',ordinal)
                elseif weapon(item) then
                    if conflict then gap('GEAR_IDENTITY','CONFLICTING_OWNER_FIELDS96',ordinal,item.parent_pattern)
                    elseif not owner or not ordinal then gap('ROSTER','WEAPON_OWNER_NOT_IN_ROSTER',ordinal,item.parent_pattern)
                    elseif not by_id[tostring(resolved)] or by_id[tostring(resolved)].character_id~=tostring(owner) then
                        gap('GEAR_IDENTITY','WEAPON_MISSING_FROM_OWNER_VIEW',ordinal,item.parent_pattern)
                    end
                end
            end
        end
    end
    local state={proof119=proof,all=all,by_id=by_id,equipped_by_mk=equipped_by_mk,preset_gaps=no_preset_data,
        enabled_owners60=seen_owners,enabled_count60=enabled_count,owner_archetypes60=owner_archetypes}
    local links,link_reason=Safety59.progression_links61(mod)
    state.progression_links61=links or {};state.link_reason61=link_reason
    if mod and not links then gap('PROGRESSION_LINKS',tostring(link_reason or 'LINK_READ_UNAVAILABLE')) end
    local craft_pending,craft_known
    if mod then craft_pending,craft_known=Safety59.weapon107_pending79(mod) end
    if mod and (not craft_known or craft_pending) then gap('PENDING_MUTATIONS','KEEPER_CRAFT_RECEIPT_PENDING79') end
    for _,e in ipairs(all) do
        local role,link=Safety59.progression_role71(links,e.character_id,e.gear_id)
        e.linked_reserved72=link~=nil and link.linked72~=nil or role=='OWNER_CONFLICT' or role=='TERMINAL'
        if craft_pending and e.gear_id==craft_pending.gear_id then e.pending_replacement=true end
    end
    state.canonical_ids60=canonical_ids46(state)
    -- An unresolved canonical choice is not evidence that the Mk is complete.
    local covered={}
    for _,e in ipairs(all) do
        if state.canonical_ids60[e.gear_id] then covered[e.character_id.."\0"..tostring(e.template)]=true end
    end
    for _,e in ipairs(all) do
        if e.strict_godroll and not covered[e.character_id.."\0"..tostring(e.template)] then
            gap('CANONICAL_ASSIGNMENTS','NO_VERIFIED_KEEPER',all_owners[e.character_id],e.item.parent_pattern)
        end
    end
    if enabled_count==0 then gap('ROSTER','NO_ENABLED_OWNERS') end
    for kind,count in pairs(coverage) do if type(count)=='number' then unknown=unknown+count end end
    state.coverage66,state.coverage_details66=coverage,details
    state.scan_complete60=enabled_count>0 and unknown==0
    state.unknown60=unknown
    return state
end

local function eligible(snapshot_data, target)
    local out={}
    if type(target)~='number' then return out end
    for _,e in ipairs(snapshot_data.all) do
        if snapshot_data.canonical_ids60[e.gear_id] and e.presets_verified and not e.pending_replacement and not e.linked_reserved72
            and (e.power<target or target>=400 and e.rarity<5) then out[#out+1]=e end
    end
    table.sort(out,function(a,b)
        if a.power~=b.power then return a.power<b.power end
        return higher_priority(a,b)
    end)
    return out
end

local function validate_costs(raw)
    if type(raw)~='table' or #raw==0 or #raw>32 then return nil end
    local sum={credits=0,plasteel=0,diamantine=0}
    local count=0
    for k,c in pairs(raw) do
        if type(k)~='number' or k<1 or k>#raw or k~=math.floor(k)
            or type(c)~='table' or sum[c.type]==nil then return nil end
        local value=finite(c.amount)
        if not value or value<0 or value~=math.floor(value) then return nil end
        sum[c.type]=sum[c.type]+value
        if sum[c.type]>9007199254740991 then return nil end
        count=count+1
    end
    if count~=#raw then return nil end
    return sum
end

local function can_spend(wallet,total)
    return Reserve124.can_spend_for(wallet,total,'RESERVE_STANDARD')
end

local function max_available_power(mastery_data)
    if type(mastery_data) ~= "table" or not next(mastery_data) then return nil, nil end
    local ok_current, current = pcall(Mastery.get_current_expertise_cap, mastery_data)
    local ok_max, maximum = pcall(Mastery.get_max_expertise_cap, mastery_data)
    current = ok_current and finite(current) or nil
    maximum = ok_max and finite(maximum) or nil
    local ok_game, game_max = pcall(Items.max_expertise_level)
    game_max = ok_game and finite(game_max) or 500
    if not current or not maximum or maximum <= 0 or not game_max then return nil, nil end
    -- Future game releases may raise the weapon cap above 500.
    return current, math.max(game_max, maximum)
end

local function empowerment_costs(item, from, target, mastery_cap, ultimate)
    -- Native Hadron calculation: +10 displayed Power == +1 internal Expertise;
    -- startCost keys are the floor of internal Expertise to a multiple of ten.
    local recipes = MechanicusSettings and MechanicusSettings.recipes
    local recipe = recipes and recipes.upgrade_expertise
    if not recipe or type(recipe.get_costs) ~= "function" then return nil end
    local ok, raw = pcall(recipe.get_costs, { item = item }, {
        expertise_data = { start = from, current = target,
            max_available = mastery_cap, max = ultimate }
    })
    return ok and validate_costs(raw) and raw or nil
end

local function rarity_costs(item)
    local recipes = CraftingSettings and CraftingSettings.recipes
    local recipe = recipes and recipes.upgrade_item
    if not recipe or type(recipe.is_valid_item) ~= "function" or type(recipe.get_costs) ~= "function" then return nil end
    local valid, allowed = pcall(recipe.is_valid_item, item)
    if not valid or allowed ~= true then return nil end
    local ok, costs = pcall(recipe.get_costs, { item = item })
    return ok and validate_costs(costs) and costs or nil
end

-- Distinguish real context/character loss from authority revocation. The
-- combined legacy STOP obscured stable hub failures in the 17 Nov LIVE log.
local function context_invalid_reason(mod,token,deps,starting_character)
    if type(deps)~="table" or type(deps.context_is_current)~="function" then
        return "ACCOUNT_AUTHORITY_UNAVAILABLE"
    end
    local ok,valid=pcall(deps.context_is_current,mod,token)
    if not ok or valid~=true then return "CONTEXT_CHANGED" end
    local character_ok,character=pcall(deps.current_character_id)
    if not character_ok or character==nil then return "CHARACTER_CONTEXT_UNAVAILABLE" end
    if tostring(character)~=starting_character then return "CHARACTER_CHANGED" end
    if type(deps.continue_authorized)=="function" then
        local authority_ok,authority=pcall(deps.continue_authorized,mod,token)
        if not authority_ok then return "ACCOUNT_AUTHORITY_UNAVAILABLE" end
        if authority~=true then return "ACCOUNT_AUTHORITY_REVOKED" end
    end
    return nil
end
local function check_context(mod,token,deps,starting_character)
    return context_invalid_reason(mod,token,deps,starting_character)==nil
end

-- Operates only on a current server-backed gear ID. A saved preset is not
-- edited: empowering an item leaves the gear ID stable in every referencing set.
local function run_batch(mod, token, curio_store, deps)
    if not mod or mod:get("automatic_curio_godroll_auto_empower") ~= true then
        return Promise.resolved({ steps = 0, disabled = true })
    end
    -- Only the verified, settled store purchase queue or the expressly
    -- authorized consumed-rotation HUB lane can set this flag.  The normal
    -- cleanup-only/external reward pass never enables Weapon107.
    if deps.purchase_phase_complete ~= true and deps.owned_wave65~=true then
        status130(mod, "SKIP reason=purchase_phase_pending")
        return Promise.resolved({ steps = 0, purchase_phase_pending = true })
    end
    status130(mod, "START mode=owned_strict_godroll reserve=50000/2500/2500 H40="
        .. tostring(mod:get("h40_auto_craft117_enabled") == true))
    local starting_character = tostring(deps.current_character_id() or "")
    if starting_character == "" then return Promise.resolved({ steps = 0, missing_character = true }) end
    local provider = tier_source()
    local budget = 0
    local max_steps=deps.owned_wave65 and 1 or MAX_OPERATIONS_PER_PASS
    local failures = {}
    local halt_reason = nil
    local summary = { steps = 0, equipped = 0, checkpoint = 0, inventory = 0,
        deferred = 0, reserve_deferred = 0, mastery_deferred = 0,
        h40_deferred = 0, inventory_deferred = false, checkpoint_results={},deferred_gear_ids34={},
        tier_source = provider and "god_stat_checker" or "power_only" }
    local function log(message)
        if type(deps.log_diagnostic) == "function" then
            deps.log_diagnostic(mod, "[WEAPON107] " .. tostring(message))
        end
    end
    local function fresh_snapshot()
        if not check_context(mod, token, deps, starting_character) then
            return Promise.resolved(nil, "context_changed")
        end
        local epoch=deps.partial_power67 and mod.physical_epoch109()
        if deps.partial_power67 and not epoch then return Promise.resolved(nil,'CRAFT_EPOCH_UNKNOWN109') end
        return deps.fetch_all_profiles():next(function(result)
            if not check_context(mod, token, deps, starting_character) then return nil, "context_changed" end
            if not deps.partial_power67 then return snapshot(result,curio_store,deps.build_inventory,provider,deps.pending_weapon_targets(),mod) end
            if not mod.physical_live110(epoch) then return nil,'CRAFT_EPOCH_CHANGED109' end
            return mod.physical_roster_read111(epoch,result,deps.menu_scope and function(p) return deps.menu_scope.read88(p,'keeper_roster111') end or nil):next(function(raw)
                local roster=mod.physical_roster109(epoch,raw)
                if not roster then return nil,'CRAFT_ROSTER_UNKNOWN109' end
                local state=snapshot(raw,curio_store,deps.build_inventory,provider,deps.pending_weapon_targets(),mod)
                if state then state.raw109=raw.gear;state.roster109=roster;state.epoch109=epoch end
                return state
            end)
        end)
    end
    local mastery_cache = {}
    local mastery_reasons100
    local active_plan
    local function frontier(state)
        local plan,why=Global60.plan(mastery_cache,state and state.all,nil,state,starting_character,
            deps.partial_power67 and 'POWER_ONLY67' or nil,mastery_reasons100)
        if deps.partial_power67 and plan and type(plan.target)~='number' then return nil,'POWER_SCOPE_REPLAN_REQUIRED68' end
        return plan,why
    end
    local function admitted67(plan,id,owner)
        if not plan or type(plan.power)~='table' then return false end
        if (plan.partial67 or deps.partial_power67) and owner~=starting_character then return false end
        for _,entry in ipairs(plan.power) do
            if entry.gear_id==id and entry.character_id==owner and entry.strict_godroll==true
                and entry.presets_verified and not entry.locked and not entry.pending_replacement and not entry.linked_reserved72 then return true end
        end
        return false
    end
    local function owner_wallet79(owner,cost)
        if type(deps.owner_wallet79)~='function' then return Promise.resolved(nil) end
        return deps.owner_wallet79(owner):next(function(wallet)
            if type(wallet)~='table' or type(wallet.scope62)~='table' then return nil end
            for kind in pairs(FLOOR) do
                local scope=wallet.scope62[kind]
                if scope~='account' and scope~=owner then return nil end
                -- Native StoreService.on_crafting_done updates the active
                -- wallet cache. Nonlocal character currency is not safe here.
                if cost[kind]>0 and scope~='account' and (deps.menu_scope or owner~=starting_character) then return nil end
            end
            return wallet
        end)
    end
    local function exact_keeper79(entry,r)
        return entry and entry.character_id==r.character_id and entry.gear_id==r.gear_id
            and entry.strict_godroll==true and entry.template==r.template and entry.item.parent_pattern==r.pattern
            and (entry.item.name or entry.item.id)==r.master
            and entry.power==r.target_power and entry.rarity==r.target_rarity
    end
    local function native_snapshot79()
        local gear=Managers and Managers.data_service and Managers.data_service.gear
        if not gear or type(gear.invalidate_gear_cache)~='function' then return Promise.resolved(nil) end
        gear:invalidate_gear_cache()
        return fresh_snapshot()
    end
    local function settle_keeper79(r)
        if type(r)~='table' or r.status~='CRAFT_ACKNOWLEDGED79' or type(r.cost)~='table'
            or type(r.scope)~='table' or not check_context(mod,token,deps,starting_character) then return Promise.resolved(nil) end
        return native_snapshot79():next(function(after)
            local checked=after and after.by_id[r.gear_id]
            if not exact_keeper79(checked,r) then return nil end
            local serial=type(mod.penance_inventory_generation67)=='function' and mod.penance_inventory_generation67()
            return owner_wallet79(r.character_id,r.cost):next(function(wallet)
                if not wallet or not table.equals(wallet.scope62,r.scope) or not check_context(mod,token,deps,starting_character)
                    or serial==nil or serial~=mod.penance_inventory_generation67() then return nil end
                if r.before_wallet then
                    for kind,amount in pairs(r.cost) do
                        if amount>0 and wallet[kind]~=r.before_wallet[kind]-amount then return nil end
                    end
                end
                if not Safety59.weapon107_transition79(mod,r,nil) then return nil end
                status130(mod,'KEEPER_CRAFT79 state=ACK_TARGET_WALLET_READBACK_SETTLED')
                return checked
            end)
        end)
    end
    local function step_on_item(candidate, phase)
        local id, character_id = candidate.gear_id, candidate.character_id
        local wave=active_plan and (active_plan.waves and active_plan.waves[id] or active_plan.target)
        if type(wave)~='number' then return Promise.resolved('no_power_wave') end
        local function next_step()
            if halt_reason then return Promise.resolved(halt_reason) end
            if budget >= max_steps then return Promise.resolved("pass_limit") end
            return fresh_snapshot():next(function(state, failure)
                if not state then return failure or "snapshot_missing" end
                local item = state.by_id[id]
                if not item or item.character_id ~= character_id or not weapon(item.item) then return "item_changed" end
                if item.power < MIN_POWER then return "below_minimum" end
                if item.strict_godroll ~= true then return "not_strict_godroll" end
                if not canonical_ids46(state)[id] then return "surplus_canonical46" end
                local latest=frontier(state)
                if not latest or (latest.waves and latest.waves[id] or latest.target)~=wave or not admitted67(latest,id,character_id) or item.pending_replacement or item.linked_reserved72 or not item.presets_verified then
                    return 'wave_or_ownership_changed'
                end
                if Safety59.h40_pending_reason34(mod,character_id,id)~=nil then return 'native_mutation_pending' end
                if type(mod.progression_mastery_read67)~='function' then return 'STRICT_MASTERY_READ_UNKNOWN67' end
                return mod.progression_mastery_read67(item.item.parent_pattern):next(function(data)
                    local track=Global60.analyze(data,wave)
                    if not track or track.status~='CAP_READY' then return 'STRICT_CURRENT_WAVE_CAP_UNVERIFIED68' end
                    mastery_cache[item.item.parent_pattern]=data
                    local mastery_cap, ultimate = max_available_power(data)
                    if not mastery_cap or not ultimate then return "mastery_unavailable" end
                    local stage_target=math.min(wave,ultimate)
                    local costs,method,args
                    if wave>=400 and item.power>=stage_target and item.rarity<5 then
                        costs=rarity_costs(item.item)
                        method="upgrade_weapon_rarity";args={id,costs}
                    elseif item.power<stage_target then
                        local multiplier_ok,multiplier=pcall(Items.get_expertise_multiplier)
                        multiplier=multiplier_ok and finite(multiplier) or nil
                        if not multiplier or multiplier<=0 then return 'multiplier_unavailable' end
                        local target=math.min(item.power+multiplier,stage_target,mastery_cap)
                        if target<=item.power then return 'mastery_cap' end
                        if target%multiplier~=0 then return 'native_expertise_target_unverified' end
                        costs=empowerment_costs(item.item,item.power,target,mastery_cap,ultimate)
                        method="add_weapon_expertise";args={id,target/multiplier,costs}
                    else return 'done' end
                    local amounts = validate_costs(costs)
                    if not amounts then return "cost_unavailable" end
                    -- Re-fetch gear, re-quote the exact native next step, then
                    -- read the correct owner wallet last under the same lease.
                    return native_snapshot79():next(function(confirm)
                        local check=confirm and confirm.by_id[id]
                        if not check or check.character_id~=character_id or not check.strict_godroll
                            or not canonical_ids46(confirm)[id] or check.power~=item.power or check.rarity~=item.rarity
                            or check.template~=item.template or check.item.parent_pattern~=item.item.parent_pattern
                            or (check.item.name or check.item.id)~=(item.item.name or item.item.id)
                            or check.locked or not check.presets_verified or check.pending_replacement or check.linked_reserved72 then return 'changed_before_post' end
                        local latest=frontier(confirm)
                        if not latest or (latest.waves and latest.waves[id] or latest.target)~=wave or not admitted67(latest,id,character_id)
                            or Safety59.h40_pending_reason34(mod,character_id,id)~=nil then return 'wave_or_mutation_changed_before_post' end
                        local generation=type(mod.penance_inventory_generation67)=='function' and mod.penance_inventory_generation67()
                        local economic=mod._bi_economic_revision53
                        if generation==nil then return 'native_generation_unknown79' end
                        local function qualified79()
                            return check_context(mod,token,deps,starting_character) and generation==mod.penance_inventory_generation67()
                                and economic==mod._bi_economic_revision53
                                and not (mod.native_claim_priority76 and mod.native_claim_priority76())
                        end
                        return mod.progression_mastery_read67(check.item.parent_pattern):next(function(actual)
                            local track=Global60.analyze(actual,wave)
                            local cap,max=max_available_power(actual)
                            if not qualified79() or not track or track.status~='CAP_READY' or cap~=mastery_cap or max~=ultimate then return 'native_cap_changed79' end
                            local target_power=method=='add_weapon_expertise' and args[2]*Items.get_expertise_multiplier() or check.power
                            local target_rarity=method=='upgrade_weapon_rarity' and check.rarity+1 or check.rarity
                            local live=method=='upgrade_weapon_rarity' and rarity_costs(check.item)
                                or method=='add_weapon_expertise' and empowerment_costs(check.item,check.power,target_power,cap,max)
                            local quote=validate_costs(live)
                            if not quote or not table.equals(quote,amounts) then return 'native_quote_changed79' end
                            return owner_wallet79(character_id,quote):next(function(wallet)
                                if not qualified79() or not wallet then return 'owner_wallet_unknown79' end
                                if not can_spend(wallet,quote) then
                                    summary.reserve_observations=summary.reserve_observations or {}
                                    local observation={gear_id=id,character=character_id,phase=phase,operation=method,
                                        category='CURRENCY_SPENDING_OPERATION',wallet={},cost={},floor={}}
                                    for kind,minimum in pairs(FLOOR) do
                                        observation.wallet[kind]=finite(wallet[kind]);observation.cost[kind]=quote[kind];observation.floor[kind]=minimum
                                    end
                                    summary.reserve_observations[#summary.reserve_observations+1]=observation
                                    return 'reserve'
                                end
                                local scope109
                                if deps.partial_power67 then
                                    scope109={epoch=confirm.epoch109,roster=confirm.roster109,profile=check.profile,
                                        id=id,owner=character_id,totals=quote,wallet_scope=wallet.scope62,pattern=check.item.parent_pattern}
                                    local conflict=mod.paid_keeper109(check,scope109,confirm.raw109)
                                    if conflict then return conflict end
                                end
                                local crafting=Managers and Managers.data_service and Managers.data_service.crafting
                                if not crafting or type(crafting[method])~='function' then return 'crafting_api_missing' end
                                local prior,known,save_account,account=Safety59.weapon107_pending79(mod)
                                local master=check.item.name or check.item.id
                                if not known or prior or type(master)~='string' or type(check.template)~='string' then return 'keeper_journal_unknown79' end
                                local r={operation='WEAPON107',status='CRAFT_PENDING79',account=account,save_account=save_account,
                                    gear_id=id,character_id=character_id,pattern=check.item.parent_pattern,template=check.template,master=master,
                                    before_power=check.power,before_rarity=check.rarity,target_power=target_power,target_rarity=target_rarity,
                                    wave=wave,method=method,cost=quote,scope=table.clone(wallet.scope62),
                                    before_wallet={credits=wallet.credits,plasteel=wallet.plasteel,diamantine=wallet.diamantine}}
                                if deps.begin_owned and not deps.begin_owned('OWNED_KEEPER_POWER') then return 'owner_retired_before_intent' end
                                if not Safety59.weapon107_transition79(mod,nil,r) then halt_reason='keeper_intent_unverified79';return halt_reason end
                                local held=scope109 and mod.paid_keeper109(check,scope109,confirm.raw109)
                                if not qualified79() or Managers.data_service.crafting~=crafting or held then
                                    if not Safety59.weapon107_transition79(mod,r,nil,true) then halt_reason='keeper_undispatched_fence79';return halt_reason end
                                    return held or 'context_changed_before_dispatch79'
                                end
                                args[#args]=live
                                local function dispatch() return deps.call_method(crafting,crafting[method],unpack_args(args)) end
                                local native
                                if deps.menu_scope then native=deps.menu_scope.dispatch(dispatch)
                                elseif scope109 then native=mod.dispatch_disposal109(dispatch)
                                else native=dispatch() end
                                return native:next(function(result)
                                    local items=type(result)=='table' and result.items
                                    local response=type(items)=='table' and #items==1 and items[1]
                                    local raw=type(response)=='table' and response.gear
                                    local ack=type(raw)=='table' and (gear_id(raw) or gear_id(response))==id
                                        and (not gear_id(response) or gear_id(response)==id)
                                        and tostring(raw.characterId or raw.character_id or '')==character_id
                                    if ack then for k in pairs(items) do if k~=1 then ack=false;break end end end
                                    if not ack then halt_reason='backend_result_uncertain';return halt_reason end
                                    local confirmed=table.clone(r);confirmed.status='CRAFT_ACKNOWLEDGED79'
                                    if not Safety59.weapon107_transition79(mod,r,confirmed) then halt_reason='keeper_ack_unverified79';return halt_reason end
                                    deps.refresh_after_mutation()
                                    return settle_keeper79(confirmed):next(function(checked)
                                        if not checked then halt_reason='readback_unconfirmed';return halt_reason end
                                        budget=budget+1;summary.steps=budget
                                        if phase=='equipped' or phase=='equipped_high' then summary.equipped=summary.equipped+1
                                        elseif phase=='checkpoint' then summary.checkpoint=summary.checkpoint+1
                                        else summary.inventory=summary.inventory+1 end
                                        return next_step()
                                    end)
                                end):catch(function()
                                    halt_reason='backend_result_uncertain';return halt_reason
                                end)
                            end)
                        end)
                    end)
                end)
            end)
        end
        return next_step():next(function(reason)
            if reason == 'reserve' then summary.reserve_deferred=summary.reserve_deferred+1 end
            if reason~='done' and reason~='pass_limit' and reason~='reserve' and reason~='surplus_canonical46' then
                summary.pending_evidence79=(summary.pending_evidence79 or 0)+1
            end
            if reason == "mastery_cap" or reason == "mastery_unavailable" or reason=='STRICT_CURRENT_WAVE_CAP_UNVERIFIED68' or reason=='native_cap_changed79' then
                summary.mastery_deferred = summary.mastery_deferred + 1
            end
            if reason == "h40_2plus2_pending" or reason == "h40_2plus2_changed"
                or reason == "h40_changed_before_post" then
                summary.h40_deferred = summary.h40_deferred + 1
            end
            if reason ~= "done" and reason ~= "pass_limit" and reason ~= "context_changed" then
                summary.deferred = summary.deferred + 1
                summary.deferred_gear_ids34[id]=true
                if not failures[id .. ":" .. phase] then
                    failures[id .. ":" .. phase] = true
                    status130(mod,string.format("KEEPER_DEFERRED phase=%s Mk=%s Power=%d rarity=%s reason=%s",
                        tostring(wave),tostring(candidate.template),candidate.power,tostring(candidate.rarity),tostring(reason)))
                end
            end
            return reason
        end):catch(function(error)
            summary.deferred = summary.deferred + 1
            summary.deferred_gear_ids34[id]=true
            halt_reason = halt_reason or "unexpected_step_error"
            log("deferred phase=" .. tostring(phase) .. " ID=" .. tostring(id) .. " exception=" .. tostring(error))
            return "error"
        end)
    end
    local function run_wave()
        local prior,known=Safety59.weapon107_pending79(mod)
        if not known then halt_reason='keeper_journal_unknown79';return Promise.resolved() end
        if prior then
            if prior.status~='CRAFT_ACKNOWLEDGED79' then halt_reason='backend_result_uncertain';return Promise.resolved() end
            return settle_keeper79(table.clone(prior)):next(function(checked)
                if not checked then halt_reason='readback_unconfirmed';return end
                return run_wave()
            end)
        end
        return fresh_snapshot():next(function(state,reason)
            if not state or state.scan_complete60~=true and not deps.partial_power67 then
                summary.inventory_deferred=true;summary.mastery_deferred=summary.mastery_deferred+1
                status130(mod,'GLOBAL_SCAN_COVERAGE=INCOMPLETE REMAINING_BLOCKER='..tostring(reason or 'inventory_or_presets_unknown'))
                return
            end
            local service=Managers and Managers.data_service and Managers.data_service.mastery
            if not service or type(service.get_all_masteries)~='function' then
                summary.mastery_deferred=summary.mastery_deferred+1;return
            end
            return mod.progression_mastery_tracks68(Global60.required_families96(state)):next(function(tracks)
                if not check_context(mod,token,deps,starting_character) or type(tracks)~='table' then summary.mastery_deferred=summary.mastery_deferred+1;return end
                -- A missing fresh record cannot inherit the prior pass's cap.
                mastery_cache={}
                mastery_reasons100=(type(mod.progression_track_reasons100)=='function' and mod.progression_track_reasons100(tracks) or nil)
                for pattern,data in pairs(tracks) do mastery_cache[pattern]=data end
                local plan,why=frontier(state)
                if not plan then
                    summary.mastery_deferred=summary.mastery_deferred+1
                    -- Report the current native reason for each relevant family;
                    -- an absent cap record and a verified XP/claim obligation
                    -- must not be interpreted as the same terminal condition.
                    local families={}
                    for pattern in pairs(Global60.required_families96(state)) do
                        local step,reason=Global60.analyze(mastery_cache[pattern])
                        families[#families+1]=pattern..':'..(step and (step.status..':cap='..tostring(step.current_cap)
                            ..':next='..tostring(step.required_cap or step.stage)..':xp='..tostring(step.missing_xp))
                            or tostring(mastery_reasons100 and mastery_reasons100[pattern] or reason or 'TRACK_NOT_OBSERVED'))
                    end
                    table.sort(families)
                    status130(mod,'GLOBAL_SCAN_COVERAGE=INCOMPLETE REMAINING_BLOCKER='..tostring(why)..' NATIVE_FAMILY_STATE='..table.concat(families,','));return
                end
                active_plan=plan;summary.active_wave60=plan.current_stage;summary.total_items=#state.all
                status130(mod,string.format('ACTIVE_WAVE=%s GLOBAL_SCAN_COVERAGE=%s families=%d power=%d xp=%d claims=%d deferred=%d',
                    plan.current_stage,plan.coverage,plan.total,#plan.power,#plan.candidates,#plan.claims,#plan.deferred))
                if #plan.candidates+#plan.claims+#plan.deferred>0 then summary.mastery_deferred=summary.mastery_deferred+1 end
                local chain=Promise.resolved()
                for _,candidate in ipairs(plan.partial67 and plan.power or eligible(state,plan.target)) do
                    local entry=candidate
                    chain=chain:next(function()
                        if halt_reason or budget>=max_steps or not check_context(mod,token,deps,starting_character) then return end
                        return step_on_item(entry,plan.current_stage)
                    end)
                end
                -- Traits never authorize early Power or block unresolved trait-only profiles.
                -- Run the existing owner only after all Power400/orange obligations settle.
                if not deps.partial_power67 and (plan.target==500 or plan.target=='MASTERY_LEVEL_20' or plan.current_stage=='COMPLETE')
                    and mod:get('h40_auto_craft117_enabled')==true then
                    chain=chain:next(function()
                        if halt_reason or (summary.pending_evidence79 or 0)>0 or budget>=max_steps or not check_context(mod,token,deps,starting_character) then return end
                        local H40=mod:io_dofile('BetterInventory/scripts/mods/BetterInventory/BetterInventory_h40_crafting117')
                        return H40.run(mod,token,{fresh_snapshot=fresh_snapshot,get_mastery=deps.get_mastery,
                            current_character_id=deps.current_character_id,context_is_current=deps.context_is_current,
                            combined_wallets=deps.combined_wallets,call_method=deps.call_method,
                            refresh_after_mutation=deps.refresh_after_mutation}):next(function(r)summary.h40=r end)
                    end)
                end
                return chain
            end)
        end)
    end
    return run_wave():next(function()
        -- The next batch re-derives the wave from fresh state, never a saved counter.
    end):next(function()
        summary.distinct_deferred34=0
        for _ in pairs(summary.deferred_gear_ids34) do summary.distinct_deferred34=summary.distinct_deferred34+1 end
        status130(mod,string.format('DEFERRALS34 attempts=%d distinct_gear=%d',summary.deferred,summary.distinct_deferred34))
        summary.fatal_reason = halt_reason
        summary.interrupted = not check_context(mod, token, deps, starting_character)
        status130(mod, string.format("SUMMARY steps=%d equipped=%d checkpoint=%d inventory=%d deferred=%d h40_blocked=%s inventory_deferred=%s",
            budget, summary.equipped, summary.checkpoint, summary.inventory, summary.deferred,
            tostring(summary.h40 and summary.h40.blocked == true), tostring(summary.inventory_deferred == true)))
        log(string.format("completed steps=%d equipped=%d checkpoint=%d inventory=%d deferred=%d tier=%s",
            budget, summary.equipped, summary.checkpoint, summary.inventory, summary.deferred, summary.tier_source))
        return summary
    end):catch(function(error)
        status130(mod, "STOP reason=unexpected_error; crafting deferred")
        log("account-wide weapon pass stopped safely: " .. tostring(error))
        summary.failed = true
        summary.fatal_reason = "unexpected_batch_error"
        return summary
    end)
end

-- OFFLINE60: this runner owns native weapon Power/rarity writes only.
-- The shared Global146 frontier is also used by the existing Mastery owner.
-- HOTFIX131: finish the whole eligible account queue in serialized batches.
-- Never open the Armoury, reissue a POST with uncertain result or bypass a
-- resource/Mastery/H40 gate. Each batch re-reads live gear, costs and wallets.
function Weapon107.run(mod, token, curio_store, deps)
    if not mod or mod:get("automatic_curio_godroll_auto_empower") ~= true
        or not deps or (deps.purchase_phase_complete ~= true and deps.owned_wave65~=true) then
        return run_batch(mod, token, curio_store, deps or {})
    end
    local original_character = tostring(deps.current_character_id() or "")
    if original_character == "" then
        return Promise.resolved({steps=0, missing_character=true})
    end
    local combined = {
        steps=0, equipped=0, checkpoint=0, inventory=0, deferred=0,
        reserve_deferred=0, mastery_deferred=0, h40_deferred=0,
        batches=0, h40={trait_posts=0, mastery_posts=0},deferred_gear_ids34={},
        global_mastery={writes=0,fodder=0,deferred=0},checkpoint_results={},reserve_observations={},
    }
    local idle_batches = 0
    local sweep_blocking31=0
    local sweep_uncertain31=0
    local function emit(message)
        if type(mod.info) == "function" then mod:info("[WEAPON131] " .. message) end
    end
    local function stop(reason)
        combined.stop_reason = reason
        combined.stop_code = reason=='no_further_eligible_confirmed_operations' and 'STOP_NO_ACTIONABLE_WORK'
            or reason=='reserve_reached_or_next_native_cost_unaffordable' and 'STOP_CURRENCY_RESERVE'
            or (reason=='backend_result_uncertain' or reason=='readback_unconfirmed' or sweep_uncertain31>0) and 'STOP_UNCERTAIN_TRANSACTION'
            or reason=='h40_2plus2_or_mastery_pending' and 'STOP_REAL_PENDING'
            or reason=='NORMAL_PHASE_DISABLED' and 'STOP_RUNTIME_SETTINGS_DISABLED'
            or 'STOP_NATIVE_NOT_READY'
        -- This bit is authoritative only for a completely drained normal
        -- queue. Reserve/UNKNOWN/batch-interruption never authorize Mastery.
        combined.normal_batches_drained = reason == "no_further_eligible_confirmed_operations"
        -- This is only a report of dependency separation. The lifecycle still
        -- revalidates its own account lease, protections and native readbacks.
        combined.independent_free_cleanup_not_blocked_by_reserve31 = combined.stop_code=='STOP_CURRENCY_RESERVE'
        combined.distinct_deferred34=0
        for _ in pairs(combined.deferred_gear_ids34) do combined.distinct_deferred34=combined.distinct_deferred34+1 end
        emit(string.format('DEFERRALS34 attempts=%d distinct_gear=%d',combined.deferred,combined.distinct_deferred34))
        Weapon107.last_report31=combined
        emit(string.format("STOP reason=%s batches=%d steps=%d h40_traits=%d h40_mastery=%d",
            tostring(reason), combined.batches, combined.steps,
            combined.h40.trait_posts, combined.h40.mastery_posts))
        return combined
    end
    local function valid()
        return mod:get("automatic_curio_godroll_auto_empower") == true
            and check_context(mod, token, deps, original_character)
    end
    local function next_batch()
        local reason=context_invalid_reason(mod,token,deps,original_character)
        if mod:get("automatic_curio_godroll_auto_empower")~=true then reason="NORMAL_PHASE_DISABLED" end
        if reason then return Promise.resolved(stop(reason)) end
        local sequence = combined.batches + 1
        emit(string.format("BATCH_START index=%d total_steps=%d", sequence, combined.steps))
        return run_batch(mod, token, curio_store, deps):next(function(batch)
            if type(batch) ~= "table" then return stop("batch_result_unavailable") end
            combined.batches = sequence
            -- Preserve the batch's verified tier-provider provenance in the
            -- public result; do not imply GodStatChecker when it was disabled.
            combined.tier_source = batch.tier_source or combined.tier_source
            for _, key in ipairs({"steps", "equipped", "checkpoint", "inventory", "deferred",
                "reserve_deferred", "mastery_deferred", "h40_deferred"}) do
                combined[key] = combined[key] + (tonumber(batch[key]) or 0)
            end
            for id in pairs(batch.deferred_gear_ids34 or {}) do combined.deferred_gear_ids34[id]=true end
            combined.h40.trait_posts = combined.h40.trait_posts +
                (tonumber(batch.h40 and batch.h40.trait_posts) or 0)
            combined.h40.mastery_posts = combined.h40.mastery_posts +
                (tonumber(batch.h40 and batch.h40.mastery_posts) or 0)
            combined.inventory_deferred = batch.inventory_deferred == true
            combined.active_wave60=batch.active_wave60 or combined.active_wave60
            for _,row in ipairs(batch.checkpoint_results or {})do combined.checkpoint_results[#combined.checkpoint_results+1]=row end
            for _,row in ipairs(batch.reserve_observations or {})do combined.reserve_observations[#combined.reserve_observations+1]=row end
            if batch.h40 then
                for _,key in ipairs({'completed_count','not_applicable_count','not_actionable_count','actionable_pending_count',
                    'uncertain_transaction_count','waiting_native_ack_count','missing_required_data_count','protected_count','failed_count','blocking_count'})do
                    combined.h40[key]=(combined.h40[key] or 0)+(tonumber(batch.h40[key]) or 0)
                end
                -- Retain blockers from the ENTIRE cursor sweep, not only the
                -- last 96 items. This cannot discard a first-page uncertainty.
                sweep_blocking31=sweep_blocking31+(tonumber(batch.h40.blocking_count) or tonumber(batch.h40.deferred) or 0)
                sweep_uncertain31=sweep_uncertain31+(tonumber(batch.h40.uncertain_transaction_count) or 0)
            end
            local craft_writes = tonumber(batch.steps) or 0
            local trait_writes = tonumber(batch.h40 and batch.h40.trait_posts) or 0
            local mastery_writes = tonumber(batch.h40 and batch.h40.mastery_posts) or 0
            local progress = craft_writes + trait_writes + mastery_writes
            emit(string.format("BATCH_END index=%d craft=%d h40_traits=%d h40_mastery=%d total_steps=%d",
                sequence, craft_writes, trait_writes, mastery_writes, combined.steps))
            if batch.failed or batch.fatal_reason then
                combined.failed = true
                return stop(batch.fatal_reason or "batch_failed")
            end
            if batch.h40 and batch.h40.blocked then
                combined.h40.blocked = true
                return stop("h40_blocked:" .. tostring(batch.h40.reason or "unknown"))
            end
            if batch.interrupted or not valid() then
                combined.interrupted=true
                local reason=context_invalid_reason(mod,token,deps,original_character)
                return stop(reason or "NORMAL_PHASE_INTERRUPTED")
            end
            if progress > 0 and deps.owned_wave65 then return stop('owned_turn_complete') end
            if progress > 0 then
                idle_batches = 0
                sweep_blocking31=0
                sweep_uncertain31=0
                emit(string.format("RESUME reason=confirmed_progress next_batch=%d", sequence + 1))
                return next_batch()
            end
            -- H40 uses a saved scan cursor and sees at most 96 weapons per
            -- batch. Make a bounded full cursor sweep even when the first
            -- chunk is already correct, or later UUIDs could be skipped.
            if mod:get("h40_auto_craft117_enabled") == true and batch.h40
                and (tonumber(batch.h40.items) or 0) > 0 then
                idle_batches = idle_batches + 1
                local total_items = tonumber(batch.total_items) or 0
                local full_sweep = math.max(1, math.ceil(total_items / H40_SCAN_ITEMS_PER_BATCH))
                if idle_batches < full_sweep then
                    emit(string.format("RESUME reason=h40_cursor_scan next_batch=%d idle=%d/%d",
                        sequence + 1, idle_batches, full_sweep))
                    return next_batch()
                end
            end
            if (tonumber(batch.reserve_deferred) or 0) > 0 then
                return stop("reserve_reached_or_next_native_cost_unaffordable")
            end
            if (tonumber(batch.pending_evidence79) or 0)>0 then return stop('keeper_evidence_pending79') end
            if (tonumber(batch.h40_deferred) or 0) > 0
                or sweep_blocking31 > 0 then
                return stop("h40_2plus2_or_mastery_pending")
            end
            if (tonumber(batch.mastery_deferred) or 0) > 0 then
                return stop("mastery_cap_or_mastery_data_unavailable")
            end
            return stop("no_further_eligible_confirmed_operations")
        end):catch(function(error)
            combined.failed = true
            emit("ERROR " .. tostring(error))
            return stop("unexpected_scheduler_error")
        end)
    end
    return next_batch()
end

-- HOTFIX126: read-only account snapshot reusable by the early Mastery
-- stage after Curio maintenance. Does not require Auto-Empower to be ON.
function Weapon107.mastery_snapshot(curio_store, profiles_result, build_inventory, pending, mod, proof)
    return snapshot(profiles_result,curio_store,build_inventory,nil,pending,mod,proof)
end

Weapon107._test = {
    context_invalid_reason=context_invalid_reason,
    higher_priority = higher_priority, best_copy = best_copy,
    eligible = eligible, snapshot = snapshot,
    validate_costs = validate_costs, can_spend = can_spend,
    displayed_power = displayed_power, max_available_power = max_available_power,
    empowerment_costs = empowerment_costs,
}
return Weapon107
