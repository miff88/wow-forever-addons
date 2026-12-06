-- LFG Whereabouts (WoW Forever)
-- Shows where each player in the group finder is right now, in the top right of their
-- listing. The line under a player's name is what they're queued for (a dungeon, or
-- "5 activities"), not where they are; the game does send their current zone with each
-- listing, it just isn't shown. No /who needed.

local ADDON_NAME, ns = ...
local FINDER = "Blizzard_GroupFinder_VanillaStyle" -- Forever's group finder (loads on demand)

local defaults = {
    updateNotice = true,  -- "a newer version is out" chat notice (VersionCheck.lua)
    enabled  = true,
    groups   = true,      -- groups: show where the leader is
    sameZone = true,      -- (1.0) green when they're in the same zone as you
    colourBy = "dungeon", -- "dungeon": how far from what they're queued for; "you": your zone; "none"
    closeYards = 4000,    -- green within this many yards of the dungeon (about the next zone over)
    fade     = "none",    -- fade listings that are far away: "none", "red" (another continent), "notgreen"
    fadeAlpha = 35,       -- how faint, in %
    lfgForever = true,    -- colour the zones in LFG Forever's list too (LFGForever.lua)
}

local COLOURS = {
    [1] = { 0.3, 1, 0.3 },   -- close to the dungeon
    [2] = { 1, 0.85, 0.1 },  -- same continent, further away
    [3] = { 1, 0.3, 0.3 },   -- another continent
}

ns.COLOURS = COLOURS

local db
local labels = setmetatable({}, { __mode = "k" }) -- [listing frame] = our zone text
local faded = setmetatable({}, { __mode = "k" })  -- [listing frame] = true while we've faded it
local hooked = false

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100LFG Whereabouts:|r " .. msg)
end

---------------------------------------------------------------------------
-- Where a listing is: the player's zone, or for a group the leader's
---------------------------------------------------------------------------
local function ZoneOf(resultID)
    if not (C_LFGList and C_LFGList.GetSearchResultInfo) then return end
    local ok, info = pcall(C_LFGList.GetSearchResultInfo, resultID)
    if not ok or type(info) ~= "table" or IsSecret(info) then return end
    local n = info.numMembers
    local group = not IsSecret(n) and type(n) == "number" and n > 1
    local member
    if group then
        if not db.groups then return end
        local okL, m = pcall(C_LFGList.GetSearchResultLeaderInfo, resultID)
        if okL then member = m end
    else
        local okP, m = pcall(C_LFGList.GetSearchResultPlayerInfo, resultID, 1)
        if okP then member = m end
    end
    if type(member) ~= "table" or IsSecret(member) then return end
    local area = member.areaName
    if area == nil then return end
    if not IsSecret(area) and area == "" then return end
    return area, group, info
end

-- How close they are to what they're queued for: the closest of their dungeons
-- (1 green, 2 yellow, 3 red), or nil if it can't tell
local function DungeonCloseness(area, info)
    if IsSecret(area) or type(info.activityIDs) ~= "table" or IsSecret(info.activityIDs) then return nil end
    local player = ns.PlaceOfPlayer(area)
    if not player then return nil end
    local best
    for _, id in ipairs(info.activityIDs) do
        local ok, a = pcall(C_LFGList.GetActivityInfoTable, id)
        if ok and type(a) == "table" then
            local place = ns.PlaceOfActivity(a.fullName) or ns.PlaceOfActivity(a.shortName)
            local c = ns.Closeness(player, place, db.closeYards)
            if c and (not best or c < best) then best = c end
            if best == 1 then break end
        end
    end
    return best
end
ns.DungeonCloseness = DungeonCloseness

ns.ZoneOf = ZoneOf
ns.DungeonCloseness = DungeonCloseness

