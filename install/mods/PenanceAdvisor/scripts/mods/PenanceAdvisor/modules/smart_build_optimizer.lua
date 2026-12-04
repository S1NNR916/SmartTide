-- PenanceAdvisor: deterministic, class-aware, weapon-aware progression planner.
-- All planning is read-only. Saving is performed separately by smart_auto_penance.
-- No network calls, inventory reads or UI hooks in this module.
local mod = get_mod("PenanceAdvisor")
mod.smart_build_optimizer = mod.smart_build_optimizer or {}
local API = mod.smart_build_optimizer
local META = mod.penance_weapon_meta

local CLASS_BIAS = {
    veteran = { ranged = 2.2, ammo = 2.0, reload = 1.8, weakspot = 1.7, toughness = 1.4, elite = 1.5 },
    zealot = { melee = 2.2, dodge = 1.8, crit = 1.7, toughness = 1.6, attack_speed = 1.7, stagger = 1.3 },
    psyker = { warp = 2.2, peril = 2.2, quell = 2.0, soul = 1.6, toughness = 1.6, cooldown = 1.5, critical = 1.3 },
    ogryn = { heavy = 2.0, melee = 1.6, toughness = 2.0, stagger = 1.8, suppression = 1.6, ranged = 1.2 },
    adamant = { companion = 2.0, dog = 1.8, toughness = 1.5, reload = 1.3, stagger = 1.6, melee = 1.3 },
    broker = { stimm = 2.0, adrenaline = 1.6, chemical = 1.8, ranged = 1.5, melee = 1.5, crit = 1.5 },
    cryptic = { energy = 2.0, electro = 1.8, voltaic = 1.8, critical = 1.6, precision = 1.5, ranged = 1.5 },
}
local SURVIVAL_WORDS = { "toughness", "health", "reduction", "dodge", "block", "stamina", "regen", "coherency", "resist", "shield", "defense" }
local ATTACK_WORDS = { "damage", "crit", "weakspot", "finesse", "power", "rending", "brittleness", "elite", "special", "armor", "cleave", "attack_speed" }
local WEAPON_FAMILIES = {
    { "staff", "warp" }, { "force", "warp" }, { "psyker", "warp" },
    { "shotgun", "close" }, { "autogun", "ranged" }, { "lasgun", "ranged" },
    { "rifle", "ranged" }, { "pistol", "ranged" }, { "bolter", "ranged" },
    { "flamer", "burn" }, { "plasma", "energy" }, { "arc", "energy" },
    { "chain", "melee" }, { "sword", "melee" }, { "axe", "melee" },
    { "knife", "melee" }, { "hammer", "heavy" }, { "maul", "heavy" },
    { "shot", "ranged" }, { "gun", "ranged" },
}
local function lower(v)
    return tostring(v or ""):lower()
end
local function has(text, token)
    return text:find(token, 1, true) ~= nil
end
local function shallow_copy(t)
    local out = {}
    for k, v in pairs(type(t) == "table" and t or {}) do out[k] = v end
    return out
end
local function tokens_for_weapon(item, archetype)
    local raw = lower(item and (item.parent_pattern or item.weapon_template or item.display_name or item.name))
    local traits = {}
    if item and item.item_type == "WEAPON_RANGED" then traits.ranged = true end
    if item and item.item_type == "WEAPON_MELEE" then traits.melee = true end
    for _, match in ipairs(WEAPON_FAMILIES) do
        if has(raw, match[1]) then traits[match[2]] = true end
    end
    if has(raw, "staff") or has(raw, "force") then traits.peril = true end
    if has(raw, "precision") or has(raw, "sniper") or has(raw, "headhunter") then traits.weakspot = true end
    if has(raw, "flame") or has(raw, "fire") then traits.burn = true end
    if has(raw, "shotgun") or has(raw, "pistol") then traits.close = true end
    -- HOTFIX41: only canonical 1.13.4 template IDs receive weapon-specific traits.
    local resolved = META and META.tags and META.tags(item, archetype) or nil
    -- Archetype-specific tags are appended by plan() where class is known.
    if resolved then for k,v in pairs(resolved) do if v then traits[k] = true end end end
    return traits
end
API.weapon_traits = tokens_for_weapon

local function node_base(node, archetype, traitset, points_so_far)
    local id = lower(node.talent or node.widget_name)
    local score = 8
    local bias = CLASS_BIAS[archetype] or {}
    for term, weight in pairs(bias) do
        -- Defensive keywords belong to the tertiary survival metric, not
        -- to the secondary damage/pressure metric.
        if not (term == "toughness" or term == "dodge" or term == "shield" or
            term == "health" or term == "stamina" or term == "block") and
            has(id, term) then score = score + weight * 7 end
    end
    for _, word in ipairs(ATTACK_WORDS) do
        if has(id, word) then score = score + 12; break end
    end
    -- Make Every Shot Count: survivable melee-first build and avoid OPTIONAL
    -- ammo-regeneration talents. The 2026 Practiced Efficiency iconic passive
    -- still restores some ammo; this build cannot eliminate that mechanic.
    if archetype == "veteran" and traitset.accuracy_empty then
        if has(id, "melee") or has(id, "toughness") or has(id, "dodge") or has(id, "block") then
            score = score + 26
        end
        if has(id, "gain_ammo_on_elite") or has(id, "scavenger") or has(id, "survivalist") then
            score = score - 1000
        end
    end
    if traitset.melee and (has(id, "melee") or has(id, "heavy_attack") or has(id, "cleave")) then score = score + 20 end
    if traitset.ranged and (has(id, "ranged") or has(id, "ammo") or has(id, "reload")) then score = score + 20 end
    if traitset.warp and (has(id, "warp") or has(id, "peril") or has(id, "quell") or has(id, "soul")) then score = score + 30 end
    if traitset.energy and (has(id, "energy") or has(id, "electro") or has(id, "voltaic")) then score = score + 26 end
    if traitset.burn and (has(id, "burn") or has(id, "flame") or has(id, "fire")) then score = score + 22 end
    if traitset.heavy and (has(id, "heavy") or has(id, "stagger")) then score = score + 20 end
    if traitset.weakspot and (has(id, "weakspot") or has(id, "crit") or has(id, "precision")) then score = score + 22 end
    if traitset.close and (has(id, "close") or has(id, "point_blank") or has(id, "stagger")) then score = score + 12 end
    -- HOTFIX41: check canonical talent x weapon role, not just words in IDs.
    -- All nodes still pass through HOTFIX39 legal path validation.
    if META and META.talent_synergy then
        score = score + META.talent_synergy(archetype, id, traitset)
    end
    -- A generic "energy" keyword is NOT proof of Electrocution. Do not give
    -- Galvanic/Plasma the full electro setup bonus unless the owned equipment
    -- supplies electrocution. Other Blitz sources remain legal; this is only
    -- a soft offensive-prior penalty, not a talent lock.
    if archetype == "cryptic" and has(id, "electrocution") and
        not traitset.electric_source then score = score - 26 end
    -- Class-agnostic combat effectiveness is a documented heuristic, not a damage sim.
    return score
