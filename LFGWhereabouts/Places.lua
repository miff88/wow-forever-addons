-- Where things are, for LFG Whereabouts' distance colours.
-- The game's own map data comes first: every zone the world map knows (Forever's new
-- ones included) placed on its continent, and every dungeon entrance it shows. The
-- list below is only a fallback for working out which zone a dungeon is in, if the
-- game's entrance data comes back empty for one.

local ADDON_NAME, ns = ...

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

-- "The Shaper's Terrace" and "Shaper’s Terrace" both become "shapers terrace"
local function Norm(s)
    if type(s) ~= "string" or IsSecret(s) then return nil end
    s = s:lower():gsub("\226\128\153", ""):gsub("'", ""):gsub("[^%w]+", " ")
    s = s:gsub("^%s+", ""):gsub("%s+$", ""):gsub("^the ", "")
    return s ~= "" and s or nil
end
ns.Norm = Norm

-- dungeon or raid -> the zone its entrance is in (several zones where it sits between them)
ns.DUNGEON_ZONES = {
    -- Forever's new dungeons and raids
    ["Hall of Thanes"]       = { "Dun Morogh", "Ironforge" },
    ["Ruins of Lordaeron"]   = { "Tirisfal Glades", "Undercity" },
    ["Excavation Site"]      = { "Wetlands" },
    ["City of Dalaran"]      = { "Alterac Mountains" },
    ["Dalaran"]              = { "Alterac Mountains" },
    ["Drowned City"]         = { "Stranglethorn Vale" },
    ["Kroldok Stronghold"]   = { "Riverglades", "The Riverglades" },
    ["Alcaz Prison"]         = { "Dustwallow Marsh" },
    ["Blackmaw Hold"]        = { "Azshara" },
    ["Shapers Terrace"]      = { "Un'Goro Crater" },
    ["Hyjal Summit"]         = { "Mount Hyjal" },
    ["Barrow Deeps"]         = { "Mount Hyjal" },
    -- the original dungeons and raids
    ["Ragefire Chasm"]       = { "Orgrimmar" },
    ["Wailing Caverns"]      = { "The Barrens" },
    ["Deadmines"]            = { "Westfall" },
    ["Shadowfang Keep"]      = { "Silverpine Forest" },
    ["Blackfathom Deeps"]    = { "Ashenvale" },
    ["Stockade"]             = { "Stormwind City" },
    ["Stormwind Stockade"]   = { "Stormwind City" },
    ["Gnomeregan"]           = { "Dun Morogh" },
    ["Razorfen Kraul"]       = { "The Barrens" },
    ["Scarlet Monastery"]    = { "Tirisfal Glades" },
    ["Razorfen Downs"]       = { "The Barrens" },
    ["Uldaman"]              = { "Badlands" },
    ["Zulfarrak"]            = { "Tanaris" },
    ["Maraudon"]             = { "Desolace" },
    ["Sunken Temple"]        = { "Swamp of Sorrows" },
    ["Temple of Atalhakkar"] = { "Swamp of Sorrows" },
    ["Blackrock Depths"]     = { "Burning Steppes", "Searing Gorge" },
    ["Blackrock Spire"]      = { "Burning Steppes", "Searing Gorge" },
    ["Lower Blackrock Spire"] = { "Burning Steppes", "Searing Gorge" },
    ["Upper Blackrock Spire"] = { "Burning Steppes", "Searing Gorge" },
    ["Dire Maul"]            = { "Feralas" },
    ["Scholomance"]          = { "Western Plaguelands" },
    ["Stratholme"]           = { "Eastern Plaguelands" },
    ["Molten Core"]          = { "Burning Steppes", "Searing Gorge" },
    ["Blackwing Lair"]       = { "Burning Steppes", "Searing Gorge" },
    ["Onyxias Lair"]         = { "Dustwallow Marsh" },
    ["Zulgurub"]             = { "Stranglethorn Vale" },
    ["Ruins of Ahnqiraj"]    = { "Silithus" },
    ["Temple of Ahnqiraj"]   = { "Silithus" },
    ["Ahnqiraj"]             = { "Silithus" },
    ["Naxxramas"]            = { "Eastern Plaguelands" },
}

---------------------------------------------------------------------------
-- The world, from the game's map data (built once, the first time it's needed)
---------------------------------------------------------------------------
local UIMAP_CONTINENT, UIMAP_ZONE = 2, 3
local world -- { zones = {[norm] = place}, entrances = {[norm] = place}, yards = {[continent] = {w, h}} }

