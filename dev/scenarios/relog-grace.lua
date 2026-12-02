-- Checks what the relog grace period relies on in the client: the save at the reload that
-- started this run stored the wall-clock time, `time()` returns it on the same scale, and
-- the reload kept the timer (the grace period applies only to a login). Run it after any
-- other run, so the reload that saves is already done by this version.
--
-- Changes nothing.

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	---@type any
	local db = BetterPlayTimerDB
	---@type any
	local timer = type(db) == "table" and type(db.pomodoro) == "table" and db.pomodoro.timer or nil
	---@type any
	local savedAt = type(timer) == "table" and timer.savedAt or nil
	local now = time()
	run:Record("savedAt", savedAt or "(none)")
	run:Record("wallTime", now)
	run:Record("secondsSinceSave", type(savedAt) == "number" and now - savedAt or "(none)")
	run:Record("savedPhase", type(timer) == "table" and timer.phase or "(none)")
	run:Record("savedRemaining", type(timer) == "table" and timer.remainingSeconds or "(none)")
	run:Record("shownPhase", BetterPlayTimerFrame.PhaseLabel:GetText())
	run:Record("shownCountdown", BetterPlayTimerFrame.Countdown:GetText())
	run:Screenshot("widget after reload")
end)
