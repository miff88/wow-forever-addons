-- Plate Threat (WoW Forever)
-- Shows your threat on each enemy nameplate as a percentage of what it takes to pull
-- aggro (100% = you have it). Sits on the left of the health bar, clear of the level box
-- and of the Overpower Plates icon above the bar.
--
-- Forever hands addons threat as "secret" values: they can be shown on screen but the
-- addon can't do maths on them. So the number is passed straight to the text, and the
-- colour comes from whatever the game lets the addon read: the percentage, or failing that
-- the threat status (low / above the tank / tanking). No combat log is used.
--
-- It also puts a retail-style threat box on top of the target frame, and in a group it
-- warns you about aggro: as a tank when you lose a mob or someone is about to take it, and
-- otherwise when you're about to pull or have pulled a mob off the tank.
--
-- Needs enemy nameplates on (V by default) for the nameplate numbers.

local ADDON_NAME, ns = ...

local defaults = {
    updateNotice = true,  -- "a newer version is out" chat notice (VersionCheck.lua)
    size = 11,         -- font size
    side = "left",     -- "left" or "right" of the health bar (right overlaps the level box)
    offsetX = 4,
    portrait = true,   -- threat box on top of the target frame
    portraitX = 0,
    portraitY = 0,
    warn = true,       -- aggro warning in a group
    role = "auto",     -- "auto", "tank" or "dps" (anyone who isn't tanking)
    warnClose = true,  -- also warn before it happens (about to pull / someone close)
    warnSound = true,
    warnPlates = true, -- mark the mob in question on its nameplate
    warnSize = 26,
    warnPoint = { "CENTER", "CENTER", 0, 240 },
    list = false,      -- threat list for your target (List.lua)
    listRows = 6,
}

local db
local labels = {}   -- [nameplate] = holder frame with .text
local testMode = false

local GetNamePlates = C_NamePlate.GetNamePlates
local GetNamePlateForUnit = C_NamePlate.GetNamePlateForUnit

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function PlateAnchor(plate)
    local uf = plate.UnitFrame
    if uf and uf.healthBar then return uf.healthBar end
    if uf and uf.HealthBar then return uf.HealthBar end
    return plate
end

local function PlateUnit(plate)
    return plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
end

-- Colour for a readable percentage: green when safe, yellow getting close, red about to pull.
local function PctColour(pct)
    if pct >= 100 then return 1, 0.15, 0.15 end
    if pct >= 85 then return 1, 0.5, 0.1 end
    if pct >= 65 then return 1, 0.9, 0.2 end
    return 0.4, 1, 0.4
end

local STATUS_COLOURS = {
    [0] = { 0.4, 1, 0.4 },   -- not near aggro
    [1] = { 1, 0.9, 0.2 },   -- higher threat than the tank, not tanking yet
    [2] = { 1, 0.5, 0.1 },   -- tanking, but someone is about to take it
    [3] = { 1, 0.15, 0.15 }, -- securely tanking
}

---------------------------------------------------------------------------
-- Labels
---------------------------------------------------------------------------
local function GetLabel(plate)
    local f = labels[plate]
    if not f then
        f = CreateFrame("Frame", nil, plate)
        f:SetFrameStrata("HIGH")
        f:SetSize(48, 20)
        -- start from a built-in font object so the text always has a font, even if SetFont fails
        f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        f:Hide()
        labels[plate] = f
    end

    if f.fontSize ~= db.size then
        local fontPath = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
        if pcall(f.text.SetFont, f.text, fontPath, db.size, "OUTLINE") then
            f.fontSize = db.size
        end
    end

    f:ClearAllPoints()
    f.text:ClearAllPoints()
    local anchor = PlateAnchor(plate)
    if db.side == "left" then
        f:SetPoint("RIGHT", anchor, "LEFT", -db.offsetX, 0)
        f.text:SetPoint("RIGHT", f, "RIGHT")
        f.text:SetJustifyH("RIGHT")
    else
        f:SetPoint("LEFT", anchor, "RIGHT", db.offsetX, 0)
        f.text:SetPoint("LEFT", f, "LEFT")
        f.text:SetJustifyH("LEFT")
    end
    return f
end

-- Forever can hide all three values UnitDetailedThreatSituation returns, but it still hands
-- out the plain threat status from UnitThreatSituation (the aggro warning runs on it), so the
-- colour falls back to that status instead of staying white.
local function ReadableStatus(status, unit)
    if not IsSecret(status) and type(status) == "number" then return status end
    if not UnitThreatSituation or not unit then return nil end
    local ok, s = pcall(UnitThreatSituation, "player", unit)
    if ok and not IsSecret(s) and type(s) == "number" then return s end
    return nil
end

local function SetThreatText(fs, pct)
    -- SetFormattedText accepts secret values; fall back to plain SetText if it won't.
    if not pcall(fs.SetFormattedText, fs, "%.0f%%", pct) then
        pcall(fs.SetText, fs, pct)
    end
end
ns.SetThreatText = SetThreatText

local function UpdatePlate(plate, unit)
    if not plate then return end
    local f = GetLabel(plate)
    unit = unit or PlateUnit(plate)

    if testMode then
        f.text:SetText("87%")
        f.text:SetTextColor(PctColour(87))
        f:Show()
        return
    end

    if not unit or not UnitAffectingCombat("player") then
        f:Hide()
        return
    end

    local ok, isTanking, status, pct = pcall(UnitDetailedThreatSituation, "player", unit)
    if not ok then
        f:Hide()
        return
    end

    -- nil means you aren't on this mob's threat list (only checkable when not secret)
    if not IsSecret(pct) and pct == nil then
        f:Hide()
        return
    end

    SetThreatText(f.text, pct)

    if not IsSecret(isTanking) and isTanking then
        f.text:SetTextColor(1, 0.15, 0.15)
    elseif not IsSecret(pct) and type(pct) == "number" then
        f.text:SetTextColor(PctColour(pct))
    else
        local s = ReadableStatus(status, unit)
        if s and STATUS_COLOURS[s] then
            f.text:SetTextColor(unpack(STATUS_COLOURS[s]))
        else
            f.text:SetTextColor(1, 1, 1)
        end
    end

    f:Show()
end

local UpdateTargetBoxRef -- set below, once the target box code exists
local function inFightRef() return ns.inFight end

local function RefreshAll()
    if not db then return end
    for _, plate in ipairs(GetNamePlates()) do
        UpdatePlate(plate)
    end
    if UpdateTargetBoxRef then UpdateTargetBoxRef() end
    if ns.CheckAggro then ns.CheckAggro() end
    if ns.RefreshList then ns.RefreshList(inFightRef(), testMode) end
end

---------------------------------------------------------------------------
-- Target frame box (like retail's threat percentage on the target portrait)
---------------------------------------------------------------------------
local box

local function TargetAnchor()
    if not TargetFrame then return nil end
    local content = TargetFrame.TargetFrameContent
    local name = _G.TargetFrameTextureFrameName
        or (content and content.TargetFrameContentMain and content.TargetFrameContentMain.Name)
        or TargetFrame.name
    if name then return name, 0, 2 end
    return TargetFrame, -20, -8
end

local function GetBox()
    if box then return box end
    if not TargetFrame then return nil end

    box = CreateFrame("Frame", "PlateThreatTargetBox", TargetFrame)
    box:SetSize(49, 18)
    box:SetFrameLevel((TargetFrame:GetFrameLevel() or 1) + 10)

    -- same art the game uses for its own numeric threat box
    box.bg = box:CreateTexture(nil, "BACKGROUND")
    box.bg:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    box.bg:SetSize(37, 14)
    box.bg:SetPoint("TOP", 0, -3)

    box.border = box:CreateTexture(nil, "ARTWORK")
    box.border:SetTexture("Interface\\TargetingFrame\\NumericThreatBorder")
    box.border:SetTexCoord(0, 0.765625, 0, 0.5625)
    box.border:SetSize(49, 18)
    box.border:SetPoint("TOP")

    box.text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    box.text:SetPoint("TOP", 0, -4)

    box:Hide()
    return box
end

local function BoxColour(isTanking, status, pct, unit)
    if not IsSecret(status) and type(status) == "number" and GetThreatStatusColor then
        local ok, r, g, b = pcall(GetThreatStatusColor, status)
        if ok and r then return r, g, b end
    end
    if not IsSecret(isTanking) and isTanking then return 1, 0, 0 end
    if not IsSecret(pct) and type(pct) == "number" then return PctColour(pct) end
    local s = ReadableStatus(status, unit)
    if s and GetThreatStatusColor then
        local ok, r, g, b = pcall(GetThreatStatusColor, s)
        if ok and r then return r, g, b end
    end
    if s and STATUS_COLOURS[s] then return unpack(STATUS_COLOURS[s]) end
    return 0.69, 0.69, 0.69
end

local function UpdateTargetBox()
    local b = GetBox()
    if not b then return end

    if not db.portrait then b:Hide() return end

    local anchor, ax, ay = TargetAnchor()
    b:ClearAllPoints()
    b:SetPoint("BOTTOM", anchor, "TOP", ax + db.portraitX, ay + db.portraitY)

    if testMode then
        b.text:SetText("87%")
        b.bg:SetVertexColor(PctColour(87))
        b:Show()
        return
    end

    if not UnitExists("target") or not UnitCanAttack("player", "target") or not UnitAffectingCombat("player") then
        b:Hide()
        return
    end

    local ok, isTanking, status, pct = pcall(UnitDetailedThreatSituation, "player", "target")
    if not ok or (not IsSecret(pct) and pct == nil) then
        b:Hide()
        return
    end

    SetThreatText(b.text, pct)
    b.bg:SetVertexColor(BoxColour(isTanking, status, pct, "target"))
    b:Show()
end

local function HideAll()
    for _, f in pairs(labels) do f:Hide() end
    if box then box:Hide() end
    if ns.RefreshList then ns.RefreshList(false, false) end
end

UpdateTargetBoxRef = UpdateTargetBox
ns.UpdatePlate, ns.UpdateTargetBox = UpdatePlate, UpdateTargetBox
ns.Label = function(plate) return labels[plate] end
ns.TargetBox = function() return box end

---------------------------------------------------------------------------
-- Aggro warning (in a group)
---------------------------------------------------------------------------
-- The game tells you each mob's threat "status" against you even when the numbers are
-- hidden: 0 = low, 1 = above the tank but not pulled yet, 2 = tanking but someone is
-- about to take it, 3 = securely tanking.
local TANK_FORMS = { [5] = true, [8] = true, [18] = true } -- Bear, Dire Bear, Defensive Stance
-- the same stances by spell, for the stance bar (what Blizzard's own bar reads in combat)
local TANK_STANCES = { [71] = true, [5487] = true, [9634] = true }
local TANK_STANCE_NAMES = { ["Defensive Stance"] = true, ["Bear Form"] = true, ["Dire Bear Form"] = true }
local RIGHTEOUS_FURY = 25780
local furyUp = false        -- Righteous Fury, read out of combat (Forever hides buffs in combat)
local warnState = {}        -- [unit] = { status, had = true once you tanked it }
local warnLevel, lastSoundAt = 0, -10
local warnUnlocked = false

local warnFrame = CreateFrame("Frame", "PlateThreatWarning", UIParent)
warnFrame:SetSize(360, 40)
warnFrame:SetFrameStrata("HIGH")
warnFrame:SetClampedToScreen(true)
warnFrame:SetMovable(true)
if warnFrame.RegisterForDrag then warnFrame:RegisterForDrag("LeftButton") end
warnFrame:SetScript("OnDragStart", function(self) if warnUnlocked then self:StartMoving() end end)
warnFrame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db.warnPoint = { p, rp, x, y }
end)
warnFrame:Hide()
warnFrame.text = warnFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
warnFrame.text:SetPoint("CENTER")
warnFrame.bg = warnFrame:CreateTexture(nil, "BACKGROUND")
warnFrame.bg:SetAllPoints()
warnFrame.bg:SetColorTexture(1, 0.82, 0, 0.25)
warnFrame.bg:Hide()
warnFrame.flash = warnFrame:CreateAnimationGroup()
warnFrame.flash:SetLooping("BOUNCE")
do
    local a = warnFrame.flash:CreateAnimation("Alpha")
    a:SetFromAlpha(1)
    a:SetToAlpha(0.3)
    a:SetDuration(0.35)
end

local function LayoutWarning()
    warnFrame:ClearAllPoints()
    local p = db.warnPoint
    warnFrame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    pcall(warnFrame.text.SetFont, warnFrame.text, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", db.warnSize, "OUTLINE")
end

-- in Defensive Stance, Bear Form or Dire Bear Form right now
local function InTankStance()
    if GetShapeshiftFormID then
        local ok, id = pcall(GetShapeshiftFormID)
        if ok and not IsSecret(id) and id and TANK_FORMS[id] then return true end
    end
    if GetNumShapeshiftForms and GetShapeshiftFormInfo then
        local okN, n = pcall(GetNumShapeshiftForms)
        if okN and not IsSecret(n) and type(n) == "number" then
            for i = 1, n do
                local ok, _, active, _, spellID = pcall(GetShapeshiftFormInfo, i)
                if ok and not IsSecret(active) and active then
                    if not IsSecret(spellID) and spellID then
                        if TANK_STANCES[spellID] then return true end
                        local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
                        if name and not IsSecret(name) and TANK_STANCE_NAMES[name] then return true end
                    end
                end
            end
        end
    end
    return false
end

-- Righteous Fury: buffs are hidden in combat, so this is read before the pull and kept
local function ReadFury()
    if UnitAffectingCombat("player") then return end
    local up = false
    if C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID then
        local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, RIGHTEOUS_FURY)
        if ok and aura and not IsSecret(aura) then up = true end
    end
    if not up and C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", "Righteous Fury", "HELPFUL")
        if ok and aura and not IsSecret(aura) then up = true end
    end
    furyUp = up
end
ns.ReadFury = ReadFury

-- your spec's role, where Forever has one
local function SpecIsTank()
    if not (GetSpecialization and GetSpecializationInfo) then return false end
    local ok, idx = pcall(GetSpecialization)
    if not ok or IsSecret(idx) or not idx then return false end
    local ok2, _, _, _, _, role = pcall(GetSpecializationInfo, idx)
    return ok2 and not IsSecret(role) and role == "TANK"
end

-- A tank stance, Righteous Fury or a tank spec or role all count. The stance comes first, so
-- queueing as damage doesn't stop a warrior in Defensive Stance being treated as the tank.
local function IsTank()
    if db.role == "tank" then return true end
    if db.role == "dps" then return false end
    if InTankStance() then return true end
    if furyUp then return true end
    if SpecIsTank() then return true end
    if UnitGroupRolesAssigned then
        local ok, role = pcall(UnitGroupRolesAssigned, "player")
        if ok and not IsSecret(role) and role == "TANK" then return true end
    end
    return false
end
ns.IsTank = IsTank

local function Status(unit)
    if not UnitThreatSituation then return nil end
    local ok, s = pcall(UnitThreatSituation, "player", unit)
    if not ok or IsSecret(s) then return nil end
    return s
end

local function ShowWarning(level, msg)
    if level == 0 then
        warnFrame.flash:Stop()
        warnFrame:SetShown(warnUnlocked)
        if warnUnlocked then warnFrame.text:SetText("Aggro warning (drag me)") end
        warnLevel = 0
        return
    end
    warnFrame.text:SetText(msg)
    if level >= 2 then
        warnFrame.text:SetTextColor(1, 0.15, 0.15)
    else
        warnFrame.text:SetTextColor(1, 0.6, 0.1)
    end
    warnFrame:Show()
    if level >= 2 and not warnFrame.flash:IsPlaying() then warnFrame.flash:Play() end
    if level < 2 then warnFrame.flash:Stop(); warnFrame:SetAlpha(1) end
    if level > warnLevel and db.warnSound and GetTime() - lastSoundAt > 2
        and PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
        lastSoundAt = GetTime()
        PlaySound(SOUNDKIT.RAID_WARNING, "SFX")
    end
    warnLevel = level
end

-- The mob in question, marked on its nameplate: a pulsing border round the health bar and a
-- warning sign beside it (orange = about to go, red = gone).
local markers = {} -- [nameplate] = marker frame

local function GetMarker(plate)
    local m = markers[plate]
    if not m then
        m = CreateFrame("Frame", nil, plate)
        m:SetFrameStrata("HIGH")
        m.edges = {}
        for i = 1, 4 do
            local t = m:CreateTexture(nil, "OVERLAY")
            t:SetColorTexture(1, 1, 1, 1)
            m.edges[i] = t
        end
        m.icon = m:CreateTexture(nil, "OVERLAY")
        m.icon:SetTexture("Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew")
        m.icon:SetSize(22, 22)
        m.pulse = m:CreateAnimationGroup()
        m.pulse:SetLooping("BOUNCE")
        local a = m.pulse:CreateAnimation("Alpha")
        a:SetFromAlpha(1)
        a:SetToAlpha(0.35)
        a:SetDuration(0.3)
        m:Hide()
        markers[plate] = m
    end
    local bar = PlateAnchor(plate)
    local e, pad, th = m.edges, 3, 3
    m:ClearAllPoints()
    m:SetPoint("TOPLEFT", bar, "TOPLEFT", -pad, pad)
    m:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", pad, -pad)
    e[1]:ClearAllPoints(); e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(th)
    e[2]:ClearAllPoints(); e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(th)
    e[3]:ClearAllPoints(); e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(th)
    e[4]:ClearAllPoints(); e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(th)
    -- the sign goes just past the threat number (attached to the text itself, so a wide
    -- "100%" pushes it out instead of running into it), on the same side as the number
    m.icon:ClearAllPoints()
    local label = labels[plate]
    if label and label:IsShown() then
        if db.side == "left" then
            m.icon:SetPoint("RIGHT", label.text, "LEFT", -3, 0)
        else
            m.icon:SetPoint("LEFT", label.text, "RIGHT", 3, 0)
        end
    elseif db.side == "left" then
        m.icon:SetPoint("RIGHT", bar, "LEFT", -db.offsetX, 0)
    else
        m.icon:SetPoint("LEFT", bar, "RIGHT", db.offsetX, 0)
    end
    return m
end

-- flagged: [unit] = 1 (about to go) or 2 (gone); nil clears every marker
local want, anyMarked = {}, false -- reused every call
local function MarkPlates(flagged)
    if not flagged and not anyMarked then return end
    wipe(want)
    if flagged and db.warnPlates then
        for _, plate in ipairs(GetNamePlates()) do
            local u = PlateUnit(plate)
            local level = u and flagged[u]
            if level then want[plate] = level end
        end
    end
    for plate, level in pairs(want) do
        local m = GetMarker(plate)
        local r, g, b = 1, 0.6, 0.1
        if level >= 2 then r, g, b = 1, 0.1, 0.1 end
        for _, t in ipairs(m.edges) do t:SetVertexColor(r, g, b) end
        m.icon:SetVertexColor(1, level >= 2 and 0.35 or 0.85, level >= 2 and 0.35 or 0.4)
        m:Show()
        if not m.pulse:IsPlaying() then m.pulse:Play() end
    end
    for plate, m in pairs(markers) do
        if not want[plate] and m:IsShown() then
            m.pulse:Stop()
            m:Hide()
        end
    end
    anyMarked = next(want) ~= nil
end
ns.MarkPlates = MarkPlates
ns.Marker = function(plate) return markers[plate] end

-- the mob's name, when the game lets the addon read it
local function MobName(unit)
    local ok, name = pcall(UnitName, unit)
    if ok and name and not IsSecret(name) and name ~= "" then return name end
end

local aggroUnits, aggroFlagged = {}, {} -- reused every check
local function CheckAggro()
    if warnUnlocked then
        warnFrame.bg:Show()
        ShowWarning(1, "About to pull aggro (drag me)")
        return
    end
    warnFrame.bg:Hide()
    if testMode then
        local all = {}
        for _, plate in ipairs(GetNamePlates()) do
            local u = PlateUnit(plate)
            if u then all[u] = 2 end
        end
        MarkPlates(all)
        ShowWarning(2, "Lost aggro on 2!")
        return
    end
    if not db.warn or not UnitAffectingCombat("player") or not (IsInGroup and IsInGroup()) then
        MarkPlates(nil)
        ShowWarning(0)
        return
    end

    local units = wipe(aggroUnits)
    for _, plate in ipairs(GetNamePlates()) do
        local u = PlateUnit(plate)
        if u then units[#units + 1] = u end
    end
    if UnitExists("target") and not GetNamePlateForUnit("target") then units[#units + 1] = "target" end

    local tank = IsTank()
    local pulled, close = 0, 0
    local flagged, pulledUnit, closeUnit = wipe(aggroFlagged), nil, nil
    for _, u in ipairs(units) do
        local okA, attackable = pcall(UnitCanAttack, "player", u)
        local s = (okA and not IsSecret(attackable) and attackable) and Status(u) or nil
        local st = warnState[u] or {}
        warnState[u] = st
        if s then
            if s >= 2 then st.had = true end
            local level
            if tank then
                if st.had and s <= 1 then level = 2
                elseif s == 2 then level = 1 end
            else
                if s >= 2 then level = 2
                elseif s == 1 then level = 1 end
            end
            if level == 2 then
                pulled = pulled + 1; pulledUnit = pulledUnit or u; flagged[u] = 2
            elseif level == 1 then
                close = close + 1; closeUnit = closeUnit or u
                if db.warnClose then flagged[u] = 1 end
            end
        end
        st.status = s
    end

    -- one mob: name it ("Lost aggro: Defias Thug!"); several: say how many
    local function On(what, n, unit, bang)
        local name = n == 1 and unit and MobName(unit)
        local where = ""
        if n > 1 then where = " on " .. n
        elseif name then where = ": " .. name
        elseif unit == "target" then where = " on your target" end
        return what .. where .. (bang and "!" or "")
    end
    MarkPlates(flagged)
    if pulled > 0 then
        ShowWarning(2, On(tank and "Lost aggro" or "You have aggro", pulled, pulledUnit, true))
    elseif close > 0 and db.warnClose then
        ShowWarning(1, On(tank and "Losing aggro" or "About to pull aggro", close, closeUnit))
    else
        ShowWarning(0)
    end
end
ns.CheckAggro = CheckAggro

local function ClearAggro()
    wipe(warnState)
    MarkPlates(nil)
    ShowWarning(0)
end


---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
local dirty, inFight = false, false

local function SafeRegister(event)
    return pcall(ev.RegisterEvent, ev, event)
end

SafeRegister("ADDON_LOADED")
SafeRegister("PLAYER_LOGIN")

ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        PlateThreatDB = PlateThreatDB or {}
        for k, v in pairs(defaults) do
            if PlateThreatDB[k] == nil then
                PlateThreatDB[k] = type(v) == "table" and { unpack(v) } or v
            end
        end
        db = PlateThreatDB
        ns.db = db
        if ns.PlaceList then ns.PlaceList() end
        if ns.StartVersionCheck then ns.StartVersionCheck(db, "Plate Threat") end
        -- 1.1: move existing installs to the left so the number stops covering the level box
        if (db.v or 0) < 2 then
            db.side = "left"
            db.v = 2
        end
        ns.BuildOptions()
        LayoutWarning()

    elseif event == "PLAYER_LOGIN" then
        -- updated while the game was running, then /reload: List.lua (new in 1.7.0) isn't loaded yet
        if not ns.RefreshList then
            DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Plate Threat:|r restart the game (not just /reload) to finish updating. This version has a new file, which the game only loads when it starts. Until then the threat list is off.")
        end
        SafeRegister("NAME_PLATE_UNIT_ADDED")
        SafeRegister("NAME_PLATE_UNIT_REMOVED")
        SafeRegister("PLAYER_REGEN_ENABLED")
        SafeRegister("PLAYER_REGEN_DISABLED")
        SafeRegister("UNIT_THREAT_LIST_UPDATE")
        SafeRegister("UNIT_THREAT_SITUATION_UPDATE")
        SafeRegister("PLAYER_TARGET_CHANGED")
        if not (ev.RegisterUnitEvent and pcall(ev.RegisterUnitEvent, ev, "UNIT_AURA", "player")) then
            SafeRegister("UNIT_AURA")
        end
        SafeRegister("UPDATE_SHAPESHIFT_FORM")
        ReadFury()
        inFight = UnitAffectingCombat("player") and true or false
        -- Threat events fire for every mob and player in a fight. They only flag a change: the
        -- redraw runs at most 10 times a second, and 4 times a second regardless in combat.
        -- Out of combat nothing runs (unless test mode or the warning is being moved).
        local since = 0
        ev:SetScript("OnUpdate", function(_, elapsed)
            since = since + elapsed
            ns.inFight = inFight
            if not (inFight or testMode or warnUnlocked) then return end
            if since >= 0.25 or (dirty and since >= 0.1) then
                since, dirty = 0, false
                RefreshAll()
            end
        end)

    elseif event == "NAME_PLATE_UNIT_ADDED" then
        UpdatePlate(GetNamePlateForUnit(arg1), arg1)

    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local plate = GetNamePlateForUnit(arg1)
        if plate and labels[plate] then labels[plate]:Hide() end
        if plate and markers[plate] then markers[plate].pulse:Stop(); markers[plate]:Hide() end
        warnState[arg1] = nil

    elseif event == "UNIT_AURA" then
        if arg1 == "player" then ReadFury() end

    elseif event == "PLAYER_REGEN_DISABLED" then
        inFight = true
        ns.inFight = true
        RefreshAll()

    elseif event == "PLAYER_REGEN_ENABLED" then
        inFight = false
        ns.inFight = false
        ReadFury()
        ClearAggro()
        if testMode then RefreshAll() else HideAll() end

    elseif event == "PLAYER_TARGET_CHANGED" then
        warnState.target = nil
        RefreshAll()

    else
        dirty = true
    end
end)

---------------------------------------------------------------------------
-- Slash command: /pth
---------------------------------------------------------------------------
local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Plate Threat:|r " .. msg)
end

---------------------------------------------------------------------------
-- Settings page (Options > AddOns) and minimap addon button
---------------------------------------------------------------------------
local ICON = "Interface\\Icons\\Ability_Warrior_Challange"

function ns.BuildOptions()
    ns.CreateOptions({
        title = "Plate Threat",
        updateNotice = true,
        changes = {
            { "1.7.4", "The threat number on nameplates and the target frame now gets a colour even when the game hides the exact value: green while you're safe, yellow once you're above the tank, instead of staying white" },
            { "1.7.3", "Updating from before 1.7.0 while the game is running no longer breaks the threat list buttons: it asks you to restart the game to finish" },
            { "1.7.2", "Settings page tidied: the Test button has its own section at the bottom, with a note on what it shows" },
            { "1.7.1", "Move the list shows it to drag even while the list is turned off" },
            { "1.7.0", "Optional threat list for your target: everyone in your group on its threat list as bars, highest first, the tank marked. Turn it on under Threat list; it shows in combat in a group" },
            { "1.6.1", "The warning sign on a nameplate sits just past the threat number instead of on top of it",
                       "Much lighter on CPU in groups: threat changes are gathered up and redrawn at most 10 times a second, and nothing runs out of combat" },
            { "1.6.0", "The mob you're losing (or pulling) is marked on its nameplate: a pulsing border round its health bar and a warning sign, orange while it's slipping, red once it's gone",
                       "With one mob, the warning names it: \"Lost aggro: Defias Thug!\"" },
            { "1.5.1", "Tanks are spotted properly: Defensive Stance, Bear Form, Dire Bear Form or Righteous Fury now count as tanking even if your group role says damage, so the \"You have aggro\" warning stops flashing while you tank" },
            { "1.5.0", "Aggro warning in a group: about to pull or pulled as DPS, losing or lost aggro as a tank" },
            { "1.4.1", "This What's new list" },
            { "1.4.0", "Tells you when a newer version is out" },
        },
        icon = ICON,
        about = "Your threat % on enemy nameplates and the target frame",
        credit = "Created by Miff, supported by Claude",
        slash = "/pth",
        db = db,
        onChange = function()
            for _, f in pairs(labels) do f.fontSize = nil end
            LayoutWarning()
            RefreshAll()
        end,
        controls = {
            { type = "header", label = "Threat on nameplates" },
            { type = "choice", key = "side", label = "Side of the health bar", values = { "left", "right" } },
            { type = "range", key = "size", label = "Font size", min = 8, max = 20, step = 1 },
            { type = "range", key = "offsetX", label = "Gap from the health bar", min = 0, max = 20, step = 1 },
            { type = "header", label = "Target frame" },
            { type = "check", key = "portrait", label = "Show a threat box on the target frame" },
            { type = "range", key = "portraitX", label = "Move left / right", min = -150, max = 150, step = 2 },
            { type = "range", key = "portraitY", label = "Move up / down", min = -100, max = 100, step = 2 },
            { type = "header", label = "Aggro warning" },
            { type = "check", key = "warn", label = "Warn me about aggro in a party or raid" },
            { type = "dropdown", key = "role", label = "I'm playing as",
              options = function() return {
                  { value = "auto", label = "Work it out" },
                  { value = "tank", label = "The tank" },
                  { value = "dps", label = "Not the tank" },
              } end },
            { type = "info", height = 30, lines = function()
                return "|cff999999Work it out: tank in Defensive Stance, Bear Form or with Righteous Fury on, or with a tank role. Now: "
                    .. (IsTank() and "tank" or "not the tank") .. ".|r" end },
            { type = "check", key = "warnClose", label = "Warn before it happens (about to pull, or someone close to taking it)" },
            { type = "check", key = "warnSound", label = "Play a sound" },
            { type = "check", key = "warnPlates", label = "Mark the mob on its nameplate (pulsing border and a warning sign)" },
            { type = "range", key = "warnSize", label = "Warning text size", min = 14, max = 48, step = 2 },
            { type = "button", dynamicLabel = function() return warnUnlocked and "Lock the warning" or "Move the warning" end,
              label = "Move the warning", func = function() warnUnlocked = not warnUnlocked; CheckAggro() end },
            { type = "button", label = "Reset warning position", func = function()
                db.warnPoint = { unpack(defaults.warnPoint) }; LayoutWarning() end },
            { type = "header", label = "Threat list" },
            { type = "check", key = "list", label = "Show a threat list for my target in a party or raid" },
            { type = "range", key = "listRows", label = "Most people listed", min = 3, max = 10, step = 1 },
            { type = "button", dynamicLabel = function() return ns.threatList and ns.threatList.moving and "Lock the list" or "Move the list" end,
              label = "Move the list", func = function() if ns.SetListMoving then ns.SetListMoving(not ns.threatList.moving) end end },
            { type = "button", label = "Reset list position", func = function() db.listPoint = nil; if ns.PlaceList then ns.PlaceList() end end },
            { type = "header", label = "Test" },
            { type = "info", height = 30, lines = function()
                return "|cff999999Shows sample threat on every nameplate and the target frame, the aggro warning with its marked nameplates, and the threat list (if it's on).|r" end },
            { type = "button", dynamicLabel = function() return testMode and "Stop test" or "Test" end,
              label = "Test",
              func = function()
                  testMode = not testMode
                  if not testMode then HideAll() end
                  CheckAggro()
              end },
        },
    })
end

function PlateThreat_OnAddonCompartmentClick()
    if ns.OpenOptions then ns.OpenOptions() end
end

SLASH_PLATETHREAT1 = "/pth"
SlashCmdList.PLATETHREAT = function(msg)
    local cmd, val = (msg or ""):lower():match("^(%S*)%s*(.-)$")
    local n = tonumber(val)

    if cmd == "" then
        ns.OpenOptions()
        return
    elseif cmd == "test" then
        testMode = not testMode
        if testMode then RefreshAll() else HideAll() end
        Print("test mode " .. (testMode and "on" or "off"))
    elseif cmd == "size" and n then
        db.size = n; RefreshAll(); Print("font size " .. n)
    elseif cmd == "portrait" then
        db.portrait = not db.portrait
        RefreshAll()
        Print("target frame box " .. (db.portrait and "on" or "off"))
    elseif cmd == "left" or cmd == "right" then
        db.side = cmd; RefreshAll(); Print("shown on the " .. cmd .. " of the health bar")
    elseif cmd == "gap" and n then
        db.offsetX = n; RefreshAll(); Print("gap from the health bar " .. n)
    elseif cmd == "warn" then
        db.warn = not db.warn; RefreshAll(); Print("aggro warning " .. (db.warn and "on" or "off"))
    elseif cmd == "tank" or cmd == "dps" or cmd == "auto" then
        db.role = cmd; RefreshAll()
        Print(cmd == "auto" and ("working out your role (now " .. (IsTank() and "tank" or "not the tank") .. ")")
            or ("aggro warning treats you as " .. (cmd == "tank" and "the tank" or "not the tank")))
    elseif cmd == "list" then
        db.list = not db.list; if ns.RefreshList then ns.RefreshList(inFight, testMode) end
        Print("threat list " .. (db.list and "on (shows in combat in a group; /pth test to preview)" or "off"))
    elseif cmd == "move" then
        warnUnlocked = not warnUnlocked; CheckAggro()
        Print(warnUnlocked and "drag the warning where you want it, then /pth move again" or "warning locked")
    else
        Print("v" .. ns.version .. " commands (or just /pth for the settings page):")
        Print("/pth test - show a sample on every nameplate")
        Print("/pth left, /pth right - which side of the health bar (now " .. db.side .. ")")
        Print("/pth size <n> - font size (now " .. db.size .. ")")
        Print("/pth gap <n> - gap from the health bar (now " .. db.offsetX .. ")")
        Print("/pth portrait - threat box on the target frame (now " .. (db.portrait and "on" or "off") .. ")")
        Print("/pth warn - aggro warning in a group (now " .. (db.warn and "on" or "off") .. ")")
        Print("/pth list - threat list for your target (now " .. (db.list and "on" or "off") .. ")")
        Print("/pth tank, /pth dps, /pth auto - who the warning treats you as (now " .. db.role .. ")")
        Print("/pth move - move the warning")
    end
    if ns.RefreshOptions then ns.RefreshOptions() end
end
