local _, ns = ...
local L = ns.L

-- Beside Back in the quest details of the world map's quest log: a button for the previous and
-- one for the next quest with "n of x" between them, and a button that opens a list of every
-- quest under its zone. The buttons go through the quests in the order of the quest log, also
-- under collapsed headers. Hidden quests are left out. The last quest leads on to the first, and
-- the first back to the last.

local enabled = false
local previousButton, nextButton, counterText, listButton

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

-- The text of a row in the quest list, for finding the row of a header.
local function GetRowText(row)
    local text = row.GetText and row:GetText()
    for _, key in ipairs({ "ButtonText", "Text", "Name" }) do
        if text and text ~= "" then
            break
        end
        local region = row[key]
        text = region and region.GetText and region:GetText()
    end
    return text
end

-- How far down the quest list shows each quest and each header, read from the list's own rows,
-- since the list does not show them in the quest log's internal order. Higher is further up.
local function GetRowTops()
    local questTops, textTops = {}, {}
    local scrollFrame = QuestScrollFrame or (QuestMapFrame.QuestsFrame and QuestMapFrame.QuestsFrame.ScrollFrame)
    local contents = scrollFrame and (scrollFrame.Contents or scrollFrame.ScrollChild)
    if not contents then
        return questTops, textTops
    end
    for _, row in ipairs({ contents:GetChildren() }) do
        local top = row:IsShown() and row:GetTop()
        if top then
            local questID = row.questID
            if questID and questID ~= 0 then
                questTops[questID] = math.max(questTops[questID] or top, top)
            else
                local text = GetRowText(row)
                if text and text ~= "" then
                    textTops[text] = math.max(textTops[text] or top, top)
                end
            end
        end
    end
    return questTops, textTops
end

