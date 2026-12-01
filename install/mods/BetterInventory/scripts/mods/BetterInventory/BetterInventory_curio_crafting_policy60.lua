-- HOTFIX60 manual-only Curio rarity policy.
-- Buying GodRolls and copying verified Tier-IV perk templates are allowed.
-- Only the user may consecrate/raise any Curio rarity using native game UI.
local Policy = {version = "HOTFIX60"}
function Policy.allow_automatic_rarity()
    return false, "manual_only_curio_rarity"
end
function Policy.can_clone_verified(candidate)
    return type(candidate) == "table" and candidate.is_godroll == true
        and tonumber(candidate.rarity) == 5
end
return Policy
