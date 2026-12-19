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
-- Hyjal Summit and The Barrow Deeps (raids from 9 Dec) and their areas: from Forever Codex's data
-- of the 1.60.2.71347 client build (published by 16 Dec). That's a 1.60.2 build, which looks like
-- the test server's (the live client is 1.60.1.71427, 14 Dec), so they're all marked reported
-- (shown with "(reported)", items there "likely boosted") until the live game confirms them.
-- In game, with the item on: Royal Seal of Eldre'Thalas (Haunted, 18472) in Verdant Labyrinth,
-- Frozen Heart of the Mountain in Southern Peaks, Royal Seal (Cavernous, 18469) in The Barrow Deeps.
-- Areas the 1.60.2 data gives no set of their own use the raid's: The Rootspire (Warcraft Tavern's
-- Bandalar page says Forest or Grassland, which fits), Hyjal Caverns, The Sunken Monolith, Burial
-- Chamber, Emerald Antechamber, Dreambound Pinnacle; The Shadow Expanse, Prison of Desire,
-- Enfeeblement Chamber. Archimonde's Fall (Forest, Mountainous) isn't placed in a zone there; it has
-- the same set as Mount Hyjal and Hyjal Summit, so it needs no line.
-- Left out for now: the 1.60.2 data has no Stronghold or City biome at all (Everlook, Gadgetzan,
-- Dalaran and Blackfathom Deeps would have none). Every guide still has it, and so does this table,
-- until the live game drops it.
-- Biome items from the same 1.60.2 data (IDs 278211 and up, in BIOME_ITEMS): Forever Codex names
-- them only by their effect, so the comments use that; the game gives the item's own name.
-- Item 279851 (+3% movement speed in Stranglethorn Vale and Riverglades) waits for its name,
-- since ZONE_ITEMS goes by name.
-- Not known yet: any Volcanic area.
--
-- Last checked: 2026-12-19 (newest live client build: 1.60.1.71542, 18 Dec)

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
    -- from the 1.60.2 (test server) data, marked reported until the live game confirms them
    ["Hyjal Summit"] = { F, MT, reported = true },
    ["The Barrow Deeps"] = { H, C, reported = true },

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
    -- raid areas with their own set in the 1.60.2 (test server) data: only inside that raid, and
    -- marked reported until the live game confirms them. Others use the raid's set.
    ["Southern Peaks"] = { S, zone = "Hyjal Summit", reported = true },        -- Warcraft Tavern agrees
    ["Verdant Labyrinth"] = { H, zone = "Hyjal Summit", reported = true },
    ["The Undergrove"] = { M, H, C, zone = "Hyjal Summit", reported = true },
    ["Blackmaw Den"] = { F, M, zone = "The Barrow Deeps", reported = true },
    ["Fungi Forest"] = { F, M, zone = "The Barrow Deeps", reported = true },
    ["Lair of the Seer"] = { F, M, zone = "The Barrow Deeps", reported = true },
    ["Silken Hollow"] = { M, zone = "The Barrow Deeps", reported = true },
    ["Lucent Grotto"] = { S, C, zone = "The Barrow Deeps", reported = true },
    ["Seat of the Raven"] = { S, C, zone = "The Barrow Deeps", reported = true },
    ["Shimmering Cavern"] = { S, C, zone = "The Barrow Deeps", reported = true },
    ["Vault of Chains"] = { W, C, zone = "The Barrow Deeps", reported = true },
    -- the 1.60.1 game files spell it Vor'danaar, the 1.60.2 data Vor'danar: both, until it's seen in game
    ["Vor'danaar Prison"] = { W, C, zone = "The Barrow Deeps", reported = true },
    ["Vor'danar Prison"] = { W, C, zone = "The Barrow Deeps", reported = true },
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
    { item = "Rusthowl's Worn Collar", places = { "Mount Hyjal" } },  -- item 281598; wow.gg, ConquestCapped, Wowhead, wowforever.be
    { item = "Arena Master", places = { "The Maul", "Battle Ring" } },
    { item = "Arena Grand Master", places = { "The Maul", "Battle Ring" } },
}

