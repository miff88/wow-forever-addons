-- WoW Forever biomes: which biomes each place counts as.
--
-- One copy for every addon that needs it; copied into an addon's folder when it's built.
-- Not an addon on its own (no .toc), so it's never released by itself.
--
-- The game has no biome API (checked in game, 10 Dec 2026: no global or C_ function with
-- "biome" in its name), so this table is the source. It follows the game's own data as
-- published from the 1.60.1.71091 client build (forever-codex.com/gear/biomes), checked
-- against Wowhead's Biomes Overview (updated 2026/12/03, patch 1.60.1), ConquestCapped
-- (from build 1.60.1 game files) and wowforever.be. All four agree on the counts per biome.
--
-- Names are the English names the game gives (GetRealZoneText / GetSubZoneText / instance
-- names). A town listed on its own (Everlook, Gadgetzan...) has its own set in the game's
-- data, used instead of its zone's.
--
-- Not known yet (as of 10 Dec 2026): Hyjal Summit and The Barrow Deeps (raids from 9 Dec),
-- any Volcanic area, and raids whose wings differ.
--
-- Last checked: 2026-12-10

local _, ns = ...
ns = ns or {}

local F, M, W, D, S, MT, H, C, SC, V =
    "forest", "marsh", "wasteland", "desert", "snowy", "mountain", "haunted", "cavern", "city", "volcanic"

ns.BIOME_NAMES = {
    forest = "Forest and Grassland", marsh = "Marsh and Swamp", wasteland = "Wasteland",
    desert = "Desert", snowy = "Snowy", mountain = "Mountainous", haunted = "Haunted",
    cavern = "Cavernous or Underground", city = "Stronghold or City", volcanic = "Volcanic",
}

ns.BIOMES = {
    -- Eastern Kingdoms
    ["Alterac Mountains"] = { S, MT },
    ["Arathi Highlands"] = { F, MT },
    ["Badlands"] = { W, D, MT },
    ["Blackrock Mountain"] = { MT, SC },
    ["Blasted Lands"] = { W, D },
    ["Burning Steppes"] = { W, MT },
    ["Deadwind Pass"] = { W, MT, H },
    ["Dun Morogh"] = { F, S, MT },
    ["Duskwood"] = { F, H },
    ["Eastern Plaguelands"] = { F, W, H },
    ["Elwynn Forest"] = { F },
    ["Gilneas"] = { F, H, SC },
    ["Hillsbrad Foothills"] = { F, MT },
    ["The Hinterlands"] = { F, MT },
    ["Ironforge"] = { C, SC },
    ["Loch Modan"] = { F, MT },
    ["Redridge Mountains"] = { F, MT },
    ["Riverglades"] = { F, M },
    ["Ruins of Gilneas"] = { F, H, SC },
    ["Searing Gorge"] = { W, MT },
    ["Silverpine Forest"] = { F, W, H },
    ["Stormwind City"] = { F, SC },
    ["Stranglethorn Vale"] = { F, MT },
    ["Swamp of Sorrows"] = { F, M, H },
    ["Tirisfal Glades"] = { F, W, H },
    ["Undercity"] = { W, H, C, SC },
    ["Western Plaguelands"] = { F, W, H },
    ["Westfall"] = { F, W },
    ["Wetlands"] = { F, M },

    -- Kalimdor
    ["Ashenvale"] = { F },
    ["Azshara"] = { F, MT },
    ["The Barrens"] = { W, D, MT },
    ["Darkshore"] = { F, M },
    ["Darnassus"] = { F, SC },
    ["Desolace"] = { W, D },
    ["Durotar"] = { W, D },
    ["Dustwallow Marsh"] = { F, M },
    ["Felwood"] = { F, W, H },
    ["Feralas"] = { F, M },
    ["Moonglade"] = { F },
    ["Mount Hyjal"] = { F, MT },
    ["Mulgore"] = { F, MT },
    ["Orgrimmar"] = { W, D, SC },
    ["Shen'dralas"] = { F, W, H },
    ["Silithus"] = { W, D },
    ["Stonetalon Mountains"] = { F, MT },
    ["Tanaris"] = { W, D },
    ["Teldrassil"] = { F },
    ["Thousand Needles"] = { D, MT },
    ["Thunder Bluff"] = { MT, SC },
    ["Un'Goro Crater"] = { F, M },
    ["Winterspring"] = { F, S, MT },

    -- elsewhere
    ["Zephras Isle"] = { F, MT },
    ["Darkspear Islands"] = { F },

    -- dungeons
    ["Alcaz Prison"] = { C, SC },
    ["Blackfathom Deeps"] = { SC },
    ["Blackmaw Hold"] = { F, MT, C, SC },
    ["Blackrock Depths"] = { C, SC },
    ["Blackrock Spire"] = { C, SC },
    ["City of Dalaran"] = { SC },
    ["The Deadmines"] = { C, SC },
    ["Dire Maul"] = { F, H, SC },
    ["The Drowned City"] = { M, H, SC },
    ["Excavation Site: Wetlands"] = { F, M },
    ["Gnomeregan"] = { C, SC },
    ["The Hall of Thanes"] = { H, C, SC },
    ["Krol'dok Stronghold"] = { F, MT, SC },
    ["Maraudon"] = { M, H, C },
    ["Ragefire Chasm"] = { C },
    ["Razorfen Downs"] = { W, H, SC },
    ["Razorfen Kraul"] = { W, SC },
    ["Ruins of Lordaeron"] = { W, H, SC },
    ["Scarlet Monastery"] = { H, SC },
    ["Scholomance"] = { H, SC },
    ["Shadowfang Keep"] = { F, H, SC },
    ["The Shaper's Terrace"] = { F, M },
    ["The Stockade"] = { C, SC },
    ["Stratholme"] = { W, H, SC },
    ["The Temple of Atal'Hakkar"] = { M, H, SC },
    ["Uldaman"] = { D, C, SC },
    ["Wailing Caverns"] = { M, C },
    ["Zul'Farrak"] = { W, D, H, SC },

    -- raids
    ["Ahn'Qiraj"] = { D, SC },
    ["Blackwing Lair"] = { C, SC },
    ["Molten Core"] = { C },
    ["Naxxramas"] = { H, SC },
    ["Onyxia's Lair"] = { C },
    ["Ruins of Ahn'Qiraj"] = { D, SC },
    ["Temple of Ahn'Qiraj"] = { D, SC },
    ["Zul'Gurub"] = { F, H, SC },
    -- ["Hyjal Summit"] = not known yet
    -- ["The Barrow Deeps"] = not known yet

    -- battlegrounds
    ["Alterac Valley"] = { F, S, MT },
    ["Arathi Basin"] = { F, MT },
    ["Warsong Gulch"] = { F, SC },
}

