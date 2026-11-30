-- The Pomodoro timer as the player uses it: Play, Stop, Restart and Skip, the alert when a phase
-- ends, the pause while the player is AFK, settings changes, and what is saved between
-- sessions.
--
-- Nothing here runs by itself. The adapters drive it:
--   * at load, `Pomodoro.New` with the SavedVariables table and how the UI loaded
--   * a few times a second, `Tick`, which ends a finished phase and returns the view to show
--   * when the player's AFK flag appears or clears, `PauseForAfk` or `ResumeAfterAfk`
--   * buttons, slash commands and the settings window call the other methods
--   * at logout (and before a reload), `Save`, whose result goes into SavedVariables

---@class BetterPlayTimerNamespace
---@field Pomodoro PomodoroModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Duration = ns.Duration
local Settings = ns.Settings
local Timer = ns.Timer

---@class PomodoroClock
---@field Now fun(): number Seconds on a monotonic clock that keeps counting across a UI reload (in WoW: GetTime).

---@class PomodoroAlerts
---@field PhaseEnded fun(endedPhase: Phase, sound: string) Called once when a running phase reaches 00:00, after the timer has switched to the other phase. `sound` is the catalog key the player chose for that phase.

---@class PomodoroPorts
---@field clock PomodoroClock
---@field alerts PomodoroAlerts

--- Everything the service saves between sessions. Plain data for SavedVariables.
---@class SavedPomodoro
---@field settings Settings
---@field timer SavedTimer

--- What the widget shows.
---@class PomodoroView
---@field phase Phase
---@field state TimerState
---@field remainingSeconds integer
---@field text string The countdown, "MM:SS" (three minute digits from 100 minutes up).

---@class PomodoroModule
local Pomodoro = {}

--- Creates the service from what an earlier session saved. Untrusted data is parsed here:
--- anything invalid falls back to its default. A phase that ended during a reload raises
--- its alert on the first Tick.
---@param ports PomodoroPorts
---@param sounds SoundCatalog
---@param saved any What an earlier Save returned; nil (or anything else) on the first run.
---@param loadKind LoadKind
---@return Pomodoro
function Pomodoro.New(ports, sounds, saved, loadKind)
	local clock, alerts = ports.clock, ports.alerts
	---@type any
	local savedSettings = type(saved) == "table" and saved.settings or nil
	---@type any
	local savedTimer = type(saved) == "table" and saved.timer or nil
	local settings = Settings.Parse(savedSettings, sounds)
	local timer = Timer.Parse(savedTimer, loadKind, clock.Now(), settings)

	--- Ends the current phase if its time is up, and raises its alert.
	---@param now number
	---@return Phase? endedPhase
	local function catchUp(now)
		---@type Phase?
		local endedPhase
		timer, endedPhase = Timer.Advance(timer, now, settings)
		if endedPhase then
			alerts.PhaseEnded(endedPhase, settings[endedPhase].sound)
		end
		return endedPhase
	end

	--- The service. Every method is safe to call repeatedly; call them with a dot.
	---@class Pomodoro
	local pomodoro = {}

	--- Starts or resumes the current phase. Does nothing while it is running.
	function pomodoro.Start()
		local now = clock.Now()
		-- A phase that ends as Play is pressed only ends: the next one waits for its own Play.
		if not catchUp(now) then
			timer = Timer.Start(timer, now)
		end
	end

	--- Stops counting. The phase and its remaining time stay.
	function pomodoro.Stop()
		local now = clock.Now()
		catchUp(now)
		timer = Timer.Stop(timer, now)
	end

	--- Resets the current phase to its full length, stopped.
	function pomodoro.Restart()
		catchUp(clock.Now())
		timer = Timer.New(timer.phase, settings)
	end

	--- Moves on to the other phase at its full length, stopped, without an alert: Play
	--- skips to the break, the break skips to Play. An AFK pause ends with it, so the
	--- player's return doesn't start the new phase.
	function pomodoro.Skip()
		-- A phase that ends as Skip is pressed has already moved on, with its alert.
		if not catchUp(clock.Now()) then
			timer = Timer.Skip(timer, settings)
		end
	end

	--- The player went AFK: a running phase pauses, keeping its time. Time spent AFK
	--- doesn't count. Does nothing when the timer isn't running.
	function pomodoro.PauseForAfk()
		local now = clock.Now()
		-- A phase that ends as the player goes AFK ends: there is nothing left to pause.
		catchUp(now)
		timer = Timer.Pause(timer, now)
	end

	--- The player is back: a phase that PauseForAfk paused counts again. A phase the player
	--- stopped, restarted or never started stays stopped.
	function pomodoro.ResumeAfterAfk()
		timer = Timer.Resume(timer, clock.Now())
	end

	--- Brings the timer up to now and returns what to show. When the running phase has
	--- reached 00:00 this raises its alert and switches to the other phase, stopped.
	---@return PomodoroView
	function pomodoro.Tick()
		local now = clock.Now()
		catchUp(now)
		local remainingSeconds = Timer.RemainingSeconds(timer, now)
		return {
			phase = timer.phase,
			state = timer.tag,
			remainingSeconds = remainingSeconds,
			text = Duration.Format(remainingSeconds),
		}
	end

	--- The current settings, for the settings window. Read-only.
	---@return Settings
	function pomodoro.GetSettings()
		return settings
	end

	--- Sets a phase's length. A stopped phase still at its full length shows the new length
	--- at once; a running or partly used phase keeps its time.
	---@param phase Phase
	---@param minutes integer Parsed with Duration.ParseMinutes (or bounded by Duration.MIN_MINUTES and MAX_MINUTES).
	function pomodoro.SetLength(phase, minutes)
		catchUp(clock.Now())
		local old = settings
		settings = Settings.WithMinutes(settings, phase, minutes)
		timer = Timer.ApplySettings(timer, old, settings)
	end

	--- Sets the sound played when a phase ends.
	---@param phase Phase
	---@param sound string One of the catalog's keys.
	function pomodoro.SetSound(phase, sound)
		settings = Settings.WithSound(settings, phase, sound, sounds)
	end

	--- What to store in SavedVariables. Call it as late as possible (PLAYER_LOGOUT, which
	--- also fires before a reload): a relog restores the time left at this moment.
	---@return SavedPomodoro
	function pomodoro.Save()
		local now = clock.Now()
		catchUp(now)
		return { settings = settings, timer = Timer.Save(timer, now) }
	end

	return pomodoro
end

ns.Pomodoro = Pomodoro
