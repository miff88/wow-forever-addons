-- Loot the Real (WoW Forever)
-- Tarnished Undermine Reals drop from the bosses of the level 55+ dungeons, and every
-- player loots their own from the corpse. This reminds you when you've killed a boss
-- and walked off without it: a banner and a sound, again when you pull the next boss,
-- and a list in chat if you leave the dungeon without them.

local ADDON_NAME, ns = ...

local REAL = "undermine real" -- "Tarnished Undermine Real"

-- dungeons whose bosses drop Reals. Any other dungeon where one drops is learned and
-- added (db.learned), so Forever's new ones and raids are picked up as you go.
local REAL_DUNGEONS = {
    ["blackrock depths"] = true,
    ["blackrock spire"] = true,
    ["lower blackrock spire"] = true,
    ["upper blackrock spire"] = true,
    ["dire maul"] = true,
    ["scholomance"] = true,
    ["stratholme"] = true,
}

local defaults = {
    updateNotice = true,   -- "a newer version is out" chat notice (VersionCheck.lua)
    enabled = true,
    sound = true,
    soundChoice = "raid",  -- one of ns.SOUNDS, or "custom" for your own file
    soundFile = "real.ogg", -- your own file, in Interface\\AddOns\\LootTheReal\\Sounds
    effects = "all",       -- "all" (pop in, glow, shine), "glow", or "none" (a simple pulse)
    scale = 1,             -- banner size
    delay = 0,             -- seconds after a kill before the reminder (0 = the moment it dies)
    hideAfter = 60,        -- seconds before the banner goes away by itself (0 = it stays)
    onPull = true,         -- remind again when you pull the next boss
    onLeave = true,        -- list missed Reals in chat when you leave
    everyDungeon = false,  -- remind in every dungeon at level 55+, not just the known ones
    point = nil,           -- banner position
    learned = {},          -- [dungeon] = true: a Real dropped here
    looted = {},           -- [character] = { [boss] = daily reset it was looted in }
    realID = nil,          -- the Real's currency ID, once seen
    realIcon = nil,        -- its icon, as the loot window shows it
    bosses = {},           -- [boss] = "real" (seen a Real in its corpse) or how many times its corpse had none
}

local db
local pending = {}   -- [boss] = { since = GetTime(), at = dungeon, units = { [creature ID] = name }, reminded = true }
local order = {}     -- bosses in kill order
local lootHadReal, lootBoss = false, nil
local inCombat = false

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Loot the Real:|r " .. msg)
end

local function Lower(s)
    if type(s) ~= "string" or IsSecret(s) then return nil end
    return s:lower()
end

local function CharKey()
    local name, realm = UnitFullName and UnitFullName("player")
    if not name or IsSecret(name) then name = UnitName("player") end
    return tostring(name) .. "-" .. tostring(realm or (GetRealmName and GetRealmName()) or "")
end

-- one key per daily reset: Reals drop once a day per boss
local function ResetKey()
    local left = C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset and C_DateAndTime.GetSecondsUntilDailyReset()
    if not left or IsSecret(left) then left = 0 end
    return math.floor((time() + left) / 3600 + 0.5)
end

---------------------------------------------------------------------------
-- The Real currency
---------------------------------------------------------------------------
local function CurrencyInfo(id)
    if not (id and C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo) then return nil end
    local ok, info = pcall(C_CurrencyInfo.GetCurrencyInfo, id)
    if ok and type(info) == "table" and not IsSecret(info) then return info end
end

local function IsRealName(name)
    local n = Lower(name)
    return n and n:find(REAL, 1, true) ~= nil
end

