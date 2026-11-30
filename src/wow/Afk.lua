-- Watches the player's AFK flag and tells the Pomodoro service when it appears or clears.
-- WoW sets the flag after about five idle minutes or on /afk, and clears it when the
-- player moves, chats or types /afk again. Those idle minutes before the flag still count.

---@class BetterPlayTimerNamespace
---@field Afk AfkModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

---@class AfkModule
local Afk = {}

--- Whether the player is flagged AFK, or nil when WoW hides the answer: UnitIsAFK returns
--- a secret value during chat lockdown, and testing a secret value raises an error.
---@return boolean?
local function IsAfk()
	local isAfk = UnitIsAFK("player")
	if issecretvalue(isAfk) then
		return nil
	end
	return isAfk
end

--- Starts watching the AFK flag for `pomodoro`. Call it once the player is in the world.
---@param pomodoro Pomodoro
function Afk.Watch(pomodoro)
	local wasAfk = IsAfk()
	-- After a reload a timer paused for AFK comes back paused; if the player came back
	-- during the reload, no event will say so.
	if wasAfk == false then
		pomodoro.ResumeAfterAfk()
	end

	local events = CreateFrame("Frame")
	-- The event fires for every flag (AFK, DND, PvP, ...) of every unit the client tracks.
	events:RegisterEvent("PLAYER_FLAGS_CHANGED")
	events:SetScript("OnEvent", function(_, _, unitTarget)
		local isAfk = IsAfk()
		-- Only a change of the AFK flag counts: pressing Play while AFK starts counting,
		-- and another flag changing must not pause it again.
		if unitTarget ~= "player" or isAfk == nil or isAfk == wasAfk then
			return
		end
		wasAfk = isAfk
		if isAfk then
			pomodoro.PauseForAfk()
		else
			pomodoro.ResumeAfterAfk()
		end
	end)
end

ns.Afk = Afk
