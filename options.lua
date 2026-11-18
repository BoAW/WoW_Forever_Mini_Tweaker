local addonName, ns = ...

-- Shown at the top of the Mini Tweaker page itself.
local DESCRIPTION = "Mini Tweaker makes small changes to the default interface. It can hide art you do not "
    .. "need, show the bag slots as circles, mark the mobs you still need for a quest and write the "
    .. "suggested levels on the world map. Each page under Mini Tweaker in the list holds the options "
    .. "for one part of the screen."

-- Shown at the bottom of the Mini Tweaker page, newest version first.
-- Each line must fit on one line of the page.
local CHANGELOG = {
    {
        version = "0.4.0",
        date = "14 November 2026",
        changes = {
            "Hunter pets on the zone maps, one dot per beast or one for every spawn.",
            "Dungeon entrances on the zone maps.",
            "Hide the day and night icon, or move it around the minimap or freely.",
            "Move the World refresh bar with Shift and drag, and put it back with Reset.",
            "A changelog on the Mini Tweaker page.",
            "An About section on the Mini Tweaker page.",
            "Show levels 36-44 for Riverglades on the world map.",
            "The levels on the world map now follow WoW Forever.",
        },
    },
    {
        version = "0.3.1",
        date = "13 November 2026",
        changes = {
            "The options to hide the gryphons on the action bar have been removed.",
        },
    },
    {
        version = "0.3.0",
        date = "12 November 2026",
        changes = {
            "Sell all junk items without the Yes/No question.",
        },
    },
    {
        version = "0.2.0",
        date = "11 November 2026",
        changes = {
            "Hide the marker on the shop button.",
            "Known and undiscovered flight paths on the zone maps.",
            "The options open on the last page you chose, also after a reload.",
        },
    },
    {
        version = "0.1.0",
        date = "10 November 2026",
        changes = {
            "Hide the background of the micro menu and the bag bar.",
            "Round bag slots.",
            "Hide the marker on the ? button and the chat channel button.",
            "Threat percentage on the target frame.",
            "A quest icon beside the nameplates of mobs you still need for a quest.",
            "Suggested zone levels on the continent map.",
            "Hide the gryphons on the action bar.",
            "A minimap button that opens the options.",
        },
    },
}

