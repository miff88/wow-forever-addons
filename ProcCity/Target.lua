-- Proc City: abilities your target is weak to.
-- Shows an ability (and lights its buttons) while you're targeting an enemy of the creature
-- type it's for: Spearing Strike on Giants and Dragonkin, Exorcism on Undead and Demons,
-- Hibernate on Beasts and Dragonkin, and so on (see "vs" in Procs.lua). Types are the
-- English names.
--
-- Out in the world the game tells addons a target's creature type, in combat too. Inside
-- dungeons, once you're in combat, it hides a mob's type, name and ID (seen in Sunken
-- Temple). So types are learned before the pull, while the game still says: every
-- nameplate on screen (checked once a second out of combat), your target and your
-- mouseover. In the fight the target is matched to what was learned: the same target as
-- before the pull, its nameplate, or (where the game still gives them) its ID or name,
-- which are kept between sessions, plus a starting list for dungeons below.

local _, ns = ...

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local mine = {}

-- dungeon mobs known to be one of the types above, for when the game hides the type
-- before Proc City has seen one (names as the game shows them, in English)
local KNOWN = {
    -- Sunken Temple: the green dragonflight and the Nightmare dragonspawn
    ["Nightmare Whelp"] = "Dragonkin", ["Nightmare Wyrmkin"] = "Dragonkin",
    ["Nightmare Scalebane"] = "Dragonkin", ["Nightmare Wanderer"] = "Dragonkin",
    ["Dreamscythe"] = "Dragonkin", ["Weaver"] = "Dragonkin", ["Hazzas"] = "Dragonkin",
    ["Morphaz"] = "Dragonkin", ["Shade of Eranikus"] = "Dragonkin",
}

local wantedTypes = {}  -- the types any of your abilities care about
local plateTypes = {}   -- [nameplate unit] = type, for the mob on that plate now
local guidTypes = {}    -- [GUID] = type, this session
local guidCount = 0
local targetKept        -- your target's type, learned before the pull (until you change target)
local seen = { outRead = 0, outHidden = 0, inRead = 0, inHidden = 0 } -- for /proc debug, this zone

local function InFight()
    if InCombatLockdown then
        local ok, v = pcall(InCombatLockdown)
        if ok and v then return true end
    end
    if UnitAffectingCombat then
        local ok, v = pcall(UnitAffectingCombat, "player")
        if ok and not (issecretvalue and issecretvalue(v)) and v then return true end
    end
    return false
end

local function Readable(v)
    return v ~= nil and not IsSecret(v)
end

-- creature ID from a GUID ("Creature-0-1-2-3-5283-0000ABCD")
local function NpcID(guid)
    if type(guid) ~= "string" then return nil end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

local function Store()
    if not ns.db then return nil end
    ns.db.creatureTypes = ns.db.creatureTypes or {}
    return ns.db.creatureTypes
end

local function SafeCall(fn, ...)
    if not fn then return nil end
    local ok, v = pcall(fn, ...)
    if ok then return v end
end

-- Raids hide a mob's type, name and ID even before the pull (seen in Onyxia's Lair), so
-- nothing above can be learned there. Where every enemy is one type, the place says it:
-- by instance ID, or the zone's English name if the ID isn't given.
local ZONE_TYPES = {
    [249] = "Dragonkin", ["Onyxia's Lair"] = "Dragonkin",  -- Warders, whelps, Lair Guards, Onyxia
}
-- where every boss is one type but the trash is mixed: only a boss counts
local BOSS_TYPES = {
    [469] = "Dragonkin", ["Blackwing Lair"] = "Dragonkin",  -- Razorgore to Nefarian
}

local function Here()
    local name, _, _, _, _, _, _, id
    if GetInstanceInfo then
        local ok
        ok, name, _, _, _, _, _, _, id = pcall(GetInstanceInfo)
        if not ok then name, id = nil, nil end
    end
    if IsSecret(id) then id = nil end
    if IsSecret(name) then name = nil end
    return id, name
end

local function ByPlace(table_)
    local id, name = Here()
    return (id and table_[id]) or (name and table_[name]) or nil
