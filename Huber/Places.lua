-- SPDX-License-Identifier: GPL-3.0-only
-- Huber, modified 2026-12-30 from Wuber 3.0.1 by Anita Lift.
-- Core/Places, local place index for rider search, route editing and meeting points.
local _, W = ...
local function P(kind, name, mapID, x, y, zone, names, short)
	return { name = name, mapID = mapID, x = x, y = y, kind = kind, zone = zone, names = names or {}, short = short }
end

W.PLACES = {
	-- capital cities: their own map, pinned in the middle
	P("city", "Undercity", 1458, 0.5, 0.5, "Tirisfal Glades", { "uc", "u c", "under city", "the undercity", "ucity", "undercit", "undercty", "undrcity" }, "UC"),
	P("city", "Orgrimmar", 1454, 0.5, 0.5, "Durotar", { "org", "og", "orgri", "orgrim", "orgrimar", "orgimmar", "orgrimmer" }, "Org"),
	P("city", "Thunder Bluff", 1456, 0.5, 0.5, "Mulgore", { "tb", "thunderbluff", "thunder bluf" }, "TB"),
	P("city", "Stormwind", 1453, 0.5, 0.5, "Elwynn Forest", { "sw", "storm wind", "stormwind city" }, "SW"),
	P("city", "Ironforge", 1455, 0.5, 0.5, "Dun Morogh", { "if", "iron forge" }, "IF"),
	P("city", "Darnassus", 1457, 0.5, 0.5, "Teldrassil", { "darn" }, "Darn"),

	-- towns and hubs, Kalimdor
	P("town", "Ratchet", 1413, 0.627, 0.370, "The Barrens", { "rachet", "ratchett", "rachett", "ratchit", "ratch", "ratchet docks" }),
	P("town", "Crossroads", 1413, 0.517, 0.300, "The Barrens", { "the crossroads", "xroads", "xr", "cross roads" }),
	P("town", "Gadgetzan", 1446, 0.515, 0.285, "Tanaris", { "gadgetzen", "gadgetsan", "gadget", "gz" }, "Gadget"),
	P("town", "Everlook", 1452, 0.615, 0.385, "Winterspring", { "ever look" }),
	P("town", "Cenarion Hold", 1451, 0.505, 0.345, "Silithus", { "cenarion", "ch" }),
	P("town", "Camp Mojache", 1444, 0.745, 0.430, "Feralas", { "mojache" }),
	P("town", "Feathermoon Stronghold", 1444, 0.310, 0.430, "Feralas", { "feathermoon" }),
	P("town", "Brackenwall Village", 1445, 0.360, 0.310, "Dustwallow Marsh", { "brackenwall", "bracken wall" }),
	P("town", "Theramore", 1445, 0.665, 0.490, "Dustwallow Marsh", { "theramore isle" }),
	P("town", "Splintertree Post", 1440, 0.735, 0.610, "Ashenvale", { "splintertree", "splinter tree" }),
	P("town", "Sun Rock Retreat", 1442, 0.475, 0.615, "Stonetalon Mountains", { "sun rock", "sunrock" }),
	P("town", "Shadowprey Village", 1443, 0.255, 0.715, "Desolace", { "shadowprey" }),
	P("town", "Freewind Post", 1441, 0.455, 0.505, "Thousand Needles", { "freewind" }),
	P("town", "Marshal's Refuge", 1449, 0.435, 0.080, "Un'Goro Crater", { "marshals", "marshal refuge" }),
	P("town", "Nighthaven", 1450, 0.520, 0.400, "Moonglade", { "moonglade" }),
	P("town", "Valormok", 1447, 0.220, 0.510, "Azshara", {}),
	P("town", "Auberdine", 1439, 0.370, 0.440, "Darkshore", {}),

	-- towns and hubs, Eastern Kingdoms
	P("town", "Booty Bay", 1434, 0.270, 0.770, "Stranglethorn Vale", { "bootybay", "booty", "bb" }, "BB"),
	P("town", "Grom'gol", 1434, 0.325, 0.290, "Stranglethorn Vale", { "grom gol", "grom", "gromgol base camp" }),
	P("town", "Tarren Mill", 1424, 0.620, 0.200, "Hillsbrad Foothills", { "tarrenmill", "tm" }),
	P("town", "Southshore", 1424, 0.505, 0.570, "Hillsbrad Foothills", { "south shore" }),
	-- (2.9.5) this client's Eastern Plaguelands map is larger than the old one: the old pin (0.810, 0.590) was 520 yards off
	P("town", "Light's Hope Chapel", 1423, 0.711, 0.486, "Eastern Plaguelands", { "lights hope", "light hope", "lhc" }),
	P("town", "Kargath", 1418, 0.040, 0.470, "Badlands", {}),
	P("town", "Stonard", 1435, 0.460, 0.550, "Swamp of Sorrows", {}),
	P("town", "Hammerfall", 1417, 0.735, 0.330, "Arathi Highlands", {}),
	P("town", "Revantusk Village", 1425, 0.780, 0.810, "The Hinterlands", { "revantusk" }),
	P("town", "Thorium Point", 1427, 0.380, 0.270, "Searing Gorge", { "thorium" }),
	P("town", "Menethil Harbor", 1437, 0.100, 0.600, "Wetlands", { "menethil", "menethil harbour" }),

	-- dungeons and raids (their entrances)
	P("dungeon", "Blackrock Mountain", 1428, 0.300, 0.300, "Burning Steppes", { "blackrock", "black rock", "brm", "brd", "lbrs", "ubrs", "mc", "molten core", "bwl", "blackrock depths", "blackrock spire", "blackwing lair" }),
	P("dungeon", "Zul'Farrak", 1446, 0.390, 0.200, "Tanaris", { "zf", "zul farrak", "zulfarrak entrance" }),
	P("dungeon", "Dire Maul", 1444, 0.590, 0.450, "Feralas", { "dm", "diremaul", "dmn", "dme", "dmw", "dm north", "dm east", "dm west" }),
	P("dungeon", "Maraudon", 1443, 0.290, 0.620, "Desolace", { "mara" }),
	P("dungeon", "Scarlet Monastery", 1420, 0.825, 0.330, "Tirisfal Glades", { "sm", "scarlet", "sm cath", "sm arm", "sm lib", "sm gy" }),
	P("dungeon", "Razorfen Kraul", 1413, 0.420, 0.900, "The Barrens", { "rfk" }),
	P("dungeon", "Razorfen Downs", 1413, 0.490, 0.940, "The Barrens", { "rfd" }),
	P("dungeon", "Wailing Caverns", 1413, 0.460, 0.360, "The Barrens", { "wc" }),
	-- (3.0.0) its main gate: the old pin (0.310, 0.150) was 230 yards off (three sources and drivers there). The service gate: SECOND
	P("dungeon", "Stratholme", 1423, 0.266, 0.105, "Eastern Plaguelands", { "strat", "strath" }),
	P("dungeon", "Scholomance", 1422, 0.690, 0.730, "Western Plaguelands", { "scholo" }),
	P("dungeon", "Uldaman", 1418, 0.440, 0.120, "Badlands", { "ulda", "uld" }),
	P("dungeon", "Sunken Temple", 1435, 0.700, 0.540, "Swamp of Sorrows", { "st", "temple of atalhakkar" }),
	P("dungeon", "Shadowfang Keep", 1421, 0.450, 0.680, "Silverpine Forest", { "sfk", "shadowfang" }),
	P("dungeon", "Gnomeregan", 1426, 0.240, 0.390, "Dun Morogh", { "gnomer" }),
	P("dungeon", "Blackfathom Deeps", 1440, 0.140, 0.140, "Ashenvale", { "bfd", "blackfathom" }),
	P("dungeon", "Zul'Gurub", 1434, 0.530, 0.170, "Stranglethorn Vale", { "zg", "zul gurub" }),
	P("dungeon", "Onyxia's Lair", 1445, 0.520, 0.760, "Dustwallow Marsh", { "ony", "onyxia" }),
	P("dungeon", "Ahn'Qiraj", 1451, 0.290, 0.920, "Silithus", { "aq", "aq20", "aq40", "ahn qiraj", "ruins of ahnqiraj", "temple of ahnqiraj", "ahnqiraj temple" }),

	-- whole zones: found by name, never returned by W.PlaceAt
	P("zone", "The Barrens", 1413, 0.5, 0.5, nil, { "barrens" }),
	P("zone", "Tanaris", 1446, 0.5, 0.5, nil, {}),
	P("zone", "Winterspring", 1452, 0.5, 0.5, nil, { "ws" }),
	P("zone", "Silithus", 1451, 0.5, 0.5, nil, {}),
	P("zone", "Feralas", 1444, 0.5, 0.5, nil, {}),
	P("zone", "Desolace", 1443, 0.5, 0.5, nil, {}),
	P("zone", "Dustwallow Marsh", 1445, 0.5, 0.5, nil, { "dustwallow", "dwm" }),
	P("zone", "Thousand Needles", 1441, 0.5, 0.5, nil, { "needles", "1k needles" }),
	P("zone", "Stonetalon Mountains", 1442, 0.5, 0.5, nil, { "stonetalon" }),
	P("zone", "Ashenvale", 1440, 0.5, 0.5, nil, {}),
	P("zone", "Un'Goro Crater", 1449, 0.5, 0.5, nil, { "ungoro", "un goro" }),
	P("zone", "Felwood", 1448, 0.5, 0.5, nil, {}),
	P("zone", "Azshara", 1447, 0.5, 0.5, nil, {}),
	P("zone", "Stranglethorn Vale", 1434, 0.5, 0.5, nil, { "stranglethorn", "stv" }),
	P("zone", "Hillsbrad Foothills", 1424, 0.5, 0.5, nil, { "hillsbrad" }),
	P("zone", "Eastern Plaguelands", 1423, 0.5, 0.5, nil, { "epl", "eastern plague" }),
	P("zone", "Western Plaguelands", 1422, 0.5, 0.5, nil, { "wpl", "western plague" }),
	P("zone", "Burning Steppes", 1428, 0.5, 0.5, nil, { "steppes" }),
	P("zone", "Searing Gorge", 1427, 0.5, 0.5, nil, {}),
	P("zone", "Badlands", 1418, 0.5, 0.5, nil, {}),
	P("zone", "Swamp of Sorrows", 1435, 0.5, 0.5, nil, { "sos" }),
	P("zone", "Blasted Lands", 1419, 0.5, 0.5, nil, {}),
	P("zone", "Arathi Highlands", 1417, 0.5, 0.5, nil, { "arathi" }),
	P("zone", "The Hinterlands", 1425, 0.5, 0.5, nil, { "hinterlands" }),
	P("zone", "Tirisfal Glades", 1420, 0.5, 0.5, nil, { "tirisfal" }),
	P("zone", "Silverpine Forest", 1421, 0.5, 0.5, nil, { "silverpine" }),
	-- (3.0.0: with its map, 2482 in this client's UiMap table and in drivers' own messages, so it has its name in every language)
	P("zone", "Mount Hyjal", 2482, 0.5, 0.5, nil, { "hyjal", "mt hyjal" }),
}
local SIDE_OF = {}
for _, n in ipairs({ "Undercity", "Orgrimmar", "Thunder Bluff", "Crossroads", "Camp Mojache", "Brackenwall Village",
	"Splintertree Post", "Sun Rock Retreat", "Shadowprey Village", "Freewind Post", "Valormok", "Grom'gol", "Tarren Mill",
	"Kargath", "Stonard", "Hammerfall", "Revantusk Village" }) do SIDE_OF[n] = "H" end
