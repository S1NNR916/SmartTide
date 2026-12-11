-- Layout for the Loadout Vault window: two panels side by side - the backups on the left as a list of
-- buttons, the selected backup's contents on the right - and a row of actions underneath.
--
-- The details panel's bands are named constants whose boxes must not overlap, and the heading is a single
-- wrapped block, because lines inside one block can never land on each other.
--
-- The list only ever shows names, so it gets the narrow column and the tree gets the space.

local UIWidget = require("scripts/managers/ui/ui_widget")
local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")

local PANEL_W, PANEL_H = 1560, 1000

-- The window covers the whole screen, not just its own panel: the screen below keeps drawing its tabs,
-- stats block and hints around the window's edges, which reads as though they were bleeding through.
local SCREEN_BACK_ALPHA = 255
-- The cover is drawn as a panel of its own, larger than the screen, on the window's own background.
local SCREEN_BACK_W, SCREEN_BACK_H = 2560, 1440

local LIST_W, LIST_X = 440, -540
local DETAIL_W, DETAIL_X = 1040, 230
-- The body is as tall as the window allows: the panels run from just under the subtitle to just above the
-- row of actions, which is what gives the details column room for its heading and five cards.
local BODY_H, BODY_Y = 820, 0

-- As many rows as the panel holds between the subtitle and the page row, so a full page fills the column.
local ROW_COUNT = 13
local ROW_W, ROW_H, ROW_STEP = 396, 46, 56
-- The list starts at the top of its panel, so the newest backup sits just under the subtitle.
local ROW_TOP = -375
-- The page row sits at the bottom of the same panel, with a gap so nothing touches its edge.
local PAGE_Y = 360

-- Every action button is one size, in an evenly spaced row with Close on the end.
local FOOTER_Y = 440
local FOOTER_H = 52
local FOOTER_W, FOOTER_STEP = 200, 210

-- Details panel bands, read top down, each inside the panel's -520..+520 by -410..+410 with a margin.
-- The left column carries the heading and the gear cards, the right one the tree.
local NAME_Y, NAME_H = -382, 28
local META_Y, META_H = -331, 62

-- One card per gear slot - the icon across the top, the name under it, the rolls under that - under a
-- heading per group, the way the game's own item list reads. Every card is this one width: the longest
-- weapon name in the game measures about 420 units at the name's font, so the box leaves it a margin.
local GEAR_CARD_X, GEAR_CARD_W = -180, 470
local GEAR_HEADER_H = 24
local GEAR_WEAPONS_HEADER_Y = -280

local WEAPON_CARD_COUNT = 2
local WEAPON_CARD_TOP, WEAPON_CARD_STEP, WEAPON_CARD_H = -171, 188, 182
-- The game's own weapon card draws its icon at 230.4 x 86.4, so the banner keeps that shape rather than
-- being squeezed into a square.
local GEAR_ICON_W, GEAR_ICON_H = 176, 66
local GEAR_ICON_Y = -50
local GEAR_NAME_Y, GEAR_NAME_H = -2, 22
-- A card reads its blessings first and its perk rolls under them, the way the curios are read.
local GEAR_BLESS_Y, GEAR_BLESS_H = 30, 38
local GEAR_PERK_Y, GEAR_PERK_H = 70, 38

local GEAR_CURIOS_HEADER_Y = 128
local CURIO_CARD_COUNT = 3
local CURIO_CARD_TOP, CURIO_CARD_STEP, CURIO_CARD_H = 188, 84, 84
-- A curio's card is two blocks - the stat line and the rolls under it - at different sizes, so the stat
-- line is the one that reads first. The card is 84 units tall, so +-42 around its own centre.
local CURIO_STAT_FONT, CURIO_STAT_H, CURIO_STAT_Y = 16, 22, -29
local CURIO_PERK_FONT, CURIO_PERK_H, CURIO_PERK_Y = 14, 54, 12

