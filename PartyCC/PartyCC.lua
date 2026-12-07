-- Party CC (WoW Forever)
-- Tells you when someone in your group is crowd controlled: a small list of who's
-- stunned, feared, polymorphed and so on. When it's the healer (silences and spell
-- lockouts included) you get a big warning and a sound, so you can save them or stop
-- pulling. It can also tell your group when you're CC'd, which is on by default when
-- you're the healer.
--
-- It only reacts to loss of control: stuns, fears, horrors, incapacitates (polymorph,
-- sap, gouge, sleep...), mind control, silences, banishes and interrupts (spell
-- lockouts). Slows, roots, disarms and anything it can't confirm is one of those never
-- count.
--
-- How it knows: the game hides most aura details from addons in combat, so Party CC
-- asks in four ways and uses the first that answers:
--   1. loss of control: the game's own "Stunned / Silenced / Interrupted" data, with its type
--   2. the debuff's name, when the game shows it, from a list of known CC spells
--   3. mind control (the unit is charmed)
--   4. an interrupt: their cast stopped and the game says someone interrupted it (moving
--      or cancelling a cast doesn't count)
-- If the game won't say what an effect is, Party CC stays quiet rather than guess.
-- /pcc probe shows which of these the game answers right now, for every group member.

local ADDON_NAME, ns = ...

local defaults = {
    updateNotice = true,       -- "a newer version is out" chat notice (VersionCheck.lua)
    enabled = true,            -- the party list
    onFrames = true,           -- the CC's icon on each party member's frame too (Frames.lua)
    showSelf = false,          -- include yourself in the list
    partySound = false,        -- a sound when a party member is CC'd
    healerAlert = true,        -- the big warning when the healer is CC'd or silenced
    healerSound = true,
    soundChoice = "raid",      -- one of ns.SOUNDS
    healer = nil,              -- the healer's name, picked by hand (nil = automatic)
    announce = "healer",       -- tell the group when I'm CC'd: "healer" (only when I'm the healer), "always", "off"
    channel = "auto",          -- auto, party, raid
    announceMsg = "{who} {cc}{spell}!",
    scale = 1,                 -- the healer warning's size
    listScale = 1,             -- the party list's size
    point = nil,               -- healer warning position
    listPoint = nil,           -- party list position
    offInBattlegrounds = true, -- turn everything off in battlegrounds
    debug = false,
}

local db
local inCombat = false

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

-- a plain value the addon can use, or nil if the game hid it
local function Plain(v)
    if IsSecret(v) then return nil end
    return v
end

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffff4444Party CC:|r " .. msg)
end

local function Debug(msg)
    if db and db.debug then Print("|cff999999" .. msg .. "|r") end
end

local function Call(f, ...)
    if not f then return false end
    return pcall(f, ...)
end

---------------------------------------------------------------------------
-- What kind of CC
---------------------------------------------------------------------------
-- kind -> how it reads ("Healer stunned", "I'm stunned")
local KIND_TEXT = {
    stun = "stunned", fear = "feared", horror = "horrified", incap = "incapacitated",
    poly = "polymorphed", sleep = "asleep", charm = "mind controlled", silence = "silenced",
    lockout = "interrupted", banish = "banished",
}
ns.KIND_TEXT = KIND_TEXT

-- kinds that stop a healer casting
-- (every kind Party CC reacts to is loss of control, and all of them stop a healer)
local STOPS_CASTING = { stun = true, fear = true, horror = true, incap = true, poly = true, sleep = true,
                        charm = true, silence = true, lockout = true, banish = true }

local NAMES = {
    -- stuns
    ["hammer of justice"] = "stun", ["cheap shot"] = "stun", ["kidney shot"] = "stun", ["bash"] = "stun",
    ["pounce"] = "stun", ["charge stun"] = "stun", ["intercept stun"] = "stun", ["concussion blow"] = "stun",
    ["mace stun effect"] = "stun", ["war stomp"] = "stun", ["impact"] = "stun", ["blackout"] = "stun",
    ["revenge stun"] = "stun", ["knockdown"] = "stun", ["intimidation"] = "stun", ["shadowfury"] = "stun",
    ["maim"] = "stun", ["seal of justice"] = "stun", ["thunderstomp"] = "stun", ["ground stomp"] = "stun",
    ["crystalline slumber"] = "sleep",
    -- incapacitates
    ["gouge"] = "incap", ["sap"] = "incap", ["blind"] = "incap", ["repentance"] = "incap",
    ["scatter shot"] = "incap", ["freezing trap effect"] = "incap", ["freezing trap"] = "incap",
    ["wyvern sting"] = "sleep", ["hex"] = "poly", ["hibernate"] = "sleep", ["sleep"] = "sleep",
    ["druid's slumber"] = "sleep", ["enveloping winds"] = "incap", ["paralyze"] = "incap",
    -- fears
    ["fear"] = "fear", ["psychic scream"] = "fear", ["howl of terror"] = "fear", ["intimidating shout"] = "fear",
    ["scare beast"] = "fear", ["terrify"] = "fear", ["panic"] = "fear", ["bellowing roar"] = "fear",
    ["terrifying screech"] = "fear", ["terrifying howl"] = "fear", ["death coil"] = "horror",
    ["psychic horror"] = "horror",
    -- mind control
    ["mind control"] = "charm", ["dominate mind"] = "charm", ["seduction"] = "charm", ["charm"] = "charm",
    ["domination"] = "charm", ["mind controlled"] = "charm",
    -- silences
    ["silence"] = "silence", ["counterspell - silenced"] = "silence", ["spell lock"] = "silence",
    ["kick - silenced"] = "silence", ["garrote - silence"] = "silence", ["silencing shot"] = "silence",
    ["arcane torrent"] = "silence", ["shield bash - silenced"] = "silence", ["improved counterspell"] = "silence",
    ["soul burn"] = "silence",
    -- banish
    ["banish"] = "banish", ["cyclone"] = "banish",
    -- more from dungeons and raids
    ["crystallize"] = "stun", ["petrify"] = "stun", ["stunning blow"] = "stun", ["knockout"] = "stun",
    ["intimidating roar"] = "fear", ["frightening shout"] = "fear", ["terrifying roar"] = "fear",
    ["dominate"] = "charm", ["mind control: possessed"] = "charm",
}
local PATTERNS = {
    { "polymorph", "poly" }, { "silence", "silence" }, { "stun", "stun" }, { "fear", "fear" },
    { "terrif", "fear" }, { "sleep", "sleep" }, { "slumber", "sleep" }, { "mind control", "charm" },
}

-- the kind of loss of control a debuff name means, or nil if it isn't one
local function Classify(name)
    if type(name) ~= "string" or IsSecret(name) then return nil end
    local n = name:lower()
    if NAMES[n] then return NAMES[n] end
    for _, p in ipairs(PATTERNS) do
        if n:find(p[1], 1, true) then return p[2] end
    end
end
ns.Classify = Classify

-- the game's loss of control types
-- (roots, disarms and pacifies are in the game's list too, but you're still in control)
local LOC_KINDS = {
    STUN = "stun", STUN_MECHANIC = "stun", FEAR = "fear", FEAR_MECHANIC = "fear", CHARM = "charm",
    POSSESS = "charm", CONFUSE = "incap", SILENCE = "silence", PACIFYSILENCE = "silence",
    SCHOOL_INTERRUPT = "lockout",
}

local function Counts(kind)
    return kind ~= nil and STOPS_CASTING[kind] == true
end

---------------------------------------------------------------------------
-- Asking the game
---------------------------------------------------------------------------
local function Expires(exp)
    exp = Plain(exp)
    if type(exp) == "number" and exp > 0 then return exp end
end

-- 1. the game's loss of control data
local function ByLossOfControl(unit, why)
    local L = C_LossOfControl
    if not L then return nil end
    local count, get
    if unit == "player" and L.GetActiveLossOfControlData then
        count = L.GetActiveLossOfControlDataCount
        get = function(i) return L.GetActiveLossOfControlData(i) end
    elseif L.GetActiveLossOfControlDataByUnit then
        count = L.GetActiveLossOfControlDataCountByUnit and function() return L.GetActiveLossOfControlDataCountByUnit(unit) end
        get = function(i) return L.GetActiveLossOfControlDataByUnit(unit, i) end
    else
        return nil
    end
    local n = 1
    if count then
        local ok, c = pcall(count)
        if not ok then if why then why[#why + 1] = "loss of control: error" end return nil end
        c = Plain(c)
        if type(c) == "number" then n = c else n = 1 end
    end
    for i = 1, math.min(n, 8) do
        local ok, d = pcall(get, i)
        if not ok then if why then why[#why + 1] = "loss of control: error" end return nil end
        if IsSecret(d) then
            if why then why[#why + 1] = "loss of control: hidden" end
            return nil
        end
        if d == nil then break end
        if type(d) == "table" then
            local t = Plain(d.locType)
            local kind = t and LOC_KINDS[t]
            if why then why[#why + 1] = "loss of control: " .. tostring(t or "type hidden (ignored)") end
            if Counts(kind) then
                local name = Plain(d.displayText)
                local spell = Plain(d.spellID)
                if spell and C_Spell and C_Spell.GetSpellName then
                    local okN, sn = pcall(C_Spell.GetSpellName, spell)
                    if okN and Plain(sn) then name = sn end
                end
                local exp
                local st, dur = Plain(d.startTime), Plain(d.duration)
                if type(st) == "number" and type(dur) == "number" and dur > 0 then exp = st + dur end
                if not exp then
                    local left = Plain(d.timeRemaining)
                    if type(left) == "number" and left > 0 then exp = GetTime() + left end
                end
                return { kind = kind, name = name, icon = d.iconTexture, expires = exp, how = "loss of control" }
            end
        end
    end
    if why and n == 0 then why[#why + 1] = "loss of control: none" end
end

-- one harmful aura at a time; returns the aura table (its fields may be hidden), or
-- nil at the end, or false if the game won't say
local function AuraAt(unit, i, filter)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
        if not ok then return false end
        if IsSecret(a) then return false end
        return a
    end
    if UnitAura then
        local ok, name, icon, _, _, _, exp = pcall(UnitAura, unit, i, filter)
        if not ok then return false end
        if name == nil then return nil end
        return { name = name, icon = icon, expirationTime = exp }
    end
    return false
end

-- 2. debuff names, from the list of known CC spells
local function ByName(unit, why)
    local hidden = 0
    for i = 1, 40 do
        local a = AuraAt(unit, i, "HARMFUL")
        if a == false then if why then why[#why + 1] = "debuffs: hidden" end return nil end
        if a == nil then break end
        local name = Plain(a.name)
        if name then
            local kind = Classify(name)
            if Counts(kind) then
                if why then why[#why + 1] = "debuff name: " .. name end
                return { kind = kind, name = name, icon = a.icon, expires = Expires(a.expirationTime), how = "debuff name" }
            end
        else
            hidden = hidden + 1
        end
    end
    if why then why[#why + 1] = ("debuffs: no loss of control (%d hidden)"):format(hidden) end
end

-- 3. mind control
local function ByCharm(unit, why)
    if not UnitIsCharmed then return nil end
    local ok, v = pcall(UnitIsCharmed, unit)
    if not ok or IsSecret(v) then if why then why[#why + 1] = "charmed: hidden" end return nil end
    if why then why[#why + 1] = "charmed: " .. tostring(v and true or false) end
    if v then return { kind = "charm", how = "charmed" } end
end

-- what CC the unit is under, or nil. why (a table) collects what each way said
-- 4. interrupts: their cast was stopped by someone (the game says who, or that it's
-- hiding who). Spell lockouts last 2 to 8 seconds, so it counts for LOCKOUT seconds,
-- or until they start or land another cast.
local LOCKOUT = 4
local kicked = {}   -- [unit] = { untilT, spell }
ns.kicked = kicked

local function OnInterrupted(unit, spellID, by)
    if by == nil then return end -- moved, cancelled, or the cast just ended
    if not IsSecret(by) then
        if by == "" then return end
        local ok, own = pcall(UnitGUID, unit)
        if ok and not IsSecret(own) and own == by then return end -- they stopped it themselves
    end
    local name
    if not IsSecret(spellID) and spellID and C_Spell and C_Spell.GetSpellName then
        local ok, sn = pcall(C_Spell.GetSpellName, spellID)
        if ok then name = Plain(sn) end
    end
    kicked[unit] = { untilT = GetTime() + LOCKOUT, spell = name }
end
ns.OnInterrupted = OnInterrupted

local function ByInterrupt(unit, why)
    local k = kicked[unit]
    if k and GetTime() >= k.untilT then kicked[unit], k = nil, nil end
    if why then why[#why + 1] = "interrupted: " .. (k and "yes" or "no") end
    if k then return { kind = "lockout", name = k.spell, how = "interrupted" } end
end

local function Scan(unit, why)
    if UnitIsDeadOrGhost then
        local ok, dead = pcall(UnitIsDeadOrGhost, unit)
        if ok and not IsSecret(dead) and dead then kicked[unit] = nil return nil end
    end
    return ByLossOfControl(unit, why) or ByName(unit, why) or ByCharm(unit, why) or ByInterrupt(unit, why)
end
ns.Scan = Scan

---------------------------------------------------------------------------
-- The group, and who's healing
---------------------------------------------------------------------------
local HEAL_CLASSES = { PRIEST = true, DRUID = true, SHAMAN = true, PALADIN = true }
local roster = {}      -- [unit] = { name, class, role }
local units = {}       -- units to watch, player first
local healerUnit, healerWhy = nil, "no healer"

local function Grouped()
    return IsInGroup and IsInGroup() and true or false
end

local function InBattleground()
    if IsInInstance then
        local ok, inside, kind = pcall(IsInInstance)
        if ok and not IsSecret(kind) and kind == "pvp" then return true end
    end
    if C_PvP and C_PvP.IsBattleground then
        local ok, v = pcall(C_PvP.IsBattleground)
        if ok and not IsSecret(v) and v then return true end
    end
    return false
end
ns.InBattleground = InBattleground

-- off for now (in a battleground, with that setting on)
local function Paused()
    return db and db.offInBattlegrounds and InBattleground()
end
ns.Paused = Paused

local function Rebuild()
    wipe(roster)
    wipe(units)
    units[1] = "player"
    if Grouped() then
        for i = 1, 4 do
            local u = "party" .. i
            local ok, there = pcall(UnitExists, u)
            if ok and not IsSecret(there) and there then units[#units + 1] = u end
        end
    end
    for _, u in ipairs(units) do
        local r = {}
        local ok, name = pcall(UnitName, u)
        r.name = ok and Plain(name) or nil
        local okC, _, class = pcall(UnitClass, u)
        r.class = okC and Plain(class) or nil
        if UnitGroupRolesAssigned then
            local okR, role = pcall(UnitGroupRolesAssigned, u)
            role = okR and Plain(role)
            if role and role ~= "NONE" then r.role = role end
        end
        roster[u] = r
    end

    -- who's the healer: the group's healer role, then the one you picked, then the
    -- only member of a healing class (in a group with no roles set)
    healerUnit, healerWhy = nil, "no healer"
    local anyRole = false
    for _, u in ipairs(units) do
        if roster[u].role then anyRole = true end
        if roster[u].role == "HEALER" and not healerUnit then healerUnit, healerWhy = u, "healer role" end
    end
    if db and db.healer then
        for _, u in ipairs(units) do
            if roster[u].name and roster[u].name == db.healer then healerUnit, healerWhy = u, "picked by you" end
        end
    end
    if not healerUnit and not anyRole and #units > 1 then
        local only, n = nil, 0
        for _, u in ipairs(units) do
            if HEAL_CLASSES[roster[u].class or ""] then only, n = u, n + 1 end
        end
        if n == 1 then healerUnit, healerWhy = only, "the only healing class" end
    end
end
ns.Rebuild = Rebuild
ns.Healer = function() return healerUnit, healerWhy end

local function IAmHealer()
    return healerUnit == "player"
end
ns.IAmHealer = IAmHealer

local function ClassColour(unit)
    local class = roster[unit] and roster[unit].class
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
    return 1, 1, 1
end

-- show a unit's name: straight from the game, so it works even when the game hides it
local function SetName(fs, unit)
    local name = roster[unit] and roster[unit].name
    if name then
        fs:SetText(name)
    else
        local ok, n = pcall(UnitName, unit)
        if not (ok and (IsSecret(n) or n ~= nil) and Call(fs.SetText, fs, n)) then fs:SetText(unit) end
    end
    fs:SetTextColor(ClassColour(unit))
end

local function SetIcon(tex, icon, kind)
    local fallback = (kind == "silence" or kind == "lockout") and "Interface\\Icons\\Spell_Holy_Silence"
        or (kind == "fear" or kind == "horror") and "Interface\\Icons\\Spell_Shadow_Possession"
        or (kind == "charm") and "Interface\\Icons\\Spell_Shadow_ShadowWordDominate"
        or (kind == "poly") and "Interface\\Icons\\Spell_Nature_Polymorph"
        or "Interface\\Icons\\Spell_Frost_Stun"
    if not IsSecret(icon) and (icon == nil or icon == 0 or icon == "") then tex:SetTexture(fallback) return end
    if not Call(tex.SetTexture, tex, icon) then tex:SetTexture(fallback) end
end
ns.SetIcon = SetIcon

---------------------------------------------------------------------------
-- Sounds
---------------------------------------------------------------------------
ns.SOUNDS = {
    { value = "raid",    label = "Raid warning",  kit = "RAID_WARNING",                 id = 8959 },
    { value = "boss",    label = "Boss whisper",  kit = "UI_RAID_BOSS_WHISPER_WARNING", id = 37666 },
    { value = "alarm",   label = "Alarm clock",   kit = "ALARM_CLOCK_WARNING_3",        id = 12889 },
    { value = "ready",   label = "Ready check",   kit = "READY_CHECK",                  id = 8960 },
    { value = "queue",   label = "Queue pop",     kit = "PVP_THROUGH_QUEUE",            id = 8459 },
    { value = "whisper", label = "Whisper",       kit = "TELL_MESSAGE",                 id = 3081 },
    { value = "ping",    label = "Map ping",      kit = "MAP_PING",                     id = 3175 },
}

local function PlayChoice(choice)
    for _, s in ipairs(ns.SOUNDS) do
        if s.value == choice then
            local id = SOUNDKIT and SOUNDKIT[s.kit] or s.id
            if PlaySound then pcall(PlaySound, id, "Master") end
            return
        end
    end
    if PlaySound then pcall(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master") end
end
ns.PlayChoice = PlayChoice

---------------------------------------------------------------------------
-- The healer warning: a big red banner while the healer can't heal
---------------------------------------------------------------------------
local banner = CreateFrame("Button", "PartyCCHealerWarning", UIParent)
banner:SetSize(460, 70)
banner:SetFrameStrata("HIGH")
banner:SetMovable(true)
banner:SetClampedToScreen(true)
banner:RegisterForDrag("LeftButton")
banner:EnableMouse(false)
banner:Hide()

banner.bg = banner:CreateTexture(nil, "BACKGROUND")
banner.bg:SetAllPoints()
banner.bg:SetColorTexture(0.12, 0, 0, 0.75)
banner.trimTop = banner:CreateTexture(nil, "BORDER")
banner.trimTop:SetPoint("TOPLEFT"); banner.trimTop:SetPoint("TOPRIGHT"); banner.trimTop:SetHeight(2)
banner.trimTop:SetColorTexture(1, 0.2, 0.2, 0.95)
banner.trimBottom = banner:CreateTexture(nil, "BORDER")
banner.trimBottom:SetPoint("BOTTOMLEFT"); banner.trimBottom:SetPoint("BOTTOMRIGHT"); banner.trimBottom:SetHeight(2)
banner.trimBottom:SetColorTexture(1, 0.2, 0.2, 0.95)

banner.glow = banner:CreateTexture(nil, "ARTWORK", nil, 1)
banner.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
banner.glow:SetBlendMode("ADD")
banner.glow:SetVertexColor(1, 0.25, 0.2)
banner.glow:SetSize(96, 96)
banner.icon = banner:CreateTexture(nil, "ARTWORK", nil, 2)
banner.icon:SetSize(48, 48)
banner.icon:SetPoint("LEFT", banner, "LEFT", 12, 0)
banner.icon:SetTexture("Interface\\Icons\\Spell_Holy_Silence")
banner.glow:SetPoint("CENTER", banner.icon, "CENTER")

banner.text = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
banner.text:SetPoint("TOPLEFT", banner, "TOPLEFT", 74, -10)
banner.text:SetJustifyH("LEFT")
banner.text:SetWordWrap(false)
banner.text:SetTextColor(1, 0.3, 0.25)
banner.text:SetShadowColor(0, 0, 0, 1)
banner.text:SetShadowOffset(2, -2)
do
    local font, size = banner.text:GetFont()
    if font then pcall(banner.text.SetFont, banner.text, font, math.max(size or 0, 24), "OUTLINE") end
end
banner.name = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
banner.name:SetPoint("TOPLEFT", banner.text, "BOTTOMLEFT", 0, -4)
banner.spell = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
banner.spell:SetPoint("LEFT", banner.name, "RIGHT", 8, 0)
banner.spell:SetTextColor(0.8, 0.8, 0.8)
banner.timer = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
banner.timer:SetPoint("RIGHT", banner, "RIGHT", -14, 0)
banner.timer:SetTextColor(1, 1, 1)

banner.pop = banner:CreateAnimationGroup()
do
    local grow = banner.pop:CreateAnimation("Scale")
    if grow.SetScaleFrom then grow:SetScaleFrom(1.4, 1.4); grow:SetScaleTo(1, 1) else grow:SetFromScale(1.4, 1.4); grow:SetToScale(1, 1) end
    grow:SetDuration(0.2)
    grow:SetSmoothing("OUT")
    local fade = banner.pop:CreateAnimation("Alpha")
    fade:SetFromAlpha(0)
    fade:SetToAlpha(1)
    fade:SetDuration(0.15)
end
banner.glowPulse = banner.glow:CreateAnimationGroup()
banner.glowPulse:SetLooping("BOUNCE")
do
    local a = banner.glowPulse:CreateAnimation("Alpha")
    a:SetFromAlpha(1)
    a:SetToAlpha(0.2)
    a:SetDuration(0.4)
end
ns.banner = banner

local function PlaceBanner()
    banner:ClearAllPoints()
    local p = db and db.point
    if p then banner:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else banner:SetPoint("TOP", UIParent, "TOP", 0, -220) end
    banner:SetScale(db and db.scale or 1)
end

local moving = false
banner:SetScript("OnDragStart", function(self) if moving then self:StartMoving() end end)
banner:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db.point = { p, rp, x, y }
end)

---------------------------------------------------------------------------
-- The party list: one row for each member who's CC'd
---------------------------------------------------------------------------
local list = CreateFrame("Frame", "PartyCCList", UIParent)
list:SetSize(220, 22)
list:SetMovable(true)
list:SetClampedToScreen(true)
list:RegisterForDrag("LeftButton")
list:EnableMouse(false)
list.title = list:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
list.title:SetPoint("BOTTOMLEFT", list, "TOPLEFT", 2, 2)
list.title:SetText("Party CC")
list.title:Hide()
list.bg = list:CreateTexture(nil, "BACKGROUND")
list.bg:SetAllPoints()
list.bg:SetColorTexture(0, 0, 0, 0.4)
list.bg:Hide()
list:Show()
ns.list = list

local rows = {}
ns.rows = rows
local function Row(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("Frame", nil, list)
    r:SetSize(220, 22)
    r:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(i - 1) * 24)
    r.bg = r:CreateTexture(nil, "BACKGROUND")
    r.bg:SetAllPoints()
    r.bg:SetColorTexture(0, 0, 0, 0.55)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetPoint("LEFT", r, "LEFT", 1, 0)
    r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 5, 0)
    r.name:SetWidth(90)
    r.name:SetJustifyH("LEFT")
    r.name:SetWordWrap(false)
    r.what = r:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    r.what:SetPoint("LEFT", r.name, "RIGHT", 4, 0)
    r.timer = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.timer:SetPoint("RIGHT", r, "RIGHT", -4, 0)
    r:Hide()
    rows[i] = r
    return r
end

local function PlaceList()
    list:ClearAllPoints()
    local p = db and db.listPoint
    if p then list:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else list:SetPoint("LEFT", UIParent, "LEFT", 260, 120) end
    list:SetScale(db and db.listScale or 1)
end

local listMoving = false
list:SetScript("OnDragStart", function(self) if listMoving then self:StartMoving() end end)
list:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db.listPoint = { p, rp, x, y }
end)

local function TimeLeft(exp)
    if not exp then return "" end
    local left = exp - GetTime()
    if left <= 0 then return "" end
    return left >= 10 and ("%d"):format(left) or ("%.1f"):format(left)
end
ns.TimeLeft = TimeLeft

---------------------------------------------------------------------------
-- Keeping track
---------------------------------------------------------------------------
local active = {}       -- [unit] = what Scan returned, while it lasts
local testUntil = 0     -- test mode
local testState = {}
local lastAnnounce = 0
ns.active = active

local function HealerText(kind)
    if kind == "silence" then return "Healer silenced!" end
    if kind == "lockout" then return "Healer interrupted!" end
    if kind == "charm" then return "Healer mind controlled!" end
    return "Healer " .. (KIND_TEXT[kind] or "CC'd") .. "!"
end
ns.HealerText = HealerText

local function ShowBanner(unit, cc, fresh)
    banner.text:SetText(HealerText(cc.kind))
    SetName(banner.name, unit)
    banner.spell:SetText(cc.name and ("(" .. cc.name .. ")") or "")
    SetIcon(banner.icon, cc.icon, cc.kind)
    banner.timer:SetText(TimeLeft(cc.expires))
    if not banner:IsShown() or fresh then
        banner:Show()
        banner.pop:Play()
        banner.glowPulse:Play()
    end
end

local function HideBanner()
    if moving then return end
    banner.glowPulse:Stop()
    banner:Hide()
end

-- the chat line for your own CC, or nil
local function AnnounceText(cc)
    local who = IAmHealer() and "Healer" or "I'm"
    local spell = cc.name and Plain(cc.name) and (" (" .. cc.name .. ")") or ""
    local s = db.announceMsg or defaults.announceMsg
    s = s:gsub("{who}", function() return who end)
    s = s:gsub("{cc}", function() return KIND_TEXT[cc.kind] or "CC'd" end)
    s = s:gsub("{spell}", function() return spell end)
    return s
end
ns.AnnounceText = AnnounceText

local function ChatType()
    local raid = IsInRaid and IsInRaid()
    local instanceGroup = IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2)
    if IsSecret(raid) then raid = false end
    if IsSecret(instanceGroup) then instanceGroup = false end
    if not Grouped() and not instanceGroup then return nil end
    if db.channel == "party" then return "PARTY" end
    if db.channel == "raid" then return raid and "RAID" or "PARTY" end
    if instanceGroup then return "INSTANCE_CHAT" end
    return raid and "RAID" or "PARTY"
end

local function ChatLocked()
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown then
        local ok, v = pcall(C_ChatInfo.InChatMessagingLockdown)
        if ok and not IsSecret(v) and v then return true end
    end
    return false
end

local function AnnounceOn()
    if db.announce == "always" then return true end
    if db.announce == "healer" then return IAmHealer() end
    return false
end
ns.AnnounceOn = AnnounceOn

local function Announce(cc)
    if not AnnounceOn() or Paused() then return end
    local ct = ChatType()
    if not ct then return end
    if GetTime() - lastAnnounce < 3 then return end
    if ChatLocked() then Debug("not announced: chat is locked during boss fights") return end
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if send and pcall(send, AnnounceText(cc), ct) then lastAnnounce = GetTime() end
end

local function ShouldList(unit)
    if not db.enabled then return false end
    if unit == "player" then return db.showSelf end
    return true
end

local function Draw()
    local testing = GetTime() < testUntil
    if Paused() and not testing then
        for i = 1, #rows do rows[i]:Hide() end
        if not moving then HideBanner() end
        if ns.DrawFrameIcons then ns.DrawFrameIcons({}, false) end
        return
    end
    local source = testing and testState or active
    if ns.DrawFrameIcons then ns.DrawFrameIcons(source, testing, healerUnit) end
    local n = 0
    for _, u in ipairs(testing and { "party1", "party2" } or units) do
        local cc = source[u]
        if cc and (testing or ShouldList(u)) then
            n = n + 1
            local r = Row(n)
            SetIcon(r.icon, cc.icon, cc.kind)
            if cc.testName then
                r.name:SetText(cc.testName); r.name:SetTextColor(cc.r or 1, cc.g or 1, cc.b or 1)
            else
                SetName(r.name, u)
            end
            r.what:SetText((u == healerUnit or cc.healer) and ("|cffff4444" .. (KIND_TEXT[cc.kind] or "CC'd") .. "|r")
                or (KIND_TEXT[cc.kind] or "CC'd"))
            r.timer:SetText(TimeLeft(cc.expires))
            r:Show()
        end
    end
    for i = n + 1, #rows do rows[i]:Hide() end

    -- the healer warning
    if testing then
        if db.healerAlert and testState.party2 then ShowBanner("party2", testState.party2, false) end
        if testState.party2 then
            banner.name:SetText(testState.party2.testName)
            banner.name:SetTextColor(testState.party2.r, testState.party2.g, testState.party2.b)
        end
    elseif db.healerAlert and healerUnit and healerUnit ~= "player" and active[healerUnit]
        and STOPS_CASTING[active[healerUnit].kind] then
        ShowBanner(healerUnit, active[healerUnit], false)
    elseif not moving then
        HideBanner()
    end
end

local function Same(a, b)
    return a and b and a.kind == b.kind and a.how == b.how
end

-- look at everyone; start and end alerts as CC comes and goes
local function Update()
    if not db then return end
    if Paused() then
        wipe(active)
        Draw()
        return
    end
    for _, u in ipairs(units) do
        local was = active[u]
        local cc = Scan(u)
        active[u] = cc
        if cc and not was then
            Debug(("%s: %s%s (via %s)"):format(roster[u] and roster[u].name or u, KIND_TEXT[cc.kind] or "CC'd",
                cc.name and (" - " .. cc.name) or "", cc.how))
            if u == "player" then
                Announce(cc)
            elseif u == healerUnit and STOPS_CASTING[cc.kind] then
                if db.healerAlert then
                    ShowBanner(u, cc, true)
                    if db.healerSound then PlayChoice(db.soundChoice) end
                end
            elseif db.enabled and db.partySound then
                PlayChoice("ping")
            end
        elseif was and not cc then
            Debug((roster[u] and roster[u].name or u) .. ": free")
        elseif cc and was and not Same(cc, was) and u == healerUnit and db.healerAlert and STOPS_CASTING[cc.kind] then
            ShowBanner(u, cc, false)
        end
    end
    for u in pairs(active) do
        if not roster[u] then active[u] = nil end
    end
    Draw()
end
ns.Update = Update

-- keep checking while anything could be happening (and to count timers down)
local ticker = CreateFrame("Frame")
local acc = 0
ticker:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + (elapsed or 0)
    if acc < 0.2 then return end
    acc = 0
    if not db then return end
    local testing = GetTime() < testUntil
    if inCombat or Grouped() or testing or next(active) ~= nil or ns.testShown then
        ns.testShown = testing
        Update()
    end
end)

---------------------------------------------------------------------------
-- Test and probe
---------------------------------------------------------------------------
local function Test()
    testUntil = GetTime() + 8
    wipe(testState)
    local mage = RAID_CLASS_COLORS and RAID_CLASS_COLORS.MAGE or { r = 0.25, g = 0.78, b = 0.92 }
    local priest = RAID_CLASS_COLORS and RAID_CLASS_COLORS.PRIEST or { r = 1, g = 1, b = 1 }
    testState.party1 = { kind = "poly", name = "Polymorph", icon = "Interface\\Icons\\Spell_Nature_Polymorph",
                         expires = GetTime() + 8, testName = "Frostypants", r = mage.r, g = mage.g, b = mage.b }
    testState.party2 = { kind = "silence", name = "Silence", icon = "Interface\\Icons\\Spell_Holy_Silence",
                         expires = GetTime() + 5, testName = "Healbot (healer)", healer = true,
                         r = priest.r, g = priest.g, b = priest.b }
    banner:Hide()
    Draw()
    if db.healerAlert and db.healerSound then PlayChoice(db.soundChoice) end
    local line = AnnounceText({ kind = "stun", name = "Hammer of Justice" })
    if AnnounceOn() then
        local where = ({ PARTY = "party", RAID = "raid", INSTANCE_CHAT = "instance" })[ChatType() or ""]
        Print(("test: when you're CC'd it says |cffffd100%s|r in %s chat"):format(line,
            where or "group (you're not in a group right now)"))
    else
        Print(("test: when you're CC'd it would say |cffffd100%s|r, but telling the group is off for you right now"):format(line))
    end
end

local function Probe()
    Rebuild()
    local hidden = "n/a"
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, v = pcall(C_Secrets.ShouldAurasBeSecret)
        hidden = not ok and "error" or IsSecret(v) and "hidden" or tostring(v)
    end
    Print(("probe: auras hidden right now: %s, loss of control data for others: %s"):format(
        hidden, (C_LossOfControl and C_LossOfControl.GetActiveLossOfControlDataByUnit) and "yes" or "no"))
    for _, u in ipairs(units) do
        local why = {}
        -- ask every way, not just until one answers
        ByLossOfControl(u, why); ByName(u, why); ByCharm(u, why); ByInterrupt(u, why)
        local cc = Scan(u)
        Print(("%s%s: %s  |cff999999[%s]|r"):format(roster[u].name or u, u == healerUnit and " (healer)" or "",
            cc and ((KIND_TEXT[cc.kind] or "CC'd") .. (cc.name and (" - " .. cc.name) or "") .. " via " .. cc.how) or "free",
            table.concat(why, "; ")))
    end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE",
                     "PLAYER_ROLES_ASSIGNED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UNIT_AURA",
                     "LOSS_OF_CONTROL_ADDED", "LOSS_OF_CONTROL_UPDATE", "UNIT_FLAGS",
                     "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_START",
                     "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_SUCCEEDED" }) do
    pcall(ev.RegisterEvent, ev, e)
end

ev:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON_NAME then return end
        PartyCCDB = PartyCCDB or {}
        for k, v in pairs(defaults) do
            if PartyCCDB[k] == nil then
                PartyCCDB[k] = type(v) == "table" and {} or v
            end
        end
        db = PartyCCDB
        ns.db = db
        if ns.StartVersionCheck then ns.StartVersionCheck(db, "Party CC") end
        PlaceBanner()
        PlaceList()
        Rebuild()
        ns.BuildOptions()
        return
    end
    if not db then return end

    if event == "UNIT_AURA" or event == "UNIT_FLAGS" then
        local unit = ...
        if IsSecret(unit) or not roster[unit] then return end
        Update()
    elseif event == "UNIT_SPELLCAST_INTERRUPTED" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
        local unit, _, spellID, by = ...
        if IsSecret(unit) or not roster[unit] then return end
        OnInterrupted(unit, spellID, by)
        Update()
    elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_SUCCEEDED" then
        local unit = ...
        if IsSecret(unit) or not roster[unit] or not kicked[unit] then return end
        kicked[unit] = nil -- casting again, so not locked out (of that school at least)
        Update()
    elseif event == "LOSS_OF_CONTROL_ADDED" or event == "LOSS_OF_CONTROL_UPDATE" then
        Update()
    elseif event == "PLAYER_REGEN_DISABLED" then
        inCombat = true
        Rebuild()
        Update()
    elseif event == "PLAYER_REGEN_ENABLED" then
        inCombat = false
        Rebuild()
        Update()
    else -- login, zoning, group changes
        if not inCombat then Rebuild() end
        Update()
        if ns.RefreshOptions then ns.RefreshOptions() end
    end
end)

---------------------------------------------------------------------------
-- Settings page, minimap addon button, /pcc
---------------------------------------------------------------------------
local function HealerLine()
    if not Grouped() then
        return db.healer and ("Healer: |cffffd100" .. db.healer .. "|r (picked by you; not in a group right now)")
            or "Healer: worked out when you're in a group (from the healer role, or the only healing class)"
    end
    if not healerUnit then
        return "Healer: |cffff6666none found|r. Target them and press \"Make my target the healer\"."
    end
    local name = healerUnit == "player" and "you" or (roster[healerUnit] and roster[healerUnit].name or healerUnit)
    return ("Healer: |cffffd100%s|r (%s)"):format(name, healerWhy)
end
ns.HealerLine = HealerLine

local function PickTarget()
    local ok, inGroup = pcall(UnitInParty, "target")
    local okP, isPlayer = pcall(UnitIsUnit, "target", "player")
    local okN, name = pcall(UnitName, "target")
    name = okN and Plain(name)
    if not name then Print("target your healer first") return end
    if not ((ok and Plain(inGroup)) or (okP and Plain(isPlayer))) then
        Print(name .. " isn't in your group")
        return
    end
    db.healer = name
    Rebuild()
    Print("healer: " .. name)
end

function ns.BuildOptions()
    ns.CreateOptions({
        title = "Party CC",
        updateNotice = true,
        changes = {
            { "1.3.2", "Settings page tidied: sizes, Move, Reset positions and Test are together at the bottom, and Move turns into Lock while you're moving them",
                       "Testing on your own puts the healer's sample icon on your player frame, so you can see it" },
            { "1.3.1", "On the classic party frames the icon sits on the portrait instead of across the health bar" },
            { "1.3.0", "The CC's icon and time left on each party member's frame too, with a red edge for the healer. Turn it off on this page" },
            { "1.2.0", "Only reacts to loss of control: stuns, fears, incapacitates, sleeps, mind control, silences, banishes and interrupts",
                       "Slows, roots and effects the game won't name no longer count. The roots setting is gone",
                       "Interrupts count for everyone in the group: \"Healer interrupted!\" when the healer is kicked" },
            { "1.1.1", "Fixed the wording of the chat line /pcc test prints" },
            { "1.1.0", "Turned off in battlegrounds by default (no list, warning or chat there). Untick \"Turn off in battlegrounds\" or /pcc bg on to use it there" },
            { "1.0.0", "Shows who in your group is stunned, feared, polymorphed, silenced or mind controlled",
                       "A big warning and a sound when the healer can't heal, silences and spell lockouts included",
                       "Tells your group when you're CC'd. On by default when you're the healer" },
        },
        icon = "Interface\\Icons\\Spell_Frost_Stun",
        about = "Know when your group, and especially your healer, is CC'd",
        credit = "Created by Miff, supported by Claude",
        slash = "/pcc",
        db = db,
        onChange = function(key)
            PlaceBanner()
            PlaceList()
            if key == "healer" then Rebuild() end
            Draw()
        end,
        controls = {
            { type = "header", label = "Healer" },
            { type = "check", key = "healerAlert", label = "Big warning when the healer is CC'd or silenced" },
            { type = "check", key = "healerSound", label = "Play a sound with it" },
            { type = "dropdown", key = "soundChoice", label = "Sound", options = function()
                local out = {}
                for _, s in ipairs(ns.SOUNDS) do out[#out + 1] = { value = s.value, label = s.label } end
                return out
              end, preview = function(v) PlayChoice(v) end },
            { type = "info", height = 24, lines = function() return HealerLine() end },
            { type = "button", label = "Make my target the healer", func = function() PickTarget() end },
            { type = "button", label = "Pick the healer automatically", func = function() db.healer = nil; Rebuild() end },
            { type = "header", label = "Party" },
            { type = "check", key = "enabled", label = "List group members who are CC'd" },
            { type = "check", key = "showSelf", label = "Include me in the list" },
            { type = "check", key = "onFrames", label = "Show the CC's icon and time left on their party frame too" },
            { type = "check", key = "partySound", label = "A short sound when anyone in the group is CC'd" },
            { type = "info", height = 30, lines = function()
                return "|cff999999Only loss of control counts: stuns, fears, incapacitates, sleeps, mind control, silences, "
                    .. "banishes and interrupts. Slows and roots never do.|r" end },
            { type = "header", label = "Tell my group" },
            { type = "dropdown", key = "announce", label = "Say in chat when I'm CC'd", options = function() return {
                { value = "healer", label = "When I'm the healer" },
                { value = "always", label = "Always" },
                { value = "off", label = "Never" },
              } end },
            { type = "dropdown", key = "channel", label = "Where", options = function() return {
                { value = "auto", label = "Automatic (party, raid or instance)" },
                { value = "party", label = "Party" },
                { value = "raid", label = "Raid (party when not in one)" },
              } end },
            { type = "text", key = "announceMsg", label = "Message ({who} is \"Healer\" or \"I'm\", {cc} what it is, {spell} the spell when the game shows it)",
              default = defaults.announceMsg,
              preview = function(text)
                  local was = db.announceMsg
                  db.announceMsg = text ~= "" and text or defaults.announceMsg
                  local s = AnnounceText({ kind = "silence", name = "Silence" })
                  db.announceMsg = was
                  return s
              end },
            { type = "info", height = 40, lines = function()
                return "|cff999999The game won't let addons post during boss fights, so those aren't announced. "
                    .. "In combat the game often won't say which spell it is, so {spell} is left out then.|r" end },
            { type = "header", label = "Battlegrounds" },
            { type = "check", key = "offInBattlegrounds", label = "Turn off in battlegrounds (no list, warning or chat there)" },
            { type = "header", label = "Size, position and test" },
            { type = "range", key = "scale", label = "Healer warning size", min = 0.6, max = 2, step = 0.1 },
            { type = "range", key = "listScale", label = "List size", min = 0.6, max = 2, step = 0.1 },
            { type = "button", dynamicLabel = function() return moving and "Lock them" or "Move the warning and list" end,
              label = "Move the warning and list",
              func = function() SlashCmdList.PARTYCC(moving and "lock" or "move") end },
            { type = "button", label = "Reset positions", func = function() SlashCmdList.PARTYCC("reset") end },
            { type = "button", label = "Test", func = function() SlashCmdList.PARTYCC("test") end },
            { type = "info", height = 44, lines = function()
                return "|cff999999Test shows a sample list and healer warning for 8 seconds, with the icons on the party frames "
                    .. "(on your own frame if you're on your own), plays the sound and shows what you'd say in chat.|r" end },
        },
    })
end

function PartyCC_OnAddonCompartmentClick()
    if ns.OpenOptions then ns.OpenOptions() end
end

SLASH_PARTYCC1 = "/pcc"
SLASH_PARTYCC2 = "/partycc"
SlashCmdList.PARTYCC = function(msg)
    local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = (cmd or ""):lower()
    if cmd == "" then
        if ns.OpenOptions then ns.OpenOptions() end
        return
    elseif cmd == "test" then
        Test()
    elseif cmd == "move" or cmd == "unlock" then
        moving, listMoving = true, true
        banner:EnableMouse(true)
        list:EnableMouse(true)
        banner.text:SetText("Healer warning")
        banner.name:SetText("drag me, then Lock them (or /pcc lock)")
        banner.spell:SetText("")
        banner.timer:SetText("")
        banner:Show()
        list.bg:Show(); list.title:Show()
        Print("drag the warning and the list where you want them, then press Lock them in the settings or type /pcc lock")
    elseif cmd == "lock" then
        moving, listMoving = false, false
        banner:EnableMouse(false)
        list:EnableMouse(false)
        list.bg:Hide(); list.title:Hide()
        HideBanner()
        Print("locked")
    elseif cmd == "reset" then
        db.point, db.listPoint = nil, nil
        PlaceBanner()
        PlaceList()
        Print("the warning and list are back in their spots")
    elseif cmd == "on" or cmd == "off" then
        db.enabled = cmd == "on"
        db.healerAlert = cmd == "on"
        Print(cmd == "on" and "on" or "off (the party list and the healer warning)")
    elseif cmd == "healer" then
        local r = rest:lower()
        if r == "auto" or r == "clear" then
            db.healer = nil
            Rebuild()
            Print("finding the healer itself. " .. HealerLine())
        elseif rest ~= "" then
            db.healer = rest:sub(1, 1):upper() .. rest:sub(2)
            Rebuild()
            Print(HealerLine())
        else
            PickTarget()
        end
    elseif cmd == "announce" then
        local r = rest:lower()
        if r == "healer" or r == "always" or r == "off" then db.announce = r
        elseif r == "on" then db.announce = "always"
        elseif r == "never" then db.announce = "off" end
        Print(("say in chat when I'm CC'd: %s (now %s for you)"):format(
            db.announce == "healer" and "when I'm the healer" or db.announce, AnnounceOn() and "on" or "off"))
    elseif cmd == "status" then
        Rebuild()
        Update()
        Print(HealerLine())
        if Paused() then Print("off: you're in a battleground (/pcc bg on to use it here)") end
        Print(("watching: %d (you%s)"):format(#units, #units > 1 and (" and " .. (#units - 1) .. " more") or ""))
        Print(("say in chat when I'm CC'd: %s, right now %s"):format(db.announce, AnnounceOn() and "on" or "off"))
        local n = 0
        for u, cc in pairs(active) do
            n = n + 1
            Print(("  %s: %s via %s"):format(roster[u] and roster[u].name or u, KIND_TEXT[cc.kind] or "CC'd", cc.how))
        end
        if n == 0 then Print("nobody's CC'd right now") end
    elseif cmd == "bg" or cmd == "battlegrounds" then
        local r = rest:lower()
        if r == "on" then db.offInBattlegrounds = false
        elseif r == "off" then db.offInBattlegrounds = true
        else db.offInBattlegrounds = not db.offInBattlegrounds end
        Update()
        Print("in battlegrounds: " .. (db.offInBattlegrounds and "off" or "on"))
    elseif cmd == "probe" then
        Probe()
    elseif cmd == "debug" then
        db.debug = not db.debug
        Print("debug " .. (db.debug and "on: each CC, and how it was seen, goes in chat" or "off"))
    else
        Print("v" .. ns.version .. " commands (or just /pcc for the settings page):")
        Print("/pcc test - show a test party CC and healer warning")
        Print("/pcc move, /pcc lock, /pcc reset - place the warning and the list")
        Print("/pcc healer - make your target the healer (/pcc healer <name>, /pcc healer auto)")
        Print("/pcc announce healer | always | off - say in chat when you're CC'd")
        Print("/pcc on | off, /pcc status")
        Print("/pcc bg on | off - use it in battlegrounds (now " .. (db.offInBattlegrounds and "off" or "on") .. ")")
        Print("/pcc probe - what the game tells addons about CC right now (try it while CC'd)")
        Print("/pcc debug - each CC in chat, with how it was seen")
    end
    if ns.RefreshOptions then ns.RefreshOptions() end
end