-- is that zone where you are? (false when the game won't let the addon compare it)
local function WhereYouAre(area)
    if IsSecret(area) then return false end
    for _, f in ipairs({ GetRealZoneText, GetZoneText, GetSubZoneText }) do
        if f then
            local ok, z = pcall(f)
            if ok and z and not IsSecret(z) and z ~= "" and z == area then return true end
        end
    end
    return false
end
ns.WhereYouAre = WhereYouAre

---------------------------------------------------------------------------
-- The label on each listing
---------------------------------------------------------------------------
local function Label(entry)
    local fs = labels[entry]
    if not fs then
        fs = entry:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("TOPRIGHT", entry, "TOPRIGHT", -12, -9)
        fs:SetJustifyH("RIGHT")
        fs:SetWordWrap(false)
        fs:SetWidth(130) -- long zone names end in "..." rather than running into the name
        labels[entry] = fs
    end
    return fs
end

-- fade a listing that's far away (and only undo a fade we made, so the game's own
-- look for delisted entries is left alone)
local function Fade(entry, close)
    local want = false
    if close and not entry.isDelisted then
        if db.fade == "red" then want = close == 3
        elseif db.fade == "notgreen" then want = close > 1 end
    end
    if want then
        faded[entry] = true
        entry:SetAlpha((db.fadeAlpha or 35) / 100)
    elseif faded[entry] then
        faded[entry] = nil
        entry:SetAlpha(1)
    end
end
ns.IsFaded = function(entry) return faded[entry] == true end
ns.Fade = Fade

local function Decorate(entry)
    if not db or type(entry) ~= "table" then return end
    local fs = labels[entry]
    local area, group, info
    if db.enabled and entry.resultID then area, group, info = ZoneOf(entry.resultID) end
    if not area then
        if fs then fs:Hide() end
        Fade(entry, nil)
        return
    end
    fs = Label(entry)
    fs:SetText(area) -- fine even if the game hands it over as a hidden value
    local close = db.colourBy == "dungeon" and DungeonCloseness(area, info)
    Fade(entry, (db.fade ~= "none") and (close or DungeonCloseness(area, info)) or nil)
    if entry.isDelisted then
        fs:SetTextColor(0.5, 0.5, 0.5)
    elseif close then
        local c = COLOURS[close]
        fs:SetTextColor(c[1], c[2], c[3])
    elseif db.colourBy == "you" and WhereYouAre(area) then
        fs:SetTextColor(0.3, 1, 0.3)
    elseif group then
        fs:SetTextColor(0.75, 0.75, 0.75)
    else
        fs:SetTextColor(0.95, 0.95, 0.95)
    end
    fs:Show()
end
ns.Decorate = Decorate
ns.LabelFor = function(entry) return labels[entry] end

-- redraw the listings already on screen (after a settings change)
local function RefreshAll()
    for entry in pairs(labels) do
        if entry.IsShown and entry:IsShown() then Decorate(entry) end
    end
end
ns.RefreshAll = RefreshAll

local function Hook()
    if hooked or type(LFGBrowseSearchEntry_Update) ~= "function" then return end
    hooked = true
    -- every listing is filled in by this one function (when it appears, and whenever its
    -- details change), so the zone is added straight after it
    hooksecurefunc("LFGBrowseSearchEntry_Update", Decorate)
end
ns.Hook = Hook

local function FinderLoaded()
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, FINDER)
        return ok and loaded
    end
    return type(LFGBrowseSearchEntry_Update) == "function"
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("ADDON_LOADED")
ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:SetScript("OnEvent", function(_, event, arg1)
    if arg1 == ADDON_NAME then
        LFGWhereaboutsDB = LFGWhereaboutsDB or {}
        for k, v in pairs(defaults) do
            if LFGWhereaboutsDB[k] == nil then LFGWhereaboutsDB[k] = v end
        end
        db = LFGWhereaboutsDB
        ns.db = db
        if ns.StartVersionCheck then ns.StartVersionCheck(db, "LFG Whereabouts") end
        ns.BuildOptions()
        if FinderLoaded() then Hook() end
        -- the test versions were called "Whereabouts": with both installed, every zone shows twice
        if C_AddOns and C_AddOns.IsAddOnLoaded then
            local okOld, old = pcall(C_AddOns.IsAddOnLoaded, "Whereabouts")
            if okOld and old then
                Print("you still have the old |cffffd100Whereabouts|r folder installed, so zones show twice. "
                    .. "Delete Interface\\AddOns\\Whereabouts (LFG Whereabouts replaces it).")
            end
        end
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD" then
        if ns.World and not ns.World().ready then ns.ForgetWorld() end -- try again with your new map
        -- leaving a battleground: the game stops hiding where players are, so recolour
        if C_Timer and C_Timer.After then C_Timer.After(1, RefreshAll) end
    elseif arg1 == FINDER then
        Hook()
    end
end)

