-- Dev-only harness, never packaged. After each /reload it runs the scenario that
-- scripts/wow-run.ps1 copied into Scenario.lua, takes screenshots, and saves what it saw
-- to SavedVariables for the next /reload to write to disk.
-- See .claude/skills/wow-verify/SKILL.md.

---@class BetterPlayTimerDevNamespace
---@field runId string? Set by Run.lua, which scripts/wow-run.ps1 writes before each run.
---@field scenarioBody fun(run: DevRun)? Set by Scenario.lua through `dev.Scenario`.
---@field Scenario fun(body: fun(run: DevRun))

---@type string, BetterPlayTimerDevNamespace
local addonName, dev = ...

local RELOAD_BINDING = "BETTERPLAYTIMERDEV_RELOAD"
local RELOAD_KEY = "CTRL-SHIFT-F12"
local START_DELAY_SECONDS = 1
-- WoW names screenshot files by the second, so two captures within one second collide.
local SCREENSHOT_GAP_SECONDS = 1.1
-- Time for a new status label to render before a capture.
local LABEL_RENDER_SECONDS = 0.2

---@alias DevRunStatus "running" | "finished" | "failed"

---@class DevRunResult
---@field runId string
---@field status DevRunStatus
---@field startedAt string Local time, "YYYY-MM-DD HH:MM:SS".
---@field screenshots string[] Labels of the screenshots taken, in order. The last one is "final".
---@field records table<string, string|number|boolean|table> Values the scenario recorded.
---@field errors string[] Lua errors raised since this UI load, including load-time errors.
---@field failure string? The error that stopped the scenario early.

---@class BetterPlayTimerDevSaved
---@field lastRun DevRunResult?

--- What a scenario can do. The scenario runs in a coroutine; steps that wait yield it.
---@class DevRun
---@field result DevRunResult
---@field co thread
local DevRun = {}
DevRun.__index = DevRun

---@type DevRun?
local waitingForScreenshot = nil

---@type string[]
local fallbackErrors = {}

--- When the last capture finished, in GetTime() seconds.
---@type number
local lastScreenshotAt = -math.huge

--- How long to wait before the next capture, so it gets its own file name and its label is visible.
---@return number seconds
local function SecondsUntilNextScreenshot()
	return math.max(LABEL_RENDER_SECONDS, SCREENSHOT_GAP_SECONDS - (GetTime() - lastScreenshotAt))
end

local overlay = UIParent:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
overlay:SetPoint("TOP", UIParent, "TOP", 0, -40)

local STATUS_LINGER_SECONDS = 5

---@param text string
---@param linger "stay" | "fade" "fade" clears the text after a few seconds, so it doesn't stay on screen during play.
local function ShowStatus(text, linger)
	local shown = "|cff33ff99BetterPlayTimer dev|r  " .. text
	overlay:SetText(shown)
	if linger == "fade" then
		C_Timer.After(STATUS_LINGER_SECONDS, function()
			if overlay:GetText() == shown then
				overlay:SetText("")
			end
		end)
	end
end

