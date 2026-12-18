local _, ns = ...
local L = ns.L

-- Suggested levels on the continent map, written inside each zone.
local ZONE_LEVEL_FONT_SIZE = 13
local zoneLevelLayer
local zoneLevelLabels = {}
local zoneLevelBoxes = {}

-- The game's own levels when it has them, otherwise the list in data/zone_levels.lua.
local function GetZoneLevels(zone)
    local minLevel, maxLevel = 0, 0
    if C_Map.GetMapLevels then
        minLevel, maxLevel = C_Map.GetMapLevels(zone.mapID)
    end
    if minLevel and minLevel > 0 then
        return minLevel, maxLevel
    end
    local levels = ns.ZONE_LEVELS[ns.EnglishZoneName(zone.mapID) or zone.name]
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
    -- Best first: the spots well inside the zone (at least half as far from its edge as its
    -- innermost spot), nearest the middle of the zone first; then the rest, innermost first.
    -- The middle is the average of the zone's own points, so it follows the zone's shape.
    for _, list in pairs(spots) do
        local sumX, sumY, deepest = 0, 0, 0
        for _, spot in ipairs(list) do
            sumX, sumY = sumX + spot.x, sumY + spot.y
            deepest = math.max(deepest, spot.score)
        end
        local middleX, middleY = sumX / #list, sumY / #list
        local wellInside = math.max(1, deepest / 2)
        for _, spot in ipairs(list) do
            spot.inside = spot.score >= wellInside
            spot.fromMiddle = (spot.x - middleX) ^ 2 + (spot.y - middleY) ^ 2
        end
        table.sort(list, function(a, b)
            if a.inside ~= b.inside then
                return a.inside
            end
            if a.inside then
                return a.fromMiddle < b.fromMiddle
            end
            return a.score > b.score
        end)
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
    zoneLevelBoxes = {}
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
            table.insert(entries, { name = ns.EnglishZoneName(zone.mapID) or zone.name, minLevel = minLevel, maxLevel = maxLevel, spots = zoneSpots })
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
        local spot = entry.spots[1]
        for _, candidate in ipairs(entry.spots) do
            if not OverlapsAny(BoxAt(candidate.x * width, candidate.y * height, labelWidth, labelHeight), taken) then
                spot = candidate
                break
            end
        end
        -- After the spot is chosen, a zone's nudge moves its label straight down (or up,
        -- when below 0) by that many lines.
        local nudge = (ns.ZONE_LEVEL_NUDGES[entry.name] or 0) * labelHeight
        table.insert(taken, BoxAt(spot.x * width, spot.y * height + nudge, labelWidth, labelHeight))

        label:ClearAllPoints()
        label:SetPoint("CENTER", zoneLevelLayer, "TOPLEFT", spot.x * width, -(spot.y * height + nudge))
        label:Show()
    end
    zoneLevelBoxes = taken
end

-- Where the levels and city icons stand on the map now, in the map canvas's units, so the
-- texts along the route lines can keep clear of them.
function ns.GetZoneLevelBoxes()
    return zoneLevelBoxes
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

-- In combat the game blocks two calls an addon's map pins make when they are acquired
-- (SetPassThroughButtons and SetPropagateMouseClicks), which gives "Interface action failed
-- because of an AddOn". The addon's pins are therefore made when the fight is over.
local refreshAfterCombat = {}
local combatEvents = CreateFrame("Frame")
combatEvents:SetScript("OnEvent", function()
    combatEvents:UnregisterEvent("PLAYER_REGEN_ENABLED")
    for provider in pairs(refreshAfterCombat) do
        refreshAfterCombat[provider] = nil
        if provider:GetMap() then
            provider:RefreshAllData()
        end
    end
end)

-- True in combat, after the provider is set to be refreshed when the fight is over.
function ns.WaitForCombatEnd(provider)
    if not InCombatLockdown() then
        return false
    end
    refreshAfterCombat[provider] = true
    combatEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
    return true
end

-- Whether the routes of a faction are shown, by the Show Alliance, Show Horde and Show Both
-- options, whichever faction the player is. Routes of no faction count as for both.
function ns.IsFactionShown(faction)
    if faction == "alliance" then
        return MiniTweakerDB.allianceOnMap
    elseif faction == "horde" then
        return MiniTweakerDB.hordeOnMap
    end
    return MiniTweakerDB.bothFactionsOnMap
end

-- Dungeon entrances on the zone maps, from the list in data/dungeons.lua: this client
-- gives none itself (C_EncounterJournal.GetDungeonEntrancesForMap returns nothing).
local DUNGEON_ICON_ATLAS = "Dungeon"
local DUNGEON_ICON_FALLBACK = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
local dungeonProvider

