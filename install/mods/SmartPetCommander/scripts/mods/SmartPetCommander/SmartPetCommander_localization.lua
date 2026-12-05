local localization = {
	mod_name = {
		en = "SmartPetCommander",
	},
	mod_description = {
		en = "Companion assistant for the Skitarii servo-skull and the Arbites cyber-mastiff: auto-attack orders with threat priorities, daemonhost protection, ability charge gate, manual order guard (skull cooldown / psyker shields), heal order aim-snap with per-class revive priorities and green outline on downed allies.",
	},
    trusted_pet_priority91={en="Pet protection: owner > trusted players > team",pl="Ochrona peta: ja > zaufani > drużyna"},
    trusted_pet_priority91_desc={en="ON: urgent threats to the owner win, then verified rescue threats toward trusted teammates, then other teammates. Preserves LOS/range, anti-burster, daemonhost and pet-specific native checks. Medicae prefers trusted downed humans if it can actually revive them.",
        pl="ON: najpierw pilne zagrożenie dla Ciebie, potem ratowanie zaufanych graczy, nastepnie reszta druzyny. Zachowane limity zasiegu, widocznosc i bezpieczenstwo. Medicae preferuje zaufanych powalonych, jesli moze ich uratowac."},
    rescue_downed_enabled = {
        en = "Priority 2: defend knocked-down teammates",
        pl = "Priorytet 2: ochrona powalonych sojusznikow",
    },
    rescue_downed_enabled_desc = {
        en = "Both pets: after a teammate is knocked down, target an enemy actually aiming at or attacking them ONLY when the enemy is close enough and unobstructed from owner and pet. Never guess from sound or enemy proximity alone. Hounds already holding an ally always remain priority 1.",
        pl = "Oba towarzysze: cel musi faktycznie atakowac lub celowac w powalonego, byc blisko i widoczny dla gracza oraz towarzysza. Hound trzymajacy sojusznika zawsze ma priorytet 1.",
    },
    skull_rescue_enabled = {
        en = "Skull: rescue grabbed teammates (priority 1 Hound)",
        pl = "Czaszka: ratuj schwytanych (Hound priorytet 1)",
    },
    skull_rescue_enabled_desc = {
        en = "The servo-skull can prioritize an enemy Hound actually pouncing a teammate, then visible nearby attackers of a knocked-down teammate, then other confirmed disablers. An unobstructed native skull shot is required; it never fires blindly through walls.",
        pl = "Czaszka priorytetowo ostrzeliwuje Hounda trzymajacego sojusznika, potem widocznych napastnikow powalonego, nastepnie innych oprawcow. Wymagana rzeczywista linia strzalu.",
    },
    skull_downed_rescue_distance = {
        en = "Skull: maximum protect-downed distance (m)",
        pl = "Czaszka: maksymalny dystans ochrony powalonego (m)",
    },
    skull_downed_rescue_distance_desc = {
        en = "Priority 2 only. Maximum range from both player and skull to a proven attacker of a knocked-down ally. Default 25 m; checks line of sight and active attack intent. Priority 1 Hound rescue retains its normal attack range.",
        pl = "Dotyczy tylko priorytetu 2. Maksymalna odleglosc od gracza i czaszki do napastnika powalonego. Domyslnie 25 m.",
    },
    dog_downed_rescue_distance = {
        en = "Mastiff: maximum protect-downed distance (m)",
        pl = "Mastiff: maksymalny dystans ochrony powalonego (m)",
    },
    dog_downed_rescue_distance_desc = {
        en = "Priority 2 only. To avoid long detours, target attackers of a knocked-down teammate within this distance of BOTH you and the dog (default 18 m), only with clear view and a reachable navmesh. An attached Hound remains priority 1 and uses the longer dog rescue range.",
        pl = "Dotyczy tylko priorytetu 2. Cel musi byc w odleglosci do 18 m od gracza i psa, miec czysta linie widzenia i dostepna droge. Hound trzymajacy sojusznika ma priorytet 1.",
    },
	group_auto = {
		en = "Auto-attack - common (both companions)",
	},
	group_auto_desc = {
		en = "Controls that apply to whichever companion you play: the master toggle and its hotkey, the one-press attack order key (its guards live in the Manual orders group), the aim-switch override, the unalerted filter, teammate Poxburster protection, training areas and debug. Each companion's own reach, view cone, timing and full threat priority table live in its tab below - the servo-skull and the mastiff no longer share a single priority table.",
	},
	group_skull = {
		en = "Skull / Servo-Skull (Skitarii)",
	},
	group_skull_desc = {
		en = "Everything specific to the Skitarii servo-skull: its engagement envelope (distance, view cone, timing), the shot-line guards, and its OWN threat priority table - tune it freely, the mastiff tab has its own and they never touch. The charge gate, heal order and revive priorities are servo-skull features too and keep their own groups below.",
	},
	auto_enabled = {
		en = "Enable auto-attack",
	},
	auto_enabled_desc = {
		en = "Master toggle: the mod periodically orders your companion - the servo-skull or the cyber-mastiff - onto the highest-priority enemy (same as double-tagging it yourself). Each companion can additionally be switched off individually in its own tab.",
	},
	order_key = {
		en = "Attack order key (order at the crosshair)",
	},
	order_key_desc = {
		en = "One press orders your companion - servo-skull or mastiff - at the enemy under your crosshair. No double-tag needed, works with auto-attack on or off, and pauses auto-attack briefly like any manual order. All manual-order guards apply (Daemonhost, close Poxburster, and the busy/shield/smoke ones if enabled - they live in the Manual orders group). Pressing it TWICE quickly with no enemy under the crosshair releases the mastiff's manual target lock. Built in so this mod does not need Skitarii UI Fix's order key: theirs is Skitarii-only, this one also drives the mastiff. Runs cleanly alongside it too - if Skitarii UI Fix is enabled and its order key is bound to the SAME key, this mod yields the skull order to it (no double press) and keeps handling only the mastiff.",
	},
	skull_auto_enabled = {
		en = "Auto-attack applies to the servo-skull",
	},
	skull_auto_enabled_desc = {
		en = "Per-companion switch under the master toggle: turn this OFF and the mod never auto-orders the servo-skull while everything for the Arbites mastiff keeps working. Manual double-tags are unaffected. Useful when you play both classes and only want one of the companions automated.",
	},
	skull_auto_hack_enabled = {
		en = "Auto-hack Data Interrogators - 360° / loaded range",
	},
	skull_auto_hack_enabled_desc = {
		en = "When playing Skitarii, scans the game's decoder-device system directly and sends the Servo-Skull through Darktide's native companion-hack tag as soon as a placed, unfinished Data Interrogator is available. No camera turn, view cone, raycast or artificial distance cap: practical reach is every currently loaded/replicated decoder. Hacking costs 0 grenade/Blitz charges. Medicae and Purgator are separate spawned Servo-Skulls, so auto-hacking reserves only the base hack/shoot skull and does not block either of them; they may run in parallel.",
	},
	base_skill_full_auto = {
		en = "FULL AUTO base empowerment - no blitz key",
	},
	base_skill_full_auto_desc = {
		en = "With the normal Servo-Skull Blitz, automatically activates its temporary combat empowerment when the skull is already fighting a special, elite or boss and the ability is ready. It never spends the skill on ordinary trash, never competes with Medicae/Purgator, and does nothing if Artificer's permanent empowerment is detected. Real player input always wins.",
	},
    flame_emergency58 = {
        en = "Purgator: emergency defensive cast when Voltaic is not ready",
        pl = "Purgator: awaryjna obrona, gdy Voltaic nie jest gotowy",
    },
    flame_emergency58_desc = {
        en = "Default ON; independent of ordinary full-auto. A verified critical melee crisis can place rotating Purgator on native-validated, visible ground near the player if Voltaic is absent/unavailable. Preserves manual input, SmartDefense, dormants, bursters, native placement and shared charge reserve (last charge only in severe crisis).",
        pl = "Domyslnie WL., niezaleznie od zwyklego pelnego auto. Przy potwierdzonym kryzysie wrecz kieruje obracajacy Purgator na sprawdzone w grze widoczne podloze blisko gracza, jezeli Voltaic nie jest dostepny. Reczne sterowanie, SmartDefense, ochrona Daemonhost/Poxburster i rezerwa czaszki zostaja. Ostatni ladunek tylko przy skrajnym zagrozeniu.",
    },
	flame_full_auto = {
		en = "FULL AUTO Purgator flame - no blitz key",
	},
	flame_full_auto_desc = {
		en = "Default ON. Smart Purgator selects worthwhile crowds using live charges, priority threats, remaining enemy HP and verified AoE coverage. Saves one skull charge for ally rescue in routine combat; only verified lethal pressure may spend it. Native ground, Voltaic priority and manual player controls stay authoritative.",
		pl = "Domyslnie WL. Inteligentny Purgator analizuje liczbe i rodzaj wrogow, ich HP, zapas ladunkow oraz realne pokrycie plomieniem. W zwyklej walce zachowuje jeden ladunek na ratunek. Tylko potwierdzony kryzys moze zuzyc ostatni. Reczne sterowanie, Voltaic i natywna walidacja maja priorytet.",
	},
	auto_f_enabled = {
		en = "Smart Auto-F - Voltaic Expander / Emitter",
	},
	auto_f_enabled_desc = {
		en = "Voltaic control with a permanent one-full-charge manual reserve. Offensive AoE uses live crowd/elite pressure, not a ranged buff alone; ranged in hand is allowed. Native F spends up to three, so routine use needs four full charges. Verified committed Hound/Trapper rescue or genuine failing defenses may spend the reserve. Existing dodge, companion, Daemonhost and Poxburster safety remains.",
		pl = "Voltaic z rezerwa jednego pelnego ladunku dla gracza. Ofensywa wymaga wartosciowego AoE; ranged w reku nie blokuje F, ale sam buff nie wystarcza. Natywne zuzycie do trzech oznacza minimum cztery pelne ladunki dla zwyklego auto-F. Potwierdzony ratunek Hound/Trapper lub zalamanie obrony moze zuzyc rezerwe.",
	},
	auto_doctrine_enabled = {
		en = "Auto-Doctrines - Advanced Combat Doctrines (new F)",
	},
	auto_doctrine_enabled_desc = {
		en = "V4.4.19: automatically starts cryptic_precision_stance only for a visible elite/special/boss under the reticle or a clear ranged-pressure window. It never toggles an already-active stance, never races Purgator/Medicae, dodge/slide or an immediate hard-disabler defense, and requires usable secondary ammo.",
	},
	auto_doctrine_highlight = {
		en = "Auto-Doctrines: yellow trigger outline",
		pl = "Auto-Doctrines: żółte podświetlenie celu auto-F",
	},
	auto_doctrine_highlight_desc = {
		en = "Highlights in yellow (RGB 255/255/0) the enemy or visible enemy group that caused an automatic Advanced Combat Doctrines F. It applies only to automatic F and is cleared when the auto-owned stance ends.",
		pl = "Podświetla na żółto (RGB 255/255/0) przeciwnika albo widoczną grupę przeciwników, którzy spowodowali automatyczne uruchomienie Advanced Combat Doctrines (F). Dotyczy tylko auto-F; podświetlenie znika po zakończeniu automatycznie uruchomionej postawy.",
	},
	auto_toggle_key = {
		en = "Auto-attack toggle key",
	},
	auto_toggle_key_desc = {
		en = "Toggle auto-attack mid-mission to take full manual control of the companion.",
	},
	auto_interval = {
		en = "Re-order interval (sec)",
	},
	auto_interval_desc = {
		en = "How often the mod re-issues the order to the CURRENT target (keeps it focused and refreshes the fire-rate buff). This does NOT switch targets - see 'Target hold time' below. Example: 1.2 = re-order the same enemy every 1.2s.",
	},
	switch_interval = {
		en = "Target hold time (sec)",
	},
	switch_interval_desc = {
		en = "Minimum seconds to stay on the current target before switching to a higher-priority one. The skull always switches instantly when the current target dies or leaves range. Set high to commit hard to a target; 0 = switch to the best target as soon as one appears.",
	},
	auto_max_distance = {
		en = "Max target distance (m)",
	},
	auto_max_distance_desc = {
		en = "Targets beyond this distance are ignored (snipers and bombers are exempt). Skull damage falls off heavily past 15 m.",
	},
	auto_cone_angle = {
		en = "Seen Once first-sighting cone (degrees)",
	},
	auto_cone_angle_desc = {
		en = "V3.9.6 uses this cone only for the FIRST sighting. A new Servo-Skull target must genuinely appear on your screen, have clear geometry LOS, and be inside this cone before it enters Seen Once memory. 360 = the whole visible screen. After that first sighting the skull may select/keep the enemy from memory even when your camera looks elsewhere or the enemy moves behind cover; ordinary orders do not turn you or stow your weapon.",
	},
	aim_switch_enabled = {
		en = "Switch to the enemy you aim at",
	},
	aim_switch_enabled_desc = {
		en = "While auto-attack is on, whatever enemy your crosshair is on (the exact unit the tag key would pick) instantly becomes your companion's target - no double-tag needed, and the mastiff obeys it just like the skull. This is a pure manual-style override: it IGNORES the priority table, the view cone, the max distance limit and the force field / smoke / wall checks AND the Poxburster forbidden radius. Point at it and it gets marked. While you keep aiming at it the companion holds it; look away and normal priority logic (with all its checks) resumes. Skull-only note: with the Improved Tagging talent, the charge gate can still pause this - use panic mode to override that.",
	},
	ignore_unaggroed = {
		en = "Ignore unalerted enemies",
	},
	ignore_unaggroed_desc = {
		en = "Don't auto-acquire enemies that haven't noticed anyone yet (they have no combat target) - the companion won't drag sleeping patrols and ambient mobs into a fight early. The current target is never dropped because of this, and aiming at an enemy directly (option above) overrides the filter - deliberate aim counts as intent. Rescue targets ignore this filter too.",
	},
	auto_block_shield = {
		en = "Auto: don't order through force fields",
	},
	auto_block_shield_desc = {
		en = "OFF by default: the game has FIXED the servo-skull refusing to shoot through allied force fields, so this guard is no longer needed (existing profiles are switched off once automatically). Kept available in case a future patch breaks the fix again - when ON, targets are skipped whenever a psyker shield/dome is involved in any way: the line crosses it, the target stands inside one, or the skull is inside one.",
	},
	auto_block_smoke = {
		en = "Auto: don't order through smoke",
	},
	auto_block_smoke_desc = {
		en = "OFF by default: the game has FIXED the servo-skull not shooting through smoke, so this guard is no longer needed (existing profiles are switched off once automatically). Kept available in case a future patch breaks the fix again - when ON, targets are skipped when a veteran smoke cloud sits on the skull-to-target line or the skull stands in one. Pox gas and other clouds never blocked shots and are not affected by this.",
	},
	auto_in_training = {
		en = "Attack in training areas (Psykhanium)",
	},
	auto_in_training_desc = {
		en = "Off by default. The Meat Grinder / Psykhanium shooting range (tg_shooting_range) is flagged non-aggressive by the game and keeps companions passive there. When ON, the mod still sends orders - they may work, but the game may ignore them. Real missions are unaffected either way.",
	},
	debug_enabled = {
		en = "Debug messages",
	},
	debug_enabled_desc = {
		en = "Print chosen targets, block reasons and tag confirmation to chat. ORDER CONFIRMED = the order's tag actually appeared in the game's tag list (_all_tags); ORDER NOT CONFIRMED = the game rejected/ignored the order call.",
	},
	group_dog_desc = {
		en = "Controls automatic Cyber-Mastiff commands, target distance and leash behavior.",
		pl = "Ustawienia automatycznych komend dla cybermastifa, zasięgu celów i pilnowania dystansu od gracza.",
	},
	group_hound = {
		en = "Hound / Cyber-Mastiff (Adeptus Arbites)",
	},
	group_hound_desc = {
		en = "Everything specific to the Arbites cyber-mastiff: its engagement envelope, the close-combat mode key, its OWN full threat priority table (completely independent of the servo-skull's tab - no more re-tuning when you switch classes), teammate rescue, the sight/reach gates, the bleed hand-off and auto-Detonation. The dog takes orders through exactly the same double-tag as the skull, but it is a melee pouncer, not a gun: enemies it can PIN to the ground (all human-sized shooters and specials) it shreds, while hounds, mutants and ogryn-sized elites it can only kick once, leap away from and re-approach - which is why those default to 0 here. Force field / smoke checks never apply to it (it runs around walls), it cannot revive anyone, and the charge gate does not apply - Arbites orders are free.",
	},
	dog_auto_enabled = {
		en = "Auto-attack applies to the mastiff",
	},
	dog_auto_enabled_desc = {
		en = "Per-companion switch under the master toggle: turn this OFF and the mod never auto-orders the mastiff - including the teammate-rescue logic - the dog is fully yours and the game's. Manual double-tags are unaffected, and auto-Detonation has its own switch below. Everything for the Skitarii servo-skull keeps working.",
	},
	dog_max_distance = {
		en = "Max target distance (m)",
	},
	dog_max_distance_desc = {
		en = "The Arbites mastiff runs to whatever it is pointed at, so it needs its own reach setting: a dog sent across the room leaves you alone and arrives late. The game itself puts no distance cap on an ordered target, so the slider goes up to 100 m if you want a hunter rather than a bodyguard - but the default 25 m is what keeps it next to you. Three things may reach beyond this leash, each with its own slider below: snipers, bombers, and rescues of a held teammate.",
	},
	dog_cone_angle = {
		en = "View cone for new targets (degrees)",
	},
	dog_cone_angle_desc = {
		en = "Same idea as the servo-skull view cone, but wider by default (180) - the dog is a bodyguard and you usually want it to answer threats at your flanks, not only what you are staring at. 360 = look direction ignored. The current target is kept even if it leaves the cone.",
	},
	dog_interval = {
		en = "Re-order interval (sec)",
	},
	dog_interval_desc = {
		en = "How often the order on the CURRENT target is re-issued. Orders are free for the Arbites (no charge cost), so this is only about keeping the dog pinned on the target. Re-orders can be sparse for the dog: the game's order tag lives 25 s, so even the 15 s maximum refreshes it without a gap, and a NEW target is always ordered instantly regardless of this value. While the dog is already ON the target (pinning it or biting point-blank) re-orders are skipped - no marker/voice-line spam - with one quiet refresh before the 25 s tag would lapse, and they resume by themselves if its attention drifts. Range 4-15 s, default 4.",
	},
	dog_close_key = {
		en = "Close-combat mode key",
	},
	dog_close_key_desc = {
		en = "Toggle for tense fights: while active, the mastiff's max target distance AND the sniper/bomber hunt distances are all leashed to the close radius below, and the view cone opens to 360 degrees - the dog brawls around you instead of leaving on hunts. Teammate rescue keeps its full reach even in this mode (a carried ally is exactly the emergency it must not mute). Press again to switch back; the mode always starts OFF at the beginning of each mission.",
	},
	dog_close_distance = {
		en = "- close-combat radius (m)",
	},
	dog_close_distance_desc = {
		en = "The leash used while close-combat mode is active. Default 10 m keeps the dog inside the melee around you.",
	},
	dog_los_current = {
		en = "- drop the current target once unseen ~2.5 s",
	},
	dog_los_current_desc = {
		en = "The visibility rule above only filters NEW targets; this extends it to the CURRENT one: a target you have not seen for about 2.5 seconds (ran a floor below, two corners deep) is released, and the next order goes to something you can actually see. The grace period keeps ordinary peeking behind cover from flapping the target. Never drops: targets the dog is pinning, rescue targets, and hunt specials while their exemption above is on.",
	},
	dog_manual_lock = {
		en = "Manual order locks the target until it dies",
	},
	dog_manual_lock_desc = {
		en = "On by default. When YOU order the mastiff at an enemy - double-tag or the attack order key - that enemy stays the dog's target until it is dead. The priority table, the aim switch and the bleed hand-off all wait; previously the dog could be switched onto something 'better' while still running to your mark. A new manual order replaces the lock, and pressing the order key at empty space TWICE quickly releases it (a single missed press does nothing - combat presses miss all the time). Three exceptions end or pause it on their own: a teammate rescue borrows the dog (the lock resumes if the enemy is still alive), a target pinned by another player's mastiff is dropped (our orders there are dead on arrival), and the Daemonhost guard still applies. Poxbursters are never locked - their safety logic keeps the last word.",
	},
	dog_lock_notify = {
		en = "- chat message when the lock is released",
	},
	dog_lock_notify_desc = {
		en = "The local 'manual target lock released' line shown after a deliberate double-press at empty space. Turn OFF for a fully silent lock - releasing still works, it just says nothing.",
	},
	dog_bleed_release = {
		en = "Smart Doomed hand-off: leave targets already dying",
	},
	dog_bleed_release_desc = {
		en = "V3.9.3 uses the same lightweight Smart Doomed Target probe for both companions: current HP plus replicated damaging DoTs. Enough bleed at low HP, mixed/multiple fire-warp-toxin DoTs, or a known damaging DoT at very low HP can mark the victim as already dying. The mastiff then hands it off and moves to the next target; bosses/captains are never shortcut this way. No global enemy scan is added, and Improved Enemies / HP Bar settings are not read or changed. The sliders below remain the HP and bleed-certainty thresholds for the mastiff.",
	},
	dog_bleed_hp = {
		en = "- doomed hand-off below HP (%%)",
	},
	dog_bleed_hp_desc = {
		en = "The victim must be at or below this health percentage. Lower = more conservative (the dog leaves later).",
	},
	dog_bleed_stacks = {
		en = "- certain hand-off at bleed stacks",
	},
	dog_bleed_stacks_desc = {
		en = "Minimum bleed stacks on the victim. Higher = more conservative.",
	},
	dog_switch_interval = {
		en = "Target hold time (sec)",
	},
	dog_switch_interval_desc = {
		en = "Minimum seconds before switching to a higher-priority target. Longer than the skull's default on purpose: every switch throws away the distance the dog has already covered, so the dog cannot be set below 2.5 s (the skull can go to zero). It still switches instantly when the target dies or leaves range.",
	},
	dog_skip_game_excluded = {
		en = "Skip targets the game keeps it away from",
	},
	dog_skip_game_excluded_desc = {
		en = "The game's own mastiff target selection deliberately ignores a few breeds - Poxbursters, gunships and hazards. A whistle order bypasses that filter, so this option re-applies it. Leave it on unless you specifically want to pounce Poxbursters.",
	},
	dog_prio_trapper_close = {
		en = "Trapper in net range",
	},
	dog_prio_trapper_close_desc = {
		en = "The mastiff's signature kill: it pins a trapper, which both silences and shreds it - bite it down before the net flies. Beyond the net distance below, the far slider applies.",
	},
	dog_dist_trapper = {
		en = "- trapper net distance (m)",
	},
	dog_dist_trapper_desc = {
		en = "A trapper's net reaches ~14 m. Default 15 m keeps a small margin.",
	},
	dog_prio_trapper_far = {
		en = "Trapper beyond net range",
	},
	dog_prio_trapper_far_desc = {
		en = "Default 60 - deliberately higher than the skull's: hunting trappers down before they ever get in net range (door camping included) is what the mastiff does best. 0 = never chase far trappers.",
	},
	dog_prio_sniper = {
		en = "Sniper",
	},
	dog_prio_sniper_desc = {
		en = "The mastiff pins snipers and eats them before they even step out of their doorway. Within the normal leash always; the hunt distance below extends the reach.",
	},
	dog_prio_bomber = {
		en = "Bombers",
	},
	dog_prio_bomber_desc = {
		en = "Scab Bomber and Dreg Tox Bomber - pinnable, and the one party member who can reach them behind doors and in holes is the dog. The hunt distance below extends the reach and drops the view cone.",
	},
	dog_prio_flamer_close = {
		en = "Flamer in burn range",
	},
	dog_prio_flamer_close_desc = {
		en = "First target while it can actually burn you - the pin shuts the flame off instantly. Beyond the burn distance below it counts as an ordinary special.",
	},
	dog_dist_flamer = {
		en = "- flamer burn distance (m)",
	},
	dog_dist_flamer_desc = {
		en = "A flamer burns up to ~15 m. Default 15 m matches its reach.",
	},
	dog_prio_shotgunner_close = {
		en = "Shotgunner in effective range",
	},
	dog_prio_shotgunner_close_desc = {
		en = "The mastiff's bread and butter - it pins shotgunners and tears through a whole squad of them one by one. Beyond the range below they use the Gunner priority.",
	},
	dog_dist_shotgunner = {
		en = "- shotgunner range (m)",
	},
	dog_dist_shotgunner_desc = {
		en = "Shotgun hurts most within ~8-15 m.",
	},
	dog_prio_gunner = {
		en = "Gunners (Scab/Dreg)",
	},
	dog_prio_gunner_desc = {
		en = "Regular human-sized gunners - pinnable, prime dog food. The ogryn Reaper has its own slider below.",
	},
	dog_prio_plasma = {
		en = "Plasma Gunner",
	},
	dog_prio_plasma_desc = {
		en = "High burst, pinnable, worth silencing fast. One perched in a spot the dog cannot stand on is skipped by the navmesh check below.",
	},
	dog_prio_elite_close = {
		en = "Human-sized elite nearby",
	},
	dog_prio_elite_close_desc = {
		en = "Ragers, Maulers and the like within the distance below - the dog pins and shreds these. Ogryn-sized elites never use this slider; they have their own below.",
	},
	dog_dist_elite = {
		en = "- elite distance (m)",
	},
	dog_dist_elite_desc = {
		en = "Human-sized elites are prioritized only within this range.",
	},
	dog_prio_elite_far = {
		en = "Elite beyond that distance",
	},
	dog_prio_elite_far_desc = {
		en = "0 = don't send the dog after far elites.",
	},
	dog_prio_hound = {
		en = "Hound (kick-only)",
	},
	dog_prio_hound_desc = {
		en = "Default 0 = never: the mastiff cannot pin a hound - it kicks once, leaps away, waits 1.5 s and starts over, easily 40-60 seconds of theatre per hound while real threats shoot at you (an order at a hound mid-leap even whiffs outright). The exception is built in: a hound actually ON a teammate is a rescue target (below) and gets attacked regardless of this slider.",
	},
	dog_prio_mutant = {
		en = "Mutant (kick-only)",
	},
	dog_prio_mutant_desc = {
		en = "Default 0 = never: a mutant only gets kicked once per re-approach, which wastes the dog's time for scraps of damage. A mutant actually CARRYING a teammate is a rescue target and is attacked regardless of this slider - the kick's heavy stagger knocks the grab loose.",
	},
	dog_prio_reaper = {
		en = "Reaper - Ogryn gunner (kick-only)",
	},
	dog_prio_reaper_desc = {
		en = "Default 0 = never: the mastiff can only scratch an ogryn with repeated kick-and-re-approach passes - it will 'fight' one Reaper for minutes. If you value the stunlock (the kicks do keep interrupting its shooting), raise this consciously.",
	},
	dog_prio_elite_ogryn = {
		en = "Ogryn elites - Crusher / Bulwark (kick-only)",
	},
	dog_prio_elite_ogryn_desc = {
		en = "Ogryn-sized elites only. Default 0 = never: same story as the Reaper - kick, leap away, re-approach, repeat. Human-sized elites use the 'Human-sized elite' sliders above instead - those the dog pins and shreds.",
	},
	dog_prio_houndmaster = {
		en = "Houndmaster (zero damage)",
	},
	dog_prio_houndmaster_desc = {
		en = "Default 0 = never, and this one you should genuinely leave at 0: against the Houndmaster the pounce deals ZERO damage - the dog is simply shoved off, and the boss even gains 10 seconds of stagger immunity from it. A strictly wasted order.",
	},
	dog_prio_monster = {
		en = "Bosses / captains",
	},
	dog_prio_monster_desc = {
		en = "On a Plague Ogryn, Chaos Spawn or Beast of Nurgle the mastiff latches on for ~1.5 s of monster-grade bites - decent. Captains and the Twins it only kicks once and bounces off. The Houndmaster has its own slider above and never uses this one.",
	},
	dog_exec_enabled = {
		en = "Attack Execution Order marks",
	},
	dog_exec_enabled_desc = {
		en = "For the Arbites keystone Execution Order: enemies carrying its kill mark (the highlighted outline) get the priority below, ahead of the breed tables - including breeds the dog normally ignores. Killing a mark procs the whole keystone package, and the mastiff's pounce on a mark has its own bonus on top, so sending the dog at them is exactly what the keystone wants. Marks are also exempt from the line-of-sight gate (you can see the highlight anyway). Inert without the keystone. Teammate rescue and Daemonhost protection still outrank marks, and a marked Poxburster stays under the burster safety logic.",
	},
	dog_prio_exec = {
		en = "- Execution Order mark priority",
	},
	dog_prio_exec_desc = {
		en = "Priority for marked enemies. Default 90 - above gunners/elites, below a rescue (100). 0 = off.",
	},
	dog_burster_never = {
		en = "Never target Poxbursters",
	},
	dog_burster_never_desc = {
		en = "Hard off-switch for the dog's auto orders on Poxbursters. Note this whole row only matters with 'skip targets the game keeps it away from' turned OFF - that filter already excludes bursters. The kick itself deals zero damage (a safe knockback that cannot detonate them).",
	},
	dog_prio_burster_far = {
		en = "Poxburster beyond safe radius",
	},
	dog_prio_burster_far_desc = {
		en = "The dog's kick on a Poxburster is a zero-damage knockback - it punts the burster away without detonating it. Never inside the forbidden radius below, and 'Forbidden radius protects teammates too' (common group) applies as well.",
	},
	dog_dist_burster_forbidden = {
		en = "- forbidden radius (m)",
	},
	dog_dist_burster_forbidden_desc = {
		en = "The explosion radius is 6 m; default 10 m keeps a margin. Applies to you and (with the common-group option) to teammates.",
	},
	dog_prio_special_other = {
		en = "Other specials",
	},
	dog_prio_special_other_desc = {
		en = "Any special not covered above (e.g. a far flamer).",
	},
	dog_rescue_enabled = {
		en = "Rescue held teammates",
	},
	dog_rescue_enabled_desc = {
		en = "The moment ANY enemy is holding a teammate - a hound on top of them, a mutant carrying them, a trapper whose net landed, a Chaos Spawn or Beast eating them - that exact enemy becomes the dog's top-priority target (slider below), bypassing the view cone, the hold timer and even the pause after your manual order. Knock it off, kill it, back to eating rangers. This is precisely the one moment hounds and mutants ARE worth the mastiff's time, which is why their own sliders can stay at 0. The game only does this for YOU (the dog auto-saves its owner); this extends it to the whole team. Daemonhosts are never a rescue target - Daemonhost protection wins.",
	},
	dog_prio_rescue = {
		en = "- rescue priority",
	},
	dog_prio_rescue_desc = {
		en = "Priority given to an enemy currently holding a teammate. Default 100, and a rescue also wins any tie against equal-priority threats (a trapper at 100 next to the dog does not outrank it). Lower it below a category if you want that category - e.g. flamers in your face - to strictly win.",
	},
	dog_rescue_distance = {
		en = "- rescue distance (m)",
	},
	dog_rescue_distance_desc = {
		en = "A held teammate justifies a longer run than the normal leash: rescue targets are allowed up to this distance even beyond 'max target distance'. Mutants carry their victim away fast, so keep this generous.",
	},
	dog_dist_sniper = {
		en = "- sniper hunt distance (m)",
	},
	dog_dist_sniper_desc = {
		en = "Snipers are worth a run: the mastiff shreds them even before they step out of their doorway, and from a good position it can leap absurd distances. Snipers beyond 'max target distance' but within this many meters are still targeted (still inside the view cone). 0 = no extension, the normal leash applies.",
	},
	dog_dist_bomber = {
		en = "- bomber hunt distance (m)",
	},
	dog_dist_bomber_desc = {
		en = "Bombers are a target regardless of where they sit - behind doors, in that hole nobody can jump into - because their grenades arrive anywhere and the mastiff is the one party member who can go eat them. Bombers are targeted up to this distance and ignore the view cone entirely. 0 = no extension.",
	},
	dog_require_los = {
		en = "Only visible targets",
	},
	dog_require_los_desc = {
		en = "On by default. Ordinary enemies (gunners, shotgunners, elites...) are only auto-ordered when you can actually see them from your camera - no more sending the dog three corners deep after a shooter you physically cannot see yet. Whether the hunt specials (sniper/trapper/bomber) keep their exemption is the checkbox below; rescue targets are always exempt.",
	},
	dog_los_hunters = {
		en = "- hunt specials may skip line of sight",
	},
	dog_los_hunters_desc = {
		en = "On by default: snipers, trappers and bombers may be ordered without direct sight - behind doors, under/above your floor - and the dog going for a trapper the moment its door cracks open is the best thing it does. Turn OFF if the marks through walls and floors, or the dog camping a spawn door until something walks out, bother you (teammates can read it as suspicious): line of sight is then required for every breed. Teammate rescue stays exempt either way.",
	},
	dog_check_navmesh = {
		en = "Skip unreachable targets (off navmesh)",
	},
	dog_check_navmesh_desc = {
		en = "On by default. Before ordering, the target's position is checked against the navigation mesh with the exact probe the dog's own movement uses. The server never refuses an order at an unreachable target - the dog just runs to the nearest reachable point and parks there until the order expires (25 s), or even gets teleported back to you by the stuck-watchdog. This skips enemies perched in spots the dog genuinely cannot stand on (plasma gunner in a wall niche and similar).",
	},
	dog_hold_pin = {
		en = "Hold the pin, respect other mastiffs' pins",
	},
	dog_hold_pin_desc = {
		en = "On by default, two effects. First: while YOUR mastiff has an enemy pinned to the ground, the mod will not re-order it onto a merely higher-priority target (a pin holds until the victim dies - re-ordering releases it); only a teammate rescue - or the bleed hand-off below - may pull it off the pin. Second: enemies already pinned by ANOTHER player's mastiff are skipped - only one dog can pin a given enemy, so such an order would be wasted.",
	},
	dog_det_enabled = {
		en = "Auto-Detonation on bosses (needs the Detonation blitz)",
	},
	dog_det_enabled_desc = {
		en = "Off by default. With the Detonation blitz and an available charge, requests normal Blitz input after the dog remains close to its replicated target. Bosses and exact teammate-rescue targets may use the last charge; routine targets and opted-in captains preserve the reserve below. Sleeping Daemonhost protection, manual Blitz priority and a 3 s automatic-input cooldown remain active. A close target is not proof of a latch, native activation or server damage.",
	},
	dog_det_captains = {
		en = "- also detonate on captains / Twins",
	},
	dog_det_captains_desc = {
		en = "Off by default: the dog cannot latch onto captains - it only kicks and bounces off, so the on-target window is a fraction of a second and the charge often detonates beside the boss rather than on it. Against a shielded captain the blast is reduced by the void shield as well. Turn on if you want it to try anyway.",
	},
	dog_det_keep_charges = {
		en = "- keep blitz charges in reserve",
	},
	dog_det_keep_charges_desc = {
		en = "Reserve for ordinary targets and opted-in captains. Default 1. Confirmed boss targets and exact teammate-rescue targets may use the last available charge. Ordinary specials/elites also require full native charges and a worthwhile nearby cluster. 0 permits ordinary use without a reserve. Auto-Detonation remains off by default.",
	},
	dog_det_notify = {
		en = "- local message for a confirmed whistle order",
	},
	dog_det_notify_desc = {
		en = "Reports when the native whistle order finishes and its ability charge is confirmed.",
	},
	group_daemonhost = {
		en = "Daemonhost protection",
	},
	group_daemonhost_desc = {
		en = "A dedicated off-switch for Daemonhosts, separate from the boss/captain priority. It exists for the case where somebody else wakes or shoots the Daemonhost and your companion joins in - which makes the Daemonhost come for YOU. Covers all three paths an order can take: the priority table, the aim-switch override, and your own double-tap.",
	},
	dh_divert = {
		en = "Keep the companion busy near an awakened Daemonhost",
	},
	dh_divert_desc = {
		en = "On by default, and the actual fix for 'someone woke the Daemonhost and my skull started shooting it'. An ordered target pins the companion - the game's own target selection only gets a say while the companion has no order. So while a Daemonhost is inside the distance below, if nothing in your priority table qualifies, the mod orders the companion onto the nearest ordinary alerted enemy instead (ignoring the priority table, never a Daemonhost and never a Poxburster) purely to keep that window shut. If there is no other alerted enemy in range, nothing can be done - the game is then free to pick the Daemonhost by itself.",
	},
	dh_dist = {
		en = "- Daemonhost watch radius (m)",
	},
	dh_dist_desc = {
		en = "Distance from you at which a Daemonhost switches the protection on. The servo-skull's own target selection reaches about 20 m, so 25 m keeps a margin.",
	},
	dh_divert_interval = {
		en = "- keep-busy re-order interval (sec)",
	},
	dh_divert_interval_desc = {
		en = "Re-order interval used ONLY for these keep-busy orders, so the pin can be refreshed faster than your normal interval without spending charges on ordinary targets.",
	},
	dh_override_gate = {
		en = "- ignore the charge gate for keep-busy orders",
	},
	dh_override_gate_desc = {
		en = "Off by default. Only matters with the Improved Tagging talent, where orders cost combat ability charge: with the gate active the companion can fall silent exactly when you need it pinned away from the Daemonhost. Turning this on spends charge to hold the pin - same idea as the disabler override in the charge gate group.",
	},
	dh_full_stop = {
		en = "Stop auto-attack entirely near a Daemonhost",
	},
	dh_full_stop_desc = {
		en = "Off by default, and it OVERRIDES the keep-busy option above. While a Daemonhost is inside the watch radius, no automatic orders are sent at all. Read this carefully: a companion with no order is exactly the state in which the game's own target selection is free to pick the awakened Daemonhost, so as a Daemonhost guard this is usually WORSE than keeping it busy. It is here for the case you want a truly silent companion - for instance together with 'also react to sleeping Daemonhosts' while the team sneaks past. Your own manual orders still work.",
	},
	dh_notify = {
		en = "Chat message when the protection engages",
	},
	dh_notify_desc = {
		en = "Locally announces when Daemonhost protection turns on and off, so it is obvious why the companion started behaving differently.",
	},
	group_gate = {
		en = "Combat ability charge gate",
	},
	gate_enabled = {
		en = "Pause auto-attack on low charges",
	},
	gate_enabled_desc = {
		en = "Only matters with Improved Tagging / Noospheric Command (orders are free without it). Smart Capacitance protects the post-spend reserve; V3.9.3 also holds only the PAID same-target refresh when the shared Smart Doomed probe sees a low-HP target already being finished by convincing damaging DoTs. The skull keeps shooting and new targets are never suppressed.",
	},
	gate_charges = {
		en = "Keep charges",
	},
	gate_charges_desc = {
		en = "Whole-charge part of the reserve to keep. Auto-attack runs while (charges + recharge progress) >= (this + percent/100). Minimum possible reserve = 0 charges + 1%%. 4 and 5 are for extra-charge builds (Redline / Power Generation): the threshold is always clamped to your actual maximum, so picking more charges than your talents grant simply means 'keep a full bar' instead of switching auto-attack off forever.",
	},
	gate_charges_0 = { en = "0",},
	gate_charges_1 = { en = "1",},
	gate_charges_2 = { en = "2",},
	gate_charges_3 = { en = "3",},
	gate_charges_4 = { en = "4",},
	gate_charges_5 = { en = "5",},
	gate_percent = {
		en = "Extra charge fraction (%%)",
	},
	gate_percent_desc = {
		en = "Fractional part added on top of the charges above. Example: charges=1, 50%% means keep at least 1.5 charges. Minimum: charges=0, 1%%.",
	},
	gate_override_disablers = {
		en = "Ignore the gate for disablers in range",
	},
	gate_override_disablers_desc = {
		en = "Automatic panic for disablers: while a Trapper is within its net distance or a Hound within its leap distance (the distance sliders in the Servo-skull tab), the charge gate is bypassed and the skull keeps ordering even at 0 charges. Only the gate is bypassed - priorities and force field / smoke / wall checks still apply.",
	},
	group_panic = {
		en = "Panic mode",
	},
	panic_key = {
		en = "Panic mode key",
	},
	panic_key_desc = {
		en = "Press to trigger panic mode. While panic is active the skull attacks targets ignoring the charge gate entirely - it keeps ordering even at 0 charges and 0%%. Everything else (priorities, force field / smoke / wall checks) still applies. Pressing the key again always turns panic off.",
	},
	panic_hold = {
		en = "Panic until pressed again",
	},
	panic_hold_desc = {
		en = "When on, the panic key latches: one press turns panic on and it stays on until you press the key again. Takes priority over the timed toggle below. If both toggles are off, the key also works this way.",
	},
	panic_timed = {
		en = "Panic for a set time",
	},
	panic_timed_desc = {
		en = "When on (and 'until pressed again' is off), one press runs panic for the number of seconds below, then it turns off automatically. Pressing the key again during that time turns panic off early.",
	},
	panic_duration = {
		en = "Panic duration (sec)",
	},
	panic_duration_desc = {
		en = "How many seconds timed panic lasts (only used when 'Panic for a set time' is on).",
	},
	group_manual = {
		en = "Manual orders",
	},
	manual_pause_enabled = {
		en = "Manual order pauses auto-attack",
	},
	manual_pause_enabled_desc = {
		en = "Your own double-tag always wins: the mod stops ordering for a while after your last manual order.",
	},
	manual_pause_time = {
		en = "Pause after manual order (sec)",
	},
	manual_pause_time_desc = {
		en = "Auto-attack resumes this many seconds after your last manual order.",
	},
	manual_block_busy = {
		en = "Block manual order while skull is busy",
	},
	manual_block_busy_desc = {
		en = "Off by default. The skull's shot cooldown cycles every ~3s and an order placed during it is NOT wasted (the skull fires when ready), so blocking on cooldown is pointless. When ON, this only downgrades your order to a ping while the skull is truly busy (hacking / healing / flaming) and cannot shoot.",
	},
	manual_block_shield = {
		en = "Block manual order through force fields",
	},
	manual_block_shield_desc = {
		en = "OFF by default since the game fixed the skull shooting through allied force fields (existing profiles are switched off once automatically). When ON, your double-tag becomes a regular ping if a psyker shield/dome is involved in any way (the line crosses it, the target is inside one, or the skull is inside one).",
	},
	manual_block_smoke = {
		en = "Block manual order through smoke",
	},
	manual_block_smoke_desc = {
		en = "OFF by default since the game fixed the skull shooting through smoke (existing profiles are switched off once automatically). When ON, your double-tag becomes a regular ping if a veteran smoke cloud is on the skull-to-target line or the skull is inside one.",
	},
	manual_block_burster = {
		en = "Block manual order on close Poxbursters",
	},
	manual_block_burster_desc = {
		en = "Off by default. When ON, double-tagging a Poxburster that is inside the manual radius below becomes a regular ping instead of an attack order, so you cannot pop one in your own face by mistake. If 'Forbidden radius protects teammates too' (in the common Auto-attack group) is on, the guard also fires when any living ally - bots included - is inside that radius. Poxbursters outside the radius can be ordered normally. This is separate from the auto-attack forbidden radius: manual gets its own, wider setting because you often want to tag a burster far down the corridor while still being protected up close.",
	},
	dist_burster_manual = {
		en = "- manual Poxburster radius (m)",
	},
	dist_burster_manual_desc = {
		en = "Manual orders on Poxbursters closer than this (to you, or to any teammate when teammate protection is on) are downgraded to a ping. The explosion radius is 6 m; default 10 m keeps a margin. Range goes up to 50 m so you can forbid manual burster orders across most of the room. NOTE: this radius only governs your own double-tags. If you set it wider than the auto-attack forbidden radius, auto-attack can still pick up a burster in the gap between the two - raise the forbidden radius in your companion's own tab (Servo-skull or Cyber-Mastiff) to match, or use 'Never target Poxbursters' there.",
	},
	block_notify = {
		en = "Chat message on blocked order",
	},
	block_notify_desc = {
		en = "Locally shows why a manual order was downgraded (busy / shield / smoke / Poxburster).",
	},
	prio_hound_close = {
		en = "Hound in leap range",
	},
	prio_hound_close_desc = {
		en = "Priority for Chaos Hounds within their leap distance below. Beyond it the 'Hound beyond leap range' slider below applies.",
	},
	dist_hound = {
		en = "- hound leap distance (m)",
	},
	dist_hound_desc = {
		en = "A hound can leap from ~14+ m. Default 15 m keeps a small margin.",
	},
	prio_hound_far = {
		en = "Hound beyond leap range",
	},
	prio_hound_far_desc = {
		en = "Priority for hounds beyond the leap distance above. 0 = never target far hounds.",
	},
	prio_trapper_close = {
		en = "Trapper in net range",
	},
	prio_trapper_close_desc = {
		en = "Priority for Scab Trappers (Netgunners) within their net distance below. Beyond it the 'Trapper beyond net range' slider below applies.",
	},
	dist_trapper = {
		en = "- trapper net distance (m)",
	},
	dist_trapper_desc = {
		en = "A trapper's net reaches ~14 m. Default 15 m keeps a small margin.",
	},
	prio_trapper_far = {
		en = "Trapper beyond net range",
	},
	prio_trapper_far_desc = {
		en = "Priority for trappers beyond the net distance above. 0 = never target far trappers.",
	},
	prio_mutant = {
		en = "Mutant (any distance)",
	},
	prio_mutant_desc = {
		en = "Priority for Mutants at any distance within the max target distance. 0 = never target Mutants.",
	},
	prio_flamer_close = {
		en = "Flamer in burn range",
	},
	prio_flamer_close_desc = {
		en = "Priority for Scab/Dreg Flamers within their burn distance below. Beyond it they fall back to the 'Other specials' priority.",
	},
	dist_flamer = {
		en = "- flamer burn distance (m)",
	},
	dist_flamer_desc = {
		en = "A flamer burns up to ~15 m. Default 15 m matches its reach.",
	},
	prio_sniper = {
		en = "Sniper (any distance)",
	},
	prio_sniper_desc = {
		en = "Scab Sniper. Ignores the max distance limit. 0 = never target snipers.",
	},
	prio_bomber = {
		en = "Bombers (any distance)",
	},
	prio_bomber_desc = {
		en = "Scab Bomber and Dreg Tox Bomber. Ignore the max distance limit. 0 = never target bombers.",
	},
	prio_shotgunner_close = {
		en = "Shotgunner in effective range",
	},
	prio_shotgunner_close_desc = {
		en = "Beyond that range shotgunners use the Gunner priority.",
	},
	dist_shotgunner = {
		en = "- shotgunner range (m)",
	},
	dist_shotgunner_desc = {
		en = "Shotgun hurts most within ~8-15 m.",
	},
	prio_gunner = {
		en = "Gunners (Scab/Dreg)",
	},
	prio_gunner_desc = {
		en = "Regular Scab/Dreg Gunners only. Reaper and Plasma have their own sliders below.",
	},
	prio_reaper = {
		en = "Reaper (Ogryn gunner)",
	},
	prio_reaper_desc = {
		en = "Chaos Ogryn Reaper - heavy stubber ogryn.",
	},
	prio_plasma = {
		en = "Plasma Gunner",
	},
	prio_plasma_desc = {
		en = "Scab Plasma Gunner - high burst, worth killing fast.",
	},
	prio_elite_close = {
		en = "Any elite nearby",
	},
	prio_elite_close_desc = {
		en = "Elites (ragers, maulers, crushers...) within the distance below.",
	},
	dist_elite = {
		en = "- elite distance (m)",
	},
	dist_elite_desc = {
		en = "Elites are prioritized only within this range.",
	},
	prio_elite_far = {
		en = "Elite beyond that distance",
	},
	prio_elite_far_desc = {
		en = "0 = don't target far elites.",
	},
	burster_never = {
		en = "Never target Poxbursters",
	},
	burster_never_desc = {
		en = "Hard off-switch for auto-attack: the skull is never auto-ordered onto a Poxburster - at any distance, regardless of the priority slider below. Your own double-tags are not affected; guard those with 'Block manual order on close Poxbursters' in the Manual orders group.",
	},
	burster_team_radius = {
		en = "Forbidden radius protects teammates too",
	},
	burster_team_radius_desc = {
		en = "A Poxburster is never targeted while ANY living teammate - not just you, bots included - is inside the forbidden radius (each companion has its own radius slider in its tab). If your companion is already attacking a Poxburster and someone steps into the radius, the mod immediately switches it to the best other elite/special, skipping the force-field and smoke checks for that emergency switch so it happens as fast as possible. This also extends the manual Poxburster guard (Manual orders group) to your teammates.",
	},
	prio_burster_far = {
		en = "Poxburster beyond safe radius",
	},
	prio_burster_far_desc = {
		en = "Poxbursters are NEVER targeted inside the forbidden radius below (they explode near you).",
	},
	dist_burster_forbidden = {
		en = "- forbidden radius (m)",
	},
	dist_burster_forbidden_desc = {
		en = "Auto-attack only. Explosion radius is 6 m; default 10 m keeps a margin. Manual double-tags use their own radius in the Manual orders group - set both to the same value if you want one consistent no-go zone around bursters.",
	},
	prio_monster = {
		en = "Bosses / captains",
	},
	prio_monster_desc = {
		en = "Monstrosities and captains. Daemonhosts are NOT covered by this slider by default - they have their own group (Daemonhost protection) and are excluded from every automatic order. Only if you switch 'Never auto-order onto a Daemonhost' off does an awakened Daemonhost fall back to this priority; a sleeping one is never targeted either way.",
	},
	prio_special_other = {
		en = "Other specials",
	},
	prio_special_other_desc = {
		en = "Any special not covered above (e.g. far flamer).",
	},
	group_heal = {
		en = "Heal order (Medicae skull)",
	},
	heal_auto_launch = {
		en = "Auto-launch when aimed at an ally",
	},
	heal_auto_launch_desc = {
		en = "While you hold the blitz, the skull launches by itself as soon as it is fully raised and the aim has settled on a valid downed ally - no need to release the key at the right time. One launch per key press: to send another, release and hold again.",
	},
	heal_full_auto = {
		en = "FULL AUTO revive - no blitz key",
	},
	heal_full_auto_desc = {
		en = "Automatically helps a valid disabled ally only when no capable teammate is within 15 metres of that ally. The local player and bots count as helpers. This is 3D straight-line distance, not pathfinding or a promise that a helper will act. Rechecked before release; unknown helper state holds the order. The last shared skull charge is available for this rescue.",
		pl = "Automatyczny ratunek tylko bez zdolnego do pomocy sojusznika w promieniu 15 m od celu. Ty i boty tez liczycie sie jako pomocnicy. Odleglosc 3D w linii prostej, bez badania drogi. Kontrola ponawiana przed wyslaniem; nieznany stan wstrzymuje rozkaz. Ostatni wspolny ladunek jest dostepny na ten ratunek.",
	},
	heal_block_second = {
		en = "Don't send a second skull while the first is reviving",
	},
	heal_block_second_desc = {
		en = "While the servo-skull is busy reviving an ally, holding the blitz does nothing - aiming for a second heal order is refused until the first revive finishes. Prevents wasting the skull on a duplicate order.",
	},
	heal_outline_enabled = {
		en = "Bright green outline on downed allies",
	},
	heal_outline_enabled_desc = {
		en = "Highlights allies who need help (visible through walls). Active for any class the mod supports (Skitarii, Arbites) - the Arbites mastiff cannot revive, but knowing who is down is still useful. Allies the heal order is not allowed to reach (bots when bots are excluded, or a class set to priority 0) are NOT outlined, so the highlight never promises a revive the mod will refuse.",
	},
	group_revive_prio = {
		en = "Revive priorities (0 = never revive)",
	},
	group_revive_prio_desc = {
		en = "Who the Medicae skull's heal order picks when more than one ally is down. Highest class priority wins, distance only breaks ties - so it also lets you fine-tune inside a full player team, not just player-versus-bot. All sliders start at 50, which reproduces the old behaviour exactly (nearest valid ally). Skitarii only; the Arbites mastiff cannot revive.",
	},
	heal_ignore_bots = {
		en = "Never revive bots",
	},
	heal_ignore_bots_desc = {
		en = "Bots are excluded from heal-order targeting completely, so a real player always wins the skull. Independent of the priority sliders below - this switch wins even if the bot's class has a higher priority. Your own manual heal aim is unaffected: nothing stops you from aiming at a bot yourself.",
	},
	heal_bots_last = {
		en = "Revive bots only when no player is down",
	},
	heal_bots_last_desc = {
		en = "On by default. A bot is only picked when no living human ally in range needs help - the classic case of a player and a bot going down side by side, or both propped against the same pillar, where auto-targeting used to grab the bot. A bot can still be picked ahead of a player if that player cannot be locked on at all (behind a wall, out of reticle reach): after about 1.5 s the unreachable candidate is parked and the next one gets its turn, so the order never stalls.",
	},
	heal_prio_ogryn = {
		en = "Ogryn",
	},
	heal_prio_ogryn_desc = {
		en = "Revive priority for a downed Ogryn. Higher wins; equal priorities are decided by distance (nearest first). 0 = never revive this class with the skull. Leave every slider at 50 to keep the old behaviour - always the nearest valid ally.",
	},
	heal_prio_zealot = {
		en = "Zealot",
	},
	heal_prio_zealot_desc = {
		en = "Revive priority for a downed Zealot. Higher wins; ties go to the nearest. 0 = never.",
	},
	heal_prio_veteran = {
		en = "Veteran",
	},
	heal_prio_veteran_desc = {
		en = "Revive priority for a downed Veteran. Higher wins; ties go to the nearest. 0 = never.",
	},
	heal_prio_psyker = {
		en = "Psyker",
	},
	heal_prio_psyker_desc = {
		en = "Revive priority for a downed Psyker. Higher wins; ties go to the nearest. 0 = never.",
	},
	heal_prio_adamant = {
		en = "Arbites (Adamant)",
	},
	heal_prio_adamant_desc = {
		en = "Revive priority for a downed Adeptus Arbites. Higher wins; ties go to the nearest. 0 = never.",
	},
	heal_prio_cryptic = {
		en = "Skitarii (Cryptic)",
	},
	heal_prio_cryptic_desc = {
		en = "Revive priority for another downed Skitarii. Higher wins; ties go to the nearest. 0 = never.",
	},
	heal_prio_broker = {
		en = "Broker",
	},
	heal_prio_broker_desc = {
		en = "Revive priority for a downed Broker. Higher wins; ties go to the nearest. 0 = never.",
	},
	smartpet_auto_on = {
		en = "Companion auto-attack: ON",
	},
	smartpet_auto_off = {
		en = "Companion auto-attack: OFF",
	},
	smartpet_panic_on_hold = {
		en = "PANIC MODE: ON (until pressed again) - charge gate ignored",
	},
	smartpet_panic_on_timed = {
		en = "PANIC MODE: ON - charge gate ignored",
	},
	smartpet_panic_off = {
		en = "PANIC MODE: OFF",
	},
	smartpet_blocked_busy = {
		en = "Order -> ping (skull busy)",
	},
	smartpet_blocked_shield = {
		en = "Order -> ping (force field in the way)",
	},
	smartpet_blocked_smoke = {
		en = "Order -> ping (smoke in the way)",
	},
	smartpet_blocked_burster = {
		en = "Order -> ping (Poxburster too close)",
	},
	smartpet_blocked_daemonhost = {
		en = "Order -> ping (Daemonhost, protected)",
	},
	smartpet_dh_on = {
		en = "DAEMONHOST PROTECTION: ON",
	},
	smartpet_dh_off = {
		en = "DAEMONHOST PROTECTION: OFF",
	},
	smartpet_det_fired = {
		en = "MASTIFF: whistle order completed and ability charge confirmed",
	},
	smartpet_lock_cleared = {
		en = "MASTIFF: manual target lock released",
	},
	smartpet_close_na = {
		en = "Close-combat mode only applies to the Arbites cyber-mastiff",
	},
	smartpet_close_on = {
		en = "MASTIFF: close-combat mode ON (leashed to the close radius)",
	},
	smartpet_close_off = {
		en = "MASTIFF: close-combat mode OFF",
	},
}


