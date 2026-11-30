-- Loads the addon's pure code the way WoW does: every src\domain\ and src\app\ file listed
-- in BetterPlayTimer.toc, in TOC order, each called with (addonName, ns) and one fresh ns.
-- src\wow\ and src\Main.lua call the WoW API, so unit tests never load them.

local Addon = {}

local ADDON_NAME = "BetterPlayTimer"

--- Loads the domain and app modules into a new namespace table.
---@return BetterPlayTimerNamespace
function Addon.Load()
	local toc = assert(io.open(ADDON_NAME .. ".toc", "r"))
	---@type BetterPlayTimerNamespace
	-- why: the module files loaded below fill in every field
	---@diagnostic disable-next-line: missing-fields
	local ns = {}
	for line in toc:lines() do
		local path = line:gsub("\r$", "") --[[@as string]] -- why: gsub's first result is the string
		local folder = path:match("^src\\(%l+)\\")
		if folder == "domain" or folder == "app" then
			-- why: the TOC uses backslashes; CI runs on Linux, where only "/" separates folders
			local chunk = assert(loadfile((path:gsub("\\", "/"))))
			chunk(ADDON_NAME, ns)
		end
	end
	toc:close()
	return ns
end

return Addon
