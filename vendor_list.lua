local _, ns = ...
local L = ns.L

-- A list of the vendors in the zone the world map shows, from data/vendors.lua, in a window
-- beside the map. A selector at the top picks a kind of vendor by its title. Pointing at a
-- row shows where the vendor stands on the map; a click keeps the spot there until the row
-- is clicked again, also in other zones and after a reload. The window is opened and closed with the
-- Vendors checkbox in the Map options box (map_toggles.lua), and follows the Show Alliance,
-- Show Horde and Show Both options. Pointing at a vendor shows what it sells, and the search
-- field finds the vendors in every zone that sell an item; a click on a found vendor opens
-- its zone map with the vendor marked. What a vendor sells comes from its own list of items,
-- scanned when it is opened in the game, or else from data/vendor_items.lua.

local SetTooltipOwner = ns.SetTooltipOwner
local SetWindowTitle = ns.SetWindowTitle

local WINDOW_WIDTH = 360
local WINDOW_MAX_HEIGHT = 444
local ROW_HEIGHT = 30
local PADDING = 12
-- The title bar, and the selector, the search field, Show Horde or Alliance vendors with
-- Show on minimap beside it, and Select all below them.
local HEADER_HEIGHT = 124
-- Where Show on minimap starts, to the right of Show Horde or Alliance vendors on the same line.
local SHOW_ON_MINIMAP_OFFSET_X = 200
-- At most this many items in a vendor's tooltip.
local TOOLTIP_MAX_ITEMS = 25
-- A search starts at this many letters.
local SEARCH_MIN_LENGTH = 2
-- Room kept free above the window inside the map, for the round map button.
local INSIDE_OFFSET_Y = -44
local ALL_KINDS = L["All vendors"]
local PIN_ICON = "Interface\\GossipFrame\\VendorGossipIcon"
-- The money bag's size, as in templates.xml, and the dots of a walking vendor's route.
local PIN_SIZE = 20
local ROUTE_DOT_SIZE = 5
local ROUTE_DOT_COLOR = { 1, 0.82, 0 }

-- Each zone map's vendors, sorted by name, and every vendor by its NPC ID. Built once from
-- the list; vendors learned in the game are added as they come.
local vendorsByMap = {}
local vendorsByID = {}

local function SortByName(list)
    table.sort(list, function(a, b)
        return a.name < b.name
    end)
end

-- The continent (instance map) each zone map lies on, looked up once per map.
local continentByMap = {}

local function GetContinent(mapID)
    if continentByMap[mapID] == nil then
        local continentID = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0.5, 0.5))
        continentByMap[mapID] = continentID or false
    end
    return continentByMap[mapID] or nil
end

-- A place from data/vendors.lua is a place in the world (wx, wy); its x and y on the game's
-- own zone map are worked out from it, as WoW Forever's maps can cover another part of the
-- world than the classic maps the list came from. A place outside the map gets no x and y,
-- so it gets no pin.
local function PlaceOnMap(spawn)
    if not spawn.wx or spawn.x then
        return
    end
    local continentID = GetContinent(spawn.mapID)
    if not continentID then
        return
    end
    local _, position = C_Map.GetMapPosFromWorldPos(continentID, CreateVector2D(spawn.wx, spawn.wy), spawn.mapID)
    if position then
        local x, y = position:GetXY()
        if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
            spawn.x, spawn.y = x, y
        end
    end
end

-- Puts a vendor on the list of each map it stands on, once per map.
local function IndexVendor(vendor)
    vendorsByID[vendor.id] = vendor
    for _, spawn in ipairs(vendor.spawns) do
        PlaceOnMap(spawn)
        local list = vendorsByMap[spawn.mapID] or {}
        vendorsByMap[spawn.mapID] = list
        if not tContains(list, vendor) then
            table.insert(list, vendor)
        end
    end
end

-- A vendor who walks a fixed route has many places in the list, close together in one chain
-- (the places it was seen at along the way). Such a chain gets one money bag, at its place
-- nearest the middle of the chain, and the other places are shown as small dots for the route.
-- Places further apart than ROUTE_LINK_YARDS are not in the same chain, and a chain needs
-- ROUTE_MIN_PLACES places to count as a route.
local ROUTE_LINK_YARDS = 20
local ROUTE_MIN_PLACES = 10
-- Per vendor: the places that are route dots (true) and the ones with a bag (false).
local routeDots = setmetatable({}, { __mode = "k" })

local function GetRouteDots(vendor)
    local dots = routeDots[vendor]
    if dots then
        return dots
    end
    dots = {}
    routeDots[vendor] = dots
    local spawns = vendor.spawns
    if #spawns < ROUTE_MIN_PLACES then
        return dots
    end
    local linkSquared = ROUTE_LINK_YARDS * ROUTE_LINK_YARDS
    local chainOf = {}
    for _, first in ipairs(spawns) do
        if first.wx and not chainOf[first] then
            -- Gathers every place linked to this one on the same map.
            local chain, index = { first }, 1
            chainOf[first] = chain
            while index <= #chain do
                local current = chain[index]
                for _, other in ipairs(spawns) do
                    if other.wx and not chainOf[other] and other.mapID == current.mapID then
                        local dx, dy = other.wx - current.wx, other.wy - current.wy
                        if dx * dx + dy * dy <= linkSquared then
                            chainOf[other] = chain
                            table.insert(chain, other)
                        end
                    end
                end
                index = index + 1
            end
            if #chain >= ROUTE_MIN_PLACES then
                local middleX, middleY = 0, 0
                for _, spawn in ipairs(chain) do
                    middleX, middleY = middleX + spawn.wx, middleY + spawn.wy
                end
                middleX, middleY = middleX / #chain, middleY / #chain
                local bag, bagDistance
                for _, spawn in ipairs(chain) do
                    local dx, dy = spawn.wx - middleX, spawn.wy - middleY
                    local distance = dx * dx + dy * dy
                    if not bag or distance < bagDistance then
                        bag, bagDistance = spawn, distance
                    end
                    dots[spawn] = true
                end
                dots[bag] = false
            end
        end
    end
    return dots
end

for _, vendor in ipairs(ns.VENDORS) do
    IndexVendor(vendor)
end
for _, list in pairs(vendorsByMap) do
    SortByName(list)
end

local window
local vendorProvider
local selectedKind = ALL_KINDS
-- The vendor the cursor is over in the list, and the vendors whose spots are kept.
local hoveredVendor
local shownMapID

-- The vendors whose spots are kept on the map, by NPC ID in MiniTweakerDB.pinnedVendors, so
-- they stay until the vendor is clicked again, also in other zones and after a reload.
local function IsPinned(vendor)
    return MiniTweakerDB.pinnedVendors and MiniTweakerDB.pinnedVendors[vendor.id] or false
end

-- Set when the kept vendors change, so the minimap gathers their places again.
local minimapPlacesOutdated = true

local function SetPinned(vendor, pinned)
    MiniTweakerDB.pinnedVendors = MiniTweakerDB.pinnedVendors or {}
    MiniTweakerDB.pinnedVendors[vendor.id] = pinned or nil
    minimapPlacesOutdated = true
end

-- What each vendor sells from data/vendor_items.lua: per vendor a list of { itemID, price
-- in copper, true when it has only a few }, and per item { name, quality }.
local VENDOR_ITEMS = ns.VENDOR_ITEMS or {}
local ITEMS = ns.ITEMS or {}
-- The search, in lower case, or "" when the list shows the zone's vendors.
local searchText = ""
-- What the list showed last, so it only scrolls back to the top when that changes.
local listKey

