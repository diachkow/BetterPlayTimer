-- The always-visible widget: the phase, the countdown (click it to set the time left), and
-- the Play, Stop, Restart, Skip and Options buttons. It ticks the Pomodoro service a few times a second and shows what it
-- returns. The player drags it anywhere and sets its scale in Options; both are saved
-- account-wide.

---@class BetterPlayTimerNamespace
---@field Widget WidgetModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Duration = ns.Duration
local Strings = ns.Strings
local WidgetScale = ns.WidgetScale

---@class WidgetModule
local Widget = {}

--- The widget's centre, in UIParent coordinates from its bottom-left corner (the
--- Stopwatch saves its position the same way). The widget's own scale doesn't change them.
---@class WidgetPosition
---@field x number
---@field y number

--- What the widget reads and writes in SavedVariables.
---@class WidgetSaved
---@field position any A WidgetPosition, or anything else (missing, hand-edited) for the default.
---@field scalePercent any The scale in percent, or anything else (missing, hand-edited) for the default.

--- The widget's scale, for the Options page. Widget.Mount returns it.
---@class WidgetScaleControl
---@field GetPercent fun(): integer
---@field SetPercent fun(percent: integer) Parsed with WidgetScale.ParsePercent. Applies at once, keeps the widget where it is on screen, and saves it.

--- A button made of a blank square and a glyph drawn on it.
---@class BetterPlayTimerGlyphButton: Button
---@field Glyph Frame Holds the glyph's textures, centred on the square.

--- The widget's frame. Its global name lets the dev harness's scenarios reach it.
---@class BetterPlayTimerWidgetFrame: Frame
---@field PhaseLabel FontString
---@field Countdown FontString
---@field CountdownButton Button Invisible, over the countdown: a click opens the time dialog.
---@field PlayButton Button
---@field StopButton Button
---@field RestartButton BetterPlayTimerGlyphButton
---@field SkipButton BetterPlayTimerGlyphButton
---@field OptionsButton BetterPlayTimerGlyphButton

-- Look, in pixels at 100% scale. Tune these from a screenshot.
-- From the tooltip border to the text and to the buttons.
local PADDING_X = 12
-- The button art has transparent margins, so less padding on the right looks the same.
local PADDING_RIGHT = 7
local PADDING_Y = 10
local LABEL_GAP = 3
-- The narrowest the text column gets; Mount widens it to fit the longest label and countdown.
local TEXT_WIDTH = 58
local TEXT_TO_BUTTONS = 12
local BUTTON_SIZE = 28
-- The button art has transparent margins, so neighbours overlap by this much to touch, as
-- the Stopwatch's do (Blizzard_TimeManager.xml).
local BUTTON_OVERLAP = 6
-- The glyphs on the blank square. The square's face sits a pixel left of its centre, which is
-- why Blizzard's own glyph buttons (LFGList.xml's RefreshButton) shift their icon by -1.
local GLYPH_X = -1
local RESTART_SIZE = 14
local GEAR_SIZE = 16
local SKIP_ARROW_SIZE = 12
-- How far apart the centres of Skip's two arrows are.
local SKIP_ARROW_SPREAD = 6

local BUTTON_COUNT = 5
-- Often enough that the countdown never looks late; C_Timer keeps running while Alt+Z
-- hides UIParent, where a frame's OnUpdate would stop.
local TICK_SECONDS = 0.2

