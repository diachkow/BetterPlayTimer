-- The dialog that sets the time left in the current phase: the player clicks the widget's
-- countdown, types minutes and seconds, and presses Set or Enter. It opens in the middle of
-- the screen, filled with the time shown when it opened. It is built from the templates
-- Blizzard's own small dialogs use (the Battle.net invite in Blizzard_AddFriend): the dialog
-- border, input boxes and panel buttons.

---@class BetterPlayTimerNamespace
---@field TimeDialog TimeDialogModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Duration = ns.Duration
local Strings = ns.Strings

---@class TimeDialogModule
local TimeDialog = {}

--- The dialog's frame. Its global name lets Escape close it (UISpecialFrames) and lets the
--- dev harness's scenarios reach it.
---@class BetterPlayTimerTimeDialogFrame: Frame
---@field Title FontString
---@field MinutesBox EditBox
---@field SecondsBox EditBox
---@field Hint FontString
---@field SetButton Button
---@field CancelButton Button

local NAME = "BetterPlayTimerTimeDialog"
local WIDTH = 240
local HEIGHT = 136
-- From the top edge to the title, and from the bottom edge to the buttons.
local PADDING_Y = 18
local BOX_WIDTH = 48
-- The template's border art is 20 px tall.
local BOX_HEIGHT = 20
-- From the colon to each box's border. The template draws its left border 5 px outside the box.
local BOX_GAP = 8
local BUTTON_WIDTH = 96
local BUTTON_HEIGHT = 22
local BUTTON_GAP = 8

--- An input box for one part of the time: digits only, centred in the countdown's font.
---@param dialog Frame
---@param maxLetters integer
---@return EditBox
local function CreateBox(dialog, maxLetters)
	local box = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
	box:SetSize(BOX_WIDTH, BOX_HEIGHT)
	box:SetAutoFocus(false)
	box:SetNumeric(true)
	box:SetMaxLetters(maxLetters)
	box:SetJustifyH("CENTER")
	box:SetFontObject(GameFontHighlightLarge)
	return box
end

--- Creates the dialog, hidden.
---@param pomodoro Pomodoro
---@return fun() open Shows the dialog, filled with the time left now, with the minutes selected.
function TimeDialog.Mount(pomodoro)
	local dialog = CreateFrame("Frame", NAME, UIParent) --[[@as BetterPlayTimerTimeDialogFrame]] -- why: the fields are added below
	dialog:SetSize(WIDTH, HEIGHT)
	dialog:SetPoint("CENTER")
	dialog:SetFrameStrata("DIALOG")
	dialog:SetToplevel(true)
	-- Clicks on the dialog stay on it rather than reaching the world behind.
	dialog:EnableMouse(true)
	dialog:Hide()
	CreateFrame("Frame", nil, dialog, "DialogBorderDarkTemplate")
	-- Escape closes it like Blizzard's own panels, also when no box has the focus.
	table.insert(UISpecialFrames, NAME)

	dialog.Title = dialog:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	dialog.Title:SetPoint("TOP", 0, -PADDING_Y)
	dialog.Title:SetText(Strings.TIME_DIALOG_TITLE)

	local colon = dialog:CreateFontString(nil, "ARTWORK", "GameFontHighlightLarge")
	colon:SetPoint("TOP", dialog.Title, "BOTTOM", 0, -16)
	colon:SetText(":")
	dialog.MinutesBox = CreateBox(dialog, 3)
	dialog.MinutesBox:SetPoint("RIGHT", colon, "LEFT", -BOX_GAP, 0)
	dialog.SecondsBox = CreateBox(dialog, 2)
	dialog.SecondsBox:SetPoint("LEFT", colon, "RIGHT", BOX_GAP + 5, 0)

	dialog.Hint = dialog:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	dialog.Hint:SetPoint("TOP", colon, "BOTTOM", 0, -12)
	dialog.Hint:SetText(Strings.TIME_DIALOG_HINT:format(Duration.Format(Duration.MAX_MINUTES * 60)))

	dialog.SetButton = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
	dialog.SetButton:SetSize(BUTTON_WIDTH, BUTTON_HEIGHT)
	dialog.SetButton:SetPoint("BOTTOMRIGHT", dialog, "BOTTOM", -BUTTON_GAP / 2, PADDING_Y)
	dialog.SetButton:SetText(Strings.TIME_DIALOG_SET)
	dialog.CancelButton = CreateFrame("Button", nil, dialog, "UIPanelButtonTemplate")
	dialog.CancelButton:SetSize(BUTTON_WIDTH, BUTTON_HEIGHT)
	dialog.CancelButton:SetPoint("BOTTOMLEFT", dialog, "BOTTOM", BUTTON_GAP / 2, PADDING_Y)
	dialog.CancelButton:SetText(Strings.TIME_DIALOG_CANCEL)

	--- The time typed, parsed. An empty box counts as 0 (GetNumber returns 0 for it).
	---@return integer? seconds
	local function Typed()
		return (Duration.ParseCountdown(dialog.MinutesBox:GetNumber(), dialog.SecondsBox:GetNumber()))
	end

	local function Accept()
		local seconds = Typed()
		if seconds then
			pomodoro.SetRemaining(seconds)
			dialog:Hide()
		end
	end

	local function Close()
		dialog:Hide()
	end

	for _, pair in ipairs({
		{ dialog.MinutesBox, dialog.SecondsBox },
		{ dialog.SecondsBox, dialog.MinutesBox },
	}) do
		local box, other = pair[1], pair[2]
		box:SetScript("OnTextChanged", function()
			dialog.SetButton:SetEnabled(Typed() ~= nil)
		end)
		box:SetScript("OnEnterPressed", Accept)
		box:SetScript("OnEscapePressed", Close)
		box:SetScript("OnTabPressed", function()
			other:SetFocus()
		end)
	end
	dialog.SetButton:SetScript("OnClick", Accept)
	dialog.CancelButton:SetScript("OnClick", Close)

	return function()
		local remaining = pomodoro.Tick().remainingSeconds
		dialog.MinutesBox:SetText(tostring(math.floor(remaining / 60)))
		dialog.SecondsBox:SetText(("%02d"):format(remaining % 60))
		dialog:Show()
		-- The template selects a box's text when it gets the focus, so typing replaces it.
		dialog.MinutesBox:SetFocus()
	end
end

ns.TimeDialog = TimeDialog
