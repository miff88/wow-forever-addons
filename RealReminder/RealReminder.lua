-- Real Reminder (WoW Forever)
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
    delay = 0,             -- seconds after a kill before the reminder (0 = the moment it dies)
    onPull = true,         -- remind again when you pull the next boss
    onLeave = true,        -- list missed Reals in chat when you leave
    everyDungeon = false,  -- remind in every dungeon at level 55+, not just the known ones
    point = nil,           -- banner position
    learned = {},          -- [dungeon] = true: a Real dropped here
    looted = {},           -- [character] = { [boss] = daily reset it was looted in }
    realID = nil,          -- the Real's currency ID, once seen
}

local db
local pending = {}   -- [boss] = { since = GetTime(), at = dungeon }
local order = {}     -- bosses in kill order
local lootHadReal, lootBoss = false, nil
local inCombat = false

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Real Reminder:|r " .. msg)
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

-- the Real's currency ID: remembered once seen, otherwise looked for in your currency list
local function RealID()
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
-- The banner
---------------------------------------------------------------------------
local banner = CreateFrame("Button", "RealReminderBanner", UIParent)
banner:SetSize(520, 56)
banner:SetFrameStrata("HIGH")
banner:SetMovable(true)
banner:SetClampedToScreen(true)
banner:RegisterForDrag("LeftButton")
banner:Hide()
banner.icon = banner:CreateTexture(nil, "ARTWORK")
banner.icon:SetSize(40, 40)
banner.icon:SetPoint("LEFT", 4, 0)
banner.icon:SetTexture("Interface\\Icons\\INV_Misc_Coin_17")
banner.text = banner:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
banner.text:SetPoint("LEFT", banner.icon, "RIGHT", 10, 0)
banner.text:SetPoint("RIGHT", -4, 0)
banner.text:SetJustifyH("LEFT")
banner.text:SetTextColor(1, 0.82, 0.1)
banner.sub = banner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
banner.sub:SetPoint("TOPLEFT", banner.text, "BOTTOMLEFT", 0, -2)
banner.sub:SetText("|cff999999click to dismiss|r")
banner.pulse = banner:CreateAnimationGroup()
banner.pulse:SetLooping("BOUNCE")
do
    local a = banner.pulse:CreateAnimation("Alpha")
    a:SetFromAlpha(1)
    a:SetToAlpha(0.45)
    a:SetDuration(0.5)
end
ns.banner = banner

local moving = false
banner:SetScript("OnDragStart", function(self) if moving then self:StartMoving() end end)
banner:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    db.point = { p, rp, x, y }
end)
banner:SetScript("OnClick", function(self)
    if moving then return end
    self.pulse:Stop()
    self:Hide()
end)

local function Place()
    banner:ClearAllPoints()
    local p = db and db.point
    if p then banner:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else banner:SetPoint("TOP", UIParent, "TOP", 0, -170) end
end

local function SetIcon()
    local info = CurrencyInfo(db and RealID())
    if info and info.iconFileID and not IsSecret(info.iconFileID) then banner.icon:SetTexture(info.iconFileID) end
end