-- Play and Stop are the Stopwatch's own button art: a dark square in a thin gold rim, with a
-- yellow glyph (Blizzard_TimeManager.xml and .lua).
local PLAY = [[Interface\Buttons\UI-SpellbookIcon-NextPage-Up]]
local STOP = [[Interface\TimeManager\PauseButton]]
-- The other buttons are built the way the Group Finder builds its Refresh button
-- (Blizzard_GroupFinder/Mainline/LFGList.xml): Blizzard's blank square of the same style,
-- with a glyph on it.
local SQUARE_UP = [[Interface\Buttons\UI-SquareButton-Up]]
local SQUARE_DOWN = [[Interface\Buttons\UI-SquareButton-Down]]
local HIGHLIGHT = [[Interface\Buttons\UI-Common-MouseHilight]]
-- The Refresh button's circular arrow.
local RESTART = [[Interface\Buttons\UI-RefreshButton]]
-- Skip is two of the yellow arrows Blizzard draws on its square buttons
-- (UIPanelSquareButton), side by side: fast-forward, unlike Play's single arrow.
local ARROWS = [[Interface\Buttons\SquareButtonTextures]]
-- SQUARE_BUTTON_TEXCOORDS.RIGHT (Blizzard_UIPanelTemplates/Shared/UIPanelTemplatesShared.lua).
local ARROW_RIGHT = { 0.421875, 0.234375, 0.015625, 0.203125 }
-- The equipment manager's gear (Camelot/PaperDollFrame.xml), grey in its art: tinted with
-- the game's gold so it matches the yellow glyphs.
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

--- Anchors the widget. Anchor offsets are in the frame's own coordinates, which its scale
--- multiplies, so they are divided by it: the widget's centre (or, by default, its corner by
--- the minimap) stays at the same place on screen whatever its scale.
---@param frame Frame
---@param position WidgetPosition?
local function Place(frame, position)
	local scale = frame:GetScale()
	frame:ClearAllPoints()
	if position then
		frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", position.x / scale, position.y / scale)
	else
		-- Just left of the minimap, level with its bottom edge: below the first rows of
		-- buffs and debuffs, which fill the space left of the minimap's top.
		frame:SetPoint("BOTTOMRIGHT", MinimapCluster, "BOTTOMLEFT", -4 / scale, 8 / scale)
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

--- A button showing one of the Stopwatch's whole button textures. As there, it glows under
--- the mouse; the art moves down-right by a pixel while pressed.
---@param parent Frame
---@param file string
---@return Button
local function CreateArtButton(parent, file)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
	button:SetNormalTexture(file)
	button:SetPushedTexture(file)
	local pushed = button:GetPushedTexture()
	pushed:ClearAllPoints()
	pushed:SetPoint("TOPLEFT", 1, -1)
	pushed:SetPoint("BOTTOMRIGHT", 1, -1)
	button:SetHighlightTexture(HIGHLIGHT, "ADD")
	return button
end

--- Centres the glyph on the square's face, `offset` pixels down-left while pressed: the
--- pressed square's face moves that way, and Blizzard's glyph buttons move their icon with it.
---@param glyph Frame
---@param offset number
local function PlaceGlyph(glyph, offset)
	glyph:SetPoint("CENTER", GLYPH_X - offset, -offset)
end

--- A blank square button that matches the Stopwatch's: the square has its own pressed art,
--- and the glyph moves with it. The caller adds the glyph's textures to `Glyph`.
---@param parent Frame
---@return BetterPlayTimerGlyphButton
local function CreateGlyphButton(parent)
	local button = CreateFrame("Button", nil, parent) --[[@as BetterPlayTimerGlyphButton]] -- why: Glyph is added below
	button:SetSize(BUTTON_SIZE, BUTTON_SIZE)
	button:SetNormalTexture(SQUARE_UP)
	button:SetPushedTexture(SQUARE_DOWN)
	button:SetHighlightTexture(HIGHLIGHT, "ADD")
	-- A child frame draws above the square, and takes no mouse input of its own.
	button.Glyph = CreateFrame("Frame", nil, button)
	button.Glyph:SetSize(BUTTON_SIZE, BUTTON_SIZE)
	PlaceGlyph(button.Glyph, 0)
	button:SetScript("OnMouseDown", function(self)
		PlaceGlyph(self.Glyph, 1)
	end)
	button:SetScript("OnMouseUp", function(self)
		PlaceGlyph(self.Glyph, 0)
	end)
	return button
end

--- Adds one texture of a glyph, `x` pixels right of the glyph's centre.
---@param button BetterPlayTimerGlyphButton
---@param size number
---@param x number
---@return Texture
local function AddGlyphTexture(button, size, x)
	local texture = button.Glyph:CreateTexture(nil, "ARTWORK")
	texture:SetSize(size, size)
	texture:SetPoint("CENTER", x, 0)
	return texture