local function MapInfo(id)
    local ok, info = pcall(C_Map.GetMapInfo, id)
    if ok and type(info) == "table" then return info end
end

local function ContinentOf(id)
    local guard = 0
    while id and id ~= 0 and guard < 10 do
        local info = MapInfo(id)
        if not info then return nil end
        if info.mapType == UIMAP_CONTINENT then return id end
        id, guard = info.parentMapID, guard + 1
    end
end

-- the top of a map's tree (the world, or an island that stands on its own)
local function RootOf(id)
    local top, guard = id, 0
    while guard < 10 do
        local info = MapInfo(top)
        if not info or not info.parentMapID or info.parentMapID == 0 then break end
        top, guard = info.parentMapID, guard + 1
    end
    return top
end

-- Where to look for zones: the cosmic map and Azeroth, Kalimdor and the Eastern Kingdoms
-- by their usual IDs, plus the top of whatever map you're on (which on its own can be
-- just an island, so it's never the only place looked)
local ROOTS = { 946, 947, 1414, 1415 }
local function Roots()
    local list, seen = {}, {}
    local function add(id) if id and not seen[id] and MapInfo(id) then seen[id] = true; list[#list + 1] = id end end
    for _, id in ipairs(ROOTS) do add(id) end
    if C_Map.GetBestMapForUnit then
        local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
        if ok and type(id) == "number" and not IsSecret(id) then add(RootOf(id)); add(ContinentOf(id)) end
    end
    return list
end
ns.Roots = Roots

local function XY(pos)
    if type(pos) ~= "table" then return nil end
    if pos.x and pos.y then return pos.x, pos.y end
    if pos.GetXY then return pos:GetXY() end
end

local function Build()
    world = { zones = {}, entrances = {}, yards = {}, ready = false, roots = 0, maps = 0, why = nil }
    if not (C_Map and C_Map.GetMapInfo and C_Map.GetMapChildrenInfo and C_Map.GetMapRectOnMap) then
        world.why = "the game's map functions aren't there"
        return world
    end
    local kids, seen = {}, {}
    for _, root in ipairs(Roots()) do
        world.roots = world.roots + 1
        local ok, list = pcall(C_Map.GetMapChildrenInfo, root, nil, true)
        if ok and type(list) == "table" then
            for _, m in ipairs(list) do
                if type(m) == "table" and m.mapID and not seen[m.mapID] then seen[m.mapID] = true; kids[#kids + 1] = m end
            end
        end
    end
    world.maps = #kids
    for _, m in ipairs(kids) do
        if m.mapType == UIMAP_ZONE and m.name and not IsSecret(m.name) then
            local cont = ContinentOf(m.mapID)
            if cont then
                local okR, minX, maxX, minY, maxY = pcall(C_Map.GetMapRectOnMap, m.mapID, cont)
                if okR and minX and maxX and minY and maxY and maxX > minX and maxY > minY then
                    local key = Norm(m.name)
                    if key and not world.zones[key] then
                        world.zones[key] = { cont = cont, x = (minX + maxX) / 2, y = (minY + maxY) / 2, zone = key, name = m.name }
                    end
                    if not world.yards[cont] and C_Map.GetMapWorldSize then
                        local okW, w, h = pcall(C_Map.GetMapWorldSize, cont)
                        if okW and w and h and w > 0 and h > 0 then world.yards[cont] = { w, h } end
                    end
                    -- the dungeon entrances the world map shows in this zone
                    if C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap then
                        local okE, list = pcall(C_EncounterJournal.GetDungeonEntrancesForMap, m.mapID)
                        if okE and type(list) == "table" then
                            for _, e in ipairs(list) do
                                local ek, ex, ey = Norm(e.name), XY(e.position)
                                if ek and ex and ey and not world.entrances[ek] then
                                    world.entrances[ek] = { cont = cont, zone = key,
                                        x = minX + ex * (maxX - minX), y = minY + ey * (maxY - minY) }
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    world.ready = next(world.zones) ~= nil
    if not world.ready then world.why = #kids == 0 and "no maps found under the world map" or "maps found, but no zones could be placed" end
    return world
end

-- /where debug: what the map data gave, so a problem can be tracked down from chat
function ns.WorldReport()
    ns.ForgetWorld()
    local w = ns.World()
    local nz, ne, nc = 0, 0, 0
    for _ in pairs(w.zones) do nz = nz + 1 end
    for _ in pairs(w.entrances) do ne = ne + 1 end
    for _ in pairs(w.yards) do nc = nc + 1 end
    local lines = {}
    local mine
    if C_Map and C_Map.GetBestMapForUnit then
        local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
        if ok and id then
            local info = MapInfo(id)
            mine = tostring(id) .. " " .. tostring(info and info.name) .. " (type " .. tostring(info and info.mapType)
                .. ", parent " .. tostring(info and info.parentMapID) .. ")"
        end
    end
    lines[#lines + 1] = "your map: " .. tostring(mine)
    lines[#lines + 1] = ("looked in %d maps, found %d maps under them: %d zones placed, %d dungeon entrances, %d continents measured")
        :format(w.roots or 0, w.maps or 0, nz, ne, nc)
    if w.why then lines[#lines + 1] = "problem: " .. w.why end
    for _, test in ipairs({ "Tanaris", "Azshara", "Tirisfal Glades", "Riverglades" }) do
        local p = ns.PlaceOfPlayer(test)
        lines[#lines + 1] = test .. ": " .. (p and ("continent " .. p.cont) or "not found")
    end
    for _, test in ipairs({ "The Shaper's Terrace", "The Deadmines" }) do
        local p = ns.PlaceOfActivity(test)
        lines[#lines + 1] = test .. ": " .. (p and ("in " .. tostring(p.zone) .. ", continent " .. p.cont) or "not found")
    end
    return lines
end

function ns.World()
    if not world or not world.ready then Build() end
    return world
end
function ns.ForgetWorld() world = nil end

-- the dungeon key a name refers to ("Scarlet Monastery - Library" -> scarlet monastery)
local fallbackKeys
local function DungeonKey(name)
    local n = Norm(name)
    if not n then return nil end
    if not fallbackKeys then
        fallbackKeys = {}
        for k in pairs(ns.DUNGEON_ZONES) do fallbackKeys[#fallbackKeys + 1] = Norm(k) end
        table.sort(fallbackKeys, function(a, b) return #a > #b end) -- longest first
    end
    return n, fallbackKeys
end

local normZones -- [norm dungeon] = list of zone names
local function FallbackZones(key)
    if not normZones then
        normZones = {}
        for k, v in pairs(ns.DUNGEON_ZONES) do normZones[Norm(k)] = v end
    end
    return normZones[key]
end

-- Where a dungeon, raid or zone named this is: { cont, x, y, zone } on its continent
function ns.PlaceOfActivity(name)
    local w = ns.World()
    if not w.ready then return nil end
    local n, keys = DungeonKey(name)
    if not n then return nil end
    -- the game's entrance pin, by name or by the start of the name ("Dire Maul - East")
    if w.entrances[n] then return w.entrances[n] end
    for ek, place in pairs(w.entrances) do
        if n:sub(1, #ek) == ek then return place end
    end
    -- a zone of that name (an activity that's a zone)
    if w.zones[n] then return w.zones[n] end
    -- the fallback list: the middle of the dungeon's zone
    for _, k in ipairs(keys) do
        if n == k or n:sub(1, #k + 1) == k .. " " then
            for _, z in ipairs(FallbackZones(k) or {}) do
                local place = w.zones[Norm(z)]
                if place then return place end
            end
        end
    end
end

-- Where a player in a zone (or inside a dungeon) is
function ns.PlaceOfPlayer(areaName)
    local w = ns.World()
    if not w.ready then return nil end
    local n = Norm(areaName)
    if not n then return nil end
    if w.zones[n] then return w.zones[n] end
    return ns.PlaceOfActivity(areaName) -- inside a dungeon: at its entrance
end

-- How far apart, in yards, on the same continent (nil if the game won't say how big
-- the continent is)
function ns.Yards(a, b)
    local size = ns.World().yards[a.cont]
    if a.cont ~= b.cont or not size then return nil end
    local dx, dy = (a.x - b.x) * size[1], (a.y - b.y) * size[2]
    return math.sqrt(dx * dx + dy * dy)
end

-- 1 = close (green), 2 = same continent but further (yellow), 3 = another continent (red)
function ns.Closeness(player, dungeon, closeYards)
    if not player or not dungeon then return nil end
    if player.cont ~= dungeon.cont then return 3 end
    if player.zone == dungeon.zone then return 1 end
    local yards = ns.Yards(player, dungeon)
    if yards and yards <= closeYards then return 1 end
    return 2
end
