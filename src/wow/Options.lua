-- The addon's page in the game's Options, under AddOns > BetterPlayTimer: the length of each
-- phase, the sound played when it ends and how many times, and the widget's scale. It is built from Blizzard's
-- own setting controls (Blizzard_Settings_Shared, as its Blizzard_ImplementationReadme.lua
-- shows for addons), so fonts and spacing match the rest of Options. Each control is a proxy
-- setting: it reads and writes through the Pomodoro service or the widget, which save what
-- they own, so this page never touches SavedVariables. Proxy settings apply at once; there
-- is nothing to Apply.

---@class BetterPlayTimerNamespace
---@field Options OptionsModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Alerts = ns.Alerts
local Duration = ns.Duration
-- The domain's settings. `Settings` alone is Blizzard's settings API.
local PhaseSettings = ns.Settings
local Strings = ns.Strings
local WidgetScale = ns.WidgetScale

---@class OptionsModule
local Options = {}

--- The parts of Blizzard's settings category (SettingsCategoryMixin) used here.
---@class BetterPlayTimerOptionsCategory
---@field GetID fun(self: BetterPlayTimerOptionsCategory): integer

--- The parts of Blizzard's vertical settings layout (SettingsVerticalLayoutMixin) used here.
---@class BetterPlayTimerOptionsLayout
---@field AddInitializer fun(self: BetterPlayTimerOptionsLayout, initializer: table)

---@type Phase[]
local PHASES = { "play", "break" }

--- Whether `key` is one of the sounds the player may choose.
---@param key any
---@return boolean
local function IsSound(key)
	for _, known in ipairs(Alerts.SOUNDS.keys) do
		if known == key then
			return true
		end
	end
	return false
end

--- The sound dropdown's entries, in the catalog's order.
---@return table[]
local function SoundOptions()
	local container = Settings.CreateControlTextContainer()
	for _, key in ipairs(Alerts.SOUNDS.keys) do
		container:Add(key, Strings.SOUND_NAMES[key])
	end
	return container:GetData()
end

--- Formats the length slider's value.
---@param value number
---@return string
local function FormatMinutes(value)
	return Strings.OPTIONS_MINUTES:format(math.floor(value + 0.5))
end

--- Formats the sound plays slider's value.
---@param value number
---@return string
local function FormatTimes(value)
	local times = math.floor(value + 0.5)
	return times == 1 and Strings.OPTIONS_ONCE or Strings.OPTIONS_TIMES:format(times)
end

--- Formats the scale slider's value.
---@param value number
---@return string
local function FormatPercent(value)
	return Strings.OPTIONS_PERCENT:format(math.floor(value + 0.5))
end

--- Adds the page to Options > AddOns. Changes apply to `pomodoro` at once, and the widget
--- shows them at its next tick; a new scale applies to the widget at once.
---@param pomodoro Pomodoro
---@param widgetScale WidgetScaleControl
---@return fun() open Opens Options at this page; in combat, says in chat that it can't.
function Options.Register(pomodoro, widgetScale)
	---@type BetterPlayTimerOptionsCategory, BetterPlayTimerOptionsLayout
	local category, layout = Settings.RegisterVerticalLayoutCategory(Strings.ADDON_NAME)
	-- What the panel's Defaults button goes back to.
	local defaults = PhaseSettings.Parse(nil, Alerts.SOUNDS)

	local minutes = Settings.CreateSliderOptions(Duration.MIN_MINUTES, Duration.MAX_MINUTES, 1)
	minutes:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, FormatMinutes)
	local times = Settings.CreateSliderOptions(PhaseSettings.MIN_SOUND_PLAYS, PhaseSettings.MAX_SOUND_PLAYS, 1)
	times:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, FormatTimes)

	for _, phase in ipairs(PHASES) do
		-- Setting variables are global across addons, hence the prefix.
		local variable = "BETTERPLAYTIMER_" .. phase:upper()
		layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(Strings.OPTIONS_PHASE_HEADINGS[phase]))

		---@type table A Blizzard ProxySettingMixin.
		local length = Settings.RegisterProxySetting(
			category,
			variable .. "_LENGTH",
			Settings.VarType.Number,
			Strings.OPTIONS_LENGTH[phase],
			defaults[phase].lengthMinutes,
			function()
				return pomodoro.GetSettings()[phase].lengthMinutes
			end,
			---@param value number
			function(value)
				local parsed = Duration.ParseMinutes(value)
				if parsed then
					pomodoro.SetLength(phase, parsed)
				end
			end
		)
		Settings.CreateSlider(category, length, minutes, Strings.OPTIONS_LENGTH_TOOLTIP[phase])

		---@type table A Blizzard ProxySettingMixin.
		local sound = Settings.RegisterProxySetting(
			category,
			variable .. "_SOUND",
			Settings.VarType.String,
			Strings.OPTIONS_SOUND[phase],
			defaults[phase].sound,
			function()
				return pomodoro.GetSettings()[phase].sound
			end,
			---@param key string
			function(key)
				-- Another addon could set any string through Settings.SetValue.
				if IsSound(key) then
					pomodoro.SetSound(phase, key)
					-- So the player hears what they picked.
					Alerts.PlaySound(key)
				end
			end
		)
		Settings.CreateDropdown(category, sound, SoundOptions, Strings.OPTIONS_SOUND_TOOLTIP[phase])

		---@type table A Blizzard ProxySettingMixin.
		local soundPlays = Settings.RegisterProxySetting(
			category,
			variable .. "_SOUND_PLAYS",
			Settings.VarType.Number,
			Strings.OPTIONS_SOUND_PLAYS[phase],
			defaults[phase].soundPlays,
			function()
				return pomodoro.GetSettings()[phase].soundPlays
			end,
			---@param value number
			function(value)
				local parsed = PhaseSettings.ParseSoundPlays(value)
				if parsed then
					pomodoro.SetSoundPlays(phase, parsed)
				end
			end
		)
		Settings.CreateSlider(category, soundPlays, times, Strings.OPTIONS_SOUND_PLAYS_TOOLTIP[phase])
	end

	layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(Strings.OPTIONS_WIDGET_HEADING))
	local percent =
		Settings.CreateSliderOptions(WidgetScale.MIN_PERCENT, WidgetScale.MAX_PERCENT, WidgetScale.STEP_PERCENT)
	percent:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, FormatPercent)
	---@type table A Blizzard ProxySettingMixin.
	local scale = Settings.RegisterProxySetting(
		category,
		"BETTERPLAYTIMER_WIDGET_SCALE",
		Settings.VarType.Number,
		Strings.OPTIONS_SCALE,
		WidgetScale.DEFAULT_PERCENT,
		widgetScale.GetPercent,
		---@param value number
		function(value)
			local parsed = WidgetScale.ParsePercent(value)
			if parsed then
				widgetScale.SetPercent(parsed)
			end
		end
	)
	Settings.CreateSlider(category, scale, percent, Strings.OPTIONS_SCALE_TOOLTIP)

	Settings.RegisterAddOnCategory(category)

	return function()
		-- Opening Options is restricted (C_SettingsUtil.OpenSettingsPanel, HasRestrictions),
		-- so it isn't tried in combat.
		if InCombatLockdown() then
			Alerts.Print(Strings.OPTIONS_IN_COMBAT)
			return
		end
		Settings.OpenToCategory(category:GetID())
	end
end

ns.Options = Options