end

--- Creates the widget, shows it and starts ticking `pomodoro`.
---@param pomodoro Pomodoro
---@param saved WidgetSaved The table that holds the saved position and scale; dragging and SetPercent write into it.
---@param openOptions fun() Called by the Options button: opens the addon's page in Options.
---@param openTimeDialog fun() Called by a click on the countdown: opens the dialog that sets the time left.
---@return WidgetScaleControl
function Widget.Mount(pomodoro, saved, openOptions, openTimeDialog)
	local frame = CreateFrame("Frame", "BetterPlayTimerFrame", UIParent, "TooltipBorderedFrameTemplate") --[[@as BetterPlayTimerWidgetFrame]] -- why: the fields are added below
	frame:SetClampedToScreen(true)
	-- We save the position ourselves; the client's layout cache would fight it.
	frame:SetDontSavePosition(true)

	local position = ParsePosition(saved.position)
	local scalePercent = WidgetScale.ParsePercent(saved.scalePercent) or WidgetScale.DEFAULT_PERCENT
	frame:SetScale(scalePercent / 100)
	Place(frame, position)

	local function StartMoving()
		frame:StartMoving()
	end
	local function StopMoving()
		frame:StopMovingOrSizing()
		-- GetCenter is in the frame's own coordinates; the saved centre is in UIParent's.
		---@type number, number
		local x, y = frame:GetCenter()
		---@type number
		local scale = frame:GetScale()
		position = { x = x * scale, y = y * scale }
		saved.position = position
		Place(frame, position)
	end
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", StartMoving)
	frame:SetScript("OnDragStop", StopMoving)

	frame.PhaseLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	frame.PhaseLabel:SetPoint("TOPLEFT", PADDING_X, -PADDING_Y)
	frame.Countdown = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	frame.Countdown:SetPoint("TOPLEFT", frame.PhaseLabel, "BOTTOMLEFT", 0, -LABEL_GAP)
	-- Tall enough for the text block; the buttons are centred beside it.
	frame:SetHeight(
		PADDING_Y + frame.PhaseLabel:GetLineHeight() + LABEL_GAP + frame.Countdown:GetLineHeight() + PADDING_Y
	)
	-- Wide enough for the longest text either line can show ("Break Phase", "180:00"), so
	-- the buttons never move when it changes. Refresh sets the real text below.
	local textWidth = TEXT_WIDTH
	for _, name in pairs(Strings.PHASE_NAMES) do
		frame.PhaseLabel:SetText(name)
		textWidth = math.max(textWidth, frame.PhaseLabel:GetStringWidth())
	end
	frame.Countdown:SetText(Duration.Format(Duration.MAX_MINUTES * 60))
	textWidth = math.ceil(math.max(textWidth, frame.Countdown:GetStringWidth()))
	local buttonsWidth = BUTTON_COUNT * BUTTON_SIZE - (BUTTON_COUNT - 1) * BUTTON_OVERLAP
	frame:SetWidth(PADDING_X + textWidth + TEXT_TO_BUTTONS + buttonsWidth + PADDING_RIGHT)

	---@type Phase
	local shownPhase

	--- Ticks the service and shows the view.
	local function Refresh()
		local view = pomodoro.Tick()
		frame.PhaseLabel:SetText(Strings.PHASE_NAMES[view.phase])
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

	frame.PlayButton = CreateArtButton(frame, PLAY)
	frame.StopButton = CreateArtButton(frame, STOP)

	frame.RestartButton = CreateGlyphButton(frame)
	AddGlyphTexture(frame.RestartButton, RESTART_SIZE, 0):SetTexture(RESTART)

	frame.SkipButton = CreateGlyphButton(frame)
	for _, x in ipairs({ -SKIP_ARROW_SPREAD / 2, SKIP_ARROW_SPREAD / 2 }) do
		local arrow = AddGlyphTexture(frame.SkipButton, SKIP_ARROW_SIZE, x)
		arrow:SetTexture(ARROWS)
		arrow:SetTexCoord(unpack(ARROW_RIGHT))
	end

	frame.OptionsButton = CreateGlyphButton(frame)
	local gear = AddGlyphTexture(frame.OptionsButton, GEAR_SIZE, 0)
	gear:SetTexture(GEAR)
	gear:SetDesaturated(true)
	gear:SetVertexColor(NORMAL_FONT_COLOR:GetRGB())

	---@type Button[]
	local buttons = { frame.PlayButton, frame.StopButton, frame.RestartButton, frame.SkipButton, frame.OptionsButton }
	assert(#buttons == BUTTON_COUNT, "BUTTON_COUNT must match the buttons, or the widget's width is off")
	for i, button in ipairs(buttons) do
		local left = PADDING_X + textWidth + TEXT_TO_BUTTONS + (i - 1) * (BUTTON_SIZE - BUTTON_OVERLAP)
		button:SetPoint("LEFT", frame, "LEFT", left, 0)
	end

	OnClick(frame.PlayButton, pomodoro.Start)
	OnClick(frame.StopButton, pomodoro.Stop)
	OnClick(frame.RestartButton, pomodoro.Restart)
	OnClick(frame.SkipButton, pomodoro.Skip)
	OnClick(frame.OptionsButton, openOptions)

	-- The countdown is a button too, but the widget still drags from it.
	frame.CountdownButton = CreateFrame("Button", nil, frame)
	frame.CountdownButton:SetPoint("TOPLEFT", frame.Countdown)
	frame.CountdownButton:SetPoint("BOTTOMLEFT", frame.Countdown)
	frame.CountdownButton:SetWidth(textWidth)
	frame.CountdownButton:RegisterForDrag("LeftButton")
	frame.CountdownButton:SetScript("OnDragStart", StartMoving)
	frame.CountdownButton:SetScript("OnDragStop", StopMoving)
	-- A drag that ends over the countdown is not a click: it only moves the widget.
	local dragged = false
	frame.CountdownButton:SetScript("OnMouseDown", function()
		dragged = false
	end)
	frame.CountdownButton:HookScript("OnDragStart", function()
		dragged = true
	end)
	OnClick(frame.CountdownButton, function()
		if not dragged then
			openTimeDialog()
		end
	end)
	AddTooltip(frame.PlayButton, Strings.PLAY, Strings.PLAY_TOOLTIP)
	AddTooltip(frame.StopButton, Strings.STOP, Strings.STOP_TOOLTIP)
	AddTooltip(frame.RestartButton, Strings.RESTART, Strings.RESTART_TOOLTIP)
	AddTooltip(frame.SkipButton, function()
		return Strings.SKIP[shownPhase]
	end, Strings.SKIP_TOOLTIP)
	AddTooltip(frame.OptionsButton, Strings.OPTIONS, Strings.OPTIONS_TOOLTIP)
	AddTooltip(frame.CountdownButton, Strings.COUNTDOWN, Strings.COUNTDOWN_TOOLTIP)
	-- The countdown turns gold under the mouse, as a sign that it can be clicked.
	frame.CountdownButton:HookScript("OnEnter", function()
		frame.Countdown:SetTextColor(NORMAL_FONT_COLOR:GetRGB())
	end)
	frame.CountdownButton:HookScript("OnLeave", function()
		frame.Countdown:SetTextColor(HIGHLIGHT_FONT_COLOR:GetRGB())
	end)

	Refresh()
	C_Timer.NewTicker(TICK_SECONDS, Refresh)

	---@type WidgetScaleControl
	return {
		GetPercent = function()
			return scalePercent
		end,
		---@param percent integer
		SetPercent = function(percent)
			assert(WidgetScale.ParsePercent(percent) == percent, "widget scale out of bounds: parse it first")
			scalePercent = percent
			saved.scalePercent = percent
			frame:SetScale(percent / 100)
			Place(frame, position)
		end,
	}
end

ns.Widget = Widget
