-- HOTFIX146 shared, side-effect-free disposition policy. Never mutates items.
-- verified_surplus means the authoritative GodrollStore approved this exact
-- gear ID, character, Mk, loadout and keeper in a CURRENT profile/gear snapshot.
local Policy = {}

-- NEXT34: missing rarity is normalized to 0 in older inventory snapshots.
-- Neither 0 nor fractional/out-of-range values are native rarity evidence.
function Policy.native_rarity34(value)
    value=tonumber(value)
    return value and value>=1 and value<=5 and value==math.floor(value) and value or nil
end
function Policy.native_rarity_ineligible(rarity, minimum)
    rarity, minimum = Policy.native_rarity34(rarity), Policy.native_rarity34(minimum)
    return rarity and minimum and rarity < minimum
end
function Policy.native_inputs34(o)
    if not Policy.native_rarity34(o.native_min_rarity) then return "NATIVE_MINIMUM_INVALID_OR_MISSING" end
    if not Policy.native_rarity34(o.rarity) then return "NATIVE_ITEM_RARITY_INVALID_OR_MISSING" end
    local xp,remaining=tonumber(o.expected_xp),tonumber(o.remaining_xp)
    if not xp or not ((xp>0 or (xp==0 and o.expected_xp_verified==true)) and xp<math.huge) then return "NATIVE_EXPECTED_XP_INVALID_OR_MISSING" end
    if not remaining or not (remaining>0 and remaining<math.huge) then return "NATIVE_REMAINING_XP_INVALID_OR_MISSING" end
end

function Policy.decide(o)
    if type(o)~="table" then return "KEEP_UNVERIFIED", "missing_authoritative_snapshot" end
    if o.equipped == true then return "KEEP_EQUIPPED", "current_equipment" end
    if o.favorite == true then return "KEEP_FAVORITE", "favorite" end
    if o.saved_loadout == true then return "KEEP_SAVED_LOADOUT", "saved_preset" end
    if o.strict_godroll == true or o.alt_godroll == true or o.projected_godroll == true then
        return "KEEP_GODROLL", "godroll_or_donor" end
    if o.best_available == true then return "KEEP_BEST_AVAILABLE", "exact_mk_keeper" end
    if o.pending_operation == true then return "DEFER_PENDING_OPERATION", "inflight_mutation" end
    if o.verified_surplus ~= true or o.protection_known ~= true then
        return "KEEP_UNVERIFIED", "no_authoritative_exact_mk_surplus_verdict" end
    -- This ordinary spare cannot enter the native sacrifice pool at its
    -- verified rarity. No XP quote is required to reject an ineligible action.
    if o.allow_paid_upgrade==false and Policy.native_rarity_ineligible(o.rarity,o.native_min_rarity) then
        return "SELL_FOR_CREDITS", "native_rarity_ineligible_no_paid_opt_in"
    end
    if o.mastery_known ~= true or type(o.mastery_maxed)~="boolean" then
        return "KEEP_UNVERIFIED", "mastery_unknown" end
    if o.mastery_enabled==false then return "SELL_FOR_CREDITS", "mastery_runtime_disabled" end
    if o.mastery_maxed then return "SELL_FOR_CREDITS", "mastery_complete" end
    local missing=Policy.native_inputs34(o)
    if missing then return "KEEP_UNVERIFIED", "native_rarity_or_useful_xp_unknown", missing end
    if tonumber(o.expected_xp)==0 and o.expected_xp_verified==true then
        return "SELL_FOR_CREDITS", "native_zero_useful_xp_verified"
    end
    local min=Policy.native_rarity34(o.native_min_rarity)
    local rarity=Policy.native_rarity34(o.rarity)
    -- XP is independent of item color; do not consecrate green to blue.
    if rarity>=min then return "SACRIFICE_FOR_MASTERY", "minimum_native_rarity_satisfied" end
    -- NEXT31: an ordinary verified spare must not be stranded waiting for
    -- a paid color upgrade that its existing cleanup owner cannot perform.
    if o.allow_paid_upgrade==false then return "SELL_FOR_CREDITS", "native_rarity_ineligible_no_paid_opt_in" end
    if o.native_quote_valid~=true or o.reserve_ok~=true then
        return "DEFER_RESOURCE_RESERVE", "rarity_upgrade_quote_or_reserve_unavailable" end
    if tonumber(o.upgrade_target_rarity)~=min then
        return "KEEP_UNVERIFIED", "not_minimum_native_rarity" end
    return "UPGRADE_TO_MINIMUM_FOR_MASTERY", "minimum_rarity_only"
end
return Policy
