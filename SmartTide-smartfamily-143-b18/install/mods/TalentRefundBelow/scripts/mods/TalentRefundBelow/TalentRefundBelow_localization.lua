local localization = {
	mod_name = {
		en = "Talent Tree UX",
		["zh-cn"] = "天赋树 UX 优化",
        ["zh-tw"] = "天賦樹 UX 優化",
		ru = "Удобное дерево талантов",
	},
	mod_description = {
		en = "Makes changing your talents more user-friendly.",
		["zh-cn"] = "使修改天赋树操作更方便。",
        ["zh-tw"] = "讓修改天賦樹操作更方便。",
		ru = "Talent Tree UX Improvements - Делает изменение ваших талантов более удобным.",
	},
	mode_never = {
		en = "Never",
		["zh-cn"] = "从不",
        ["zh-tw"] = "從不",
		ru = "Никогда",
	},
	mode_single = {
		en = "Single Click",
		["zh-cn"] = "单击",
        ["zh-tw"] = "單點",
		ru = "Одиночное нажатие",
	},
	mode_double = {
		en = "Double Click",
		["zh-cn"] = "双击",
        ["zh-tw"] = "連點",
		ru = "Двойное нажатие",
	},
	remove_dependents = {
		en = "Remove Dependent Talents on Right-Click",
		["zh-cn"] = "右键点击时解除后续天赋",
        ["zh-tw"] = "右鍵點擊時解除後續天賦",
		ru = "Удалить все зависимые таланты по нажатию Правой кнопки мыши",
	},
	swap_exclusives = {
		en = "Swap Exclusive Talents on Left-Click",
		["zh-cn"] = "左键点击时切换互斥天赋",
        ["zh-tw"] = "左鍵點擊時切換互斥天賦",
		ru = "Заменить эксклюзивные таланты по нажатию Левой кнопки мыши",
	},
	double_click_window = {
		en = "Double-Click Timing Window",
		["zh-cn"] = "双击时间阈值",
        ["zh-tw"] = "雙擊時間間隔",
		ru = "Окно времени для двойного нажатия",
	},
	swap_siblings = {
		en = "Swap Non-Exclusive Siblings when Full",
		["zh-cn"] = "天赋全满时切换非互斥同级天赋",
        ["zh-tw"] = "天賦全滿時切換非互斥同級天賦",
		ru = "Менять местами неэксклюзивные\nветки при завершённом билде",
	},
}

-- Darktide Modpack: Polish localization retained on top of upstream 1.11.
local _jpl_pl = {
	["double_click_window"] = "Okno czasowe podwójnego kliknięcia",
	["mod_description"] = "Ułatwia zmienianie talentów.",
	["mod_name"] = "Wygodniejsze drzewko talentów",
	["mode_double"] = "Podwójne kliknięcie",
	["mode_never"] = "Nigdy",
	["mode_single"] = "Pojedyncze kliknięcie",
	["remove_dependents"] = "Usuwaj zależne talenty prawym kliknięciem",
	["swap_exclusives"] = "Zamieniaj wykluczające się talenty lewym kliknięciem",
	["swap_siblings"] = "Przy pełnym drzewku zamieniaj niewykluczające się talenty równorzędne",
}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end

return localization
