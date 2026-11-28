-- Proc City: procs seen through what they do to your spells.
-- WoW Forever hides your buffs from addons in combat, but not your spells: their cost and
-- cast time stay readable, and the game says which spell it lights up on your bars. So:
--   free     Clearcasting, Inner Focus: one of these spells costs nothing when it normally costs something
--   instant  Shadow Trance, Presence of Mind, Nature's Swiftness: a spell with a cast time turns instant
--   faster   Heating Up, Eclipse, Infusion of Light...: a spell casts faster than it normally does,
--            while the "control" spells don't (if they do too, it's haste from something else)
--   cheaper  Missile Barrage: a spell costs less than normal
--   glow     any spell the game lights up on your action bars, shown with its own icon
-- "Normal" is the highest cost and cast time Proc City has seen for each spell, kept between
-- sessions, so it learns your own ranks and talents.

local _, ns = ...

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local signals = {}     -- procs with a signal, for your class
local glowProcs = {}   -- [spellID] = the dynamic proc for a spell the game lit up
local litByGame = {}   -- [spellID] = true while the game has it lit

-- what a spell is right now: its ID, cast time (ms) and total cost, or nil if you don't know it
local function Spell(name)
    if not (C_Spell and C_Spell.GetSpellInfo) then return nil end
    local ok, info = pcall(C_Spell.GetSpellInfo, name)
    if not ok or type(info) ~= "table" or IsSecret(info) then return nil end
    local id, cast = info.spellID, info.castTime
    if IsSecret(id) or IsSecret(cast) or not id then return nil end
    if IsPlayerSpell then
        local okK, known = pcall(IsPlayerSpell, id)
        if okK and not IsSecret(known) and not known then return nil end
    end
    local cost
    if C_Spell.GetSpellPowerCost then
        local okC, costs = pcall(C_Spell.GetSpellPowerCost, id)
        if okC and type(costs) == "table" and not IsSecret(costs) then
            cost = 0
            for _, c in ipairs(costs) do
                local n = c.cost
                if IsSecret(n) then cost = nil break end
                cost = cost + (n or 0)
            end
        end
    end
    return id, cast or 0, cost
end

