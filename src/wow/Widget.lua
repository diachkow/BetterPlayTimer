-- The always-visible widget: the phase, the countdown, and the Play, Stop, Restart, Skip and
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

--- A round button: a dark disc, a glyph and a gold ring.
---@class BetterPlayTimerRoundButton: Button
---@field Icon Texture The glyph.

--- The widget's frame. Its global name lets the dev harness's scenarios reach it.
---@class BetterPlayTimerWidgetFrame: Frame
---@field PhaseLabel FontString
---@field Countdown FontString
---@field PlayButton BetterPlayTimerRoundButton
---@field StopButton BetterPlayTimerRoundButton
---@field RestartButton BetterPlayTimerRoundButton
---@field SkipButton BetterPlayTimerRoundButton
---@field SettingsButton BetterPlayTimerRoundButton

-- Often enough that the countdown never looks late; C_Timer keeps running while Alt+Z
-- hides UIParent, where a frame's OnUpdate would stop.
local TICK_SECONDS = 0.2

-- Layout, in pixels. The padding keeps the content clear of the tooltip border.
local PADDING_X = 12
local PADDING_Y = 10
local LABEL_GAP = 3
-- Wide enough for the longest countdown, "180:00", so the buttons never move.
local TEXT_WIDTH = 58
local TEXT_TO_BUTTONS = 14
local BUTTON_SIZE = 24
local BUTTON_GAP = 4
local BUTTON_COUNT = 5

-- The round button is Blizzard's WorldMapTrackingPinButtonTemplate
-- (Blizzard_WorldMap/Blizzard_WorldMapTemplates.xml), drawn at BUTTON_SIZE instead of the
-- template's 32 pixels. The numbers below are the template's, in its 32-pixel units.
local DESIGN_SIZE = 32
local SCALE = BUTTON_SIZE / DESIGN_SIZE
local DISC = [[Interface\Minimap\UI-Minimap-Background]]
local DISC_SIZE, DISC_X, DISC_Y = 25, 3, -4
local RING = [[Interface\Minimap\MiniMap-TrackingBorder]]
-- The ring sits in the top-left of its texture, so the texture hangs past the button.
local RING_SIZE = 54
local HIGHLIGHT = [[Interface\Minimap\UI-Minimap-ZoomButton-Highlight]]
-- The centre of the template's 20-pixel icon at (7, -6).
local ICON_X, ICON_Y = 17, -16

-- Glyph sizes, in the same 32-pixel units. The Stopwatch's round button art brings its own
-- rim and dark face; drawn this large, the ring covers that rim, so only the symbol shows.
local STOPWATCH_ART_SIZE = 30
local GEAR_SIZE = 18
local TRIANGLE_SIZE = 14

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
---@param title string | fun(): string A function for a title that changes, read each time the tooltip shows.
---@param description string
local function AddTooltip(button, title, description)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip_SetTitle(GameTooltip, type(title) == "function" and title() or title)
		GameTooltip_AddNormalLine(GameTooltip, description)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", GameTooltip_Hide)
end

--- Places the glyph at the centre of the ring, `offset` pixels down-right while pressed.
---@param icon Texture
---@param offset number
local function PlaceIcon(icon, offset)
	icon:SetPoint("CENTER", icon:GetParent(), "TOPLEFT", ICON_X * SCALE + offset, ICON_Y * SCALE - offset)
end

--- A round button in the style of the world map's: the glyph sits on a dark disc inside a
--- gold ring, moves down-right by a pixel while pressed, and the disc glows under the mouse.
--- The caller sets the glyph's texture or atlas.
---@param parent Frame
---@param iconSize number The glyph's side, in the template's 32-pixel units.
---@return BetterPlayTimerRoundButton
local function CreateRoundButton(parent, iconSize)
	local button = CreateFrame("Button", nil, parent) --[[@as BetterPlayTimerRoundButton]] -- why: Icon is added below
	button:SetSize(BUTTON_SIZE, BUTTON_SIZE)

	local disc = button:CreateTexture(nil, "BACKGROUND")
	disc:SetTexture(DISC)
	disc:SetSize(DISC_SIZE * SCALE, DISC_SIZE * SCALE)
	disc:SetPoint("TOPLEFT", DISC_X * SCALE, DISC_Y * SCALE)

	button.Icon = button:CreateTexture(nil, "ARTWORK")
	button.Icon:SetSize(iconSize * SCALE, iconSize * SCALE)
	PlaceIcon(button.Icon, 0)

	local ring = button:CreateTexture(nil, "OVERLAY")
	ring:SetTexture(RING)
	ring:SetSize(RING_SIZE * SCALE, RING_SIZE * SCALE)
	ring:SetPoint("TOPLEFT")

	button:SetHighlightTexture(HIGHLIGHT, "ADD")
	button:SetScript("OnMouseDown", function(self)
		PlaceIcon(self.Icon, 1)
	end)
	button:SetScript("OnMouseUp", function(self)
		PlaceIcon(self.Icon, 0)
	end)
	return button
end