-- items with a biome bonus: [item ID] = biomes it counts in (from the same game data).
-- Some names have one ID per biome (Royal Seal of Eldre'Thalas) or per level.
ns.BIOME_ITEMS = {
    -- Forest and Grassland
    [271903] = { F }, [271906] = { F }, [272060] = { F }, [272061] = { F },  -- level 48 seals
    [271904] = { F }, [271905] = { F }, [272059] = { F }, [272062] = { F },  -- level 33 seals
    [21565] = { F }, [21567] = { F }, [21566] = { F }, [21568] = { F },      -- Runes of Perfection and Duty
    [19120] = { F },   -- Rune of the Guard Captain
    [270225] = { F },  -- Jewel of the Guard Captain
    [270275] = { F },  -- Cleansed Vilebranch Medallion
    [270276] = { F },  -- Cleansed Vilebranch Icon
    [270226] = { F },  -- Golden Banana
    [277910] = { F },  -- Mysticbloom Seed
    [18470] = { F },   -- Royal Seal of Eldre'Thalas
    [278211] = { F },  -- Grovewalker (1.60.2 data)
    [278480] = { F },  -- Foreststalker (1.60.2 data)
    [279891] = { F },  -- Guidance of Ursoc (1.60.2 data; Forever Codex says 2 items, shows this ID)
    [279892] = { F },  -- Wisdom of Ursol (1.60.2 data)
    -- Snowy
    [249469] = { S },  -- Frozen Heart of the Mountain
    [274760] = { S },  -- Everlook Delivery Bot
    [278223] = { S },  -- Fang of the Forlorn (1.60.2 data)
    [278316] = { S },  -- Froststrider (1.60.2 data)
    [278611] = { S },  -- Bitter Cold (1.60.2 data)
    [278656] = { S },  -- Snowrunners (1.60.2 data)
    -- Desert
    [286556] = { D },  -- Winds of Tanaris
    [277844] = { D },  -- Mirage Mirror
    [274648] = { D },  -- The Desert Rose
    -- Mountainous
    [11819] = { MT },  -- Second Wind
    [278268] = { MT }, -- Living Granite (1.60.2 data)
    [278915] = { MT }, -- Pauldrons of Shattered Summits (1.60.2 data)
    [278920] = { MT }, -- Talusguard (1.60.2 data)
    -- Marsh and Swamp
    [12930] = { M },   -- Briarwood Reed
    [278250] = { M },  -- Sporebloom (1.60.2 data)
    -- Wasteland and Haunted
    [11302] = { W, H },   -- Uther's Strength
    [271214] = { W, H }, [286978] = { W, H }, [271207] = { W, H }, [286979] = { W, H }, [286980] = { W, H },  -- Rotmender's
    [20512] = { W, H },   -- Sanctified Orb
    [277950] = { W },     -- Wastewanderer Rations
    [278253] = { W },     -- Fallen Grove Walker (1.60.2 data)
    -- Haunted
    [18472] = { H },   -- Royal Seal of Eldre'Thalas
    [278433] = { H },  -- Loop of Lingering Echoes (1.60.2 data)
    [278450] = { H },  -- Phantomspeaker Mask (1.60.2 data)
    -- Volcanic
    [249470] = { V },  -- Molten Heart of the Mountain
    -- Cavernous or Underground
    [18469] = { C },   -- Royal Seal of Eldre'Thalas
}

-- the same by name, for ones whose ID isn't published yet
ns.BIOME_ITEM_NAMES = {
    ["Mark of Tyranny"] = { SC },
    ["Black Horn Necklace"] = { SC },
}

-- the biomes where you are now: a place with its own set (a town, or an area inside a raid),
-- else the zone or instance. Returns biomes (nil if not known), and the place's name: where
-- they're not known, the most exact name there is (the subzone), so it can be reported.
-- A set with reported = true isn't confirmed by the live game's data yet; a set with zone = "..."
-- only counts inside that zone. Subzones are readable inside raids (Hyjal Summit: "Verdant Labyrinth",
-- checked 10 Dec).
function ns.BiomesHere()
    local sub = GetSubZoneText and GetSubZoneText() or ""
    if type(sub) ~= "string" then sub = "" end
    local zone = GetRealZoneText and GetRealZoneText() or ""
    if type(zone) ~= "string" then zone = "" end
    local own = ns.BIOME_SUBZONES[sub]
    if own and (not own.zone or own.zone == zone) then return own, sub end
    if ns.BIOMES[zone] then return ns.BIOMES[zone], zone end
    return nil, (sub ~= "" and sub ~= zone) and sub or zone
end


---------------------------------------------------------------------------
-- Biome items: which items count, and whether they're boosted where you are
-- (used by What Biome's item lines and by both addons' glow and tooltip line)
---------------------------------------------------------------------------
function ns.BiomeItemName(id)
    local name
    if C_Item and C_Item.GetItemNameByID then
        local ok, n = pcall(C_Item.GetItemNameByID, id)
        if ok then name = n end
    end
    if not name and GetItemInfo then
        local ok, n = pcall(GetItemInfo, id)
        if ok then name = n end
    end
    if not name and C_Item and C_Item.RequestLoadItemDataByID then
        pcall(C_Item.RequestLoadItemDataByID, id)  -- GET_ITEM_INFO_RECEIVED says when it's in
    end
    if type(name) ~= "string" then name = nil end
    return name
end

-- what makes an item a biome item: { biomes = {...} } or { places = {...} }; nil if it isn't one
function ns.BiomeItemInfo(id, name)
    local biomes = ns.BIOME_ITEMS[id] or (name and ns.BIOME_ITEM_NAMES[name])
    if biomes then return { biomes = biomes } end
    if name then
        for _, z in ipairs(ns.ZONE_ITEMS) do
            if z.item == name then return { places = z.places } end
        end
    end
end

-- is this item (from BiomeItemInfo or YourItems) boosted with these biomes, in this zone and area?
function ns.ItemBoosted(item, biomes, zone, sub)
    if item.biomes and biomes then
        for _, b in ipairs(item.biomes) do
            for _, h in ipairs(biomes) do if b == h then return true end end
        end
    end
    if item.places then
        for _, p in ipairs(item.places) do if p == zone or p == sub then return true end end
    end
    return false
end

-- is the item with this ID boosted where you are now?
-- Returns boosted, the item's info (nil if it isn't a biome item), and the biomes here.
function ns.BoostedHere(id)
    if not id or (issecretvalue and issecretvalue(id)) or type(id) ~= "number" then return false end
    local info = ns.BIOME_ITEMS[id] and { biomes = ns.BIOME_ITEMS[id] } or ns.BiomeItemInfo(id, ns.BiomeItemName(id))
    if not info then return false end
    local biomes = ns.BiomesHere()
    local zone = GetRealZoneText and GetRealZoneText() or ""
    local sub = GetSubZoneText and GetSubZoneText() or ""
    if type(zone) ~= "string" then zone = "" end
    if type(sub) ~= "string" then sub = "" end
    return ns.ItemBoosted(info, biomes, zone, sub), info, biomes