-- places inside a zone with their own set in the game's data (checked by subzone first)
ns.BIOME_SUBZONES = {
    ["Booty Bay"] = { F, SC },           -- Stranglethorn Vale
    ["Everlook"] = { SC },               -- Winterspring
    ["Gadgetzan"] = { SC },              -- Tanaris
    ["Thalanaar"] = { F },               -- Feralas
    ["Valanaar"] = { F, SC },            -- Zephras Isle
    ["Gates of Ahn'Qiraj"] = { D, SC },  -- Silithus
    ["Manor Mistmantle"] = { H },        -- Duskwood
    ["Dalaran"] = { SC },                -- City of Dalaran
}

-- items that name their own places instead of a biome
ns.ZONE_ITEMS = {
    { item = "Swamp Roamer's Band", places = { "Dustwallow Marsh", "Swamp of Sorrows" } },
    { item = "Staff of Westfall", places = { "Elwynn Forest", "Redridge Mountains", "The Deadmines", "Westfall" } },
    { item = "Enchanted Moonstalker Cloak", places = { "Darkshore" } },
    { item = "Nightskulker Ring", places = { "Duskwood" } },
    { item = "Forsaken Greataxe", places = { "Hillsbrad Foothills", "Silverpine Forest" } },
    { item = "Gnarled Necromancer's Staff", places = { "Hillsbrad Foothills", "Silverpine Forest" } },
    { item = "Graverobber's Shovel", places = { "Raven Hill Cemetery", "Scarlet Monastery" } },
    { item = "Agamaggan's Clutch", places = { "Razorfen Downs", "Razorfen Kraul", "The Barrens", "Thousand Needles" } },
    { item = "Silverlaine's Family Seal", places = { "Shadowfang Keep", "Silverpine Forest", "Tirisfal Glades" } },
    { item = "Wintersaber Hide Lined Gloves", places = { "Winterspring" } },
    { item = "Arena Master", places = { "The Maul", "Battle Ring" } },
    { item = "Arena Grand Master", places = { "The Maul", "Battle Ring" } },
}

-- the biomes where you are now: a town with its own set, else the zone or instance
function ns.BiomesHere()
    local sub = GetSubZoneText and GetSubZoneText() or ""
    if ns.BIOME_SUBZONES[sub] then return ns.BIOME_SUBZONES[sub], sub end
    local zone = GetRealZoneText and GetRealZoneText() or ""
    if ns.BIOMES[zone] then return ns.BIOMES[zone], zone end
    return nil, zone
end

return ns
