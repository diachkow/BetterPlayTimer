-- The settings window, opened by the widget's gear: the length of each phase and the sound
-- played when it ends. Built like Blizzard's clock settings (TimeManagerFrame): a
-- ButtonFrameTemplate without portrait or button bar, closed with its X or Escape.

---@class BetterPlayTimerNamespace
---@field SettingsWindow SettingsWindowModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Alerts = ns.Alerts
local Duration = ns.Duration
local Strings = ns.Strings

---@class SettingsWindowModule
local SettingsWindow = {}

--- The window's frame. Its global name lets Escape close it (UISpecialFrames) and lets the
--- dev harness's scenarios reach it.
---@class BetterPlayTimerSettingsFrame: Frame
---@field Inset Frame
---@field CloseButton Button
---@field SetTitle fun(self: BetterPlayTimerSettingsFrame, title: string)
---@field LengthInputs table<Phase, EditBox>
---@field LengthErrors table<Phase, FontString>
---@field SoundDropdowns table<Phase, WowStyle1DropdownTemplate>

---@type Phase[]
local PHASES = { "play", "break" }

local LENGTH_ERROR = Strings.SETTINGS_LENGTH_ERROR:format(Duration.MIN_MINUTES, Duration.MAX_MINUTES)
-- Where each phase's section starts, below the top of the inset.
---@type table<Phase, number>
local SECTION_TOPS = { play = -12, ["break"] = -110 }
-- Where the inputs start, right of their labels.
local INPUT_LEFT = 130

--- Adds the controls for one phase: a heading, its length and its sound.
---@param frame BetterPlayTimerSettingsFrame
---@param pomodoro Pomodoro
---@param phase Phase
local function AddPhaseSection(frame, pomodoro, phase)
	local inset = frame.Inset
	local heading = inset:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	heading:SetPoint("TOPLEFT", 12, SECTION_TOPS[phase])
	heading:SetText(Strings.SETTINGS_PHASE_HEADINGS[phase])

	local lengthLabel = inset:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	lengthLabel:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 8, -14)
	lengthLabel:SetText(Strings.SETTINGS_LENGTH)

	local input = CreateFrame("EditBox", nil, inset, "InputBoxTemplate")
	input:SetSize(40, 20)
	input:SetAutoFocus(false)
	input:SetPoint("LEFT", lengthLabel, "LEFT", INPUT_LEFT, 0)

	local errorText = inset:CreateFontString(nil, "OVERLAY", "GameFontRedSmall")
	errorText:SetPoint("TOPLEFT", lengthLabel, "BOTTOMLEFT", 0, -6)

	--- Shows the length in use: the new one after a change, the old one after a typo.
	local function ShowLength()
		input:SetText(tostring(pomodoro.GetSettings()[phase].lengthMinutes))
	end

	-- The typed length applies when the field loses focus: Enter, Tab or a click elsewhere.
	input:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
	end)
	input:SetScript("OnEscapePressed", function(self)
		ShowLength()
		self:ClearFocus()
	end)
	-- Hooked, so the template's own handler (it clears the text highlight) still runs.
	input:HookScript("OnEditFocusLost", function(self)
		local minutes = Duration.ParseMinutes(self:GetText())
		if minutes then
			pomodoro.SetLength(phase, minutes)
			errorText:SetText("")
		else
			errorText:SetText(LENGTH_ERROR)
		end
		ShowLength()
	end)

	local soundLabel = inset:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	soundLabel:SetPoint("TOPLEFT", lengthLabel, "BOTTOMLEFT", 0, -34)
	soundLabel:SetText(Strings.SETTINGS_SOUND)

	local dropdown = CreateFrame("DropdownButton", nil, inset, "WowStyle1DropdownTemplate") --[[@as WowStyle1DropdownTemplate]] -- why: the template named here
	dropdown:SetWidth(140)
	dropdown:SetPoint("LEFT", soundLabel, "LEFT", INPUT_LEFT - 5, 0)

	---@param key string
	---@return boolean
	local function IsSelected(key)
		return pomodoro.GetSettings()[phase].sound == key
	end

	--- Picks the sound and plays it, so the player hears what they chose.
	---@param key string
	local function SetSelected(key)
		pomodoro.SetSound(phase, key)
		Alerts.PlaySound(key)
	end

	-- The menu Blizzard's clock settings use for their alarm time (Blizzard_TimeManager.lua).
	dropdown:SetupMenu(function(_, rootDescription)
		for _, key in ipairs(Alerts.SOUNDS.keys) do
			rootDescription:CreateRadio(Strings.SOUND_NAMES[key], IsSelected, SetSelected, key)
		end
	end)

	frame.LengthInputs[phase] = input
	frame.LengthErrors[phase] = errorText
	frame.SoundDropdowns[phase] = dropdown
end

--- Creates the hidden settings window. Changes apply to `pomodoro` at once; the widget
--- shows them at its next tick.
---@param pomodoro Pomodoro
---@return fun() toggle Shows the window, or hides it when it is shown.
function SettingsWindow.Mount(pomodoro)
	local frame = CreateFrame("Frame", "BetterPlayTimerSettingsFrame", UIParent, "ButtonFrameTemplate") --[[@as BetterPlayTimerSettingsFrame]] -- why: ButtonFrameTemplate provides Inset, CloseButton and SetTitle; the tables are added below
	frame:Hide()
	frame:SetSize(300, 280)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:EnableMouse(true)
	ButtonFrameTemplate_HidePortrait(frame)
	ButtonFrameTemplate_HideButtonBar(frame)
	frame:SetTitle(Strings.ADDON_NAME)
	-- Escape hides every shown frame named in UISpecialFrames.
	table.insert(UISpecialFrames, frame:GetName())
	-- The template's button hides the frame through HideUIPanel, which addon code may not
	-- call in combat; a plain Hide always works.
	frame.CloseButton:SetScript("OnClick", function()
		frame:Hide()
	end)

	frame.LengthInputs, frame.LengthErrors, frame.SoundDropdowns = {}, {}, {}
	for _, phase in ipairs(PHASES) do
		AddPhaseSection(frame, pomodoro, phase)
	end

	frame:HookScript("OnShow", function(self)
		PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN)
		for _, phase in ipairs(PHASES) do
			self.LengthInputs[phase]:SetText(tostring(pomodoro.GetSettings()[phase].lengthMinutes))
			self.LengthErrors[phase]:SetText("")
		end
	end)
	frame:HookScript("OnHide", function()
		PlaySound(SOUNDKIT.IG_CHARACTER_INFO_CLOSE)
	end)

	return function()
		frame:SetShown(not frame:IsShown())
	end
end

ns.SettingsWindow = SettingsWindow
