local _, ns = ...

-- Boat, ferry, zeppelin and skyship stops for WoW Forever, from lists of WoW Forever dock
-- and tower waypoints. x and y are the zone map coordinates divided by 100, and zone is the
-- zone name the map gives. Each stop gets an icon on its zone map.
--
-- destination, when given, is the name shown when the stop is where a route goes, in place
-- of the stop's own name (both tram stops are named Deeprun Tram). mapName, when given, is
-- the shorter name used in the text along the route lines on the world map.
--
-- offMapX and offMapY are where lines to a stop are aimed when the game gives its map no
-- place on the world map (Zephras Isle): a point on the world map beyond its top edge,
-- divided by the world map's width and height, so the lines go out over the edge.
ns.TRANSPORT_STOPS = {
    -- Boats and ferries
    menethilNorth = { name = "Menethil Harbor", zone = "Wetlands", x = 0.045, y = 0.567 },
    menethilSouth = { name = "Menethil Harbor", zone = "Wetlands", x = 0.047, y = 0.638 },
    auberdineSouth = { name = "Auberdine", zone = "Darkshore", x = 0.323, y = 0.441 },
    auberdineNorth = { name = "Auberdine", zone = "Darkshore", x = 0.333, y = 0.398 },
    auberdineStormwind = { name = "Auberdine", zone = "Darkshore", x = 0.305, y = 0.409 },
    rutheran = { name = "Rut'theran Village", zone = "Teldrassil", x = 0.548, y = 0.972 },
    theramore = { name = "Theramore Isle", zone = "Dustwallow Marsh", x = 0.717, y = 0.567 },
    southshore = { name = "Southshore", zone = "Hillsbrad Foothills", x = 0.507, y = 0.704 },
    stormwindHarbor = { name = "Stormwind Harbor", zone = "Stormwind City", x = 0.218, y = 0.569 },
    feathermoon = { name = "Feathermoon Stronghold", zone = "Feralas", x = 0.310, y = 0.395 },
    forgottenCoast = { name = "Forgotten Coast", zone = "Feralas", x = 0.435, y = 0.426 },
    ratchet = { name = "Ratchet", zone = "The Barrens", x = 0.638, y = 0.388 },
    bootyBay = { name = "Booty Bay", zone = "Stranglethorn Vale", x = 0.257, y = 0.731 },
    steamwheedlePort = { name = "Steamwheedle Port", zone = "Tanaris", x = 0.686, y = 0.230 },
    powderfusePort = { name = "Powderfuse Port", zone = "Riverglades", x = 0.806, y = 0.546 },

    -- Zeppelin towers, one stop for each platform
    durotarToUndercity = { name = "Orgrimmar zeppelin tower", mapName = "Orgrimmar", zone = "Durotar", x = 0.510, y = 0.139 },
    durotarToGromgol = { name = "Orgrimmar zeppelin tower", mapName = "Orgrimmar", zone = "Durotar", x = 0.505, y = 0.127 },
    tirisfalToDurotar = { name = "Undercity zeppelin tower", mapName = "Undercity", zone = "Tirisfal Glades", x = 0.606, y = 0.589 },
    tirisfalToGromgol = { name = "Undercity zeppelin tower", mapName = "Undercity", zone = "Tirisfal Glades", x = 0.619, y = 0.589 },
    gromgolToDurotar = { name = "Grom'gol zeppelin tower", mapName = "Grom'gol", zone = "Stranglethorn Vale", x = 0.312, y = 0.304 },
    gromgolToTirisfal = { name = "Grom'gol zeppelin tower", mapName = "Grom'gol", zone = "Stranglethorn Vale", x = 0.315, y = 0.291 },

    -- Deeprun Tram
    tramIronforge = { name = "Deeprun Tram", destination = "Ironforge", zone = "Dun Morogh", x = 0.636, y = 0.293 },
    tramStormwind = { name = "Deeprun Tram", destination = "Stormwind City", zone = "Stormwind City", x = 0.696, y = 0.303 },

    -- Skyships
    valanaarToDalaran = { name = "Valanaar Skydocks", zone = "Zephras Isle", x = 0.658, y = 0.838, offMapX = 0.5, offMapY = -0.15 },
    valanaarToThunderBluff = { name = "Valanaar Skydocks", zone = "Zephras Isle", x = 0.577, y = 0.810, offMapX = 0.5, offMapY = -0.15 },
    thunderBluff = { name = "Thunder Bluff skydock", zone = "Mulgore", x = 0.343, y = 0.261 },
    dalaran = { name = "Dalaran", zone = "Alterac Mountains", x = 0.128, y = 0.512 },
}

