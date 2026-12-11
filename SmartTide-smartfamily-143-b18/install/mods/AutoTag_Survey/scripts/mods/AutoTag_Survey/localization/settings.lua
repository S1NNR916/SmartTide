-- Menu strings: the mod's own name and description, and one entry per option
-- widget in AutoTag_Survey_data.lua. Per-enemy type names live in localization/enemy types.lua.
--
-- Note the prefix near-misses that belong here rather than there: the
-- priority_high/medium/low/disabled tier labels, priority_settings_header, and
-- every tag_mode* string are option labels, not enemy type names.
--
-- DMF pushes every localized string through string.format, so a literal "%"
-- has to be written "%%" or it throws at load. check_options.lua asserts this.

local localization = {
	mod_name = {
		en = "Auto Tag Survey",
		de = "Auto-Tag Aufklärung",
		fr = "Auto-Tag Reconnaissance",
		["zh-cn"] = "自动标记：侦查",
	},
	mod_description = {
		-- Two lines, each inside the width the header area gives it. The menu
		-- reserves a fixed block for name + description + author + version; a
		-- third line pushes the author and version down over the first setting.
		en = "Automatically tags the enemy you are looking at, on a cooldown so it never spams.\nSurvey targeting sweeps the screen for the best target instead of your crosshair.",
		de = "Markiert automatisch den anvisierten Feind, mit einer Abklingzeit gegen Spam.\nDie Aufklärung durchsucht stattdessen den Bildschirm nach dem besten Ziel.",
		fr = "Marque automatiquement l'ennemi visé, avec un temps de recharge anti-spam.\nLa Reconnaissance balaie l'écran pour trouver la meilleure cible à la place.",
		["zh-cn"] = "自动标记准星所指的敌人，并设有冷却以防止刷屏。\n侦查模式改为扫描画面，寻找最合适的目标。",
	},
	cd = {
		en = "Cooldown (Seconds)",
		de = "Abklingzeit (Sekunden)",
		fr = "Temps de recharge (Secondes)",
		["zh-cn"] = "冷却时间（秒）",
	},
	tag_mode = {
		en = "Tagging Mode",
		de = "Markierungsmodus",
		fr = "Mode de marquage",
		["zh-cn"] = "标记模式",
	},
	tag_mode_description = {
		en = "Classic: tag on a fixed cooldown, switch freely. Hound: lock onto a target until it dies. Noospheric: same lock, paced to the Servo-Skull fire rate buff. Where the target comes from is a separate setting - see Targeting.",
		de = "Klassisch: markiert mit fester Abklingzeit und wechselt frei. Jagdhund: bindet sich an ein Ziel, bis es stirbt. Noosphärisch: dieselbe Bindung, getaktet auf den Feuerraten-Buff des Servo-Schädels. Woher das Ziel kommt, ist eine eigene Einstellung - siehe Zielerfassung.",
		fr = "Classique : marque avec un temps de recharge fixe et change librement. Limier : se verrouille sur une cible jusqu'à sa mort. Noosphérique : même verrou, cadencé sur le bonus de cadence de tir du servo-crâne. L'origine de la cible est un réglage distinct - voir Ciblage.",
		["zh-cn"] = "经典：以固定冷却标记，可自由切换。猎犬：锁定一个目标直到其死亡。灵知：同样锁定，但节奏与伺服颅骨射速增益一致。目标来源是独立设置，见目标选择。",
	},
	targeting = {
		en = "Targeting",
		de = "Zielerfassung",
		fr = "Ciblage",
		["zh-cn"] = "目标选择",
	},
	targeting_description = {
		en = "Crosshair: tag whatever you are looking at. Survey: sweep the screen for a special, settle for an elite when none is in sight, and fall back to your crosshair when neither is. Survey works with every tagging mode, so the Servo-Skull can be ordered onto the best target on screen rather than the one under your reticle.",
		de = "Fadenkreuz: markiert, was du gerade ansiehst. Aufklärung: durchsucht den Bildschirm nach einer Spezialeinheit, weicht auf Eliten aus, wenn keine in Sicht ist, und fällt auf das Fadenkreuz zurück, wenn beides fehlt. Aufklärung funktioniert mit jedem Markierungsmodus, der Servo-Schädel kann also auf das beste Ziel am Bildschirm angesetzt werden statt auf das unter dem Fadenkreuz.",
		fr = "Réticule : marque ce que vous regardez. Reconnaissance : balaie l'écran à la recherche d'un spécial, se rabat sur les élites si aucun n'est en vue, puis sur votre réticule si ni l'un ni l'autre. La reconnaissance fonctionne avec tous les modes, le servo-crâne peut donc viser la meilleure cible à l'écran plutôt que celle sous le réticule.",
		["zh-cn"] = "准星：标记你正在看的目标。侦查：扫描画面寻找特殊敌人，若没有则退而标记精英，两者皆无时回退到准星。侦查可与任何标记模式搭配，因此可以让伺服颅骨攻击画面中最合适的目标，而非准星所指的目标。",
	},
	targeting_crosshair = {
		en = "Crosshair",
		de = "Fadenkreuz",
		fr = "Réticule",
		["zh-cn"] = "准星",
	},
	targeting_survey = {
		en = "Survey",
		de = "Aufklärung",
		fr = "Reconnaissance",
		["zh-cn"] = "侦查",
	},
	tag_mode_classic = {
		en = "Classic",
		de = "Klassisch",
		fr = "Classique",
		["zh-cn"] = "经典",
	},
	tag_mode_hound = {
		en = "Hound",
		de = "Jagdhund",
		fr = "Limier",
		["zh-cn"] = "猎犬",
	},
	tag_mode_noospheric = {
		en = "Noospheric",
		de = "Noosphärisch",
		fr = "Noosphérique",
		["zh-cn"] = "灵知",
	},
	survey_radius = {
		en = "Survey Radius (Metres)",
		de = "Aufklärungsradius (Meter)",
		fr = "Rayon de reconnaissance (mètres)",
		["zh-cn"] = "侦查半径（米）",
	},
	survey_radius_description = {
		en = "How far out Survey looks. Only enemies on screen and in line of sight count, so a large radius mostly costs performance rather than finding more.",
		de = "Wie weit die Aufklärung sucht. Es zählen nur Gegner auf dem Bildschirm und in Sichtlinie, ein großer Radius kostet also meist Leistung statt mehr zu finden.",
		fr = "Portée de la reconnaissance. Seuls les ennemis à l'écran et en ligne de vue comptent ; un grand rayon coûte surtout des performances.",
		["zh-cn"] = "侦查的搜索距离。只有画面中且在视线内的敌人才计入，因此过大的半径主要是消耗性能。",
	},
	survey_interval = {
		en = "Survey Interval (Seconds)",
		de = "Aufklärungsintervall (Sekunden)",
		fr = "Intervalle de reconnaissance (secondes)",
		["zh-cn"] = "侦查间隔（秒）",
	},
	survey_interval_description = {
		en = "How often to sweep the field. This is a scan of every enemy in radius, so it deliberately runs far less often than the normal crosshair check.",
		de = "Wie oft das Feld abgesucht wird. Das ist ein Scan aller Gegner im Radius und läuft deshalb bewusst deutlich seltener als die normale Fadenkreuz-Prüfung.",
		fr = "Fréquence du balayage. Il s'agit d'un scan de tous les ennemis dans le rayon, il s'exécute donc délibérément bien moins souvent que la vérification du réticule.",
		["zh-cn"] = "扫描战场的频率。这会扫描半径内的所有敌人，因此刻意远低于普通准星检查的频率。",
	},
	pause_key = {
		en = "Pause Auto-Tagging (Key)",
		de = "Auto-Markierung pausieren (Taste)",
		fr = "Suspendre le marquage auto (touche)",
		["zh-cn"] = "暂停自动标记（按键）",
	},
	pause_key_description = {
		en = "Toggles auto-tagging off and on, so you can bank Capacitance for Chordclaw Strike. Ignored while a menu or the chat box has input focus.",
		de = "Schaltet die automatische Markierung aus und wieder ein, damit du Kapazitanz für den Akkordklauen-Schlag sparen kannst. Wird ignoriert, solange ein Menü oder der Chat den Eingabefokus hat.",
		fr = "Active et désactive le marquage automatique, pour conserver de la capacitance. Ignoré tant qu'un menu ou le chat a le focus de saisie.",
		["zh-cn"] = "开关自动标记，以便存下电容。当菜单或聊天框获得输入焦点时会被忽略。",
	},
	noo_buff_duration = {
		en = "Order Interval (Seconds)",
		de = "Befehlsintervall (Sekunden)",
		fr = "Intervalle d'ordre (secondes)",
		["zh-cn"] = "命令间隔（秒）",
	},
	noo_buff_duration_description = {
		en = "How long the Servo-Skull fire rate buff lasts, so orders are re-issued only once it lapses. Noospheric Command is 2 seconds; ordering sooner spends Capacitance on a buff that is already running. Use the pause key to bank charges for Chordclaw Strike.",
		de = "Wie lange der Feuerraten-Buff des Servo-Schädels anhält, damit Befehle erst nach dessen Ablauf erneut ergehen. Noosphärischer Befehl dauert 2 Sekunden; früher zu befehlen verbraucht Kapazitanz für einen bereits laufenden Buff. Mit der Pausentaste sparst du Ladungen für den Akkordklauen-Schlag.",
		fr = "Durée du bonus de cadence de tir du servo-crâne, afin que les ordres ne soient réémis qu'une fois expiré. L'Ordre noosphérique dure 2 secondes ; ordonner plus tôt dépense de la capacitance pour un bonus déjà actif. Utilisez la touche pause pour conserver des charges.",
		["zh-cn"] = "伺服颅骨射速增益的持续时间，使命令只在其失效后重新下达。灵知指令为2秒；提前下令会为已生效的增益浪费电容。使用暂停键可以存下充能。",
	},
	diagnostics = {
		en = "Diagnostics",
		de = "Diagnose",
		fr = "Diagnostics",
		["zh-cn"] = "诊断",
	},
	diagnostics_description = {
		en = "Logs the tag template the game picked and whether a companion was detected. Turn it on only when something looks wrong.",
		de = "Protokolliert die vom Spiel gewählte Markierungsvorlage und ob ein Begleiter erkannt wurde. Nur einschalten, wenn etwas nicht stimmt.",
		fr = "Journalise le modèle de marquage choisi par le jeu et si un compagnon a été détecté. À n'activer que si quelque chose cloche.",
		["zh-cn"] = "记录游戏选用的标记模板以及是否检测到同伴。仅在出现问题时开启。",
	},
	cd_description = {
		en = "Seconds between automatic tags. The game's own tag lasts 10s (25s for Veteran / companion orders), so a short cooldown re-pings the same target.",
		de = "Sekunden zwischen automatischen Markierungen. Die spieleigene Markierung hält 10s (25s für Veteran- und Begleiter-Befehle), eine kurze Abklingzeit markiert dasselbe Ziel also erneut.",
		fr = "Secondes entre deux marquages automatiques. Le marquage du jeu dure 10s (25s pour les ordres Vétéran et compagnon), un temps de recharge court remarque donc la même cible.",
		["zh-cn"] = "自动标记之间的秒数。游戏自带标记持续10秒（老兵与同伴命令为25秒），因此较短的冷却会重复标记同一目标。",
	},
	retag_same_target = {
		en = "Re-tag Same Target",
		de = "Gleiches Ziel erneut markieren",
		fr = "Re-marquer la même cible",
		["zh-cn"] = "重复标记同一目标",
	},
	retag_same_target_description = {
		en = "Refresh the tag on the enemy you are still aiming at once the cooldown expires. Off means the mod waits for a different target.",
		de = "Erneuert die Markierung am anvisierten Gegner, sobald die Abklingzeit abläuft. Aus bedeutet, der Mod wartet auf ein anderes Ziel.",
		fr = "Rafraîchit le marquage sur l'ennemi que vous visez encore une fois le temps de recharge écoulé. Désactivé, le mod attend une autre cible.",
		["zh-cn"] = "冷却结束后，为你仍在瞄准的敌人刷新标记。关闭时，模组会等待其他目标。",
	},
	filter_mode_description = {
		en = "Everything: any enemy the game allows, including trash, except enemy types set to Disabled. All Pingable: only the enemy types listed below. High Only: specials and disablers, nothing else. Specials + Elites: those plus gunners, maulers and the rest of the Medium tier. Custom: a checkbox per enemy type.",
		de = "Alles: jeder Gegner, den das Spiel zulässt, inklusive Kanonenfutter, außer auf Deaktiviert gesetzte Arten. Alle markierbaren: nur die unten aufgeführten Arten. Nur Hoch: Spezialeinheiten und Disabler, sonst nichts. Spezialeinheiten + Eliten: dazu Schützen, Mauler und der Rest der mittleren Stufe. Benutzerdefiniert: die Kontrollkästchen pro Gegnertyp.",
		fr = "Tout : tout ennemi autorisé par le jeu, y compris le menu fretin, sauf les types réglés sur Désactivé. Tous marquables : uniquement les types listés ci-dessous. Haute seulement : spéciaux et neutralisateurs, rien d'autre. Spéciaux + Élites : plus les tireurs, maraudeurs et le reste du palier moyen. Personnalisé : les cases par type d'ennemi.",
		["zh-cn"] = "全部：游戏允许标记的任何敌人，包括杂兵，但排除设为禁用的种类。所有可标记：仅限下方列出的种类。仅高：特殊敌人与控制型敌人，别无其他。特殊+精英：再加上枪手、重锤兵及其余中等级别。自定义：逐种敌人的复选框。",
	},
	manualoverride = {
		en = "Override Manual Tag",
		de = "Manuelles Taggen überschreiben",
		fr = "Remplacer le marquage manuel",
		["zh-cn"] = "覆盖手动标记",
	},
	manualoverride_description = {
		en = "Off means tagging an enemy by hand pauses the mod until that tag goes away, so your own call is not talked over. On means auto-tagging carries on regardless.",
		de = "Aus bedeutet, dass eine von Hand gesetzte Markierung den Mod pausiert, bis sie verschwindet, damit deine eigene Ansage nicht übertönt wird. An heißt, die automatische Markierung läuft weiter.",
		fr = "Désactivé, marquer un ennemi à la main met le mod en pause jusqu'à disparition de ce marquage, pour ne pas couvrir votre propre appel. Activé, le marquage automatique continue.",
		["zh-cn"] = "关闭时，手动标记敌人会让模组暂停，直到该标记消失，以免盖过你自己的呼叫。开启时，自动标记照常进行。",
	},
	refresh = {
		en = "Refresh Cooldown",
		de = "Abklingzeit erneuern",
		fr = "Rafraîchir le temps de recharge",
		["zh-cn"] = "刷新冷却",
	},
	refresh_description = {
		en = "Refreshes tag cooldown when tag expires or your tagged target dies.",
		de = "Erneuert die Markierungs-Abklingzeit, wenn die Markierung abläuft oder das markierte Ziel stirbt.",
		fr = "Rafraîchit le temps de recharge du marquage lorsque le marquage expire ou que votre cible marquée meurt.",
		["zh-cn"] = "当标记过期或标记目标死亡时刷新标记冷却。",
	},
	filter_mode = {
		en = "Enemy Filter Mode",
		de = "Feind-Filtermodus",
		fr = "Mode de filtrage des ennemis",
		["zh-cn"] = "敌人过滤模式",
	},
	filter_mode_everything = {
		en = "Everything",
		de = "Alles",
		fr = "Tout",
		["zh-cn"] = "全部",
	},
	filter_mode_all_pingable = {
		en = "All Pingable",
		de = "Alle markierbaren",
		fr = "Tous marquables",
		["zh-cn"] = "所有可标记",
	},
	filter_mode_high_priority = {
		en = "High Only",
		de = "Nur Hoch",
		fr = "Haute seulement",
		["zh-cn"] = "仅高",
	},
	filter_mode_specials_elites = {
		en = "Specials + Elites",
		de = "Spezialeinheiten + Eliten",
		fr = "Spéciaux + Élites",
		["zh-cn"] = "特殊+精英",
	},
	filter_mode_custom = {
		en = "Custom",
		de = "Benutzerdefiniert",
		fr = "Personnalisé",
		["zh-cn"] = "自定义",
	},
	priority_targeting = {
		en = "Priority Targeting",
		de = "Prioritäts-Zielen",
		fr = "Ciblage prioritaire",
		["zh-cn"] = "优先目标",
	},
	priority_targeting_description = {
		en = "Switch to a higher priority target automatically, without waiting for the cooldown: High > Medium > Low. This only ranks targets - the Enemy Filter Mode decides which tiers are eligible at all. Bosses sit at Medium, so a special outranks one.",
		de = "Wechselt automatisch zu einem höher priorisierten Ziel, ohne die Abklingzeit abzuwarten: Hoch > Mittel > Niedrig. Das ordnet nur die Ziele - welche Stufen überhaupt zählen, entscheidet der Feind-Filtermodus. Bosse stehen auf Mittel, eine Spezialeinheit hat also Vorrang.",
		fr = "Bascule automatiquement vers une cible de priorité supérieure sans attendre le temps de recharge : Haute > Moyenne > Basse. Ceci ne fait que classer les cibles - c'est le mode de filtrage qui décide des paliers éligibles. Les boss sont en Moyenne, un spécial passe donc devant.",
		["zh-cn"] = "无需等待冷却即可自动切换到更高优先级的目标：高 > 中 > 低。这只是为目标排序，具体哪些等级可被标记由敌人过滤模式决定。首领属于中等级，因此特殊敌人优先于首领。",
	},
	companion_attack_mode = {
		en = "Companion Attack Commands",
		de = "Begleiter-Angriffsbefehle",
		fr = "Commandes d'attaque du compagnon",
		["zh-cn"] = "同伴攻击命令",
	},
	companion_attack_mode_description = {
		en = "Double-press ping to send companion attack commands to targeted enemies.",
		de = "Doppelklick auf Markierung, um Begleiter-Angriffsbefehle an markierte Feinde zu senden.",
		fr = "Double-clic sur le marquage pour envoyer des commandes d'attaque du compagnon aux ennemis ciblés.",
		["zh-cn"] = "双击标记向目标敌人发送同伴攻击命令。",
	},
	debug_mode = {
		en = "Debug Mode",
		de = "Debug-Modus",
		fr = "Mode débogage",
		["zh-cn"] = "调试模式",
	},
	debug_mode_description = {
		en = "Shows tagged enemy names in chat for debugging.",
		de = "Zeigt markierte Feindnamen im Chat für Debugging.",
		fr = "Affiche les noms des ennemis marqués dans le chat pour le débogage.",
		["zh-cn"] = "在聊天中显示标记的敌人名称以进行调试。",
	},
	-- Priority level options
	priority_settings_header = {
		en = "Enemy Priority Settings",
		de = "Feind-Prioritäts-Einstellungen",
		fr = "Paramètres de priorité des ennemis",
		["zh-cn"] = "敌人优先级设置",
	},
	-- Tier names only, with no "Priority" suffix. The dropdown value box is
	-- narrow - roughly the settings column minus the label and the arrow button
	-- - and "Medium Priority" overflowed it, wrapping onto a second line and
	-- colliding with the row divider above and below. Every row these appear on
	-- is already named "<enemy type> Priority", so the suffix said nothing anyway.
	priority_high = {
		en = "High",
		de = "Hoch",
		fr = "Haute",
		["zh-cn"] = "高",
	},
	priority_medium = {
		en = "Medium",
		de = "Mittel",
		fr = "Moyenne",
		["zh-cn"] = "中",
	},
	priority_low = {
		en = "Low",
		de = "Niedrig",
		fr = "Basse",
		["zh-cn"] = "低",
	},
	priority_disabled = {
		en = "Disabled",
		de = "Deaktiviert",
		fr = "Désactivé",
		["zh-cn"] = "禁用",
	},
}