-- JPL-V4.0.5-NEW-MENU-LOCALIZATION
local _jpl_v404_new = {
	["base_skill_on_special"] = { en = "Use base empowerment on Specials", pl = "Używaj podstawowego wzmocnienia na Specials" },
	["base_skill_on_special_desc"] = { en = "Allow full-auto base Servo-Skull empowerment when the current target is a Special.", pl = "Pozwala automatycznie użyć podstawowego wzmocnienia Servo-Skulla, gdy bieżącym celem jest Special." },
	["base_skill_on_elite"] = { en = "Use base empowerment on Elites", pl = "Używaj podstawowego wzmocnienia na Elites" },
	["base_skill_on_elite_desc"] = { en = "Allow full-auto base Servo-Skull empowerment when the current target is an Elite.", pl = "Pozwala automatycznie użyć podstawowego wzmocnienia Servo-Skulla, gdy bieżącym celem jest Elite." },
	["base_skill_on_boss"] = { en = "Use base empowerment on Bosses", pl = "Używaj podstawowego wzmocnienia na Bossach" },
	["base_skill_on_boss_desc"] = { en = "Allow full-auto base Servo-Skull empowerment when the current target is a boss/captain.", pl = "Pozwala automatycznie użyć podstawowego wzmocnienia Servo-Skulla, gdy bieżącym celem jest boss lub kapitan." },
	["flame_cluster_radius"] = { en = "Purgator cluster radius (m)", pl = "Purgator: promień grupy (m)" },
	["flame_cluster_radius_desc"] = { en = "Radius used to count enemies around a prospective Purgator ground target. Default 5 m preserves V4.0.3 behaviour.", pl = "Promień używany do zliczania przeciwników wokół potencjalnego celu naziemnego Purgatora. Domyślne 5 m zachowuje działanie V4.0.3." },
	["flame_safe_burster_radius"] = { en = "Purgator safe Poxburster radius (m)", pl = "Purgator: bezpieczny promień Poxburstera (m)" },
	["flame_safe_burster_radius_desc"] = { en = "Do not auto-cast Purgator when a Poxburster is inside this safety radius. Default 12 m.", pl = "Nie używaj automatycznie Purgatora, gdy Poxburster znajduje się w tym promieniu bezpieczeństwa. Domyślnie 12 m." },
	["flame_min_critical_cluster"] = { en = "Purgator: minimum critical threats", pl = "Purgator: min. krytycznych zagrożeń" },
	["flame_min_critical_cluster_desc"] = { en = "Minimum critical-threat count in the cluster before Purgator may auto-cast. Default 2.", pl = "Minimalna liczba krytycznych zagrożeń w grupie wymagana do automatycznego użycia Purgatora. Domyślnie 2." },
	["flame_min_elite_cluster"] = { en = "Purgator: minimum elites/specials", pl = "Purgator: min. Elites/Specials" },
	["flame_min_elite_cluster_desc"] = { en = "Minimum elite/special count in the cluster before Purgator may auto-cast. Default 2.", pl = "Minimalna liczba Elites/Specials w grupie wymagana do automatycznego użycia Purgatora. Domyślnie 2." },
	["flame_min_trash_cluster"] = { en = "Purgator: minimum regular enemies", pl = "Purgator: min. zwykłych przeciwników" },
	["flame_min_trash_cluster_desc"] = { en = "Minimum regular-enemy count in the cluster before Purgator may auto-cast. Default 4.", pl = "Minimalna liczba zwykłych przeciwników w grupie wymagana do automatycznego użycia Purgatora. Domyślnie 4." },
	["auto_f_disabler_rescue"] = { en = "Auto-F: rescue from disablers", pl = "Auto-F: ratunek przed Disablerami" },
	["auto_f_disabler_rescue_desc"] = { en = "Highest-priority Voltaic rescue for verified interruptible committed Hound/Trapper attacks. Unified Threat Engine uses the real AI action, target and predicted time-to-impact, and suppresses F if you are already safely dodging/sliding. Mutant charge is deliberately routed to Emergency Dodge because it is not treated as a verified reliable Voltaic interrupt target.", pl = "Najwyższy priorytet ratunkowy Voltaic dla potwierdzonych, możliwych do przerwania rozpoczętych ataków Hounda/Trappera. Unified Threat Engine używa prawdziwej akcji AI, celu i przewidywanego czasu do trafienia oraz nie marnuje F, gdy już skutecznie dodgujesz/ślizgasz się. Szarża Mutanta jest celowo kierowana do Awaryjnego Dodge, ponieważ nie traktujemy jej jako potwierdzonego, niezawodnego celu do przerwania Voltaic." },
	["auto_f_captain_void_shield_exploit"] = { en = "Auto-F: Captain void-shield exploit", pl = "Auto-F: exploit tarczy void-shield Captaina" },
	["auto_f_captain_void_shield_exploit_desc"] = { en = "KNOWN EXPLOIT, intentionally enabled while Fatshark bug #125508 still exists. V4.2.1 is not mission-gated: the 1.12.5 dump confirms armor_types.void_shield on ordinary Dreg/Scab Captains and both Karnak Twins, so all four are eligible in the first 2.5 s of real LOS, within 12 m, with Voltaic Emitter and 3 charges. Shared shield armor does not prove identical bug behaviour on every encounter. Re-check bug status, patch notes and a fresh dump on/after 2026-09-29 and on every later ZIP/code change; rebuild the void-shield allowlist and disable/remove this path if Fatshark fixes it.", pl = "ZNANY EXPLOIT, celowo włączony, dopóki istnieje błąd Fatshark #125508. V4.2.1 nie ogranicza go do mapy: dump 1.12.5 potwierdza armor_types.void_shield u zwykłych Dreg/Scab Captainów oraz obu Karnak Twins, więc wszystkie cztery breed'y są kandydatami w pierwszych 2,5 s rzeczywistego LOS, do 12 m, przy Voltaic Emitter i 3 ładunkach. Wspólny typ tarczy nie dowodzi identycznego działania buga w każdym encounterze. Po 29.09.2026 i przy każdej późniejszej zmianie kodu/ZIP sprawdzić status błędu, patch notes i świeży dump, przebudować allowlistę void-shield oraz wyłączyć/usunąć ścieżkę po naprawie przez Fatshark." },
	["auto_f_easy_shot_suppress"] = { en = "Auto-F: do not stun an easy shot", pl = "Auto-F: nie stunuj łatwego celu" },
	["auto_f_easy_shot_suppress_desc"] = { en = "If your ranged weapon is ready and the threat is lined up with clear LOS, Auto-F estimates whether the target can be killed before predicted impact. It suppresses F only when that timing is safely favourable.", pl = "Jeżeli broń dystansowa jest gotowa, a zagrożenie jest ustawione pod strzał i ma czysty LOS, Auto-F szacuje, czy zdążysz zabić cel przed przewidywanym trafieniem. F jest blokowane tylko wtedy, gdy zapas czasu jest bezpieczny." },
	["auto_f_reload_rescue"] = { en = "Auto-F: rescue during reload / empty magazine", pl = "Auto-F: ratunek podczas przeładowania / przy pustym magazynku" },
	["auto_f_reload_rescue_desc"] = { en = "Second-priority defensive path. A reload or empty magazine alone never spends F. It requires real close pressure and additionally lost defence, a dangerous enemy in the pack, or an overwhelming number already on top of you.", pl = "Drugi priorytet obronny. Samo przeładowanie lub pusty magazynek nigdy nie zużywa F. Wymagana jest realna presja z bliska, a dodatkowo utrata obrony, groźny przeciwnik w grupie albo przytłaczająca liczba wrogów tuż obok." },
	["auto_f_reload_pressure_radius"] = { en = "Reload rescue: pressure radius (m)", pl = "Ratunek podczas przeładowania: promień zagrożenia (m)" },
	["auto_f_reload_pressure_radius_desc"] = { en = "Only enemies inside this close radius count toward reload/empty-mag panic. Default 4.5 m.", pl = "Tylko przeciwnicy w tym promieniu są brani pod uwagę przy zagrożeniu podczas przeładowania lub z pustym magazynkiem. Domyślnie 4,5 m." },
	["auto_f_reload_enemy_count"] = { en = "Reload rescue: minimum close enemies", pl = "Ratunek podczas przeładowania: min. liczba pobliskich wrogów" },
	["auto_f_reload_enemy_count_desc"] = { en = "Minimum close-pressure count before reload/empty-mag rescue may fire. Ordinary trash below this threshold is left for normal gun/melee/Purgator handling. Default 4.", pl = "Minimalna liczba pobliskich przeciwników, przy której ratunek podczas przeładowania lub z pustym magazynkiem może użyć F. Mniejsze grupy zwykłych przeciwników pozostają do obsługi przez broń lub Purgator. Domyślnie 4." },
	["auto_f_reload_toughness_threshold"] = { en = "Reload rescue: Toughness threshold", pl = "Ratunek podczas przeładowania: próg odporności" },
	["auto_f_reload_toughness_threshold_desc"] = { en = "When close pressure is present during reload/empty-mag, Toughness at or below this fraction counts as damaged defence. 0.65 = 65%%. Recent Toughness/HP loss or a dangerous close enemy can also satisfy the defence-risk condition.", pl = "Jeżeli przy zagrożeniu z bliska podczas przeładowania lub z pustym magazynkiem odporność nie przekracza tego progu, obrona jest uznawana za osłabioną. 0,65 = 65%%. Wystarczy także niedawna utrata odporności/zdrowia lub niebezpieczny przeciwnik w pobliżu." },
	["auto_f_emitter_defence"] = { en = "Emitter: defensive ranged crisis", pl = "Emitter: obrona przed kryzysem dystansowym" },
	["auto_f_emitter_defence_desc"] = { en = "For Voltaic Emitter, ranged enemies count only when their replicated target is YOU. A normal ranged-control cast additionally requires at least 2 available charges, because the 30 m Weapon Malfunction only activates at 2+ charges. Emergency Hound/Trapper, reload-collapse or defence-collapse casts may still fire at 1 charge.", pl = "Dla Voltaic Emitter wrogowie dystansowi liczą się tylko wtedy, gdy ich celem jesteś TY. Zwykłe użycie kontroli dystansowej wymaga co najmniej 2 dostępnych ładunków, ponieważ Weapon Malfunction w promieniu 30 m aktywuje się dopiero przy 2+ ładunkach. Awaryjne użycie przeciw Hound/Trapper, podczas kryzysu przeładowania lub załamania obrony jest możliwe przy 1 ładunku." },
	["auto_f_offensive"] = { en = "Offensive Emitter: horde / mixed AoE / boss", pl = "Ofensywny Emitter: horda / mieszane AoE / boss" },
	["auto_f_offensive_desc"] = { en = "Live AoE forecast for dense hordes, mixed elites and actual crisis; keeps previous engaged boss/elite opportunities. Ranged and reload do not veto a valuable AoE. Routine F leaves one full charge (four charges minimum); genuine last resort may use the last. Forecast counts are not confirmed server hits.", pl = "Prognoza obszarowych obrażeń (AoE) dla gęstych hord, mieszanych elit i rzeczywistych zagrożeń; zachowano wcześniejsze okazje do ataku na bossa lub elitę. Broń dystansowa i przeładowanie nie blokują wartościowego AoE. Zwykłe użycie F pozostawia jeden pełny ładunek (wymagane co najmniej cztery); w ostateczności można użyć ostatniego. Liczby są prognozą, nie potwierdzeniem trafień." },
	["auto_f_keep_emergency_use"] = { en = "Auto-F: keep one emergency use", pl = "Auto-F: zachowaj jedno awaryjne użycie" },
	["auto_f_keep_emergency_use_desc"] = { en = "Additional dynamic reserve for ordinary ranged-control decisions. In 4.5.45 every routine automatic Voltaic ALWAYS preserves one full charge regardless of this setting. Existing stronger dynamic reserve with nearby disablers is retained. Only verified rescue or failing defenses may spend the final charge.", pl = "Dodatkowa dynamiczna rezerwa dla zwyklej kontroli strzelcow. W 4.5.45 kazde zwykle automatyczne Voltaic ZAWSZE zostawia jeden pelny ladunek niezaleznie od tej opcji. Zachowana wieksza rezerwa przy disablerach. Ostatni ladunek tylko na ratunek lub zalamanie obrony." },
	["threat_auto_dodge_fallback"] = { en = "Emergency left/right/back dodge", pl = "Awaryjny unik: lewo / prawo / tył" },
	["threat_auto_dodge_fallback_desc"] = { en = "Emergency evade for committed threats. Synthetic DODGE movement is limited to LEFT, RIGHT or BACK after navmesh/geometry checks. V4.2.3 can separately request a normal forward slide only when you are already holding forward, the path is clear. Real player steering wins, no second evade is injected during a live dodge/slide, and Darktide/server still validates all dodge/slide availability.", pl = "Awaryjny unik dla rozpoczętych zagrożeń. Syntetyczny DODGE nadal używa wyłącznie LEWO/PRAWO/TYŁ po sprawdzeniu navmeshu i geometrii. V4.2.3 może osobno poprosić o zwykły slide do przodu tylko wtedy, gdy już trzymasz ruch do przodu, droga jest wolna. Prawdziwy input gracza ma pierwszeństwo, automat nie dokłada kolejnego uniku podczas trwającego dodge/slide, a Darktide/serwer nadal sprawdza dostępność wszystkich uników." },
	["threat_auto_dodge_melee"] = { en = "Emergency dodge: committed melee", pl = "Awaryjny dodge: rozpoczęte melee" },
	["threat_auto_dodge_melee_desc"] = { en = "Use dodge much more often against committed melee aimed at you, including ordinary horde melee_attack once it is inside a tight predicted hit envelope. Elite/boss melee keeps the wider threat envelope. Melee re-use lock is shorter than the special-threat lock, but the game/server still owns dodge charges and diminishing returns.", pl = "Używa dodge znacznie częściej przeciw rozpoczętym atakom melee skierowanym w Ciebie, także zwykłemu melee_attack hordy, ale dopiero w ciasnym przewidywanym zasięgu trafienia. Elite/boss zachowują szerszy envelope zagrożenia. Blokada ponownego melee-dodge jest krótsza niż dla speciali, ale liczba dodge, diminishing returns i ważność uniku nadal należą do gry/serwera." },
	["threat_auto_slide_forward"] = { en = "Emergency forward slide while holding W", pl = "Awaryjny slide do przodu podczas W" },
	["threat_auto_slide_forward_desc"] = { en = "When an immediate melee/Sniper dodge is needed but you are already holding forward, request the normal sprint+crouch slide instead of doing nothing. It only fires on a clear forward path. No movement state, damage or evasion value is modified client-side; the server/game decides whether the slide is valid and applies the class-specific result.", pl = "Gdy potrzebny jest natychmiastowy unik przed melee/Snajperem, ale już trzymasz ruch do przodu, mod prosi o zwykły sprint+crouch slide zamiast nic nie robić. Działa tylko przy wolnej drodze do przodu. Mod nie zmienia po stronie klienta stanu ruchu, obrażeń ani wartości evasion; serwer/gra decyduje, czy slide jest prawidłowy i stosuje wynik właściwy dla klasy." },
	["threat_auto_dodge_tti"] = { en = "Emergency dodge: maximum time-to-impact (s)", pl = "Awaryjny dodge: maks. czas do trafienia (s)" },
	["threat_auto_dodge_tti_desc"] = { en = "Maximum predicted time-to-impact for emergency dodge. For Hound/Trapper/Mutant it remains a fallback when F cannot safely rescue; a committed nearby Poxburster may use the dodge path directly. Default 0.45 s.", pl = "Maksymalny przewidywany czas do trafienia dla awaryjnego uniku. Dla Hounda/Trappera/Mutanta pozostaje to fallback, gdy F nie może bezpiecznie uratować; rozpoczęty wybuch pobliskiego Poxburstera może uruchomić unik bezpośrednio. Domyślnie 0,45 s." },
	["threat_companion_switch_margin"] = { en = "Companions: target-switch hysteresis", pl = "Towarzysze: histereza zmiany celu" },
	["threat_companion_switch_margin_desc"] = { en = "A new automatic target must beat the current target by at least this many priority points before Mastiff/Skull switch. A dramatically more dangerous committed attack on you may preempt immediately. Prevents rapid retargeting and wasted companion resources. Default 18.", pl = "Nowy automatyczny cel musi przebić bieżący co najmniej o tyle punktów priorytetu, zanim Mastiff/Skull zmieni cel. Znacznie groźniejszy rozpoczęty atak na Ciebie może przerwać blokadę natychmiast. Ogranicza szybkie przeskakiwanie celów i marnowanie zasobów towarzysza. Domyślnie 18." },
	["dog_leash_enabled"] = { en = "Mastiff: stay close to owner (soft leash)", pl = "Mastiff: trzymaj się blisko właściciela (miękka smycz)" },
	["dog_leash_enabled_desc"] = { en = "Automatic Mastiff orders normally stay inside the leash radius. Teammate rescue and manual target lock bypass it; a nearby committed threat targeting you may break it when the dog can realistically help. Far Snipers are deliberately not an exception.", pl = "Automatyczne rozkazy Mastiffa normalnie pozostają w promieniu smyczy. Ratowanie sojusznika i ręczna blokada celu omijają ograniczenie; pobliskie rozpoczęte zagrożenie skierowane w Ciebie może ją przełamać, jeśli pies ma realną szansę pomóc. Odległy Sniper celowo nie jest wyjątkiem." },
	["dog_leash_distance"] = { en = "Mastiff: soft leash radius (m)", pl = "Mastiff: promień miękkiej smyczy (m)" },
	["dog_leash_distance_desc"] = { en = "Preferred maximum distance from YOU for automatic Mastiff targets. Default 14 m. This is separate from the old hard target-distance caps and is designed to stop the dog from running across the map for ordinary targets.", pl = "Preferowany maksymalny dystans automatycznego celu Mastiffa od CIEBIE. Domyślnie 14 m. To osobne ograniczenie od dotychczasowych twardych limitów celów i ma zapobiegać wybieganiu psa przez pół mapy za zwykłym celem." },
	["auto_f_emitter_ranged_distance"] = { en = "Emitter: ranged scan distance (m)", pl = "Emitter: dystans skanu strzelców (m)" },
	["auto_f_emitter_ranged_distance_desc"] = { en = "Distance used to count ranged threats for Voltaic Emitter. Default 30 m.", pl = "Dystans używany do zliczania zagrożeń dystansowych dla Voltaic Emitter. Domyślnie 30 m." },
	["auto_f_emitter_ranged_count"] = { en = "Emitter: ranged threat count", pl = "Emitter: liczba zagrożeń dystansowych" },
	["auto_f_emitter_ranged_count_desc"] = { en = "Ranged-threat threshold that can justify a normal Emitter cast. Default 4. The cast is still held below 2 charges because Weapon Malfunction requires 2+ charges.", pl = "Próg zagrożeń dystansowych, który może uzasadnić zwykłe użycie Emitter. Domyślnie 4. Cast jest nadal wstrzymany poniżej 2 ładunków, ponieważ Weapon Malfunction wymaga 2+ ładunków." },
	["flame_smart_mode"] = { en = "Purgator: smart fire mode", pl = "Purgator: inteligentny tryb ognia" },
	["flame_smart_mode_desc"] = { en = "Automatically selects the vanilla Purgator fire mode before an automatic cast: focused cone for a boss or compact priority pack, rotating circle for a horde-sized cluster. The switch is made through the normal Primary Action while aiming; your real Primary Action always wins. If replicated mode confirmation is unavailable, the cast fails open instead of being lost.", pl = "Przed automatycznym użyciem Purgatora wybiera jego zwykły tryb ognia: skupiony stożek na bossa lub zwartą grupę priorytetową, a obracający się krąg dla dużej hordy. Przełączenie odbywa się normalnym Primary Action podczas celowania; Twój prawdziwy input zawsze ma pierwszeństwo. Jeśli nie da się potwierdzić replikacji trybu, automat nie blokuje całego użycia skilla." },
	["threat_auto_dodge_sniper"] = { en = "Emergency dodge: Sniper shots", pl = "Awaryjny unik: strzały Snajpera" },
	["threat_auto_dodge_sniper_desc"] = { en = "Allow Emergency Dodge for a committed Sniper shoot aimed at you with clear line of sight. There is no distance cap. Side/back dodge keeps the geometry-safe rules. If you are already holding forward, the optional forward-slide setting may request a normal sprint+crouch slide on a safe path. No second evade is injected while a valid dodge/slide is already in progress.", pl = "Pozwala na awaryjny unik, gdy Snajper faktycznie wykonuje shoot w Ciebie i ma czystą linię strzału. Brak limitu dystansu. Dodge boczny/tylny zachowuje bezpieczne reguły geometrii. Jeśli już trzymasz ruch do przodu, opcjonalny slide może poprosić o zwykły sprint+crouch na bezpiecznej drodze. Automat nie dodaje kolejnego uniku, gdy prawidłowy dodge/slide już trwa." },
	["gate_charges_0"] = { en = "0", pl = "0" },
	["gate_charges_1"] = { en = "1", pl = "1" },
	["gate_charges_2"] = { en = "2", pl = "2" },
	["gate_charges_3"] = { en = "3", pl = "3" },
	["gate_charges_4"] = { en = "4", pl = "4" },
	["gate_charges_5"] = { en = "5", pl = "5" },
}
for _id, _entry in pairs(_jpl_v404_new) do
	localization[_id] = _entry
