local mod = get_mod("PenanceAdvisor")

mod.penance_hints_data = mod.penance_hints_data or {}

-- The native achievement manager owns actual progress. This is guidance only.
mod.penance_hints_data.dauntless_holy_grenade_extinguish_fire = {
    tip = "Use the equipped Holy Grenade (either ability slot) to extinguish a Renegade Grenadier fire-grenade liquid area. Only an actual native liquid-cleared event from the Holy Grenade qualifies; ordinary fire or a throw alone does not count.",
}
