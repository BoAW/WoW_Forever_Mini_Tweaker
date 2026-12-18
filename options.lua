local addonName, ns = ...
local L = ns.L

-- Shown at the top of the Mini Tweaker page itself.
local DESCRIPTION = L["Mini Tweaker makes small changes to the default interface. It can hide art you do not need, show the bag slots as circles, mark the mobs you still need for a quest, sell junk without asking, and show zone levels, dungeon entrances, boats and zeppelins on the world map. Each page under Mini Tweaker in the list holds the options for one part of the screen."]

-- Shown at the bottom of the Mini Tweaker page, newest version first.
-- Each line must fit on one line of the page.
local CHANGELOG = {
    {
        version = "0.6.0",
        date = "18 December 2026",
        changes = {
            "Onyxia's Lair on the Dustwallow Marsh map.",
            "Previous and next quest buttons in the world map's quest log.",
            "German, French, Korean, Portuguese, Russian and Chinese texts.",
            "Show on minimap and Select all in the Vendors window.",
            "A vendor who walks a route gets one money bag and dots along the route.",
            "The Vendors window is as tall as the small map window.",
            "The Vendors and log windows come to the front when clicked.",
            "The text size menus show the game's text size in points.",
            "The Vendors windows fade while you move, as the world map does.",
            "The items for the Dungeon Set 2 quest chain in the quest item tooltips.",
            "Crafting reagents are no longer shown as quest items.",
            "Quest markers no longer fail on some mobs in dungeons.",
            "More vendors and items found in the game.",
        },
    },
    {
        version = "0.5.0",
        date = "7 December 2026",
        changes = {
            "Boat, ferry, zeppelin, skyship and tram stops on the zone maps.",
            "Point at a stop to see where it goes, how long the trip takes and who it is for.",
            "The boat and zeppelin routes as lines on the world and continent maps.",
            "A Routes checkbox on the map, in a box shared with Flight Hub.",
            "The box with the Routes checkbox can be folded up, so it is not in the way.",
            "Show Alliance, Show Horde and Show Both for the routes.",
            "A button on the world map with a menu of the World map options.",
            "The map button is shared with Pet Map and Flight Hub when they are installed.",
            "The flight paths have moved to a new addon, Flight Hub.",
            "A Vendors window beside the map with the vendors in the zone, by kind.",
            "Point at a vendor to see what it sells, and click it to keep its pin.",
            "An Items button on each vendor shows everything it sells, with prices.",
            "Search for an item to find the vendors in every zone that sell it.",
            "Vendors missing from the list are added when you open them.",
            "Selected vendors can also be shown on the minimap.",
            "Choose the text size of the Vendors windows.",
            "Show the quest a quest item is used for in its tooltip.",
            "Quest links sent as plain text by Questie can be clicked in the chat.",
            "/mtw log opens a log window with the chat text, ready to copy.",
            "Headers you collapse in the profession window stay collapsed.",
            "Open the bank directly when the banker has no other option.",
            "Choose the only option in an NPC dialogue at once.",
            "Quest markers also on mobs the game does not name for the quest.",
            "The chat names the addon behind \"Interface action failed\".",
            "The levels of Tirisfal Glades and Western Plaguelands moved onto the land.",
            "The day and night icon on the minimap is found at night too.",
        },
    },
    {
        version = "0.4.0",
        date = "14 November 2026",
        changes = {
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
        label = L["Show minimap button"],
        tooltip = L["Shows a button on the edge of the minimap that opens these options. Drag it to move it."],
        default = true,
        apply = ns.SetMinimapButtonShown,
    },
    {
        key = "hideMicroMenuArt",
        area = "Micro menu",
        label = L["Hide micro menu background"],
        tooltip = L["Removes the background and border behind the micro menu buttons."],
        default = true,
        apply = function(value)
            ns.SetArtHidden(MicroMenu, "MicroMenu", "BackgroundArt", value)
            ns.SetArtHidden(MicroMenu, "MicroMenu", "BorderArt", value)
        end,
    },
    {
        key = "hideBagBarArt",
        area = "Bag bar",
        label = L["Hide bag bar background"],
        tooltip = L["Removes the background behind the bag slots and the lines between them."],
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
        label = L["Round bag slots"],
        tooltip = L["Shows the bag slots as circles with round rings instead of squares."],
        default = true,
        apply = ns.SetBagSlotsRound,
    },
    {
        key = "hideMenuNotification",
        area = "Micro menu",
        label = L["Hide marker on the ? button"],
        tooltip = L["Removes the small marker on the ? button that appears for new settings and unseen Edit Mode tips."],
        default = true,
        createPreview = ns.CreateMenuMarkerPreview,
        apply = ns.SetMenuNotificationHidden,
    },
    {
        key = "hideShopNotification",
        area = "Micro menu",
        label = L["Hide marker on the shop button"],
        tooltip = L["Removes the small marker on the shop button that appears when the shop has new products."],
        default = true,
        createPreview = ns.CreateShopMarkerPreview,
        apply = ns.SetShopNotificationHidden,
    },
    {
        key = "hideChatChannelButton",
        area = "Chat",
        label = L["Hide chat channel button"],
        tooltip = L["Removes the flashing chat channel button beside the chat window."],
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
        label = L["Show threat percentage"],
        tooltip = L["Shows your threat on the target frame as a percentage while you are in combat with it."],
    },
    {
        key = "sellJunkWithoutConfirmation",
        area = "Merchant",
        label = L["Sell junk without asking"],
        tooltip = L["Sells all junk items at once when you click Sell All Junk Items, without the Yes/No question."],
        default = true,
        apply = ns.SetSellJunkWithoutConfirmation,
    },
    {
        key = "keepTradeSkillHeadersCollapsed",
        area = "Professions",
        label = L["Keep headers collapsed"],
        tooltip = L["Headers you collapse in the profession window stay collapsed, also when the game opens them again by itself and after a reload. Remembered for each profession."],
        default = true,
        apply = ns.SetKeepTradeSkillHeadersCollapsed,
    },
    {
        key = "showQuestForQuestItems",
        area = "Bags",
        label = L["Show quest for quest items"],
        tooltip = L["Adds a line to the tooltip of quest items: the quest in your quest log the item is used for, or Used for: Unknown when no quest in your log names it (not for items with a Use: effect)."],
        default = true,
        apply = ns.SetShowQuestForQuestItems,
    },
    {
        key = "questNavButtons",
        area = "Quest log",
        label = L["Previous and next quest buttons"],
        tooltip = L["Adds a < and a > button beside Back in the quest details of the quest log, to show the previous or the next quest in your log."],
        default = true,
        apply = ns.SetQuestNavButtons,
    },
    {
        key = "openBankDirectly",
        area = "NPC dialogue",
        label = L["Open the bank directly"],
        tooltip = L["When you talk to a banker whose only option is the bank, the bank opens at once, without the dialogue window first."],
        showTooltipBelow = true,
        default = false,
        apply = ns.SetOpenBankDirectly,
    },
    {
        key = "chooseOnlyOption",
        area = "NPC dialogue",
        label = L["Choose the only option"],
        tooltip = L["When you talk to an NPC whose dialogue has only one option and no quests, that option is chosen at once, without the dialogue window first. This applies to every NPC, whatever the option does."],
        showTooltipBelow = true,
        default = false,
        apply = ns.SetChooseOnlyOption,
    },
    {
        key = "questMobMarkers",
        area = "Nameplates",
        label = L["Mark quest mobs"],
        tooltip = L["Shows a quest icon beside the nameplate of mobs you still need for one of your quests."],
        default = true,
        apply = ns.SetQuestMobMarkers,
    },
    {
        key = "zoneLevelsOnMap",
        area = "World map",
        maps = "continent",
        label = L["Show zone levels"],
        tooltip = L["Shows the suggested levels in each zone on the continent map."],
        default = true,
        apply = function()
            ns.UpdateZoneLevels()
        end,
    },
    {
        key = "dungeonEntrancesOnMap",
        area = "World map",
        maps = "zone",
        label = L["Show dungeon entrances"],
        tooltip = L["Shows the dungeon entrances on the zone maps. Point at one to see the dungeon and its levels."],
        default = true,
        apply = function()
            ns.UpdateDungeonEntrances()
        end,
    },
    {
        key = "transportsOnMap",
        area = "World map",
        maps = "zone",
        label = L["Show boats and zeppelins"],
        tooltip = L["Shows the boat, ferry, zeppelin, skyship and tram stops on the zone maps. Point at one to see where it goes."],
        default = true,
        apply = function()
            ns.UpdateTransports()
        end,
    },
    {
        key = "transportDetailsOnMap",
        area = "World map",
        maps = "zone",
        label = L["Show boat and zeppelin times and faction"],
        tooltip = L["When you point at a boat, ferry, zeppelin, skyship or tram stop, shows how long each trip and a whole round take, how long it waits at each stop, and who the route is for."],
        default = true,
    },
    {
        key = "transportRoutesOnMap",
        area = "World map",
        maps = "worldAndContinent",
        label = L["Show the routes as lines"],
        tooltip = L["Shows the boat, ferry, zeppelin, skyship and tram routes as lines on the world map and the continent maps. The Routes checkbox on the map turns them on and off too."],
        default = true,
        apply = function()
            ns.UpdateTransports()
            ForeverMapToggles.Update()
        end,
    },
    {
        key = "allianceOnMap",
        area = "World map",
        maps = "faction",
        label = L["Show Alliance"],
        tooltip = L["Shows the Alliance boat routes on the maps."],
        default = true,
        apply = function()
            ns.UpdateTransports()
        end,
    },
    {
        key = "hordeOnMap",
        area = "World map",
        maps = "faction",
        label = L["Show Horde"],
        tooltip = L["Shows the Horde zeppelin and skyship routes on the maps."],
        default = true,
        apply = function()
            ns.UpdateTransports()
        end,
    },
    {
        key = "bothFactionsOnMap",
        area = "World map",
        maps = "faction",
        label = L["Show Both"],
        tooltip = L["Shows the boat and skyship routes for both factions on the maps."],
        default = true,
        apply = function()
            ns.UpdateTransports()
        end,
    },
    {
        key = "vendorsOtherFaction",
        area = "World map",
        -- Named after the other faction, as Show Horde vendors for an Alliance player; the
        -- faction is known when the settings are made at login.
        getLabel = function()
            local otherName = UnitFactionGroup("player") == "Horde" and FACTION_ALLIANCE or FACTION_HORDE
            return L["Show %s vendors"]:format(otherName)
        end,
        tooltip = L["Also lists the vendors that only trade with the other faction in the Vendors window. Names are green for your own faction, red for the other faction and yellow for both."],
        default = false,
        apply = function()
            ns.UpdateVendorList()
        end,
    },
    {
        key = "vendorsOnMinimap",
        area = "World map",
        label = L["Show selected vendors on the minimap"],
        tooltip = L["Also shows the vendors you have selected in the Vendors window on the minimap. Point at one to see what it sells. The Vendors window has the same checkbox."],
        default = false,
        apply = function()
            ns.UpdateVendorList()
            ns.UpdateVendorMinimap()
        end,
    },
    {
        key = "vendorTextSize",
        area = "World map",
        label = L["Vendor list text size"],
        tooltip = L["The size of the text in the Vendors window and in the window with a vendor's items. The windows grow with the text. The Aa button in the Vendors window changes it too."],
        default = "standard",
        choices = ns.TEXT_SIZES,
        apply = function()
            ns.ApplyVendorTextSize()
        end,
    },
    {
        -- A button, not a checkbox: it keeps no value of its own.
        button = true,
        area = "World map",
        label = L["Reset map button position"],
        buttonText = L["Reset"],
        tooltip = L["Puts the Mini Tweaker button on the world map back in its normal place in the top right corner, and the box with the Routes checkbox in the bottom left corner."],
        onClick = function()
            ns.ResetWorldMapButtonPosition()
        end,
    },
    {
        key = "moveWorldRefreshBar",
        area = "World refresh",
        label = L["Move world refresh bar"],
        tooltip = L["Lets you move the World refresh bar: hold down Shift and drag it with the left mouse button. When this is off, the bar stays in its normal place."],
        default = true,
        apply = ns.SetWorldRefreshMovable,
    },
    {
        -- A button, not a checkbox: it keeps no value of its own.
        button = true,
        area = "World refresh",
        label = L["Reset position"],
        buttonText = L["Reset"],
        tooltip = L["Puts the World refresh bar back in its normal place."],
        onClick = function()
            ns.ResetWorldRefreshPosition()
        end,
    },
    {
        key = "hideDayCycle",
        area = "Minimap",
        label = L["Hide day and night icon"],
        tooltip = L["Removes the small day and night icon at the top of the minimap."],
        default = false,
        apply = ns.SetDayCycleHidden,
    },
    {
        key = "moveDayCycle",
        area = "Minimap",
        label = L["Move day and night icon"],
        tooltip = L["Lets you move the day and night icon: hold down Shift and drag it with the left mouse button. When this is off, the icon stays in its normal place."],
        default = true,
        apply = ns.SetDayCycleMovable,
    },
    {
        key = "dayCycleMoveMode",
        area = "Minimap",
        label = L["Day and night icon position"],
        tooltip = L["Follow minimap: the icon moves around the edge of the minimap and follows it when the minimap is moved.\nFree: the icon can be moved anywhere on the screen."],
        default = "edge",
        choices = {
            { value = "edge", label = L["Follow minimap"] },
            { value = "free", label = L["Free"] },
        },
        apply = ns.SetDayCycleMoveMode,
    },
    {
        button = true,
        area = "Minimap",
        label = L["Reset position"],
        buttonText = L["Reset"],
        tooltip = L["Puts the day and night icon back in its normal place on the minimap."],
        onClick = function()
            ns.ResetDayCyclePosition()
        end,
    },
}

-- The checkboxes on the World map page, for the menu of the button on the world map.
function ns.GetWorldMapOptions()
    local list = {}
    for _, option in ipairs(OPTIONS) do
        if option.area == "World map" and option.key and not option.button then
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
        return L[a] < L[b]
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

-- A row of text, built on a template in templates.xml (wrapping text unless another is given).
local function CreateTextInitializer(text, template)
    local initializer = Settings.CreateElementInitializer(template or "MiniTweakerSettingsTextTemplate", {})
    hooksecurefunc(initializer, "InitFrame", function(_, frame)
        frame.Text:SetText(text)
    end)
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
            table.insert(lines, NORMAL_FONT_COLOR:WrapTextInColorCode(L[field] .. ":") .. " " .. value)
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
                layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L[option.heading]))
            end
            AddOption(category, layout, option)
        end
    end

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L["About"]))
    layout:AddInitializer(CreateAboutInitializer())

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L["Changelog"]))
    for _, entry in ipairs(CHANGELOG) do
        layout:AddInitializer(CreateTextInitializer(
            NORMAL_FONT_COLOR:WrapTextInColorCode(entry.date and (entry.version .. " - " .. entry.date) or entry.version),
            "MiniTweakerSettingsLineTemplate"))
        for _, change in ipairs(entry.changes) do
            layout:AddInitializer(CreateTextInitializer("- " .. change, "MiniTweakerSettingsLineTemplate"))
        end
    end

    -- The area each Mini Tweaker page belongs to; the Mini Tweaker page itself has none.
    local pageAreas = { [category] = false }
    local pagesByArea = {}

    for _, area in ipairs(GetAreas()) do
        local subcategory, subLayout = Settings.RegisterVerticalLayoutSubcategory(category, L[area])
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
    -- again; /mtw log opens and closes the log window; anything else opens the options.
    SlashCmdList.MINITWEAKER = function(message)
        local command = message:lower():match("^%s*vendor%s+(%a+)%s*$")
        if message:lower():match("^%s*log%s*$") then
            ns.ToggleLogWindow()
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
