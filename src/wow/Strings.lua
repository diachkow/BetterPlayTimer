-- Every piece of text the player sees, in one table. English only for now.

---@class BetterPlayTimerNamespace
---@field Strings BetterPlayTimerStrings

---@type string, BetterPlayTimerNamespace
local _, ns = ...

---@class BetterPlayTimerStrings
local Strings = {
	ADDON_NAME = "BetterPlayTimer",

	---@type table<Phase, string>
	PHASE_NAMES = { play = "Play Phase", ["break"] = "Break Phase" },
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
	RESTART_TOOLTIP = "Reset this phase to its full length. A running countdown keeps running.",
	--- The Skip button's tooltip title, keyed by the phase it skips.
	---@type table<Phase, string>
	SKIP = { play = "Skip to break", ["break"] = "Skip to play" },
	SKIP_TOOLTIP = "Go to the next phase at its full length. A running countdown keeps running.",
	COUNTDOWN = "Set time left",
	COUNTDOWN_TOOLTIP = "Click to type a new time for this phase. A running countdown keeps running.",
	OPTIONS = "Options",
	OPTIONS_TOOLTIP = "Phase lengths, alert sounds and widget scale, in Options > AddOns > BetterPlayTimer.",
	--- Printed in chat when the Options button is pressed in combat, where the game can't open Options.
	OPTIONS_IN_COMBAT = "Options can't be opened in combat.",

	--- The dialog the countdown opens.
	TIME_DIALOG_TITLE = "Set Time Left",
	--- Formatted with the longest time allowed, e.g. "180:00".
	TIME_DIALOG_HINT = "Minutes and seconds, up to %s",
	TIME_DIALOG_SET = "Set",
	TIME_DIALOG_CANCEL = "Cancel",

	SLASH_USAGE = "Usage: /bpt start | stop | restart | skip | set [time]",
	--- Printed for /bpt set with a time it can't read. Formatted with the longest time allowed.
	SLASH_SET_USAGE = "Usage: /bpt set 25 or /bpt set 25:30, from 0:01 to %s. /bpt set alone opens the dialog.",

	--- The addon's page in Options > AddOns: a section per phase.
	---@type table<Phase, string>
	OPTIONS_PHASE_HEADINGS = { play = "Play Phase", ["break"] = "Break Phase" },
	---@type table<Phase, string>
	OPTIONS_LENGTH = { play = "Play length", ["break"] = "Break length" },
	---@type table<Phase, string>
	OPTIONS_LENGTH_TOOLTIP = {
		play = "How long a play phase lasts. A play phase already started keeps its time until it restarts.",
		["break"] = "How long a break lasts. A break already started keeps its time until it restarts.",
	},
	--- The slider's value, formatted with whole minutes.
	OPTIONS_MINUTES = "%d min",
	---@type table<Phase, string>
	OPTIONS_SOUND = { play = "Sound when play ends", ["break"] = "Sound when the break ends" },
	---@type table<Phase, string>
	OPTIONS_SOUND_TOOLTIP = {
		play = "Played with the chat message when the play phase reaches 00:00. You hear it as you pick it.",
		["break"] = "Played with the chat message when the break reaches 00:00. You hear it as you pick it.",
	},
	---@type table<Phase, string>
	OPTIONS_SOUND_PLAYS = { play = "Times the sound plays", ["break"] = "Times the sound plays" },
	---@type table<Phase, string>
	OPTIONS_SOUND_PLAYS_TOOLTIP = {
		play = "How many times the sound plays when the play phase ends, two seconds apart.",
		["break"] = "How many times the sound plays when the break ends, two seconds apart.",
	},
	--- The sound plays slider's value: once, or a whole number of times.
	OPTIONS_ONCE = "Once",
	OPTIONS_TIMES = "%d times",
	--- The page's last section: how the widget looks.
	OPTIONS_WIDGET_HEADING = "Widget",
	OPTIONS_SCALE = "Widget scale",
	OPTIONS_SCALE_TOOLTIP = "The size of the timer widget. It stays where you put it.",
	--- The scale slider's value, formatted with a whole percentage.
	OPTIONS_PERCENT = "%d%%",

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
