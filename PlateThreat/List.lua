-- Plate Threat: a small threat list for your target. Everyone in your party (or the top of
-- your raid) on your target's threat list, as bars: name, threat % of what it takes to
-- pull, highest first, the tank marked. In a group and in combat only (or while testing
-- or moving it). Off unless you turn it on.
--
-- Forever can hand addons threat as hidden ("secret") values. The bars and numbers still
-- show them, since the game draws those itself; only the sorting needs readable numbers,
-- so when they're hidden the list keeps your group's order with the tank first.

local _, ns = ...

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local W, ROW, HEAD = 190, 16, 18

local list = CreateFrame("Frame", "PlateThreatList", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
list:SetSize(W, HEAD + ROW)
list:SetFrameStrata("MEDIUM")
list:SetMovable(true)
list:SetClampedToScreen(true)
list:EnableMouse(false)
if list.RegisterForDrag then list:RegisterForDrag("LeftButton") end
list:Hide()
list.bg = list:CreateTexture(nil, "BACKGROUND")
list.bg:SetAllPoints()
list.bg:SetColorTexture(0, 0, 0, 0.55)
list.title = list:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
list.title:SetPoint("TOPLEFT", 6, -4)
list.title:SetPoint("RIGHT", -6, 0)
list.title:SetJustifyH("LEFT")
list.title:SetWordWrap(false)
ns.threatList = list

list:SetScript("OnDragStart", function(self) if self.moving then self:StartMoving() end end)
list:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    ns.db.listPoint = { p, rp, x, y }
end)

local rows = {}
local function Row(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("StatusBar", nil, list)
    r:SetSize(W - 8, ROW - 2)
    r:SetPoint("TOPLEFT", 4, -(HEAD + (i - 1) * ROW))
    r:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    r:SetMinMaxValues(0, 100)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.bg:SetColorTexture(1, 1, 1, 0.08)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetPoint("LEFT", 3, 0)
    r.name:SetPoint("RIGHT", -40, 0)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.pct = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.pct:SetPoint("RIGHT", -3, 0)
    r.tank = r:CreateTexture(nil, "OVERLAY")
    r.tank:SetSize(ROW - 4, ROW - 4)
    r.tank:SetPoint("RIGHT", r.pct, "LEFT", -3, 0)
    r.tank:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
    r.tank:SetTexCoord(0, 19 / 64, 22 / 64, 41 / 64)
    r.tank:Hide()
    rows[i] = r
    return r
end

function ns.PlaceList()
    local db = ns.db
    list:ClearAllPoints()
    local p = db and db.listPoint
    if p then list:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else list:SetPoint("RIGHT", UIParent, "RIGHT", -260, -60) end
end

local function GroupUnits()
    local out = { "player" }
    if IsInRaid and IsInRaid() then
        out = {}
        local n = GetNumGroupMembers and GetNumGroupMembers() or 0
        for i = 1, n do out[#out + 1] = "raid" .. i end
    elseif IsInGroup and IsInGroup() then
        for i = 1, 4 do out[#out + 1] = "party" .. i end
    end
    return out
end

local function ClassColour(unit)
    local ok, _, class = pcall(UnitClass, unit)
    if ok and class and not IsSecret(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class] then
        local c = RAID_CLASS_COLORS[class]
        return c.r, c.g, c.b
    end
    return 0.6, 0.6, 0.6
end

local SAMPLE = {
    { name = "Tanky", pct = 100, tank = true, class = "WARRIOR" },
    { name = "Miff", pct = 87, class = "ROGUE" },
    { name = "Frosty", pct = 64, class = "MAGE" },
    { name = "Healbot", pct = 22, class = "PRIEST" },
}

-- everyone on the target's threat list: { unit, pct, tank, readable }
local function Read()
    local out, allReadable = {}, true
    for _, u in ipairs(GroupUnits()) do
        local okE, there = pcall(UnitExists, u)
        if okE and there and not IsSecret(there) then
            local ok, isTanking, _, pct = pcall(UnitDetailedThreatSituation, u, "target")
            if ok and (IsSecret(pct) or pct ~= nil) then
                local readable = not IsSecret(pct) and type(pct) == "number"
                if not readable then allReadable = false end
                out[#out + 1] = { unit = u, pct = pct, readable = readable,
                                  tank = (not IsSecret(isTanking)) and isTanking and true or false }
            end
        end
    end
    table.sort(out, function(a, b)
        if a.tank ~= b.tank then return a.tank end
        if allReadable then return a.pct > b.pct end
        return false
    end)
    return out
end
ns.ReadThreatList = Read

function ns.RefreshList(inFight, testing)
    local db = ns.db
    if not (db and (db.list or list.moving)) then list:Hide() return end
    local entries
    if testing or list.moving then
        entries = SAMPLE
        list.title:SetText("Threat: Defias Pillager")
    else
        local grouped = IsInGroup and IsInGroup()
        local okA, can = pcall(UnitCanAttack, "player", "target")
        if not (inFight and grouped and UnitExists("target") and okA and can and not IsSecret(can)) then
            list:Hide()
            return
        end
        entries = Read()
        local okN, name = pcall(UnitName, "target")
        if not (okN and pcall(function() list.title:SetText("Threat: " .. name) end))
           and not (okN and pcall(list.title.SetFormattedText, list.title, "Threat: %s", name)) then
            list.title:SetText("Threat")
        end
    end
    local max = db.listRows or 6
    local n = math.min(#entries, max)
    for i = 1, math.max(n, #rows) do
        local r = Row(i)
        local e = entries[i]
        if e and i <= n then
            if e.unit then
                local ok, name = pcall(UnitName, e.unit)
                if not (ok and pcall(r.name.SetText, r.name, name)) then r.name:SetText(e.unit) end
                r:SetStatusBarColor(ClassColour(e.unit))
            else
                r.name:SetText(e.name)
                local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[e.class]
                r:SetStatusBarColor(c and c.r or 0.6, c and c.g or 0.6, c and c.b or 0.6)
            end
            pcall(r.SetValue, r, e.pct)
            if ns.SetThreatText then ns.SetThreatText(r.pct, e.pct) else r.pct:SetText(tostring(e.pct)) end
            r.tank:SetShown(e.tank and true or false)
            r:Show()
        else
            r:Hide()
        end
    end
    list:SetHeight(HEAD + math.max(n, 1) * ROW + 4)
    list:SetShown(n > 0 or list.moving)
end

function ns.SetListMoving(on)
    list.moving = on and true or false
    list:EnableMouse(list.moving)
    ns.RefreshList(false, false)
end
