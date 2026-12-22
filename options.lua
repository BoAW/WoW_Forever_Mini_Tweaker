local addonName, ns = ...
local L = ns.L

-- Shown at the top of the Mini Tweaker page itself.
local DESCRIPTION = L.Options.MiniTweakerMakesSmallChanges

-- A changelog date, { day, month, year }, as "18 December 2026" in the game's language.
local function FormatDate(date)
    return date[1] .. " " .. L.Options.MonthNames[date[2]] .. " " .. date[3]
end

-- Shown at the bottom of the Mini Tweaker page, newest version first.
-- Each line must fit on one line of the page.
local CHANGELOG = {
    {
        version = "0.7.0",
        date = { 22, 12, 2026 },
        changes = L.Changelog.V0_7_0,
    },
    {
        version = "0.6.0",
        date = { 18, 12, 2026 },
        changes = L.Changelog.V0_6_0,
    },
    {
        version = "0.5.0",
        date = { 7, 12, 2026 },
        changes = L.Changelog.V0_5_0,
    },
    {
        version = "0.4.0",
        date = { 14, 11, 2026 },
        changes = L.Changelog.V0_4_0,
    },
    {
        version = "0.3.1",
        date = { 13, 11, 2026 },
        changes = L.Changelog.V0_3_1,
    },
    {
        version = "0.3.0",
        date = { 12, 11, 2026 },
        changes = L.Changelog.V0_3_0,
    },
    {
        version = "0.2.0",
        date = { 11, 11, 2026 },
        changes = L.Changelog.V0_2_0,
    },
    {
        version = "0.1.0",
        date = { 10, 11, 2026 },
        changes = L.Changelog.V0_1_0,
    },
}

