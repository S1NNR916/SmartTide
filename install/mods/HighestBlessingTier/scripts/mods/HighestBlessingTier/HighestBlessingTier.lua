local mod = get_mod("HighestBlessingTier")
local dmf = get_mod("DMF")

-- Highest Blessing Tier 1.0.0
-- Modpack policy:
--   * no settings and no Mod Options entry
--   * only changes the initially selected Re-Bless tier
--   * never locks lower tiers and never selects a blessing for the player
--   * uses a post-call hook instead of replacing the game's present_inventory implementation

local MOD_NAME = "HighestBlessingTier"
local VIEW_ELEMENT_PATH = "scripts/ui/view_elements/view_element_trait_inventory/view_element_trait_inventory"

local function hide_self_from_options_data()
    local blocks = dmf and dmf.options_widgets_data or nil

    if type(blocks) ~= "table" then
        return
    end

    for i = #blocks, 1, -1 do
        local header = blocks[i] and blocks[i][1]

        if header and header.mod_name == MOD_NAME then
            table.remove(blocks, i)
        end
    end
end

-- DMF builds Mod Options before on_all_mods_loaded, so remove our metadata immediately
-- before that one-time build. CleanModMenu may already wrap this function; chaining the
-- current function preserves its sanitizing/sorting behavior.
if dmf and type(dmf.initialize_dmf_options_view) == "function" then
    local original_initialize_dmf_options_view = dmf.initialize_dmf_options_view

    dmf.initialize_dmf_options_view = function(...)
        hide_self_from_options_data()
        return original_initialize_dmf_options_view(...)
    end
end

local function highest_unlocked_tier(sticker_book)
    if type(sticker_book) ~= "table" then
        return nil
    end

    local highest = nil

    for _, book in pairs(sticker_book) do
        if type(book) == "table" then
            for tier, state in pairs(book) do
                local numeric_tier = tonumber(tier)

                if numeric_tier and numeric_tier >= 1 and state == "seen" then
                    if highest == nil or numeric_tier > highest then
                        highest = numeric_tier
                    end
                end
            end
        end
    end

    return highest
end

local ok, ViewElementTraitInventory = pcall(require, VIEW_ELEMENT_PATH)

if ok and type(ViewElementTraitInventory) == "table" and type(ViewElementTraitInventory.present_inventory) == "function" then
    mod:hook_safe(ViewElementTraitInventory, "present_inventory", function(self, sticker_book)
        local highest = highest_unlocked_tier(sticker_book)

        -- The native function has already completed. We only change the initial tab once
        -- for this presentation. Subsequent manual clicks on tier I/II/III/IV are untouched.
        if highest and self and type(self._switch_to_rank_tab) == "function" then
            self:_switch_to_rank_tab(highest, true)
        end
    end)
else
    -- Fail closed after a future game update: the rest of the modpack keeps working even
    -- if Fatshark moves/renames this UI class. No replacement implementation is injected.
    mod:warning("HighestBlessingTier: Re-Bless UI hook unavailable; feature disabled for this game build.")
end

mod.on_all_mods_loaded = function()
    hide_self_from_options_data()
end
