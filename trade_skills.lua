local _, ns = ...

-- The profession window (ProfessionsFrame) rebuilds its recipe list on every update and only
-- remembers collapsed headers when it is closed, so headers collapsed while it is open open again.
-- The headers the player collapses are remembered per profession in
-- MiniTweakerDB.collapsedProfessionCategories[professionID][categoryID] and collapsed again each
-- time the list is rebuilt.

local keepCollapsed = false
local page

local function GetSaved()
    local info = page and page.professionInfo
    local professionID = info and info.professionID
    if not professionID then
        return nil
    end
    MiniTweakerDB.collapsedProfessionCategories = MiniTweakerDB.collapsedProfessionCategories or {}
    local saved = MiniTweakerDB.collapsedProfessionCategories[professionID]
    if not saved then
        saved = {}
        MiniTweakerDB.collapsedProfessionCategories[professionID] = saved
    end
    return saved
end

local function IsInRecipeList(button)
    local list = page.RecipeList
    local parent = button:GetParent()
    while parent do
        if parent == list then
            return true
        end
        parent = parent:GetParent()
    end
    return false
end

-- Runs just before the game toggles the header, so the new state is the opposite of the current one.
local function OnHeaderClick(button)
    if not keepCollapsed or not page or not button.GetElementData or not IsInRecipeList(button) then
        return
    end
    local node = button:GetElementData()
    local data = node and node.GetData and node:GetData()
    local category = data and data.categoryInfo
    local saved = category and GetSaved()
    if saved then
        saved[category.categoryID] = not node:IsCollapsed() or nil
    end
end

local function CollapseRemembered()
    if not keepCollapsed or page.RecipeList.SearchBox:HasText() then
        return
    end
    local saved = GetSaved()
    local dataProvider = page.RecipeList.ScrollBox:GetDataProvider()
    if not saved or not dataProvider then
        return
    end
    -- Every header follows the player's last click: the game also collapses the headers that were
    -- collapsed when the window was last closed, so opened headers must be opened again too.
    local changed = false
    for _, node in dataProvider:EnumerateEntireRange() do
        local category = node:GetData().categoryInfo
        if category then
            local collapsed = saved[category.categoryID] == true
            if node:IsCollapsed() ~= collapsed then
                -- Without invalidation each time; the list is redrawn once below.
                node:SetCollapsed(collapsed, false, true)
                changed = true
            end
        end
    end
    if changed then
        -- Invalidate rebuilds the rows but keeps the buttons already shown, so they kept the old
        -- +/- icon. Setting the data provider again afterwards draws every button from its node's state.
        dataProvider:Invalidate()
        local scrollBox = page.RecipeList.ScrollBox
        local retain = ScrollBoxConstants and ScrollBoxConstants.RetainScrollPosition
        scrollBox:SetDataProvider(dataProvider, retain)
    end
end

local function Setup()
    page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    if not (page and page.Init and page.RecipeList and page.RecipeList.ScrollBox and ListHeaderMixin) then
        print("Mini Tweaker: the profession window was not found, Keep headers collapsed does not work.")
        page = nil
        return
    end
    -- Hooked after the call, so the game's own code is not replaced.
    hooksecurefunc(ListHeaderMixin, "OnClick", OnHeaderClick)
    hooksecurefunc(page, "Init", CollapseRemembered)
end

function ns.SetupTradeSkills()
    if ProfessionsFrame then
        Setup()
        return
    end
    local loader = CreateFrame("Frame")
    loader:RegisterEvent("ADDON_LOADED")
    loader:SetScript("OnEvent", function(self, _, name)
        if name == "Blizzard_Professions" or ProfessionsFrame then
            self:UnregisterEvent("ADDON_LOADED")
            Setup()
        end
    end)
end

function ns.SetKeepTradeSkillHeadersCollapsed(value)
    keepCollapsed = value
end