-- Every option of the addon. The functions they call live in the file for their area.
-- An option without an area is shown on the Mini Tweaker page itself, under its heading.
local OPTIONS = {
    {
        key = "showMinimapButton",
        heading = "Minimap",
        label = L.Options.ShowMinimapButton,
        tooltip = L.Options.ShowMinimapButtonTooltip,
        default = true,
        apply = ns.SetMinimapButtonShown,
    },
    {
        key = "captureErrors",
        heading = "Errors",
        label = L.Options.CollectErrors,
        tooltip = L.Options.CollectErrorsTooltip,
        default = true,
    },
    {
        key = "hideMicroMenuArt",
        area = "MicroMenu",
        label = L.Options.HideMicroMenuBackground,
        tooltip = L.Options.HideMicroMenuBackgroundTooltip,
        default = true,
        apply = function(value)
            ns.SetArtHidden(MicroMenu, "MicroMenu", "BackgroundArt", value)
            ns.SetArtHidden(MicroMenu, "MicroMenu", "BorderArt", value)
        end,
    },
    {
        key = "hideBagBarArt",
        area = "BagBar",
        label = L.Options.HideBagBarBackground,
        tooltip = L.Options.HideBagBarBackgroundTooltip,
        default = true,
        apply = function(value)
            ns.SetArtHidden(BagsBar, "BagsBar", "BorderArt", value)
            -- The UpdateDividers hook in bag_bar.lua reads this option and hides the lines.
            BagsBar:UpdateDividers()
        end,
    },
    {
        key = "roundBagSlots",
        area = "BagBar",
        label = L.Options.RoundBagSlots,
        tooltip = L.Options.RoundBagSlotsTooltip,
        default = true,
        apply = ns.SetBagSlotsRound,
    },
    {
        key = "hideMenuNotification",
        area = "MicroMenu",
        label = L.Options.HideMarkerOnButton,
        tooltip = L.Options.HideMarkerOnButtonTooltip,
        default = true,
        createPreview = ns.CreateMenuMarkerPreview,
        apply = ns.SetMenuNotificationHidden,
    },
    {
        key = "hideShopNotification",
        area = "MicroMenu",
        label = L.Options.HideMarkerOnShopButton,
        tooltip = L.Options.HideMarkerOnShopButtonTooltip,
        default = true,
        createPreview = ns.CreateShopMarkerPreview,
        apply = ns.SetShopNotificationHidden,
    },
    {
        key = "hideChatChannelButton",
        area = "Chat",
        label = L.Options.HideChatChannelButton,
        tooltip = L.Options.HideChatChannelButtonTooltip,
        default = true,
        createPreview = ns.CreateChatChannelPreview,
        apply = ns.SetChatChannelButtonHidden,
    },
    {
        key = "hideSocialButton",
        area = "Chat",
        label = L.Options.HideSocialButton,
        tooltip = L.Options.HideSocialButtonTooltip,
        default = true,
        createPreview = ns.CreateSocialButtonPreview,
        apply = ns.SetSocialButtonHidden,
    },
    {
        -- Reads and writes the game's own CVar, so the addon keeps no copy of its own and
        -- the checkbox shows what is actually set, also after /console changes.
        key = "threatShowNumeric",
        area = "TargetFrame",
        cvar = true,
        label = L.Options.ShowThreatPercentage,
        tooltip = L.Options.ShowThreatPercentageTooltip,
    },
    {
        key = "sellJunkWithoutConfirmation",
        area = "Merchant",
        label = L.Options.SellJunkWithoutAsking,
        tooltip = L.Options.SellJunkWithoutAskingTooltip,
        default = true,
        apply = ns.SetSellJunkWithoutConfirmation,
    },
    {
        key = "keepTradeSkillHeadersCollapsed",
        area = "Professions",
        label = L.Options.KeepHeadersCollapsed,
        tooltip = L.Options.KeepHeadersCollapsedTooltip,
        default = true,
        apply = ns.SetKeepTradeSkillHeadersCollapsed,
    },
    {
        key = "showQuestForQuestItems",
        area = "Bags",
        label = L.Options.ShowQuestForQuestItems,
        tooltip = L.Options.ShowQuestForQuestItemsTooltip,
        default = true,
        apply = ns.SetShowQuestForQuestItems,
    },
    {
        key = "questNavButtons",
        area = "QuestLog",
        label = L.Options.PreviousAndNextQuestButtons,
        tooltip = L.Options.PreviousAndNextQuestButtonsTooltip,
        default = true,
        apply = ns.SetQuestNavButtons,
    },
    {
        key = "openBankDirectly",
        area = "NpcDialogue",
        label = L.Options.OpenBankDirectly,
        tooltip = L.Options.OpenBankDirectlyTooltip,
        showTooltipBelow = true,
        default = false,
        apply = ns.SetOpenBankDirectly,
    },
    {
        key = "chooseOnlyOption",
        area = "NpcDialogue",
        label = L.Options.ChooseOnlyOption,
        tooltip = L.Options.ChooseOnlyOptionTooltip,
        showTooltipBelow = true,
        default = false,
        apply = ns.SetChooseOnlyOption,
    },
    {
        key = "questMobMarkers",
        area = "Nameplates",
        label = L.Options.MarkQuestMobs,
        tooltip = L.Options.MarkQuestMobsTooltip,
        default = true,
        apply = ns.SetQuestMobMarkers,
    },
    {
        key = "zoneLevelsOnMap",
        area = "WorldMap",
        maps = "continent",
        label = L.Options.ShowZoneLevels,
        tooltip = L.Options.ShowZoneLevelsTooltip,
        default = true,
        apply = function()
            ns.UpdateZoneLevels()
        end,
    },
    {
        key = "dungeonEntrancesOnMap",
        area = "WorldMap",
        maps = "zone",
        label = L.Options.ShowDungeonEntrances,
        tooltip = L.Options.ShowDungeonEntrancesTooltip,
        default = true,
        apply = function()
            ns.UpdateDungeonEntrances()
        end,
    },
    {
        key = "transportsOnMap",
        area = "WorldMap",
        maps = "zone",
        label = L.Options.ShowBoatsAndZeppelins,
        tooltip = L.Options.ShowBoatsAndZeppelinsTooltip,
        default = true,
        apply = function()
            ns.UpdateTransports()
        end,
    },
    {
        key = "transportDetailsOnMap",
        area = "WorldMap",
        maps = "zone",
        label = L.Options.ShowBoatAndZeppelinTimes,
        tooltip = L.Options.ShowBoatAndZeppelinTimesTooltip,
        default = true,
    },
    {
        key = "transportRoutesOnMap",
        area = "WorldMap",
        maps = "worldAndContinent",
        label = L.Options.ShowRoutesAsLines,
        tooltip = L.Options.ShowRoutesAsLinesTooltip,
        default = true,
        apply = function()
            ns.UpdateTransports()
            ForeverMapToggles.Update()
        end,
    },
    {
        key = "allianceOnMap",
        area = "WorldMap",
        maps = "faction",
        label = L.Options.ShowAlliance,
        tooltip = L.Options.ShowAllianceTooltip,
        default = true,
        apply = function()
            ns.UpdateTransports()
        end,
    },
    {
        key = "hordeOnMap",
        area = "WorldMap",
        maps = "faction",
        label = L.Options.ShowHorde,
        tooltip = L.Options.ShowHordeTooltip,
        default = true,
        apply = function()
            ns.UpdateTransports()
        end,
    },
    {
        key = "bothFactionsOnMap",
        area = "WorldMap",
        maps = "faction",
        label = L.Options.ShowBoth,
        tooltip = L.Options.ShowBothTooltip,
        default = true,
        apply = function()
            ns.UpdateTransports()
        end,
    },
    {
        key = "vendorsOtherFaction",
        area = "WorldMap",
        -- Named after the other faction, as Show Horde vendors for an Alliance player; the
        -- faction is known when the settings are made at login.
        getLabel = function()
            local otherName = UnitFactionGroup("player") == "Horde" and FACTION_ALLIANCE or FACTION_HORDE
            return L.Common.ShowNVendors:format(otherName)
        end,
        tooltip = L.Options.AlsoListsVendorsThatOnly,
        default = false,
        apply = function()
            ns.UpdateVendorList()
        end,
    },
    {
        key = "vendorsOnMinimap",
        area = "WorldMap",
        label = L.Options.ShowSelectedVendorsOnMinimap,
        tooltip = L.Options.ShowSelectedVendorsOnMinimapTooltip,
        default = false,
        apply = function()
            ns.UpdateVendorList()
            ns.UpdateVendorMinimap()
        end,
    },
    {
        key = "vendorTextSize",
        area = "WorldMap",
        label = L.Options.VendorListTextSize,
        tooltip = L.Options.VendorListTextSizeTooltip,
        default = "standard",
        choices = ns.TEXT_SIZES,
        apply = function()
            ns.ApplyVendorTextSize()
        end,
    },
    {
        -- A button, not a checkbox: it keeps no value of its own.
        button = true,
        area = "WorldMap",
        label = L.Options.ResetMapButtonPosition,
        buttonText = L.Options.Reset,
        tooltip = L.Options.ResetMapButtonPositionTooltip,
        onClick = function()
            ns.ResetWorldMapButtonPosition()
        end,
    },
    {
        key = "moveWorldRefreshBar",
        area = "WorldRefresh",
        label = L.Options.MoveWorldRefreshBar,
        tooltip = L.Options.MoveWorldRefreshBarTooltip,
        default = true,
        apply = ns.SetWorldRefreshMovable,
    },
    {
        -- A button, not a checkbox: it keeps no value of its own.
        button = true,
        area = "WorldRefresh",
        label = L.Options.ResetPosition,
        buttonText = L.Options.Reset,
        tooltip = L.Options.ResetPositionTooltip,
        onClick = function()
            ns.ResetWorldRefreshPosition()
        end,
    },
    {
        key = "hideDayCycle",
        area = "Minimap",
        label = L.Options.HideDayAndNightIcon,
        tooltip = L.Options.HideDayAndNightIconTooltip,
        default = false,
        apply = ns.SetDayCycleHidden,
    },
    {
        key = "moveDayCycle",
        area = "Minimap",
        label = L.Options.MoveDayAndNightIcon,
        tooltip = L.Options.MoveDayAndNightIconTooltip,
        default = true,
        apply = ns.SetDayCycleMovable,
    },
    {
        key = "dayCycleMoveMode",
        area = "Minimap",
        label = L.Options.DayAndNightIconPosition,
        tooltip = L.Options.DayAndNightIconPositionTooltip,
        default = "edge",
        choices = {
            { value = "edge", label = L.Options.FollowMinimap },
            { value = "free", label = L.Options.Free },
        },
        apply = ns.SetDayCycleMoveMode,
    },
    {
        button = true,
        area = "Minimap",
        label = L.Options.ResetPosition,
        buttonText = L.Options.Reset,
        tooltip = L.Options.ResetPositionTooltip2,
        onClick = function()
            ns.ResetDayCyclePosition()
        end,
    },
}

