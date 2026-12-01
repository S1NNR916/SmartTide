return {
	mod_name = {
		en = "Crosshairs Fix",
		pl = "Poprawka celowników",
		ru = "Исправление: прицелы",
		["zh-cn"] = "准星修复",
	},
	mod_description = {
		en = "Fixes crosshairs to be actually representative of spread, taking your FOV into account.",
		pl = "Koryguje rozstaw oryginalnych celowników zgodnie z rozrzutem broni i polem widzenia (FOV). Strzelby korzystają z jednego domyślnego celownika, bez dodatkowych kresek ani osobnych znaczników.",
		ru = "Crosshairs Fix - Исправление для прицелов, которое показывает фактический разброс с учётом вашего поля зрения.",
		["zh-cn"] = "修复准星，在考虑 FOV 因素的情况下，使其准确反映武器散布范围。",
	},
	shotshell_spread_crosshair_center_title = {
		en = "Center Shotshell Spread Crosshair Alignment",
		pl = "Wyrównanie znaczników rozrzutu śrutu do środka (opcja archiwalna)",
		ru = "Центрирование расширения прицела по зоне разброса дроби",
	},
	shotshell_spread_crosshair_center_tooltip = {
		en = "Toggles whether spread crosshairs are aligned to the center or edge of the shotshell.",
		pl = "W pierwotnej wersji moda określało wyrównanie osobnych znaczników rozrzutu śrutu. W tej wersji dodatkowe znaczniki są wyłączone na stałe.",
		ru = "Переключает выравнивание расширения прицелов относительно разброса: по центру или по периметру зоны разброса дроби.",
	},
	shotshell_spread_crosshair_enable_title = {
		en = "Enable Spread Crosshairs",
		pl = "Dodatkowe znaczniki rozrzutu strzelb (opcja archiwalna)",
		ru = "Отключить расширение прицелов",
	},
	shotshell_spread_crosshair_enable_tooltip = {
		en = "Use separate crosshairs for weapon spread and pellet grouping.",
		pl = "Pierwotnie włączało drugi zestaw znaczników. W tej wersji wykorzystywany jest wyłącznie standardowy celownik.",
		ru = "Используйте разные прицельные сетки для разброса и кучности попаданий дроби.",
	},

    shotgun_include_pellet_spread_title = {
        en = "Include pellet spread in standard shotgun crosshair",
        pl = "Uwzględniaj rozrzut śrutu w celowniku strzelby",
        ru = "Учитывать разброс дроби в стандартном прицеле",
        ["zh-cn"] = "在原版霰弹枪准星中计入弹丸散布",
    },
    shotgun_include_pellet_spread_tooltip = {
        en = "Enabled: expands the original shotgun reticle to include both weapon deviation and the pellet pattern. Disabled: shows weapon deviation only. No additional lines, rings or separate reticles are ever displayed.",
        pl = "Włączone: standardowy celownik uwzględnia zarówno odchylenie broni, jak i rozrzut śrutu. Wyłączone: pokazuje tylko odchylenie broni. W obu trybach nie pojawiają się dodatkowe kreski, pierścienie ani drugi celownik.",
        ru = "Вкл.: обычный прицел учитывает и отклонение оружия, и разброс дроби. Выкл.: только отклонение оружия. Новых маркеров нет.",
        ["zh-cn"] = "开启：原版准星同时显示武器偏差和弹丸散布。关闭：仅显示武器偏差。两种模式都不会添加额外线条或准星。",
    },
    smooth_reticle_spread_title = {
        en = "Smooth crosshair transitions",
        pl = "Płynne zmiany rozstawu celownika",
        ru = "Плавное изменение размера прицела",
        ["zh-cn"] = "平滑准星扩散过渡",
    },
    smooth_reticle_spread_tooltip = {
        en = "Smoothly expands and contracts the original crosshair as weapon spread changes, including the first-shot transition. Adds a brief visual interpolation only; actual weapon spread is unchanged. No additional marks or reticles.",
        pl = "Celownik płynnie rozszerza się podczas strzelania i zwęża po ustaniu ognia. Wygładza również nagły skok rozstawu po pierwszym strzale. Zmienia tylko animację wyświetlania - rzeczywisty rozrzut broni pozostaje bez zmian. Nie dodaje kresek ani innych celowników.",
        ru = "Плавное расширение и сужение штатного прицела. Влияет только на отображение, не на реальный разброс. Без дополнительных маркеров.",
        ["zh-cn"] = "随武器散布变化平滑扩张或收缩原版准星。仅改变视觉过渡，不影响真实散布，也不添加额外标记。",
    },
}
