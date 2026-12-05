-- Checks the page in Options > AddOns > BetterPlayTimer: the Options button opens it, a
-- length, a sound and how many times it plays, changed through its settings, reach the
-- timer, and a new widget scale
-- resizes the widget at once without moving it. A sound picked there plays as a preview.
--
-- The values go through the same setting objects the sliders and the dropdown use
-- (Settings.SetValue); dragging a slider itself isn't simulated. The play length is set
-- to 24.6, the times the sound plays to 4.6 and the scale to 148.7, values a dragged slider
-- can pass between steps, which must round to 25, 5 and 150.
--
-- Puts all four settings back and closes Options at the end; if it fails midway, check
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
	local SOUND_PLAYS = "BETTERPLAYTIMER_PLAY_SOUND_PLAYS"
	local SCALE = "BETTERPLAYTIMER_WIDGET_SCALE"

	--- The value of one of BetterPlayTimer's settings in Options.
	---@param variable string
	---@return number|string
	local function Value(variable)
		return Settings.GetValue(variable) --[[@as number|string]] -- why: BetterPlayTimer registers it at login, so it is never nil
	end

	---@param value number
	---@return number
	local function Tenths(value)
		return math.floor(value * 10 + 0.5) / 10
	end

	--- Where the widget is on screen, in UIParent coordinates (which the widget's own scale
	--- doesn't change), and what it is anchored by: its centre once dragged, or by default
	--- its bottom-right corner beside the minimap. That anchor must not move with the scale.
	---@return table
	local function Placement()
		local scale = widget:GetScale()
		---@type number, number
		local x, y = widget:GetCenter()
		---@type string
		local point = widget:GetPoint()
		local anchor = point == "CENTER" and { x = x, y = y } or { x = widget:GetRight(), y = widget:GetBottom() }
		return {
			effectiveScale = Tenths(scale * 100) / 100,
			point = point,
			anchor = { x = Tenths(anchor.x * scale), y = Tenths(anchor.y * scale) },
			size = { width = Tenths(widget:GetWidth() * scale), height = Tenths(widget:GetHeight() * scale) },
		}
	end

	-- Every sound played from here on, in order; the hook lasts until the next reload.
	---@type integer[]
	local sounds = {}
	hooksecurefunc("PlaySound", function(soundKitID)
		sounds[#sounds + 1] = soundKitID
	end)

	-- A stopped Play phase at its full length shows a new length at once.
	run:Click(widget.StopButton)
	run:Click(widget.RestartButton)
	local startLabel = widget.PhaseLabel:GetText()
	if startLabel ~= "Play Phase" then
		run:Click(widget.SkipButton)
	end
	run:Record("startCountdown", widget.Countdown:GetText())

	run:Click(widget.OptionsButton)
	run:Wait(0.5)
	run:Record("optionsShown", SettingsPanel:IsShown())
	local category = SettingsPanel:GetCurrentCategory() --[[@as DevSettingsCategory?]] -- why: a SettingsCategoryMixin, or nil before any is shown
	run:Record("optionsCategory", category and category:GetName() or "(none)")
	run:Screenshot("options page as it opens")

	local oldLength, oldSound, oldSoundPlays = Value(LENGTH), Value(SOUND), Value(SOUND_PLAYS)
	run:Record("old", { length = oldLength, sound = oldSound, soundPlays = oldSoundPlays })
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

	-- 4.6 rounds to 5; if it already is 5, 1.4 rounds to 1.
	local soundPlaysInput = oldSoundPlays == 5 and 1.4 or 4.6
	Settings.SetValue(SOUND_PLAYS, soundPlaysInput)
	run:Record("soundPlaysAfterChange", { input = soundPlaysInput, setting = Value(SOUND_PLAYS) })

	-- 148.7 rounds to 150%; if the scale already is 150%, 123.4 rounds to 125%.
	local oldScale = Value(SCALE)
	local scaleInput = oldScale == 150 and 123.4 or 148.7
	run:Record("scaleBefore", { setting = oldScale, placement = Placement() })
	Settings.SetValue(SCALE, scaleInput)
	run:Record("scaleAfterChange", { input = scaleInput, setting = Value(SCALE), placement = Placement() })
	run:Wait(TICK)
	run:Screenshot("options page after the changes")

	Settings.SetValue(LENGTH, oldLength)
	Settings.SetValue(SOUND, oldSound)
	Settings.SetValue(SOUND_PLAYS, oldSoundPlays)
	run:Wait(TICK)
	run:Record("countdownRestored", widget.Countdown:GetText())

	HideUIPanel(SettingsPanel)
	run:Wait(0.3)
	run:Record("optionsClosed", not SettingsPanel:IsShown())
	run:Screenshot("widget at the new scale")

	Settings.SetValue(SCALE, oldScale)
	run:Record(
		"restored",
		{ length = Value(LENGTH), sound = Value(SOUND), soundPlays = Value(SOUND_PLAYS), scale = Value(SCALE) }
	)
	run:Record("scaleRestored", Placement())

	if widget.PhaseLabel:GetText() ~= startLabel then
		run:Click(widget.SkipButton)
	end
	run:Click(widget.RestartButton)
	run:Record("final", { label = widget.PhaseLabel:GetText(), countdown = widget.Countdown:GetText() })
end)
