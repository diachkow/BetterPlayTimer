-- /bpt and /betterplaytimer: start, stop, restart, skip and set from chat, so a macro or a key
-- binding can drive the timer. The widget shows the change at its next tick.

---@class BetterPlayTimerNamespace
---@field Slash SlashModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Alerts = ns.Alerts
local Duration = ns.Duration
local Strings = ns.Strings

---@class SlashModule
local Slash = {}

--- Registers the slash commands for `pomodoro`.
---@param pomodoro Pomodoro
---@param openTimeDialog fun() Called by /bpt set with no time: opens the dialog that sets the time left.
function Slash.Register(pomodoro, openTimeDialog)
	---@type table<string, fun()>
	local commands = { start = pomodoro.Start, stop = pomodoro.Stop, restart = pomodoro.Restart, skip = pomodoro.Skip }

	-- WoW finds slash commands through these globals: SLASH_<KEY><n> name the commands and
	-- SlashCmdList[<KEY>] handles them.
	rawset(_G, "SLASH_BETTERPLAYTIMER1", "/bpt")
	rawset(_G, "SLASH_BETTERPLAYTIMER2", "/betterplaytimer")
	--- Runs the command the player typed after /bpt.
	---@param msg string
	SlashCmdList.BETTERPLAYTIMER = function(msg)
		-- Parsed here, at the edge: surrounding spaces and letter case don't matter.
		-- The pattern matches any text, so both captures are strings.
		---@type string, string
		local word, argument = msg:match("^%s*(%S*)%s*(.-)%s*$")
		local name = word:lower()
		local command = commands[name]
		if command and argument == "" then
			command()
		elseif name == "set" and argument == "" then
			openTimeDialog()
		elseif name == "set" then
			local seconds = Duration.ParseCountdownText(argument)
			if seconds then
				pomodoro.SetRemaining(seconds)
			else
				Alerts.Print(Strings.SLASH_SET_USAGE:format(Duration.Format(Duration.MAX_MINUTES * 60)))
			end
		else
			Alerts.Print(Strings.SLASH_USAGE)
		end
	end
end

ns.Slash = Slash
