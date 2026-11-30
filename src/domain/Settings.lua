-- The player's choices for each phase: its length and the sound played when it ends.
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

--- Settings for both phases: `settings.play` and `settings["break"]`. Plain data, safe to
--- store in SavedVariables as is. Treat it as read-only.
---@alias Settings table<Phase, PhaseSettings>

---@class SoundCatalog
---@field keys string[] Every sound key the player may choose.
---@field defaults table<Phase, string> The key played when each phase ends until the player picks another. Each must be in `keys`.

---@class SettingsModule
local Settings = {}

---@type Phase[]
local PHASES = { "play", "break" }

---@type table<Phase, integer>
local DEFAULT_MINUTES = { play = 50, ["break"] = 5 }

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
		settings[phase] = {
			lengthMinutes = Duration.IsMinutes(minutes) and minutes or DEFAULT_MINUTES[phase],
			sound = isKnownSound(catalog, sound) and sound or catalog.defaults[phase],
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
	return with(settings, phase, { lengthMinutes = minutes, sound = settings[phase].sound })
end

--- Returns the settings with a new sound for the end of one phase.
---@param settings Settings
---@param phase Phase
---@param sound string
---@param catalog SoundCatalog
---@return Settings
function Settings.WithSound(settings, phase, sound, catalog)
	assert(isKnownSound(catalog, sound), "unknown sound key: offer only the catalog's keys")
	return with(settings, phase, { lengthMinutes = settings[phase].lengthMinutes, sound = sound })
end

ns.Settings = Settings
