-- Compact weapon tactical notes. Runtime text is player-facing only.
-- Canonical weapon_template IDs ensure per-mark precision; the grade engine is unchanged.
-- The assessment database is sourced from the separate developer audit (not loaded).
local profiles = {
    ["arc_rifle_p1_m1"] = {
        best = "Skupione grupy elit i porażanie kilku celów",
        adv = "Łańcuchowe wyładowania uderzają w pobliskich przeciwników. Świetnie łączy obrażenia z zakłócaniem ataków i premiami przeciw porażonym.",
        weak = "Nie zastąpi precyzyjnej broni przy zadaniach wymagających serii trafień w słabe punkty.",
        en = { best = "Groups of elites and shock-based builds", adv = "Arcing shocks punish clustered targets and enable electric synergies.", weak = "Less suited to isolated precision weakspot challenges." },
        class = {
            ["cryptic"] = "Voltaic Emitter i talenty przeciw porażonym celom wzmacniają zarówno nacisk, jak i kontrolę skupionych elit.",
        },
    },
    ["autogun_p1_m1"] = {
        best = "Krótkie serie przeciw strzelcom i specjalistom",
        adv = "Szybko reaguje na odkryte cele. Celuj w jednego strzelca, po czym od razu przenieś ogień na następnego.",
        weak = "Długie serie na bardzo odpornych przeciwników ustępują broniom z silniejszymi efektami po trafieniu.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["autogun_p1_m2"] = {
        best = "Utrzymywanie nacisku na strzelców",
        adv = "Powtarzalne trafienia pomagają wykańczać odsłoniętych przeciwników i uruchamiać efekty po trafieniu.",
        weak = "W gęstym zwarciu wymaga osłony albo szybkiej zmiany na broń do walki wręcz.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["autogun_p1_m3"] = {
        best = "Dynamiczne serie przeciw kilku strzelcom",
        adv = "Szybkie przełączanie między celami pozwala oczyścić sektor z odsłoniętych specjalistów.",
        weak = "Do twardego pancerza i bardzo gęstej hordy lepsza będzie broń z mocniejszym przebiciem lub efektem obszarowym.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["autogun_p2_m1"] = {
        best = "Zatrzymywanie nacierających lekkich przeciwników",
        adv = "Ogień z biodra pozwala szybko przerwać podejście grupy bez długiego przygotowania do celowania.",
        weak = "Rozrzut utrudnia precyzyjne wyeliminowanie dalekiego specjalisty.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["autogun_p2_m2"] = {
        best = "Walka w zwarciu i na krótkim dystansie",
        adv = "Mocne serie sprawdzają się, gdy grupa zbliża się z jednej strony.",
        weak = "Na większym dystansie kontrola rozrzutu staje się ważniejsza od szybkiego oddawania strzałów.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["autogun_p2_m3"] = {
        best = "Krótkie wymiany z lekkimi przeciwnikami",
        adv = "Ostrzał bez celowania pomaga odzyskać przestrzeń, gdy nie ma czasu na precyzyjną eliminację celu.",
        weak = "Traci skuteczność przeciw odległym specjalistom i mocno opancerzonym elitom.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["autogun_p3_m1"] = {
        best = "Pojedynczy specjalista na średnim dystansie",
        adv = "Celne strzały nagradzają szybkie wybranie najgroźniejszego celu.",
        weak = "Niewielka kontrola tłumu ogranicza wartość przy dużym naporze hordy.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["autogun_p3_m2"] = {
        best = "Selektywne eliminowanie strzelców",
        adv = "Wypatruj odkrytych celów i oddawaj krótkie, dokładne serie zamiast strzelać w tłum.",
        weak = "Przeciwnicy ukryci za grupą lub mocnym pancerzem wymagają lepszego ustawienia.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["autogun_p3_m3"] = {
        best = "Precyzyjny ostrzał wybranej elity",
        adv = "Nadaje się do spokojnego wybierania odległych zagrożeń bez przyciągania całej grupy w zwarcie.",
        weak = "Nie oferuje kontroli tłumu typowej dla broni obszarowych.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["autopistol_p1_m1"] = {
        best = "Hive Scum: Shredder - krótki kontrolowany ogień",
        adv = "Dobrze nadaje się do eliminowania pojedynczych specjalistów i szybkiego powrotu do walka wręcz",
        weak = "Wymaga utrzymania linii ognia; nie zastępuje kontroli zwarcia po podejściu przeciwników",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["bolter_p1_m1"] = {
        best = "Elity stojące w linii i nagłe zagrożenia",
        adv = "Mocne pociski pomagają przełamać natarcie kilku niebezpiecznych przeciwników ustawionych jeden za drugim.",
        weak = "W ciasnym zwarciu wyciąganie i prowadzenie ciężkiej broni zabiera cenne sekundy.",
        en = { best = "Dangerous specialists and armored targets", adv = "Heavy direct hits can interrupt or finish priority enemies.", weak = "Do not waste the attack window on scattered minor threats." },
    },
    ["bolter_p1_m2"] = {
        best = "Pojedyncze twarde elity i osłona odwrotu",
        adv = "Silne trafienia pozwalają zatrzymać priorytetowy cel, zanim dojdzie do zespołu.",
        weak = "Nie jest wygodnym narzędziem do nieustannego zdejmowania drobnych przeciwników.",
        en = { best = "Dangerous specialists and armored targets", adv = "Heavy direct hits can interrupt or finish priority enemies.", weak = "Do not waste the attack window on scattered minor threats." },
    },
    ["boltpistol_p1_m1"] = {
        best = "Szybkie przerwanie ataku grupy",
        adv = "Eksplozja pozwala zachwiać pobliskich przeciwników i otworzyć drogę do kolejnego ciosu.",
        weak = "Najwięcej zyskuje na celach skupionych blisko siebie.",
        en = { best = "Stopping a group around a dangerous specialist", adv = "Explosive impact adds disruption beyond the direct hit.", weak = "Aim for valuable clustered threats to use the blast well." },
        class = {
            ["adamant"] = "Eksplozja ułatwia psu zaatakowanie konkretnego celu, kiedy pozostali przeciwnicy są zachwiani.",
            ["veteran"] = "Dobrze uzupełnia build granatowy i szybkie przejście do walki wręcz.",
            ["zealot"] = "Przerwij atak specjalisty, po czym wróć do walki Crusherem lub Thunder Hammerem.",
        },
    },
    ["boltpistol_p1_m2"] = {
        best = "Precyzyjne dobicie ważnego specjalisty",
        adv = "Bardziej skupione trafienie nagradza pewny strzał w pojedynczy cel.",
        weak = "Słabiej rozprasza grupę od odmiany z silniejszym efektem wybuchu.",
        en = { best = "Direct precision against high-value targets", adv = "The focused hitscan profile rewards a clean shot at the intended elite.", weak = "Less crowd disruption than the explosive variant." },
        class = {
            ["adamant"] = "Celny strzał pomaga osłabić przeciwnika, zanim dopadnie go Cyber-Mastiff.",
            ["veteran"] = "Uzupełnia build nastawiony na szybką egzekucję ważnych celów.",
            ["zealot"] = "Korzystny jako dodatkowa broń do eliminacji specjalistów przed wejściem w zwarcie.",
        },
    },
    ["chainaxe_p1_m1"] = {
        best = "Kontrola grupy i dobijanie izolowanych elit",
        adv = "Szerokie ciężkie cięcia pomagają odeprzeć tłum, a aktywowany atak służy do rozszarpania wybranego celu.",
        weak = "Podczas piłowania jesteś na chwilę związany animacją; najpierw zabezpiecz otoczenie.",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["chainaxe_p1_m2"] = {
        best = "Rozszarpywanie opancerzonych elit",
        adv = "Ciężkie ciosy skupiają siłę na pierwszym celu. Użyj aktywacji po przerwaniu ataku przeciwnika.",
        weak = "Długie animacje są ryzykowne, gdy kilku wrogów atakuje jednocześnie.",
        en = { best = "Mixed melee encounters", adv = "Focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["chainsword_2h_p1_m1"] = {
        best = "Zealot: aktywowane piłowanie jednej mocnej elity",
        adv = "Tigrus Mk III ma ciężkie szerokie cięcie → punktowy cios oraz mieszane lekkie. Szukaj bezpiecznego momentu na rozszarpanie celu",
        weak = "Animacja może unieruchomić postać w najgorszym momencie",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["chainsword_2h_p1_m2"] = {
        best = "Zealot: bezpośrednie ciosy ciężki atak w elity",
        adv = "Tigrus Mk XV ma dwa ciężkie punktowy cios i lekkie o charakterze cios obezwładniający. Lepszy kierunek do serii mocnych trafień po ustabilizowaniu tłumu",
        weak = "Mniejsza liczba czystych lekkich ciosów przecinających hordę",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["chainsword_p1_m1"] = {
        best = "Chainsword Mk IV: wycinanie hordy plus specjalne piłowanie",
        adv = "Ciężki atak szerokie cięcie pomagają oczyścić bezpośrednie otoczenie aktywacja pozwala rozebrać pojedynczy cel",
        weak = "Długie piłowanie jest ryzykowne, a sama broń ma mniejszą kontrolę tłumu niż topowe warianty",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["chainsword_p1_m2"] = {
        best = "Chainsword Mk XIIIg: punktowe ciężki atak",
        adv = "Dwa ciężkie punktowy cios pozwalają skupić obrażenia na jednym celu, a lekka sekwencja zawiera więcej szerokich cięć",
        weak = "Przy zbyt wielu Ragerach ryzyko przyklejonej animacji nadal wysokie",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combataxe_p1_m1"] = {
        best = "Krytyczne ciosy w elity i mocny pancerz",
        adv = "Proste uderzenia pozwalają utrzymać rytm i celować w słabe punkty bez złożonej kombinacji.",
        weak = "W otoczeniu wielu napastników potrzebujesz uników między uderzeniami.",
        en = { best = "Mixed melee encounters", adv = "Focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combataxe_p1_m2"] = {
        best = "Bezpieczne pojedyncze uderzenia w zwarciu",
        adv = "Mocne, czytelne ciosy i zachwianie pomagają zatrzymać zbliżającą się elitę.",
        weak = "Nie skaluje obrażeń krytycznych tak korzystnie jak bardziej ofensywne odmiany topora.",
        en = { best = "Mixed melee encounters", adv = "Focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combataxe_p1_m3"] = {
        best = "Punktowe ciężkie trafienia w pancerz",
        adv = "Dłuższy zestaw ataków pozwala wybrać mocny cios na pojedynczy, odsłonięty cel.",
        weak = "Sekwencja wymaga więcej kontroli niż prosty rytm szybkich uderzeń.",
        en = { best = "Mixed melee encounters", adv = "Focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combataxe_p2_m1"] = {
        best = "Szybkie uderzenia krytyczne",
        adv = "Sprawne, punktowe ciosy pozwalają zachować tempo podczas walki z elitą.",
        weak = "Nie daje tak dużego efektu obszarowego jak bronie do szerokiego omiatania hordy.",
        en = { best = "Mixed melee encounters", adv = "Focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combataxe_p2_m2"] = {
        best = "Krótkie kombinacje i mocny finisher",
        adv = "Szybkie uderzenia można połączyć z ciężkim ciosem, gdy przeciwnik otworzy gardę.",
        weak = "Trzeba pilnować rytmu, by nie utknąć w niewłaściwej części kombinacji.",
        en = { best = "Mixed melee encounters", adv = "Focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combataxe_p2_m3"] = {
        best = "Krytyczne trafienia i szybka egzekucja elit",
        adv = "Szybkie lekkie ciosy płynnie przechodzą w precyzyjne ciężkie uderzenie w słaby punkt.",
        weak = "Szeroka, gęsta horda wymaga częstszego unikania i zmiany pozycji.",
        en = { best = "Mixed melee encounters", adv = "Focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combataxe_p3_m1"] = {
        best = "Veteran: łopata do podstawowej obrony",
        adv = "Mk I ma nieaktywowaną akcję specjalną i proste lekkie ciosy, dzięki czemu nadaje się do taniego utrzymania dystansu od hordy",
        weak = "Nie jest konkurencyjnym burstem przeciw twardemu Carapace",
        en = { best = "Mixed melee encounters", adv = "Focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combataxe_p3_m2"] = {
        best = "Veteran: składana łopata do punktowego uderzenia",
        adv = "Mk III ma aktywowany, składany tryb użyj go do pojedynczego celu po wypracowaniu bezpiecznego okna",
        weak = "Przełączenie narzędzia wydłuża reakcję na nagły napór",
        en = { best = "Mixed melee encounters", adv = "Focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combataxe_p3_m3"] = {
        best = "Veteran: składana łopata do mocniejszego trafienia",
        adv = "Mk VII również ma aktywację porównuj ciężkie profile i szybkość łańcucha z Mk III, zamiast zakładać identyczny finisher",
        weak = "To broń użytkowa, nie domyślny wybór pod boss DPS",
        en = { best = "Mixed melee encounters", adv = "Focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combatknife_p1_m1"] = {
        best = "Elity, specjaliści, samotny opancerzony wróg",
        adv = "Oba ciężkie ciosy są punktowe (punktowy cios) to wygodny wariant do celnych trafień w słaby punkt i szybkiego wycofania",
        weak = "Gorzej niż Mk VI nadaje się do zamiatania grup ciężkimi atakami",
        en = { best = "Armored elites, specialists and isolated targets", adv = "Both heavy attacks are focused stabs. Aim at weakspots, then dodge out before the enemy can retaliate.", weak = "Less sweeping control against groups than Mk VI." },
        class = {
            ["broker"] = "Punktowe ciężkie trafienia dobrze wykorzystują krótkie okno wzmocnienia Hyperviolence.",
            ["cryptic"] = "Krytyczne trafienie może porazić pierwszy cel przy odpowiednim talencie, łącząc precyzję noża z elektryczną kontrolą.",
            ["veteran"] = "Dobrze służy do błyskawicznego dobicia elity między seriami z Recon Lasguna lub Plasmy.",
            ["zealot"] = "Wykorzystuje premie do krytyków, uników i ataków w słaby punkt podczas krótkich wejść w zwarcie.",
        },
    },
    ["combatknife_p1_m2"] = {
        best = "Hordy z pojedynczymi elitami w środku",
        adv = "Dwa ciężkie ciosy są szerokie (szerokie cięcie), trzeci punktowy (punktowy cios). Czyść tłum pierwszymi zamachami, a potem dobij cel trzecim",
        weak = "Wymaga prowadzenia sekwencji Mk III daje bardziej bezpośredni punktowy ciężki atak",
        en = { best = "Hordes with elites mixed into the pack", adv = "Two broad heavy sweeps lead into a focused finishing strike. Keep pressure on the crowd, then isolate the priority target.", weak = "The three-part heavy sequence needs deliberate timing; Mk III stabs more directly." },
        class = {
            ["broker"] = "Szerokie ciężkie ataki pozwalają naciskać na grupę, ale nie zastępują punktowej egzekucji Mk III.",
            ["cryptic"] = "Dwa szerokie ciężkie cięcia zwiększają kontrolę hordy; elektryzujący krytyk działa na pierwszy trafiony cel.",
            ["veteran"] = "Ułatwia szybkie odparcie hordy i powrót do broni palnej bez przedłużonej walki wręcz.",
            ["zealot"] = "Szerokie cięcia wspierają szybkie zdobywanie kolejnych trafień przy talentach do krytyków i uników.",
        },
    },
    ["combatsword_p1_m1"] = {
        best = "Parry i horda blisko postaci",
        adv = "Devil’s Claw Mk I ma szerokie ciężkie i mieszane lekkie cięcia po skutecznym parry możesz nie przerywać kontroli nad grupą",
        weak = "Do punktowego ciężki atak na elitę Mk IV daje inny pierwszy cios",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combatsword_p1_m2"] = {
        best = "Parry oraz szybkie dobicie pojedynczej elity",
        adv = "Devil’s Claw Mk IV zaczyna ciężki atak uderzeniem punktowy cios, a potem przechodzi w szerokie cięcie. Zwykłe lekkie cięcia są szerokie",
        weak = "Wymaga doboru ataku do sytuacji, zamiast założenia, że każdy zamach przecina hordę",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combatsword_p1_m3"] = {
        best = "Mieszane starcia: pojedynczy cel i grupa",
        adv = "Devil’s Claw Mk VII ma ciężki atak szerokie cięcie → punktowy cios, czyli najpierw odsunięcie kilku celów, potem punktowe dobicie",
        weak = "Przy jednym grubym celu Mk IV uderza punktowo już pierwszym ciężki atak",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combatsword_p2_m1"] = {
        best = "Szerokie cięcia w lekko opancerzoną hordę",
        adv = "Łatwo utrzymać kilka celów w zasięgu jednego zamachu, co pomaga odcinać napierającą grupę.",
        weak = "Mocny pancerz wymaga wsparcia innej broni lub talentów zwiększających przebicie.",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combatsword_p2_m2"] = {
        best = "Kontrola szerokiego frontu",
        adv = "Płynne cięcia pomagają utrzymać dystans od kilku przeciwników naraz.",
        weak = "Przeciw ciężkim elitom nie zapewnia szybkiego pojedynczego trafienia.",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combatsword_p2_m3"] = {
        best = "Wygodne czyszczenie hordy",
        adv = "Prosta sekwencja szerokich cięć wybacza błędy rytmu i umożliwia nieprzerwane utrzymywanie przestrzeni.",
        weak = "Słabiej radzi sobie z grubym pancerzem i bossami.",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["combatsword_p3_m1"] = {
        best = "Dueling Sword Mk II: elita i tłum",
        adv = "Ciężki atak łączy punktowy cios z szerokie cięcie łatwiej przejść z wbicia ostrza w elitę do odsunięcia małej grupy",
        weak = "Wymaga opanowania ciężkiego wariantu, Mk IV jest bardziej punktowy",
        en = { best = "Precision duels against armored elites", adv = "A focused thrust is effective on weakspots without giving up fast disengages.", weak = "A clean hit matters more than broad horde coverage." },
        class = {
            ["psyker"] = "Mieszane cięcia mogą bronić przestrzeni podczas przerw między czarami.",
            ["veteran"] = "Szybka reakcja na przeciwników podchodzących pod lufę.",
            ["zealot"] = "Mobilna alternatywa dla wolnych broni wymagających długiego przygotowania.",
        },
    },
    ["combatsword_p3_m2"] = {
        best = "Dueling Sword Mk IV: precyzyjne stabby",
        adv = "Dwa ciężkie punktowy cios i szybkie lekkie szybki cios. Dobry do słabych punktów opancerzonych elit oraz krytycznych celnych trafień",
        weak = "Wymaga bliskiego dystansu, nie zastąpi dużego AoE do hordy",
        en = { best = "Mixed targets with mobility", adv = "Alternate sweeps and thrusts according to the threat in front of you.", weak = "The attack sequence needs more input control." },
        class = {
            ["psyker"] = "Punktowe ciosy uzupełniają staff obszarowy przeciw opancerzonej elicie.",
            ["veteran"] = "Szybkie trafienie w słaby punkt podczas zamiany broni.",
            ["zealot"] = "Talenty do krytyków i uników wspierają agresywne starcia z elitami.",
        },
    },
    ["combatsword_p3_m3"] = {
        best = "Mobilne starcia z opancerzonymi elitami",
        adv = "Szybka zmiana pozycji i precyzyjne ciosy pomagają wykorzystać krótkie okna bezpiecznego ataku.",
        weak = "Wymaga wprawnego prowadzenia ataków ciężkich i uników.",
        en = { best = "Mobile melee around dangerous elites", adv = "Long dodges and positioning help you survive while looking for openings.", weak = "Less straightforward focused burst than the stab-oriented mark." },
        class = {
            ["psyker"] = "Mobilność ułatwia utrzymanie bezpiecznego dystansu między czarami.",
            ["veteran"] = "Sprawdza się w krótkich wejściach do zwarcia między seriami.",
            ["zealot"] = "Ruch i uniki dają miejsce do szukania trafień w słaby punkt.",
        },
    },
    ["crowbar_p1_m1"] = {
        best = "Hive Scum: powolne dobicie odosobnionej elity",
        adv = "Enginseer’s Crowbar potrafi mocno przytrzymać cel, ale wymaga czasu na animację i traci mobilność",
        weak = "W gęstej walce H40 łatwo zginąć podczas przyklejenia do przeciwnika",
        en = { best = "Mixed melee encounters", adv = "Focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["dual_autopistols_p1_m1"] = {
        best = "Hive Scum: szybkie dwuręczne serie",
        adv = "Zbieraj bonusy trafień w trakcie wejścia w grupę",
        weak = "Wymaga utrzymania linii ognia; nie zastępuje kontroli zwarcia po podejściu przeciwników",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["dual_shivs_p1_m1"] = {
        best = "Elity, bossowie i mobilny Hive Scum",
        adv = "Ciężkie ciosy skupiają się na pierwszym celu",
        weak = "Wymaga kontaktu z celem i korzystania z premii krytycznych, zamiast samego bezmyślnego spamu",
        en = { best = "Mixed melee encounters", adv = "Focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
        class = {
            ["broker"] = "Hyperviolence nagradza szybkie punktowe trafienia w elitę i natychmiastowe wycofanie.",
        },
    },
    ["dual_shivs_p1_m2"] = {
        best = "Lekkie hordy i zadawanie wielu trafień",
        adv = "Ciężka sekwencja zmienia się na dwa zamachy szerokie cięcie, co ułatwia zahaczanie kilku celów",
        weak = "Rezygnuje z dwóch ciężkich uderzeń punktowy cios Mk I, więc jest wyraźnie słabszym wyborem do egzekucji elit",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
        class = {
            ["broker"] = "Szerokie cięcia są wygodniejsze przeciw hordzie, ale mniej korzystne do zabicia jednego mocnego celu.",
        },
    },
    ["dual_stubpistols_p1_m1"] = {
        best = "Hive Scum: dwie precyzyjniejsze spluwy",
        adv = "Dobra broń uzupełniająca szybkie walka wręcz",
        weak = "Nie zapewnia tyle stałego DPS w hordzie co mocniejsza rodzina dystansowy",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["flamer_p1_m1"] = {
        best = "Zealot: strefowe zniszczenie wielkiej hordy",
        adv = "Flamer jest narzędziem na moment zgrupowania elit: przygotuj strumień, utrzymuj go na napierającej fali, wykorzystuj Burn i zachwianie",
        weak = "Wysoki koszt czasu wyjęcia broni i brak precyzji na daleki dystans",
        en = { best = "Packed hordes and persistent fire damage", adv = "Area pressure applies burning effects to several nearby enemies.", weak = "Limited reach against distant priority targets." },
    },
    ["forcestaff_p1_m1"] = {
        best = "Psyker: Voidblast - potężny zachwianie AoE",
        adv = "Atak obszarowy pozwala przewracać nacierających wrogów i wypracowywać miejsce dla drużyny. Nadzoruj celowanie w środek skupiska",
        weak = "Mniejszy sens przy pojedynczym celu daleko poza zasięgiem eksplozji",
        en = { best = "Dense hordes and stagger control", adv = "Area attacks stagger dangerous groups and make room for allies.", weak = "Keep enemies within the blast zone." },
        class = {
            ["psyker"] = "Talenty wzmacniające obrażenia warp i kontrolę pomagają oczyścić pole przed kolejnym atakiem obszarowym.",
        },
    },
    ["forcestaff_p2_m1"] = {
        best = "Psyker: ogień na gęstą hordę i elity",
        adv = "Inferno Staff nakłada długotrwałe efekty pożaru w obszarze. Używaj, gdy przeciwnicy są stłoczeni utrzymywanie płomieni może zastąpić zwykłe strzelanie",
        weak = "W zamian traci narzędzie do szybkiego zdejmowania odległego snajpera",
        en = { best = "Packed hordes and persistent fire damage", adv = "Area pressure applies burning effects to several nearby enemies.", weak = "Limited reach against distant priority targets." },
        class = {
            ["psyker"] = "Soulblaze wzmacnia walkę z zatłoczoną falą, gdy melee służy głównie do obrony przed bliskim zagrożeniem.",
        },
    },
    ["forcestaff_p3_m1"] = {
        best = "Psyker: Shock, przerywanie ataków i bezpieczny obrażenia dystansowe",
        adv = "Electrokinetic Staff atakuje elektrycznością i pomaga trzymać specjalistów lub elity poza walką. Mocny wybór pod stabilizację H40",
        weak = "Ważna jest kolejność ładowania i łańcuchowania nie każde trafienie oznacza identyczne obrażenia",
        en = { best = "Shock control against elite targets", adv = "Electric effects stop enemy attacks and open windows for allies.", weak = "Best results require deliberate target choices." },
        class = {
            ["psyker"] = "Wykorzystuj porażenia do przerywania groźnych animacji i zapewnienia miejsca na kolejne czary.",
        },
    },
    ["forcestaff_p4_m1"] = {
        best = "Psyker: Voidstrike - liniowy atak przez grupę",
        adv = "Ładowana kula przechodzi przez cele ustawione w jednej osi. Dobra, gdy potrafisz grupować wrogów w wąskim przejściu",
        weak = "Przeciw rozproszonym falom Voidblast/Inferno zwykle łatwiej wykorzystają całą powierzchnię starcia",
        en = { best = "Targets lined up in corridors", adv = "A charged projectile passes through enemies in a straight line.", weak = "Wide groups are less efficiently covered than with area attacks." },
        class = {
            ["psyker"] = "Premie do ataków warp wspierają czyszczenie wąskich przejść i linii przeciwników.",
        },
    },
    ["forcesword_2h_p1_m1"] = {
        best = "Czyszczenie hordy z mocnym trafieniem elity",
        adv = "Covenant Mk VI łączy trzy lekkie szerokie cięcie z finiszującym punktowy cios ciężkie ciosy są punktowe, a specjalna akcja przygotowuje magiczne cięcie",
        weak = "Wymaga zarządzania ładowaniem fali i zagrożeniami podchodzącymi z boku",
        en = { best = "Cutting through hordes and protecting a Psyker", adv = "Sweeping force attacks and a warp wave can clear several targets in one engagement.", weak = "Watch the sides while building up the empowered attack." },
    },
    ["forcesword_2h_p1_m2"] = {
        best = "Szerokie przejście przez hordę i zadawanie warp-obrażeń",
        adv = "Covenant Mk VIII ma same lekkie szerokie cięcie, a ciężkie zaczynają się od szerokie cięcie przed dwoma punktowymi uderzeniami",
        weak = "Do pojedynczego celu Mk VI oferuje prostszą ciężką sekwencję",
        en = { best = "A powerful focus hit within a mixed melee", adv = "The heavy-attack sequence offers a more direct way to finish a dangerous target.", weak = "Timing and spacing remain critical when enemies converge." },
    },
    ["forcesword_p1_m1"] = {
        best = "Psyker: ogólna obrona i czyszczenie bliskiej strefy",
        adv = "Obscurus Mk II ma ciężkie punktowy cios → szerokie cięcie i specjalną aktywację. To wariant mieszany, ale bez wyraźnej przewagi w dwóch wyspecjalizowanych rolach",
        weak = "Do celu pojedynczego Deimos, a do hordy Illisi zwykle lepiej pasują do swoich zadań",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["forcesword_p1_m2"] = {
        best = "Psyker: Crusher i słaby punkt na jednej elicie",
        adv = "Deimos Mk IV ma dwa ciężkie punktowy cios, co ułatwia mocny punktowy atak. Dobry jako zapasowe walka wręcz dla caster Psykera",
        weak = "Do szerokiego oczyszczania grup Illisi ma ciężką sekwencję szerokie cięcie",
        en = { best = "Mixed melee encounters", adv = "Focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
        class = {
            ["psyker"] = "Dobry na pojedynczą opancerzoną elitę, kiedy główna broń czyści hordę obszarowo.",
        },
    },
    ["forcesword_p1_m3"] = {
        best = "Psyker: czyszczenie hordy i obrona w zwartym tłumie",
        adv = "Illisi Mk V ma dwa ciężkie szerokie cięcie, a aktywowany ciężki atak używa profilu cleave odsuwa i rani kilka lekkich celów",
        weak = "Na pojedynczym bardzo twardym celu Deimos będzie prostszym narzędziem",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
        class = {
            ["psyker"] = "Uzupełnia czary dystansowe o szerokie uderzenia przeciw przeciwnikom, którzy podejdą zbyt blisko.",
        },
    },
    ["galvanic_rifle_p1_m1"] = {
        best = "Skitarius: eliminacja specjalisty z dystansu i słaby punkt",
        adv = "Graj z dobrym kątem na głowę i selekcjonuj cele",
        weak = "Nietrafiony strzał kosztuje dużo więcej niż przy ciągłym ogniu Arc Rifle",
        en = { best = "Priority targets at range", adv = "Precision shots reward weakspot accuracy and careful target selection.", weak = "Less forgiving when shots miss weakspots." },
        class = {
            ["cryptic"] = "Łącz z talentami premiującymi celne trafienia; zostaw Arc Rifle buildom nastawionym na łańcuchowe porażenia.",
        },
    },
    ["lasgun_p1_m1"] = {
        best = "Eliminowanie odkrytych strzelców",
        adv = "Celne trafienia pozwalają zdejmować zagrożenia, zanim podejdą do zespołu.",
        weak = "Nie zastąpi szybkiej broni obszarowej podczas gęstej hordy.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["lasgun_p1_m2"] = {
        best = "Seria dokładnych trafień na dystansie",
        adv = "Powtarzalny rytm strzałów sprawdza się przy wyłapywaniu pojedynczych specjalistów.",
        weak = "Gdy przeciwnicy podejdą pod lufę, lepiej przejść do walki wręcz.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["lasgun_p1_m3"] = {
        best = "Mocniejsze trafienia w odległe elity",
        adv = "Wybieraj odkryte cele i skupiaj strzały na słabych punktach.",
        weak = "Wielu napastników rozrzuconych po całym pomieszczeniu może spowolnić eliminację.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["lasgun_p2_m1"] = {
        best = "Ładowany strzał w słaby punkt",
        adv = "Mocny, przygotowany strzał nagradza celność. Bagnet pomaga odepchnąć zagrożenie, które podejdzie zbyt blisko.",
        weak = "Pudło po długim ładowaniu mocno obniża tempo walki.",
        en = { best = "Long-range charged weakspot eliminations", adv = "A charged precision shot rewards preparation; the bayonet is a fallback in close quarters.", weak = "Charging while surrounded can forfeit safe positioning." },
    },
    ["lasgun_p2_m2"] = {
        best = "Precyzyjny ostrzał twardych specjalistów",
        adv = "Zachowaj rytm ładowania i wybierz cel, którego trafienie natychmiast przerywa zagrożenie.",
        weak = "Zbyt długie celowanie pozostawia postać bezbronną od boku.",
        en = { best = "Deliberate charged shots against priority targets", adv = "Use the charge cadence to reach clean kill thresholds on elites rather than rushing a volley.", weak = "Missing a charged shot sacrifices a long attack window." },
    },
    ["lasgun_p2_m3"] = {
        best = "Ciężkie ładowane trafienia",
        adv = "Sprawdza się w kontrolowanej walce na dystansie, gdy można przygotować uderzenie w słaby punkt.",
        weak = "W chaotycznym zwarciu trudno uzyskać pełną wartość ładowania.",
        en = { best = "Heavy precision shooting with a distinct timing", adv = "This mark rewards a carefully timed charged impact on the intended weakspot.", weak = "Requires more setup than rapid-fire options." },
    },
    ["lasgun_p3_m1"] = {
        best = "Długie serie przeciw grupom elit",
        adv = "Szybkie kolejne trafienia wzmacniają talenty uruchamiane strzałami i ułatwiają nakładanie osłabień.",
        weak = "W trakcie ostrzału pilnuj boków i nie zostawaj w jednym miejscu.",
        en = { best = "Flexible sustained fire into multiple targets", adv = "Balanced Recon pattern supports rapid on-hit effects and straightforward target switching.", weak = "Stay mobile: continuous fire can leave your flank exposed." },
        class = {
            ["veteran"] = "Shock Trooper, Onslaught i efekty po krytykach wzmacniają długie serie przeciw opancerzonym elitom.",
        },
    },
    ["lasgun_p3_m2"] = {
        best = "Ciągły ostrzał i efekty po trafieniu",
        adv = "Szybki rytm trafień dobrze współpracuje z premiami do krytyków i nakładaniem statusów.",
        weak = "Pojedyncze trafienie ma mniejszą siłę niż cięższy wariant.",
        en = { best = "Sustained fire with frequent on-hit effects", adv = "Fast Recon hits keep critical and burn effects active across successive enemies.", weak = "Continuous pressure depends on consistent target tracking." },
        class = {
            ["veteran"] = "Szybkie trafienia pomagają utrzymać Onslaught i Infernus; wybieraj, gdy liczy się częstotliwość aktywacji.",
        },
    },
    ["lasgun_p3_m3"] = {
        best = "Silniejsze trafienia w elity",
        adv = "Cięższy rytm pozwala skupić obrażenia na wybranym przeciwniku, bez rezygnacji z serii.",
        weak = "Mniej trafień w tym samym czasie oznacza wolniejsze nakładanie efektów po trafieniu.",
        en = { best = "Higher impact hits on elites", adv = "The heavier Recon hit pattern favors strong damage per connection over pure hit frequency.", weak = "Less forgiving when bursts miss or enemies spread apart." },
        class = {
            ["veteran"] = "Korzysta z tych samych talentów do osłabiania pancerza, ale lepiej nadaje się do skupienia ognia na elicie.",
        },
    },
    ["laspistol_p1_m1"] = {
        best = "Szybkie dobijanie specjalistów w ruchu",
        adv = "Lekka obsługa pomaga trafić przeciwnika podczas wycofywania się z zwarcia.",
        weak = "Nie jest narzędziem do zatrzymywania całej hordy.",
        en = { best = "Quick specialist cleanup while moving", adv = "Fast shots and light handling help stay mobile between melee exchanges.", weak = "Best as a complementary weapon rather than crowd control." },
    },
    ["laspistol_p1_m3"] = {
        best = "Mocniejsze punktowe trafienia",
        adv = "Wygodny wybór do wykańczania elity po krótkim podejściu i zmianie broni.",
        weak = "Ma ograniczoną kontrolę grup w porównaniu z bronią obszarową.",
        en = { best = "A stronger focused pistol hit", adv = "Choose the firing rhythm for a deliberate elite finisher instead of continuous suppression.", weak = "Less suitable for covering large dispersed groups." },
    },
    ["needlepistol_p1_m1"] = {
        best = "Nakładanie toksyn na kilka celów",
        adv = "Trafienia i efekt specjalny pozwalają rozprowadzać truciznę przed wejściem w zwarcie.",
        weak = "Największe korzyści przynosi połączenie z talentami wykorzystującymi toksyny.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
        class = {
            ["broker"] = "Efekty Toxin dobrze przygotowują elitę na dobicie bronią melee.",
        },
    },
    ["needlepistol_p1_m2"] = {
        best = "Osłabianie wybranego celu toksyną",
        adv = "Odrębny wariant trucizny sprzyja krótkim wymianom z elitami, które mają zostać dobite w zwarciu.",
        weak = "Nie służy do szybkiego zdejmowania odległych specjalistów jednym trafieniem.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
        class = {
            ["broker"] = "Talenty związane z toksynami zwiększają wartość szybkiej zmiany na melee po ostrzale.",
        },
    },
    ["needlepistol_p1_m3"] = {
        best = "Łączenie trucizny z ciosami w zwarciu",
        adv = "Nakłada własny efekt toksyny. Dobierz moment zmiany broni, aby maksymalnie wykorzystać osłabienie przeciwnika.",
        weak = "Ograniczony bez wsparcia talentów wzmacniających obrażenia od toksyn.",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
        class = {
            ["broker"] = "Wykorzystuj osłabienie trucizną przed aktywacją wzmocnienia Stimm.",
        },
    },
    ["ogryn_club_p1_m1"] = {
        best = "Ogryn: szybka łopata do podstawowego czyszczenia",
        adv = "Brute-Brainer Mk III ma zwykłą akcję specjalną bez składania. Wybierz, kiedy chcesz utrzymać miejsce w hordzie bez wolnych przełączeń",
        weak = "Potencjał wobec opancerzonych elit ograniczony",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_club_p1_m2"] = {
        best = "Ogryn: składana łopata i celny ciężki atak",
        adv = "Brute-Brainer Mk XIX ma aktywację, więc pozwala przygotować mocniejsze punktowe uderzenie na elitę",
        weak = "Jeśli potrzebujesz stałego kontrola tłumu, Power Maul daje bardziej uniwersalną odpowiedź",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_club_p1_m3"] = {
        best = "Ogryn: składana łopata, wariant boczny",
        adv = "Brute-Brainer Mk V także posiada tryb aktywacji. Wybieraj pod konkretny rytm ciężkich ciosów i łatwość trafienia w słaby punkt",
        weak = "Wybór tej broni musi odpowiadać przeciwnikom i sposobowi prowadzenia walki",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_club_p2_m1"] = {
        best = "Mocny ciężki cios i łatwe cięcia w hordę",
        adv = "Szerokie lekkie ataki przygotowują miejsce pod punktowe trafienie niebezpiecznej elity.",
        weak = "Do szybkiego nakładania statusów lepiej sprawdza się wariant o krótszym rytmie uderzeń.",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_club_p2_m2"] = {
        best = "Odpieranie grupy mocnym zachwianiem",
        adv = "Ciężkie uderzenie na początek kombinacji może przerwać natarcie kilku wrogów.",
        weak = "Mniej płynny zestaw ciosów utrudnia stałą presję na pojedynczym celu.",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_club_p2_m3"] = {
        best = "Ogryn: szybki spam, zachwianie i Bleed",
        adv = "Bully Club Mk IIIb zaczyna od dwóch lekkich cios obezwładniający i dwóch ciężkich cios obezwładniający. Na horda/H40 skup się na rytmie i nie dopuszczaj wrogów do kontrataku",
        weak = "Twarda elita może wymagać wielu trafień i pomocy innego źródła anti-armor",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_combatblade_p1_m1"] = {
        best = "Ogryn: cięcia przez hordę",
        adv = "Krourk Mk VI koncentruje się na regularnym czyszczeniu wielu miękkich celów. Utrzymuj ruch i nie bierz na siebie zbyt wielu Crusherów naraz",
        weak = "Słabiej kontroluje duże elity niż Power Maul i Slab Shield",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_combatblade_p1_m2"] = {
        best = "Ogryn: szybka obsługa tłumu",
        adv = "Bull Butcher Mk III ma inny zestaw ciosów od Krourk wybieraj do czyszczenia lekko opancerzonych celów, kiedy liczy się szybkość",
        weak = "Nie zapewnia tej samej obszarowej blokady animacji co Power Maul",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_combatblade_p1_m3"] = {
        best = "Ogryn: szerokie ciągi lekkich cięć",
        adv = "Krourk Mk IV to najwygodniejszy z Cleaverów do kombinacji pod cleave. Dobrze sprawdza się przeciw grupom słabo opancerzonych",
        weak = "Na bardzo twardym pojedynczym celu brak mocnego staggeru jest poważnym kosztem",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_gauntlet_p1_m1"] = {
        best = "Ogryn: granat, zachwianie i krótki bonk",
        adv = "Otwieraj walkę granatem, a potem utrzymuj przeciwników poza równowagą",
        weak = "Nie jest zamiennikiem długiego stałego ognia ze Stubbera",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_hammer_2h_p1_m1"] = {
        best = "Duża fala i pojedynczy ciężki cel",
        adv = "Cruncher rozkłada lekkie ciosy pomiędzy punktowy cios i cios obezwładniający, oba ciężkie to cios obezwładniający można odsunąć kilku przeciwników jednym szerokim zamachem",
        weak = "Długi czas przygotowania pogarsza skuteczność przy licznych szybkich Ragerach",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_heavystubber_p1_m1"] = {
        best = "Ogryn: Krourk Mk V - umiarkowana szybkostrzelność",
        adv = "Korzystaj w pozycji, z której możesz pokryć kilku wrogów i przerwać szturm",
        weak = "Wymaga utrzymania linii ognia; nie zastępuje kontroli zwarcia po podejściu przeciwników",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_heavystubber_p1_m2"] = {
        best = "Ogryn: Gorgonum Mk IV - cięższa szybkostrzelna wersja",
        adv = "Sprawdzaj próg zabicia jednej elity przy kontrolowanych seriach",
        weak = "Mniejsza ciągłość ognia i trudniej budować liczne efekty Point Blank Barrage",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_heavystubber_p1_m3"] = {
        best = "Szybki ostrzał i efekty Point Blank Barrage",
        adv = "Duża liczba trafień w krótkim czasie dobrze wykorzystuje talenty aktywowane kolejnymi strzałami.",
        weak = "Potrzebuje bezpiecznej linii ognia i kontroli przeciwników podchodzących z boku.",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
        class = {
            ["ogryn"] = "Point Blank Barrage korzysta z częstych trafień; wykorzystaj aktywną zdolność na skupionych elitach.",
        },
    },
    ["ogryn_heavystubber_p2_m1"] = {
        best = "Ogryn: Krourk Mk IIa - broń dodatkowa i szybkie trafienie",
        adv = "Wszechstronny zakres rażenia pozwala zdjąć pojedynczego strzelca lub traperów bez długiej rozgrzewki",
        weak = "Nie daje obszarowego staggeru maula ani długiej saturacji bliźniaczego Stubbera",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_heavystubber_p2_m2"] = {
        best = "Ogryn: Gorgonum Mk IIIa - kontrolowany mocniejszy strzał",
        adv = "Sprawdzaj większą wagę pojedynczych trafień oraz trafialność na dystansie",
        weak = "Mniej pocisków w jednym oknie niż Krourk",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_heavystubber_p2_m3"] = {
        best = "Ogryn: Achlys Mk II - precyzyjniejszy ograniczony zasób",
        adv = "Przy mniejszej liczbie strzałów celuj wyłącznie w groźne cele",
        weak = "Nie nadaje się do bezmyślnego spryskiwania hordy",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_pickaxe_2h_p1_m1"] = {
        best = "Branx: grube elity, Carapace i pojedyncze bossy",
        adv = "Trzy lekkie punktowy cios i ciężki punktowy cios/szerokie cięcie sprzyjają skupieniu siły na jednym celu. Ustaw odległość przed rozpoczęciem wolnego ciosu",
        weak = "Dużo mniej wygodna przy natychmiastowym ataku hordy ze wszystkich stron",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_pickaxe_2h_p1_m2"] = {
        best = "Borovian: mieszana kontrola i punktowe dobicie",
        adv = "Ciężkie szerokie cięcie → punktowy cios łączą pierwsze cięcie przez grupę z mocniejszym uderzeniem następnego celu",
        weak = "Nie ma równie prostego punktowego ciągu jak Branx",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_pickaxe_2h_p1_m3"] = {
        best = "Karsolas: szerokie cięcie przez grupę",
        adv = "Trzy lekkie szerokie cięcie i dwa ciężkie szerokie cięcie dają czytelny wzorzec na hordę, bez rezygnowania z ciosów na pojedynczy cel",
        weak = "W walce z Crusherem pojedynczy mocny cios Branx jest łatwiejszy do zastosowania",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_powermaul_p1_m1"] = {
        best = "Rozbijanie dużych grup i ochrona sojuszników",
        adv = "Szerokie uderzenia przeplatane aktywowanym wybuchem obezwładniają napierających przeciwników.",
        weak = "Wolne ciosy wymagają dobrej pozycji i uważnego przerywania sekwencji.",
        en = { best = "Frontline stagger against packed elites", adv = "Heavy impacts and an activated blast disrupt several enemies at once.", weak = "Slow wind-ups require committed positioning." },
        class = {
            ["ogryn"] = "Talenty do zachwiania i regeneracji wytrzymałości wzmacniają utrzymywanie pierwszej linii.",
        },
    },
    ["ogryn_powermaul_p1_m2"] = {
        best = "Zatrzymywanie zwartch elit na froncie",
        adv = "Ciężkie uderzenia i efekt specjalny pomagają utrzymywać niebezpieczne cele poza walką.",
        weak = "Nie jest bronią do szybkiego pościgu za pojedynczym uciekającym specjalistą.",
        en = { best = "Disruptive sweeps during a close-range push", adv = "Use the impact pattern to prevent attackers from striking back.", weak = "Avoid relying on its speed for escape." },
    },
    ["ogryn_powermaul_p1_m3"] = {
        best = "Agresywna kontrola skupionych elit",
        adv = "Aktywowany wybuch i mocne uderzenia pozwalają przerwać ataki kilku przeciwników jednocześnie.",
        weak = "Duża siła nie zastępuje właściwego ustawienia i wyczucia aktywacji.",
        en = { best = "Single-target openings and crowd interruption", adv = "Switch between targeted hits and disruptive sweeps as threats change.", weak = "Not an agile weapon; commit only with space to swing." },
    },
    ["ogryn_powermaul_slabshield_p1_m1"] = {
        best = "Blokowanie ostrzału i utrzymanie przejścia",
        adv = "Tarcza pozwala chronić sojuszników, a ciężkie uderzenia odpychają przeciwników stojących na drodze.",
        weak = "Zabijanie pojedynczego bossa jest wolniejsze niż specjalistyczną bronią ofensywną.",
        en = { best = "Protecting allies and staggering dense fronts", adv = "Shield blocks and heavy impacts can hold a corridor under pressure.", weak = "Focus on control rather than pure boss damage." },
        class = {
            ["ogryn"] = "Połącz blokowanie ognia z prowokacją, by odciągnąć strzelców od drużyny.",
        },
    },
    ["ogryn_powermaul_slabshield_p1_m2"] = {
        best = "Defensywa przeciw elitom i gęstej hordzie",
        adv = "Blokiem osłaniasz drużynę, a uderzeniami rozbijasz podejście kilku przeciwników.",
        weak = "Priorytetem jest utrzymanie frontu, nie pojedynczy mocny cios na bossa.",
        en = { best = "Shielded defense and forward crowd control", adv = "Heavy shield sweeps can stop enemies while preserving defensive options.", weak = "Less direct burst damage than a dedicated anti-armor pick." },
    },
    ["ogryn_rippergun_p1_m1"] = {
        best = "Ogryn: Mk II - bliskodystansowy rozrzut",
        adv = "Wybieraj do przerwania ataku specialisty lub odrzucenia przeciwnika z bliska podstawowy profil strzału jest osobny",
        weak = "Nie polegaj na rozrzucie przy dalekim snajperze",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_rippergun_p1_m2"] = {
        best = "Krótki ostrzał na bliskim dystansie",
        adv = "Rozrzut pomaga zachwiać grupą, która właśnie dochodzi do linii obrony.",
        weak = "Na dalszym dystansie trudniej skoncentrować trafienia na jednym celu.",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_rippergun_p1_m3"] = {
        best = "Ogryn: Mk VI - własny profil pocisków",
        adv = "Używaj w krótkich, zdecydowanych seriach na zbliżających się specjalistów i małe grupy",
        weak = "Na H40 wysokie HP i odrzut mogą powodować wiele strzałów bez zabicia",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_thumper_p1_m1"] = {
        best = "Ogryn: Kickback - natychmiastowy rozproszony strzał",
        adv = "To pojedynczy ładunek default_thumper_assault idealny jako krótkie przerwanie ataku na małym dystansie",
        weak = "Wymaga dobrego ustawienia i wyczucia chwili, zwłaszcza przeciw rozproszonym celom",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_thumper_p1_m2"] = {
        best = "Ogryn: Rumbler - granat w skupisko",
        adv = "To launcher z fizycznym pociskiem, nie shotgun. Otwiera drogę zespołowi staggerem i AoE, szczególnie pod dużą liczbą elit",
        weak = "Wymaga dobrego ustawienia i wyczucia chwili, zwłaszcza przeciw rozproszonym celom",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["ogryn_thumper_p1_m3"] = {
        best = "Przerywanie natarcia wybuchowym pociskiem",
        adv = "Odmienny pocisk pozwala razić skupione cele i odzyskać przestrzeń podczas naporu.",
        weak = "Wymaga przewidzenia toru lotu i zachowania odstępu od atakujących.",
        en = { best = "Holding the front line and breaking enemy momentum", adv = "Heavy impact can interrupt elite attacks and protect teammates.", weak = "Tighter spacing and slower animations require good positioning." },
    },
    ["phosphor_pistol_p1_m1"] = {
        best = "Skitarius: szybkie dobijanie i Burn",
        adv = "Phosphor Blast Pistol otrzymuje natywne buffy phosphor_burn_on_ranged i phosphor_rending_on_ranged. Świetny boczny slot do rozprowadzania efektów",
        weak = "Ciągły obrażenia dystansowe jest węższą rolą niż Arc Rifle",
        en = { best = "Gunners and exposed specialists", adv = "Rapid follow-up shots can remove several threats in sequence.", weak = "Accuracy and target priority determine effectiveness." },
    },
    ["plasmagun_p1_m1"] = {
        best = "Veteran/Skitarius: przejście przez pancerz i wrogów w linii",
        adv = "Plasma Mk II ma osobne profile lekkiego i ładowanego strzału skuteczność zależy od zarządzania ciepłem i kolejnością celów",
        weak = "Nie przedłużaj ładowania, kiedy wystarczy zwykły strzał na specjalistę",
        en = { best = "Enemies suited to the weapon special", adv = "Use the weapon special and the attack sequence to exploit opening windows.", weak = "Choose the right angle and avoid fighting beyond the weapon's useful reach." },
        class = {
            ["cryptic"] = "Plasma uzupełnia elektryczną kontrolę zwarcia o mocne trafienie przez pancerz.",
            ["veteran"] = "Łącz eliminowanie ciężkich elit ze zmianą na melee podczas schładzania broni.",
        },
    },
    ["plasmagun_p1_m2"] = {
        best = "Mocne trafienia przez twardy pancerz",
        adv = "Zwykły i ładowany strzał pomagają dopasować siłę ataku do pojedynczej elity lub kilku celów w linii.",
        weak = "Nie przegrzewaj broni, gdy wystarczy szybkie trafienie na specjalistę.",
        en = { best = "Enemies suited to the weapon special", adv = "Use the weapon special and the attack sequence to exploit opening windows.", weak = "Choose the right angle and avoid fighting beyond the weapon's useful reach." },
    },
    ["powermaul_2h_p1_m1"] = {
        best = "Kontrola zwarcia i obezwładnianie elit",
        adv = "Ciężkie uderzenia mogą przerywać ataki kilku przeciwników, przygotowując miejsce na cios specjalny.",
        weak = "Nie ma tak rozbudowanej ofensywnej eksplozji jak nowsza odmiana.",
        en = { best = "Sweeping melee crowd control", adv = "Broad powered strikes control a line of enemies in front of the Zealot.", weak = "Lacks the other mark’s stronger specialized heavy burst." },
    },
    ["powermaul_2h_p1_m2"] = {
        best = "Mocny cios na elitę połączony z kontrolą tłumu",
        adv = "Aktywowany atak potrafi wytrącić skupionych przeciwników z animacji i otworzyć miejsce dla następnego ciosu.",
        weak = "Wymaga uważnego przygotowania i bezpiecznego dystansu przed zamachem.",
        en = { best = "Explosive burst and room-wide disruption", adv = "Powered slam provides strong impact plus space-making control against high-pressure elite groups.", weak = "Timing its powered activation matters." },
        class = {
            ["zealot"] = "Shroudfield może wzmocnić mocne trafienie otwierające starcie z bossem.",
        },
    },
    ["powermaul_p1_m1"] = {
        best = "Pojedyncze elity, przerwanie zamachu",
        adv = "Agni Mk Ia zaczyna ciężką sekwencję punktowy cios, a dopiero drugi cios to cios obezwładniający. Celuj w groźnego przeciwnika, następnie przerwij otoczenie",
        weak = "Do natychmiastowej kontroli kilku napastników ciężkim pierwszym ciosem Mk III ma lepszą sekwencję",
        en = { best = "Opening on a dangerous elite", adv = "The first heavy is a focused hit; follow with the staggering attack to break up nearby threats.", weak = "The second heavy provides the wider control: positioning matters." },
        class = {
            ["adamant"] = "Otwórz pojedynczy cel ciężkim ciosem, a następnie użyj zachwiania, by stworzyć okazję dla Cyber-Mastiffa.",
            ["cryptic"] = "Talent elektryzujący przeciwnika po krytyku ułatwia utrzymanie go pod kontrolą.",
        },
    },
    ["powermaul_p1_m2"] = {
        best = "Defensywna kontrola większej grupy",
        adv = "Munitorum Mk III otwiera ciężkie ciosy cios obezwładniający, po czym przechodzi w punktowy cios. To wygodniejsza opcja do natychmiastowego staggeru w tłumie",
        weak = "Pierwszy ciężki cios ma mniej punktowy charakter niż Agni Mk Ia",
        en = { best = "Stopping a group before it reaches the team", adv = "A stagger-heavy opening makes space, followed by a focused heavy strike against a selected elite.", weak = "The early heavy is not optimized for immediate single-target damage." },
        class = {
            ["adamant"] = "Zachwianie kilku przeciwników ułatwia psu skupienie się na wyznaczonym celu.",
            ["cryptic"] = "Krytyczne trafienia mogą uzupełnić kontrolę tłumu porażeniem, jeśli wybrano odpowiedni talent.",
        },
    },
    ["powermaul_p2_m1"] = {
        best = "Arbites: porażenie i ratunkowy zachwianie",
        adv = "Branx Mk III ma specjalny primer shock. Ciężkie punktowy cios → cios obezwładniający łączy atak na elitę z przerwaniem następnej grupy dobrze uzupełnia sterowanie Cyber-Mastiffem",
        weak = "To osobny wariant klasowy, nie Arc Maul Skitariusa",
        en = { best = "Crowd control and disruption", adv = "Electric or high-impact attacks interrupt attacks and create space.", weak = "Attack speed and reach must be managed." },
        class = {
            ["adamant"] = "Porażenie daje czas na rozkaz Cyber-Mastiffowi lub precyzyjne dobicie groźnej elity.",
        },
    },
    ["powermaul_p3_m1"] = {
        best = "Skitarius: hordy, Electrocution, Brittleness",
        adv = "To osobny Arc Maul: natywne buffy powermaul_always_shock_hit i powermaul_inherent_damage_bonus_vs_electrocuted tworzą synergię bezpośrednio z porażeniem",
        weak = "Cięższy, mniej mobilny niż nóż nie mylić ze zwykłym Shock Maul",
        en = { best = "Electrocuted elites and packed hordes", adv = "Powered Arc Maul hits chain into electric disruption and benefit from talents that reward shocked targets.", weak = "Slower handling makes repositioning more demanding." },
        class = {
            ["cryptic"] = "Przeciw już porażonym celom uruchamia dodatkowe premie, a talenty Voltaic i Brittleness wykorzystują utrzymywane porażenie.",
        },
    },
    ["powermaul_shield_p1_m1"] = {
        best = "Arbites: tarcza i wybijanie elit",
        adv = "Branx Mk VI ma trzy lekkie punktowy cios, jeden szeroki i ciężkie cios obezwładniający → punktowy cios. Pozwala trzymać front, a następnie dobić kluczowy cel",
        weak = "Dla nieprzerwanej kontroli tłumu Mk XI ma więcej lekkich cios obezwładniający",
        en = { best = "Crowd control and disruption", adv = "Electric or high-impact attacks interrupt attacks and create space.", weak = "Attack speed and reach must be managed." },
    },
    ["powermaul_shield_p1_m2"] = {
        best = "Arbites: utrzymanie przejścia i obrona zespołu",
        adv = "Branx Mk XI zaczyna od dwóch lekkich cios obezwładniający oraz ciężkiego cios obezwładniający łatwiej trzymać kilku przeciwników na ziemi",
        weak = "Mniejszy nacisk na pierwsze lekkie obrażenia punktowe niż w Mk VI",
        en = { best = "Crowd control and disruption", adv = "Electric or high-impact attacks interrupt attacks and create space.", weak = "Attack speed and reach must be managed." },
    },
    ["powersword_2h_p1_m1"] = {
        best = "Zealot: wygodna horda i aktywowany miecz",
        adv = "Munitorum Mk X ma lekkie szerokie cięcie/szerokie cięcie/punktowy cios. Prostsze omiatanie kilku wrogów, z możliwością ciężkiego trafienia na elitę",
        weak = "Nie ma takiego samego układu finiszujących punktowych ciężkich cięć jak Mk II",
        en = { best = "Armored elites and hordes after activation", adv = "Empowered melee attacks provide focused damage and cleaving pressure.", weak = "Remember to activate the weapon at the right moment." },
    },
    ["powersword_2h_p1_m2"] = {
        best = "Zealot: większy szybkie obrażenia ciężkim overhead na elitę",
        adv = "Munitorum Mk II ma ciężką sekwencję z dwoma późniejszymi punktowy cios, co za szczególnie mocne. Rozwijaj pełną sekwencję pod twardy cel",
        weak = "Potrzebuje nieco więcej wprawy od prostszego Mk X",
        en = { best = "Armored elites and hordes after activation", adv = "Empowered melee attacks provide focused damage and cleaving pressure.", weak = "Remember to activate the weapon at the right moment." },
    },
    ["powersword_p1_m1"] = {
        best = "Podstawowa horda i aktywowane cięcia Veterana",
        adv = "Scandar Mk III ma dwa lekkie i dwa ciężkie zamachy szerokie cięcie. Wybieraj do prostego wycinania grup po aktywacji",
        weak = "Brak dodatkowych elementów lekkiej sekwencji i specyficznego układu Mk VI ogranicza elastyczność",
        en = { best = "Activating cleaves against hordes", adv = "Empowered cuts are an effective answer to large, tightly packed groups.", weak = "The weapon relies on activation for best results." },
    },
    ["powersword_p1_m2"] = {
        best = "Veteran: Crusherzy, elity i mocna gra Weapon Specialist",
        adv = "Achlys Mk VI ma lekką sekwencję z końcowym punktowy cios w praktyce wykorzystuj aktywację i push-attack do punktowych celów",
        weak = "Wymaga opanowania sekwencji, nie jest zwykłym spamowaniem lekkich ataków",
        en = { best = "Armored elites after a powered opening", adv = "The attack chain includes a focused finisher, allowing targeted damage after initial sweeping cuts.", weak = "Requires correct attack sequence and activation timing." },
    },
    ["powersword_p2_m1"] = {
        best = "Veteran: mieszane cięcia aktywowanym Falchionem",
        adv = "Aridin Mk I ma lekkie szerokie cięcie/szerokie cięcie/punktowy cios i własną specjalną aktywację traktuj jako broń awaryjną do kilku nadbiegających celów",
        weak = "W porównaniu z Power Sword Mk VI ma mniej korzystną rolę głównego DPS",
        en = { best = "Veteran defensive melee in mixed fights", adv = "Empowered falchion cuts make room without abandoning all ranged pressure.", weak = "Mobility suffers compared with a combat knife." },
    },
    ["powersword_p2_m2"] = {
        best = "Veteran: cięcia i mocniejszy finisher",
        adv = "Lawbringer Mk IIb ma odrębny układ animacji od Aridina. Dobieraj wariant do wybranego rytmu lekkich i ciężkich ataków",
        weak = "Sam profil akcji nie dowodzi przewagi nad Power Sword Mk VI",
        en = { best = "Precision finisher after sweeping attacks", adv = "Mixed melee attacks can handle minor enemies before focusing a dangerous elite.", weak = "Needs room to complete its sequence." },
    },
    ["powersword_p3_m1"] = {
        best = "Skitarius: mocny pojedynczy cel i specjalna energia",
        adv = "Mars Power Sword ma pięć lekkich uderzeń, z których trzy są punktowy cios, i buffy wzmacniające moc specjalną. Buduj okno na silniejszy cios",
        weak = "Nie zastępuje automatycznie Arc Maul w roli obszarowego kontrola tłumu",
        en = { best = "Armored elites and hordes after activation", adv = "Empowered melee attacks provide focused damage and cleaving pressure.", weak = "Remember to activate the weapon at the right moment." },
    },
    ["saw_p1_m1"] = {
        best = "Hive Scum: Toxin i nękanie elit",
        adv = "Bone Saw dostaje natywne powiązanie z Toxin/Brittleness, a lekkie cięcia łączą szerokie cięcie i punktowy cios. Krótkie wejście nakłada efekt i tworzy okno dla następnej broni",
        weak = "Nie nadrabia mobilności noża dłuższe animacje zwiększają ryzyko",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["shotgun_p1_m1"] = {
        best = "Zarona Mk VI: specjalny nabój przebijający grupę",
        adv = "Specjalny shotgun_cleaving_special jest przeznaczony do trafienia celów ustawionych w jednej osi. Dobry wybór na linie hord",
        weak = "Nie daje precyzyjnego slug jak Agripinaa ani zapalania jak Accatran",
        en = { best = "Accurate elimination of dangerous elites", adv = "The slug special turns the shotgun into a precise priority-target tool with strong stagger.", weak = "The slug rewards careful aim more than blind crowd firing." },
    },
    ["shotgun_p1_m2"] = {
        best = "Agripinaa Mk VII: slug do głowy elity",
        adv = "Specjalny shotgun_slug_special pozwala strzelać precyzyjnie do priorytetowego celu świetny wariant do egzekucji pojedynczych specjalistów",
        weak = "W hordzie trudniej wykorzystać potencjał niż przy seryjnym specjalnym rozrzucie",
        en = { best = "Close-range horde disruption", adv = "The special shell favors applying pressure across several nearby threats.", weak = "Not as precise against a distant single elite as the slug mark." },
    },
    ["shotgun_p1_m3"] = {
        best = "Accatran Mk IX: płonący nabój na grupę",
        adv = "Specjalny shotgun_burninating_special nakłada efekt ognia. Wybieraj na zbitą grupę lub cel, który powinien umrzeć od DoT",
        weak = "Wybór przeciw pojedynczej odległej elicie często przemawia za slug Mk VII",
        en = { best = "Applying burning pressure to dense enemies", adv = "Special incendiary shells spread fire through a clustered group.", weak = "Best value comes from targets remaining close together." },
    },
    ["shotgun_p2_m1"] = {
        best = "Crucis Mk XI: krótkie podwójne wyładowanie",
        adv = "Dwie lufy umożliwiają mocny strzał w zwarciu dobrze działa jako broń kończąca atak w połączeniu z szybkim walka wręcz",
        weak = "Wymaga dobrego ustawienia i wyczucia chwili, zwłaszcza przeciw rozproszonym celom",
        en = { best = "Close-range interruption and elite removal", adv = "Heavy hits and special shells provide strong immediate pressure.", weak = "Target angle and timing are especially important." },
    },
    ["shotgun_p2_m3"] = {
        best = "Double-Barrel (nowy): odmienne pociski dla pojedynczego/podwójnego strzału",
        adv = "Oddzielnie przypisano default_shotgun_shotshell_single_p2_m3 i ...double_p2_m3 dostosuj tryb strzału do odległości i liczby wrogów",
        weak = "Nie przypisuj mu nazwy lub przewagi Mk XI bez oficjalnej lokalizacji",
        en = { best = "Close-range interruption and elite removal", adv = "Heavy hits and special shells provide strong immediate pressure.", weak = "Target angle and timing are especially important." },
    },
    ["shotgun_p3_m1"] = {
        best = "Kontrolowane trafienia na krótkim dystansie",
        adv = "Dobrze działa na pojedynczego przeciwnika, który przedarł się przez drużynę.",
        weak = "Nie zastępuje snajperskiej broni na odległych specjalistów.",
        en = { best = "Close-range interruption and elite removal", adv = "Heavy hits and special shells provide strong immediate pressure.", weak = "Target angle and timing are especially important." },
    },
    ["shotgun_p4_m1"] = {
        best = "Arbites: Exaction Mk III - eliminacja pojedynczej elity",
        adv = "Używaj do błyskawicznego przerwania ataku z krótkiej lub średniej odległości",
        weak = "Nie da się z niego robić bez końca AoE bez odpowiednich pozycji",
        en = { best = "Close-range interruption and elite removal", adv = "Heavy hits and special shells provide strong immediate pressure.", weak = "Target angle and timing are especially important." },
    },
    ["shotgun_p4_m2"] = {
        best = "Arbites: Exaction Mk VIII - bardziej ograniczona, silniejsza salwa",
        adv = "Dobrze wspiera kontrolę po pchnięciu lub stun",
        weak = "Wymaga dobrego ustawienia i wyczucia chwili, zwłaszcza przeciw rozproszonym celom",
        en = { best = "Close-range interruption and elite removal", adv = "Heavy hits and special shells provide strong immediate pressure.", weak = "Target angle and timing are especially important." },
    },
    ["shotpistol_shield_p1_m1"] = {
        best = "Arbites: tarcza na dystansie i priorytetowi strzelcy",
        adv = "Krótki, mocny atak skutecznie przerywa natarcie i tworzy miejsce na zmianę pozycji",
        weak = "Nie jest podstawowym źródłem damage na całe duże fale",
        en = { best = "Close-range interruption and elite removal", adv = "Heavy hits and special shells provide strong immediate pressure.", weak = "Target angle and timing are especially important." },
    },
    ["stubrevolver_p1_m1"] = {
        best = "Zarona Mk IIa: one-shot i headshot",
        adv = "Najlepszy do jednego niebezpiecznego przeciwnika zamiast do opróżniania hordy",
        weak = "Chybione trafienie w słaby punkt kosztuje cenne okno na eliminację celu",
        en = { best = "A single dangerous target", adv = "Precise high-impact shots reward accurate weakspot hits.", weak = "Inefficient as a primary horde-control tool." },
    },
    ["stubrevolver_p1_m2"] = {
        best = "Błyskawiczne dobicie odsłoniętej elity",
        adv = "Celuj w pojedynczego specjalistę i od razu wracaj do kontroli otoczenia.",
        weak = "Pudło w słaby punkt odbiera najważniejszą przewagę tej broni.",
        en = { best = "Fast target finishing after a close approach", adv = "This mark emphasizes a different hip-fire pattern for short engagements.", weak = "Relies on precision and careful spacing." },
    },
    ["thunderhammer_2h_p1_m1"] = {
        best = "Szybkie obrażenia na bossie po przygotowaniu",
        adv = "Crucis Mk II ma trzy lekkie punktowy cios i dwa ciężki atak cios obezwładniający szukaj okna na aktywowany cios, a ciężkimi uderzeniami odpychaj nacierającą falę",
        weak = "Długie przygotowanie specjalnego trafienia zwiększa ryzyko przerwania",
        en = { best = "Mixed melee encounters", adv = "Focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["thunderhammer_2h_p1_m2"] = {
        best = "Boss szybkie obrażenia z bardziej mieszanym zestawem ciosów",
        adv = "Ironhelm Mk IV ma lekkie szerokie cięcie/punktowy cios i ciężkie cios obezwładniający/cios obezwładniający/punktowy cios, co daje więcej opcji wyjścia z tłumu między celami",
        weak = "Nie każdy ciężki atak jest tym samym uderzeniem dobieraj kolejność do celu",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves, focused finishers, strong stagger enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
    ["transonic_sword_transonic_knife_p1_m1"] = {
        best = "Mobilne walka wręcz Skitariusa, szybkie ciosy w hordę",
        adv = "Paired Blades mają lekkie szerokie cięcie/szerokie cięcie/szybki cios i ciężkie szerokie cięcie. Łatwiej zahaczać kilka lekkich celów niż wbijać jednokrotny ogromny szybkie obrażenia",
        weak = "Na Crushera lub bossa nie myl tych noży z umiejętnością Chordclaw F - to inny profil obrażeń",
        en = { best = "Mixed melee encounters", adv = "Wide cleaves enable controlled attacks on priority targets.", weak = "Match the heavy-attack sequence to the target; avoid unnecessary animation locks." },
    },
}
local class_labels_pl = {cryptic = "Skitarius", veteran = "Veteran", zealot = "Zealot", psyker = "Psyker", ogryn = "Ogryn", adamant = "Arbites", broker = "Hive Scum"}
local class_labels_en = {cryptic = "Skitarius", veteran = "Veteran", zealot = "Zealot", psyker = "Psyker", ogryn = "Ogryn", adamant = "Arbites", broker = "Hive Scum"}
local en_synergy = {
    cryptic = "Shock and critical-hit talents can turn this weapon into additional control; select talents that truly apply to this mark.",
    veteran = "Weapon Specialist and precision talents reward quick target selection and swapping when melee threats close in.",
    zealot = "Critical-hit, dodge and melee tempo talents help keep offensive pressure without sacrificing escape routes.",
    psyker = "Pair with Warp tools to protect casting windows and maintain control against approaching elites.",
    ogryn = "Impact, stagger and Toughness recovery talents reinforce front-line pressure and team protection.",
    adamant = "Control and stagger create space for allies and help the Cyber-Mastiff finish dangerous enemies.",
    broker = "Critical hits, mobility and toxin effects can exploit short burst windows on priority targets.",
}
local M = {}
M.profile_count = 135
function M.get(id, archetype, polish)
    if type(id) ~= "string" then return nil end
    local p = profiles[id] or profiles[id:match("([^/]+)%.lua$") or ""]
    if not p then return nil end
    local labels = polish and class_labels_pl or class_labels_en
    local data = polish and p or p.en
    local synergy = nil
    if type(archetype) == "string" and p.class and p.class[archetype] then
        synergy = polish and p.class[archetype] or en_synergy[archetype]
    end
    return {best = data.best, advantages = data.adv, limitations = data.weak, synergy = synergy, class_name = labels[archetype]}
end
return M
