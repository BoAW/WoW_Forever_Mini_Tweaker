-- Names the addon behind "Interface action failed because of an AddOn" in the chat. The game
-- only says that an addon was blocked; the event that causes the message carries the addon's
-- name and the blocked function. Each addon and function is written once per session, as
-- the same block can repeat many times in a fight.
local _, ns = ...
local L = ns.L

local reported = {}

local blockedEvents = CreateFrame("Frame")
blockedEvents:RegisterEvent("ADDON_ACTION_BLOCKED")
blockedEvents:RegisterEvent("MACRO_ACTION_BLOCKED")
blockedEvents:SetScript("OnEvent", function(_, event, addonName, functionName)
    if event == "MACRO_ACTION_BLOCKED" then
        functionName = addonName
        addonName = L["a macro"]
    end
    addonName = addonName or "unknown"
    functionName = functionName or "unknown"

    local key = addonName .. "\0" .. functionName
    if reported[key] then
        return
    end
    reported[key] = true
    print(L["Mini Tweaker: interface action blocked - %s tried %s."]:format(addonName, functionName))
end)
