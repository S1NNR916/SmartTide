-- The Loadout Vault window: the backups on the left, the selected one's contents and the talent tree
-- it was built from on the right.

require("scripts/ui/views/base_view")

local definition_path = "loadout_vault/scripts/mods/loadout_vault/loadout_vault_view_definitions"

local LoadoutVaultView = class("LoadoutVaultView", "BaseView")

local ROW_COUNT = 13
local PAGE_STEP = ROW_COUNT

-- The dials the game's own node material takes: a node the backup spent points in is drawn full, and one
-- it did not is dimmed the way the game dims a locked node - intensity -0.65, frame at 0.7.
local TREE_LIT_INTENSITY = 0
local TREE_DIM_INTENSITY = -0.65
local TREE_LIT_SATURATION = 1
local TREE_DIM_SATURATION = 0.25
local TREE_DIM_FRAME_INTENSITY = 0.7

local TREE_LINK_COLOUR = { 90, 128, 140, 168 }
-- A link whose two ends were both taken is lit in the blue the game's own tree draws a chosen path in.
local TREE_LIT_LINK_COLOUR = { 255, 127, 205, 240 }
local TREE_LINK_MATERIAL = "content/ui/materials/backgrounds/default_square"
local TREE_LINK_THICKNESS = 2

-- The parts of the floating box that follows the mouse over a node, drawn in this order: the box itself,
-- then what kind of node it is, the talent's name and what it does.
local TIP_WIDGETS = {
	"tree_tip_panel",
	"tree_tip_kind",
	"tree_tip_title",
	"tree_tip_body",
}
-- What a line of the fallback reads as when the text metrics cannot be read at all.
local TIP_FALLBACK_LINE_CHARS = 44

-- The box that says what the button under the mouse does: the panel and its one line of text.
local BUTTON_TIP_WIDGETS = { "button_tip_panel", "button_tip_text" }
-- What each of those buttons does, by the widget the layout draws it as: the window looks the hovered
-- button up here, so a button with nothing to say simply has no entry.
local BUTTON_TIPS = {
	act_new = "vault_new_tip",
	act_apply = "vault_apply_tip",
	act_delete = "vault_delete_tip",
	act_rename = "vault_rename_tip",
	act_export = "vault_export_tip",
	act_import = "vault_import_tip",
	act_close = "vault_close_tip",
}

-- The angle a quad is rotated to when it is laid along the line between two points. The renderer measures
-- its rotation the other way round from a screen whose y runs downwards - the engine's own line drawer
-- negates `atan2` for the same reason - so without the sign a line lands mirrored beside its node.
local function link_angle(dy, dx)
	local angle

	if math.atan2 then
		angle = math.atan2(dy, dx)
	else
		local ok, value = pcall(math.atan, dy, dx)

		angle = (ok and type(value) == "number") and value or 0
	end

	return -angle
end

local function copy_colour(target, source)
	if not target or not source then
		return
	end

	target[1] = source[1]
	target[2] = source[2]
	target[3] = source[3]
	target[4] = source[4]
end

LoadoutVaultView.init = function (self, settings, context)
	local definitions = require(definition_path)

	LoadoutVaultView.super.init(self, definitions, settings, context)

	self._vault = (context and context.vault_mod) or get_mod("loadout_vault")
	self._layout = definitions.layout or {}
	self._page = 1
	self._selected_id = nil
	-- Which of the class's trees the tree column shows: nil lets the window pick the one the backup used.
	self._tree_choice = nil
	self._tree_mode = nil
	self._row_entry = {}
	-- Rearranging: the backup being dragged (nil when none is) and whether the mouse button is still down.
	self._move = nil
	self._mouse_held = false
	self._pass_input = false
	-- Nothing under the window is drawn: the screen below (the Operative screen) draws its top panel as an
	-- ELEMENT at a layer of its own (100), which lands above this window's widgets whatever block the view
	-- handler gives this view - so that panel showed up as a header over the window. The game's own
	-- full-screen views turn this off too.
	self._pass_draw = false
	-- Which nodes the last tree pass drew, and which of them the tip was built for.
	self._tree_hover = {}
	-- The parts of the tip are built visible, and an empty box must never be drawn before anything is
	-- under the mouse, so they start off the window.
	self:_hide_tree_tip(self._widgets_by_name)
	self:_hide_button_tip(self._widgets_by_name)
end

local function V(self, key, ...)
	local vault = self._vault

	if not vault or type(vault.localize) ~= "function" then
		return key
	end

	local ok, text = pcall(vault.localize, vault, key, ...)

	if ok and type(text) == "string" and text ~= "" then
		return text
	end

	return key
end

local function widgets(self)
	return self._widgets_by_name
end

local function set_text(w, name, text)
	local widget = w[name]

	if widget then
		widget.content.text = text or ""
	end
end

local function set_button(w, name, text)
	local widget = w[name]

	if widget then
		widget.content.original_text = text or ""
		widget.content.text = text or ""
	end
end

