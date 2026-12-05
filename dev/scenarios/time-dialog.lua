-- Checks the time dialog: the countdown turns gold with a tooltip under the mouse, a click
-- opens the dialog filled with the time shown, Set applies a typed time to a stopped and to
-- a running phase, an invalid time disables Set, and Cancel, Escape and the Escape key's
-- panel closing (CloseSpecialWindows) close it without a change.
--
-- Dragging the widget by its countdown isn't simulated: it would save a new widget position.
-- Changes no setting; ends stopped at the full length of the phase it found.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget = BetterPlayTimerFrame
	local dialog = BetterPlayTimerTimeDialog
	-- The widget shows a change at its next tick (0.2 s).
	local TICK = 0.5

	--- Runs one of a frame's scripts as the game would.
	---@param frame Frame
	---@param script string
	local function Fire(frame, script)
		---@type fun(self: Frame)
		local handler = assert(frame:GetScript(script), script)
		handler(frame)
	end

	---@return table
	local function DialogState()
		return {
			shown = dialog:IsShown(),
			minutes = dialog.MinutesBox:GetText(),
			seconds = dialog.SecondsBox:GetText(),
			minutesFocused = dialog.MinutesBox:HasFocus(),
			setEnabled = dialog.SetButton:IsEnabled(),
		}
	end

	--- Types a time, then waits for the boxes' OnTextChanged, which the game runs on the
	--- next frame.
	---@param minutes string
	---@param seconds string
	local function Type(minutes, seconds)
		dialog.MinutesBox:SetText(minutes)
		dialog.SecondsBox:SetText(seconds)
		run:Wait(0.1)
	end

	run:Click(widget.StopButton)
	run:Click(widget.RestartButton)
	run:Record("start", widget.Countdown:GetText())

	Fire(widget.CountdownButton, "OnEnter")
	local r, g, b = widget.Countdown:GetTextColor()
	run:Record("hover", {
		tooltip = GameTooltipTextLeft1:GetText() or "(none)",
		text = GameTooltipTextLeft2:GetText() or "(none)",
		gold = r > 0.99 and g > 0.8 and g < 0.83 and b < 0.01,
	})
	run:Screenshot("countdown under the mouse")
	Fire(widget.CountdownButton, "OnLeave")
	r, g, b = widget.Countdown:GetTextColor()
	run:Record("afterLeaveWhite", r > 0.99 and g > 0.99 and b > 0.99)

	-- A stopped phase: Set shows the typed time and keeps it stopped.
	run:Click(widget.CountdownButton)
	run:Record("opened", DialogState())
	run:Screenshot("dialog open")
	Type("12", "75")
	run:Record("invalidSeconds", DialogState())
	Type("0", "0")
	run:Record("zero", DialogState())
	Type("181", "0")
	run:Record("tooLong", DialogState())
	Type("12", "34")
	run:Record("valid", DialogState())
	run:Screenshot("dialog with 12:34")
	run:Click(dialog.SetButton)
	run:Wait(TICK)
	run:Record("afterSet", { shown = dialog:IsShown(), countdown = widget.Countdown:GetText() })
	run:Wait(1.5)
	run:Record("stillStopped", widget.Countdown:GetText())
	run:Screenshot("widget at 12:34")

	-- A running phase: Enter applies the time, and the countdown keeps running from it.
	run:Click(widget.PlayButton)
	run:Click(widget.CountdownButton)
	Type("2", "0")
	Fire(dialog.SecondsBox, "OnEnterPressed")
	run:Record("enterClosed", not dialog:IsShown())
	run:Wait(1.6)
	run:Record("runningAfterSet", widget.Countdown:GetText())
	run:Click(widget.StopButton)

	-- Cancel, Escape in a box and the Escape key's panel closing change nothing.
	local before = widget.Countdown:GetText()
	run:Click(widget.CountdownButton)
	Type("1", "0")
	run:Click(dialog.CancelButton)
	run:Record("cancelClosed", not dialog:IsShown())
	run:Click(widget.CountdownButton)
	Type("1", "0")
	Fire(dialog.MinutesBox, "OnEscapePressed")
	run:Record("escapeClosed", not dialog:IsShown())
	run:Click(widget.CountdownButton)
	dialog.SecondsBox:SetFocus()
	dialog.SecondsBox:ClearFocus()
	CloseSpecialWindows()
	run:Record("specialWindowsClosed", not dialog:IsShown())
	run:Wait(TICK)
	run:Record("unchanged", widget.Countdown:GetText() == before)

	run:Click(widget.RestartButton)
	run:Record("final", widget.Countdown:GetText())
end)