end

local function node_survival(node, archetype, points_so_far)
    local id = lower(node.talent or node.widget_name)
    local value = 0
    for _, word in ipairs(SURVIVAL_WORDS) do
        if has(id, word) then
            value = value + (points_so_far < 12 and 16 or 10)
            break
        end
    end
    if has(id, "damage_reduction") or has(id, "block_cost") then value = value + 12 end
    if has(id, "toughness_regen") or has(id, "replenish_toughness") then value = value + 10 end
    local bias = CLASS_BIAS[archetype] or {}
    for _, key in ipairs({"toughness", "dodge", "health", "stamina", "shield", "block"}) do
        if bias[key] and has(id, key) then value = value + bias[key] * 7 end
    end
    return value
end

-- Goals are individual, uncompleted penances. Alternatives for ONE goal are OR.
-- The planner evaluates completed sets, not the sum of bonuses assigned to nodes.
local function class_name(profile)
    local archetype = profile and profile.archetype
    return type(archetype) == "table" and archetype.name or archetype
end

local function pattern(item)
    local value = item and (item.parent_pattern or item.weapon_template)
    if type(value) ~= "string" then return nil end
    return value:gsub("_m%d+$", "")
end

local function weapon_matches(item, required)
    return required and pattern(item) == required
end

local function is_voidstrike(item)
    local name = lower(item and (item.parent_pattern or item.weapon_template or item.name or item.display_name))
    return has(name, "forcestaff_p4") or has(name, "voidstrike")
end