-- The heading block is centred on the gear column above the two headings, so it reads as the title of the
-- weapons and curios under it and stays clear of the tree column beside it.
local TEXT_COLUMN_X, TEXT_COLUMN_W = -180, 540

-- The tree, given the panel's full height: a tree is a tall shape, so height is the only thing that makes
-- it bigger. It runs from under the heading block to above the panel's bottom edge.
local COLUMN_Y, COLUMN_H = 21, 736
local TREE_COLUMN_X, TREE_COLUMN_W = 310, 420
-- The button over the tree that switches between the two trees a class can have (the broker's talents and
-- its Stimm Lab). It is off the window for every other class, and the tree takes the whole column then.
local TREE_SWITCH_H = 44

-- The box that follows the mouse over a talent node, read the way the game's own tree reads one: the kind
-- of node it is, the talent's name and what it does at the rank this backup has in it. It is drawn above
-- everything else in the window.
local TIP_W = 340
local TIP_PAD = 14
-- How far off the node the box sits, and how far it stays off the window's edge.
local TIP_GAP = 12
local TIP_EDGE = 10
local TIP_LINE_GAP = 8
local TIP_KIND_FONT = 15
local TIP_TITLE_FONT = 20
local TIP_BODY_FONT = 16
local TIP_Z = 20
local TIP_TEXT_W = TIP_W - TIP_PAD * 2

-- One widget per talent node, and one per line between a node and each of its parents. The game's trees
-- use more lines than they have nodes (the Skitarius tree is 98 nodes with 185 lines, the Arbitrator 87
-- with 179), and a pool smaller than a tree needs drops that tree's last lines without a word - so it is
-- sized past the widest tree shipped, and the window reports the shortfall if a tree outgrows it.
local TREE_NODE_MAX = 220
-- The line pool, sized the same way.
local TREE_LINK_MAX = 320
local TREE_NODE_UNITS = 70

-- What a row or a node draws when the item or the layout has nothing of its own to show.
local GEAR_ICON_FALLBACK = "content/ui/materials/icons/weapons/hud/combat_blade_01"
-- The material the game's own talent tree draws every node through, with the frame, the ramp and the
-- mask the node's type calls for passed in as that material's values.
local NODE_ICON_CONTAINER = "content/ui/materials/frames/talents/talent_icon_container"
local NODE_SMALL_FRAME = "content/ui/materials/frames/talents/circular_small_frame"
local NODE_FRAME_FALLBACK = "content/ui/textures/frames/talents/circular_frame"
-- What a texture pass carries when it has nothing of its own to draw. The game's own definitions mark an
-- unused pass with it and then skip that pass in a visibility function rather than draw it.
local NODE_NO_MATERIAL = "content/ui/materials/base/ui_default_base"
local TREE_LINK_MATERIAL = "content/ui/materials/backgrounds/default_square"
local TREE_LINK_THICKNESS = 2

local scenegraph_definition = {
	screen = { scale = "fit", size = { 1920, 1080 }, position = { 0, 0, 0 } },
	root = {
		parent = "screen",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { PANEL_W, PANEL_H },
		position = { 0, 0, 1 },
	},
	list = {
		parent = "root",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { LIST_W, BODY_H },
		position = { LIST_X, BODY_Y, 1 },
	},
	detail = {
		parent = "root",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { DETAIL_W, BODY_H },
		position = { DETAIL_X, BODY_Y, 1 },
	},
	tree = {
		parent = "detail",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { TREE_COLUMN_W, COLUMN_H },
		position = { TREE_COLUMN_X, COLUMN_Y, 1 },
	},
}

local function node(id, parent, x, y, w, h, z)
	scenegraph_definition[id] = {
		parent = parent or "root",
		horizontal_alignment = "center",
		vertical_alignment = "center",
		size = { w, h },
		position = { x, y, z or 2 },
	}
end

local widget_definitions = {}

