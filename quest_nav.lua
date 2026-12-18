local _, ns = ...

-- Two buttons beside Back in the quest details of the world map's quest log: the previous and
-- the next quest, in the order of the quest log. Headers and hidden quests are skipped.

local enabled = false
local previousButton, nextButton

local function GetDetailsFrame()
    return QuestMapFrame and QuestMapFrame.QuestsFrame and QuestMapFrame.QuestsFrame.DetailsFrame
end

local function GetShownQuestID()
    local details = GetDetailsFrame()
    local questID = details and details.questID
    if not questID or questID == 0 then
        questID = C_QuestLog.GetSelectedQuest and C_QuestLog.GetSelectedQuest()
    end
    return questID
end

-- The quests in the order the quest list shows them, read from the list's own rows from the top
-- down, since the list does not show them in the quest log's internal order. Quests under a
-- collapsed header have no row and are skipped.
local function GetShownQuestList()
    local scrollFrame = QuestScrollFrame or (QuestMapFrame.QuestsFrame and QuestMapFrame.QuestsFrame.ScrollFrame)
    local contents = scrollFrame and (scrollFrame.Contents or scrollFrame.ScrollChild)
    if not contents then
        return nil
    end
    local rows = {}
    for _, row in ipairs({ contents:GetChildren() }) do
        local questID = row.questID
        if questID and questID ~= 0 and row:IsShown() and row:GetTop() then
            table.insert(rows, row)
        end
    end
    table.sort(rows, function(a, b)
        return a:GetTop() > b:GetTop()
    end)
    local list, seen = {}, {}
    for _, row in ipairs(rows) do
        if not seen[row.questID] then
            seen[row.questID] = true
            local index = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(row.questID)
            local info = index and C_QuestLog.GetInfo(index)
            local title = info and info.title
                or (C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(row.questID))
            table.insert(list, { questID = row.questID, title = title })
        end
    end
    return #list > 0 and list or nil
end

-- The quests of the quest log as the list shows them, or else in the log's internal order.
local function GetQuestList()
    local shown = GetShownQuestList()
    if shown then
        return shown
    end
    local list = {}
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if info and not info.isHeader and not info.isHidden and not info.isTask and not info.isBounty
                and info.questID and info.questID ~= 0 then
            table.insert(list, info)
        end
    end
    return list
end

-- The quest one step from the shown quest; step is -1 for the previous, 1 for the next.
local function GetNeighbour(step)
    local questID = GetShownQuestID()
    local list = GetQuestList()
    for position, info in ipairs(list) do
        if info.questID == questID then
            return list[position + step]
        end
    end
    return nil
end

local function UpdateButtons()
    if not previousButton then
        return
    end
    previousButton:SetShown(enabled)
    nextButton:SetShown(enabled)
    if enabled then
        previousButton:SetEnabled(GetNeighbour(-1) ~= nil)
        nextButton:SetEnabled(GetNeighbour(1) ~= nil)
    end
end

local function ShowNeighbour(step)
    local info = GetNeighbour(step)
    if info then
        QuestMapFrame_ShowQuestDetails(info.questID)
        UpdateButtons()
    end
end

local function CreateNavButton(parent, text, step)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetText(text)
    button:SetScript("OnClick", function()
        ShowNeighbour(step)
    end)
    -- Disabled buttons get no mouse events by default; the tooltip is only for enabled ones.
    button:SetScript("OnEnter", function(self)
        local info = GetNeighbour(step)
        if info then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(info.title or "", 1, 1, 1)
            GameTooltip:Show()
        end
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    return button
end

local function SetupButtons()
    local details = GetDetailsFrame()
    local backFrame = details and details.BackFrame
    local backButton = backFrame and backFrame.BackButton
    if not (backButton and QuestMapFrame_ShowQuestDetails and C_QuestLog and C_QuestLog.GetInfo) then
        print("Mini Tweaker: the quest log's Back button was not found.")
        return
    end

    local height = backButton:GetHeight()
    previousButton = CreateNavButton(backFrame, "<", -1)
    previousButton:SetSize(32, height)
    previousButton:SetPoint("LEFT", backButton, "RIGHT", 6, 0)

    nextButton = CreateNavButton(backFrame, ">", 1)
    nextButton:SetSize(32, height)
    nextButton:SetPoint("LEFT", previousButton, "RIGHT", 2, 0)

    hooksecurefunc("QuestMapFrame_ShowQuestDetails", UpdateButtons)
    details:HookScript("OnShow", UpdateButtons)

    local events = CreateFrame("Frame")
    events:RegisterEvent("QUEST_LOG_UPDATE")
    events:SetScript("OnEvent", function()
        if details:IsVisible() then
            UpdateButtons()
        end
    end)

    UpdateButtons()
end

function ns.SetupQuestNav()
    -- The world map is loaded on demand in some game versions.
    if WorldMapFrame then
        SetupButtons()
    else
        EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", SetupButtons)
    end
end

function ns.SetQuestNavButtons(value)
    enabled = value
    UpdateButtons()
end
