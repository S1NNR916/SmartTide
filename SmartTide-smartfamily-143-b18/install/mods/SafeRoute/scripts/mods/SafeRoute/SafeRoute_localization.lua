return {
    mod_name = {
        en = "SafeRoute",
        pl = "SafeRoute",
        sv = "SafeRoute",
    },
    group_trusted_rescue91={en="Trusted teammate rescue navigation",pl="Trasa ratunkowa do zaufanego gracza"},
    trusted_rescue_route91={en="Show verified navmesh route to incapacitated trusted teammate",pl="Pokaż drogę do powalonego zaufanego gracza"},
    trusted_rescue_route91_desc={en="ON by default. Green dots only on a verified walkable route. One-way drops, unsupported jumps and missing platform ground are rejected; if the path is uncertain, show only a teammate marker. No automatic movement. Navigation scans are bounded.",
        pl="ON. Zielone punkty sa rysowane tylko po potwierdzeniu dostepnego przejscia. Zeskoki jednokierunkowe, skoki i brak podparcia sa odrzucane. Gdy nie ma potwierdzonej drogi, pozostaje znacznik znajomego. Bez automatycznego ruchu."},
    trusted_rescue_route_range91={en="Maximum distance for trusted rescue route (m)",pl="Maksymalny zasięg trasy ratunkowej (m)"},
    trusted_rescue_route_range91_desc={en="Limits path computation and guide dots (15-90m).",pl="Ogranicza wyszukiwanie trasy i zasieg znacznikow (15-90 m)."},
    mod_description = {
        en = "Marks the safe road at every branching path (Spillway): SAFE ROUTE and WRONG WAY markers on the roads, and guide dots from each fork to them.",
        pl = "Oznacza bezpieczną drogę przy każdym rozwidleniu (Spillway): znaczniki BEZPIECZNA TRASA i ZŁA DROGA oraz punkty prowadzące od rozwidlenia.",
        sv = "Markerar den säkra vägen vid varje förgrening (Spillway): SÄKER VÄG- och FEL VÄG-markörer på vägarna, och vägledande prickar från varje förgrening fram till dem.",
    },
    show_wrong_roads = {
        en = "Mark wrong roads",
        pl = "Oznaczaj złe drogi",
        sv = "Markera fel vägar",
    },
    show_wrong_roads_tooltip = {
        en = "Shows a red marker a few metres into every road the mission did not choose.",
        pl = "Pokazuje czerwony znacznik kilka metrów w głąb każdej drogi, której misja nie wybrała.",
        sv = "Visar en röd markör en bit in i varje väg som uppdraget inte valde.",
    },
    show_guide_dots = {
        en = "Guide dots from the fork",
        pl = "Punkty prowadzące od rozwidlenia",
        sv = "Vägledande prickar från förgreningen",
    },
    show_guide_dots_tooltip = {
        en = "Dots along routes walked in game, from each fork: green to the SAFE ROUTE marker, red to each WRONG WAY marker (red only with Mark wrong roads). The dots hide behind walls. Roads without a recorded route get no dots.",
        pl = "Punkty wzdłuż zapisanych tras: zielone do BEZPIECZNEJ TRASY, czerwone do ZŁEJ DROGI (czerwone tylko przy włączonym oznaczaniu złych dróg). Punkty chowają się za ścianami. Drogi bez zapisanej trasy nie dostają punktów.",
        sv = "Prickar längs vägar som gåtts in i spelet, från varje förgrening: gröna till SÄKER VÄG-markören, röda till varje FEL VÄG-markör (röda bara med Markera fel vägar). Prickarna döljs bakom väggar. Vägar utan inspelad väg får inga prickar.",
    },
    max_distance = {
        en = "Marker range (m)",
        pl = "Zasięg znaczników (m)",
        sv = "Markörernas räckvidd (m)",
    },
    max_distance_tooltip = {
        en = "Markers and dots are shown when you are closer than this. SAFE ROUTE and WRONG WAY markers show through walls.",
        pl = "Znaczniki i punkty są widoczne poniżej tej odległości. BEZPIECZNA TRASA i ZŁA DROGA są widoczne przez ściany.",
        sv = "Markörer och prickar visas när du är närmare än så här. SÄKER VÄG- och FEL VÄG-markörerna syns genom väggar.",
    },
    announce = {
        en = "Announce in chat",
        pl = "Powiadamiaj na czacie",
        sv = "Meddela i chatten",
    },
    announce_tooltip = {
        en = "Writes a chat line when a mission with branching paths loads.",
        pl = "Wysyła wiadomość na czat po wczytaniu misji z rozgałęzieniami.",
        sv = "Skriver en rad i chatten när ett uppdrag med förgreningar laddas.",
    },
    label_safe = {
        en = "SAFE ROUTE",
        pl = "BEZPIECZNA TRASA",
        sv = "SÄKER VÄG",
    },
    label_wrong = {
        en = "WRONG WAY",
        pl = "ZŁA DROGA",
        sv = "FEL VÄG",
    },
    announce_text = {
        en = "SafeRoute: %d branching paths found, safe roads marked.",
        pl = "SafeRoute: znaleziono %d rozwidleń, bezpieczne drogi oznaczone.",
        sv = "SafeRoute: %d förgreningar hittade, säkra vägar markerade.",
    },
    crossroad_line = {
        en = "Branching %d: safe road %s of %d",
        pl = "Rozwidlenie %d: bezpieczna droga %s z %d",
        sv = "Förgrening %d: säker väg %s av %d",
    },
    no_crossroads = {
        en = "SafeRoute: this mission has no branching paths.",
        pl = "SafeRoute: ta misja nie ma rozgałęzień.",
        sv = "SafeRoute: det här uppdraget har inga förgreningar.",
    },
    command_description = {
        en = "List the branching paths of this mission and their safe road.",
        pl = "Wyświetl rozwidlenia tej misji i ich bezpieczne drogi.",
        sv = "Lista uppdragets förgreningar och deras säkra väg.",
    },
    route_recorded = {
        en = "  Fork %s road %s: guide route recorded",
        pl = "  Rozwidlenie %s droga %s: trasa prowadząca zapisana",
        sv = "  Förgrening %s väg %s: guidevägen är inspelad",
    },
    route_missing = {
        en = "  Fork %s road %s: no guide route",
        pl = "  Rozwidlenie %s droga %s: brak trasy prowadzącej",
        sv = "  Förgrening %s väg %s: ingen guideväg",
    },
}