local function panel_widget(id, parent, x, y, w, h, alpha, z)
	node(id, parent, x, y, w, h, z or 1)

	return UIWidget.create_definition({
		{ pass_type = "rect", style = { color = { alpha, 12, 14, 19 } } },
		{
			pass_type = "texture",
			value = "content/ui/materials/frames/frame_tile_2px",
			style = { color = { 190, 122, 98, 66 }, scale_to_material = true },
		},
	}, id, nil, { w, h })
end

local function text_widget(id, parent, x, y, w, h, font_size, align, wrap, dim, centered_vertically, fit, z)
	node(id, parent, x, y, w, h, z or 3)

	local style = {
		font_type = "proxima_nova_bold",
		font_size = font_size or 20,
		text_horizontal_alignment = align or "left",
		text_vertical_alignment = centered_vertically and "center" or "top",
		text_color = dim and { 255, 168, 166, 158 } or { 255, 236, 234, 228 },
		offset = { 0, 0, 4 },
	}

	if wrap then
		style.size = { w, h }
		style.word_wrap = true
	elseif fit then
		-- One line that shrinks to fit rather than wrapping: a wrapped line leaves the band it is drawn in,
		-- and a name with no space in it is broken in the middle of the word when it wraps.
		style.size = { w, h }
		style.text_fit_with = true
	end

	return UIWidget.create_definition({
		{ pass_type = "text", value_id = "text", style_id = "text", value = "", style = style },
	}, id, { text = "" }, { w, h })
end

local function button_widget(id, parent, x, y, w, h, font_size, align)
	node(id, parent, x, y, w, h, 2)

	local passes = {}

	for i = 1, #ButtonPassTemplates.terminal_button do
		passes[i] = ButtonPassTemplates.terminal_button[i]
	end

	local definition = UIWidget.create_definition(passes, id, { original_text = "" }, { w, h })

	if definition.style and definition.style.text then
		local style = {}

		for key, value in pairs(definition.style.text) do
			style[key] = value
		end

		style.font_size = font_size or 20
		style.text_horizontal_alignment = align or "center"
		style.text_vertical_alignment = "center"
		-- The label's box is narrower than the button, so it has to be centred on the button too: a box
		-- anchored at the button's left edge centres the text half that inset to the left of the centre.
		style.horizontal_alignment = "center"
		style.size = { w - 12, h }
		-- A backup's name can be 48 characters with no space in it, which would otherwise wrap mid-word and
		-- out of its row.
		style.text_fit_with = true

		definition.style.text = style
	end

	return definition
end

-- One talent node: a single texture pass through the game's own node material, with the artwork, frame,
-- ramp and mask that the window writes per node as its values. A small node is drawn through its own plate
-- instead, with the small frame over it, so it carries a second pass that is only visible for one. A Stimm
-- Lab starting node carries a third: the globe that view draws in the hole of its centre frame.
local function tree_node_widget(id)
	local box = { 20, 20 }

	return UIWidget.create_definition({
		-- The globe at the centre of a Stimm Lab starting node, drawn first so it sits behind the frame
		-- over it. It is off until the window hands it a material.
		{
			pass_type = "texture",
			value_id = "center",
			style_id = "center",
			value = NODE_NO_MATERIAL,
			style = {
				size = box,
				offset = { 0, 0, 1 },
				color = { 255, 255, 255, 255 },
				-- The dials the game's own Stimm Lab gives that globe: a half fill, in its own cyan.
				material_values = {
					fill_amount = 0.5,
					fill_color = { 0.250980, 0.874510, 0.815686, 1 },
				},
			},
			visibility_function = function (content)
				return content.center ~= nil and content.center ~= NODE_NO_MATERIAL
			end,
		},
		{
			pass_type = "texture",
			value_id = "icon",
			style_id = "icon",
			value = NODE_ICON_CONTAINER,
			style = {
				size = box,
				offset = { 0, 0, 2 },
				color = { 255, 255, 255, 255 },
				material_values = {
					frame = NODE_FRAME_FALLBACK,
					icon_mask = "content/ui/textures/frames/talents/circular_frame_mask",
					intensity = -0.5,
					saturation = 1,
				},
			},
		},
		{
			pass_type = "texture",
			style_id = "small_frame",
			value = NODE_SMALL_FRAME,
			style = {
				size = box,
				offset = { 0, 0, 3 },
				color = { 255, 255, 255, 255 },
			},
			visibility_function = function (content)
				return content.small_frame == true
			end,
		},
		-- The box the mouse asks about: the game's own tree gives every node a hotspot. It is sized with the
		-- node every frame, and it is round like the node is.
		{
			pass_type = "hotspot",
			content_id = "hotspot",
			style_id = "hotspot",
			content = { hover_type = "circle" },
			style = {
				size = box,
				offset = { 0, 0, 4 },
			},
		},
	}, id, { icon = NODE_ICON_CONTAINER, small_frame = false }, { 20, 20 })
