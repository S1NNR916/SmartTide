local mod = get_mod("REALPRICES")

local function clone_array(source)
  local out = {}

  for i, value in ipairs(source or {}) do
    out[i] = table.clone(value)
  end

  return out
end

local function last_separator_position(text, separator_pattern)
  return text:match(".*()" .. separator_pattern)
end

mod.parse_localized_price = function(formatted_price)
  if type(formatted_price) ~= "string" then
    return nil
  end

  local compact = formatted_price:gsub("\194\160", " ")
  compact = compact:gsub("%s+", "")
  compact = compact:match("[%d%.,]+")

  if not compact then
    return nil
  end

  local comma_pos = last_separator_position(compact, ",")
  local dot_pos = last_separator_position(compact, "%.")
  local decimal_separator = nil

  if comma_pos and dot_pos then
    decimal_separator = comma_pos > dot_pos and "," or "."
  elseif comma_pos then
    local decimals = #compact - comma_pos
    if decimals == 1 or decimals == 2 then
      decimal_separator = ","
    end
  elseif dot_pos then
    local decimals = #compact - dot_pos
    if decimals == 1 or decimals == 2 then
      decimal_separator = "."
    end
  end

  if decimal_separator == "," then
    compact = compact:gsub("%.", "")
    compact = compact:gsub(",", ".")
  elseif decimal_separator == "." then
    compact = compact:gsub(",", "")
  else
    compact = compact:gsub("[%,%.]", "")
  end

  return tonumber(compact)
end

mod.detect_store_currency = function(formatted_price)
  if type(formatted_price) ~= "string" then
    return nil
  end

  local lower = string.lower(formatted_price)
  local first_digit = formatted_price:find("%d") or math.huge

  local function make(code, symbol, decimal_separator, preferred_position, token)
    local token_pos = token and formatted_price:find(token, 1, true) or nil
    local position = preferred_position

    if token_pos and code ~= "pln" then
      position = token_pos < first_digit and "prefix" or "suffix"
    end

    return {
      code = code,
      symbol = symbol,
      position = position,
      decimal_separator = decimal_separator,
    }
  end

  local pln_symbol = formatted_price:find("zł", 1, true) and "zł"
    or formatted_price:find("zŁ", 1, true) and "zŁ"
    or formatted_price:find("Zł", 1, true) and "Zł"
    or formatted_price:find("ZŁ", 1, true) and "ZŁ"
    or nil

  if pln_symbol or lower:find("pln", 1, true) then
    return make("pln", "zł", ",", "suffix", pln_symbol)
  elseif formatted_price:find("€", 1, true) or lower:find("eur", 1, true) then
    return make("eur", "€", formatted_price:find(",", 1, true) and "," or ".", "suffix", formatted_price:find("€", 1, true) and "€" or "EUR")
  elseif formatted_price:find("£", 1, true) or lower:find("gbp", 1, true) then
    return make("gbp", "£", formatted_price:find(",", 1, true) and "," or ".", "prefix", formatted_price:find("£", 1, true) and "£" or "GBP")
  elseif formatted_price:find("¥", 1, true) or lower:find("jpy", 1, true) or lower:find("cny", 1, true) then
    return make("jpy_cny", "¥", formatted_price:find(",", 1, true) and "," or ".", "prefix", formatted_price:find("¥", 1, true) and "¥" or nil)
  elseif formatted_price:find("$", 1, true)
      or lower:find("usd", 1, true)
      or lower:find("ars", 1, true)
      or lower:find("us dollar", 1, true)
      or lower:find("dólar", 1, true)
      or lower:find("dolar", 1, true) then
    -- Steam may return Argentina store prices as USD/ARS text without an actual '$' glyph.
    -- Both USD and Argentine peso use '$' as the user-facing symbol here.
    local token = formatted_price:find("$", 1, true) and "$"
      or lower:find("usd", 1, true) and "USD"
      or lower:find("ars", 1, true) and "ARS"
      or nil
    return make(lower:find("ars", 1, true) and "ars" or "usd", "$", formatted_price:find(",", 1, true) and "," or ".", "prefix", token)
  end

  return nil
end

mod.restore_detected_currency = function()
  mod.detected_currency = nil

  for _, price in ipairs(mod.aquila_prices or {}) do
    if price.currency_code and price.currency_symbol then
      mod.detected_currency = {
        code = price.currency_code,
        symbol = price.currency_symbol,
        position = price.currency_position or "prefix",
        decimal_separator = price.decimal_separator or ".",
      }
      return
    end
  end
end

mod.rebuild_price_indexes = function()
  mod.aquila_prices_sorted_by_price = clone_array(mod.aquila_prices)

  table.sort(mod.aquila_prices_sorted_by_price, function(left, right)
    return tonumber(left.real) > tonumber(right.real)
  end)
end

