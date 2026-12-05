-- Checks the widget: its five square buttons edge to edge, Play, Stop and Restart driving
-- the countdown (Restart keeps a running countdown running), a tooltip on every button, and the Options button opening Options at
-- BetterPlayTimer's page, which it then closes.
--
-- Changes no setting. It does reset the timer: it ends stopped at the full length of the
-- phase it found. Closing Options makes the game save the key bindings in use, as it does
-- whenever the player closes Options.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget = BetterPlayTimerFrame
	run:Record("phase", widget.PhaseLabel:GetText())
	run:Record("countdownAtLoad", widget.Countdown:GetText())
	run:Record("size", { width = widget:GetWidth(), height = widget:GetHeight() })
	-- Where each button starts, from the widget's left edge. Their art's transparent margins
	-- overlap, so each starts 19 px after the one before (24 px buttons, 5 px overlap).
	---@type table<string, number>
	local buttonLefts = {}
	for name, button in pairs({
		play = widget.PlayButton,
		stop = widget.StopButton,
		restart = widget.RestartButton,
		skip = widget.SkipButton,
		options = widget.OptionsButton,
	}) do
		buttonLefts[name] = button:GetLeft() - widget:GetLeft()
	end
	run:Record("buttonLefts", buttonLefts)
	run:Screenshot("widget at load")

	-- Restart shows the full length; Play counts down; Restart while running counts the full
	-- length down again; Stop holds the time.
	run:Click(widget.StopButton)
	run:Click(widget.RestartButton)
	run:Record("afterRestart", widget.Countdown:GetText())
	run:Click(widget.PlayButton)
	run:Wait(2.5)
	run:Record("afterPlay", widget.Countdown:GetText())
	run:Click(widget.RestartButton)
	run:Wait(1.6)
	run:Record("afterRunningRestart", widget.Countdown:GetText())
	run:Click(widget.StopButton)
	local stoppedAt = widget.Countdown:GetText()
	run:Wait(1.5)
	run:Record("afterStop", stoppedAt)
	run:Record("stopHolds", widget.Countdown:GetText() == stoppedAt)

	--- Shows a button's tooltip as the mouse would and returns its two lines.
	---@param button Button
	---@return table
	local function Tooltip(button)
		local onEnter = assert(button:GetScript("OnEnter"))
		onEnter(button)
		return {
			shown = GameTooltip:IsShown(),
			title = GameTooltipTextLeft1:GetText() or "(none)",
			text = GameTooltipTextLeft2:GetText() or "(none)",
		}
	end

	run:Record("tooltips", {
		play = Tooltip(widget.PlayButton),
		stop = Tooltip(widget.StopButton),
		restart = Tooltip(widget.RestartButton),
		skip = Tooltip(widget.SkipButton),
		options = Tooltip(widget.OptionsButton),
	})
	-- The Options tooltip is the last one shown.
	run:Screenshot("options button tooltip")
	Tooltip(widget.SkipButton)
	run:Screenshot("skip button tooltip")
	GameTooltip:Hide()

	run:Click(widget.OptionsButton)
	run:Wait(0.5)
	run:Record("optionsShown", SettingsPanel:IsShown())
	local category = SettingsPanel:GetCurrentCategory() --[[@as DevSettingsCategory?]] -- why: a SettingsCategoryMixin, or nil before any is shown
	run:Record("optionsCategory", category and category:GetName() or "(none)")
	run:Screenshot("options at BetterPlayTimer")

	HideUIPanel(SettingsPanel)
	run:Wait(0.3)
	run:Record("optionsClosed", not SettingsPanel:IsShown())

	run:Click(widget.RestartButton)
	run:Record("final", widget.Countdown:GetText())
end)
