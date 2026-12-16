-- SmartGraphics 4.7.10.35: silent, bounded graphics evidence across missions.
-- Historical unused GC localization keys remain for compatibility.
local mod = get_mod("SmartGraphics")

local localization = {
	mod_name = {
		en = "SmartGraphics",
	},
	mod_description = {
        en = "Quiet graphics and memory telemetry in missions. Results from different maps and difficulties contribute to a bounded, balanced overall model, with a separate conservative floor for demanding conditions. No automatic chat alerts. Passive memory sampling and thresholded incremental GC only in a settled Hub by default. Meat Grinder benchmark OFF by default; AUTO tests native renderer baselines once and safe CUSTOM options. No graphics changes or file I/O during missions.",
        pl = "Ciche pomiary grafiki i pamieci w misjach. Wyniki roznych map i poziomow trudnosci tworza ograniczony, wywazony model ogolny, z osobna ostrozna ocena trudnych warunkow. Bez automatycznych alertow na ekranie. Pasywne probki pamieci i warunkowe male kroki GC domyslnie tylko w ustabilizowanym Hubie. Meat Grinder: domyslnie OFF; AUTO mierzy identyczny renderer tylko raz i sprawdza bezpieczne CUSTOM. Bez zmiany grafiki i I/O w misji.",
    },

	diag_log = {
		en = "Log lightweight FPS diagnostics every 60 seconds",
		pl = "Lekki raport FPS do logu co 60 sekund",
	},
	diag_log_desc = {
		en = "One line every 60 seconds, separated by hub, training and real mission. Records FPS, recent 1pct low, stutters and Lua/GC cost; menus are excluded. No overlay or per-mod profiler. Disable for zero diagnostic overhead.",
		pl = "Jedna linia co 60 sekund, osobno dla huba, treningu i misji. FPS, ostatnie 1pct low, przyciecia i koszt Lua/GC; bez menu, nakladki i profilowania modow. Wylacz, aby uniknac narzutu diagnostyki.",
	},
	show_overlay = {
		en = "Show overlay",
	},
	show_overlay_desc = {
		en = "Master switch for the on-screen panel. Turning it off hides the whole panel at once. You can also bind a key below to toggle it quickly while playing.",
	},
	toggle_overlay_key = {
		en = "Show / hide overlay key",
	},
	toggle_overlay_key_desc = {
		en = "Key to quickly show or hide the whole overlay while you play.",
	},
	anchor = {
		en = "Overlay corner",
	},
	anchor_desc = {
		en = "Which screen corner the panel sticks to. Works on any resolution and aspect ratio (1080p, 1440p, 4K, 16:10, ultrawide).",
	},
	anchor_top_left = {
		en = "Top-left",
	},
	anchor_top_right = {
		en = "Top-right",
	},
	anchor_bottom_left = {
		en = "Bottom-left",
	},
	anchor_bottom_right = {
		en = "Bottom-right",
	},
	pos_x = {
		en = "Horizontal margin",
	},
	pos_x_desc = {
		en = "Gap in pixels from the left/right screen edge of the chosen corner. Scales automatically with resolution.",
	},
	pos_y = {
		en = "Vertical margin",
	},
	pos_y_desc = {
		en = "Gap in pixels from the top/bottom screen edge of the chosen corner. Scales automatically with resolution.",
	},
	overlay_scale = {
		en = "Overlay scale (%%)",
	},
	overlay_scale_desc = {
		en = "Size of the whole panel as a percentage. 100 is the default. This is on top of the automatic per-resolution sizing, so you can make the panel bigger on 4K or smaller on 1080p to taste. It grows or shrinks from its corner and does not move.",
	},
	opacity_text = {
		en = "Text opacity (%%)",
	},
	opacity_text_desc = {
		en = "How solid the text is. 100 = fully solid; lower makes the numbers more see-through. Keep it high for readability.",
	},
	opacity_bg = {
		en = "Background opacity (%%)",
	},
	opacity_bg_desc = {
		en = "How solid the dark background box is. 100 = solid black box; 0 = no box at all (text floats directly on the game). Lower it if the box covers too much, raise it if the text is hard to read against a bright scene.",
	},

	show_fps = {
		en = "Show: FPS",
	},
	show_fps_desc = {
		en = "Show the framerate line - your current and average FPS. The basic 'how smooth is it right now' number.",
	},
	show_low = {
		en = "Show: 1%% low",
	},
	show_low_desc = {
		en = "Show the 1%% low line - your FPS during the worst moments. If it sits far below your average, the game feels choppy even when the average looks fine. This is the real 'stutter' number.",
	},
	show_frame_ms = {
		en = "Show: frame time",
	},
	show_frame_ms_desc = {
		en = "Show how long each frame takes to draw. Another way to read smoothness, mainly for a closer look.",
	},
	show_heap = {
		en = "Show: memory use",
	},
	show_heap_desc = {
		en = "Show how much script memory the game is using and whether it's climbing. Memory that keeps climbing is the usual reason FPS gets worse the longer you play. This is the game's script (Lua) memory, not your video memory. SmartGraphics cannot read a maximum for it, so the panel never shows a percentage or a remaining figure - only the real size and how fast it is changing.",
	},
	show_mission = {
		en = "Show: peak & per-mission growth",
	},
	show_mission_desc = {
		en = "Show the highest memory reached this session, the floor (what remains right after a full cleanup) and how much memory grew during the current mission. The floor is the true leak indicator: if it climbs mission after mission, something is really leaking; a high peak that drops back to the same floor after cleanup is normal. Opening any full-screen menu (inventory, shop, mission board, Mod Options) allocates a lot of script memory. In Continuous and Aggressive modes menu growth is left out of the per-mission number automatically; in the other modes, press the Reset diagnostics key after closing the menu.",
	},
	show_session = {
		en = "Show: floor drift (session)",
	},
	show_session_desc = {
		en = "Show how much the floor - what remains right after a cleanup - has risen since this session started, and over how many level loads. This is the memory a cleanup does not bring back down, so a floor that keeps climbing is the sign that only restarting the game will reset it. Off by default. Needs a cleanup mode: with cleanup Off the floor cannot be measured at all. The Reset diagnostics key does not affect this line, because it measures the whole session.",
	},
	restart_advice_mb = {
		en = "Restart advice threshold (MB)",
	},
	restart_advice_mb_desc = {
		en = "Once the floor has risen this much since the session started, the mod says so in chat once, and again on each further step of the same size. It only speaks up when memory is also genuinely high, so a session that is merely finishing loading itself does not trigger it. Set to 0 to never advise.",
	},
	show_hitch = {
		en = "Show: stutter count",
	},
	show_hitch_desc = {
		en = "Show how many noticeable stutters happened this mission. Good for spotting hitching that the average FPS hides. If the mod's own memory cleanup was busy on a stutter frame, the line shows it as '(N gc)' - so you can tell cleanup spikes apart from heavy scenes. Full-screen menus (inventory, shop, Mod Options) cause stutters too; in Continuous and Aggressive modes those are counted separately as '(N menu)' rather than blamed on the mission, and menu frames are also kept out of the 1%% low. Note that any frame slower than half a second is ignored on purpose, so a very heavy menu build may not show up at all.",
	},
	hitch_ms = {
		en = "Stutter threshold (ms)",
	},
	hitch_ms_desc = {
		en = "A frame slower than this counts as a stutter in the stutter counter. 50 is roughly a stutter you'd actually notice; lower it to also catch smaller spikes.",
	},
	show_gc_mode = {
		en = "Show: cleanup mode",
	},
	show_gc_mode_desc = {
		en = "Show which memory-cleanup mode is currently active, as a reminder of your setting.",
	},
	reset_stats_key = {
		en = "Reset diagnostics key",
	},
	reset_stats_key_desc = {
		en = "Key to clear the tracked numbers right now: peak memory, per-mission growth, stutter count, 1%% low and the growth rate all start measuring fresh from this moment. Handy after a cleanup, or when you want to watch only what happens next.",
	},
	auto_reset = {
		en = "Auto-reset diagnostics",
	},
	auto_reset_desc = {
		en = "Automatically clear the tracked numbers (peak memory, per-mission growth, stutter count and 1%% low) every so often, so they reflect recent play instead of the whole session. Off by default. You can also clear them any time with the Reset diagnostics key above.",
	},
	auto_reset_minutes = {
		en = "Auto-reset every (minutes)",
	},
	auto_reset_minutes_desc = {
		en = "How often to automatically clear the tracked numbers, when Auto-reset is on.",
	},

	gc_mode = {
		en = "Memory cleanup mode",
	},
	gc_mode_desc = {
		en = "Chooses how the mod cleans up script memory. Off = only show the numbers, never clean. On map change = clean once at the start of each mission. Balanced = keep memory tidy during play plus a cleanup each mission. Continuous = the mod paces the cleanup itself, doing a tiny time-capped slice every frame - the smoothest memory profile for long sessions. Aggressive = Continuous with bigger cleanup slices, plus cleanups on a timer and when memory grows large, a deep clean of game caches on loading screens, and an emergency cleanup near the script-memory limit - the strongest protection for long heavily-modded sessions. A regular cleanup can only reclaim memory that is no longer in use; the deep clean additionally releases known game caches, and what remains after that is cleared only by restarting the game. Picking a mode also resets the cleanup sliders below to that mode's recommended values.",
	},
	gc_mode_auto = {
		en = "Auto / Universal (recommended)",
	},
	gc_mode_off = {
		en = "Off (monitor only)",
	},
	gc_mode_map_only = {
		en = "On map change",
	},
	gc_mode_balanced = {
		en = "Balanced",
	},
	gc_mode_pacer = {
		en = "Continuous (smoothest)",
	},
	gc_mode_aggressive = {
		en = "Aggressive",
	},
	smooth_collect = {
		en = "Smooth cleanup (no freeze)",
	},
	smooth_collect_desc = {
		en = "When on, memory cleanups are spread out over many frames so the game keeps running smoothly (recommended). When off, cleanups happen all at once: memory is freed instantly, but the game briefly freezes. Mid-mission automatic cleanups always use the smooth method regardless of this setting; the instant method applies at mission start, outside missions and to the manual cleanup key.",
	},
	gc_pause = {
		en = "Advanced: cleanup spacing",
	},
	gc_pause_desc = {
		en = "How long the game waits between its own automatic cleanups. Lower keeps memory smaller (cleans more often); higher lets it build up more. In Continuous and Aggressive modes the recommended value is deliberately HIGH: it keeps the game's unpaced automatic cleanup out of the way, so all cleaning happens in the mod's smooth per-frame slices instead. Changing the cleanup mode resets this to the mode's recommended value.",
	},
	gc_stepmul = {
		en = "Advanced: cleanup effort",
	},
	gc_stepmul_desc = {
		en = "How much cleanup work each unit of effort does. Higher keeps up with memory better and wastes less overhead per slice. Changing the cleanup mode resets this to the mode's recommended value.",
	},
	gc_budget_us = {
		en = "Smooth cleanup speed",
	},
	gc_budget_us_desc = {
		en = "How much frame time the smooth cleanup and the Continuous mode may spend per frame, in microseconds. Higher frees memory faster but eats into the frame; lower is smoother but takes longer. On spike frames the work is skipped automatically. Outside missions the cleanup automatically works several times harder, since those frames are cheap. Changing the cleanup mode resets this to the mode's recommended value.",
	},
	mem_type = {
		en = "RAM type",
	},
	mem_type_desc = {
		en = "Sets how large a single slice of cleanup work may be. Cleanup is done in slices, and the mod can only check its stopwatch BETWEEN slices - so one slice that runs long is time the frame spends over budget. How long a slice takes depends on your RAM: the same slice can cost three times more on old DDR3 than on fast DDR5, and that difference lands entirely on the weakest machines. 'Auto' (recommended) ignores the setting below and simply measures how fast cleanup actually runs on your PC, then sizes the slices to fit. Pick your RAM generation manually only if you would rather not rely on the measurement. This never changes how much frame time cleanup is allowed to use - only how finely that time is chopped up.",
	},
	mem_type_auto = {
		en = "Auto (measure on this PC)",
	},
	mem_type_ddr3 = {
		en = "DDR3",
	},
	mem_type_ddr4 = {
		en = "DDR4",
	},
	mem_type_ddr5 = {
		en = "DDR5",
	},
	mem_mts = {
		en = "RAM speed (closest to yours)",
	},
	mem_mts_desc = {
		en = "Used only when RAM type above is not 'Auto'. Pick the value closest to your memory speed in MT/s (what a kit sells as 'DDR4-3200' is 3200 MT/s; CPU-Z, Task Manager > Performance > Memory, or your XMP/EXPO profile will tell you). Exactness does not matter much: cleanup speed depends far more on memory latency, which barely changed across DDR generations, than on the headline number - which is why 'Auto' measures instead of guessing.",
	},
	mem_mts_1333 = { en = "1333 MT/s",},
	mem_mts_1600 = { en = "1600 MT/s",},
	mem_mts_1866 = { en = "1866 MT/s",},
	mem_mts_2133 = { en = "2133 MT/s",},
	mem_mts_2400 = { en = "2400 MT/s",},
	mem_mts_2666 = { en = "2666 MT/s",},
	mem_mts_3000 = { en = "3000 MT/s",},
	mem_mts_3200 = { en = "3200 MT/s",},
	mem_mts_3600 = { en = "3600 MT/s",},
	mem_mts_4000 = { en = "4000 MT/s",},
	mem_mts_4800 = { en = "4800 MT/s",},
	mem_mts_5200 = { en = "5200 MT/s",},
	mem_mts_5600 = { en = "5600 MT/s",},
	mem_mts_6000 = { en = "6000 MT/s",},
	mem_mts_6400 = { en = "6400 MT/s",},
	mem_mts_7200 = { en = "7200 MT/s",},
	mem_mts_8000 = { en = "8000 MT/s",},
	hw_profile = {
		en = "Hardware advice",
	},
	hw_profile_desc = {
		en = "Once per session, a minute or so into a mission, the mod looks at what it has measured -- how much memory survives every cleanup, how close that is to the limit, your frame time, cleanup speed on your PC, video memory pressure -- and tells you the one or two things that would actually help. 'Advise' only writes them to chat and the log. 'Apply' also changes what it safely can: the script memory limit when your launch options prove the game's memory area is bigger, the cleanup speed when it is a large share of your frame, the cleanup mode when your frame rate says a cheaper one would serve you better, and the VRAM line when video memory is the real bottleneck. Nothing here is guessed from a hardware name: it is measured on your PC, in your session.",
	},
	hw_profile_advise = {
		en = "Advise (chat and log only)",
	},
	hw_profile_apply = {
		en = "Advise and apply what is safe",
	},
	hw_profile_off = {
		en = "Off",
	},
	vram_gb = {
		en = "Video memory (GB)",
	},
	vram_gb_desc = {
		en = "Your graphics card's memory. This never changes anything about cleanup -- video memory is not the game's script memory, and no cleanup setting moves it by a byte. It is asked for one reason: on cards with little VRAM, stutter on busy maps is usually video memory rather than script memory, and the mod would rather tell you that than sell you cleanup settings that cannot help. 'Auto' reads the driver's own figure where the game exposes it, which is better than any number you can type here; pick a size only if the panel shows no VRAM reading.",
	},
	vram_gb_auto = { en = "Auto (read from the driver)",},
	vram_gb_2 =  { en = "2 GB",},
	vram_gb_3 =  { en = "3 GB",},
	vram_gb_4 =  { en = "4 GB",},
	vram_gb_6 =  { en = "6 GB",},
	vram_gb_8 =  { en = "8 GB",},
	vram_gb_10 = { en = "10 GB",},
	vram_gb_12 = { en = "12 GB",},
	vram_gb_16 = { en = "16 GB",},
	vram_gb_24 = { en = "24 GB or more",},
	periodic_minutes = {
		en = "Periodic cleanup (minutes)",
	},
	periodic_minutes_desc = {
		en = "Aggressive mode only: how often to clean memory on a timer. The timed cleanup is skipped when almost nothing has piled up since the last one. Changing the cleanup mode resets this to the mode's recommended value.",
	},
	threshold_mb = {
		en = "Cleanup trigger (MB)",
	},
	threshold_mb_desc = {
		en = "Cleans memory once it grows past this size. Used by Aggressive mode and as a safety backstop in Continuous mode. After such a cleanup the trigger re-arms only once memory grows noticeably again, so cleanups cannot fire back-to-back. Changing the cleanup mode resets this to the mode's recommended value.",
	},
	heap_ceiling_mb = {
		en = "Script memory limit (MB)",
	},
	heap_ceiling_mb_desc = {
		en = "The game reserves a fixed amount of script memory; running out of it crashes the game with an out-of-memory error no matter how much RAM you have. When memory gets close to this limit (92%%), the mod does one instant emergency cleanup - a brief freeze that is strictly better than the crash. Stock game reserve is about 1024 MB. If you use the Steam launch option --lua-heap-mb-size 2048, set this to 2048. Set to 0 to disable the emergency backstop.",
	},
	deep_clean = {
		en = "Deep clean on loading screens",
	},
	deep_clean_desc = {
		en = "On every loading screen, additionally releases game caches that a normal cleanup can never touch because the game itself keeps holding them: browsed premium-shop pages, the wallet cache, the raw inventory list, mastery/news/penance catalogues, group-finder tags, the previous mission's end-of-round report, the localization cache, and the pending telemetry queue - then runs a full instant cleanup while the loading screen hides the cost. This is memory that previously only a game restart could return. Safe by design: it releases only data the game reloads by itself on next use, and only between missions. It never touches textures, icons or anything owned by the renderer or by other mods.",
	},
	deep_clean_key = {
		en = "Deep clean key",
	},
	deep_clean_key_desc = {
		en = "Runs the deep clean right now: game caches (only when no menu is open) plus a full instant cleanup. Causes a brief freeze - best pressed between fights, in the Mourningstar, or during long Psykhanium sessions, which pile up memory faster than anything else in the game.",
	},
	engine_gc = {
		en = "Suppress engine freeze-cleanups",
	},
	engine_gc_desc = {
		en = "The game engine runs its own memory-cleanup controller with a built-in emergency: when script garbage piles up fast, the ENGINE freezes the game for a full cleanup - mid-fight, unpaced, invisible to any mod's smooth cleanup. This option raises the engine's emergency bar so those freezes stop happening, and the mod's own paced cleanup plus the memory-limit backstop take over that duty. Works in Continuous and Aggressive modes. If the game build lacks this control, the option quietly does nothing.",
	},
	uncap_menus = {
		en = "Uncap FPS in menus",
	},
	uncap_menus_desc = {
		en = "The game silently caps FPS at 60 whenever a full-screen menu is open (inventory, crafting, social menu, mission board - even mid-mission). This lifts that cap so menus run at your full frame rate. Note: the cap exists to reduce GPU load and heat in menus, so leaving it off is also a valid choice.",
	},
	fast_loading = {
		en = "Uncap FPS on loading screens",
	},
	fast_loading_desc = {
		en = "Loading screens run under the game's 60 FPS cap, and the game moves loaded assets along once per frame - so the cap also slows loading turnaround slightly. This lifts the cap during loading screens. Expect a small improvement on fast SSDs and none on slow drives; the GPU renders the loading screen faster for nothing in return, so this is off by default.",
	},
	mod_profiler = {
		en = "Mod memory profiler",
	},
	mod_profiler_desc = {
		en = "Finds which mod is allocating script memory: measures every mod's update step and shows the biggest allocator on the panel as 'top alloc' (also written to the log). This measures allocation rate, not leaks - a busy mod is not automatically a leaking one - but the classic leaker that grows tables every frame shows up within seconds. Costs a tiny fixed overhead per mod per frame while enabled. Works in Continuous and Aggressive modes.",
	},
	force_gc_key = {
		en = "Manual cleanup key (instant)",
	},
	force_gc_key_desc = {
		en = "Key to clean memory right now, all in one go. It frees memory instantly but causes a brief freeze, so it's best used between fights or on a loading screen.",
	},
	show_proc_mem = {
		en = "Show: game memory and VRAM",
	},
	show_proc_mem_desc = {
		en = "Extra panel line with the engine's own memory total for the whole game and, on Windows, video memory used against the driver's budget. This is the memory the script-memory number can never see: if FPS melts while script memory looks fine and VRAM sits near its budget (the line turns yellow at 90%%), the problem is graphics memory - lower texture/shadow settings; no script cleanup can help. Read-only, sampled every few seconds.",
	},
	fix_hud_leaks = {
		en = "Fix game HUD widget leaks",
	},
	fix_hud_leaks_desc = {
		en = "Fixes two small memory leaks in the game itself: the HUD's world markers (nameplates, interaction prompts, tags, chat bubbles) and the kill feed each create a uniquely-named widget per entry and never release the name registration, so memory grows slowly for the whole mission or hub session. The fix releases each widget's registration the moment the game removes the entry - using the game's own cleanup call that these two elements simply forgot to make. Safe to leave on; turn off only when hunting a HUD problem.",
	},
	menu_drain = {
		en = "Cleanup after heavy menus",
	},
	menu_drain_desc = {
		en = "When closing a menu left more than a few MB of fresh garbage behind (the mod options list and the inventory are the usual offenders), start a smooth paced cleanup right away instead of letting that garbage sit until the next scheduled cleanup. Uses the same time-capped, spike-aware cleanup as everything else. Works in Continuous and Aggressive modes.",
	},
	dmf_release = {
		en = "Experimental: release mod-menu leftovers",
	},
	dmf_release_desc = {
		en = "The mod framework's options menu keeps one full copy of its last widget build (every setting of every installed mod) referenced even after the menu closes - a few MB with many mods. This option releases those references right after the menu closes so the next cleanup can reclaim them. Uses name-based lookups only, touches nothing while the menu is open, and quietly does nothing if the framework changes. Experimental: works in Continuous and Aggressive modes.",
	},
	mute_telemetry = {
		en = "Mute game telemetry",
	},
	mute_telemetry_desc = {
		en = "Stops the game from collecting gameplay telemetry events (they are buffered in memory - up to 16000 entries - and serialized and sent every 5 minutes, which costs a small hiccup). Crash reporting is separate and stays untouched. Note: with this on, Fatshark does not receive performance telemetry from your client, which is data they use to improve the game - that is why it is off by default.",
	},
	diag_log = {
		en = "Write measurements to the game log",
	},
	diag_log_desc = {
		en = "Every ten seconds, writes one line to the game log with the frame rate, the 1%% low, how often the cleanup ran and for how many milliseconds per second, where memory sits, and the settings in force. Use it to answer 'is this actually costing me frames' with numbers instead of impressions: play the same mission twice, once as you have it and once with the cleanup mode set to Off, then compare the lines. The log is at Documents (or %%APPDATA%%) / Fatshark / Darktide / console_logs. Off by default -- it costs nothing to run but there is no reason to fill the log when you are not comparing anything.",
	},
	silent = {
		en = "Hide chat messages",
	},
	silent_desc = {
		en = "When on, the mod won't post cleanup messages in chat. The same info still goes to the mod's log file.",
	},
}