-- Each route lists its stops in the order it sails them. A route that goes both ways
-- turns back at its last stop; a loop goes on from its last stop to its first.
--
-- faction is who the route is for: alliance, horde or both. times are the travel times in
-- seconds, leg by leg as the route sails: on a loop round from the first stop, otherwise
-- out to the last stop and then back. Both come from a WoW Forever route table, as does
-- new, which marks the routes that are new in WoW Forever, roundTrip, the seconds a whole
-- round of the route takes, and wait, the seconds it waits at each stop.
--
-- color is the colour of the route's line on the world and continent maps, each route its
-- own. bend, when given, is how far the line bows out to the side, as a share of its length;
-- below zero bows it to the other side.
ns.TRANSPORT_ROUTES = {
    { kind = "boat", faction = "alliance", new = true, stops = { "stormwindHarbor", "auberdineStormwind" }, color = { 0.25, 0.8, 1 }, times = { 42, 52 }, roundTrip = 215, wait = 60 },
    { kind = "boat", faction = "alliance", new = true, stops = { "menethilNorth", "southshore", "auberdineSouth" }, color = { 1, 0.55, 0.15 }, loop = true, times = { 111, 65, 59 }, roundTrip = 416, wait = 60 },
    { kind = "boat", faction = "alliance", stops = { "menethilSouth", "theramore" }, color = { 0.3, 0.85, 0.6 }, times = { 81, 85 }, roundTrip = 286, wait = 60 },
    { kind = "boat", faction = "alliance", stops = { "auberdineNorth", "rutheran" }, color = { 0.7, 0.65, 1 }, times = { 77, 74 }, roundTrip = 271, wait = 60 },
    { kind = "ferry", faction = "alliance", stops = { "feathermoon", "forgottenCoast" }, color = { 1, 0.45, 0.45 }, times = { 30, 106 }, roundTrip = 283, wait = 30 },
    { kind = "boat", faction = "both", new = true, stops = { "steamwheedlePort", "powderfusePort" }, color = { 1, 0.4, 0.9 }, times = { 52, 53 }, roundTrip = 225, wait = 60 },
    { kind = "boat", faction = "both", stops = { "ratchet", "bootyBay" }, color = { 1, 0.85, 0.2 }, times = { 93, 101 }, roundTrip = 314, wait = 60 },
    { kind = "zeppelin", faction = "horde", stops = { "durotarToUndercity", "tirisfalToDurotar" }, color = { 1, 0.25, 0.5 }, times = { 110, 80 }, roundTrip = 310, wait = 60 },
    { kind = "zeppelin", faction = "horde", stops = { "durotarToGromgol", "gromgolToDurotar" }, color = { 0.45, 0.55, 1 }, times = { 54, 81 }, roundTrip = 255, wait = 60 },
    { kind = "zeppelin", faction = "horde", stops = { "tirisfalToGromgol", "gromgolToTirisfal" }, color = { 0.85, 0.72, 0.55 }, times = { 75, 91 }, roundTrip = 285, wait = 60 },
    { kind = "tram", faction = "alliance", stops = { "tramIronforge", "tramStormwind" }, color = { 0.95, 0.95, 0.95 }, bend = 0, times = { 59, 59 }, roundTrip = 143, wait = 13 },
    { kind = "skyship", faction = "horde", new = true, stops = { "valanaarToThunderBluff", "thunderBluff" }, color = { 0.6, 0.95, 0.3 }, times = { 128, 74 }, roundTrip = 322, wait = 60 },
    { kind = "skyship", faction = "both", new = true, stops = { "valanaarToDalaran", "dalaran" }, color = { 0.75, 0.9, 1 }, times = { 110, 91 }, roundTrip = 321, wait = 60 },
}
