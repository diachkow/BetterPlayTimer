local lu = require("luaunit")
local Addon = require("Addon")

local Settings = Addon.Load().Settings

---@type table<string, fun()>
local tests = {}

function tests.test_sound_plays_from_the_slider_round_to_a_whole_number_from_1_to_5()
	lu.assertEquals({ Settings.ParseSoundPlays(1) }, { 1 })
	lu.assertEquals({ Settings.ParseSoundPlays(3) }, { 3 })
	lu.assertEquals({ Settings.ParseSoundPlays(5) }, { 5 })
	lu.assertEquals({ Settings.ParseSoundPlays(0.5) }, { 1 })
	lu.assertEquals({ Settings.ParseSoundPlays(5.4) }, { 5 })
end

function tests.test_sound_plays_outside_1_to_5_or_not_a_number_are_rejected()
	lu.assertEquals({ Settings.ParseSoundPlays(0.4) }, { nil, "too_few" })
	lu.assertEquals({ Settings.ParseSoundPlays(5.5) }, { nil, "too_many" })
	lu.assertEquals({ Settings.ParseSoundPlays("3") }, { nil, "not_a_number" })
	lu.assertEquals({ Settings.ParseSoundPlays(0 / 0) }, { nil, "not_a_number" })
end

return tests