-- Every quest of the quest log, grouped under its header (the zone or the category), in the order
-- the quest list shows them. Quests under a collapsed header are included too, in the log's
-- order, so no quest is skipped.
local function GetQuestGroups()
    local groups, group = {}, nil
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if info and info.isHeader then
            group = { title = info.title, quests = {}, order = #groups }
            table.insert(groups, group)
        elseif info and not info.isHidden and not info.isTask and not info.isBounty
                and info.questID and info.questID ~= 0 then
            if not group then
                group = { title = "", quests = {}, order = #groups }
                table.insert(groups, group)
            end
            table.insert(group.quests, { questID = info.questID, title = info.title, order = #group.quests })
        end
    end

    local questTops, textTops = GetRowTops()
    local previousKey = math.huge
    for _, g in ipairs(groups) do
        local key = textTops[g.title]
        for _, quest in ipairs(g.quests) do
            local top = questTops[quest.questID]
            if top then
                key = math.max(key or top, top)
            end
            quest.key = top
        end
        -- A group with no row found keeps its place right after the group before it in the log.
        g.key = key or (previousKey - 0.001)
        previousKey = g.key
        -- Quests with a row come first by row, then those without a row in log order,
        -- so the order stays total and table.sort never sees an invalid order function.
        table.sort(g.quests, function(a, b)
            if (a.key ~= nil) ~= (b.key ~= nil) then
                return a.key ~= nil
            end
            if a.key and a.key ~= b.key then
                return a.key > b.key
            end
            return a.order < b.order
        end)
    end
    table.sort(groups, function(a, b)
        if a.key ~= b.key then
            return a.key > b.key
        end
        return a.order < b.order
    end)

    local result = {}
    for _, g in ipairs(groups) do
        if #g.quests > 0 then
            table.insert(result, g)
        end
    end
    return result
end

local function GetQuestList()
    local list = {}
    for _, group in ipairs(GetQuestGroups()) do
        for _, quest in ipairs(group.quests) do
            table.insert(list, quest)
        end
    end
    return list
end

-- The quest one step from the shown quest; step is -1 for the previous, 1 for the next. After the
-- last quest comes the first, and before the first the last.
local function GetNeighbour(step)
    local questID = GetShownQuestID()
    local list = GetQuestList()
    if #list < 2 then
        return nil
    end
    for position, info in ipairs(list) do
        if info.questID == questID then
            return list[(position - 1 + step) % #list + 1]
        end
    end
    return nil
end

local function UpdateButtons()
    if not previousButton then
        return
    end
    previousButton:SetShown(enabled)
    counterText:SetShown(enabled)
    nextButton:SetShown(enabled)
    listButton:SetShown(enabled)
    if not enabled then
        return
    end
    previousButton:SetEnabled(GetNeighbour(-1) ~= nil)
    nextButton:SetEnabled(GetNeighbour(1) ~= nil)

    local questID = GetShownQuestID()
    local list = GetQuestList()
    local position
    for index, info in ipairs(list) do
        if info.questID == questID then
            position = index
            break
        end
    end
    counterText:SetText(position and string.format(L.QuestNav.NOfN, position, #list) or "")
    listButton:SetEnabled(#list > 0)
end

-- Whether a quest is tracked, and tracking it, by questID where the game has that, else by its
-- place in the quest log.
local function CanTrack()
    return (C_QuestLog.GetQuestWatchType and C_QuestLog.AddQuestWatch and C_QuestLog.RemoveQuestWatch)
        or (IsQuestWatched and AddQuestWatch and RemoveQuestWatch and C_QuestLog.GetLogIndexForQuestID)
end

local function IsTracked(questID)
    if C_QuestLog.GetQuestWatchType then
        return C_QuestLog.GetQuestWatchType(questID) ~= nil
    end
    local index = C_QuestLog.GetLogIndexForQuestID(questID)
    return index and IsQuestWatched(index) and true or false
end

local function SetTracked(questID, tracked)
    if C_QuestLog.AddQuestWatch then
        if tracked then
            C_QuestLog.AddQuestWatch(questID)
        else
            C_QuestLog.RemoveQuestWatch(questID)
        end
        return
    end
    local index = C_QuestLog.GetLogIndexForQuestID(questID)
    if not index then
        return
    end
    if tracked then
        AddQuestWatch(index)
    else
        RemoveQuestWatch(index)
    end
    if QuestWatch_Update then
        QuestWatch_Update()
    end
end

-- Room at the end of a quest's text for its Track box.
local TRACK_SPACE = " |TInterface\\Common\\spacer:18:18|t"

-- A Track box at the right of a quest's row in the list: ticked when the quest is tracked, and
-- clicked to track or untrack it without closing the list.
local trackBoxes = {}

-- Whether the mouse is over the Track box of a quest's row, so a click on the row there tracks the
-- quest instead of showing it.
local function IsOverTrackBox(questID)
    local box = trackBoxes[questID]
    return box and box:IsShown() and box:IsMouseOver()
end

local function AddTrackBox(description, questID)
    description:AddInitializer(function(frame)
        local box = frame:AttachTexture()
        trackBoxes[questID] = box
        box:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
        box:SetSize(18, 18)
        box:ClearAllPoints()
        box:SetPoint("RIGHT", frame, "RIGHT", 0, 0)
        box:Show()

        local check = frame:AttachTexture()
        check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        check:ClearAllPoints()
        check:SetAllPoints(box)
        check:SetShown(IsTracked(questID))

        local button = frame:AttachFrame("Button")
        button:ClearAllPoints()
        button:SetAllPoints(box)
        button:SetFrameLevel(frame:GetFrameLevel() + 5)
        button:EnableMouse(true)
        if button.SetMouseClickEnabled then
            button:SetMouseClickEnabled(true)
            button:SetMouseMotionEnabled(true)
        end
        button:Show()
        local function ShowTooltip(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(IsTracked(questID) and (UNTRACK_QUEST or L.QuestNav.UntrackQuest)
                or (TRACK_QUEST or L.QuestNav.TrackQuest), 1, 1, 1)
            GameTooltip:Show()
        end
        button:SetScript("OnClick", function(self)
            SetTracked(questID, not IsTracked(questID))
            check:SetShown(IsTracked(questID))
            ShowTooltip(self)
        end)
        button:SetScript("OnEnter", ShowTooltip)
        button:SetScript("OnLeave", GameTooltip_Hide)
    end)
end

-- The quest log overview as a menu under the button: each zone with its quests under it, the
-- shown quest marked and a Track box at each quest. Clicking a quest shows it.
local function OpenQuestList(owner)
    GameTooltip:Hide()
    local groups = GetQuestGroups()
    local canTrack = CanTrack()
    wipe(trackBoxes)
    local function Generate(_, root)
        if root.SetScrollMode then
            root:SetScrollMode(480)
        end
        local function IsShown(questID)
            return questID == GetShownQuestID()
        end
        local function Show(questID)
            if canTrack and IsOverTrackBox(questID) then
                SetTracked(questID, not IsTracked(questID))
                return MenuResponse and MenuResponse.Refresh
            end
            QuestMapFrame_ShowQuestDetails(questID)
            UpdateButtons()
        end
        for _, group in ipairs(groups) do
            if group.title and group.title ~= "" then
                root:CreateTitle(group.title)
            end
            for _, quest in ipairs(group.quests) do
                if canTrack then
                    local row = root:CreateRadio((quest.title or "") .. TRACK_SPACE, IsShown, Show, quest.questID)
                    AddTrackBox(row, quest.questID)
                else
                    root:CreateRadio(quest.title or "", IsShown, Show, quest.questID)
                end
            end
        end
    end

    -- Opened just under the button, as a dropdown; the game's context menu would open at the cursor.
    local manager = Menu and Menu.GetManager and Menu.GetManager()
    if manager and manager.OpenMenu and Menu.PopulateDescription and MenuUtil.CreateRootMenuDescription
            and MenuVariants and MenuVariants.GetDefaultContextMenuMixin and CreateAnchor then
        local description = MenuUtil.CreateRootMenuDescription(MenuVariants.GetDefaultContextMenuMixin())
        Menu.PopulateDescription(Generate, owner, description)
        manager:OpenMenu(owner, description, CreateAnchor("TOPLEFT", owner, "BOTTOMLEFT", 0, 0))
    else
        MenuUtil.CreateContextMenu(owner, Generate)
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
        print(L.Errors.QuestLogBackButtonNotFound)
        return
    end

    local height = backButton:GetHeight()
    previousButton = CreateNavButton(backFrame, "<", -1)
    previousButton:SetSize(32, height)
    previousButton:SetPoint("LEFT", backButton, "RIGHT", 6, 0)

    counterText = backFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    counterText:SetSize(56, height)
    counterText:SetJustifyH("CENTER")
    counterText:SetPoint("LEFT", previousButton, "RIGHT", 2, 0)

    nextButton = CreateNavButton(backFrame, ">", 1)
    nextButton:SetSize(32, height)
    nextButton:SetPoint("LEFT", counterText, "RIGHT", 2, 0)

    listButton = CreateFrame("Button", nil, backFrame)
    listButton:SetSize(height, height)
    listButton:SetPoint("LEFT", nextButton, "RIGHT", 2, 0)
    listButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    listButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down")
    listButton:SetDisabledTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Disabled")
    listButton:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    listButton:SetScript("OnClick", OpenQuestList)
    listButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.QuestNav.AllQuestsInYourQuest, 1, 1, 1)
        GameTooltip:Show()
    end)
    listButton:SetScript("OnLeave", GameTooltip_Hide)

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
