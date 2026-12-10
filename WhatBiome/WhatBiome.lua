-- What Biome (WoW Forever)
-- Some Forever gear gets a bonus in the right biome: a trinket's attack power tripled in
-- forests, a mana restore doubled in the mountains. The game doesn't say which biome you're
-- in, and doesn't tell addons either, so What Biome goes by the game's own biome data for
-- every zone, town, dungeon, raid and battleground (Biomes.lua, shared with Buff Notice).
-- It shows the biome as a line of text you can put anywhere, and under it the biome items
-- you carry that are boosted here, equipped or still in your bags.

local ADDON_NAME, ns = ...

local defaults = {
    updateNotice = true,  -- "a newer version is out" chat notice (VersionCheck.lua)
    items = true,         -- under the biome: your biome items that are boosted here
    nudge = true,         -- say in chat when an item in your bags is boosted where you've arrived
}

local db
local text
local told = {}           -- [place .. item] = true: already said this session

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100What Biome:|r " .. msg)
end

---------------------------------------------------------------------------
-- Your biome items
---------------------------------------------------------------------------
local function ItemName(id)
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
        pcall(C_Item.RequestLoadItemDataByID, id)  -- GET_ITEM_INFO_RECEIVED updates the line
    end
    return name
end

-- what makes an item a biome item: its biomes, or the places it names
local function BiomeInfo(id, name)
    local biomes = ns.BIOME_ITEMS[id] or (name and ns.BIOME_ITEM_NAMES[name])
    if biomes then return { biomes = biomes } end
    if name then
        for _, z in ipairs(ns.ZONE_ITEMS) do
            if z.item == name then return { places = z.places } end
        end
    end
end

-- every biome item you have: { id, name, equipped, biomes or places }
function ns.YourItems()
    local out, seen = {}, {}
    local function add(id, equipped)
        if not id or (seen[id] and not equipped) then return end
        local name = ItemName(id)
        local info = BiomeInfo(id, name)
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

-- is this item boosted here?
local function Boosted(item, biomes, zone, sub)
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

local function Here()
    local zone = GetRealZoneText and GetRealZoneText() or ""
    local sub = GetSubZoneText and GetSubZoneText() or ""
    return zone, sub
end

local GREEN, ORANGE, GREY = "|cff40ff40", "|cffffa040", "|cff999999"
local MAX_LINES = 3