-- JPL-POLISH-MENU-OVERRIDES
localization["graphics_mode"] = { pl = 'Smart Graphics: pomiar / doradca / automat', en = 'Smart Graphics: monitor / advise / auto' }
localization["graphics_mode_desc"] = { pl = "W misjach tylko pomiar. AUTO zmienia jedna dozwolona opcje w spokojnym Hubie po dwoch porownywalnych misjach. Wymaga sprawdzonej kopii A/B; kolejne dwie misje oceniaja zmiane i ewentualne cofniecie. Bez zmian tekstur, rozdzielczosci, upscalingu i Frame Generation.", en = "Missions measure only. AUTO tests one allowlisted option in a quiet Hub after two comparable baseline missions, with a verified A/B backup. Two comparable trial missions decide acceptance or rollback. Textures, resolution, upscaling and Frame Generation are never changed." }
localization["graphics_mode_monitor"] = { pl = 'Tylko monitoruj', en = 'Monitor only' }
localization["graphics_mode_advise"] = { pl = 'Doradzaj (zalecane)', en = 'Advise (recommended)' }
localization["graphics_mode_auto"] = { pl = "AUTO: zmiany jakosci w Hubie z weryfikacja i cofnieciem", en = "AUTO: verified reversible quality changes in Hub" }
localization["graphics_low01_pct"] = { pl = 'Minimalny 0,1%% LOW względem docelowych FPS (procent)', en = 'Minimum 0.1%% LOW relative to target FPS (percent)' }
localization["graphics_low01_pct_desc"] = { pl = 'Wymagany próg 0,1%% LOW. Używany, gdy misja dostarczyła co najmniej 10000 klatek; poniżej tego progu wskaźnik jest oznaczony jako brak danych. Dla celu 60 FPS wartość 50%% odpowiada 30 FPS (minimalny próg); dalsza optymalizacja nadal szuka wyższych FPS.', en = 'Minimum 0.1%% LOW target, if at least 10,000 valid mission frames were collected. For a 60 FPS target, 50%% means the 30 FPS minimum; the optimizer still searches for higher performance.' }
localization["graphics_strategy"] = { pl = 'Strategia dopasowania: najwyzsza jakosc przy zachowaniu FPS', en = 'Graphics strategy (quality versus smoothness)' }
localization["graphics_strategy_desc"] = { pl = "Quality First pozwala podnosic i obnizac jakosc z histereza FPS. Top-down tylko obniza, Raise only tylko podnosi. Zmiany odbywaja sie w Hubie, po jednym ustawieniu. Brak porownywalnych danych lub sprawdzonej kopii blokuje zmiane.", en = "Quality First permits both directions with FPS hysteresis. Top-down only reduces quality; Raise only increases it. One setting per Hub trial. No comparable evidence or no verified backup means no automatic change." }
localization["graphics_strategy_quality_first"] = { pl = 'Quality First: najlepsza grafika przy plynnym FPS (zalecane)', en = 'Quality First: maximize image quality with smooth FPS (recommended)' }
localization["graphics_strategy_top_down"] = { pl = 'Od najlepszej grafiki w dol (ustaw High/Extreme w grze)', en = 'Top-down from current high graphics (set High/Extreme in game)' }
localization["graphics_strategy_raise_only"] = { pl = 'Tylko podnos jakosc (poprzednie zachowanie)', en = 'Raise only (previous behavior)' }
localization["graphics_auto_light"] = { pl = 'Auto: jakosc oswietlenia', en = 'Auto: light quality' }
localization["graphics_auto_light_desc"] = { pl = 'Natywne Extreme/High/Medium. NIGDY Low (wylaczalby dynamiczne cienie sloneczne).', en = 'Native Extreme/High/Medium. Never Low (it disables dynamic sun shadows).' }
localization["graphics_auto_gi"] = { pl = 'Auto: jakosc Global Illumination', en = 'Auto: global illumination quality' }
localization["graphics_auto_gi_desc"] = { pl = 'High/Low zmienia jakosc GI, nie wylacza oswietlenia globalnego ani ray tracing.', en = 'High/Low quality without turning off GI or ray tracing.' }
localization["graphics_auto_ssr"] = { pl = 'Auto: jakosc odbic ekranowych SSR', en = 'Auto: screen-space reflection quality' }
localization["graphics_auto_ssr_desc"] = { pl = 'Tylko jesli SSR jest juz wlaczone. Medium/High, nigdy Off; nie wlacza ani nie wylacza efektu.', en = 'Only if SSR is already enabled: Medium/High. Never Off.' }
localization["graphics_target_fps"] = { pl = 'Cel FPS (klatki silnika, bez FG)', en = 'Target FPS (game-engine frames, not FG)' }
localization["graphics_target_fps_desc"] = { pl = 'Minimalna wymagana srednia (AVG > 60 FPS domyslnie); 0,1%% LOW min. 30 FPS w dlugich misjach. Testy graficzne wykonuje tylko Meat Grinder.', en = 'Minimum average FPS requirement; 0.1%% LOW needs long missions. Controlled graphics tests run in Meat Grinder only.' }
localization["graphics_low_pct"] = { pl = 'Cel 1 procent LOW / cel FPS (procent)', en = '1 percent LOW target as percent of FPS goal' }
localization["graphics_low_pct_desc"] = { pl = 'Próg dla P99 frametime wyrażony w procentach docelowych FPS. Wartość 80 oznacza minimum 48 FPS przy celu 60.', en = 'P99 frame-time target, as percent of your FPS goal. 80 means at least 48 FPS for a 60 FPS goal.' }
localization["graphics_max_hitches"] = { pl = 'Maksymalna liczba przycięć na minutę', en = 'Maximum 50ms hitches per minute' }
localization["graphics_max_hitches_desc"] = { pl = 'Klatki >=50 ms na minute. Wyniki misji sa wyłącznie obserwacyjne; bez automatycznego przelaczania grafiki.', en = 'Frames >=50 ms per minute; mission measurements are observational and never trigger automatic graphics edits.' }
localization["graphics_auto_lod"] = { pl = 'Auto: dostosowuj szczegółowość obiektów LOD', en = 'Auto: adjust object detail LOD' }
localization["graphics_auto_lod_desc"] = { pl = 'Zmiany testowe tylko w Meat Grinder, z kopia do cofniecia. W misjach bez zmian.', en = 'Controlled trials only in Meat Grinder with rollback; no mission edits.' }
localization["graphics_auto_ao"] = { pl = 'Auto: dostosowuj jakość Ambient Occlusion', en = 'Auto: adjust Ambient Occlusion quality' }
localization["graphics_auto_ao_desc"] = { pl = 'Poziomy Low/Medium/High/Extreme; nigdy Off. Testowane w obie strony.', en = 'Uses Low/Medium/High/Extreme in both directions, never Off.' }
localization["graphics_auto_fog"] = { pl = 'Auto: dostosowuj jakość mgły wolumetrycznej', en = 'Auto: adjust volumetric fog quality' }
localization["graphics_auto_fog_desc"] = { pl = 'Bez automatycznego Low (wylacza promienie); chroni tez cienie wolumetryczne przy Extreme. Ocena pojedynczych zmian.', en = 'Never lowers to Low (disables light shafts), and also protects Extreme volumetric shadows.' }
localization["graphics_max_lod"] = { pl = 'Maksymalna szczegółowość obiektów LOD', en = 'Maximum object detail LOD' }
localization["graphics_max_lod_desc"] = { pl = 'Limit LOD dla zestawienia kandydatow, bez zmiany podczas misji.', en = 'LOD ceiling for candidate evaluation; no mission changes.' }
localization["graphics_private_notice"] = { pl = 'Nieaktywne: powiadomienia automatyczne wylaczone', en = 'Inactive: automatic notifications disabled' }
localization["graphics_private_notice_desc"] = { pl = 'Automatyczne komunikaty sa zawsze ciche. Raport reczny: /smartgraphics_report.', en = 'Automatic messages are always silent. Manual report: /smartgraphics_report.' }
localization["graphics_meatgrinder_mode"] = { pl = 'Benchmark Meat Grinder', en = 'Meat Grinder benchmark' }
localization["graphics_meatgrinder_mode_desc"] = { pl = 'Domyslnie OFF: zadnej blokady sterowania ani autokalibracji w Meat Grinder. AUTO: po wejsciu blokuje sterowanie w grze, odczekuje 10 s i mierzy wybrany przez Ciebie preset, a potem CUSTOM. Kolejnosc LOW/MEDIUM/HIGH dowolna. ESC/menu pauzuje, po powrocie ponawia tylko przerwane okno po 10 s. Pomiary misji i automatyczne raporty w Hubie dzialaja w obu trybach.', en = 'OFF by default: no automatic training benchmark or input lock. AUTO: on entry locks gameplay input, waits 10s, measures your chosen native preset then its CUSTOM. LOW/MEDIUM/HIGH order is free. Escape/menu pauses; after returning waits 10s and retries only the interrupted window. Mission telemetry and silent Hub reports stay enabled in BOTH modes.' }
localization["graphics_meatgrinder_off"] = { pl = 'OFF - brak automatycznych testow', en = 'OFF - no automatic benchmark' }
localization["graphics_meatgrinder_auto"] = { pl = 'AUTO - kalibracja z kamera i blokada sterowania', en = 'AUTO - guided calibration and input lock' }
localization["graphics_memory_cleanup"] = { pl = 'Czyszczenie pamieci Lua po przekroczeniu progu', en = 'Thresholded Lua memory cleanup' }
localization["graphics_memory_cleanup_desc"] = { pl = 'Domyslnie tylko w stabilnym Hubie, po misji i dwoch pomiarach powyzej progu. Wykonuje male kroki GC, nigdy pelne collect. Tryb krytyczny dodatkowo dopuszcza bardzo rzadki krok w misji i moze spowodowac przyciecie. Nie lacz z innymi automatycznymi kontrolerami GC.', en = 'Default: only after a mission in a settled Hub with two samples above threshold. Incremental steps only, NEVER full GC. Critical mode optionally performs very rare micro-steps in missions and may still cost a frame. Do not use concurrently with other GC controllers.' }
localization["graphics_memory_cleanup_off"] = { pl = 'OFF - tylko pomiary pamieci', en = 'OFF - memory diagnostics only' }
localization["graphics_memory_cleanup_hub"] = { pl = 'AUTO - tylko stabilny Hub (zalecane)', en = 'AUTO - settled Hub only (recommended)' }
localization["graphics_memory_cleanup_critical"] = { pl = 'AUTO + krytycznie w misji (eksperymentalne)', en = 'AUTO + mission critical (experimental)' }
localization["graphics_memory_sample_seconds"] = { pl = 'Pomiary pamieci co (sekundy)', en = 'Memory sampling interval (seconds)' }
localization["graphics_memory_sample_seconds_desc"] = { pl = 'Jeden lekki odczyt pamieci Lua i dostepnych licznikow VRAM/RAM co 15-30 s. Brak skanowania struktur i plikow podczas misji.', en = 'One lightweight Lua heap / available native VRAM and RAM scalar sample every 15-30s. No scanning or file I/O in missions.' }
localization["graphics_memory_hub_threshold_mb"] = { pl = 'Prog czyszczenia w Hubie (MiB Lua)', en = 'Hub cleanup threshold (MiB of Lua heap)' }
localization["graphics_memory_hub_threshold_mb_desc"] = { pl = 'Domyslnie 384 MiB. Czyszczenie dopiero po dwoch pomiarach w stabilnym Hubie po misji. Odstęp i histereza zabezpieczaja przed seria niepotrzebnych operacji.', en = 'Default 384 MiB. Cleanup only after two persistent high readings in settled Hub after mission; hysteresis and spacing bound work.' }
localization["graphics_memory_critical_mb"] = { pl = 'Prog krytyczny w misji (MiB Lua)', en = 'Mission critical threshold (MiB Lua heap)' }
localization["graphics_memory_critical_mb_desc"] = { pl = 'Domyslnie 768 MiB, dziala TYLKO gdy wybierzesz eksperymentalny tryb AUTO + krytycznie. Zaden prog nie gwarantuje unikniecia Out of memory; brak wymuszania pelnego GC.', en = 'Default 768 MiB; active ONLY in experimental AUTO + critical mode. No threshold guarantees avoidance of OOM and full GC is never forced.' }
localization["graphics_calibration_seconds"] = { pl = 'Meat Grinder: czas pojedynczego pomiaru (s)', en = 'Meat Grinder: duration per measurement (s)' }
localization["graphics_calibration_seconds_desc"] = { pl = 'Skan A1-B1-C1-...-C2-B2-A2 z obrotem kamery. Domyslnie 8 sekund (360 w lewo i 360 w prawo). Krotkie probki nie sluza do walidacji 0,1 procent LOW.', en = 'Symmetric option sweep with guided camera. Default 8 seconds (360 left then 360 right). Short samples do not validate 0.1 percent low.' }
localization["graphics_calibration_settle"] = { pl = 'Meat Grinder: stabilizacja po zmianie (s)', en = 'Meat Grinder: settling time after switching (s)' }
localization["graphics_calibration_settle_desc"] = { pl = 'Czas odczekania przed kazdym pomiarem. Domyslnie 2 sekundy. Tekstury wymagaja osobnego recznego restartu gry.', en = 'Wait before each sample. Default 2 seconds. Texture tiers require separate manual game restarts.' }
localization["graphics_calibration_pair_limit"] = { pl = 'Meat Grinder: maksymalna liczba par', en = 'Meat Grinder: max graphics trade-off pairs' }
localization["graphics_calibration_pair_limit_desc"] = { pl = 'Po pomiarach pojedynczych ustawien sprawdza do 5 par o przeciwnych kierunkach zmian (0 = bez par). Wydajnosc par jest zawsze mierzona.', en = 'After single-level sweeps, measures up to 5 opposite-direction trade-off pairs (0 = no pairs). Pair costs require actual measurements.' }
localization["graphics_calibration_refine_min_fps"] = { pl = 'Meat Grinder: prog doprecyzowania suwaka (FPS)', en = 'Meat Grinder: slider refinement threshold (FPS)' }
localization["graphics_calibration_refine_min_fps_desc"] = { pl = 'Dodatkowe punkty miedzy 0/25/50/75/100 procent, gdy sasiadujace wyniki roznia sie przynajmniej o podana liczbe FPS. Domyslnie 2.', en = 'Additional levels between 0/25/50/75/100 pct when adjacent measured results differ by this many FPS. Default 2.' }
localization["graphics_report_key"] = { pl = 'Klawisz do lokalnego raportu FPS / 0.1%% LOW', en = 'Key for local FPS / 0.1%% LOW report' }
localization["graphics_report_key_desc"] = { pl = 'Wypisuje pomiary FPS / LOW i rekomendacje lokalnie. Alternatywnie /smartgraphics_report.', en = 'Prints FPS, lows and recommendations locally. Also accessible as /smartgraphics_report.' }

