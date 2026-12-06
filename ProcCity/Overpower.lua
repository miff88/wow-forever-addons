-- Proc City: Overpower (warriors). From Overpower Plates / Proc Plates, now part of Proc City.
--
-- When a mob dodges YOU, Overpower shows in the icon row for its 5 second window, and
-- (optionally) an Overpower icon sits above that mob's nameplate, including mobs that
-- dodge a Whirlwind or Cleave while they aren't your target.
--
-- How it knows a dodge was against you:
--   Forever tracks Overpower as combo points on the warrior, one per dodge against you,
--   spent when you Overpower. Forever also reports dodges on every enemy nameplate, but
--   those include dodges against other players. So a nameplate dodge only counts when a
--   new combo point appears at the same moment. A charge with no dodge to match it goes on
--   your target's nameplate (a white swing that's dodged is always against your target),
--   or just in the icon row if there's no plate (Bloodthrill, nameplates off).
-- Backups, because a dodge doesn't always move the charge count (a dodge while you already
-- hold a charge can just restart its timer):
--   - while you still hold a charge, Overpower stays up, even past its 5 seconds
--   - a fresh dodge from a mob already marked restarts its timer
--   - Overpower becoming castable, or lit on your bars by the game, starts it too
-- No combat log is used (Forever forbids it). The nameplate icon needs enemy nameplates on.

local _, ns = ...

local MATCH_WINDOW = 0.5  -- seconds between a nameplate dodge and a new combo point to call it a match
local GRACE = 0.5         -- how long "can't cast it" has to last before it counts (stance swaps, lag)

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local COMBO_TYPE = (Enum and Enum.PowerType and Enum.PowerType.ComboPoints) or 4

-- Your Overpower charges (combo points), or nil if the game won't say.
local function ReadPoints()
    local ok, v = pcall(UnitPower, "player", COMBO_TYPE)
    if ok and type(v) == "number" and not IsSecret(v) then return v end
    if GetComboPoints then
        ok, v = pcall(GetComboPoints, "player", "target")
        if ok and type(v) == "number" and not IsSecret(v) then return v end
    end
    return nil
end
ns.ReadOverpowerCharges = ReadPoints

local function IsNameplateUnit(unit)
    return type(unit) == "string" and unit:find("^nameplate%d+$") ~= nil
end

local function Entry()
    for _, p in ipairs(ns.PROCS) do if p.key == "overpower" then return p end end
end

local procs = {}          -- [nameplate unit token, or "charge:n" for one with no plate] = time the window closes
local loose = 0           -- counter for charges that never matched a nameplate
local recentDodges = {}   -- [nameplate unit token] = time it reported a dodge (against anyone)
local unmatchedGains = {} -- times of new combo points still waiting for their nameplate dodge
local icons = {}          -- [nameplate frame] = icon frame
local lastPoints = 0
local enabled = false     -- warriors only
local usableWas           -- last answer from the game on whether Overpower can be cast
local unusableSince       -- when it last stopped being castable
local stanceAt = 0        -- when you last changed stance (castable flips then, with no dodge)
local signalAt            -- when the game last said Overpower lit up, waiting to be checked
local lastDodge = {}      -- [unit] = time of its last dodge, so one dodge seen twice counts once
local seen = { gains = 0, matched = 0, target = 0, loose = 0, plates = 0, targetDodges = 0,
               secret = 0, refreshed = 0, held = 0, usable = 0 }

local GetNamePlates = C_NamePlate.GetNamePlates
local GetNamePlateForUnit = C_NamePlate.GetNamePlateForUnit

local function Wanted()
    local p = Entry()
    return enabled and p and ns.Wanted and ns.Wanted(p)
end

local function PlateUnitOf(plate)
    return plate and (plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit))
end

-- your target's nameplate token, if it's an enemy with a plate showing
local function TargetPlate()
    if not (UnitExists and UnitExists("target")) then return nil end
    if UnitCanAttack then
        local ok, hostile = pcall(UnitCanAttack, "player", "target")
        if ok and not IsSecret(hostile) and not hostile then return nil end
    end
    local unit = PlateUnitOf(GetNamePlateForUnit("target"))
    if IsNameplateUnit(unit) then return unit end
