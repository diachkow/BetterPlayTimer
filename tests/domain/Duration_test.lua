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

function tests.test_typed_whole_minutes_within_bounds_are_a_length()
	lu.assertEquals({ Duration.ParseMinutes("25") }, { 25 })
	lu.assertEquals({ Duration.ParseMinutes(" 50 ") }, { 50 })
	lu.assertEquals({ Duration.ParseMinutes("1") }, { 1 })
	lu.assertEquals({ Duration.ParseMinutes("180") }, { 180 })
end

function tests.test_typed_length_outside_bounds_is_rejected()
	lu.assertEquals({ Duration.ParseMinutes("0") }, { nil, "too_short" })
	lu.assertEquals({ Duration.ParseMinutes("181") }, { nil, "too_long" })
	lu.assertEquals({ Duration.ParseMinutes("99999999999999999999") }, { nil, "too_long" })
end

function tests.test_typed_text_that_is_not_whole_minutes_is_rejected()
	for _, text in ipairs({ "", "  ", "abc", "2.5", "-5", "5m", "1 0" }) do
		lu.assertEquals({ Duration.ParseMinutes(text) }, { nil, "not_a_number" }, text)
	end
end

return tests
