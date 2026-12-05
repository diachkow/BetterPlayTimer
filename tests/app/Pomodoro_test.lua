local lu = require("luaunit")
local Addon = require("Addon")

local Pomodoro = Addon.Load().Pomodoro

---@class FakeClock: PomodoroClock
---@field now number Advanced by hand.
---@field wall integer The wall clock, advanced by hand.

---@class RaisedAlert
---@field endedPhase Phase
---@field sound string
---@field soundPlays integer

---@class AlertRecorder: PomodoroAlerts
---@field raised RaisedAlert[]

---@type SoundCatalog
local SOUNDS = { keys = { "bell", "horn", "gong" }, defaults = { play = "bell", ["break"] = "horn" } }

---@class Session
---@field pomodoro Pomodoro
---@field clock FakeClock
---@field alerts AlertRecorder

--- An arbitrary wall-clock time (November 2023) for sessions that don't care about it.
local WALL = 1700000000

---@param now number
---@param wall integer
---@return FakeClock
local function fakeClock(now, wall)
	local clock = { now = now, wall = wall }
	---@return number
	function clock.Now()
		return clock.now
	end
	---@return integer
	function clock.WallTime()
		return clock.wall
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
	---@param soundPlays integer
	function alerts.PhaseEnded(endedPhase, sound, soundPlays)
		table.insert(raised, { endedPhase = endedPhase, sound = sound, soundPlays = soundPlays })
	end
	return alerts
end

--- Loads the service the way the adapter will, at clock time `now` and wall-clock time
--- `wall` (WALL when omitted).
---@param saved any
---@param loadKind LoadKind
---@param now number
---@param wall integer?
---@return Session
local function load(saved, loadKind, now, wall)
	local clock = fakeClock(now, wall or WALL)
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
	play = { lengthMinutes = 50, sound = "bell", soundPlays = 3 },
	["break"] = { lengthMinutes = 5, sound = "horn", soundPlays = 3 },
}

---@type table<string, fun()>
local tests = {}

-- Controls

function tests.test_first_session_starts_a_50_minute_play_phase_at_once()
	local s = firstSession()
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 3000, "50:00"))

	s.clock.now = 1001
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2999, "49:59"))
end

function tests.test_countdown_shows_whole_seconds_rounded_up()
	local s = firstSession()
	s.clock.now = 1000.5
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 3000, "50:00"))
	s.clock.now = 1000 + 2999.5
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 1, "00:01"))
end

function tests.test_play_while_running_changes_nothing()
	local s = firstSession()
	s.clock.now = 1100
	s.pomodoro.Start()
	s.clock.now = 1200
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2800, "46:40"))
end

function tests.test_stop_keeps_the_time_shown_and_play_resumes_from_it()
	local s = firstSession()
	s.clock.now = 1600.4 -- shows 40:00
	s.pomodoro.Stop()
	s.pomodoro.Stop()

	s.clock.now = 1900
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 2400, "40:00"))

	s.pomodoro.Start()
	s.clock.now = 1960
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2340, "39:00"))
end

function tests.test_restart_while_running_counts_the_full_length_down_at_once()
	local s = firstSession()
	s.clock.now = 1600
	s.pomodoro.Restart()

	s.clock.now = 1700
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2900, "48:20"))
end

function tests.test_restart_while_stopped_resets_the_phase_and_waits_for_play()
	local s = firstSession()
	s.clock.now = 1600
	s.pomodoro.Stop()
	s.pomodoro.Restart()

	s.clock.now = 1700
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"))
end

-- Skip

function tests.test_skip_while_running_starts_a_full_break_at_once_without_an_alert()
	local s = firstSession()
	s.clock.now = 1600
	s.pomodoro.Skip()

	s.clock.now = 1700
	lu.assertEquals(s.pomodoro.Tick(), view("break", "running", 200, "03:20"))
	lu.assertEquals(s.alerts.raised, {})
end

