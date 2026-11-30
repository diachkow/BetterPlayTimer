local lu = require("luaunit")
local Addon = require("Addon")

local Pomodoro = Addon.Load().Pomodoro

---@class FakeClock: PomodoroClock
---@field now number Advanced by hand.

---@class RaisedAlert
---@field endedPhase Phase
---@field sound string

---@class AlertRecorder: PomodoroAlerts
---@field raised RaisedAlert[]

---@type SoundCatalog
local SOUNDS = { keys = { "bell", "horn", "gong" }, defaults = { play = "bell", ["break"] = "horn" } }

---@class Session
---@field pomodoro Pomodoro
---@field clock FakeClock
---@field alerts AlertRecorder

---@param now number
---@return FakeClock
local function fakeClock(now)
	local clock = { now = now }
	---@return number
	function clock.Now()
		return clock.now
	end
	return clock
end

---@return AlertRecorder
local function alertRecorder()
	---@type RaisedAlert[]
	local raised = {}
	local alerts = { raised = raised }
	---@param endedPhase Phase
	---@param sound string
	function alerts.PhaseEnded(endedPhase, sound)
		table.insert(raised, { endedPhase = endedPhase, sound = sound })
	end
	return alerts
end

--- Loads the service the way the adapter will, at clock time `now`.
---@param saved any
---@param loadKind LoadKind
---@param now number
---@return Session
local function load(saved, loadKind, now)
	local clock = fakeClock(now)
	local alerts = alertRecorder()
	return {
		pomodoro = Pomodoro.New({ clock = clock, alerts = alerts }, SOUNDS, saved, loadKind),
		clock = clock,
		alerts = alerts,
	}
end

--- A first session: nothing saved yet.
---@return Session
local function firstSession()
	return load(nil, "login", 1000)
end

---@param phase Phase
---@param state TimerState
---@param remainingSeconds integer
---@param text string
---@return PomodoroView
local function view(phase, state, remainingSeconds, text)
	return { phase = phase, state = state, remainingSeconds = remainingSeconds, text = text }
end

---@type Settings
local DEFAULT_SETTINGS = {
	play = { lengthMinutes = 50, sound = "bell" },
	["break"] = { lengthMinutes = 5, sound = "horn" },
}

---@type table<string, fun()>
local tests = {}

-- Controls

function tests.test_first_session_shows_a_stopped_50_minute_play_phase_that_never_starts_by_itself()
	local s = firstSession()
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"))

	s.clock.now = 1000 + 3600
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"))
	lu.assertEquals(s.alerts.raised, {})
end

function tests.test_play_counts_down_whole_seconds_rounded_up()
	local s = firstSession()
	s.pomodoro.Start()

	s.clock.now = 1000.5
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 3000, "50:00"))
	s.clock.now = 1001
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2999, "49:59"))
	s.clock.now = 1000 + 2999.5
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 1, "00:01"))
end

function tests.test_play_while_running_changes_nothing()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 1100
	s.pomodoro.Start()
	s.clock.now = 1200
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2800, "46:40"))
end

function tests.test_stop_keeps_the_time_shown_and_play_resumes_from_it()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 1600.4 -- shows 40:00
	s.pomodoro.Stop()
	s.pomodoro.Stop()

	s.clock.now = 1900
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 2400, "40:00"))

	s.pomodoro.Start()
	s.clock.now = 1960
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2340, "39:00"))
end

function tests.test_restart_resets_the_phase_to_full_length_and_waits_for_play()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 1600
	s.pomodoro.Restart()

	s.clock.now = 1700
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"))
end

-- Skip

function tests.test_skip_from_play_waits_at_a_full_break_without_an_alert()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 1600
	s.pomodoro.Skip()

	s.clock.now = 1700
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, {})
end

function tests.test_skip_from_break_waits_at_a_full_play_phase_and_skipping_again_returns_to_break()
	local s = firstSession()
	s.pomodoro.Skip()
	s.pomodoro.Skip()
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"))

	s.pomodoro.Skip()
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, {})
end

function tests.test_skip_while_paused_for_afk_waits_for_play_even_after_the_return()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 1600
	s.pomodoro.PauseForAfk()
	s.pomodoro.Skip()
	s.pomodoro.ResumeAfterAfk()

	s.clock.now = 1700
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))
end

function tests.test_skip_as_the_phase_ends_moves_on_only_once()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 4000
	s.pomodoro.Skip()

	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell" } })