function API.objectives(runtime, archetype, app, weapon_items, available_items)
    local list, stats = {}, { class_penances = 0, mapped = 0, unmapped = 0,
        weapon_penances = 0, generic_setup_penances = 0, unknown_setup_penances = 0 }
    if type(runtime) ~= "table" or not app then return list, stats end
    local default_blitz_by_id = {
        veteran_2_unbounced_grenade_kills = {
            archetype = "veteran", excluded = {"veteran_krak_grenade", "veteran_smoke_grenade"},
        },
        zealot_2_stagger_sniper_with_grenade_distance = {
            archetype = "zealot", excluded = {"zealot_flame_grenade", "zealot_throwing_knives"},
        },
    }
    for id, definition in pairs(runtime.definitions or {}) do
        if type(definition) == "table" and runtime.completed_by_id[id] == false
            and runtime.is_blocked_by_id[id] ~= true then
            local own = app.archetype_for_definition and app.archetype_for_definition(definition) == archetype
            if own then stats.class_penances = stats.class_penances + 1 end
            local nodes = own and app.talent_node_ids_for_definition
                and app.talent_node_ids_for_definition(definition, archetype) or nil
            local valid_nodes = {}
            if type(nodes) == "table" then
                for _, name in ipairs(nodes) do
                    if type(name) == "string" and name ~= "" then valid_nodes[#valid_nodes + 1] = name end
                end
            end
            local wp = app.weapon_pattern_for_definition and app.weapon_pattern_for_definition(definition)
            local priority = math.max(0, tonumber(runtime.priority_score_by_id and runtime.priority_score_by_id[id]) or 0)
            local progress = math.max(0, math.min(1, tonumber(runtime.progress_fraction_by_id and runtime.progress_fraction_by_id[id]) or 0))
            local routes = own and runtime.compound_talent_routes_by_id and runtime.compound_talent_routes_by_id[id]
            -- Remaining completion time is only a proxy. It is never claimed to
            -- be a real-time estimate derived from game telemetry.
            local effort = math.max(0.06, 1 - progress)
            local default_blitz = own and default_blitz_by_id[id]
            if default_blitz and default_blitz.archetype == archetype then
                -- The standard Blitz is the baseline; selecting a different,
                -- exclusive Blitz can silently make the penance impossible.
                stats.generic_setup_penances = stats.generic_setup_penances + 1
                stats.mapped = stats.mapped + 1
                list[#list + 1] = {id = id, kind = "default_blitz",
                    excluded = default_blitz.excluded, is_class = true, priority = priority,
                    effort = effort, progress = progress}
            elseif archetype == "veteran" and id == "veteran_2_no_missed_shots_empty_ammo" then
                -- Special, mission-long penance: supported by a low-ammo,
                -- high hit-probability gun and avoidance of OPTIONAL ammo aura.
                -- The inherent Veteran passive can still replenish ammunition.
                -- This is a PLAN, not proof that 90%% accuracy was achieved.
                stats.generic_setup_penances = stats.generic_setup_penances + 1
                stats.mapped = stats.mapped + 1
                list[#list + 1] = {id = id, kind = "accuracy_empty",
                    is_class = true, priority = priority, effort = effort, progress = progress}
            elseif routes and #routes > 0 then
                stats.mapped = stats.mapped + 1
                list[#list + 1] = {id = id, kind = "compound_talent", routes = routes,
                    is_class = true, priority = priority, effort = effort, progress = progress}
            elseif own and #valid_nodes > 0 then
                stats.mapped = stats.mapped + 1
                list[#list + 1] = { id = id, kind = "talent", any_of = valid_nodes,
                    weapon_pattern = wp, is_class = true, priority = priority, effort = effort, progress = progress }
            elseif own then
                stats.unmapped = stats.unmapped + 1
                local setup = app.setup_requirement_for_definition and app.setup_requirement_for_definition(definition, archetype)
                if setup == "unmapped" or setup == "compound_talent" then
                    stats.unknown_setup_penances = stats.unknown_setup_penances + 1
                end
            end
            -- HOTFIX95: mastery/weapon progression is deliberately NOT a goal
            -- of the class-specific Pokuty preset. Keep the class setup routes
            -- above; do not add weapon-mastery objectives to this optimizer.
            if archetype == "psyker" and id == "consecutive_headshots" then
                -- Brain Rupture is a supported headshot option, but in practice
                -- a headshot-capable gun can achieve the objective as well.
                stats.generic_setup_penances = stats.generic_setup_penances + 1
                list[#list + 1] = {id = id, kind = "headshot_serial",
                    any_of = {"psyker_brain_burst_improved"}, is_class = true, priority = priority,
                    effort = effort, progress = progress}
            elseif archetype == "psyker" and id == "fast_headshot_3" then
                stats.generic_setup_penances = stats.generic_setup_penances + 1
                list[#list + 1] = {id = id, kind = "headshot_fast",
                    any_of = {"psyker_grenade_throwing_knives"}, is_class = true, priority = priority,
                    effort = effort, progress = progress}
            end
        end
    end
    table.sort(list, function(a,b)
        if a.effort ~= b.effort then return a.effort < b.effort end
        if a.priority ~= b.priority then return a.priority > b.priority end
        return tostring(a.id) < tostring(b.id)
    end)
    return list, stats
end

local function classify_categories(app, archetype)
    local categories = {}
    if not app or type(app.talent_options_by_category) ~= "function" then return categories end
    for _, category in ipairs({"keystone", "ability", "aura", "blitz"}) do
        local ok, options = pcall(app.talent_options_by_category, archetype, category)
        if ok and type(options) == "table" then
            for _, entry in ipairs(options) do
                if entry.value then categories[entry.value] = category end
            end
        end
    end
    return categories
end

-- HOTFIX39: source-faithful node availability, including Stimm expertise costs.
-- NodeBuilderViewBase._node_availability_status is the authority, NOT the
-- connectivity-only TalentLayoutParser.validate_talent_layouts.
local function node_cost(node)
    return tonumber(node and node.cost) or 1
end

local function max_tier(node)
    local cost = node_cost(node)
    if cost <= 0 then return 1 end
    local points = tonumber(node.max_points or node.max_tier) or cost
    return math.max(1, math.floor(points / cost))
end

local function group_of(node, categories)
    local req = node.requirements
    if type(req) == "table" then
        local group = req.exclusive_group
        if type(group) == "string" and group ~= "" then
            return "exclusive:" .. group
        end
        -- Real 1.13.4 layouts explicitly declare exclusive groups. Inventing
        -- role-based exclusions here rejects legally combinable talents.
        return nil
    end
    -- Compatibility with old synthetic tree fixtures without requirements.
    local category = categories and categories[node.talent]
    return category and "legacy_role:" .. category or nil
end

local function state_new()
    return {selected = {}, groups = {}, spent = 0, history = {}, combat = 0, survival = 0,
        talents = {}, group_points = {}}
end

local function state_clone(state)
    local history = {}
    for i = 1, #state.history do history[i] = state.history[i] end
    return {selected = shallow_copy(state.selected), groups = shallow_copy(state.groups),
        spent = state.spent, history = history, combat = state.combat,
        survival = state.survival or 0,
        talents = shallow_copy(state.talents), group_points = shallow_copy(state.group_points)}
end

local function is_available(node, state, indexes, categories, budget)
    if not node or node.type == "start" then return false, "start" end
    local cost = node_cost(node)
    if cost <= 0 or cost ~= math.floor(cost) then return false, "cost" end
    local id = node.widget_name
    local tier = tonumber(state.selected[id]) or 0
    if tier >= max_tier(node) then return false, "capped" end
    if state.spent + cost > budget then return false, "budget" end
    local group = group_of(node, categories)
    if group and state.groups[group] and state.groups[group] ~= id then
        return false, "exclusive_group"
    end
    local req = node.requirements or {}
    local incompatible = req.incompatible_talent
    if type(incompatible) == "string" and incompatible ~= "" and
        state.talents[incompatible] and state.talents[incompatible] ~= id then
        return false, "incompatible_talent"
    end
    -- Check inverse incompatibility, too: the selected node may forbid THIS
    -- node even though the current node does not mention it.
    for prev_id in pairs(state.selected) do
        if prev_id ~= id then
            local other = indexes[prev_id]
            local other_req = other and other.requirements
            if other_req and other_req.incompatible_talent == node.talent and
                node.talent ~= nil then
                return false, "inverse_incompatible_talent"
            end
        end
    end
    local min_spent = tonumber(req.min_points_spent) or 0
    if min_spent > 0 then
        local group_name = req.min_points_spent_in_group
        if type(group_name) == "string" and group_name ~= "" then
            if (state.group_points[group_name] or 0) < min_spent then
                return false, "group_points"
            end
        elseif state.spent - tier * cost < min_spent then
            return false, "min_points_spent"
        end
    end
    local parents = node.parents or {}
    if #parents == 0 then return true end
    local any_parent = false
    local all_parents = req.all_parents_chosen == true
    for _, parent_id in ipairs(parents) do
        local parent = indexes[parent_id]
        local parent_ready = false
        if parent then
            if parent.type == "start" then
                parent_ready = true
            else
                local threshold = tonumber((parent.requirements or {}).children_unlock_points) or 0
                local parent_points = (tonumber(state.selected[parent_id]) or 0) * node_cost(parent)
                parent_ready = (tonumber(state.selected[parent_id]) or 0) > 0 and parent_points >= threshold
            end
        end
        if all_parents and not parent_ready then return false, "all_parents" end
        if parent_ready then any_parent = true end
    end
    return any_parent, any_parent and nil or "parent_locked"
end

local function apply_path(state, path, archetype, traits, categories, budget, indexes)
    local out = state_clone(state)
    for _, node in ipairs(path) do
        local legal = is_available(node, out, indexes, categories, budget)
        if not legal then return nil end -- Never silently save a partial path.
        local name = node.widget_name
        local cost = node_cost(node)
        out.selected[name] = (tonumber(out.selected[name]) or 0) + 1
        out.spent = out.spent + cost
        out.combat = out.combat + node_base(node, archetype, traits, out.spent)
        out.survival = (out.survival or 0) + node_survival(node, archetype, out.spent)
        out.history[#out.history + 1] = {points = out.spent, node = name, talent = node.talent}
        local group = group_of(node, categories)
        if group then out.groups[group] = name end
        if node.talent and node.talent ~= "not_selected" then out.talents[node.talent] = name end
        if node.group_name then
            out.group_points[node.group_name] = (out.group_points[node.group_name] or 0) + cost
        end
    end
    return out
end

-- Cheap route probe for the bounded search: no combat scoring or history
-- copying. Keeping this separate from apply_path limits Lua heap pressure.
local function legal_path_cost(state, path, categories, budget, indexes)
    local probe = {selected = shallow_copy(state.selected), groups = shallow_copy(state.groups),
        talents = shallow_copy(state.talents), group_points = shallow_copy(state.group_points),
        spent = state.spent}
    for _, node in ipairs(path) do
        if not is_available(node, probe, indexes, categories, budget) then return nil end
        local id, cost = node.widget_name, node_cost(node)
        probe.selected[id] = (probe.selected[id] or 0) + 1
        probe.spent = probe.spent + cost
        local group = group_of(node, categories)
        if group then probe.groups[group] = id end
        if node.talent and node.talent ~= "not_selected" then probe.talents[node.talent] = id end
        if node.group_name then
            probe.group_points[node.group_name] = (probe.group_points[node.group_name] or 0) + cost
        end
    end
    return probe.spent - state.spent
end

-- Bounded parent-route search. Upgrade a parent to the actual required number
-- of POINTS before stepping onto its child; notably broker_stimm_tree uses
-- nodes priced 2/3/4/5 points and each is capped at one tier.
-- Ignore dangling references in decompiled children; traverse existing parents.
local MAX_ROUTE_VISITS = 160
local MAX_ROUTE_DEPTH = 42
local function cheapest_path(goal, indexes, state, categories, budget)
    local visits = 0
    local function seek(node, need, busy, depth)
        visits = visits + 1
        if visits > MAX_ROUTE_VISITS or not node or depth > MAX_ROUTE_DEPTH then return nil end
        local id = node.widget_name
        if node.type == "start" then return {}, 0 end
        local existing = tonumber(state.selected[id]) or 0
        if existing >= need then return {}, 0 end
        if busy[id] or need > max_tier(node) then return nil end
        busy[id] = true
        local best, best_cost
        local parents = node.parents or {}
        local candidates = #parents > 0 and parents or {false}
        -- The source layouts do not currently use all_parents_chosen=true.
        -- If a future layout does, do not fabricate an incomplete route.
        if not (node.requirements or {}).all_parents_chosen or #parents <= 1 then
            for _, parent_id in ipairs(candidates) do
                local prefix, prefix_cost
                if parent_id == false then
                    prefix, prefix_cost = {}, 0
                else
                    local parent = indexes[parent_id]
                    if parent then
                        local requirement = tonumber((parent.requirements or {}).children_unlock_points) or 0
                        local parent_cost = node_cost(parent)
                        local tiers_needed = parent.type == "start" and 0 or
                            math.max(1, math.ceil(requirement / math.max(1, parent_cost)))
                        prefix, prefix_cost = seek(parent, tiers_needed, busy, depth + 1)
                    end
                end
                if prefix then
                    local path = {}
                    for i = 1, #prefix do path[#path + 1] = prefix[i] end
                    for _ = existing + 1, need do path[#path + 1] = node end
                    local cost = legal_path_cost(state, path, categories, budget, indexes)
                    if cost then
                        if not best_cost or cost < best_cost then
                            best, best_cost = path, cost
                        end
                    end
                end
            end
        end
        busy[id] = nil
        return best, best_cost
    end
    return seek(goal, 1, {}, 0)
end

-- A second replay of every purchased point catches future regressions before
-- any Pokuty preset is written. Do not mistake native connectivity validation
-- for a full game-rules validator.
function API.validate_selection(nodes, selection, progression, budget, categories)
    if type(nodes) ~= "table" or type(selection) ~= "table" or
        type(progression) ~= "table" then return false, "missing_data" end
    local indexes = {}
    for _, node in ipairs(nodes) do indexes[node.widget_name] = node end
    local state = state_new()
    for _, entry in ipairs(progression) do
        local node = indexes[entry.node]
        if not node or not is_available(node, state, indexes, categories or {}, budget) then
            return false, "illegal_step:" .. tostring(entry.node)
        end
        state = apply_path(state, {node}, "", {}, categories or {}, budget, indexes)
        if not state or entry.points ~= state.spent then
            return false, "invalid_point_history"
        end
    end
    for id, tier in pairs(selection) do
        if indexes[id] and state.selected[id] ~= tier then
            return false, "selected_nodes_mismatch:" .. tostring(id)
        end
    end
    for id, tier in pairs(state.selected) do
        if selection[id] ~= tier then
            return false, "history_missing_node:" .. tostring(id)
        end
    end
    return true, state.spent
end

local function selected_talents(selected, nodes)
    local result = {}
    for _, node in ipairs(nodes or {}) do
        if selected[node.widget_name] and node.talent then result[node.talent] = true end
    end
    return result
end

local function matched_components(objective, talents)
    local matched = 0
    for _, route in ipairs(objective.routes) do
        local all_selected = true
        for _, name in ipairs(route.talents) do
            if not talents[name] then all_selected = false; break end
        end
        if all_selected then matched = matched + 1 end
    end
    return matched
end

function API.score_objectives(objectives, talents, weapon_items, include_fulfilled)
    -- One achievement may have several legal routes. Score its strongest
    -- applicable route once, using the current unfinished progress.
    local hits = {}
    for _, objective in ipairs(objectives or {}) do
        local matched = false
        if objective.kind == "weapon" then
            for _, item in pairs(weapon_items or {}) do
                if weapon_matches(item, objective.weapon_pattern) then matched = true; break end
            end
        elseif objective.kind == "default_blitz" then
            matched = true
            for _, excluded in ipairs(objective.excluded or {}) do
                if talents[excluded] then matched = false; break end
            end
        elseif objective.kind == "accuracy_empty" then
            local ranged = weapon_items and weapon_items.slot_secondary
            local valid = ranged and ranged.item_type == "WEAPON_RANGED"
            local no_regen = not talents.veteran_aura_gain_ammo_on_elite_kill_improved and
                not talents.veteran_aura_gain_ammo_on_elite_kill
            matched = valid and no_regen and true or false
        elseif objective.kind == "headshot_fast" then
            for _, item in pairs(weapon_items or {}) do
                if is_voidstrike(item) then matched = true; break end
            end
            matched = matched or talents.psyker_grenade_throwing_knives == true
        elseif objective.kind == "headshot_serial" then
            matched = talents.psyker_brain_burst_improved == true
        elseif objective.kind == "compound_talent" then
            matched = matched_components(objective, talents) > 0
        elseif objective.id == "psyker_damage_blocked_with_shield" then
            local eligible = mod.applicability and mod.applicability.shield_damage_talents
            matched = eligible and eligible(talents)
        else
            for _, name in ipairs(objective.any_of or {}) do
                if talents[name] == true then matched = true; break end
            end
            if matched and objective.weapon_pattern then
                matched=false
                for _,item in pairs(weapon_items or {}) do
                    if weapon_matches(item,objective.weapon_pattern) then matched=true;break end
                end
            end
        end
        if matched then
            local id = tostring(objective.id or "unknown:" .. tostring(_))
            local existing = hits[id]
            local class=objective.is_class~=false
            local priority,effort=objective.priority or 0,objective.effort or 1
            if not existing or (existing.is_class==false and class)
                or existing.is_class==class and (effort<existing.effort
                    or effort==existing.effort and priority>existing.priority) then
                hits[id]={is_class=class,priority=priority,effort=effort}
            end
        end
    end
    local count, other_count, time_proxy, reward, practical = 0, 0, 0, 0, 0
    local fulfilled
    if include_fulfilled~=false then fulfilled={} end
    for id, item in pairs(hits) do
        if item.is_class then
            count = count + 1
            time_proxy = time_proxy + item.effort
            reward = reward + item.priority
            practical=practical+100+math.floor(125*(1-math.min(1,math.max(0,item.effort)))+.5)
        else
            other_count = other_count + 1
        end
        if fulfilled then fulfilled[#fulfilled + 1] = id end
    end
    if fulfilled then table.sort(fulfilled);for i=#fulfilled,51,-1 do fulfilled[i]=nil end end
    return count + other_count, time_proxy, reward, fulfilled, other_count, count, practical
end

-- Only the unfinished Chordclaw combo penance benefits from prioritizing
-- extra native charges; never count charge upgrades as additional penances.
-- Game talent source: Chordclaw 3 + Redline 1 + Redline Extra Max Stacks 1.
local function chordclaw_penance_charges(objectives, talents)
    local active = false
    for _, objective in ipairs(objectives or {}) do
        if objective.id == "cryptic_chordclaw_kills_combo" and objective.is_class then
            active = true
            break
        end
    end
    if not active or not talents.cryptic_chordclaw then return 0 end
    local charges = 3
    if talents.cryptic_redline then
        charges = charges + 1
        if talents.cryptic_redline_extra_max_stacks then charges = charges + 1 end
    end
    return charges
end

local support_talent_by_objective = {
    ogryn_2_bull_rushed_70_within_25_seconds="ogryn_longer_charge",
    veteran_2_weakspot_hits_during_volley_fire_alternate_fire="veteran_combat_ability_outlined_kills_extends_duration",
    veteran_2_elite_weakspot_kills_during_volley_fire_alternate_fire="veteran_combat_ability_outlined_kills_extends_duration",
    zealot_elite_or_special_kills_during_fanatic_rage="zealot_fanatic_rage_stacks_on_crit",
}

local function penance_support(objectives,talents)
    local support=chordclaw_penance_charges(objectives,talents)
    for _,objective in ipairs(objectives) do
        if objective.kind == "compound_talent" then
            support = support + matched_components(objective, talents)
        end
        local talent=support_talent_by_objective[objective.id]
        if talent and talents[talent] then
            for _,required in ipairs(objective.any_of or {}) do
                if talents[required] then support=support+1;break end
            end
        end
    end
    return support
end

local function score_state(state, objectives, nodes, equipment, inherited)
    local talents = selected_talents(state.selected, nodes)
    for name,enabled in pairs(inherited or {}) do if enabled then talents[name]=true end end
    local _, time_proxy, reward, _, extra, class_count, practical = API.score_objectives(objectives, talents, equipment, false)
    return {count = class_count, practical = practical, time = time_proxy, reward = reward,
        combat = state.combat, survival = state.survival or 0, extra_count = extra,
        penance_support = penance_support(objectives, talents)}
end

local function is_better(a, b)
    if not b then return true end
    local practical_a=a.practical or 100*(a.count or 0)
    local practical_b=b.practical or 100*(b.count or 0)
    if practical_a~=practical_b then return practical_a>practical_b end
    if (a.count or 0) ~= (b.count or 0) then return (a.count or 0) > (b.count or 0) end
    -- Penance-specific enabler wins ONLY when class-penance coverage is tied.
    -- Completed penances and unrelated builds always have support score zero.
    if (a.penance_support or 0) ~= (b.penance_support or 0) then
        return (a.penance_support or 0) > (b.penance_support or 0)
    end
    -- Next: damage proxy, off-tank survival, then progress/reward tie-breaks.
    if (a.combat or 0) ~= (b.combat or 0) then return (a.combat or 0) > (b.combat or 0) end
    if (a.survival or 0) ~= (b.survival or 0) then return (a.survival or 0) > (b.survival or 0) end
    if (a.extra_count or 0) ~= (b.extra_count or 0) then
        return (a.extra_count or 0) > (b.extra_count or 0)
    end
    if (a.time or 0) ~= (b.time or 0) then return (a.time or 0) < (b.time or 0) end
    return (a.reward or 0) > (b.reward or 0)
end
API.better_score = is_better

local function node_index(nodes)
    local by_widget, by_talent = {}, {}
    for _, node in ipairs(nodes or {}) do
        if type(node) == "table" and type(node.widget_name) == "string" then
            by_widget[node.widget_name] = node
            if node.talent and node.talent ~= "not_selected" then
                local entries = by_talent[node.talent] or {}
                entries[#entries + 1] = node
                by_talent[node.talent] = entries
            end
        end
    end
    return by_widget, by_talent
end

local function fingerprint(state)
    if state._hotfix31_fingerprint then return state._hotfix31_fingerprint end
    local names = {}
    for id, tier in pairs(state.selected) do names[#names + 1] = id .. ":" .. tostring(tier) end
    table.sort(names)
    state._hotfix31_fingerprint = table.concat(names, "|")
    return state._hotfix31_fingerprint
end

local MAX_GOAL_SEARCH_STATES = 12
local MAX_SEARCH_ROUNDS = 17
local MAX_FILL_CHOICES = 12
local MAX_ROUTE_CALLS_PER_TREE = 3200
local MAX_NEW_STATES_PER_ROUND = 280

local function search_tree(nodes, objectives, archetype, traits, categories, budget, equipment, options, inherited)
    local function rating(state) return score_state(state,objectives,nodes,equipment,inherited) end
    local by_widget, by_talent = node_index(nodes)
    local goals, compound_goals = {}, {}
    for _, objective in ipairs(objectives) do
        for _, name in ipairs(objective.any_of or {}) do
            for _, node in ipairs(by_talent[name] or {}) do
                goals[node.widget_name] = node
            end
        end
        for _,node in ipairs(by_talent[support_talent_by_objective[objective.id]] or {}) do
            goals[node.widget_name]=node
        end
        for _, route in ipairs(objective.routes or {}) do
            if #route.talents > 1 then compound_goals[#compound_goals + 1] = route end
            for _, talent in ipairs(route.talents) do
                for _, node in ipairs(by_talent[talent] or {}) do goals[node.widget_name] = node end
            end
        end
    end
    -- With this particular unfinished penance, make both charge-increasing
    -- Redline nodes reachable as search goals, rather than only opportunistic
    -- combat filler. Native path / point / exclusivity checks still apply.
    if archetype == "cryptic" then
        for _, objective in ipairs(objectives) do
            if objective.id == "cryptic_chordclaw_kills_combo" and objective.is_class then
                for _, talent in ipairs({"cryptic_redline", "cryptic_redline_extra_max_stacks"}) do
                    for _, node in ipairs(by_talent[talent] or {}) do
                        goals[node.widget_name] = node
                    end
                end
                break
            end
        end
    end
    local ordered_goals = {}
    for _, node in pairs(goals) do ordered_goals[#ordered_goals + 1] = node end
    table.sort(ordered_goals, function(a,b) return a.widget_name < b.widget_name end)
    local states, best, best_score = {state_new()}, state_new(), nil
    local route_calls = 0
    local function route_tick()
        route_calls=route_calls+1
        if options and options.yield_per_point and route_calls%24==0 then coroutine.yield() end
    end
    local function compound_build(state, route)
        for _, talent in ipairs(route.talents) do
            if not state.talents[talent] and not (inherited and inherited[talent]) then
                local best_path, best_cost
                for _, node in ipairs(by_talent[talent] or {}) do
                    if route_calls >= MAX_ROUTE_CALLS_PER_TREE then break end
                    route_tick()
                    local path, cost = cheapest_path(node, by_widget, state, categories, budget)
                    if path and (not best_cost or cost < best_cost) then best_path, best_cost = path, cost end
                end
                if not best_path then return nil end
                state = apply_path(state, best_path, archetype, traits, categories, budget, by_widget)
                if not state then return nil end
            end
        end
        return state
    end
    for round = 1, math.min(MAX_SEARCH_ROUNDS, #ordered_goals) do
        if route_calls >= MAX_ROUTE_CALLS_PER_TREE then break end
        local candidates, unique = {}, {}
        for _, state in ipairs(states) do
            local current_score = state.rating or rating(state)
            if is_better(current_score, best_score) then
                best, best_score = state, current_score
            end
            local function consider(next_state)
                if next_state and next_state.spent > state.spent then
                    local key = fingerprint(next_state)
                    if not unique[key] then
                        unique[key] = true
                        next_state.rating = rating(next_state)
                        candidates[#candidates + 1] = next_state
                    end
                end
            end
            -- Compare a complete legal compound route before the beam can
            -- discard the first half for making no immediate progress.
            for _, route in ipairs(compound_goals) do
                if route_calls >= MAX_ROUTE_CALLS_PER_TREE or #candidates >= MAX_NEW_STATES_PER_ROUND then break end
                consider(compound_build(state, route))
            end
            for _, node in ipairs(ordered_goals) do
                if route_calls >= MAX_ROUTE_CALLS_PER_TREE or #candidates >= MAX_NEW_STATES_PER_ROUND then break end
                if not state.selected[node.widget_name] then
                    route_tick()
                    local path, cost = cheapest_path(node, by_widget, state, categories, budget)
                    if path and cost and state.spent + cost <= budget then
                        consider(apply_path(state, path, archetype, traits, categories, budget, by_widget))
                    end
                end
            end
        end
        if #candidates == 0 then break end
        table.sort(candidates, function(a,b)
            if is_better(a.rating,b.rating) then return true end
            if is_better(b.rating,a.rating) then return false end
            if a.spent ~= b.spent then return a.spent < b.spent end
            return fingerprint(a) < fingerprint(b)
        end)
        states = {}
        -- Diversity: keep contenders with different selected primary talents.
        local diverse, keep = {}, {}
        for _, item in ipairs(candidates) do
            local signature = fingerprint(item)
            local branches={}
            for _,selected in pairs(item.groups) do branches[#branches+1]=selected end
            table.sort(branches)
            local branch=table.concat(branches,"|")
            if branch=="" then branch=item.history[1] and item.history[1].talent or "base" end
            if not diverse[branch] or #states < math.floor(MAX_GOAL_SEARCH_STATES / 2) then
                if not keep[signature] then
                    states[#states + 1] = item
                    diverse[branch] = true
                    keep[signature] = true
                end
            end
            if #states >= MAX_GOAL_SEARCH_STATES then break end
        end
        if options and options.yield_per_point then coroutine.yield() end
    end
    for _, state in ipairs(states) do
        local value = rating(state)
        if is_better(value, best_score) then best, best_score = state, value end
    end
    -- When a target is unreachable at the current level, prefer to spend
    -- scarce points on the earliest available path to a future penance.
    if best.spent == 0 and #ordered_goals > 0 and budget > 0 then
        local promising, best_cost
        for _, node in ipairs(ordered_goals) do
            if route_calls >= MAX_ROUTE_CALLS_PER_TREE then break end
            route_tick()
            local path, cost = cheapest_path(node, by_widget, best, categories, budget)
            if path and cost and (not best_cost or cost < best_cost) then
                promising, best_cost = path, cost
            end
        end
        if promising then
            local next_state = apply_path(best, promising, archetype, traits, categories, budget, by_widget)
            if next_state then best = next_state end
        end
    end
    -- Fill ALL genuinely spendable leftover points with combat candidates,
    -- without replacing required abilities. Test native validation afterwards.
    while best.spent < budget and route_calls < MAX_ROUTE_CALLS_PER_TREE do
        local choices = {}
        for _, node in ipairs(nodes or {}) do
            if route_calls >= MAX_ROUTE_CALLS_PER_TREE then break end
            if node.type ~= "start" and node.talent and node.talent ~= "not_selected" then
                local current = tonumber(best.selected[node.widget_name]) or 0
                if current < max_tier(node) then
                    local path, cost
                    if current > 0 then
                        path = {node}; cost = math.max(1, tonumber(node.cost) or 1)
                    else
                        route_tick()
                        path, cost = cheapest_path(node, by_widget, best, categories, budget)
                    end
                    if path and cost and best.spent + cost <= budget and
                        legal_path_cost(best, path, categories, budget, by_widget) then
                        local combat = 0
                        for _, entry in ipairs(path) do
                            combat = combat + node_base(entry, archetype, traits, best.spent)
                        end
                        local survival = 0
                        for _, entry in ipairs(path) do
                            survival = survival + node_survival(entry, archetype, best.spent)
                        end
                        choices[#choices + 1] = {path = path, node = node,
                            combat = combat / (cost + 0.4), survival = survival / (cost + 0.4)}
                    end
                end
            end
        end
        if #choices == 0 then break end
        table.sort(choices, function(a,b)
            if a.combat ~= b.combat then return a.combat > b.combat end
            if a.survival ~= b.survival then return a.survival > b.survival end
            return a.node.widget_name < b.node.widget_name
        end)
        -- Never sacrifice an already-enabled penance just to spend leftover
        -- points. This matters for DEFAULT Blitz/Ability penances which rely
        -- on NOT choosing an alternative talent. Compare whole configurations.
        local chosen, chosen_rating
        local baseline = rating(best)
        for i = 1, math.min(MAX_FILL_CHOICES, #choices) do
            local candidate = apply_path(best, choices[i].path, archetype, traits, categories, budget, by_widget)
            local value = candidate and rating(candidate)
            if value and value.count >= baseline.count and is_better(value, chosen_rating) then
                chosen, chosen_rating = candidate, value
            end
        end
        if not chosen or chosen.spent == best.spent then break end
        best = chosen
        if options and options.yield_per_point then coroutine.yield() end
    end
    if options then options._hotfix31_route_calls = (options._hotfix31_route_calls or 0) + route_calls end
    return best
end

function API.plan(profile, runtime, weapon_items, layout, specialization, app, parser, options)
    if not profile or type(layout) ~= "table" or type(layout.nodes) ~= "table" then
        return nil, {error = "main_layout_missing"}
    end
    local archetype = class_name(profile)
    local budget = math.max(0, math.min(30, math.floor(tonumber(profile.talent_points) or 0)))
    local expertise_budget = math.max(0, math.floor(tonumber(profile.expertise_points) or 0))
    local available = options and options.available_items or weapon_items
    local objectives, mapping = API.objectives(runtime, archetype, app, weapon_items, available)
    local traits = {}
    if archetype == "veteran" and runtime and runtime.definitions and
        runtime.definitions.veteran_2_no_missed_shots_empty_ammo and
        runtime.completed_by_id and runtime.completed_by_id.veteran_2_no_missed_shots_empty_ammo == false
        and (not runtime.is_blocked_by_id or runtime.is_blocked_by_id.veteran_2_no_missed_shots_empty_ammo ~= true) then
        traits.accuracy_empty = true
    end
    for _, item in pairs(weapon_items or {}) do
        for trait in pairs(tokens_for_weapon(item, archetype)) do traits[trait] = true end
    end
    local categories = classify_categories(app, archetype)
    local main = search_tree(layout.nodes, objectives, archetype, traits, categories,
        budget, weapon_items, options)
    local main_ok, main_error = API.validate_selection(layout.nodes, main.selected, main.history, budget, categories)
    if not main_ok then return nil, {error = "main_illegal_selection", detail = main_error} end
    local selected = shallow_copy(main.selected)
    local history = main.history
    local spent = main.spent
    local spec_spent = 0
    local spec_history = {}
    if specialization and type(specialization.nodes) == "table" then
        if expertise_budget > 0 then
            local spec = search_tree(specialization.nodes, objectives, archetype, traits, categories,
                expertise_budget, weapon_items, options, selected_talents(main.selected,layout.nodes))
            local spec_ok, spec_error = API.validate_selection(specialization.nodes, spec.selected,
                spec.history, expertise_budget, categories)
            if not spec_ok then return nil, {error = "specialization_illegal_selection", detail = spec_error} end
            for name, tier in pairs(spec.selected) do selected[name] = tier end
            spec_spent = spec.spent
            spec_history = spec.history
        else
            -- Legacy profiles may lack expertise_points: do not blindly destroy
            -- their specialized nodes while the game is still loading.
            if profile.expertise_points == nil then
                for _, node in ipairs(specialization.nodes) do
                    local tier = tonumber((profile.selected_nodes or {})[node.widget_name])
                    if tier and tier > 0 then selected[node.widget_name] = tier end
                end
            end
        end
    end
    local snapshot = shallow_copy(selected)
    if parser and type(parser.validate_talent_layouts) == "function" then
        local layouts = {layout}
        if specialization then layouts[#layouts + 1] = specialization end
        local ok = pcall(parser.validate_talent_layouts, selected, layouts, true)
        if not ok then return nil, {error = "native_validation_error"} end
        for name, tier in pairs(snapshot) do
            if selected[name] ~= tier then
                return nil, {error = "native_validation_rejected_node", node = name}
            end
        end
    end
    local combined = {}
    for _, node in ipairs(layout.nodes) do combined[#combined + 1] = node end
    if specialization then
        for _, node in ipairs(specialization.nodes or {}) do combined[#combined + 1] = node end
    end
    local chosen_talents = selected_talents(selected, combined)
    local total_count, time_proxy, reward, fulfilled, extra_count, class_count, practical = API.score_objectives(objectives,
        chosen_talents, weapon_items)
    local chordclaw_charges = chordclaw_penance_charges(objectives, chosen_talents)
    local combat = main.combat
    return selected, {
        point_budget = budget, point_spent = spent,
        expertise_budget = expertise_budget, expertise_spent = spec_spent,
        progression = history, expertise_progression = spec_history,
        legality_verified = true, legality_source = "NodeBuilderViewBase_1_13_4",
        mapped_penances = mapping.mapped, unmapped_penances = mapping.unmapped,
        class_penances = mapping.class_penances, weapon_penances = mapping.weapon_penances,
        generic_setup_penances = mapping.generic_setup_penances,
        unknown_setup_penances = mapping.unknown_setup_penances,
        simultaneously_actionable_penances = total_count,
        class_actionable_penances = class_count,
        practical_objective_score = practical,
        completion_time_proxy = time_proxy, penance_priority_total = reward,
        combat_score = combat, survival_score = main.survival or 0,
        weapon_meta_version = META and META.version or "unavailable",
        other_actionable_penances = extra_count,
        chordclaw_penance_charges = chordclaw_charges,
        penance_support = penance_support(objectives, chosen_talents),
        enabled_penances = fulfilled,
        archetype = archetype,
    }
end

function API.verify_proposal(profile, selected, diagnostics, layout, specialization)
    if not profile or not diagnostics or diagnostics.legality_verified ~= true or
        type(selected) ~= "table" or type(layout) ~= "table" then
        return false, "missing_legality_proof"
    end
    local known = {}
    for _, node in ipairs(layout.nodes or {}) do known[node.widget_name] = true end
    for _, node in ipairs(specialization and specialization.nodes or {}) do
        known[node.widget_name] = true
    end
    for id in pairs(selected) do
        if not known[id] then return false, "unknown_node:" .. tostring(id) end
    end
    local main_budget = math.max(0, math.min(30, math.floor(tonumber(profile.talent_points) or 0)))
    local main_ok, main_err = API.validate_selection(layout.nodes, selected,
        diagnostics.progression, main_budget, {})
    if not main_ok then return false, main_err end
    if specialization and type(specialization.nodes) == "table" then
        local points=tonumber(profile.expertise_points) or 0
        if points~=points or points==math.huge or points<0 then return false,"invalid_expertise_budget48" end
        local spec_budget = math.floor(points)
        local spec_ok, spec_err = API.validate_selection(specialization.nodes, selected,
            diagnostics.expertise_progression, spec_budget, {})
        if not spec_ok then return false, spec_err end
    end
    return true
end


-- NEXT28: reconstruct a legal order for an existing managed selection before
-- native activation. The same prerequisite/group/budget checker owns both paths.
function API.verify_saved_selection(profile, selected, layout, specialization)
    if type(selected) ~= "table" or not profile or not layout then return nil, "selection_missing" end
    local known, histories, spent = {}, {}, {}
    for index, tree in ipairs({layout, specialization}) do
        local budget
        if index==1 then budget=tonumber(profile.talent_points) or 0
        else budget=tonumber(profile.expertise_points) or 0 end
        if budget~=budget or budget==math.huge or budget<0 then return nil,"invalid_saved_budget48" end
        if index==1 then budget=math.min(30,budget) end
        local indexes, pending = {}, {}
        for _, node in ipairs(tree.nodes or {}) do
            indexes[node.widget_name], known[node.widget_name] = node, true
            local tier = selected[node.widget_name]
            if tier ~= nil then
                if type(tier) ~= "number" or tier < 1 or tier ~= math.floor(tier) or tier > max_tier(node) then
                    return nil, "invalid_tier:" .. tostring(node.widget_name)
                end
                pending[node.widget_name] = tier
            end
        end
        local current = state_new()
        for _ = 1, math.max(1, math.floor(budget) + 1) do
            local advanced = false
            for _, node in ipairs(tree.nodes or {}) do
                local need = pending[node.widget_name]
                if need and (current.selected[node.widget_name] or 0) < need
                    and is_available(node, current, indexes, {}, budget) then
                    current = apply_path(current, {node}, class_name(profile), {}, {}, budget, indexes)
                    advanced = true
                end
            end
            if not advanced then break end
        end
        for name, tier in pairs(pending) do
            if current.selected[name] ~= tier then return nil, "unreachable_saved_node:" .. tostring(name) end
        end
        histories[index], spent[index] = current.history, current.spent
    end
    for name in pairs(selected) do if not known[name] then return nil, "unknown_saved_node:" .. tostring(name) end end
    return {legality_verified = true, progression = histories[1], expertise_progression = histories[2] or {},
        point_budget = math.min(30, tonumber(profile.talent_points) or 0), point_spent = spent[1],
        expertise_budget = tonumber(profile.expertise_points) or 0, expertise_spent = spent[2] or 0,
        unmapped_penances = 0}
end

-- HOTFIX42: score an already-saved preset using CURRENT class objectives.
-- This is a pure read-only function; used to prevent cloning a familiar
-- Skitarius build or a stale previous plan from winning by hysteresis alone.
function API.evaluate_selection(profile, runtime, equipment, layout, specialization, app, selection, available_items)
    local archetype = class_name(profile)
    local objectives = API.objectives(runtime, archetype, app, equipment, available_items or equipment)
    local combined, traits = {}, {}
    for _, node in ipairs(layout and layout.nodes or {}) do combined[#combined + 1] = node end
    for _, node in ipairs(specialization and specialization.nodes or {}) do
        combined[#combined + 1] = node
    end
    for _, item in pairs(equipment or {}) do
        for tag in pairs(tokens_for_weapon(item, archetype)) do traits[tag] = true end
    end
    local selected = type(selection) == "table" and selection or {}
    local talent_set = selected_talents(selected, combined)
    local _, time_proxy, reward, _, extra, class_count, practical = API.score_objectives(
        objectives, talent_set, equipment, false)
    local combat, survival = 0, 0
    for _, node in ipairs(layout and layout.nodes or {}) do
        local tiers = math.max(0, math.floor(tonumber(selected[node.widget_name]) or 0))
        if node.type ~= "start" and tiers > 0 then
            combat = combat + node_base(node, archetype, traits, 15) * tiers
            survival = survival + node_survival(node, archetype, 15) * tiers
        end
    end
    local meta = API.equipment_score(equipment, profile)
    return {count = class_count or 0, practical = practical, combat = combat + (meta.offense or 0),
        survival = survival + (meta.survival or 0), extra_count = extra or 0,
        penance_support = penance_support(objectives, talent_set),
        time = time_proxy, reward = reward}
end

function API.weapon_score(item, profile, penance_weapon_scores, quality, accuracy_empty)
    if not item or (item.item_type ~= "WEAPON_MELEE" and item.item_type ~= "WEAPON_RANGED") then return -1 end
    local p = pattern(item)
    local score = (p and tonumber(penance_weapon_scores and penance_weapon_scores[p]) or 0) * 1000
    local class = class_name(profile)
    local traits = tokens_for_weapon(item, class)
    if class == "psyker" and traits.warp then score = score + 250 end
    -- No permanent Voidstrike preference. Exact headshot penance coverage
    -- is evaluated through objectives(), not an unrelated flat 350 bonus.
    if class == "ogryn" and traits.heavy then score = score + 180 end
    if class == "veteran" and traits.ranged then score = score + 150 end
    if class == "veteran" and traits.ranged and accuracy_empty then
        -- Community-tested for 90%% accuracy / 0 ammo: shotgun close to a
        -- large target, revolver for limited precise shots, or plasma hordes.
        local raw = lower(item.parent_pattern or item.weapon_template or item.name)
        if has(raw, "shotgun") then score = score + 2000
        elseif has(raw, "revolver") then score = score + 1600
        elseif has(raw, "plasma") then score = score + 1150 end
        -- Reliable only when actual ammo statistic is exposed on the item.
        local stats = item.base_stats or item.weapon_stats or {}
        local ammo = tonumber(stats.ammo or stats.ammunition or item.ammo_stat)
        if ammo and ammo >= 0 then
            if ammo <= 1 then score = score + (1 - ammo) * 400
            else score = score + math.max(0, 80 - ammo) * 2 end
        end
    end
    if class == "zealot" and traits.melee then score = score + 150 end
    if class == "cryptic" and traits.energy then score = score + 200 end
    if class == "broker" and traits.ranged then score = score + 100 end
    if class == "adamant" and traits.close then score = score + 100 end
    local pmeta = META and META.profile and META.profile(item, class)
    if pmeta then
        -- Soft shortlist prior only. A weapon that adds a class penance still
        -- wins in the final lexicographic build comparison.
        score = score + pmeta.offense + pmeta.survival * 0.15
    end
    return score + math.min(300, (tonumber(quality) or 0) / 100)
end

function API.equipment_score(weapon_items, profile)
    local archetype = class_name(profile)
    if META and META.equipment_score then
        return META.equipment_score(weapon_items, archetype)
    end
    return {offense=0, survival=0, tags={}, measured_dps=false, confidence="unknown"}
end

return API
