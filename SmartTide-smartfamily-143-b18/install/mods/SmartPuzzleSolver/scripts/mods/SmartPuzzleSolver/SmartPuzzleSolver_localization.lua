local l={mod_name={en="SmartPuzzleSolver",pl="SmartPuzzleSolver"},mod_description={en="Native puzzle input and active objective outlines. Manual input wins; no practice views.",pl="Natywne wejście zagadek i podświetlanie aktywnych celów. Ręczne wejście ma pierwszeństwo; bez treningu."}}
local names={
 scanner_diagnostics43={"Scanner state diagnostics","Diagnostyka stanu skanera","Log target state transitions only.","Loguje tylko zmiany stanu celow."},
 enable_mod_override={"Enable SmartPuzzleSolver","Włącz SmartPuzzleSolver","Enable native puzzle input and scanner assistance.","Włącza natywne wejście zagadek i pomoc skanera."},
 decode_symbols={"Decode Symbols","Dekodowanie symboli","Confirm in the native window and wait for replicated stage progress.","Potwierdza w natywnym oknie i czeka na zsynchronizowany etap."},
 decode_search={"Decode Search","Wyszukiwanie symboli","Navigate the native board and confirm only matching targets.","Porusza kursorem po natywnej planszy i potwierdza zgodne cele."},
 balance={"Balance","Równowaga","Control native movement using fresh position and velocity observations.","Steruje natywnym ruchem na podstawie świeżej pozycji i prędkości."},
 frequency={"Frequency","Częstotliwość","Align both native frequency axes and await stage confirmation.","Dopasowuje obie osie częstotliwości i oczekuje potwierdzenia etapu."},
 drill={"Drill","Wiercenie","Select native target, await scan and confirm.","Wybiera natywny cel, czeka na skan i potwierdza."},
 servo={"Servo-Skull priority","Priorytet serwoczaszki","Delegate exact decoder to SmartPetCommander; cancel local puzzle only after an owned native tag.","Przekazuje dokładny dekoder do SmartPetCommander; zamyka lokalną zagadkę dopiero po potwierdzeniu własnego natywnego tagu."},
 enable_world_scans={"Active scan targets","Aktywne cele skanowania","Highlight native active, unfinished scan targets.","Podświetla natywne aktywne, nieukończone cele skanowania."},
 world_scan_always_show={"Keep outlines when holstered","Podświetlenie po schowaniu","Keep active objectives visible without wielding the scanner.","Zachowuje podświetlenie aktywnych celów po schowaniu skanera."},
 world_scan_through_walls={"Show through walls","Widoczne przez ściany","Use native reversed-depth outline; otherwise check line of sight.","Używa natywnego podświetlenia przez ściany; inaczej sprawdza widoczność."},
 world_scan_color_red={"Outline red","Czerwony"},world_scan_color_green={"Outline green","Zielony"},world_scan_color_blue={"Outline blue","Niebieski"},
}
for k,v in pairs(names)do l[k]={en=v[1],pl=v[2]};if v[3]then l[k.."_desc"]={en=v[3],pl=v[4]}end end
return l
