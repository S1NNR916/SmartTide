local mod = get_mod("PenanceAdvisor")

mod.navigation = mod.navigation or {}

local function find_category_index(view, category_id)
	local category_button_config = view._category_button_config

	if not category_button_config or not category_id then
		return nil
	end

	for index, option in ipairs(category_button_config) do
		if option.category_id == category_id then
			return index
		end

		local child_categories = option.child_categories

		if child_categories then
			for i = 1, #child_categories do
				if child_categories[i] == category_id then
					return index
				end
			end
		end
	end

	return nil
end

local function find_widget_by_achievement_id(grid, achievement_id)
	if not grid then
		return nil
	end

	local ok, widgets = pcall(grid.widgets, grid)

	if not ok or not widgets then
		return nil
	end

	for i = 1, #widgets do
		local widget = widgets[i]
		local element = widget.content and widget.content.element

		if element and element.achievement_id == achievement_id then
			return widget
		end
	end

	return nil
end

mod.navigation.navigate_to_achievement = function (view, achievement_id)
	local penance_advisor = view._penance_advisor
	local runtime = penance_advisor and penance_advisor.runtime

	if not runtime or not achievement_id then
		return false
	end

	local definition = runtime.definitions and runtime.definitions[achievement_id]

	if not definition then
		return false
	end

	local grid = view._penance_grid
	local widget = find_widget_by_achievement_id(grid, achievement_id)

	if not widget then
		local target_index = find_category_index(view, definition.category)

		if not target_index then
			return false
		end

		if view._penance_category_index ~= target_index then
			view:_select_category(target_index)
			grid = view._penance_grid
			widget = find_widget_by_achievement_id(grid, achievement_id)
		end
	end

	if not widget or not grid then
		return false
	end

	grid:select_grid_widget(widget)

	return true
end