end

-- your target is one of the encounter's bosses (boss1 to boss5), or a skull-level mob
local function TargetIsBoss()
    if UnitIsUnit then
        for i = 1, 5 do
            local same = SafeCall(UnitIsUnit, "target", "boss" .. i)
            if Readable(same) and same then return true, "boss" .. i end
        end
    end
    local c = SafeCall(UnitClassification, "target")
    if Readable(c) and c == "worldboss" then return true, "skull level" end
    return false
end

-- learn a unit's type while the game will say it
local function Remember(unit)
    local t = SafeCall(UnitCreatureType, unit)
    if t ~= nil then
        local k = (InFight() and "in" or "out") .. (Readable(t) and "Read" or "Hidden")
        seen[k] = seen[k] + 1
    end
    if not Readable(t) or t == "" then return nil end
    if type(unit) == "string" and unit:match("^nameplate%d+$") then plateTypes[unit] = t end
    local guid = SafeCall(UnitGUID, unit)
    if Readable(guid) then
        if not guidTypes[guid] then
            guidCount = guidCount + 1
            if guidCount > 3000 then wipe(guidTypes); guidCount = 1 end
        end
        guidTypes[guid] = t
    end
    if wantedTypes[t] then
        local store = Store()
        if store then
            local id = Readable(guid) and NpcID(guid)
            if id then store[id] = t end
            local name = SafeCall(UnitName, unit)
            if Readable(name) and name ~= "" then store["n:" .. name] = t end
        end
    end
    return t
end
ns.RememberType = Remember

-- what's remembered about a unit whose type the game won't say. Returns type, how.
local function Recall(unit)
    local guid = SafeCall(UnitGUID, unit)
    local store = Store() or {}
    if Readable(guid) then
        if guidTypes[guid] then return guidTypes[guid], "seen this mob" end
        local id = NpcID(guid)
        if id and store[id] then return store[id], "seen one before" end
    end
    local name = SafeCall(UnitName, unit)
    if Readable(name) then
        if store["n:" .. name] then return store["n:" .. name], "seen one before" end
        if KNOWN[name] then return KNOWN[name], "known dungeon mob" end
    end
    local token = ns.PlateOf(unit)
    if token and plateTypes[token] then return plateTypes[token], "its nameplate" end
end

-- which nameplate is this unit on (nil if the game won't say)
function ns.PlateOf(unit)
    if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
        local plate = SafeCall(C_NamePlate.GetNamePlateForUnit, unit)
        local token = type(plate) == "table" and (plate.namePlateUnitToken
            or (type(plate.UnitFrame) == "table" and plate.UnitFrame.unit))
        if Readable(token) and type(token) == "string" then return token, "GetNamePlateForUnit" end
    end
    if UnitIsUnit then
        for token in pairs(plateTypes) do
            local same = SafeCall(UnitIsUnit, unit, token)
            if Readable(same) and same then return token, "UnitIsUnit" end
        end
    end
end

local function PlateTokens()
    local out = {}
    if not (C_NamePlate and C_NamePlate.GetNamePlates) then return out end
    local plates = SafeCall(C_NamePlate.GetNamePlates)
    for _, plate in ipairs(type(plates) == "table" and plates or {}) do
        local token = type(plate) == "table" and (plate.namePlateUnitToken
            or (type(plate.UnitFrame) == "table" and plate.UnitFrame.unit))
        if Readable(token) and type(token) == "string" then out[#out + 1] = token end
    end
    return out
end

-- out of combat: learn every nameplate on screen (ones that appeared mid-fight, or before
-- the game would say)
local function Scan()
    if InFight() then return end
    for _, token in ipairs(PlateTokens()) do Remember(token) end
end
ns.ScanPlates = Scan

-- every way the game can say you know a spell; talents (like Spearing Strike) don't
-- always answer the first one, so ask them all
local CHECKS = {
    { "IsPlayerSpell", function(id) return IsPlayerSpell and IsPlayerSpell(id) end },
    { "IsSpellKnown", function(id) return IsSpellKnown and IsSpellKnown(id) end },
    { "IsSpellKnownOrOverridesKnown", function(id) return IsSpellKnownOrOverridesKnown and IsSpellKnownOrOverridesKnown(id) end },
    { "C_SpellBook.IsSpellKnown", function(id) return C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id) end },
    { "spellbook", function(id)
        if C_SpellBook and C_SpellBook.FindSpellBookSlotForSpell then return C_SpellBook.FindSpellBookSlotForSpell(id) ~= nil end
        if FindSpellBookSlotBySpellID then return FindSpellBookSlotBySpellID(id) ~= nil end
    end },
}

local function KnowsID(id)
    for _, c in ipairs(CHECKS) do
        local ok, k = pcall(c[2], id)
        if ok and not IsSecret(k) and k then return c[1] end
    end
end

-- you know the ability (by any of its IDs, or by name for ones new in Forever).
-- Returns true/false and, for /proc debug, how it was found.
local function Known(p)
    for _, id in ipairs(p.ids or {}) do
        local how = KnowsID(id)
        if how then return true, ("spell %d, %s"):format(id, how) end
    end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, p.name)
        if ok and type(info) == "table" and not IsSecret(info.spellID) and info.spellID then
            local how = KnowsID(info.spellID)
            if how then return true, ("spell %d, %s"):format(info.spellID, how) end
            return false, ("spell %d, but the game says you don't know it"):format(info.spellID)
        end
    end
    return false, "the game doesn't know a spell by that name"