end

widget_definitions.background = panel_widget("background", "root", 0, 0, SCREEN_BACK_W, SCREEN_BACK_H,
	SCREEN_BACK_ALPHA)
widget_definitions.list_panel = panel_widget("list_panel", "list", 0, 0, LIST_W, BODY_H, 150)
widget_definitions.detail_panel = panel_widget("detail_panel", "detail", 0, 0, DETAIL_W, BODY_H, 150)
widget_definitions.title = text_widget("title", "root", 0, -470, PANEL_W - 80, 44, 34, "left", false, false, true)
widget_definitions.subtitle = text_widget("subtitle", "root", 0, -436, PANEL_W - 80, 46, 18, "left", true, true, true)

for i = 1, ROW_COUNT do
	local id = "row_" .. i
	local y = ROW_TOP + (i - 1) * ROW_STEP

	widget_definitions[id] = button_widget(id, "list", 0, y, ROW_W, ROW_H, 18, "center")
end

-- The box that lights up the row a dragged backup would land in. It is the size of a row and sits where the
-- first row does, so the window moving it by whole row steps puts it exactly on a row. The second pass is
-- the bar along its top edge, which is what reads as "it lands here" rather than as a tinted row.
node("drop_line", "list", 0, ROW_TOP, ROW_W, ROW_H, 12)

widget_definitions.drop_line = UIWidget.create_definition({
	{ pass_type = "rect", style = { color = { 70, 175, 120, 245 } } },
	{
		pass_type = "rect",
		style = { color = { 255, 175, 120, 245 }, size = { ROW_W, 4 }, offset = { 0, 0, 1 } },
	},
}, "drop_line", {}, { ROW_W, ROW_H })

widget_definitions.page_prev = button_widget("page_prev", "list", -150, PAGE_Y, 110, 40, 18)
widget_definitions.page_next = button_widget("page_next", "list", 150, PAGE_Y, 110, 40, 18)
widget_definitions.page_label = text_widget("page_label", "list", 0, PAGE_Y, 180, 40, 18, "center", false, true, true)

local FOOTER_ACTIONS = { "act_new", "act_apply", "act_delete", "act_rename", "act_export", "act_import", "act_close" }

for i = 1, #FOOTER_ACTIONS do
	widget_definitions[FOOTER_ACTIONS[i]] = button_widget(FOOTER_ACTIONS[i], "root", (i - 4) * FOOTER_STEP,
		FOOTER_Y, FOOTER_W, FOOTER_H, 22)
end

widget_definitions.detail_name = text_widget("detail_name", "detail", TEXT_COLUMN_X, NAME_Y, TEXT_COLUMN_W,
	NAME_H, 24, "center", false, false, true, true)

-- When the backup was made, which class it is and how much it holds. One wrapped block, so the lines
-- inside it can never land on each other.
widget_definitions.detail_body = text_widget("detail_body", "detail", TEXT_COLUMN_X, META_Y, TEXT_COLUMN_W, META_H,
	17, "center", true, false, false)

	-- One weapon card: a panel of its own, all centred the way the game's own item cards are.
