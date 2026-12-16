local function loc(en, sv, pl)
    return { en = en, sv = sv, pl = pl }
end

return {
    mod_name = loc("Mission Rewards", "Mission Rewards", "Nagrody za misje"),
    mod_description = loc("Shows each mission's XP, Ordo Dockets, and distance efficiency on the mission board, including Special Assignments.", "Visar XP, Ordo Dockets och distanseffektivitet för varje uppdrag på mission boarden, inklusive Special Assignments.", "Pokazuje XP, Ordo Dockets i efektywność względem dystansu dla każdej misji na tablicy misji, w tym Zadań Specjalnych."),
    show_xp = loc("Show XP", "Visa XP", "Pokaż XP"),
    show_xp_tooltip = loc("Shows the main mission XP, including circumstance rewards but excluding side objectives.", "Visar huvuduppdragets XP inklusive circumstance-belöningar, men utan sidouppdrag.", "Pokazuje XP głównej misji, wraz z nagrodami za okoliczności, ale bez celów pobocznych."),
    show_dockets = loc("Show Ordo Dockets", "Visa Ordo Dockets", "Pokaż Ordo Dockets"),
    show_dockets_tooltip = loc("Shows the main mission Ordo Dockets, including circumstance rewards but excluding side objectives.", "Visar huvuduppdragets Ordo Dockets inklusive circumstance-belöningar, men utan sidouppdrag.", "Pokazuje Ordo Dockets głównej misji, wraz z nagrodami za okoliczności, ale bez celów pobocznych."),
    show_efficiency = loc("Show XP per metre", "Visa XP per meter", "Pokaż XP na metr"),
    show_efficiency_tooltip = loc("Shows main mission XP divided by the map's main-path length. Higher is more efficient by distance.", "Visar huvuduppdragets XP delat med kartans main-path-längd. Högre är effektivare per distans.", "Pokazuje XP głównej misji podzielone przez długość głównej trasy mapy. Im wyższa wartość, tym większa efektywność względem dystansu."),
    show_dockets_efficiency = loc("Show Ordo Dockets per metre", "Visa Ordo Dockets per meter", "Pokaż Ordo Dockets na metr"),
    show_dockets_efficiency_tooltip = loc("Shows main mission Ordo Dockets divided by the map's main-path length. Higher is more efficient by distance.", "Visar huvuduppdragets Ordo Dockets delat med kartans main-path-längd. Högre är effektivare per distans.", "Pokazuje Ordo Dockets głównej misji podzielone przez długość głównej trasy mapy. Im wyższa wartość, tym większa efektywność względem dystansu."),
    show_hub_xp_bar = loc("Show XP bar in the Mourningstar", "Visa XP-bar i Mourningstar", "Pokaż pasek XP na Mourningstar"),
    show_hub_xp_bar_tooltip = loc("Shows the character's total level and progress towards the next level beside the portrait in the Mourningstar.", "Visar karaktärens totalnivå och framsteg mot nästa nivå bredvid porträttet i Mourningstar.", "Pokazuje łączny poziom postaci i postęp do następnego poziomu obok portretu na Mourningstar."),
    reward_suffix_xp = loc("XP", "XP", "XP"),
    reward_suffix_dockets = loc("Dockets", "Ordo Dockets", "Ordo"),
    reward_suffix_efficiency = loc("XP/metre", "XP/meter", "XP/m"),
    reward_suffix_dockets_efficiency = loc("Dockets/metre", "Ordo Dockets/meter", "Ordo/m"),
}