-- JPL-POLISH-MENU-OVERRIDES
local _jpl_pl = {
	["cd"] = "Czas odnowienia (sekundy)",
	["cd_description"] = "Liczba sekund między automatycznymi oznaczeniami. Oznaczenie gry trwa 10 s (25 s dla Veterana / rozkazów kompana), więc krótki czas odnowienia ponownie oznacza ten sam cel.",
	["companion_attack_mode"] = "Rozkazy ataku kompana",
	["companion_attack_mode_description"] = "Podwójne naciśnięcie pinga wysyła kompanowi rozkaz ataku na wskazanego przeciwnika.",
	["debug_mode"] = "Tryb debugowania",
	["debug_mode_description"] = "Pokazuje na czacie nazwy oznaczonych przeciwników na potrzeby diagnostyki.",
	["diagnostics"] = "Diagnostyka",
	["diagnostics_description"] = "Zapisuje do logu szablon oznaczenia wybrany przez grę oraz informację, czy wykryto kompana. Włączaj tylko wtedy, gdy coś działa nieprawidłowo.",
	["filter_mode"] = "Filtr przeciwników",
	["filter_mode_all_pingable"] = "Wszystkie oznaczalne",
	["filter_mode_custom"] = "Własne",
	["filter_mode_description"] = "Wszystko: każdy przeciwnik, którego gra pozwala oznaczyć, poza typami ustawionymi jako Wyłączone. Wszystkie oznaczalne: tylko typy przeciwników z listy poniżej. Tylko wysoki priorytet: specialiści i disablerzy. Specialiści + elity: dodatkowo gunnerzy, maulerzy i pozostała grupa średniego priorytetu. Własne: osobne ustawienie dla każdego typu przeciwnika.",
	["filter_mode_everything"] = "Wszystko",
	["filter_mode_high_priority"] = "Tylko wysoki priorytet",
	["filter_mode_specials_elites"] = "Specialiści + elity",
	["manualoverride"] = "Ignoruj ręczne oznaczenie",
	["manualoverride_description"] = "Wyłączone: ręczne oznaczenie przeciwnika wstrzymuje mod do chwili zniknięcia tego taga, dzięki czemu automat nie nadpisuje Twojego wskazania. Włączone: automatyczne oznaczanie działa dalej niezależnie.",
	["mod_description"] = "Automatycznie oznacza przeciwnika, na którego patrzysz, z limitem częstotliwości zapobiegającym spamowi.\\nTryb Survey przeszukuje ekran w poszukiwaniu najlepszego celu zamiast ograniczać się do celownika.",
	["mod_name"] = "Automatyczne oznaczanie - Survey",
	["noo_buff_duration"] = "Interwał rozkazu (sekundy)",
	["noo_buff_duration_description"] = "Czas działania premii szybkostrzelności Servo-Skulla, dzięki czemu rozkaz jest ponawiany dopiero po jej wygaśnięciu. Noospheric Command trwa 2 sekundy; wcześniejsze wydanie kolejnego rozkazu zużywa Capacitance na premię, która już działa. Użyj klawisza pauzy, aby zachować ładunki na Chordclaw Strike.",
	["pause_key"] = "Wstrzymaj automatyczne oznaczanie (klawisz)",
	["pause_key_description"] = "Włącza lub wyłącza automatyczne oznaczanie, aby można było zachować Capacitance na Chordclaw Strike. Ignorowane, gdy fokus wejścia ma menu lub okno czatu.",
	["priority_disabled"] = "Wyłączone",
	["priority_high"] = "Wysoki",
	["priority_low"] = "Niski",
	["priority_medium"] = "Średni",
	["priority_settings_header"] = "Priorytety przeciwników",
	["priority_targeting"] = "Wybór według priorytetu",
	["priority_targeting_description"] = "Automatycznie przełącza na cel o wyższym priorytecie bez czekania na czas odnowienia: Wysoki > Średni > Niski. To tylko kolejność celów - filtr przeciwników decyduje, które grupy w ogóle mogą zostać wybrane. Bossowie należą do średniego priorytetu, więc specialista ma przed nimi pierwszeństwo.",
	["refresh"] = "Odświeżaj czas odnowienia",
	["refresh_description"] = "Odświeża czas odnowienia oznaczenia po wygaśnięciu taga lub śmierci oznaczonego celu.",
	["retag_same_target"] = "Ponownie oznaczaj ten sam cel",
	["retag_same_target_description"] = "Odświeża oznaczenie przeciwnika, na którego nadal celujesz, po upływie czasu odnowienia. Po wyłączeniu mod czeka na inny cel.",
	["survey_interval"] = "Interwał Survey (sekundy)",
	["survey_interval_description"] = "Jak często przeszukiwane jest pole walki. Jest to skan wszystkich przeciwników w promieniu, dlatego celowo działa znacznie rzadziej niż zwykłe sprawdzanie celu pod celownikiem.",
	["survey_radius"] = "Promień Survey (metry)",
	["survey_radius_description"] = "Jak daleko wyszukuje tryb Survey. Liczą się tylko przeciwnicy widoczni na ekranie i w linii widzenia, więc duży promień zwykle bardziej obciąża wydajność niż zwiększa liczbę znajdowanych celów.",
	["tag_mode"] = "Tryb oznaczania",
	["tag_mode_classic"] = "Classic",
	["tag_mode_description"] = "Classic: oznacza ze stałym odstępem i swobodnie zmienia cel. Hound: blokuje się na celu aż do jego śmierci. Noospheric: taka sama blokada, ale z rytmem dopasowanym do premii szybkostrzelności Servo-Skulla. Źródło celu jest osobnym ustawieniem - patrz „Wybór celu”.",
	["tag_mode_hound"] = "Hound",
	["tag_mode_noospheric"] = "Noospheric",
	["targeting"] = "Wybór celu",
	["targeting_crosshair"] = "Celownik",
	["targeting_description"] = "Celownik: oznacza przeciwnika, na którego patrzysz. Survey: przeszukuje ekran za przeciwnikiem specjalnym, wybiera elitę, gdy żadnego nie widać, a gdy nie ma obu - wraca do celu pod celownikiem. Survey działa z każdym trybem oznaczania, więc Servo-Skull może otrzymać rozkaz ataku na najlepszy cel widoczny na ekranie, a nie tylko na ten pod celownikiem.",
	["targeting_survey"] = "Survey",
}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end
return localization
