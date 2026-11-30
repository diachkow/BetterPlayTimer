-- Composition root: builds the Pomodoro service from SavedVariables once the player is in
-- the world, mounts the UI, and saves at logout.

---@type string, BetterPlayTimerNamespace
local _, ns = ...

--- The addon's SavedVariables (BetterPlayTimer.toc), account-wide.
---@class BetterPlayTimerSaved: WidgetSaved
---@field pomodoro any What Pomodoro.Save returned in the last session; parsed by Pomodoro.New.

--- Both set once the player is in the world.
---@type BetterPlayTimerSaved?, Pomodoro?
local saved, pomodoro

--- Runs once, on the first PLAYER_ENTERING_WORLD: it is the first event that tells a
--- reload from a login, and SavedVariables are loaded by then.
---@param isReloadingUi boolean
local function Start(isReloadingUi)
	---@type any
	local stored = rawget(_G, "BetterPlayTimerDB")
	---@type BetterPlayTimerSaved
	local db = type(stored) == "table" and stored or {}
	-- WoW loads and saves SavedVariables only through the global the TOC names.
	rawset(_G, "BetterPlayTimerDB", db)

	local service = ns.Pomodoro.New(
		{ clock = { Now = GetTime }, alerts = ns.Alerts },
		ns.Alerts.SOUNDS,
		db.pomodoro,
		isReloadingUi and "reload" or "login"
	)
	-- Before the widget, so its first frame already shows a timer resumed after a reload.
	ns.Afk.Watch(service)
	-- Options takes a new category at any time and lists it when it next shows. Registered
	-- here, once the service and the widget exist, every control reads and writes them
	-- directly; the player reaches Options only after this anyway. The page needs the
	-- widget's scale and the widget's Options button opens the page, so the button looks
	-- up `openOptions` only when it is clicked.
	---@type fun()
	local openOptions
	local widgetScale = ns.Widget.Mount(service, db, function()
		openOptions()
	end)
	openOptions = ns.Options.Register(service, widgetScale)
	ns.Slash.Register(service)
	saved, pomodoro = db, service
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_, event, _, isReloadingUi)
	if event == "PLAYER_ENTERING_WORLD" then
		-- It fires again after every loading screen; the service is built only once.
		events:UnregisterEvent("PLAYER_ENTERING_WORLD")
		Start(isReloadingUi)
	elseif event == "PLAYER_LOGOUT" and saved and pomodoro then
		-- Also fires just before a /reload writes SavedVariables to disk.
		saved.pomodoro = pomodoro.Save()
	end
end)