local function Show(text, noisy)
    if not db or not db.enabled then return end
    SetIcon()
    banner.text:SetText(text)
    banner:Show()
    banner:SetAlpha(1)
    if not banner.pulse:IsPlaying() then banner.pulse:Play() end
    if noisy and db.sound and PlaySound then
        pcall(PlaySound, SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master")
    end
end

local function HideBanner()
    if moving then return end
    banner.pulse:Stop()
    banner:Hide()
end

-- the reminder for whatever's still waiting
local function Remind(noisy)
    local names = {}
    for _, boss in ipairs(order) do
        if pending[boss] then names[#names + 1] = boss end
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
local function BossDown(boss)
    if not db.enabled or type(boss) ~= "string" or IsSecret(boss) then return end
    local at = Dungeon()
    if not RealDungeon(at) then return end
    if LootedToday(boss) then return end -- already had this boss's Real today
    if Capped() then
        Print("you're at the Real cap, so there's nothing to loot. Spend some at Pix Xizzix in Booty Bay.")
        return
    end
    pending[boss] = { since = GetTime(), at = at }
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
        local ok, _, name, _, currencyID = pcall(GetLootSlotInfo, i)
        if ok then
            if currencyID and not IsSecret(currencyID) and db.realID and currencyID == db.realID then
                lootHadReal = true
            elseif IsRealName(name) then
                lootHadReal = true
                if currencyID and not IsSecret(currencyID) then db.realID = currencyID end
            end
        end
    end
end

-- the corpse you're looting, if it's one of the bosses waiting
local function LootingBoss()
    if not (UnitExists("target") and UnitIsDead("target")) then return nil end
    local name = UnitName("target")
    if not name or IsSecret(name) then return nil end
    if pending[name] then return name end
end

local function LeftDungeon()
    if #order == 0 then return end
    if db.onLeave then
        Print("|cffff6666you left without the Undermine Real from:|r " .. table.concat(order, ", "))
    end
    wipe(pending)
    wipe(order)
    HideBanner()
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
        RealReminderDB = RealReminderDB or {}
        for k, v in pairs(defaults) do
            if RealReminderDB[k] == nil then
                RealReminderDB[k] = type(v) == "table" and {} or v
            end
        end
        db = RealReminderDB
        ns.db = db
        -- 1.0.1: the reminder pops up as the boss dies (1.0.0 waited 8 seconds by default)
        if not db.delayFromKill then
            if db.delay == 8 then db.delay = 0 end
            db.delayFromKill = true
        end
        if ns.StartVersionCheck then ns.StartVersionCheck(db, "Real Reminder") end
        Place()
        ns.BuildOptions()
        return
    end
    if not db then return end

    if event == "PLAYER_LOGIN" then
        RealID()
    elseif event == "ENCOUNTER_END" then
        local _, name, _, _, success = ...
        if success == 1 or success == true then BossDown(name) end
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
        lootBoss = LootingBoss()
        ScanLoot()
        -- a boss's corpse with no Real in it: nothing to remind about
        if lootBoss and not lootHadReal then Clear(lootBoss) end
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
                if GetTime() - p.since >= db.delay then Remind(true) break end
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
        title = "Real Reminder",
        updateNotice = true,
        changes = {
            { "1.0.1", "The reminder pops up the moment the boss dies (it goes away as soon as you loot the Real). Set a delay in settings if you'd rather it waited" },
            { "1.0.0", "Reminds you to loot the Tarnished Undermine Real from every dungeon boss: a banner and a sound after the kill, again when you pull the next boss, and a list in chat if you leave without them",
                       "Quiet when you're at the Real cap, when you've already had that boss's Real today, and when the corpse has no Real in it" },
        },
        icon = "Interface\\Icons\\INV_Misc_Coin_17",
        about = "Never walk past an Undermine Real",
        credit = "Created by Miff, supported by Claude",
        slash = "/real",
        db = db,
        onChange = function() if not db.enabled then HideBanner() end end,
        controls = {
            { type = "header", label = "Reminders" },
            { type = "check", key = "enabled", label = "Remind me to loot the Undermine Real" },
            { type = "check", key = "sound", label = "Play a sound with it" },
            { type = "range", key = "delay", label = "Seconds after the kill before reminding (0 = as it dies)", min = 0, max = 30, step = 1 },
            { type = "check", key = "onPull", label = "Remind me again when I pull the next boss" },
            { type = "check", key = "onLeave", label = "List missed Reals in chat when I leave the dungeon" },
            { type = "check", key = "everyDungeon", label = "Remind in every dungeon at level 55+ (not just the ones known to drop Reals)" },
            { type = "info", height = 58, lines = function()
                local q, max = RealCount()
                local have = q and ("You have |cffffd100" .. q .. (max and max > 0 and (" / " .. max) or "") .. "|r Reals. ") or ""
                return have .. "|cff999999Known to drop them: Blackrock Depths, Blackrock Spire, Dire Maul, Scholomance, Stratholme. "
                    .. "Any other dungeon where one drops is added automatically.|r" end },
            { type = "button", label = "Move the banner", func = function() SlashCmdList.REALREMINDER("move") end },
            { type = "button", label = "Test", func = function() SlashCmdList.REALREMINDER("test") end },
        },
    })
end

function RealReminder_OnAddonCompartmentClick()
    if ns.OpenOptions then ns.OpenOptions() end
end

SLASH_REALREMINDER1 = "/real"
SLASH_REALREMINDER2 = "/realreminder"
SlashCmdList.REALREMINDER = function(msg)
    local cmd = (msg or ""):lower():match("^(%S*)")
    if cmd == "" then
        if ns.OpenOptions then ns.OpenOptions() end
        return
    elseif cmd == "test" then
        Show("Loot the Undermine Real from Baron Rivendare!", true)
    elseif cmd == "move" or cmd == "unlock" then
        moving = true
        banner:EnableMouse(true)
        Show("Drag me where you want me, then /real lock", false)
        banner.pulse:Stop()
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
    elseif cmd == "status" then
        local q, max = RealCount()
        Print("Reals: " .. (q and (q .. (max and max > 0 and (" / " .. max) or "")) or "not seen yet"))
        Print("waiting to be looted: " .. (#order > 0 and table.concat(order, ", ") or "none"))
        local mine, list = db.looted[CharKey()] or {}, {}
        for boss, key in pairs(mine) do if key == ResetKey() then list[#list + 1] = boss end end
        table.sort(list)
        Print("looted today: " .. (#list > 0 and table.concat(list, ", ") or "none"))
    else
        Print("v" .. ns.version .. " commands (or just /real for the settings page):")
        Print("/real test - show the reminder")
        Print("/real move, /real lock, /real reset - place the banner")
        Print("/real on | off - reminders (now " .. (db.enabled and "on" or "off") .. ")")
        Print("/real status - your Reals, what's waiting and what you've looted today")
    end
    if ns.RefreshOptions then ns.RefreshOptions() end
end
