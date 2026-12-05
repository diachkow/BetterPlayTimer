-- Phase lengths as the player picks them, and the countdown as the widget shows it.

---@class BetterPlayTimerNamespace
---@field Duration DurationModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

---@alias DurationParseError "not_a_number" | "too_short" | "too_long"

---@alias CountdownParseError "not_a_number" | "seconds_out_of_range" | "too_short" | "too_long"

---@class DurationModule
local Duration = {}

--- The shortest phase length the player may set, in minutes.
Duration.MIN_MINUTES = 1
--- The longest phase length the player may set, in minutes (three hours).
Duration.MAX_MINUTES = 180

--- True when `value` is a whole number of minutes within the allowed bounds.
---@param value any
---@return boolean
function Duration.IsMinutes(value)
	return type(value) == "number"
		and value % 1 == 0
		and value >= Duration.MIN_MINUTES
		and value <= Duration.MAX_MINUTES
end

--- Parses a phase length the player picked on a slider, in minutes. A slider can pass a value
--- between its steps while it is dragged, so the value rounds to the nearest whole minute.
---@param value any
---@return integer? minutes
---@return DurationParseError? err
function Duration.ParseMinutes(value)
	-- NaN is the only value not equal to itself.
	if type(value) ~= "number" or value ~= value then
		return nil, "not_a_number"
	end
	local minutes = math.floor(value + 0.5)
	if minutes < Duration.MIN_MINUTES then
		return nil, "too_short"
	elseif minutes > Duration.MAX_MINUTES then
		return nil, "too_long"
	end
	return minutes
end

--- Parses a time left the player typed as minutes and seconds. It runs from 00:01 to the
--- longest phase length; seconds run from 0 to 59.
---@param minutes any
---@param seconds any
---@return integer? totalSeconds
---@return CountdownParseError? err
function Duration.ParseCountdown(minutes, seconds)
	for _, value in ipairs({ minutes, seconds }) do
		-- Also false for NaN and infinity.
		if type(value) ~= "number" or value % 1 ~= 0 or value < 0 then
			return nil, "not_a_number"
		end
	end
	if seconds > 59 then
		return nil, "seconds_out_of_range"
	end
	---@type integer
	local total = minutes * 60 + seconds
	if total < 1 then
		return nil, "too_short"
	elseif total > Duration.MAX_MINUTES * 60 then
		return nil, "too_long"
	end
	return total
end

--- Parses a time left the player typed as text: whole minutes ("25") or minutes and two-digit
--- seconds ("25:30"). Spaces around it don't matter. Bounds as in ParseCountdown.
---@param text string
---@return integer? totalSeconds
---@return CountdownParseError? err
function Duration.ParseCountdownText(text)
	local trimmed = text:match("^%s*(.-)%s*$")
	---@type string?
	local wholeMinutes = trimmed:match("^(%d+)$")
	if wholeMinutes then
		return Duration.ParseCountdown(tonumber(wholeMinutes), 0)
	end
	---@type string?, string?
	local minutes, seconds = trimmed:match("^(%d+):(%d%d)$")
	if not minutes then
		return nil, "not_a_number"
	end
	return Duration.ParseCountdown(tonumber(minutes), tonumber(seconds))
end

--- Formats a countdown as "MM:SS". Minutes are never folded into hours, so 100 minutes and
--- more show three minute digits: 10800 seconds is "180:00".
---@param seconds integer Zero or more.
---@return string
function Duration.Format(seconds)
	return ("%02d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

ns.Duration = Duration
