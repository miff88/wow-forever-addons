-- LFG Whereabouts with LFG Forever (Artefius's group finder addon).
-- LFG Forever has its own window and its own players list, and already shows each solo
-- player's zone after their activity ("Deadmines | Westfall"), in plain grey. This gives
-- that zone the same distance colours as the game's own group finder (green close to
-- their dungeon, yellow further on the same continent, red on another continent), and
-- the fade for far listings if that's turned on.
--
-- Nothing of LFG Forever's is changed or replaced. Its list redraws a row by setting the
-- zone's colour (row.LFGFZone:SetTextColor); a hook runs straight after that and puts
-- our colour on. Delisted rows keep LFG Forever's grey, and a zone the game hides from
-- addons (in combat, in battlegrounds) keeps its colour too.
--
-- Its window (LFGForeverFrame) is built the first time it's opened, so this waits for it.

local _, ns = ...

local hookedZones = setmetatable({}, { __mode = "k" }) -- [zone font string] = its row
local busy = false

local function List()
    local w = _G.LFGForeverFrame
    local content = type(w) == "table" and w.Content
    local panel = type(content) == "table" and content.ListPanel
    local box = type(panel) == "table" and panel.ScrollBox
    if type(box) == "table" and box.ForEachFrame then return box end
end

-- our colour for a row's zone, or nil to leave LFG Forever's
local function ColourFor(row)
    local db = ns.db
    if not (db and db.enabled and db.lfgForever) or db.colourBy == "none" then return nil end
    if row.isDelisted or not row.resultID then return nil end
    local area, _, info = ns.ZoneOf(row.resultID)
    if not area then return nil end
    if db.colourBy == "dungeon" then
        local close = ns.DungeonCloseness(area, info)
        local c = close and ns.COLOURS[close]
        if c then return c[1], c[2], c[3] end
    elseif db.colourBy == "you" and ns.WhereYouAre(area) then
        return 0.3, 1, 0.3
    end
end

local function FadeRow(row)
    local db = ns.db
    if not ns.Fade then return end
    local close
    if db and db.enabled and db.lfgForever and db.fade ~= "none" and row.resultID
        and row.LFGFZone and row.LFGFZone:IsShown() then
        local area, _, info = ns.ZoneOf(row.resultID)
        if area then close = ns.DungeonCloseness(area, info) end
    end
    ns.Fade(row, close)
end

local function Recolour(row)
    local fs = row and row.LFGFZone
    if not fs or busy then return end
    local r, g, b = ColourFor(row)
    if r then
        busy = true
        pcall(fs.SetTextColor, fs, r, g, b)
        busy = false
    end
    FadeRow(row)
end
ns.RecolourLFGForeverRow = Recolour

-- hook a row's zone (once), and colour it now
local function Attach(row)
    if type(row) ~= "table" then return end
    local fs = row.LFGFZone
    if type(fs) ~= "table" then return end
    if not hookedZones[fs] then
        hookedZones[fs] = row
        hooksecurefunc(fs, "SetTextColor", function(self)
            if not busy then Recolour(hookedZones[self]) end
        end)
    end
    Recolour(row)
end

-- every row on screen: hook the new ones and redraw our colours
local function Sweep()
    local box = List()
    if not box then return end
    pcall(box.ForEachFrame, box, function(row) Attach(row) end)
end
ns.RefreshLFGForever = Sweep

-- While LFG Forever's window is open, new rows (a search, scrolling) are picked up within
-- half a second. Once a row is hooked, its redraws are caught straight away.
local watcher = CreateFrame("Frame")
watcher:Hide()
local since = 0
watcher:SetScript("OnUpdate", function(_, elapsed)
    since = since + elapsed
    if since < 0.5 then return end
    since = 0
    Sweep()
end)

local attached = false
local function AttachWindow()
    local w = _G.LFGForeverFrame
    if attached or type(w) ~= "table" or not w.HookScript then return attached end
    attached = true
    w:HookScript("OnShow", function() since = 0.5; watcher:Show() end)
    w:HookScript("OnHide", function() watcher:Hide() end)
    if w:IsShown() then since = 0.5; watcher:Show() end
    return true
end
ns.AttachLFGForever = AttachWindow

local function LFGForeverLoaded()
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        local ok, loaded = pcall(C_AddOns.IsAddOnLoaded, "LFGForever")
        return ok and loaded
    end
end

-- its window is built the first time you open it: look for it once a second until then
local ticker
local function Wait()
    if AttachWindow() or ticker or not (C_Timer and C_Timer.NewTicker) then return end
    ticker = C_Timer.NewTicker(1, function()
        if AttachWindow() and ticker then ticker:Cancel(); ticker = nil end
    end)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("ADDON_LOADED")
ev:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_LOGIN" then
        if LFGForeverLoaded() then Wait() end
    elseif name == "LFGForever" then
        Wait()
    end
end)
