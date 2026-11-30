-- Checks the widget and its settings window: Play, Stop and Restart drive the countdown, a
-- tooltip shows, the settings window shows the settings, rejects a bad length, opens its
-- sound menu, and closes with Escape and with its X.
--
-- Changes no setting (the only length typed is rejected). It does reset the timer: it ends
-- stopped at the full length of the phase it found. Escape is simulated with
-- CloseSpecialWindows, which also closes any other open window such as the bags.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget, settings = BetterPlayTimerFrame, BetterPlayTimerSettingsFrame
	run:Record("phase", widget.PhaseLabel:GetText())
	run:Record("countdownAtLoad", widget.Countdown:GetText())
	run:Screenshot("widget at load")

	-- Restart shows the full length; Play counts down; Stop holds the time.
	run:Click(widget.RestartButton)
	run:Record("afterRestart", widget.Countdown:GetText())
	run:Click(widget.PlayButton)
	run:Wait(2.5)
	run:Record("afterPlay", widget.Countdown:GetText())
	run:Click(widget.StopButton)
	local stoppedAt = widget.Countdown:GetText()
	run:Wait(1.5)
	run:Record("afterStop", stoppedAt)
	run:Record("stopHolds", widget.Countdown:GetText() == stoppedAt)

	local onEnter = assert(widget.RestartButton:GetScript("OnEnter"))
	onEnter(widget.RestartButton)
	run:Record("tooltipShown", GameTooltip:IsShown())
	run:Screenshot("restart button tooltip")
	GameTooltip:Hide()

	run:Click(widget.SettingsButton)
	run:Record("settingsShown", settings:IsShown())
	run:Record(
		"lengths",
		{ play = settings.LengthInputs.play:GetText(), ["break"] = settings.LengthInputs["break"]:GetText() }
	)
	run:Record("sounds", {
		play = settings.SoundDropdowns.play.Text:GetText(),
		["break"] = settings.SoundDropdowns["break"].Text:GetText(),
	})
	run:Screenshot("settings window")

	local input = settings.LengthInputs.play
	local oldLength = input:GetText()
	input:SetFocus()
	input:SetText("abc")
	input:ClearFocus()
	run:Wait(0.2)
	run:Record("badLengthError", settings.LengthErrors.play:GetText())
	run:Record("badLengthKeepsOld", input:GetText() == oldLength)
	run:Screenshot("rejected length")

	settings.SoundDropdowns.play:OpenMenu()
	run:Wait(0.3)
	run:Screenshot("sound menu open")
	settings.SoundDropdowns.play:CloseMenu()

	CloseSpecialWindows() -- what Escape does
	run:Record("closedByEscape", not settings:IsShown())
	run:Click(widget.SettingsButton)
	run:Click(settings.CloseButton)
	run:Record("closedByButton", not settings:IsShown())

	run:Click(widget.RestartButton)
	run:Record("final", widget.Countdown:GetText())
end)
