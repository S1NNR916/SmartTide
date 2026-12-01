return {
	mod_name = {
		en = "Prophet Safe Zone",
		pl = "Prophet Safe Zone - Bezpieczne strefy",
	},
	mod_description = {
		en = "Prophet of Decay helper. Shows safe rings and actual protection areas behind pillars, bounded navmesh routes to cover, and attack countdowns.",
		pl = "Pomoc podczas walki z Prophet of Decay. Bezpieczne pierścienie, strefy za filarami, nawigacja po mapie i odliczanie ataków.",
	},
    use_saferoute_green = {en="Same green as SafeRoute",pl="Takie same zielone znaczniki jak SafeRoute"},
    use_saferoute_green_description = {
        en="Enabled by default. Uses RGB (90,230,110) for all Prophet safe-ring and cover markings. Disable only if you want to use custom RGB sliders for the ring.",
        pl="Domyslnie wlaczone. Kolor RGB 90,230,110 dla pierścieni i oslony. Wylacz, aby recznie ustawic RGB pierścienia.",
    },
	group_ring = {
		en = "Safe ring paint",
		pl = "Bezpieczne pierścienie",
	},
	show_ring = {
		en = "Paint the safe ring",
		pl = "Podświetlaj bezpieczny pierścień",
	},
	color_r = {
		en = "Color: red",
		pl = "Kolor: czerwony",
	},
	color_g = {
		en = "Color: green",
		pl = "Kolor: zielony",
	},
	color_b = {
		en = "Color: blue",
		pl = "Kolor: niebieski",
	},
	fill_opacity = {
		en = "Fill opacity (%%)",
		pl = "Krycie wypełnienia (%%)",
	},
	height_offset_cm = {
		en = "Height above floor (cm)",
		pl = "Wysokość oznaczenia nad podłożem (cm)",
	},
	height_offset_cm_description = {
		en = "Raise this if the paint flickers or disappears into the floor.",
		pl = "Zwiększ tę wartość, jeśli oznaczenie migocze lub znika w podłożu.",
	},
	group_pillars = {
		en = "Pillars (push phase)",
		pl = "Filary - fale odpychające",
	},
	show_beams = {
		en = "Light beams over raised pillars",
		pl = "Pokazuj słupy światła nad filarami",
	},
	beam_pulse_final = {
		en = "Pulse light beams on the final push",
		pl = "Pulsowanie słupów przed ostatnią falą",
	},
	beam_pulse_final_description = {
		en = "After the final push of each cycle, the boss enters an attack opportunity.",
		pl = "Po ostatniej fali w cyklu filary opadają, a boss przechodzi do okna ataku.",
	},
	beam_color_r = {
		en = "Beam color: red",
		pl = "Kolor światła: czerwony",
	},
	beam_color_g = {
		en = "Beam color: green",
		pl = "Kolor światła: zielony",
	},
	beam_color_b = {
		en = "Beam color: blue",
		pl = "Kolor światła: niebieski",
	},
	beam_width_cm = {
		en = "Beam width (cm)",
		pl = "Szerokość słupa światła (cm)",
	},
	beam_height_m = {
		en = "Beam height (m)",
		pl = "Wysokość słupa światła (m)",
	},
	show_pillar_arrow = {
		en = "Always show arrow to a covered destination",
		pl = "Zawsze pokazuj strzałkę do osłony",
	},
	show_pillar_arrow_description = {
		en = "Hidden only when the native cover geometry confirms you are protected.",
		pl = "Strzałka wskazuje bezpieczny punkt za filarem. Nie znika tylko dlatego, że stoisz blisko filaru.",
	},
	arrow_radius = {
		en = "Arrow distance from crosshair (px at 1080p)",
		pl = "Odległość strzałki od celownika (px przy 1080p)",
	},
	arrow_hide_distance = {
		en = "Hide arrow within this many meters of a pillar",
		pl = "Ukryj strzałkę przy filarze (ustawienie przestarzałe)",
	},
	show_push_countdown = {
		en = "Push countdown",
		pl = "Odliczanie do fali odpychającej",
	},
	show_push_countdown_description = {
		en = "Uses the position and size from the Countdown section.",
		pl = "Pozycja i rozmiar w sekcji Odliczanie.",
	},
	group_countdown = {
		en = "Countdown",
		pl = "Odliczanie",
	},
	group_countdown_description = {
		en = "Shared by the ring countdown and the push countdown.",
		pl = "Ustawienia wspólne dla pierścieni i fal odpychających.",
	},
	show_countdown = {
		en = "Show ring countdown",
		pl = "Odliczanie do obrażeń pierścieni",
	},
	countdown_position = {
		en = "Vertical position (%% from top of screen)",
		pl = "Położenie pionowe (%% od góry ekranu)",
	},
	countdown_position_description = {
		en = "50 is the crosshair, 0 is the top edge.",
		pl = "50 oznacza wysokość celownika, 0 górną krawędź ekranu.",
	},
	countdown_size = {
		en = "Text size",
		pl = "Rozmiar tekstu",
	},
	debug_log = {
		en = "Debug logging",
		pl = "Logowanie diagnostyczne",
	},
	debug_log_description = {
		en = "Prints ring and pillar events to chat (new safe ring, reshuffles, pushes). Useful when reporting problems.",
		pl = "Wypisuje do czatu zdarzenia dotyczące pierścieni i filarów. Przydatne przy błędach.",
	},
	pillarpreview_desc = {
		en = "Preview pillar protection areas, navigation and push countdown. Usage: /pillarpreview [stop]",
		pl = "Podgląd filarów, stref ochrony, trasy i odliczania. Użycie: /pillarpreview [stop]",
	},
	ringpreview_desc = {
		en = "Preview the safe ring around you. Usage: /ringpreview [1-4 | stop]",
		pl = "Podgląd bezpiecznego pierścienia. Użycie: /ringpreview [1-4 | stop]",
	},
	group_cover = {
		en = "Pillar protection area",
		pl = "Strefa ochronna za filarem",
	},
	show_cover_area = {
		en = "Paint the protected floor behind raised pillars",
		pl = "Podświetlaj bezpieczną strefę za filarem",
	},
	show_cover_area_description = {
		en = "Paint only the server-derived tooth cover geometry, with an interior safety margin.",
		pl = "Rysuje obszar osłony według natywnej geometrii z niewielkim zapasem od krawędzi.",
	},
	show_cover_status = {
		en = "Show brief cover status when a push is near",
		pl = "Pokazuj status osłony podczas zagrożenia",
	},
	warn_leaving_cover = {
		en = "Warn when leaving cover while the push is active",
		pl = "Ostrzegaj przed opuszczeniem osłony",
	},
	lock_cover_movement = {
		en = "Optionally prevent stepping outside cover (OFF by default)",
		pl = "Blokuj ruch poza osłonę (domyślnie OFF)",
	},
	lock_cover_movement_description = {
		en = "Only while an imminent push is active. Manual sprint, dodge and jump bypass it. This does not protect against enemies or physics pushback.",
		pl = "Działa tylko podczas ataku. Sprint, unik i skok omijają blokadę. Nie chroni przed odepchnięciem i innymi zagrożeniami.",
	},
	group_navigation = {
		en = "Safe cover route",
		pl = "Trasa do bezpiecznej osłony",
	},
	show_safe_route = {
		en = "Paint a verified navmesh route to a point INSIDE cover",
		pl = "Rysuj trasę do bezpiecznego punktu za filarem",
	},
	show_safe_route_description = {
		en = "Direct paths are tested first. Blocked routes use bounded native A*. Never draw through obstacles if the path cannot be verified.",
		pl = "Najpierw weryfikuje przejście bezpośrednie, potem używa ograniczonego A*. Nie rysuje trasy przez ściany.",
	},
	fallback_pillar_arrow = {
		en = "Fallback arrow only if no verified route exists",
		pl = "Strzałka awaryjna, gdy nie można wyznaczyć trasy",
	},
	show_route_eta = {
		en = "Show approximate walking distance and time",
		pl = "Pokazuj szacowany czas dojścia i odległość",
	},
	group_hud = {
		en = "Fight information",
		pl = "Informacje o walce",
	},
	show_attack_cue = {
		en = "Show ATTACK THE BOSS after a confirmed final wave",
		pl = "Pokazuj ATAKUJ BOSSA po ostatniej fali",
	},
	show_end_cue = {
		en = "Show danger over for 1.5 seconds",
		pl = "Pokazuj KONIEC ZAGROŻENIA przez 1,5 s",
	},
	hud_in_cover = {
		en = "IN COVER",
		pl = "W OSŁONIE",
	},
	hud_find_cover = {
		en = "GET BEHIND A PILLAR!",
		pl = "SCHOWAJ SIĘ ZA FILAREM!",
	},
	hud_leaving_cover = {
		en = "WARNING! LEAVING COVER",
		pl = "UWAGA! OPUSZCZASZ OSŁONĘ",
	},
	hud_route_eta = {
		en = "COVER: %%d m - approx. %%.1f s",
		pl = "DO OSŁONY: %%d m - około %%.1f s",
	},
	hud_attack_boss = {
		en = "ATTACK THE BOSS",
		pl = "ATAKUJ BOSSA",
	},
	hud_danger_over = {
		en = "DANGER OVER",
		pl = "KONIEC ZAGROŻENIA",
	},
	hud_burn_in = {
		en = "BURN IN %%.1f",
		pl = "OBRAŻENIA ZA %%.1f s",
	},
	hud_burning = {
		en = "BURNING",
		pl = "TRWA ATAK",
	},
	hud_push_in = {
		en = "PUSH IN %%.1f",
		pl = "FALA ZA %%.1f s",
	},
	hud_push = {
		en = "PUSH",
		pl = "FALA!",
	},
	msg_missing_ring_settings = {
		en = "Could not read ring attack settings; using built-in defaults.",
		pl = "Nie można odczytać ustawień pierścieni. Używam wartości zapasowych.",
	},
	msg_ring_fallback = {
		en = "Filled ring drawing failed, switching to lines: %%s",
		pl = "Nie można narysować wypełnienia. Używam obrysu: %%s",
	},
	msg_ring_failed = {
		en = "Ring drawing failed: %%s",
		pl = "Nie udało się narysować pierścienia: %%s",
	},
	msg_countdown_failed = {
		en = "Countdown drawing failed: %%s",
		pl = "Nie udało się narysować licznika: %%s",
	},
	msg_pillar_failed = {
		en = "Pillar feature stopped after an error: %%s",
		pl = "Wstrzymano funkcje filarów po błędzie: %%s",
	},
	msg_preview_only_mission = {
		en = "Preview only works in a mission or the Psykhanium.",
		pl = "Podgląd działa tylko w misji lub w Psykhanium.",
	},
	msg_preview_ring = {
		en = "Preview safe ring %%d (%%.1f-%%.1f m from center). Burn starts in %%.1f s.",
		pl = "Podgląd pierścienia %%d (%%.1f-%%.1f m od środka). Obrażenia za %%.1f s.",
	},
	msg_preview_stopped = {
		en = "Preview stopped.",
		pl = "Podgląd zatrzymany.",
	},
	msg_preview_ring_active = {
		en = "Boss ring attack active; preview disabled.",
		pl = "Atak pierścieniami trwa. Podgląd niedostępny.",
	},
	msg_preview_ring_choose = {
		en = "Pick a ring from 1 to %%d.",
		pl = "Wybierz pierścień od 1 do %%d.",
	},
	msg_preview_pillars_active = {
		en = "Boss pillars active; preview disabled.",
		pl = "Filary bossa są aktywne. Podgląd niedostępny.",
	},
	msg_pillar_preview_start = {
		en = "Pillar preview: %%d waves; last is final. Arena center %%d m ahead.",
		pl = "Podgląd filarów: %%d fale, ostatnia kończy cykl. Środek areny %%d m przed tobą.",
	},
	msg_pillar_preview_finished = {
		en = "Pillar preview finished.",
		pl = "Podgląd filarów zakończony.",
	},
	msg_pillar_preview_stopped = {
		en = "Pillar preview stopped.",
		pl = "Podgląd filarów zatrzymany.",
	},
	group_advanced = {
		en = "Advanced (beams, legacy arrow)",
		pl = "Zaawansowane - słupy światła i strzałka",
	},
	dbg_ring_start = {
		en = "wave start: safe ring %%d (%%.1f-%%.1f m)%%s",
		pl = "początek fali: bezpieczny pierścień %%d (%%.1f-%%.1f m)%%s",
	},
	dbg_floor = {
		en = "floor: center z=%%.2f, ring z %%.2f to %%.2f, %%d/%%d probes missed",
		pl = "podłoże: środek Z=%%.2f, pierścień Z od %%.2f do %%.2f, nieudane próby %%d/%%d",
	},
	dbg_floor_flat = {
		en = "floor: center z=%%.2f, all %%d probes missed (drawing flat)",
		pl = "podłoże: środek Z=%%.2f, brak %%d pomiarów; rysuję płasko",
	},
	dbg_ring_end = {
		en = "wave end (%%s)",
		pl = "koniec fali (%%s)",
	},
	dbg_burning_start = {
		en = "burning started at %%.2f s",
		pl = "początek obrażeń po %%.2f s",
	},
	dbg_ring_effect_start = {
		en = "ring effect started (last seen ring: %%s)",
		pl = "uruchomiono efekt pierścieni (ostatni: %%s)",
	},
	dbg_ring_effect_stop = {
		en = "ring effect %%s",
		pl = "efekt pierścieni: %%s",
	},
	dbg_preview_suffix = {
		en = " [preview]",
		pl = " [podgląd]",
	},
	dbg_pillar_cycle = {
		en = "pillars: new cycle (%%s)",
		pl = "filary: nowy cykl (%%s)",
	},
	dbg_reshuffle = {
		en = "pillars: reshuffle (push %%d next%%s), push in ~%%.1f s",
		pl = "filary: nowy układ (następna fala %%d%%s), do ataku około %%.1f s",
	},
	dbg_charging = {
		en = "pillars: boss charging, push in %%.2f s",
		pl = "filary: boss ładuje atak, fala za %%.2f s",
	},
	dbg_push_fired = {
		en = "pillars: push %%d fired%%s",
		pl = "filary: wyzwolono falę %%d%%s",
	},
	dbg_hot_join = {
		en = "pillars: joined mid-fight; cycle count unknown",
		pl = "filary: dołączono w trakcie walki, liczba fal nieznana do następnego cyklu",
	},
	dbg_unknown_count_suffix = {
		en = ", count unknown",
		pl = ", liczba fal nieznana",
	},
	dbg_unknown_count_suffix2 = {
		en = " (count unknown)",
		pl = " (liczba fal nieznana)",
	},
	dbg_reason_spawned = {
		en = "pillars spawned",
		pl = "pojawiły się filary",
	},
	dbg_reason_lowered = {
		en = "all pillars lowered",
		pl = "wszystkie filary opadły",
	},
	msg_cover_paint_failed = {
		en = "Cannot paint protection area. Check the game log.",
		pl = "Nie można narysować strefy ochronnej. Sprawdź log gry.",
	},
	dbg_reason_server = {
		en = "server, %%.2f s",
		pl = "serwer, %%.2f s",
	},
	dbg_reason_timeout = {
		en = "timeout, %%.2f s",
		pl = "limit czasu, %%.2f s",
	},
	dbg_reason_real_attack = {
		en = "real attack started",
		pl = "rozpoczął się rzeczywisty atak",
	},
	dbg_reason_ring_end = {
		en = "ring phase ending",
		pl = "faza pierścieni dobiega końca",
	},
	dbg_reason_effect = {
		en = "effect ",
		pl = "efekt ",
	},
	dbg_reason_exiting = {
		en = "exiting",
		pl = "wygaszanie",
	},
	dbg_reason_stopped = {
		en = "stopped",
		pl = "zatrzymanie",
	},
	dbg_reason_draw_error = {
		en = "draw error",
		pl = "błąd rysowania",
	},
	dbg_reason_preview_stopped = {
		en = "preview stopped",
		pl = "podgląd zatrzymany",
	},
}
