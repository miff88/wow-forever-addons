-- Whereabouts (WoW Forever)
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
    sameZone = true,      -- green when they're in the same zone as you
}

local db
local labels = setmetatable({}, { __mode = "k" }) -- [listing frame] = our zone text
local hooked = false

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Whereabouts:|r " .. msg)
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
    return area, group
end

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

local function Decorate(entry)
    if not db or type(entry) ~= "table" then return end
    local fs = labels[entry]
    local area, group
    if db.enabled and entry.resultID then area, group = ZoneOf(entry.resultID) end
    if not area then
        if fs then fs:Hide() end
        return
    end
    fs = Label(entry)
    fs:SetText(area) -- fine even if the game hands it over as a hidden value
    if entry.isDelisted then
        fs:SetTextColor(0.5, 0.5, 0.5)
    elseif db.sameZone and WhereYouAre(area) then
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
ev:SetScript("OnEvent", function(_, event, arg1)
    if arg1 == ADDON_NAME then
        WhereaboutsDB = WhereaboutsDB or {}
        for k, v in pairs(defaults) do
            if WhereaboutsDB[k] == nil then WhereaboutsDB[k] = v end
        end
        db = WhereaboutsDB
        ns.db = db
        if ns.StartVersionCheck then ns.StartVersionCheck(db, "Whereabouts") end
        ns.BuildOptions()
        if FinderLoaded() then Hook() end
    elseif arg1 == FINDER then
        Hook()
    end
end)

---------------------------------------------------------------------------
-- Settings page (Options > AddOns) and minimap addon button
---------------------------------------------------------------------------
function ns.BuildOptions()
    ns.CreateOptions({
        title = "Whereabouts",
        updateNotice = true,
        changes = {
            { "1.0.0", "Shows where each player in the group finder is right now, in the top right of their listing",
                       "Green when they're in the same zone as you; for a group, where the leader is" },
        },
        icon = "Interface\\Icons\\INV_Misc_Map_01",
        about = "Where each player in the group finder is right now",
        credit = "Created by Miff, supported by Claude",
        slash = "/where",
        db = db,
        onChange = function() RefreshAll() end,
        controls = {
            { type = "header", label = "Group finder" },
            { type = "check", key = "enabled", label = "Show each player's zone on their listing" },
            { type = "check", key = "groups", label = "For a group, show where the leader is" },
            { type = "check", key = "sameZone", label = "Green when they're in the same zone as you" },
            { type = "info", height = 44, lines = function()
                return "|cff999999The line under a name is what they're queued for, not where they are. "
                    .. "The zone shows in the top right of the listing instead.|r" end },
        },
    })
end

function Whereabouts_OnAddonCompartmentClick()
    if ns.OpenOptions then ns.OpenOptions() end
end

SLASH_WHEREABOUTS1 = "/where"
SLASH_WHEREABOUTS2 = "/whereabouts"
SlashCmdList.WHEREABOUTS = function(msg)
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
    elseif cmd == "green" then
        db.sameZone = not db.sameZone
        Print("green for your zone " .. (db.sameZone and "on" or "off"))
    else
        Print("v" .. ns.version .. " commands (or just /where for the settings page):")
        Print("/where on | off - show zones in the group finder (now " .. (db.enabled and "on" or "off") .. ")")
        Print("/where groups - show where a group's leader is (now " .. (db.groups and "on" or "off") .. ")")
        Print("/where green - green when they're in your zone (now " .. (db.sameZone and "on" or "off") .. ")")
    end
    RefreshAll()
    if ns.RefreshOptions then ns.RefreshOptions() end
end
