-- Proc City: abilities your target is weak to.
-- Shows an ability (and lights its buttons) while you're targeting an enemy of the creature
-- type it's for: Spearing Strike on Giants and Dragonkin, Exorcism on Undead and Demons,
-- Hibernate on Beasts and Dragonkin, and so on (see "vs" in Procs.lua). WoW Forever still
-- tells addons a target's creature type in combat. Types are the English names.

local _, ns = ...

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local mine = {}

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

-- the target's creature type, if it's an enemy and the game will say
local function TargetType()
    if not UnitExists("target") then return nil end
    local okA, enemy = pcall(UnitCanAttack, "player", "target")
    if not okA or IsSecret(enemy) or not enemy then return nil end
    local okD, dead = pcall(UnitIsDead, "target")
    if okD and not IsSecret(dead) and dead then return nil end
    local ok, t = pcall(UnitCreatureType, "target")
    if not ok or t == nil or IsSecret(t) then return nil end
    return t
end
ns.TargetType = TargetType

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
    for _, p in ipairs(ns.PROCS) do
        if p.vs and (not p.class or p.class[class]) then
            p.known, p.knownHow = Known(p)
            mine[#mine + 1] = p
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
        for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
            pcall(f.RegisterEvent, f, e)
        end
        RegisterTargetEvent("UNIT_FLAGS")
        RegisterTargetEvent("UNIT_HEALTH")
    elseif event == "SPELLS_CHANGED" then
        Learn()
    elseif (event == "UNIT_HEALTH" or event == "UNIT_FLAGS") and unit ~= "target" then
        return
    end
    Update()
end)