end

-- the target's creature type, if it's an enemy: what the game says, or what's remembered
-- when it hides it. Returns type, how it was found.
local function TargetType()
    if not UnitExists("target") then return nil end
    local okA, enemy = pcall(UnitCanAttack, "player", "target")
    -- hidden counts as an enemy: in a dungeon, a mob you're fighting
    if not okA or (not IsSecret(enemy) and not enemy) then return nil end
    local okD, dead = pcall(UnitIsDead, "target")
    if okD and not IsSecret(dead) and dead then return nil end
    local t = Remember("target")
    if t then return t, "the game says" end
    local how
    t, how = Recall("target")
    if t then return t, how end
    if targetKept then return targetKept, "known before the pull" end
    t = ByPlace(ZONE_TYPES)
    if t then return t, "every enemy here is " .. t end
    t = ByPlace(BOSS_TYPES)
    if t then
        local boss, how2 = TargetIsBoss()
        if boss then return t, "every boss here is " .. t .. " (" .. how2 .. ")" end
    end
end
ns.TargetType = TargetType

-- /proc debug: what the game will and won't say about your target
function ns.TargetWhy()
    if not UnitExists("target") then return "your target: none" end
    local function show(v) if v == nil then return "nothing" end if IsSecret(v) then return "hidden" end return tostring(v) end
    local inInstance, kind = false, nil
    if IsInInstance then inInstance, kind = IsInInstance() end
    local t, how = TargetType()
    local tokens, known = PlateTokens(), 0
    for _, token in ipairs(tokens) do if plateTypes[token] then known = known + 1 end end
    local plate, plateHow = ns.PlateOf("target")
    return ("your target: %s (%s). The game says: enemy %s, type %s, name %s, ID %s. In %s, %s. "
        .. "Nameplates: %d on screen, %d with a known type; your target's: %s. "
        .. "Types read here out of combat %d, hidden %d; in combat read %d, hidden %d. "
        .. "Instance %s; boss: %s, classification %s"):format(
        tostring(t or "no type found"), tostring(how or "-"),
        show(SafeCall(UnitCanAttack, "player", "target")), show(SafeCall(UnitCreatureType, "target")),
        Readable(SafeCall(UnitName, "target")) and "yes" or "hidden",
        Readable(SafeCall(UnitGUID, "target")) and "yes" or "hidden",
        inInstance and (tostring(kind) .. " instance") or "the world",
        InFight() and "in combat" or "out of combat",
        #tokens, known, plate and (plate .. " via " .. plateHow) or "not found",
        seen.outRead, seen.outHidden, seen.inRead, seen.inHidden,
        tostring((Here())) .. " " .. tostring(select(2, Here())),
        (function() local b, h = TargetIsBoss(); return b and ("yes, " .. h) or "no" end)(),
        show(SafeCall(UnitClassification, "target")))