end

-- Phase end and alerts

function tests.test_play_phase_ending_alerts_once_and_switches_to_a_stopped_break()
	local s = firstSession()
	s.pomodoro.Start()

	s.clock.now = 3999.9
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 1, "00:01"))
	lu.assertEquals(s.alerts.raised, {})

	s.clock.now = 4000
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell" } })

	s.clock.now = 5000
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell" } })
end

function tests.test_break_ending_alerts_and_switches_to_a_stopped_play_phase()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 4000
	s.pomodoro.Tick()
	s.pomodoro.Start()

	s.clock.now = 4300
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"))
	lu.assertEquals(s.alerts.raised, {
		{ endedPhase = "play", sound = "bell" },
		{ endedPhase = "break", sound = "horn" },
	})
end

function tests.test_pressing_play_as_the_phase_ends_does_not_start_the_next_phase()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 4000
	s.pomodoro.Start()

	s.clock.now = 4100
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell" } })
end

function tests.test_alert_carries_the_sound_the_player_chose()
	local s = firstSession()
	s.pomodoro.SetSound("play", "gong")
	s.pomodoro.Start()
	s.clock.now = 4000
	s.pomodoro.Tick()
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "gong" } })
end

-- Settings changes

function tests.test_new_length_shows_at_once_on_a_phase_still_at_full_length()
	local s = firstSession()
	s.pomodoro.SetLength("play", 25)
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 1500, "25:00"))
end

function tests.test_new_length_leaves_a_started_phase_its_time_until_it_restarts()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 1600
	s.pomodoro.SetLength("play", 25)
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2400, "40:00"))

	s.pomodoro.Stop()
	s.pomodoro.SetLength("play", 30)
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 2400, "40:00"))

	s.pomodoro.Restart()
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 1800, "30:00"))
end

function tests.test_new_break_length_applies_when_the_break_comes()
	local s = firstSession()
	s.pomodoro.Start()
	s.pomodoro.SetLength("break", 10)
	s.clock.now = 4000
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 600, "10:00"))
end

-- AFK

function tests.test_going_afk_pauses_the_countdown_and_it_resumes_when_the_player_is_back()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 1600.4 -- shows 40:00
	s.pomodoro.PauseForAfk()
	s.clock.now = 1700
	s.pomodoro.PauseForAfk()

	s.clock.now = 1900
	lu.assertEquals(s.pomodoro.Tick(), view("play", "away", 2400, "40:00"))

	s.pomodoro.ResumeAfterAfk()
	s.pomodoro.ResumeAfterAfk()
	s.clock.now = 1960
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2340, "39:00"))
end

function tests.test_coming_back_from_afk_does_not_start_a_timer_that_was_stopped()
	local s = firstSession()
	s.pomodoro.PauseForAfk()
	s.pomodoro.ResumeAfterAfk()

	s.clock.now = 1100
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"))
end

function tests.test_stop_while_paused_for_afk_is_an_ordinary_stop_that_the_return_does_not_undo()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 1600
	s.pomodoro.PauseForAfk()
	s.pomodoro.Stop()
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 2400, "40:00"))

	s.pomodoro.ResumeAfterAfk()
	s.clock.now = 1700
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 2400, "40:00"))
end

function tests.test_restart_while_paused_for_afk_waits_for_play_even_after_the_return()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 1600
	s.pomodoro.PauseForAfk()
	s.pomodoro.Restart()
	s.pomodoro.ResumeAfterAfk()

	s.clock.now = 1700
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"))
end

function tests.test_pressing_play_while_afk_counts_as_normal()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 1600
	s.pomodoro.PauseForAfk()
	s.pomodoro.Start()

	s.clock.now = 1660
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2340, "39:00"))
	s.pomodoro.ResumeAfterAfk()
	s.clock.now = 1720
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2280, "38:00"))
end

function tests.test_going_afk_as_the_phase_ends_still_ends_it_with_its_alert()
	local s = firstSession()
	s.pomodoro.Start()
	s.clock.now = 4000
	s.pomodoro.PauseForAfk()
	s.pomodoro.ResumeAfterAfk()

	s.clock.now = 4100
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell" } })
end