end

-- true / false when the game says whether Overpower can be cast, nil when it won't say
-- (short on rage is "won't say": it doesn't tell us whether a dodge happened)
local knownID -- your highest Overpower rank, worked out again when your spells change
local function ReadUsable()
    local fn = C_Spell and C_Spell.IsSpellUsable or IsUsableSpell
    local p = Entry()
    if not (fn and p) then return nil end
    if not knownID then
        knownID = p.ids[1]
        if IsPlayerSpell then
            for _, x in ipairs(p.ids) do
                local ok, known = pcall(IsPlayerSpell, x)
                if ok and not IsSecret(known) and known then knownID = x end
            end
        end
    end
    local id = knownID
    local ok, usable, noRage = pcall(fn, id)
    if not ok or usable == nil or IsSecret(usable) then return nil end
    if IsSecret(noRage) or noRage then return nil end
    return usable and true or false
end

local function Live(now)
    for _, expires in pairs(procs) do
        if expires > now then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- Nameplate icons
---------------------------------------------------------------------------
local function PlateAnchor(plate)
    local uf = plate.UnitFrame
    if uf and uf.healthBar then return uf.healthBar end
    if uf and uf.HealthBar then return uf.HealthBar end
    return plate
end

local function PlateUnit(plate)
    return plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
end

local function GetIcon(plate)
    local db = ns.db
    local f = icons[plate]
    if not f then
        f = CreateFrame("Frame", nil, plate)
        f:SetFrameStrata("HIGH")

        -- soft gold glow behind the icon, pulsing while Overpower is up
        f.glow = f:CreateTexture(nil, "BACKGROUND", nil, -1)
        f.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        f.glow:SetBlendMode("ADD")
        f.glow:SetVertexColor(1, 0.82, 0.1)
        f.glow:SetPoint("CENTER")
        f.glow:Hide()

        f.pulse = f:CreateAnimationGroup()
        f.pulse:SetLooping("BOUNCE")
        local fade = f.pulse:CreateAnimation("Alpha")
        fade:SetTarget(f.glow)
        fade:SetFromAlpha(1)
        fade:SetToAlpha(0.2)
        fade:SetDuration(0.35)

        f.border = f:CreateTexture(nil, "BACKGROUND")
        f.border:SetPoint("TOPLEFT", -2, 2)
        f.border:SetPoint("BOTTOMRIGHT", 2, -2)
        f.border:SetColorTexture(1, 0.82, 0, 1)

        f.tex = f:CreateTexture(nil, "ARTWORK")
        f.tex:SetAllPoints()
        f.tex:SetTexture((Entry() or {}).icon or "Interface\\Icons\\Ability_MeleeDamage")
        f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        f.cd = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
        f.cd:SetAllPoints()
        if f.cd.SetDrawEdge then f.cd:SetDrawEdge(false) end

        f.pop = f:CreateAnimationGroup()
        local grow = f.pop:CreateAnimation("Scale")
        if grow.SetScaleFrom then
            grow:SetScaleFrom(1.7, 1.7)
            grow:SetScaleTo(1, 1)
        else
            grow:SetScale(0.6, 0.6)
        end
        grow:SetDuration(0.18)
        grow:SetSmoothing("OUT")

        f:Hide()
        icons[plate] = f
    end

    f:SetSize(db.oppSize, db.oppSize)
    f.glow:SetSize(db.oppSize * 1.9, db.oppSize * 1.9)
    f:ClearAllPoints()
    f:SetPoint("BOTTOM", PlateAnchor(plate), "TOP", 0, db.oppOffset)
    return f
end

local function SetPulse(f, on)
    if on and ns.db.oppPulse then
        f.glow:Show()
        if not f.pulse:IsPlaying() then f.pulse:Play() end
    else
        f.pulse:Stop()
        f.glow:Hide()
    end
end

local function UpdatePlate(plate, unit)
    if not plate then return end
    local db = ns.db
    local f = GetIcon(plate)
    unit = unit or PlateUnit(plate)
    local test = ns.IsTest and ns.IsTest()

    if enabled and db.oppPlates and test then
        f.cd:SetCooldown(GetTime(), db.oppWindow)
        f:Show()
        SetPulse(f, true)
        return
    end

    local expires = unit and procs[unit]
    if Wanted() and db.oppPlates and expires and expires > GetTime() then
        f.cd:SetCooldown(expires - db.oppWindow, db.oppWindow)
        if not f:IsShown() and db.oppPop then f.pop:Stop(); f.pop:Play() end
        f:Show()
        SetPulse(f, true)
    else
        SetPulse(f, false)
        f:Hide()
    end
end

-- the nameplate icons, and Overpower in the icon row while any window is open
local function RefreshAll()
    if not ns.db then return end
    local now = GetTime()
    for unit, expires in pairs(procs) do
        if expires <= now then procs[unit] = nil end
    end
    for _, plate in ipairs(GetNamePlates()) do
        UpdatePlate(plate)
    end
    if not enabled or (ns.IsTest and ns.IsTest()) then return end

    local latest, count = nil, 0
    for _, expires in pairs(procs) do
        count = count + 1
        if not latest or expires > latest then latest = expires end
    end
    local p = Entry()
    local a = ns.Active()[p.key]
    if latest and Wanted() then
        if not a or a.expires ~= latest or a.stacks ~= count then
            ns.Start(p, "react", { duration = ns.db.oppWindow, expires = latest, stacks = count })
        end
    elseif a and a.source == "react" then
        ns.Remove(p.key)
        ns.Layout()
    end
end
ns.RefreshOverpower = RefreshAll

---------------------------------------------------------------------------
-- Matching dodges to your combo points
---------------------------------------------------------------------------
local function Mark(unit)
    local db = ns.db
    if not Wanted() then return end
    procs[unit] = GetTime() + db.oppWindow
    recentDodges[unit] = nil
    if db.oppSound then
        if ns.PlaySoundChoice then ns.PlaySoundChoice(db.oppSoundChoice or "raid")
        elseif PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then PlaySound(SOUNDKIT.RAID_WARNING, "SFX") end
    end
    RefreshAll()
    C_Timer.After(db.oppWindow + 0.05, RefreshAll)
end

-- Most recent nameplate dodge inside the match window, or nil.
local function TakeRecentDodge(now)
    local best, bestT
    for unit, t in pairs(recentDodges) do
        if now - t > MATCH_WINDOW then
            recentDodges[unit] = nil
        elseif not bestT or t > bestT then
            best, bestT = unit, t
        end
    end
    return best
end

-- A new charge that no nameplate dodge claimed in time is still an Overpower you can use
-- (Bloodthrill, a mob without a nameplate): it goes in the row without a plate icon.
local function PruneGains(now)
    local moved = false
    for i = #unmatchedGains, 1, -1 do
        local t = unmatchedGains[i]
        if now - t > MATCH_WINDOW then
            table.remove(unmatchedGains, i)
            if Wanted() and t + ns.db.oppWindow > now then
                local unit = TargetPlate()
                if unit then
                    seen.target = seen.target + 1
                else
                    seen.loose = seen.loose + 1
                    loose = loose + 1
                    unit = "charge:" .. loose
                end
                procs[unit] = math.max(procs[unit] or 0, t + ns.db.oppWindow)
                moved = true
            end
        end
    end
    return moved
end

-- A nameplate reported a dodge. Only counts if a new combo point turns up with it.
local function OnNameplateDodge(unit)
    local now = GetTime()
    if lastDodge[unit] == now then return end -- the same dodge, reported for "target" and its plate
    lastDodge[unit] = now
    PruneGains(now)
    if #unmatchedGains > 0 then
        table.remove(unmatchedGains, 1)
        seen.matched = seen.matched + 1
        Mark(unit)
    else
        recentDodges[unit] = now
        -- dodged again while you still hold its charge: the game restarts the window without
        -- always adding a charge, so restart ours too
        if lastPoints > 0 and procs[unit] and procs[unit] > now and Wanted() then
            seen.refreshed = seen.refreshed + 1
            procs[unit] = now + ns.db.oppWindow
            RefreshAll()
            C_Timer.After(ns.db.oppWindow + 0.05, RefreshAll)
        end
    end
end

-- Something other than the charge count says Overpower is up (it became castable, or the
-- game lit it on your bars). Only used when the charges didn't already show it.
local function FromGame(since, now)
    if Live(now) or #unmatchedGains > 0 or not Wanted() then return false end
    if since + ns.db.oppWindow <= now then return false end
    local unit = TargetPlate()
    if not unit then
        loose = loose + 1
        unit = "charge:" .. loose
    end
    seen.usable = seen.usable + 1
    procs[unit] = since + ns.db.oppWindow
    return true
end

function ns.OverpowerLit()
    if enabled then signalAt = signalAt or GetTime() end
end

local function ClearTargetOrOldest()
    local plate = GetNamePlateForUnit("target")
    local unit = plate and PlateUnit(plate)
    if unit and procs[unit] then
        procs[unit] = nil
        return
    end
    local oldest, oldestT
    for u, t in pairs(procs) do
        if not oldestT or t < oldestT then oldest, oldestT = u, t end
    end
    if oldest then procs[oldest] = nil end
end

local function Backups()
    if not ns.db then return end
    local now = GetTime()
    -- nothing to do out of combat with nothing showing (keeps the 10-a-second check cheap)
    if not signalAt and not next(procs) and UnitAffectingCombat and not UnitAffectingCombat("player") then
        usableWas = nil
        return
    end
    local changed = false
    local usable = ReadUsable()

    if usable == true and usableWas == false and now - stanceAt > GRACE then
        signalAt = signalAt or now
    end
    if usable == false then
        unusableSince = unusableSince or now
    else
        unusableSince = nil
    end
    if usable ~= nil then usableWas = usable end

    -- the game lit it up: give the charges a moment to show it first
    if signalAt and now - signalAt > MATCH_WINDOW then
        if usable ~= false and FromGame(signalAt, now) then changed = true end
        signalAt = nil
    end

    -- still holding a charge after our 5 seconds ran out: the game restarted it
    if lastPoints > 0 and usable ~= false and not Live(now) and #unmatchedGains == 0 and Wanted() then
        seen.held = seen.held + 1
        local unit = TargetPlate()
        if not unit then
            loose = loose + 1
            unit = "charge:" .. loose
        end
        procs[unit] = now + ns.db.oppWindow
        changed = true
    end

    -- no charges and the game says it can't be cast: it's over, whatever started it
    if lastPoints == 0 and unusableSince and now - unusableSince > GRACE and now - stanceAt > GRACE
        and next(procs) then
        wipe(procs)
        changed = true
    end

    if changed then
        RefreshAll()
        C_Timer.After(ns.db.oppWindow + 0.05, RefreshAll)
    end
end

local function CheckPoints()
    if #unmatchedGains > 0 and PruneGains(GetTime()) then
        RefreshAll()
        C_Timer.After(ns.db.oppWindow + 0.05, RefreshAll)
    end
    local points = ReadPoints()
    if not points then return end

    if points > lastPoints then
        local now = GetTime()
        for _ = 1, points - lastPoints do
            seen.gains = seen.gains + 1
            local unit = TakeRecentDodge(now)
            if unit then
                seen.matched = seen.matched + 1
                Mark(unit)
            else
                table.insert(unmatchedGains, now) -- the nameplate dodge may arrive a moment later
            end
        end
    elseif points < lastPoints then
        if points == 0 then
            wipe(procs)
            wipe(unmatchedGains)
        else
            for _ = 1, lastPoints - points do ClearTargetOrOldest() end
            -- a charge spent before its nameplate dodge turned up
            local n = 0
            for _ in pairs(procs) do n = n + 1 end
            while #unmatchedGains > 0 and n + #unmatchedGains > points do table.remove(unmatchedGains, 1) end
        end
        RefreshAll()
    end

    lastPoints = points
    Backups()
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")

local function SafeRegister(event, unit)
    if unit then
        return pcall(ev.RegisterUnitEvent, ev, event, unit)
    end
    return pcall(ev.RegisterEvent, ev, event)
end

SafeRegister("PLAYER_LOGIN")

ev:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "UNIT_COMBAT" then
        -- arg1 = unit, arg2 = what happened ("WOUND", "DODGE", ...)
        if IsSecret(arg2) then
            if IsNameplateUnit(arg1) or arg1 == "target" then seen.secret = seen.secret + 1 end
        elseif arg2 == "DODGE" then
            if IsNameplateUnit(arg1) then
                seen.plates = seen.plates + 1
                OnNameplateDodge(arg1)
            elseif arg1 == "target" then
                -- your target dodged (your white swings only ever hit your target); counted
                -- against its plate, so the same dodge reported on the plate isn't counted twice
                seen.targetDodges = seen.targetDodges + 1
                local unit = TargetPlate()
                if unit then OnNameplateDodge(unit) end
            end
        end

    elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_POWER_FREQUENT" then
        CheckPoints()

    elseif event == "NAME_PLATE_UNIT_ADDED" then
        UpdatePlate(GetNamePlateForUnit(arg1), arg1)

    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        -- the token gets reused for another mob, so forget anything stored against it
        procs[arg1] = nil
        recentDodges[arg1] = nil
        lastDodge[arg1] = nil
        local plate = GetNamePlateForUnit(arg1)
        if plate and icons[plate] then icons[plate]:Hide() end

    elseif event == "PLAYER_REGEN_ENABLED" then
        wipe(procs)
        wipe(recentDodges)
        wipe(unmatchedGains)
        wipe(lastDodge)
        signalAt = nil
        RefreshAll()

    elseif event == "UPDATE_SHAPESHIFT_FORM" then
        stanceAt = GetTime()

    elseif event == "SPELLS_CHANGED" then
        knownID = nil

    elseif event == "PLAYER_LOGIN" then
        local _, class = UnitClass("player")
        if class ~= "WARRIOR" then return end
        enabled = true

        SafeRegister("UNIT_COMBAT")
        SafeRegister("UNIT_POWER_UPDATE", "player")
        SafeRegister("UNIT_POWER_FREQUENT", "player")
        SafeRegister("NAME_PLATE_UNIT_ADDED")
        SafeRegister("NAME_PLATE_UNIT_REMOVED")
        SafeRegister("PLAYER_REGEN_ENABLED")
        SafeRegister("UPDATE_SHAPESHIFT_FORM")
        SafeRegister("SPELLS_CHANGED")

        lastPoints = ReadPoints() or 0
        usableWas = ReadUsable()
        -- backup in case a power event is missed
        C_Timer.NewTicker(0.1, CheckPoints)
    end
end)

-- what's marked right now, for the tests: "nameplate1, charge:2"
function ns.OverpowerMarks()
    local now, out = GetTime(), {}
    for unit, expires in pairs(procs) do
        if expires > now then out[#out + 1] = unit end
    end
    table.sort(out)
    return #out > 0 and table.concat(out, ", ") or "(none)"
end

-- /proc debug
function ns.OverpowerDebug()
    if not enabled then return {} end
    local u = ReadUsable()
    return {
        ("Overpower: charges %s, castable now: %s, nameplate icon %s"):format(tostring(ReadPoints()),
            u == nil and "game won't say" or tostring(u), ns.db and ns.db.oppPlates and "on" or "off"),
        ("seen: new charges %d (matched to the mob that dodged %d, put on your target %d, no plate %d)"):format(
            seen.gains, seen.matched, seen.target, seen.loose),
        ("seen: nameplate dodges %d, your target's dodges %d, hidden %d, timer restarted %d, kept up while held %d, started by the game %d"):format(
            seen.plates, seen.targetDodges, seen.secret, seen.refreshed, seen.held, seen.usable),
    }
end
