-- Checks the alert at each switch: both phases are set to 1 minute and run out one after
-- the other. Each end must play its sound three times, two seconds apart (see `sounds`), print
-- a chat line and show an on-screen message, and the next phase must wait, stopped, at its
-- full length.
--
-- Takes about two and a half minutes, so give it a longer timeout:
--   mise run wow:run -- dev/scenarios/alerts.lua -TimeoutSeconds 240
-- The lengths are set through the settings of the page in Options > AddOns, without opening
-- it. Puts both lengths back at the end and leaves the timer stopped at full length. If it
-- fails midway, the lengths may stay at 1 minute: check `restoredLengths` in the result.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget = BetterPlayTimerFrame
	local PLAY_LENGTH, BREAK_LENGTH = "BETTERPLAYTIMER_PLAY_LENGTH", "BETTERPLAYTIMER_BREAK_LENGTH"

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

	local oldPlay, oldBreak = Value(PLAY_LENGTH), Value(BREAK_LENGTH)
	run:Record("oldLengths", { play = oldPlay, ["break"] = oldBreak })
	Settings.SetValue(PLAY_LENGTH, 1)
	Settings.SetValue(BREAK_LENGTH, 1)

	run:Click(widget.RestartButton)
	run:Record("firstPhase", widget.PhaseLabel:GetText())
	run:Record("firstFull", widget.Countdown:GetText())
	run:Click(widget.PlayButton)
	run:Wait(61)
	run:Record("secondPhase", widget.PhaseLabel:GetText())
	run:Record("secondFull", widget.Countdown:GetText())
	run:Screenshot("first phase ended")

	run:Wait(1.5)
	run:Record("secondWaits", widget.Countdown:GetText())
	run:Click(widget.PlayButton)
	run:Wait(61)
	run:Record("thirdPhase", widget.PhaseLabel:GetText())
	run:Screenshot("second phase ended")

	Settings.SetValue(PLAY_LENGTH, oldPlay)
	Settings.SetValue(BREAK_LENGTH, oldBreak)
	run:Record("restoredLengths", { play = Value(PLAY_LENGTH), ["break"] = Value(BREAK_LENGTH) })
	run:Click(widget.RestartButton)
	run:Record("final", widget.Countdown:GetText())
end)