for _, n in ipairs({ "Stormwind", "Ironforge", "Darnassus", "Feathermoon Stronghold", "Theramore", "Auberdine", "Southshore",
	"Menethil Harbor" }) do SIDE_OF[n] = "A" end
for _, p in ipairs(W.PLACES) do p.side = SIDE_OF[p.name] end
local function F(name, side, taxi, zone, names)
	return { name = name, kind = "town", zone = zone, wire = zone, side = side, taxi = taxi, names = names or {}, since = "2.7.0" }
end
local NEW_TOWNS = {
	-- Eastern Kingdoms
	F("Sentinel Hill", "A", { 4 }, "Westfall"),
	F("Lakeshire", "A", { 5 }, "Redridge Mountains"),
	F("Thelsamar", "A", { 8 }, "Loch Modan"),
	F("The Sepulcher", "H", { 10 }, "Silverpine Forest", { "sepulcher" }),
	F("Darkshire", "A", { 12 }, "Duskwood"),
	F("Refuge Pointe", "A", { 16 }, "Arathi Highlands", { "refuge point" }),
	F("Aerie Peak", "A", { 43 }, "The Hinterlands", { "aerie" }),
	F("Nethergarde Keep", "A", { 45 }, "Blasted Lands", { "nethergarde" }),
	F("Chillwind Camp", "A", { 66 }, "Western Plaguelands", { "chillwind" }),
	F("Flame Crest", "H", { 70 }, "Burning Steppes", { "flamecrest" }),
	F("Morgan's Vigil", "A", { 71 }, "Burning Steppes", { "morgans", "morgan vigil" }),
	F("Rog'mar", "H", { 3203 }, "The Riverglades", { "rog mar" }),
	F("Tidegear Coast", "A", { 3205 }, nil, { "tidegear" }),
	F("Powderfuse Port", nil, { 3274, 3275 }, "The Riverglades", { "powderfuse" }),
	F("Farholde Keep", "A", { 3276 }, nil, { "farholde" }),
	-- Kalimdor
	F("Rut'theran Village", "A", { 27 }, "Teldrassil", { "rut theran", "ruttheran" }),
	F("Astranaar", "A", { 28 }, "Ashenvale", { "astranar" }),
	F("Thalanaar", "A", { 31 }, "Feralas", {}),
	F("Stonetalon Peak", "A", { 33 }, "Stonetalon Mountains", {}),
	F("Nijel's Point", "A", { 37 }, "Desolace", { "nijel", "nijels" }),
	F("Bloodvenom Post", "H", { 48 }, "Felwood", { "bloodvenom" }),
	F("Zoram'gar Outpost", "H", { 58 }, "Ashenvale", { "zoramgar", "zoram gar" }),
	F("Talrendis Point", "A", { 64 }, "Azshara", { "talrendis" }),
	F("Talonbranch Glade", "A", { 65 }, "Felwood", { "talonbranch" }),
	F("Camp Taurajo", "H", { 77 }, "The Barrens", { "taurajo" }),
	F("Summit of Eternity", nil, { 559 }, "Mount Hyjal", {}),
	F("Tainted Foothills", nil, { 3242 }, "Mount Hyjal", {}),
}
local TOWN_AT = {
	["Sentinel Hill"] = { 1436, 0.566, 0.527 }, ["Lakeshire"] = { 1433, 0.253, 0.590 }, ["Thelsamar"] = { 1432, 0.339, 0.508 },
	["The Sepulcher"] = { 1421, 0.456, 0.424 }, ["Darkshire"] = { 1431, 0.776, 0.444 }, ["Refuge Pointe"] = { 1417, 0.458, 0.461 },
	["Aerie Peak"] = { 1425, 0.111, 0.461 }, ["Nethergarde Keep"] = { 1419, 0.655, 0.244 }, ["Chillwind Camp"] = { 1422, 0.429, 0.850 },
	["Flame Crest"] = { 1428, 0.656, 0.242 }, ["Morgan's Vigil"] = { 1428, 0.844, 0.683 }, ["Rog'mar"] = { 2548, 0.596, 0.451 },
	["Powderfuse Port"] = { 2548, 0.779, 0.526 }, ["Farholde Keep"] = { 2548, 0.606, 0.816 }, ["Rut'theran Village"] = { 1438, 0.584, 0.939 },
	["Astranaar"] = { 1440, 0.345, 0.480 }, ["Thalanaar"] = { 1444, 0.895, 0.459 }, ["Stonetalon Peak"] = { 1442, 0.365, 0.072 },
	["Nijel's Point"] = { 1443, 0.647, 0.104 }, ["Bloodvenom Post"] = { 1448, 0.344, 0.539 }, ["Zoram'gar Outpost"] = { 1440, 0.122, 0.338 },
	["Talrendis Point"] = { 1447, 0.119, 0.775 }, ["Talonbranch Glade"] = { 1448, 0.625, 0.242 }, ["Camp Taurajo"] = { 1413, 0.445, 0.591 },
	["Summit of Eternity"] = { 2482, 0.686, 0.441 }, ["Tainted Foothills"] = { 2482, 0.551, 0.825 },
}
for _, p in ipairs(NEW_TOWNS) do
	p.at = TOWN_AT[p.name]
	W.PLACES[#W.PLACES + 1] = p
end
local function N(kind, name, mapID, x, y, zone, names, r, wire)
	local p = P(kind, name, mapID, x, y, zone, names)
	p.since, p.r, p.wire = "2.9.9", r, wire or zone or name
	W.PLACES[#W.PLACES + 1] = p
	return p
end
N("dungeon", "City of Dalaran", 1416, 0.088, 0.596, "Alterac Mountains", { "dalaran", "dala", "dalaran city" }, 250).also = "Silverpine Forest"
N("dungeon", "Alcaz Prison", 1445, 0.754, 0.139, "Dustwallow Marsh", { "alcaz", "alcaz island" }, 150)
N("dungeon", "Blackmaw Hold", 1447, 0.386, 0.332, "Azshara", { "blackmaw" }, 200) -- (its cave's mouth; the door inside is 375 yards on)
N("dungeon", "Excavation Site: Wetlands", 1437, 0.507, 0.611, "Wetlands", { "excavation site" }, 200)
N("dungeon", "Krol'dok Stronghold", 2548, 0.375, 0.382, "The Riverglades", { "kroldok", "krol dok" }, 150)
N("dungeon", "Ruins of Lordaeron", 1420, 0.632, 0.675, "Tirisfal Glades", { "lordaeron" }, 40, "Undercity").under = 1458
N("dungeon", "The Drowned City", 1434, 0.216, 0.277, "Stranglethorn Vale", {}, 150)
N("dungeon", "The Hall of Thanes", 1455, 0.283, 0.476, "Ironforge", {}, 25)
N("dungeon", "The Shaper's Terrace", 1449, 0.482, 0.055, "Un'Goro Crater", {}, 60, "Marshal's Refuge")
N("dungeon", "Ragefire Chasm", 1454, 0.526, 0.490, "Orgrimmar", { "rfc", "ragefire" }, 25)
N("dungeon", "Stormwind Stockade", 1453, 0.508, 0.670, "Stormwind", { "stocks", "stockade", "stockades", "stormwind stockades" }, 25)
N("dungeon", "The Deadmines", 1436, 0.419, 0.728, "Westfall", { "vc", "deadmine", "dead mines" }, 200)
N("town", "Valanaar", 2521, 0.622, 0.726, "Zephras Isle", {}, 250)
for _, z in ipairs({ { "Alterac Mountains", 1416, "alterac" }, { "Loch Modan", 1432 }, { "Duskwood", 1431 }, { "Westfall", 1436 },
	{ "Redridge Mountains", 1433, "redridge" }, { "Wetlands", 1437 }, { "Deadwind Pass", 1430, "deadwind" },
	{ "The Riverglades", 2548 }, { "Shen'dralas", 2652, "shen dralas" }, { "Durotar", 1411 }, { "Mulgore", 1412 },
	{ "Dun Morogh", 1426 }, { "Elwynn Forest", 1429, "elwynn" }, { "Teldrassil", 1438 }, { "Darkshore", 1439 },
	{ "Zephras Isle", 2521, "zephras" } }) do
	N("zone", z[1], z[2], 0.5, 0.5, nil, { z[3] })
end
-- (3.0.0) The two raids of December. Mount Hyjal's map is in two sources; the raids' ways in are in one (OpenMap's table), and a second
-- one names the same zones. The Barrow Deeps have a door in each of two zones, so each is a place of its own (an older copy is told that
-- zone): who asks for the raid is served at both (main: W.GoesTo, W.InZone). A third way is inside Blackmaw Hold.
N("dungeon", "The Barrow Deeps", 2482, 0.689, 0.625, "Mount Hyjal", { "barrow deeps" }, 200)
N("dungeon", "Barrow Deeps: Winterspring", 1452, 0.498, 0.472, "Winterspring", {}, 200).main = "The Barrow Deeps"
N("dungeon", "Hyjal Summit", 2482, 0.898, 0.327, "Mount Hyjal", {}, 200)
for i = #W.PLACES - 2, #W.PLACES do W.PLACES[i].since = "3.0.0" end

local index = {}
for _,p in ipairs(W.PLACES) do
    index[p.name:lower()] = p
    for _,alias in ipairs(p.names) do
        if not index[alias] then index[alias] = p end
    end
end

function W.Place(name)
    return index[(name or ""):lower():match("^%s*(.-)%s*$")]
end

function W.Location(name)
    local p = W.Place(name)
    if not p then return name end
    local x,y = p.x,p.y
    if p.at then x,y = p.at[2],p.at[3] end
    if p.zone and x and y and p.kind ~= "city" then
        return ("%s  %.0f, %.0f"):format(p.zone,x*100,y*100)
    end
    return p.name
end