-- One level is shown as "60", not "60-60".
local function FormatLevels(minLevel, maxLevel)
    if minLevel == maxLevel then
        return tostring(minLevel)
    end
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
        if ns.WaitForCombatEnd(self) then
            return
        end
        if not MiniTweakerDB.dungeonEntrancesOnMap then
            return
        end
        local mapID = self:GetMap():GetMapID()
        local mapInfo = mapID and C_Map.GetMapInfo(mapID)
        for _, entrance in ipairs(mapInfo and ns.DUNGEON_ENTRANCES[ns.EnglishZoneName(mapID) or mapInfo.name] or {}) do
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

-- Boats, ferries, zeppelins and skyships, from the lists in data/transports.lua: an icon at
-- each stop on the zone maps, and lines between the stops on the world and continent maps.
local TRANSPORT_BOAT_ICON_ATLAS = "FlightMaster_Ferry-Taxi_Frame_Gray"
local TRANSPORT_AIR_ICON_ATLAS = "FlightMaster_VindicaarArgus-Taxi_Frame_Gray"
local TRANSPORT_ICON_ATLAS = "ShipMissionIcon-Combat-Map"
local TRANSPORT_ICON_FALLBACK_ATLAS = "TaxiNode_Continent_Neutral"
local TRANSPORT_KIND_NAMES = { boat = L["Boat"], ferry = L["Ferry"], zeppelin = L["Zeppelin"], skyship = L["Skyship"], tram = L["Tram"] }
-- Who a route is for, shown at the right of its line in the tooltip.
local TRANSPORT_FACTIONS = {
    alliance = { text = FACTION_ALLIANCE, color = { 0.4, 0.6, 1 } },
    horde = { text = FACTION_HORDE, color = { 1, 0.35, 0.35 } },
    both = { text = L["Both"], color = { 1, 0.82, 0 } },
}

-- Written as "sec", not "s", which could be read as silver.
local function FormatTravelTime(seconds)
    if seconds < 60 then
        return L["%d sec"]:format(seconds)
    end
    -- Whole minutes without "0 sec".
    if seconds % 60 == 0 then
        return L["%d min"]:format(seconds / 60)
    end
    return L["%d min %d sec"]:format(math.floor(seconds / 60), seconds % 60)
end

-- The route lines on the world and continent maps: each route in its own colour (from
-- data/transports.lua), bowed, with a dark edge so it stands out on the map. Sizes are in
-- screen pixels.
local TRANSPORT_LINE_COLOR = { 0.9, 0.9, 0.9 }
local TRANSPORT_EDGE_COLOR = { 0.08, 0.06, 0.04 }
local TRANSPORT_LINE_THICKNESS = 2.5
local TRANSPORT_EDGE_THICKNESS = 4.5
-- How far a line bows out to the side, as a share of its length, unless the route says.
local TRANSPORT_DEFAULT_BEND = 0.15
-- About how long each straight piece of a bowed line is.
local TRANSPORT_PIECE_LENGTH = 10
local TRANSPORT_RING_RADIUS = 4
local TRANSPORT_ARROW_LENGTH = 9
-- The text along a line: how far along the line from its stop, and how far beside it.
local TRANSPORT_LABEL_AT = 0.22
local TRANSPORT_LABEL_OFFSET = 9
local TRANSPORT_LABEL_FONT_SIZE = 10
local transportProvider
local transportLineLayer
local transportLines = {}
local transportLabels = {}

local function HasCoordinates(stop)
    return stop and stop.x and stop.y
end

-- Where the routes go from each stop, and the stops with coordinates in each zone, built
-- once from the lists. A loop goes on to its next stop; any other route goes both ways.
local transportDestinations = {}
local transportStopKinds = {}
local transportStopsByZone = {}

