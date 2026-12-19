-- Buff Notice (WoW Forever), formerly Battle Shout Notice
-- Reminds you when a buff your class keeps up is missing or about to run out: Battle
-- Shout, Arcane Intellect, Fortitude, Mark of the Wild, Blessings, armors, Inner Fire,
-- Aspects, Lightning Shield, poisons and weapon imbues. For group buffs it also counts the
-- party and raid members who are missing yours, and in dungeons and raids it can check
-- your food and flask or elixir.
--
-- Forever hides buff details from addons during combat, so Buff Notice reads the real
-- buffs whenever the game allows it (out of combat), keeps its own timers in between, and
-- restarts a timer the moment you cast the buff. No combat log is used.

local ADDON_NAME, ns = ...

---------------------------------------------------------------------------
-- Settings (saved per account, change with /bsn)
---------------------------------------------------------------------------
local defaults = {
    updateNotice = true,  -- "a newer version is out" chat notice (VersionCheck.lua)
    threshold = 10,    -- short buffs (under 10 minutes): warn with this many seconds left
    longThreshold = 60,-- long buffs: warn with this many seconds left
    size      = 52,
    names     = true,  -- the buff's name under each icon (off: just the icons)
    onTop     = false, -- draw above the game's windows (bags, character, map); off: windows cover it
    sound     = true,  -- sound when a buff drops off in combat
    party     = true,  -- count party and raid members missing your group buffs
    consumables = false, -- food and flask/elixir in dungeons and raids
    raidConsumes = true, -- in raids: the consumables your class uses (ns.RAID_CONSUMES), out of combat
    raidDungeons = false, -- the same in dungeons
    rc        = {},    -- [class] = { [slot key] = true/false } to change a class's suggested set
    consumeWarn = 300, -- raid consumables: warn with this many seconds left
    raidExtras = false, -- 2.4.1's switch for Juju and R.O.I.D.S. (now a box each; kept so they stay on)
    customConsumes = {}, -- [class] = { item names you added to track }
    levelling = true,  -- under max level: Well Fed and the Cozy Sleeping Bag's Well Rested (XP buffs)
    click     = true,  -- click an icon to cast the buff (out of combat; Click.lua)
    lastCast  = {},    -- [key] = the version of a buff you last had (Mage Armor, Aspect of the Hawk...)
    quietRested = true,  -- no reminders in cities and inns
    argent    = true,  -- Argent Dawn trinket: on in Scholomance and Stratholme, off everywhere else (Argent.lua)
    point     = { "CENTER", "CENTER", 0, 160 },
    on        = {},    -- [key] = true/false to override a buff's default
    durations = {},    -- [key] = real length seen out of combat
}

local db
local playerClass
local buffs = {}         -- the entries for your class that you know, plus consumables
local state = {}         -- [key] = { expires = time or 0 or math.huge, missing = n party }
local unlocked, testMode = false, false

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Buff Notice:|r " .. msg)
end

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, id)
        if ok and not IsSecret(name) and name then return name end
    end
end

local function SpellTexture(id)
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, id)
        if ok and not IsSecret(tex) and tex then return tex end
    end
end

local function Knows(id)
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, id)
        if ok and not IsSecret(known) and known then return true end
    end
    if C_SpellBook and C_SpellBook.IsSpellKnownOrInSpellBook then
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        local ok, known = pcall(C_SpellBook.IsSpellKnownOrInSpellBook, id, bank, true)
        if ok and not IsSecret(known) and known then return true end
    end
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, id)
        if ok and not IsSecret(known) and known then return true end
    end
    return false
end

-- Is this spell in your spellbook under its name? (Catches any rank, whatever its ID.)
local function KnowsName(name)
    if not (name and C_SpellBook and C_SpellBook.FindSpellBookSlotForSpell) then return false end
    local ok, slot = pcall(C_SpellBook.FindSpellBookSlotForSpell, name, false, false, false, false)
    return ok and slot ~= nil and not IsSecret(slot)
end

-- Can you cast this buff? Any rank's ID, or its name in your spellbook. (2.0.0 only
-- checked the first rank, which Forever doesn't list once you've learned a higher one,
-- so a level 60 warrior never got Battle Shout reminders.)
local function KnowsBuff(b)
    for _, id in ipairs(b.ids or {}) do if Knows(id) then return true, id end end
    for _, id in ipairs(b.ranks or {}) do if Knows(id) then return true, id end end
    for i, id in ipairs(b.ids or {}) do
        if KnowsName(SpellName(id) or (b.names and b.names[i])) then return true, id end
    end
    return false
end
ns.KnowsBuff = KnowsBuff

local function AurasReadable()
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, secret = pcall(C_Secrets.ShouldAurasBeSecret)
        if not ok or secret then return false end
    end
    return C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName and true or false
end

-- Returns expirationTime (math.huge for buffs without a timer), duration  if up and readable
--         false   if definitely not there
--         nil     if the game won't say right now (in combat)
local function ReadBuff(unit, names)
    if not AurasReadable() then return nil end
    local unknown = false
    for _, name in ipairs(names) do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, unit, name, "HELPFUL")
        if not ok or IsSecret(aura) then
            unknown = true -- this one's hidden: keep checking the other names
        elseif aura then
            local exp, dur = aura.expirationTime, aura.duration
            if IsSecret(exp) or IsSecret(dur) then return nil end -- there, but its timer is hidden: keep the last known
            if not exp or exp == 0 then return math.huge, 0, name end
            return exp, dur, name
        end
    end
    if unknown then return nil end
    return false
end

-- food / flask: any buff whose name contains one of the words
local function ReadMatch(words, exact)
    if not AurasReadable() or not C_UnitAuras.GetAuraDataByIndex then return nil end
    -- the game can hide some buffs and not others: skip the hidden ones and read the rest
    local hidden = false
    for i = 1, 60 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
        if not ok then return nil end
        if IsSecret(aura) then
            hidden = true
        elseif aura == nil then
            break
        end
        local name = not IsSecret(aura) and aura and aura.name
        if IsSecret(name) then hidden = true end
        if name and not IsSecret(name) and type(name) == "string" then
            local hit = false
            for _, w in ipairs(words) do
                if name:find(w, 1, true) then hit = true break end
            end
            if not hit and exact then
                for _, w in ipairs(exact) do
                    if name == w then hit = true break end
                end
            end
            if hit then
                local exp = aura.expirationTime
                if IsSecret(exp) or not exp or exp == 0 then return math.huge end
                return exp
            end
        end
    end
    if hidden then return nil end -- it might be one of the hidden ones
    return false
end

-- temporary weapon enchants (poisons, imbues): expiration time, or false
local function ReadWeapon(hand)
    if not GetWeaponEnchantInfo then return nil end
    local ok, hasMain, mainMs, _, _, hasOff, offMs = pcall(GetWeaponEnchantInfo)
    if not ok then return nil end
    local has, ms = hasMain, mainMs
    if hand == "off" then has, ms = hasOff, offMs end
    if IsSecret(has) or IsSecret(ms) then return nil end
    if not has then return false end
    return GetTime() + (ms or 0) / 1000
