local _, ns = ...

-- Suggested levels for each zone, as Wowhead lists them for WoW Forever. This client
-- reports 0 for every zone, so the levels are kept here, keyed by the zone name the map
-- gives. Cities and sanctuaries have no entry. A zone with one number has the same lowest
-- and highest level.
ns.ZONE_LEVELS = {
    -- Eastern Kingdoms
    ["Dun Morogh"] = { 1, 56 },
    ["Elwynn Forest"] = { 1, 10 },
    ["Tirisfal Glades"] = { 1, 12 },
    ["Loch Modan"] = { 10, 18 },
    ["Silverpine Forest"] = { 10, 20 },
    ["Westfall"] = { 9, 18 },
    ["Redridge Mountains"] = { 15, 25 },
    ["Duskwood"] = { 10, 30 },
    ["Hillsbrad Foothills"] = { 20, 31 },
    ["Wetlands"] = { 20, 30 },
    ["Alterac Mountains"] = { 27, 39 },
    ["Arathi Highlands"] = { 30, 40 },
    ["Stranglethorn Vale"] = { 30, 50 },
    ["Badlands"] = { 36, 45 },
    ["Swamp of Sorrows"] = { 36, 43 },
    ["Riverglades"] = { 36, 44 },
    ["The Hinterlands"] = { 41, 56 },
    ["Searing Gorge"] = { 43, 56 },
    ["Blasted Lands"] = { 46, 63 },
    ["Burning Steppes"] = { 50, 59 },
    ["Western Plaguelands"] = { 46, 57 },
    ["Eastern Plaguelands"] = { 54, 59 },
    ["Deadwind Pass"] = { 50, 60 },
    -- Kalimdor
    ["Durotar"] = { 1, 10 },
    ["Mulgore"] = { 1, 10 },
    ["Teldrassil"] = { 1, 11 },
    ["Darkshore"] = { 11, 19 },
    ["The Barrens"] = { 10, 33 },
    ["Stonetalon Mountains"] = { 15, 25 },
    ["Ashenvale"] = { 19, 30 },
    ["Thousand Needles"] = { 6, 35 },
    ["Desolace"] = { 30, 39 },
    ["Dustwallow Marsh"] = { 36, 61 },
    ["Feralas"] = { 41, 60 },
    ["Tanaris"] = { 40, 50 },
    ["Azshara"] = { 42, 55 },
    ["Felwood"] = { 47, 54 },
    ["Un'Goro Crater"] = { 48, 55 },
    ["Silithus"] = { 55, 59 },
    ["Winterspring"] = { 55, 60 },
    ["Mount Hyjal"] = { 60 },
}

-- Zones whose level label lands off the land, as the map counts some sea to the zone:
-- the label is moved down (or up, when below 0) by this many lines of text.
ns.ZONE_LEVEL_NUDGES = {
    ["Tirisfal Glades"] = 1,
    ["Western Plaguelands"] = -1,
}