-- Every option of the addon. The functions they call live in the file for their area.
-- An option without an area is shown on the Mini Tweaker page itself, under its heading.
local OPTIONS = {
    {
        key = "showMinimapButton",
        heading = "Minimap",
        label = "Show minimap button",
        tooltip = "Shows a button on the edge of the minimap that opens these options. Drag it to move it.",
        default = true,
        apply = ns.SetMinimapButtonShown,
    },
    {
        key = "hideMicroMenuArt",
        area = "Micro menu",
        label = "Hide micro menu background",
        tooltip = "Removes the background and border behind the micro menu buttons.",
        default = true,
        apply = function(value)
            ns.SetArtHidden(MicroMenu, "MicroMenu", "BackgroundArt", value)
            ns.SetArtHidden(MicroMenu, "MicroMenu", "BorderArt", value)
        end,
    },
    {
        key = "hideBagBarArt",
        area = "Bag bar",
        label = "Hide bag bar background",
        tooltip = "Removes the background behind the bag slots and the lines between them.",
        default = true,
        apply = function(value)
            ns.SetArtHidden(BagsBar, "BagsBar", "BorderArt", value)
            -- The UpdateDividers hook in bag_bar.lua reads this option and hides the lines.
            BagsBar:UpdateDividers()
        end,
    },
    {
        key = "roundBagSlots",
        area = "Bag bar",
        label = "Round bag slots",
        tooltip = "Shows the bag slots as circles with round rings instead of squares.",
        default = true,
        apply = ns.SetBagSlotsRound,
    },
    {
        key = "hideMenuNotification",
        area = "Micro menu",
        label = "Hide marker on the ? button",
        tooltip = "Removes the small marker on the ? button that appears for new settings and unseen Edit Mode tips.",
        default = true,
        createPreview = ns.CreateMenuMarkerPreview,
        apply = ns.SetMenuNotificationHidden,
    },
    {
        key = "hideShopNotification",
        area = "Micro menu",
        label = "Hide marker on the shop button",
        tooltip = "Removes the small marker on the shop button that appears when the shop has new products.",
        default = true,
        createPreview = ns.CreateShopMarkerPreview,
        apply = ns.SetShopNotificationHidden,
    },
    {
        key = "hideChatChannelButton",
        area = "Chat",
        label = "Hide chat channel button",
        tooltip = "Removes the flashing chat channel button beside the chat window.",
        default = true,
        createPreview = ns.CreateChatChannelPreview,
        apply = ns.SetChatChannelButtonHidden,
    },
    {
        -- Reads and writes the game's own CVar, so the addon keeps no copy of its own and
        -- the checkbox shows what is actually set, also after /console changes.
        key = "threatShowNumeric",
        area = "Target frame",
        cvar = true,
        label = "Show threat percentage",
        tooltip = "Shows your threat on the target frame as a percentage while you are in combat with it.",
    },
    {
        key = "sellJunkWithoutConfirmation",
        area = "Merchant",
        label = "Sell junk without asking",
        tooltip = "Sells all junk items at once when you click Sell All Junk Items, without the Yes/No question.",
        default = true,
        apply = ns.SetSellJunkWithoutConfirmation,
    },
    {
        key = "questMobMarkers",
        area = "Nameplates",
        label = "Mark quest mobs",
        tooltip = "Shows a quest icon beside the nameplate of mobs you still need for one of your quests.",
        default = true,
        apply = ns.SetQuestMobMarkers,
    },
    {
        key = "zoneLevelsOnMap",
        area = "World map",
        label = "Show zone levels",
        tooltip = "Shows the suggested levels in each zone on the continent map.",
        default = true,
        apply = function()
            ns.UpdateZoneLevels()
        end,
    },
    {
        key = "knownFlightPathsOnMap",
        area = "World map",
        label = "Show known flight paths",
        tooltip = "Shows the flight paths you know on the zone maps.",
        default = true,
        apply = function()
            ns.UpdateFlightPaths()
        end,
    },
    {
        key = "undiscoveredFlightPathsOnMap",
        area = "World map",
        label = "Show undiscovered flight paths",
        tooltip = "Shows the flight paths you have not found yet on the zone maps.",
        default = false,
        apply = function()
            ns.UpdateFlightPaths()
        end,
    },
    {
        key = "dungeonEntrancesOnMap",
        area = "World map",
        label = "Show dungeon entrances",
        tooltip = "Shows the dungeon entrances on the zone maps. Point at one to see the dungeon and its levels.",
        default = true,
        apply = function()
            ns.UpdateDungeonEntrances()
        end,
    },
    {
        key = "hunterPetsOnMap",
        area = "World map",
        label = "Show hunter pets",
        tooltip = "Shows the beasts a hunter can tame on the zone maps. Point at one to see the beast, "
            .. "its levels and its family. The button in the top right corner of the map changes it too."
            .. "\nOne per beast: one dot in the middle of where the beast is found."
            .. "\nAll spawns: a dot for every place the beast can be found.",
        default = "off",
        choices = ns.HUNTER_PET_MODES,
        apply = function()
            ns.UpdateHunterPets()
        end,
    },
    {
        key = "moveWorldRefreshBar",
        area = "World refresh",
        label = "Move world refresh bar",
        tooltip = "Lets you move the World refresh bar: hold down Shift and drag it with the left mouse button. "
            .. "When this is off, the bar stays in its normal place.",
        default = true,
        apply = ns.SetWorldRefreshMovable,
    },
    {
        -- A button, not a checkbox: it keeps no value of its own.
        button = true,
        area = "World refresh",
        label = "Reset position",
        buttonText = "Reset",
        tooltip = "Puts the World refresh bar back in its normal place.",
        onClick = function()
            ns.ResetWorldRefreshPosition()
        end,
    },
    {
        key = "hideDayCycle",
        area = "Minimap",
        label = "Hide day and night icon",
        tooltip = "Removes the small day and night icon at the top of the minimap.",
        default = false,
        apply = ns.SetDayCycleHidden,
    },
    {
        key = "moveDayCycle",
        area = "Minimap",
        label = "Move day and night icon",
        tooltip = "Lets you move the day and night icon: hold down Shift and drag it with the left mouse button. "
            .. "When this is off, the icon stays in its normal place.",
        default = true,
        apply = ns.SetDayCycleMovable,
    },
    {
        key = "dayCycleMoveMode",
        area = "Minimap",
        label = "Day and night icon position",
        tooltip = "Follow minimap: the icon moves around the edge of the minimap and follows it when the "
            .. "minimap is moved.\nFree: the icon can be moved anywhere on the screen.",
        default = "edge",
        choices = {
            { value = "edge", label = "Follow minimap" },
            { value = "free", label = "Free" },
        },
        apply = ns.SetDayCycleMoveMode,
    },
    {
        button = true,
        area = "Minimap",
        label = "Reset position",
        buttonText = "Reset",
        tooltip = "Puts the day and night icon back in its normal place on the minimap.",
        onClick = function()
            ns.ResetDayCyclePosition()
        end,
    },
}

