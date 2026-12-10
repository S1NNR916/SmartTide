local mod = get_mod("TalentRefundBelow")

-- HOTFIX7: custom mutations require the complete source-qualified native selection contract.
-- An unsupported selection entry is not an empty talent. Native clicks remain authoritative.
local click_checks = setmetatable({}, {__mode = "k"})
local warned = setmetatable({}, {__mode = "k"})
local choice_popup = setmetatable({}, {__mode = "k"})
local function finite_integer(v)
    return type(v) == "number" and v == v and v >= 0 and v < math.huge and v % 1 == 0
end
local function retire(tree)
    if tree then click_checks[tree] = nil; warned[tree] = nil; choice_popup[tree] = nil end
end
local function _click_mode_passes(key, tree, widget, snapshot)
    local mode = mod:get(key)
    if mode == 0 then return false end
    if mode == 1 then return true end
    if mode ~= 2 then return false end
    local tm = Managers and Managers.time
    local now = tm and type(tm.time) == "function" and tm:time("main")
    local window = mod:get("double_click_window")
    if type(now) ~= "number" or now ~= now or math.abs(now) == math.huge
        or type(window) ~= "number" or window ~= window or window <= 0 or window > 2 then return false end
    local checks = click_checks[tree]
    if not checks or checks.layout ~= snapshot.layout or checks.profile ~= snapshot.profile
        or checks.selection ~= snapshot.selection or checks.widgets ~= tree._widgets_by_name then
        checks = {layout = snapshot.layout, profile = snapshot.profile, selection = snapshot.selection, widgets = tree._widgets_by_name}
        click_checks[tree] = checks
    end
    local previous = checks[key]
    if previous and now >= previous.start and now <= previous.deadline and previous.widget == widget then
        checks[key] = nil
        return true
    end
    checks[key] = {start = now, deadline = now + window, widget = widget}
    return false
end

local function _node_has_points(tree, node, widget)
    if type(node) ~= "table" or type(widget) ~= "table" or widget.name ~= node.widget_name
        or type(widget.content) ~= "table" or widget.content.node_data ~= node
        or type(tree._node_widget_tiers) ~= "table" then return "INVALID_NODE_CONTEXT" end
    local raw = tree._node_widget_tiers[node.widget_name]
    -- 1.14 NodeBuilderViewBase stores {tier, choice}; zero-cost selections
    -- still have positive tiers. Never convert a malformed entry into empty.
    if raw ~= nil then
        if type(raw) ~= "table" or not finite_integer(raw.tier) or raw.tier < 1 then return "UNKNOWN_SELECTION_SCHEMA" end
        for key in pairs(raw) do if key~="tier" and key~="choice" then return "UNKNOWN_SELECTION_SCHEMA" end end
        local choice=raw.choice
        if choice~=nil and (not finite_integer(choice) or choice>0 and
            (type(node.choices)~="table" or type(node.choices[choice])~="table")) then return "UNKNOWN_SELECTION_SCHEMA" end
    end
    if type(tree._node_tiers_by_widget) ~= "function" or type(tree._node_points_by_widget)~="function" then return "UNKNOWN_SELECTION_SCHEMA" end
    local tier, maximum = tree:_node_tiers_by_widget(widget)
    local points, max_points=tree:_node_points_by_widget(widget)
    if not finite_integer(tier) or not finite_integer(maximum) or tier > maximum
        or (raw == nil and (tier ~= 0 or points~=nil))
        or (raw ~= nil and (raw.tier ~= tier or points~=tier*node.cost))
        or max_points~=(node.max_points or 0) then return "UNKNOWN_SELECTION_SCHEMA" end
    return tier > 0 and "KNOWN_SELECTED" or "KNOWN_EMPTY", tier, maximum
end

