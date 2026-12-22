local _, ns = ...
local L = ns.L

-- A line in the tooltip of quest items: the quest in the quest log the item belongs to,
-- or else the quest from the addon's own list and whether it is done, or "Used for: Unknown";
-- below it the vendor that takes the item as payment and what drops it, when the list knows.
local QUEST_ITEM_CLASS = Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12
local QUEST_BIND_TYPE = 4

local showQuestForQuestItems = false

-- Quest found per item name; emptied whenever the quest log changes.
local questByItemName = {}

local function IsQuestItem(itemID)
    -- A crafting reagent (the game's "Crafting Reagent" line) is never a quest item here.
    local bindType, _, _, isCraftingReagent = select(14, C_Item.GetItemInfo(itemID))
    if isCraftingReagent then
        return false
    end
    local classID = select(6, C_Item.GetItemInfoInstant(itemID))
    return classID == QUEST_ITEM_CLASS or bindType == QUEST_BIND_TYPE
end

local function Contains(text, name)
    return text and text:lower():find(name, 1, true) ~= nil
end

-- The description and objectives text of a quest. The game only gives it for the selected
-- quest, so the selection is changed for a moment and put back.
local function GetQuestText(questID)
    if not (C_QuestLog.GetSelectedQuest and C_QuestLog.SetSelectedQuest and GetQuestLogQuestText) then
        return nil
    end
    local selected = C_QuestLog.GetSelectedQuest()
    C_QuestLog.SetSelectedQuest(questID)
    local description, objectives = GetQuestLogQuestText()
    C_QuestLog.SetSelectedQuest(selected or 0)
    return (description or "") .. "\n" .. (objectives or "")
end

-- Whether the quest lists the item among the items it gives (a ring to deliver, for example,
-- whose quest text only says "the ring").
local function QuestGivesItem(questID, itemID, itemName)
    if not (GetNumQuestLogRewards and GetQuestLogRewardInfo) then
        return false
    end
    -- Some clients only give the rewards of the selected quest, so it is selected for a moment.
    local selected = C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
    if C_QuestLog.SetSelectedQuest then
        C_QuestLog.SetSelectedQuest(questID)
    end
    local found = false
    for index = 1, GetNumQuestLogRewards(questID) or 0 do
        -- By name too: the quest item and the reward can be two items with the same name
        -- (Thomas's Ring for Belle's Ring).
        local rewardName, _, _, _, _, rewardID = GetQuestLogRewardInfo(index, questID)
        if rewardID == itemID or (rewardName and rewardName:lower() == itemName) then
            found = true
            break
        end
    end
    if C_QuestLog.SetSelectedQuest then
        C_QuestLog.SetSelectedQuest(selected or 0)
    end
    return found
end

-- The quest in the log (its info, with title and questID) that gives the item, or else whose
-- objectives name it, or else whose text does.
local function FindQuest(itemID, itemName)
    local name = itemName:lower()
    local quests = {}
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if info and not info.isHeader and info.questID then
            table.insert(quests, info)
        end
    end

    for _, info in ipairs(quests) do
        if QuestGivesItem(info.questID, itemID, name) then
            return info
        end
    end
    for _, info in ipairs(quests) do
        for _, objective in ipairs(C_QuestLog.GetQuestObjectives(info.questID) or {}) do
            if Contains(objective.text, name) then
                return info
            end
        end
    end
    for _, info in ipairs(quests) do
        if Contains(GetQuestText(info.questID), name) then
            return info
        end
    end
    return false
end

local function IsQuestCompleted(questID)
    if C_QuestLog.IsQuestFlaggedCompleted then
        return C_QuestLog.IsQuestFlaggedCompleted(questID)
    end
    return IsQuestFlaggedCompleted and IsQuestFlaggedCompleted(questID)
end

-- For an item no quest in the log names: the quest from the addon's own list (data\quest_items.lua),
-- or else the quest logged when the item came into the bags, and whether it is done, or "Unknown".
local function KnownQuestText(itemID)
    local known = ns.QUEST_ITEMS and ns.QUEST_ITEMS[itemID]
        or (MiniTweakerDB.questItemLog and MiniTweakerDB.questItemLog[itemID])
    if not known then
        return L.QuestItems.Unknown
    end
    if known.usedFor then
        return known.usedFor
    end
    local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(known.quest)
    if not title or title == "" then
        title = known.name
    end
    if known.leftOver then
        return L.QuestItems.NothingLeftOverFromN:format(title)
    end
    if known.madeInto then
        return known.madeInto .. " (" .. title .. ")"
    end
    if IsQuestCompleted(known.quest) then
        return L.QuestItems.NCompleted:format(title)
    end
    return L.QuestItems.NNotInQuestLog:format(title)
end

-- True when the tooltip has the game's "This Item Begins a Quest" line.
local function BeginsQuest(tooltip)
    if not ITEM_STARTS_QUEST then
        return false
    end
    local name = tooltip:GetName()
    for i = 1, tooltip:NumLines() do
        local line = _G[name .. "TextLeft" .. i]
        if line and line:GetText() == ITEM_STARTS_QUEST then
            return true
        end
    end
    return false
end

-- True when the item has a "Use:" effect of its own (a reputation token, for example).
local function HasUseEffect(itemID)
    local getItemSpell = C_Item.GetItemSpell or GetItemSpell
    return getItemSpell ~= nil and getItemSpell(itemID) ~= nil
end

local function OnItemTooltip(tooltip, data)
    if not showQuestForQuestItems or tooltip ~= GameTooltip or not (data and data.id) then
        return
    end
    if not IsQuestItem(data.id) then
        return
    end
    local itemName = C_Item.GetItemInfo(data.id)
    if not itemName then
        return
    end

    if questByItemName[itemName] == nil then
        questByItemName[itemName] = FindQuest(data.id, itemName)
    end
    local quest = questByItemName[itemName]
    if quest then
        tooltip:AddLine(L.QuestItems.UsedForN:format(quest.title), NORMAL_FONT_COLOR:GetRGB())
    else
        local text = KnownQuestText(data.id)
        -- An item that begins a quest is used for that quest, and an item with a "Use:" effect
        -- is used by itself, so "Unknown" says nothing there.
        if text ~= L.QuestItems.Unknown or not (BeginsQuest(tooltip) or HasUseEffect(data.id)) then
            tooltip:AddLine(L.QuestItems.UsedForN:format(text), NORMAL_FONT_COLOR:GetRGB())
        end
    end
    local known = ns.QUEST_ITEMS and ns.QUEST_ITEMS[data.id]
    if known and known.currencyAt then
        tooltip:AddLine(L.QuestItems.CurrencyAtN:format(known.currencyAt), NORMAL_FONT_COLOR:GetRGB())
    end
    if known and known.droppedBy then
        tooltip:AddLine(L.QuestItems.DroppedByN:format(known.droppedBy), NORMAL_FONT_COLOR:GetRGB())
    end
end

-- The quest log for quest items: when a quest item comes into the bags, the quest it is for is
-- saved in MiniTweakerDB.questItemLog by item ID (for every character), so the tooltip knows it
-- after the quest has left the log. The quest is found as for the tooltip; when none is found,
-- an item that comes right after a quest was accepted is for that quest. Items already in the
-- bags at login are not logged.
local ACCEPTED_QUEST_SECONDS = 5

local itemsInBags
local lastAccepted

local function GetItemsInBags()
    local items = {}
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            if itemID then
                items[itemID] = true
            end
        end
    end
    return items
end

local function LogQuestItem(itemID)
    if not IsQuestItem(itemID) then
        return
    end
    local itemName = C_Item.GetItemInfo(itemID)
    local quest = itemName and FindQuest(itemID, itemName)
    if not quest and lastAccepted and GetTime() - lastAccepted.time <= ACCEPTED_QUEST_SECONDS then
        quest = { questID = lastAccepted.questID, title = C_QuestLog.GetTitleForQuestID(lastAccepted.questID) }
    end
    if quest and quest.questID and quest.title and quest.title ~= "" then
        MiniTweakerDB.questItemLog = MiniTweakerDB.questItemLog or {}
        MiniTweakerDB.questItemLog[itemID] = { quest = quest.questID, name = quest.title }
    end
end

-- The items that are new in the bags since the last look; each is logged once the game knows it.
local function OnBagsChanged()
    if not itemsInBags then
        return
    end
    local items = GetItemsInBags()
    if showQuestForQuestItems then
        for itemID in pairs(items) do
            if not itemsInBags[itemID] then
                local item = Item and Item:CreateFromItemID(itemID)
                if item then
                    item:ContinueOnItemLoad(function()
                        LogQuestItem(itemID)
                    end)
                else
                    LogQuestItem(itemID)
                end
            end
        end
    end
    itemsInBags = items
end

function ns.SetupQuestItems()
    if not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and C_QuestLog
            and C_QuestLog.GetQuestObjectives) then
        print(L.Errors.QuestItemTooltipNotFound)
        return
    end

    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItemTooltip)

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("QUEST_LOG_UPDATE")
    frame:RegisterEvent("QUEST_ACCEPTED")
    frame:RegisterEvent("BAG_UPDATE_DELAYED")
    frame:SetScript("OnEvent", function(_, event, ...)
        if event == "QUEST_LOG_UPDATE" then
            questByItemName = {}
        elseif event == "QUEST_ACCEPTED" then
            -- Retail-style clients give the quest ID first, older ones the log index first.
            local first, second = ...
            local questID = second or first
            if questID then
                lastAccepted = { questID = questID, time = GetTime() }
            end
        else
            OnBagsChanged()
        end
    end)
    -- What is in the bags at login is not logged; the bags are looked at a moment after login,
    -- when the game has filled them.
    C_Timer.After(5, function()
        itemsInBags = GetItemsInBags()
    end)
end

function ns.SetShowQuestForQuestItems(value)
    showQuestForQuestItems = value
end