---------------------------------------------------------------------------
-- Settings page (Options > AddOns) and minimap addon button
---------------------------------------------------------------------------
function ns.BuildOptions()
    ns.CreateOptions({
        title = "LFG Whereabouts",
        updateNotice = true,
        changes = {
            { "1.4.0", "Works with LFG Forever: the zones in its players list get the same distance colours (and the fade, if you use it). Turn it off on this page" },
            { "1.3.0", "Fade listings that are far away, so the close ones stand out: just the ones on another continent, or everyone who isn't close. Off unless you turn it on",
                       "Listed under Group Finder in the AddOns list, with the other group finder addons" },
            { "1.2.0", "Now called LFG Whereabouts (the same addon, new name). /where still works, and /lfgw too",
                       "If you had the test version called Whereabouts, delete its folder" },
            { "1.1.2", "Zones recolour as soon as you leave a battleground or arena (the game hides where players are from addons while you're in one, so they show white there)",
                       "/where debug says whether the game is hiding them" },
            { "1.1.1", "Fixed: the distance colours didn't show when you were somewhere that's its own map (like Darkspear Islands), because only that map was searched for zones",
                       "/where debug shows what the map data gave" },
            { "1.1.0", "The zone is coloured by how far they are from the dungeon they're queued for: green close by, yellow further away on the same continent, red on another continent",
                       "Knows Forever's new dungeons, raids and zones" },
            { "1.0.0", "Shows where each player in the group finder is right now, in the top right of their listing",
                       "Green when they're in the same zone as you; for a group, where the leader is" },
        },
        icon = "Interface\\Icons\\INV_Misc_Map_01",
        about = "Where each player in the group finder is right now",
        credit = "Created by Miff, supported by Claude",
        slash = "/where",
        db = db,
        onChange = function() RefreshAll(); if ns.RefreshLFGForever then ns.RefreshLFGForever() end end,
        controls = {
            { type = "header", label = "Group finder" },
            { type = "check", key = "enabled", label = "Show each player's zone on their listing" },
            { type = "check", key = "groups", label = "For a group, show where the leader is" },
            { type = "dropdown", key = "colourBy", label = "Colour the zone by", options = function() return {
                { value = "dungeon", label = "Distance to their dungeon" },
                { value = "you", label = "Green if they're in your zone" },
                { value = "none", label = "No colour" },
              } end },
            { type = "range", key = "closeYards", label = "Green within (yards of the dungeon)", min = 1000, max = 8000, step = 500 },
            { type = "dropdown", key = "fade", label = "Fade listings that are far away", options = function() return {
                { value = "none", label = "Don't fade any" },
                { value = "red", label = "Fade ones on another continent (red)" },
                { value = "notgreen", label = "Fade all but the close ones (yellow and red)" },
              } end },
            { type = "range", key = "fadeAlpha", label = "How faint", min = 10, max = 80, step = 5, suffix = "%" },
            { type = "check", key = "lfgForever", label = "Colour the zones in LFG Forever's list too (if you use LFG Forever)" },
            { type = "info", height = 88, lines = function()
                return "|cff4dff4dGreen|r: close to the dungeon they're queued for (in its zone, or about the next zone over).\n"
                    .. "|cffffd91aYellow|r: further away on the same continent.\n"
                    .. "|cffff4d4dRed|r: on another continent.\n"
                    .. "|cff999999For several dungeons, the closest one counts. White when it can't tell, and "
                    .. "always white in battlegrounds and arenas, where the game hides where players are from addons.|r" end },
        },
    })
