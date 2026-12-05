-- The countdown: which phase is current, and whether it is stopped or running. Time comes
-- in as `now`, seconds on a monotonic clock that keeps counting across a UI reload.

---@class BetterPlayTimerNamespace
---@field Timer TimerModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Duration = ns.Duration

---@alias Phase "play" | "break"

---@alias TimerState "stopped" | "running"

--- How the UI was loaded. After a reload the clock kept counting, so a running timer keeps
--- running. After a login (also a relog or a client restart) the timer comes back stopped,
--- or starts over when the player was away longer than `Timer.RELOG_GRACE_SECONDS`.
---@alias LoadKind "reload" | "login"

---@class TimerStopped
---@field tag "stopped"
---@field phase Phase
---@field remainingSeconds integer At least 1.

---@class TimerRunning
---@field tag "running"
---@field phase Phase
---@field endsAt number Clock time at which the phase reaches 00:00.

---@alias Timer TimerStopped | TimerRunning

--- The timer as stored in SavedVariables.
---@class SavedTimer
---@field phase Phase
---@field remainingSeconds integer Whole seconds left when it was saved.
---@field endsAt number? Clock time the phase ends at; present only while it was running.
---@field savedAt integer? Wall-clock time of the save, in seconds since the epoch. Absent before v0.2.1.

---@class TimerModule
local Timer = {}

local MAX_SECONDS = Duration.MAX_MINUTES * 60

--- How long a player may stay logged out and still find their timer where they left it.
--- It covers a disconnect, a client restart or a switch to another character. Away longer,
--- the next session starts over at a full Play phase.
Timer.RELOG_GRACE_SECONDS = 30 * 60

---@param phase Phase
---@param remainingSeconds integer
---@return TimerStopped
local function stopped(phase, remainingSeconds)
	return { tag = "stopped", phase = phase, remainingSeconds = remainingSeconds }
end

---@param phase Phase
---@return Phase
local function other(phase)
	return phase == "play" and "break" or "play"
end

--- Whole seconds left, rounded up: what the countdown shows.
---@param timer Timer
---@param now number
---@return integer
function Timer.RemainingSeconds(timer, now)
	if timer.tag == "running" then
		-- Rounded up, so a fresh 50-minute phase shows 50:00 for its first second and
		-- 00:00 only at the moment it ends.
		return math.ceil(timer.endsAt - now)
	end
	return timer.remainingSeconds
end

--- A stopped timer at the full length of `phase`.
---@param phase Phase
---@param settings Settings
---@return TimerStopped
function Timer.New(phase, settings)
	return stopped(phase, settings[phase].lengthMinutes * 60)
end

--- Parses a timer saved by any version, or hand-edited. After a reload a running timer
--- keeps running, even if it has ended meanwhile; otherwise it comes back stopped with the
--- time it had when saved. A login more than `RELOG_GRACE_SECONDS` after the save (or one
--- whose save has no time) starts over at a full Play phase. Invalid data falls back to a
--- full phase (play when the phase itself is invalid), so this never fails.
---@param saved any
---@param loadKind LoadKind
---@param now number
---@param wallTime integer The wall clock now, in seconds since the epoch.
---@param settings Settings
---@return Timer
function Timer.Parse(saved, loadKind, now, wallTime, settings)
	if type(saved) ~= "table" or (saved.phase ~= "play" and saved.phase ~= "break") then
		return Timer.New("play", settings)
	end
	if loadKind == "login" then
		---@type any
		local savedAt = saved.savedAt
		-- Also false for a missing or non-number save time, and for one in the future.
		local recent = type(savedAt) == "number"
			and wallTime - savedAt >= 0
			and wallTime - savedAt <= Timer.RELOG_GRACE_SECONDS
		if not recent then
			return Timer.New("play", settings)
		end
	end
	---@type Phase
	local phase = saved.phase
	---@type any, any
	local endsAt, remaining = saved.endsAt, saved.remainingSeconds
	-- The comparison is false for NaN and infinity too.
	if loadKind == "reload" and type(endsAt) == "number" and endsAt - now <= MAX_SECONDS then
		return { tag = "running", phase = phase, endsAt = endsAt }
	end
	if type(remaining) == "number" and remaining % 1 == 0 and remaining >= 1 and remaining <= MAX_SECONDS then
		return stopped(phase, remaining)
	end
	return Timer.New(phase, settings)
end

--- The timer as SavedVariables should store it.
---@param timer Timer
---@param now number
---@param wallTime integer The wall clock now, in seconds since the epoch.
---@return SavedTimer
function Timer.Save(timer, now, wallTime)
	return {
		phase = timer.phase,
		remainingSeconds = Timer.RemainingSeconds(timer, now),
		endsAt = timer.tag == "running" and timer.endsAt or nil,
		savedAt = wallTime,
	}
end

--- Ends a running phase whose time is up: the other phase follows at its full length,
--- stopped. Returns the phase that ended, if one did.
---@param timer Timer
---@param now number
---@param settings Settings
---@return Timer
---@return Phase? endedPhase
function Timer.Advance(timer, now, settings)
	if timer.tag == "running" and now >= timer.endsAt then
		return Timer.New(other(timer.phase), settings), timer.phase
	end
	return timer
end

--- Moves on to the other phase at its full length, stopped, whether the timer was running
--- or stopped. The player chose to switch, so the
--- phase they left doesn't count as ended. Call Advance first: a phase whose time is up has
--- already switched.
---@param timer Timer
---@param settings Settings
---@return TimerStopped
function Timer.Skip(timer, settings)
	return Timer.New(other(timer.phase), settings)
end

--- Starts or resumes counting. A running timer is returned unchanged.
---@param timer Timer
---@param now number
---@return Timer
function Timer.Start(timer, now)
	if timer.tag == "running" then
		return timer
	end
	return { tag = "running", phase = timer.phase, endsAt = now + timer.remainingSeconds }
end

--- Stops counting and keeps the time as shown, in whole seconds. A stopped timer is
--- returned unchanged. Call Advance first: a phase whose time is up must end, not stop.
---@param timer Timer
---@param now number
---@return Timer
function Timer.Stop(timer, now)
	if timer.tag == "stopped" then
		return timer
	end
	return stopped(timer.phase, Timer.RemainingSeconds(timer, now))
end

--- Sets the time left in the current phase. A running timer keeps running from it; a
--- stopped one waits for Play. Call Advance first: a phase whose time is up has already
--- switched.
---@param timer Timer
---@param now number
---@param seconds integer Parsed with Duration.ParseCountdown.
---@return Timer
function Timer.SetRemaining(timer, now, seconds)
	if timer.tag == "running" then
		return { tag = "running", phase = timer.phase, endsAt = now + seconds }
	end
	return stopped(timer.phase, seconds)
end

--- Applies changed settings. A stopped phase still at its old full length shows the new
--- full length; a running or partly used phase keeps its time. The other phase
--- picks up its new length when it next starts at full length.
---@param timer Timer
---@param old Settings
---@param new Settings
---@return Timer
function Timer.ApplySettings(timer, old, new)
	if timer.tag == "stopped" and timer.remainingSeconds == old[timer.phase].lengthMinutes * 60 then
		return Timer.New(timer.phase, new)
	end
	return timer
end

ns.Timer = Timer