local function weapon_card_widgets(index, y)
	local card_id = "gear_card_" .. index
	local icon_id = "gear_icon_" .. index
	local name_id = "gear_name_" .. index
	local perk_id = "gear_perks_" .. index
	local bless_id = "gear_bless_" .. index

	widget_definitions[card_id] = panel_widget(card_id, "detail", GEAR_CARD_X, y, GEAR_CARD_W, WEAPON_CARD_H, 90)

	node(icon_id, "detail", GEAR_CARD_X, y + GEAR_ICON_Y, GEAR_ICON_W, GEAR_ICON_H, 3)

	widget_definitions[icon_id] = UIWidget.create_definition({
		{
			pass_type = "texture",
			value_id = "icon",
			style_id = "icon",
			value = GEAR_ICON_FALLBACK,
			style = {
				size = { GEAR_ICON_W, GEAR_ICON_H },
				offset = { 0, 0, 4 },
				color = { 255, 236, 234, 228 },
			},
		},
	}, icon_id, { icon = GEAR_ICON_FALLBACK }, { GEAR_ICON_W, GEAR_ICON_H })

	widget_definitions[name_id] = text_widget(name_id, "detail", GEAR_CARD_X, y + GEAR_NAME_Y, GEAR_CARD_W,
		GEAR_NAME_H, 19, "center", false, false, true)

	-- The rolls are one line each and never wrap: a band is sized for the number of entries it holds, so a
	-- wrapped line would push the next one out of its band and into the band below it.
	widget_definitions[perk_id] = text_widget(perk_id, "detail", GEAR_CARD_X, y + GEAR_PERK_Y, GEAR_CARD_W,
		GEAR_PERK_H, 16, "center", false, true, false)

	widget_definitions[bless_id] = text_widget(bless_id, "detail", GEAR_CARD_X, y + GEAR_BLESS_Y, GEAR_CARD_W,
		GEAR_BLESS_H, 16, "center", false, true, false)
end

-- A heading over each group, the way the game's own item list separates them.
widget_definitions.gear_weapons_header = text_widget("gear_weapons_header", "detail", GEAR_CARD_X,
	GEAR_WEAPONS_HEADER_Y, GEAR_CARD_W, GEAR_HEADER_H, 20, "center", false, false, true)

for i = 1, WEAPON_CARD_COUNT do
	weapon_card_widgets(i, WEAPON_CARD_TOP + (i - 1) * WEAPON_CARD_STEP)
end

widget_definitions.gear_curios_header = text_widget("gear_curios_header", "detail", GEAR_CARD_X,
	GEAR_CURIOS_HEADER_Y, GEAR_CARD_W, GEAR_HEADER_H, 20, "center", false, false, true)

-- Each curio gets a card of its own, gathered under that heading.
for i = 1, CURIO_CARD_COUNT do
	local card_id = "gear_curio_card_" .. i
	local line_id = "gear_curio_" .. i
	local perk_id = "gear_curio_perks_" .. i
	local y = CURIO_CARD_TOP + (i - 1) * CURIO_CARD_STEP

	widget_definitions[card_id] = panel_widget(card_id, "detail", GEAR_CARD_X, y, GEAR_CARD_W, CURIO_CARD_H, 90)

	-- The stat the curio is built on, on its own line at the size the cards read at.
	widget_definitions[line_id] = text_widget(line_id, "detail", GEAR_CARD_X, y + CURIO_STAT_Y, GEAR_CARD_W,
		CURIO_STAT_H, CURIO_STAT_FONT, "center", false, true, false)

	-- Its rolls under it, a size smaller so the two blocks read as different things. Four lines are what a
	-- card holds, so a wrapped one would run out of it - hence no wrapping on either block.
	widget_definitions[perk_id] = text_widget(perk_id, "detail", GEAR_CARD_X, y + CURIO_PERK_Y, GEAR_CARD_W,
		CURIO_PERK_H, CURIO_PERK_FONT, "center", false, true, false)
end