function tests.test_reload_while_paused_for_afk_stays_paused_until_the_player_is_back()
	local before = firstSession()
	before.pomodoro.Start()
	before.clock.now = 1600
	before.pomodoro.PauseForAfk()
	local saved = before.pomodoro.Save()

	local after = load(saved, "reload", 1700)
	lu.assertEquals(after.pomodoro.Tick(), view("play", "away", 2400, "40:00"))
	after.pomodoro.ResumeAfterAfk()
	after.clock.now = 1760
	lu.assertEquals(after.pomodoro.Tick(), view("play", "running", 2340, "39:00"))
end

function tests.test_relog_while_paused_for_afk_comes_back_stopped_and_stays_stopped()
	local before = firstSession()
	before.pomodoro.Start()
	before.clock.now = 1600
	before.pomodoro.PauseForAfk()
	local saved = before.pomodoro.Save()

	local after = load(saved, "login", 90000)
	after.pomodoro.ResumeAfterAfk()
	after.clock.now = 90100
	lu.assertEquals(after.pomodoro.Tick(), view("play", "stopped", 2400, "40:00"))
end

-- Persistence

function tests.test_reload_keeps_a_running_timer_running_without_losing_the_reload_seconds()
	local before = firstSession()
	before.pomodoro.Start()
	before.clock.now = 1600
	local saved = before.pomodoro.Save()

	local after = load(saved, "reload", 1630)
	lu.assertEquals(after.pomodoro.Tick(), view("play", "running", 2370, "39:30"))
end

function tests.test_phase_that_ends_during_a_reload_alerts_after_it()
	local before = firstSession()
	before.pomodoro.Start()
	before.clock.now = 3990
	local saved = before.pomodoro.Save()

	local after = load(saved, "reload", 4010)
	lu.assertEquals(after.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))
	lu.assertEquals(after.alerts.raised, { { endedPhase = "play", sound = "bell" } })
end

function tests.test_relog_brings_the_timer_back_stopped_with_the_time_left_at_logout()
	local before = firstSession()
	before.pomodoro.Start()
	before.clock.now = 1600
	local saved = before.pomodoro.Save()

	local after = load(saved, "login", 90000)
	lu.assertEquals(after.pomodoro.Tick(), view("play", "stopped", 2400, "40:00"))
	after.clock.now = 95000
	lu.assertEquals(after.pomodoro.Tick(), view("play", "stopped", 2400, "40:00"))
end

function tests.test_settings_survive_a_relog()
	local before = firstSession()
	before.pomodoro.SetLength("play", 25)
	before.pomodoro.SetLength("break", 10)
	before.pomodoro.SetSound("play", "gong")
	local saved = before.pomodoro.Save()

	local after = load(saved, "login", 50)
	lu.assertEquals(after.pomodoro.GetSettings(), {
		play = { lengthMinutes = 25, sound = "gong" },
		["break"] = { lengthMinutes = 10, sound = "horn" },
	})
	lu.assertEquals(after.pomodoro.Tick(), view("play", "stopped", 1500, "25:00"))
end

function tests.test_saved_data_that_is_not_valid_falls_back_to_defaults()
	local cases = {
		"junk",
		{},
		{ settings = "x", timer = 5 },
		{
			settings = {
				play = { lengthMinutes = 0, sound = "kazoo" },
				["break"] = { lengthMinutes = 2.5, sound = 7 },
			},
			timer = { phase = "lunch", remainingSeconds = 60 },
		},
		{ settings = { play = { lengthMinutes = 181 } }, timer = { phase = "play", remainingSeconds = 10801 } },
	}
	for i, saved in ipairs(cases) do
		local s = load(saved, "login", 1000)
		lu.assertEquals(s.pomodoro.GetSettings(), DEFAULT_SETTINGS, "case " .. i)
		lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"), "case " .. i)
	end
end

function tests.test_valid_saved_values_are_kept_beside_invalid_ones()
	local s = load({
		settings = {
			play = { lengthMinutes = 25, sound = "kazoo" },
			["break"] = { lengthMinutes = 999, sound = "gong" },
		},
		timer = { phase = "break", remainingSeconds = -3 },
	}, "login", 1000)
	lu.assertEquals(s.pomodoro.GetSettings(), {
		play = { lengthMinutes = 25, sound = "bell" },
		["break"] = { lengthMinutes = 5, sound = "gong" },
	})
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))
end

function tests.test_reload_with_an_impossible_end_time_comes_back_stopped()
	local saved = { timer = { phase = "play", remainingSeconds = 1200, endsAt = 1e300 } }
	local s = load(saved, "reload", 1000)
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 1200, "20:00"))
end

return tests