-- A vendor's items: the ones scanned in the game when it has been opened, as they are what
-- the vendor sells here, otherwise the ones from the list.
local function GetVendorItems(vendorID)
    local scanned = MiniTweakerDB.scannedVendorItems
    return scanned and scanned[vendorID] or VENDOR_ITEMS[vendorID]
end

local function GetItem(itemID)
    local scanned = MiniTweakerDB.scannedItems
    return ITEMS[itemID] or scanned and scanned[itemID]
end

-- The item's name in the game's own language when the game knows the item, otherwise the
-- English name from the list. On a client in another language the game is asked to load the
-- item, so its own name is there the next time.
local IS_ENGLISH_CLIENT = GetLocale() == "enUS" or GetLocale() == "enGB"
local GetGameItemName = C_Item and C_Item.GetItemNameByID or GetItemInfo
local function GetItemName(itemID)
    local name = GetGameItemName and GetGameItemName(itemID)
    if name then
        return name, true
    end
    if not IS_ENGLISH_CLIENT and C_Item and C_Item.RequestLoadItemDataByID then
        C_Item.RequestLoadItemDataByID(itemID)
    end
    local item = GetItem(itemID)
    return item and item[1], false
end

-- Item names in lower case for the search, made when first needed. A name the game did not
-- know yet is not kept on a client in another language, so the game's name replaces it later.
local itemSearchNames = {}
local function GetSearchName(itemID)
    local name = itemSearchNames[itemID]
    if not name then
        local itemName, fromGame = GetItemName(itemID)
        name = itemName and itemName:lower() or ""
        if fromGame or IS_ENGLISH_CLIENT then
            itemSearchNames[itemID] = name
        end
    end
    return name
end

-- A vendor's items sorted by name, for the tooltip, the item window and the search.
local function GetSortedVendorItems(vendorID)
    local items = GetVendorItems(vendorID)
    if not items then
        return nil
    end
    local sorted = {}
    for index, entry in ipairs(items) do
        sorted[index] = entry
    end
    table.sort(sorted, function(a, b)
        return GetSearchName(a[1]) < GetSearchName(b[1])
    end)
    return sorted
end

local function IsWindowWanted()
    return MiniTweakerDB.vendorListOnMap
end

-- Who a vendor trades with, seen from the player: "own", "other" or "both".
local function GetVendorSide(vendor)
    if not vendor.faction then
        return "both"
    end
    local playerFaction = UnitFactionGroup("player")
    return vendor.faction == (playerFaction and playerFaction:lower()) and "own" or "other"
end

-- The vendor's name colour: green for the player's own faction, red for the other faction
-- and yellow for both, as the game colours friendly, hostile and neutral NPCs.
local VENDOR_SIDE_COLORS = {
    own = { 0.25, 1, 0.25 },
    other = { 1, 0.3, 0.3 },
    both = { 1, 0.82, 0 },
}

local function GetVendorColor(vendor)
    return unpack(VENDOR_SIDE_COLORS[GetVendorSide(vendor)])
end

-- Vendors of the other faction only are listed when Show Horde or Alliance vendors is ticked.
local function IsVendorShown(vendor)
    return MiniTweakerDB.vendorsOtherFaction or GetVendorSide(vendor) ~= "other"
end

-- The items a vendor sells that match the search, sorted by name.
local function GetMatchingItems(vendor)
    local matches = {}
    for _, entry in ipairs(GetSortedVendorItems(vendor.id) or {}) do
        if GetSearchName(entry[1]):find(searchText, 1, true) then
            table.insert(matches, entry)
        end
    end
    return matches
end

local function GetMapName(mapID)
    local info = C_Map.GetMapInfo(mapID)
    return info and info.name or ""
end

-- The zone or city map the player is in; a map inside it, such as a cave, counts as the zone.
local function GetPlayerZone()
    local mapID = C_Map.GetBestMapForUnit("player")
    while mapID do
        local info = C_Map.GetMapInfo(mapID)
        if not info then
            return nil
        end
        if info.mapType == Enum.UIMapType.Zone or info.mapType == Enum.UIMapType.City then
            return mapID
        end
        if info.mapType ~= Enum.UIMapType.Dungeon and info.mapType ~= Enum.UIMapType.Micro then
            return nil
        end
        mapID = info.parentMapID
    end
end

-- A tooltip to the right of the frame, or to the left when the frame is in the right half of
-- the screen, so the tooltip is never cut off by the edge of the screen.
-- The rows of the list: the shown zone's vendors that the faction choice lets through, or
-- with a search, every such vendor whose name matches or that sells a matching item, once for
-- each zone it stands in, sorted by name and zone.
local function GetEntries(mapID)
    local entries = {}
    if searchText == "" then
        for _, vendor in ipairs(vendorsByMap[mapID] or {}) do
            if IsVendorShown(vendor) then
                table.insert(entries, { vendor = vendor, mapID = mapID })
            end
        end
        return entries
    end
    for _, vendor in pairs(vendorsByID) do
        if IsVendorShown(vendor) then
            local matches = GetMatchingItems(vendor)
            local nameMatches = vendor.name:lower():find(searchText, 1, true) ~= nil
            if nameMatches or #matches > 0 then
                local seen = {}
                for _, spawn in ipairs(vendor.spawns) do
                    if not seen[spawn.mapID] then
                        seen[spawn.mapID] = true
                        table.insert(entries, { vendor = vendor, mapID = spawn.mapID,
                            zone = GetMapName(spawn.mapID), firstMatch = not nameMatches and matches[1] or nil })
                    end
                end
            end
        end
    end
    -- The vendors in the zone the player is in come first.
    local playerZone = GetPlayerZone()
    table.sort(entries, function(a, b)
        local aHere, bHere = a.mapID == playerZone, b.mapID == playerZone
        if aHere ~= bHere then
            return aHere
        end
        if a.vendor.name ~= b.vendor.name then
            return a.vendor.name < b.vendor.name
        end
        return a.zone < b.zone
    end)
    return entries
end

-- The kinds of vendor in the list, sorted, for the selector.
local function GetKinds(entries)
    local kinds, seen = {}, {}
    for _, entry in ipairs(entries) do
        local title = entry.vendor.title
        if title and not seen[title] then
            seen[title] = true
            table.insert(kinds, title)
        end
    end
    table.sort(kinds)
    return kinds
end

-- An item's name in its quality colour.
local function ColorItemName(itemID)
    local item = GetItem(itemID)
    if not item then
        return "?"
    end
    local name = GetItemName(itemID) or item[1]
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[item[2] or 1]
    return color and color.hex and (color.hex .. name .. "|r") or name
end

-- A price in gold, silver and copper with the coin icons; under C_CurrencyInfo in some game
-- versions, a global in others.
local function FormatPrice(copper)
    if C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString then
        return C_CurrencyInfo.GetCoinTextureString(copper)
    elseif GetCoinTextureString then
        return GetCoinTextureString(copper)
    end
    return ("%dg %ds %dc"):format(math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100)
end

