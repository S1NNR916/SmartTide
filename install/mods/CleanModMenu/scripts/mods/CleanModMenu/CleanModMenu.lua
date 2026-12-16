local mod = get_mod("CleanModMenu")
local dmf = get_mod("DMF")

-- Clean Mod Menu 1.0.0
-- Fixed policy for this modpack:
--   * clean, neutral mod names (no rich-text colours/formatting or decorative glyphs)
--   * alphabetical A -> Z ordering
--   * no user-facing settings; behaviour is always enabled

local RICH_TEXT_TAG_PATTERN = "{#.-}"
local CP_UTF8 = 65001
local CT_CTYPE1 = 1
local C1_DIGIT = 0x0004
local C1_SPACE = 0x0008
local C1_PUNCT = 0x0010
local C1_ALPHA = 0x0100

local ffi = Mods.lua.ffi
local kernel32
local unicode_api_ready = false

if ffi then
    local cdef_ready = rawget(_G, "_cleanmodmenu_ffi_cdef_done") == true

    if not cdef_ready then
        local ok = pcall(function()
            ffi.cdef([[
                typedef unsigned short CleanModMenu_WORD;
                typedef unsigned short CleanModMenu_WCHAR;

                int MultiByteToWideChar(
                    unsigned int CodePage,
                    unsigned long dwFlags,
                    const char* lpMultiByteStr,
                    int cbMultiByte,
                    CleanModMenu_WCHAR* lpWideCharStr,
                    int cchWideChar
                );

                int GetStringTypeW(
                    unsigned long dwInfoType,
                    const CleanModMenu_WCHAR* lpSrcStr,
                    int cchSrc,
                    CleanModMenu_WORD* lpCharType
                );
            ]])
        end)

        if ok then
            _G._cleanmodmenu_ffi_cdef_done = true
            cdef_ready = true
        end
    end

    if cdef_ready then
        local ok, library = pcall(ffi.load, "kernel32")
        if ok and library then
            kernel32 = library
            unicode_api_ready = true
        end
    end
end

local unicode_type_cache = {}
local UNICODE_CACHE_MAX = 256
local unicode_cache_size = 0

local function next_utf8_char(text, byte_index)
    local _, next_index = Utf8.location(text, byte_index)

    if not next_index or next_index <= byte_index then
        return text:sub(byte_index), #text + 1
    end

    return text:sub(byte_index, next_index - 1), next_index
end

