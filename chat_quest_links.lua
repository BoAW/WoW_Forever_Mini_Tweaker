local _, ns = ...

-- Questie sends quest links as plain text: "[[40] Colonel Kurzen (202)]" (level, name, quest ID).
-- Without Questie that text cannot be clicked, so it is turned into a quest link the game can show itself.
local QUEST_TEXT = "%[%[([^%]]-)%] (.-) %((%d+)%)%]"

local CHAT_EVENTS = {
    "CHAT_MSG_CHANNEL",
    "CHAT_MSG_SAY",
    "CHAT_MSG_YELL",
    "CHAT_MSG_GUILD",
    "CHAT_MSG_OFFICER",
    "CHAT_MSG_PARTY",
    "CHAT_MSG_PARTY_LEADER",
    "CHAT_MSG_RAID",
    "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_RAID_WARNING",
    "CHAT_MSG_WHISPER",
    "CHAT_MSG_WHISPER_INFORM",
    "CHAT_MSG_BN_WHISPER",
    "CHAT_MSG_BN_WHISPER_INFORM",
}

local function ToLink(level, name, questID)
    local levelNumber = tonumber(level:match("%d+")) or 0
    local text = "[[" .. level .. "] " .. name .. " (" .. questID .. ")]"
    return "|cffffff00|Hquest:" .. questID .. ":" .. levelNumber .. "|h" .. text .. "|h|r"
end

local function Filter(_, _, message, ...)
    if type(message) ~= "string" or not message:find("[[", 1, true) then
        return false
    end
    local changed, count = message:gsub(QUEST_TEXT, ToLink)
    if count == 0 then
        return false
    end
    return false, changed, ...
end

local function IsQuestieLoaded()
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        return C_AddOns.IsAddOnLoaded("Questie")
    end
    return IsAddOnLoaded and IsAddOnLoaded("Questie")
end

function ns.SetupChatQuestLinks()
    -- Questie shows these links itself.
    if IsQuestieLoaded() then
        return
    end
    for _, event in ipairs(CHAT_EVENTS) do
        ChatFrame_AddMessageEventFilter(event, Filter)
    end
end
