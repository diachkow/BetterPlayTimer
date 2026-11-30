-- The always-visible widget: the phase, the countdown, and the Play, Stop, Restart and
-- Settings buttons. It ticks the Pomodoro service a few times a second and shows what it
-- returns. The player drags it anywhere; its position is saved account-wide.

---@class BetterPlayTimerNamespace
---@field Widget WidgetModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Strings = ns.Strings

---@class WidgetModule
local Widget = {}

--- The widget's centre, in UIParent coordinates from its bottom-left corner (the
--- Stopwatch saves its position the same way).
---@class WidgetPosition
---@field x number
---@field y number

--- What the widget reads and writes in SavedVariables.
---@class WidgetSaved
---@field position any A WidgetPosition, or anything else (missing, hand-edited) for the default.

--- The widget's frame. Its global name lets the dev harness's scenarios reach it.
---@class BetterPlayTimerWidgetFrame: Frame
---@field PhaseLabel FontString
---@field Countdown FontString
---@field PlayButton Button
---@field StopButton Button
---@field RestartButton Button
---@field SettingsButton Button

-- Often enough that the countdown never looks late; C_Timer keeps running while Alt+Z
-- hides UIParent, where a frame's OnUpdate would stop.
local TICK_SECONDS = 0.2
local BUTTON_SIZE = 24
local GEAR_SIZE = 18
local HIGHLIGHT = [[Interface\Buttons\UI-Common-MouseHilight]]
local GEAR = [[Interface\WorldMap\GEAR_64GREY]]

---@param saved any
---@return WidgetPosition?
local function ParsePosition(saved)
	if type(saved) ~= "table" then
		return nil
	end
	---@type any, any
	local x, y = saved.x, saved.y
	if type(x) == "number" and type(y) == "number" then
		return { x = x, y = y }
	end
	return nil
end

---@param frame Frame
---@param position WidgetPosition?
local function Place(frame, position)
	frame:ClearAllPoints()
	if position then
		frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", position.x, position.y)
	else
		-- Just left of the minimap, level with its bottom edge: below the first rows of
		-- buffs and debuffs, which fill the space left of the minimap's top.
		frame:SetPoint("BOTTOMRIGHT", MinimapCluster, "BOTTOMLEFT", -4, 8)
	end
end

---@param button Button
---@param title string
---@param description string
local function AddTooltip(button, title, description)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip_SetTitle(GameTooltip, title)
		GameTooltip_AddNormalLine(GameTooltip, description)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", GameTooltip_Hide)
end

--- A button in the style of the Stopwatch's: the texture moves down-right by a pixel while
--- it is pressed, and glows under the mouse.
---@param parent Frame
---@param texture string
---@param size number
---@param highlight string
---@return Button
local function CreateIconButton(parent, texture, size, highlight)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(size, size)
	button:SetNormalTexture(texture)
	button:SetPushedTexture(texture)
	local pushed = button:GetPushedTexture()
	pushed:ClearAllPoints()
	pushed:SetPoint("TOPLEFT", 1, -1)
	pushed:SetPoint("BOTTOMRIGHT", 1, -1)
	button:SetHighlightTexture(highlight, "ADD")
	return button
end

--- Creates the widget, shows it and starts ticking `pomodoro`.
---@param pomodoro Pomodoro
---@param saved WidgetSaved The table that holds the saved position; dragging writes into it.
---@param toggleSettings fun() Called by the Settings button: shows or hides the settings window.
function Widget.Mount(pomodoro, saved, toggleSettings)
	local frame = CreateFrame("Frame", "BetterPlayTimerFrame", UIParent, "TooltipBorderedFrameTemplate") --[[@as BetterPlayTimerWidgetFrame]] -- why: the fields are added below
	frame:SetSize(160, 46)
	frame:SetClampedToScreen(true)
	-- We save the position ourselves; the client's layout cache would fight it.
	frame:SetDontSavePosition(true)
	Place(frame, ParsePosition(saved.position))

	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self)
		self:StartMoving()
	end)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		---@type number, number
		local x, y = self:GetCenter()
		saved.position = { x = x, y = y }
		Place(self, saved.position)
	end)

	frame.PhaseLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	frame.PhaseLabel:SetPoint("TOPLEFT", 10, -8)
	frame.Countdown = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	frame.Countdown:SetPoint("TOPLEFT", frame.PhaseLabel, "BOTTOMLEFT", 0, -3)

	--- Ticks the service and shows the view.
	local function Refresh()
		local view = pomodoro.Tick()
		local names = view.state == "away" and Strings.PHASE_NAMES_AFK or Strings.PHASE_NAMES
		frame.PhaseLabel:SetText(names[view.phase])
		frame.Countdown:SetText(view.text)
	end

	--- Makes a button run `action`, then show its effect at once.
	---@param button Button
	---@param action fun()
	local function OnClick(button, action)
		button:SetScript("OnClick", function()
			action()
			Refresh()
		end)
	end

	-- The Stopwatch's buttons and highlight (Blizzard_TimeManager.xml); their art has
	-- transparent margins, so neighbours overlap by 5 pixels as there.
	-- The gear is greyed until the mouse is over it, like the equipment manager's
	-- (Camelot/PaperDollFrame.xml): its own art, added on top, is the highlight.
	frame.SettingsButton = CreateIconButton(frame, GEAR, GEAR_SIZE, GEAR)
	frame.SettingsButton:SetPoint("RIGHT", -8, 0)
	frame.SettingsButton:GetNormalTexture():SetAlpha(0.6)
	frame.RestartButton = CreateIconButton(frame, [[Interface\TimeManager\ResetButton]], BUTTON_SIZE, HIGHLIGHT)
	frame.RestartButton:SetPoint("RIGHT", frame.SettingsButton, "LEFT", -2, 0)
	frame.StopButton = CreateIconButton(frame, [[Interface\TimeManager\PauseButton]], BUTTON_SIZE, HIGHLIGHT)
	frame.StopButton:SetPoint("RIGHT", frame.RestartButton, "LEFT", 5, 0)
	frame.PlayButton =
		CreateIconButton(frame, [[Interface\Buttons\UI-SpellbookIcon-NextPage-Up]], BUTTON_SIZE, HIGHLIGHT)
	frame.PlayButton:SetPoint("RIGHT", frame.StopButton, "LEFT", 5, 0)

	OnClick(frame.PlayButton, pomodoro.Start)
	OnClick(frame.StopButton, pomodoro.Stop)
	OnClick(frame.RestartButton, pomodoro.Restart)
	OnClick(frame.SettingsButton, toggleSettings)
	AddTooltip(frame.PlayButton, Strings.PLAY, Strings.PLAY_TOOLTIP)
	AddTooltip(frame.StopButton, Strings.STOP, Strings.STOP_TOOLTIP)
	AddTooltip(frame.RestartButton, Strings.RESTART, Strings.RESTART_TOOLTIP)
	AddTooltip(frame.SettingsButton, Strings.SETTINGS, Strings.SETTINGS_TOOLTIP)

	Refresh()
	C_Timer.NewTicker(TICK_SECONDS, Refresh)
end

ns.Widget = Widget
