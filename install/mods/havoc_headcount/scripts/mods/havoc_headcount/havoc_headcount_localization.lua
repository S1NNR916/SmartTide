return {
	mod_name = {
		en = "Havoc Headcount",
		pl = "Ochrona składu Havoc",
	},
	mod_description = {
		en = "Stops short-handed Havoc starts: asks for confirmation when you press play with fewer than 4 players, and auto-declines the mission prompt when the party is short.",
		pl = "Chroni przed przypadkowym startem Havoc w niepełnym składzie: host dostaje potwierdzenie przed startem, a członek drużyny może automatycznie odrzucić start, gdy brakuje graczy.",
	},
	min_players = {
		en = "Required Players",
		pl = "Wymagana liczba graczy",
	},
	min_players_description = {
		en = "Minimum party size before the guards trigger. 4 = full party.",
		pl = "Minimalna liczba graczy wymagana do startu bez ostrzeżenia. 4 = pełny skład.",
	},
	host_guard = {
		en = "Confirm Short-Handed Start (Host)",
		pl = "Potwierdzaj start w niepełnym składzie (host)",
	},
	host_guard_description = {
		en = "When you press the Havoc terminal play button with fewer players than required, asks for confirmation instead of starting silently. Resuming an already-running mission is never guarded.",
		pl = "Gdy jako host naciśniesz Start w terminalu Havoc przy zbyt małej liczbie graczy, mod poprosi o potwierdzenie zamiast uruchomić misję od razu. Wznowienie już rozpoczętej misji nie jest blokowane.",
	},
	member_auto_decline = {
		en = "Auto-Decline Short-Handed Votes (Member)",
		pl = "Automatycznie odrzucaj start w niepełnym składzie (członek)",
	},
	member_auto_decline_description = {
		en = "OFF by default: if enabled, declines Havoc start votes below the required party size. You can still vote manually with this disabled. Host confirmation remains separate.",
		pl = "Domyślnie wyłączone: jeśli włączysz, mod automatycznie odrzuci głosowanie Havoc przy zbyt małej liczbie graczy. Gdy wyłączone, głosujesz ręcznie. Ostrzeżenie hosta działa niezależnie.",
	},
	confirm_title = {
		en = "Start Short-Handed?",
		pl = "Rozpocząć w niepełnym składzie?",
	},
	confirm_desc = {
		en = "Only %d of %d players are in the party. Havoc has no backfill - the mission would run short-handed.",
		pl = "W drużynie jest tylko %d z %d wymaganych graczy. Havoc nie uzupełnia składu po rozpoczęciu - misja wystartuje w niepełnej drużynie.",
	},
	confirm_start_anyway = {
		en = "Start Anyway",
		pl = "Rozpocznij mimo to",
	},
	confirm_cancel = {
		en = "Cancel",
		pl = "Anuluj",
	},
	auto_decline_notification = {
		en = "Havoc Headcount: declined mission start - only %d of %d players in the party.",
		pl = "Start Havoc odrzucony - w drużynie jest tylko %d z %d wymaganych graczy.",
	},
}
