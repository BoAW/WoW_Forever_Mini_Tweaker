local _, ns = ...

-- Dungeon entrances on the zone maps for WoW Forever, keyed by the zone name the map
-- gives. x and y are the map coordinates divided by 100. An entrance with wings lists
-- each wing with its own levels. An entrance without x and y has no known coordinates
-- yet and gets no pin on the map.
ns.DUNGEON_ENTRANCES = {
    -- Eastern Kingdoms
    ["Ironforge"] = {
        { name = "The Hall of Thanes", x = 0.278, y = 0.479, levels = { 13, 18 } },
    },
    ["Wetlands"] = {
        { name = "Excavation Site", x = 0.478, y = 0.563, levels = { 24, 29 } },
    },
    ["Alterac Mountains"] = {
        { name = "City of Dalaran", x = 0.088, y = 0.596, levels = { 28, 33 } },
    },
    ["Stranglethorn Vale"] = {
        { name = "The Drowned City", x = 0.214, y = 0.279, levels = { 35, 40 } },
    },
    ["Riverglades"] = {
        { name = "Krol'dok Stronghold", x = 0.375, y = 0.375, levels = { 40, 45 } },
    },
    ["Westfall"] = {
        { name = "The Deadmines", x = 0.424, y = 0.704, levels = { 18, 23 } },
    },
    ["Silverpine Forest"] = {
        { name = "Shadowfang Keep", x = 0.426, y = 0.666, levels = { 22, 30 } },
    },
    ["Stormwind City"] = {
        { name = "The Stockade", x = 0.410, y = 0.570, levels = { 22, 30 } },
    },
    ["Tirisfal Glades"] = {
        { name = "Ruins of Lordaeron", x = 0.631, y = 0.675, levels = { 15, 20 } },
        {
            name = "Scarlet Monastery",
            x = 0.835,
            y = 0.320,
            wings = {
                { "Graveyard", 28, 38 },
                { "Library", 29, 39 },
                { "Armory", 32, 42 },
                { "Cathedral", 35, 45 },
            },
        },
    },
    ["Dun Morogh"] = {
        { name = "Gnomeregan", x = 0.305, y = 0.363, levels = { 29, 38 } },
    },
    ["Badlands"] = {
        { name = "Uldaman", x = 0.426, y = 0.108, levels = { 42, 52 } },
    },
    ["Swamp of Sorrows"] = {
        { name = "Temple of Atal'Hakkar", x = 0.696, y = 0.532, levels = { 50, 60 } },
    },
    ["Searing Gorge"] = {
        {
            name = "Blackrock Mountain",
            x = 0.352,
            y = 0.842,
            wings = {
                { "Blackrock Depths", 52, 60 },
                { "Lower Blackrock Spire", 55, 60 },
                { "Upper Blackrock Spire", 58, 60 },
            },
        },
    },
    ["Western Plaguelands"] = {
        { name = "Scholomance", x = 0.698, y = 0.760, levels = { 58, 60 } },
    },
    ["Eastern Plaguelands"] = {
        { name = "Stratholme: Living Side", x = 0.261, y = 0.113, levels = { 58, 60 } },
        { name = "Stratholme: Undead Side", x = 0.415, y = 0.178, levels = { 58, 60 } },
    },

    -- Kalimdor
    ["Orgrimmar"] = {
        { name = "Ragefire Chasm", x = 0.520, y = 0.490, levels = { 13, 18 } },
    },
    ["The Barrens"] = {
        { name = "Wailing Caverns", x = 0.455, y = 0.355, levels = { 15, 25 } },
        { name = "Razorfen Kraul", x = 0.426, y = 0.885, levels = { 30, 40 } },
        { name = "Razorfen Downs", x = 0.500, y = 0.920, levels = { 40, 50 } },
    },
    ["Ashenvale"] = {
        { name = "Blackfathom Deeps", x = 0.134, y = 0.128, levels = { 24, 32 } },
    },
    ["Desolace"] = {
        {
            name = "Maraudon",
            x = 0.295,
            y = 0.578,
            wings = {
                { "Wicked Grotto", 45, 53 },
                { "Foulspore Cavern", 45, 53 },
                { "Earth Song Falls", 48, 57 },
            },
        },
    },
    ["Tanaris"] = {
        { name = "Zul'Farrak", x = 0.395, y = 0.213, levels = { 44, 54 } },
    },
    ["Feralas"] = {
        { name = "Dire Maul", x = 0.589, y = 0.415, levels = { 58, 60 } },
    },
    ["Dustwallow Marsh"] = {
        { name = "Alcaz Prison", x = 0.755, y = 0.137, levels = { 48, 53 } },
        -- Raid; the place of its marker on the map, as the guides give it (the cave mouth is at 52.9, 78.2).
        { name = "Onyxia's Lair", x = 0.523, y = 0.761, levels = { 60, 60 } },
    },
    ["Azshara"] = {
        { name = "Blackmaw Hold", x = 0.349, y = 0.238, levels = { 55, 60 } },
    },
    ["Un'Goro Crater"] = {
        { name = "Shaper's Terrace", x = 0.481, y = 0.061, levels = { 58, 60 } },
    },
    -- Raids added 9 December 2026. Barrow Deeps also has an entrance inside Blackmaw Hold, which
    -- has no place on a zone map.
    ["Mount Hyjal"] = {
        { name = "Hyjal Summit", x = 0.890, y = 0.320, levels = { 60, 60 } },
        { name = "Barrow Deeps", x = 0.700, y = 0.620, levels = { 60, 60 } },
    },
    ["Winterspring"] = {
        { name = "Barrow Deeps", x = 0.528, y = 0.404, levels = { 60, 60 } },
    },
}
