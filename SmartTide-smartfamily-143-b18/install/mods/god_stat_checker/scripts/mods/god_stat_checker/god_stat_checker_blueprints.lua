-- Custom grid blueprints for the God Stat Checker section.
--
-- These are built from the game's own UIFontSettings and Color palette rather
-- than invented styling, so the section reads as part of the weapon panel instead
-- of something bolted on. Sizes are deliberately a step below the native body
-- text: this is a supporting section, not the headline.
--
-- Injected into the blueprint table that ViewElementGrid receives, so the game
-- renders them with everything else.

local UIFontSettings = require("scripts/managers/ui/ui_font_settings")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")
local Text = require("scripts/utilities/ui/text")

-- The game's own hover and select sounds, so a vote feels like every other
-- button in the menu rather than something a mod bolted on.
local button_content = {
	on_hover_sound = UISoundEvents.default_mouse_hover,
	on_pressed_sound = UISoundEvents.default_select,
}

local ROW_HEIGHT = 22
local HEADER_HEIGHT = 26
local LINE_HEIGHT = 20
local LEFT_PAD = 20
local MARKER_COLUMN = 14

-- Rough average glyph width as a fraction of font size for this typeface. Only
-- used to decide where to clip, so being a little pessimistic is the safe error:
-- a slightly short line looks fine, a wrapped one collides with its neighbours.
local CHAR_WIDTH_RATIO = 0.5