-- The checkboxes on the World map page, for the menu of the button on the world map.
function ns.GetWorldMapOptions()
    local list = {}
    for _, option in ipairs(OPTIONS) do
        if option.area == "WorldMap" and option.key and not option.button then
            table.insert(list, option)
        end
    end
    return list
end

-- Changes an option through its setting, so the settings page and the option's apply follow.
function ns.SetOption(key, value)
    local setting = Settings.GetSetting and Settings.GetSetting("MiniTweaker_" .. key)
    if setting then
        setting:SetValue(value)
    else
        MiniTweakerDB[key] = value
    end
end

-- Each area is its own page under Mini Tweaker in the settings list, in alphabetical order.
local function GetAreas()
    local areas, seen = {}, {}
    for _, option in ipairs(OPTIONS) do
        if option.area and not seen[option.area] then
            seen[option.area] = true
            table.insert(areas, option.area)
        end
    end
    table.sort(areas, function(a, b)
        return L.Areas[a] < L.Areas[b]
    end)
    return areas
end

-- The settings list reuses its row frames, so the preview follows the option's own
-- row while it is on screen and is taken off again before the row is reused.
local function AttachPreview(initializer, createPreview)
    local preview

    hooksecurefunc(initializer, "InitFrame", function(_, row)
        preview = preview or createPreview()
        preview:SetParent(row)
        preview:ClearAllPoints()
        preview:SetPoint("LEFT", row.Checkbox, "RIGHT", 12, 0)
    end)

    hooksecurefunc(initializer, "Resetter", function()
        if preview then
            preview:SetParent(ns.hiddenParent)
        end
    end)
