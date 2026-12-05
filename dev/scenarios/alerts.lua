-- Checks the alert at each switch: both phases are set to 1 minute and run out one after
-- the other, with the sound at the end of play set to play twice. Each end must play its
-- sound as many times as set, two seconds apart (see `sounds` and `soundPlays`), print a chat
-- line and show an on-screen message, and the next phase must start counting down at once,
-- from its full length, without a press of Play.
--
-- Takes about two and a half minutes, so give it a longer timeout:
--   mise run wow:run -- dev/scenarios/alerts.lua -TimeoutSeconds 240
-- The lengths are set through the settings of the page in Options > AddOns, without opening
-- it. Puts the settings back at the end and leaves the timer stopped at full length. If it
-- fails midway, the lengths may stay at 1 minute: check `restored` in the result.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget = BetterPlayTimerFrame
	local PLAY_LENGTH, BREAK_LENGTH = "BETTERPLAYTIMER_PLAY_LENGTH", "BETTERPLAYTIMER_BREAK_LENGTH"
	local PLAY_PLAYS, BREAK_PLAYS = "BETTERPLAYTIMER_PLAY_SOUND_PLAYS", "BETTERPLAYTIMER_BREAK_SOUND_PLAYS"

	--- The value of one of BetterPlayTimer's settings in Options.
	---@param variable string
	---@return number|string
	local function Value(variable)
		return Settings.GetValue(variable) --[[@as number|string]] -- why: BetterPlayTimer registers it at login, so it is never nil
	end

	-- Every sound played from here on, in order; the hook lasts until the next reload.
	---@type integer[]
	local sounds = {}
	hooksecurefunc("PlaySound", function(soundKitID)
		sounds[#sounds + 1] = soundKitID
	end)
	run:Record("sounds", sounds)

	local oldPlay, oldBreak, oldPlayPlays = Value(PLAY_LENGTH), Value(BREAK_LENGTH), Value(PLAY_PLAYS)
	run:Record("old", { play = oldPlay, ["break"] = oldBreak, playSoundPlays = oldPlayPlays })
	Settings.SetValue(PLAY_LENGTH, 1)
	Settings.SetValue(BREAK_LENGTH, 1)
	Settings.SetValue(PLAY_PLAYS, 2)
	run:Record("soundPlays", { play = Value(PLAY_PLAYS), ["break"] = Value(BREAK_PLAYS) })

	run:Click(widget.StopButton)
	run:Click(widget.RestartButton)
	run:Record("firstPhase", widget.PhaseLabel:GetText())
	run:Record("firstFull", widget.Countdown:GetText())
	run:Click(widget.PlayButton)
	run:Wait(61)
	run:Record("secondPhase", widget.PhaseLabel:GetText())
	run:Record("secondAfterOneSecond", widget.Countdown:GetText())
	run:Screenshot("first phase ended")

	-- No Play: the second phase runs, ends, and the first starts again by itself.
	run:Wait(1.5)
	run:Record("secondRuns", widget.Countdown:GetText())
	run:Wait(59.5)
	run:Record("thirdPhase", widget.PhaseLabel:GetText())
	run:Record("thirdAfterTwoSeconds", widget.Countdown:GetText())
	run:Screenshot("second phase ended")

	run:Click(widget.StopButton)
	Settings.SetValue(PLAY_LENGTH, oldPlay)
	Settings.SetValue(BREAK_LENGTH, oldBreak)
	Settings.SetValue(PLAY_PLAYS, oldPlayPlays)
	run:Record(
		"restored",
		{ play = Value(PLAY_LENGTH), ["break"] = Value(BREAK_LENGTH), playSoundPlays = Value(PLAY_PLAYS) }
	)
	run:Click(widget.RestartButton)
	run:Record("final", widget.Countdown:GetText())
end)
