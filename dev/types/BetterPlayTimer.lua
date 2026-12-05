---@meta
-- Type declarations for BetterPlayTimer's named frames, which scenarios reach as globals the
-- way any other addon could. LuaLS only; WoW never loads this file.

--- The widget (src/wow/Widget.lua).
---@type BetterPlayTimerWidgetFrame
BetterPlayTimerFrame = nil

--- What scenarios read from the category Options shows (Blizzard's SettingsCategoryMixin,
--- Blizzard_Settings_Shared/Blizzard_Category.lua), to check BetterPlayTimer's page is open.
---@class DevSettingsCategory
---@field GetName fun(self: DevSettingsCategory): string

--- The dialog that sets the time left (src/wow/TimeDialog.lua).
---@type BetterPlayTimerTimeDialogFrame
BetterPlayTimerTimeDialog = nil