end

-- The height of each text template in templates.xml, and the room kept under its text.
local TEXT_TEMPLATES = {
    MiniTweakerSettingsTextTemplate = { height = 64, gap = 20 },
    MiniTweakerSettingsLineTemplate = { height = 20, gap = 8 },
    MiniTweakerSettingsDescriptionTemplate = { height = 44, gap = 16 },
}

-- Measures how high a text is when it wraps in the settings list. Never anchored, so never drawn.
local measureText = UIParent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")

local function TextHeight(text)
    local list = SettingsPanel and SettingsPanel.GetSettingsList and SettingsPanel:GetSettingsList()
    local width = list and list.ScrollBox and list.ScrollBox:GetWidth() or 0
    if width <= 0 then
        width = 600
    end
    -- The text has 37 to its left and 20 to its right (templates.xml).
    measureText:SetWidth(width - 57)
    measureText:SetText(text)
    return math.ceil(measureText:GetStringHeight())
end

-- A row of text, built on a template in templates.xml (wrapping text unless another is given).
-- The row grows when the text needs more lines than the template has room for, so no text is cut off.
local function CreateTextInitializer(text, template)
    template = template or "MiniTweakerSettingsTextTemplate"
    local size = TEXT_TEMPLATES[template]
    local initializer = Settings.CreateElementInitializer(template, {})
    hooksecurefunc(initializer, "InitFrame", function(_, frame)
        frame.Text:SetText(text)
    end)
    initializer.GetExtent = function()
        return math.max(size.height, 4 + TextHeight(text) + size.gap)
    end
    return initializer