local function unicode_type_flags(char)
    if not unicode_api_ready or not kernel32 then
        return nil
    end

    local cached = unicode_type_cache[char]
    if cached ~= nil then
        return cached
    end

    local wide_length = kernel32.MultiByteToWideChar(CP_UTF8, 0, char, #char, nil, 0)
    if wide_length == 0 then
        return nil
    end

    local wide = ffi.new("CleanModMenu_WCHAR[?]", wide_length)
    if kernel32.MultiByteToWideChar(CP_UTF8, 0, char, #char, wide, wide_length) == 0 then
        return nil
    end

    local types = ffi.new("CleanModMenu_WORD[?]", wide_length)
    if kernel32.GetStringTypeW(CT_CTYPE1, wide, wide_length, types) == 0 then
        return nil
    end

    local flags = tonumber(types[0])

    if unicode_cache_size >= UNICODE_CACHE_MAX then
        unicode_type_cache = {}
        unicode_cache_size = 0
    end

    unicode_type_cache[char] = flags
    unicode_cache_size = unicode_cache_size + 1

    return flags
end

local function keep_unicode_char(char)
    local flags = unicode_type_flags(char)

    if flags == nil then
        -- Safe fallback for Polish characters if Windows character classification
        -- is temporarily unavailable. Unknown decorative multibyte glyphs are dropped.
        return char == "ą" or char == "ć" or char == "ę" or char == "ł"
            or char == "ń" or char == "ó" or char == "ś" or char == "ź" or char == "ż"
            or char == "Ą" or char == "Ć" or char == "Ę" or char == "Ł"
            or char == "Ń" or char == "Ó" or char == "Ś" or char == "Ź" or char == "Ż"
    end

    return bit.band(flags, C1_ALPHA) ~= 0
        or bit.band(flags, C1_DIGIT) ~= 0
        or bit.band(flags, C1_SPACE) ~= 0
        or bit.band(flags, C1_PUNCT) ~= 0
end

function mod.clean_mod_name(value)
    if type(value) ~= "string" then
        return value
    end

    local text = value:gsub(RICH_TEXT_TAG_PATTERN, "")
    local output = {}
    local byte_index = 1

    while byte_index <= #text do
        local char, next_index = next_utf8_char(text, byte_index)

        if #char == 1 then
            local byte = string.byte(char)

            -- Keep ordinary printable ASCII and whitespace; remove control characters.
            if byte == 9 or byte == 10 or byte == 13 or byte >= 32 then
                output[#output + 1] = char
            end
        elseif keep_unicode_char(char) then
            output[#output + 1] = char
        end

        byte_index = next_index
    end

    local cleaned = table.concat(output)
    cleaned = cleaned:gsub("[%s\r\n\t]+", " ")
    cleaned = cleaned:match("^%s*(.-)%s*$") or ""

    return cleaned
end

local SORT_TRANSLITERATION = {
    ["Ą"] = "a", ["ą"] = "a",
    ["Ć"] = "c", ["ć"] = "c",
    ["Ę"] = "e", ["ę"] = "e",
    ["Ł"] = "l", ["ł"] = "l",
    ["Ń"] = "n", ["ń"] = "n",
    ["Ó"] = "o", ["ó"] = "o",
    ["Ś"] = "s", ["ś"] = "s",
    ["Ź"] = "z", ["ź"] = "z",
    ["Ż"] = "z", ["ż"] = "z",
}

function mod.sort_key(value)
    local text = mod.clean_mod_name(value or "") or ""

    for source, replacement in pairs(SORT_TRANSLITERATION) do
        text = text:gsub(source, replacement)
    end

    text = text:lower()
    -- Ignore separators and punctuation while preserving multibyte letters.
    text = text:gsub("[%p%s]+", " ")
    text = text:gsub("%s+", " ")
    text = text:match("^%s*(.-)%s*$") or ""

    return text
end

local SELF_MOD_NAME = "CleanModMenu"

local function hide_self_from_options_data()
    local blocks = dmf.options_widgets_data or {}

    -- This mod has no user-facing settings. Keep it loaded and active, but do not
    -- expose its disabled toggle/header in DMF's Mod Options list. Iterate
    -- backwards so removing the entry cannot skip the next block.
    for i = #blocks, 1, -1 do
        local header = blocks[i] and blocks[i][1]

        if header and header.mod_name == SELF_MOD_NAME then
            table.remove(blocks, i)
        end
    end
end

local function sanitize_option_headers()
    local blocks = dmf.options_widgets_data or {}

    for i = 1, #blocks do
        local header = blocks[i] and blocks[i][1]

        if header then
            if type(header.readable_mod_name) == "string" then
                header.readable_mod_name = mod.clean_mod_name(header.readable_mod_name)
            end

            if type(header.title) == "string" then
                header.title = mod.clean_mod_name(header.title)
            end
        end
    end
end

local function sort_options_categories(options_templates)
    if type(options_templates) ~= "table" or type(options_templates.categories) ~= "table" then
        return options_templates
    end

    local toggle_categories = {}
    local mod_categories = {}

    for i = 1, #options_templates.categories do
        local category = options_templates.categories[i]

        if category.is_toggle_mods_category then
            toggle_categories[#toggle_categories + 1] = category
        else
            -- DMF normally moves favourited categories ahead of the alphabetical list.
            -- This pack deliberately uses one stable A -> Z order instead.
            category.is_favorited = false
            mod_categories[#mod_categories + 1] = category
        end
    end

    table.sort(mod_categories, function(left, right)
        local left_name = mod.clean_mod_name(left.display_name or "") or ""
        local right_name = mod.clean_mod_name(right.display_name or "") or ""
        local left_key = mod.sort_key(left_name)
        local right_key = mod.sort_key(right_name)

        if left_key == right_key then
            return left_name < right_name
        end

        return left_key < right_key
    end)

    table.clear(options_templates.categories)

    for i = 1, #toggle_categories do
        options_templates.categories[#options_templates.categories + 1] = toggle_categories[i]
    end

    for i = 1, #mod_categories do
        options_templates.categories[#options_templates.categories + 1] = mod_categories[i]
    end

    return options_templates
end

-- Sanitize the data immediately before DMF creates the Mod Options view. This
-- catches every loaded mod regardless of load order and also cleans the toggle list.
local original_initialize_dmf_options_view = dmf.initialize_dmf_options_view

dmf.initialize_dmf_options_view = function(...)
    hide_self_from_options_data()
    sanitize_option_headers()
    return original_initialize_dmf_options_view(...)
end

-- Sort the final category template once DMF has created it. Keeping this hook on
-- the template builder avoids replacing the complete DMF view implementation.
local original_create_mod_options_settings = dmf.create_mod_options_settings

dmf.create_mod_options_settings = function(self, options_templates, ...)
    hide_self_from_options_data()
    sanitize_option_headers()

    local result = original_create_mod_options_settings(self, options_templates, ...)
    sort_options_categories(options_templates)

    return result
end

mod.on_all_mods_loaded = function()
    hide_self_from_options_data()
    sanitize_option_headers()
end
