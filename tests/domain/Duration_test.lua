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

function tests.test_a_typed_time_left_counts_minutes_and_seconds()
	lu.assertEquals({ Duration.ParseCountdown(25, 0) }, { 1500 })
	lu.assertEquals({ Duration.ParseCountdown(4, 30) }, { 270 })
	lu.assertEquals({ Duration.ParseCountdown(0, 59) }, { 59 })
end

function tests.test_a_typed_time_left_runs_from_one_second_to_three_hours()
	lu.assertEquals({ Duration.ParseCountdown(0, 1) }, { 1 })
	lu.assertEquals({ Duration.ParseCountdown(0, 0) }, { nil, "too_short" })
	lu.assertEquals({ Duration.ParseCountdown(180, 0) }, { 10800 })
	lu.assertEquals({ Duration.ParseCountdown(180, 1) }, { nil, "too_long" })
end

function tests.test_a_typed_time_left_takes_seconds_up_to_59()
	lu.assertEquals({ Duration.ParseCountdown(1, 60) }, { nil, "seconds_out_of_range" })
end

function tests.test_a_typed_time_left_that_is_not_whole_numbers_is_rejected()
	for _, pair in ipairs({ { 1.5, 0 }, { 0, 0.5 }, { -1, 30 }, { 0 / 0, 0 }, { math.huge, 0 }, { "5", 0 } }) do
		lu.assertEquals({ Duration.ParseCountdown(pair[1], pair[2]) }, { nil, "not_a_number" }, tostring(pair[1]))
	end
end

function tests.test_a_time_left_typed_in_chat_takes_minutes_or_minutes_and_seconds()
	lu.assertEquals({ Duration.ParseCountdownText("25") }, { 1500 })
	lu.assertEquals({ Duration.ParseCountdownText("25:30") }, { 1530 })
	lu.assertEquals({ Duration.ParseCountdownText("0:05") }, { 5 })
	lu.assertEquals({ Duration.ParseCountdownText("  4:00 ") }, { 240 })
end

function tests.test_a_time_left_typed_in_chat_keeps_the_bounds()
	lu.assertEquals({ Duration.ParseCountdownText("180:00") }, { 10800 })
	lu.assertEquals({ Duration.ParseCountdownText("181") }, { nil, "too_long" })
	lu.assertEquals({ Duration.ParseCountdownText("0") }, { nil, "too_short" })
	lu.assertEquals({ Duration.ParseCountdownText("1:60") }, { nil, "seconds_out_of_range" })
end

function tests.test_a_time_left_typed_in_chat_in_another_shape_is_rejected()
	for _, text in ipairs({ "", "abc", "25:5", "25:300", ":30", "1:30:00", "-5", "2.5", "25 30" }) do
		lu.assertEquals({ Duration.ParseCountdownText(text) }, { nil, "not_a_number" }, text)
	end
end

return tests