for _, route in ipairs(ns.TRANSPORT_ROUTES) do
    local stops = route.stops
    for index, key in ipairs(stops) do
        transportStopKinds[key] = route.kind
        local destinations = transportDestinations[key] or {}
        transportDestinations[key] = destinations
        local times = route.times or {}
        local function AddDestination(toIndex, seconds)
            table.insert(destinations,
                { kind = route.kind, faction = route.faction, stop = stops[toIndex], seconds = seconds,
                    roundTrip = route.roundTrip, wait = route.wait })
        end
        -- The times are listed leg by leg as the route sails: on a loop round from the
        -- first stop, otherwise out to the last stop and then back.
        if route.loop then
            AddDestination(index % #stops + 1, times[index])
        else
            if stops[index + 1] then
                AddDestination(index + 1, times[index])
            end
            if stops[index - 1] then
                AddDestination(index - 1, times[2 * #stops - index])
            end
        end
    end
end

for key, stop in pairs(ns.TRANSPORT_STOPS) do
    if HasCoordinates(stop) then
        transportStopsByZone[stop.zone] = transportStopsByZone[stop.zone] or {}
        table.insert(transportStopsByZone[stop.zone], key)
    end
end

MiniTweakerTransportPinMixin = CreateFromMixins(MapCanvasPinMixin)

function MiniTweakerTransportPinMixin:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
    self:SetScalingLimits(1, 1.0, 1.2)
end

function MiniTweakerTransportPinMixin:OnAcquired(key)
    local stop = ns.TRANSPORT_STOPS[key]
    self.key = key
    self:SetPosition(stop.x, stop.y)
    -- Boats and ferries get the ferry icon from the game's flight map, at the size the
    -- flight map gives it; zeppelins and skyships the flight map's flying ship (the
    -- Vindicaar), as the game has no zeppelin icon, in the flight map's shape made smaller.
    -- The ship icon is kept in case an icon is missing. The tram gets the game's neutral
    -- travel icon, as the game has no tram icon.
    local kind = transportStopKinds[key]
    if (kind == "boat" or kind == "ferry") and C_Texture.GetAtlasInfo(TRANSPORT_BOAT_ICON_ATLAS) then
        self.Texture:SetAtlas(TRANSPORT_BOAT_ICON_ATLAS)
        self:SetSize(28, 19)
    elseif (kind == "zeppelin" or kind == "skyship") and C_Texture.GetAtlasInfo(TRANSPORT_AIR_ICON_ATLAS) then
        self.Texture:SetAtlas(TRANSPORT_AIR_ICON_ATLAS)
        self:SetSize(26, 28)
    elseif kind ~= "tram" and C_Texture.GetAtlasInfo(TRANSPORT_ICON_ATLAS) then
        self.Texture:SetAtlas(TRANSPORT_ICON_ATLAS)
        self:SetSize(28, 28)
    else
        self.Texture:SetAtlas(TRANSPORT_ICON_FALLBACK_ATLAS)
        self:SetSize(28, 28)
    end
end

-- A route's lines in a stop's tooltip: where it goes, and when chosen its times and faction.
local function AddDestinationLines(destination)
    local destinationStop = ns.TRANSPORT_STOPS[destination.stop]
    local text = L["%s to %s, %s"]:format(TRANSPORT_KIND_NAMES[destination.kind],
        destinationStop.destination or destinationStop.name, ns.LocalZoneName(destinationStop.zone))
    local showDetails = MiniTweakerDB.transportDetailsOnMap
    if showDetails and destination.seconds then
        text = ("%s (%s)"):format(text, FormatTravelTime(destination.seconds))
    end
    local faction = showDetails and TRANSPORT_FACTIONS[destination.faction]
    if faction then
        GameTooltip:AddDoubleLine(text, faction.text, 1, 1, 1, faction.color[1], faction.color[2], faction.color[3])
    else
        GameTooltip:AddLine(text, 1, 1, 1)
    end
    -- How long one may have to wait: a whole round of the route at most.
    if showDetails and destination.roundTrip and destination.wait then
        GameTooltip:AddLine(("   " .. L["Round trip %s, waits %s at each stop"]):format(
            FormatTravelTime(destination.roundTrip), FormatTravelTime(destination.wait)), 0.7, 0.7, 0.7)
    end
end

-- Whether any route from a stop is for a faction that is shown.
local function IsStopShown(key)
    for _, destination in ipairs(transportDestinations[key] or {}) do
        if ns.IsFactionShown(destination.faction) then
            return true
        end
    end
    return false
end

function MiniTweakerTransportPinMixin:OnMouseEnter()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local stop = ns.TRANSPORT_STOPS[self.key]
    GameTooltip:SetText(stop.name)
    GameTooltip:AddLine(stop.zone)
    for _, destination in ipairs(transportDestinations[self.key] or {}) do
        if ns.IsFactionShown(destination.faction) then
            AddDestinationLines(destination)
        end
    end
    GameTooltip:Show()
end

function MiniTweakerTransportPinMixin:OnMouseLeave()
    GameTooltip:Hide()
end

-- The world map (Azeroth) above a map, found by walking up its parents.
local function GetWorldMapID(mapID)
    local info = mapID and C_Map.GetMapInfo(mapID)
    while info and info.mapType ~= Enum.UIMapType.World and info.parentMapID and info.parentMapID ~= 0 do
        info = C_Map.GetMapInfo(info.parentMapID)
    end
    return info and info.mapType == Enum.UIMapType.World and info.mapID or nil
end

-- The map ID of each map by name, read from the world map the first time it is needed.
-- All kinds of maps are read, as some stops are on a city (Stormwind City) or an island
-- (Zephras Isle); when two maps share a name, a zone wins.
local zoneMapIDs

local function GetZoneMapID(worldMapID, zoneName)
    if not zoneMapIDs then
        zoneMapIDs = {}
        for _, info in ipairs(C_Map.GetMapChildrenInfo(worldMapID, nil, true) or {}) do
            -- By the English name, as the stops in the data give it.
            local name = ns.EnglishZoneName(info.mapID) or info.name
            local known = zoneMapIDs[name]
            if not known or info.mapType == Enum.UIMapType.Zone and known.mapType ~= Enum.UIMapType.Zone then
                zoneMapIDs[name] = info
            end
        end
    end
    local info = zoneMapIDs[zoneName]
    return info and info.mapID
end

-- A stop's position on the world map, from its zone's place on that map.
local function GetStopOnWorldMap(worldMapID, stop)
    local zoneMapID = GetZoneMapID(worldMapID, stop.zone)
    local left, right, top, bottom
    if zoneMapID then
        left, right, top, bottom = C_Map.GetMapRectOnMap(zoneMapID, worldMapID)
    end
    -- A map the game gives no place on the world map comes back with no size (Zephras Isle).
    if not left or right <= left or bottom <= top then
        return nil
    end
    return left + stop.x * (right - left), top + stop.y * (bottom - top)
end

-- Shortens a line to the part inside the map (0 to 1 both ways), or returns nothing when
-- none of it is inside.
local function ClipToMap(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    local first, last = 0, 1
    local function Clip(p, q)
        if p == 0 then
            return q >= 0
        end
        local t = q / p
        if p < 0 then
            if t > last then
                return false
            end
            first = math.max(first, t)
        else
            if t < first then
                return false
            end
            last = math.min(last, t)
        end
        return true
    end
    if Clip(-dx, x1) and Clip(dx, 1 - x1) and Clip(-dy, y1) and Clip(dy, 1 - y1) then
        return x1 + first * dx, y1 + first * dy, x1 + last * dx, y1 + last * dy
    end
end

local function HideTransportLines()
    for _, line in ipairs(transportLines) do
        line:Hide()
    end
    for _, label in ipairs(transportLabels) do
        label:Hide()
    end
end

local function GetTransportLine(index)
    local line = transportLines[index]
    if not line then
        line = transportLineLayer:CreateLine(nil, "ARTWORK")
        transportLines[index] = line
    end
    return line
end

local function GetTransportLabel(index)
    local label = transportLabels[index]
    if not label then
        label = transportLineLayer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        transportLabels[index] = label
    end
    return label
end

-- The name the text along a route line gives the stop it goes to.
local function GetStopMapName(stop)
    return stop.mapName or stop.destination or stop.name
end

local function UpdateTransportLines()
    HideTransportLines()
    if not transportLineLayer then
        return
    end

    local mapID = WorldMapFrame:GetMapID()
    local mapInfo = mapID and C_Map.GetMapInfo(mapID)
    if not (mapInfo and (mapInfo.mapType == Enum.UIMapType.Continent or mapInfo.mapType == Enum.UIMapType.World)) then
        return
    end
    if not MiniTweakerDB.transportRoutesOnMap then
        return
    end
    local worldMapID = GetWorldMapID(mapID)
    if not worldMapID then
        return
    end

    -- The shown map's place on the world map, to move world positions onto it.
    local mapLeft, mapRight, mapTop, mapBottom = 0, 1, 0, 1
    if mapID ~= worldMapID then
        mapLeft, mapRight, mapTop, mapBottom = C_Map.GetMapRectOnMap(mapID, worldMapID)
        if not mapLeft then
            return
        end
    end

    -- A stop's place on the shown map. A stop on a map the game gives no place on the
    -- world map is aimed at the point given for it beyond the world map's edge.
    local function GetStopOnShownMap(stop)
        local x, y
        if HasCoordinates(stop) then
            x, y = GetStopOnWorldMap(worldMapID, stop)
        end
        if not x and stop.offMapX then
            x, y = stop.offMapX, stop.offMapY
        end
        if not x then
            return nil
        end
        return (x - mapLeft) / (mapRight - mapLeft), (y - mapTop) / (mapBottom - mapTop)
    end

    -- Everything below is worked out in the line layer's units, with sizes made from screen
    -- pixels, so lines and text keep their size on maps of any size.
    local width, height = transportLineLayer:GetSize()
    local pixel = UIParent:GetEffectiveScale() / transportLineLayer:GetEffectiveScale()
    local lineThickness, edgeThickness = TRANSPORT_LINE_THICKNESS * pixel, TRANSPORT_EDGE_THICKNESS * pixel
    local labelFont = GameFontNormalSmall:GetFont()
    local lineCount, labelCount = 0, 0

    -- One straight piece, the part of it inside the map. The draw level keeps the dark
    -- edges under the coloured lines, and the rings and arrows above them.
    local function DrawPiece(x1, y1, x2, y2, color, thickness, drawLevel)
        local startX, startY, endX, endY = ClipToMap(x1 / width, y1 / height, x2 / width, y2 / height)
        if not startX then
            return
        end
        lineCount = lineCount + 1
        local line = GetTransportLine(lineCount)
        line:SetDrawLayer("ARTWORK", drawLevel)
        line:SetColorTexture(color[1], color[2], color[3], 1)
        line:SetThickness(thickness)
        line:SetStartPoint("TOPLEFT", transportLineLayer, startX * width, -startY * height)
        line:SetEndPoint("TOPLEFT", transportLineLayer, endX * width, -endY * height)
        line:Show()
    end

    -- Straight pieces through a list of points, as a coloured line on a dark edge.
    local function DrawPath(points, color, drawLevel)
        for index = 1, #points - 1 do
            local from, to = points[index], points[index + 1]
            DrawPiece(from[1], from[2], to[1], to[2], TRANSPORT_EDGE_COLOR, edgeThickness, drawLevel)
        end
        for index = 1, #points - 1 do
            local from, to = points[index], points[index + 1]
            DrawPiece(from[1], from[2], to[1], to[2], color, lineThickness, drawLevel + 1)
        end
    end

    -- A small ring at a stop.
    local function DrawRing(x, y, color)
        local radius, points = TRANSPORT_RING_RADIUS * pixel, {}
        for index = 0, 12 do
            local angle = index / 12 * 2 * math.pi
            table.insert(points, { x + radius * math.cos(angle), y + radius * math.sin(angle) })
        end
        DrawPath(points, color, 2)
    end

    -- An arrow at a point, pointing the way the route sails.
    local function DrawArrow(x, y, directionX, directionY, color)
        local length = TRANSPORT_ARROW_LENGTH * pixel
        local tipX, tipY = x + directionX * length / 2, y + directionY * length / 2
        local function Barb(angle)
            local backX, backY = -directionX, -directionY
            return { tipX + (backX * math.cos(angle) - backY * math.sin(angle)) * length,
                tipY + (backX * math.sin(angle) + backY * math.cos(angle)) * length }
        end
        DrawPath({ Barb(0.5), { tipX, tipY }, Barb(-0.5) }, color, 4)
    end

    -- A bowed line from one point to another: a curve whose middle is pushed out to the
    -- side by bend times the line's length. Returns the point at a share t of the way and
    -- the direction there, and the line's straight length.
    local function GetCurve(x1, y1, x2, y2, bend)
        local dx, dy = x2 - x1, y2 - y1
        local length = math.sqrt(dx * dx + dy * dy)
        local controlX, controlY = (x1 + x2) / 2 - dy * bend, (y1 + y2) / 2 + dx * bend
        local function At(t)
            local u = 1 - t
            local x = u * u * x1 + 2 * u * t * controlX + t * t * x2
            local y = u * u * y1 + 2 * u * t * controlY + t * t * y2
            local directionX = 2 * u * (controlX - x1) + 2 * t * (x2 - controlX)
            local directionY = 2 * u * (controlY - y1) + 2 * t * (y2 - controlY)
            local directionLength = math.sqrt(directionX * directionX + directionY * directionY)
            if directionLength == 0 then
                return x, y, dx / length, dy / length
            end
            return x, y, directionX / directionLength, directionY / directionLength
        end
        return At, length
    end

    -- What the texts must keep clear of: the other routes' lines and rings, the texts
    -- already placed, and the levels and city icons on the map. Kept as small circles in a
    -- grid of cells, so only nearby ones are looked at; a cell is wider than any two
    -- circles together.
    local cellSize = 24 * pixel + 24
    local obstacles = {}
    local labelRadius = TRANSPORT_LABEL_FONT_SIZE * pixel * 0.55
    local labelRowHeight = TRANSPORT_LABEL_FONT_SIZE * pixel * 1.3
    local lineRadius = edgeThickness / 2

    local function AddObstacle(x, y, radius, owner)
        local key = math.floor(x / cellSize) .. ":" .. math.floor(y / cellSize)
        obstacles[key] = obstacles[key] or {}
        table.insert(obstacles[key], { x, y, radius, owner })
    end

    -- Whether a circle is clear of everything not owned by owner.
    local function IsClear(x, y, radius, owner)
        local cellX, cellY = math.floor(x / cellSize), math.floor(y / cellSize)
        for offsetX = -1, 1 do
            for offsetY = -1, 1 do
                for _, obstacle in ipairs(obstacles[(cellX + offsetX) .. ":" .. (cellY + offsetY)] or {}) do
                    if obstacle[4] ~= owner then
                        local dx, dy = obstacle[1] - x, obstacle[2] - y
                        local reach = obstacle[3] + radius
                        if dx * dx + dy * dy < reach * reach then
                            return false
                        end
                    end
                end
            end
        end
        return true
    end

    -- The levels and city icons, each box covered by a row of circles as high as the box.
    for _, box in ipairs(ns.GetZoneLevelBoxes()) do
        local radius = (box.bottom - box.top) / 2
        local centerY = (box.top + box.bottom) / 2
        local x = box.left + radius
        repeat
            AddObstacle(math.min(x, box.right - radius), centerY, radius, "levels")
            x = x + radius
        until x - radius >= box.right - radius
    end

    -- A line through points as obstacles, with points close enough that no text slips
    -- between them.
    local function AddPathObstacles(points, owner)
        for index = 1, #points - 1 do
            local fromX, fromY = points[index][1], points[index][2]
            local toX, toY = points[index + 1][1], points[index + 1][2]
            local steps = math.max(1, math.ceil(math.sqrt((toX - fromX) ^ 2 + (toY - fromY) ^ 2) / (3 * pixel)))
            for step = 0, steps do
                AddObstacle(fromX + (toX - fromX) * step / steps, fromY + (toY - fromY) * step / steps, lineRadius, owner)
            end
        end
    end

    -- A text for a line, not yet placed, and its width.
    local function CreateLabel(text, color)
        labelCount = labelCount + 1
        local label = GetTransportLabel(labelCount)
        label:Hide()
        label:SetFont(labelFont, TRANSPORT_LABEL_FONT_SIZE * pixel, "OUTLINE")
        label:SetTextColor(color[1], color[2], color[3])
        label:SetText(text)
        return label, label:GetStringWidth()
    end

    -- Where a text would stand at a share t of the way along a line, on the given side of
    -- it and row away from it: its centre, the way it runs, and the circles that cover it.
    local function GetLabelPlace(At, t, side, row, labelWidth)
        local x, y, directionX, directionY = At(t)
        local offset = (TRANSPORT_LABEL_OFFSET * pixel + row * labelRowHeight) * side
        x, y = x - directionY * offset, y + directionX * offset
        -- Not every game version can turn text; then it stays level beside the line.
        local runX, runY = 1, 0
        if transportLabels[1] and transportLabels[1].SetRotation then
            runX, runY = directionX, directionY
        end
        local circles = {}
        local half = math.max(labelWidth / 2 - labelRadius, 0)
        local steps = math.max(1, math.ceil(2 * half / labelRadius))
        for step = 0, steps do
            local along = -half + 2 * half * step / steps
            table.insert(circles, { x + runX * along, y + runY * along })
        end
        return x, y, directionX, directionY, circles
    end

    -- Puts a text at the first of its places that is inside the map and clear of the
    -- rest; if none is clear, at the first one inside the map. Turned to follow the line,
    -- never upside down.
    local function PlaceLabel(request)
        local chosen, fallback
        for _, candidate in ipairs(request.candidates) do
            local x, y, directionX, directionY, circles = GetLabelPlace(request.At, candidate[1], candidate[2], candidate[3], request.width)
            if x >= 0 and x <= width and y >= 0 and y <= height then
                local place = { x, y, directionX, directionY, circles }
                fallback = fallback or place
                local clear = true
                for _, circle in ipairs(circles) do
                    if not IsClear(circle[1], circle[2], labelRadius, request.owner) then
                        clear = false
                        break
                    end
                end
                if clear then
                    chosen = place
                    break
                end
            end
        end
        chosen = chosen or fallback
        if not chosen then
            return
        end
        local x, y, directionX, directionY, circles = unpack(chosen)
        -- A placed text is in the way of every other text, its own route's too.
        for _, circle in ipairs(circles) do
            AddObstacle(circle[1], circle[2], labelRadius, request)
        end
        local label = request.label
        label:ClearAllPoints()
        label:SetPoint("CENTER", transportLineLayer, "TOPLEFT", x, -y)
        if label.SetRotation then
            -- The map's y goes down, the rotation's goes up.
            local angle = -math.atan2(directionY, directionX)
            if angle > math.pi / 2 then
                angle = angle - math.pi
            elseif angle < -math.pi / 2 then
                angle = angle + math.pi
            end
            label:SetRotation(angle)
        end
        label:Show()
    end

    -- The places a text may take, best first: shares of the way along the line, first on
    -- the given side, then on the other; on each side next to the line, then rows further
    -- out when rows is more than 1.
    local function GetCandidates(shares, side, rows)
        local candidates = {}
        for _, sideToTry in ipairs({ side, -side }) do
            for row = 0, rows - 1 do
                for _, share in ipairs(shares) do
                    table.insert(candidates, { share, sideToTry, row })
                end
            end
        end
        return candidates
    end
    local START_SHARES = { TRANSPORT_LABEL_AT, 0.3, 0.14, 0.38, 0.46 }
    local END_SHARES = { 1 - TRANSPORT_LABEL_AT, 0.7, 0.86, 0.62, 0.54 }
    local MIDDLE_SHARES = { 0.5, 0.4, 0.6, 0.3, 0.7 }

    -- The texts are placed once every line is drawn, so they can keep clear of them all.
    local labelRequests = {}
    local function RequestLabel(label, labelWidth, At, shares, side, owner, rows)
        table.insert(labelRequests, { label = label, width = labelWidth, At = At,
            candidates = GetCandidates(shares, side, rows or 1), owner = owner })
    end

    for routeIndex, route in ipairs(ns.TRANSPORT_ROUTES) do
        if ns.IsFactionShown(route.faction) then
            local stops = route.stops
            local color = route.color or TRANSPORT_LINE_COLOR
            local bend = route.bend or TRANSPORT_DEFAULT_BEND
            local side = bend < 0 and -1 or 1
            local kindName = TRANSPORT_KIND_NAMES[route.kind]
            -- One line between each stop and the next, and back to the first on a loop.
            -- A loop sails one way only, which its arrows show; any other route sails both
            -- ways and has text at both ends.
            local legs = route.loop and #stops or #stops - 1
            for index = 1, legs do
                local fromStop = ns.TRANSPORT_STOPS[stops[index]]
                local toStop = ns.TRANSPORT_STOPS[stops[index % #stops + 1]]
                local x1, y1 = GetStopOnShownMap(fromStop)
                local x2, y2 = GetStopOnShownMap(toStop)
                if x1 and x2 then
                    local At, length = GetCurve(x1 * width, y1 * height, x2 * width, y2 * height, bend)
                    if length > 0 then
                        local pieces = math.max(4, math.ceil(length / (TRANSPORT_PIECE_LENGTH * pixel)))
                        local points = {}
                        for piece = 0, pieces do
                            local x, y = At(piece / pieces)
                            table.insert(points, { x, y })
                        end
                        DrawPath(points, color, 0)
                        AddPathObstacles(points, routeIndex)
                        local outLabel, outWidth = CreateLabel(L["%s to %s"]:format(kindName, GetStopMapName(toStop)), color)
                        -- Room for the texts along the line, clear of the rings at its ends.
                        local room = length - 4 * TRANSPORT_RING_RADIUS * pixel
                        if route.loop then
                            local x, y, directionX, directionY = At(0.5)
                            DrawArrow(x, y, directionX, directionY, color)
                            RequestLabel(outLabel, outWidth, At, outWidth > room * 2 * TRANSPORT_LABEL_AT and MIDDLE_SHARES or START_SHARES, side, routeIndex)
                        else
                            local backLabel, backWidth = CreateLabel(L["%s to %s"]:format(kindName, GetStopMapName(fromStop)), color)
                            -- On a line too short for both texts one after the other, they
                            -- go at its middle, one above the other on the same side, so
                            -- the line is not hidden between them.
                            if outWidth + backWidth > room then
                                RequestLabel(outLabel, outWidth, At, MIDDLE_SHARES, side, routeIndex, 2)
                                RequestLabel(backLabel, backWidth, At, MIDDLE_SHARES, side, routeIndex, 2)
                            else
                                RequestLabel(outLabel, outWidth, At, START_SHARES, side, routeIndex)
                                RequestLabel(backLabel, backWidth, At, END_SHARES, side, routeIndex)
                            end
                        end
                    end
                end
            end
            for _, key in ipairs(stops) do
                local x, y = GetStopOnShownMap(ns.TRANSPORT_STOPS[key])
                if x then
                    x, y = x * width, y * height
                    DrawRing(x, y, color)
                    AddObstacle(x, y, (TRANSPORT_RING_RADIUS + 1) * pixel, routeIndex)
                end
            end
        end
    end

    for _, request in ipairs(labelRequests) do
        PlaceLabel(request)
    end
end

local function SetupTransports()
    transportProvider = CreateFromMixins(MapCanvasDataProviderMixin)

    function transportProvider:RemoveAllData()
        self:GetMap():RemoveAllPinsByTemplate("MiniTweakerTransportPinTemplate")
    end

    function transportProvider:RefreshAllData()
        self:RemoveAllData()
        if ns.WaitForCombatEnd(self) then
            return
        end
        if not MiniTweakerDB.transportsOnMap then
            return
        end
        local mapID = self:GetMap():GetMapID()
        -- Any kind of map with the stop's zone name, as Stormwind City is a city map and
        -- Zephras Isle may not be a zone map.
        local mapInfo = mapID and C_Map.GetMapInfo(mapID)
        if not mapInfo then
            return
        end
        for _, key in ipairs(transportStopsByZone[mapInfo.name] or {}) do
            if IsStopShown(key) then
                self:GetMap():AcquirePin("MiniTweakerTransportPinTemplate", key)
            end
        end
    end

    WorldMapFrame:AddDataProvider(transportProvider)

    -- The line layer covers the map canvas, so it zooms and pans with the map. It lies
    -- just under the zone levels.
    local canvas = WorldMapFrame:GetCanvas()
    transportLineLayer = CreateFrame("Frame", nil, canvas)
    transportLineLayer:SetAllPoints(canvas)
    transportLineLayer:SetFrameLevel(canvas:GetFrameLevel() + 999)

    hooksecurefunc(WorldMapFrame, "OnMapChanged", UpdateTransportLines)
    transportLineLayer:SetScript("OnSizeChanged", UpdateTransportLines)
    WorldMapFrame:HookScript("OnShow", UpdateTransportLines)
    UpdateTransportLines()
end

function ns.UpdateTransports()
    if transportProvider and transportProvider:GetMap() then
        transportProvider:RefreshAllData()
    end
    UpdateTransportLines()
end

-- The World map options in the menu of the round button on the world map, which Mini
-- Tweaker shares with Pet Map and Flight Hub (map_button.lua). The menu's groups, by the
-- maps option field in options.lua.
local MAP_BUTTON_GROUPS = {
    { maps = "zone", title = L["Zone maps"] },
    { maps = "continent", title = L["Continent maps"] },
    { maps = "worldAndContinent", title = L["World and continent maps"] },
    { maps = "faction", title = L["Factions"] },
}

-- Puts the map button and the box with the Routes checkbox back in their normal places.
function ns.ResetWorldMapButtonPosition()
    ForeverMapButton.ResetPlace()
    ForeverMapToggles.ResetPlace()
end

local function BuildMapMenu(root)
    -- The options in one group for each kind of map they show on.
    for groupIndex, group in ipairs(MAP_BUTTON_GROUPS) do
        if groupIndex > 1 then
            root:CreateDivider()
        end
        root:CreateTitle(group.title)
        for _, option in ipairs(ns.GetWorldMapOptions()) do
            if option.maps == group.maps then
                root:CreateCheckbox(option.label, function()
                    return MiniTweakerDB[option.key]
                end, function()
                    ns.SetOption(option.key, not MiniTweakerDB[option.key])
                    -- Keeps the menu open, so several choices can be made in one go.
                    return MenuResponse and MenuResponse.Refresh
                end)
            end
        end
    end
end

local function RegisterMapButton()
    ForeverMapButton:Register({
        name = "Mini Tweaker",
        order = 1,
        icon = ns.ICON,
        buildMenu = BuildMapMenu,
        addTooltip = function(tooltip)
            tooltip:AddLine("Mini Tweaker")
            tooltip:AddLine(L["Click to choose what the map shows."], 1, 1, 1)
        end,
        getPlace = function()
            return MiniTweakerDB.worldMapButtonPlace
        end,
        setPlace = function(place)
            MiniTweakerDB.worldMapButtonPlace = place
        end,
    })
end

-- Routes in the box of checkboxes on the map, shared with Flight Hub (map_toggles.lua).
local function RegisterMapToggles()
    ForeverMapToggles:Register({
        name = "Mini Tweaker",
        toggles = {
            {
                label = L["Routes"],
                order = 1,
                tooltip = L["Shows the boat, ferry, zeppelin, skyship and tram routes as lines on the world map and the continent maps."],
                get = function()
                    return MiniTweakerDB.transportRoutesOnMap
                end,
                set = function(value)
                    ns.SetOption("transportRoutesOnMap", value)
                end,
            },
            {
                label = L["Vendors"],
                order = 4,
                tooltip = L["Shows a list of the vendors in the zone beside the zone map. Point at a vendor to see where it stands, and click to keep the spot on the map."],
                get = function()
                    return MiniTweakerDB.vendorListOnMap
                end,
                set = function(value)
                    MiniTweakerDB.vendorListOnMap = value
                    ns.UpdateVendorList()
                end,
            },
        },
        getPlace = function()
            return MiniTweakerDB.worldMapRoutesTogglePlace
        end,
        setPlace = function(place)
            MiniTweakerDB.worldMapRoutesTogglePlace = place
        end,
        getCollapsed = function()
            return MiniTweakerDB.worldMapRoutesToggleCollapsed
        end,
        setCollapsed = function(collapsed)
            MiniTweakerDB.worldMapRoutesToggleCollapsed = collapsed
        end,
    })
end

local function SetupMap()
    SetupZoneLevels()
    SetupDungeonEntrances()
    SetupTransports()
    RegisterMapButton()
    RegisterMapToggles()
    ns.SetupVendorList()
end

function ns.SetupWorldMap()
    -- The world map is loaded on demand in some game versions.
    if WorldMapFrame then
        SetupMap()
    else
        EventUtil.ContinueOnAddOnLoaded("Blizzard_WorldMap", SetupMap)
    end
end