function tests.test_skip_while_stopped_waits_at_the_other_phase_and_skipping_again_returns()
	local s = firstSession()
	s.pomodoro.Stop()
	s.pomodoro.Skip()
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 300, "05:00"))

	s.pomodoro.Skip()
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"))
	lu.assertEquals(s.alerts.raised, {})
end

function tests.test_skip_as_the_phase_ends_moves_on_only_once()
	local s = firstSession()
	s.clock.now = 4000
	s.pomodoro.Skip()

	lu.assertEquals(s.pomodoro.Tick(), view("break", "running", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell", soundPlays = 3 } })
end

-- Setting the time left

function tests.test_time_set_on_a_stopped_phase_waits_for_play_and_restart_brings_back_the_full_length()
	local s = firstSession()
	s.pomodoro.Stop()
	s.pomodoro.SetRemaining(1530)
	s.clock.now = 1100
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 1530, "25:30"))

	s.pomodoro.Start()
	s.clock.now = 1160
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 1470, "24:30"))

	s.pomodoro.Stop()
	s.pomodoro.Restart()
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 3000, "50:00"))
end

function tests.test_time_set_on_a_running_phase_keeps_running_and_ends_with_its_alert()
	local s = firstSession()
	s.clock.now = 1600
	s.pomodoro.SetRemaining(10)
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 10, "00:10"))
	lu.assertEquals(s.alerts.raised, {})

	s.clock.now = 1610
	lu.assertEquals(s.pomodoro.Tick(), view("break", "running", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell", soundPlays = 3 } })
end

-- Phase end and alerts

function tests.test_play_phase_ending_alerts_once_and_starts_the_break_at_once()
	local s = firstSession()
	s.clock.now = 3999.9
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 1, "00:01"))
	lu.assertEquals(s.alerts.raised, {})

	s.clock.now = 4000
	lu.assertEquals(s.pomodoro.Tick(), view("break", "running", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell", soundPlays = 3 } })

	s.clock.now = 4100
	lu.assertEquals(s.pomodoro.Tick(), view("break", "running", 200, "03:20"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell", soundPlays = 3 } })
end

function tests.test_break_ending_alerts_and_starts_the_play_phase_at_once()
	local s = firstSession()
	s.clock.now = 4000
	s.pomodoro.Tick()

	s.clock.now = 4300
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 3000, "50:00"))
	s.clock.now = 4360
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2940, "49:00"))
	lu.assertEquals(s.alerts.raised, {
		{ endedPhase = "play", sound = "bell", soundPlays = 3 },
		{ endedPhase = "break", sound = "horn", soundPlays = 3 },
	})
end

function tests.test_next_phase_counts_from_when_its_alert_plays()
	local s = firstSession()
	s.clock.now = 4010 -- the first tick after the end comes late
	lu.assertEquals(s.pomodoro.Tick(), view("break", "running", 300, "05:00"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell", soundPlays = 3 } })
end

function tests.test_pressing_play_as_the_phase_ends_moves_on_only_once()
	local s = firstSession()
	s.clock.now = 4000
	s.pomodoro.Start()

	s.clock.now = 4100
	lu.assertEquals(s.pomodoro.Tick(), view("break", "running", 200, "03:20"))
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell", soundPlays = 3 } })
end

function tests.test_alert_carries_the_sound_the_player_chose()
	local s = firstSession()
	s.pomodoro.SetSound("play", "gong")
	s.clock.now = 4000
	s.pomodoro.Tick()
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "gong", soundPlays = 3 } })
end

function tests.test_alert_plays_the_sound_as_many_times_as_the_player_chose()
	local s = firstSession()
	s.pomodoro.SetSoundPlays("play", 1)
	s.clock.now = 4000
	s.pomodoro.Tick()
	lu.assertEquals(s.alerts.raised, { { endedPhase = "play", sound = "bell", soundPlays = 1 } })
end

-- Settings changes

function tests.test_new_length_shows_at_once_on_a_stopped_phase_still_at_full_length()
	local s = firstSession()
	s.pomodoro.Stop()
	s.pomodoro.SetLength("play", 25)
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 1500, "25:00"))
end

