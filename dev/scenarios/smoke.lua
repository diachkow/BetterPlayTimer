-- Proves the verification loop: the harness runs after /reload, sees BetterPlayTimer
-- loaded, takes a screenshot, and saves its result.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	run:Record("addonLoaded", C_AddOns.IsAddOnLoaded("BetterPlayTimer"))
	run:Record("interface", (select(4, GetBuildInfo())))
	run:Screenshot("after reload")
end)
