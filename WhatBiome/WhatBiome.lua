-- What Biome (WoW Forever)
-- Some Forever gear gets a bonus in the right biome: a trinket's attack power tripled in
-- forests, a mana restore doubled in the mountains. The game doesn't say which biome you're
-- in, and doesn't tell addons either, so What Biome goes by the game's own biome data for
-- every zone, town, dungeon, raid and battleground (Biomes.lua, shared with Buff Notice).
-- It shows the biome as a line of text you can put anywhere, and under it the biome items
-- you carry that are boosted here, equipped or still in your bags.
-- Buff Notice does the biome line, glow and tooltip line too. With both installed, Buff Notice
-- has priority and What Biome switches itself off (from Buff Notice 2.7.0 and What Biome 1.2.0).

local ADDON_NAME, ns = ...

local defaults = {
    updateNotice = true,  -- "a newer version is out" chat notice (VersionCheck.lua)
    items = true,         -- under the biome: your biome items that are boosted here
    nudge = true,         -- say in chat when an item in your bags is boosted where you've arrived
    quietTaxi = true,     -- ...but not while on a flight path (it says so where you land instead)
}

local db
local text
local told = {}           -- [place .. item] = true: already said this session

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100What Biome:|r " .. msg)
end

---------------------------------------------------------------------------
-- Your biome items (which items count, and the boost check, are in Biomes.lua, shared with
-- Buff Notice: ns.YourItems, ns.ItemBoosted, ns.BoostedHere)
---------------------------------------------------------------------------
local Boosted = function(item, biomes, zone, sub) return ns.ItemBoosted(item, biomes, zone, sub) end

local function Here()
    local zone = GetRealZoneText and GetRealZoneText() or ""
    local sub = GetSubZoneText and GetSubZoneText() or ""
    return zone, sub
end

-- Buff Notice 2.7.0 or newer is loaded: it has priority, so What Biome is switched off.
-- (An older Buff Notice steps aside for What Biome itself, so What Biome stays on then.)
local function BuffNoticeFirst()
    local v = ns.AddOnVersion and ns.AddOnVersion("BattleShoutReminder")
    return v ~= nil and ns.VersionAtLeast(v, ns.BIOME_PRIORITY_BN)