-- per character: talents and ranks differ
local charKey
local function Normal()
    local db = ns.db
    if type(db.normal) ~= "table" then db.normal = {} end
    charKey = charKey or ((UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?"))
    if type(db.normal[charKey]) ~= "table" then db.normal[charKey] = {} end
    return db.normal[charKey]
end
local function ForgetNormal()
    if ns.db and type(ns.db.normal) == "table" and charKey then ns.db.normal[charKey] = nil end
end

-- read a spell and remember its normal (highest) cast time and cost
local function Read(name)
    local id, cast, cost = Spell(name)
    if not id then return nil end
    local n = Normal()
    local rec = n[id]
    if type(rec) ~= "table" then rec = {}; n[id] = rec end
    if not rec.cast or cast > rec.cast then rec.cast = cast end
    if cost and (not rec.cost or cost > rec.cost) then rec.cost = cost end
    return { cast = cast, cost = cost, normalCast = rec.cast, normalCost = rec.cost }
end

-- how much faster than normal a set of spells is right now (1 = normal); nil if none are known
local function SpeedOf(names)
    local best
    for _, name in ipairs(names or {}) do
        local r = Read(name)
        if r and r.normalCast and r.normalCast > 0 then
            local ratio = r.cast / r.normalCast
            if not best or ratio < best then best = ratio end
        end
    end
    return best
end

local function IsOn(p)
    local sig = p.signal
    if sig.test == "free" or sig.test == "cheaper" then
        local hit = false
        for _, name in ipairs(sig.spells) do
            local r = Read(name)
            if r and r.cost and r.normalCost and r.normalCost > 0 then
                if sig.test == "free" and r.cost == 0 then hit = true end
                if sig.test == "cheaper" and r.cost > 0 and r.cost < r.normalCost * 0.9 then hit = true end
            end
        end
        if hit and sig.test == "cheaper" and sig.control then
            -- everything's cheaper: something else (Clearcasting, a talent change)
            for _, name in ipairs(sig.control) do
                local r = Read(name)
                if r and r.cost and r.normalCost and r.normalCost > 0 and r.cost < r.normalCost * 0.9 then return false end
            end
        end
        return hit
    elseif sig.test == "instant" then
        for _, name in ipairs(sig.spells) do
            local r = Read(name)
            if r and r.normalCast and r.normalCast > 0 and r.cast == 0 then return true end
        end
        return false
    elseif sig.test == "faster" then
        local speed = SpeedOf(sig.spells)
        if not speed or speed > 0.95 or speed == 0 then return false end -- 0 is instant: another proc
        local other = SpeedOf(sig.control)
        if other and other < speed + 0.04 then return false end -- everything's faster: haste
        return true
    end
    return false
end

local function Update()
    local db = ns.db
    if not db or (ns.IsTest and ns.IsTest()) then return end
    local active = ns.Active()
    for _, p in ipairs(signals) do
        local on = ns.Wanted(p) and IsOn(p)
        local a = active[p.key]
        if on and not a then
            ns.Start(p, "signal", {})
        elseif not on and a and a.source == "signal" then
            ns.Remove(p.key)
            ns.Layout()
        end
    end
end
ns.UpdateSignals = Update

---------------------------------------------------------------------------
-- Spells the game lights up on your bars
---------------------------------------------------------------------------
local function TrackedFor(id)
    for _, p in ipairs(ns.PROCS) do
        for _, x in ipairs(p.ids or {}) do if x == id then return p end end
        if p.glow and type(p.glow) == "table" and p.glow.name and C_Spell and C_Spell.GetSpellName then
            local ok, name = pcall(C_Spell.GetSpellName, id)
            if ok and not IsSecret(name) and name == p.glow.name then return p end
        end
    end
end

local function GlowShow(id)
    if IsSecret(id) or not id then return end
    litByGame[id] = true
    local tracked = TrackedFor(id)
    if tracked then
        -- one of Proc City's own (Overpower lit by the game, say): it already handles it
        if tracked.react and ns.Wanted(tracked) and not ns.Active()[tracked.key] then
            ns.Start(tracked, "react", { duration = tracked.dur })
        end
        return
    end
    local p = glowProcs[id]
    if not p then
        local name, icon = "Spell " .. id, nil
        if C_Spell and C_Spell.GetSpellInfo then
            local ok, info = pcall(C_Spell.GetSpellInfo, id)
            if ok and type(info) == "table" and not IsSecret(info.name) then name, icon = info.name, info.iconID end
        end
        p = { key = "glow:" .. id, name = name, ids = { id }, cat = "glow", icon = icon, note = "lit up by the game" }
        glowProcs[id] = p
    end
    if ns.Wanted(p) then ns.Start(p, "glow", {}) end
end

local function GlowHide(id)
    if IsSecret(id) or not id then return end
    litByGame[id] = nil
    if TrackedFor(id) then return end -- Proc City's own: Reactive.lua decides when it's over
    if glowProcs[id] then
        ns.Remove("glow:" .. id)
        ns.Layout()
    end
end

function ns.SignalDebug()
    local lines = {}
    for _, p in ipairs(signals) do
        local parts = {}
        for _, name in ipairs(p.signal.spells) do
            local r = Read(name)
            if r then
                parts[#parts + 1] = ("%s %sms/%sms cost %s/%s"):format(name, tostring(r.cast), tostring(r.normalCast),
                    tostring(r.cost), tostring(r.normalCost))
            end
        end
        lines[#lines + 1] = p.name .. ": " .. (IsOn(p) and "ON" or "off") .. (#parts > 0 and (" (" .. table.concat(parts, "; ") .. ")") or " (none of its spells known)")
    end
    local lit = {}
    for id in pairs(litByGame) do lit[#lit + 1] = tostring(id) end
    lines[#lines + 1] = "lit up by the game now: " .. (#lit > 0 and table.concat(lit, ", ") or "nothing")
    return lines
end

---------------------------------------------------------------------------
local f = CreateFrame("Frame")
local since = 0
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event, arg1)
    if event == "PLAYER_LOGIN" then
        local _, class = UnitClass("player")
        wipe(signals)
        for _, p in ipairs(ns.PROCS) do
            if p.signal and (not p.class or p.class[class]) then signals[#signals + 1] = p end
        end
        for _, e in ipairs({ "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE",
                             "SPELL_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE", "UNIT_SPELLCAST_SUCCEEDED",
                             "UPDATE_SHAPESHIFT_FORM", "SPELLS_CHANGED", "PLAYER_REGEN_ENABLED",
                             "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED" }) do
            pcall(f.RegisterEvent, f, e)
        end
        f:SetScript("OnUpdate", function(_, elapsed)
            since = since + elapsed
            if since >= 0.2 then since = 0; Update() end
        end)
        Update()
    elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
        GlowShow(arg1)
    elseif event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
        GlowHide(arg1)
    elseif event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_TALENT_UPDATE" or event == "TRAIT_CONFIG_UPDATED" then
        ForgetNormal() -- a talent can change a spell's normal cost or cast time: relearn it
        Update()
    else
        Update()
    end
end)
