local _, ns = ...

-- Suggested levels on the continent map, written inside each zone.
local ZONE_LEVEL_FONT_SIZE = 13
local zoneLevelLayer
local zoneLevelLabels = {}

-- The game's own levels when it has them, otherwise the list in data/zone_levels.lua.
local function GetZoneLevels(zone)
    local minLevel, maxLevel = 0, 0
    if C_Map.GetMapLevels then
        minLevel, maxLevel = C_Map.GetMapLevels(zone.mapID)
    end
    if minLevel and minLevel > 0 then
        return minLevel, maxLevel
    end
    local levels = ns.ZONE_LEVELS[zone.name]
    if levels then
        return levels[1], levels[2] or levels[1]
    end
end

local function HideZoneLevels()
    for _, label in ipairs(zoneLevelLabels) do
        label:Hide()
    end
end

local function GetZoneLevelLabel(index)
    local label = zoneLevelLabels[index]
    if not label then
        label = zoneLevelLayer:CreateFontString(nil, "OVERLAY")
        label:SetFont(STANDARD_TEXT_FONT, ZONE_LEVEL_FONT_SIZE, "THICKOUTLINE")
        zoneLevelLabels[index] = label
    end
    return label
end

-- Each continent is sampled once in a grid, to learn which zone covers which point.
-- A zone's possible label spots are its own grid points, best first: the points
-- furthest from the zone's edges.
local ZONE_GRID_SIZE = 80
local zoneSpotsCache = {}

local function GetZoneAt(continentID, x, y)
    local info = C_Map.GetMapInfoAtPosition(continentID, x, y)
    -- A point can belong to a map below the zone; walk up to the continent's child.
    while info and info.parentMapID and info.parentMapID ~= continentID and info.parentMapID ~= 0 do
        info = C_Map.GetMapInfo(info.parentMapID)
    end
    return info and info.parentMapID == continentID and info.mapID or false
end

local function GetZoneSpots(continentID)
    if zoneSpotsCache[continentID] then
        return zoneSpotsCache[continentID]
    end

    local size = ZONE_GRID_SIZE
    local cells = {}
    for row = 0, size - 1 do
        for col = 0, size - 1 do
            cells[row * size + col + 1] = GetZoneAt(continentID, (col + 0.5) / size, (row + 0.5) / size)
        end
    end

    local function ZoneAt(col, row)
        if col < 0 or row < 0 or col >= size or row >= size then
            return false
        end
        return cells[row * size + col + 1]
    end

    -- Distance to the zone's edge, as the shortest straight run of the zone's own
    -- points to the left, right, up or down.
    local function EdgeDistance(col, row, zoneID)
        local shortest = size
        for _, step in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
            local run = 0
            while run < shortest and ZoneAt(col + step[1] * (run + 1), row + step[2] * (run + 1)) == zoneID do
                run = run + 1
            end
            shortest = math.min(shortest, run)
        end
        return shortest
    end

    local spots = {}
    for row = 0, size - 1 do
        for col = 0, size - 1 do
            local zoneID = ZoneAt(col, row)
            if zoneID then
                spots[zoneID] = spots[zoneID] or {}
                table.insert(spots[zoneID], {
                    x = (col + 0.5) / size,
                    y = (row + 0.5) / size,
                    score = EdgeDistance(col, row, zoneID),
                })
            end
        end
    end
    for _, list in pairs(spots) do
        table.sort(list, function(a, b) return a.score > b.score end)
    end

    zoneSpotsCache[continentID] = spots
    return spots
end

local function BoxAt(x, y, width, height)
    return { left = x - width / 2, right = x + width / 2, top = y - height / 2, bottom = y + height / 2 }
end

local function OverlapsAny(box, boxes)
    for _, other in ipairs(boxes) do
        if box.left < other.right and box.right > other.left and box.top < other.bottom and box.bottom > other.top then
            return true
        end
    end
    return false
end

-- Room kept free around each city icon, in screen pixels.
local CITY_ICON_SIZE = 24
local LABEL_PADDING = 2

