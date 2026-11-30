-- The widget's size, as the player picks it in Options: a whole percentage of its normal
-- size, in steps of 5.

---@class BetterPlayTimerNamespace
---@field WidgetScale WidgetScaleModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

---@alias WidgetScaleParseError "not_a_number" | "too_small" | "too_large"

---@class WidgetScaleModule
local WidgetScale = {}

--- The smallest scale the player may set, in percent.
WidgetScale.MIN_PERCENT = 50
--- The largest scale the player may set, in percent.
WidgetScale.MAX_PERCENT = 200
--- The slider's step, in percent. Every valid scale is a multiple of it.
WidgetScale.STEP_PERCENT = 5
--- The scale until the player picks another, in percent.
WidgetScale.DEFAULT_PERCENT = 100

--- Parses a scale in percent: from the slider, which can pass a value between its steps while
--- it is dragged, or from SavedVariables, which may hold anything. Rounds to the nearest step.
---@param value any
---@return integer? percent
---@return WidgetScaleParseError? err
function WidgetScale.ParsePercent(value)
	-- NaN is the only value not equal to itself.
	if type(value) ~= "number" or value ~= value then
		return nil, "not_a_number"
	end
	local step = WidgetScale.STEP_PERCENT
	local percent = math.floor(value / step + 0.5) * step
	if percent < WidgetScale.MIN_PERCENT then
		return nil, "too_small"
	elseif percent > WidgetScale.MAX_PERCENT then
		return nil, "too_large"
	end
	return percent
end

ns.WidgetScale = WidgetScale