-- A vendor's tooltip: name, title, zone, and what it sells with prices. With a search the
-- matching items come first.
local function AddVendorTooltip(vendor, zone)
    GameTooltip:SetText(vendor.name, GetVendorColor(vendor))
    if vendor.title then
        GameTooltip:AddLine(vendor.title, 1, 1, 1)
    end
    if zone then
        GameTooltip:AddLine(zone, 0.85, 0.85, 0.85)
    end
    local items = GetSortedVendorItems(vendor.id)
    if not items then
        GameTooltip:AddLine(L["What this vendor sells is not known yet. Open the vendor to add it."], 0.85, 0.85, 0.85, true)
        return
    end
    local ordered = items
    if searchText ~= "" then
        local matches = GetMatchingItems(vendor)
        ordered = {}
        for _, entry in ipairs(matches) do
            table.insert(ordered, entry)
        end
        for _, entry in ipairs(items) do
            if not tContains(matches, entry) then
                table.insert(ordered, entry)
            end
        end
    end
    GameTooltip:AddLine(" ")
    for index, entry in ipairs(ordered) do
        if index > TOOLTIP_MAX_ITEMS then
            GameTooltip:AddLine(L["... and %d more"]:format(#ordered - TOOLTIP_MAX_ITEMS), 0.85, 0.85, 0.85)
            break
        end
        local name = ColorItemName(entry[1])
        if entry[3] then
            name = name .. " |cffd9d9d9" .. L["(limited, comes back)"] .. "|r"
        end
        local price = entry[2] and entry[2] > 0 and FormatPrice(entry[2]) or ""
        GameTooltip:AddDoubleLine(name, price, 1, 1, 1, 1, 1, 1)
    end
end

-- Map pins: one at each place on the shown map where a hovered or kept vendor stands.
MiniTweakerVendorPinMixin = CreateFromMixins(MapCanvasPinMixin)

function MiniTweakerVendorPinMixin:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
    self:SetScalingLimits(1, 1.0, 1.2)
    self.Texture:SetTexture(PIN_ICON)
end

function MiniTweakerVendorPinMixin:OnAcquired(spot)
    self.vendor = spot.vendor
    self:SetPosition(spot.x, spot.y)
    -- A dot on a walking vendor's route, or the money bag.
    if spot.dot then
        self:SetSize(ROUTE_DOT_SIZE, ROUTE_DOT_SIZE)
        self.Texture:SetColorTexture(ROUTE_DOT_COLOR[1], ROUTE_DOT_COLOR[2], ROUTE_DOT_COLOR[3], 1)
    else
        self:SetSize(PIN_SIZE, PIN_SIZE)
        self.Texture:SetTexture(PIN_ICON)
    end
    -- While a vendor in the list is pointed at, the other vendors' pins are dimmed, so its
    -- own pin stands out.
    self:SetAlpha(hoveredVendor and hoveredVendor ~= spot.vendor and 0.35 or 1)
end

function MiniTweakerVendorPinMixin:OnMouseEnter()
    SetTooltipOwner(self)
    AddVendorTooltip(self.vendor)
    GameTooltip:Show()
end

function MiniTweakerVendorPinMixin:OnMouseLeave()
    GameTooltip:Hide()
end

local function RefreshPins()
    if vendorProvider and vendorProvider:GetMap() then
        vendorProvider:RefreshAllData()
    end
end

local function SetupPins()
    vendorProvider = CreateFromMixins(MapCanvasDataProviderMixin)

    function vendorProvider:RemoveAllData()
        self:GetMap():RemoveAllPinsByTemplate("MiniTweakerVendorPinTemplate")
    end

    function vendorProvider:RefreshAllData()
        self:RemoveAllData()
        if ns.WaitForCombatEnd(self) then
            return
        end
        if not (window and window:IsShown()) then
            return
        end
        local mapID = self:GetMap():GetMapID()
        local shown = {}
        for id in pairs(MiniTweakerDB.pinnedVendors or {}) do
            if vendorsByID[id] then
                shown[vendorsByID[id]] = true
            end
        end
        if hoveredVendor then
            shown[hoveredVendor] = true
        end
        for vendor in pairs(shown) do
            local dots = GetRouteDots(vendor)
            for _, spawn in ipairs(vendor.spawns) do
                -- Placed here too, in case the maps were not ready when the list was read.
                PlaceOnMap(spawn)
                if spawn.mapID == mapID and spawn.x then
                    self:GetMap():AcquirePin("MiniTweakerVendorPinTemplate",
                        { vendor = vendor, x = spawn.x, y = spawn.y, dot = dots[spawn] })
                end
            end
        end
    end

    WorldMapFrame:AddDataProvider(vendorProvider)
end

-- The kept vendors on the minimap too, while "Show selected vendors on the minimap" is ticked
-- (MiniTweakerDB.vendorsOnMinimap). Each pin is placed from the vendor's place in the world
-- and the player's, and follows the minimap's zoom, indoors and outdoors, and a rotating
-- minimap. Vendors outside the minimap's edge are not shown. Pointing at a pin shows the
-- same tooltip as on the world map.

-- How many yards the minimap shows across at each zoom level, for game versions without
-- C_Minimap.GetViewRadius.
local MINIMAP_YARDS = {
    indoor = { [0] = 300, 240, 180, 120, 80, 50 },
    outdoor = { [0] = 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3 },
}
local MINIMAP_UPDATE_INTERVAL = 0.05
local MINIMAP_PIN_SIZE = 14

local minimapPins = {}
-- Each kept vendor's places in the world: { vendor, instance, wx, wy }.
local minimapPlaces = {}
-- A place in the world for each place on a map, worked out once; kept apart from the
-- places themselves, as learned places are saved with the addon's data.
local worldPlaces = setmetatable({}, { __mode = "k" })
local minimapIndoors = false
local checkingIndoors = false
local minimapFrame

local function GetWorldPlace(spawn)
    local place = worldPlaces[spawn]
    if place == nil then
        place = false
        local instance = GetContinent(spawn.mapID)
        if instance and spawn.wx then
            place = { instance, spawn.wx, spawn.wy }
        elseif spawn.x then
            local continentID, position = C_Map.GetWorldPosFromMapPos(spawn.mapID, CreateVector2D(spawn.x, spawn.y))
            if continentID and position then
                local wx, wy = position:GetXY()
                place = { continentID, wx, wy }
            end
        end
        worldPlaces[spawn] = place
    end
    return place or nil
end

local function GatherMinimapPlaces()
    wipe(minimapPlaces)
    for id in pairs(MiniTweakerDB.pinnedVendors or {}) do
        local vendor = vendorsByID[id]
        if vendor then
            -- A walking vendor's route dots are left out; its money bag is shown.
            local dots = GetRouteDots(vendor)
            for _, spawn in ipairs(vendor.spawns) do
                local place = not dots[spawn] and GetWorldPlace(spawn)
                if place then
                    table.insert(minimapPlaces, { vendor, place[1], place[2], place[3] })
                end
            end
        end
    end
    minimapPlacesOutdated = false
end

-- Whether the minimap is in its indoor mode: the game has no call for it, so the zoom is
-- changed for a moment and compared with the saved outdoor zoom, as other map addons do.
local function CheckMinimapIndoors()
    if checkingIndoors then
        return
    end
    checkingIndoors = true
    local zoom = Minimap:GetZoom()
    if GetCVar("minimapZoom") == GetCVar("minimapInsideZoom") then
        Minimap:SetZoom(zoom < 2 and zoom + 1 or zoom - 1)
    end
    minimapIndoors = tonumber(GetCVar("minimapZoom")) ~= Minimap:GetZoom()
    Minimap:SetZoom(zoom)
    checkingIndoors = false
end

-- How many yards from the player to the minimap's edge.
local function GetMinimapRadius()
    if C_Minimap and C_Minimap.GetViewRadius then
        return C_Minimap.GetViewRadius()
    end
    local yards = MINIMAP_YARDS[minimapIndoors and "indoor" or "outdoor"]
    return (yards[Minimap:GetZoom()] or yards[0]) / 2
end

local function GetMinimapPin(index)
    local pin = minimapPins[index]
    if pin then
        return pin
    end
    pin = CreateFrame("Button", nil, Minimap)
    pin:SetSize(MINIMAP_PIN_SIZE, MINIMAP_PIN_SIZE)
    pin:SetFrameLevel(Minimap:GetFrameLevel() + 5)
    local texture = pin:CreateTexture(nil, "OVERLAY")
    texture:SetAllPoints()
    texture:SetTexture(PIN_ICON)
    pin:SetScript("OnEnter", function(self)
        SetTooltipOwner(self)
        AddVendorTooltip(self.vendor)
        GameTooltip:Show()
    end)
    pin:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    minimapPins[index] = pin
    return pin
end

local function HideMinimapPins(from)
    for index = from, #minimapPins do
        minimapPins[index]:Hide()
    end
end

local function UpdateMinimapPins()
    if minimapPlacesOutdated then
        GatherMinimapPlaces()
    end
    -- UnitPosition gives the world's x and y in the same order as C_Map's world positions and
    -- the places in data/vendors.lua.
    local playerX, playerY, _, playerInstance = UnitPosition("player")
    if not playerX or #minimapPlaces == 0 then
        HideMinimapPins(1)
        return
    end
    local radius = GetMinimapRadius()
    local width, height = Minimap:GetWidth(), Minimap:GetHeight()
    local square = _G.GetMinimapShape and _G.GetMinimapShape() == "SQUARE"
    local facing = GetCVar("rotateMinimap") == "1" and GetPlayerFacing() or nil
    local count = 0
    for _, place in ipairs(minimapPlaces) do
        if place[2] == playerInstance then
            -- Yards to the right (east) and up (north) of the player. The world's x grows to
            -- the north and its y to the west.
            local right = playerY - place[4]
            local up = place[3] - playerX
            if facing then
                -- Turned with the minimap, so the way the player faces is up.
                local cosFacing, sinFacing = math.cos(facing), math.sin(facing)
                right, up = right * cosFacing + up * sinFacing, up * cosFacing - right * sinFacing
            end
            local inside
            if square then
                inside = math.abs(right) <= radius and math.abs(up) <= radius
            else
                inside = right * right + up * up <= radius * radius
            end
            if inside then
                count = count + 1
                local pin = GetMinimapPin(count)
                pin.vendor = place[1]
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", Minimap, "CENTER", right / radius * width / 2, up / radius * height / 2)
                pin:Show()
            end
        end
    end
    HideMinimapPins(count + 1)
end

-- Starts or stops the minimap pins after the option is changed.
function ns.UpdateVendorMinimap()
    if not minimapFrame then
        return
    end
    minimapPlacesOutdated = true
    if MiniTweakerDB.vendorsOnMinimap then
        minimapFrame:Show()
        UpdateMinimapPins()
    else
        minimapFrame:Hide()
        HideMinimapPins(1)
    end
end

local function SetupMinimapPins()
    minimapFrame = CreateFrame("Frame")
    minimapFrame:Hide()
    local elapsedSince = 0
    minimapFrame:SetScript("OnUpdate", function(_, elapsed)
        elapsedSince = elapsedSince + elapsed
        if elapsedSince >= MINIMAP_UPDATE_INTERVAL then
            elapsedSince = 0
            UpdateMinimapPins()
        end
    end)
    if not (C_Minimap and C_Minimap.GetViewRadius) then
        minimapFrame:RegisterEvent("MINIMAP_UPDATE_ZOOM")
        minimapFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
        minimapFrame:RegisterEvent("ZONE_CHANGED")
        minimapFrame:RegisterEvent("ZONE_CHANGED_INDOORS")
        minimapFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
        minimapFrame:SetScript("OnEvent", CheckMinimapIndoors)
        CheckMinimapIndoors()
    end
    ns.UpdateVendorMinimap()
end

-- A window of its own, not part of the map, in a layer above the map and the quest log, so
-- neither can cover it: the game's default window frame without the round picture in its
-- corner, with a solid background so nothing behind it shows through, moved by dragging it.
-- The windows are scaled so their text gets the chosen size; their buttons, rows and width
-- follow the text.
local function GetTextScale()
    return ns.GetTextScale(MiniTweakerDB.vendorTextSize)
end

local function CreateStyledWindow(width)
    local frame = ns.CreateStyledWindow(width)
    frame:SetScale(GetTextScale())
    ns.AddMovingFade(frame)
    return frame
end

-- The window with what a vendor sells, opened with the button on the vendor's row, beside the
-- vendor list. Each item with its icon, name and price; pointing at one shows the item.
local ITEM_WINDOW_WIDTH = 520
local ITEM_ROW_HEIGHT = 22
local itemWindow

local function GetItemIconTexture(itemID)
    if C_Item and C_Item.GetItemIconByID then
        return C_Item.GetItemIconByID(itemID)
    end
    return GetItemIcon and GetItemIcon(itemID)
end

local function GetItemRow(index)
    local row = itemWindow.rows[index]
    if row then
        return row
    end
    row = CreateFrame("Button", nil, itemWindow.content)
    row:SetSize(ITEM_WINDOW_WIDTH - PADDING * 2 - 24, ITEM_ROW_HEIGHT)
    row:SetPoint("TOPLEFT", itemWindow.content, "TOPLEFT", 0, -(index - 1) * ITEM_ROW_HEIGHT)
    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.1)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ITEM_ROW_HEIGHT - 4, ITEM_ROW_HEIGHT - 4)
    row.icon:SetPoint("LEFT", 2, 0)
    row.price = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.price:SetPoint("RIGHT", -4, 0)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 4, 0)
    row.name:SetPoint("RIGHT", row.price, "LEFT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row:SetScript("OnEnter", function(self)
        SetTooltipOwner(self)
        GameTooltip:SetItemByID(self.itemID)
        if self.limited then
            GameTooltip:AddLine(L["The vendor has only a few; they come back later."], 0.85, 0.85, 0.85, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    itemWindow.rows[index] = row
    return row
end

local function CreateItemWindow()
    itemWindow = CreateStyledWindow(ITEM_WINDOW_WIDTH)
    -- A layer above the vendor list, so the list's buttons never show through it.
    itemWindow:SetFrameStrata("DIALOG")
    -- Its place is kept when it has been moved.
    itemWindow:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        -- In screen units, so the place stays when the text size changes the window's scale.
        MiniTweakerDB.vendorItemsPlace = { x = self:GetLeft() * self:GetScale(), y = self:GetTop() * self:GetScale() }
    end)
    itemWindow.rows = {}
    local scroll = CreateFrame("ScrollFrame", "MiniTweakerVendorItemsScroll", itemWindow, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", PADDING, -32)
    scroll:SetPoint("BOTTOMRIGHT", -PADDING - 22, PADDING)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(ITEM_WINDOW_WIDTH - PADDING * 2 - 24, 1)
    scroll:SetScrollChild(content)
    itemWindow.scroll = scroll
    itemWindow.content = content
    local empty = itemWindow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    empty:SetPoint("TOPLEFT", PADDING + 4, -36)
    empty:SetPoint("RIGHT", -PADDING - 24, 0)
    empty:SetJustifyH("LEFT")
    empty:SetTextColor(0.85, 0.85, 0.85)
    empty:SetText(L["What this vendor sells is not known yet. Open the vendor to add it."])
    itemWindow.empty = empty
end

-- Where it was moved to, otherwise beside the vendor list: to the right when there is room,
-- else to the left. Always kept inside the screen, also when the screen has become smaller
-- since it was moved.
local function PlaceItemWindow()
    -- Worked out in screen units, as the windows are scaled by the text size.
    local scale, listScale = itemWindow:GetScale(), window:GetScale()
    local screenWidth, screenHeight = UIParent:GetWidth(), UIParent:GetHeight()
    local width, height = itemWindow:GetWidth() * scale, itemWindow:GetHeight() * scale
    local x, y
    local place = MiniTweakerDB.vendorItemsPlace
    if place then
        x, y = place.x, place.y
    else
        local left = (window:GetLeft() or 0) * listScale
        local top = window:GetTop() and window:GetTop() * listScale or screenHeight
        local right = (window:GetRight() or 0) * listScale
        if right + 2 + width <= screenWidth then
            x = right + 2
        else
            x = left - 2 - width
        end
        y = top
    end
    x = math.max(0, math.min(x, screenWidth - width))
    y = math.max(height, math.min(y, screenHeight))
    itemWindow:ClearAllPoints()
    itemWindow:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end

-- Shows what a vendor sells, or closes the window again when it already shows that vendor.
local function ToggleVendorItems(vendor)
    if not itemWindow then
        CreateItemWindow()
    end
    if itemWindow:IsShown() and itemWindow.vendor == vendor then
        itemWindow:Hide()
        return
    end
    itemWindow.vendor = vendor
    SetWindowTitle(itemWindow, vendor.name)
    local items = GetSortedVendorItems(vendor.id) or {}
    for index, entry in ipairs(items) do
        local row = GetItemRow(index)
        row.itemID = entry[1]
        row.limited = entry[3]
        row.icon:SetTexture(GetItemIconTexture(entry[1]))
        local name = ColorItemName(entry[1])
        if entry[3] then
            name = name .. " |cffd9d9d9" .. L["(limited, comes back)"] .. "|r"
        end
        row.name:SetText(name)
        row.price:SetText(entry[2] and entry[2] > 0 and FormatPrice(entry[2]) or "")
        row:Show()
    end
    for index = #items + 1, #itemWindow.rows do
        itemWindow.rows[index]:Hide()
    end
    itemWindow.content:SetHeight(math.max(#items * ITEM_ROW_HEIGHT, 1))
    itemWindow.empty:SetShown(#items == 0)
    itemWindow.scroll:SetVerticalScroll(0)
    itemWindow:SetHeight(window:GetHeight())
    if not itemWindow:IsShown() then
        PlaceItemWindow()
    end
    itemWindow:Show()
end

-- The window's rows, made when first needed and used again.
local function GetRow(index)
    local row = window.rows[index]
    if row then
        return row
    end
    row = CreateFrame("Button", nil, window.content)
    row:SetSize(WINDOW_WIDTH - PADDING * 2 - 24, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", window.content, "TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)

    -- Shown behind a row whose spot is kept on the map.
    local kept = row:CreateTexture(nil, "BACKGROUND")
    kept:SetAllPoints()
    kept:SetColorTexture(1, 0.82, 0, 0.2)
    row.kept = kept

    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.1)

    -- The button at the far right of the row that opens the window with what the vendor sells.
    local itemsButton = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    itemsButton:SetSize(52, 20)
    itemsButton:SetPoint("RIGHT", -2, 0)
    itemsButton:SetText(L["Items"])
    itemsButton:SetScript("OnClick", function()
        ToggleVendorItems(row.vendor)
    end)
    itemsButton:SetScript("OnEnter", function(self)
        SetTooltipOwner(self)
        GameTooltip:AddLine(L["Show what this vendor sells"], 1, 1, 1)
        GameTooltip:Show()
    end)
    itemsButton:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    local name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    name:SetPoint("TOPLEFT", 4, -3)
    name:SetPoint("RIGHT", itemsButton, "LEFT", -4, 0)
    name:SetJustifyH("LEFT")
    name:SetTextColor(1, 0.82, 0)
    row.name = name

    local title = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    title:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -2)
    title:SetPoint("RIGHT", itemsButton, "LEFT", -4, 0)
    title:SetJustifyH("LEFT")
    title:SetTextColor(0.85, 0.85, 0.85)
    row.title = title

    row:SetScript("OnEnter", function(self)
        hoveredVendor = self.vendor
        RefreshPins()
        SetTooltipOwner(self)
        AddVendorTooltip(self.vendor, self.entry.zone)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function()
        hoveredVendor = nil
        RefreshPins()
        GameTooltip:Hide()
    end)
    row:SetScript("OnClick", function(self)
        local vendor = self.vendor
        -- A vendor found in another zone: that zone's map opens with the vendor marked.
        if self.entry.mapID ~= WorldMapFrame:GetMapID() then
            WorldMapFrame:SetMapID(self.entry.mapID)
            SetPinned(vendor, true)
            ns.UpdateVendorList()
            return
        end
        SetPinned(vendor, not IsPinned(vendor))
        self.kept:SetShown(IsPinned(vendor))
        RefreshPins()
    end)
    window.rows[index] = row
    return row
end

-- The small map window's height on the screen, measured when the map is not maximised.
local smallMapHeight

-- Where the window was moved to, or until it is moved: beside the map window when there is
-- room on the screen to its right, otherwise inside the
-- map along its right edge, below the round map button. The window is not part of the map,
-- so sizes on the map are turned into the window's own units first.
local function PlaceWindow()
    local container = WorldMapFrame.ScrollContainer
    local toWindow = container:GetEffectiveScale() / window:GetEffectiveScale()
    -- As tall as the small map window beside the map and where it was moved to, also when the
    -- map is maximised; inside the map it is kept lower, so it covers less of the map.
    local maximized = WorldMapFrame.IsMaximized and WorldMapFrame:IsMaximized()
    if not maximized then
        smallMapHeight = WorldMapFrame:GetHeight() * WorldMapFrame:GetEffectiveScale()
    end
    if smallMapHeight then
        window:SetHeight(smallMapHeight / window:GetEffectiveScale())
    else
        -- Maximised since login, so the small map has not been measured yet.
        window:SetHeight(WINDOW_MAX_HEIGHT / window:GetScale())
    end
    window:ClearAllPoints()
    -- Where it was moved to, when it has been moved.
    local place = MiniTweakerDB.vendorListPlace
    if place then
        window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", place.x / window:GetScale(), place.y / window:GetScale())
        return
    end
    -- Measured on the whole map window, as the quest log may lie to the right of the map
    -- picture.
    local mapRight = WorldMapFrame:GetRight()
    local screenRight = UIParent:GetRight() * UIParent:GetEffectiveScale() / window:GetEffectiveScale()
    if mapRight and screenRight
        and mapRight * WorldMapFrame:GetEffectiveScale() / window:GetEffectiveScale() + 4 + WINDOW_WIDTH <= screenRight then
        -- Level with the top of the map window.
        window:SetPoint("TOPLEFT", WorldMapFrame, "TOPRIGHT", 4, 0)
    else
        -- The highest it may be on the screen, whatever the text size.
        local maxHeight = WINDOW_MAX_HEIGHT / window:GetScale()
        window:SetHeight(math.min(maxHeight, container:GetHeight() * toWindow + INSIDE_OFFSET_Y - PADDING))
        window:SetPoint("TOPRIGHT", container, "TOPRIGHT", -PADDING, INSIDE_OFFSET_Y)
    end
end

-- Gives both windows the chosen text size.
function ns.ApplyVendorTextSize()
    local scale = GetTextScale()
    if itemWindow then
        itemWindow:SetScale(scale)
    end
    if window then
        window:SetScale(scale)
        ns.UpdateVendorList()
    end
    if itemWindow and itemWindow:IsShown() then
        itemWindow:SetHeight(window:GetHeight())
        PlaceItemWindow()
    end
end

-- A checkbox with its label to the right of it, below the selector at the given offset; the
-- label can be clicked too. onClick gets whether it is ticked now.
local function CreateHeaderCheckbox(selector, offsetY, onClick, offsetX)
    local checkbox = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
    checkbox:SetSize(22, 22)
    checkbox:SetPoint("TOPLEFT", selector, "BOTTOMLEFT", -2 + (offsetX or 0), offsetY)
    checkbox.label = checkbox:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    checkbox.label:SetPoint("LEFT", checkbox, "RIGHT", 2, 0)
    checkbox:SetScript("OnClick", function(self)
        onClick(self:GetChecked() and true or false)
    end)
    return checkbox
end

local function SetCheckboxLabel(checkbox, text)
    checkbox.label:SetText(text)
    checkbox:SetHitRectInsets(0, -checkbox.label:GetStringWidth() - 4, 0, 0)
end

-- Fills the list with the shown zone's vendors, or the vendors found by the search, of the
-- chosen kind.
local function UpdateList()
    local mapID = WorldMapFrame:GetMapID()
    local entries = GetEntries(mapID)
    local kinds = GetKinds(entries)
    if selectedKind ~= ALL_KINDS and not tContains(kinds, selectedKind) then
        selectedKind = ALL_KINDS
    end
    window.kinds = kinds
    window.otherFaction:SetChecked(MiniTweakerDB.vendorsOtherFaction and true or false)
    window.onMinimap:SetChecked(MiniTweakerDB.vendorsOnMinimap and true or false)
    -- Named after the other faction, as Show Horde vendors for an Alliance player.
    local otherName = UnitFactionGroup("player") == "Horde" and FACTION_ALLIANCE or FACTION_HORDE
    SetCheckboxLabel(window.otherFaction, L["Show %s vendors"]:format(otherName))
    window.selector.Text:SetText(selectedKind)

    local count = 0
    -- The vendors in the list, once each, for Select all.
    local listed, allPinned = {}, true
    for _, entry in ipairs(entries) do
        local vendor = entry.vendor
        if selectedKind == ALL_KINDS or vendor.title == selectedKind then
            if not tContains(listed, vendor) then
                table.insert(listed, vendor)
                allPinned = allPinned and IsPinned(vendor) and true or false
            end
            count = count + 1
            local row = GetRow(count)
            row.vendor = vendor
            row.entry = entry
            row.name:SetText(vendor.name)
            row.name:SetTextColor(GetVendorColor(vendor))
            if entry.zone then
                -- Where it is, and the first item it sells that matches, or its title when
                -- it was found by its name.
                local what = entry.firstMatch and ColorItemName(entry.firstMatch[1]) or entry.vendor.title
                row.title:SetText(what and (entry.zone .. " - " .. what) or entry.zone)
            else
                row.title:SetText(vendor.title or "")
            end
            row.kept:SetShown(IsPinned(vendor))
            row:Show()
        end
    end
    for index = count + 1, #window.rows do
        window.rows[index]:Hide()
    end
    window.listedVendors = listed
    window.selectAll:SetChecked(#listed > 0 and allPinned)
    window.selectAll:SetEnabled(#listed > 0)
    window.content:SetHeight(math.max(count * ROW_HEIGHT, 1))
    window.empty:SetText(searchText == "" and L["No vendors in this zone."] or L["No vendors or items by that name."])
    window.empty:SetShown(count == 0)
    -- Back to the top only when the list shows something else, not after a click.
    local key = (searchText == "" and tostring(mapID) or searchText) .. "|" .. selectedKind
    if key ~= listKey then
        listKey = key
        window.scroll:SetVerticalScroll(0)
    end
end

-- Shows the window on zone maps while the Vendors checkbox is ticked.
function ns.UpdateVendorList()
    if not window then
        return
    end
    local mapID = WorldMapFrame:GetMapID()
    if mapID ~= shownMapID then
        shownMapID = mapID
        hoveredVendor = nil
    end
    local mapInfo = mapID and C_Map.GetMapInfo(mapID)
    local isZone = mapInfo and (mapInfo.mapType == Enum.UIMapType.Zone or mapInfo.mapType == Enum.UIMapType.City)
    window:SetShown(WorldMapFrame:IsShown() and IsWindowWanted() and isZone or false)
    if window:IsShown() then
        PlaceWindow()
        UpdateList()
    end
    RefreshPins()
end

local function OpenKindMenu(button)
    MenuUtil.CreateContextMenu(button, function(_, root)
        local function AddKind(kind)
            root:CreateRadio(kind, function()
                return selectedKind == kind
            end, function()
                selectedKind = kind
                UpdateList()
            end)
        end
        AddKind(ALL_KINDS)
        for _, kind in ipairs(window.kinds or {}) do
            AddKind(kind)
        end
    end)
end

local function CreateWindow()
    window = CreateStyledWindow(WINDOW_WIDTH)
    SetWindowTitle(window, L["Vendors"])
    -- Aa at the left of the title bar opens a menu with the text sizes, the same choice as on
    -- the World map options page.
    ns.CreateTextSizeButton(window, L["Choose the size of the text in the Vendors window."], function()
        return MiniTweakerDB.vendorTextSize
    end, function(value)
        ns.SetOption("vendorTextSize", value)
    end)
    -- Its place is kept when it has been moved.
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        -- In screen units, so the place stays when the text size changes the window's scale.
        MiniTweakerDB.vendorListPlace = { x = self:GetLeft() * self:GetScale(), y = self:GetTop() * self:GetScale() }
        PlaceWindow()
    end)
    window.rows = {}

    -- The frame's own close button turns Vendors off.
    window.CloseButton:SetScript("OnClick", function()
        MiniTweakerDB.vendorListOnMap = false
        ns.UpdateVendorList()
        ForeverMapToggles.Update()
    end)

    -- The selector: a button that opens a menu of the kinds of vendor in the zone.
    local selector = CreateFrame("Button", nil, window, "BackdropTemplate")
    selector:SetHeight(20)
    selector:SetPoint("TOPLEFT", PADDING, -32)
    selector:SetPoint("RIGHT", window, "RIGHT", -PADDING, 0)
    selector:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    selector:SetBackdropColor(0.05, 0.05, 0.05, 1)
    selector:SetBackdropBorderColor(0.6, 0.5, 0.25)
    local selectorText = selector:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    selectorText:SetPoint("LEFT", 6, 0)
    selectorText:SetPoint("RIGHT", -20, 0)
    selectorText:SetJustifyH("LEFT")
    selectorText:SetTextColor(1, 1, 1)
    selector.Text = selectorText
    local arrow = selector:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    arrow:SetSize(18, 18)
    arrow:SetPoint("RIGHT", -1, 0)
    local selectorHighlight = selector:CreateTexture(nil, "HIGHLIGHT")
    selectorHighlight:SetPoint("TOPLEFT", 1, -1)
    selectorHighlight:SetPoint("BOTTOMRIGHT", -1, 1)
    selectorHighlight:SetColorTexture(1, 1, 1, 0.1)
    selector:SetScript("OnClick", OpenKindMenu)
    window.selector = selector

    -- The search field: finds the vendors in every zone with that name or that sell an item by that name.
    local ok, search = pcall(CreateFrame, "EditBox", nil, window, "SearchBoxTemplate")
    if not ok then
        search = CreateFrame("EditBox", nil, window, "InputBoxTemplate")
    end
    search:SetHeight(20)
    search:SetPoint("TOPLEFT", selector, "BOTTOMLEFT", 6, -4)
    search:SetPoint("RIGHT", window, "RIGHT", -PADDING, 0)
    search:SetAutoFocus(false)
    if search.Instructions then
        search.Instructions:SetText(L["Search for an item or vendor"])
    end
    search:HookScript("OnTextChanged", function(self)
        local text = strtrim(self:GetText() or ""):lower()
        local newSearch = #text >= SEARCH_MIN_LENGTH and text or ""
        if newSearch ~= searchText then
            searchText = newSearch
            UpdateList()
        end
    end)
    search:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
    end)
    search:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
    end)
    window.search = search

    -- Show Horde or Alliance vendors, the same choice as on the World map options page.
    window.otherFaction = CreateHeaderCheckbox(selector, -26, function(checked)
        ns.SetOption("vendorsOtherFaction", checked)
    end)
    -- Show on minimap, on the same line as Show Horde or Alliance vendors: the selected vendors
    -- on the minimap too, the same choice as on the World map options page.
    window.onMinimap = CreateHeaderCheckbox(selector, -26, function(checked)
        ns.SetOption("vendorsOnMinimap", checked)
    end, SHOW_ON_MINIMAP_OFFSET_X)
    SetCheckboxLabel(window.onMinimap, L["Show on minimap"])
    -- Select all, below them: keeps the spots of all the vendors in the list on the map, or
    -- none of them.
    window.selectAll = CreateHeaderCheckbox(selector, -50, function(checked)
        for _, vendor in ipairs(window.listedVendors or {}) do
            SetPinned(vendor, checked)
        end
        UpdateList()
        RefreshPins()
    end)
    SetCheckboxLabel(window.selectAll, L["Select all"])

    -- Shift and click on an item, in the bags, a vendor's list or the chat, puts its name in
    -- the search field while the field has the cursor, as in the auction house. The game
    -- passes such a click on as a link to insert; the call is under ChatFrameUtil in newer
    -- game versions and a global in older ones, so whichever is there is followed.
    -- When the click put the name in the field; the game still opens its window for buying a
    -- number of an item from a vendor after such a click, which is closed again at once.
    local insertedAt
    local function InsertItemName(link)
        if search:HasFocus() and type(link) == "string" then
            local name = link:match("|Hitem:.-|h%[(.-)%]|h")
            if name then
                search:SetText(name)
                search:SetCursorPosition(#name)
                insertedAt = GetTime()
            end
        end
    end
    local function CloseStackSplit()
        if insertedAt == GetTime() and StackSplitFrame then
            StackSplitFrame:Hide()
        end
    end
    if StackSplitFrame and StackSplitFrame.OpenStackSplitFrame then
        hooksecurefunc(StackSplitFrame, "OpenStackSplitFrame", CloseStackSplit)
    end
    if OpenStackSplitFrame then
        hooksecurefunc("OpenStackSplitFrame", CloseStackSplit)
    end
    if ChatFrameUtil and ChatFrameUtil.InsertLink then
        hooksecurefunc(ChatFrameUtil, "InsertLink", InsertItemName)
    end
    if ChatEdit_InsertLink then
        hooksecurefunc("ChatEdit_InsertLink", InsertItemName)
    end
    -- In a game version with neither, the click on the item itself is followed.
    if not (ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink) and HandleModifiedItemClick then
        hooksecurefunc("HandleModifiedItemClick", function(link)
            if IsModifiedClick("CHATLINK") then
                InsertItemName(link)
            end
        end)
    end

    -- The list, with a scroll bar when it is longer than the window.
    local scroll = CreateFrame("ScrollFrame", "MiniTweakerVendorListScroll", window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", PADDING, -HEADER_HEIGHT - 4)
    scroll:SetPoint("BOTTOMRIGHT", -PADDING - 22, PADDING)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WINDOW_WIDTH - PADDING * 2 - 24, 1)
    scroll:SetScrollChild(content)
    window.scroll = scroll
    window.content = content

    local empty = window:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    empty:SetPoint("TOPLEFT", PADDING + 4, -HEADER_HEIGHT - 8)
    empty:SetPoint("RIGHT", -PADDING - 24, 0)
    empty:SetJustifyH("LEFT")
    empty:SetTextColor(0.85, 0.85, 0.85)
    empty:SetText(L["No vendors in this zone."])
    window.empty = empty
end

-- Vendors that are missing from data/vendors.lua are learned in the game: when a vendor is
-- opened, or with /mtw vendor add while an NPC is the target. They are kept in
-- MiniTweakerDB.learnedVendors by NPC ID, in the same form as the list, with the place
-- where the player stood, as the game gives no position for an NPC.

-- True when the game hides the value from addons (a secret value, such as an NPC's GUID in
-- some places); it cannot be read then.
local function IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

-- The NPC ID in a creature's GUID, or nil when the unit is not a creature. The second value
-- is true when the game hides the GUID from addons.
local function GetNpcID(unit)
    local guid = UnitGUID(unit)
    if not guid then
        return nil
    end
    if IsSecret(guid) then
        return nil, true
    end
    local unitType, _, _, _, _, id = strsplit("-", guid)
    if unitType ~= "Creature" then
        return nil
    end
    return tonumber(id)
end

-- The title under an NPC's name, such as Trade Supplies, read from its tooltip, as the game
-- has no call for it. The line after the name is the title, unless it is the level line.
local scanTooltip
local function GetNpcTitle(unit)
    if not scanTooltip then
        scanTooltip = CreateFrame("GameTooltip", "MiniTweakerVendorScanTooltip", nil, "GameTooltipTemplate")
    end
    scanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
    scanTooltip:SetUnit(unit)
    local line = _G["MiniTweakerVendorScanTooltipTextLeft2"]
    local text = line and line:GetText()
    scanTooltip:Hide()
    if not text or IsSecret(text) or text:find("^" .. LEVEL) then
        return nil
    end
    return (text:gsub("^<(.*)>$", "%1"))
end

-- Learns a unit as a vendor where the player stands. Returns what happened, for the message.
local function LearnVendor(unit)
    local id, hidden = GetNpcID(unit)
    if hidden or IsSecret(UnitName(unit)) then
        return "hidden"
    end
    if not id then
        return "not an NPC"
    end
    local mapID = C_Map.GetBestMapForUnit("player")
    local position = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
    if not position then
        return "no map here"
    end
    local x, y = position:GetXY()
    local known = vendorsByID[id]
    if known then
        for _, spawn in ipairs(known.spawns) do
            if spawn.mapID == mapID then
                return "known"
            end
        end
    end
    local learned = MiniTweakerDB.learnedVendors or {}
    MiniTweakerDB.learnedVendors = learned
    local spawn = { mapID = mapID, x = math.floor(x * 1000 + 0.5) / 1000, y = math.floor(y * 1000 + 0.5) / 1000 }
    local vendor = known
    if not vendor then
        local faction = UnitFactionGroup(unit)
        vendor = {
            id = id,
            name = UnitName(unit),
            title = GetNpcTitle(unit),
            faction = faction and faction:lower() or nil,
            spawns = { spawn },
        }
        learned[id] = vendor
    else
        table.insert(vendor.spawns, spawn)
        -- A vendor from the list met on a map the list does not have it on: only the new
        -- place is kept in the saved data.
        local saved = learned[id]
        if not saved then
            learned[id] = { id = id, name = vendor.name, title = vendor.title, faction = vendor.faction, spawns = { spawn } }
        elseif saved ~= vendor then
            table.insert(saved.spawns, spawn)
        end
    end
    IndexVendor(vendor)
    SortByName(vendorsByMap[mapID])
    ns.UpdateVendorList()
    return "learned", vendor
end

local function PrintLearned(vendor)
    print(L["Mini Tweaker: %s%s added to the vendor list."]:format(vendor.name,
        vendor.title and (" <" .. vendor.title .. ">") or ""))
end

-- /mtw vendor add: adds the target as a vendor where the player stands.
function ns.AddTargetVendor()
    if not UnitExists("target") then
        print(L["Mini Tweaker: target the vendor first, then type /mtw vendor add."])
        return
    end
    local result, vendor = LearnVendor("target")
    if result == "learned" then
        PrintLearned(vendor)
    elseif result == "known" then
        print(L["Mini Tweaker: %s is already on the vendor list."]:format(UnitName("target")))
    elseif result == "not an NPC" then
        print(L["Mini Tweaker: the target is not an NPC."])
    elseif result == "hidden" then
        print(L["Mini Tweaker: the game hides this NPC from addons here, so it cannot be added."])
    else
        print(L["Mini Tweaker: vendors cannot be added here, as this place has no map."])
    end
end

local function RemoveFromList(list, item)
    for index = #list, 1, -1 do
        if list[index] == item then
            table.remove(list, index)
        end
    end
end

local function StandsOnMap(vendor, mapID)
    for _, spawn in ipairs(vendor.spawns) do
        if spawn.mapID == mapID then
            return true
        end
    end
    return false
end

-- /mtw vendor remove: removes what was learned about the target, on every map. Vendors from
-- data/vendors.lua keep the places the list gives them.
function ns.RemoveTargetVendor()
    if not UnitExists("target") then
        print(L["Mini Tweaker: target the vendor first, then type /mtw vendor remove."])
        return
    end
    local id, hidden = GetNpcID("target")
    if hidden or IsSecret(UnitName("target")) then
        print(L["Mini Tweaker: the game hides this NPC from addons here, so it cannot be removed."])
        return
    end
    local learned = MiniTweakerDB.learnedVendors or {}
    local saved = id and learned[id]
    if not saved then
        print(L["Mini Tweaker: %s has not been added to the vendor list, so there is nothing to remove."]:format(
            UnitName("target")))
        return
    end
    local vendor = vendorsByID[id]
    if not vendor then
        learned[id] = nil
        return
    end
    if vendor == saved then
        -- Learned only: off every map.
        for _, list in pairs(vendorsByMap) do
            RemoveFromList(list, vendor)
        end
        vendorsByID[id] = nil
    else
        -- From the list, learned on more maps: the learned places are the same tables in
        -- both, so they can be found again.
        for _, spawn in ipairs(saved.spawns) do
            RemoveFromList(vendor.spawns, spawn)
            if not StandsOnMap(vendor, spawn.mapID) and vendorsByMap[spawn.mapID] then
                RemoveFromList(vendorsByMap[spawn.mapID], vendor)
            end
        end
    end
    learned[id] = nil
    SetPinned(vendor, false)
    ns.UpdateVendorList()
    print(L["Mini Tweaker: %s removed from the vendor list."]:format(saved.name))
end

-- What the open vendor sells, read from the vendor's own list of items and kept in
-- MiniTweakerDB.scannedVendorItems by NPC ID, with each item's name and quality in
-- MiniTweakerDB.scannedItems. Items not yet known to the game have no link until it has
-- loaded them; the scan runs again when the list is updated.
local function ScanMerchantItems()
    local vendorID = GetNpcID("npc")
    local count = GetMerchantNumItems and GetMerchantNumItems() or 0
    if not vendorID or count == 0 then
        return
    end
    MiniTweakerDB.scannedVendorItems = MiniTweakerDB.scannedVendorItems or {}
    MiniTweakerDB.scannedItems = MiniTweakerDB.scannedItems or {}
    local items = {}
    for index = 1, count do
        local link = GetMerchantItemLink(index)
        local itemID = link and tonumber(link:match("item:(%d+)"))
        if itemID then
            local name, price, numAvailable
            if GetMerchantItemInfo then
                local _
                name, _, price, _, numAvailable = GetMerchantItemInfo(index)
            elseif C_MerchantFrame and C_MerchantFrame.GetItemInfo then
                local info = C_MerchantFrame.GetItemInfo(index)
                name, price, numAvailable = info and info.name, info and info.price, info and info.numAvailable
            end
            -- This game version has the item calls under C_Item; older ones as globals.
            local quality
            if C_Item and C_Item.GetItemQualityByID then
                quality = C_Item.GetItemQualityByID(itemID)
            elseif GetItemInfo then
                quality = select(3, GetItemInfo(link))
            end
            if name then
                MiniTweakerDB.scannedItems[itemID] = { name, quality or 1 }
                itemSearchNames[itemID] = nil
                table.insert(items, { itemID, price or 0, numAvailable and numAvailable >= 0 or nil })
            end
        end
    end
    -- An item the vendor has only a few of is gone from its list while it is sold out, and
    -- comes back later, so a limited item known before is kept when it is missing now.
    local scannedIDs = {}
    for _, entry in ipairs(items) do
        scannedIDs[entry[1]] = true
    end
    for _, entry in ipairs(GetVendorItems(vendorID) or {}) do
        if entry[3] and not scannedIDs[entry[1]] then
            table.insert(items, entry)
            scannedIDs[entry[1]] = true
        end
    end
    MiniTweakerDB.scannedVendorItems[vendorID] = items
    if window and window:IsShown() then
        UpdateList()
    end
end

local learnEvents = CreateFrame("Frame")
learnEvents:RegisterEvent("PLAYER_LOGIN")
learnEvents:RegisterEvent("MERCHANT_SHOW")
learnEvents:RegisterEvent("MERCHANT_UPDATE")
learnEvents:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        -- The vendors learned before, from the saved data.
        local learned = MiniTweakerDB and MiniTweakerDB.learnedVendors or {}
        for _, vendor in pairs(learned) do
            local listed = vendorsByID[vendor.id]
            if listed then
                -- A vendor from the list learned on a new map: its new places are added. A
                -- place on a map the list already has (a learned vendor moved into
                -- data/vendors.lua for a release) is left out, so it gets no second pin.
                for _, spawn in ipairs(vendor.spawns) do
                    if not StandsOnMap(listed, spawn.mapID) then
                        table.insert(listed.spawns, spawn)
                    end
                end
                vendor = listed
            end
            IndexVendor(vendor)
        end
        for _, list in pairs(vendorsByMap) do
            SortByName(list)
        end
    elseif event == "MERCHANT_SHOW" then
        local result, vendor = LearnVendor("npc")
        if result == "learned" then
            PrintLearned(vendor)
        end
        ScanMerchantItems()
    else
        ScanMerchantItems()
    end
end)

function ns.SetupVendorList()
    CreateWindow()
    SetupPins()
    SetupMinimapPins()
    hooksecurefunc(WorldMapFrame, "OnMapChanged", ns.UpdateVendorList)
    WorldMapFrame:HookScript("OnShow", ns.UpdateVendorList)
    -- The window closes with the map, and opens again with it while Vendors is ticked.
    WorldMapFrame:HookScript("OnHide", function()
        window:Hide()
    end)
    -- The window with a vendor's items closes with the vendor list.
    window:HookScript("OnHide", function()
        if itemWindow then
            itemWindow:Hide()
        end
    end)
    -- The map's size changes when it is made larger or smaller.
    WorldMapFrame.ScrollContainer:HookScript("OnSizeChanged", function()
        if window:IsShown() then
            PlaceWindow()
        end
    end)
    ns.UpdateVendorList()
end