end

local function AddOption(category, layout, option)
    if option.button then
        layout:AddInitializer(CreateSettingsButtonInitializer(option.label, option.buttonText,
            option.onClick, option.tooltip, true))
    elseif option.cvar then
        -- A proxy setting, not RegisterCVarSetting: that one builds the setting in
        -- the addon's own code, and Blizzard reads every setting when an action
        -- button is clicked, so the tainted setting blocked the click.
        local cvar = option.key
        local defaultValue = GetCVarDefault(cvar) == "1"
        local setting = Settings.RegisterProxySetting(category, "MiniTweaker_" .. cvar,
            Settings.VarType.Boolean, option.label, defaultValue,
            function() return GetCVarBool(cvar) end,
            function(value) SetCVar(cvar, value and "1" or "0") end)
        Settings.CreateCheckbox(category, setting, option.tooltip)
    else
        local setting = Settings.RegisterAddOnSetting(category, "MiniTweaker_" .. option.key, option.key,
            MiniTweakerDB, type(option.default), option.getLabel and option.getLabel() or option.label, option.default)
        if option.choices then
            -- Older clients name it CreateDropDown.
            local createDropdown = Settings.CreateDropdown or Settings.CreateDropDown
            createDropdown(category, setting, function()
                local container = Settings.CreateControlTextContainer()
                for _, choice in ipairs(option.choices) do
                    container:Add(choice.value, choice.label)
                end
                return container:GetData()
            end, option.tooltip)
        else
            local initializer = Settings.CreateCheckbox(category, setting, option.tooltip)
            if option.createPreview then
                AttachPreview(initializer, option.createPreview)
            end
        end
        -- Options read only when needed (such as a tooltip) have no apply.
        setting:SetValueChangedCallback(function(_, value)
            if option.apply then
                option.apply(value)
            end
        end)
    end

    -- The tooltip is also shown as text under the option, for options that need explaining.
    if option.showTooltipBelow then
        layout:AddInitializer(CreateTextInitializer(option.tooltip, "MiniTweakerSettingsDescriptionTemplate"))
    end
end

-- The About section: the icon, with the version and author from the .toc file beside it.
local function CreateAboutInitializer()
    local lines = {}
    for _, field in ipairs({ "Version", "Author" }) do
        local value = C_AddOns.GetAddOnMetadata(addonName, field)
        if value then
            table.insert(lines, NORMAL_FONT_COLOR:WrapTextInColorCode(L.About[field] .. ":") .. " " .. value)
        end
    end

    local initializer = Settings.CreateElementInitializer("MiniTweakerSettingsAboutTemplate", {})
    hooksecurefunc(initializer, "InitFrame", function(_, frame)
        frame.Icon:SetTexture(ns.ICON)
        frame.Text:SetText(table.concat(lines, "\n"))
    end)
    return initializer
end

