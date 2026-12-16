-- OFFLINE59 supersedes HOTFIX60 manual-only rarity and automatic T4 copying.
local CraftingSettings = require("scripts/settings/item/crafting_settings")
local RaritySettings = require("scripts/settings/item/rarity_settings")
local Policy = {version = "OFFLINE67", rarity_queue_owner59 = true}
-- Presentation tiers are not upgrade authority. The installed native standard
-- recipe rejects rarity >= MAX_UPGRADE_RARITY_TIER; mechanicus uses the same
-- upgrade_gadget_rarity endpoint, with no separate red Curio recipe.
function Policy.maximum_rarity67()
    local cap=CraftingSettings.MAX_UPGRADE_RARITY_TIER
    local recipe=CraftingSettings.recipes and CraftingSettings.recipes.upgrade_item
    if type(cap)~="number" or cap<1 or cap~=math.floor(cap) or not RaritySettings[cap]
        or type(recipe)~="table" or type(recipe.can_craft)~="function" then return nil,"NATIVE_RARITY_MAX_UNVERIFIED" end
    return cap,cap<6 and "RED_CURIOS_NATIVE_UPGRADE_UNSUPPORTED" or "NATIVE_RECIPE_MAX_VERIFIED"
end
function Policy.valid_rarity67(rarity)
    return type(rarity)=="number" and rarity>=1 and rarity==math.floor(rarity) and type(RaritySettings[rarity])=="table"
end
function Policy.allow_automatic_rarity(e)
    local cap=Policy.maximum_rarity67()
    return e and e.is_godroll==true and (e.keeper or e.retained) and not e.pending
        and not e.shared and e.item.item_type=="GADGET" and not e.item.no_crafting
        and Policy.valid_rarity67(e.rarity) and cap and e.rarity<math.min(5,cap)
end
function Policy.allow_automatic_traits59()
    return false, "automatic_curio_traits_disabled59"
end
function Policy.can_clone_verified(candidate)
    return false
end
return Policy