--- A round button showing one of the Stopwatch's buttons (Blizzard_TimeManager.xml).
---@param parent Frame
---@param file string
---@return BetterPlayTimerRoundButton
local function CreateStopwatchButton(parent, file)
	local button = CreateRoundButton(parent, STOPWATCH_ART_SIZE)
	button.Icon:SetTexture(file)
	return button
end

--- Creates the widget, shows it and starts ticking `pomodoro`.
---@param pomodoro Pomodoro
---@param saved WidgetSaved The table that holds the saved position; dragging writes into it.
---@param toggleSettings fun() Called by the Settings button: shows or hides the settings window.
function Widget.Mount(pomodoro, saved, toggleSettings)
	local frame = CreateFrame("Frame", "BetterPlayTimerFrame", UIParent, "TooltipBorderedFrameTemplate") --[[@as BetterPlayTimerWidgetFrame]] -- why: the fields are added below
	local buttonsWidth = BUTTON_COUNT * BUTTON_SIZE + (BUTTON_COUNT - 1) * BUTTON_GAP
	frame:SetWidth(PADDING_X + TEXT_WIDTH + TEXT_TO_BUTTONS + buttonsWidth + PADDING_X)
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
	frame.PhaseLabel:SetPoint("TOPLEFT", PADDING_X, -PADDING_Y)
	frame.Countdown = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	frame.Countdown:SetPoint("TOPLEFT", frame.PhaseLabel, "BOTTOMLEFT", 0, -LABEL_GAP)
	-- Tall enough for the text block; the buttons are centred beside it.
	frame:SetHeight(
		PADDING_Y + frame.PhaseLabel:GetLineHeight() + LABEL_GAP + frame.Countdown:GetLineHeight() + PADDING_Y
	)

	---@type Phase
	local shownPhase

	--- Ticks the service and shows the view.
	local function Refresh()
		local view = pomodoro.Tick()
		local names = view.state == "away" and Strings.PHASE_NAMES_AFK or Strings.PHASE_NAMES
		frame.PhaseLabel:SetText(names[view.phase])
		frame.Countdown:SetText(view.text)
		shownPhase = view.phase
	end

	--- Makes a button run `action`, then show its effect at once, in its tooltip too.
	---@param button Button
	---@param action fun()
	local function OnClick(button, action)
		button:SetScript("OnClick", function(self)
			action()
			Refresh()
			---@type fun(self: Button)?
			local onEnter = self:GetScript("OnEnter")
			if onEnter and GameTooltip:IsOwned(self) then
				onEnter(self)
			end
		end)
	end

	-- Play is a triangle on the world map's plate: the voice chat test's play symbol
	-- (Blizzard_SettingsDefinitions_Shared/Audio.xml). Stop and Restart are the Stopwatch's;
	-- Skip is the arrow the Stopwatch shows on its play button. The gear is the quest log's
	-- settings button (UIPanelIconDropdownButtonTemplate).
	frame.PlayButton = CreateRoundButton(frame, TRIANGLE_SIZE)
	frame.PlayButton.Icon:SetTexture([[Interface\OptionsFrame\VoiceChat-Play]])
	frame.StopButton = CreateStopwatchButton(frame, [[Interface\TimeManager\PauseButton]])
	frame.RestartButton = CreateStopwatchButton(frame, [[Interface\TimeManager\ResetButton]])
	frame.SkipButton = CreateStopwatchButton(frame, [[Interface\Buttons\UI-SpellbookIcon-NextPage-Up]])
	frame.SettingsButton = CreateRoundButton(frame, GEAR_SIZE)
	frame.SettingsButton.Icon:SetAtlas("questlog-icon-setting")

	---@type BetterPlayTimerRoundButton[]
	local buttons = { frame.PlayButton, frame.StopButton, frame.RestartButton, frame.SkipButton, frame.SettingsButton }
	assert(#buttons == BUTTON_COUNT, "BUTTON_COUNT must match the buttons, or the widget's width is off")
	for i, button in ipairs(buttons) do
		local left = PADDING_X + TEXT_WIDTH + TEXT_TO_BUTTONS + (i - 1) * (BUTTON_SIZE + BUTTON_GAP)
		button:SetPoint("LEFT", frame, "LEFT", left, 0)
	end

	OnClick(frame.PlayButton, pomodoro.Start)
	OnClick(frame.StopButton, pomodoro.Stop)
	OnClick(frame.RestartButton, pomodoro.Restart)
	OnClick(frame.SkipButton, pomodoro.Skip)
	OnClick(frame.SettingsButton, toggleSettings)
	AddTooltip(frame.PlayButton, Strings.PLAY, Strings.PLAY_TOOLTIP)
	AddTooltip(frame.StopButton, Strings.STOP, Strings.STOP_TOOLTIP)
	AddTooltip(frame.RestartButton, Strings.RESTART, Strings.RESTART_TOOLTIP)
	AddTooltip(frame.SkipButton, function()
		return Strings.SKIP[shownPhase]
	end, Strings.SKIP_TOOLTIP)
	AddTooltip(frame.SettingsButton, Strings.SETTINGS, Strings.SETTINGS_TOOLTIP)

	Refresh()
	C_Timer.NewTicker(TICK_SECONDS, Refresh)
end

ns.Widget = Widget