end

local function OffHandWeapon()
    local id = GetInventoryItemID and GetInventoryItemID("player", 17)
    if not id or IsSecret(id) then return false end
    if C_Item and C_Item.GetItemInfoInstant then
        local ok, _, _, _, _, _, classID = pcall(C_Item.GetItemInfoInstant, id)
        if ok and classID then return classID == 2 end -- 2 = weapon
    end
    return true
end

-- under the level cap (the XP buffs only matter while levelling)
local function Levelling()
    local level = UnitLevel and UnitLevel("player")
    if not level or IsSecret(level) then return false end
    local cap = 60
    if GetMaxLevelForPlayerExpansion then
        local ok, m = pcall(GetMaxLevelForPlayerExpansion)
        if ok and type(m) == "number" and not IsSecret(m) and m > 0 then cap = m end
    elseif GetMaxPlayerLevel then
        local ok, m = pcall(GetMaxPlayerLevel)
        if ok and type(m) == "number" and not IsSecret(m) and m > 0 then cap = m end
    end
    return level < cap
end
ns.Levelling = Levelling

-- you carry this item (the sleeping bag), by ID or by name
local function Owns(c)
    if not c.item then return true end
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    if count then
        for _, id in ipairs(c.item) do
            local ok, n = pcall(count, id)
            if ok and type(n) == "number" and not IsSecret(n) and n > 0 then return true end
        end
        if c.itemName then
            local ok, n = pcall(count, c.itemName)
            if ok and type(n) == "number" and not IsSecret(n) and n > 0 then return true end
        end
    end
    return false
end
ns.Owns = Owns

local function InInstance()
    if not IsInInstance then return false end
    local ok, inside, kind = pcall(IsInInstance)
    if not ok or IsSecret(inside) then return false end
    return inside and (kind == "party" or kind == "raid")
end

-- where the raid consumables are checked: raids, and dungeons if you ask, or anywhere
-- while you preview them (/bsn raid)
local raidPreview = false
local function RaidHere()
    if raidPreview then return true end
    if not (db and db.raidConsumes and IsInInstance) then return false end
    local ok, inside, kind = pcall(IsInInstance)
    if not ok or IsSecret(inside) or not inside then return false end
    return kind == "raid" or (kind == "party" and db.raidDungeons)
end
ns.RaidHere = RaidHere

---------------------------------------------------------------------------
-- Raid consumables
---------------------------------------------------------------------------
local CASTER_WEAPON = { MAGE = true, WARLOCK = true, PRIEST = true }