end

-- every biome item you have: { id, name, equipped, biomes or places }
function ns.YourItems()
    local out, seen = {}, {}
    local function add(id, equipped)
        if not id or (seen[id] and not equipped) then return end
        local name = ns.BiomeItemName(id)
        local info = ns.BiomeItemInfo(id, name)
        if not info then return end
        if seen[id] then seen[id].equipped = true return end
        local e = { id = id, name = name or ("item " .. id), equipped = equipped, biomes = info.biomes, places = info.places }
        seen[id] = e
        out[#out + 1] = e
    end
    if GetInventoryItemID then
        for slot = 1, 19 do
            local ok, id = pcall(GetInventoryItemID, "player", slot)
            if ok then add(id, true) end
        end
    end
    local slots = C_Container and C_Container.GetContainerNumSlots
    local itemAt = C_Container and C_Container.GetContainerItemID
    if slots and itemAt then
        for bag = 0, 5 do
            local ok, n = pcall(slots, bag)
            for s = 1, (ok and n or 0) do
                local ok2, id = pcall(itemAt, bag, s)
                if ok2 then add(id, false) end
            end
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

---------------------------------------------------------------------------
-- Buff Notice and What Biome both do the biome line, the glow and the tooltip line. With both
-- installed, Buff Notice has priority (from Buff Notice 2.7.0 and What Biome 1.2.0): What Biome
-- switches itself off. Older pairs did it the other way round, so check the versions.
---------------------------------------------------------------------------
ns.BIOME_PRIORITY_BN = "2.7.0"   -- Buff Notice from this version keeps biomes when both are installed
ns.BIOME_PRIORITY_WB = "1.2.0"   -- What Biome from this version switches off for it

-- the version of another addon if it's loaded, nil if it isn't
function ns.AddOnVersion(name)
    local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if not loaded then return nil end
    local ok, v = pcall(loaded, name)
    if not (ok and v) then return nil end
    local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
    local ver
    if meta then
        local ok2, m = pcall(meta, name, "Version")
        if ok2 then ver = m end
    end
    return type(ver) == "string" and ver or "0"
end

-- is version "have" at least "want" (numbers compared part by part: 2.10.0 is above 2.9.1)
function ns.VersionAtLeast(have, want)
    local a, b = {}, {}
    for n in tostring(have):gmatch("%d+") do a[#a + 1] = tonumber(n) end
    for n in tostring(want):gmatch("%d+") do b[#b + 1] = tonumber(n) end
    for i = 1, math.max(#a, #b) do
        local x, y = a[i] or 0, b[i] or 0
        if x ~= y then return x > y end
    end
    return true
end

return ns
