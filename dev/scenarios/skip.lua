-- Checks Skip: from Play it goes to Break at its full length and back again, from the
-- button and from /bpt skip. A running countdown keeps running in the new phase; a stopped
-- one waits. Its tooltip names the phase it skips to. Changes no setting; ends stopped at
-- the full length of the phase it found.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget = BetterPlayTimerFrame
	-- The widget shows a slash command's effect at its next tick (0.2 s).
	local TICK = 0.5

	--- What the widget shows now.
	---@return table
	local function Shown()
		return { label = widget.PhaseLabel:GetText(), countdown = widget.Countdown:GetText() }
	end

	--- The Skip tooltip's title, shown as the mouse would.
	---@return string?
	local function SkipTooltip()
		local onEnter = assert(widget.SkipButton:GetScript("OnEnter"))
		onEnter(widget.SkipButton)
		return GameTooltipTextLeft1:GetText()
	end

	-- Start from Play at its full length, stopped.
	run:Click(widget.StopButton)
	run:Click(widget.RestartButton)
	local startLabel = widget.PhaseLabel:GetText()
	run:Record("startLabel", startLabel)
	if startLabel ~= "Play Phase" then
		run:Click(widget.SkipButton)
	end
	run:Record("start", Shown())
	run:Record("tooltipInPlay", SkipTooltip() or "(none)")
	GameTooltip:Hide()
	run:Screenshot("widget with five buttons, in Play")

	-- Skip while running: Break at full length, counting down at once.
	run:Click(widget.PlayButton)
	run:Wait(2.5)
	run:Record("runningBeforeSkip", Shown())
	run:Click(widget.SkipButton)
	run:Record("afterSkip", Shown())
	run:Wait(1.5)
	run:Record("breakRuns", Shown())
	run:Record("tooltipInBreak", SkipTooltip() or "(none)")
	run:Screenshot("skipped to break, tooltip says skip to play")
	GameTooltip:Hide()

	-- And back to Play.
	run:Click(widget.SkipButton)
	run:Record("afterSecondSkip", Shown())

	-- The slash command does the same.
	run:Slash("/bpt skip")
	run:Wait(TICK)
	run:Record("afterSlashSkip", Shown())
	run:Slash("/bpt SKIP")
	run:Wait(TICK)
	run:Record("afterSecondSlashSkip", Shown())

	-- Skip while stopped: the other phase waits at its full length.
	run:Click(widget.StopButton)
	run:Click(widget.SkipButton)
	run:Wait(1.5)
	run:Record("stoppedSkipWaits", Shown())

	-- Back to the phase it found, at full length.
	if widget.PhaseLabel:GetText() ~= startLabel then
		run:Click(widget.SkipButton)
	end
	run:Click(widget.RestartButton)
	run:Record("final", Shown())
end)