local function snapshot(tree, widget)
    if type(tree) ~= "table" or tree._is_own_player ~= true or tree._is_readonly
        or not tree._preview_player or type(tree._player) ~= "function" or tree:_player() ~= tree._preview_player
        or type(tree.get_active_layout) ~= "function" or type(tree._widgets_by_name) ~= "table"
        or type(tree._node_widget_tiers) ~= "table" or type(tree._incompatible_talents) ~= "table" or type(widget) ~= "table"
        or type(widget.content) ~= "table" then return nil, "INVALID_NODE_CONTEXT" end
    local layout = tree:get_active_layout()
    if type(layout) ~= "table" or layout ~= tree._active_layout or type(layout.nodes) ~= "table"
        or #layout.nodes == 0 or #layout.nodes > 512 then return nil, "INVALID_NODE_CONTEXT" end
    local profile = type(tree._preview_player.profile) == "function" and tree._preview_player:profile()
    if not profile then return nil, "INVALID_NODE_CONTEXT" end
    for _, method in ipairs({"_points_available", "_can_remove_point_in_node", "_has_points_spent_in_parents",
        "_node_availability_status", "_remove_node_point_on_widget", "_add_node_point_on_widget", "_has_conflicting_abilities"}) do
        if type(tree[method]) ~= "function" then return nil, "INVALID_NODE_CONTEXT" end
    end
    local a = {layout = layout, profile = profile, player = tree._preview_player, selection = tree._node_widget_tiers,
        nodes = {}, tiers = {}, maximum = {}, widgets = {}, ordered = layout.nodes}
    -- Native point sums and removal/ability callbacks can inspect the whole layout.
    -- Validate every stored entry and every graph edge before ANY custom removal.
    for i = 1, #layout.nodes do
        local n = layout.nodes[i]
        if type(n) ~= "table" or type(n.widget_name) ~= "string" or a.nodes[n.widget_name]
            or type(n.type) ~= "string" or type(n.requirements) ~= "table" or type(n.parents) ~= "table"
            or type(n.children) ~= "table" or not finite_integer(n.cost) or not finite_integer(n.max_points or 0) then
            return nil, "INVALID_NODE_CONTEXT"
        end
        local w = tree._widgets_by_name[n.widget_name]
        local state, tier, maximum = _node_has_points(tree, n, w)
        if state ~= "KNOWN_EMPTY" and state ~= "KNOWN_SELECTED" then return nil, state end
        a.nodes[n.widget_name], a.widgets[n.widget_name], a.tiers[n.widget_name], a.maximum[n.widget_name] = n, w, tier, maximum
    end
    for k in pairs(a.selection) do if not a.nodes[k] then return nil, "UNKNOWN_SELECTION_SCHEMA" end end
    for _, n in ipairs(a.ordered) do
        for _, name in ipairs(n.parents) do if not a.nodes[name] then return nil, "INVALID_NODE_CONTEXT" end end
        for _, name in ipairs(n.children) do if not a.nodes[name] then return nil, "INVALID_NODE_CONTEXT" end end
        local r = n.requirements
        if (r.min_points_spent ~= nil and not finite_integer(r.min_points_spent))
            or (r.children_unlock_points ~= nil and not finite_integer(r.children_unlock_points))
            or (r.all_parents_chosen ~= nil and type(r.all_parents_chosen) ~= "boolean")
            or (r.exclusive_group ~= nil and type(r.exclusive_group) ~= "string")
            or (r.min_points_spent_in_group ~= nil and type(r.min_points_spent_in_group) ~= "string")
            or (r.incompatible_talent ~= nil and type(r.incompatible_talent) ~= "string")
            or (n.group_name ~= nil and type(n.group_name) ~= "string")
            or (n.type ~= "start" and #n.parents == 0) then return nil, "UNKNOWN_SELECTION_SCHEMA" end
    end
    local node = widget.content.node_data
    if type(node) ~= "table" or a.nodes[widget.name] ~= node or a.widgets[widget.name] ~= widget or node.type == "start" then
        return nil, "INVALID_NODE_CONTEXT"
    end
    local available = tree:_points_available()
    if not finite_integer(available) then return nil, "UNKNOWN_SELECTION_SCHEMA" end
    a.available = available
    return a, node
end

local function _get_node_exclusive_blocker(a, node)
    local group = node.requirements.exclusive_group
    if not group or group == "" then return nil end
    local blocker
    for _, n in ipairs(a.ordered) do
        if n ~= node and n.requirements.exclusive_group == group and a.tiers[n.widget_name] > 0 then
            if blocker then return nil, true end
            blocker = n
        end
    end
    return blocker, false
end

local function projected(a, removed, added)
    local tiers, reachable, total, groups = {}, {}, 0, {}
    for _, n in ipairs(a.ordered) do
        local k = n.widget_name
        local remaining=removed[k]
        tiers[k] = type(remaining)=="number" and remaining or (remaining and 0 or (n == added and 1 or a.tiers[k]))
        if n.type == "start" then reachable[k] = true end
        local points = tiers[k] * n.cost
        total = total + points
        if n.group_name then groups[n.group_name] = (groups[n.group_name] or 0) + points end
    end
    -- Monotonic reachability handles native bridge links without recursive cycles.
    for _ = 1, #a.ordered do
        local changed = false
        for _, n in ipairs(a.ordered) do
            local k = n.widget_name
            if not reachable[k] and tiers[k] > 0 then
                local any, all = false, true
                for _, parent in ipairs(n.parents) do
                    local pn = a.nodes[parent]
                    local ok = reachable[parent] and (pn.type == "start" or tiers[parent] > 0
                        and tiers[parent] * pn.cost >= (pn.requirements.children_unlock_points or 0))
                    any = any or ok
                    all = all and reachable[parent] and tiers[parent] > 0
                        and tiers[parent] * pn.cost >= (pn.requirements.children_unlock_points or 0)
                end
                if (#n.parents == 0 or any) and (not n.requirements.all_parents_chosen or all) then
                    reachable[k] = true; changed = true
                end
            end
        end
        if not changed then break end
    end
    return tiers, reachable, total, groups
end

local function native_modifier(parent, child)
    return (parent.type == "ability" or parent.type == "ability_modifier") and child.type == "ability_modifier"
        or (parent.type == "ability_choice" or parent.type == "ability_choice_modifier") and child.type == "ability_choice_modifier"
        or (parent.type == "aura" or parent.type == "aura_modifier") and child.type == "aura_modifier"
        or (parent.type == "tactical" or parent.type == "tactical_modifier") and child.type == "tactical_modifier"
end

local function _remove_modifier_nodes(a, root, removed)
    local seen = {}
    local function walk(n)
        if seen[n.widget_name] then return end
        seen[n.widget_name] = true
        for _, k in ipairs(n.children) do
            local child = a.nodes[k]
            if native_modifier(n, child) then
                if a.tiers[k] > 0 then removed[k] = true end
                walk(child)
            end
        end
    end
    if root.type=="ability" or root.type=="ability_choice" or root.type=="aura" or root.type=="tactical" then walk(root) end
end

local function _remove_dependents(a, root, full, added, root_remaining)
    local removed = {[root.widget_name] = root_remaining~=nil and root_remaining or true}
    if not root_remaining or root_remaining==0 then _remove_modifier_nodes(a, root, removed) end
    if full then
        -- Only remove selected descendants that genuinely lose native connectivity.
        local _, before = projected(a, {})
        for _ = 1, #a.ordered do
            local _, after = projected(a, removed, added)
            local changed = false
            for _, n in ipairs(a.ordered) do
                local k = n.widget_name
                if n.type ~= "start" and a.tiers[k] > 0 and before[k] and not after[k] and not removed[k] then
                    removed[k] = true; _remove_modifier_nodes(a, n, removed); changed = true
                end
            end
            if not changed then break end
        end
    end
    return removed
end

local function validate_plan(tree, a, root, removed, added, root_native)
    local tiers, reachable, total, groups = projected(a, removed, added)
    local _, _, old_total = projected(a, {})
    if total > old_total + a.available then return nil end
    local ns = CLASS.NodeBuilderViewBase and CLASS.NodeBuilderViewBase.NODE_STATUS
    if type(ns) ~= "table" or ns.locked == nil then return nil end
    local count = 0
    for _, n in ipairs(a.ordered) do
        local k, r = n.widget_name, n.requirements
        if removed[k] then
            local multi_root=root_native and n==root and type(removed[k])=="number" and removed[k]>0
            if n.type=="start" or (not multi_root and a.tiers[k]~=1)
                or (multi_root and removed[k]~=a.tiers[k]-1)
                or tree:_can_remove_point_in_node(n)~=true then return nil end
            local status=tree:_node_availability_status(n,true)
            if status==nil or status==ns.locked
                or multi_root and status~=ns.capped and status~=ns.available then return nil end
            count=count+1
        end
        if tiers[k] > 0 and n.type ~= "start" then
            if not reachable[k] then return nil end
            local required = r.min_points_spent
            if required then
                local group = r.min_points_spent_in_group
                local points = group and group ~= "" and (groups[group] or 0) or total - tiers[k] * n.cost
                if n == added and group and group ~= "" and n.group_name == group then points = points - n.cost end
                if points < required then return nil end
            end
            if added and n ~= added then
                local ar = added.requirements
                if (ar.exclusive_group and ar.exclusive_group ~= "" and ar.exclusive_group == r.exclusive_group)
                    or (ar.incompatible_talent and ar.incompatible_talent ~= "" and ar.incompatible_talent == n.talent)
                    or (r.incompatible_talent and r.incompatible_talent ~= "" and r.incompatible_talent == added.talent)
                    or tree:_has_conflicting_abilities(a.widgets[added.widget_name], a.widgets[k]) ~= false then return nil end
            end
        end
    end
    if count == 0 then return nil end
    if added and (a.maximum[added.widget_name] < 1 or a.tiers[added.widget_name] ~= 0 or added.cost ~= 1
        or not reachable[added.widget_name] or old_total - total + a.available + added.cost < 1) then return nil end
    -- A custom right click leaves its root to the ordinary native click, so
    -- make sure removal of its children cannot lock that final native operation.
    if root_native then
        local r = root.requirements
        if r.min_points_spent then
            local group = r.min_points_spent_in_group
            local points = group and group ~= "" and (groups[group] or 0) + (root.group_name == group and root.cost or 0)
                or total - tiers[root.widget_name] * root.cost
            if points < r.min_points_spent then return nil end
        end
        local status = tree:_node_availability_status(root, true)
        if status == ns.locked or status == nil then return nil end
    end
    -- Deterministic descendant-first order. A cyclic selected removal group
    -- has no independently qualified leaf order and is left to native input.
    local plan, done = {}, {}
    for _ = 1, count do
        local found
        for _, n in ipairs(a.ordered) do
            local k = n.widget_name
            if removed[k] and not done[k] and (n ~= root or #plan == count - 1) then
                local leaf = true
                for _, c in ipairs(n.children) do if removed[c] and not done[c] and c ~= k then leaf = false; break end end
                if leaf then found = n; break end
            end
        end
        if not found then return nil end
        done[found.widget_name] = true; plan[#plan + 1] = found
    end
    -- Custom descendant removals remain fully selected one-tier nodes. An
    -- uncapped stat/iconic root still uses the native right-click path. Its
    -- retained tier is reachable and meets the projected spending gates above.
    for _, n in ipairs(plan) do
        if a.maximum[n.widget_name]~=1 and not (root_native and n==root and type(removed[n.widget_name])=="number" and removed[n.widget_name]>0) then return nil end
    end
    if root_native then plan[#plan] = nil end
    return plan
end

local function _is_sibling_swappable(a, node, sibling)
    if a.tiers[sibling.widget_name] ~= 1 or sibling.type == "start" then return false end
    local removed = _remove_dependents(a, sibling, false, node)
    local _, reachable = projected(a, removed, node)
    for _, n in ipairs(a.ordered) do
        local k = n.widget_name
        if n.type ~= "start" and a.tiers[k] > 0 and not removed[k] and not reachable[k] then return false end
    end
    return reachable[node.widget_name] == true
end
local function _find_swappable_sibling(a, node)
    for _, k in ipairs(node.parents) do
        local parent = a.nodes[k]
        if parent.type == "start" or a.tiers[k] > 0 then
            for _, child in ipairs(parent.children) do
                local sibling = a.nodes[child]
                if sibling ~= node and _is_sibling_swappable(a, node, sibling) then return sibling end
            end
        end
    end
end

local function preflight(tree, widget, left)
    local a, node = snapshot(tree, widget)
    if not a then return nil, node end
    local tier = a.tiers[node.widget_name]
    local root, added, full, root_remaining
    if left then
        if tier ~= 0 or type(node.choices)=="table" and #node.choices>0
            or not _click_mode_passes("swap_exclusives", tree, widget, a) then return nil end
        local has, count = tree:_has_points_spent_in_parents(node)
        if has ~= true or not finite_integer(count) or count == 0 then return nil end
        local ambiguous
        root, ambiguous = _get_node_exclusive_blocker(a, node)
        if ambiguous then return nil end
        if not root and a.available == 0 and mod:get("swap_siblings") then root = _find_swappable_sibling(a, node) end
        if not root then return nil end
        added = node
    else
        -- Do not temporarily buy an empty node just to refund it. Empty is
        -- ordinary native input, and unknown is never empty.
        if tier<1 then return nil end
        full = _click_mode_passes("remove_dependents", tree, widget, a)
        if tier>1 then
            -- Native right click removes one tier, including an uncapped
            -- selected stat/iconic node that still qualifies as available.
            if not full or (node.type~="stat" and node.type~="iconic") then return nil end
            root_remaining=tier-1
        end
        root = node
    end
    local removed = _remove_dependents(a, root, full, added, root_remaining)
    local plan = validate_plan(tree, a, root, removed, added, not left)
    if plan then return {snapshot = a, plan = plan} end
end

local function custom(tree, widget, left, optional_choice)
    -- Choice addition opens a native popup and can be cancelled. Do not
    -- perform custom removals before native choice confirmation.
    if left and optional_choice ~= nil then retire(tree); return end
    -- Optional read-only native preflight may be unavailable in another build.
    -- Native mutations and the actual click are deliberately OUTSIDE this pcall.
    local ok, tx, why = pcall(preflight, tree, widget, left)
    if not ok or not tx then
        if type(tree) == "table" and (not ok or why == "UNKNOWN_SELECTION_SCHEMA") then
            if not warned[tree] then
                warned[tree] = true
                mod:warning("TalentRefundBelow HOTFIX7: custom operation unavailable for current native selection; native click preserved")
            end
            click_checks[tree] = nil
        end
        return
    end
    local a = tx.snapshot
    for _, n in ipairs(tx.plan) do
        local k = n.widget_name
        if tree._active_layout ~= a.layout or tree._preview_player ~= a.player or tree._node_widget_tiers ~= a.selection
            or tree._is_own_player ~= true or tree._is_readonly or type(tree._widgets_by_name) ~= "table"
            or tree._widgets_by_name[k] ~= a.widgets[k] then return end
        local state, tier = _node_has_points(tree, n, a.widgets[k])
        if state == "KNOWN_SELECTED" and tier == 1 and tree:_can_remove_point_in_node(n) == true then
            tree:_remove_node_point_on_widget(a.widgets[k])
        elseif state ~= "KNOWN_EMPTY" then return end
    end
end

-- No unconditional _can_remove_point_in_node override. The actual native
-- method decides normal and custom removal legality. Forward every argument
-- (including optional_choice) and the original complete return sequence once.
mod:hook(CLASS.TalentBuilderView, "_on_node_widget_right_pressed", function(func, self, widget, ...)
    custom(self, widget, false)
    return func(self, widget, ...)
end)
mod:hook(CLASS.TalentBuilderView, "_on_node_widget_left_pressed", function(func, self, widget, ...)
    custom(self, widget, true, ...)
    return func(self, widget, ...)
end)
-- The popup's disabled field is a presentation-time snapshot. Native left
-- admission accepts any available choice, not necessarily this choice.
mod:hook_safe(CLASS.TalentBuilderView, "_show_node_choice_popup", function(self, widget)
    if self._pending_choice_widget==widget and self._choice_grid then
        choice_popup[self]={node=widget,grid=self._choice_grid,layout=self._active_layout,
            player=self._preview_player,selection=self._node_widget_tiers,preset=self._active_profile_preset_id}
    else
        choice_popup[self]=nil
    end
end)
mod:hook(CLASS.TalentBuilderView, "_on_node_choice_confirmed", function(func,self,widget,element,...)
    local pending=self._pending_choice_widget
    if pending then
        local popup=choice_popup[self]
        local grid=self._choice_grid
        if not popup or grid~=popup.grid or pending~=popup.node or self._active_layout~=popup.layout
            or self._preview_player~=popup.player or self._node_widget_tiers~=popup.selection
            or self._active_profile_preset_id~=popup.preset or grid._present_grid_layout
            or type(grid.widgets)~="function" or type(widget)~="table" or type(widget.content)~="table"
            or type(element)~="table" or widget.content.element~=element then return end
        local widgets=grid:widgets()
        if type(widgets)~="table" or not table.contains(widgets,widget) then return end
        if element.disabled then return func(self,widget,element,...) end
        local node=pending.content and pending.content.node_data
        local index=element.choice_index
        local valid=type(node)=="table" and type(node.choices)=="table"
            and finite_integer(index) and index>0 and node.choices[index]==element.choice
            and type(self._widgets_by_name)=="table" and self._widgets_by_name[node.widget_name]==pending
            and self._is_own_player==true and not self._is_readonly
            and self:_is_choice_available(node,element.choice)==true
        if not valid then self._close_choice_grid_next_frame=true;retire(self);return end
    end
    return func(self,widget,element,...)
end)
mod:hook_safe(CLASS.TalentBuilderView, "on_exit", retire)
mod:hook_safe(CLASS.TalentBuilderView, "event_on_profile_preset_changed", retire)
mod:hook_safe(CLASS.TalentBuilderView, "_close_choice_window", function(self) choice_popup[self]=nil end)
mod:hook_safe("NodeBuilderViewBase", "_destroy_node_widget", retire)
mod:hook_safe("NodeBuilderViewBase", "_activate_layout_by_name", retire)
mod.on_disabled = function() click_checks = setmetatable({}, {__mode = "k"}); warned = setmetatable({}, {__mode = "k"}) end
mod.on_unload = mod.on_disabled