local function RegisterSettings()
    local category, layout = Settings.RegisterVerticalLayoutCategory("Mini Tweaker")

    -- The Mini Tweaker page: the description, then the options that have no area.
    layout:AddInitializer(CreateTextInitializer(DESCRIPTION))
    for _, option in ipairs(OPTIONS) do
        if not option.area then
            if option.heading then
                layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.Areas[option.heading]))
            end
            AddOption(category, layout, option)
        end
    end

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.Options.About))
    layout:AddInitializer(CreateAboutInitializer())

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L.Options.Changelog))
    for _, entry in ipairs(CHANGELOG) do
        layout:AddInitializer(CreateTextInitializer(
            NORMAL_FONT_COLOR:WrapTextInColorCode(entry.date and (entry.version .. " - " .. FormatDate(entry.date)) or entry.version),
            "MiniTweakerSettingsLineTemplate"))
        for _, change in ipairs(entry.changes) do
            layout:AddInitializer(CreateTextInitializer("- " .. change, "MiniTweakerSettingsLineTemplate"))
        end
    end

    -- The area each Mini Tweaker page belongs to; the Mini Tweaker page itself has none.
    local pageAreas = { [category] = false }
    local pagesByArea = {}

    for _, area in ipairs(GetAreas()) do
        local subcategory, subLayout = Settings.RegisterVerticalLayoutSubcategory(category, L.Areas[area])
        pageAreas[subcategory] = area
        pagesByArea[area] = subcategory
        for _, option in ipairs(OPTIONS) do
            if option.area == area then
                AddOption(subcategory, subLayout, option)
            end
        end
    end

    Settings.RegisterAddOnCategory(category)

    -- Remember the last Mini Tweaker page chosen, also across reloads, so the
    -- minimap button and /mtw open it again instead of the Mini Tweaker page.
    EventRegistry:RegisterCallback("Settings.CategoryChanged", function(_, changedCategory)
        local area = pageAreas[changedCategory]
        if area ~= nil then
            MiniTweakerDB.lastSettingsPage = area or nil
        end
    end, pageAreas)

    function ns.OpenSettings()
        local page = pagesByArea[MiniTweakerDB.lastSettingsPage] or category
        Settings.OpenToCategory(page:GetID())
    end

    SLASH_MINITWEAKER1 = "/minitweaker"
    SLASH_MINITWEAKER2 = "/mtw"
    -- /mtw vendor add and /mtw vendor remove add the target to the vendor list and take it off
    -- again; /mtw log opens and closes the log window; /mtw errors opens and closes the error
    -- log window, /mtw errors clear empties it; anything else opens the options.
    SlashCmdList.MINITWEAKER = function(message)
        local command = message:lower():match("^%s*vendor%s+(%a+)%s*$")
        if message:lower():match("^%s*log%s*$") then
            ns.ToggleLogWindow()
        elseif message:lower():match("^%s*errors%s*$") then
            ns.ToggleErrorLogWindow()
        elseif message:lower():match("^%s*errors%s+clear%s*$") then
            ns.ClearErrorsFromCommand()
        elseif command == "add" then
            ns.AddTargetVendor()
        elseif command == "remove" then
            ns.RemoveTargetVendor()
        else
            ns.OpenSettings()
        end
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    MiniTweakerDB = MiniTweakerDB or {}
    MiniTweakerDB.vendorTextSize = ns.NormalizeTextSize(MiniTweakerDB.vendorTextSize)
    MiniTweakerDB.logTextSize = ns.NormalizeTextSize(MiniTweakerDB.logTextSize)

    ns.SetupBagBar()
    ns.SetupMicroMenu()
    ns.SetupWorldMap()
    ns.SetupMerchant()
    ns.SetupGossip()
    ns.SetupTradeSkills()
    ns.SetupChatQuestLinks()
    ns.SetupQuestItems()
    ns.SetupQuestNav()
    ns.SetupWorldRefresh()
    ns.SetupDayCycle()

    -- Registering a setting also fills in its default value in MiniTweakerDB.
    RegisterSettings()

    for _, option in ipairs(OPTIONS) do
        -- CVar options are applied by the game itself.
        if option.apply then
            option.apply(MiniTweakerDB[option.key])
        end
    end
end)