function tests.test_new_length_leaves_a_started_phase_its_time_until_it_restarts()
	local s = firstSession()
	s.clock.now = 1600
	s.pomodoro.SetLength("play", 25)
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 2400, "40:00"))

	s.pomodoro.Restart()
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 1500, "25:00"))
end

function tests.test_new_break_length_applies_when_the_break_comes()
	local s = firstSession()
	s.pomodoro.SetLength("break", 10)
	s.clock.now = 4000
	lu.assertEquals(s.pomodoro.Tick(), view("break", "running", 600, "10:00"))
end

-- Persistence

function tests.test_reload_keeps_a_running_timer_running_without_losing_the_reload_seconds()
	local before = firstSession()
	before.clock.now = 1600
	local saved = before.pomodoro.Save()

	local after = load(saved, "reload", 1630)
	lu.assertEquals(after.pomodoro.Tick(), view("play", "running", 2370, "39:30"))
end

function tests.test_reload_keeps_a_stopped_timer_stopped()
	local before = firstSession()
	before.clock.now = 1600
	before.pomodoro.Stop()
	local saved = before.pomodoro.Save()

	local after = load(saved, "reload", 1630)
	after.clock.now = 1700
	lu.assertEquals(after.pomodoro.Tick(), view("play", "stopped", 2400, "40:00"))
end

function tests.test_phase_that_ends_during_a_reload_alerts_after_it()
	local before = firstSession()
	before.clock.now = 3990
	local saved = before.pomodoro.Save()

	local after = load(saved, "reload", 4010)
	lu.assertEquals(after.pomodoro.Tick(), view("break", "running", 300, "05:00"))
	lu.assertEquals(after.alerts.raised, { { endedPhase = "play", sound = "bell", soundPlays = 3 } })
end

function tests.test_reload_with_nothing_saved_starts_a_play_phase_at_once()
	local s = load(nil, "reload", 1000)
	lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 3000, "50:00"))
end

function tests.test_relog_counts_down_from_the_time_left_at_logout_at_once()
	local before = firstSession()
	before.clock.now = 1600
	local saved = before.pomodoro.Save()

	local after = load(saved, "login", 90000, WALL + 600)
	lu.assertEquals(after.pomodoro.Tick(), view("play", "running", 2400, "40:00"))
	after.clock.now = 90060
	lu.assertEquals(after.pomodoro.Tick(), view("play", "running", 2340, "39:00"))
end

function tests.test_relog_starts_a_timer_that_was_stopped_at_logout()
	local before = firstSession()
	before.clock.now = 1600
	before.pomodoro.Stop()
	local saved = before.pomodoro.Save()

	local after = load(saved, "login", 90000, WALL + 600)
	after.clock.now = 90060
	lu.assertEquals(after.pomodoro.Tick(), view("play", "running", 2340, "39:00"))
end

function tests.test_relog_within_thirty_minutes_keeps_the_phase_and_its_time()
	local before = firstSession()
	before.pomodoro.Skip()
	before.clock.now = 1100
	local saved = before.pomodoro.Save()

	local after = load(saved, "login", 50, WALL + 30 * 60)
	lu.assertEquals(after.pomodoro.Tick(), view("break", "running", 200, "03:20"))
end

function tests.test_relog_after_more_than_thirty_minutes_starts_a_fresh_play_phase()
	local before = firstSession()
	before.pomodoro.Skip()
	before.clock.now = 1100
	local saved = before.pomodoro.Save()

	local after = load(saved, "login", 50, WALL + 30 * 60 + 1)
	lu.assertEquals(after.pomodoro.Tick(), view("play", "running", 3000, "50:00"))
	lu.assertEquals(after.alerts.raised, {})
end

function tests.test_relog_keeps_the_settings_after_a_long_absence()
	local before = firstSession()
	before.pomodoro.SetLength("play", 25)
	local saved = before.pomodoro.Save()

	local after = load(saved, "login", 50, WALL + 86400)
	lu.assertEquals(after.pomodoro.GetSettings().play.lengthMinutes, 25)
	lu.assertEquals(after.pomodoro.Tick(), view("play", "running", 1500, "25:00"))