node("tree_back", "tree", 0, 0, TREE_COLUMN_W, COLUMN_H, 1)

widget_definitions.tree_back = UIWidget.create_definition({
	{
		pass_type = "rect",
		style_id = "fill",
		style = { size = { TREE_COLUMN_W, COLUMN_H }, offset = { 0, 0, 1 }, color = { 90, 8, 10, 14 } },
	},
}, "tree_back")

-- The tree switch, across the top of the tree column: it names the tree a press would show instead.
widget_definitions.tree_switch = button_widget("tree_switch", "tree", 0, -(COLUMN_H * 0.5) + TREE_SWITCH_H * 0.5,
	TREE_COLUMN_W - 24, TREE_SWITCH_H, 18, "center")

-- One line per tree link, drawn as a thin quad rotated onto the line between the two nodes it joins.
local function tree_link_widget(id)
	node(id, "tree", 0, 0, 8, 8, 2)

	return UIWidget.create_definition({
		{
			pass_type = "rotated_texture",
			value_id = "link",
			style_id = "link",
			value = TREE_LINK_MATERIAL,
			style = {
				size = { 1, TREE_LINK_THICKNESS },
				offset = { 0, 0, 2 },
				angle = 0,
				pivot = { 0, TREE_LINK_THICKNESS * 0.5 },
				color = { 90, 128, 140, 168 },
			},
		},
	}, id, { link = TREE_LINK_MATERIAL }, { 8, 8 })
end

for i = 1, TREE_LINK_MAX do
	widget_definitions["tree_link_" .. i] = tree_link_widget("tree_link_" .. i)
end

for i = 1, TREE_NODE_MAX do
	local id = "tree_node_" .. i

	node(id, "tree", 0, 0, 10, 10, 3)

	widget_definitions[id] = tree_node_widget(id)
end

-- The talent tip. Every part is drawn only while the box is up, and the window places and sizes them
-- itself: the box is as big as the words in it, and it flips to the other side of a node near the edge.
--
-- Every part of a tip hangs on a node of the BOX's own shape - the same parent, the same point, the same
-- size - so the window can place the box and the words in it with one offset, and where a line sits inside
-- the box is the line's own offset rather than a second guess at where the box went. A part on a node of a
-- different size drifts off its box by half that difference, which is what the words used to do.
widget_definitions.tree_tip_panel = panel_widget("tree_tip_panel", "root", 0, 0, TIP_W, 10, 236, TIP_Z)
widget_definitions.tree_tip_kind = text_widget("tree_tip_kind", "root", 0, 0, TIP_W, 10, TIP_KIND_FONT,
	"left", true, true, false, false, TIP_Z + 1)
widget_definitions.tree_tip_title = text_widget("tree_tip_title", "root", 0, 0, TIP_W, 10, TIP_TITLE_FONT,
	"left", true, false, false, false, TIP_Z + 1)
widget_definitions.tree_tip_body = text_widget("tree_tip_body", "root", 0, 0, TIP_W, 10, TIP_BODY_FONT,
	"left", true, false, false, false, TIP_Z + 1)

-- The box that says what the button under the mouse does, drawn over the window just above the row of
-- buttons. It is as wide as it can be and still sit centred on the outermost button - the row spans the
-- window, so a wider box would have to be pulled in from the edge and would stop being centred - and it
-- clears the row by more than the row's own dropshadow, which reaches 10 units above a button.
local BUTTON_TIP_W = 280
local BUTTON_TIP_TEXT_W = BUTTON_TIP_W - TIP_PAD * 2
local BUTTON_TIP_GAP = 26

widget_definitions.button_tip_panel = panel_widget("button_tip_panel", "root", 0, 0, BUTTON_TIP_W, 10, 236,
	TIP_Z)
-- The words hang on a node of the box's own shape, so the window can place them with the box and pad them
-- off it; the width they wrap in is the window's to set, and it is the box less its padding either side.
widget_definitions.button_tip_text = text_widget("button_tip_text", "root", 0, 0, BUTTON_TIP_W, 10,
	TIP_BODY_FONT, "left", true, false, false, false, TIP_Z + 1)

