-- The player's choices for each phase: its length, the sound played when it ends, and how
-- many times that sound plays.
-- Which sounds exist is WoW knowledge, so the adapter supplies them as a SoundCatalog of
-- opaque string keys.

---@class BetterPlayTimerNamespace
---@field Settings SettingsModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Duration = ns.Duration

---@class PhaseSettings
---@field lengthMinutes integer Within Duration.MIN_MINUTES and Duration.MAX_MINUTES.
---@field sound string Key of the sound played when this phase ends; always one of the catalog's keys.
---@field soundPlays integer How many times the sound plays when this phase ends; within Settings.MIN_SOUND_PLAYS and Settings.MAX_SOUND_PLAYS.

--- Settings for both phases: `settings.play` and `settings["break"]`. Plain data, safe to
--- store in SavedVariables as is. Treat it as read-only.
---@alias Settings table<Phase, PhaseSettings>

---@class SoundCatalog
---@field keys string[] Every sound key the player may choose.
---@field defaults table<Phase, string> The key played when each phase ends until the player picks another. Each must be in `keys`.

---@alias SoundPlaysParseError "not_a_number" | "too_few" | "too_many"

---@class SettingsModule
local Settings = {}

--- The fewest times the sound may play when a phase ends.
Settings.MIN_SOUND_PLAYS = 1
--- The most times the sound may play when a phase ends.
Settings.MAX_SOUND_PLAYS = 5

---@type Phase[]
local PHASES = { "play", "break" }

---@type table<Phase, integer>
local DEFAULT_MINUTES = { play = 50, ["break"] = 5 }

-- Three plays: a single one was easy to miss.
local DEFAULT_SOUND_PLAYS = 3

---@param catalog SoundCatalog
---@param key any
---@return boolean
local function isKnownSound(catalog, key)
	for _, known in ipairs(catalog.keys) do
		if known == key then
			return true
		end
	end
	return false
end

---@param value any
---@return boolean
local function isSoundPlays(value)
	return type(value) == "number"
		and value % 1 == 0
		and value >= Settings.MIN_SOUND_PLAYS
		and value <= Settings.MAX_SOUND_PLAYS
end

---@param settings Settings
---@param phase Phase
---@param phaseSettings PhaseSettings
---@return Settings
local function with(settings, phase, phaseSettings)
	---@type Settings
	local copy = { play = settings.play, ["break"] = settings["break"] }
	copy[phase] = phaseSettings
	return copy
end

--- Parses settings saved by any version, or hand-edited. Each value that is missing or
--- invalid (a length out of bounds, a sound no longer in the catalog) falls back to its
--- default on its own, so this never fails. `Settings.Parse(nil, catalog)` gives the defaults.
---@param saved any
---@param catalog SoundCatalog
---@return Settings
function Settings.Parse(saved, catalog)
	---@type Settings
	local settings = {}
	for _, phase in ipairs(PHASES) do
		assert(isKnownSound(catalog, catalog.defaults[phase]), "the default sound of each phase must be in the catalog")
		---@type any
		local entry = type(saved) == "table" and saved[phase] or nil
		---@type any
		local minutes = type(entry) == "table" and entry.lengthMinutes or nil
		---@type any
		local sound = type(entry) == "table" and entry.sound or nil
		---@type any
		local soundPlays = type(entry) == "table" and entry.soundPlays or nil
		settings[phase] = {
			lengthMinutes = Duration.IsMinutes(minutes) and minutes or DEFAULT_MINUTES[phase],
			sound = isKnownSound(catalog, sound) and sound or catalog.defaults[phase],
			soundPlays = isSoundPlays(soundPlays) and soundPlays or DEFAULT_SOUND_PLAYS,
		}
	end
	return settings
end

--- Returns the settings with a new length for one phase.
---@param settings Settings
---@param phase Phase
---@param minutes integer Already parsed, for example by Duration.ParseMinutes.
---@return Settings
function Settings.WithMinutes(settings, phase, minutes)
	assert(Duration.IsMinutes(minutes), "phase length out of bounds: parse it first")
	local old = settings[phase]
	return with(settings, phase, { lengthMinutes = minutes, sound = old.sound, soundPlays = old.soundPlays })
end

--- Returns the settings with a new sound for the end of one phase.
---@param settings Settings
---@param phase Phase
---@param sound string
---@param catalog SoundCatalog
---@return Settings
function Settings.WithSound(settings, phase, sound, catalog)
	assert(isKnownSound(catalog, sound), "unknown sound key: offer only the catalog's keys")
	local old = settings[phase]
	return with(settings, phase, { lengthMinutes = old.lengthMinutes, sound = sound, soundPlays = old.soundPlays })
end

--- Parses how many times the sound plays, as the player picked it on a slider. A slider can
--- pass a value between its steps while it is dragged, so the value rounds to a whole number.
---@param value any
---@return integer? soundPlays
---@return SoundPlaysParseError? err
function Settings.ParseSoundPlays(value)
	-- NaN is the only value not equal to itself.
	if type(value) ~= "number" or value ~= value then
		return nil, "not_a_number"
	end
	local plays = math.floor(value + 0.5)
	if plays < Settings.MIN_SOUND_PLAYS then
		return nil, "too_few"
	elseif plays > Settings.MAX_SOUND_PLAYS then
		return nil, "too_many"
	end
	return plays
end

--- Returns the settings with a new number of times the sound plays when one phase ends.
---@param settings Settings
---@param phase Phase
---@param soundPlays integer Already parsed, by Settings.ParseSoundPlays.
---@return Settings
function Settings.WithSoundPlays(settings, phase, soundPlays)
	assert(isSoundPlays(soundPlays), "sound plays out of bounds: parse it first")
	local old = settings[phase]
	return with(settings, phase, { lengthMinutes = old.lengthMinutes, sound = old.sound, soundPlays = soundPlays })
end

ns.Settings = Settings