-- is this currency ID really the Undermine Real? (an ID picked up from the loot window
-- can be something else on this client, which left the banner's icon blank)
local function IsRealCurrency(id)
    if type(id) ~= "number" or IsSecret(id) or id <= 0 then return false end
    local info = CurrencyInfo(id)
    return info ~= nil and not IsSecret(info.name) and IsRealName(info.name)
end

-- the Real's currency ID: remembered once seen, otherwise looked for in your currency list
local checkedID -- the remembered ID has been checked this session
local function RealID()
    if db.realID and not checkedID then
        checkedID = true
        if not IsRealCurrency(db.realID) then db.realID = nil end
    end
    if db.realID then return db.realID end
    if C_CurrencyInfo and C_CurrencyInfo.GetCurrencyListSize and C_CurrencyInfo.GetCurrencyListInfo then
        local okN, n = pcall(C_CurrencyInfo.GetCurrencyListSize)
        if okN and type(n) == "number" and not IsSecret(n) then
            for i = 1, n do
                local ok, info = pcall(C_CurrencyInfo.GetCurrencyListInfo, i)
                if ok and type(info) == "table" and not info.isHeader and IsRealName(info.name) then
                    local okL, link = pcall(C_CurrencyInfo.GetCurrencyListLink, i)
                    local id = okL and type(link) == "string" and tonumber(link:match("currency:(%d+)"))
                    if id then db.realID = id; return id end
                end
            end
        end
    end
end

-- how many you have and the most you can hold (nil if it can't tell)
local function RealCount()
    local info = CurrencyInfo(RealID())
    if not info then return nil end
    local q, max = info.quantity, info.maxQuantity
    if IsSecret(q) then return nil end
    if IsSecret(max) then max = nil end
    return q, max
end

local function Capped()
    local q, max = RealCount()
    return q and max and max > 0 and q >= max
end

---------------------------------------------------------------------------
-- Where you are
---------------------------------------------------------------------------
local function Dungeon()
    if not GetInstanceInfo then return nil end
    local name, kind = GetInstanceInfo()
    if IsSecret(name) or (kind ~= "party" and kind ~= "raid") then return nil end
    return Lower(name)
end

local function RealDungeon(at)
    if not at then return false end
    if REAL_DUNGEONS[at] or db.learned[at] then return true end
    -- "Dire Maul - East", "Stratholme - Service Gate" and the like
    for name in pairs(REAL_DUNGEONS) do
        if at:sub(1, #name) == name then return true end
    end
    if db.everyDungeon then
        local level = UnitLevel("player")
        return not IsSecret(level) and level >= 55
    end
    return false
end
ns.RealDungeon = RealDungeon

local function LootedToday(boss)
    local mine = db.looted[CharKey()]
    return mine and mine[boss] == ResetKey()
end

local function MarkLooted(boss)
    local key = CharKey()
    db.looted[key] = db.looted[key] or {}
    db.looted[key][boss] = ResetKey()
end

---------------------------------------------------------------------------
-- Sounds: the game's own, or a file of yours
---------------------------------------------------------------------------
ns.SOUNDS = {
    { value = "raid",      label = "Raid warning",       kit = "RAID_WARNING",                 id = 8959 },
    { value = "ready",     label = "Ready check",        kit = "READY_CHECK",                  id = 8960 },
    { value = "alarm",     label = "Alarm clock",        kit = "ALARM_CLOCK_WARNING_3",        id = 12889 },
    { value = "coins",     label = "Coins",              kit = "LOOT_WINDOW_COIN_SOUND",       id = 120 },
    { value = "epic",      label = "Epic loot",          kit = "UI_EPICLOOT_TOAST",            id = 31578 },
    { value = "legendary", label = "Legendary loot",     kit = "UI_LEGENDARY_LOOT_TOAST",      id = 63971 },
    { value = "boss",      label = "Boss whisper",       kit = "UI_RAID_BOSS_WHISPER_WARNING", id = 37666 },
    { value = "queue",     label = "Queue pop",          kit = "PVP_THROUGH_QUEUE",            id = 8459 },
    { value = "whisper",   label = "Whisper",            kit = "TELL_MESSAGE",                 id = 3081 },
    { value = "custom",    label = "My own sound file" },
}
local SOUND_DIR = "Interface\\AddOns\\LootTheReal\\Sounds\\"

-- a file name on its own lives in the addon's Sounds folder; a full path is used as it is
local function SoundPath(file)
    file = tostring(file or ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("/", "\\")
    if file == "" then return nil end
    if not file:find("\\", 1, true) then file = SOUND_DIR .. file end
    if not file:lower():find("%.ogg$") and not file:lower():find("%.mp3$") then file = file .. ".ogg" end
    return file
end
ns.SoundPath = SoundPath

local function PlayReminderSound()
    if not db.sound then return end
    if db.soundChoice == "custom" then
        local path = SoundPath(db.soundFile)
        local ok, played = false, false
        if path and PlaySoundFile then ok, played = pcall(PlaySoundFile, path, "Master") end
        if ok and played then return end
        -- the file isn't there (or the game was started before it was added): fall back
    end
    for _, s in ipairs(ns.SOUNDS) do
        if s.value == db.soundChoice and s.id then
            local id = SOUNDKIT and SOUNDKIT[s.kit] or s.id
            if PlaySound then pcall(PlaySound, id, "Master") end
            return
        end
    end
    if PlaySound then pcall(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master") end
end
ns.PlayReminderSound = PlayReminderSound

---------------------------------------------------------------------------
-- The banner: pops in, glows and shines
---------------------------------------------------------------------------
local banner = CreateFrame("Button", "LootTheRealBanner", UIParent)
banner:SetSize(520, 64)
banner:SetFrameStrata("HIGH")
banner:SetMovable(true)
banner:SetClampedToScreen(true)
banner:RegisterForDrag("LeftButton")
banner:Hide()

-- the panel: dark, fading out at the ends, with gold trim top and bottom
banner.bg = banner:CreateTexture(nil, "BACKGROUND")
banner.bg:SetAllPoints()
banner.bg:SetColorTexture(0, 0, 0, 0.7)
banner.trimTop = banner:CreateTexture(nil, "BORDER")
banner.trimTop:SetPoint("TOPLEFT"); banner.trimTop:SetPoint("TOPRIGHT"); banner.trimTop:SetHeight(2)
banner.trimTop:SetColorTexture(1, 0.78, 0.2, 0.9)
banner.trimBottom = banner:CreateTexture(nil, "BORDER")
banner.trimBottom:SetPoint("BOTTOMLEFT"); banner.trimBottom:SetPoint("BOTTOMRIGHT"); banner.trimBottom:SetHeight(2)
banner.trimBottom:SetColorTexture(1, 0.78, 0.2, 0.9)
if banner.bg.SetGradient and CreateColor then
    pcall(banner.trimTop.SetGradient, banner.trimTop, "HORIZONTAL", CreateColor(1, 0.78, 0.2, 0), CreateColor(1, 0.85, 0.3, 1))
end

-- the coin, with a glow behind it
banner.glow = banner:CreateTexture(nil, "ARTWORK", nil, 1)
banner.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
banner.glow:SetBlendMode("ADD")
banner.glow:SetVertexColor(1, 0.8, 0.25)
banner.glow:SetSize(92, 92)
banner.icon = banner:CreateTexture(nil, "ARTWORK", nil, 2)
banner.icon:SetSize(44, 44)
banner.icon:SetPoint("LEFT", banner, "LEFT", 12, 0)
banner.icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_17")
banner.glow:SetPoint("CENTER", banner.icon, "CENTER")

banner.text = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
banner.text:SetPoint("LEFT", banner, "LEFT", 70, 4) -- not on the coin, so it stays put while the coin bobs
banner.text:SetJustifyH("LEFT")
banner.text:SetWordWrap(false)
banner.text:SetTextColor(1, 0.84, 0.15)
banner.text:SetShadowColor(0, 0, 0, 1)
banner.text:SetShadowOffset(2, -2)
do
    local font, size = banner.text:GetFont()
    if font then pcall(banner.text.SetFont, banner.text, font, math.max(size or 0, 24), "OUTLINE") end
end
banner.sub = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
banner.sub:SetPoint("TOPLEFT", banner.text, "BOTTOMLEFT", 0, -3)
banner.sub:SetText("|cff999999click to dismiss|r")

-- a band of light that sweeps across now and then
banner.shine = banner:CreateTexture(nil, "OVERLAY", nil, 2)
banner.shine:SetColorTexture(1, 1, 1, 0.35)
banner.shine:SetBlendMode("ADD")
banner.shine:SetSize(36, 64)
banner.shine:SetPoint("LEFT", banner, "LEFT", 0, 0)
if banner.shine.SetGradient and CreateColor then
    pcall(banner.shine.SetGradient, banner.shine, "HORIZONTAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, 0.45))
end
banner.shine:Hide()

-- animations: pop in, glow pulse (the coin bob and shine sweep are below)
banner.pop = banner:CreateAnimationGroup()
do
    local grow = banner.pop:CreateAnimation("Scale")
    if grow.SetScaleFrom then grow:SetScaleFrom(1.5, 1.5); grow:SetScaleTo(1, 1) else grow:SetFromScale(1.5, 1.5); grow:SetToScale(1, 1) end
    grow:SetDuration(0.25)
    grow:SetSmoothing("OUT")
    local fade = banner.pop:CreateAnimation("Alpha")
    fade:SetFromAlpha(0)
    fade:SetToAlpha(1)
    fade:SetDuration(0.2)
end
banner.glowPulse = banner.glow:CreateAnimationGroup()
banner.glowPulse:SetLooping("BOUNCE")
do
    local a = banner.glowPulse:CreateAnimation("Alpha")
    a:SetFromAlpha(1)
    a:SetToAlpha(0.2)
    a:SetDuration(0.6)
end
-- The coin's bob and the light sweep are moved by hand each frame rather than with
-- Translation animations: on a texture, this client sent the coin flying off the screen.
local BOB_HEIGHT, BOB_TIME = 5, 1.2           -- up and back down again
local SWEEP_TIME, SWEEP_PAUSE = 0.9, 1.6
local fxTime, bobbing, sweeping = 0, false, false

local function Smooth(x) return x * x * (3 - 2 * x) end

local function PlaceIcon(y)
    banner.icon:ClearAllPoints()
    banner.icon:SetPoint("LEFT", banner, "LEFT", 12, y or 0)
end

local hideLeft  -- seconds until the banner goes away by itself (nil = it stays)
banner:SetScript("OnUpdate", function(self, elapsed)
    if hideLeft then
        hideLeft = hideLeft - (elapsed or 0)
        if hideLeft <= 0 then
            hideLeft = nil
            ns.HideBanner() -- still waiting to be looted: the next pull and leaving bring it up again
            return
        end
    end
    if not (bobbing or sweeping) then return end
    fxTime = fxTime + (elapsed or 0)
    if bobbing then
        PlaceIcon(BOB_HEIGHT * (1 - math.cos(2 * math.pi * fxTime / BOB_TIME)) / 2)
    end
    if sweeping then
        local t = fxTime % (SWEEP_TIME + SWEEP_PAUSE)
        if t < SWEEP_TIME then
            local w = self:GetWidth()
            if type(w) ~= "number" or IsSecret(w) then w = 520 end
            banner.shine:ClearAllPoints()
            banner.shine:SetPoint("LEFT", self, "LEFT", Smooth(t / SWEEP_TIME) * (w - 36), 0)
            banner.shine:Show()
        else
            banner.shine:Hide()
        end
    end
end)

-- the plain style: the whole banner pulses
banner.pulse = banner:CreateAnimationGroup()
banner.pulse:SetLooping("BOUNCE")
do
    local a = banner.pulse:CreateAnimation("Alpha")
    a:SetFromAlpha(1)
    a:SetToAlpha(0.45)
    a:SetDuration(0.5)
end
ns.banner = banner

local function StopEffects()
    for _, g in ipairs({ banner.pop, banner.glowPulse, banner.pulse }) do g:Stop() end
    bobbing, sweeping = false, false
    PlaceIcon(0)
    banner.shine:Hide()
end

local function StartEffects(fresh)
    StopEffects()
    local fx = db.effects or "all"
    banner.glow:SetShown(fx ~= "none")
    if fx == "none" then
        banner.pulse:Play()
        return
    end
    banner.glowPulse:Play()
    if fx == "all" then
        if fresh then banner.pop:Play() end
        fxTime, bobbing, sweeping = 0, true, true
        banner.shine:ClearAllPoints()
        banner.shine:SetPoint("LEFT", banner, "LEFT", 0, 0)
        banner.shine:Show()
    end
end

-- fit the banner to the text, so it never wraps
local function Fit()
    local w = banner.text:GetStringWidth()
    if type(w) ~= "number" or IsSecret(w) or w <= 0 then w = 420 end
    banner:SetWidth(math.max(320, w + 90))
    banner:SetScale(db and db.scale or 1)
end

local moving = false
banner:SetScript("OnDragStart", function(self) if moving then self:StartMoving() end end)
banner:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db.point = { p, rp, x, y }
end)
-- dismissing it means "I know": those bosses aren't brought up again this run
banner:SetScript("OnClick", function(self)
    if moving then return end
    StopEffects()
    self:Hide()
    wipe(pending)
    wipe(order)
end)

local function Place()
    banner:ClearAllPoints()
    local p = db and db.point
    if p then banner:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else banner:SetPoint("TOP", UIParent, "TOP", 0, -170) end
end

-- the Real's own icon: as the loot window showed it, then as your currency list has it,
-- then a plain coin. Each is only kept if the game could actually load it.
local COIN = "Interface\\Icons\\INV_Misc_Coin_17"
local iconUsed = "coin"
local function SetIcon()
    local info = db and CurrencyInfo(RealID())
    local tries = {
        { db and db.realIcon, "loot window" },
        { info and not IsSecret(info.iconFileID) and info.iconFileID, "currency" },
    }
    for _, t in ipairs(tries) do
        local file = t[1]
        if file and file ~= 0 and file ~= "" then
            local ok, loaded = pcall(banner.icon.SetTexture, banner.icon, file)
            if ok and loaded ~= false then iconUsed = t[2]; return end
        end
    end
    banner.icon:SetTexture(COIN)
    iconUsed = "coin"
end

local function Show(text, noisy, force)
    if not db or (not db.enabled and not force) then return end
    SetIcon()
    local fresh = not banner:IsShown() or banner.text:GetText() ~= text
    banner.text:SetText(text)
    Fit()
    banner:Show()
    banner:SetAlpha(1)
    hideLeft = (db.hideAfter or 0) > 0 and db.hideAfter or nil
    StartEffects(fresh)
    if noisy then PlayReminderSound() end
end
ns.Show = Show

local function HideBanner()
    if moving then return end
    StopEffects()
    banner:Hide()
end
ns.HideBanner = HideBanner

-- the reminder for whatever's still waiting
local function Remind(noisy)
    local names = {}
    for _, boss in ipairs(order) do
        if pending[boss] then
            names[#names + 1] = boss
            pending[boss].reminded = true
        end
    end
    if #names == 0 then HideBanner() return end
    if #names == 1 then
        Show("Loot the Undermine Real from " .. names[1] .. "!", noisy)
    else
        Show("Loot the Undermine Reals: " .. table.concat(names, ", ") .. "!", noisy)
    end
end
ns.Remind = Remind

local function Clear(boss)
    if pending[boss] then pending[boss] = nil end
    for i = #order, 1, -1 do
        if order[i] == boss then table.remove(order, i) end
    end
    if banner:IsShown() and not moving then Remind(false) end
end

---------------------------------------------------------------------------
-- What happens
---------------------------------------------------------------------------
-- a boss whose corpse has had no Real in it on two different runs, and never had one
local function NoReal(boss)
    local v = db.bosses[boss]
    return type(v) == "number" and v >= 2
end

-- the creatures to look for in the loot: the fight's own boss if one has its name, otherwise
-- every boss in it (a fight can be named differently from the bosses in it)
local function BossUnits(boss, status)
    if type(status) ~= "table" or IsSecret(status) then return nil end
    local all, same = {}, {}
    for _, u in ipairs(status) do
        local id, name = u.creatureID, u.creatureName
        if IsSecret(name) then name = nil end
        if type(id) == "number" and not IsSecret(id) and id > 0 then
            all[id] = name or true
            if name and Lower(name) == Lower(boss) then same[id] = name end
        end
    end
    if next(same) then return same end
    return next(all) and all or nil
end

local function BossDown(boss, status)
    if not db.enabled or type(boss) ~= "string" or IsSecret(boss) then return end
    local at = Dungeon()
    if not RealDungeon(at) then return end
    if LootedToday(boss) then return end -- already had this boss's Real today
    if NoReal(boss) then return end -- its corpse had no Real, twice: a mini boss
    if Capped() then
        Print("you're at the Real cap, so there's nothing to loot. Spend some at Pix Xizzix in Booty Bay.")
        return
    end
    -- you've moved on from the last one: stop reminding about it, it was probably a mini boss
    -- with no Real. A boss known to drop one stays on the reminder.
    for i = #order, 1, -1 do
        local old = order[i]
        if db.bosses[old] ~= "real" then
            pending[old] = nil
            table.remove(order, i)
        end
    end
    pending[boss] = { since = GetTime(), at = at, units = BossUnits(boss, status) }
    order[#order + 1] = boss
    if (db.delay or 0) <= 0 then
        Remind(true) -- the moment it dies; it goes away again when you loot the Real
    else
        -- or give auto-loot and quick looters a moment first
        C_Timer.After(db.delay, function()
            if pending[boss] and not inCombat then Remind(true) end
        end)
    end
end
ns.BossDown = BossDown

-- a Real came in: it's from the newest boss still waiting (or the corpse that's open)
local function GotReal()
    local at = Dungeon()
    if at and not REAL_DUNGEONS[at] and not db.learned[at] then
        db.learned[at] = true
        local shown = GetInstanceInfo and GetInstanceInfo()
        if not shown or IsSecret(shown) then shown = at end
        Print(("Reals drop in %s too: it'll remind you there from now on."):format(shown))
    end
    if lootBoss and pending[lootBoss] then db.bosses[lootBoss] = "real" end
    local boss = (lootBoss and pending[lootBoss] and lootBoss) or order[#order]
    if boss then
        MarkLooted(boss)
        Clear(boss)
    end
end
ns.GotReal = GotReal

-- what's in the loot window
local function ScanLoot()
    lootHadReal = false
    if not GetNumLootItems then return end
    for i = 1, GetNumLootItems() do
        local ok, icon, name, _, currencyID = pcall(GetLootSlotInfo, i)
        if ok then
            local real = IsRealName(name)
                or (currencyID and not IsSecret(currencyID) and db.realID and currencyID == db.realID)
            if real then
                lootHadReal = true
                if not db.realID and IsRealCurrency(currencyID) then db.realID = currencyID end
                if icon and not IsSecret(icon) and (type(icon) == "number" or type(icon) == "string") then
                    db.realIcon = icon
                end
            end
        end
    end
end

-- "Creature-0-5-329-1-10440-0000ABCDEF" -> 10440
local function CreatureID(guid)
    if type(guid) ~= "string" or IsSecret(guid) then return nil end
    local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

-- the creatures the open loot came from (nil if the game doesn't say)
local function LootSources()
    if not (GetLootSourceInfo and GetNumLootItems) then return nil end
    local ids
    for i = 1, GetNumLootItems() do
        local got = { pcall(GetLootSourceInfo, i) } -- ok, guid, amount, guid, amount...
        if got[1] then
            for k = 2, #got, 2 do
                local id = CreatureID(got[k])
                if id then ids = ids or {}; ids[id] = true end
            end
        end
    end
    return ids
end

-- the corpse you're looting, if it's one of the bosses waiting, and its creature ID if known:
-- by where the loot came from, then by your target or the corpse under your mouse
local function LootingBoss()
    local sources = LootSources()
    if sources then
        for i = #order, 1, -1 do
            local p = pending[order[i]]
            for id in pairs(p and p.units or {}) do
                if sources[id] then return order[i], id end
            end
        end
    end
    for _, unit in ipairs({ "target", "mouseover", "softinteract" }) do
        if UnitExists(unit) and UnitIsDead(unit) then
            local name = UnitName(unit)
            if IsSecret(name) then name = nil end
            local okID, guid = pcall(UnitGUID, unit)
            local unitID = okID and CreatureID(guid)
            for i = #order, 1, -1 do
                local boss = order[i]
                local units = pending[boss] and pending[boss].units
                -- the loot says it came from something else: not this boss's corpse
                if pending[boss] and not (sources and units) then
                    if units and unitID and units[unitID] then return boss, unitID end
                    if name then
                        if name == boss then return boss end
                        for id, n in pairs(units or {}) do if n == name then return boss, id end end
                    end
                end
            end
        end
    end
end

-- that corpse had no Real. In a fight with several bosses, any of the others might still have it
local function NothingIn(boss, id)
    local units = pending[boss] and pending[boss].units
    if units and id then
        units[id] = nil
        if next(units) then return false end
    end
    return true
end

local function LeftDungeon()
    local missed = {}
    for _, b in ipairs(order) do missed[#missed + 1] = b end
    wipe(pending)
    wipe(order)
    HideBanner()
    if #missed > 0 and db.onLeave then
        Print("|cffff6666you left without the Undermine Real from:|r " .. table.concat(missed, ", "))
    end
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
for _, e in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "ENCOUNTER_START", "ENCOUNTER_END", "CURRENCY_DISPLAY_UPDATE",
                     "LOOT_OPENED", "LOOT_CLOSED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
                     "PLAYER_ENTERING_WORLD" }) do
    pcall(ev.RegisterEvent, ev, e)
end

ev:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON_NAME then return end
        LootTheRealDB = LootTheRealDB or {}
        for k, v in pairs(defaults) do
            if LootTheRealDB[k] == nil then
                LootTheRealDB[k] = type(v) == "table" and {} or v
            end
        end
        db = LootTheRealDB
        ns.db = db
        -- 1.0.1: the reminder pops up as the boss dies (1.0.0 waited 8 seconds by default)
        if not db.delayFromKill then
            if db.delay == 8 then db.delay = 0 end
            db.delayFromKill = true
        end
        if ns.StartVersionCheck then ns.StartVersionCheck(db, "Loot the Real") end
        Place()
        ns.BuildOptions()
        -- the test versions were called "Real Reminder": with both installed, every reminder shows twice
        if C_AddOns and C_AddOns.IsAddOnLoaded then
            local okOld, old = pcall(C_AddOns.IsAddOnLoaded, "RealReminder")
            if okOld and old then
                Print("you still have the old |cffffd100Real Reminder|r folder installed, so reminders show twice. "
                    .. "Delete Interface\\AddOns\\RealReminder (Loot the Real replaces it).")
            end
        end
        return
    end
    if not db then return end

    if event == "PLAYER_LOGIN" then
        RealID()
    elseif event == "ENCOUNTER_END" then
        local _, name, _, _, success, status = ...
        if success == 1 or success == true then BossDown(name, status) end
    elseif event == "ENCOUNTER_START" then
        inCombat = true
        if db.onPull and #order > 0 then Remind(true) end
    elseif event == "CURRENCY_DISPLAY_UPDATE" then
        local id, _, change = ...
        if not id or IsSecret(id) then return end
        if not db.realID then
            local info = CurrencyInfo(id)
            if info and IsRealName(info.name) then db.realID = id end
        end
        if id == db.realID and (change == nil or IsSecret(change) or change > 0) then GotReal() end
    elseif event == "LOOT_OPENED" then
        local lootID
        lootBoss, lootID = LootingBoss()
        ScanLoot()
        if lootBoss then
            if lootHadReal then
                db.bosses[lootBoss] = "real"
            elseif NothingIn(lootBoss, lootID) then
                -- a boss's corpse with no Real in it: probably a mini boss. Twice (on different
                -- runs, in case a drop was just missing) and it's skipped from then on
                local v = db.bosses[lootBoss]
                if v ~= "real" then db.bosses[lootBoss] = (type(v) == "number" and v or 0) + 1 end
                Clear(lootBoss)
            end
        end
    elseif event == "LOOT_CLOSED" then
        local boss = lootBoss
        lootBoss = nil
        C_Timer.After(0.5, function()
            if boss and pending[boss] and lootHadReal then
                Show("You left the Undermine Real in " .. boss .. "'s loot!", true)
            end
        end)
    elseif event == "PLAYER_REGEN_DISABLED" then
        inCombat = true
    elseif event == "PLAYER_REGEN_ENABLED" then
        inCombat = false
        -- with a delay: a kill that happened in a longer fight gets its reminder once it's quiet
        if (db.delay or 0) > 0 then
            for _, p in pairs(pending) do
                if not p.reminded and GetTime() - p.since >= db.delay then Remind(true) break end
            end
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        local at = Dungeon()
        local waitingIn
        for _, p in pairs(pending) do waitingIn = p.at end
        if waitingIn and at ~= waitingIn then LeftDungeon() end
    end
end)

---------------------------------------------------------------------------
-- Settings page, minimap addon button, /real
---------------------------------------------------------------------------
function ns.BuildOptions()
    ns.CreateOptions({
        title = "Loot the Real",
        updateNotice = true,
        changes = {
            { "1.3.2", "The banner goes away more reliably once you've looted a boss with no Real: it knows the boss's corpse by its ID now, not only by the name of the fight",
                       "It also goes away by itself after a minute. You're still reminded on the next pull and when you leave. Set the time, or turn it off, in settings",
                       "With a delay set, the reminder no longer comes back after every fight" },
            { "1.3.1", "Test and Move work even with reminders turned off",
                       "Move turns into Lock while you're placing the banner, and there's a Reset position button" },
            { "1.3.0", "Mini bosses with no Real stop nagging: clicking the reminder away means it's not brought up again, and the next boss's kill replaces the last one's reminder instead of adding to it (a boss you've seen drop a Real stays on it)",
                       "Learns which bosses have no Real (their corpse was empty on two runs) and skips them from then on. /real status lists them, /real forget clears them",
                       "Notices the corpse you loot by mouse-over too, not just your target",
                       "So the list when you leave no longer names mini bosses you walked past" },
            { "1.2.2", "Fixed the coin flying off the screen a second after the reminder pops up. It still bobs, but stays in its box" },
            { "1.2.1", "Fixed the coin icon on the reminder showing as an empty box",
                       "/real status now says which currency it found and where the icon comes from" },
            { "1.2.0", "Now called Loot the Real (the same addon, new name). /real still works",
                       "If you had the test version called Real Reminder, delete its folder" },
            { "1.1.0", "A much more eye-catching banner: it pops in, the coin glows and bobs, light sweeps across it, the text is big and outlined on one line. Effects and size are in settings",
                       "Pick the sound: raid warning, ready check, alarm clock, coins, epic or legendary loot and more, or your own .ogg or .mp3 file" },
            { "1.0.1", "The reminder pops up the moment the boss dies (it goes away as soon as you loot the Real). Set a delay in settings if you'd rather it waited" },
            { "1.0.0", "Reminds you to loot the Tarnished Undermine Real from every dungeon boss: a banner and a sound after the kill, again when you pull the next boss, and a list in chat if you leave without them",
                       "Quiet when you're at the Real cap, when you've already had that boss's Real today, and when the corpse has no Real in it" },
        },
        icon = "Interface\\Icons\\INV_Misc_Coin_17",
        about = "Never walk past an Undermine Real",
        credit = "Created by Miff, supported by Claude",
        slash = "/real",
        db = db,
        onChange = function()
            if not db.enabled then HideBanner() end
            if banner:IsShown() then Fit(); StartEffects(false) end
        end,
        controls = {
            { type = "header", label = "Reminders" },
            { type = "check", key = "enabled", label = "Remind me to loot the Undermine Real" },
            { type = "check", key = "sound", label = "Play a sound with it" },
            { type = "dropdown", key = "soundChoice", label = "Sound", options = function()
                local out = {}
                for _, s in ipairs(ns.SOUNDS) do out[#out + 1] = { value = s.value, label = s.label } end
                return out
              end },
            { type = "text", key = "soundFile", label = "My own sound file (for \"My own sound file\")", default = "real.ogg",
              preview = function(text) return (SoundPath(text) or "") .. "  |cff999999(.ogg or .mp3; restart the game after adding a file)|r" end },
            { type = "button", label = "Play the sound", func = function()
                local was = db.sound
                db.sound = true
                PlayReminderSound()
                db.sound = was
              end },
            { type = "range", key = "delay", label = "Seconds after the kill before reminding (0 = as it dies)", min = 0, max = 30, step = 1 },
            { type = "range", key = "hideAfter", label = "Seconds before it goes away by itself (0 = it stays until you loot or click it)", min = 0, max = 300, step = 15 },
            { type = "check", key = "onPull", label = "Remind me again when I pull the next boss" },
            { type = "check", key = "onLeave", label = "List missed Reals in chat when I leave the dungeon" },
            { type = "check", key = "everyDungeon", label = "Remind in every dungeon at level 55+ (not just the ones known to drop Reals)" },
            { type = "info", height = 58, lines = function()
                local q, max = RealCount()
                local have = q and ("You have |cffffd100" .. q .. (max and max > 0 and (" / " .. max) or "") .. "|r Reals. ") or ""
                return have .. "|cff999999Known to drop them: Blackrock Depths, Blackrock Spire, Dire Maul, Scholomance, Stratholme. "
                    .. "Any other dungeon where one drops is added automatically.|r" end },
            { type = "header", label = "Banner, position and test" },
            { type = "dropdown", key = "effects", label = "Effects", options = function() return {
                { value = "all", label = "Pop in, glow and shine" },
                { value = "glow", label = "Glowing coin only" },
                { value = "none", label = "None (a simple pulse)" },
              } end },
            { type = "range", key = "scale", label = "Size", min = 0.6, max = 2, step = 0.1 },
            { type = "button", label = "Move the banner",
              dynamicLabel = function() return moving and "Lock the banner" or "Move the banner" end,
              func = function() SlashCmdList.LOOTTHEREAL(moving and "lock" or "move") end },
            { type = "button", label = "Reset position", func = function() SlashCmdList.LOOTTHEREAL("reset") end },
            { type = "button", label = "Test", func = function() SlashCmdList.LOOTTHEREAL("test") end },
            { type = "info", height = 30, lines = function()
                return "|cff999999Test shows the reminder with its effects and sound, even with reminders off. Click the banner to dismiss it, as you would in a dungeon.|r" end },
        },
    })
end

function LootTheReal_OnAddonCompartmentClick()
    if ns.OpenOptions then ns.OpenOptions() end
end

SLASH_LOOTTHEREAL1 = "/real"
SLASH_LOOTTHEREAL2 = "/lootthereal"
SlashCmdList.LOOTTHEREAL = function(msg)
    local cmd = (msg or ""):lower():match("^(%S*)")
    if cmd == "" then
        if ns.OpenOptions then ns.OpenOptions() end
        return
    elseif cmd == "test" then
        Show("Loot the Undermine Real from Baron Rivendare!", true, true)
    elseif cmd == "move" or cmd == "unlock" then
        moving = true
        banner:EnableMouse(true)
        Show("Drag me where you want me, then press Lock (or /real lock)", false, true)
        StopEffects()
    elseif cmd == "lock" then
        moving = false
        HideBanner()
        Print("banner locked")
    elseif cmd == "reset" then
        db.point = nil
        Place()
        Print("banner back in its spot")
    elseif cmd == "on" or cmd == "off" then
        db.enabled = cmd == "on"
        if not db.enabled then HideBanner() end
        Print(db.enabled and "reminders on" or "reminders off")
    elseif cmd == "forget" then
        local n = 0
        for boss, v in pairs(db.bosses) do
            if type(v) == "number" then
                if v >= 2 then n = n + 1 end
                db.bosses[boss] = nil
            end
        end
        Print(("forgot %d boss%s with no Real: they'll get reminders again"):format(n, n == 1 and "" or "es"))
    elseif cmd == "status" then
        local q, max = RealCount()
        Print("Reals: " .. (q and (q .. (max and max > 0 and (" / " .. max) or "")) or "not seen yet"))
        Print("waiting to be looted: " .. (#order > 0 and table.concat(order, ", ") or "none"))
        local mine, list = db.looted[CharKey()] or {}, {}
        for boss, key in pairs(mine) do if key == ResetKey() then list[#list + 1] = boss end end
        table.sort(list)
        Print("looted today: " .. (#list > 0 and table.concat(list, ", ") or "none"))
        local info = CurrencyInfo(RealID())
        SetIcon()
        local none = {}
        for boss in pairs(db.bosses) do if NoReal(boss) then none[#none + 1] = boss end end
        table.sort(none)
        Print("bosses with no Real (skipped): " .. (#none > 0 and table.concat(none, ", ") or "none yet")
            .. (#none > 0 and " (|cffffd100/real forget|r to clear)" or ""))
        Print(("currency: %s (%s), banner icon from: %s"):format(tostring(db.realID),
            info and not IsSecret(info.name) and tostring(info.name) or "not found", iconUsed))
    else
        Print("v" .. ns.version .. " commands (or just /real for the settings page):")
        Print("/real test - show the reminder (and play its sound)")
        Print("/real move, /real lock, /real reset - place the banner")
        Print("/real on | off - reminders (now " .. (db.enabled and "on" or "off") .. ")")
        Print("/real status - your Reals, what's waiting and what you've looted today")
        Print("/real forget - forget the bosses it's learned have no Real")
    end
    if ns.RefreshOptions then ns.RefreshOptions() end
end