end

local function Update()
    if not ns.db or (ns.IsTest and ns.IsTest()) then return end
    local t = TargetType()
    local active = ns.Active()
    local changed = false
    for _, p in ipairs(mine) do
        local hit = false
        if t and ns.Wanted(p) and p.known then
            for _, v in ipairs(p.vs) do if v == t then hit = true break end end
        end
        local a = active[p.key]
        if hit and not a then
            ns.Start(p, "target", {})
        elseif not hit and a and a.source == "target" then
            ns.Remove(p.key)
            changed = true
        end
    end
    if changed then ns.Layout() end
end
ns.UpdateTarget = Update

local function Learn()
    local _, class = UnitClass("player")
    wipe(mine)
    wipe(wantedTypes)
    for _, p in ipairs(ns.PROCS) do
        if p.vs and (not p.class or p.class[class]) then
            p.known, p.knownHow = Known(p)
            mine[#mine + 1] = p
            for _, v in ipairs(p.vs) do wantedTypes[v] = true end
        end
    end
end

-- /proc debug: why each of these is or isn't lit right now
function ns.TargetDebug()
    local lines = {}
    local t = TargetType()
    for _, p in ipairs(mine) do
        local match = false
        for _, v in ipairs(p.vs) do if v == t then match = true end end
        local a = ns.Active()[p.key]
        lines[#lines + 1] = ("%s: you know it %s (%s); turned on %s; your target %s; showing %s; ready %s%s"):format(
            p.name, p.known and "yes" or "NO", tostring(p.knownHow), ns.Wanted(p) and "yes" or "NO",
            match and ("is " .. t) or ("isn't " .. table.concat(p.vs, " or ")),
            a and "yes" or "no", (not ns.Ready or ns.Ready(p)) and "yes" or "NO",
            ns.CooldownDebug and (" (" .. ns.CooldownDebug(p) .. ")") or "")
    end
    return lines
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
-- only your target's health and flags matter (it dying, turning friendly), not everyone's
local function RegisterTargetEvent(e)
    if f.RegisterUnitEvent and pcall(f.RegisterUnitEvent, f, e, "target") then return end
    pcall(f.RegisterEvent, f, e)
end

f:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then
        Learn()
        if #mine == 0 then return end -- nothing for this class
        for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
                             "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UPDATE_MOUSEOVER_UNIT",
                             "PLAYER_ENTERING_WORLD" }) do
            pcall(f.RegisterEvent, f, e)
        end
        -- once a second out of combat, learn the nameplates on screen
        local since = 0
        f:SetScript("OnUpdate", function(_, elapsed)
            since = since + elapsed
            if since < 1 then return end
            since = 0
            Scan()
        end)
        RegisterTargetEvent("UNIT_FLAGS")
        RegisterTargetEvent("UNIT_HEALTH")
    elseif event == "SPELLS_CHANGED" then
        Learn()
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        if type(unit) == "string" and not IsSecret(unit) then plateTypes[unit] = nil; Remember(unit) end
        return
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if type(unit) == "string" and not IsSecret(unit) then plateTypes[unit] = nil end
        return
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        Remember("mouseover")
        return
    elseif event == "PLAYER_ENTERING_WORLD" then
        wipe(plateTypes)
        for k in pairs(seen) do seen[k] = 0 end
        targetKept = nil
        return
    elseif event == "PLAYER_TARGET_CHANGED" then
        -- a new target: what the game says about it now (nothing, mid-fight), or its plate
        targetKept = Remember("target")
        if not targetKept then
            local token = ns.PlateOf("target")
            targetKept = token and plateTypes[token] or nil
        end
    elseif (event == "UNIT_HEALTH" or event == "UNIT_FLAGS") and unit ~= "target" then
        return
    end
    Update()
end)