--- Lua errors raised since this UI load, from BugGrabber when it is installed.
---@return string[]
local function CollectErrors()
	if not BugGrabber then
		return fallbackErrors
	end
	local session = BugGrabber:GetSessionId()
	---@type string[]
	local errors = {}
	for _, err in ipairs(BugGrabber:GetDB()) do
		if err.session == session then
			errors[#errors + 1] = err.message
		end
	end
	return errors
end

---@param run DevRun
local function Finish(run)
	local result = run.result
	if result.status == "running" then
		result.status = "finished"
	end
	result.errors = CollectErrors()
	result.screenshots[#result.screenshots + 1] = "final"
	ShowStatus(
		("run %s %s: %d screenshot(s), %d Lua error(s)%s"):format(
			result.runId,
			result.status,
			#result.screenshots,
			#result.errors,
			result.failure and (" - " .. result.failure) or ""
		),
		"fade"
	)
	-- A Lua closure, not `Screenshot` itself: passed directly, the capture never happened.
	C_Timer.After(SecondsUntilNextScreenshot(), function()
		Screenshot()
	end)
end

--- Continues the scenario until its next waiting step, or to its end.
---@param run DevRun
local function Resume(run)
	-- The first resume passes `run` to the scenario body; later ones are ignored by yield.
	local ok, err = coroutine.resume(run.co, run)
	if not ok then
		run.result.status = "failed"
		run.result.failure = tostring(err)
	end
	if coroutine.status(run.co) == "dead" then
		Finish(run)
	end
end

--- Waits, then continues the scenario.
---@param seconds number
function DevRun:Wait(seconds)
	C_Timer.After(seconds, function()
		Resume(self)
	end)
	-- why: scenario steps always run inside the coroutine that StartRun creates; LuaLS can't see that.
	---@diagnostic disable-next-line: await-in-sync
	coroutine.yield()
end

--- Saves a screenshot of the whole game window, with `label` shown at the top.
--- scripts/wow-run.ps1 counts these calls, so call it at the top level of the scenario,
--- not in a loop or a branch.
---@param label string
function DevRun:Screenshot(label)
	ShowStatus(("run %s: %s"):format(self.result.runId, label), "stay")
	self:Wait(SecondsUntilNextScreenshot())
	self.result.screenshots[#self.result.screenshots + 1] = label
	waitingForScreenshot = self
	Screenshot()
	-- why: scenario steps always run inside the coroutine that StartRun creates; LuaLS can't see that.
	---@diagnostic disable-next-line: await-in-sync
	coroutine.yield() -- resumed by SCREENSHOT_SUCCEEDED or SCREENSHOT_FAILED
end

--- Stores a value in the run's result, for the agent to read after the next /reload.
---@param key string
---@param value string|number|boolean|table
function DevRun:Record(key, value)
	self.result.records[key] = value
end

--- Clicks a button the way a player would.
---@param button Button
function DevRun:Click(button)
	button:Click()
end

--- Runs a slash command, e.g. "/pomo start", the way chat would.
---@param text string
function DevRun:Slash(text)
	---@type string?, string?
	local command, rest = text:match("^(/%S+)%s*(.-)$")
	assert(command and rest, ("not a slash command: %s"):format(text))
	local wanted = command:lower()

	---@type table<string, fun(msg: string, editBox: EditBox)>
	local handlers = SlashCmdList
	for key, handler in pairs(handlers) do
		local index = 1
		---@type string?
		local alias = rawget(_G, "SLASH_" .. key .. index)
		while alias do
			if alias:lower() == wanted then
				handler(rest, DEFAULT_CHAT_FRAME.editBox)
				return
			end
			index = index + 1
			alias = rawget(_G, "SLASH_" .. key .. index)
		end
	end
	error(("unknown slash command %s"):format(wanted))
end

--- Registers the scenario body. Scenario.lua calls this once.
---@param body fun(run: DevRun)
function dev.Scenario(body)
	dev.scenarioBody = body
end

---@param saved BetterPlayTimerDevSaved
local function StartRun(saved)
	local runId, body = dev.runId, dev.scenarioBody
	if not runId or not body then
		ShowStatus("no scenario; run `mise run wow:run -- <scenario>`", "fade")
		return
	end
	if saved.lastRun and saved.lastRun.runId == runId then
		ShowStatus(("run %s already ran (%s)"):format(runId, saved.lastRun.status), "fade")
		return
	end

	---@type DevRunResult
	local result = {
		runId = runId,
		status = "running",
		startedAt = tostring(date("%Y-%m-%d %H:%M:%S")),
		screenshots = {},
		records = {},
		errors = {},
	}
	saved.lastRun = result
	local run = setmetatable({ result = result, co = coroutine.create(body) }, DevRun)
	Resume(run)
end

if not BugGrabber then
	-- BugGrabber replaces seterrorhandler with a no-op, so this only runs without it.
	local previous = geterrorhandler()
	seterrorhandler(function(message)
		fallbackErrors[#fallbackErrors + 1] = tostring(message)
		return previous(message)
	end)
end

local events = CreateFrame("Frame")

--- Binds the reload key for this UI session only. Never use SetBinding/SaveBindings here:
--- an override binding is not saved, so the players own key bindings stay untouched.
--- (Saving during ADDON_LOADED once replaced the players whole binding set.)
local function BindReloadKey()
	if not InCombatLockdown() then
		SetOverrideBinding(events, true, RELOAD_KEY, RELOAD_BINDING)
	end
end

---@param event WowEvent
---@param arg1 string? For ADDON_LOADED, the addon's name. The other events have no payload.
local function OnEvent(event, arg1)
	if event == "ADDON_LOADED" and arg1 == addonName then
		-- why: WoW persists SavedVariables only through the global named in the TOC.
		---@type BetterPlayTimerDevSaved
		---@diagnostic disable-next-line: global-element
		BetterPlayTimerDevDB = BetterPlayTimerDevDB or {}
	elseif event == "PLAYER_ENTERING_WORLD" then
		events:UnregisterEvent("PLAYER_ENTERING_WORLD")
		BindReloadKey()
		local saved = BetterPlayTimerDevDB
		assert(saved, "SavedVariables not loaded")
		C_Timer.After(START_DELAY_SECONDS, function()
			StartRun(saved)
		end)
	elseif waitingForScreenshot then
		local run = waitingForScreenshot
		waitingForScreenshot = nil
		lastScreenshotAt = GetTime()
		if event == "SCREENSHOT_FAILED" then
			local last = #run.result.screenshots
			run.result.screenshots[last] = run.result.screenshots[last] .. " (failed)"
		end
		Resume(run)
	end
end

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("SCREENSHOT_SUCCEEDED")
events:RegisterEvent("SCREENSHOT_FAILED")
events:SetScript("OnEvent", function(_, event, arg1)
	OnEvent(event, arg1)
end)