-- the suggested slots plus the ones you added
ns.customEntries = {}
function ns.AllConsumes()
    local all = {}
    for _, c in ipairs(ns.RAID_CONSUMES) do all[#all + 1] = c end
    for _, c in ipairs(ns.customEntries) do all[#all + 1] = c end
    return all
end

-- add or remove a consumable of your own (an item name or a shift-clicked link)
local function ItemNameOf(text)
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local linked = text:match("|h%[(.-)%]|h")
    return linked or text
end
function ns.AddConsume(text)
    local name = ItemNameOf(text)
    if name == "" then return nil end
    db.customConsumes[playerClass] = db.customConsumes[playerClass] or {}
    local list = db.customConsumes[playerClass]
    for _, n in ipairs(list) do if n:lower() == name:lower() then return nil, "already" end end
    list[#list + 1] = name
    return name
end
function ns.RemoveConsume(text)
    local list = db.customConsumes[playerClass] or {}
    local n = tonumber(text)
    local name = n and list[n] or ItemNameOf(text)
    for i, v in ipairs(list) do
        if v:lower() == (name or ""):lower() then return table.remove(list, i) end
    end
end

-- is this slot on for your class: your choice, or the suggested set
local function RaidOn(c)
    if c.custom then return true end
    local mine = db.rc[playerClass]
    if mine and mine[c.key] ~= nil then return mine[c.key] end
    -- Juju and R.O.I.D.S.: on if you used 2.4.1's switch for them
    if c.extra then return db.raidExtras == true and c.extraFor[playerClass] == true end
    return c.for_[playerClass] == true
end
ns.RaidOn = RaidOn

local function ItemCount(name)
    local count = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not count then return 0 end
    local ok, n = pcall(count, name)
    if ok and type(n) == "number" and not IsSecret(n) then return n end
    return 0
end

-- the first of a slot's items in your bags
local function CarriedItem(c)
    for _, name in ipairs(c.items or {}) do
        if ItemCount(name) > 0 then return name end
    end
end
ns.CarriedItem = CarriedItem

-- the buff a carried item gives, as the game names it (Forever's new elixirs and flasks
-- may name their buff differently from the item): added to what the slot looks for
local learnedAt = 0
local function LearnItemBuffs()
    if GetTime() - learnedAt < 10 then return end
    learnedAt = GetTime()
    local getSpell = (C_Item and C_Item.GetItemSpell) or GetItemSpell
    if not getSpell then return end
    for _, c in ipairs(ns.AllConsumes()) do
        if c.match then
            for _, item in ipairs(c.items or {}) do
                if ItemCount(item) > 0 then
                    local ok, spell = pcall(getSpell, item)
                    if ok and type(spell) == "string" and not IsSecret(spell) and spell ~= "" then
                        local known = false
                        for _, w in ipairs(c.match) do if spell:find(w, 1, true) then known = true break end end
                        if not known then c.match[#c.match + 1] = spell end
                    end
                end
            end
        end
    end
end
ns.LearnItemBuffs = function() learnedAt = 0; LearnItemBuffs() end

local function ItemIcon(v)
    if type(v) ~= "number" then return v end
    if C_Item and C_Item.GetItemIconByID then
        local ok, icon = pcall(C_Item.GetItemIconByID, v)
        if ok and icon and not IsSecret(icon) then return icon end
    end
    if GetItemIcon then
        local ok, icon = pcall(GetItemIcon, v)
        if ok and icon and not IsSecret(icon) then return icon end
    end
    return "Interface\\Icons\\INV_Potion_97"
end

---------------------------------------------------------------------------
-- Which buffs to watch
---------------------------------------------------------------------------
local function Enabled(b)
    local v = db.on[b.key]
    if v == nil then return not b.off end
    return v
end

local function Resolve(b)
    b.realNames = {}
    for i, id in ipairs(b.ids or {}) do
        b.realNames[#b.realNames + 1] = SpellName(id) or b.names[i]
    end
    for _, n in ipairs(b.names or {}) do b.realNames[#b.realNames + 1] = n end
    if not b.icon then
        local _, id = KnowsBuff(b)
        b.icon = (id and SpellTexture(id)) or SpellTexture(b.ids and b.ids[1] or 0) or "Interface\\Icons\\INV_Misc_QuestionMark"
    end
end

local function Rebuild()
    playerClass = select(2, UnitClass("player"))
    wipe(buffs)
    for _, b in ipairs(ns.CLASS_BUFFS[playerClass] or {}) do
        if KnowsBuff(b) then
            Resolve(b)
            buffs[#buffs + 1] = b
        end
    end
    for _, c in ipairs(ns.CONSUMABLES) do
        c.consumable = true
        buffs[#buffs + 1] = c
    end
    for _, c in ipairs(ns.LEVELLING) do
        c.consumable, c.levelling = true, true
        buffs[#buffs + 1] = c
    end
    -- the ones you added yourself (/bsn add, or the settings page)
    wipe(ns.customEntries)
    for _, name in ipairs(db.customConsumes[playerClass] or {}) do
        local lower = name:lower()
        local entry = { key = "rcx_" .. lower, label = name, custom = true, raid = true,
                        match = { name }, items = { name }, for_ = {} }
        -- a sharpening stone, weightstone or oil goes on the main-hand weapon
        if lower:find("stone", 1, true) or lower:find(" oil", 1, true) then entry.weaponItem, entry.match = "main", nil end
        local icon = GetItemIcon and select(2, pcall(GetItemIcon, name))
        if (not icon or IsSecret(icon)) and C_Item and C_Item.GetItemIconByID and C_Item.GetItemInfoInstant then
            local ok, id = pcall(C_Item.GetItemInfoInstant, name)
            if ok and type(id) == "number" then icon = select(2, pcall(C_Item.GetItemIconByID, id)) end
        end
        entry.icon = (icon and not IsSecret(icon) and icon ~= true) and icon or "Interface\\Icons\\INV_Misc_QuestionMark"
        ns.customEntries[#ns.customEntries + 1] = entry
    end
    for _, c in ipairs(ns.AllConsumes()) do
        c.raid = true
        c.key = c.key:match("^rc") and c.key or ("rc_" .. c.key)
        if not c.custom then
            if c.iconSource == nil then c.iconSource = c.icon end -- item ID or path, as listed
            c.icon = ItemIcon((c.weaponItem and CASTER_WEAPON[playerClass] and c.casterIcon) or c.iconSource)
        end
        buffs[#buffs + 1] = c
    end
    for _, b in ipairs(buffs) do state[b.key] = state[b.key] or { expires = 0, missing = 0 } end
end
ns.Rebuild = Rebuild
ns.Buffs = function() return buffs end
ns.State = function() return state end

---------------------------------------------------------------------------
-- Display: a row of icons, one per buff that needs you
---------------------------------------------------------------------------
local frame = CreateFrame("Frame", "BattleShoutReminderFrame", UIParent)
-- under the game's windows (bags, character, map), so they cover it; "onTop" puts it above
frame:SetFrameStrata("LOW")
frame:SetClampedToScreen(true)
frame:SetMovable(true)
frame:SetSize(52, 52)
frame:Hide()
if frame.RegisterForDrag then frame:RegisterForDrag("LeftButton") end
frame:SetScript("OnDragStart", function(self) if unlocked then self:StartMoving() end end)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db.point = { p, rp, x, y }
end)

local mover = frame:CreateTexture(nil, "BACKGROUND")
mover:SetAllPoints()
mover:SetColorTexture(1, 0.82, 0, 0.3)
mover:Hide()

local icons = {}
ns.icons = icons
local function Icon(i)
    if icons[i] then return icons[i] end
    local f = CreateFrame("Frame", nil, frame)
    -- the icon and its border pulse; the name underneath stays solid
    f.art = CreateFrame("Frame", nil, f)
    f.art:SetAllPoints()
    f.border = f.art:CreateTexture(nil, "BACKGROUND")
    f.border:SetPoint("TOPLEFT", -2, 2)
    f.border:SetPoint("BOTTOMRIGHT", 2, -2)
    f.icon = f.art:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints()
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- clock-style sweep while a buff runs out
    f.cd = CreateFrame("Cooldown", nil, f.art, "CooldownFrameTemplate")
    f.cd:SetAllPoints(f.icon)
    if f.cd.SetDrawEdge then f.cd:SetDrawEdge(false) end
    if f.cd.SetHideCountdownNumbers then f.cd:SetHideCountdownNumbers(true) end
    f.cd:Hide()
    f.timer = f.art:CreateFontString(nil, "OVERLAY", "NumberFontNormalHuge")
    f.timer:SetPoint("CENTER")
    f.count = f.art:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
    f.count:SetPoint("BOTTOMRIGHT", -2, 2)
    f.label = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.label:SetPoint("TOP", f, "BOTTOM", 0, -3)
    -- kept to the icon's own slot, so long names wrap or trim instead of running into the next one
    if f.label.SetWordWrap then f.label:SetWordWrap(true) end
    if f.label.SetMaxLines then f.label:SetMaxLines(2) end
    f.label:SetJustifyH("CENTER")
    icons[i] = f
    return f
end

local function ApplyLayout()
    frame:ClearAllPoints()
    local p = db.point
    frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    frame:SetFrameStrata(db.onTop and "HIGH" or "LOW")
end
-- every missing icon pulses together, from one clock
local PULSE = 1.0  -- seconds per fade out and back
frame:SetScript("OnUpdate", function()
    local a = 0.675 + 0.325 * math.cos(GetTime() * 2 * math.pi / PULSE)
    for _, f in ipairs(icons) do
        if f.pulsing then f.art:SetAlpha(a) end
    end
end)

ns.Strata = function() return db and db.onTop and "HIGH" or "LOW" end
ns.ApplyLayout = function() ApplyLayout() end

-- shows: list of { b = entry, kind = "missing" | "expiring" | "party", remaining, count }
local function Draw(shows)
    ns.lastShows = shows
    local size, gap = db.size, math.max(8, math.floor(db.size / 4))
    local n = #shows
    -- names scale with the icons and get an outline so they read over any background
    local fontSize = math.max(9, math.min(14, math.floor(size * 0.22 + 0.5)))
    frame:SetSize(math.max(size, n * size + (n - 1) * gap), size)
    for i = 1, math.max(n, #icons) do
        local f = Icon(i)
        local s = shows[i]
        if s then
            f:SetSize(size, size)
            f:ClearAllPoints()
            f:SetPoint("LEFT", frame, "LEFT", (i - 1) * (size + gap), 0)
            f.icon:SetTexture(s.b.icon)
            f.icon:SetDesaturated(s.kind == "missing")
            local left = ""
            if s.kind == "expiring" then
                -- minutes for long warnings (raid consumables), seconds for the last minute
                left = s.remaining >= 60 and (math.ceil(s.remaining / 60) .. "m") or tostring(math.ceil(s.remaining))
            end
            f.timer:SetText(left)
            if s.kind == "expiring" and s.dur and s.dur > 0 and s.expires then
                if f.cdFor ~= s.expires then
                    f.cdFor = s.expires
                    pcall(f.cd.SetCooldown, f.cd, s.expires - s.dur, s.dur)
                    f.cd:Show()
                end
            else
                f.cdFor = nil
                f.cd:Hide()
            end
            f.count:SetText(s.kind == "party" and tostring(s.count) or "")
            f.label:SetShown(db.names)
            f.label:SetWidth(size + gap - 2)
            if f.fontSize ~= fontSize then
                f.fontSize = fontSize
                f.label:SetFont(STANDARD_TEXT_FONT, fontSize, "OUTLINE")
            end
            if s.kind == "missing" then
                f.border:SetColorTexture(1, 0.2, 0.1, 1)
                f.label:SetText(s.b.short or s.b.label:gsub("!$", ""))
                f.label:SetTextColor(1, 0.82, 0)
                f.pulsing = true
            elseif s.kind == "party" then
                f.border:SetColorTexture(0.3, 0.6, 1, 1)
                f.label:SetText(s.count .. " missing")
                f.label:SetTextColor(0.55, 0.8, 1)
                f.pulsing = false; f.art:SetAlpha(1)
            else
                f.border:SetColorTexture(1, 0.82, 0, 1)
                f.label:SetText("")
                f.pulsing = false; f.art:SetAlpha(1)
            end
            f:Show()
        else
            f.pulsing = false
            f:Hide()
        end
    end
    frame:SetShown(n > 0)
    if ns.AfterDraw then ns.AfterDraw(shows, icons) end
end

---------------------------------------------------------------------------
-- State and logic
---------------------------------------------------------------------------
local function Fighting()
    if UnitAffectingCombat("player") then return true end
    if not UnitExists("target") then return false end
    local ok, can = pcall(UnitCanAttack, "player", "target")
    if not ok or IsSecret(can) or not can then return false end
    local ok2, dead = pcall(UnitIsDead, "target")
    return not (ok2 and not IsSecret(dead) and dead)
end

local function OutAndAbout()
    if UnitOnTaxi and UnitOnTaxi("player") then return false end
    if db.quietRested and IsResting and IsResting() then return false end
    return true
end

-- how many party / raid members are missing a group buff (only read out of combat)
local NO_MANA = { WARRIOR = true, ROGUE = true, DEATHKNIGHT = true }
local function CountMissing(b)
    if not (IsInGroup and IsInGroup()) then return 0 end
    local raid = IsInRaid and IsInRaid()
    local total = raid and (GetNumGroupMembers and GetNumGroupMembers() or 0) or 4
    local n = 0
    for i = 1, total do
        local u = raid and ("raid" .. i) or ("party" .. i)
        if UnitExists(u) and not (UnitIsUnit and UnitIsUnit(u, "player")) then
            local okC, connected = pcall(UnitIsConnected, u)
            local okD, dead = pcall(UnitIsDeadOrGhost, u)
            local alive = not (okD and not IsSecret(dead) and dead)
            local online = not (okC and not IsSecret(connected) and connected == false)
            local near = true
            if UnitInRange then
                local okR, inRange, checked = pcall(UnitInRange, u)
                if okR and not IsSecret(inRange) and not IsSecret(checked) and checked and not inRange then near = false end
            end
            local needs = true
            if b.manaOnly then
                local okK, _, class = pcall(UnitClass, u)
                if okK and not IsSecret(class) and NO_MANA[class] then needs = false end
            end
            if needs and alive and online and near and ReadBuff(u, b.realNames) == false then n = n + 1 end
        end
    end
    return n
end

local wasUp = {}

local function Refresh(b)
    local st = state[b.key]
    local now = GetTime()
    local exp
    if b.raid then
        if b.weaponItem then
            -- no weapon in the off hand (a shield, an off-hand item): nothing to sharpen
            if b.weaponItem == "off" and not OffHandWeapon() then
                st.expires, st.skip = 0, true
                return
            end
            st.skip = false
            exp = ReadWeapon(b.weaponItem)
        else
            exp = ReadMatch(b.match, b.exact)
        end
    elseif b.consumable then
        exp = ReadMatch(b.match)
    elseif b.weapon then
        if b.weapon == "off" and not OffHandWeapon() then
            st.expires, st.skip = 0, true
            return
        end
        st.skip = false
        exp = ReadWeapon(b.weapon)
    else
        local e, dur, seen = ReadBuff("player", b.realNames)
        exp = e
        if seen then db.lastCast[b.key] = seen end
        if e == math.huge then
            db.durations[b.key] = 0  -- no timer (Aspects, auras)
        elseif e and dur and dur > 0 then
            db.durations[b.key] = dur
        end
    end
    if exp == false then
        st.expires = 0
    elseif exp then
        st.expires = exp
    end
    -- party members missing it (out of combat, every couple of seconds)
    if b.group and db.party and AurasReadable() then
        if now - (st.partyAt or 0) > 2 then
            st.partyAt = now
            st.missing = CountMissing(b)
        end
    elseif not AurasReadable() then
        -- in combat the count can't be checked; keep the last one
    else
        st.missing = 0
    end
end

local SAMPLE_KINDS = { "missing", "expiring", "party" }

local function Update()
    if not db then return end
    local shows = {}

    if unlocked or testMode then
        local list = {}
        for _, b in ipairs(buffs) do if not b.consumable and not b.raid then list[#list + 1] = b end end
        -- a few of your raid consumables too, so you can see where they go
        local samples = 0
        for _, b in ipairs(buffs) do
            if b.raid and RaidOn(b) and samples < 3 then list[#list + 1] = b; samples = samples + 1 end
        end
        if #list == 0 then list = { buffs[1] } end
        for i, b in ipairs(list) do
            if b then
                local kind = SAMPLE_KINDS[(i - 1) % 3 + 1]
                shows[#shows + 1] = { b = b, kind = kind, remaining = 8, count = 2 }
            end
        end
        mover:SetShown(unlocked)
        frame:EnableMouse(unlocked)
        Draw(shows)
        return
    end
    mover:Hide()
    frame:EnableMouse(false)

    local dead = UnitIsDeadOrGhost("player")
    local fighting = Fighting()
    local about = OutAndAbout()
    local inCombat = UnitAffectingCombat("player")
    local now = GetTime()
    local raid = RaidHere()
    if raid and not inCombat then LearnItemBuffs() end

    for _, b in ipairs(buffs) do
        local wanted
        if b.raid then
            wanted = raid and not inCombat and RaidOn(b)
        elseif b.levelling then
            -- Well Fed for XP: not when the dungeon or raid food reminder already covers it
            wanted = db.levelling and Levelling() and not inCombat and Owns(b)
                and not (b.key == "xpfood" and ((db.consumables and InInstance()) or raid))
        elseif b.consumable then
            -- the raid list covers food and flasks where it's on
            wanted = db.consumables and InInstance() and not inCombat and not raid
        else
            wanted = Enabled(b)
        end
        if wanted then
            Refresh(b)
            local st = state[b.key]
            local remaining = st.expires - now
            local up = remaining > 0
            if wasUp[b.key] and not up and inCombat and db.sound
                and PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
                PlaySound(SOUNDKIT.RAID_WARNING, "SFX")
            end
            wasUp[b.key] = up

            local when
            if b.when == "fight" then when = fighting else when = about or fighting end
            if not dead and not st.skip and when then
                local dur = db.durations[b.key] or 0
                local limit = (dur > 0 and dur < 600) and db.threshold or db.longThreshold
                if b.raid then limit = db.consumeWarn end
                if not up then
                    shows[#shows + 1] = { b = b, kind = "missing" }
                elseif remaining <= limit then
                    shows[#shows + 1] = { b = b, kind = "expiring", remaining = remaining,
                                          expires = st.expires, dur = db.durations[b.key] }
                elseif b.group and db.party and (st.missing or 0) > 0 and not inCombat then
                    shows[#shows + 1] = { b = b, kind = "party", count = st.missing }
                end
            end
        end
    end
    Draw(shows)
end
ns.Update = Update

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

SafeRegister("ADDON_LOADED")
SafeRegister("PLAYER_LOGIN")

-- casting one of your buffs restarts its timer, even in combat when buffs can't be read
local function OnCast(spellID)
    if IsSecret(spellID) then return end
    local name = SpellName(spellID)
    if not name then return end
    for _, b in ipairs(buffs) do
        if not b.consumable and not b.weapon and not b.raid then
            for _, n in ipairs(b.realNames) do
                if n == name then
                    local dur = db.durations[b.key] or (b.key == "shout" and 120) or 1800
                    state[b.key].expires = (dur == 0) and math.huge or (GetTime() + dur)
                    Update()
                    return
                end
            end
        end
    end
end

ev:SetScript("OnEvent", function(_, event, arg1, _, arg3)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        BattleShoutReminderDB = BattleShoutReminderDB or {}
        for k, v in pairs(defaults) do
            if BattleShoutReminderDB[k] == nil then
                if type(v) == "table" then
                    local copy = {}
                    for kk, vv in pairs(v) do copy[kk] = vv end
                    BattleShoutReminderDB[k] = copy
                else
                    BattleShoutReminderDB[k] = v
                end
            end
        end
        db = BattleShoutReminderDB
        ns.db = db
        -- 1.3.x kept Battle Shout's length in db.duration
        if db.duration and not db.durations.shout then db.durations.shout = db.duration end
        db.duration = nil
        if ns.StartVersionCheck then ns.StartVersionCheck(db, "Buff Notice") end
        ApplyLayout()
        -- the biome line (shared with What Biome). From 2.7.0 Buff Notice has priority: with both
        -- installed, What Biome (1.2.0 or newer) switches itself off and Buff Notice keeps it.
        -- Its files are new in 2.5.0: updated while the game was running and then /reload, the game
        -- still has its old file list and hasn't loaded them, so carry on without the line until a restart.
        if ns.BiomeText and ns.BiomesHere then
            ns.biomeText = ns.BiomeText({ db = db, name = "BuffNoticeBiomeText", print = Print })
            -- 2.6.0: a glow on items boosted where you are, and a line on their tooltips
            -- (in BiomeText.lua, so no new file)
            if ns.BiomeGlow and ns.BoostedHere then
                ns.biomeGlow = ns.BiomeGlow({ db = db, key = "BuffNotice" })
            end
        else
            ns.needsRestart = true
        end

    elseif event == "PLAYER_LOGIN" then
        local _, class = UnitClass("player")
        playerClass = class
        Rebuild()
        SafeRegister("UNIT_SPELLCAST_SUCCEEDED", "player")
        SafeRegister("UNIT_AURA", "player")
        SafeRegister("UNIT_INVENTORY_CHANGED", "player")
        SafeRegister("PLAYER_REGEN_ENABLED")
        SafeRegister("PLAYER_REGEN_DISABLED")
        SafeRegister("PLAYER_TARGET_CHANGED")
        SafeRegister("PLAYER_DEAD")
        SafeRegister("SPELLS_CHANGED")
        SafeRegister("GROUP_ROSTER_UPDATE")
        SafeRegister("PLAYER_UPDATE_RESTING")
        C_Timer.NewTicker(0.5, Update)
        ns.BuildOptions()
        if ns.needsRestart then
            Print("restart the game (not just /reload) to finish updating. This version added new files, "
                .. "which the game only loads when it starts; until then the biome line is off.")
        end
        if ns.OldWhatBiome() then
            Print("What Biome " .. ns.OldWhatBiome() .. " is installed too and still shows its own biome line. "
                .. "Update What Biome: from " .. ns.BIOME_PRIORITY_WB .. " it switches off and leaves biomes to Buff Notice.")
        end
        Update()

    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        OnCast(arg3)

    elseif event == "SPELLS_CHANGED" then
        if playerClass then Rebuild() end
        Update()

    elseif event == "PLAYER_DEAD" then
        for _, st in pairs(state) do st.expires = 0 end
        Update()

    else
        Update()
    end
end)

---------------------------------------------------------------------------
-- Settings page (Options > AddOns) and slash command
---------------------------------------------------------------------------
ns.IsMoving = function() return unlocked or testMode end

local function SetUnlocked(v)
    unlocked = v
    Update()
end

local function SetTest(v)
    testMode = v
    if ns.biomeText then ns.biomeText:SetTest(v) end
    Update()
end

-- What Biome does the biome line too. Buff Notice has priority: What Biome 1.2.0 or newer
-- switches itself off when Buff Notice is installed. An older What Biome doesn't know to.
function ns.WhatBiomeLoaded()
    return (ns.AddOnVersion and ns.AddOnVersion("WhatBiome")) ~= nil
end
function ns.OldWhatBiome()   -- its version, if it's loaded and too old to switch off
    local v = ns.AddOnVersion and ns.AddOnVersion("WhatBiome")
    if v and not ns.VersionAtLeast(v, ns.BIOME_PRIORITY_WB) then return v end
end
ns.SetTest = SetTest

-- the real raid check, anywhere: your actual buffs, bags and weapons, clickable icons
function ns.SetRaidPreview(v)
    raidPreview = v and true or false
    learnedAt = 0
    Update()
    if ns.RefreshOptions then ns.RefreshOptions() end
end
ns.RaidPreviewing = function() return raidPreview end

function ns.BuildOptions()
    local controls = {}
    local function add(c) controls[#controls + 1] = c end
    local function note(h, text) add({ type = "info", height = h, lines = function() return "|cff999999" .. text .. "|r" end }) end

    -- 1. Your buffs: which ones, and when they warn
    add({ type = "header", label = "Your buffs" })
    local mine = ns.CLASS_BUFFS[playerClass] or {}
    if #mine == 0 then note(24, "No class buffs for your class.") end
    for _, b in ipairs(mine) do
        add({ type = "check", key = "on_" .. b.key,
              label = b.label:gsub("!$", "") .. (b.off and "  |cff999999(off unless you turn it on)|r" or "") })
    end
    if #mine > 0 then
        add({ type = "info", height = 22, lines = function()
            local can, cant = {}, {}
            for _, b in ipairs(mine) do
                local name = b.label:gsub("!$", "")
                if KnowsBuff(b) then can[#can + 1] = name else cant[#cant + 1] = name end
            end
            local out = #can > 0 and ("|cff4cd964Watching:|r " .. table.concat(can, ", ")) or ""
            if #cant > 0 then
                out = out .. (out ~= "" and "   " or "") .. "|cff999999Not learned yet: " .. table.concat(cant, ", ") .. "|r"
            end
            return out
        end })
    end
    add({ type = "check", key = "party", label = "Show how many party and raid members are missing your group buffs" })
    add({ type = "range", key = "threshold", label = "Short buffs: warn at", min = 0, max = 60, step = 5, suffix = "s" })
    add({ type = "range", key = "longThreshold", label = "Long buffs: warn at", min = 0, max = 300, step = 30, suffix = "s" })
    note(22, "Short buffs last under 10 minutes (Battle Shout, Lightning Shield). Long ones are the 30 minute and hour buffs.")
    add({ type = "check", key = "sound", label = "Play a sound when a buff drops off in combat" })
    add({ type = "check", key = "quietRested", label = "No reminders in cities and inns" })

    -- 2. Raid consumables
    add({ type = "header", label = "Raid consumables" })
    add({ type = "check", key = "raidConsumes", label = "In raids, show the consumables I'm missing (out of combat)" })
    add({ type = "check", key = "raidDungeons", label = "In dungeons too" })
    add({ type = "range", key = "consumeWarn", label = "Warn when one has less than", min = 60, max = 900, step = 60, suffix = "s" })
    note(36, "Suggested for your class from the WoW Forever raid guides. One line per stat: two elixirs for the same stat don't add up on Forever, so any one of them counts.")
    for _, c in ipairs(ns.RAID_CONSUMES) do
        local tag = c.for_[playerClass] and "  |cff4cd964(suggested for you)|r" or (c.extra and "  |cff999999(optional)|r" or "")
        local items = c.items and ("  |cff999999" .. table.concat(c.items, ", ", 1, math.min(3, #c.items)) .. (#c.items > 3 and "..." or "") .. "|r") or ""
        add({ type = "check", key = "rcon_" .. c.key:gsub("^rc_", ""), label = c.label .. tag .. items })
    end
    add({ type = "text", key = "addConsume", label = "Track one of your own: type the item's name and press Enter (or /bsn add and shift-click it)" })
    add({ type = "info", height = 36, lines = function()
        local list = db.customConsumes[playerClass] or {}
        if #list == 0 then return "|cff999999None added for this class yet. Untick the suggested ones above to track only your own.|r" end
        local out = {}
        for i, n in ipairs(list) do out[#out + 1] = i .. ". " .. n end
        return "|cff4cd964Your own:|r " .. table.concat(out, ",  ") .. "\n|cff999999Remove one with the box below, or /bsn remove <number>.|r"
    end })
    add({ type = "text", key = "removeConsume", label = "Stop tracking one of your own: its number or name, then Enter" })
    add({ type = "button", dynamicLabel = function() return raidPreview and "Stop the preview" or "Preview them here" end,
          label = "Preview them here", func = function() ns.SetRaidPreview(not raidPreview) end })
    note(22, "The preview checks your real buffs, bags and weapons, as it would in a raid, and the icons can be clicked.")

    -- 3. Other consumables
    add({ type = "header", label = "Other consumables" })
    add({ type = "check", key = "consumables", label = "In dungeons (and raids, if raid consumables are off): food and a flask or elixir" })
    add({ type = "check", key = "levelling", label = "While levelling: the XP buffs, Well Fed, and Well Rested if you carry a Cozy Sleeping Bag" })

    -- 4. Argent Dawn trinket
    add({ type = "header", label = "Argent Dawn trinket" })
    add({ type = "check", key = "argent", label = "Remind me to put it on in Scholomance and Stratholme, and warn me if it's still on in any other dungeon or raid" })
    add({ type = "button", label = "Show the reminder", func = function() if ns.TestArgent then ns.TestArgent() end end })

    -- 5. Biome: the line saying which biome you're in: what it shows, its look, its place
    add({ type = "header", label = "Biome" })
    if ns.biomeText then
        for _, part in ipairs({ "show", "look", "place" }) do
            for _, c in ipairs(ns.BiomeTextControls(ns.biomeText, part)) do add(c) end
        end
    else
        add({ type = "info", height = 30, lines = function()
            return "|cffff8040Restart the game (not just /reload) to finish updating: the biome line needs files the game only loads when it starts.|r" end })
    end
    add({ type = "info", height = 58, lines = function()
        local whatBiome = ""
        if ns.OldWhatBiome() then
            whatBiome = "|r\n|cffff8040What Biome " .. ns.OldWhatBiome() .. " is installed too and still shows its own line: "
                .. "update it and it leaves biomes to Buff Notice.|r"
        elseif ns.WhatBiomeLoaded() then
            whatBiome = "|r\n|cff40ff40What Biome is installed too. Buff Notice has priority, so What Biome switches itself off.|r"
        end
        return "|cff999999Some Forever gear gets a bonus in the right biome (forest, desert, haunted and so on). "
            .. "The game doesn't tell addons which biome you're in, so this goes by its own biome data, by zone and town. "
            .. "Hyjal Summit and The Barrow Deeps come from the test server's data and show with \"(reported)\" until the live game confirms them. "
            .. "Where a biome isn't known yet, it names the area you're in." .. whatBiome .. "|r" end })

    -- 6. Biome gear: your items boosted where you are
    if ns.biomeGlow then
        add({ type = "header", label = "Biome gear" })
        for _, c in ipairs(ns.BiomeTextControls(ns.biomeText, "items")) do add(c) end
        add({ type = "info", height = 30, lines = function()
            return "|cff999999The glow works on the game's own bags, bank and character window. With a bag addon, the tooltip line still shows.|r" end })
    end

    -- 7. Icons: look, clicking, position, test
    add({ type = "header", label = "Icons" })
    add({ type = "check", key = "click", label = "Click an icon to cast the buff or use the consumable (out of combat)" })
    add({ type = "range", key = "size", label = "Icon size", min = 24, max = 120, step = 4 })
    add({ type = "check", key = "names", label = "Show the name under each icon" })
    add({ type = "check", key = "onTop", label = "Draw the icons above the game's windows (bags, character, map)" })
    add({ type = "button", dynamicLabel = function() return unlocked and "Lock position" or "Unlock to move" end,
          label = "Unlock to move", func = function() SetUnlocked(not unlocked) end })
    add({ type = "button", label = "Reset position", func = function() db.point = { unpack(defaults.point) }; ApplyLayout() end })
    add({ type = "button", dynamicLabel = function() return testMode and "Stop test" or "Show test icons" end,
          label = "Show test icons", func = function() SetTest(not testMode) end })
    note(70, "Show test icons puts up samples of your buffs and a few raid consumables, so you can size and place them (Unlock to drag). "
        .. "Red and pulsing: missing. Gold with a countdown: running out. Blue with a number: that many party or raid members are missing your buff. "
        .. "Forever hides buffs in combat, so Buff Notice checks them out of combat and times them from your casts in between.")

    -- per-buff checkboxes live in db.on; mirror them as flat keys for the settings page
    local proxy = setmetatable({}, {
        __index = function(_, k)
            if k == "addConsume" or k == "removeConsume" then return "" end
            local rk = type(k) == "string" and k:match("^rcon_(.+)$")
            if rk then
                for _, c in ipairs(ns.RAID_CONSUMES) do
                    if c.key == "rc_" .. rk or c.key == rk then return RaidOn(c) end
                end
                return false
            end
            local key = type(k) == "string" and k:match("^on_(.+)$")
            if key then
                for _, b in ipairs(mine) do if b.key == key then return Enabled(b) end end
                return false
            end
            return db[k]
        end,
        __newindex = function(_, k, v)
            if k == "addConsume" or k == "removeConsume" then
                if type(v) == "string" and v ~= "" then
                    local done, why
                    if k == "addConsume" then done, why = ns.AddConsume(v) else done = ns.RemoveConsume(v) end
                    if done then
                        Print((k == "addConsume" and "now tracking " or "stopped tracking ") .. done .. " in raids.")
                        Rebuild(); Update()
                    elseif why == "already" then
                        Print("already tracking that.")
                    elseif k == "removeConsume" then
                        Print("not one of yours: " .. v)
                    end
                end
                return
            end
            local rk = type(k) == "string" and k:match("^rcon_(.+)$")
            if rk then
                db.rc[playerClass] = db.rc[playerClass] or {}
                db.rc[playerClass]["rc_" .. rk] = v
                return
            end
            local key = type(k) == "string" and k:match("^on_(.+)$")
            if key then db.on[key] = v else db[k] = v end
        end,
    })

    ns.CreateOptions({
        title = "Buff Notice",
        updateNotice = true,
        changes = {
            { "2.7.2", "Biome gear: 15 more biome items now glow and say so in their tooltip where they're boosted, among them Loop of Lingering Echoes and Phantomspeaker Mask (Haunted). They come from the same test server data as Hyjal Summit and The Barrow Deeps" },
            { "2.7.1", "Biome: Hyjal Summit and The Barrow Deeps now show their biomes, and so do 12 areas inside them. They come from the test server's game data, so they're marked \"(reported)\" until the live game confirms them" },
            { "2.7.0", "Buff Notice now has priority over What Biome: with both installed, Buff Notice keeps the biome line, the glow and the tooltip line, and What Biome (1.2.0 or newer) switches itself off",
                       "Settings: the glow and tooltip options have their own Biome gear section, under Biome" },
            { "2.6.1", "Biome: Rusthowl's Worn Collar counts in Mount Hyjal, and The Undergrove in Hyjal Summit is back to \"not known yet\" (the one guide that gave it Marsh and Swamp no longer does)" },
            { "2.6.0", "Biome items boosted where you are now glow in your bags, bank and character window, and a biome item's tooltip says whether its bonus is active here (settings page, under Biome). What Biome does both instead when it's installed" },
            { "2.5.3", "Biome: three Hyjal Summit areas reported by one guide (The Rootspire Forest, The Undergrove Marsh, Southern Peaks Snowy) now show their biome, marked \"(reported)\" until the game's data confirms it" },
            { "2.5.2", "Where the biome isn't known yet (Hyjal Summit, The Barrow Deeps), the line says so and names the area you're in, like Verdant Labyrinth" },
            { "2.5.1", "Updating while the game is running no longer stops Buff Notice starting up: it asks you to restart the game to finish (2.5.0 added new files, which the game only loads when it starts)" },
            { "2.5.0", "Shows the biome you're in, so you know when biome gear gets its bonus. Move it anywhere and pick its font, size, outline and colours (settings page, under Biome)",
                       "Test shows the biome line too" },
            { "2.4.4", "Names under the icons no longer run into each other: raid consumables use short names (Str, Agi, AP, MH, OH), and every name stays within its own icon",
                       "Names have an outline so they read over any background, and stay solid while a missing icon pulses",
                       "Missing icons pulse together instead of out of step" },
            { "2.4.3", "Settings page in order, top to bottom: Your buffs, Raid consumables, Other consumables, Argent Dawn trinket, then Icons",
                       "Juju Power, Juju Might and R.O.I.D.S. get a box each under Raid consumables, marked optional (if you'd turned on the old switch, the ones for your class stay on)",
                       "A Show the reminder button for the Argent Dawn trinket" },
            { "2.4.2", "Preview raid consumables anywhere: the button under Raid consumables, or /bsn raid. It checks your real buffs, bags and weapons and the icons can be clicked, so you can try it before a raid. Test mode shows sample consumable icons too",
                       "Track consumables of your own: type the item's name under Raid consumables, or /bsn add and shift-click it. Untick the suggested ones to track only your own" },
            { "2.4.1", "Optional: also track Juju Power, Juju Might and R.O.I.D.S. (turn it on under Raid consumables). A click uses a Juju on you, whatever you're targeting" },
            { "2.4.0", "Raid consumables: in raids, an icon for each consumable your class uses that you're missing or that has under 5 minutes left (flask, the elixir for each stat, food, a stone or oil on each weapon), out of combat. Click one to use it from your bags",
                       "Each class gets a suggested set from the WoW Forever raid guides, including Forever's new elixirs (Grizzly, Phalanx, Greater Cleric's, Greater Mageblood, Nature Power, the Owl, the Natural flasks). Pick your own under Raid consumables. Dungeons too if you like" },
            { "2.3.2", "Just the icons if you like: turn off \"Show the buff's name under each icon\" (thanks Blesito)",
                       "The icons now sit under the game's windows (bags, character, map) instead of on top of them. \"Draw the icons above the game's windows\" puts them back on top" },
            { "2.3.1", "Click to cast never tries a buff you can't cast yourself (another paladin's Blessing of Kings, another mage's Arcane Brilliance): it casts your own instead" },
            { "2.3.0", "Click an icon to cast the buff that's missing, or to use your Cozy Sleeping Bag (out of combat)",
                       "While levelling: reminders for the XP buffs, Well Fed and the sleeping bag's Well Rested (if you carry one)",
                       "Both can be turned off on this page" },
            { "2.2.0", "Entering Scholomance or Stratholme without an Argent Dawn Commission, Seal of the Dawn or Rune of the Dawn on, a box reminds you, with a button to put it on",
                       "Entering any other dungeon or raid with one still on, a box warns you, with a button to put your old trinket back",
                       "Both can be dismissed, show once a visit, and can be turned off on this page (/bsn argent tests them)" },
            { "2.1.0", "Battle Shout works again: 2.0.0 only checked rank 1 of each buff, so higher ranks were missed",
                       "A sweep on the icon as a buff runs out, and this page shows which of your buffs it's watching",
                       "Tidier settings page" },
            { "2.0.1", "Food and flask checks no longer give up when the game hides one of your other buffs in combat" },
            { "2.0.0", "Now for every class: Arcane Intellect, Fortitude, Mark of the Wild, Blessings, armors, Aspects, poisons and more",
                       "Counts party and raid members missing your group buffs",
                       "Optional food and flask check in dungeons and raids. Renamed from Battle Shout Notice" },
            { "1.3.1", "This What's new list" },
            { "1.3.0", "Tells you when a newer version is out" },
        },
        icon = "Interface\\Icons\\Spell_Holy_WordFortitude",
        about = "Reminds you when your buffs are missing or running out",
        credit = "Created by Miff, supported by Claude",
        slash = "/bsn",
        db = proxy,
        onChange = function()
            ApplyLayout(); Update()
            if ns.biomeText then ns.biomeText:Update() end
            if ns.biomeGlow then ns.biomeGlow:Refresh() end
        end,
        controls = controls,
    })
end

function BattleShoutReminder_OnAddonCompartmentClick()
    if ns.OpenOptions then ns.OpenOptions() end
end

SLASH_BATTLESHOUTREMINDER1 = "/bsn"
SLASH_BATTLESHOUTREMINDER2 = "/bsr"
SLASH_BATTLESHOUTREMINDER3 = "/buffnotice"
SlashCmdList.BATTLESHOUTREMINDER = function(msg)
    local cmd, val = (msg or ""):lower():match("^(%S*)%s*(.-)$")
    local n = tonumber(val)
    local rawVal = (msg or ""):match("^%S*%s*(.-)$") or "" -- as typed (item names and links)

    if cmd == "" then
        ns.OpenOptions()
        return
    elseif cmd == "unlock" or cmd == "move" then
        SetUnlocked(true)
        Print("drag the icons where you want them, then /bsn lock")
    elseif cmd == "lock" then
        SetUnlocked(false)
        Print("locked")
    elseif cmd == "argent" then
        if val == "on" or val == "off" then
            db.argent = val == "on"
            Print("Argent Dawn trinket reminders " .. val)
        elseif ns.TestArgent then
            ns.TestArgent()
        end
    elseif cmd == "biome" and not ns.biomeText then
        Print("restart the game (not just /reload) to finish updating; the biome line needs files the game only loads when it starts.")
    elseif cmd == "biome" then
        local t = ns.biomeText
        if val == "move" or val == "unlock" then t:SetMoving(true); Print("drag the biome text where you want it, then /bsn biome lock")
        elseif val == "lock" then t:SetMoving(false); Print("biome text locked")
        elseif val == "reset" then t:Reset(); Print("biome text back in its default spot")
        else
            db.biomeShow = not db.biomeShow
            t:Update()
            Print("biome text " .. (db.biomeShow and "on" or "off"))
        end
    elseif cmd == "test" then
        SetTest(not testMode)
        Print("test icons " .. (testMode and "on" or "off"))
    elseif cmd == "time" and n then
        db.threshold = n
        Print("short buffs show when " .. n .. " seconds or fewer are left")
    elseif cmd == "size" and n then
        db.size = n
        Print("icon size " .. n)
    elseif cmd == "sound" then
        db.sound = not db.sound
        Print("sound " .. (db.sound and "on" or "off"))
    elseif cmd == "reset" then
        db.point = { unpack(defaults.point) }
        ApplyLayout()
        Print("position reset")
    elseif cmd == "raid" then
        ns.SetRaidPreview(not raidPreview)
        Print(raidPreview and "raid consumables preview on: what you'd see in a raid right now (out of combat). /bsn raid again to stop."
            or "raid consumables preview off.")
    elseif cmd == "add" then
        local done, why = ns.AddConsume(rawVal)
        if done then Print("now tracking " .. done .. " in raids."); Rebuild()
        elseif why == "already" then Print("already tracking that.")
        else Print("/bsn add <item name>, or /bsn add and shift-click the item") end
    elseif cmd == "remove" then
        local done = ns.RemoveConsume(rawVal)
        if done then Print("stopped tracking " .. done .. "."); Rebuild()
        else Print("not one of yours. /bsn consumes lists them.") end
    elseif cmd == "consumes" then
        local list = db.customConsumes[playerClass] or {}
        local on = {}
        for _, c in ipairs(ns.RAID_CONSUMES) do if RaidOn(c) then on[#on + 1] = c.label end end
        Print("raid consumables " .. (db.raidConsumes and "on" or "off") .. ": " .. (#on > 0 and table.concat(on, ", ") or "none of the suggested ones"))
        for i, name in ipairs(list) do Print(i .. ". " .. name .. " (yours)") end
    elseif cmd == "list" then
        local names, cant = {}, {}
        for _, b in ipairs(buffs) do
            if not b.consumable and not b.raid then names[#names + 1] = b.label:gsub("!$", "") .. (Enabled(b) and "" or " (off)") end
        end
        for _, b in ipairs(ns.CLASS_BUFFS[playerClass] or {}) do
            if not KnowsBuff(b) then cant[#cant + 1] = b.label:gsub("!$", "") end
        end
        Print(#names > 0 and ("watching: " .. table.concat(names, ", ")) or "no class buffs to watch on this character.")
        if #cant > 0 then Print("not learned yet: " .. table.concat(cant, ", ")) end
    else
        Print("v" .. ns.version .. " commands (or just /bsn for the settings page):")
        Print("/bsn unlock, /bsn lock - move the icons")
        Print("/bsn test - show test icons")
        Print("/bsn raid - preview your raid consumables here (clickable)")
        Print("/bsn add <item>, /bsn remove <number> - track consumables of your own, /bsn consumes lists them")
        Print("/bsn list - the buffs it watches for you")
        Print("/bsn time <n> - short buffs: warn with this many seconds left (now " .. db.threshold .. ")")
        Print("/bsn size <n> - icon size (now " .. db.size .. ")")
        Print("/bsn sound - sound when a buff drops off in combat (now " .. (db.sound and "on" or "off") .. ")")
        Print("/bsn reset - put the icons back in the default spot")
        Print("/bsn biome - the biome line on or off, /bsn biome move|lock|reset")
        Print("/bsn argent - test the Argent Dawn trinket boxes, /bsn argent on|off (now " .. (db.argent and "on" or "off") .. ")")
    end
    Update()
    if ns.RefreshOptions then ns.RefreshOptions() end
end
