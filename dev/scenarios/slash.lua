-- Checks /bpt and /betterplaytimer: start, stop and restart in any letter case and with
-- spaces around them, and the usage line for an empty or unknown argument. Then /bpt set:
-- with a time it sets the time left, with a time it can't read it prints its own usage line,
-- and alone it opens the time dialog. Ends with the timer stopped at the full length of its
-- current phase. Changes no setting.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget = BetterPlayTimerFrame
	-- The widget shows a slash command's effect at its next tick (0.2 s).
	local TICK = 0.5

	run:Slash("/bpt stop")
	run:Slash("/bpt restart")
	run:Wait(TICK)
	local full = widget.Countdown:GetText()
	run:Record("afterRestart", full)

	run:Slash("/bpt START")
	run:Wait(2.5)
	run:Record("afterStart", widget.Countdown:GetText())

	run:Slash("/betterplaytimer   stop  ")
	run:Wait(TICK)
	local stoppedAt = widget.Countdown:GetText()
	run:Wait(1.5)
	run:Record("afterStop", stoppedAt)
	run:Record("stopHolds", widget.Countdown:GetText() == stoppedAt)

	run:Slash("/bpt")
	run:Slash("/bpt nonsense")
	run:Screenshot("two usage lines in chat")

	run:Slash("/BPT Restart")
	run:Wait(TICK)
	run:Record("restartShowsFull", widget.Countdown:GetText() == full)

	run:Slash("/bpt set 12:34")
	run:Wait(TICK)
	run:Record("afterSetMinutesAndSeconds", widget.Countdown:GetText())
	run:Slash("/bpt SET  5 ")
	run:Wait(TICK)
	run:Record("afterSetMinutes", widget.Countdown:GetText())
	run:Slash("/bpt set 12:75")
	run:Wait(TICK)
	run:Record("afterSetInvalid", widget.Countdown:GetText())
	run:Slash("/bpt set")
	run:Wait(TICK)
	run:Record("setAloneOpensDialog", BetterPlayTimerTimeDialog:IsShown())
	run:Screenshot("set usage line and the dialog")
	run:Click(BetterPlayTimerTimeDialog.CancelButton)

	run:Slash("/bpt restart")
	run:Wait(TICK)
	run:Record("final", widget.Countdown:GetText())
end)
