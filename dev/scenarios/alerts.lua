-- Checks the alert at each switch: both phases are set to 1 minute and run out one after
-- the other. Each end must play its sound, print a chat line and show an on-screen message,
-- and the next phase must wait, stopped, at its full length.
--
-- Takes about two and a half minutes, so give it a longer timeout:
--   mise run wow:run -- dev/scenarios/alerts.lua -TimeoutSeconds 240
-- Puts both lengths back at the end and leaves the timer stopped at full length. If it
-- fails midway, the lengths may stay at 1 minute: check `restoredLengths` in the result.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget, settings = BetterPlayTimerFrame, BetterPlayTimerSettingsFrame

	-- Every sound played from here on, in order; the hook lasts until the next reload.
	---@type integer[]
	local sounds = {}
	hooksecurefunc("PlaySound", function(soundKitID)
		sounds[#sounds + 1] = soundKitID
	end)
	run:Record("sounds", sounds)

	--- Types a length into the settings window, which must be open.
	---@param phase Phase
	---@param text string
	local function TypeLength(phase, text)
		local input = settings.LengthInputs[phase]
		input:SetFocus()
		input:SetText(text)
		input:ClearFocus()
	end

	run:Click(widget.SettingsButton)
	local oldPlay, oldBreak = settings.LengthInputs.play:GetText(), settings.LengthInputs["break"]:GetText()
	run:Record("oldLengths", { play = oldPlay, ["break"] = oldBreak })
	TypeLength("play", "1")
	TypeLength("break", "1")
	run:Click(settings.CloseButton)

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

	run:Click(widget.SettingsButton)
	TypeLength("play", oldPlay)
	TypeLength("break", oldBreak)
	run:Record("restoredLengths", {
		play = settings.LengthInputs.play:GetText(),
		["break"] = settings.LengthInputs["break"]:GetText(),
	})
	run:Click(settings.CloseButton)
	run:Click(widget.RestartButton)
	run:Record("final", widget.Countdown:GetText())
end)