return {
	scenegraph_definition = scenegraph_definition,
	widget_definitions = widget_definitions,
	-- What the window and the offline check read, so the two cannot drift apart; the rest of the table
	-- mirrors the layout's own bands and sizes, there for a check to reach for rather than re-derive.
	layout = {
		tree_node_max = TREE_NODE_MAX,
		tree_link_max = TREE_LINK_MAX,
		tree_node_units = TREE_NODE_UNITS,
		tree_column_x = TREE_COLUMN_X,
		tree_column_w = TREE_COLUMN_W,
		tree_column_h = COLUMN_H,
		tree_column_y = COLUMN_Y,
		tree_switch_h = TREE_SWITCH_H,
		-- Where the tree column sits in the window (the window's own centre is 0,0), so the tip can be
		-- placed off a node and kept inside the window without a second copy of the panel maths.
		tree_x = DETAIL_X + TREE_COLUMN_X,
		tree_y = BODY_Y + COLUMN_Y,
		tip_w = TIP_W,
		tip_pad = TIP_PAD,
		tip_gap = TIP_GAP,
		tip_edge = TIP_EDGE,
		tip_line_gap = TIP_LINE_GAP,
		tip_text_w = TIP_TEXT_W,
		button_tip_w = BUTTON_TIP_W,
		button_tip_text_w = BUTTON_TIP_TEXT_W,
		button_tip_gap = BUTTON_TIP_GAP,
		backdrop_alpha = SCREEN_BACK_ALPHA,
		meta_y = META_Y,
		meta_h = META_H,
		name_y = NAME_Y,
		name_h = NAME_H,
		weapon_card_count = WEAPON_CARD_COUNT,
		weapon_card_top = WEAPON_CARD_TOP,
		weapon_card_step = WEAPON_CARD_STEP,
		weapon_card_h = WEAPON_CARD_H,
		gear_card_x = GEAR_CARD_X,
		gear_card_w = GEAR_CARD_W,
		gear_icon_y = GEAR_ICON_Y,
		gear_icon_w = GEAR_ICON_W,
		gear_icon_h = GEAR_ICON_H,
		gear_name_y = GEAR_NAME_Y,
		gear_name_h = GEAR_NAME_H,
		gear_perk_y = GEAR_PERK_Y,
		gear_perk_h = GEAR_PERK_H,
		gear_bless_y = GEAR_BLESS_Y,
		gear_bless_h = GEAR_BLESS_H,
		gear_weapons_header_y = GEAR_WEAPONS_HEADER_Y,
		gear_curios_header_y = GEAR_CURIOS_HEADER_Y,
		gear_header_h = GEAR_HEADER_H,
		curio_card_count = CURIO_CARD_COUNT,
		curio_card_top = CURIO_CARD_TOP,
		curio_card_step = CURIO_CARD_STEP,
		curio_card_h = CURIO_CARD_H,
		curio_stat_font = CURIO_STAT_FONT,
		curio_stat_y = CURIO_STAT_Y,
		curio_stat_h = CURIO_STAT_H,
		curio_perk_font = CURIO_PERK_FONT,
		curio_perk_y = CURIO_PERK_Y,
		curio_perk_h = CURIO_PERK_H,
		list_w = LIST_W,
		detail_w = DETAIL_W,
		row_top = ROW_TOP,
		row_step = ROW_STEP,
		row_h = ROW_H,
		-- The panels: what every band has to stay inside of.
		panel_w = PANEL_W,
		panel_h = PANEL_H,
		body_h = BODY_H,
		body_y = BODY_Y,
		-- One row of actions, all the same size and evenly spaced.
		footer_actions = FOOTER_ACTIONS,
		footer_y = FOOTER_Y,
		footer_h = FOOTER_H,
		footer_w = FOOTER_W,
		footer_step = FOOTER_STEP,
	},
}