function ns.UpdateZoneLevels()
    HideZoneLevels()
    if not (zoneLevelLayer and MiniTweakerDB.zoneLevelsOnMap) then
        return
    end

    local mapID = WorldMapFrame:GetMapID()
    local mapInfo = mapID and C_Map.GetMapInfo(mapID)
    if not (mapInfo and mapInfo.mapType == Enum.UIMapType.Continent) then
        return
    end

    local width, height = zoneLevelLayer:GetSize()
    local playerLevel = UnitLevel("player")
    local spots = GetZoneSpots(mapID)
    local taken = {}
    local entries = {}

    for _, zone in ipairs(C_Map.GetMapChildrenInfo(mapID, Enum.UIMapType.Zone) or {}) do
        local minLevel, maxLevel = GetZoneLevels(zone)
        local left, right, top, bottom = C_Map.GetMapRectOnMap(zone.mapID, mapID)
        if left and not minLevel then
            -- Zones without levels are the cities; their icon sits in the middle.
            local iconSize = CITY_ICON_SIZE * UIParent:GetEffectiveScale() / zoneLevelLayer:GetEffectiveScale()
            table.insert(taken, BoxAt((left + right) / 2 * width, (top + bottom) / 2 * height, iconSize, iconSize))
        elseif left then
            local zoneSpots = spots[zone.mapID] or { { x = (left + right) / 2, y = (top + bottom) / 2 } }
            table.insert(entries, { minLevel = minLevel, maxLevel = maxLevel, spots = zoneSpots })
        end
    end

    -- Zones with the fewest spots choose first, as they have the least room.
    table.sort(entries, function(a, b) return #a.spots < #b.spots end)

    for index, entry in ipairs(entries) do
        local label = GetZoneLevelLabel(index)
        local minLevel, maxLevel = entry.minLevel, entry.maxLevel
        label:SetText(minLevel == maxLevel and tostring(minLevel) or ("%d-%d"):format(minLevel, maxLevel))
        -- The game's quest colours: yellow while the player is inside the range,
        -- orange or red below it, green or grey above it.
        local color = GetQuestDifficultyColor(math.min(math.max(playerLevel, minLevel), maxLevel))
        label:SetTextColor(color.r, color.g, color.b)

        local labelWidth = label:GetStringWidth() + LABEL_PADDING * 2
        local labelHeight = label:GetStringHeight() + LABEL_PADDING * 2
        -- The best spot that is free; if none is, the best spot anyway.
        local spot, box = entry.spots[1], nil
        for _, candidate in ipairs(entry.spots) do
            local candidateBox = BoxAt(candidate.x * width, candidate.y * height, labelWidth, labelHeight)
            if not OverlapsAny(candidateBox, taken) then
                spot, box = candidate, candidateBox
                break
            end
        end
        table.insert(taken, box or BoxAt(spot.x * width, spot.y * height, labelWidth, labelHeight))

        label:ClearAllPoints()
        label:SetPoint("CENTER", zoneLevelLayer, "TOPLEFT", spot.x * width, -spot.y * height)
        label:Show()
    end
end

local function SetupZoneLevels()
    -- The layer covers the map canvas, so it zooms and pans with the map.
    local canvas = WorldMapFrame:GetCanvas()
    zoneLevelLayer = CreateFrame("Frame", nil, canvas)
    zoneLevelLayer:SetAllPoints(canvas)
    zoneLevelLayer:SetFrameLevel(canvas:GetFrameLevel() + 1000)

    hooksecurefunc(WorldMapFrame, "OnMapChanged", ns.UpdateZoneLevels)
    zoneLevelLayer:SetScript("OnSizeChanged", ns.UpdateZoneLevels)
    WorldMapFrame:HookScript("OnShow", ns.UpdateZoneLevels)
    ns.UpdateZoneLevels()
end

-- Known and, if chosen, undiscovered flight paths on the zone maps where the game itself does not show them
-- (C_TaxiMap.ShouldMapShowTaxiNodes is false there on this server). Built on the
-- game's own provider and pins, so icons, tooltips and map tracking stay the same.
local flightPathProvider

local function SetupFlightPaths()
    flightPathProvider = CreateFromMixins(FlightPointDataProviderMixin)

    function flightPathProvider:RemoveAllData()
        self:GetMap():RemoveAllPinsByTemplate("MiniTweakerFlightPointPinTemplate")
    end

    function flightPathProvider:RefreshAllData()
        self:RemoveAllData()
        local showKnown = MiniTweakerDB.knownFlightPathsOnMap
        local showUndiscovered = MiniTweakerDB.undiscoveredFlightPathsOnMap
        if not (showKnown or showUndiscovered) then
            return
        end

        local mapID = self:GetMap():GetMapID()
        local mapInfo = mapID and C_Map.GetMapInfo(mapID)
        -- Where the game shows them, its own provider already draws them.
        if not (mapInfo and mapInfo.mapType == Enum.UIMapType.Zone)
            or C_TaxiMap.ShouldMapShowTaxiNodes(mapID) then
            return
        end

        local factionGroup = UnitFactionGroup("player")
        for _, taxiNodeInfo in ipairs(C_TaxiMap.GetTaxiNodesForMap(mapID) or {}) do
            local wanted = taxiNodeInfo.isUndiscovered and showUndiscovered
                or not taxiNodeInfo.isUndiscovered and showKnown
            if wanted and self:ShouldShowTaxiNode(factionGroup, taxiNodeInfo) then
                if taxiNodeInfo.isUndiscovered then
                    -- The same tooltip text as the game's own provider gives them.
                    if taxiNodeInfo.faction == Enum.FlightPathFaction.Horde then
                        taxiNodeInfo.description = UNDISCOVERED_FACTION_FLIGHTPOINT:format(FACTION_HORDE)
                    elseif taxiNodeInfo.faction == Enum.FlightPathFaction.Alliance then
                        taxiNodeInfo.description = UNDISCOVERED_FACTION_FLIGHTPOINT:format(FACTION_ALLIANCE)
                    else
                        taxiNodeInfo.description = UNDISCOVERED_NEUTRAL_FLIGHTPOINT
                    end
                end
                self:GetMap():AcquirePin("MiniTweakerFlightPointPinTemplate", taxiNodeInfo)
            end
        end
    end

    WorldMapFrame:AddDataProvider(flightPathProvider)
end

function ns.UpdateFlightPaths()
    if flightPathProvider and flightPathProvider:GetMap() then
        flightPathProvider:RefreshAllData()
    end
end

-- Dungeon entrances on the zone maps, from the list in data/dungeons.lua: this client
-- gives none itself (C_EncounterJournal.GetDungeonEntrancesForMap returns nothing).
local DUNGEON_ICON_ATLAS = "Dungeon"
local DUNGEON_ICON_FALLBACK = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
local dungeonProvider

local function FormatLevels(minLevel, maxLevel)
    return ("%d-%d"):format(minLevel, maxLevel)
end

MiniTweakerDungeonPinMixin = CreateFromMixins(MapCanvasPinMixin)

function MiniTweakerDungeonPinMixin:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
    self:SetScalingLimits(1, 1.0, 1.2)
    if C_Texture.GetAtlasInfo(DUNGEON_ICON_ATLAS) then
        self.Texture:SetAtlas(DUNGEON_ICON_ATLAS)
    else
        self.Texture:SetTexture(DUNGEON_ICON_FALLBACK)
    end
end

function MiniTweakerDungeonPinMixin:OnAcquired(entrance)
    self.entrance = entrance
    self:SetPosition(entrance.x, entrance.y)
end

function MiniTweakerDungeonPinMixin:OnMouseEnter()
    local entrance = self.entrance
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(entrance.name)
    if entrance.levels then
        GameTooltip:AddLine(LEVEL .. " " .. FormatLevels(entrance.levels[1], entrance.levels[2]), 1, 1, 1)
    end
    for _, wing in ipairs(entrance.wings or {}) do
        GameTooltip:AddDoubleLine(wing[1], FormatLevels(wing[2], wing[3]), 1, 1, 1, 1, 1, 1)
    end
    GameTooltip:Show()
end

function MiniTweakerDungeonPinMixin:OnMouseLeave()
    GameTooltip:Hide()
end

local function SetupDungeonEntrances()
    dungeonProvider = CreateFromMixins(MapCanvasDataProviderMixin)

    function dungeonProvider:RemoveAllData()
        self:GetMap():RemoveAllPinsByTemplate("MiniTweakerDungeonPinTemplate")
    end

    function dungeonProvider:RefreshAllData()
        self:RemoveAllData()
        if not MiniTweakerDB.dungeonEntrancesOnMap then
            return
        end
        local mapID = self:GetMap():GetMapID()
        local mapInfo = mapID and C_Map.GetMapInfo(mapID)
        for _, entrance in ipairs(mapInfo and ns.DUNGEON_ENTRANCES[mapInfo.name] or {}) do
            -- Entrances whose coordinates are not known yet get no pin.
            if entrance.x and entrance.y then
                self:GetMap():AcquirePin("MiniTweakerDungeonPinTemplate", entrance)
            end
        end
    end

    WorldMapFrame:AddDataProvider(dungeonProvider)
end

function ns.UpdateDungeonEntrances()
    if dungeonProvider and dungeonProvider:GetMap() then
        dungeonProvider:RefreshAllData()
    end
end

-- Tameable beasts on the zone maps, from the list in data/hunter_pets.lua: one dot per
-- beast in the middle of where it is found, or one dot per spawn.
local HUNTER_PET_DOT_SIZE = { approximate = 12, all = 8 }
local HUNTER_PET_BORDER = 1.5
local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local HUNTER_PET_ICON = "Interface\\Icons\\Ability_Hunter_BeastTaming"
local hunterPetProvider
local hunterPetButton

-- The choices for the hunter pets, in the order the map button steps through them.
-- options.lua shows the same choices in the settings.
ns.HUNTER_PET_MODES = {
    { value = "off", label = "Off" },
    { value = "approximate", label = "One per beast" },
    { value = "all", label = "All spawns" },
}

local function CreateRoundTexture(frame, sublevel, inset)
    local texture = frame:CreateTexture(nil, "ARTWORK", nil, sublevel)
    texture:SetPoint("TOPLEFT", inset, -inset)
    texture:SetPoint("BOTTOMRIGHT", -inset, inset)
    local mask = frame:CreateMaskTexture()
    mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(texture)
    texture:AddMaskTexture(mask)
    return texture
end

MiniTweakerHunterPetPinMixin = CreateFromMixins(MapCanvasPinMixin)

function MiniTweakerHunterPetPinMixin:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
    self:SetScalingLimits(1, 1.0, 1.2)
    self.Border = CreateRoundTexture(self, 0, 0)
    self.Border:SetColorTexture(0, 0, 0, 0.9)
    self.Dot = CreateRoundTexture(self, 1, HUNTER_PET_BORDER)
end

function MiniTweakerHunterPetPinMixin:OnAcquired(beast, x, y, size)
    self.beast = beast
    self:SetSize(size, size)
    local family = ns.HUNTER_PET_FAMILIES[beast.family]
    local color = family and family.color or { 1, 1, 1 }
    self.Dot:SetColorTexture(color[1], color[2], color[3])
    self:SetPosition(x, y)
end

function MiniTweakerHunterPetPinMixin:OnMouseEnter()
    local beast = self.beast
    local family = ns.HUNTER_PET_FAMILIES[beast.family]
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(beast.name)
    if beast.levels then
        GameTooltip:AddLine(LEVEL .. " " .. FormatLevels(beast.levels[1], beast.levels[2]), 1, 1, 1)
    end
    if family then
        GameTooltip:AddLine(family.name, family.color[1], family.color[2], family.color[3])
    end
    if beast.rare and beast.elite then
        GameTooltip:AddLine("Rare elite", 1, 0.82, 0)
    elseif beast.rare then
        GameTooltip:AddLine("Rare", 1, 0.82, 0)
    elseif beast.elite then
        GameTooltip:AddLine("Elite", 1, 0.82, 0)
    end
    GameTooltip:Show()
end

function MiniTweakerHunterPetPinMixin:OnMouseLeave()
    GameTooltip:Hide()
end

local function SetupHunterPets()
    hunterPetProvider = CreateFromMixins(MapCanvasDataProviderMixin)

    function hunterPetProvider:RemoveAllData()
        self:GetMap():RemoveAllPinsByTemplate("MiniTweakerHunterPetPinTemplate")
    end

    function hunterPetProvider:RefreshAllData()
        self:RemoveAllData()
        local mode = MiniTweakerDB.hunterPetsOnMap
        local size = HUNTER_PET_DOT_SIZE[mode]
        if not size then
            return
        end
        local map = self:GetMap()
        local mapID = map:GetMapID()
        local mapInfo = mapID and C_Map.GetMapInfo(mapID)
        for _, beast in ipairs(mapInfo and ns.HUNTER_PETS[mapInfo.name] or {}) do
            if mode == "all" then
                local points = beast.points
                for i = 1, #points, 2 do
                    map:AcquirePin("MiniTweakerHunterPetPinTemplate", beast, points[i], points[i + 1], size)
                end
            else
                map:AcquirePin("MiniTweakerHunterPetPinTemplate", beast, beast.x, beast.y, size)
            end
        end
    end

    WorldMapFrame:AddDataProvider(hunterPetProvider)
end

local function GetHunterPetModeIndex()
    for index, mode in ipairs(ns.HUNTER_PET_MODES) do
        if mode.value == MiniTweakerDB.hunterPetsOnMap then
            return index
        end
    end
    return 1
end

local function UpdateHunterPetButton()
    if hunterPetButton then
        hunterPetButton.Icon:SetDesaturated(MiniTweakerDB.hunterPetsOnMap == nil
            or MiniTweakerDB.hunterPetsOnMap == "off")
    end
end

local function ShowHunterPetTooltip(self)
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("Hunter pets")
    GameTooltip:AddLine(ns.HUNTER_PET_MODES[GetHunterPetModeIndex()].label, 1, 1, 1)
    GameTooltip:AddLine("Click to change.", 1, 1, 1)
    GameTooltip:Show()
end

-- Goes on to the next choice through the setting itself, so the settings page follows.
local function StepHunterPetMode()
    local modes = ns.HUNTER_PET_MODES
    local nextMode = modes[GetHunterPetModeIndex() % #modes + 1].value
    local setting = Settings.GetSetting and Settings.GetSetting("MiniTweaker_hunterPetsOnMap")
    if setting then
        setting:SetValue(nextMode)
    else
        MiniTweakerDB.hunterPetsOnMap = nextMode
        ns.UpdateHunterPets()
    end
end

-- A round button in the top right corner of the map that steps through the choices.
local function SetupHunterPetButton()
    local scrollContainer = WorldMapFrame.ScrollContainer
    local button, icon = ns.CreateRoundButton("MiniTweakerHunterPetMapButton", WorldMapFrame, HUNTER_PET_ICON)
    button.Icon = icon
    button:SetPoint("TOPRIGHT", scrollContainer, "TOPRIGHT", -4, -4)
    -- Above the map's pins, which are drawn on the map's canvas.
    button:SetFrameLevel(scrollContainer:GetFrameLevel() + 1000)
    button:RegisterForClicks("LeftButtonUp")
    button:SetScript("OnClick", function(self)
        StepHunterPetMode()
        ShowHunterPetTooltip(self)
    end)
    button:SetScript("OnEnter", ShowHunterPetTooltip)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    hunterPetButton = button
    UpdateHunterPetButton()
end

function ns.UpdateHunterPets()
    UpdateHunterPetButton()
    if hunterPetProvider and hunterPetProvider:GetMap() then
        hunterPetProvider:RefreshAllData()
    end
end

local function SetupMap()
    SetupZoneLevels()
    SetupFlightPaths()
    SetupDungeonEntrances()
    SetupHunterPets()
    SetupHunterPetButton()
end

function ns.SetupWorldMap()
    -- The world map is loaded on demand in some game versions.
    if WorldMapFrame then
        SetupMap()
    else
        EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", SetupMap)
    end
end
