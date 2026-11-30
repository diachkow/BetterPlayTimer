-- /bpt and /betterplaytimer: start, stop and restart from chat, so a macro or a key binding
-- can drive the timer. The widget shows the change at its next tick.

---@class BetterPlayTimerNamespace
---@field Slash SlashModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Strings = ns.Strings

---@class SlashModule
local Slash = {}

--- Registers the slash commands for `pomodoro`.
---@param pomodoro Pomodoro
function Slash.Register(pomodoro)
	---@type table<string, fun()>
	local commands = { start = pomodoro.Start, stop = pomodoro.Stop, restart = pomodoro.Restart }

	-- WoW finds slash commands through these globals: SLASH_<KEY><n> name the commands and
	-- SlashCmdList[<KEY>] handles them.
	rawset(_G, "SLASH_BETTERPLAYTIMER1", "/bpt")
	rawset(_G, "SLASH_BETTERPLAYTIMER2", "/betterplaytimer")
	--- Runs the command the player typed after /bpt.
	---@param msg string
	SlashCmdList.BETTERPLAYTIMER = function(msg)
		-- Parsed here, at the edge: surrounding spaces and letter case don't matter.
		local command = commands[msg:match("^%s*(.-)%s*$"):lower()]
		if command then
			command()
		else
			DEFAULT_CHAT_FRAME:AddMessage(Strings.CHAT_PREFIX .. Strings.SLASH_USAGE)
		end
	end
end

ns.Slash = Slash
