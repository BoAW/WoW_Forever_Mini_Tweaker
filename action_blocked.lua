-- Names the addon behind "Interface action failed because of an AddOn" in the chat. The game
-- only says that an addon was blocked; the event that causes the message carries the addon's
-- name and the blocked function. Each addon and function is written once per session, as
-- the same block can repeat many times in a fight. Each block is also kept in the error log
-- (error_capture.lua) when Collect errors is on; the chat line is written either way.
local _, ns = ...
local L = ns.L

local reported = {}

local blockedEvents = CreateFrame("Frame")
blockedEvents:RegisterEvent("ADDON_ACTION_BLOCKED")
blockedEvents:RegisterEvent("ADDON_ACTION_FORBIDDEN")
blockedEvents:RegisterEvent("MACRO_ACTION_BLOCKED")
blockedEvents:SetScript("OnEvent", function(_, event, addonName, functionName)
    if event == "MACRO_ACTION_BLOCKED" then
        functionName = addonName
        addonName = L.ActionBlocked.Macro
    end
    addonName = addonName or "unknown"
    functionName = functionName or "unknown"

    ns.RecordError({
        kind = "blocked",
        addon = addonName,
        message = L.ActionBlocked.InterfaceActionBlocked:format(addonName, functionName),
    })

    local key = addonName .. "\0" .. functionName
    if reported[key] then
        return
    end
    reported[key] = true
    print(L.ActionBlocked.MiniTweakerInterfaceActionBlocked:format(addonName, functionName))
end)
