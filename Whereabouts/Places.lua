-- Where things are, for Whereabouts' distance colours.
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

local function TopMap()
    local start
    if C_Map.GetBestMapForUnit then
        local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
        if ok and type(id) == "number" then start = id end
    end
    for _, id in ipairs({ start, 947, 946 }) do -- your map, else Azeroth, else the cosmic map
        if id and MapInfo(id) then
            local top, guard = id, 0
            while guard < 10 do
                local info = MapInfo(top)
                if not info or not info.parentMapID or info.parentMapID == 0 then break end
                top, guard = info.parentMapID, guard + 1
            end
            return top
        end
    end
end

local function XY(pos)
    if type(pos) ~= "table" then return nil end
    if pos.x and pos.y then return pos.x, pos.y end
    if pos.GetXY then return pos:GetXY() end
end

local function Build()
    world = { zones = {}, entrances = {}, yards = {}, ready = false }
    if not (C_Map and C_Map.GetMapInfo and C_Map.GetMapChildrenInfo and C_Map.GetMapRectOnMap) then return world end
    local top = TopMap()
    if not top then return world end
    local ok, kids = pcall(C_Map.GetMapChildrenInfo, top, nil, true)
    if not ok or type(kids) ~= "table" then return world end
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
    return world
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