end

-- JPL-POLISH-MENU-OVERRIDES
local _jpl_pl = {
	["aim_switch_enabled"] = "Przełączaj na przeciwnika pod celownikiem",
	["aim_switch_enabled_desc"] = "Gdy auto-atak jest włączony, przeciwnik dokładnie pod celownikiem natychmiast staje się celem towarzysza. Ten ręczny override ignoruje priorytety, kąt, maksymalny dystans oraz standardowe kontrole shield/smoke/wall i zakazany promień Poxburstera. Po odwróceniu wzroku wraca zwykła logika. Dla Skulla bramka ładunków nadal może wstrzymać rozkaz.",
	["auto_block_shield"] = "Auto: nie wydawaj rozkazu przez pola siłowe",
	["auto_block_shield_desc"] = "Konfiguruje opcję „Auto: nie wydawaj rozkazu przez pola siłowe”.",
	["auto_block_smoke"] = "Auto: nie wydawaj rozkazu przez dym",
	["auto_block_smoke_desc"] = "Konfiguruje opcję „Auto: nie wydawaj rozkazu przez dym”.",
	["auto_cone_angle"] = "Kąt pierwszego wykrycia „Seen Once” (stopnie)",
	["auto_cone_angle_desc"] = "Ustawia kąt działania opcji „Kąt pierwszego wykrycia „Seen Once” (stopnie)”. 360° oznacza pełny zakres wokół gracza.",
	["auto_enabled"] = "Włącz automatyczny atak",
	["auto_enabled_desc"] = "Główny przełącznik. Mod okresowo kieruje aktualnego towarzysza na przeciwnika o najwyższym priorytecie. Skulla i Mastiffa można dodatkowo wyłączyć osobno.",
	["auto_doctrine_enabled"] = "Auto-Doctrines - Advanced Combat Doctrines (nowy F)",
	["auto_doctrine_enabled_desc"] = "Automatycznie uruchamia Advanced Combat Doctrines tylko przy realnej wartości dystansowej: widocznym Elite/Special/Bossie pod celownikiem albo odpowiedniej liczbie widocznych przeciwników. Nie ściga się z bezpośrednią obroną, Medicae ani Purgatorem i wymaga użytecznej amunicji broni dystansowej.",
	["auto_doctrine_highlight"] = "Auto-Doctrines: żółte podświetlenie celu auto-F",
	["auto_doctrine_highlight_desc"] = "Podświetla na żółto (RGB 255/255/0) przeciwnika albo widoczną grupę przeciwników, którzy spowodowali automatyczne F Advanced Combat Doctrines. Działa tylko dla auto-F i znika po zakończeniu automatycznie uruchomionej postawy.",
	["auto_f_enabled"] = "Smart Auto-F - Voltaic Expander / Emitter",
	["auto_f_enabled_desc"] = "V4.2.1: F jest przyciskiem ratunkowym sterowanym przez Unified Threat Engine. Voltaic próbuje przerwać potwierdzony committed attack Hounda/Trappera, ale NIE jest marnowane na szarżę Mutanta. Normalne bossy nie dostają Auto-F interrupt bez potwierdzenia w kodzie/dumpie. Osobna opcja poniżej obsługuje znany exploit rodziny tarczy void-shield Captaina bez gate mapy. Reload/pusty magazynek i ranged crisis wymagają realnej presji; Poxburster i committed strzał Snajpera mają własną ścieżkę dodge. Emitter ranged-control wymaga 2+ ładunków. Prawdziwy input gracza zawsze ma pierwszeństwo.",
	["auto_f_captain_void_shield_exploit"] = "Auto-F: exploit tarczy void-shield Captaina",
	["auto_f_captain_void_shield_exploit_desc"] = "ZNANY EXPLOIT, celowo włączony, dopóki istnieje błąd Fatshark #125508. V4.2.1 nie ogranicza go do mapy: dump 1.12.5 potwierdza void_shield u zwykłych Captainów i obu Karnak Twins. Wszystkie cztery breed'y są kandydatami w pierwszych 2,5 s LOS, do 12 m, przy Voltaic Emitter i 3 ładunkach. Po 29.09.2026 oraz przy każdej zmianie kodu/ZIP sprawdzić bug, patch notes i świeży dump; po naprawie przez Fatshark wyłączyć/usunąć tę ścieżkę.",
	["auto_in_training"] = "Atakuj w strefach treningowych (Psykhanium)",
	["auto_in_training_desc"] = "Konfiguruje opcję „Atakuj w strefach treningowych (Psykhanium)”.",
	["auto_interval"] = "Interwał ponawiania rozkazu (s)",
	["auto_interval_desc"] = "Ustawia czas dla opcji „Interwał ponawiania rozkazu (s)”. Wartość podawana jest w sekundach.",
	["auto_max_distance"] = "Maks. odległość celu (m)",
	["auto_max_distance_desc"] = "Ustawia dystans używany przez opcję „Maks. odległość celu (m)”. Wartość podawana jest w metrach.",
	["auto_toggle_key"] = "Klawisz włącz/wyłącz auto-atak",
	["auto_toggle_key_desc"] = "Konfiguruje opcję „Klawisz włącz/wyłącz auto-atak”.",
	["base_skill_full_auto"] = "PEŁNY AUTO: podstawowe wzmocnienie - bez klawisza Blitz",
	["base_skill_full_auto_desc"] = "Dla zwykłego Servo-Skull Blitz automatycznie uruchamia tymczasowe wzmocnienie, gdy Skull walczy z dozwolonym typem celu i umiejętność jest gotowa. Nie konkuruje z Medicae/Purgator i nie działa przy stałym wzmocnieniu Artificera. Wejście gracza ma pierwszeństwo.",
	["block_notify"] = "Komunikat czatu o zablokowanym rozkazie",
	["block_notify_desc"] = "Włącza lub wyłącza lokalny komunikat czatu związany z opcją „Komunikat czatu o zablokowanym rozkazie”.",
	["burster_never"] = "Nigdy nie wybieraj Poxbursterów",
	["burster_never_desc"] = "Konfiguruje opcję „Nigdy nie wybieraj Poxbursterów”.",
	["burster_team_radius"] = "Zakazany promień chroni również drużynę",
	["burster_team_radius_desc"] = "Chroni również żywych członków drużyny: Poxburster nie jest wybierany, gdy ktoś znajduje się w zakazanym promieniu. Jeśli ktoś wejdzie w promień podczas ataku, mod próbuje szybko zmienić cel.",
	["debug_enabled"] = "Komunikaty debugowania",
	["debug_enabled_desc"] = "Pokazuje na czacie wybrane cele, powody blokad i potwierdzenie, czy gra zaakceptowała rozkaz. Przydatne wyłącznie do diagnostyki.",
	["dh_dist"] = "- promień obserwacji Daemonhosta (m)",
	["dh_dist_desc"] = "Ustawia dystans używany przez opcję „- promień obserwacji Daemonhosta (m)”. Wartość podawana jest w metrach.",
	["dh_divert"] = "Zajmij towarzysza innym celem przy przebudzonym Daemonhoście",
	["dh_divert_desc"] = "Gdy przebudzony Daemonhost jest blisko, mod może utrzymywać towarzysza zajętego bezpiecznym celem, aby ograniczyć ryzyko, że własna logika gry wybierze Daemonhosta.",
	["dh_divert_interval"] = "- interwał ponawiania rozkazu odciągającego (s)",
	["dh_divert_interval_desc"] = "Ustawia czas dla opcji „- interwał ponawiania rozkazu odciągającego (s)”. Wartość podawana jest w sekundach.",
	["dh_full_stop"] = "Całkowicie zatrzymaj auto-atak w pobliżu Daemonhosta",
	["dh_full_stop_desc"] = "Całkowicie wyłącza automatyczne rozkazy w promieniu Daemonhosta. Uwaga: bez aktywnego rozkazu gra może sama wybierać cel, dlatego zwykle bezpieczniejsze jest odciąganie na inny cel.",
	["dh_notify"] = "Komunikat czatu po uruchomieniu ochrony",
	["dh_notify_desc"] = "Włącza lub wyłącza lokalny komunikat czatu związany z opcją „Komunikat czatu po uruchomieniu ochrony”.",
	["dh_override_gate"] = "- ignoruj bramkę ładunków dla rozkazów odciągających",
	["dh_override_gate_desc"] = "Konfiguruje opcję „- ignoruj bramkę ładunków dla rozkazów odciągających”.",
	["dist_burster_forbidden"] = "- zakazany promień (m)",
	["dist_burster_forbidden_desc"] = "Ustawia dystans używany przez opcję „- zakazany promień (m)”. Wartość podawana jest w metrach.",
	["dist_burster_manual"] = "- ręczny promień Poxburstera (m)",
	["dist_burster_manual_desc"] = "Ustawia dystans używany przez opcję „- ręczny promień Poxburstera (m)”. Wartość podawana jest w metrach.",
	["dist_elite"] = "- odległość elity (m)",
	["dist_elite_desc"] = "Ustawia dystans używany przez opcję „- odległość elity (m)”. Wartość podawana jest w metrach.",
	["dist_flamer"] = "- zasięg ognia Flamera (m)",
	["dist_flamer_desc"] = "Ustawia dystans używany przez opcję „- zasięg ognia Flamera (m)”. Wartość podawana jest w metrach.",
	["dist_hound"] = "- zasięg skoku Hounda (m)",
	["dist_hound_desc"] = "Ustawia dystans używany przez opcję „- zasięg skoku Hounda (m)”. Wartość podawana jest w metrach.",
	["dist_shotgunner"] = "- zasięg Shotgunnera (m)",
	["dist_shotgunner_desc"] = "Ustawia dystans używany przez opcję „- zasięg Shotgunnera (m)”. Wartość podawana jest w metrach.",
	["dist_trapper"] = "- zasięg sieci Trappera (m)",
	["dist_trapper_desc"] = "Ustawia dystans używany przez opcję „- zasięg sieci Trappera (m)”. Wartość podawana jest w metrach.",
	["dog_auto_enabled"] = "Auto-atak dotyczy Mastiffa",
	["dog_auto_enabled_desc"] = "Po wyłączeniu mod nie wydaje Mastiffowi automatycznych rozkazów, w tym automatycznego ratowania. Ręczne double-tagi pozostają bez zmian; auto-Detonation ma osobny przełącznik.",
	["dog_bleed_hp"] = "- zmiana celu poniżej HP (%%)",
	["dog_bleed_hp_desc"] = "Próg pozostałego HP celu używany przez Smart Doomed do wcześniejszej zmiany celu.",
	["dog_bleed_release"] = "Smart Doomed: zmień cel, jeśli obecny już umiera",
	["dog_bleed_release_desc"] = "Pozwala Mastiffowi wcześniej przejść na kolejny cel, jeśli obecny ma mało HP i wystarczająco dużo stacków krwawienia, by prawdopodobnie umrzeć bez dalszej pomocy.",
	["dog_bleed_stacks"] = "- pewna zmiana celu przy liczbie stacków krwawienia",
	["dog_bleed_stacks_desc"] = "Liczba stacków krwawienia uznawana przez Smart Doomed za wystarczającą do pewnego pozostawienia celu.",
	["dog_burster_never"] = "Nigdy nie wybieraj Poxbursterów",
	["dog_burster_never_desc"] = "Konfiguruje opcję „Nigdy nie wybieraj Poxbursterów”.",
	["dog_check_navmesh"] = "Pomijaj nieosiągalne cele (poza navmeshem)",
	["dog_check_navmesh_desc"] = "Pomija cele, do których Mastiff nie ma prawidłowej drogi po navmeshu, aby ograniczyć bezsensowne rozkazy przez niedostępne miejsca.",
	["dog_close_distance"] = "- promień walki bliskiej (m)",
	["dog_close_distance_desc"] = "Ustawia dystans używany przez opcję „- promień walki bliskiej (m)”. Wartość podawana jest w metrach.",
	["dog_close_key"] = "Klawisz trybu walki bliskiej",
	["dog_close_key_desc"] = "Przełącza tryb walki bliskiej. W tym trybie maksymalny zasięg celu oraz zasięgi polowania na Snipera/Bombera są ograniczone do promienia poniżej, a kąt widzenia wynosi 360°. Ratowanie sojuszników zachowuje pełny zasięg.",
	["dog_cone_angle"] = "Kąt widzenia dla nowych celów (stopnie)",
	["dog_cone_angle_desc"] = "Ustawia kąt działania opcji „Kąt widzenia dla nowych celów (stopnie)”. 360° oznacza pełny zakres wokół gracza.",
	["dog_det_captains"] = "- detonuj także na kapitanach / Twins",
	["dog_det_captains_desc"] = "Konfiguruje opcję „- detonuj także na kapitanach / Twins”.",
	["dog_det_enabled"] = "Auto-Detonation na bossach (wymaga Blitz Detonation)",
	["dog_det_enabled_desc"] = "Domyślnie wyłączone. Po włączeniu prosi o Detonation przy właściwym Blitz, dostępnym ładunku i utrzymanym bliskim celu psa. Boss oraz dokładny cel ratowania sojusznika mogą zużyć ostatni ładunek; zwykłe cele i kapitanowie zachowują ustawioną rezerwę. Wysłanie klawisza nie potwierdza efektu na serwerze.",
	["dog_det_keep_charges"] = "- zachowaj ładunki Blitz w rezerwie",
	["dog_det_keep_charges_desc"] = "Rezerwa dla zwykłych celów i osobno włączonych kapitanów. Domyślnie 1. Boss oraz dokładny cel ratowania sojusznika mogą użyć ostatniego ładunku. Zwykłe cele wymagają także pełnej liczby natywnych ładunków i odpowiedniej grupy wrogów. 0 znosi rezerwę dla zwykłych celów; nie włącza automatycznego G.",
	["dog_det_notify"] = "- lokalny komunikat po potwierdzonym rozkazie gwizdka",
	["dog_det_notify_desc"] = "Powiadamia, gdy gra zakończy rozkaz gwizdka i potwierdzi zużycie ładunku umiejętności.",
	["dog_dist_bomber"] = "- zasięg polowania na Bombera (m)",
	["dog_dist_bomber_desc"] = "Ustawia dystans używany przez opcję „- zasięg polowania na Bombera (m)”. Wartość podawana jest w metrach.",
	["dog_dist_burster_forbidden"] = "- zakazany promień (m)",
	["dog_dist_burster_forbidden_desc"] = "Ustawia dystans używany przez opcję „- zakazany promień (m)”. Wartość podawana jest w metrach.",
	["dog_dist_elite"] = "- odległość elity (m)",
	["dog_dist_elite_desc"] = "Ustawia dystans używany przez opcję „- odległość elity (m)”. Wartość podawana jest w metrach.",
	["dog_dist_flamer"] = "- zasięg ognia Flamera (m)",
	["dog_dist_flamer_desc"] = "Ustawia dystans używany przez opcję „- zasięg ognia Flamera (m)”. Wartość podawana jest w metrach.",
	["dog_dist_shotgunner"] = "- zasięg Shotgunnera (m)",
	["dog_dist_shotgunner_desc"] = "Ustawia dystans używany przez opcję „- zasięg Shotgunnera (m)”. Wartość podawana jest w metrach.",
	["dog_dist_sniper"] = "- zasięg polowania na Snipera (m)",
	["dog_dist_sniper_desc"] = "Ustawia dystans używany przez opcję „- zasięg polowania na Snipera (m)”. Wartość podawana jest w metrach.",
	["dog_dist_trapper"] = "- zasięg sieci Trappera (m)",
	["dog_dist_trapper_desc"] = "Ustawia dystans używany przez opcję „- zasięg sieci Trappera (m)”. Wartość podawana jest w metrach.",
	["dog_exec_enabled"] = "Atakuj cele oznaczone Execution Order",
	["dog_exec_enabled_desc"] = "Konfiguruje opcję „Atakuj cele oznaczone Execution Order”.",
	["dog_hold_pin"] = "Utrzymuj przyszpilenie i respektuj piny innych Mastiffów",
	["dog_hold_pin_desc"] = "Gdy Mastiff skutecznie przyszpili cel, nie zmienia go bez potrzeby i respektuje cele już przyszpilone przez inne Mastiffy.",
	["dog_interval"] = "Interwał ponawiania rozkazu (s)",
	["dog_interval_desc"] = "Ustawia czas dla opcji „Interwał ponawiania rozkazu (s)”. Wartość podawana jest w sekundach.",
	["dog_lock_notify"] = "- komunikat czatu po zwolnieniu blokady",
	["dog_lock_notify_desc"] = "Włącza lub wyłącza lokalny komunikat czatu związany z opcją „- komunikat czatu po zwolnieniu blokady”.",
	["dog_los_current"] = "- porzuć bieżący cel po ~2,5 s bez widoczności",
	["dog_los_current_desc"] = "Konfiguruje opcję „- porzuć bieżący cel po ~2,5 s bez widoczności”.",
	["dog_los_hunters"] = "- Specials do polowania mogą ignorować LOS",
	["dog_los_hunters_desc"] = "Konfiguruje opcję „- Specials do polowania mogą ignorować LOS”.",
	["dog_manual_lock"] = "Ręczny rozkaz blokuje cel aż do jego śmierci",
	["dog_manual_lock_desc"] = "Po ręcznym wskazaniu celu Mastiff trzyma się go aż do śmierci celu lub ręcznego zwolnienia blokady. Chroni to rozkaz gracza przed automatycznym przełączeniem.",
	["dog_max_distance"] = "Maks. odległość celu (m)",
	["dog_max_distance_desc"] = "Konfiguruje opcję „Maks. odległość celu (m)”.",
	["dog_leash_enabled"] = "Mastiff: trzymaj się blisko właściciela (miękka smycz)",
	["dog_leash_enabled_desc"] = "Automatyczne rozkazy Mastiffa normalnie pozostają w promieniu smyczy. Ratowanie sojusznika i ręczna blokada celu omijają ograniczenie; pobliskie rozpoczęte zagrożenie skierowane w Ciebie może ją przełamać, jeśli pies ma realną szansę pomóc. Odległy Sniper celowo nie jest wyjątkiem.",
	["dog_leash_distance"] = "Mastiff: promień miękkiej smyczy (m)",
	["dog_leash_distance_desc"] = "Preferowany maksymalny dystans automatycznego celu Mastiffa od Ciebie. Domyślnie 14 m. Ma zapobiegać wybieganiu psa przez pół mapy za zwykłym celem.",
	["dog_prio_bomber"] = "Bomberzy",
	["dog_prio_bomber_desc"] = "Priorytet automatycznego wyboru celu: Bomberzy. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_burster_far"] = "Poxburster poza bezpiecznym promieniem",
	["dog_prio_burster_far_desc"] = "Priorytet automatycznego wyboru celu: Poxburster poza bezpiecznym promieniem. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_elite_close"] = "Elita rozmiaru człowieka w pobliżu",
	["dog_prio_elite_close_desc"] = "Priorytet automatycznego wyboru celu: Elita rozmiaru człowieka w pobliżu. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_elite_far"] = "Elita poza tym dystansem",
	["dog_prio_elite_far_desc"] = "Priorytet automatycznego wyboru celu: Elita poza tym dystansem. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_elite_ogryn"] = "Elity Ogryn - Crusher / Bulwark (tylko kopnięcie)",
	["dog_prio_elite_ogryn_desc"] = "Priorytet automatycznego wyboru celu: Elity Ogryn - Crusher / Bulwark (tylko kopnięcie). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_exec"] = "- priorytet oznaczenia Execution Order",
	["dog_prio_exec_desc"] = "Priorytet automatycznego wyboru celu: - priorytet oznaczenia Execution Order. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_flamer_close"] = "Flamer w zasięgu ognia",
	["dog_prio_flamer_close_desc"] = "Priorytet automatycznego wyboru celu: Flamer w zasięgu ognia. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_gunner"] = "Gunnerzy (Scab/Dreg)",
	["dog_prio_gunner_desc"] = "Priorytet automatycznego wyboru celu: Gunnerzy (Scab/Dreg). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_hound"] = "Hound (tylko kopnięcie)",
	["dog_prio_hound_desc"] = "Priorytet automatycznego wyboru celu: Hound (tylko kopnięcie). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_houndmaster"] = "Houndmaster (brak obrażeń)",
	["dog_prio_houndmaster_desc"] = "Priorytet automatycznego wyboru celu: Houndmaster (brak obrażeń). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_monster"] = "Bossowie / kapitanowie",
	["dog_prio_monster_desc"] = "Priorytet automatycznego wyboru celu: Bossowie / kapitanowie. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_mutant"] = "Mutant (tylko kopnięcie)",
	["dog_prio_mutant_desc"] = "Priorytet automatycznego wyboru celu: Mutant (tylko kopnięcie). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_plasma"] = "Plasma Gunner",
	["dog_prio_plasma_desc"] = "Priorytet automatycznego wyboru celu: Plasma Gunner. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_reaper"] = "Reaper - Ogryn z bronią (tylko kopnięcie)",
	["dog_prio_reaper_desc"] = "Priorytet automatycznego wyboru celu: Reaper - Ogryn z bronią (tylko kopnięcie). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_rescue"] = "- priorytet ratowania",
	["dog_prio_rescue_desc"] = "Priorytet automatycznego wyboru celu: - priorytet ratowania. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_shotgunner_close"] = "Shotgunner w skutecznym zasięgu",
	["dog_prio_shotgunner_close_desc"] = "Priorytet automatycznego wyboru celu: Shotgunner w skutecznym zasięgu. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_sniper"] = "Sniper",
	["dog_prio_sniper_desc"] = "Priorytet automatycznego wyboru celu: Sniper. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_special_other"] = "Pozostali Specials",
	["dog_prio_special_other_desc"] = "Priorytet automatycznego wyboru celu: Pozostali Specials. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_trapper_close"] = "Trapper w zasięgu sieci",
	["dog_prio_trapper_close_desc"] = "Priorytet automatycznego wyboru celu: Trapper w zasięgu sieci. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_prio_trapper_far"] = "Trapper poza zasięgiem sieci",
	["dog_prio_trapper_far_desc"] = "Priorytet automatycznego wyboru celu: Trapper poza zasięgiem sieci. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["dog_require_los"] = "Tylko widoczne cele",
	["dog_require_los_desc"] = "Dla nowych zwykłych celów wymaga widoczności. Specjalne cele do polowania mogą mieć osobny wyjątek poniżej.",
	["dog_rescue_distance"] = "- odległość ratowania (m)",
	["dog_rescue_distance_desc"] = "Konfiguruje opcję „- odległość ratowania (m)”.",
	["dog_rescue_enabled"] = "Ratuj schwytanych członków drużyny",
	["dog_rescue_enabled_desc"] = "Pozwala Mastiffowi automatycznie pobiec do członka drużyny schwytanego przez odpowiedniego wroga i przerwać zagrożenie, jeśli cel spełnia warunki zasięgu i bezpieczeństwa.",
	["dog_skip_game_excluded"] = "Pomijaj cele, od których gra trzyma Mastiffa z dala",
	["dog_skip_game_excluded_desc"] = "Konfiguruje opcję „Pomijaj cele, od których gra trzyma Mastiffa z dala”.",
	["dog_switch_interval"] = "Minimalny czas utrzymania celu (s)",
	["dog_switch_interval_desc"] = "Ustawia czas dla opcji „Minimalny czas utrzymania celu (s)”. Wartość podawana jest w sekundach.",
	["flame_full_auto"] = "PEŁNY AUTO: Purgator - bez klawisza Blitz",
	["flame_full_auto_desc"] = "Dla Purgatora automatycznie zużywa skill Skulla na opłacalne grupy. Nadal wybiera widoczną powierzchnię na tej samej warstwie i wymaga zgodności vanilla position finder. Przy włączonym inteligentnym trybie ognia wybiera skupiony stożek dla bossa/zwartej grupy priorytetowej albo obracający się krąg dla dużej hordy, używając zwykłego Primary Action podczas celowania. Poxburstery i Daemonhosty pozostają zabezpieczone, a prawdziwy input gracza zawsze ma pierwszeństwo.",
	["gate_charges"] = "Zachowaj ładunki",
	["gate_charges_desc"] = "Całkowita liczba ładunków, którą mod ma zachować. Próg uwzględnia również procent ładowania poniżej i jest ograniczany do faktycznego maksimum postaci.",
	["gate_enabled"] = "Wstrzymaj auto-atak przy małej liczbie ładunków",
	["gate_enabled_desc"] = "Dotyczy głównie Improved Tagging / Noospheric Command, gdzie rozkazy kosztują ładunek zdolności. Wstrzymuje płatne auto-rozkazy, aby zachować ustawioną niżej rezerwę.",
	["gate_override_disablers"] = "Ignoruj bramkę dla Disablerów w zasięgu",
	["gate_override_disablers_desc"] = "Pozwala ominąć wyłącznie bramkę ładunków, gdy Trapper lub Hound znajduje się w ustawionym niebezpiecznym zasięgu. Pozostałe priorytety i zabezpieczenia nadal obowiązują.",
	["gate_percent"] = "Dodatkowa część ładunku (%%)",
	["gate_percent_desc"] = "Ułamkowa część rezerwy dodawana do liczby ładunków. Przykład: 1 + 50%% oznacza zachowanie co najmniej 1,5 ładunku.",
	["group_auto"] = "Auto-atak - wspólne (oba towarzysze)",
	["group_auto_desc"] = "Ustawienia wspólne dla obu towarzyszy: główny przełącznik i skrót, rozkaz na cel pod celownikiem, przejęcie celu przez celownik, filtr niezaalarmowanych, ochrona przed Poxbursterem, trening i debug. Zasięg, kąt, timingi i priorytety są osobne dla Skulla i Mastiffa.",
	["group_daemonhost"] = "Ochrona przed Daemonhostem",
	["group_daemonhost_desc"] = "Oddzielne zabezpieczenia przed przypadkowym zaatakowaniem Daemonhosta. Obejmują automatyczne wybieranie, cel pod celownikiem i opcjonalnie ręczne rozkazy.",
	["group_hound"] = "Hound / Cyber-Mastiff (Adeptus Arbites)",
	["group_hound_desc"] = "Ustawienia Cyber-Mastiffa Arbites: zasięg, tryb walki bliskiej, niezależna tabela priorytetów, ratowanie sojuszników, LOS/navmesh, zmiana celu przy krwawieniu i auto-Detonation. Mastiff jest jednostką melee; nie obowiązuje go bramka ładunków Skulla ani kontrole pól siłowych/dymu.",
	["group_gate"] = "Bramka ładunków zdolności bojowej",
	["group_heal"] = "Rozkaz leczenia (Medicae Skull)",
	["group_manual"] = "Rozkazy ręczne",
	["group_panic"] = "Tryb paniki",
	["group_revive_prio"] = "Priorytety wskrzeszania (0 = nigdy)",
	["group_revive_prio_desc"] = "Określa, kogo Medicae Skull wybiera, gdy kilku sojuszników wymaga pomocy. Wyższy priorytet klasy wygrywa, a odległość rozstrzyga remisy. 0 = nigdy; wszystkie 50 odtwarza wcześniejsze zachowanie „najbliższy poprawny cel”.",
	["group_skull"] = "Skull / Servo-Skull (Skitarii)",
	["group_skull_desc"] = "Ustawienia Servo-Skulla Skitarii: zasięg, kąt widzenia, timingi, zabezpieczenia linii strzału i osobna tabela priorytetów. Bramka ładunków, Medicae oraz priorytety revive mają własne sekcje.",
	["heal_auto_launch"] = "Automatycznie wyślij po wycelowaniu w sojusznika",
	["heal_auto_launch_desc"] = "Konfiguruje opcję „Automatycznie wyślij po wycelowaniu w sojusznika”.",
	["heal_block_second"] = "Nie wysyłaj drugiego Skulla podczas trwającego revive",
	["heal_block_second_desc"] = "Konfiguruje opcję „Nie wysyłaj drugiego Skulla podczas trwającego revive”.",
	["heal_bots_last"] = "Wskrzeszaj boty tylko wtedy, gdy nie leży żaden gracz",
	["heal_bots_last_desc"] = "Bot jest wybierany dopiero wtedy, gdy żaden żywy gracz w zasięgu nie wymaga pomocy. Nieosiągalny gracz może zostać po krótkim czasie pominięty, żeby automat się nie zablokował.",
	["heal_full_auto"] = "PEŁNY AUTO: wskrzeszanie - bez klawisza Blitz",
	["heal_full_auto_desc"] = "Gdy poprawny sojusznik wymaga revive/pomocy i Medicae Skull ma ładunek, mod automatycznie wyciąga Skulla, celuje, czeka na prawdziwy lock gry i wysyła go bez wciskania Blitz. Wejście gracza zawsze ma pierwszeństwo.",
	["heal_ignore_bots"] = "Nigdy nie wskrzeszaj botów",
	["heal_ignore_bots_desc"] = "Całkowicie usuwa boty z automatycznego wyboru celu Medicae. Ręczne celowanie w bota nie jest blokowane.",
	["heal_outline_enabled"] = "Jasnozielony obrys powalonych sojuszników",
	["heal_outline_enabled_desc"] = "Podświetla na jasnozielono sojuszników wymagających pomocy, również przez ściany. Osoby, których automat nie może wybrać z powodu ustawień botów/priorytetu 0, nie są oznaczane.",
	["heal_prio_adamant"] = "Arbites (Adamant)",
	["heal_prio_adamant_desc"] = "Priorytet wskrzeszania klasy Arbites (Adamant). Wyższa wartość wygrywa; przy remisie wybierany jest bliższy sojusznik. 0 = nigdy.",
	["heal_prio_broker"] = "Broker",
	["heal_prio_broker_desc"] = "Priorytet wskrzeszania klasy Broker. Wyższa wartość wygrywa; przy remisie wybierany jest bliższy sojusznik. 0 = nigdy.",
	["heal_prio_cryptic"] = "Skitarii (Cryptic)",
	["heal_prio_cryptic_desc"] = "Priorytet wskrzeszania klasy Skitarii (Cryptic). Wyższa wartość wygrywa; przy remisie wybierany jest bliższy sojusznik. 0 = nigdy.",
	["heal_prio_ogryn"] = "Ogryn",
	["heal_prio_ogryn_desc"] = "Priorytet wskrzeszania klasy Ogryn. Wyższa wartość wygrywa; przy remisie wybierany jest bliższy sojusznik. 0 = nigdy.",
	["heal_prio_psyker"] = "Psyker",
	["heal_prio_psyker_desc"] = "Priorytet wskrzeszania klasy Psyker. Wyższa wartość wygrywa; przy remisie wybierany jest bliższy sojusznik. 0 = nigdy.",
	["heal_prio_veteran"] = "Veteran",
	["heal_prio_veteran_desc"] = "Priorytet wskrzeszania klasy Veteran. Wyższa wartość wygrywa; przy remisie wybierany jest bliższy sojusznik. 0 = nigdy.",
	["heal_prio_zealot"] = "Zealot",
	["heal_prio_zealot_desc"] = "Priorytet wskrzeszania klasy Zealot. Wyższa wartość wygrywa; przy remisie wybierany jest bliższy sojusznik. 0 = nigdy.",
	["ignore_unaggroed"] = "Ignoruj niezaalarmowanych przeciwników",
	["ignore_unaggroed_desc"] = "Nie wybiera automatycznie przeciwników, którzy jeszcze nikogo nie zauważyli. Bieżący cel nie jest przez to porzucany, a świadome wycelowanie w przeciwnika oraz cele ratunkowe omijają filtr.",
	["manual_block_burster"] = "Blokuj ręczny rozkaz na bliskiego Poxburstera",
	["manual_block_burster_desc"] = "Po włączeniu ręczny rozkaz na Poxburstera w ustawionym promieniu staje się zwykłym pingiem, aby nie zdetonować go zbyt blisko.",
	["manual_block_busy"] = "Blokuj ręczny rozkaz, gdy Skull jest zajęty",
	["manual_block_busy_desc"] = "Opcjonalnie zamienia ręczny rozkaz na ping, gdy Skull jest naprawdę zajęty hackingiem, leczeniem lub Purgatorem i nie może wykonać ataku.",
	["manual_block_shield"] = "Blokuj ręczny rozkaz przez pola siłowe",
	["manual_block_shield_desc"] = "Opcjonalnie zamienia ręczny rozkaz na ping, gdy pole siłowe Psykera blokuje drogę lub obejmuje cel/Skulla.",
	["manual_block_smoke"] = "Blokuj ręczny rozkaz przez dym",
	["manual_block_smoke_desc"] = "Opcjonalnie zamienia ręczny rozkaz na ping, gdy dym Veterana znajduje się na linii Skull-cel lub obejmuje Skulla.",
	["manual_pause_enabled"] = "Ręczny rozkaz wstrzymuje auto-atak",
	["manual_pause_enabled_desc"] = "Ręczny rozkaz gracza ma pierwszeństwo i na chwilę zatrzymuje automatyczne wydawanie rozkazów.",
	["manual_pause_time"] = "Pauza po ręcznym rozkazie (s)",
	["manual_pause_time_desc"] = "Ustawia czas dla opcji „Pauza po ręcznym rozkazie (s)”. Wartość podawana jest w sekundach.",
	["mod_description"] = "Asystent Servo-Skulla Skitarii i Cyber-Mastiffa Arbites: automatyczne rozkazy ataku z priorytetami zagrożeń, ochrona przed Daemonhostem, bramka ładunków umiejętności, zabezpieczenia rozkazów ręcznych, wspomaganie Medicae i priorytety wskrzeszania.",
	["mod_name"] = "Servo-Skull & Hound Commander",
	["order_key"] = "Klawisz rozkazu ataku (cel pod celownikiem)",
	["order_key_desc"] = "Jedno naciśnięcie wydaje Skullowi lub Mastiffowi rozkaz ataku na przeciwnika pod celownikiem, bez double-taga. Działa niezależnie od auto-ataku i respektuje zabezpieczenia ręcznych rozkazów. Dwa szybkie naciśnięcia bez celu zwalniają ręczną blokadę celu Mastiffa.",
	["panic_duration"] = "Czas trwania paniki (s)",
	["panic_duration_desc"] = "Ustawia czas dla opcji „Czas trwania paniki (s)”. Wartość podawana jest w sekundach.",
	["panic_hold"] = "Panika do ponownego naciśnięcia",
	["panic_hold_desc"] = "Konfiguruje opcję „Panika do ponownego naciśnięcia”.",
	["panic_key"] = "Klawisz trybu paniki",
	["panic_key_desc"] = "Uruchamia tryb paniki. Podczas paniki Skull ignoruje bramkę ładunków i może nadal wydawać rozkazy przy 0 ładunków; pozostałe reguły bezpieczeństwa pozostają aktywne.",
	["panic_timed"] = "Panika przez określony czas",
	["panic_timed_desc"] = "Konfiguruje opcję „Panika przez określony czas”.",
	["prio_bomber"] = "Bomberzy (dowolny dystans)",
	["prio_bomber_desc"] = "Priorytet automatycznego wyboru celu: Bomberzy (dowolny dystans). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_burster_far"] = "Poxburster poza bezpiecznym promieniem",
	["prio_burster_far_desc"] = "Priorytet automatycznego wyboru celu: Poxburster poza bezpiecznym promieniem. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_elite_close"] = "Dowolna elita w pobliżu",
	["prio_elite_close_desc"] = "Priorytet automatycznego wyboru celu: Dowolna elita w pobliżu. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_elite_far"] = "Elita poza tym dystansem",
	["prio_elite_far_desc"] = "Priorytet automatycznego wyboru celu: Elita poza tym dystansem. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_flamer_close"] = "Flamer w zasięgu ognia",
	["prio_flamer_close_desc"] = "Priorytet automatycznego wyboru celu: Flamer w zasięgu ognia. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_gunner"] = "Gunnerzy (Scab/Dreg)",
	["prio_gunner_desc"] = "Priorytet automatycznego wyboru celu: Gunnerzy (Scab/Dreg). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_hound_close"] = "Hound w zasięgu skoku",
	["prio_hound_close_desc"] = "Priorytet automatycznego wyboru celu: Hound w zasięgu skoku. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_hound_far"] = "Hound poza zasięgiem skoku",
	["prio_hound_far_desc"] = "Priorytet automatycznego wyboru celu: Hound poza zasięgiem skoku. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_monster"] = "Bossowie / kapitanowie",
	["prio_monster_desc"] = "Priorytet automatycznego wyboru celu: Bossowie / kapitanowie. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_mutant"] = "Mutant (dowolny dystans)",
	["prio_mutant_desc"] = "Priorytet automatycznego wyboru celu: Mutant (dowolny dystans). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_plasma"] = "Plasma Gunner",
	["prio_plasma_desc"] = "Priorytet automatycznego wyboru celu: Plasma Gunner. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_reaper"] = "Reaper (Ogryn z bronią)",
	["prio_reaper_desc"] = "Priorytet automatycznego wyboru celu: Reaper (Ogryn z bronią). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_shotgunner_close"] = "Shotgunner w skutecznym zasięgu",
	["prio_shotgunner_close_desc"] = "Priorytet automatycznego wyboru celu: Shotgunner w skutecznym zasięgu. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_sniper"] = "Sniper (dowolny dystans)",
	["prio_sniper_desc"] = "Priorytet automatycznego wyboru celu: Sniper (dowolny dystans). 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_special_other"] = "Pozostali Specials",
	["prio_special_other_desc"] = "Priorytet automatycznego wyboru celu: Pozostali Specials. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_trapper_close"] = "Trapper w zasięgu sieci",
	["prio_trapper_close_desc"] = "Priorytet automatycznego wyboru celu: Trapper w zasięgu sieci. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["prio_trapper_far"] = "Trapper poza zasięgiem sieci",
	["prio_trapper_far_desc"] = "Priorytet automatycznego wyboru celu: Trapper poza zasięgiem sieci. 0 oznacza, że ten typ celu nie będzie wybierany automatycznie.",
	["skull_auto_enabled"] = "Auto-atak dotyczy Servo-Skulla",
	["skull_auto_enabled_desc"] = "Po wyłączeniu mod nie wydaje Servo-Skullowi automatycznych rozkazów; automatyka Mastiffa pozostaje aktywna. Ręczne double-tagi nie są zmieniane.",
	["skull_auto_hack_enabled"] = "Auto-hack Data Interrogatorów - 360° / załadowany zasięg",
	["skull_auto_hack_enabled_desc"] = "Grając Skitariusem, mod bezpośrednio skanuje system decoderów gry i wysyła Servo-Skulla natywnym rozkazem hackowania, gdy tylko postawiony i niedokończony Data Interrogator jest dostępny. Bez obracania kamery, stożka widzenia, raycastu i sztucznego limitu odległości - praktyczny zasięg obejmuje wszystkie aktualnie załadowane/replikowane decodery. Hackowanie kosztuje 0 ładunków Blitz. Medicae i Purgator są osobnymi jednostkami Servo-Skull, więc auto-hack rezerwuje tylko bazową czaszkę hack/shoot i ich nie blokuje; mogą działać równolegle.",
	["smartpet_auto_off"] = "Auto-atak towarzysza: WYŁ.",
	["smartpet_auto_on"] = "Auto-atak towarzysza: WŁ.",
	["smartpet_blocked_burster"] = "Rozkaz -> ping (Poxburster zbyt blisko)",
	["smartpet_blocked_busy"] = "Rozkaz -> ping (Skull zajęty)",
	["smartpet_blocked_daemonhost"] = "Rozkaz -> ping (Daemonhost chroniony)",
	["smartpet_blocked_shield"] = "Rozkaz -> ping (pole siłowe na drodze)",
	["smartpet_blocked_smoke"] = "Rozkaz -> ping (dym na drodze)",
	["smartpet_close_na"] = "Tryb walki bliskiej dotyczy tylko Cyber-Mastiffa Arbites",
	["smartpet_close_off"] = "MASTIFF: tryb walki bliskiej WYŁ.",
	["smartpet_close_on"] = "MASTIFF: tryb walki bliskiej WŁ. (ograniczenie do promienia walki bliskiej)",
	["smartpet_det_fired"] = "MASTIFF: rozkaz gwizdka zakończony, zużycie ładunku potwierdzone",
	["smartpet_dh_off"] = "OCHRONA PRZED DAEMONHOSTEM: WYŁ.",
	["smartpet_dh_on"] = "OCHRONA PRZED DAEMONHOSTEM: WŁ.",
	["smartpet_lock_cleared"] = "MASTIFF: zwolniono ręczną blokadę celu",
	["smartpet_panic_off"] = "TRYB PANIKI: WYŁ.",
	["smartpet_panic_on_hold"] = "TRYB PANIKI: WŁ. (do ponownego naciśnięcia) - bramka ładunków ignorowana",
	["smartpet_panic_on_timed"] = "TRYB PANIKI: WŁ. - bramka ładunków ignorowana",
	["switch_interval"] = "Minimalny czas utrzymania celu (s)",
	["switch_interval_desc"] = "Ustawia czas dla opcji „Minimalny czas utrzymania celu (s)”. Wartość podawana jest w sekundach.",
	["threat_auto_dodge_fallback"] = "Awaryjny unik: lewo / prawo / tył",
	["threat_auto_dodge_fallback_desc"] = "Awaryjny unik dla rozpoczętych zagrożeń. Syntetyczny dodge nadal wybiera tylko lewo, prawo albo tył po sprawdzeniu navmeshu/geometrii. Gdy trzymasz W, opcjonalny slide może użyć zwykłego sprint+crouch tylko na wolnej drodze. Prawdziwy input ma pierwszeństwo, a serwer/gra nadal zatwierdza każdy dodge/slide.",
	["threat_auto_dodge_melee"] = "Awaryjny dodge: rozpoczęte melee",
	["threat_auto_dodge_melee_desc"] = "Dodge jest używany znacznie częściej przeciw realnie rozpoczętym atakom melee skierowanym w Ciebie, także przez zwykłą hordę w ciasnym zasięgu trafienia. Melee ma krótszą blokadę ponownego uniku; liczba dodge i diminishing returns nadal są kontrolowane przez grę/serwer.",
	["threat_auto_slide_forward"] = "Awaryjny slide do przodu podczas W",
	["threat_auto_slide_forward_desc"] = "Gdy natychmiastowy unik przed melee/Snajperem jest potrzebny podczas trzymania W, mod może wysłać zwykły sprint+crouch slide na bezpiecznej drodze. Nie zmienia client-side invulnerability/evasion; serwer/gra decyduje, czy slide jest prawidłowy i jaki efekt ma dla danej klasy.",
	["threat_auto_dodge_tti"] = "Awaryjny dodge: maks. czas do trafienia (s)",
	["threat_auto_dodge_tti_desc"] = "Maksymalny przewidywany czas do trafienia dla awaryjnego uniku. Mutant i Poxburster mogą uruchomić go bezpośrednio, Hound/Trapper używają go jako fallbacku po F, a włączony Snajper tylko podczas faktycznego shoot z LOS. Domyślnie 0,45 s.",
	["threat_companion_switch_margin"] = "Towarzysze: histereza zmiany celu",
	["threat_companion_switch_margin_desc"] = "Nowy cel musi wyraźnie przebić bieżący priorytet. Krytyczny rozpoczęty atak na Ciebie może przerwać blokadę natychmiast. Ogranicza przeskakiwanie celów i marnowanie ładunków/rozkazów.",

	flame_mode_policy = { en = "Purgator fire mode policy", pl = "Tryb ognia Purgatora" },
	flame_mode_policy_desc = { en = "Best chooses dynamically with a bias toward rotating coverage for hordes/spread packs; Cone is kept for bosses/very compact priority packs. Rotate and Cone force that mode for automatic casts.", pl = "Najlepszy wybiera dynamicznie z preferencją trybu obrotowego dla hord i rozproszonych grup; stożek zostaje dla bossów i bardzo zwartych grup priorytetowych. Obrót i Stożek wymuszają dany tryb dla automatu." },
	flame_mode_best = { en = "Best now (rotate-biased)", pl = "Najlepszy teraz (preferuj obrót)" },
	flame_mode_rotate = { en = "Rotate / circle", pl = "Obrót / koło" },
	flame_mode_cone = { en = "Focused cone", pl = "Skupiony stożek" },

}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end