-- The click the game's own buttons play on press, asked of the mod once and remembered.
local function click_sound(self)
	if not self._click_sound then
		local vault = self._vault
		local sound

		if vault and type(vault.ui_click_sound) == "function" then
			local ok, value = pcall(vault.ui_click_sound)

			if ok and type(value) == "string" and value ~= "" then
				sound = value
			end
		end

		self._click_sound = sound or "wwise/events/ui/play_ui_click"
	end

	return self._click_sound
end

LoadoutVaultView.on_enter = function (self)
	LoadoutVaultView.super.on_enter(self)

	self._allow_close_hotkey = true

	if self._vault then
		self._vault._view = self
	end

	self:_set_static_labels()
	self:_wire_callbacks()

	if self._vault and type(self._vault.refresh_inventory) == "function" then
		pcall(self._vault.refresh_inventory, function()
			if not self._destroyed then
				self:refresh()
			end
		end)
	end

	self:refresh()
end

LoadoutVaultView.on_exit = function (self)
	self._destroyed = true
	self._move = nil

	if self._vault and self._vault._view == self then
		self._vault._view = nil
	end

	LoadoutVaultView.super.on_exit(self)
end

LoadoutVaultView._set_static_labels = function (self)
	local w = widgets(self)

	set_text(w, "title", V(self, "vault_title"))
	set_text(w, "subtitle", V(self, "vault_subtitle"))

	-- The gear column is separated into two groups the way the game's own item list separates them.
	set_text(w, "gear_weapons_header", V(self, "group_weapons"))
	set_text(w, "gear_curios_header", V(self, "group_curios"))

	set_button(w, "page_prev", V(self, "vault_prev"))
	set_button(w, "page_next", V(self, "vault_next"))
	set_button(w, "act_new", V(self, "vault_new"))
	set_button(w, "act_apply", V(self, "vault_apply"))
	set_button(w, "act_delete", V(self, "vault_delete"))
	set_button(w, "act_rename", V(self, "vault_rename"))
	set_button(w, "act_export", V(self, "vault_export"))
	set_button(w, "act_import", V(self, "vault_import"))
	set_button(w, "act_close", V(self, "vault_close"))
end

LoadoutVaultView._wire_callbacks = function (self)
	local w = widgets(self)
	local click = click_sound(self)

	-- Every button in the window plays the click the game's own buttons play, rows included: a press that
	-- is silent reads as a press that did nothing.
	local function wire(widget, ...)
		if not widget or not widget.content or not widget.content.hotspot then
			return
		end

		widget.content.hotspot.on_pressed_sound = click

		if select("#", ...) > 0 then
			widget.content.hotspot.pressed_callback = callback(self, ...)
		end
	end

	for i = 1, ROW_COUNT do
		wire(w["row_" .. i], "cb_row", i)
	end

	wire(w.page_prev, "cb_page", -1)
	wire(w.page_next, "cb_page", 1)
	wire(w.act_new, "cb_new")
	wire(w.act_apply, "cb_apply")
	wire(w.act_delete, "cb_delete")
	wire(w.act_rename, "cb_rename")
	wire(w.act_export, "cb_export")
	wire(w.act_import, "cb_import")
	wire(w.act_close, "cb_close")
	wire(w.tree_switch, "cb_tree_switch")
end

LoadoutVaultView._entries = function (self)
	if not self._vault or type(self._vault.backups) ~= "function" then
		return {}
	end

	local ok, entries = pcall(self._vault.backups)

	if ok and type(entries) == "table" then
		return entries
	end

	return {}
end

LoadoutVaultView._entry_for = function (self, id)
	local entries = self:_entries()

	for i = 1, #entries do
		if entries[i].id == id then
			return entries[i]
		end
	end

	return nil
end

LoadoutVaultView._selected_entry = function (self)
	if not self._selected_id then
		return nil
	end

	return self:_entry_for(self._selected_id)
end

