local lu = require("luaunit")
local Addon = require("Addon")

local Duration = Addon.Load().Duration

---@type table<string, fun()>
local tests = {}

function tests.test_countdown_shows_minutes_and_seconds()
	lu.assertEquals(Duration.Format(3000), "50:00")
	lu.assertEquals(Duration.Format(300), "05:00")
	lu.assertEquals(Duration.Format(59), "00:59")
	lu.assertEquals(Duration.Format(0), "00:00")
end

function tests.test_countdown_of_100_minutes_or_more_shows_three_minute_digits()
	lu.assertEquals(Duration.Format(5999), "99:59")
	lu.assertEquals(Duration.Format(6000), "100:00")
	lu.assertEquals(Duration.Format(10800), "180:00")
end

function tests.test_a_slider_value_rounds_to_whole_minutes_within_bounds()
	lu.assertEquals({ Duration.ParseMinutes(25) }, { 25 })
	lu.assertEquals({ Duration.ParseMinutes(24.6) }, { 25 })
	lu.assertEquals({ Duration.ParseMinutes(25.4) }, { 25 })
	lu.assertEquals({ Duration.ParseMinutes(0.5) }, { 1 })
	lu.assertEquals({ Duration.ParseMinutes(180.4) }, { 180 })
end

function tests.test_a_slider_value_outside_bounds_is_rejected()
	lu.assertEquals({ Duration.ParseMinutes(0.4) }, { nil, "too_short" })
	lu.assertEquals({ Duration.ParseMinutes(-5) }, { nil, "too_short" })
	lu.assertEquals({ Duration.ParseMinutes(180.5) }, { nil, "too_long" })
	lu.assertEquals({ Duration.ParseMinutes(math.huge) }, { nil, "too_long" })
end

function tests.test_a_value_that_is_not_a_number_is_rejected()
	for _, value in ipairs({ 0 / 0, "25", true }) do
		lu.assertEquals({ Duration.ParseMinutes(value) }, { nil, "not_a_number" }, tostring(value))
	end
	lu.assertEquals({ Duration.ParseMinutes(nil) }, { nil, "not_a_number" })
end

return tests