end
ns.BuffNoticeFirst = BuffNoticeFirst
local function Active() return not BuffNoticeFirst() end
local OFF_MSG = "Buff Notice is installed, so What Biome is switched off: Buff Notice shows the biome line, "
    .. "the glow and the tooltip line. Disable one of them in your AddOns list to stop this message."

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
    -- a reported place (not confirmed by the live game's data yet): "likely", until it is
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

local function OnFlightPath() return UnitOnTaxi and UnitOnTaxi("player") and true or false end

-- arriving somewhere: say once if an item in your bags is boosted here
-- (not while flying over places on a flight path, unless asked: it says so where you land)
local function Nudge()
    if not db or not db.nudge or not Active() then return end
    if db.quietTaxi and OnFlightPath() then return end
    local biomes = ns.BiomesHere()
    local zone, sub = Here()
    local place = zone .. "/" .. sub
    for _, item in ipairs(ns.YourItems()) do
        if not item.equipped and Boosted(item, biomes, zone, sub) and not told[place .. item.id] then
            told[place .. item.id] = true
            if type(biomes) == "table" and biomes.reported then
                Print(("%s is likely boosted here (%s, reported, not confirmed yet), and it's in your bags."):format(item.name, sub ~= "" and sub or zone))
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
            tt:AddLine("Reported: from the test server's game data, not confirmed in the live game yet.", 0.6, 0.6, 0.6, true)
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
    tt:AddLine("From the game's biome data. Hyjal Summit and The Barrow Deeps are reported, not confirmed yet.", 0.6, 0.6, 0.6, true)
end

---------------------------------------------------------------------------
-- Settings page and slash command
---------------------------------------------------------------------------
local function BuildOptions()
    local controls = {}
    local function add(c) controls[#controls + 1] = c end
    local function note(h, msg) add({ type = "info", height = h, lines = function() return "|cff999999" .. msg .. "|r" end }) end

    if not Active() then
        add({ type = "header", label = "Switched off: Buff Notice has priority" })
        add({ type = "info", height = 72, lines = function()
            return "|cffffa040Buff Notice is installed, and it shows the biome line, the glow on your boosted items "
                .. "and the tooltip line, so What Biome is switched off. Its settings are in Buff Notice's Biome and "
                .. "Biome gear sections (/bsn).|r\n|cff999999To use What Biome instead, disable Buff Notice in your AddOns list. "
                .. "/whatbiome where and /whatbiome items still work.|r" end })
    else
        add({ type = "header", label = "What it shows" })
        for _, c in ipairs(ns.BiomeTextControls(text, "show")) do add(c) end
        add({ type = "check", key = "items", label = "Under it, your biome items that are boosted here (green if equipped, orange if in your bags)" })
        for _, c in ipairs(ns.BiomeTextControls(text, "items")) do add(c) end
        add({ type = "check", key = "nudge", label = "Tell me in chat when an item in my bags is boosted where I've arrived" })
        add({ type = "check", key = "quietTaxi", label = "Not while I'm on a flight path (it tells you where you land instead)" })
        note(58, "Hover the text for the full list of your biome items and where each one is boosted. "
            .. "Zone items (Staff of Westfall, Swamp Roamer's Band...) count in the places they name. "
            .. "The glow works on the game's own bags, bank and character window; with a bag addon, the tooltip line still shows.")

        add({ type = "header", label = "Look" })
        for _, c in ipairs(ns.BiomeTextControls(text, "look")) do add(c) end
        note(30, "Fonts include any SharedMedia fonts you have (from WeakAuras, ElvUI and the like).")

        add({ type = "header", label = "Position and test" })
        for _, c in ipairs(ns.BiomeTextControls(text, "place")) do add(c) end
        note(44, "Test shows a sample line with sample items, so you can style and place it anywhere. "
            .. "Move shows the text with a blue background to drag; Lock when it's placed.")
    end

    add({ type = "header", label = "How it works" })
    note(70, "Some Forever gear gets a bonus in the right biome. The game doesn't tell addons which biome you're in, "
        .. "so What Biome uses the game's own biome data for every zone, town, dungeon, raid and battleground. "
        .. "A town with its own biome (Everlook, Gadgetzan, Booty Bay) counts instead of its zone. "
        .. "Hyjal Summit and The Barrow Deeps come from the test server's game data, so they show with \"(reported)\", "
        .. "and items there as likely boosted, until the live game confirms them. Volcanic places aren't known yet; "
        .. "where a biome isn't known, the text names the area you're in, and they come in updates.")

    ns.CreateOptions({
        title = "What Biome",
        updateNotice = true,
        changes = {
            { "1.3.0", "No more chat notes about boosted items while you're on a flight path: it tells you where you land instead. Untick \"Not while I'm on a flight path\" under What it shows to hear about every place you fly over" },
            { "1.2.2", "15 more biome items now glow and say so in their tooltip where they're boosted, among them Loop of Lingering Echoes and Phantomspeaker Mask (Haunted), plus Forest, Snowy, Mountainous, Marsh and Wasteland items. They come from the same test server data as Hyjal Summit and The Barrow Deeps" },
            { "1.2.1", "Hyjal Summit and The Barrow Deeps now show their biomes, and so do 12 areas inside them (Verdant Labyrinth Haunted, The Undergrove Marsh, Haunted and Cavernous, Lucent Grotto Snowy and Cavernous...)",
                       "They come from the test server's game data, so they're marked \"(reported)\" and items there show as likely boosted until the live game confirms them. The Rootspire now goes by Hyjal Summit's Forest and Mountainous" },
            { "1.2.0", "With Buff Notice installed too, What Biome switches itself off and says so in chat and on its settings page: Buff Notice has priority for the biome line, the glow and the tooltip line",
                       "/whatbiome where and /whatbiome items still work while it's off" },
            { "1.1.1", "Rusthowl's Worn Collar counts in Mount Hyjal, like the other zone items",
                       "The Undergrove in Hyjal Summit is back to \"not known yet\": the one guide that gave it Marsh and Swamp no longer does" },
            { "1.1.0", "Your items boosted where you are now glow in your bags, bank and character window",
                       "A biome item's tooltip says whether its bonus is active here, or where it would be (both can be turned off under What it shows)" },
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
        onChange = function() text.Style(); text:Update(); if ns.glow then ns.glow:Refresh() end end,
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
    elseif not Active() and cmd ~= "where" and cmd ~= "items" then
        Print(OFF_MSG)
        Print("/whatbiome where and /whatbiome items still work.")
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
            .. (biomes and biomes.reported and " (reported, not confirmed in the live game yet)" or ""))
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
            enabled = Active,
            events = { "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED" },
        })
        ns.text = text
        -- a glow on your boosted items, and a line on their tooltips
        ns.glow = ns.BiomeGlow({ db = db, key = "WhatBiome", enabled = Active })
        if ns.StartVersionCheck then ns.StartVersionCheck(db, "What Biome") end
    elseif event == "PLAYER_LOGIN" then
        BuildOptions()
        if not Active() then Print(OFF_MSG) end
        -- PLAYER_CONTROL_GAINED: landing at the end of a flight path
        for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_CONTROL_GAINED" }) do
            pcall(ev.RegisterEvent, ev, e)
        end
        text:Update()
    else
        Nudge()
    end
end)
