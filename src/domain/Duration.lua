-- Phase lengths as the player picks them, and the countdown as the widget shows it.

---@class BetterPlayTimerNamespace
---@field Duration DurationModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

---@alias DurationParseError "not_a_number" | "too_short" | "too_long"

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

--- Formats a countdown as "MM:SS". Minutes are never folded into hours, so 100 minutes and
--- more show three minute digits: 10800 seconds is "180:00".
---@param seconds integer Zero or more.
---@return string
function Duration.Format(seconds)
	return ("%02d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

ns.Duration = Duration
