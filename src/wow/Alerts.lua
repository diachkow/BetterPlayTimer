-- The alert when a phase ends: a sound, a system message in chat and a raid-warning-style
-- message in the middle of the screen, as Blizzard's own alarm clock (Blizzard_TimeManager)
-- does. This module is the Pomodoro service's PomodoroAlerts port, and it owns which game
-- sounds the player may choose from and how the addon's chat lines look.

---@class BetterPlayTimerNamespace
---@field Alerts AlertsModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Strings = ns.Strings

---@class AlertsModule: PomodoroAlerts
local Alerts = {}

--- The pause between repeats of the alert sound. It leaves room for the longest catalog sound.
local SOUND_GAP_SECONDS = 2

--- The sounds the player may choose, in the order the settings window lists them. SOUNDKIT
--- ids are WoW's; the keys are ours, so saved settings survive a change of id.
---@type table<string, integer>
local SOUND_KITS = {
	raid_warning = SOUNDKIT.RAID_WARNING,
	ready_check = SOUNDKIT.READY_CHECK,
	alarm_clock_1 = SOUNDKIT.ALARM_CLOCK_WARNING_1,
	alarm_clock_2 = SOUNDKIT.ALARM_CLOCK_WARNING_2,
	alarm_clock_3 = SOUNDKIT.ALARM_CLOCK_WARNING_3,
	whisper = SOUNDKIT.TELL_MESSAGE,
	quest_complete = SOUNDKIT.IG_QUEST_LIST_COMPLETE,
}

--- The catalog the Pomodoro service and the settings window use. Play ends with the raid
--- warning (stop now), break ends with the ready check (back to it).
---@type SoundCatalog
Alerts.SOUNDS = {
	keys = {
		"raid_warning",
		"ready_check",
		"alarm_clock_1",
		"alarm_clock_2",
		"alarm_clock_3",
		"whisper",
		"quest_complete",
	},
	defaults = { play = "raid_warning", ["break"] = "ready_check" },
}

for _, key in ipairs(Alerts.SOUNDS.keys) do
	assert(SOUND_KITS[key] and Strings.SOUND_NAMES[key], ("sound %q needs a SOUNDKIT id and a name"):format(key))
end

--- Plays one of the catalog's sounds, for an alert or as a preview in the settings window.
--- No channel is given, like Blizzard's alarm clock, so it plays on the default UI sound channel.
---@param key string One of Alerts.SOUNDS.keys.
function Alerts.PlaySound(key)
	PlaySound(assert(SOUND_KITS[key], "unknown sound key"))
end

--- Prints a line in chat in the system-message colour, prefixed with the addon's name.
---@param message string
function Alerts.Print(message)
	-- The colours come from the player's chat settings, filled in after login.
	local system = ChatTypeInfo["SYSTEM"]
	DEFAULT_CHAT_FRAME:AddMessage(Strings.CHAT_PREFIX .. message, system.r, system.g, system.b, system.id)
end

--- Raises the alert for the phase that just ended.
---@param endedPhase Phase
---@param sound string The catalog key the player chose for that phase.
---@param soundPlays integer How many times the sound plays, at least once.
function Alerts.PhaseEnded(endedPhase, sound, soundPlays)
	Alerts.PlaySound(sound)
	-- A ticker without iterations would repeat forever.
	if soundPlays > 1 then
		C_Timer.NewTicker(SOUND_GAP_SECONDS, function()
			Alerts.PlaySound(sound)
		end, soundPlays - 1)
	end
	local message = Strings.PHASE_ENDED[endedPhase]
	Alerts.Print(message)
	RaidWarningUtil.AddMessage(message, ChatTypeInfo["RAID_WARNING"])
end

ns.Alerts = Alerts
