-- Checks the pause while the player is AFK: a running countdown holds while the AFK flag is
-- set and the label says so, then counts again by itself once the flag clears. A timer
-- stopped while AFK stays stopped after the return, and Play while AFK counts as normal.
--
-- Sets the AFK flag the way /afk does, which toggles it (others see <AFK> on the character while
-- it is set), and ends with the flag cleared. If the scenario fails midway the flag may
-- stay set until the character moves: check `afkAtEnd` in the result. Changes no setting;
-- ends with the timer stopped at the full length of the phase it found.
--
-- About 20 s, but each of the six flag changes may wait up to 5 s for the server:
--   mise run wow:run -- dev/scenarios/afk.lua -TimeoutSeconds 120

---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	local widget = BetterPlayTimerFrame
	-- The widget shows a change at its next tick (0.2 s).
	local TICK = 0.5
	-- How long the server may take to set or clear the flag.
	local FLAG_TIMEOUT_SECONDS = 5
	local POLL_SECONDS = 0.25

	--- Sets the AFK flag to `wanted` (/afk toggles it) and waits until the client reports it.
	---@param wanted boolean
	---@return boolean reached Whether the flag reached `wanted` within the timeout.
	local function SetAfk(wanted)
		if UnitIsAFK("player") ~= wanted then
			-- Forever registers /afk through SlashCommandUtil, which run:Slash can't see; this is
			-- what its handler does (Blizzard_ChatFrameBase/Mainline/SlashCommandsOverrides.lua:178).
			C_ChatInfo.SendChatMessage("", "AFK")
		end
		---@type number
		local waited = 0
		while UnitIsAFK("player") ~= wanted and waited < FLAG_TIMEOUT_SECONDS do
			run:Wait(POLL_SECONDS)
			waited = waited + POLL_SECONDS
		end
		-- PLAYER_FLAGS_CHANGED reaches the addon a moment after UnitIsAFK flips; acting before it
		-- lands (clicking Play, say) would race the pause it triggers.
		run:Wait(1)
		return UnitIsAFK("player") == wanted
	end

	run:Record("afkAtStart", UnitIsAFK("player"))
	run:Record("clearedAtStart", SetAfk(false))

	-- 1. Running, then AFK: the countdown holds and the label says AFK.
	run:Click(widget.RestartButton)
	run:Record("phase", widget.PhaseLabel:GetText())
	run:Click(widget.PlayButton)
	run:Wait(2.5)
	run:Record("runningBeforeAfk", widget.Countdown:GetText())
	run:Record("afkSet", SetAfk(true))
	run:Wait(TICK)
	local pausedAt = widget.Countdown:GetText()
	run:Record("pausedAt", pausedAt)
	run:Record("labelWhileAfk", widget.PhaseLabel:GetText())
	run:Wait(2)
	run:Record("holdsWhileAfk", widget.Countdown:GetText() == pausedAt)
	run:Screenshot("paused for AFK")

	-- 2. Back from AFK: it counts again by itself.
	run:Record("afkCleared", SetAfk(false))
	run:Wait(2.5)
	run:Record("labelAfterReturn", widget.PhaseLabel:GetText())
	run:Record("countdownAfterReturn", widget.Countdown:GetText())
	run:Record("countsAfterReturn", widget.Countdown:GetText() ~= pausedAt)
	run:Screenshot("counting again after AFK")

	-- 3. Stopped while AFK-paused: the return doesn't resume it.
	run:Record("afkSetAgain", SetAfk(true))
	run:Click(widget.StopButton)
	local stoppedAt = widget.Countdown:GetText()
	run:Record("labelStoppedWhileAfk", widget.PhaseLabel:GetText())
	run:Record("afkClearedAgain", SetAfk(false))
	run:Wait(2)
	run:Record("stoppedAt", stoppedAt)
	run:Record("stopHoldsAfterReturn", widget.Countdown:GetText() == stoppedAt)
	run:Record("labelAfterStoppedReturn", widget.PhaseLabel:GetText())
	run:Screenshot("stopped while AFK stays stopped")

	-- 4. Play while AFK: it counts at once.
	run:Record("afkSetForPlay", SetAfk(true))
	run:Click(widget.PlayButton)
	run:Wait(2.5)
	run:Record("labelPlayWhileAfk", widget.PhaseLabel:GetText())
	run:Record("countsWhilePlayingAfk", widget.Countdown:GetText() ~= stoppedAt)

	run:Record("afkClearedAtEnd", SetAfk(false))
	run:Click(widget.RestartButton)
	run:Record("afkAtEnd", UnitIsAFK("player"))
	run:Record("final", widget.Countdown:GetText())
end)
