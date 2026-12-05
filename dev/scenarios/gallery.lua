-- Takes the screenshots for the CurseForge gallery: the widget in a play and in a break
-- phase, the time dialog, and the addon's page in Options. Crop them into
-- docs/screenshots/ afterwards (see the commit that last changed that folder).
--
-- Changes no setting. It does reset the timer: it ends in a running Play phase at its full
-- length, as after a fresh login.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget = BetterPlayTimerFrame
	-- The widget shows a slash command's effect at its next tick (0.2 s).
	local TICK = 0.5

	-- A play phase part-way through, counting down.
	run:Slash("/bpt start")
	if widget.PhaseLabel:GetText() ~= "Play Phase" then
		run:Click(widget.SkipButton)
	end
	run:Slash("/bpt set 37:42")
	run:Wait(TICK)
	run:Record("play", { label = widget.PhaseLabel:GetText(), countdown = widget.Countdown:GetText() })
	run:Screenshot("play phase")

	-- A break part-way through.
	run:Click(widget.SkipButton)
	run:Slash("/bpt set 4:18")
	run:Wait(TICK)
	run:Record("break", { label = widget.PhaseLabel:GetText(), countdown = widget.Countdown:GetText() })
	run:Screenshot("break phase")

	-- The time dialog, opened by a click on the countdown.
	run:Click(widget.SkipButton)
	run:Slash("/bpt set 25:00")
	run:Slash("/bpt stop")
	run:Wait(TICK)
	run:Click(widget.CountdownButton)
	run:Wait(0.3)
	run:Record("dialogShown", BetterPlayTimerTimeDialog:IsShown())
	run:Screenshot("time dialog")
	run:Click(BetterPlayTimerTimeDialog.CancelButton)

	-- The page in Options > AddOns.
	run:Click(widget.OptionsButton)
	run:Wait(0.5)
	run:Record("optionsShown", SettingsPanel:IsShown())
	run:Screenshot("options page")
	HideUIPanel(SettingsPanel)
	run:Wait(0.3)

	-- A full Play phase, running, as after a login.
	run:Slash("/bpt start")
	run:Click(widget.RestartButton)
	run:Wait(TICK)
	run:Record("final", { label = widget.PhaseLabel:GetText(), countdown = widget.Countdown:GetText() })
end)