mod.init_realprices_vars = function()
  if not mod:is_enabled() then return end

  mod.player_aquilas = nil
  mod.made_purchase_so_skip_wallet_update_from_widget = false

  mod.aquilas_widgets = {}
  mod.aquila_prices = mod:get("aquila_prices") or {}
  mod.rebuild_price_indexes()
  mod.restore_detected_currency()

  mod.currency_prefix = mod:get("currency_prefix")
  mod.currency_display = mod:get("currency_display")
  mod.aquilas_setup = (#mod.aquila_prices > 0 and true) or false
end

mod.init_realprices_vars()

mod.on_setting_changed = function(setting_id)
  if not mod:is_enabled() then return end

  mod.init_realprices_vars()
end

mod:hook_safe(CLASS.PremiumCurrencyPurchaseView, "setup_aquila_store", function (_self, layout, grid_settings)
  if not mod:is_enabled() then return end

  if not mod.aquilas_setup then
    mod.aquilas_setup = true
    _self:cb_on_back_pressed(_self)
  end
end)

mod:hook_safe(CLASS.PremiumCurrencyPurchaseView, "_create_aquilas_presentation", function (_self, offers)
  if not mod:is_enabled() then return end

  if _self._aquilas_widgets and #_self._aquilas_widgets > 0 then
    mod.aquilas_widgets = _self._aquilas_widgets
    mod.aquila_prices = {}
    mod.detected_currency = nil

    for _, aqwidget in ipairs(mod.aquilas_widgets) do
      local formatted_price = aqwidget.content.formatted_price
      local real_price = mod.parse_localized_price(formatted_price)
      local aquilas = tonumber(aqwidget.content.title)
      local detected_currency = mod.detect_store_currency(formatted_price)

      if real_price and aquilas and aquilas > 0 then
        local converted_price = real_price / aquilas

        if detected_currency and not mod.detected_currency then
          mod.detected_currency = detected_currency
        end

        mod.aquila_prices[#mod.aquila_prices + 1] = {
          real = real_price,
          aquilas = aquilas,
          converted = converted_price,
          currency_code = detected_currency and detected_currency.code or nil,
          currency_symbol = detected_currency and detected_currency.symbol or nil,
          currency_position = detected_currency and detected_currency.position or nil,
          decimal_separator = detected_currency and detected_currency.decimal_separator or nil,
        }
      end
    end

    table.sort(mod.aquila_prices, function(left, right)
      return tonumber(left.converted) < tonumber(right.converted)
    end)

    mod.rebuild_price_indexes()
    mod:set("aquila_prices", mod.aquila_prices)

    if mod.detected_currency then
      mod:info("Detected store currency: code=%s symbol=%s position=%s",
        tostring(mod.detected_currency.code), tostring(mod.detected_currency.symbol), tostring(mod.detected_currency.position))
    else
      mod:warning("Could not detect store currency from GET AQUILAS price labels; numeric conversion remains available")
    end
  end
end)

mod.format_currency_text = function(real_price_formatted)
  local raw = tostring(real_price_formatted)
  local selected = mod.currency_prefix or "auto"
  local currency = nil

  -- Older modpack versions stored the "no prefix" option as an empty string.
  -- Treat that legacy value as AUTO so existing users immediately regain the detected
  -- symbol after updating. The explicit no-symbol choice now uses value "none".
  if selected == "auto" or selected == "" then
    currency = mod.detected_currency
  elseif selected == "none" then
    return raw
  elseif selected == "pln" then
    currency = {
      code = "pln",
      symbol = "zł",
      position = "suffix",
      decimal_separator = ",",
    }
  elseif selected ~= "" then
    currency = {
      code = "manual",
      symbol = selected,
      position = "prefix",
      decimal_separator = ".",
    }
  end

  if not currency or not currency.symbol then
    return raw
  end

  local numeric_part, trailing = raw:match("^([%d%.%-]+)(.*)$")
  numeric_part = numeric_part or raw
  trailing = trailing or ""

  if currency.decimal_separator == "," then
    numeric_part = numeric_part:gsub("%.", ",")
  end

  if currency.position == "suffix" then
    return numeric_part .. " " .. currency.symbol .. trailing
  end

  return currency.symbol .. numeric_part .. trailing
end

mod:hook_safe(CLASS.StoreView, "_setup_grid", function (_self, layout, grid_settings)
  if not mod:is_enabled() then return end

  if not mod.aquila_prices or #mod.aquila_prices < 1 then
    mod:echo(mod:localize("calculate_prices_notice"))
    return
  end

  local widgets = _self._grid_widgets
  local currency_text_color = mod:get("currency_text_color") or "255,255,255,255"

  for _, widget in ipairs(widgets) do
    if widget and widget.content and widget.style.discount_price then
      widget.style.discount_price.offset[1] = -45
      widget.style.discount_price.offset[2] = -27
      widget.style.discount_price.font_size = 20

      local discount_price_num = mod.preprocess_price_content(widget.content.discount_price)

      if discount_price_num ~= nil then
        local real_discount_formatted = mod.get_real_price(discount_price_num)
        local real_discount_display = mod.format_currency_text(real_discount_formatted)

        if mod:get("show_zeros") then
          widget.content.discount_price = "{#color(" .. tostring(currency_text_color) .. ")}(" .. real_discount_display .. "){#reset()} " .. widget.content.discount_price
        elseif real_discount_formatted ~= 0 and real_discount_formatted ~= "0" and real_discount_formatted ~= "0.00" then
          widget.content.discount_price = "{#color(" .. tostring(currency_text_color) .. ")}(" .. real_discount_display .. "){#reset()} " .. widget.content.discount_price
        end
      end
    end

    if widget and widget.content and widget.content.price then
      widget.style.price.font_size = 20

      local price_num = nil

      if widget.content.element and widget.content.element.owned and mod:get("show_owned_prices") then
        if widget.content.element.discount ~= nil then
          price_num = mod.preprocess_price_content(tostring(widget.content.element.discount))
        else
          price_num = mod.preprocess_price_content(tostring(widget.content.element.price))
        end

        widget.content.price = tostring(price_num) .. " "
      else
        price_num = mod.preprocess_price_content(widget.content.price)
      end

      if price_num ~= nil then
        local real_price_formatted = mod.get_real_price(price_num)
        local real_price_display = mod.format_currency_text(real_price_formatted)

        if mod:get("show_zeros") then
          widget.content.price = "{#color(" .. tostring(currency_text_color) .. ")}(" .. real_price_display .. "){#reset()} " .. widget.content.price
        elseif real_price_formatted ~= 0 and real_price_formatted ~= "0" and real_price_formatted ~= "0.00" then
          widget.content.price = "{#color(" .. tostring(currency_text_color) .. ")}(" .. real_price_display .. "){#reset()} " .. widget.content.price
        end
      end
    end
  end
end)

mod.preprocess_price_content = function(price_content)
  local price_out = price_content:gsub("%s+", "")
  price_out = price_out:match("%d+")
  price_out = tonumber(price_out)

  return price_out
end

mod.get_real_price = function(price_num)
  local max_cpa_pa = mod.aquila_prices[#mod.aquila_prices].converted
  local min_cpa_pa = mod.aquila_prices[1].converted

  local current_aquilas = nil
  local real_price_formatted = 0
  local excess_aquilas = 0

  if mod.currency_display == "range" then
    real_price_formatted = string.format("%.2f", tonumber(price_num * min_cpa_pa)) .. "-" .. string.format("%.2f", tonumber(price_num * max_cpa_pa))
  elseif mod.currency_display == "min" then
    real_price_formatted = string.format("%.2f", tonumber(price_num * min_cpa_pa))
    excess_aquilas = (mod.aquila_prices[1].aquilas) - price_num
  elseif mod.currency_display == "personalized" then
    current_aquilas = tonumber(mod.player_aquilas) or 0
    real_price_formatted = 9

    if price_num <= current_aquilas then
      real_price_formatted = 0
    else
      for i = #mod.aquila_prices_sorted_by_price, 1, -1 do
        if (mod.aquila_prices_sorted_by_price[i].aquilas + current_aquilas) >= price_num then
          real_price_formatted = string.format("%.2f", tonumber(mod.aquila_prices_sorted_by_price[i].real))

          excess_aquilas = (mod.aquila_prices_sorted_by_price[i].aquilas + current_aquilas) - price_num

          if mod:get("show_excess_aquilas") and excess_aquilas > 0 then
            real_price_formatted = real_price_formatted .. ", +" .. excess_aquilas .. ""
          end

          break
        end
      end
    end
  else
    real_price_formatted = string.format("%.2f", tonumber(price_num * max_cpa_pa))
  end

  return real_price_formatted
end

-- Wait until the wallet promise is returned to get the player's aquila count
mod:hook_safe(CLASS.StoreView, "_setup_navigation_arrows", function (_self)
  if not mod:is_enabled() then return end

  mod.attempt_to_update_currency(_self)
end)

mod.attempt_to_update_currency = function(_self)
  if mod.made_purchase_so_skip_wallet_update_from_widget then
    mod.made_purchase_so_skip_wallet_update_from_widget = false
    return
  end

  if _self._wallet_element and _self._wallet_element._widgets_by_currency
    and _self._wallet_element._widgets_by_currency["aquilas"] and _self._wallet_element._widgets_by_currency["aquilas"].content
    and _self._wallet_element._widgets_by_currency["aquilas"].content.text ~= "" then
      mod.player_aquilas = _self._wallet_element._widgets_by_currency["aquilas"].content.text
      mod.player_aquilas = mod.player_aquilas:gsub("%s+", "")
      mod.player_aquilas = mod.player_aquilas:match("%d+")
      mod.player_aquilas = tonumber(mod.player_aquilas)
  end
end

-- Hook into the purchase event to temporarily update the player's aquila count used for calculations
mod:hook(CLASS.StoreItemDetailView, "_make_purchase", function (func, _self, is_bundle, offer, wallet_data, purchased_items)
  func(_self, is_bundle, offer, wallet_data, purchased_items)

  if not mod:is_enabled() then return end

  local amount_expected_to_be_deducted = tonumber(offer.price.amount.amount)
  local current_aquilas = tonumber(mod.player_aquilas) or 0
  local expected_new_aquilas_balance = current_aquilas - amount_expected_to_be_deducted

  mod.player_aquilas = expected_new_aquilas_balance
  mod.made_purchase_so_skip_wallet_update_from_widget = true
end)
