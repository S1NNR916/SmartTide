-- ru localization by xsSplater
-- zh-cn localization by deluxghost
-- zh-tw localization by SyuanTsai

local localization = {
	mod_name = {
		en = "Red Weapons at Home",
		["zh-cn"] = "猴版红色装备",
		["zh-tw"] = "紅色武器",
	},
	mod_description = {
		en = "Display weapons as red when they reach their maximum potential of base stats",
		["zh-cn"] = "如果装备达到最大潜力值，则显示为红装",
		["zh-tw"] = "當武器達達到極限強化時，顯示為紅色",
	},
	gadget_settings = {
		en = "Curios",
		["zh-cn"] = "珍品",
		["zh-tw"] = "珍品",
	},
	gadget_stamina_required_expertise = {
		en = "Stamina Required Rating",
		["zh-cn"] = "耐力评分",
		["zh-tw"] = "耐力評分",
	},
	gadget_toughness_required_expertise = {
		en = "Toughness Required Rating",
		["zh-cn"] = "坚韧评分",
		["zh-tw"] = "堅韌評分",
	},
	gadget_health_required_expertise = {
		en = "Health Required Rating",
		["zh-cn"] = "生命评分",
		["zh-tw"] = "生命評分",
	},
	gadget_wound_required_expertise = {
		en = "Wound Required Rating",
		["zh-cn"] = "伤口评分",
		["zh-tw"] = "傷痕評分",
	},
	rarity_color_6 = {
		en = "Rarity Color",
		["zh-cn"] = "稀有度颜色",
		["zh-tw"] = "稀有度顏色",
	},
	rarity_color_6_red = {
		en = "Red",
		["zh-cn"] = "红色",
		["zh-tw"] = "紅色",
	},
	rarity_color_6_green = {
		en = "Green",
		["zh-cn"] = "绿色",
		["zh-tw"] = "綠色",
	},
	rarity_color_6_blue = {
		en = "Blue",
		["zh-cn"] = "蓝色",
		["zh-tw"] = "藍色",
	},
}


-- JPL-POLISH-MENU-OVERRIDES
local _jpl_pl = {
	["gadget_health_required_expertise"] = "Wymagany rating Zdrowia",
	["gadget_settings"] = "Ciekawostki",
	["gadget_stamina_required_expertise"] = "Wymagany rating Wytrzymałości",
	["gadget_toughness_required_expertise"] = "Wymagany rating Odporności",
	["gadget_wound_required_expertise"] = "Wymagany rating Rany",
	["mod_description"] = "Wyświetla broń na czerwono po osiągnięciu maksymalnego potencjału statystyk bazowych.",
	["mod_name"] = "Czerwona broń w domu",
	["rarity_color_6"] = "Kolor rzadkości",
	["rarity_color_6_blue"] = "Niebieski",
	["rarity_color_6_green"] = "Zielony",
	["rarity_color_6_red"] = "Czerwony",
}
for _id, _text in pairs(_jpl_pl) do
	local _entry = localization[_id]
	if type(_entry) == "table" then
		_entry.pl = _text
	end
end
return localization