-- Each area is its own page under Mini Tweaker in the settings list, in alphabetical order.
local function GetAreas()
    local areas, seen = {}, {}
    for _, option in ipairs(OPTIONS) do
        if option.area and not seen[option.area] then
            seen[option.area] = true
            table.insert(areas, option.area)
        end
    end
    table.sort(areas)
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
            MiniTweakerDB, type(option.default), option.label, option.default)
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
        setting:SetValueChangedCallback(function(_, value)
            option.apply(value)
        end)
    end
end

-- A row of text, built on a template in templates.xml (wrapping text unless another is given).
local function CreateTextInitializer(text, template)
    local initializer = Settings.CreateElementInitializer(template or "MiniTweakerSettingsTextTemplate", {})
    hooksecurefunc(initializer, "InitFrame", function(_, frame)
        frame.Text:SetText(text)
    end)
    return initializer
end

-- The About section: the icon, with the version and author from the .toc file beside it.
local function CreateAboutInitializer()
    local lines = {}
    for _, field in ipairs({ "Version", "Author" }) do
        local value = C_AddOns.GetAddOnMetadata(addonName, field)
        if value then
            table.insert(lines, NORMAL_FONT_COLOR:WrapTextInColorCode(field .. ":") .. " " .. value)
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
                layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(option.heading))
            end
            AddOption(category, layout, option)
        end
    end

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("About"))
    layout:AddInitializer(CreateAboutInitializer())

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Changelog"))
    for _, entry in ipairs(CHANGELOG) do
        layout:AddInitializer(CreateTextInitializer(
            NORMAL_FONT_COLOR:WrapTextInColorCode(entry.version .. " - " .. entry.date),
            "MiniTweakerSettingsLineTemplate"))
        for _, change in ipairs(entry.changes) do
            layout:AddInitializer(CreateTextInitializer("- " .. change, "MiniTweakerSettingsLineTemplate"))
        end
    end

    -- The area each Mini Tweaker page belongs to; the Mini Tweaker page itself has none.
    local pageAreas = { [category] = false }
    local pagesByArea = {}

    for _, area in ipairs(GetAreas()) do
        local subcategory, subLayout = Settings.RegisterVerticalLayoutSubcategory(category, area)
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
    SlashCmdList.MINITWEAKER = ns.OpenSettings
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    MiniTweakerDB = MiniTweakerDB or {}

    ns.SetupBagBar()
    ns.SetupMicroMenu()
    ns.SetupWorldMap()
    ns.SetupMerchant()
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