end

function tests.test_relog_with_no_usable_save_time_starts_a_fresh_play_phase()
	local cases = {
		{ phase = "break", remainingSeconds = 200 }, -- saved before v0.2.1
		{ phase = "break", remainingSeconds = 200, savedAt = "yesterday" },
		{ phase = "break", remainingSeconds = 200, savedAt = WALL + 60 }, -- the clock went back
	}
	for i, timer in ipairs(cases) do
		local s = load({ timer = timer }, "login", 50)
		lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 3000, "50:00"), "case " .. i)
	end
end

function tests.test_reload_keeps_the_timer_however_old_its_save_time()
	local saved = { timer = { phase = "break", remainingSeconds = 200, savedAt = 0 } }
	local s = load(saved, "reload", 1000)
	lu.assertEquals(s.pomodoro.Tick(), view("break", "stopped", 200, "03:20"))
end

function tests.test_settings_survive_a_relog()
	local before = firstSession()
	before.pomodoro.SetLength("play", 25)
	before.pomodoro.SetLength("break", 10)
	before.pomodoro.SetSound("play", "gong")
	before.pomodoro.SetSoundPlays("play", 5)
	local saved = before.pomodoro.Save()

	local after = load(saved, "login", 50)
	lu.assertEquals(after.pomodoro.GetSettings(), {
		play = { lengthMinutes = 25, sound = "gong", soundPlays = 5 },
		["break"] = { lengthMinutes = 10, sound = "horn", soundPlays = 3 },
	})
end

function tests.test_saved_data_that_is_not_valid_falls_back_to_defaults()
	local cases = {
		"junk",
		{},
		{ settings = "x", timer = 5 },
		{
			settings = {
				play = { lengthMinutes = 0, sound = "kazoo", soundPlays = 0 },
				["break"] = { lengthMinutes = 2.5, sound = 7, soundPlays = 6 },
			},
			timer = { phase = "lunch", remainingSeconds = 60 },
		},
		{
			settings = { play = { lengthMinutes = 181, soundPlays = 2.5 } },
			timer = { phase = "play", remainingSeconds = 10801 },
		},
	}
	for i, saved in ipairs(cases) do
		local s = load(saved, "login", 1000)
		lu.assertEquals(s.pomodoro.GetSettings(), DEFAULT_SETTINGS, "case " .. i)
		lu.assertEquals(s.pomodoro.Tick(), view("play", "running", 3000, "50:00"), "case " .. i)
	end
end

function tests.test_valid_saved_values_are_kept_beside_invalid_ones()
	local s = load({
		settings = {
			play = { lengthMinutes = 25, sound = "kazoo", soundPlays = 1 },
			["break"] = { lengthMinutes = 999, sound = "gong", soundPlays = 5 },
		},
		timer = { phase = "break", remainingSeconds = -3, savedAt = WALL },
	}, "login", 1000)
	lu.assertEquals(s.pomodoro.GetSettings(), {
		play = { lengthMinutes = 25, sound = "bell", soundPlays = 1 },
		["break"] = { lengthMinutes = 5, sound = "gong", soundPlays = 5 },
	})
	lu.assertEquals(s.pomodoro.Tick(), view("break", "running", 300, "05:00"))
end

function tests.test_reload_with_an_impossible_end_time_comes_back_stopped()
	local saved = { timer = { phase = "play", remainingSeconds = 1200, endsAt = 1e300 } }
	local s = load(saved, "reload", 1000)
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 1200, "20:00"))
end

function tests.test_reload_of_a_timer_that_v0_1_paused_for_afk_comes_back_stopped()
	local saved = { timer = { phase = "play", remainingSeconds = 2400, away = true } }
	local s = load(saved, "reload", 1000)
	s.clock.now = 1100
	lu.assertEquals(s.pomodoro.Tick(), view("play", "stopped", 2400, "40:00"))
end

return tests