-- Clip to whatever actually fits the column it is drawn in. The panel is far
-- narrower than it looks (roughly 500px of content), so a column measured in
-- pixels is the only reliable budget -- a fixed character count is right at one
-- width and wrong at every other.
local function fit(text, pixel_width, font_size)
	-- Colour markup is bytes with zero rendered width. Counting the tags blew
	-- the budget on lines whose VISIBLE text fits, and the cut then landed
	-- inside a {#color(...)} token, rendering it as literal garbage. Same rule
	-- the stat row already applied; now enforced at the shared choke point.
	if text and string.find(text, "{#", 1, true) then
		return text
	end

	if type(text) ~= "string" or text == "" then
		return ""
	end

	-- Capitals are far wider than the average this ratio assumes, so a title like
	-- "SUPPORT KILLER (HAVOC 40)" fits by the character count and then overflows
	-- its box -- and with no word_wrap flag on these styles, overflowing means
	-- wrapping onto the row below. Weight the estimate by how much of the string
	-- is uppercase.
	local upper_count = 0

	for _ in string.gmatch(text, "%u") do
		upper_count = upper_count + 1
	end

	local ratio = CHAR_WIDTH_RATIO + 0.16 * (upper_count / #text)
	local max_chars = math.max(6, math.floor(pixel_width / (font_size * ratio)))

	if #text <= max_chars then
		return text
	end

	local cut = max_chars - 3

	-- string.sub counts bytes. Cutting inside a multi-byte character leaves a
	-- stray continuation byte, which renders as a garbage box -- so walk back off
	-- any continuation byte (10xxxxxx) before slicing.
	while cut > 1 do
		local byte = string.byte(text, cut + 1)

		if not byte or byte < 128 or byte >= 192 then
			break
		end

		cut = cut - 1
	end

	return string.sub(text, 1, cut) .. "..."
end

-- Fit once and remember it on the element. size_function and init are separate
-- calls, and if they clip differently the row gets measured for text it never
-- draws -- which shows up as a mystery gap under the row. Caching here means the
-- measured string and the drawn string are the same string.
local function fitted(element, key, style)
	local cache_key = "_fit_" .. key

	if element[cache_key] == nil then
		element[cache_key] = fit(element[key], style.size[1], style.font_size)
	end

	return element[cache_key]
end

local function generate(grid_width)
	local content_width = grid_width - LEFT_PAD * 2

	-- Wide enough for the longest stat name the game has ("Thermal Resistance",
	-- "Heat Management"), because there is no word_wrap flag on these styles --
	-- a name that does not fit wraps inside its box and collides with the row
	-- below. Clamped so it cannot swallow a narrow panel.
	local stat_column = math.max(160, math.min(260, content_width * 0.3))

	-- Section title, sized like a sub-header rather than a heading.
	local header_style = table.clone(UIFontSettings.body)

	header_style.font_size = 18
	header_style.text_color = Color.terminal_text_header(255, true)
	header_style.offset = { LEFT_PAD, 0, 3 }
	header_style.size = { content_width, HEADER_HEIGHT }
	header_style.text_horizontal_alignment = "left"
	header_style.text_vertical_alignment = "center"

	-- Tier word, right aligned on the same line. Coloured by the verdict.
	local tier_style = table.clone(UIFontSettings.body)

	tier_style.font_size = 16
	tier_style.text_color = Color.terminal_text_body(255, true)
	tier_style.offset = { LEFT_PAD, 0, 3 }
	tier_style.size = { content_width, HEADER_HEIGHT }
	tier_style.text_horizontal_alignment = "right"
	tier_style.text_vertical_alignment = "center"

	-- One line of supporting text.
	local line_style = table.clone(UIFontSettings.body)

	line_style.font_size = 16
	line_style.text_color = Color.terminal_text_body(255, true)
	line_style.offset = { LEFT_PAD, 0, 3 }
	line_style.size = { content_width, LINE_HEIGHT }
	line_style.text_horizontal_alignment = "left"
	line_style.text_vertical_alignment = "center"

	local dim_line_style = table.clone(line_style)

	dim_line_style.font_size = 15
	dim_line_style.text_color = Color.terminal_text_body_dark(255, true)

	-- Wrapping reasoning. Needs a tall size box so the height measurement is free
	-- to grow; the grid entry is then sized to whatever it actually measured.
	local note_style = table.clone(dim_line_style)

	note_style.size = { content_width, 500 }
	note_style.text_vertical_alignment = "top"

	-- HOTFIX44 uses a separate bright text style for weapon explanations.
	-- The old dim note style remains unchanged for Curios and other callers.
	local tactical_note_style = table.clone(note_style)
	tactical_note_style.text_color = Color.terminal_text_body(255, true)

	-- Dump stat name, in the left column of an option row.
	local option_name_style = table.clone(UIFontSettings.body)

	option_name_style.font_size = 16
	option_name_style.text_color = Color.terminal_text_body(255, true)
	option_name_style.offset = { LEFT_PAD + MARKER_COLUMN, 0, 3 }
	option_name_style.size = { stat_column, ROW_HEIGHT }
	option_name_style.text_horizontal_alignment = "left"
	option_name_style.text_vertical_alignment = "center"

	-- Stats that are not a recommended dump. They exist so anything can be voted
	-- for, but they are not the recommendation and must not compete with it.
	local option_name_dim_style = table.clone(option_name_style)

	option_name_dim_style.text_color = Color.terminal_text_body_dark(255, true)

	-- The terse reason, in the right column.
	local option_short_style = table.clone(UIFontSettings.body)

	option_short_style.font_size = 15
	option_short_style.text_color = Color.terminal_text_body_dark(255, true)
	-- The right end of the row belongs to the share, your vote and the expander,
	-- so the reason column stops short of it. Without this the reason text runs
	-- underneath the percentage.
	local RIGHT_GUTTER = 110

	option_short_style.offset = { LEFT_PAD + MARKER_COLUMN + stat_column, 0, 3 }
	option_short_style.size = { content_width - stat_column - MARKER_COLUMN - RIGHT_GUTTER, ROW_HEIGHT }
	option_short_style.text_horizontal_alignment = "left"
	option_short_style.text_vertical_alignment = "center"

	-- Marker for the option this weapon actually rolled into.
	local marker_style = table.clone(UIFontSettings.body)

	marker_style.font_size = 16
	marker_style.text_color = Color.terminal_text_header(255, true)
	marker_style.offset = { LEFT_PAD, 0, 3 }
	marker_style.size = { MARKER_COLUMN, ROW_HEIGHT }
	marker_style.text_horizontal_alignment = "left"
	marker_style.text_vertical_alignment = "center"

	-- Community share, then your own vote, then the expander. Laid out from the
	-- right edge inwards so they never collide with the reason column.
	local share_style = table.clone(UIFontSettings.body)

	share_style.font_size = 15
	share_style.text_color = Color.terminal_text_body(255, true)
	share_style.offset = { LEFT_PAD - 64, 0, 4 }
	share_style.size = { content_width, ROW_HEIGHT }
	share_style.text_horizontal_alignment = "right"
	share_style.text_vertical_alignment = "center"

	local vote_style = table.clone(UIFontSettings.body)

	vote_style.font_size = 16
	vote_style.text_color = Color.terminal_icon(255, true)
	vote_style.offset = { LEFT_PAD - 34, 0, 4 }
	vote_style.size = { content_width, ROW_HEIGHT }
	vote_style.text_horizontal_alignment = "right"
	vote_style.text_vertical_alignment = "center"

	local expand_style = table.clone(UIFontSettings.body)

	expand_style.font_size = 16
	expand_style.text_color = Color.terminal_text_body_dark(255, true)
	expand_style.offset = { LEFT_PAD, 0, 4 }
	expand_style.size = { content_width, ROW_HEIGHT }
	expand_style.text_horizontal_alignment = "right"
	expand_style.text_vertical_alignment = "center"

	-- Two separate click targets on one row: the bulk of it votes, the last
	-- stretch opens the community list. Sized so they cannot overlap.
	local EXPAND_WIDTH = 36

	local vote_hotspot_style = {
		vertical_alignment = "center",
		horizontal_alignment = "left",
		offset = { LEFT_PAD - 6, 0, 5 },
		size = { content_width + 12 - EXPAND_WIDTH, ROW_HEIGHT },
	}

	local expand_hotspot_style = {
		vertical_alignment = "center",
		horizontal_alignment = "left",
		offset = { LEFT_PAD + content_width - EXPAND_WIDTH, 0, 6 },
		size = { EXPAND_WIDTH + 6, ROW_HEIGHT },
	}

	-- Nested rows have only one action, so they take the whole width. Reusing the
	-- stat row's hotspot here left the last 30px dead -- exactly where the row's
	-- own +/- sits, so the thing that looks most clickable was not.
	local full_hotspot_style = {
		vertical_alignment = "center",
		horizontal_alignment = "left",
		offset = { LEFT_PAD - 6, 0, 5 },
		size = { content_width + 12, ROW_HEIGHT },
	}

	-- Indented rows beneath a stat: configurations, then builds within one.
	local config_count_style = table.clone(UIFontSettings.body)

	config_count_style.font_size = 15
	config_count_style.text_color = Color.terminal_text_body(255, true)
	-- Wide enough to label itself. A bare number here is ambiguous: the same
	-- column carries "how many people run this" on a configuration and "how many
	-- upvotes" on a build, and nothing on screen said which.
	config_count_style.offset = { LEFT_PAD + 30, 0, 3 }
	-- Wide enough for the action marker plus the count: "[+] 12 running".
	config_count_style.size = { 112, ROW_HEIGHT }
	config_count_style.text_horizontal_alignment = "left"
	config_count_style.text_vertical_alignment = "center"

	local config_name_style = table.clone(UIFontSettings.body)

	config_name_style.font_size = 15
	config_name_style.text_color = Color.terminal_text_body(255, true)
	config_name_style.offset = { LEFT_PAD + 146, 0, 3 }
	config_name_style.size = { content_width - 146 - 100, ROW_HEIGHT }
	config_name_style.text_horizontal_alignment = "left"
	config_name_style.text_vertical_alignment = "center"

	local config_meta_style = table.clone(UIFontSettings.body)

	config_meta_style.font_size = 14
	config_meta_style.text_color = Color.terminal_text_body_dark(255, true)
	config_meta_style.offset = { LEFT_PAD, 0, 3 }
	config_meta_style.size = { content_width, ROW_HEIGHT }
	config_meta_style.text_horizontal_alignment = "right"
	config_meta_style.text_vertical_alignment = "center"

	-- Builds sit one level deeper than the configuration they belong to, so the
	-- nesting is readable rather than a flat run of similar rows.
	local BUILD_INDENT = 26

	-- A build row does two things now, so it needs two targets: the count backs
	-- the build, the rest of the row opens it. Sized not to overlap, same as the
	-- stat row's vote and expand split.
	--
	-- Declared BEFORE the style that uses it. It sat below for a while, which in
	-- Lua quietly reads the (nil) global instead of erroring -- the count style
	-- shipped with no width at all and nothing said so.
	local BACK_WIDTH = 82

	local build_count_style = table.clone(config_count_style)

	build_count_style.offset = { LEFT_PAD + 24 + BUILD_INDENT, 0, 3 }
	build_count_style.size = { BACK_WIDTH, ROW_HEIGHT }
	build_count_style.text_color = Color.terminal_text_body_dark(255, true)

	-- The right-hand strip that says "N likes - open". Pressing there opens the
	-- build in a browser; pressing anywhere left of it upvotes.
	local OPEN_WIDTH = 132

	-- Upvote: the marker, the count AND the name. The name is the biggest thing on
	-- the row and reads as part of the build, so making it do nothing left the
	-- control feeling like a narrow strip nobody would find.
	local back_hotspot_style = {
		vertical_alignment = "center",
		horizontal_alignment = "left",
		offset = { LEFT_PAD + 24 + BUILD_INDENT, 0, 6 },
		-- Stops where the open strip starts. The row is inset by 24 + the
		-- build indent, and forgetting that made the two overlap by 20px.
		size = { content_width - OPEN_WIDTH - 24 - BUILD_INDENT - 4, ROW_HEIGHT },
	}

	local open_hotspot_style = {
		vertical_alignment = "center",
		horizontal_alignment = "left",
		offset = { LEFT_PAD + content_width - OPEN_WIDTH, 0, 7 },
		size = { OPEN_WIDTH + 6, ROW_HEIGHT },
	}

	-- Pager: [<] 2/3 [>] on the left, the sort it is using on the right. Three
	-- separate click zones on one row, sized so they cannot overlap.
	local PAGER_X = LEFT_PAD + 24 + BUILD_INDENT

	-- Spacing here is built from the GLYPHS, not from the boxes that hold them.
	-- Stacking box widths was the mistake: the arrow is left-aligned in its box
	-- and the page number is centred in its own, so every pixel of slack in the
	-- arrow's box padded the gap before the page number and nothing after it.
	-- Narrowing the boxes moved the whole cluster but left the same lopsidedness
	-- behind, just smaller.
	--
	-- So the page number is placed at a measured distance from where the arrow
	-- actually ENDS, and the next arrow the same distance past where the number
	-- ends. Both gaps are then equal by construction, whatever the numbers are.
	local ARROW_GLYPH = 22          -- rendered width of "[<]" at font size 15
	local PAGE_GLYPH = 20           -- ...and of "2/3"
	local PAGE_GAP = 20             -- air either side of the page number

	-- The boxes. Wider than their glyphs on purpose -- text that overruns its box
	-- does not clip here, it wraps onto the row below -- and now that nothing is
	-- positioned off them, the slack costs nothing. PAGE_WIDTH holds the widest
	-- page count the list can reach; a longer one stays centred and eats into
	-- both gaps equally rather than sliding sideways.
	local ARROW_WIDTH = 30
	local PAGE_WIDTH = 56

	local PAGE_CENTRE = PAGER_X + ARROW_GLYPH + PAGE_GAP + PAGE_GLYPH / 2
	local NEXT_X = PAGE_CENTRE + PAGE_GLYPH / 2 + PAGE_GAP

	-- The sort reads "Sort by: [by likes on site]": a dim label and a bracketed
	-- value, because the bare phrase gave no sign it could be pressed. Bracketed
	-- and in the brighter body colour is how every other control here is marked.
	local SORT_LABEL_WIDTH = 74
	local SORT_VALUE_WIDTH = 152

	local pager_arrow_style = table.clone(config_count_style)

	pager_arrow_style.offset = { PAGER_X, 0, 3 }
	pager_arrow_style.size = { ARROW_WIDTH, ROW_HEIGHT }

	local pager_next_style = table.clone(pager_arrow_style)

	pager_next_style.offset = { NEXT_X, 0, 3 }

	local pager_page_style = table.clone(config_count_style)

	pager_page_style.text_color = Color.terminal_text_body_dark(255, true)
	-- Centred text, so the box is hung around the centre rather than butted up
	-- against the arrow before it.
	pager_page_style.offset = { PAGE_CENTRE - PAGE_WIDTH / 2, 0, 3 }
	pager_page_style.size = { PAGE_WIDTH, ROW_HEIGHT }
	pager_page_style.text_horizontal_alignment = "center"

	-- The value keeps config_count_style's colour, the same one the arrows use.
	local pager_sort_style = table.clone(config_count_style)

	pager_sort_style.offset = { LEFT_PAD + content_width - SORT_VALUE_WIDTH, 0, 3 }
	pager_sort_style.size = { SORT_VALUE_WIDTH, ROW_HEIGHT }
	pager_sort_style.text_horizontal_alignment = "right"

	local pager_sort_label_style = table.clone(config_count_style)

	pager_sort_label_style.text_color = Color.terminal_text_body_dark(255, true)
	pager_sort_label_style.offset =
		{ LEFT_PAD + content_width - SORT_VALUE_WIDTH - SORT_LABEL_WIDTH, 0, 3 }
	pager_sort_label_style.size = { SORT_LABEL_WIDTH, ROW_HEIGHT }
	pager_sort_label_style.text_horizontal_alignment = "right"

	local function pager_hotspot(x, width, depth)
		return {
			vertical_alignment = "center",
			horizontal_alignment = "left",
			offset = { x, 0, depth },
			size = { width, ROW_HEIGHT },
		}
	end

	local prev_hotspot_style = pager_hotspot(PAGER_X - 6, ARROW_GLYPH + 12, 6)
	local next_hotspot_style = pager_hotspot(NEXT_X - 6, ARROW_GLYPH + 12, 6)
	-- Covers the label as well as the value. Someone aiming at "Sort by:" means
	-- to change the sort, and a target that ignores half of what it looks like
	-- reads as broken.
	--
	-- Clamped clear of the next-page arrow's hotspot. Below ~426px of grid the
	-- two would overlap at the same depth, and which one ate the press was
	-- undefined -- paging could cycle the sort. Nobody knows the comparison
	-- panel's true width from outside the game, so the geometry refuses the
	-- overlap instead of assuming a width.
	local sort_zone_left = math.max(
		LEFT_PAD + content_width - SORT_VALUE_WIDTH - SORT_LABEL_WIDTH,
		PAGER_X + ARROW_GLYPH + PAGE_GAP * 2 + PAGE_GLYPH + 34)
	local sort_hotspot_style = pager_hotspot(
		sort_zone_left,
		LEFT_PAD + content_width - sort_zone_left + 6, 6)

	local build_name_style = table.clone(config_name_style)

	build_name_style.offset = { LEFT_PAD + 120 + BUILD_INDENT, 0, 3 }
	build_name_style.size = { content_width - 120 - BUILD_INDENT - 138, ROW_HEIGHT }

	-- Both nested row types grow with their text for the same reason the stat row
	-- does: a wrapped line inside a fixed-height row overlaps the row below it,
	-- and the hotspot stays where the layout put it, so the visible text stops
	-- being clickable.
	local function nested_size_function(name_style)
		return function (parent, element, ui_renderer)
			local name = fitted(element, "name", name_style)
			local name_height = Text.text_height(ui_renderer, name, name_style, nil, true)
			local meta_height = Text.text_height(ui_renderer, element.meta or "", config_meta_style, nil, true)

			return { grid_width, math.max(ROW_HEIGHT, name_height, meta_height) }
		end
	end

	local hover_style = {
		vertical_alignment = "center",
		horizontal_alignment = "left",
		offset = { LEFT_PAD - 6, 0, 1 },
		size = { content_width + 12, ROW_HEIGHT },
		color = Color.terminal_frame(0, true),
	}

	return {
		gsc_header = {
			size = { grid_width, HEADER_HEIGHT },
			pass_template = {
				{
					pass_type = "text",
					value = "",
					value_id = "title",
					style = header_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "tier",
					style_id = "tier",
					style = tier_style,
				},
			},
			init = function (parent, widget, element, callback_name)
				local content = widget.content

				content.element = element
				content.title = element.title or ""
				content.tier = element.tier or ""

				if element.tier_color then
					widget.style.tier.text_color = table.clone(element.tier_color)
				end
			end,
		},


		-- Deliberately one line. Anything longer belongs in gsc_note, which grows;
		-- letting this one wrap inside a fixed height overlaps its neighbours.
		gsc_dim_line = {
			size = { grid_width, LINE_HEIGHT },
			pass_template = {
				{
					pass_type = "text",
					value = "",
					value_id = "text",
					style = dim_line_style,
				},
			},
			init = function (parent, widget, element, callback_name)
				local content = widget.content

				content.element = element
				content.text = fitted(element, "text", dim_line_style)
			end,
		},


        -- HOTFIX44: measured, wrapping light-body row with inline-coloured label.
        -- Separate blueprint means existing Curio notes stay untouched.
        gsc_tactical_note = {
            size = { grid_width, LINE_HEIGHT },
            size_function = function (parent, element, ui_renderer)
                local text = element.text or ""
                local height = Text.text_height(ui_renderer, text, tactical_note_style, nil, true)
                return { grid_width, math.max(0, height + 6) }
            end,
            pass_template = {
                {
                    pass_type = "text",
                    value = "",
                    value_id = "text",
                    style = tactical_note_style,
                },
            },
            init = function (parent, widget, element, callback_name)
                widget.content.element = element
                widget.content.text = element.text or ""
            end,
        },

		-- The full reasoning for the one option that matters on this weapon.
		-- Height is measured from the text so it never clips or leaves a gap.
		gsc_note = {
			size = { grid_width, LINE_HEIGHT },
			size_function = function (parent, element, ui_renderer)
				local text = element.text or ""
				local height = Text.text_height(ui_renderer, text, note_style, nil, true)

				return { grid_width, math.max(0, height + 6) }
			end,
			pass_template = {
				{
					pass_type = "text",
					value = "",
					value_id = "text",
					style = note_style,
				},
			},
			init = function (parent, widget, element, callback_name)
				local content = widget.content

				content.element = element
				content.text = element.text or ""
			end,
		},

		-- One dump stat option: marker, name, and the terse reason.
		gsc_option = {
			size = { grid_width, ROW_HEIGHT },
			-- Measure rather than assume. If a stat name or reason ever does wrap,
			-- the row grows instead of overlapping the one below it.
			size_function = function (parent, element, ui_renderer)
				local name_height = Text.text_height(ui_renderer, element.name or "", option_name_style, nil, true)
				local short = fitted(element, "short", option_short_style)
				local short_height = Text.text_height(ui_renderer, short, option_short_style, nil, true)

				return { grid_width, math.max(ROW_HEIGHT, name_height, short_height) }
			end,
			pass_template = {
				{
					pass_type = "rect",
					style_id = "hover",
					style = hover_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "marker",
					style = marker_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "name",
					style_id = "name",
					style = option_name_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "short",
					style = option_short_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "share",
					style = share_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "vote",
					style = vote_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "expand",
					style = expand_style,
				},
				{
					pass_type = "hotspot",
					content_id = "hotspot",
					content = table.clone(button_content),
					style = vote_hotspot_style,
				},
				{
					pass_type = "hotspot",
					content_id = "expand_hotspot",
					content = table.clone(button_content),
					style = expand_hotspot_style,
				},
			},
			init = function (parent, widget, element, callback_name)
				local content = widget.content

				content.element = element
				-- Filled dot: what this weapon actually rolled into.
				-- Chevron: what it should have been, when it missed.
				content.marker = element.marker or ""
				-- Names are never clipped: the column is sized for the longest stat
				-- name the game has, and Localize can return text carrying colour
				-- markup, which a byte-wise clip would cut apart and destroy.
				content.name = element.name or ""
				content.short = fitted(element, "short", option_short_style)
				content.vote = element.voted and "✓" or ""
				content.share = element.share and (tostring(element.share) .. "%") or ""
				-- Plain +/- rather than a chevron glyph: the game's font has no
				-- U+2304 and renders it as a blank box.
				-- Bracketed, matching the configuration rows. A bare "+" alone at
				-- the right edge read as punctuation rather than a control.
				content.expand = element.expandable
					and (element.expanded and "[-]" or "[+]") or ""

				-- One deliberate order of loudness, so the eye lands on the
				-- recommendation first and never on a bare vote target:
				--   tier colour  the option this weapon rolled into
				--   body         a recommended dump stat
				--   dark         everything else, votable but not advice
				local name_style = widget.style.name

				if element.name_color then
					name_style.text_color = table.clone(element.name_color)
				elseif element.dim then
					name_style.text_color = table.clone(option_name_dim_style.text_color)
				else
					name_style.text_color = table.clone(option_name_style.text_color)
				end

				-- Deliberately not wired to callback_name: that is the grid's own
				-- entry handler, which drives selection. A vote is our own action.
				if element.on_pressed then
					content.hotspot.pressed_callback = function ()
						element.on_pressed(element)
					end
				end

				if element.expandable and element.on_expand then
					content.expand_hotspot.pressed_callback = function ()
						element.on_expand(element)
					end
				end
			end,
			update = function (parent, widget, input_service, dt, t, ui_renderer)
				local content = widget.content
				local hovered = (content.hotspot and content.hotspot.is_hover)
					or (content.expand_hotspot and content.expand_hotspot.is_hover)

				widget.style.hover.color[1] = hovered and 40 or 0
			end,
		},

		-- Three toggles sharing one row. Difficulty is a single question, so it
		-- should not cost three rows in a panel that is meant to stay compact.

		-- A blessing pairing people run with this dump stat. The number is a
		-- headcount, not a vote, so it carries no upvote affordance.
		gsc_config = {
			size = { grid_width, ROW_HEIGHT },
			size_function = nested_size_function(config_name_style),
			pass_template = {
				{
					pass_type = "rect",
					style_id = "hover",
					style = hover_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "count",
					style = config_count_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "name",
					style = config_name_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "meta",
					style = config_meta_style,
				},
				{
					pass_type = "hotspot",
					content_id = "hotspot",
					content = table.clone(button_content),
					style = full_hotspot_style,
				},
			},
			init = function (parent, widget, element, callback_name)
				local content = widget.content

				content.element = element
				content.count = element.count or ""
				content.name = fitted(element, "name", config_name_style)
				content.meta = element.meta or ""

				if element.on_pressed then
					content.hotspot.pressed_callback = function ()
						element.on_pressed(element)
					end
				end
			end,
			update = function (parent, widget, input_service, dt, t, ui_renderer)
				local hotspot = widget.content.hotspot

				widget.style.hover.color[1] = hotspot and hotspot.is_hover and 30 or 0
			end,
		},

		-- One published build. This is the only thing in the system you upvote.
		-- Page through a long build list and choose how it is ordered. Three zones
		-- rather than one row-wide press: the arrows move, the right end changes
		-- the sort, and a single hotspot could not offer both.
		gsc_pager = {
			size = { grid_width, ROW_HEIGHT },
			pass_template = {
				{
					pass_type = "rect",
					style_id = "hover",
					style = hover_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "prev",
					-- Named so update can measure what it actually rendered and
					-- place the rest of the row off that.
					style_id = "prev",
					style = pager_arrow_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "page",
					style_id = "page",
					style = pager_page_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "next",
					style_id = "next",
					style = pager_next_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "sort_label",
					style = pager_sort_label_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "sort",
					style = pager_sort_style,
				},
				{
					pass_type = "hotspot",
					content_id = "prev_hotspot",
					content = table.clone(button_content),
					style = prev_hotspot_style,
				},
				{
					pass_type = "hotspot",
					content_id = "next_hotspot",
					content = table.clone(button_content),
					style_id = "next_hotspot",
					style = next_hotspot_style,
				},
				{
					pass_type = "hotspot",
					content_id = "sort_hotspot",
					content = table.clone(button_content),
					style = sort_hotspot_style,
				},
			},
			init = function (parent, widget, element, callback_name)
				local content = widget.content

				content.element = element
				-- An arrow with nowhere to go is left blank rather than drawn dead:
				-- a control that looks pressable and is not is worse than none.
				content.prev = element.has_prev and "[<]" or "   "
				content.next = element.has_next and "[>]" or "   "
				content.page = element.page or ""
				-- Bracketed like every other control on the panel, and only
				-- labelled when there is something in it to press.
				content.sort_label = element.sort and element.sort_label or ""
				content.sort = element.sort and ("[" .. element.sort .. "]") or ""

				if element.on_prev then
					content.prev_hotspot.pressed_callback = function ()
						if element.has_prev then
							element.on_prev(element)
						end
					end
				end

				if element.on_next then
					content.next_hotspot.pressed_callback = function ()
						if element.has_next then
							element.on_next(element)
						end
					end
				end

				if element.on_sort then
					content.sort_hotspot.pressed_callback = function ()
						element.on_sort(element)
					end
				end
			end,
			update = function (parent, widget, input_service, dt, t, ui_renderer)
				local content = widget.content
				local hovered = (content.prev_hotspot and content.prev_hotspot.is_hover)
					or (content.next_hotspot and content.next_hotspot.is_hover)
					or (content.sort_hotspot and content.sort_hotspot.is_hover)

				widget.style.hover.color[1] = hovered and 30 or 0

				-- ARROW_GLYPH and PAGE_GLYPH are estimates -- character count
				-- times a fixed ratio -- and they were consistently a few pixels
				-- out, which is exactly the size of gap the eye picks up when two
				-- of them sit side by side. The renderer knows the real widths, so
				-- ask it and place the row off the answer.
				--
				-- Only when the page string changes: measuring is cheap but this
				-- runs every frame, and "2/3" is the same width every time.
				if ui_renderer and content.measured_for ~= content.page then
					local style = widget.style
					-- The literal arrow, not content.prev: on page one prev is
					-- three blank spaces, and measuring those moved the whole
					-- cluster between page one and page two.
					local ok, arrow, page = pcall(function ()
						local a = Text.text_size(ui_renderer, "[<]", style.prev)
						local p = Text.text_size(ui_renderer, content.page, style.page)

						return a, p
					end)

					-- Falls back to the estimates rather than to nothing. A bad
					-- measurement must not be able to stack the row into a pile
					-- at x = 0.
					if ok and type(arrow) == "number" and arrow > 0
						and type(page) == "number" and page > 0 then
						-- Cached only on success: set before the pcall, one
						-- throw (font atlas not resident on the first frame)
						-- poisoned the key and the estimate stuck forever.
						content.measured_for = content.page

						local centre = PAGER_X + arrow + PAGE_GAP + page / 2
						local next_x = centre + page / 2 + PAGE_GAP

						style.page.offset[1] = centre - style.page.size[1] / 2
						style.next.offset[1] = next_x
						style.next_hotspot.offset[1] = next_x - 6
					end
				end
			end,
		},

		gsc_build = {
			size = { grid_width, ROW_HEIGHT },
			size_function = nested_size_function(build_name_style),
			pass_template = {
				{
					pass_type = "rect",
					style_id = "hover",
					style = hover_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "up",
					-- Named so init can recolour it: a build you have backed reads
					-- brighter than one you have not.
					style_id = "up",
					style = build_count_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "name",
					style = build_name_style,
				},
				{
					pass_type = "text",
					value = "",
					value_id = "meta",
					style = config_meta_style,
				},
				{
					pass_type = "hotspot",
					content_id = "hotspot",
					content = table.clone(button_content),
					style = open_hotspot_style,
				},
				{
					pass_type = "hotspot",
					content_id = "back_hotspot",
					content = table.clone(button_content),
					style = back_hotspot_style,
				},
			},
			init = function (parent, widget, element, callback_name)
				local content = widget.content

				content.element = element
				content.up = element.up or ""
				content.name = fitted(element, "name", build_name_style)
				content.meta = element.meta or ""

				-- Backed builds read brighter, so your own are obvious in the list
				-- without a second column saying so.
				widget.style.up.text_color = element.backed
					and table.clone(config_count_style.text_color)
					or table.clone(build_count_style.text_color)

				if element.on_pressed then
					content.hotspot.pressed_callback = function ()
						element.on_pressed(element)
					end
				end

				if element.on_back then
					content.back_hotspot.pressed_callback = function ()
						element.on_back(element)
					end
				end
			end,
			update = function (parent, widget, input_service, dt, t, ui_renderer)
				local content = widget.content
				local hovered = (content.hotspot and content.hotspot.is_hover)
					or (content.back_hotspot and content.back_hotspot.is_hover)

				widget.style.hover.color[1] = hovered and 30 or 0
			end,
		},
	}
end

return {
	generate = generate,
	ROW_HEIGHT = ROW_HEIGHT,
	HEADER_HEIGHT = HEADER_HEIGHT,
	LINE_HEIGHT = LINE_HEIGHT,
}
