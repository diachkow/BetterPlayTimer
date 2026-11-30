-- Every piece of text the player sees, in one table. English only for now.

---@class BetterPlayTimerNamespace
---@field Strings BetterPlayTimerStrings

---@type string, BetterPlayTimerNamespace
local _, ns = ...

---@class BetterPlayTimerStrings
local Strings = {
	ADDON_NAME = "BetterPlayTimer",

	---@type table<Phase, string>
	PHASE_NAMES = { play = "Play", ["break"] = "Break" },
	--- The phase label while the countdown is paused because the player is AFK.
	---@type table<Phase, string>
	PHASE_NAMES_AFK = { play = "Play (AFK)", ["break"] = "Break (AFK)" },
	--- Shown in chat and on screen when a phase reaches 00:00, keyed by the phase that ended.
	---@type table<Phase, string>
	PHASE_ENDED = { play = "Time for a break.", ["break"] = "Break is over. Time to play." },
	--- Prefixes the addon's chat lines, so the player knows where they come from.
	CHAT_PREFIX = "BetterPlayTimer: ",

	PLAY = "Play",
	PLAY_TOOLTIP = "Start or resume the countdown.",
	STOP = "Stop",
	STOP_TOOLTIP = "Stop the countdown. The time left stays.",
	RESTART = "Restart",
	RESTART_TOOLTIP = "Reset this phase to its full length. Press Play to start it.",
	--- The Skip button's tooltip title, keyed by the phase it skips.
	---@type table<Phase, string>
	SKIP = { play = "Skip to break", ["break"] = "Skip to play" },
	SKIP_TOOLTIP = "Go to the next phase at its full length. Press Play to start it.",
	SETTINGS = "Settings",
	SETTINGS_TOOLTIP = "Phase lengths and alert sounds.",

	SLASH_USAGE = "Usage: /bpt start | stop | restart | skip",

	--- Settings window headings, one per phase.
	---@type table<Phase, string>
	SETTINGS_PHASE_HEADINGS = { play = "Play phase", ["break"] = "Break phase" },
	SETTINGS_LENGTH = "Length (minutes)",
	SETTINGS_SOUND = "Sound when it ends",
	--- Formatted with the shortest and the longest length allowed.
	SETTINGS_LENGTH_ERROR = "Enter whole minutes, from %d to %d.",

	--- Player-facing names of the alert sounds, keyed like the catalog in Alerts.lua.
	---@type table<string, string>
	SOUND_NAMES = {
		raid_warning = "Raid warning",
		ready_check = "Ready check",
		alarm_clock_1 = "Alarm clock 1",
		alarm_clock_2 = "Alarm clock 2",
		alarm_clock_3 = "Alarm clock 3",
		whisper = "Whisper",
		quest_complete = "Quest complete",
	},
}

ns.Strings = Strings
