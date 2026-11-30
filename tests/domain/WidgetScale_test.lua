local lu = require("luaunit")
local Addon = require("Addon")

local WidgetScale = Addon.Load().WidgetScale

---@type table<string, fun()>
local tests = {}

function tests.test_a_scale_rounds_to_the_nearest_five_percent()
	lu.assertEquals({ WidgetScale.ParsePercent(100) }, { 100 })
	lu.assertEquals({ WidgetScale.ParsePercent(125) }, { 125 })
	lu.assertEquals({ WidgetScale.ParsePercent(123) }, { 125 })
	lu.assertEquals({ WidgetScale.ParsePercent(122.4) }, { 120 })
	lu.assertEquals({ WidgetScale.ParsePercent(47.5) }, { 50 })
	lu.assertEquals({ WidgetScale.ParsePercent(202.4) }, { 200 })
end

function tests.test_a_scale_outside_50_to_200_percent_is_rejected()
	lu.assertEquals({ WidgetScale.ParsePercent(47.4) }, { nil, "too_small" })
	lu.assertEquals({ WidgetScale.ParsePercent(0) }, { nil, "too_small" })
	lu.assertEquals({ WidgetScale.ParsePercent(-100) }, { nil, "too_small" })
	lu.assertEquals({ WidgetScale.ParsePercent(202.5) }, { nil, "too_large" })
	lu.assertEquals({ WidgetScale.ParsePercent(math.huge) }, { nil, "too_large" })
end

function tests.test_a_scale_that_is_not_a_number_is_rejected()
	for _, value in ipairs({ 0 / 0, "100", true, {} }) do
		lu.assertEquals({ WidgetScale.ParsePercent(value) }, { nil, "not_a_number" }, tostring(value))
	end
	lu.assertEquals({ WidgetScale.ParsePercent(nil) }, { nil, "not_a_number" })
end

return tests