end

function LFGWhereabouts_OnAddonCompartmentClick()
    if ns.OpenOptions then ns.OpenOptions() end
end

SLASH_LFGWHEREABOUTS1 = "/where"
SLASH_LFGWHEREABOUTS2 = "/lfgw"
SLASH_LFGWHEREABOUTS3 = "/whereabouts"
SlashCmdList.LFGWHEREABOUTS = function(msg)
    local cmd = (msg or ""):lower():match("^(%S*)")
    if cmd == "" then
        ns.OpenOptions()
        return
    elseif cmd == "on" or cmd == "off" then
        db.enabled = cmd == "on"
        Print(db.enabled and "zones on" or "zones off")
    elseif cmd == "groups" then
        db.groups = not db.groups
        Print(db.groups and "groups show where their leader is" or "groups show nothing")
    elseif cmd == "dungeon" or cmd == "you" or cmd == "none" then
        db.colourBy = cmd
        Print(({ dungeon = "coloured by distance to their dungeon", you = "green if they're in your zone",
                 none = "no colour" })[cmd])
    elseif cmd == "debug" then
        for _, line in ipairs(ns.WorldReport()) do Print(line) end
        local locked = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and select(2, pcall(C_ChatInfo.InChatMessagingLockdown))
        Print("game hiding group finder details from addons (battlegrounds, arenas): " .. (locked == true and "yes" or "no"))
        if C_LFGList and C_LFGList.GetSearchResults then
            local ok, n, results = pcall(C_LFGList.GetSearchResults)
            local id = ok and type(results) == "table" and results[1]
            if id then
                local area = ZoneOf(id)
                Print("first listing's zone readable by the addon: " .. (area == nil and "no zone" or IsSecret(area) and "no (hidden)" or "yes"))
            end
        end
        return
    elseif cmd == "list" then
        -- every listing in the group finder right now: where they are, how far from their dungeon
        local ok, total, results = false, nil, nil
        if C_LFGList and C_LFGList.GetSearchResults then ok, total, results = pcall(C_LFGList.GetSearchResults) end
        if not ok or type(results) ~= "table" or #results == 0 then
            Print("no listings yet: open the group finder and search first")
            return
        end
        local WORDS = { "|cff4dff4dgreen|r", "|cffffd91ayellow|r", "|cffff4d4dred|r" }
        for _, id in ipairs(results) do
            local area, group, info = ZoneOf(id)
            if area and not IsSecret(area) and info then
                local player = ns.PlaceOfPlayer(area)
                local bits = {}
                for _, aid in ipairs(info.activityIDs or {}) do
                    local okA, a = pcall(C_LFGList.GetActivityInfoTable, aid)
                    local name = okA and a and (a.fullName or a.shortName) or "?"
                    local place = ns.PlaceOfActivity(name)
                    local c = ns.Closeness(player, place, db.closeYards)
                    local yards = player and place and ns.Yards(player, place)
                    bits[#bits + 1] = name .. " " .. (yards and (math.floor(yards / 100 + 0.5) * 100 .. " yd ") or "")
                        .. (c and WORDS[c] or "|cff999999can't tell|r")
                end
                local leader = info.leaderName and not IsSecret(info.leaderName) and info.leaderName or "?"
                Print(leader .. " in " .. area .. (player and "" or " (not on the map)") .. ": " .. table.concat(bits, ", "))
            end
        end
        return
    else
        Print("v" .. ns.version .. " commands (or just /where for the settings page):")
        Print("/where on | off - show zones in the group finder (now " .. (db.enabled and "on" or "off") .. ")")
        Print("/where groups - show where a group's leader is (now " .. (db.groups and "on" or "off") .. ")")
        Print("/where list - each listing's zone and how far it is from their dungeon, in yards")
        Print("/where debug - what the map data gave (for bug reports)")
        Print("/where dungeon | you | none - colour by distance to their dungeon, by your zone, or not at all (now " .. db.colourBy .. ")")
    end
    RefreshAll()
    if ns.RefreshOptions then ns.RefreshOptions() end
end
