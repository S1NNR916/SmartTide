local mod = get_mod("REALPRICES")

return {
    mod_name = {
        en = "REALPRICES",
        pl = "REALPRICES - Rzeczywiste ceny",
        ["zh-cn"] = "真实价格",
    },
    mod_description = {
        en = "The Real Estimated Aquila Localized Prices Rich Integration Currency Extension System shows the price of cosmetics in Commodore's Vestures in aquilas and real currency, calculated based on the available aquila bundles.",
        pl = "Pokazuje w Szatach Komodora cenę kosmetyków jednocześnie w Aquilach i w prawdziwej walucie, wyliczoną na podstawie lokalnych cen dostępnych pakietów Aquila. Tryb automatyczny wykrywa polski sklep i wyświetla ceny jako xx,xx zł.",
        ["zh-cn"] = "为你展示当前皮肤的预估实际售价",
    },
    options = {
        en = "Options",
        pl = "Opcje",
        ["zh-cn"] = "设置",
    },
    currency_prefix = {
        en = "Currency / Format",
        pl = "Waluta / format ceny",
        ["zh-cn"] = "货币前缀",
    },
    currency_prefix_tooltip = {
        en = "Choose how the real-currency value is labelled. Auto uses the currency detected from GET AQUILAS. Polish store prices containing PLN or zł are displayed as xx,xx zł.",
        pl = "Wybierz sposób oznaczenia ceny w prawdziwej walucie. Automatycznie używa waluty wykrytej z ekranu GET AQUILAS. Jeśli sklep zwraca PLN lub zł, cena jest pokazywana jako xx,xx zł.",
        ["zh-cn"] = "可选择输入一个符号作为实际价格的前缀。(例如：$）。",
    },
    currency_prefix_auto = {
        en = "Automatic (recommended)",
        pl = "Automatycznie (zalecane)",
        ["zh-cn"] = "自动",
    },
    currency_prefix_none = {
        en = "None",
        pl = "Brak oznaczenia",
        ["zh-cn"] = "无 ()",
    },
    currency_prefix_pln = {
        en = "Polish zloty (zł)",
        pl = "Polski złoty (zł)",
        ["zh-cn"] = "波兰兹罗提 (zł)",
    },
    currency_prefix_dollar = {
        en = "Dollar/Peso ($)",
        pl = "Dolar / peso ($)",
        ["zh-cn"] = "美元/比索（$）",
    },
    currency_prefix_euro = {
        en = "Euro (€)",
        pl = "Euro (€)",
        ["zh-cn"] = "欧元 (€)",
    },
    currency_prefix_pound = {
        en = "Pound (£)",
        pl = "Funt (£)",
        ["zh-cn"] = "英镑 (£)",
    },
    currency_prefix_yuan = {
        en = "Yen/Yuan (¥)",
        pl = "Jen / juan (¥)",
        ["zh-cn"] = "人民币 (¥)",
    },
    currency_display = {
        en = "Price Display Options",
        pl = "Sposób liczenia ceny",
        ["zh-cn"] = "价格显示选项",
    },
    currency_display_tooltip = {
        en = "Customize how the real prices are displayed.\n\n'Most Expensive' shows the full item value using the least efficient aquila rate and does not subtract aquilas you already own.\n\n'Least Expensive' shows the full item value using the most discounted aquila bundle and does not subtract your balance.\n\n'Range' shows the min-to-max full-value range.\n\n'Personalized Cost' shows the cheapest additional bundle you need after taking your current aquila balance into account.",
        pl = "Wybierz sposób wyliczania prawdziwej ceny.\n\n„Najwyższy koszt” pokazuje pełną wartość przedmiotu według najmniej korzystnego przelicznika Aquili i NIE odejmuje Aquili, które już masz.\n\n„Najniższy koszt” pokazuje pełną wartość według najkorzystniejszego pakietu i również NIE odejmuje Twojego salda.\n\n„Zakres” pokazuje pełny zakres od najniższej do najwyższej wartości.\n\n„Koszt spersonalizowany” jako jedyny uwzględnia posiadane Aquile i pokazuje koszt dodatkowego pakietu potrzebnego do zakupu.",
        ["zh-cn"] = "自定义实际价格的显示方式.\n\n“最贵”显示了以最不划算的汇率购买“天鹰币”时物品的实际价格.\n\n“最便宜”显示了购买折扣最大的“天鹰币”捆绑包时物品的实际价格.\n\n“范围”显示了价格的最小值到最大值.\n\n“个性化成本”显示了购买物品所需的最便宜捆绑包的成本。它还可以选择性地显示购买捆绑包和物品后剩余的“天鹰币”数量.",
    },
    currency_display_max = {
        en = "Most expensive / full value",
        pl = "Najwyższy koszt / pełna wartość",
        ["zh-cn"] = "最贵（例如：¥4.49 ）",
    },
    currency_display_min = {
        en = "Least expensive / full value",
        pl = "Najniższy koszt / pełna wartość",
        ["zh-cn"] = "最便宜（例如：¥3.86 ）",
    },
    currency_display_range = {
        en = "Full-value range",
        pl = "Zakres pełnej wartości",
        ["zh-cn"] = "范围（例如：¥3.86-4.49 ）",
    },
    currency_display_personalized = {
        en = "Personalized additional cost",
        pl = "Koszt spersonalizowany po uwzględnieniu salda",
        ["zh-cn"] = "个性化成本 (例如： $2.49, +200)",
    },
    show_excess_aquilas = {
        en = "Show Excess Aquilas",
        pl = "Pokaż nadmiar Aquili",
        ["zh-cn"] = "显示剩余的“天鹰币”",
    },
    show_excess_aquilas_tooltip = {
        en = "If enabled alongside the Personalized Cost display option, any leftover aquilas gained by purchasing a bundle to acquire an item will be displayed.",
        pl = "Działa tylko z kosztem spersonalizowanym. Pokazuje Aquile, które pozostaną po zakupie potrzebnego pakietu i przedmiotu.",
        ["zh-cn"] = "如果与“个性化成本”显示选项同时启用，那么当你购买捆绑包以获取物品时，显示出你还能还能剩下多少“天鹰币”.",
    },
    show_zeros = {
        en = "Show Zeros",
        pl = "Pokazuj wartości zerowe",
        ["zh-cn"] = "显示零值",
    },
    show_zeros_tooltip = {
        en = "If enabled alongside the Personalized Cost display option, items that do not require additional aquila purchases will display a zero.",
        pl = "Przy koszcie spersonalizowanym pokazuje 0,00, jeśli posiadane Aquile wystarczają i nie trzeba kupować dodatkowego pakietu.",
        ["zh-cn"] = "如果与“个性化成本”显示选项同时启用，不需要额外购买“天鹰币”的物品将显示为零.",
    },
    currency_text_color = {
        en = "Currency Text Color",
        pl = "Kolor ceny w walucie",
        ["zh-cn"] = "货币文本颜色",
    },
    currency_text_color_tooltip = {
        en = "Customize the color of the REALPRICES currency text.",
        pl = "Ustaw kolor tekstu prawdziwej ceny wyświetlanej przez REALPRICES.",
        ["zh-cn"] = "自定义真实价格mod中货币文本的颜色.",
    },
    currency_text_color_default = {
        en = "Default",
        pl = "Domyślny",
        ["zh-cn"] = "文本不透明度100",
    },
    currency_text_color_half = {
        en = "Half Opacity",
        pl = "50%% krycia",
        ["zh-cn"] = "文本不透明度50",
    },
    currency_text_color_third = {
        en = "Third Opacity",
        pl = "33%% krycia",
        ["zh-cn"] = "文本不透明度33",
    },
    currency_text_color_green = {
        en = "Green",
        pl = "Zielony",
        ["zh-cn"] = "绿色文本",
    },
    currency_text_color_red = {
        en = "Red",
        pl = "Czerwony",
        ["zh-cn"] = "红色文本",
    },
    show_owned_prices = {
        en = "Show Owned Prices",
        pl = "Pokazuj ceny posiadanych przedmiotów",
        ["zh-cn"] = "Show Owned Prices",
    },
    show_owned_prices_tooltip = {
        en = "If enabled, items that you already own will still display their prices.",
        pl = "Jeśli włączone, REALPRICES nadal pokaże cenę przy kosmetykach, które już posiadasz.",
        ["zh-cn"] = "If enabled, items that you already own will still display their prices.",
    },
    calculate_prices_notice = {
        en = "Click the GET AQUILAS button once to read your country's local Aquila prices and calculate REALPRICES.",
        pl = "Kliknij raz GET AQUILAS, aby REALPRICES odczytał lokalne ceny pakietów Aquila i walutę Twojego sklepu.",
        ["zh-cn"] = "Click the GET AQUILAS button to calculate your country's REALPRICES.",
    }
}