local function ItemLines(biomes)
    if not db.items then return {} end
    local zone, sub = Here()
    local on, bags = {}, {}
    for _, item in ipairs(ns.YourItems()) do
        if Boosted(item, biomes, zone, sub) then
            if item.equipped then on[#on + 1] = item.name else bags[#bags + 1] = item.name end
        end
    end
    -- a place reported by one guide only: "likely", until the game's data confirms it
    local likely = type(biomes) == "table" and biomes.reported
    local lines = {}
    for _, n in ipairs(on) do lines[#lines + 1] = GREEN .. (likely and "Likely boosted: " or "Boosted: ") .. n .. "|r" end
    for _, n in ipairs(bags) do
        lines[#lines + 1] = ORANGE .. "In your bags: " .. n .. (likely and " (likely boosted here)|r" or " (boosted here)|r")
    end
    if #lines > MAX_LINES then
        local more = #lines - (MAX_LINES - 1)
        for i = #lines, MAX_LINES, -1 do lines[i] = nil end
        lines[MAX_LINES] = GREY .. "and " .. more .. " more (hover for the list)|r"
    end
    return lines
end

-- arriving somewhere: say once if an item in your bags is boosted here
local function Nudge()
    if not db or not db.nudge then return end
    local biomes = ns.BiomesHere()
    local zone, sub = Here()
    local place = zone .. "/" .. sub
    for _, item in ipairs(ns.YourItems()) do
        if not item.equipped and Boosted(item, biomes, zone, sub) and not told[place .. item.id] then
            told[place .. item.id] = true
            if type(biomes) == "table" and biomes.reported then
                Print(("%s is likely boosted here (%s, reported by one guide), and it's in your bags."):format(item.name, sub ~= "" and sub or zone))
            else
                Print(("%s is boosted here (%s), and it's in your bags."):format(item.name, sub ~= "" and sub or zone))
            end
        end
    end
end

local function Tooltip(tt, biomes, place)
    tt:AddLine("What Biome")
    if biomes then
        local names = {}
        for _, b in ipairs(biomes) do names[#names + 1] = ns.BIOME_NAMES[b] or b end
        tt:AddLine((place ~= "" and place or "Here") .. ": " .. table.concat(names, ", "), 1, 1, 1, true)
        if biomes.reported then
            tt:AddLine("Reported by one guide (Warcraft Tavern), not in the game's data yet.", 0.6, 0.6, 0.6, true)
        end
    else
        tt:AddLine((place ~= "" and place or "Here") .. ": not known yet", 0.6, 0.6, 0.6, true)
    end
    local zone, sub = Here()
    local items = ns.YourItems()
    if #items > 0 then
        tt:AddLine(" ")
        tt:AddLine("Your biome items")
        for _, item in ipairs(items) do
            local where = {}
            for _, b in ipairs(item.biomes or {}) do where[#where + 1] = ns.BIOME_NAMES[b] or b end
            for _, p in ipairs(item.places or {}) do where[#where + 1] = p end
            local boosted = Boosted(item, biomes, zone, sub)
            local r, g, b = 0.6, 0.6, 0.6
            if boosted then r, g, b = (item.equipped and 0.25 or 1), (item.equipped and 1 or 0.63), 0.25 end
            tt:AddDoubleLine(item.name .. (item.equipped and "" or " (bags)"), table.concat(where, ", "), r, g, b, 0.8, 0.8, 0.8)
        end
    end
    tt:AddLine(" ")
    tt:AddLine("From the game's biome data. Most of Hyjal Summit and The Barrow Deeps isn't known yet.", 0.6, 0.6, 0.6, true)
end

---------------------------------------------------------------------------
-- Settings page and slash command
---------------------------------------------------------------------------
local function BuildOptions()
    local controls = {}
    local function add(c) controls[#controls + 1] = c end
    local function note(h, msg) add({ type = "info", height = h, lines = function() return "|cff999999" .. msg .. "|r" end }) end

    add({ type = "header", label = "What it shows" })
    for _, c in ipairs(ns.BiomeTextControls(text, "show")) do add(c) end
    add({ type = "check", key = "items", label = "Under it, your biome items that are boosted here (green if equipped, orange if in your bags)" })
    add({ type = "check", key = "nudge", label = "Tell me in chat when an item in my bags is boosted where I've arrived" })
    note(44, "Hover the text for the full list of your biome items and where each one is boosted. "
        .. "Zone items (Staff of Westfall, Swamp Roamer's Band...) count in the places they name.")

    add({ type = "header", label = "Look" })
    for _, c in ipairs(ns.BiomeTextControls(text, "look")) do add(c) end
    note(30, "Fonts include any SharedMedia fonts you have (from WeakAuras, ElvUI and the like).")

    add({ type = "header", label = "Position and test" })
    for _, c in ipairs(ns.BiomeTextControls(text, "place")) do add(c) end
    note(44, "Test shows a sample line with sample items, so you can style and place it anywhere. "
        .. "Move shows the text with a blue background to drag; Lock when it's placed.")

    add({ type = "header", label = "How it works" })
    note(70, "Some Forever gear gets a bonus in the right biome. The game doesn't tell addons which biome you're in, "
        .. "so What Biome uses the game's own biome data for every zone, town, dungeon, raid and battleground. "
        .. "A town with its own biome (Everlook, Gadgetzan, Booty Bay) counts instead of its zone. "
        .. "Most of Hyjal Summit, The Barrow Deeps and any Volcanic places aren't known yet; there the text names the area "
        .. "you're in (Verdant Labyrinth, Hyjal Caverns...), and they come in updates. Three Hyjal areas reported by one "
        .. "guide (The Rootspire, The Undergrove, Southern Peaks) show with \"(reported)\", and items there as likely boosted.")

    ns.CreateOptions({
        title = "What Biome",
        updateNotice = true,
        changes = {
            { "1.0.1", "Three Hyjal Summit areas reported by one guide (The Rootspire Forest, The Undergrove Marsh, Southern Peaks Snowy) now show their biome, marked \"(reported)\", and items there show as likely boosted until the game's data confirms it" },
            { "1.0.0", "First release: the biome you're in, as movable text with your choice of font, size, outline and colours",
                       "Your biome items that are boosted here, equipped or in your bags, and a note in chat when one in your bags is",
                       "Where the biome isn't known yet, it says so and names the area you're in" },
        },
        icon = "Interface\\Icons\\INV_Misc_Map_01",
        about = "Which biome you're in, and which of your items it boosts",
        credit = "Created by Miff, supported by Claude",
        slash = "/whatbiome",
        db = db,
        onChange = function() text.Style(); text:Update() end,
        controls = controls,
    })
end

function WhatBiome_OnAddonCompartmentClick()
    if ns.OpenOptions then ns.OpenOptions() end
end

SLASH_WHATBIOME1 = "/whatbiome"
SLASH_WHATBIOME2 = "/wbiome"
SlashCmdList.WHATBIOME = function(msg)
    local cmd = ((msg or ""):lower():match("^(%S*)")) or ""
    if not db then return end
    if cmd == "" then
        if ns.OpenOptions then ns.OpenOptions() end
        return
    elseif cmd == "move" or cmd == "unlock" then
        text:SetMoving(true)
        Print("drag the text where you want it, then /whatbiome lock")
    elseif cmd == "lock" then
        text:SetMoving(false)
        Print("locked")
    elseif cmd == "reset" then
        text:Reset()
        Print("back in its default spot")
    elseif cmd == "test" then
        text:SetTest(not text:IsTesting())
        Print("test " .. (text:IsTesting() and "on" or "off"))
    elseif cmd == "show" or cmd == "hide" or cmd == "toggle" then
        db.biomeShow = (cmd == "show") or (cmd == "toggle" and not db.biomeShow)
        text:Update()
        Print("biome text " .. (db.biomeShow and "on" or "off"))
    elseif cmd == "where" then
        local biomes, place = ns.BiomesHere()
        local names = {}
        for _, b in ipairs(biomes or {}) do names[#names + 1] = ns.BIOME_NAMES[b] or b end
        Print((place ~= "" and place or "here") .. ": " .. (biomes and table.concat(names, ", ") or "not known yet")
            .. (biomes and biomes.reported and " (reported by one guide, not in the game's data yet)" or ""))
    elseif cmd == "items" then
        local items = ns.YourItems()
        if #items == 0 then Print("you're not carrying any biome items.") end
        local biomes = ns.BiomesHere()
        local zone, sub = Here()
        for _, item in ipairs(items) do
            local where = {}
            for _, b in ipairs(item.biomes or {}) do where[#where + 1] = ns.BIOME_NAMES[b] or b end
            for _, p in ipairs(item.places or {}) do where[#where + 1] = p end
            Print(("%s%s: %s%s"):format(item.name, item.equipped and "" or " (bags)", table.concat(where, ", "),
                Boosted(item, biomes, zone, sub) and (biomes and biomes.reported and " |cff40ff40(likely boosted here)|r"
                    or " |cff40ff40(boosted here)|r") or ""))
        end
    else
        Print("v" .. ns.version .. " commands (or just /whatbiome for the settings page):")
        Print("/whatbiome where - the biome you're in")
        Print("/whatbiome items - your biome items and where each is boosted")
        Print("/whatbiome show | hide - the biome text on or off")
        Print("/whatbiome move, /whatbiome lock, /whatbiome reset - place the text")
        Print("/whatbiome test - a sample line to style and place")
    end
    if ns.RefreshOptions then ns.RefreshOptions() end
end

---------------------------------------------------------------------------
-- Start up
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        WhatBiomeDB = WhatBiomeDB or {}
        for k, v in pairs(defaults) do
            if WhatBiomeDB[k] == nil then WhatBiomeDB[k] = v end
        end
        db = WhatBiomeDB
        ns.db = db
        text = ns.BiomeText({
            db = db, name = "WhatBiomeText", print = Print,
            extraLines = function(biomes) return ItemLines(biomes) end,
            testLines = { GREEN .. "Boosted: Rune of the Guard Captain|r", ORANGE .. "In your bags: Second Wind (boosted here)|r" },
            tooltip = Tooltip,
            events = { "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED" },
        })
        ns.text = text
        if ns.StartVersionCheck then ns.StartVersionCheck(db, "What Biome") end
    elseif event == "PLAYER_LOGIN" then
        BuildOptions()
        for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        text:Update()
    else
        Nudge()
    end
end)