LoadoutVaultView.refresh = function (self)
	local w = widgets(self)

	if not w then
		return
	end

	-- The tree, and the box over it, are rebuilt from the selection: the tip cannot outlive the node it
	-- was built for, or it would sit over the tree naming something that is no longer under it.
	self:_hide_tree_tip(w)
	self:_hide_button_tip(w)

	local entries = self:_entries()
	local pages = math.max(1, math.ceil(#entries / PAGE_STEP))

	if self._page > pages then
		self._page = pages
	end

	if self._page < 1 then
		self._page = 1
	end

	if self._selected_id and not self:_entry_for(self._selected_id) then
		self._selected_id = nil
	end

	if not self._selected_id and #entries > 0 then
		self._selected_id = entries[1].id
	end

	local first = (self._page - 1) * PAGE_STEP

	self._row_entry = {}

	for i = 1, ROW_COUNT do
		local button = w["row_" .. i]
		local entry = entries[first + i]

		if button then
			if entry then
				local label = entry.name or ""

				button.visible = true
				button.content.original_text = label
				button.content.text = label
				button.content.hotspot.disabled = false
				button.content.hotspot.is_selected = (entry.id == self._selected_id)

				self._row_entry[i] = entry
			else
				button.visible = false
				button.content.original_text = ""
				button.content.text = ""
				button.content.hotspot.disabled = true
				button.content.hotspot.is_selected = false

				self._row_entry[i] = nil
			end
		end
	end

	-- A refresh with nothing being dragged - a page turn, a new selection, a drop that has just landed - takes
	-- the lit row back off the window.
	if not self._move then
		self:_place_drop_line(w, nil)
	end

	set_text(w, "page_label", V(self, "vault_page", self._page, pages))

	if w.page_prev then
		w.page_prev.content.hotspot.disabled = (self._page <= 1)
	end

	if w.page_next then
		w.page_next.content.hotspot.disabled = (self._page >= pages)
	end

	self:_refresh_detail(w, entries)
end

LoadoutVaultView._refresh_detail = function (self, w, entries)
	local entry = self:_selected_entry()

	if not entry then
		set_text(w, "detail_name", V(self, "vault_nothing_selected"))
		set_text(w, "detail_body", #entries == 0 and V(self, "vault_empty") or "")
		self:_refresh_gear(w, nil)
		self:_refresh_tree(w, nil)

		return
	end

	set_text(w, "detail_name", entry.name)

	local body = ""

	if self._vault and type(self._vault.describe_backup) == "function" then
		local ok, text = pcall(self._vault.describe_backup, entry)

		if ok and type(text) == "string" then
			body = text
		end
	end

	set_text(w, "detail_body", body)

	self:_refresh_gear(w, entry)
	self:_refresh_tree(w, entry)
end

-- Puts the backup's gear in the panel the way it is read: the two weapons on cards of their own, and
-- the three curios as one group under them.
LoadoutVaultView._refresh_gear = function (self, w, entry)
	local gear

	if entry and self._vault and type(self._vault.describe_gear) == "function" then
		local ok, value = pcall(self._vault.describe_gear, entry)

		if ok and type(value) == "table" then
			gear = value
		end
	end

	local weapons = gear and gear.weapons or {}
	local curios = gear and gear.curios or {}
	local layout = self._layout

	for i = 1, (layout.weapon_card_count or 0) do
		local row = weapons[i]
		local card = w["gear_card_" .. i]
		local icon = w["gear_icon_" .. i]
		local name = w["gear_name_" .. i]
		local perks = w["gear_perks_" .. i]
		local blessings = w["gear_bless_" .. i]

		if card then
			card.visible = row ~= nil
		end

		if icon then
			icon.visible = row ~= nil and row.icon ~= nil

			if row and row.icon then
				icon.content.icon = row.icon
			end
		end

		if name then
			name.visible = row ~= nil
			-- The card sits under a heading that already says which weapon it is, so the name is just the
			-- name.
			name.content.text = row and row.label or ""
		end

		if perks then
			perks.visible = row ~= nil and row.perks ~= nil
			perks.content.text = row and row.perks or ""
		end

		if blessings then
			blessings.visible = row ~= nil and row.blessings ~= nil
			blessings.content.text = row and row.blessings or ""
		end
	end

	if w.gear_weapons_header then
		w.gear_weapons_header.visible = #weapons > 0
	end

	if w.gear_curios_header then
		w.gear_curios_header.visible = #curios > 0
	end

	for i = 1, (layout.curio_card_count or 0) do
		local row = curios[i]
		local card = w["gear_curio_card_" .. i]
		local line = w["gear_curio_" .. i]
		local perks = w["gear_curio_perks_" .. i]

		if card then
			card.visible = row ~= nil
		end

		if line then
			line.visible = row ~= nil and row.line ~= nil
			line.content.text = row and row.line or ""
		end

		if perks then
			perks.visible = row ~= nil and row.perks ~= nil
			perks.content.text = row and row.perks or ""
		end
	end
end

-- Draws the tree the backup's talent points were spent in, the way the game's own talent builder draws it:
-- every node wearing its own artwork inside the frame its type wears, joined to its parents by a line, with
-- the nodes the backup took lit up. The nodes keep the tree's own proportions, whatever the panel's shape.
LoadoutVaultView._refresh_tree = function (self, w, entry)
	local layout = self._layout
	local box_w = layout.tree_column_w or 420
	local units = layout.tree_node_units or 70
	local node_max = layout.tree_node_max or 0

	local tree

	if entry and self._vault and type(self._vault.talent_tree) == "function" then
		local ok, value = pcall(self._vault.talent_tree, entry, self._tree_choice)

		if ok and type(value) == "table" then
			tree = value
		end
	end

	self._tree_mode = tree and tree.mode or nil

	-- A class with more than one tree gets a button over it naming the tree a press would show instead, and
	-- that button takes a strip off the top of the column, so the tree box is shorter by its height.
	local switch_h = self:_refresh_tree_switch(w) and (layout.tree_switch_h or 0) or 0
	local box_h = (layout.tree_column_h or 520) - switch_h
	local down = math.floor(switch_h * 0.5)

	local scale = 0
	local draw_w = 0
	local draw_h = 0
	local unit_max = units

	if tree and tree.nodes then
		for i = 1, #tree.nodes do
			local size = tree.nodes[i].size

			if size and size > unit_max then
				unit_max = size
			end
		end
	end

	if tree and tree.span_x and tree.span_y and tree.nodes then
		-- A node is placed by its top left corner, so the widest node's worth of room is taken off each
		-- end of the box: without it the outermost nodes are drawn past the panel and clipped.
		scale = math.min(box_w / math.max(tree.span_x + unit_max * 2, 1),
			box_h / math.max(tree.span_y + unit_max * 2, 1))
		draw_w = tree.span_x * scale
		draw_h = tree.span_y * scale
	end

	-- Placing by top left leaves the tree half a node off centre, so that half is taken back off.
	local shift = math.floor(unit_max * scale * 0.5)

	local placed = {}

	self._tree_hover = {}
	-- The tip is rebuilt against the boxes this pass draws, so a tree that moved (a switch, a new
	-- selection, a new page) drops the old one.
	self._tip_node = nil

	for i = 1, node_max do
		local widget = w["tree_node_" .. i]
		local tree_node = tree and tree.nodes and tree.nodes[i] or nil

		if widget then
			if tree_node and scale > 0 then
				-- Every node is drawn at the size its own type calls for, so a keystone reads as a
				-- keystone and a small stat node as a stat node, the way the tree itself reads.
				local size = math.max(5, math.min(56, math.floor(scale * (tree_node.size or units))))
				local x = math.floor((tree_node.nx - 0.5) * draw_w) - shift
				local y = math.floor((tree_node.ny - 0.5) * draw_h) - shift + down

				widget.visible = true
				widget.offset = widget.offset or { 0, 0, 0 }
				widget.offset[1] = x
				widget.offset[2] = y

				placed[i] = { x = x, y = y, half = size * 0.5 }
				self._tree_hover[#self._tree_hover + 1] = {
					widget = widget,
					node = tree_node,
					x = x,
					y = y,
					size = size,
				}

				self:_paint_node(widget, tree_node, size)
			else
				widget.visible = false
			end
		end
	end

	self:_refresh_links(w, tree, placed)
end

-- The switch over the tree, for a class with more than one: it names the tree a press would show instead
-- and is off the window entirely when there is nothing to switch to. Answers whether it is showing.
LoadoutVaultView._refresh_tree_switch = function (self, w)
	local button = w.tree_switch
	local label

	if button and self._vault and type(self._vault.tree_switch_label) == "function" then
		local ok, value = pcall(self._vault.tree_switch_label, self._tree_mode)

		if ok and type(value) == "string" and value ~= "" then
			label = value
		end
	end

	if not button then
		return label ~= nil
	end

	button.visible = label ~= nil

	if label then
		button.content.original_text = label
		button.content.text = label
	end

	return label ~= nil
end

-- One talent node, drawn through the game's own node material: the artwork, the frame its type wears,
-- the ramp that colours it and the mask that shapes it are all values of that one material, and the
-- node is lit or dimmed by the material's own intensity and saturation dials.
LoadoutVaultView._paint_node = function (self, widget, tree_node, size)
	local styles = widget.style
	local icon = styles and styles.icon
	local values = icon and icon.material_values

	if widget.content then
		widget.content.icon = tree_node.material
		widget.content.small_frame = tree_node.stat == true
		-- The globe a Stimm Lab starting node draws inside its centre frame, or nothing - which is what
		-- keeps a widget handed a different node by a tree switch clean.
		widget.content.center = tree_node.center
	end

	if not icon then
		return
	end

	local box = icon.size or { size, size }

	icon.size = box
	box[1] = size
	box[2] = size

	-- The small frame a small node wears is a pass of its own, drawn over the same box.
	local small = styles and styles.small_frame

	if small and small.size ~= box then
		small.size = box
	end

	-- The globe behind a starting node's centre frame is a pass of its own, over that same box.
	local center = styles and styles.center

	if center and center.size ~= box then
		center.size = box
	end

	-- The box the mouse asks about is a pass of its own, and the clone every widget is made from gives each
	-- pass its OWN copy of the box it was defined with - so it has to be pointed at the node's box too.
	local hotspot = styles and styles.hotspot

	if hotspot and hotspot.size ~= box then
		hotspot.size = box
	end

	if not values then
		return
	end

	local lit = tree_node.taken or tree_node.start

	-- A small node and a starting node are not drawn through the container at all - they name their own
	-- material as the pass value - so the container's own values are taken back off them. The material is
	-- rebuilt whenever that pass value changes, so a widget reused for another kind of node is clean.
	if tree_node.stat or tree_node.start then
		values.frame = nil
		values.frame_intensity = nil
		values.gradient_map = nil
		values.icon = nil
		values.icon_mask = nil
	else
		values.frame = tree_node.frame
		values.frame_intensity = lit and 1 or TREE_DIM_FRAME_INTENSITY
		values.gradient_map = tree_node.gradient_map
		values.icon = tree_node.icon
		values.icon_mask = tree_node.icon_mask
	end

	values.intensity = lit and TREE_LIT_INTENSITY or TREE_DIM_INTENSITY
	values.saturation = lit and TREE_LIT_SATURATION or TREE_DIM_SATURATION
end

-- The lines joining each node to its parents, drawn as thin quads rotated onto the line between the two.
-- Each end is the node's own centre, so a big keystone and a small stat node still meet in the middle of
-- their own artwork. A link is skipped when either end is off the tree, so nothing points at nothing.
LoadoutVaultView._refresh_links = function (self, w, tree, placed)
	local link_max = self._layout.tree_link_max or 0
	local links = tree and tree.links or nil
	local drawn = 0

	if links then
		for i = 1, #links do
			if drawn >= link_max then
				break
			end

			local from = placed[links[i].from]
			local to = placed[links[i].to]

			if from and to then
				drawn = drawn + 1

				local nodes = tree.nodes
				local from_node = nodes and nodes[links[i].from] or nil
				local to_node = nodes and nodes[links[i].to] or nil
				local spent = from_node and to_node
					and (from_node.taken or from_node.start) and (to_node.taken or to_node.start)

				local widget = w["tree_link_" .. drawn]

				if widget then
					local dx = (to.x + to.half) - (from.x + from.half)
					local dy = (to.y + to.half) - (from.y + from.half)

					widget.visible = true
					widget.offset = widget.offset or { 0, 0, 0 }
					widget.offset[1] = from.x + from.half
					widget.offset[2] = from.y + from.half
					widget.content.link = TREE_LINK_MATERIAL

					local style = widget.style and widget.style.link

					if style then
						local length = math.max(1, math.sqrt(dx * dx + dy * dy))
						local size = style.size or { length, TREE_LINK_THICKNESS }

						style.size = size
						size[1] = length
						size[2] = TREE_LINK_THICKNESS
						style.angle = link_angle(dy, dx)
						style.pivot = style.pivot or { 0, TREE_LINK_THICKNESS * 0.5 }
						style.pivot[1] = 0
						style.pivot[2] = TREE_LINK_THICKNESS * 0.5
						copy_colour(style.color, spent and TREE_LIT_LINK_COLOUR or TREE_LINK_COLOUR)
					end
				end
			end
		end
	end

	for i = drawn + 1, link_max do
		local widget = w["tree_link_" .. i]

		if widget then
			widget.visible = false
		end
	end

	-- A tree that needs more lines than the window has widgets for would lose its last ones without a
	-- word, which reads as "the tree is missing connections" and says nothing in the log.
	if links and #links > link_max and self._vault and type(self._vault.log_tree_links) == "function" then
		pcall(self._vault.log_tree_links, #links, link_max)
	end
end

-- The node the mouse is over, if any. Each node wears a hotspot, the way the game's own tree does, so the
-- hit test is the engine's own and needs no cursor arithmetic here. The first one found wins.
LoadoutVaultView._hovered_tree_node = function (self)
	local hover = self._tree_hover

	if not hover then
		return nil
	end

	for i = 1, #hover do
		local widget = hover[i].widget
		local hotspot = widget and widget.content and widget.content.hotspot

		if hotspot and hotspot.is_hover then
			return hover[i]
		end
	end

	return nil
end

-- The box is taken back off the window in one place: a tree that moved, or a node the mouse has left,
-- leaves nothing behind it.
LoadoutVaultView._hide_tree_tip = function (self, w)
	self._tip_node = nil

	for i = 1, #TIP_WIDGETS do
		local widget = w and w[TIP_WIDGETS[i]]

		if widget then
			widget.visible = false
		end
	end
end

-- How tall one line block of the tip is once it is wrapped into its box, measured with the same text
-- metric the renderer draws it with. The fallback is for a build whose metrics cannot be read. The width
-- comes from the caller, which is what the box's own padding leaves the line.
LoadoutVaultView._tip_text_height = function (self, widget_name, text, width)
	if type(text) ~= "string" or text == "" then
		return 0
	end

	local widget = widgets(self)[widget_name]
	local style = widget and widget.style and widget.style.text

	if not style then
		return 0
	end

	width = tonumber(width) or (style.size and style.size[1]) or (self._layout.tip_text_w or 300)
	local ok, _, height = pcall(self._text_size, self, text, style, { width, 100000 }, true)

	if ok and type(height) == "number" and height > 0 then
		return math.ceil(height)
	end

	local lines = math.ceil(#text / TIP_FALLBACK_LINE_CHARS)

	return math.max(1, lines) * math.ceil((style.font_size or 16) * 1.4)
end

-- The floating box over a node, read the way the game's own tree reads one. All of it is looked up when the
-- tree is built (the mod hands each node its own `tip`), so a hover only puts words on a box. The window
-- draws its own box rather than borrowing the game's tooltip, which lives inside the talent screen's view.
LoadoutVaultView._refresh_tree_tip = function (self)
	local w = widgets(self)

	if not w then
		return
	end

	local hovered = self:_hovered_tree_node()

	if hovered == self._tip_node then
		return
	end

	local tip = hovered and hovered.node and hovered.node.tip or nil

	if not tip then
		self:_hide_tree_tip(w)

		return
	end

	self._tip_node = hovered

	local layout = self._layout
	local tip_w = layout.tip_w or 340
	local text_w = layout.tip_text_w or 300
	local pad = layout.tip_pad or 14
	local gap = layout.tip_gap or 12
	local edge = layout.tip_edge or 10
	local line_gap = layout.tip_line_gap or 8
	local rows = {
		{ widget = "tree_tip_kind", text = tip.kind },
		{ widget = "tree_tip_title", text = tip.title },
		{ widget = "tree_tip_body", text = tip.body },
	}

	-- The box is as tall as the lines it holds: every line is measured, and the empty ones take no room.
	local height = pad * 2
	local drawn = 0

	for i = 1, #rows do
		rows[i].height = self:_tip_text_height(rows[i].widget, rows[i].text, text_w)

		if rows[i].height > 0 then
			height = height + rows[i].height + (drawn > 0 and line_gap or 0)
			drawn = drawn + 1
		end
	end

	-- Where it goes: beside the node, flipped to the other side of it when that would leave the window,
	-- and centred on the node down the column.
	--
	-- A widget's offset places the CENTRE of its box (the box is drawn at the node's own position less half
	-- its size, which is what a centred node means), so the box is placed by naming where its centre goes.
	local tree_x = layout.tree_x or 0
	local tree_y = layout.tree_y or 0
	local panel_w = layout.panel_w or 1560
	local panel_h = layout.panel_h or 1000
	local left = tree_x + hovered.x + hovered.size + gap + tip_w * 0.5
	local top = tree_y + hovered.y + hovered.size * 0.5

	if left + tip_w * 0.5 > panel_w * 0.5 - edge then
		left = tree_x + hovered.x - gap - tip_w * 0.5
	end

	left = math.clamp(left, -panel_w * 0.5 + edge + tip_w * 0.5, panel_w * 0.5 - edge - tip_w * 0.5)
	top = math.clamp(top, -panel_h * 0.5 + edge + height * 0.5, panel_h * 0.5 - edge - height * 0.5)

	local panel = w.tree_tip_panel

	if panel then
		local box = panel.content and panel.content.size

		panel.visible = true
		panel.offset = panel.offset or { 0, 0, 0 }
		panel.offset[1] = left
		panel.offset[2] = top

		if box then
			box[1] = tip_w
			box[2] = height
		end
	end

	-- Every part of the tip hangs on a node of the box's own shape, so the box and the words in it are placed
	-- by the same point and are the same box: where a line sits INSIDE the box is the line's own offset, a
	-- plain shift that lands the same however the engine reads a widget's offset.
	local y = pad

	for i = 1, #rows do
		local widget = w[rows[i].widget]
		local row_height = rows[i].height

		if widget then
			widget.visible = row_height > 0

			if row_height > 0 then
				widget.offset = widget.offset or { 0, 0, 0 }
				widget.offset[1] = left
				widget.offset[2] = top
				widget.content.text = rows[i].text

				local box = widget.content.size

				if box then
					box[1] = tip_w
					box[2] = height
				end

				local style = widget.style and widget.style.text

				if style then
					if style.size then
						style.size[1] = text_w
						style.size[2] = row_height
					end

					local offset = style.offset or { 0, 0, 4 }

					offset[1] = pad
					offset[2] = y
					style.offset = offset
				end

				y = y + row_height + line_gap
			end
		end
	end
end

-- The button tip comes off the window the way the tree's does.
LoadoutVaultView._hide_button_tip = function (self, w)
	self._tip_button = nil

	for i = 1, #BUTTON_TIP_WIDGETS do
		local widget = w and w[BUTTON_TIP_WIDGETS[i]]

		if widget then
			widget.visible = false
		end
	end
end

-- The button under the mouse, read the engine's own way: a button answers `is_hover` while the cursor is
-- over it, one frame behind the draw that set it.
LoadoutVaultView._hovered_footer_button = function (self)
	local w = widgets(self)
	local actions = self._layout and self._layout.footer_actions

	if not w or type(actions) ~= "table" then
		return nil, nil
	end

	for i = 1, #actions do
		local button = w[actions[i]]
		local hotspot = button and button.content and button.content.hotspot

		if hotspot and hotspot.is_hover and BUTTON_TIPS[actions[i]] then
			return i, actions[i]
		end
	end

	return nil, nil
end

-- The box that says what the button under the mouse does, sitting over the window just above the row of
-- buttons and centred on the one it is about, so it never covers the button being read.
LoadoutVaultView._refresh_button_tip = function (self)
	local w = widgets(self)

	if not w then
		return
	end

	local index, id = self:_hovered_footer_button()

	if id == self._tip_button then
		return
	end

	if not id then
		self:_hide_button_tip(w)

		return
	end

	self._tip_button = id

	local layout = self._layout
	local actions = layout.footer_actions or {}
	local tip_w = layout.button_tip_w or 420
	local text_w = layout.button_tip_text_w or tip_w - (layout.tip_pad or 14) * 2
	local pad = layout.tip_pad or 14
	local edge = layout.tip_edge or 10
	local gap = layout.tip_gap or 12
	local panel_w = layout.panel_w or 1560
	local panel_h = layout.panel_h or 1000
	local text = V(self, BUTTON_TIPS[id])
	local height = pad * 2 + self:_tip_text_height("button_tip_text", text, text_w)
	-- A widget's offset places the CENTRE of its box, so the box is placed by naming the centre of where it
	-- belongs: centred on the button it is about, with its bottom edge a gap above the row. The line of text
	-- inside is the panel's box less its padding, so its own centre is the panel's centre as well.
	local centre_x = (index - (#actions + 1) * 0.5) * (layout.footer_step or 0)
	local centre_y = (layout.footer_y or 0) - (layout.footer_h or 0) * 0.5 - (layout.button_tip_gap or 26)
		- height * 0.5

	centre_x = math.clamp(centre_x, -panel_w * 0.5 + edge + tip_w * 0.5, panel_w * 0.5 - edge - tip_w * 0.5)
	centre_y = math.clamp(centre_y, -panel_h * 0.5 + edge + height * 0.5, panel_h * 0.5 - edge - height * 0.5)

	local panel = w.button_tip_panel

	if panel then
		local box = panel.content and panel.content.size

		panel.visible = true
		panel.offset = panel.offset or { 0, 0, 0 }
		panel.offset[1] = centre_x
		panel.offset[2] = centre_y

		if box then
			box[1] = tip_w
			box[2] = height
		end
	end

	local widget = w.button_tip_text

	if widget then
		widget.visible = true
		widget.offset = widget.offset or { 0, 0, 0 }
		widget.offset[1] = centre_x
		widget.offset[2] = centre_y
		widget.content.text = text

		-- The words' box is the box itself, placed by the same point, and the padding is the line's own
		-- offset - a plain shift, so the words sit inside the box however the engine reads an offset.
		local box = widget.content.size

		if box then
			box[1] = tip_w
			box[2] = height
		end

		local style = widget.style and widget.style.text

		if style then
			if style.size then
				style.size[1] = text_w
				style.size[2] = height - pad * 2
			end

			local offset = style.offset or { 0, 0, 4 }

			offset[1] = pad
			offset[2] = pad
			style.offset = offset
		end
	end
end

-- The game's own base update first (it routes the mouse to every button in the window), then the tips,
-- which follow whatever the nodes answered while they were drawn last frame.
LoadoutVaultView.update = function (self, dt, t, input_service)
	local pass_input, pass_draw = LoadoutVaultView.super.update(self, dt, t, input_service)
	local w = widgets(self)

	-- The move is looked at after the base class has taken the input - that is what settles whether the
	-- button is still down - and before the frame is drawn.
	if w then
		self:_update_move(w, t)
	end

	self:_refresh_tree_tip()
	self:_refresh_button_tip()

	return pass_input or self._pass_input, pass_draw or self._pass_draw
end

-- Escape closes the window, the way every other screen in the game does. It goes through the mod so
-- that a close the framework refuses is retried rather than silently doing nothing.
LoadoutVaultView._handle_input = function (self, input_service, dt, t)
	if not input_service then
		return
	end

	-- The left button's own action names, the way the engine's own hotspot pass reads them: `left_hold` is
	-- what carries a drag from the press to the release.
	self._mouse_held = input_service:get("left_hold") and true or false

	if input_service:get("back") and self:can_exit() then
		self:close()
	end
end

LoadoutVaultView.close = function (self)
	local vault = self._vault

	if vault and type(vault.close_vault) == "function" then
		vault.close_vault()

		return
	end

	Managers.ui:close_view(self.view_name)
end

LoadoutVaultView.cb_select = function (self, index)
	local entry = self._row_entry and self._row_entry[index]

	if not entry then
		return
	end

	self._selected_id = entry.id
	self:refresh()
end

-- Where a row of the page sits in the vault's own list, which is what a move is made in terms of.
LoadoutVaultView._entry_index = function (self, row_index)
	return (self._page - 1) * PAGE_STEP + row_index
end

-- A press on a row: it selects the backup and starts a drag. The release settles which of the two it was -
-- a click, when the button comes up on the same row, or a drop on the row it is over.
LoadoutVaultView.cb_row = function (self, index)
	local entry = self._row_entry and self._row_entry[index]

	if not entry then
		return
	end

	self:cb_select(index)

	self._move = { id = entry.id, from = self:_entry_index(index), held = true }

	self:_report_move("move: pressed row %d, waiting for the release", index)
end

-- The move in flight, if any: the row the mouse is over is the row the backup would land in, and the row
-- it is drawn on says so. A drag ends on the frame the button comes up, wherever the cursor happens to be.
LoadoutVaultView._update_move = function (self, w, t)
	local move = self._move

	if not move then
		return
	end

	local hovered_row
	local hovered, hovered_count = nil, 0

	for i = 1, ROW_COUNT do
		local button = w["row_" .. i]
		local hotspot = button and button.content and button.content.hotspot

		-- The engine's own hit test: a row answers `is_hover` while the cursor is over it, one frame behind
		-- the draw that set it.
		if hotspot and hotspot.is_hover then
			hovered, hovered_count = i, hovered_count + 1

			if self._row_entry[i] then
				hovered_row = i
			end
		end
	end

	local target

	if hovered_row then
		-- The row the backup is already on is not a place it can land, so it never lights up: a plain click -
		-- a press and release on one row, which is how a backup is selected - shows nothing at all.
		if self:_entry_index(hovered_row) ~= move.from then
			target = hovered_row
			move.target = hovered_row
		end
	else
		-- Between two rows, or under a short list, the row it was last over is kept, so a release always has
		-- a place to land instead of doing nothing.
		target = move.target
	end

	self:_place_drop_line(w, target)

	if t and t - (self._move_report_t or 0) > 0.4 then
		self._move_report_t = t

		local line = w.drop_line

		self:_report_move("move: held=%s mouse=%s hovered=%s of %d target=%s row=%s",
			tostring(move.held == true), tostring(self._mouse_held == true), tostring(hovered), hovered_count,
			tostring(target), tostring(line and line.offset and line.offset[2]))
	end

	if move.held and not self._mouse_held then
		self:_drop_move(target)
	end
end

-- Reports what the window sees while a backup is being moved, through the mod's own debug-gated logger, so
-- a drop that moves nothing and a row that does not light up are answerable from the log.
LoadoutVaultView._report_move = function (self, fmt, ...)
	local vault = self._vault

	if vault and type(vault.log_line) == "function" then
		pcall(vault.log_line, fmt, ...)
	end
end

-- Puts a dragged backup down on the row it was dropped on, which is the row the lit-up box was showing.
-- Answers whether the vault's order changed.
LoadoutVaultView._drop_move = function (self, target_row)
	local move = self._move

	self._move = nil
	self._place_drop_line(widgets(self), nil)

	if not move then
		return false
	end

	local moved = false

	if target_row and self._vault and type(self._vault.move_backup) == "function" then
		local ok, result = pcall(self._vault.move_backup, move.id, self:_entry_index(target_row))

		moved = ok and result == true
	end

	if moved then
		self:refresh()
	end

	self:_report_move("move: dropped backup %d on row %s -> moved=%s", move.id, tostring(target_row),
		tostring(moved))

	return moved
end

-- The row a dragged backup would land in, lit up: the window draws it over the row the mouse is on, so a
-- drop reads as "this row" - which is exactly the row the backup ends up in.
LoadoutVaultView._place_drop_line = function (self, w, row_index)
	local line = w and w.drop_line
	local layout = self._layout
	local row = row_index and w["row_" .. row_index]
	local y = nil

	-- A row's own widget offset is nothing - the rows are placed by the layout's scenegraph - and the lit box
	-- sits where the first row does, so a row's place is its step from there.
	if line and row and row.visible and layout.row_step then
		y = (row_index - 1) * layout.row_step
	end

	if not line then
		return
	end

	line.visible = y ~= nil

	if y then
		line.offset = line.offset or { 0, 0, 0 }
		line.offset[1] = 0
		line.offset[2] = y
	end
end

LoadoutVaultView.cb_tree_switch = function (self)
	if not self._vault or type(self._vault.tree_choices) ~= "function" then
		return
	end

	local ok, choices = pcall(self._vault.tree_choices)

	if not ok or type(choices) ~= "table" or #choices < 2 then
		return
	end

	local next_key = choices[1].key

	for i = 1, #choices do
		if choices[i].key == self._tree_mode then
			next_key = choices[i % #choices + 1].key
		end
	end

	self._tree_choice = next_key
	self:refresh()
end

LoadoutVaultView.cb_page = function (self, direction)
	-- A backup picked up stays picked up across a page turn, which is the only way a backup moves from one
	-- page to another. A drag cannot leave the page it started on: the button is held.
	self._page = (self._page or 1) + direction
	self:refresh()
end

LoadoutVaultView.cb_new = function (self)
	if self._vault and type(self._vault.create_backup) == "function" then
		pcall(self._vault.create_backup)
	end

	self._selected_id = nil
	self._move = nil
	self._page = 1
	self:refresh()
end

LoadoutVaultView.cb_apply = function (self)
	local entry = self:_selected_entry()

	if not entry or not self._vault or type(self._vault.confirm_apply) ~= "function" then
		return
	end

	pcall(self._vault.confirm_apply, entry, function()
		if not self._destroyed then
			self:refresh()
		end
	end)
end

LoadoutVaultView.cb_delete = function (self)
	local entry = self:_selected_entry()

	if not entry or not self._vault or type(self._vault.confirm_delete) ~= "function" then
		return
	end

	pcall(self._vault.confirm_delete, entry, function()
		if not self._destroyed then
			self:refresh()
		end
	end)
end

LoadoutVaultView.cb_rename = function (self)
	local entry = self:_selected_entry()

	if not entry or not self._vault or type(self._vault.rename_backup_flow) ~= "function" then
		return
	end

	pcall(self._vault.rename_backup_flow, entry)
end

LoadoutVaultView.cb_close = function (self)
	self:close()
end

-- Copy the selected backup out as a code, and paste one in.
LoadoutVaultView.cb_export = function (self)
	local entry = self:_selected_entry()

	if not entry or not self._vault or type(self._vault.export_flow) ~= "function" then
		return
	end

	pcall(self._vault.export_flow, entry)
end

LoadoutVaultView.cb_import = function (self)
	if not self._vault or type(self._vault.import_flow) ~= "function" then
		return
	end

	pcall(self._vault.import_flow)
end

return LoadoutVaultView