local _jpl_pl = {
	["anchor"] = "Róg ekranu",
	["anchor_bottom_left"] = "Lewy dolny",
	["anchor_bottom_right"] = "Prawy dolny",
	["anchor_desc"] = "Róg ekranu, do którego przypięty jest panel. Działa z każdą rozdzielczością i proporcjami obrazu (1080p, 1440p, 4K, 16:10, ultrawide).",
	["anchor_top_left"] = "Lewy górny",
	["anchor_top_right"] = "Prawy górny",
	["auto_reset"] = "Automatycznie resetuj diagnostykę",
	["auto_reset_desc"] = "Co pewien czas zeruje śledzone wartości (szczyt pamięci, przyrost na misję, liczbę przycięć i 1%% low), aby opisywały ostatnią rozgrywkę zamiast całej sesji. Domyślnie wyłączone. W każdej chwili możesz użyć klawisza resetu diagnostyki.",
	["auto_reset_minutes"] = "Automatyczny reset co (minuty)",
	["auto_reset_minutes_desc"] = "Jak często zerować śledzone wartości, gdy automatyczny reset jest włączony.",
	["deep_clean"] = "Głębokie czyszczenie na ekranach ładowania",
	["deep_clean_desc"] = "Na ekranach ładowania zwalnia dodatkowo bezpieczne cache gry, których zwykłe GC nie może odzyskać, a następnie wykonuje pełne natychmiastowe czyszczenie. Działa wyłącznie między misjami i nie dotyka tekstur, ikon, renderera ani danych innych modów.",
	["deep_clean_key"] = "Klawisz głębokiego czyszczenia",
	["deep_clean_key_desc"] = "Natychmiast wykonuje głębokie czyszczenie cache gry oraz pełne GC. Powoduje krótkie zatrzymanie - najlepiej używać między walkami, na Mourningstar lub podczas długich sesji w Psykhanium.",
	["diag_log"] = "Zapisuj pomiary do logu gry",
	["diag_log_desc"] = "Co 10 sekund zapisuje do logu FPS, 1%% low, koszt i częstotliwość czyszczenia, użycie pamięci oraz aktywne ustawienia. Przydatne do porównania tej samej misji z czyszczeniem włączonym i wyłączonym. Log: Documents (lub %%APPDATA%%) / Fatshark / Darktide / console_logs. Domyślnie wyłączone.",
	["dmf_release"] = "Eksperymentalne: zwalniaj pozostałości menu modów",
	["dmf_release_desc"] = "Po zamknięciu Opcji modów zwalnia zachowane przez DMF odwołania do ostatniego zestawu widgetów, aby kolejne czyszczenie mogło odzyskać pamięć. Niczego nie zmienia, gdy menu jest otwarte. Działa w trybach Continuous i Aggressive.",
	["engine_gc"] = "Ogranicz awaryjne pełne GC silnika",
	["engine_gc_desc"] = "Podnosi próg awaryjnego pełnego czyszczenia wykonywanego przez silnik, które potrafi zatrzymać grę w trakcie walki. Zamiast tego pracuje płynne czyszczenie moda i bezpiecznik limitu pamięci. Działa w Continuous i Aggressive; jeśli dana wersja gry nie udostępnia tej kontroli, opcja nic nie robi.",
	["fast_loading"] = "Zdejmij limit FPS na ekranach ładowania",
	["fast_loading_desc"] = "Usuwa limit 60 FPS podczas ładowania. Na szybkich SSD może nieznacznie skrócić ładowanie, ale zwiększa obciążenie GPU; dlatego domyślnie wyłączone.",
	["fix_hud_leaks"] = "Napraw wycieki widgetów HUD gry",
	["fix_hud_leaks_desc"] = "Naprawia dwa niewielkie wycieki pamięci w HUD-zie gry: znaczniki świata i kill feed. Zwolnienie następuje przez własną funkcję czyszczącą gry, gdy wpis znika. Bezpieczne do pozostawienia włączonego; wyłącz tylko podczas diagnozowania problemu z HUD.",
	["force_gc_key"] = "Klawisz ręcznego czyszczenia (natychmiast)",
	["force_gc_key_desc"] = "Natychmiast czyści pamięć jednorazowo. Zwalnia ją od razu, ale powoduje krótkie zatrzymanie, dlatego najlepiej używać między walkami lub na ekranie ładowania.",
	["gc_budget_us"] = "Szybkość płynnego czyszczenia",
	["gc_budget_us_desc"] = "Ile czasu jednej klatki płynne czyszczenie może wykorzystać, w mikrosekundach. Wyżej = szybsze odzyskiwanie pamięci, ale większy koszt klatki; niżej = płynniej, lecz wolniej. Przy skokach czasu klatki praca jest automatycznie pomijana. Zmiana trybu czyszczenia przywraca zalecaną wartość.",
	["gc_mode"] = "Tryb czyszczenia pamięci",
	["gc_mode_auto"] = "Auto / Universal (zalecany)",
	["gc_mode_aggressive"] = "Agresywny",
	["gc_mode_balanced"] = "Zrównoważony",
	["gc_mode_desc"] = "Auto / Universal zaczyna pasywnie, mierzy maks. 5 min hubu i 5 min prawdziwej misji, a później uruchamia czyszczenie tylko przy realnej presji pamięci. Pozostałe tryby wymuszają ręczny profil. Wybiera sposób czyszczenia pamięci Lua. Wyłączone = tylko pomiary. Przy zmianie mapy = jedno czyszczenie na początku misji. Zrównoważony = czyszczenie podczas gry i na misję. Continuous = małe porcje pracy w każdej klatce. Aggressive = większe porcje, dodatkowe czyszczenia czasowe/progowe, deep clean podczas ładowania i awaryjne czyszczenie przy limicie. Wybór trybu ustawia zalecane wartości suwaków poniżej.",
	["gc_mode_map_only"] = "Przy zmianie mapy",
	["gc_mode_off"] = "Wyłączone (tylko pomiary)",
	["gc_mode_pacer"] = "Continuous (najpłynniejszy)",
	["gc_pause"] = "Zaawansowane: odstęp między czyszczeniami",
	["gc_pause_desc"] = "Odstęp między automatycznymi czyszczeniami silnika. Niżej = częściej i mniejsza pamięć; wyżej = pamięć może bardziej rosnąć. W Continuous/Aggressive zalecana jest wysoka wartość, aby niekierowane GC silnika nie przeszkadzało płynnemu czyszczeniu moda. Zmiana trybu przywraca zalecaną wartość.",
	["gc_stepmul"] = "Zaawansowane: intensywność czyszczenia",
	["gc_stepmul_desc"] = "Ile pracy wykonuje każda jednostka czyszczenia. Wyżej = sprawniejsze nadążanie za przyrostem pamięci i mniejszy narzut na porcję. Zmiana trybu przywraca wartość zalecaną.",
	["heap_ceiling_mb"] = "Limit pamięci skryptów (MB)",
	["heap_ceiling_mb_desc"] = "Gra rezerwuje stały obszar pamięci Lua; jego wyczerpanie kończy się błędem out-of-memory niezależnie od ilości RAM. Przy ok. 92%% limitu mod wykonuje awaryjne pełne czyszczenie. Standardowo jest to ok. 1024 MB. Jeśli używasz --lua-heap-mb-size 2048, ustaw 2048. 0 wyłącza ten bezpiecznik.",
	["hitch_ms"] = "Próg przycięcia (ms)",
	["hitch_ms_desc"] = "Klatka wolniejsza od tej wartości liczy się jako przycięcie. 50 ms odpowiada mniej więcej zauważalnemu hitchowi; niższa wartość wykrywa także mniejsze skoki.",
	["hw_profile"] = "Doradca sprzętowy",
	["hw_profile_advise"] = "Doradzaj (tylko czat i log)",
	["hw_profile_apply"] = "Doradzaj i stosuj bezpieczne zmiany",
	["hw_profile_desc"] = "Raz na sesję mod analizuje realne pomiary: pamięć po czyszczeniu, odległość od limitu, czas klatki, szybkość GC i presję VRAM. Tryb „Doradzaj” tylko raportuje w czacie/logu. „Doradzaj i stosuj” może również bezpiecznie dopasować limit pamięci, szybkość/tryb czyszczenia i ustawienie VRAM na podstawie pomiarów, a nie nazwy sprzętu.",
	["hw_profile_off"] = "Wyłączone",
	["mem_mts"] = "Szybkość RAM (najbliższa Twojej)",
	["mem_mts_desc"] = "Używane tylko wtedy, gdy typ RAM nie jest ustawiony na Auto. Wybierz wartość MT/s najbliższą pamięci (np. DDR4-3200 = 3200 MT/s). Dokładność nie jest krytyczna; Auto mierzy realną szybkość czyszczenia.",
	["mem_type"] = "Typ RAM",
	["mem_type_auto"] = "Auto (zmierz na tym komputerze)",
	["mem_type_ddr3"] = "DDR3",
	["mem_type_ddr4"] = "DDR4",
	["mem_type_ddr5"] = "DDR5",
	["mem_type_desc"] = "Określa maksymalny rozmiar pojedynczej porcji pracy GC. Ten sam rozmiar może kosztować znacznie więcej czasu na wolniejszym RAM-ie. Auto jest zalecane - mierzy rzeczywistą szybkość czyszczenia i dobiera wielkość porcji. Nie zmienia całkowitego budżetu czasu na klatkę, tylko granulację pracy.",
	["menu_drain"] = "Czyść pamięć po ciężkich menu",
	["menu_drain_desc"] = "Po zamknięciu menu, które zostawiło kilka MB świeżych śmieci (najczęściej Opcje modów lub ekwipunek), od razu uruchamia płynne czyszczenie zamiast czekać na harmonogram. Działa w Continuous i Aggressive.",
	["mod_description"] = "Panel wydajności (FPS, 1%% low, czas klatki, pamięć Lua i jej przyrost) z opcjonalnym automatycznym czyszczeniem. Pomaga odróżnić narastający problem pamięci skryptów od ograniczenia GPU. Pokazywana pamięć nie jest VRAM-em; VRAM obserwuj zewnętrznym overlayem, np. MSI Afterburner / RTSS.",
	["mod_name"] = "SmartGraphics",
	["mod_profiler"] = "Profiler pamięci modów",
	["mod_profiler_desc"] = "Mierzy krok update każdego moda i wskazuje największego alokatora pamięci jako „top alloc” (także w logu). To tempo alokacji, nie dowód wycieku, ale mod stale powiększający tabele szybko się ujawni. Ma mały stały narzut. Działa w Continuous i Aggressive.",
	["mute_telemetry"] = "Wyłącz telemetrię rozgrywki",
	["mute_telemetry_desc"] = "Zatrzymuje zbieranie zdarzeń telemetrii rozgrywki, które są buforowane i okresowo wysyłane. Raportowanie crashy pozostaje bez zmian. Po włączeniu Fatshark nie otrzymuje telemetrii wydajności z Twojego klienta, dlatego opcja jest domyślnie wyłączona.",
	["opacity_bg"] = "Krycie tła (%%)",
	["opacity_bg_desc"] = "Krycie ciemnego tła panelu. 100 = pełne czarne tło, 0 = brak tła. Zmniejsz, jeśli panel zasłania za dużo; zwiększ, jeśli tekst jest słabo czytelny.",
	["opacity_text"] = "Krycie tekstu (%%)",
	["opacity_text_desc"] = "Krycie tekstu. 100 = pełne; niższa wartość zwiększa przezroczystość. Dla czytelności najlepiej pozostawić wysoko.",
	["overlay_scale"] = "Skala panelu (%%)",
	["overlay_scale_desc"] = "Rozmiar całego panelu w procentach. 100 = domyślnie. Działa dodatkowo do automatycznego skalowania rozdzielczości; panel rośnie lub maleje od wybranego rogu.",
	["periodic_minutes"] = "Okresowe czyszczenie (minuty)",
	["periodic_minutes_desc"] = "Tylko tryb Aggressive: jak często wykonywać czyszczenie czasowe. Jest pomijane, gdy od poprzedniego czyszczenia prawie nic nie przybyło. Zmiana trybu przywraca wartość zalecaną.",
	["pos_x"] = "Margines poziomy",
	["pos_x_desc"] = "Odstęp w pikselach od lewej/prawej krawędzi wybranego rogu. Skaluje się automatycznie z rozdzielczością.",
	["pos_y"] = "Margines pionowy",
	["pos_y_desc"] = "Odstęp w pikselach od górnej/dolnej krawędzi wybranego rogu. Skaluje się automatycznie z rozdzielczością.",
	["reset_stats_key"] = "Klawisz resetu diagnostyki",
	["reset_stats_key_desc"] = "Zeruje bieżące pomiary: szczyt pamięci, przyrost na misję, liczbę przycięć, 1%% low i tempo wzrostu. Przydatne po czyszczeniu lub gdy chcesz obserwować tylko dalszą część sesji.",
	["restart_advice_mb"] = "Próg sugestii restartu (MB)",
	["restart_advice_mb_desc"] = "Gdy poziom bazowy pamięci wzrośnie od początku sesji o tę wartość i pamięć jest faktycznie wysoka, mod jednorazowo informuje o tym na czacie, a potem po każdym kolejnym takim przyroście. 0 = nigdy nie sugeruj restartu.",
	["show_fps"] = "Pokaż: FPS",
	["show_fps_desc"] = "Pokazuje bieżący i średni FPS - podstawową informację o płynności.",
	["show_frame_ms"] = "Pokaż: czas klatki",
	["show_frame_ms_desc"] = "Pokazuje czas renderowania każdej klatki, pomocny do dokładniejszej oceny płynności.",
	["show_gc_mode"] = "Pokaż: tryb czyszczenia",
	["show_gc_mode_desc"] = "Pokazuje aktualnie aktywny tryb czyszczenia pamięci.",
	["show_heap"] = "Pokaż: użycie pamięci",
	["show_heap_desc"] = "Pokazuje użycie pamięci skryptów Lua i jej trend. Stały wzrost często tłumaczy pogarszanie FPS w długiej sesji. To nie VRAM. Panel pokazuje rzeczywisty rozmiar i tempo zmian, nie procent limitu.",
	["show_hitch"] = "Pokaż: liczba przycięć",
	["show_hitch_desc"] = "Pokazuje liczbę zauważalnych przycięć w misji. Jeśli w tej samej klatce pracowało GC moda, pojawia się „(N gc)”. Przycięcia pełnoekranowych menu w Continuous/Aggressive są liczone osobno jako „(N menu)” i nie psują 1%% low. Klatki dłuższe niż pół sekundy są celowo ignorowane.",
	["show_low"] = "Pokaż: 1%% low",
	["show_low_desc"] = "Pokazuje 1%% low - FPS w najgorszych momentach. Duża różnica względem średniego FPS oznacza odczuwalne przycięcia.",
	["show_mission"] = "Pokaż: szczyt i przyrost na misję",
	["show_mission_desc"] = "Pokazuje najwyższe zużycie pamięci w sesji, poziom bazowy po pełnym czyszczeniu oraz przyrost podczas bieżącej misji. Rosnący poziom bazowy misja po misji jest ważniejszym sygnałem wycieku niż chwilowy wysoki szczyt. W Continuous/Aggressive przyrost z pełnoekranowych menu jest odfiltrowany automatycznie.",
	["show_overlay"] = "Pokaż panel",
	["show_overlay_desc"] = "Główny przełącznik panelu ekranowego. Wyłączenie ukrywa cały panel. Poniżej można przypisać klawisz do szybkiego przełączania w czasie gry.",
	["show_proc_mem"] = "Pokaż: pamięć gry i VRAM",
	["show_proc_mem_desc"] = "Dodatkowa linia z całkowitą pamięcią raportowaną przez silnik i - na Windows - użyciem VRAM względem budżetu sterownika. Gdy pamięć Lua jest stabilna, a VRAM zbliża się do budżetu (żółty od 90%%), problemem jest pamięć grafiki i GC skryptów nie pomoże. Tylko odczyt.",
	["show_session"] = "Pokaż: dryf poziomu bazowego (sesja)",
	["show_session_desc"] = "Pokazuje, o ile od początku sesji wzrósł poziom pamięci pozostający po czyszczeniu oraz po ilu zmianach poziomu. Stały wzrost oznacza pamięć, której GC nie odzyskuje i którą ostatecznie resetuje restart gry. Wymaga aktywnego trybu czyszczenia; reset diagnostyki nie zeruje tej wartości.",
	["silent"] = "Ukryj wiadomości na czacie",
	["silent_desc"] = "Po włączeniu mod nie publikuje komunikatów o czyszczeniu na czacie. Te same informacje nadal trafiają do logu moda.",
	["smooth_collect"] = "Płynne czyszczenie (bez zatrzymania)",
	["smooth_collect_desc"] = "Rozkłada czyszczenie na wiele klatek, aby gra pozostała płynna (zalecane). Po wyłączeniu czyszczenie wykonuje się jednorazowo i może krótko zatrzymać grę. Automatyczne czyszczenie w środku misji zawsze używa trybu płynnego.",
	["threshold_mb"] = "Próg uruchomienia czyszczenia (MB)",
	["threshold_mb_desc"] = "Po przekroczeniu tego użycia pamięci uruchamiane jest czyszczenie. Używane w Aggressive i jako bezpiecznik w Continuous. Po czyszczeniu próg uzbraja się ponownie dopiero po zauważalnym wzroście, aby uniknąć serii czyszczeń. Zmiana trybu przywraca wartość zalecaną.",
	["toggle_overlay_key"] = "Klawisz pokaż/ukryj panel",
	["toggle_overlay_key_desc"] = "Klawisz do szybkiego pokazania lub ukrycia całego panelu podczas gry.",
	["uncap_menus"] = "Zdejmij limit FPS w menu",
	["uncap_menus_desc"] = "Gra ogranicza FPS do 60 w pełnoekranowych menu (ekwipunek, crafting, społeczność, tablica misji). Opcja usuwa ten limit. Limit zmniejsza obciążenie i temperaturę GPU, więc pozostawienie go jest również rozsądnym wyborem.",
	["vram_gb"] = "Pamięć wideo (GB)",
	["vram_gb_desc"] = "Ilość VRAM karty graficznej. Nie wpływa na czyszczenie pamięci Lua. Służy wyłącznie do lepszej diagnostyki przycięć związanych z VRAM. Auto korzysta z wartości sterownika, jeśli gra ją udostępnia; ręczny rozmiar ustawiaj tylko wtedy, gdy panel nie potrafi odczytać VRAM.",
}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end
return localization
