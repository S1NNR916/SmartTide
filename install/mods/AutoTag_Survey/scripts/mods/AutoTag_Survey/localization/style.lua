-- ###################################################################
-- ##### Presentation ################################################
-- ###################################################################
--
-- Colour for the mod's name and description in the options menu.
--
-- `{#color(r,g,b)}` and `{#reset()}` are native Darktide text markup, not a mod
-- feature - the game uses them itself for bot tags
-- (profile_synchronizer_host.lua:219), live event notifications and input
-- glyphs. So none of this depends on another mod being installed; without one
-- it still renders, and any UI that does not parse markup shows the plain text.
--
-- The gradient is applied here at load time rather than written into the strings
-- by hand. Doing it by hand means one colour tag per character, in one language,
-- and a translator who has to preserve twenty tags to change a word. This way
-- every language is coloured from its own plain, readable string.

local style = {}

-- Darktide's own terminal palette, matching what the surrounding menu uses.
style.colours = {
    subtitle = {226, 199, 126},
    text = {169, 191, 153},
}

-- The name gradient runs warm to cool, which is the priority scale this whole
-- mod is built around: High is the red end, Low the green one.
local NAME_STOPS = {
    {255, 92, 92},
    {255, 154, 56},
    {226, 199, 126},
    {150, 205, 140},
}

local function lerp(a, b, t)
    return math.floor(a + (b - a) * t + 0.5)
end

-- Colour between the stops across the whole string. Spaces are left alone: a
-- colour tag on a space is invisible and just makes the string longer.
local function gradient(text, stops)
    local characters = {}

    -- Codepoint-aware, so Cyrillic and Chinese names colour per glyph rather
    -- than splitting a multi-byte character down the middle.
    for character in string.gmatch(text, "[%z\1-\127\194-\244][\128-\191]*") do
        characters[#characters + 1] = character
    end

    local count = #characters

    if count == 0 then
        return text
    end

    local out = {}
    local spans = #stops - 1

    for i = 1, count do
        local character = characters[i]

        if character == " " then
            out[#out + 1] = character
        else
            -- Position along the whole gradient, then which pair of stops that
            -- lands between.
            local position = count > 1 and (i - 1) / (count - 1) or 0
            local scaled = position * spans
            local index = math.min(math.floor(scaled) + 1, spans)
            local from, to = stops[index], stops[index + 1]
            local t = scaled - (index - 1)

            out[#out + 1] = string.format("{#color(%d,%d,%d)}%s",
                lerp(from[1], to[1], t), lerp(from[2], to[2], t), lerp(from[3], to[3], t), character)
        end
    end

    return table.concat(out) .. "{#reset()}"
end

local function colour(text, rgb)
    return string.format("{#color(%d,%d,%d)}%s{#reset()}", rgb[1], rgb[2], rgb[3], text)
end

function style.name(text)
    return gradient(text, NAME_STOPS)
end

-- Body text, then the author and version on their own lines, the way the rest of
-- the menu presents them.
function style.description(text, author, version)
    local lines = {
        colour(text, style.colours.text),
        "",
        colour("Author: ", style.colours.subtitle) .. colour(author, style.colours.text),
        colour("Version: ", style.colours.subtitle) .. colour(version, style.colours.text),
    }

    return table.concat(lines, "\n")
end

return style
