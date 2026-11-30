---@meta
-- Type declarations for globals the dev harness reads. LuaLS only; WoW never loads this file.

--- The harness's SavedVariables table (see BetterPlayTimer_Dev.toc). WoW sets it before
--- ADDON_LOADED and writes it to disk on /reload and logout.
---@type BetterPlayTimerDevSaved?
BetterPlayTimerDevDB = nil

---@class BugGrabberError
---@field message string
---@field session integer

--- The !BugGrabber addon, when it is installed. It replaces `seterrorhandler` with a no-op
--- and keeps every Lua error, tagged with the UI-load session it happened in.
---@class BugGrabberApi
local BugGrabberApi = {}

---@return BugGrabberError[]
function BugGrabberApi:GetDB() end

---@return integer
function BugGrabberApi:GetSessionId() end

---@type BugGrabberApi?
BugGrabber = nil
