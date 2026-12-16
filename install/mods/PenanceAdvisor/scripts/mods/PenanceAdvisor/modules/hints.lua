local mod = get_mod("PenanceAdvisor")

mod.hints = mod.hints or {}

mod.hints.tip_for = function (id)
	local data = mod.penance_hints_data

	if not data then
		return nil
	end

	local entry = data[id]

	if not entry or type(entry.tip) ~= "string" or entry.tip == "" then
		return nil
	end

	return entry.tip
end