-- 4.5.45: versioned descriptions must survive legacy menu overrides.
localization.auto_f_enabled_desc.pl = "Voltaic z rezerwa jednego pelnego ladunku dla gracza. Ofensywa wymaga wartosciowego AoE; ranged w reku nie blokuje F, ale sam buff nie wystarcza. Natywne zuzycie do trzech oznacza minimum cztery pelne ladunki dla zwyklego auto-F. Potwierdzony ratunek Hound/Trapper lub zalamanie obrony moze zuzyc rezerwe."
localization.flame_full_auto_desc.pl = "Domyslnie WL. Automatyczne rzuty Purgatora wyłącznie na oplacalne i faktycznie dostepne skupiska. Ocena uwzglednia rodzaj wrogow, HP, liczbe ladunkow i pokrycie. Zwykle zostawia 1 ladunek na ratunek; wyjatek jedynie w skrajnym kryzysie po ponownej walidacji."
localization.heal_full_auto_desc.en = "Automatic Medicae rescue is withheld when a living, non-disabled teammate is within 15 m of the casualty (including you and bots). Checks again before release. The last shared skull charge is reserved for ally rescue; manual orders are unchanged. Distance is 3D, not a navigation/path guarantee."
localization.heal_full_auto_desc.pl = "Auto-Medicae nie zuzywa ladunku, gdy sprawny zywy sojusznik jest do 15 m od ratowanego (takze Ty lub bot). Ponowna kontrola przed wykonaniem. Ostatni wspolny ladunek czaszki zostaje na ratowanie sojusznika. Dystans 3D nie potwierdza dostepnej drogi. Reczne rozkazy bez zmian."
return localization
