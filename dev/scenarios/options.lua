-- Checks the page in Options > AddOns > BetterPlayTimer: the Options button opens it, and a
-- length and a sound changed through its settings reach the timer. A sound picked there plays
-- as a preview.
--
-- The values go through the same setting objects the slider and the dropdown use
-- (Settings.SetValue); dragging the slider itself isn't simulated. The play length is set
-- to 24.6, a value a dragged slider can pass between steps, which must round to 25.
--
-- Puts both settings back and closes Options at the end; if it fails midway, check
-- `restored` in the result. Ends with the timer stopped at the full length of the phase it
-- found. Closing Options makes the game save the key bindings in use, as it does whenever
-- the player closes Options.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget = BetterPlayTimerFrame
	-- The widget shows a change at its next tick (0.2 s).
	local TICK = 0.5
	local LENGTH, SOUND = "BETTERPLAYTIMER_PLAY_LENGTH", "BETTERPLAYTIMER_PLAY_SOUND"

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

	-- A stopped Play phase at its full length shows a new length at once.
	run:Click(widget.RestartButton)
	local startLabel = widget.PhaseLabel:GetText()
	if startLabel ~= "Play" then
		run:Click(widget.SkipButton)
	end
	run:Record("startCountdown", widget.Countdown:GetText())

	run:Click(widget.OptionsButton)
	run:Wait(0.5)
	run:Record("optionsShown", SettingsPanel:IsShown())
	local category = SettingsPanel:GetCurrentCategory() --[[@as DevSettingsCategory?]] -- why: a SettingsCategoryMixin, or nil before any is shown
	run:Record("optionsCategory", category and category:GetName() or "(none)")
	run:Screenshot("options page as it opens")

	local oldLength, oldSound = Value(LENGTH), Value(SOUND)
	run:Record("old", { length = oldLength, sound = oldSound })
	-- A sound other than the current one, so picking it is a change.
	local newSound = oldSound == "quest_complete" and "whisper" or "quest_complete"

	Settings.SetValue(LENGTH, 24.6)
	run:Wait(TICK)
	run:Record("lengthAfterChange", Value(LENGTH))
	run:Record("countdownAfterChange", widget.Countdown:GetText())

	local soundsBefore = #sounds
	Settings.SetValue(SOUND, newSound)
	run:Record("soundAfterChange", Value(SOUND))
	run:Record("previewSounds", { unpack(sounds, soundsBefore + 1) })
	run:Record(
		"expectedPreview",
		newSound == "quest_complete" and SOUNDKIT.IG_QUEST_LIST_COMPLETE or SOUNDKIT.TELL_MESSAGE
	)
	run:Wait(TICK)
	run:Screenshot("options page after the changes")

	Settings.SetValue(LENGTH, oldLength)
	Settings.SetValue(SOUND, oldSound)
	run:Wait(TICK)
	run:Record("restored", { length = Value(LENGTH), sound = Value(SOUND) })
	run:Record("countdownRestored", widget.Countdown:GetText())

	HideUIPanel(SettingsPanel)
	run:Wait(0.3)
	run:Record("optionsClosed", not SettingsPanel:IsShown())

	if widget.PhaseLabel:GetText() ~= startLabel then
		run:Click(widget.SkipButton)
	end
	run:Click(widget.RestartButton)
	run:Record("final", { label = widget.PhaseLabel:GetText(), countdown = widget.Countdown:GetText() })
end)
