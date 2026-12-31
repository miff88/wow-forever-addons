-- Minimal WoW API mock: enough to load each addon, fire its load events, open the
-- settings page, press every control and run every slash command.
local addonDir, addonName = ...
local log = {}
local function note(s) log[#log + 1] = s end

-- generic widget: any unknown method is a no-op returning nil
local scripts = {}
REGIONS = {}
local function Widget(kind)
    local w = { _kind = kind, _shown = false, _checked = false, _text = "" }
    local mt = {}
    mt.__index = function(t, k)
        if type(k) ~= "string" or k:sub(1, 1) == "_" or k:sub(1, 1):match("%l") or k == "namePlateUnitToken" or k == "UnitFrame" then return nil end
        if k == "SetThumbTexture" then return function(self) self._thumb = self._thumb or Widget("texture") end end
        if k == "GetThumbTexture" then return function(self) self._thumb = self._thumb or Widget("texture"); return self._thumb end end
        if k == "SetMinMaxValues" then return function(self, a, b) self._min, self._max = a, b end end
        if k == "GetMinMaxValues" then return function(self) return self._min or 0, self._max or 0 end end
        if k == "SetValue" then return function(self, v) self._value = v; local f = scripts[self] and scripts[self].OnValueChanged; if f then f(self, v) end end end
        if k == "GetValue" then return function(self) return self._value or 0 end end
        if k == "SetHeight" then return function(self, h) self._h = h end end
        if k == "GetHeight" then return function(self) return self._h end end
        if k == "SetupMenu" then return function(self, fn)
            self._menu = fn
            -- like the game: build the menu straight away and ask which options are ticked
            local function sel(_, _, isSel) if type(isSel) == "function" then isSel() end end
            local r = setmetatable({ CreateRadio = sel, CreateCheckbox = sel }, { __index = function() return function() return setmetatable({}, getmetatable(self)) end end })
            fn(self, r)
        end end
        if k == "SetAttribute" then return function(self, a, v) self._attr = self._attr or {}; self._attr[a] = v end end
        if k == "GetAttribute" then return function(self, a) return self._attr and self._attr[a] end end
        if k == "IsVisible" then return function(self) return self._visible or self._shown end end
        if k == "SetShown" then return function(self, v) self._shown = v and true or false end end
        if k == "SetAlpha" then return function(self, v) self._alpha = v end end
        if k == "IsShown" then return function(self) return self._shown end end
        if k == "Show" then return function(self) self._shown = true; local s = scripts[self] and scripts[self].OnShow; if s then s(self) end end end
        if k == "Hide" then return function(self) self._shown = false end end
        if k == "SetScript" then return function(self, n, f) scripts[self] = scripts[self] or {}; scripts[self][n] = f end end
        if k == "GetScript" then return function(self, n) return scripts[self] and scripts[self][n] end end
        if k == "GetChecked" then return function(self) return self._checked end end
        if k == "SetChecked" then return function(self, v) self._checked = v end end
        if k == "SetText" then return function(self, v) self._text = v end end
        if k == "GetText" then return function(self) return self._text end end
        if k == "SetTextColor" then return function(self, r, g, b) self._color = { r, g, b } end end
        if k == "CreateTexture" or k == "CreateFontString" then return function() local r = Widget("region"); REGIONS[#REGIONS + 1] = r; return r end end
        if k == "CreateAnimationGroup" then return function() return Widget("animgroup") end end
        if k == "CreateAnimation" then return function() return Widget("anim") end end
        if k == "IsPlaying" then return function() return false end end
        if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 0, 0 end end
        if k == "GetParent" then return function(self) return self._parent end end
        if k == "SetParent" then return function(self, p) self._parent = p end end
        if k == "RegisterEvent" or k == "RegisterUnitEvent" then
            return function(self, e) self._events = self._events or {}; self._events[e] = true; return true end
        end
        return function() end
    end
    return setmetatable(w, mt)
end

local frames = {}
function CreateFrame(kind, name, parent, template)
    local f = Widget(kind)
    f._parent = parent
    frames[#frames + 1] = f
    if name then _G[name] = f end
    return f
end

UIParent = Widget("Frame")
Minimap = Widget("Frame")
TargetFrame = Widget("Frame")
TargetFrameTextureFrameName = Widget("FontString")
function GetThreatStatusColor(s) return 1, 0.6, 0 end
function UnitFactionGroup() return "Horde" end
ZONE_NOW = "Orgrimmar"
function GetRealZoneText() return ZONE_NOW end
local SPELLS = { [100] = "Portal: Undercity", [101] = "Conjure Water", [102] = "Fireball" }
function GetActionInfo(slot) return "spell", 99 + slot end
function GetMacroSpell() return nil end
function UnitName(u) if u == "NPC" then return TRADE_PARTNER end return "Mitch" end
-- the trade window may give only a first name; party units give the full name
PARTY_UNITS = {}
function GetUnitName(u, full)
    if u == "NPC" then return TRADE_PARTNER end
    if u == "player" then return "Mitch Brindle" end
    return PARTY_UNITS[u]
end
function UnitFullName(u) return GetUnitName(u, true), nil end
function UnitExists(u) if u:find("^party") then return PARTY_UNITS[u] ~= nil end return true end
function IsInRaid() return false end
function UnitInParty(n) return PARTY and PARTY[n] or false end
function Ambiguate(n) return (n:match("^[^%-]+")) end
function FlashClientIcon() note("flash") end
GameTooltip = Widget("GameTooltip")
BackdropTemplateMixin = {}
INVITES = {}
C_PartyInfo = { InviteUnit = function(n) INVITES[#INVITES + 1] = n; note("invite " .. n) end }
WHISPERS = {}
WHO_SENT = {}
SENT_CHAT = {}
ADDON_SENT = {}
C_ChatInfo = { SendChatMessage = function(t, ct, _, target) SENT_CHAT[#SENT_CHAT + 1] = ct .. (target and (":" .. target) or "") .. " " .. t end,
               RegisterAddonMessagePrefix = function() return true end,
               SendAddonMessage = function(prefix, text, ct, target) ADDON_SENT[#ADDON_SENT + 1] = prefix .. " " .. ct .. (target and (":" .. target) or "") .. " " .. text end }
function IsInGuild() return true end
ERR_TRADE_COMPLETE = "Trade complete."
ERR_TRADE_CANCELLED = "Trade cancelled."
ERR_TRADE_TOO_FAR = "Trade target is too far away."
TRADE_MONEY, TRADE_PARTNER = 0, "Gruntor"
function GetTargetTradeMoney() return TRADE_MONEY end
function GetTradeTargetItemInfo(i) if i == 1 and TRADE_ITEM then return TRADE_ITEM, 1, 3 end end
PARTY = {}
WHO_RESULTS = {}
C_FriendList = { SetWhoToUi = function() end, SendWho = function(f) WHO_SENT[#WHO_SENT + 1] = f end,
                 GetNumWhoResults = function() return #WHO_RESULTS end, GetWhoInfo = function(i) return WHO_RESULTS[i] end }
CHAT_FILTERS = {}
function ChatFrame_AddMessageEventFilter(e, f) CHAT_FILTERS[#CHAT_FILTERS + 1] = f end
EDITBOX = { Insert = function(_, t) WHISPERS[#WHISPERS] = WHISPERS[#WHISPERS] .. " | text: " .. t end }
ChatFrameUtil = { OpenChat = function(t) WHISPERS[#WHISPERS + 1] = t; note("openchat " .. t) end,
                  SendTell = function(name) WHISPERS[#WHISPERS + 1] = "whisper box aimed at [" .. name .. "]" end,
                  GetActiveWindow = function() return EDITBOX end }
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) note("chat: " .. m) end }
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
SOUNDKIT = { RAID_WARNING = 1, TELL_MESSAGE = 2, READY_CHECK = 3, MAP_PING = 4 }
PLAYED = {}
Enum = { PowerType = { ComboPoints = 4 } }
function PlaySound(id) PLAYED[#PLAYED + 1] = id end
function GetTime() return 100 end
time = time or os.time -- the game has time() too
function UnitClass() return "Warrior", "WARRIOR" end
function UnitGUID() return "Player-1" end
function UnitPower() return 0 end
function UnitExists() return true end
function UnitCanAttack() return true end
function UnitIsDead() return false end
function UnitIsDeadOrGhost() return false end
function UnitAffectingCombat() return true end
function UnitDetailedThreatSituation() return false, 1, 72.5, 72.5, 1000 end
function InCombatLockdown() return false end
function IsInGroup() return false end
function issecretvalue() return false end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
unpack = unpack or table.unpack
C_Timer = { After = function() end, NewTicker = function(_, f) f() return {} end }
C_Spell = { GetSpellName = function(id) if SPELLS and SPELLS[id] then return SPELLS[id] end return type(id) == "string" and id or "Spell" .. tostring(id) end,
            GetSpellTexture = function() return 12345 end }
C_UnitAuras = { GetAuraDataBySpellName = function() return nil end }
C_Secrets = { ShouldAurasBeSecret = function() return false end }
C_Texture = { GetAtlasInfo = function() return {} end }
C_AddOns = { GetAddOnMetadata = function(_, f) if f == "Version" then return "9.9.9" end end }

for i = 1, 3 do local b = Widget("Button"); b.action = i; b._visible = true; _G["ActionButton" .. i] = b end
local plates = { Widget("plate"), Widget("plate") }
plates[1].namePlateUnitToken = "nameplate1"; plates[1].UnitFrame = { healthBar = Widget("bar") }
plates[2].namePlateUnitToken = "nameplate2"; plates[2].UnitFrame = { HealthBar = Widget("bar") }
C_NamePlate = {
    GetNamePlates = function() return plates end,
    GetNamePlateForUnit = function(u) if u == "nameplate2" then return plates[2] end return plates[1] end,
}

local category = { GetID = function() return 42 end }
Settings = {
    RegisterCanvasLayoutCategory = function(panel, name) Settings._panel = panel; return category end,
    RegisterAddOnCategory = function() end,
    OpenToCategory = function(id) note("opened settings " .. tostring(id)); Settings._panel:Show() end,
}
SlashCmdList = {}

-- load files in TOC order with the shared private table
local ns = {}
local toc = io.open(addonDir .. "/" .. addonName .. ".toc"):read("*a")
for file in toc:gmatch("\n([%w_]+%.lua)") do
    local chunk = assert(loadfile(addonDir .. "/" .. file))
    chunk(addonName, ns)
end

local function fire(event, ...)
    for _, f in ipairs(frames) do
        local s = scripts[f] and scripts[f].OnEvent
        if s and f._events and f._events[event] then s(f, event, ...) end
    end
end

-- Saved settings. Like the game: the addon's files have already run (with its saved
-- variables still nil, as on a fresh install), and the saved values are filled in just
-- before ADDON_LOADED. WFA_PRELOAD_SV is a file of settings an earlier version saved (an
-- update test); without it this is a fresh install.
local SV_NAMES = {}
for line in toc:gmatch("## SavedVariables[%w]*:%s*([^\n]+)") do
    for name in line:gmatch("[%w_]+") do SV_NAMES[#SV_NAMES + 1] = name end
end
local PRELOAD = os.getenv("WFA_PRELOAD_SV")
if PRELOAD and PRELOAD ~= "" then
    local saved = assert(loadfile(PRELOAD))()
    local names = {}
    for k, v in pairs(saved) do _G[k] = v; names[#names + 1] = k end
    print("  update test: loaded settings saved by an earlier version (" .. table.concat(names, ", ") .. ")")
else
    for _, name in ipairs(SV_NAMES) do
        assert(_G[name] == nil, "fresh install, but " .. name .. " was already set before ADDON_LOADED")
    end
end

-- WFA_SAVE_SV: write the saved variables to a file (what the game would save at logout),
-- for an update test of the next version. WFA_SAVE_AT says when: "login" (straight after
-- logging in, settings as the version first writes them) or "session" (after every
-- setting and command has been used).
local SAVE, SAVE_AT = os.getenv("WFA_SAVE_SV"), os.getenv("WFA_SAVE_AT") or "session"
local GENERIC_ONLY = os.getenv("WFA_GENERIC_ONLY") == "1"
local function SaveSettings()
    local function ser(v, indent, seen)
        local t = type(v)
        if t == "string" then return string.format("%q", v) end
        if t == "number" or t == "boolean" then return tostring(v) end
        if t ~= "table" or seen[v] then return "nil" end -- the game doesn't save functions either
        seen[v] = true
        local keys = {}
        for k in pairs(v) do
            if type(k) == "string" or type(k) == "number" then keys[#keys + 1] = k end
        end
        table.sort(keys, function(a, b)
            if type(a) == type(b) then return a < b end
            return type(a) == "number"
        end)
        local out = { "{\n" }
        for _, k in ipairs(keys) do
            local key = type(k) == "string" and string.format("[%q]", k) or "[" .. k .. "]"
            out[#out + 1] = indent .. "  " .. key .. " = " .. ser(v[k], indent .. "  ", seen) .. ",\n"
        end
        out[#out + 1] = indent .. "}"
        seen[v] = nil
        return table.concat(out)
    end
    local f = assert(io.open(SAVE, "w"))
    f:write("return {\n")
    for _, name in ipairs(SV_NAMES) do
        if _G[name] ~= nil then f:write(string.format("[%q] = ", name), ser(_G[name], "", {}), ",\n") end
    end
    f:write("}\n")
    f:close()
    print(string.format("%-20s SAVED  settings written for an update test (%s)", addonName, SAVE_AT))
end

fire("ADDON_LOADED", addonName)
fire("PLAYER_LOGIN")
fire("PLAYER_ENTERING_WORLD")
fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
fire("UNIT_COMBAT", "nameplate1", "DODGE")
fire("PLAYER_TARGET_CHANGED")
fire("PLAYER_REGEN_DISABLED")
fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 6673)
fire("NAME_PLATE_UNIT_REMOVED", "nameplate2")
fire("PLAYER_REGEN_ENABLED")
fire("CHAT_MSG_CHANNEL", "LF port to UC pls", "Bob Ironhide")
fire("CHAT_MSG_WHISPER", "WTB mage water", "Sue-Brightwater")
fire("CHAT_MSG_SAY", "WTS portals 5s", "Mage Two")
if SAVE and SAVE ~= "" and SAVE_AT == "login" then SaveSettings() do return end end

if addonName == "MageServices" and not GENERIC_ONLY then
    ns.HandleChat("LF port to UC pls", "Gruntor Stonehoof", "local")
    ns.HandleChat("WTB mage water x40", "Lil Waters", "say")
    ns.HandleChat("anyone port tb?", "Tauzan Mistrunner", "other")
    ns.HandleChat("LF port from Thunder Bluff to Org", "Farseer Grimtotem", "other")
    ns.HandleChat("LF port from tb to uc", "Walker-Dusk", "other")
    print("  zone:", ns.MyZone())
    for _, f in ipairs(frames) do
        local req = rawget(f, "req")
        if req and rawget(f, "label") and f._shown then
            print(string.format("  row p=%d alpha=%s  %s", req.priority, tostring(rawget(f, "_alpha")), f.label._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
        end
    end
    local function rowsNow(tag)
        local out = {}
        for _, f in ipairs(frames) do
            local req = rawget(f, "req")
            if req and rawget(f, "label") and f._shown then out[#out + 1] = req.priority .. ":" .. req.display end
        end
        print("  " .. tag .. ": " .. table.concat(out, ", "))
    end
    ns.db.scope = "nearby"; ns.Refresh(); rowsNow("scope nearby")
    ns.db.scope = "all"; ns.Refresh(); rowsNow("scope all")
    local lit = {}
    for _, f in ipairs(frames) do
        if rawget(f, "ring") and f._shown then lit[#lit + 1] = "glow" end
    end
    for i = 1, 3 do end
    -- click "?" on Tauzan (trade, unknown) then answer via a system line
    local function rowFor(n) for _, f in ipairs(frames) do local r = rawget(f, "req"); if r and r.first == n and f._shown and rawget(f, "invite") then return f end end end
    local r = rowFor("Tauzan"); scripts[r.where].OnClick(r.where)
    print("  /who sent:", WHO_SENT[#WHO_SENT], " row now:", rowFor("Tauzan").label._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    local line = "|Hplayer:Tauzan-Mistrunner|h[Tauzan Mistrunner]|h: Level 40 Tauren Warrior <Bluff Boys> - Orgrimmar"
    print("  chat filter hides lookup line:", tostring(CHAT_FILTERS[1](nil, "CHAT_MSG_SYSTEM", line)))
    fire("CHAT_MSG_SYSTEM", line)
    local t = rowFor("Tauzan")
    print(string.format("  after /who: p=%d %s", t.req.priority, t.label._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    -- second lookup answered through the /who list instead
    local b = rowFor("Bob"); scripts[b.where].OnClick(b.where)
    WHO_RESULTS[1] = { fullName = "Bob Ironhide", area = "Durotar" }
    fire("WHO_LIST_UPDATE")
    local bb = rowFor("Bob")
    print(string.format("  Bob after /who list: p=%d %s", bb.req.priority, bb.label._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    -- travel: Gruntor asked in Org's General channel, so after moving to UC he should drop to low
    ZONE_NOW = "Undercity"; fire("ZONE_CHANGED_NEW_AREA")
    local gz = rowFor("Gruntor")
    print("  after travelling to UC:", MageServicesFrame.title._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""), "| Gruntor p=" .. gz.req.priority, gz.req.reason)
    ZONE_NOW = ""; fire("PLAYER_ENTERING_WORLD")
    print("  during loading screen:", MageServicesFrame.title._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    ZONE_NOW = "Orgrimmar"; fire("PLAYER_ENTERING_WORLD")
    SlashCmdList.MAGESERVICES("zone tb")
    print("  picked TB while in Org:", MageServicesFrame.title._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    SlashCmdList.MAGESERVICES("zone auto")
    print("  back to auto:", MageServicesFrame.title._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    local cb = MageServicesCastButton
    print("  portal button spell:", cb._attr and cb._attr.spell, " shown:", tostring(cb._shown))
    local w = rowFor("Lil"); w:GetScript("OnMouseUp")(w)
    print("  after clicking Lil's row:", cb._attr.spell)
    -- can't-help checks: a mage who only knows Portal: Undercity and Conjure Water
    do
        local oldClass = UnitClass
        UnitClass = function() return "Mage", "MAGE" end
        IsPlayerSpell = function(id) return id == 11418 end
        C_SpellBook = { FindSpellBookSlotForSpell = function(x) if x == "Portal: Undercity" or x == "Conjure Water" or x == 11418 then return 5 end return nil end }
        ns.SpellsChanged()
        ns.db.allFactions = true
        ns.HandleChat("LF port to stormwind", "Alli Ance", "local")
        ns.HandleChat("anyone port tb?", "Tauzan Mistrunner", "other")
        ns.HandleChat("WTB water", "Thirsty Guy", "local")
        ns.HandleChat("LF port to UC", "Under Guy", "local")
        local function ranks()
            local out = {}
            for _, r in ipairs(ns.requests) do
                if r.display == "Alli Ance" or r.display == "Tauzan Mistrunner" or r.display == "Thirsty Guy" or r.display == "Under Guy" then
                    out[#out + 1] = r.display .. "=" .. r.priority .. (r.reason and (" (" .. r.reason .. ")") or "") .. (ns.IsHidden(r) and " HIDDEN" or "")
                end
            end
            return table.concat(out, "; ")
        end
        print("  cant-help, defaults:", ranks())
        ns.db.scope = "nearby"; ns.Refresh()
        print("  cant-help, scope nearby:", ranks())
        ns.db.scope = "here"; ns.Refresh()
        print("  cant-help, scope here:", ranks())
        print("  button spell now:", tostring(cb._attr.spell))
        -- learn Thunder Bluff: SPELLS_CHANGED should un-hide nothing extra but rank TB normally
        IsPlayerSpell = function(id) return id == 11418 or id == 11420 end
        fire("SPELLS_CHANGED")
        ns.Refresh()
        print("  after learning TB, scope here:", ranks())
        ns.db.scope = "nearby"; ns.Refresh()
        print("  after learning TB:", ranks())
        -- no spell API at all: never hide for spells
        IsPlayerSpell = nil; C_SpellBook = nil; ns.SpellsChanged(); ns.Refresh()
        print("  no spell API:", ranks())
        UnitClass = oldClass; ns.SpellsChanged()
        ns.db.scope = "all"; ns.db.allFactions = false
        for _, n in ipairs({ "Alli Ance", "Tauzan Mistrunner", "Thirsty Guy", "Under Guy" }) do
            for i = #ns.requests, 1, -1 do if ns.requests[i].display == n then table.remove(ns.requests, i) end end
        end
        ns.Refresh()
    end
    -- trades: paid in party, cancelled after leaving group, failed, no payment, stranger
    local function doTrade(partner, money, item, ending)
        TRADE_PARTNER, TRADE_MONEY, TRADE_ITEM = partner, money, item
        fire("TRADE_SHOW"); fire("TRADE_MONEY_CHANGED"); fire("TRADE_ACCEPT_UPDATE", 1, 1)
        if ending == "complete" then fire("UI_INFO_MESSAGE", 0, ERR_TRADE_COMPLETE)
        elseif ending == "cancel" then fire("UI_ERROR_MESSAGE", 0, ERR_TRADE_CANCELLED)
        else fire("UI_ERROR_MESSAGE", 0, ERR_TRADE_TOO_FAR) end
        fire("TRADE_CLOSED")
    end
    PARTY_UNITS.party1 = "Gruntor-Stonehoof"; fire("GROUP_ROSTER_UPDATE")
    doTrade("Gruntor Stonehoof", 15000, "Silk Cloth", "complete")   -- full name, in party
    PARTY_UNITS.party1 = nil; fire("GROUP_ROSTER_UPDATE")
    doTrade("Gruntor", 0, nil, "cancel")                           -- first name only, left group
    doTrade("Lil-Waters", 5000, nil, "fail")                       -- hyphenated form
    doTrade("Bob", 0, nil, "complete")                             -- first name only, unique customer
    doTrade("Randomguy Nobody", 9999, nil, "complete")             -- not a customer
    for _, m in ipairs(SENT_CHAT) do print("  sent:", m) end
    doTrade("Lil Waters", 20000, nil, "complete")
    for _, l in ipairs(ns.EarningsLines()) do print("  earnings:", l) end
    -- 2.8.0: the CSV export
    date = date or os.date
    do
        local log = ns.db.tradeLog
        assert(#log == 2, "two paid customer trades logged, got " .. #log)
        assert(log[1].who:find("Gruntor") and log[1].copper == 15000 and log[1].items:find("Silk Cloth"))
        assert(log[2].who == "Lil Waters" and log[2].copper == 20000 and log[2].kind == "water" and log[2].dest == nil)
        local sum = 0
        for _, r in ipairs(log) do sum = sum + r.copper end
        assert(sum == ns.session.total, "the log adds up to the session's earnings")
        log[1].items = 'Bolt, "fine"' -- commas and quotes
        local csv = ns.ExportText()
        for l in csv:gmatch("[^\n]+") do print("  csv:", l) end
        assert(csv:find("^Date,Time,Character,Customer,Service,City,Gold,Items\n%d%d%d%d%-%d%d%-%d%d,%d%d:%d%d,"))
        assert(csv:find(',1.5000,"Bolt, ""fine"""\n', 1, true), "quoted")
        assert(csv:find(",Lil Waters,Food & water,,2.0000,\n", 1, true))
        assert(csv:find("\n\nTotals for,Since,Service,City,Gold,Trades\nAll characters,", 1, true))
        ns.TestTrade("complete"); assert(#log == 2, "a test trade isn't logged")
        SlashCmdList.MAGESERVICES("export")
        local f = MageServicesExport
        assert(f._shown and f.csv == ns.ExportText())
        for i = 1, 2100 do log[#log + 1] = { time = i, char = "A", who = "B", kind = "port", dest = "Undercity", copper = i } end
        doTrade("Lil Waters", 100, nil, "complete")
        assert(#log == 2000 and log[2000].copper == 100 and log[1].copper > 1, "keeps the newest 2000")
        assert(#ns.ExportText() > 50000)
        local e, l, a, s = MageServicesCharDB.earnings, ns.db.lifetime, ns.db.allTrades, ns.session
        ns.ResetEarnings("character"); assert(#ns.db.tradeLog == 2000, "kept with the all-characters total")
        ns.ResetEarnings("all"); assert(#ns.db.tradeLog == 0, "cleared with everything")
        assert(ns.ExportText():find("All services,,0.0000,0", 1, true), "an empty export works")
        MageServicesCharDB.earnings, ns.earnings, ns.db.lifetime, ns.lifetime, ns.db.allTrades, ns.allTrades, ns.session = e, e, l, l, a, a, s
        f:Hide()
    end
    print("  footer:", MageServicesFrame.footer._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    local g = rowFor("Gruntor")
    print("  Gruntor row:", g.label._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    print("  glowing buttons:", #lit, " banner shown:", tostring(MageServicesBanner._shown), " edge flash:", tostring(MageServicesEdgeFlash._shown))
end

-- click Invite and Whisper on every live request row
for _, f in ipairs(frames) do
    local req = rawget(f, "req")
    if req and rawget(f, "invite") then
        scripts[f.invite].OnClick(f.invite)
        scripts[f.whisper].OnClick(f.whisper)
    end
end

-- compartment button
local compartFn = _G[addonName .. "_OnAddonCompartmentClick"]
assert(compartFn, "missing compartment function")
compartFn()
assert(Settings._panel, "settings panel not registered")
assert(Settings._panel._shown, "settings panel did not open")

-- press every control on the settings page, twice
local function onPage(f)
    local p = f._parent
    for _ = 1, 4 do
        if p == nil then return false end
        if p == Settings._panel then return true end
        p = rawget(p, "_parent")
    end
    return false
end
local pressed = 0
for _, f in ipairs(frames) do
    if onPage(f) and scripts[f] and scripts[f].OnClick then
        scripts[f].OnClick(f); scripts[f].OnClick(f)
        pressed = pressed + 1
    end
end

-- open every dropdown menu and pick its last entry
for _, f in ipairs(frames) do
    local menu = rawget(f, "_menu")
    if menu then
        local radios, buttons = {}, {}
        local root = { CreateRadio = function(_, label, isSel, setSel) radios[#radios + 1] = { label, isSel, setSel } end,
                       CreateTitle = function() end, CreateDivider = function() end,
                       CreateButton = function(_, label, fn) buttons[#buttons + 1] = { label, fn } end,
                       CreateCheckbox = function(_, label, isSel, setSel) radios[#radios + 1] = { label, isSel, setSel } end,
                       SetScrollMode = function() end }
        menu(f, root)
        local labels = {}
        for _, r in ipairs(radios) do labels[#labels + 1] = r[1] end
        for _, b in ipairs(buttons) do labels[#labels + 1] = "[" .. b[1] .. "]"; b[2]() end
        if #radios > 0 then
            radios[#radios][3]()
            print("  dropdown:", table.concat(labels, ", "), " -> picked", radios[#radios][1], " selected now:", tostring(radios[#radios][2]()))
        else
            print("  menu:", table.concat(labels, ", "))
        end
    end
end

-- scroll the settings page with the wheel and check the bar range
for _, f in ipairs(frames) do
    local sc = scripts[f] and scripts[f].OnMouseWheel
    if sc and f == Settings._panel then sc(f, -1) end
end

-- every slash command
local key
for k in pairs(SlashCmdList) do key = k end
local slash = SlashCmdList[key]
for _, cmd in ipairs({ "", "help", "test", "test", "size 30", "offset 20", "window 4", "sound", "sound",
                       "time 15", "unlock", "lock", "reset", "left", "right", "gap 5", "colour blue",
                       "colour pink", "bob", "enemies", "debug", "add lf summon", "list", "remove 1",
                       "exclude ratchet", "excludes", "unexclude 1", "portmsg Hey {name}, port to {dest}?",
                       "watermsg hi", "custommsg hi", "show", "zone", "zone tb", "zone auto", "zone crossroads", "receipts prefill", "receipts auto",
                       "paidmsg Got {amount} from {name}", "testtrade", "testtrade failed", "testtrade cancelled", "sounds", "sound 3", "sound 99", "amount", "amount", "privatemsg Cheers {name}!", "theme light", "theme", "theme dark" }) do
    slash(cmd)
end

-- click every button anywhere (request rows included)
for _, f in ipairs(frames) do
    if f ~= Settings._panel and scripts[f] and scripts[f].OnClick and not onPage(f) then
        pcall(function() end)
        scripts[f].OnClick(f)
    end
end

if SAVE and SAVE ~= "" then SaveSettings() do return end end
if GENERIC_ONLY then
    print(string.format("%-20s OK  (load, settings page and every command, with changed settings)  controls pressed: %d", addonName, pressed))
    do return end
end
if addonName == "MageServices" then
    -- settings text boxes: save on focus lost, empty goes back to the default, Escape reverts
    local boxes = {}
    for _, f in ipairs(frames) do
        if f._kind == "EditBox" and onPage(f) then boxes[#boxes + 1] = f end
    end
    local db = MageServicesDB
    -- the portal reply's box: the one showing it once the page is refreshed
    ns.RefreshOptions()
    local eb
    for _, b in ipairs(boxes) do if b._text == db.portMsg then eb = b end end
    assert(eb, "no settings box shows the portal reply")
    eb:SetText("Yo {name}, {dest} from {zone}"); scripts[eb].OnEditFocusLost(eb)
    print("  text boxes:", #boxes, " portMsg now:", db.portMsg)
    eb:SetText("   "); scripts[eb].OnEditFocusLost(eb)
    print("  emptied -> default:", db.portMsg == "Hi {name}, I can port you to {dest}. Sending you an invite now.")
    eb:SetText("junk"); scripts[eb].OnEscapePressed(eb)
    print("  escape reverts box:", eb._text == db.portMsg)

    -- automatic replies
    local function whispers()
        local out = {}
        for _, m in ipairs(SENT_CHAT) do if m:find("^WHISPER:") then out[#out + 1] = m end end
        return out
    end
    local function newWhispers(before) local w = whispers(); local o = {}; for i = before + 1, #w do o[#o + 1] = w[i] end; return #w, table.concat(o, " || ") end
    local n = #whispers()
    db.autoReply = false
    fire("CHAT_MSG_WHISPER", "can you port me to uc?", "Whis Perer")
    local c, txt = newWhispers(n); print("  autoReply off:", c - n, txt); n = c
    db.autoReply = true; db.chWhisper = false
    fire("CHAT_MSG_WHISPER", "can you port me to uc?", "Auto Guy")
    c, txt = newWhispers(n); print("  autoReply on (whispers unticked):", c - n, txt); n = c
    fire("CHAT_MSG_WHISPER", "hello? port uc", "Auto Guy")
    c, txt = newWhispers(n); print("  same player again at once:", c - n); n = c
    local oldTime = GetTime; GetTime = function() return 100 + 6 * 60 end
    fire("CHAT_MSG_WHISPER", "port uc still?", "Auto Guy")
    c, txt = newWhispers(n); print("  same player after 6 min:", c - n); n = c
    GetTime = oldTime
    fire("CHAT_MSG_CHANNEL", "LF port to UC", "Trade Guy", nil, "2. Trade - City", nil, nil, nil, nil, "Trade - City")
    c, txt = newWhispers(n); print("  trade post:", c - n); n = c
    fire("CHAT_MSG_WHISPER", "wtb water pls", "Water Guy")
    c, txt = newWhispers(n); print("  water whisper:", c - n, txt); n = c
    -- can't help: a mage without Portal: Stormwind
    local oldClass = UnitClass
    UnitClass = function() return "Mage", "MAGE" end
    IsPlayerSpell = function(id) return id == 11418 end
    ns.SpellsChanged(); db.allFactions = true
    fire("CHAT_MSG_WHISPER", "port to stormwind pls", "Sad Guy")
    c, txt = newWhispers(n); print("  can't help:", c - n, txt); n = c
    db.autoReplyCant = false
    fire("CHAT_MSG_WHISPER", "port to stormwind pls", "Sad Gal")
    c, txt = newWhispers(n); print("  can't help, cant-reply off:", c - n); n = c
    UnitClass = oldClass; IsPlayerSpell = nil; ns.SpellsChanged(); db.allFactions = false; db.autoReplyCant = true
    local tagged
    for _, r in ipairs(ns.requests) do if r.display == "Auto Guy" then tagged = r.replied end end
    print("  row marked replied:", tostring(tagged))
    db.autoInvite = false
    print("  invite warning:", (ns.ReplyWarning():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    print("  sample:", ns.SampleReply("Hi {name}, {dest}, I'm in {zone}", "port"))
    db.autoReply = false; db.chWhisper = true
end
if addonName == "MageServices" then
    local db = MageServicesDB
    local function find(name) for _, r in ipairs(ns.requests) do if r.display == name then return r end end end
    local function show(name)
        local r = find(name)
        if not r then return name .. "=(none)" end
        return name .. "=" .. r.priority .. " (" .. tostring(r.reason) .. ")" .. (ns.IsHidden(r) and " HIDDEN" or "")
    end
    local function title() return (MageServicesFrame.title._text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    print("  left paused by the settings-page button press:", tostring(ns.IsPaused()))
    if ns.IsPaused() then ns.SetPaused(false) end
    wipe(ns.requests)
    db.scope = "all"

    -- zone picked as Orgrimmar while standing in Durotar
    local oldZone = ZONE_NOW
    db.zone = "Orgrimmar"; ZONE_NOW = "Durotar"
    fire("CHAT_MSG_CHANNEL", "LF port to UC", "Durotar Guy", nil, "1. General - Durotar", nil, nil, nil, nil, "General")
    fire("CHAT_MSG_CHANNEL", "LF port to UC", "Org Guy", nil, "1. General - Orgrimmar", nil, nil, nil, nil, "General")
    fire("CHAT_MSG_SAY", "anyone port uc?", "Say Guy")
    print("  picked Org, standing in Durotar:", show("Durotar Guy"), ";", show("Org Guy"), ";", show("Say Guy"))
    db.zone = "auto"; ZONE_NOW = "Orgrimmar"
    fire("CHAT_MSG_SAY", "anyone port uc?", "Near Guy")
    print("  in Org, say:", show("Near Guy"))

    -- guildmates and friends: their zone comes from the lists
    IsInGuild = function() return true end
    GetNumGuildMembers = function() return 2 end
    GetGuildRosterInfo = function(i)
        if i == 1 then return "Guild Mate-Forever", "Member", 1, 60, "Warrior", "Orgrimmar", "", "", true end
        return "Far Mate-Forever", "Member", 1, 60, "Rogue", "Undercity", "", "", true
    end
    C_FriendList = C_FriendList or {}
    C_FriendList.GetNumFriends = function() return 1 end
    C_FriendList.GetFriendInfoByIndex = function() return { name = "Pal Friend", connected = true, area = "Orgrimmar" } end
    ns.RebuildRoster(true)
    local trade = function(msg, who) fire("CHAT_MSG_CHANNEL", msg, who, nil, "2. Trade - City", nil, nil, nil, nil, "Trade - City") end
    trade("LF port to UC", "Guild Mate-Forever")
    trade("LF port to TB", "Far Mate-Forever")
    trade("anyone port uc", "Pal Friend")
    trade("LF port to UC", "Trade Stranger")
    local names = {}
    for _, r in ipairs(ns.requests) do names[#names + 1] = r.display .. "/" .. r.key end
    print("  request names:", table.concat(names, ", "))
    print("  guild/friends:", show("Guild Mate Forever"), ";", show("Far Mate Forever"), ";", show("Pal Friend"), ";", show("Trade Stranger"))
    db.scope = "here"; ns.Refresh()
    print("  scope here:", show("Trade Stranger"), " title:", title())
    db.scope = "nearby"; ns.Refresh()
    print("  scope nearby:", show("Trade Stranger"), ";", show("Far Mate Forever"))

    -- pause
    local sentBefore = #SENT_CHAT
    db.autoReply = true
    ns.SetPaused(true)
    print("  paused: requests", #ns.requests, " charDB.paused", tostring(MageServicesCharDB.paused), " window shown", tostring(MageServicesFrame._shown), " title:", title())
    fire("CHAT_MSG_WHISPER", "port me to uc pls", "Paused Whisper")
    trade("LF port to UC", "Paused Trade")
    print("  while paused: requests", #ns.requests, " whispers sent", #SENT_CHAT - sentBefore)
    scripts[MageServicesFrame.close].OnClick(MageServicesFrame.close)
    ns.Refresh()
    print("  closed the paused bar, after refresh shown:", tostring(MageServicesFrame._shown))
    scripts[MageServicesFrame.pause].OnClick(MageServicesFrame.pause)
    trade("LF port to UC", "After Resume")
    print("  resumed: paused", tostring(ns.IsPaused()), " picked up:", show("After Resume"))
    db.autoReply = false
    IsInGuild = function() return true end
    C_FriendList.GetNumFriends = nil
    GetNumGuildMembers = nil; GetGuildRosterInfo = nil
    ns.RebuildRoster(true)
    ZONE_NOW = oldZone
    db.scope = "all"
end
if addonName == "MageServices" then
    print("  invites:", table.concat(INVITES, ", "))
    for _, w in ipairs(WHISPERS) do print("  whisper box:", w) end
end
-- Overpower Plates: a matched dodge lights the nameplate pulse, the action button and the screen icon
if addonName == "OverpowerPlates" then
    SPELLS[102] = "Overpower" -- ActionButton3 holds Overpower
    local db = OverpowerPlatesDB
    local function state(tag)
        local plateGlow, barGlow, screen = 0, 0, "hidden"
        for _, f in ipairs(frames) do
            local g = rawget(f, "glow")
            if g and rawget(f, "cd") and not rawget(f, "count") and f._shown and g._shown then plateGlow = plateGlow + 1 end
            if rawget(f, "ring") and rawget(f, "fill") and f._shown then barGlow = barGlow + 1 end
            if rawget(f, "count") and rawget(f, "label") and f._shown then screen = "shown" end
        end
        print(("  %s: pulsing plate icons %d, glowing Overpower buttons %d, screen icon %s"):format(tag, plateGlow, barGlow, screen))
    end
    local oldPower = UnitPower
    db.screenIcon = true
    UnitPower = function() return 1 end
    fire("UNIT_COMBAT", "nameplate2", "DODGE")
    fire("UNIT_POWER_UPDATE", "player")
    state("after a dodge")
    fire("UPDATE_SHAPESHIFT_FORM")
    state("after a stance swap")
    UnitPower = function() return 0 end
    fire("UNIT_POWER_UPDATE", "player")
    state("after Overpower is used")
    db.screenIcon = false; db.barGlow = false; db.pulse = false
    UnitPower = function() return 1 end
    fire("UNIT_COMBAT", "nameplate1", "DODGE")
    fire("UNIT_POWER_UPDATE", "player")
    state("all three turned off")
    UnitPower = function() return 0 end
    fire("UNIT_POWER_UPDATE", "player")
    db.barGlow = true; db.pulse = true
    -- a client without GetActionInfo: the game's own slot search still finds the button
    local oldInfo = GetActionInfo
    GetActionInfo = nil
    C_ActionBar = { FindSpellActionButtons = function(id) if id == 7384 then return { 3 } end return {} end }
    db.screenIcon = false
    UnitPower = function() return 1 end
    fire("UNIT_COMBAT", "nameplate2", "DODGE")
    fire("UNIT_POWER_UPDATE", "player")
    state("no GetActionInfo, slot search only")
    local n = #log
    SlashCmdList.OVERPOWERPLATES("debug")
    for i = n + 1, #log do print("   " .. log[i]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    UnitPower = function() return 0 end
    fire("UNIT_POWER_UPDATE", "player")
    GetActionInfo = oldInfo; C_ActionBar = nil
    -- 2.1.1: a charge with no nameplate dodge (Bloodthrill, nameplates off)
    db.screenIcon = true
    local oldTime, t = GetTime, 5000
    GetTime = function() return t end
    UnitPower = function() return 1 end
    fire("UNIT_POWER_UPDATE", "player")
    state("charge with no dodge, at once")
    t = t + 0.4; fire("UNIT_POWER_UPDATE", "player")
    state("charge with no dodge, 0.4s later")
    UnitPower = function() return 0 end
    fire("UNIT_POWER_UPDATE", "player")
    state("that Overpower used")
    GetTime = oldTime
    UnitPower = oldPower
    SPELLS[102] = "Fireball"
end
if addonName == "KickTally" then
    local db = KickTallyDB
    local now = 100
    local old = { GetTime = GetTime, After = C_Timer.After, UnitName = UnitName, UnitGUID = UnitGUID,
                  IsInGroup = IsInGroup, UnitCanAttack = UnitCanAttack, secret = issecretvalue }
    GetTime = function() return now end
    local timers = {}
    C_Timer.After = function(d, f) timers[#timers + 1] = { at = now + d, f = f } end
    local function advance(dt)
        now = now + dt
        local ran = true
        while ran do
            ran = false
            for i, t in ipairs(timers) do
                if t.at <= now then table.remove(timers, i); t.f(); ran = true; break end
            end
        end
    end
    SPELLS[6552] = "Pummel"; SPELLS[1766] = "Kick"
    local names = { player = "Mitch", party1 = "Grunk", party2 = "Sally", target = "Defias Pillager",
                    nameplate1 = "Defias Pillager", nameplate2 = "Kobold Geomancer" }
    UnitName = function(u) return names[u] end
    UnitGUID = function(u) return "GUID-" .. u end
    IsInGroup = function() return true end
    UnitCanAttack = function(_, u) return u == "target" or u:find("^nameplate") ~= nil end
    PARTY_UNITS = { party1 = "Grunk", party2 = "Sally" }
    db.showWindow = true; db.groupOnly = false; db.total = {}
    fire("GROUP_ROSTER_UPDATE")
    fire("PLAYER_REGEN_DISABLED")
    local function lastLog()
        for i = #log, 1, -1 do
            if not log[i]:find("debug:") then return (log[i]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
        end
        return ""
    end
    local function counts()
        local t = {}
        for _, n in ipairs({ "Mitch", "Grunk", "Sally" }) do t[#t + 1] = n .. " " .. tostring(db.total[n] or 0) end
        return table.concat(t, ", ")
    end
    local chatBefore = #SENT_CHAT
    local function newChat()
        local t = {}
        for i = chatBefore + 1, #SENT_CHAT do t[#t + 1] = SENT_CHAT[i] end
        chatBefore = #SENT_CHAT
        return #t > 0 and table.concat(t, " | ") or "(nothing posted)"
    end
    local function state(label) print("  " .. label .. ": " .. counts() .. "  chat: " .. newChat()) end

    -- 1. your Pummel lands: the interrupt shows on your target and its nameplate
    fire("UNIT_SPELLCAST_SENT", "player", "Defias Pillager", "g1", 6552)
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g1", 6552)
    advance(0.03)
    fire("UNIT_SPELLCAST_INTERRUPTED", "target", "c1", 102, nil, 1)
    fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate1", "c1", 102, nil, 1)
    advance(1)
    state("your Pummel interrupts Fireball")
    -- 2. a kick that interrupts nothing
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g2", 6552)
    advance(1)
    state("Pummel with nothing to stop"); print("     " .. lastLog())
    -- 3. in combat the game hides party spells: Grunk's cast lands as a cast is interrupted
    issecretvalue = function(v) return v == "SECRET" end
    fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "g3", "SECRET")
    fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate2", "c3", "SECRET", "SECRET", 2)
    advance(1)
    state("Grunk's hidden cast + interrupt")
    -- 4. a hidden cast half a second away from an interrupt: not a kick
    fire("UNIT_SPELLCAST_SUCCEEDED", "party2", "g4", "SECRET")
    advance(0.5)
    fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate2", "c4", "SECRET", "SECRET", 2)
    advance(1)
    state("hidden cast 0.5s off")
    -- 5. a readable spell that isn't a kick at the same moment: not a kick
    issecretvalue = old.secret
    fire("UNIT_SPELLCAST_SUCCEEDED", "party2", "g5", 102)
    fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate2", "c5", 102, nil, 2)
    advance(1)
    state("Sally's Fireball as a cast stops")
    -- 6. an enemy channel ending on its own
    fire("UNIT_SPELLCAST_CHANNEL_STOP", "nameplate2", "c6", 102, nil, 2)
    advance(1)
    state("channel ends on its own")
    -- 7. the game names the interrupter (Sally), out of combat style
    fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate1", "c7", 102, "GUID-party2", 1)
    advance(1)
    state("interruptedBy names Sally")
    -- 8. your Kick stops a channel
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g8", 1766)
    fire("UNIT_SPELLCAST_CHANNEL_STOP", "nameplate1", "c8", 102, nil, 1)
    advance(1)
    state("your Kick stops a channel")
    -- 9. dungeon combat: enemy name and spell hidden, nothing known about it
    issecretvalue = function(v) return v == "SECRET" end
    fire("PLAYER_TARGET_CHANGED"); fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
    names.target = "SECRET"; names.nameplate1 = "SECRET"
    fire("PLAYER_TARGET_CHANGED")
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g9", 6552)
    fire("UNIT_SPELLCAST_INTERRUPTED", "target", "c9", "SECRET", "SECRET", 1)
    advance(1)
    state("name and spell hidden"); print("     " .. lastLog())
    -- 9b. the same, but its nameplate showed before the pull: the name was remembered
    names.nameplate2 = "Scorching Elemental"
    fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
    names.nameplate2 = "SECRET"
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g9b", 6552)
    fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate2", "c9b", "SECRET", "SECRET", 2)
    advance(1)
    state("name read before the pull")
    -- 9c. no name, but it has a skull on it
    GetRaidTargetIndex = function(u) return u == "target" and 8 or nil end
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g9c", 6552)
    fire("UNIT_SPELLCAST_INTERRUPTED", "target", "c9c", "SECRET", "SECRET", 1)
    advance(1)
    state("skull marker")
    GetRaidTargetIndex = nil
    names.target = "Defias Pillager"; names.nameplate1 = "Defias Pillager"; names.nameplate2 = "Kobold Geomancer"
    fire("PLAYER_TARGET_CHANGED"); fire("NAME_PLATE_UNIT_ADDED", "nameplate1"); fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
    issecretvalue = old.secret
    -- 10. boss fight: chat locked, the kick goes to your own window
    C_ChatInfo.InChatMessagingLockdown = function() return true end
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g10", 6552)
    fire("UNIT_SPELLCAST_INTERRUPTED", "target", "c10", 102, nil, 1)
    advance(1)
    state("chat locked (boss)"); print("     " .. lastLog())
    C_ChatInfo.InChatMessagingLockdown = nil
    -- 11. a mob that died mid-cast
    UnitIsDead = function(u) return u == "nameplate2" end
    fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "g11", "SECRET")
    issecretvalue = function(v) return v == "SECRET" end
    fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate2", "c11", "SECRET", "SECRET", 2)
    advance(1)
    state("caster died mid-cast")
    issecretvalue = old.secret
    UnitIsDead = function() return false end
    -- 12. report and the message template
    SlashCmdList.KICKTALLY("report")
    state("/kicks report")
    print("     templates: " .. ns.Fill("Kicked {target} ({spell}) with {ability} #{count}", { target = "Bob", ability = "Kick", count = 2 })
        .. " | " .. ns.Fill("Interrupted {target}'s {spell}!", {}))
    -- 13. solo: auto has nowhere to post
    IsInGroup = function() return false end
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g13", 6552)
    fire("UNIT_SPELLCAST_INTERRUPTED", "target", "c13", 102, nil, 1)
    advance(1)
    state("solo"); print("     " .. lastLog())
    -- 13b. "Reset all data" asks, then clears everything
    local shown = nil
    StaticPopupDialogs = {}
    StaticPopup_Show = function(name) shown = name; StaticPopupDialogs[name].OnAccept() end
    ns.AskReset()
    print("  reset all data (" .. tostring(shown) .. " confirmed): " .. counts())
    StaticPopupDialogs, StaticPopup_Show = nil, nil
    -- 14. resize the window from its corner: rows that fit, then scroll the rest
    IsInGroup = function() return true end
    local win, grip = KickTallyFrame, KickTallyFrame.grip
    print("  state before resize: locked", db.locked, "collapsed", db.collapsed, "showWindow", db.showWindow, "grip", tostring(grip))
    db.locked, db.collapsed = false, false
    rawset(win, "GetWidth", function() return 300.4 end)
    rawset(win, "GetHeight", function() return 100.2 end)
    scripts[grip].OnMouseDown(grip, "LeftButton")
    scripts[win].OnSizeChanged(win)
    scripts[grip].OnMouseUp(grip)
    local shown = {}
    local function visible()
        local t = {}
        for _, f in ipairs(frames) do
            if rawget(f, "who") and f._shown and f.name then t[#t + 1] = rawget(f.name, "_text") end
        end
        return table.concat(t, ", ")
    end
    print(("  resized to %dx%d: %d of %d players fit: %s"):format(db.width, db.height, win.fit, win.listSize, visible()))
    scripts[win].OnMouseWheel(win, -1)
    print("  scrolled down: " .. visible())
    scripts[win].OnMouseWheel(win, 1)
    print("  scrolled back: " .. visible())
    -- 15. syncing with Grunk, who runs Kick Tally too
    wipe(db.total); ns.SetTest(false); db.collapsed = false; db.height = 200
    local sentBefore = #ADDON_SENT
    local function sent()
        local t = {}
        for i = sentBefore + 1, #ADDON_SENT do if ADDON_SENT[i]:find("^KickTally") then t[#t + 1] = ADDON_SENT[i] end end
        sentBefore = #ADDON_SENT
        return #t > 0 and table.concat(t, " | ") or "(nothing)"
    end
    fire("GROUP_ROSTER_UPDATE"); advance(2.5)
    print("  hello on joining:", sent())
    fire("CHAT_MSG_ADDON", "KickTally", "H", "PARTY", "Grunk-Forever")
    print("  Grunk says hello, we answer:", sent(), " synced:", tostring(ns.Synced().Grunk ~= nil))
    issecretvalue = function(v) return v == "SECRET" end
    fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "s1", "SECRET")
    fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate2", "s1c", "SECRET", "SECRET", 2)
    advance(1)
    issecretvalue = old.secret
    state("Grunk's kick by timing (waits for his copy)")
    fire("CHAT_MSG_ADDON", "KickTally", "C:1766:10", "PARTY", "Grunk-Forever")
    fire("CHAT_MSG_ADDON", "KickTally", "K:1766:Kobold Geomancer:Lightning Bolt", "PARTY", "Grunk-Forever")
    state("Grunk's copy sends it")
    fire("UNIT_SPELLCAST_SENT", "player", "Defias Pillager", "s2", 6552)
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "s2", 6552)
    fire("UNIT_SPELLCAST_INTERRUPTED", "target", "s2c", 102, nil, 1)
    advance(1)
    state("your Pummel"); print("     sent: " .. sent())
    local cds = {}
    for _, f in ipairs(frames) do
        if rawget(f, "who") and f._shown and rawget(f, "cdText") and f.cdText._shown then cds[#cds + 1] = f.who .. " " .. f.cdText._text .. "s" end
    end
    print("  cooldowns on the rows:", table.concat(cds, ", "))
    advance(11); ns.UpdateCooldowns()
    cds = {}
    for _, f in ipairs(frames) do
        if rawget(f, "who") and f._shown and rawget(f, "cdText") and f.cdText._shown then cds[#cds + 1] = f.who end
    end
    print("  11s later, still cooling:", #cds > 0 and table.concat(cds, ", ") or "(none)")
    -- boss fight: addon messages blocked, so Grunk is counted by timing again
    C_ChatInfo.InChatMessagingLockdown = function() return true end
    issecretvalue = function(v) return v == "SECRET" end
    fire("UNIT_SPELLCAST_SUCCEEDED", "party1", "s3", "SECRET")
    fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate2", "s3c", "SECRET", "SECRET", 2)
    advance(1)
    issecretvalue = old.secret
    state("boss fight, Grunk by timing"); print("     sent: " .. sent())
    C_ChatInfo.InChatMessagingLockdown = nil
    PARTY_UNITS = { party2 = "Sally" }; names.party1 = nil
    fire("GROUP_ROSTER_UPDATE")
    print("  Grunk left, still synced:", tostring(ns.Synced().Grunk ~= nil))
    GetTime, C_Timer.After, UnitName, UnitGUID, IsInGroup, UnitCanAttack, issecretvalue =
        old.GetTime, old.After, old.UnitName, old.UnitGUID, old.IsInGroup, old.UnitCanAttack, old.secret
end
if addonName == "KillClock" then
    local db = KillClockDB
    local now = 100
    local oldTime, oldSecret = GetTime, issecretvalue
    GetTime = function() return now end
    -- curves like the game's: step type holds each point's value until the next point
    Enum.LuaCurveType = { Linear = 0, Step = 1 }
    local function Curve()
        local c = { pts = {} }
        function c:SetType(t) self.type = t end
        function c:ClearPoints() self.pts = {} end
        function c:AddPoint(x, y) self.pts[#self.pts + 1] = { x, y } end
        function c:Evaluate(x)
            local p = self.pts
            if x <= p[1][1] then return p[1][2] end
            for i = #p, 1, -1 do if x >= p[i][1] then return p[i][2] end end
        end
        return c
    end
    C_CurveUtil = { CreateCurve = Curve }
    local share, hidden = 1, true
    UnitHealthPercent = function(unit, pred, curve)
        if curve then
            local v = curve:Evaluate(share)
            return hidden and { secret = v } or v
        end
        return hidden and "SECRET" or share
    end
    issecretvalue = function(v) return v == "SECRET" or type(v) == "table" and v.secret ~= nil end
    local function fmt(self, f, ...)
        local args = { ... }
        for i, a in ipairs(args) do if type(a) == "table" then args[i] = a.secret end end
        self._text = string.format(f, unpack(args))
    end
    rawset(ns.text, "SetFormattedText", fmt)
    rawset(ns.execText, "SetFormattedText", fmt)
    rawset(ns.focusText, "SetFormattedText", fmt)
    local function shown()
        if not KillClockFrame._shown then return "(hidden)" end
        local t = rawget(ns.text, "_text") or "?"
        if ns.execText._shown then t = t .. "  [" .. (rawget(ns.execText, "_text") or "?") .. "]" end
        return t
    end
    db.elites = false; db.label = false; db.minTime = 2
    SlashCmdList.KILLCLOCK("lock")
    if rawget(ns, "SetTest") then ns.SetTest(false) end
    UnitIsDeadOrGhost = function() return false end
    UnitCanAttack = function() return true end
    UnitClassification = function() return "elite" end

    fire("PLAYER_TARGET_CHANGED")
    fire("PLAYER_REGEN_DISABLED")
    ns.Update(); print("  just pulled: " .. shown())
    fire("UNIT_HEALTH", "nameplate1")           -- its plate (nameplate1 is the target) starts losing health
    now = now + 1; share = 0.95; ns.Update(); print("  1s in, 95%: " .. shown())
    now = now + 9; share = 0.9; ns.Update(); print("  10s in, 90%: " .. shown() .. "  (expect 1:30)")
    now = now + 20; share = 0.5; ns.Update(); print("  30s in, 50%: " .. shown() .. "  (expect 0:30, 20% in 0:18)")
    now = now + 30; share = 0.25; ns.Update(); print("  60s in, 25%: " .. shown() .. "  (expect 0:20, 20% in 0:04)")
    now = now + 0.5; share = 0.15; ns.Update(); print("  in execute range: " .. shown() .. "  (20% in 0:00)")
    db.execute = false; now = now + 0.5; ns.Update(); print("  execute line off: " .. shown())
    db.execute = true
    now = now + 0.2; share = 0.9999; ns.Update(); print("  barely scratched: " .. shown() .. "  (capped at 20:00)")
    now = now + 0.2; share = 0.0; ns.Update(); print("  0%: " .. shown())
    db.label = true; share = 0.5; now = now + 1; ns.Update(); print("  with label: " .. shown())
    db.label = false
    -- readable health (no curves on the client): works it out directly
    hidden = false; C_CurveUtil = nil; ns.BuildCurves(0, 1)
    now = now + 1; ns.Update(); print("  no curves, readable 50%: " .. shown())
    C_CurveUtil = { CreateCurve = Curve }; hidden = true
    -- dead target, combat over
    UnitIsDeadOrGhost = function() return true end; ns.Update(); print("  target dead: " .. shown())
    UnitIsDeadOrGhost = function() return false end
    fire("PLAYER_REGEN_ENABLED"); print("  combat over: " .. shown())
    -- elites only
    db.elites = true; UnitClassification = function() return "normal" end
    fire("PLAYER_REGEN_DISABLED"); fire("UNIT_HEALTH", "target"); now = now + 5; share = 0.5
    ns.Update(); print("  normal mob with elites-only: " .. shown())
    db.elites = false; ns.Update(); print("  same mob, all mobs: " .. shown())
    print(("  curve points: %d (the game allows 256)"):format(#ns.SAMPLES))
    -- focus clock
    db.focus = true
    fire("UNIT_HEALTH", "focus"); now = now + 10; share = 0.5
    ns.Update()
    print("  focus clock: " .. (KillClockFocusFrame._shown and (rawget(ns.focusText, "_text") or "?") or "(hidden)"))
    UnitIsUnit = function() return true end; ns.Update()
    print("  focus is also the target: " .. (KillClockFocusFrame._shown and "shown" or "(hidden)"))
    UnitIsUnit = nil; db.focus = false; ns.Update()
    -- nameplate times (1.2)
    db.plates = false; ns.Update()
    local function plateText(i)
        local plate = C_NamePlate.GetNamePlates()[i]
        local c = ns.plateClocks[plate]
        if not (c and c.frame._shown) then return "(hidden)" end
        return rawget(c.text, "_text") or "?"
    end
    print("  nameplates off: " .. plateText(1) .. " / " .. plateText(2))
    db.plates = true
    for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
        local c = ns.plateClocks[plate]
        if c then rawset(c.text, "SetFormattedText", fmt) end
    end
    ns.Update()
    for _, plate in ipairs(C_NamePlate.GetNamePlates()) do rawset(ns.plateClocks[plate].text, "SetFormattedText", fmt) end
    fire("UNIT_HEALTH", "nameplate2")
    now = now + 10; share = 0.5; ns.Update()
    print("  nameplates on, plate 2 hit 10s ago, 50%: " .. plateText(2) .. "  (expect 0:10)")
    assert(plateText(2) == "0:10", "nameplate time to die")
    assert(ns.plateClocks[C_NamePlate.GetNamePlates()[2]].exec._shown ~= true, "no execute line on nameplates")
    fire("NAME_PLATE_UNIT_REMOVED", "nameplate2"); print("  plate 2 gone: " .. plateText(2))
    assert(plateText(2) == "(hidden)", "plate clock hidden when its plate goes")
    db.plateSide = "right"; for _, c in pairs(ns.plateClocks) do c.styled = nil end; ns.Update()
    fire("PLAYER_REGEN_ENABLED"); print("  combat over, plates: " .. plateText(1) .. " / " .. plateText(2))
    assert(plateText(1) == "(hidden)", "plate clocks hidden after combat")
    db.plates = false; db.plateSide = "below"
    fire("PLAYER_REGEN_DISABLED")
    -- colours
    SlashCmdList.KILLCLOCK("colour red"); print("  colour red ->", db.colour)
    fire("PLAYER_REGEN_ENABLED")
    GetTime, issecretvalue = oldTime, oldSecret
end
if addonName == "BattleShoutReminder" then
    local old = { UnitClass = UnitClass, GetTime = GetTime, combat = UnitAffectingCombat, auras = C_UnitAuras,
                  secrets = C_Secrets, group = IsInGroup, exists = UnitExists }
    local now = 100
    GetTime = function() return now end
    local function kinds()
        local out = {}
        for _, s in ipairs(ns.lastShows or {}) do
            local extra = ""
            if s.kind == "party" then extra = "(" .. s.count .. ")" end
            if s.kind == "expiring" then extra = "(" .. math.ceil(s.remaining) .. "s)" end
            out[#out + 1] = s.b.key .. "=" .. s.kind .. extra
        end
        return #out > 0 and table.concat(out, " ") or "(nothing)"
    end
    local db = BattleShoutReminderDB
    if ns.SetTest then ns.SetTest(false) end
    -- warrior: Battle Shout only while fighting, timed from the cast in combat
    local AURAS = {}
    C_UnitAuras = { GetAuraDataBySpellName = function(u, name) return AURAS[u .. ":" .. name] end,
                    GetAuraDataByIndex = function(_, i) return AURAS[i] end }
    -- a level 60 warrior: the game only lists the top rank as known
    IsPlayerSpell = function(id) return id == 25289 end
    ns.Rebuild(); ns.Update()
    print("  level 60 warrior (rank 7 only), fighting, no shout:", kinds())
    IsPlayerSpell = function() return false end
    C_SpellBook = { FindSpellBookSlotForSpell = function(n) if n == "Battle Shout" then return 12, 0 end end }
    SPELLS[6673] = "Battle Shout"
    ns.Rebuild(); ns.Update()
    print("  warrior known only by name in the spellbook:", kinds())
    C_SpellBook = nil
    IsPlayerSpell = function(id) return id == 6673 end
    ns.Rebuild(); ns.Update()
    print("  warrior fighting, no shout:", kinds())
    local secret = true
    C_Secrets = { ShouldAurasBeSecret = function() return secret end }
    local played = #PLAYED
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 6673)
    print("  just cast it (in combat):", kinds())
    now = 212; ns.Update()
    print("  8s left:", kinds())
    now = 221; ns.Update()
    print("  ran out in combat:", kinds(), " sound:", #PLAYED > played)
    UnitAffectingCombat = function() return false end
    UnitExists = function(u) return u ~= "target" end
    ns.Update()
    print("  out of combat, no target:", kinds())
    secret = false

    -- mage: Arcane Intellect and Frost Armor out and about, party count
    UnitClass = function() return "Mage", "MAGE" end
    IsPlayerSpell = function(id) return id == 1459 or id == 168 end
    SPELLS = { [1459] = "Arcane Intellect", [168] = "Frost Armor", [23028] = "Arcane Brilliance" }
    ns.Rebuild()
    AURAS["player:Frost Armor"] = { expirationTime = now + 1700, duration = 1800 }
    ns.Update()
    print("  mage, no Arcane Intellect:", kinds())
    AURAS["player:Arcane Intellect"] = { expirationTime = now + 1790, duration = 1800 }
    IsInGroup = function() return true end
    AURAS["party1:Arcane Intellect"] = { expirationTime = now + 900, duration = 1800 }
    AURAS["party2:Arcane Brilliance"] = { expirationTime = now + 900, duration = 1800 }
    now = now + 3; ns.Update()
    print("  two of four party members missing it:", kinds())
    UnitClass = function(u) if u == "party3" then return "Warrior", "WARRIOR" end return "Mage", "MAGE" end
    now = now + 3; ns.Update()
    print("  one of those is a warrior (no mana):", kinds())
    AURAS["player:Frost Armor"] = { expirationTime = now + 40, duration = 1800 }
    now = now + 3; ns.Update()
    print("  armor 40s left (long buff, 60s warning):", kinds())
    IsResting = function() return true end
    ns.Update()
    print("  in a city:", kinds())
    IsResting = nil
    db.on.armor = false; ns.Update()
    print("  armor turned off:", kinds())
    db.on.armor = nil
    IsInGroup = old.group

    -- rogue: poisons on each weapon
    UnitClass = function() return "Rogue", "ROGUE" end
    IsPlayerSpell = function(id) return id == 2842 end
    ns.Rebuild()
    GetWeaponEnchantInfo = function() return true, 1800000, 0, 0, false, 0 end
    local oldItem, oldInfo = GetInventoryItemID, C_Item
    GetInventoryItemID = function(_, slot) if slot == 17 then return 1234 end end
    C_Item = { GetItemInfoInstant = function() return 1234, "", "", "", 0, 2 end }
    ns.Update()
    print("  rogue, off-hand dagger has no poison:", kinds())
    GetInventoryItemID = function() return nil end
    ns.Update()
    print("  no off-hand weapon:", kinds())
    GetInventoryItemID, C_Item = oldItem, oldInfo

    -- food and flask in a dungeon
    db.consumables = true
    IsInInstance = function() return true, "party" end
    AURAS[1] = { name = "Well Fed", expirationTime = now + 900 }
    ns.Update()
    print("  dungeon, fed, no flask:", kinds())
    db.consumables = false; IsInInstance = nil
    GetWeaponEnchantInfo = nil

    -- 1.3.x settings carry over
    print("  durations learned:", db.durations.intellect, db.durations.armor)

    UnitClass, GetTime, UnitAffectingCombat, C_UnitAuras, C_Secrets, UnitExists =
        old.UnitClass, old.GetTime, old.combat, old.auras, old.secrets, old.exists
    IsPlayerSpell, SPELLS = nil, nil
    ns.Rebuild()
end
if addonName == "PlateThreat" then
    local oldGroup, oldTime = IsInGroup, GetTime
    local now = 500
    GetTime = function() return now end
    local THREAT = {}
    UnitThreatSituation = function(_, u) return THREAT[u] end
    IsInGroup = function() return true end
    local w = PlateThreatWarning
    local function shown() return w:IsShown() and w.text:GetText() or "(hidden)" end
    local db = PlateThreatDB
    db.role = "dps"
    THREAT.nameplate1, THREAT.nameplate2 = 0, 0
    ns.CheckAggro(); print("  dps, low threat:", shown())
    local played = #PLAYED
    THREAT.nameplate1 = 1
    ns.CheckAggro(); print("  dps, above the tank:", shown(), " sound:", #PLAYED > played)
    THREAT.nameplate1, THREAT.nameplate2 = 3, 2
    now = now + 3; played = #PLAYED
    ns.CheckAggro(); print("  dps, pulled two:", shown(), " sound:", #PLAYED > played)
    IsInGroup = function() return false end
    ns.CheckAggro(); print("  solo:", shown())
    IsInGroup = function() return true end
    db.role = "tank"
    THREAT.nameplate1, THREAT.nameplate2 = 3, 3
    ns.CheckAggro(); print("  tank, holding both:", shown())
    THREAT.nameplate2 = 2
    ns.CheckAggro(); print("  tank, someone close on one:", shown())
    THREAT.nameplate2 = 0
    ns.CheckAggro(); print("  tank, lost one:", shown())
    do -- 1.6.0: the mob is marked on its plate
        local marked = {}
        for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
            local m = ns.Marker(plate)
            if m and m:IsShown() then
                local r = m.edges[1]._vc or m.edges[1].vertexColor
                marked[#marked + 1] = plate.namePlateUnitToken
            end
        end
        print("  marked plates:", #marked > 0 and table.concat(marked, ", ") or "(none)")
    end
    local oldName = UnitName
    UnitName = function(u) return u == "nameplate2" and "Defias Thug" or "Someone" end
    ns.CheckAggro(); print("  tank, lost one, named:", shown())
    UnitName = function() error("secret") end
    ns.CheckAggro(); print("  tank, lost one, name hidden:", shown())
    UnitName = oldName
    db.warnClose = false; THREAT.nameplate2 = 2
    ns.CheckAggro(); print("  tank, close but early warning off:", shown())
    db.warnClose = true
    db.role = "auto"
    GetShapeshiftFormID = function() return 18 end
    print("  auto in Defensive Stance is tank:", ns.IsTank())
    UnitGroupRolesAssigned = function() return "DAMAGER" end
    print("  auto with a DPS group role is tank:", ns.IsTank())
    -- 1.5.1: the stance bar, Righteous Fury, and no tank sign at all
    GetShapeshiftFormID = function() return 0 end
    GetNumShapeshiftForms = function() return 2 end
    local ACTIVE = 2
    GetShapeshiftFormInfo = function(i) return 1, i == ACTIVE, true, i == 1 and 2457 or 71 end
    print("  Defensive Stance on the stance bar is tank:", ns.IsTank())
    ACTIVE = 1
    print("  Battle Stance with a DPS role is tank:", ns.IsTank())
    GetNumShapeshiftForms, GetShapeshiftFormInfo = nil, nil
    local oldAura = C_UnitAuras.GetPlayerAuraBySpellID
    local oldCombat = UnitAffectingCombat; UnitAffectingCombat = function() return false end
    C_UnitAuras.GetPlayerAuraBySpellID = function(id) if id == 25780 then return { spellId = id } end end
    fire("UNIT_AURA", "player")
    C_UnitAuras.GetPlayerAuraBySpellID = function() return nil end
    UnitAffectingCombat = function() return true end
    fire("UNIT_AURA", "player")
    print("  paladin with Righteous Fury, buffs hidden in combat, is tank:", ns.IsTank())
    THREAT.nameplate1, THREAT.nameplate2 = 3, 3; warn = nil
    ns.CheckAggro(); print("  holding both as a paladin tank:", shown())
    UnitAffectingCombat = function() return false end; fire("PLAYER_REGEN_ENABLED")
    UnitAffectingCombat = oldCombat
    print("  Righteous Fury dropped, out of combat, is tank:", ns.IsTank())
    C_UnitAuras.GetPlayerAuraBySpellID = oldAura
    UnitGroupRolesAssigned, GetShapeshiftFormID, UnitThreatSituation = nil, nil, nil
    IsInGroup, GetTime = oldGroup, oldTime
end

-- Plate Threat 1.7: the group threat list
if addonName == "PlateThreat" then
    print("Plate Threat 1.7: group threat list")
    local db = PlateThreatDB
    local old = { IsInGroup, UnitExists, UnitName, UnitClass, UnitDetailedThreatSituation, issecretvalue, UnitCanAttack }
    local list = PlateThreatList
    local PARTY = { player = "Miff", party1 = "Tanky", party2 = "Frosty", party3 = "Healbot" }
    local PCT = { player = 80, party1 = 100, party2 = 95, party3 = nil }
    local TANK = { party1 = true }
    IsInGroup = function() return true end
    UnitExists = function(u) return PARTY[u] ~= nil or u == "target" end
    UnitName = function(u) return u == "target" and "Defias Pillager" or PARTY[u] end
    UnitClass = function() return "Warrior", "WARRIOR" end
    UnitCanAttack = function() return true end
    UnitDetailedThreatSituation = function(u) return TANK[u] or false, 1, PCT[u], PCT[u], 1000 end
    db.list = false
    ns.RefreshList(true, false); print("  off by default:", list:IsShown() and "shown" or "hidden")
    db.list = true
    ns.RefreshList(true, false)
    local order = {}
    for _, e in ipairs(ns.ReadThreatList()) do order[#order + 1] = PARTY[e.unit] .. "=" .. tostring(e.pct) .. (e.tank and "(tank)" or "") end
    print("  in combat in a party:", list:IsShown() and "shown" or "hidden", "title:", list.title:GetText(), "order:", table.concat(order, " "))
    assert(order[1] == "Tanky=100(tank)" and order[2] == "Frosty=95" and order[3] == "Miff=80" and #order == 3, "threat list order")
    ns.RefreshList(false, false); print("  out of combat:", list:IsShown() and "shown" or "hidden")
    assert(not list:IsShown(), "list hidden out of combat")
    IsInGroup = function() return false end
    ns.RefreshList(true, false); print("  solo:", list:IsShown() and "shown" or "hidden")
    assert(not list:IsShown(), "list hidden solo")
    IsInGroup = function() return true end
    -- hidden values: still listed, tank first, rest in group order
    issecretvalue = function(v) return v == "SECRET" end
    PCT = { player = "SECRET", party1 = "SECRET", party2 = "SECRET" }
    order = {}
    for _, e in ipairs(ns.ReadThreatList()) do order[#order + 1] = PARTY[e.unit] .. (e.tank and "(tank)" or "") end
    print("  hidden threat values:", table.concat(order, " "))
    assert(order[1] == "Tanky(tank)" and #order == 3, "secret threat list")
    ns.RefreshList(true, false)
    assert(list:IsShown(), "list shown with secret values")
    -- a raid: raid1..N, capped at the rows setting, highest first
    issecretvalue = function() return false end
    local oldRaid, oldNum = IsInRaid, GetNumGroupMembers
    IsInRaid = function() return true end
    GetNumGroupMembers = function() return 10 end
    PARTY = {}; PCT = {}; TANK = { raid3 = true }
    for i = 1, 10 do PARTY["raid" .. i] = "R" .. i; PCT["raid" .. i] = i * 9 end
    PCT.raid3 = 100
    local raidOrder = {}
    for _, e in ipairs(ns.ReadThreatList()) do raidOrder[#raidOrder + 1] = PARTY[e.unit] end
    print("  raid of 10:", table.concat(raidOrder, " "))
    assert(raidOrder[1] == "R3" and raidOrder[2] == "R10" and #raidOrder == 10)
    db.listRows = 4; ns.RefreshList(true, false)
    assert(list:IsShown())
    db.listRows = 6
    IsInRaid, GetNumGroupMembers = oldRaid, oldNum
    ns.RefreshList(false, true); print("  test mode sample:", list:IsShown() and "shown" or "hidden", list.title:GetText())
    ns.SetListMoving(true); print("  moving:", list:IsShown() and "shown" or "hidden")
    assert(list:IsShown())
    ns.SetListMoving(false)
    assert(not list:IsShown(), "hidden again once locked, out of combat")
    db.list = false
    ns.SetListMoving(true); print("  moving with the list off:", list:IsShown() and "shown" or "hidden")
    assert(list:IsShown(), "moving shows the sample even with the list off")
    ns.SetListMoving(false); assert(not list:IsShown())
    IsInGroup, UnitExists, UnitName, UnitClass, UnitDetailedThreatSituation, issecretvalue, UnitCanAttack = unpack(old)
    db.list = false
end

-- Plate Threat 1.7.4: hidden numbers still get a colour from the threat status
if addonName == "PlateThreat" and ns.UpdatePlate then
    print("Plate Threat 1.7.4: colour when the numbers are hidden")
    local old = { UnitDetailedThreatSituation, UnitThreatSituation, issecretvalue, UnitAffectingCombat, UnitCanAttack, GetThreatStatusColor }
    issecretvalue = function(v) return v == "SECRET" end
    UnitAffectingCombat = function() return true end
    UnitCanAttack = function() return true end
    GetThreatStatusColor = nil
    -- like Forever for a DPS: every detailed value hidden
    UnitDetailedThreatSituation = function() return "SECRET", "SECRET", "SECRET", "SECRET", "SECRET" end
    local STATUS = 1
    UnitThreatSituation = function() return STATUS end
    local plate = C_NamePlate.GetNamePlates()[1]
    ns.UpdatePlate(plate)
    local c = ns.Label(plate).text._color
    print("  above the tank, numbers hidden:", c and table.concat(c, ",") or "(none)")
    assert(c and c[1] == 1 and c[2] == 0.9 and c[3] == 0.2, "yellow above the tank, not white")
    STATUS = 0
    ns.UpdatePlate(plate)
    c = ns.Label(plate).text._color
    assert(c[1] == 0.4 and c[2] == 1 and c[3] == 0.4, "green while safe")
    STATUS = "SECRET"
    ns.UpdatePlate(plate)
    c = ns.Label(plate).text._color
    assert(c[1] == 1 and c[2] == 1 and c[3] == 1, "white only when the status is hidden too")
    -- the target frame box
    local oldTesting = PlateThreatDB.portrait
    PlateThreatDB.portrait = true
    STATUS = 1
    ns.UpdateTargetBox()
    local b = ns.TargetBox()
    if b then
        local vc
        rawset(b.bg, "SetVertexColor", function(_, r, g, bl) vc = { r, g, bl } end)
        ns.UpdateTargetBox()
        print("  target box above the tank:", vc and table.concat(vc, ",") or "(none)")
        assert(vc and vc[1] == 1 and vc[2] == 0.9 and vc[3] == 0.2, "target box yellow above the tank")
        rawset(b.bg, "SetVertexColor", nil)
    end
    PlateThreatDB.portrait = oldTesting
    UnitDetailedThreatSituation, UnitThreatSituation, issecretvalue, UnitAffectingCombat, UnitCanAttack, GetThreatStatusColor = unpack(old, 1, 6)
    ns.UpdatePlate(plate)
end
if addonName == "MageServices" then
    -- 2.0.0: invite everyone going to the same city, rune counts, tidy the group after a portal
    local strip = function(x) return (tostring(x):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    wipe(ns.requests); ns.db.scope = "all"; ns.db.autoInvite = false
    if ns.SetPaused then ns.SetPaused(false) end
    ns.HandleChat("LF port to UC pls", "Ada Lovelock", "local")
    ns.HandleChat("anyone port undercity", "Bram Stoker", "local")
    ns.HandleChat("LF portal to UC", "Cass Wren", "local")
    ns.HandleChat("anyone port tb?", "Dov Tauren", "local")
    ns.Refresh()
    local allRow
    for _, f in ipairs(frames) do
        if rawget(f, "all") and f._shown and f.req and f.req.display == "Bram Stoker" then allRow = f end
    end
    print("  'All' button on an Undercity row:", allRow and allRow.all._shown, allRow and allRow.all.text._text)
    local tbRow
    for _, f in ipairs(frames) do
        if rawget(f, "all") and f._shown and f.req and f.req.display == "Dov Tauren" then tbRow = f end
    end
    print("  'All' button on the lone TB row:", tbRow and tostring(tbRow.all._shown))
    local before = #INVITES
    scripts[allRow.all].OnClick(allRow.all)
    local got = {}
    for i = before + 1, #INVITES do got[#got + 1] = INVITES[i] end
    print("  invited:", table.concat(got, ", "))
    -- someone already in the group is skipped
    PARTY_UNITS.party1 = "Ada Lovelock"; fire("GROUP_ROSTER_UPDATE")
    ns.Refresh()
    print("  with Ada grouped, button says:", allRow.all.text._text)

    -- runes
    local RUNES = { [17031] = 12, [17032] = 6 }
    C_Item = C_Item or {}
    local oldCount = C_Item.GetItemCount
    C_Item.GetItemCount = function(id) return RUNES[id] or 0 end
    local oldIPS = IsPlayerSpell
    IsPlayerSpell = function(id) return id == 11418 or id == 3563 end
    SPELLS = SPELLS or {}
    SPELLS[11418] = "Portal: Undercity"
    ns.db.runeLow = 5; ns.db.portalRunes = nil
    ns.CheckRunes()
    print("  footer runes:", strip(MageServicesFrame.runes._text))
    local chatBefore = #log
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11418)
    RUNES[17032] = 4
    fire("BAG_UPDATE_DELAYED")
    print("  after a portal used one: seen using runes =", ns.db.portalRunes, " warning:", strip(log[#log] or ""):sub(1, 60), " footer:", strip(MageServicesFrame.runes._text))
    local n = #log
    fire("BAG_UPDATE_DELAYED")
    print("  warned only once:", #log == n)
    ns.db.runeCount = false; ns.UpdateRunes(); print("  rune counts off:", MageServicesFrame.runes._shown)
    ns.db.runeCount = true

    -- after the portal: Ada (invited) goes through, Eve (a friend, never asked) stays
    ns.db.kickAfterPort = true
    PARTY_UNITS.party2 = "Eve Friend"; fire("GROUP_ROSTER_UPDATE")
    local visible = { party1 = true, party2 = true }
    UnitIsVisible = function(u) return visible[u] end
    UnitIsGroupLeader = function() return true end
    local kicked = {}
    C_PartyInfo.UninviteUnit = function(name) kicked[#kicked + 1] = name end
    ns.invited[ns.NameKey("Ada Lovelock")] = GetTime()
    fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11418)
    ns.CheckGroup(); print("  both still here:", #kicked)
    visible.party1, visible.party2 = false, false
    ns.CheckGroup(); print("  both gone from view, removed:", table.concat(kicked, ", "))
    ns.db.kickAfterPort = false

    C_Item.GetItemCount = oldCount; IsPlayerSpell = oldIPS
    UnitIsVisible, UnitIsGroupLeader, C_PartyInfo.UninviteUnit = nil, nil, nil
    PARTY_UNITS.party1, PARTY_UNITS.party2 = nil, nil; fire("GROUP_ROSTER_UPDATE")
    wipe(ns.requests); ns.Refresh()

    -- 2.1.0: Advertise
    local oldTime, oldClass = GetTime, UnitClass
    local now = 5000
    GetTime = function() return now end
    UnitFactionGroup = function() return "Horde" end
    IsPlayerSpell = function(id) return id == 11418 or id == 11420 end
    C_SpellBook = { FindSpellBookSlotForSpell = function(x) if x == "Portal: Undercity" or x == "Portal: Thunder Bluff" or x == "Conjure Water" or x == 11418 or x == 11420 then return 5 end return nil end }
    ns.SpellsChanged()
    ZONE_NOW = "Orgrimmar"
    ns.db.adChannel = "trade"
    ns.db.adMsg = ns.defaults.adMsg
    print("  advert: " .. ns.FillAd(ns.db.adMsg))
    local n0 = #ns.requests
    ns.HandleChat(ns.FillAd(ns.db.adMsg), "Other Mage", "local")
    print("  another mage's Mage Services lists it as a request: " .. tostring(#ns.requests > n0))
    GetChannelList = function() return 1, "General - Orgrimmar", false, 2, "Trade - City", false end
    local before = #SENT_CHAT
    SlashCmdList.MAGESERVICES("ad")
    print("  posted: " .. (SENT_CHAT[before + 1] or "(nothing)"))
    now = now + 60
    SlashCmdList.MAGESERVICES("ad")
    print("  a minute later: " .. (SENT_CHAT[before + 2] or "(nothing)") .. " / " .. strip(log[#log] or ""))
    print("  button says: " .. MageServicesFrame.ad.text._text)
    now = now + 200
    ns.db.adChannel = "general"; SlashCmdList.MAGESERVICES("ad")
    print("  in General: " .. (SENT_CHAT[before + 2] or "(nothing)"))
    now = now + 200
    GetChannelList = function() return 1, "General - Durotar", false end
    ns.db.adChannel = "trade"; SlashCmdList.MAGESERVICES("ad")
    print("  no Trade here: " .. strip(log[#log] or ""))
    -- idle bar
    wipe(ns.requests); ns.db.idleBar = false; ns.Refresh()
    print("  no requests, idle bar off: window " .. tostring(MageServicesFrame._shown))
    ns.db.idleBar = true; ns.Refresh()
    print("  no requests, idle bar on: window " .. tostring(MageServicesFrame._shown))
    scripts[MageServicesFrame.close].OnClick(MageServicesFrame.close); ns.Refresh()
    print("  closed with x: window " .. tostring(MageServicesFrame._shown))
    ns.db.idleBar = false
    GetTime = oldTime; IsPlayerSpell, C_SpellBook, GetChannelList = nil, nil, nil; ns.SpellsChanged()
end

-- Mage Services 2.3.2: adverts, other mages and Dalaran (pektics on CurseForge)
if addonName == "MageServices" then
    print("Mage Services 2.3.2: who counts as a customer")
    local db = MageServicesDB
    local opts = { ports = true, water = true, faction = "Horde", custom = {}, excludes = {} }
    local function kind(line)
        local info, why = ns.Classify(line, opts)
        return info and (info.kind .. (info.dest and (":" .. info.dest) or "")) or ("skip" .. (why and (":" .. why) or ""))
    end
    local cases = {
        -- adverts: skipped
        { "Mage here, ports to UC Org TB, tips appreciated", "skip:advert" },
        { "Mage here! Any port, PST", "skip:advert" },
        { "Enchanter LF customers, can do crusader, and need port? whisper", "skip:advert" },
        { "Enchanting: fiery and crusader, anyone need? also have water", "skip:advert" },
        { "Free ports to Org, mage LF work", "skip:advert" },
        { "Mage services: portals and water, whisper me", "skip:advert" },
        { "Ports to Org UC TB, whisper me any time", "skip:advert" },
        { "porting to all cities, tips welcome", "skip:advert" },
        { "WTS portals to all cities 5s", "skip:advert" },
        -- places you can't portal to: skipped
        { "LF port to Dalaran", "skip:elsewhere" },
        { "anyone port dal pls", "skip:elsewhere" },
        { "need a portal to shattrath", "skip:elsewhere" },
        { "lf mage port to theramore?", "skip:elsewhere" },
        -- real customers: still requests
        { "LF port to UC pls", "port:Undercity" },
        { "any mage here? need port to org", "port:Orgrimmar" },
        { "LF mage services, port to TB", "port:Thunder Bluff" },
        { "anyone free to port me to UC? will tip", "port:Undercity" },
        { "WTB port to UC or TB", "port:Undercity" },
        { "LF port from Dalaran to Org", "port:Orgrimmar" },
        { "anyone port to UC or dal?", "port:Undercity" },
        { "WTB mage water x40", "water" },
        { "LF port", "port" },
    }
    local bad = 0
    for _, c in ipairs(cases) do
        local got = kind(c[1])
        if got ~= c[2] then bad = bad + 1; print("  WRONG:", c[1], "->", got, "expected", c[2]) end
    end
    print(("  %d lines, %d as expected"):format(#cases, #cases - bad))
    assert(bad == 0, "classification")
    -- turned off: adverts and far places come back as requests
    opts.ignoreAds, opts.ignoreElsewhere = false, false
    print("  checks off:", kind("Mage here, ports to UC Org TB, tips appreciated"), kind("LF port to Dalaran"))
    assert(kind("LF port to Dalaran") == "port" and kind("Mage here, ports to UC Org TB, tips appreciated"):find("^port"))
    opts.ignoreAds, opts.ignoreElsewhere = nil, nil

    -- through the chat path: an advertiser's later lines are skipped for 20 minutes, mages always
    local oldInfo, oldTime, oldAuto, oldInvite = GetPlayerInfoByGUID, GetTime, db.autoInvite, C_PartyInfo and C_PartyInfo.InviteUnit
    local invited = {}
    if C_PartyInfo then C_PartyInfo.InviteUnit = function(n) invited[#invited + 1] = n end end
    InviteUnit = function(n) invited[#invited + 1] = n end
    local now = 5000
    GetTime = function() return now end
    GetPlayerInfoByGUID = function(guid) if guid == "Player-1-MAGE" then return "Mage", "MAGE" end return "Warrior", "WARRIOR" end
    db.autoInvite = true
    db.chTrade = true
    wipe(ns.requests)
    local function has(name) for _, r in ipairs(ns.requests) do if r.display == name or r.first == name then return true end end return false end
    ns.HandleChat("Enchanter here, LF customers, crusader and mongoose", "Enchy-Realm", "other", false, nil, "Player-1-WARR")
    ns.HandleChat("anyone need a port to UC? inv me", "Enchy-Realm", "other", false, nil, "Player-1-WARR")
    print("  enchanter's advert then a port line:", has("Enchy"), " invited:", #invited)
    assert(not has("Enchy") and #invited == 0, "an advertiser's next line is skipped")
    now = now + 21 * 60
    ns.HandleChat("LF port to UC pls", "Enchy-Realm", "other", false, nil, "Player-1-WARR")
    print("  21 minutes later, asking:", has("Enchy"))
    assert(has("Enchy"), "the memory runs out")
    ns.HandleChat("LF port to UC", "Frosty-Realm", "other", false, nil, "Player-1-MAGE")
    print("  another mage's line:", has("Frosty"))
    assert(not has("Frosty"), "other mages are skipped")
    db.ignoreMages = false
    ns.HandleChat("LF port to UC", "Frosty-Realm", "other", false, nil, "Player-1-MAGE")
    print("  with Skip other mages off:", has("Frosty"))
    assert(has("Frosty"))
    db.ignoreMages = true
    ns.HandleChat("LF port to Dalaran pls", "Dally-Realm", "other", false, nil, "Player-1-WARR")
    print("  Dalaran request:", has("Dally"), " invited:", table.concat(invited, ", "))
    assert(not has("Dally"))
    for _, n in ipairs(invited) do assert(not n:find("Dally") and not n:find("Frosty-Realm") or n:find("Frosty"), "no invite for skipped lines") end
    wipe(ns.requests); wipe(ns.advertisers)
    GetPlayerInfoByGUID, GetTime, db.autoInvite = oldInfo, oldTime, oldAuto
    if C_PartyInfo then C_PartyInfo.InviteUnit = oldInvite end
    InviteUnit = nil
end

-- Mage Services 2.4.0: show or hide the window, minimap icon, ignored players
-- (suggestions on CurseForge)
if addonName == "MageServices" then
    print("Mage Services 2.4.0: show or hide the window, ignore players")
    local db = MageServicesDB
    local win, cast = MageServicesFrame, MageServicesCastButton
    local function has(name) for _, r in ipairs(ns.requests) do if r.display == name then return true end end return false end
    local function lastChat() return ((log[#log] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    local oldPaused = MageServicesCharDB.paused
    MageServicesCharDB.paused = nil
    wipe(ns.requests); db.idleBar = false; db.scope = "all"; db.autoInvite = false
    ns.SetWindowHidden(false)
    scripts[win.close].OnClick(win.close) -- back to normal: no requests, no bar

    -- hide and show
    ns.HandleChat("LF port to UC pls", "Port Customer", "say")
    print("  a request: window", win._shown, " portal button", cast._shown)
    assert(win._shown and cast._shown)
    MageServices_ToggleWindow()
    ns.Refresh()
    print("  toggled: hidden saved", db.windowHidden, " window", win._shown, " portal button", cast._shown, " said:", lastChat():sub(1, 60))
    assert(db.windowHidden and not win._shown and not cast._shown)
    ns.HandleChat("WTB water pls", "Water Customer", "say")
    local mini = MageServicesMinimapButton
    print("  another request while hidden: listed", has("Water Customer"), " window", win._shown, " icon count", mini.count._text)
    assert(has("Water Customer") and not win._shown and mini.count._text == "2")
    MageServices_ToggleWindow()
    print("  toggled back: hidden saved", db.windowHidden, " window", win._shown, " portal button", cast._shown, " icon count", mini.count._text == "" and "none" or mini.count._text)
    assert(not db.windowHidden and win._shown and cast._shown and mini.count._text == "")
    wipe(ns.requests); ns.Refresh()
    print("  shown by hand, no requests: slim bar", win._shown)
    assert(win._shown, "shown by hand stays up as a slim bar")
    scripts[win.close].OnClick(win.close); ns.Refresh()
    print("  closed with x: window", win._shown)
    assert(not win._shown)
    ns.HandleChat("LF port to UC pls", "Port Customer", "say")
    wipe(ns.requests); ns.Refresh()
    print("  a request came and went after x: window", win._shown)
    assert(not win._shown, "x ends the slim bar")

    -- /ms hide, /ms show and the test button
    local slash = SlashCmdList.MAGESERVICES
    slash("hide"); ns.HandleChat("LF port to UC pls", "Port Customer", "say")
    print("  /ms hide then a request: window", win._shown)
    assert(db.windowHidden and not win._shown)
    slash("show")
    print("  /ms show: window", win._shown)
    assert(not db.windowHidden and win._shown)
    slash("hide"); wipe(ns.requests); ns.Refresh()
    slash("test")
    print("  test requests while hidden: window", win._shown)
    assert(not db.windowHidden and win._shown, "the test shows the window")
    wipe(ns.requests); scripts[win.close].OnClick(win.close); ns.Refresh()

    -- the minimap icon
    ns.HandleChat("LF port to UC pls", "Port Customer", "say")
    scripts[mini].OnClick(mini, "LeftButton")
    print("  icon click: hidden", db.windowHidden, " window", win._shown)
    assert(db.windowHidden and not win._shown)
    scripts[mini].OnEnter(mini)
    scripts[mini].OnClick(mini, "LeftButton")
    print("  icon click again: hidden", db.windowHidden, " window", win._shown)
    assert(not db.windowHidden and win._shown)
    Settings._panel._shown = false
    scripts[mini].OnClick(mini, "RightButton")
    print("  icon right-click: settings open", Settings._panel._shown, " window still", win._shown)
    assert(Settings._panel._shown and not db.windowHidden)
    rawset(Minimap, "GetCenter", function() return 100, 100 end)
    rawset(Minimap, "GetEffectiveScale", function() return 1 end)
    GetCursorPosition = function() return 100, 180 end -- straight above
    scripts[mini].OnDragStart(mini); scripts[mini].OnUpdate(mini); scripts[mini].OnDragStop(mini)
    print("  dragged above the minimap: angle", db.minimapAngle, " dragging still", tostring(scripts[mini].OnUpdate ~= nil))
    assert(db.minimapAngle == 90 and scripts[mini].OnUpdate == nil)
    GetCursorPosition = nil; db.minimapAngle = 200
    slash("icon")
    print("  /ms icon: setting", db.minimapIcon, " icon shown", mini._shown)
    assert(not db.minimapIcon and not mini._shown)
    slash("icon")
    assert(db.minimapIcon and mini._shown)

    -- the minimap's addon button
    MageServices_OnAddonCompartmentClick("MageServices", "LeftButton")
    print("  addon button click: hidden", db.windowHidden)
    assert(db.windowHidden)
    MageServices_OnAddonCompartmentClick("MageServices", { buttonName = "LeftButton" })
    print("  addon button click (newer client): hidden", db.windowHidden)
    assert(not db.windowHidden)
    Settings._panel._shown = false
    MageServices_OnAddonCompartmentClick("MageServices", "RightButton")
    print("  addon button right-click: settings open", Settings._panel._shown, " hidden", db.windowHidden)
    assert(Settings._panel._shown and not db.windowHidden)
    wipe(ns.requests); scripts[win.close].OnClick(win.close); ns.Refresh()

    -- ignored players
    local oldIgnored = db.ignored
    db.ignored = {}; ns.RebuildIgnored()
    print("  empty list says:", (ns.IgnoredLine():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    slash("ignore scam-artist")
    print("  /ms ignore scam-artist:", db.ignored[1], " said:", lastChat())
    assert(db.ignored[1] == "Scam Artist")
    ns.HandleChat("LF port to UC pls", "Scam-Artist", "say")
    ns.HandleChat("WTB water", "scam artist", "say")
    print("  their requests listed:", has("Scam Artist"))
    assert(not has("Scam Artist"))
    db.autoReply = true
    local before = #SENT_CHAT
    fire("CHAT_MSG_WHISPER", "can you port me to uc?", "Scam-Artist")
    print("  their whisper got a reply:", #SENT_CHAT > before)
    assert(#SENT_CHAT == before, "no automatic reply to ignored players")
    fire("CHAT_MSG_WHISPER", "can you port me to uc?", "Real Customer")
    print("  someone else's whisper got a reply:", #SENT_CHAT > before)
    assert(#SENT_CHAT > before, "the automatic reply works for everyone else")
    db.autoReply = false
    slash("ignore Scam Artist")
    print("  again:", lastChat())
    assert(#db.ignored == 1)

    -- shift-click the x on a row
    ns.HandleChat("LF port to UC pls", "Pest Person", "say")
    ns.HandleChat("LF port to UC too", "Good Customer", "say")
    local row
    for _, f in ipairs(frames) do
        local r = rawget(f, "req")
        if r and r.display == "Pest Person" and rawget(f, "dismiss") then row = f end
    end
    IsShiftKeyDown = function() return true end
    scripts[row.dismiss].OnClick(row.dismiss)
    IsShiftKeyDown = nil
    print("  shift-click x: ignored", db.ignored[2], " still listed", has("Pest Person"), " others kept", has("Good Customer"))
    assert(db.ignored[2] == "Pest Person" and not has("Pest Person") and has("Good Customer"))
    for _, f in ipairs(frames) do
        local r = rawget(f, "req")
        if r and r.display == "Good Customer" and rawget(f, "dismiss") then row = f end
    end
    scripts[row.dismiss].OnClick(row.dismiss)
    print("  plain click x: dismissed", not has("Good Customer"), " ignored", tostring(db.ignored[3]))
    assert(not has("Good Customer") and db.ignored[3] == nil)

    -- with them targeted
    local oldFull, oldIsPlayer = ns.UnitFull, UnitIsPlayer
    ns.UnitFull = function(u) if u == "target" then return "Target-Tom" end return oldFull(u) end
    UnitIsPlayer = function(u) return u == "target" end
    slash("ignore")
    print("  /ms ignore with a target:", db.ignored[3])
    assert(db.ignored[3] == "Target Tom")
    ns.UnitFull, UnitIsPlayer = oldFull, oldIsPlayer

    -- the settings page boxes: add, then remove, and they empty themselves
    ns.RefreshOptions()
    local boxes = {}
    for _, f in ipairs(frames) do
        if f._kind == "EditBox" and onPage(f) then boxes[#boxes + 1] = f end
    end
    local addBox, removeBox = boxes[1], boxes[2]
    addBox:SetText("  box person "); scripts[addBox].OnEditFocusLost(addBox)
    print("  typed in Ignore a player:", db.ignored[4], " box now:", "'" .. addBox._text .. "'", " saved key:", tostring(db.ignoreAdd))
    assert(db.ignored[4] == "Box Person" and addBox._text == "" and db.ignoreAdd == nil)
    print("  list:", ns.IgnoredLine())
    removeBox:SetText("2"); scripts[removeBox].OnEditFocusLost(removeBox)
    print("  Stop ignoring 2:", lastChat(), " box now:", "'" .. removeBox._text .. "'")
    assert(#db.ignored == 3 and not ns.IsIgnored("Pest Person") and removeBox._text == "")
    ns.HandleChat("LF port to UC pls", "Pest Person", "say")
    print("  their request after:", has("Pest Person"))
    assert(has("Pest Person"))
    slash("unignore box-person")
    slash("unignore Nobody Here")
    print("  unignore someone not on it:", lastChat())
    slash("ignored")
    print("  /ms ignored:", lastChat())
    assert(#db.ignored == 2 and not ns.IsIgnored("Box Person"))

    db.ignored = oldIgnored; ns.RebuildIgnored()
    wipe(ns.requests); scripts[win.close].OnClick(win.close); ns.Refresh()
    MageServicesCharDB.paused = oldPaused
end
if addonName == "TargetArrow" then
    local db = TargetArrowDB
    local function arrows()
        return ("main %s on %s, second %s on %s"):format(
            ns.main.frame._shown and "shown" or "hidden", tostring(ns.main.plate and ns.main.plate.namePlateUnitToken),
            ns.second.frame._shown and "shown" or "hidden", tostring(ns.second.plate and ns.second.plate.namePlateUnitToken))
    end
    db.second = "off"; ns.Update(); print("  second arrow off: " .. arrows())
    GetRaidTargetIndex = function(u) if u == "nameplate2" then return 8 end end
    SlashCmdList.TARGETARROW("marker skull"); print("  skull on nameplate2: " .. arrows())
    GetRaidTargetIndex = function(u) if u == "nameplate1" then return 8 end end
    ns.Update(); print("  skull moved to your target: " .. arrows())
    SlashCmdList.TARGETARROW("focus"); print("  focus (same mob as target): " .. arrows(), db.second)
    SlashCmdList.TARGETARROW("second purple"); print("  second colour:", db.secondColour)
    GetRaidTargetIndex = nil; db.second = "off"; ns.Update()
    -- 1.4.0: pick your arrow
    local loads = {}
    for _, a in ipairs({ ns.main, ns.second }) do
        a.tex.SetTexture = function(self, f) self._tex = f; self._atlas = nil; return loads[f] ~= false end
        a.tex.SetAtlas = function(self, n) self._atlas = n; self._tex = nil end
        a.tex.SetRotation = function(self, r) self._rot = r end
    end
    C_Texture = { GetAtlasInfo = function(n) if n == "NPE_ArrowDown" then return {} end end }
    print("  default arrow:", db.style)
    for _, k in ipairs(ns.STYLE_ORDER) do
        SlashCmdList.TARGETARROW("style " .. k)
        local t = ns.main.tex
        print(("  %-8s main: %-45s rotated: %-4s second: %s"):format(k, tostring(t._atlas or t._tex),
            tostring((t._rot or 0) ~= 0), tostring(ns.second.tex.style)))
    end
    loads["Interface\\AddOns\\TargetArrow\\Arrows\\pin"] = false
    ns.main.tex.style, ns.second.tex.style = nil, nil
    ns.Update(); print("  a file that won't load falls back to:", ns.main.tex.style)
    SlashCmdList.TARGETARROW("style banana"); print("  " .. tostring(log[#log]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    db.style = "nonsense"; ns.Update(); print("  an unknown saved arrow becomes:", db.style)
end
if addonName == "OverpowerPlates" then
    -- 2.0.0 Proc Plates: Revenge, Riposte, Counterattack, Mongoose Bite
    local oldTime = GetTime
    local now = 300
    GetTime = function() return now end
    local f = ProcPlatesReactiveFrame
    local function up()
        local out = {}
        for _, c in ipairs(frames) do
            if c._parent == f and c._shown and rawget(c, "name") then out[#out + 1] = c.name._text end
        end
        return f._shown and (#out > 0 and table.concat(out, ", ") or "(frame, no icons)") or "(hidden)"
    end
    local USABLE = nil
    C_Spell.IsSpellUsable = function() return USABLE end
    IsPlayerSpell = function(id) return id == 6572 end
    fire("SPELLS_CHANGED")
    fire("UNIT_COMBAT", "player", "DODGE", "", 0, 1); print("  warrior dodges (usable unknown): " .. up())
    now = now + 6; ns.UpdateReactive(); print("  6s later: " .. up())
    USABLE = false
    fire("UNIT_COMBAT", "player", "BLOCK", "", 0, 1); print("  blocks, Revenge on cooldown: " .. up())
    USABLE = true; ns.UpdateReactive(); print("  cooldown over: " .. up())
    now = now + 6; ns.UpdateReactive()
    fire("UNIT_COMBAT", "player", "WOUND", "BLOCK_REDUCED", 50, 1); print("  partly blocked hit: " .. up())
    now = now + 6; ns.UpdateReactive()
    ns.db.reactOff.revenge = true
    fire("UNIT_COMBAT", "player", "PARRY", "", 0, 1); print("  Revenge turned off: " .. up())
    ns.db.reactOff.revenge = nil
    -- rogue
    UnitClass = function() return "Rogue", "ROGUE" end
    IsPlayerSpell = function(id) return id == 14251 end
    fire("SPELLS_CHANGED"); USABLE = nil
    fire("UNIT_COMBAT", "player", "DODGE", "", 0, 1); print("  rogue dodges: " .. up())
    fire("UNIT_COMBAT", "player", "PARRY", "", 0, 1); print("  rogue parries: " .. up())
    now = now + 6; ns.UpdateReactive()
    -- hunter
    UnitClass = function() return "Hunter", "HUNTER" end
    IsPlayerSpell = function(id) return id == 1495 or id == 19306 end
    fire("SPELLS_CHANGED")
    USABLE = nil
    fire("UNIT_COMBAT", "target", "DODGE", "", 0, 1); print("  hunter's target dodges, game won't confirm: " .. up())
    USABLE = true
    fire("UNIT_COMBAT", "target", "DODGE", "", 0, 1); print("  target dodges, game confirms: " .. up())
    fire("UNIT_COMBAT", "player", "PARRY", "", 0, 1); print("  and the hunter parries: " .. up())
    for _, line in ipairs(ns.ReactiveDebug()) do print("     debug: " .. line) end
    fire("PLAYER_REGEN_ENABLED"); print("  combat over: " .. up())
    UnitClass = function() return "Warrior", "WARRIOR" end
    IsPlayerSpell, C_Spell.IsSpellUsable = nil, nil
    fire("SPELLS_CHANGED")
    GetTime = oldTime
    -- 2.1.0: hands over to Proc City 1.4.0+
    print("  Proc City not installed, takes over:", tostring(ns.ProcCityTakesOver()))
    C_AddOns.IsAddOnLoaded = function(n) return n == "ProcCity" end
    print("  Proc City 9.9.9 installed, takes over:", tostring(ns.ProcCityTakesOver()))
    local oldMeta = C_AddOns.GetAddOnMetadata
    C_AddOns.GetAddOnMetadata = function(_, f) if f == "Version" then return "1.3.0" end end
    print("  old Proc City 1.3.0 installed, takes over:", tostring(ns.ProcCityTakesOver()))
    C_AddOns.GetAddOnMetadata, C_AddOns.IsAddOnLoaded = oldMeta, nil
end
if addonName == "KickTally" then
    -- a kick whose Forever ID isn't in the list is still known by its name
    SPELLS[999001] = "Pummel"
    local info = ns.KickInfo(999001)
    print("  unlisted Pummel ID by name:", info and info.name, info and info.kind, " unknown spell:", tostring(ns.KickInfo(999002)))
    SPELLS[999001] = nil
    -- 1.5: who has their kick ready, and who's up next
    KickTallyDB.showReady, KickTallyDB.cooldowns, KickTallyDB.collapsed = true, true, false
    ns.SetTest(true)
    local ready = table.concat(ns.readyKicks or {}, ", ")
    print("  test window, ready:", ready, " next:", tostring(ns.nextKick))
    assert(ready:find("Miff") and ready:find("Sally") and ready:find("Zaxx") and not ready:find("Grunk"), "Grunk's kick is on cooldown in the test")
    assert(ns.nextKick == "Miff")
    ns.ShowNext("Grunk-Forever")
    print("  title with a realm name:", ns.TitleText and ns.TitleText() or "?")
    assert(ns.TitleText and ns.TitleText():find("next: Grunk|r") and not ns.TitleText():find("Forever"), "realm left out of the title")
    KickTallyDB.showReady = false; ns.Layout()
    print("  ready ticks off:", #(ns.readyKicks or {}), tostring(ns.nextKick))
    assert(#ns.readyKicks == 0 and ns.nextKick == nil)
    KickTallyDB.showReady = true
    -- 1.5.2: a locked window can still be dragged and resized while testing
    do
        local win = KickTallyFrame
        local drag
        for _, f in ipairs(frames) do
            if f._parent == win and scripts[f] and scripts[f].OnDragStart then drag = f end
        end
        local moved, sized = 0, 0
        rawset(win, "StartMoving", function() moved = moved + 1 end)
        rawset(win, "StartSizing", function() sized = sized + 1 end)
        KickTallyDB.locked = true; ns.Layout()
        scripts[drag].OnDragStart(drag); scripts[win.grip].OnMouseDown(win.grip, "LeftButton")
        print("  locked, testing: drags", moved, " resizes", sized, " grip shown", win.grip._shown)
        assert(moved == 1 and sized == 1 and win.grip._shown)
        if scripts[win.grip].OnMouseUp then scripts[win.grip].OnMouseUp(win.grip, "LeftButton") end
        ns.SetTest(false)
        scripts[drag].OnDragStart(drag); scripts[win.grip].OnMouseDown(win.grip, "LeftButton")
        print("  locked, test over: drags", moved, " resizes", sized, " grip shown", win.grip._shown)
        assert(moved == 1 and sized == 1 and not win.grip._shown)
        KickTallyDB.locked = false
        rawset(win, "StartMoving", nil); rawset(win, "StartSizing", nil)
    end
    print("  a priest who hasn't kicked:", ns.CanKick("Holly", "PRIEST"), " a rogue:", ns.CanKick("Stabby", "ROGUE"))
    assert(not ns.CanKick("Holly", "PRIEST") and ns.CanKick("Stabby", "ROGUE"))
end
-- Proc City 2.0: Overpower, Revenge, Victory Rush; buffs no longer tracked
if addonName == "ProcCity" then
    local now = 3000
    local oldTime, oldKnown, oldUsable, oldPower = GetTime, IsPlayerSpell, C_Spell and C_Spell.IsSpellUsable, UnitPower
    GetTime = function() return now end
    local USABLE = { [11601] = false, [402927] = false }
    IsPlayerSpell = function(id) return id == 11585 or id == 11601 or id == 402927 end
    C_Spell = C_Spell or {}
    C_Spell.IsSpellUsable = function(id) return USABLE[id] end
    local function row()
        local out = {}
        for key in pairs(ns.Active()) do out[#out + 1] = key end
        table.sort(out)
        return #out > 0 and table.concat(out, ", ") or "(none)"
    end
    print("  retired buff settings cleared:", tostring(ProcCityDB.learnedIDs == nil and ProcCityDB.procIcons == nil))
    fire("PLAYER_LOGIN")
    fire("SPELLS_CHANGED")
    -- Revenge after you dodge
    USABLE[11601] = true
    fire("UNIT_COMBAT", "player", "DODGE")
    now = now + 0.1; fire("SPELL_UPDATE_USABLE")
    print("  you dodge, Revenge usable:", row())
    USABLE[11601] = false
    now = now + 1; fire("SPELL_UPDATE_USABLE")
    print("  Revenge used:", row())
    -- Victory Rush after a kill
    fire("SPELL_UPDATE_USABLE")
    USABLE[402927] = true
    now = now + 0.1; fire("SPELL_UPDATE_USABLE")
    print("  after a kill, Victory Rush:", row())
    USABLE[402927] = false
    now = now + 1; fire("SPELL_UPDATE_USABLE")
    print("  Victory Rush used:", row())
    -- Overpower charge (no nameplate): shows after the match window
    local POINTS = 0
    UnitPower = function() return POINTS end
    fire("UNIT_POWER_UPDATE", "player")
    POINTS = 1; fire("UNIT_POWER_UPDATE", "player")
    now = now + 0.6; fire("UNIT_POWER_UPDATE", "player")
    print("  Overpower charge:", row(), " marked:", ns.OverpowerMarks())
    POINTS = 0; fire("UNIT_POWER_UPDATE", "player")
    print("  Overpower used:", row())
    -- 2.2.3: white swings, and dodges that don't move the charge count
    local function tick(dt) now = now + dt; fire("UNIT_POWER_UPDATE", "player") end
    fire("UNIT_COMBAT", "target", "DODGE", "", 0, 1)        -- your target dodges a white swing
    fire("UNIT_COMBAT", "nameplate1", "DODGE", "", 0, 1)    -- the same dodge, on its plate
    POINTS = 1; tick(0.1)
    print("  target dodges a white swing:", row(), " marked:", ns.OverpowerMarks())
    tick(4.5); fire("UNIT_COMBAT", "nameplate1", "DODGE", "", 0, 1)
    tick(2)
    print("  dodges again 4.5s in, count unchanged, 6.5s later:", row(), " marked:", ns.OverpowerMarks())
    tick(5); tick(0.1)
    print("  still holding the charge after the window:", row())
    POINTS = 0; tick(0.1)
    print("  Overpower used:", row())
    -- the charge count never moves, but Overpower becomes castable
    USABLE[11585] = false; tick(0.1)
    USABLE[11585] = true; tick(0.1)
    print("  castable, before the match window:", row())
    tick(0.6)
    print("  castable, no charge seen:", row(), " marked:", ns.OverpowerMarks())
    USABLE[11585] = false; tick(0.1); tick(0.6)
    print("  used (not castable any more):", row())
    -- swapping into Battle Stance makes it castable with no dodge: ignored
    fire("UPDATE_SHAPESHIFT_FORM"); USABLE[11585] = true; tick(0.1); tick(0.7)
    print("  stance swap, castable:", row())
    USABLE[11585] = false; tick(0.1); tick(0.6)
    -- the game lights Overpower on your bars (and won't say if it's castable)
    USABLE[11585] = nil
    fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 11585); tick(0.6)
    print("  game lights Overpower:", row())
    tick(5); ns.RefreshOverpower() -- the game's timer does this
    print("  5 seconds later:", row())
    print("  debug:")
    for _, line in ipairs(ns.OverpowerDebug()) do print("    " .. line) end
    -- 2.2.3: the same backups for Riposte (and Revenge, Counterattack, Mongoose Bite)
    do
        local oldClass, oldKnown2 = UnitClass, IsPlayerSpell
        local NOPOWER = {}
        UnitClass = function() return "Rogue", "ROGUE" end
        IsPlayerSpell = function(id) return id == 14251 end
        C_Spell.IsSpellUsable = function(id) return USABLE[id], NOPOWER[id] end
        fire("PLAYER_ENTERING_WORLD"); fire("SPELLS_CHANGED")
        local function rtick(dt) now = now + dt; fire("SPELL_UPDATE_USABLE") end
        USABLE[14251] = false; rtick(0.1)
        USABLE[14251] = true; rtick(0.1)
        print("  rogue: parry not seen, Riposte castable:", row())
        USABLE[14251] = false; rtick(0.6)
        print("  Riposte used:", row())
        NOPOWER[14251] = true; rtick(0.1); NOPOWER[14251] = nil; rtick(0.1)
        print("  low on energy, then it comes back (no parry):", row())
        fire("UNIT_COMBAT", "player", "PARRY", "", 0, 1); NOPOWER[14251] = true; rtick(0.1)
        print("  parry while low on energy:", row())
        NOPOWER[14251] = nil; USABLE[14251] = true; rtick(0.1)
        print("  energy back:", row())
        USABLE[14251] = false; rtick(0.6)
        fire("UNIT_COMBAT", "player", "PARRY", "", 0, 1); USABLE[14251] = true; rtick(0.1)
        local first = ns.Active().riposte and ns.Active().riposte.expires
        rtick(3); fire("UNIT_COMBAT", "player", "PARRY", "", 0, 1); rtick(0.1)
        local second = ns.Active().riposte and ns.Active().riposte.expires
        print("  parry again 3s later, window moved on:", string.format("%.1f", (second or 0) - (first or 0)))
        ns.Remove("riposte"); rtick(0.1) -- our 5 seconds ran out, the game still says castable
        print("  still castable after our timer:", row())
        USABLE[14251] = false; rtick(0.6)
        fire("UPDATE_SHAPESHIFT_FORM"); USABLE[14251] = true; rtick(0.1); rtick(0.6)
        print("  stealth flips castable:", row())
        for _, line in ipairs(ns.ReactiveDebug()) do print("    " .. line) end
        USABLE[14251] = nil
        UnitClass, IsPlayerSpell = oldClass, oldKnown2
        C_Spell.IsSpellUsable = function(id) return USABLE[id] end
        fire("PLAYER_ENTERING_WORLD"); fire("SPELLS_CHANGED")
    end
    -- turning one off from the settings page
    SlashCmdList.PROCCITY("off revenge")
    USABLE[11601] = true
    fire("UNIT_COMBAT", "player", "PARRY"); now = now + 0.1; fire("SPELL_UPDATE_USABLE")
    print("  Revenge turned off, you parry:", row())
    SlashCmdList.PROCCITY("on revenge"); USABLE[11601] = false; fire("SPELL_UPDATE_USABLE")
    SlashCmdList.PROCCITY("test")
    print("  test icons:", row())
    SlashCmdList.PROCCITY("test")
    GetTime, IsPlayerSpell, C_Spell.IsSpellUsable, UnitPower = oldTime, oldKnown, oldUsable, oldPower
end
-- Proc City 2.1: procs seen through your spells, and spells the game lights up
if addonName == "ProcCity" then
    local oldClass, oldInfo, oldCost, oldKnown, oldName = UnitClass, C_Spell.GetSpellInfo, C_Spell.GetSpellPowerCost, IsPlayerSpell, C_Spell.GetSpellName
    local SP = { Frostbolt = { id = 116, cast = 2500, cost = 300 }, Fireball = { id = 133, cast = 3000, cost = 400 },
                 Pyroblast = { id = 11366, cast = 6000, cost = 500 }, ["Arcane Missiles"] = { id = 5143, cast = 0, cost = 350 } }
    local BYID = {}
    for name, v in pairs(SP) do v.name = name; BYID[v.id] = v end
    C_Spell.GetSpellInfo = function(x)
        local v = SP[x] or BYID[x]
        if not v then return nil end
        return { name = v.name, spellID = v.id, castTime = v.cast, iconID = 1000 + v.id }
    end
    C_Spell.GetSpellName = function(id) local v = BYID[id] return v and v.name end
    C_Spell.GetSpellPowerCost = function(id) local v = BYID[id] return v and { { cost = v.cost, type = 0 } } or {} end
    IsPlayerSpell = function(id) return BYID[id] ~= nil end
    UnitClass = function() return "Mage", "MAGE" end
    fire("PLAYER_ENTERING_WORLD"); fire("PLAYER_LOGIN")
    local function row()
        local out = {}
        for key in pairs(ns.Active()) do out[#out + 1] = key end
        table.sort(out)
        return #out > 0 and table.concat(out, ", ") or "(none)"
    end
    ns.UpdateSignals()
    print("  mage, nothing up:", row())
    SP.Frostbolt.cost, SP.Fireball.cost, SP.Pyroblast.cost = 0, 0, 0
    ns.UpdateSignals()
    print("  Clearcasting (spells cost nothing):", row())
    SP.Frostbolt.cost, SP.Fireball.cost, SP.Pyroblast.cost = 300, 400, 500
    ns.UpdateSignals()
    print("  Clearcasting used:", row())
    do -- 2.2.2: an event flags a change, the check runs on the next 0.1 s tick
        SP.Frostbolt.cost, SP.Fireball.cost, SP.Pyroblast.cost = 0, 0, 0
        fire("SPELL_UPDATE_USABLE")
        local before = row()
        for f, s in pairs(scripts) do if s.OnUpdate then s.OnUpdate(f, 0.11) end end
        print("  event, before the next tick:", before, " after it:", row())
        fire("UNIT_SPELLCAST_SUCCEEDED", "raid7", "x", 1)
        print("  someone else's cast doesn't trigger a check")
        SP.Frostbolt.cost, SP.Fireball.cost, SP.Pyroblast.cost = 300, 400, 500
        ns.UpdateSignals()
    end
    SP.Frostbolt.cast = 0; SP.Fireball.cast = 0; SP.Pyroblast.cast = 0
    ns.UpdateSignals()
    print("  Presence of Mind (instant):", row())
    SP.Frostbolt.cast, SP.Fireball.cast, SP.Pyroblast.cast = 2500, 3000, 6000
    SP.Pyroblast.cast = 4500; ns.UpdateSignals()
    print("  Heating Up (Pyroblast faster, Fireball normal):", row())
    SP.Fireball.cast = 2250; SP.Frostbolt.cast = 1875; ns.UpdateSignals()
    print("  everything 25% faster (haste, not Heating Up):", row())
    SP.Fireball.cast, SP.Frostbolt.cast, SP.Pyroblast.cast = 3000, 2500, 6000; ns.UpdateSignals()
    SP["Arcane Missiles"].cost = 100; ns.UpdateSignals()
    print("  Missile Barrage (Arcane Missiles cheaper):", row())
    SP["Arcane Missiles"].cost = 350; ns.UpdateSignals()
    -- the game lights up a spell Proc City doesn't know about
    SP["Ice Lance"] = { id = 30455, cast = 0, cost = 100, name = "Ice Lance" }; BYID[30455] = SP["Ice Lance"]
    fire("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", 30455)
    local a = ns.Active()["glow:30455"]
    print("  game lights Ice Lance:", row(), " shown as", a and a.proc.name, a and a.icon)
    fire("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", 30455)
    print("  light goes out:", row())
    UnitClass, C_Spell.GetSpellInfo, C_Spell.GetSpellPowerCost, IsPlayerSpell, C_Spell.GetSpellName = oldClass, oldInfo, oldCost, oldKnown, oldName
    fire("PLAYER_ENTERING_WORLD"); fire("PLAYER_LOGIN")
end
-- Buff Notice 2.2: the Argent Dawn trinket
if addonName == "BattleShoutReminder" then
    print("Buff Notice: Argent Dawn trinket in Scholomance and Stratholme")
    local old = { GetInstanceInfo, GetInventoryItemID, C_Item, EquipItemByName, UnitAffectingCombat }
    local ZONE, KIND = "Orgrimmar", "none"
    GetInstanceInfo = function() return ZONE, KIND end
    local WORN = { [13] = 1111, [14] = 2222 }
    GetInventoryItemID = function(_, slot) return WORN[slot] end
    local BAGS = { [12846] = 1 }
    local NAMES = { [12846] = "Argent Dawn Commission", [13209] = "Seal of the Dawn", [1111] = "Hand of Justice", [2222] = "Blackhand's Breadth" }
    C_Item = { GetItemCount = function(id) return BAGS[id] or 0 end, GetItemNameByID = function(id) return NAMES[id] end }
    EquipItemByName = function(id, slot)
        local was = WORN[slot]
        WORN[slot] = id
        BAGS[id] = nil
        if was then BAGS[was] = 1 end
    end
    UnitAffectingCombat = function() return false end
    BattleShoutReminderDB.argent = true
    local function box() return ns.argentShown and (ns.argentShown .. ": " .. tostring(ns.argentText):gsub("\n\n", " ")) or "(no box)" end
    local function enter(zone, kind) ZONE, KIND = zone, kind or "party"; ns.CheckArgent() end

    enter("Orgrimmar", "none")
    print("  in a city:", box())
    assert(not ns.argentShown)
    enter("Blackrock Depths")
    print("  another dungeon, not wearing it:", box())
    assert(not ns.argentShown)
    enter("Stratholme - Main Gate")
    print("  Stratholme, not wearing it:", box())
    assert(ns.argentShown == "BUFFNOTICE_ARGENT_ON" and ns.argentText:find("Argent Dawn Commission"))
    ns.PutOnArgent(); ns.CheckArgent()
    print("  'Put it on':", WORN[13], WORN[14], " box:", box(), " remembered:", BattleShoutReminderDB.argentSwapped)
    assert(WORN[14] == 12846 and not ns.argentShown and BattleShoutReminderDB.argentSwapped == 2222)
    enter("Orgrimmar", "none"); enter("Blackrock Depths")
    print("  next dungeon, still wearing it:", box())
    assert(ns.argentShown == "BUFFNOTICE_ARGENT_OFF" and ns.argentText:find("Blackhand's Breadth"))
    ns.PutBackTrinket(); ns.CheckArgent()
    print("  'Put it back':", WORN[13], WORN[14], " box:", box())
    assert(WORN[14] == 2222 and not ns.argentShown)
    -- dismissed: once a visit
    enter("Orgrimmar", "none"); enter("Scholomance")
    assert(ns.argentShown == "BUFFNOTICE_ARGENT_ON")
    ns.argentShown = nil -- dismissed
    ns.CheckArgent()
    print("  dismissed, looked again in the same visit:", box())
    assert(not ns.argentShown)
    -- the quest's Seal counts, and is the one offered first
    enter("Orgrimmar", "none"); BAGS[13209] = 1; enter("Scholomance")
    print("  Seal of the Dawn in the bags too:", box())
    assert(ns.argentText:find("Seal of the Dawn"))
    -- wearing it by hand closes the box
    WORN[13] = 13209; BAGS[13209] = nil; ns.CheckArgent()
    print("  put on by hand:", box())
    assert(not ns.argentShown)
    WORN[13] = 1111; BAGS[13209] = 1
    -- none in the bags at all
    enter("Orgrimmar", "none"); BAGS = { }; enter("Stratholme")
    print("  none in the bags:", box())
    assert(ns.argentText:find("isn't an Argent Dawn"))
    -- in combat: waits for the fight to end
    enter("Orgrimmar", "none"); UnitAffectingCombat = function() return true end; enter("Scholomance")
    print("  zoned in fighting:", box())
    assert(not ns.argentShown)
    UnitAffectingCombat = function() return false end; fire("PLAYER_REGEN_ENABLED")
    print("  fight over:", box())
    assert(ns.argentShown == "BUFFNOTICE_ARGENT_ON")
    -- turned off
    enter("Orgrimmar", "none"); BattleShoutReminderDB.argent = false; enter("Stratholme")
    print("  turned off:", box())
    assert(not ns.argentShown)
    BattleShoutReminderDB.argent = true
    -- a worn trinket Forever gave a new ID, known by name
    NAMES[777] = "Rune of the Dawn"; WORN[13] = 777; enter("Orgrimmar", "none"); enter("Molten Core", "raid")
    print("  Rune of the Dawn (new ID) in a raid:", box())
    assert(ns.argentShown == "BUFFNOTICE_ARGENT_OFF" and ns.argentText:find("Rune of the Dawn"))
    ns.TestArgent()
    enter("Orgrimmar", "none")
    GetInstanceInfo, GetInventoryItemID, C_Item, EquipItemByName, UnitAffectingCombat = old[1], old[2], old[3], old[4], old[5]
end
-- Buff Notice 2.3: click an icon to cast, levelling XP buffs
if addonName == "BattleShoutReminder" then
    print("Buff Notice: click to cast, levelling XP buffs")
    local old = { UnitClass, IsPlayerSpell, C_UnitAuras, C_Secrets, UnitLevel, C_Item, UnitAffectingCombat, InCombatLockdown, GetTime, UnitExists, IsResting }
    local now = 5000
    GetTime = function() return now end
    UnitAffectingCombat = function() return false end
    UnitExists = function(u) return u ~= "target" end
    IsResting = nil
    C_Secrets = { ShouldAurasBeSecret = function() return false end }
    local AURAS = {}
    C_UnitAuras = { GetAuraDataBySpellName = function(u, name) return AURAS[u .. ":" .. name] end,
                    GetAuraDataByIndex = function(_, i) return AURAS[i] end }
    local db = BattleShoutReminderDB
    db.click, db.levelling, db.consumables = true, true, false
    if ns.SetTest then ns.SetTest(false) end
    -- icons get a real place on screen so the click buttons can sit on them
    local afterDraw = ns.AfterDraw
    ns.AfterDraw = function(shows, icons)
        for i, ic in ipairs(icons) do
            ic.GetCenter = function() return 500 + i * 60, 400 end
            ic.GetWidth = function() return 52 end
            ic.GetHeight = function() return 52 end
            ic.GetEffectiveScale = function() return 1 end
            ic.IsShown = function(self) return self._shown end
        end
        return afterDraw(shows, icons)
    end
    UIParent.GetEffectiveScale = function() return 1 end
    local function clicks()
        local out = {}
        for i, b in ipairs(ns.clickButtons) do
            if b._shown then
                local t = b._attr and b._attr.type
                out[#out + 1] = i .. ":" .. tostring(t) .. "=" .. tostring(b._attr and b._attr[t == "macro" and "macrotext" or t])
            end
        end
        return #out > 0 and table.concat(out, " ") or "(no buttons)"
    end
    local function kinds()
        local out = {}
        for _, s in ipairs(ns.lastShows or {}) do out[#out + 1] = s.b.key .. "=" .. s.kind end
        return #out > 0 and table.concat(out, " ") or "(nothing)"
    end

    UnitClass = function() return "Mage", "MAGE" end
    IsPlayerSpell = function(id) return id == 1459 or id == 168 or id == 6117 end
    SPELLS = { [1459] = "Arcane Intellect", [168] = "Frost Armor", [6117] = "Mage Armor" }
    UnitLevel = function() return 60 end
    ns.Rebuild()
    AURAS["player:Arcane Intellect"] = { expirationTime = now + 1700, duration = 1800 }
    AURAS["player:Mage Armor"] = { expirationTime = now + 1700, duration = 1800 }
    ns.Update()
    print("  mage at 60, everything up:", kinds(), clicks(), " armor last seen:", db.lastCast.armor)
    assert(db.lastCast.armor == "Mage Armor")
    AURAS["player:Mage Armor"] = nil
    ns.Update()
    print("  Mage Armor dropped:", kinds(), " ", clicks())
    assert(clicks():find("spell=Mage Armor"), "clicking should cast the armor you were wearing, not the first one known")
    -- a buff someone else gave you that you can't cast yourself: cast your own instead
    local oldInfo = C_Spell.GetSpellInfo
    C_Spell.GetSpellInfo = function(n) if n == "Arcane Intellect" or n == "Mage Armor" or n == "Frost Armor" then return { name = n } end end
    db.lastCast.intellect = "Arcane Brilliance"
    AURAS["player:Arcane Intellect"] = nil
    ns.Update()
    print("  last had Arcane Brilliance from another mage, don't know it:", clicks())
    assert(clicks():find("spell=Arcane Intellect") and not clicks():find("Brilliance"), "unknown remembered buff falls back to one you know")
    C_Spell.GetSpellInfo = oldInfo
    AURAS["player:Arcane Intellect"] = { expirationTime = now + 1700, duration = 1800 }

    -- levelling: Well Fed, and the sleeping bag once you carry it
    UnitLevel = function() return 32 end
    local BAG = 0
    C_Item = { GetItemCount = function(id) if id == 211527 or id == "Cozy Sleeping Bag" then return BAG end return 0 end }
    ns.Update()
    print("  level 32, no sleeping bag:", kinds(), " ", clicks())
    assert(kinds():find("xpfood=missing") and not kinds():find("sleepingbag"))
    BAG = 1; ns.Update()
    print("  carrying a Cozy Sleeping Bag:", kinds(), " ", clicks())
    assert(kinds():find("sleepingbag=missing") and clicks():find("item=Cozy Sleeping Bag"))
    assert(not clicks():find("Well Fed"), "food isn't clickable")
    AURAS[1] = { name = "Well Rested", expirationTime = now + 7000 }
    AURAS[2] = { name = "Well Fed", expirationTime = now + 900 }
    ns.Update()
    print("  slept and ate:", kinds(), " ", clicks())
    assert(not kinds():find("sleepingbag") and not kinds():find("xpfood"))
    AURAS[1], AURAS[2] = nil, nil
    -- dungeon food reminder on, in a dungeon: no doubled Well Fed
    db.consumables = true
    IsInInstance = function() return true, "party" end
    ns.Update()
    print("  dungeon with the food reminder on:", kinds())
    assert(not kinds():find("xpfood") and kinds():find("food=missing"))
    db.consumables = false; IsInInstance = nil
    -- turned off
    db.levelling = false; ns.Update()
    print("  levelling reminders off:", kinds())
    assert(not kinds():find("xpfood") and not kinds():find("sleepingbag"))
    db.levelling = true
    UnitLevel = function() return 60 end; ns.Update()
    print("  level 60:", kinds())
    assert(not kinds():find("xpfood") and not kinds():find("sleepingbag"))

    -- in combat the buttons can't change: it waits until after
    InCombatLockdown = function() return true end
    AURAS["player:Arcane Intellect"] = nil
    ns.Update()
    print("  in combat, Intellect dropped:", kinds(), " buttons:", clicks())
    assert(not clicks():find("Arcane Intellect"))
    InCombatLockdown = function() return false end
    fire("PLAYER_REGEN_ENABLED")
    print("  after combat:", clicks())
    assert(clicks():find("spell=Arcane Intellect"))
    -- turned off, and in test mode: no buttons
    db.click = false; ns.Update()
    print("  click turned off:", clicks())
    assert(clicks() == "(no buttons)")
    db.click = true
    ns.SetTest(true)
    print("  test icons:", clicks())
    assert(clicks() == "(no buttons)")
    ns.SetTest(false)
    -- the rogue's poisons aren't clickable
    UnitClass = function() return "Rogue", "ROGUE" end
    IsPlayerSpell = function(id) return id == 2842 end
    GetWeaponEnchantInfo = function() return false, 0, 0, 0, false, 0 end
    ns.Rebuild(); ns.Update()
    print("  rogue, no poisons:", kinds(), " ", clicks())
    assert(not clicks():find("Poison"))
    GetWeaponEnchantInfo = nil

    -- 2.4: raid consumables (Forever's raids open 9 Dec)
    print("Buff Notice 2.4: raid consumables")
    UnitClass = function() return "Warrior", "WARRIOR" end
    IsPlayerSpell = function(id) return id == 6673 end
    SPELLS = { [6673] = "Battle Shout" }
    UnitLevel = function() return 60 end
    for k in pairs(AURAS) do AURAS[k] = nil end
    AURAS["player:Battle Shout"] = { expirationTime = now + 100, duration = 120 }
    local auraList = {}
    C_UnitAuras.GetAuraDataByIndex = function(_, i) return auraList[i] end
    local function buffsUp(t)
        auraList = {}
        for name, left in pairs(t) do auraList[#auraList + 1] = { name = name, expirationTime = now + left } end
    end
    local BAGS = {}
    local ITEMSPELL = {}
    C_Item = { GetItemCount = function(n) return BAGS[n] or 0 end,
               GetItemSpell = function(n) return ITEMSPELL[n] end,
               GetItemIconByID = function(id) return "icon:" .. id end,
               GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, 2 end }
    local mainEnchant, offEnchant = false, false
    GetWeaponEnchantInfo = function()
        return mainEnchant and true or false, mainEnchant or 0, 0, 0, offEnchant and true or false, offEnchant or 0, 0, 0
    end
    local offhand = 12345 -- a weapon in the off hand
    GetInventoryItemID = function(_, slot) if slot == 17 then return offhand end return 100 end
    local where = "raid"
    IsInInstance = function() return where ~= "none", where end
    local fighting = false
    UnitAffectingCombat = function() return fighting end
    local function keys()
        local out = {}
        for _, sh in ipairs(ns.lastShows or {}) do
            if sh.b.raid then out[#out + 1] = sh.b.key:gsub("^rc_", "") .. (sh.kind == "expiring" and ("(" .. math.floor(sh.remaining / 60) .. "m)") or "") end
        end
        return table.concat(out, " ")
    end
    db.raidConsumes, db.raidDungeons, db.consumables = true, false, true
    db.rc = {}
    ns.Rebuild()
    -- flask and food up, nothing else
    buffsUp({ ["Flask of the Titans"] = 5000, ["Well Fed"] = 3000 })
    ns.Update()
    print("  warrior in a raid, flask and food up:", keys())
    assert(keys() == "strength agility attack weapon weaponOff", "a warrior's suggested set, minus what's up")
    -- the old dungeon food/flask reminder doesn't double up in a raid
    for _, sh in ipairs(ns.lastShows) do assert(sh.b.key ~= "food" and sh.b.key ~= "flask", "no old food/flask icons in a raid") end
    -- one click: carried items, a stone goes on the right hand
    BAGS["Elixir of the Grizzly"] = 2
    BAGS["Elemental Sharpening Stone"] = 4
    ns.Update()
    print("  clicks:", clicks())
    assert(clicks():find("item=Elixir of the Grizzly", 1, true))
    assert(clicks():find("/use Elemental Sharpening Stone\n/use 16", 1, true) and clicks():find("/use Elemental Sharpening Stone\n/use 17", 1, true),
        "stone on each hand")
    assert(not clicks():find("Mongoose"), "nothing to click for what you don't carry")
    -- a shield in the off hand: no off-hand stone
    offhand = nil
    ns.Update()
    print("  shield in the off hand:", keys())
    assert(not keys():find("weaponOff"))
    offhand = 12345
    -- stones on, elixirs up; the Forever firewater's buff is learned from the bag
    mainEnchant, offEnchant = 1800000, 1800000
    BAGS["Distilled Firewater"] = 1
    ITEMSPELL["Distilled Firewater"] = "Liquid Courage"
    buffsUp({ ["Flask of the Titans"] = 5000, ["Well Fed"] = 3000, ["Elixir of the Grizzly"] = 1700,
              ["Elixir of the Mongoose"] = 1700, ["Liquid Courage"] = 1700 })
    ns.LearnItemBuffs()
    ns.Update()
    print("  everything up (firewater's buff learned from the bag):", "'" .. keys() .. "'")
    assert(keys() == "", "all covered")
    -- under 5 minutes left: a warning with minutes on it
    buffsUp({ ["Flask of the Titans"] = 250, ["Well Fed"] = 3000, ["Elixir of the Grizzly"] = 1700,
              ["Elixir of the Mongoose"] = 1700, ["Liquid Courage"] = 1700 })
    mainEnchant = 200000
    ns.Update()
    print("  flask at 4m10s, main-hand stone at 3m20s:", keys())
    assert(keys() == "flask(4m) weapon(3m)")
    db.consumeWarn = 120
    ns.Update()
    assert(keys() == "", "the warning time is a setting")
    db.consumeWarn = 300
    -- your own choices: no attack power slot, add the tank elixir
    db.rc.WARRIOR = { rc_attack = false, rc_tank = true }
    buffsUp({ ["Flask of the Titans"] = 5000 })
    mainEnchant, offEnchant = false, false
    ns.Update()
    print("  attack power off, tank elixir on:", keys())
    assert(not keys():find("attack") and keys():find("tank"))
    -- "Regeneration" (Major Troll's Blood) is matched exactly, not by Mana Regeneration
    buffsUp({ ["Flask of the Titans"] = 5000, ["Mana Regeneration"] = 3000 })
    ns.Update()
    assert(keys():find("tank"), "Mana Regeneration isn't a tank elixir")
    buffsUp({ ["Flask of the Titans"] = 5000, ["Regeneration"] = 3000 })
    ns.Update()
    assert(not keys():find("tank"), "Regeneration is")
    db.rc = {}
    -- 2.4.1: Juju and R.O.I.D.S., only when asked for
    buffsUp({ ["Flask of the Titans"] = 5000, ["Well Fed"] = 3000, ["Elixir of the Grizzly"] = 1700,
              ["Elixir of the Mongoose"] = 1700, ["Liquid Courage"] = 1700 })
    mainEnchant, offEnchant = 1800000, 1800000
    ns.Update()
    print("  Juju and R.O.I.D.S. off:", "'" .. keys() .. "'")
    assert(keys() == "")
    db.raidExtras = true
    BAGS["Juju Power"] = 3
    ns.Update()
    print("  turned on:", keys(), " ", clicks())
    assert(keys() == "jujupower jujumight roids")
    assert(clicks():find("macro=/use [@player] Juju Power", 1, true), "a Juju is used on yourself")
    buffsUp({ ["Flask of the Titans"] = 5000, ["Well Fed"] = 3000, ["Elixir of the Grizzly"] = 1700,
              ["Elixir of the Mongoose"] = 1700, ["Liquid Courage"] = 1700, ["Juju Power"] = 1700,
              ["Juju Might"] = 1700, ["Rage of Ages"] = 3000 })
    ns.Update()
    assert(keys() == "", "all three up")
    db.rc.WARRIOR = { rc_roids = false }
    buffsUp({ ["Flask of the Titans"] = 5000 })
    mainEnchant, offEnchant = false, false
    ns.Update()
    print("  R.O.I.D.S. turned off for warriors:", keys())
    assert(not keys():find("roids") and keys():find("jujupower"))
    -- 2.4.3: a box each instead of one switch
    db.rc, db.raidExtras = { WARRIOR = { rc_jujumight = true } }, false
    ns.Update()
    print("  just Juju Might ticked:", keys())
    assert(keys():find("jujumight") and not keys():find("jujupower") and not keys():find("roids"))
    db.rc, db.raidExtras = {}, false
    -- 2.4.2: preview anywhere, sample icons in test mode, your own consumables
    where = "none"
    buffsUp({ ["Flask of the Titans"] = 5000, ["Well Fed"] = 3000 })
    mainEnchant, offEnchant = 1800000, 1800000
    ns.Update()
    print("  in town:", "'" .. keys() .. "'")
    assert(keys() == "")
    SlashCmdList.BATTLESHOUTREMINDER("raid")
    print("  /bsn raid preview in town:", keys(), " ", clicks())
    assert(keys() == "strength agility attack" and clicks():find("item=Elixir of the Grizzly", 1, true), "real check, clickable")
    SlashCmdList.BATTLESHOUTREMINDER("raid")
    assert(keys() == "", "preview off")
    ns.SetTest(true)
    local sampled = {}
    for _, sh in ipairs(ns.lastShows) do if sh.b.raid then sampled[#sampled + 1] = sh.b.key end end
    print("  test mode samples:", table.concat(sampled, " "))
    assert(#sampled == 3, "three sample consumable icons in test mode")
    ns.SetTest(false)
    where = "raid"
    -- your own: by link, its buff named after it
    SlashCmdList.BATTLESHOUTREMINDER("add |cffffffff|Hitem:13461:0:0:0|h[Greater Arcane Protection Potion]|h|r")
    SlashCmdList.BATTLESHOUTREMINDER("add Gordok Green Grog")
    SlashCmdList.BATTLESHOUTREMINDER("add gordok green grog")
    print("  added:", table.concat(db.customConsumes.WARRIOR, ", "))
    assert(#db.customConsumes.WARRIOR == 2 and db.customConsumes.WARRIOR[1] == "Greater Arcane Protection Potion", "link turned into a name, no duplicates")
    BAGS["Gordok Green Grog"] = 5
    ns.Update()
    print("  missing both:", keys(), " ", clicks())
    assert(keys():find("rcx_gordok green grog", 1, true) and clicks():find("item=Gordok Green Grog", 1, true))
    -- its buff is named differently from the item: learned from the bag
    ITEMSPELL["Gordok Green Grog"] = "Gordok Green Grog Effect"
    buffsUp({ ["Flask of the Titans"] = 5000, ["Well Fed"] = 3000, ["Elixir of the Grizzly"] = 1700,
              ["Elixir of the Mongoose"] = 1700, ["Liquid Courage"] = 1700, ["Gordok Green Grog Effect"] = 900 })
    ns.LearnItemBuffs(); ns.Update()
    print("  grog up:", keys())
    assert(not keys():find("grog"))
    -- a stone of your own goes on the weapon
    SlashCmdList.BATTLESHOUTREMINDER("add Consecrated Sharpening Stone")
    mainEnchant = false
    ns.Update()
    local stone
    for _, c in ipairs(ns.AllConsumes()) do if c.label == "Consecrated Sharpening Stone" then stone = c end end
    assert(stone and stone.weaponItem == "main", "a stone of your own is checked on the weapon")
    -- only your own: untick the suggested ones
    db.rc.WARRIOR = {}
    for _, c in ipairs(ns.RAID_CONSUMES) do db.rc.WARRIOR[c.key] = false end
    ns.Update()
    print("  only your own:", keys())
    for _, sh in ipairs(ns.lastShows) do if sh.b.raid then assert(sh.b.custom, "only your own") end end
    SlashCmdList.BATTLESHOUTREMINDER("remove 1")
    SlashCmdList.BATTLESHOUTREMINDER("remove Gordok Green Grog")
    print("  after removing two:", table.concat(db.customConsumes.WARRIOR, ", "))
    assert(#db.customConsumes.WARRIOR == 1 and db.customConsumes.WARRIOR[1] == "Consecrated Sharpening Stone")
    db.customConsumes.WARRIOR = nil; db.rc = {}
    ns.Rebuild()
    mainEnchant, offEnchant = false, false
    -- in combat: nothing (buffs can't be read)
    fighting = true; ns.Update()
    print("  in combat:", "'" .. keys() .. "'")
    assert(keys() == "")
    fighting = false
    -- dungeons only if asked
    where = "party"; ns.Update()
    print("  dungeon:", "'" .. keys() .. "'")
    assert(keys() == "")
    db.raidDungeons = true; ns.Update()
    assert(keys() ~= "", "dungeons when turned on")
    db.raidDungeons = false
    -- a mage: caster set, oil icon
    UnitClass = function() return "Mage", "MAGE" end
    IsPlayerSpell = function() return false end
    where = "raid"
    buffsUp({ ["Flask of the Titans"] = 5000 })
    ns.Rebuild(); ns.Update()
    print("  mage in a raid, flask up:", keys())
    assert(keys() == "spell school food weapon")
    for _, c in ipairs(ns.RAID_CONSUMES) do
        if c.key == "rc_weapon" then assert(c.icon == "icon:20749", "wizard oil icon for casters") end
    end
    -- off by default in nobody's way: turned off entirely
    db.raidConsumes = false; ns.Update()
    assert(keys() == "")
    db.raidConsumes, db.consumables = true, false
    IsInInstance, GetInventoryItemID, GetWeaponEnchantInfo = nil, nil, nil
    ns.AfterDraw = afterDraw
    UnitClass, IsPlayerSpell, C_UnitAuras, C_Secrets, UnitLevel, C_Item, UnitAffectingCombat, InCombatLockdown, GetTime, UnitExists, IsResting =
        old[1], old[2], old[3], old[4], old[5], old[6], old[7], old[8], old[9], old[10], old[11]
    ns.Rebuild()
end
-- Buff Notice 2.3.2: icons only, and under the game's windows (Blesito on CurseForge)
if addonName == "BattleShoutReminder" then
    print("Buff Notice 2.3.2: names off, window layer")
    local db = BattleShoutReminderDB
    local frame = BattleShoutReminderFrame
    local strata
    rawset(frame, "SetFrameStrata", function(_, v) strata = v end)
    db.names, db.onTop = true, false
    ns.SetTest(true)

    local function labels()
        local shown, total = 0, 0
        for _, f in ipairs(ns.icons) do
            if f._shown then total = total + 1; if f.label._shown ~= false and (f.label._text or "") ~= "" then shown = shown + 1 end end
        end
        return shown, total
    end
    ns.Update()
    local s1, t1 = labels()
    print("  names on: labels", s1, "of", t1, " layer:", tostring(strata))
    assert(t1 > 0 and s1 > 0)
    db.names = false
    ns.Update()
    local s2, t2 = labels()
    print("  names off: labels", s2, "of", t2)
    assert(t2 == t1 and s2 == 0, "names hidden, icons still there")
    db.onTop = true
    ns.ApplyLayout()
    print("  above windows on: layer", strata, " click buttons follow:", ns.Strata())
    assert(strata == "HIGH" and ns.Strata() == "HIGH")
    db.onTop = false
    ns.ApplyLayout()
    assert(strata == "LOW" and ns.Strata() == "LOW", "under the game's windows by default")
    db.names = true
    ns.SetTest(false)
    rawset(frame, "SetFrameStrata", nil)

    -- 2.4.4: short names kept to each icon's slot, and the pulse leaves the name solid
    print("Buff Notice 2.4.4: icon names that don't overlap")
    local widths, labs = {}, {}
    for _, f in ipairs(ns.icons) do rawset(f.label, "SetWidth", function(_, w) widths[f] = w end) end
    ns.SetTest(true)
    ns.Update()
    local missingIcon
    for _, f in ipairs(ns.icons) do
        if f._shown then
            labs[#labs + 1] = f.label._text or ""
            if f.pulsing then missingIcon = f end
        end
    end
    print("  names:", table.concat(labs, " | "))
    local slot = db.size + math.max(8, math.floor(db.size / 4))
    for f, w in pairs(widths) do assert(w <= slot, "a name is wider than its icon's slot") end
    for _, t in ipairs(labs) do assert(not t:find("elixir") and not t:find("stone or oil"), "raid consumables use their short names") end
    assert(missingIcon, "a missing icon pulses")
    local oldTime = GetTime
    GetTime = function() return 1000.5 end
    scripts[frame].OnUpdate(frame, 0.1)
    GetTime = oldTime
    assert(math.abs((rawget(missingIcon.art, "_alpha") or 1) - 0.35) < 0.01, "the icon dims at the middle of a pulse")
    print("  pulsing: icon alpha", string.format("%.2f", rawget(missingIcon.art, "_alpha") or 1), " name alpha", tostring(rawget(missingIcon.label, "_alpha") or 1), " name parent is the icon, not its art:", missingIcon.label._parent ~= missingIcon.art)
    assert(rawget(missingIcon.label, "_alpha") == nil or rawget(missingIcon.label, "_alpha") == 1)
    ns.SetTest(false)
    for _, f in ipairs(ns.icons) do rawset(f.label, "SetWidth", nil) end

    -- 2.5.0: the biome line
    print("Buff Notice 2.5.0: the biome you're in")
    local t = ns.biomeText
    local bf = t.frame
    local function line() return bf._shown and tostring(bf.text._text) or "(hidden)" end
    local function plain() return (line():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    local oldSub, oldZone, oldLoaded = GetSubZoneText, ZONE_NOW, C_AddOns.IsAddOnLoaded
    GetSubZoneText = function() return SUB_NOW or "" end
    ZONE_NOW, SUB_NOW = "Dun Morogh", ""
    t:Update()
    print("  Dun Morogh:", plain())
    assert(plain() == "Biome: Forest, Snow, Mountain")
    -- a town with its own set: Everlook is a city, not snowy like Winterspring
    ZONE_NOW, SUB_NOW = "Winterspring", "Everlook"
    t:Update()
    print("  Everlook, Winterspring:", plain())
    assert(plain() == "Biome: City")
    -- a place nobody has mapped yet: "not known yet", with the most exact name there is
    ZONE_NOW, SUB_NOW = "Deeprun Tram", ""
    t:Update()
    print("  Deeprun Tram:", plain())
    assert(plain() == "Biome: not known yet (Deeprun Tram)")
    -- 2.7.1: Hyjal Summit, The Barrow Deeps and their areas, from the test server's data: reported
    ZONE_NOW, SUB_NOW = "Hyjal Summit", ""
    t:Update()
    print("  Hyjal Summit:", plain())
    assert(plain() == "Biome: Forest, Mountain (reported)")
    SUB_NOW = "Verdant Labyrinth"; t:Update()
    print("  Verdant Labyrinth, Hyjal Summit:", plain())
    assert(plain() == "Biome: Haunted (reported)")
    -- The Rootspire has no set of its own any more: it goes by Hyjal Summit's
    SUB_NOW = "The Rootspire"; t:Update()
    print("  The Rootspire, Hyjal Summit:", plain())
    assert(plain() == "Biome: Forest, Mountain (reported)")
    SUB_NOW = "The Undergrove"; t:Update()
    print("  The Undergrove, Hyjal Summit:", plain())
    assert(plain() == "Biome: Marsh, Haunted, Cavern (reported)")
    ZONE_NOW, SUB_NOW = "The Barrow Deeps", ""; t:Update()
    print("  The Barrow Deeps:", plain())
    assert(plain() == "Biome: Haunted, Cavern (reported)")
    SUB_NOW = "Lucent Grotto"; t:Update()
    assert(plain() == "Biome: Snow, Cavern (reported)", plain())
    SUB_NOW = "Vor'danaar Prison"; t:Update()
    assert(plain() == "Biome: Wasteland, Cavern (reported)", plain())
    SUB_NOW = "Vor'danar Prison"; t:Update()
    assert(plain() == "Biome: Wasteland, Cavern (reported)", plain())
    SUB_NOW = "The Shadow Expanse"; t:Update()
    print("  The Shadow Expanse, The Barrow Deeps:", plain())
    assert(plain() == "Biome: Haunted, Cavern (reported)", plain())
    -- a raid area only counts inside its raid
    ZONE_NOW, SUB_NOW = "Hyjal Summit", "Lucent Grotto"; t:Update()
    assert(plain() == "Biome: Forest, Mountain (reported)", plain())
    SUB_NOW = "Southern Peaks"; t:Update()
    print("  Southern Peaks, Hyjal Summit:", plain())
    assert(plain() == "Biome: Snow (reported)")
    -- only inside Hyjal Summit: an area of that name anywhere else goes by its zone
    ZONE_NOW = "Winterspring"; t:Update()
    print("  a \"Southern Peaks\" in Winterspring:", plain())
    assert(plain() == "Biome: Forest, Snow, Mountain" or not plain():find("reported"), plain())
    ZONE_NOW, SUB_NOW = "Deeprun Tram", ""
    db.biomeUnknown = false; t:Update()
    print("  ... with \"not known yet\" off:", line())
    assert(line() == "(hidden)")
    db.biomeUnknown = true; SUB_NOW = ""
    -- full names, no label, one colour
    ZONE_NOW = "Undercity"
    db.biomeNames, db.biomeLabel, db.biomeColours, db.biomeColour = "full", false, "one colour", { 1, 0, 0 }
    t:Update()
    print("  Undercity, full names, one colour:", line())
    assert(plain() == "Wasteland, Haunted, Cavernous or Underground, Stronghold or City" and not line():find("|cffe6e6e6") and select(2, line():gsub("|cffff0000", "")) == 4)
    db.biomeNames, db.biomeLabel, db.biomeColours = "short", true, "each biome"
    t:Update()
    print("  each biome its own colour:", line())
    assert(line():find("|cffcc9e61Wasteland", 1, true) and line():find("|cffb885f2Haunted", 1, true))
    -- font, size and outline reach the text; an unknown font falls back
    local fonts = {}
    rawset(bf.text, "SetFont", function(_, file, size, flags) fonts[#fonts + 1] = { file, size, flags }; return file ~= "Gone.ttf" end)
    db.biomeFont, db.biomeSize, db.biomeOutline = "Morpheus", 22, "thick"
    t.Style()
    print("  font:", fonts[#fonts][1], fonts[#fonts][2], fonts[#fonts][3])
    assert(fonts[#fonts][1] == "Fonts\\MORPHEUS.TTF" and fonts[#fonts][2] == 22 and fonts[#fonts][3] == "THICKOUTLINE")
    local list = {}
    for _, o in ipairs(ns.BiomeFonts()) do list[#list + 1] = o.label end
    print("  fonts on offer:", table.concat(list, ", "))
    db.biomeFont, db.biomeSize, db.biomeOutline = "Friz Quadrata", 14, "outline"
    rawset(bf.text, "SetFont", nil); t.Style()
    -- hidden in combat if asked
    db.biomeCombat = false
    InCombatLockdown = function() return true end
    t:Update()
    print("  in combat, set to hide:", line())
    assert(line() == "(hidden)")
    InCombatLockdown = function() return false end
    db.biomeCombat = true
    -- off: hidden, but Move and Test still show it
    db.biomeShow = false; t:Update()
    assert(line() == "(hidden)")
    t:SetMoving(true)
    print("  off, moving:", plain(), " mouse:", tostring(bf._mouse))
    assert(plain():find("drag me"))
    local dragged
    rawset(bf, "StartMoving", function() dragged = true end)
    scripts[bf].OnDragStart(bf); scripts[bf].OnDragStop(bf)
    print("  dragged, saved at:", table.concat(db.biomePoint, " "))
    assert(dragged and db.biomePoint[1] == "CENTER")
    t:SetMoving(false); t:Reset()
    assert(db.biomePoint == nil)
    ZONE_NOW = "Deeprun Tram"; db.biomeUnknown = false
    ns.SetTest(true)
    print("  off, unknown place, Test (Buff Notice's test):", plain())
    assert(plain() == "Biome: Forest, Mountain", "Test shows a sample line")
    ns.SetTest(false)
    assert(line() == "(hidden)")
    db.biomeShow, db.biomeUnknown = true, true
    -- 2.7.0: What Biome installed too: Buff Notice has priority and keeps the line
    ZONE_NOW = "Elwynn Forest"
    C_AddOns.IsAddOnLoaded = function(n) return n == "WhatBiome" end
    t:Update()
    print("  What Biome loaded:", line())
    assert(plain() == "Biome: Forest", "Buff Notice keeps the line")
    assert(ns.WhatBiomeLoaded() and ns.OldWhatBiome() == nil)
    -- an old What Biome (before 1.2.0) doesn't know to switch off: say to update it
    local oldMeta = C_AddOns.GetAddOnMetadata
    C_AddOns.GetAddOnMetadata = function(n, f) if n == "WhatBiome" and f == "Version" then return "1.1.1" end return oldMeta(n, f) end
    assert(ns.OldWhatBiome() == "1.1.1")
    local seen = {}
    local oldChat = DEFAULT_CHAT_FRAME
    DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) seen[#seen + 1] = m end }
    fire("PLAYER_LOGIN")
    DEFAULT_CHAT_FRAME = oldChat
    print("  old What Biome loaded:", seen[#seen])
    assert(seen[#seen]:find("What Biome 1.1.1 is installed too") and seen[#seen]:find("Update What Biome: from 1.2.0"))
    C_AddOns.GetAddOnMetadata = oldMeta
    C_AddOns.IsAddOnLoaded = oldLoaded
    assert(not ns.WhatBiomeLoaded())
    t:Update()
    assert(plain() == "Biome: Forest")
    SlashCmdList.BATTLESHOUTREMINDER("biome")
    assert(db.biomeShow == false and line() == "(hidden)")
    SlashCmdList.BATTLESHOUTREMINDER("biome")
    assert(db.biomeShow == true)
    -- 2.5.2: "not known yet" turned on once for settings saved by 2.5.0/2.5.1 (off then); a later "off" stays
    local saved = { biomeUnknown = false, biomeShow = true }
    ns.BiomeText({ db = saved, name = "BNMigrateTest" })
    local first = saved.biomeUnknown
    saved.biomeUnknown = false
    ns.BiomeText({ db = saved, name = "BNMigrateTest2" })
    print("  2.5.1 settings: turned on once:", first, " your later off kept:", saved.biomeUnknown == false)
    assert(first == true and saved.biomeUnknown == false)
    GetSubZoneText, ZONE_NOW, SUB_NOW = oldSub, oldZone, nil
    t:Update()
end

-- Proc City 2.2: abilities your target is weak to
if addonName == "ProcCity" then
    print("Proc City 2.3: sound choice, SharedMedia and big text")
    local db = ProcCityDB
    local files = {}
    local oldStub, oldFile = LibStub, PlaySoundFile
    PlaySoundFile = function(path) files[#files + 1] = path end
    LibStub = function(name, silent)
        if name ~= "LibSharedMedia-3.0" then return nil end
        return { List = function(_, kind) return { "None", "Bell", "Air Horn" } end,
                 Fetch = function(_, kind, n) return "Interface\\AddOns\\Pack\\" .. n .. ".ogg" end }
    end
    local list = {}
    for _, c in ipairs(ns.SoundChoices()) do list[#list + 1] = c.value end
    print("  sounds to pick from:", table.concat(list, ", "))
    assert(table.concat(list, ","):find("lsm:Bell") and not table.concat(list, ","):find("lsm:None"))
    db.sound, db.soundChoice, db.bigText = true, "lsm:Bell", true
    local op
    for _, p in ipairs(ns.PROCS) do if p.key == "overpower" then op = p end end
    ns.Remove("overpower")
    ns.Start(op, "test")
    print("  Overpower lights up:", files[#files], " big text:", ns.bigText._shown and ns.bigText.text._text)
    assert(files[#files] and files[#files]:find("Bell") and ns.bigText.text._text == "OVERPOWER!")
    -- a game sound
    local before = #PLAYED
    db.soundChoice = "raid"; ns.Remove("overpower"); ns.Start(op, "test")
    print("  game sound:", PLAYED[#PLAYED], #PLAYED > before)
    assert(#PLAYED > before)
    -- the SharedMedia pack's gone: falls back to a game sound
    LibStub = nil
    db.soundChoice = "lsm:Bell"; before = #PLAYED
    ns.Remove("overpower"); ns.Start(op, "test")
    print("  pack uninstalled:", #PLAYED > before)
    assert(#PLAYED > before)
    -- big text off
    ns.bigText._shown = false
    db.bigText = false; ns.Remove("overpower"); ns.Start(op, "test")
    print("  big text off:", ns.bigText._shown)
    assert(not ns.bigText._shown)
    -- moving: the big text shows to be dragged only while it's turned on
    SlashCmdList.PROCCITY("move")
    print("  icons unlocked, big text off:", ns.bigText._shown)
    assert(not ns.bigText._shown)
    db.bigText = true; SlashCmdList.PROCCITY("size " .. db.size)
    print("  turned on while unlocked:", ns.bigText._shown, ns.bigText.text._text)
    assert(ns.bigText._shown and ns.bigText.text._text == "PROC TEXT")
    db.bigText = false; SlashCmdList.PROCCITY("size " .. db.size)
    assert(not ns.bigText._shown, "turned off while unlocked hides it")
    SlashCmdList.PROCCITY("lock")
    assert(not ns.bigText._shown)
    ns.Remove("overpower")
    LibStub, PlaySoundFile = oldStub, oldFile
    db.sound, db.soundChoice = false, "whisper"
end
if addonName == "ProcCity" then
    local old = { C_Spell.GetSpellInfo, IsPlayerSpell, UnitCreatureType, UnitCanAttack, UnitExists, UnitIsDead }
    C_Spell.GetSpellInfo = function(x) if x == "Spearing Strike" then return { name = x, spellID = 1300001, castTime = 0, iconID = 555 } end end
    IsPlayerSpell = function(id) return id == 1300001 end
    local TYPE = "Humanoid"
    UnitExists = function() return true end
    UnitCanAttack = function() return true end
    UnitIsDead = function() return false end
    UnitCreatureType = function() return TYPE end
    fire("PLAYER_LOGIN"); fire("SPELLS_CHANGED")
    local function row()
        local out = {}
        for key in pairs(ns.Active()) do out[#out + 1] = key end
        table.sort(out)
        return #out > 0 and table.concat(out, ", ") or "(none)"
    end
    fire("PLAYER_TARGET_CHANGED")
    print("  warrior targeting a Humanoid:", row())
    TYPE = "Dragonkin"; fire("PLAYER_TARGET_CHANGED")
    local a = ns.Active().spearingstrike
    print("  targeting a Dragonkin:", row(), " icon", a and a.icon)
    TYPE = "Giant"; fire("PLAYER_TARGET_CHANGED")
    print("  targeting a Giant:", row())
    -- 2.2.4: a talent the game doesn't report through IsPlayerSpell
    IsPlayerSpell = function() return false end
    IsSpellKnown = function(id) return id == 1300001 end
    fire("SPELLS_CHANGED")
    print("  talent known only to IsSpellKnown, on a Giant:", row())
    assert(ns.Active().spearingstrike, "Spearing Strike should light up when only IsSpellKnown knows it")
    for _, line in ipairs(ns.TargetDebug()) do print("    debug:", line) end
    IsSpellKnown = function() return false end
    fire("SPELLS_CHANGED")
    print("  nobody knows it:", row())
    assert(not ns.Active().spearingstrike)
    for _, line in ipairs(ns.TargetDebug()) do print("    debug:", line) end
    IsSpellKnown = nil
    IsPlayerSpell = function(id) return id == 1300001 end
    fire("SPELLS_CHANGED")
    UnitIsDead = function() return true end; fire("UNIT_HEALTH", "target")
    print("  Giant dies:", row())
    UnitIsDead = function() return false end
    UnitCanAttack = function() return false end; TYPE = "Dragonkin"; fire("PLAYER_TARGET_CHANGED")
    print("  friendly Dragonkin:", row())
    -- 2.2.1: on cooldown it stays tracked but doesn't light up
    UnitCanAttack = function() return true end; fire("PLAYER_TARGET_CHANGED")
    local CD = { isActive = false, isOnGCD = false, isEnabled = true }
    local oldCD = C_Spell.GetSpellCooldown
    C_Spell.GetSpellCooldown = function() return CD end
    local p = ns.Active().spearingstrike.proc
    print("  off cooldown, ready:", ns.Ready(p))
    CD.isActive, CD.isOnGCD = true, true; fire("SPELL_UPDATE_COOLDOWN")
    print("  global cooldown only, ready:", ns.Ready(p))
    CD.isActive, CD.isOnGCD = true, false; fire("SPELL_UPDATE_COOLDOWN")
    print("  on its own cooldown, ready:", ns.Ready(p), " still tracked:", ns.Active().spearingstrike ~= nil)
    CD.isOnGCD = nil; scripts.tick = nil
    print("  game won't say if it's the GCD, keeps last answer:", ns.Ready(p))
    CD.isActive, CD.isOnGCD = false, false; fire("SPELL_UPDATE_COOLDOWN")
    print("  cooldown done, ready:", ns.Ready(p))
    C_Spell.GetSpellCooldown = function() error("secret") end; fire("SPELL_UPDATE_COOLDOWN")
    print("  game refuses, assume ready:", ns.Ready(p))
    C_Spell.GetSpellCooldown = oldCD
    -- 2.3.2: in a dungeon the game hides the target's type (Sunken Temple, Nightmare Wanderer)
    print("Proc City 2.3.2: creature types the game hides in dungeons")
    local db = ProcCityDB
    local oldName, oldGUID, oldPlate, oldSecret = UnitName, UnitGUID, C_NamePlate.GetNamePlateForUnit, issecretvalue
    issecretvalue = function(v) return v == "SECRET" end
    -- the mobs: what's on each unit, and what the game will tell an addon
    local UNITS = {}
    local hideType, hideName, hideGUID, hideEnemy = false, false, false, false
    local function mob(unit, name, kind, id, spawn)
        UNITS[unit] = { name = name, kind = kind, guid = ("Creature-0-1-2-3-%d-%s"):format(id, spawn) }
    end
    UnitExists = function(u) return UNITS[u] ~= nil end
    UnitCanAttack = function(_, u) if hideEnemy then return "SECRET" end return UNITS[u] ~= nil end
    UnitCreatureType = function(u) if not UNITS[u] then return nil end if hideType then return "SECRET" end return UNITS[u].kind end
    UnitName = function(u) if not UNITS[u] then return nil end if hideName then return "SECRET" end return UNITS[u].name end
    UnitGUID = function(u) if not UNITS[u] then return nil end if hideGUID then return "SECRET" end return UNITS[u].guid end
    local PLATES = {}
    C_NamePlate.GetNamePlateForUnit = function(u)
        for token, plate in pairs(PLATES) do
            if UNITS[token] and UNITS[u] and UNITS[token].guid == UNITS[u].guid then return plate end
        end
    end
    local function target(unit) UNITS.target = UNITS[unit]; fire("PLAYER_TARGET_CHANGED") end
    local function lit() return ns.Active().spearingstrike ~= nil end
    db.creatureTypes = nil

    -- type hidden, nothing seen yet, a dragonkin not on the starting list: can't tell
    mob("nameplate1", "Green Drake", "Dragonkin", 90001, "A1")
    hideType = true
    target("nameplate1")
    print("  type hidden, never seen one:", lit(), "|", ns.TargetWhy())
    assert(not lit())
    -- its nameplate came into view before the pull, while the game still said
    hideType = false
    PLATES.nameplate1 = { namePlateUnitToken = "nameplate1" }
    fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
    hideType = true
    target("nameplate1")
    print("  nameplate seen before the pull:", lit(), "|", ns.TargetWhy())
    assert(lit(), "remembered from its nameplate")
    -- and everything about it hidden except its nameplate
    hideName, hideGUID, hideEnemy = true, true, true
    target("nameplate1")
    print("  name, ID and enemy hidden too, from its plate:", lit(), "|", ns.TargetWhy())
    assert(lit(), "the nameplate alone is enough")
    hideName, hideGUID, hideEnemy = false, false, false
    -- another of the same kind, never on screen before: remembered by its ID
    mob("nameplate2", "Green Drake", "Dragonkin", 90001, "B2")
    target("nameplate2")
    print("  another of the same kind:", lit(), "|", ns.TargetWhy())
    assert(lit())
    -- by name when the ID is hidden
    hideGUID = true
    target("nameplate2")
    print("  ID hidden, by name:", lit())
    assert(lit())
    hideGUID = false
    -- kept for next time (saved settings)
    print("  saved:", db.creatureTypes[90001], db.creatureTypes["n:Green Drake"])
    assert(db.creatureTypes[90001] == "Dragonkin" and db.creatureTypes["n:Green Drake"] == "Dragonkin")
    -- the starting list: Nightmare Wanderer, never seen, type hidden
    mob("nameplate3", "Nightmare Wanderer", "Dragonkin", 5283, "C3")
    target("nameplate3")
    print("  Nightmare Wanderer on the starting list:", lit(), "|", ns.TargetWhy())
    assert(lit(), "Nightmare Wanderer is Dragonkin")
    -- a Humanoid stays dark, and isn't saved (only types an ability cares about)
    hideType = false
    mob("nameplate4", "Atal'ai Priest", "Humanoid", 5269, "D4")
    target("nameplate4")
    assert(not lit())
    hideType = true
    target("nameplate4")
    print("  Humanoid, type hidden:", lit(), " saved:", tostring(db.creatureTypes[5269]))
    assert(not lit() and db.creatureTypes[5269] == nil)
    -- plates are reused: a plate's old mob isn't carried over
    hideType = false
    fire("NAME_PLATE_UNIT_REMOVED", "nameplate1")
    mob("nameplate1", "Atal'ai Warrior", "Humanoid", 5270, "E5")
    fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
    hideType = true; hideName, hideGUID = true, true
    target("nameplate1")
    print("  plate reused for a Humanoid:", lit())
    assert(not lit(), "a reused plate forgets its last mob")
    hideType, hideName, hideGUID = false, false, false
    -- 2.3.3: what really happens in a dungeon fight: type, name and ID all hidden in combat,
    -- readable out of combat (Sunken Temple, 7 Dec)
    print("Proc City 2.3.3: learning before the pull")
    local fighting = false
    local oldACombat, oldLock, oldIsUnit, oldPlates = UnitAffectingCombat, InCombatLockdown, UnitIsUnit, C_NamePlate.GetNamePlates
    UnitAffectingCombat = function() return fighting end
    InCombatLockdown = function() return fighting end
    local function dungeon(on) hideType, hideName, hideGUID = on, on, on end
    local function onScreen(list)
        local out = {}
        for _, token in ipairs(list) do out[#out + 1] = { namePlateUnitToken = token } end
        C_NamePlate.GetNamePlates = function() return out end
    end
    fire("PLAYER_ENTERING_WORLD")
    db.creatureTypes = nil
    PLATES = {}
    -- the plates appear mid-fight (pulled from out of sight): nothing can be learned then
    fighting = true; dungeon(true)
    mob("nameplate6", "Nightmare Drake", "Dragonkin", 90006, "G7")
    mob("nameplate7", "Nightmare Drake", "Dragonkin", 90006, "G8")
    PLATES.nameplate6 = { namePlateUnitToken = "nameplate6" }
    PLATES.nameplate7 = { namePlateUnitToken = "nameplate7" }
    onScreen({ "nameplate6", "nameplate7" })
    fire("NAME_PLATE_UNIT_ADDED", "nameplate6"); fire("NAME_PLATE_UNIT_ADDED", "nameplate7")
    target("nameplate6")
    print("  plates first seen mid-fight:", lit())
    assert(not lit())
    -- the fight ends; out of combat the game says again, and the once-a-second scan learns them
    fighting = false; dungeon(false)
    ns.ScanPlates()
    -- the next pull: everything hidden again
    fighting = true; dungeon(true)
    target("nameplate7")
    print("  learned between pulls, now in combat:", lit(), "|", ns.TargetWhy())
    assert(lit(), "the scan out of combat learned the plates")
    -- the game won't say which plate is the target that way: it's found by comparing units
    C_NamePlate.GetNamePlateForUnit = function() return nil end
    UnitIsUnit = function(a, b) return UNITS[a] ~= nil and UNITS[b] ~= nil and UNITS[a].guid == UNITS[b].guid end
    target("nameplate6")
    print("  target's plate found by comparing units:", lit(), "|", ns.TargetWhy():match("your target's: [^.]*"))
    assert(lit())
    -- neither works: the target picked before the pull is kept
    UnitIsUnit = nil
    fighting = false; dungeon(false)
    mob("nameplate8", "Nightmare Drake", "Dragonkin", 90007, "H9")
    target("nameplate8")
    fighting = true; dungeon(true)
    ns.UpdateTarget()
    print("  targeted before the pull, plate not findable:", lit(), "|", ns.TargetWhy():match("your target: [^.]*"))
    assert(lit(), "kept from before the pull")
    -- switching target mid-fight to something unknown drops it
    mob("nameplate9", "Atal'ai Slave", "Humanoid", 5271, "I1")
    target("nameplate9")
    print("  switched mid-fight to an unknown mob:", lit())
    assert(not lit())
    -- /proc debug counts what was readable where
    local why = ns.TargetWhy()
    print("  debug:", why:match("Types read.*"))
    assert(why:find("out of combat %d+, hidden 0; in combat read 0, hidden %d+"))
    fighting = false; dungeon(false)
    UnitAffectingCombat, InCombatLockdown, UnitIsUnit, C_NamePlate.GetNamePlates = oldACombat, oldLock, oldIsUnit, oldPlates
    C_NamePlate.GetNamePlateForUnit = function(u)
        for token, plate in pairs(PLATES) do
            if UNITS[token] and UNITS[u] and UNITS[token].guid == UNITS[u].guid then return plate end
        end
    end
    -- 2.3.5: raids hide type, name and ID even out of combat (Onyxia's Lair, 10 Dec)
    print("Proc City 2.3.5: raids, where the game hides everything")
    local oldInst, oldIsUnit2, oldClass = GetInstanceInfo, UnitIsUnit, UnitClassification
    local INST = { "Onyxia's Lair", 249 }
    GetInstanceInfo = function() return INST[1], "raid", 9, "40 Player", 40, 0, false, INST[2] end
    fire("PLAYER_ENTERING_WORLD")
    db.creatureTypes = nil
    PLATES = {}
    dungeon(true)
    mob("nameplate1", "Onyxian Warder", "Dragonkin", 12129, "J1")
    target("nameplate1")
    print("  Onyxian Warder, everything hidden, out of combat:", lit(), "|", ns.TargetWhy():match("your target: [^.]*"))
    assert(lit(), "every enemy in Onyxia's Lair is Dragonkin")
    -- the ID hidden too: the zone's name does it
    INST[2] = "SECRET"
    target("nameplate1")
    print("  instance ID hidden, by the zone's name:", lit())
    assert(lit())
    -- Blackwing Lair: bosses only
    INST[1], INST[2] = "Blackwing Lair", 469
    mob("nameplate2", "Blackwing Legionnaire", "Humanoid", 12416, "K1")
    mob("boss1", "Broodlord Lashlayer", "Dragonkin", 12017, "L1")
    mob("nameplate3", "Broodlord Lashlayer", "Dragonkin", 12017, "L1")
    UnitIsUnit = function(a, b) return UNITS[a] ~= nil and UNITS[b] ~= nil and UNITS[a].guid == UNITS[b].guid end
    target("nameplate2")
    print("  BWL trash:", lit())
    assert(not lit(), "BWL trash is mixed, so it's left dark")
    target("nameplate3")
    print("  BWL boss:", lit(), "|", ns.TargetWhy():match("your target: [^.]*"))
    assert(lit(), "every BWL boss is Dragonkin")
    -- the boss frames don't say: a skull-level mob counts
    UnitIsUnit = nil
    UnitClassification = function(u) return UNITS[u] and UNITS[u].name == "Broodlord Lashlayer" and "worldboss" or "elite" end
    target("nameplate3")
    print("  BWL boss by skull level:", lit())
    assert(lit())
    UNITS.boss1 = nil
    -- somewhere else, everything hidden: still dark
    INST[1], INST[2] = "Molten Core", 409
    target("nameplate3")
    print("  another raid, nothing known:", lit())
    assert(not lit())
    dungeon(false)
    GetInstanceInfo, UnitIsUnit, UnitClassification = oldInst, oldIsUnit2, oldClass
    fire("PLAYER_ENTERING_WORLD")
    -- the world, where the game says: still straight from the game
    mob("nameplate5", "Cliff Giant", "Giant", 2253, "F6")
    target("nameplate5")
    print("  out in the world:", lit(), "|", ns.TargetWhy())
    assert(lit())
    UnitName, UnitGUID, C_NamePlate.GetNamePlateForUnit, issecretvalue = oldName, oldGUID, oldPlate, oldSecret
    db.creatureTypes = nil
    C_Spell.GetSpellInfo, IsPlayerSpell, UnitCreatureType, UnitCanAttack, UnitExists, UnitIsDead = old[1], old[2], old[3], old[4], old[5], old[6]
    fire("PLAYER_TARGET_CHANGED")
end
if addonName == "LFGWhereabouts" then
    print("LFG Whereabouts: zones in the group finder")
    -- the game's group finder, loaded on demand: one function fills in every listing
    local blizzardRan = 0
    function LFGBrowseSearchEntry_Update(self) blizzardRan = blizzardRan + 1 end
    hooksecurefunc = hooksecurefunc or function(name, post)
        local orig = _G[name]
        _G[name] = function(...) local r = { orig(...) }; post(...); return unpack(r) end
    end
    local RESULTS = {
        [1] = { info = { numMembers = 1 }, player = { areaName = "Stranglethorn Vale" } },
        [2] = { info = { numMembers = 3 }, leader = { areaName = "Orgrimmar" } },
        [3] = { info = { numMembers = 1 }, player = { areaName = "" } },
        [4] = { info = { numMembers = 1 }, player = { areaName = "Undercity" } },
    }
    C_LFGList = {
        GetSearchResultInfo = function(id) return RESULTS[id] and RESULTS[id].info end,
        GetSearchResultPlayerInfo = function(id, i) return RESULTS[id] and RESULTS[id].player end,
        GetSearchResultLeaderInfo = function(id) return RESULTS[id] and RESULTS[id].leader end,
    }
    GetRealZoneText = function() return "Orgrimmar" end
    fire("ADDON_LOADED", "Blizzard_GroupFinder_VanillaStyle")
    local entries = {}
    for id = 1, 4 do
        local e = CreateFrame("Button")
        rawset(e, "resultID", id)
        LFGBrowseSearchEntry_Update(e)
        entries[id] = e
    end
    local function show(id)
        local r = ns.LabelFor(entries[id])
        if not r then return "(none)" end
        return r._shown and (tostring(r._text) .. "  colour " .. table.concat(r._color or {}, ",")) or "(hidden)"
    end
    print("  Blizzard's own update still runs:", blizzardRan == 4)
    print("  solo player:", show(1))
    print("  group (leader, in your zone, green):", show(2))
    print("  no zone given:", show(3))
    LFGWhereaboutsDB.groups = false; LFGBrowseSearchEntry_Update(entries[2])
    print("  groups off:", show(2))
    LFGWhereaboutsDB.groups = true
    rawset(entries[4], "isDelisted", true); LFGBrowseSearchEntry_Update(entries[4])
    print("  delisted (grey):", show(4))
    issecretvalue = function(v) return v == "SECRET" end
    RESULTS[1].player.areaName = "SECRET"; LFGBrowseSearchEntry_Update(entries[1])
    print("  zone handed over hidden, still shown:", show(1))
    issecretvalue = nil
    RESULTS[1] = nil; LFGBrowseSearchEntry_Update(entries[1])
    print("  listing gone:", show(1))
    C_LFGList.GetSearchResultInfo = function() error("blocked") end; LFGBrowseSearchEntry_Update(entries[2])
    print("  game refuses:", show(2))
end

if addonName == "LFGWhereabouts" then
    print("LFG Whereabouts 1.1: colour by distance to the dungeon they're queued for")
    -- a small world: Eastern Kingdoms and Kalimdor, a few zones, one entrance pin
    local MAPS = {
        [947]  = { mapID = 947, name = "Azeroth", mapType = 1, parentMapID = 0 },
        [1415] = { mapID = 1415, name = "Eastern Kingdoms", mapType = 2, parentMapID = 947 },
        [1414] = { mapID = 1414, name = "Kalimdor", mapType = 2, parentMapID = 947 },
        [1436] = { mapID = 1436, name = "Westfall", mapType = 3, parentMapID = 1415 },
        [1429] = { mapID = 1429, name = "Elwynn Forest", mapType = 3, parentMapID = 1415 },
        [1420] = { mapID = 1420, name = "Tirisfal Glades", mapType = 3, parentMapID = 1415 },
        [1449] = { mapID = 1449, name = "Un'Goro Crater", mapType = 3, parentMapID = 1414 },
        [9001] = { mapID = 9001, name = "Riverglades", mapType = 3, parentMapID = 1415 },
        [9100] = { mapID = 9100, name = "Darkspear Islands", mapType = 3, parentMapID = 0 }, -- its own map
    }
    BEST = 9100 -- standing on Darkspear Islands, like the screenshot
    local RECTS = { -- minX, maxX, minY, maxY on the continent
        [1436] = { 0.40, 0.50, 0.70, 0.80 }, [1429] = { 0.48, 0.58, 0.64, 0.72 },
        [1420] = { 0.40, 0.50, 0.10, 0.20 }, [1449] = { 0.50, 0.60, 0.70, 0.80 },
        [9001] = { 0.60, 0.70, 0.40, 0.50 },
    }
    C_Map = {
        GetMapInfo = function(id) return MAPS[id] end,
        GetBestMapForUnit = function() return BEST end,
        GetMapChildrenInfo = function(id, _, all) -- only what's really under that map
            local out = {}
            for _, m in pairs(MAPS) do
                local p, guard = m.parentMapID, 0
                while p and p ~= 0 and guard < 10 do
                    if p == id then out[#out + 1] = m break end
                    if not all then break end
                    p, guard = MAPS[p] and MAPS[p].parentMapID, guard + 1
                end
            end
            return out
        end,
        GetMapRectOnMap = function(id, top) local r = RECTS[id]; if r then return r[1], r[2], r[3], r[4] end end,
        GetMapWorldSize = function(id) return 20000, 30000 end,
    }
    C_EncounterJournal = { GetDungeonEntrancesForMap = function(id)
        if id == 1436 then return { { name = "The Deadmines", position = { x = 0.5, y = 0.9 } } } end
        return {}
    end }
    local ACT = { [1] = "The Deadmines", [2] = "The Shaper\226\128\153s Terrace", [3] = "Questing", [4] = "Krol'dok Stronghold" }
    C_LFGList.GetActivityInfoTable = function(id) return ACT[id] and { fullName = ACT[id] } end
    local where, acts = "Westfall", { 1 }
    C_LFGList.GetSearchResultInfo = function() return { numMembers = 1, activityIDs = acts } end
    C_LFGList.GetSearchResultPlayerInfo = function() return { areaName = where } end
    local e = CreateFrame("Button"); rawset(e, "resultID", 1)
    local function try(zone, list, label)
        where, acts = zone, list
        LFGBrowseSearchEntry_Update(e)
        local r = ns.LabelFor(e)
        local c = r._color or {}
        local name = (c[1] == 0.3 and c[2] == 1) and "GREEN" or (c[1] == 1 and c[2] == 0.85) and "YELLOW"
            or (c[1] == 1 and c[2] == 0.3) and "RED" or ("other " .. table.concat(c, ","))
        print(("  %-58s %s"):format(label .. " (" .. tostring(r._text) .. ")", name))
    end
    LFGWhereaboutsDB.colourBy, LFGWhereaboutsDB.closeYards, LFGWhereaboutsDB.enabled, LFGWhereaboutsDB.groups = "dungeon", 3500, true, true
    try("Westfall", { 1 }, "in Westfall, queued Deadmines (its zone)")
    try("Elwynn Forest", { 1 }, "next zone over, queued Deadmines")
    try("Tirisfal Glades", { 1 }, "far north, same continent, queued Deadmines")
    try("Un'Goro Crater", { 1 }, "Kalimdor, queued Deadmines")
    try("Un'Goro Crater", { 2 }, "Un'Goro, queued Shaper's Terrace (from the list)")
    try("Westfall", { 2 }, "Westfall, queued Shaper's Terrace")
    try("Un'Goro Crater", { 1, 2 }, "Un'Goro, queued Deadmines and Shaper's Terrace")
    try("Riverglades", { 4 }, "Riverglades (new zone), queued Krol'dok Stronghold")
    try("Westfall", { 3 }, "queued something with no place")
    try("Some Subzone", { 1 }, "a zone the map doesn't know")
    LFGWhereaboutsDB.closeYards = 1000
    try("Elwynn Forest", { 1 }, "next zone over, green only within 1000 yards")
    LFGWhereaboutsDB.closeYards = 3500
    LFGWhereaboutsDB.colourBy = "none"
    try("Westfall", { 1 }, "colours off")
    LFGWhereaboutsDB.colourBy = "dungeon"
    -- 1.3: fade the far ones
    local function alpha(zone, list) where, acts = zone, list; LFGBrowseSearchEntry_Update(e); return e._alpha or 1 end
    LFGWhereaboutsDB.fade, LFGWhereaboutsDB.fadeAlpha = "red", 35
    print("  fade red only: Kalimdor", alpha("Un'Goro Crater", { 1 }), " far north", alpha("Tirisfal Glades", { 1 }), " Westfall", alpha("Westfall", { 1 }))
    assert(alpha("Un'Goro Crater", { 1 }) == 0.35 and alpha("Tirisfal Glades", { 1 }) == 1 and alpha("Westfall", { 1 }) == 1)
    LFGWhereaboutsDB.fade = "notgreen"
    print("  fade all but close: far north", alpha("Tirisfal Glades", { 1 }), " Westfall", alpha("Westfall", { 1 }), " unknown zone", alpha("Some Subzone", { 1 }))
    assert(alpha("Tirisfal Glades", { 1 }) == 0.35 and alpha("Westfall", { 1 }) == 1 and alpha("Some Subzone", { 1 }) == 1)
    -- colours off still fades by distance; delisted entries are left alone
    LFGWhereaboutsDB.colourBy = "none"
    print("  colours off, fading on:", alpha("Un'Goro Crater", { 1 }))
    assert(alpha("Un'Goro Crater", { 1 }) == 0.35)
    LFGWhereaboutsDB.colourBy = "dungeon"
    rawset(e, "isDelisted", true)
    print("  delisted:", alpha("Un'Goro Crater", { 1 }))
    assert(alpha("Un'Goro Crater", { 1 }) == 1)
    rawset(e, "isDelisted", nil)
    LFGWhereaboutsDB.fade = "none"
    print("  fading off:", alpha("Un'Goro Crater", { 1 }))
    assert(alpha("Un'Goro Crater", { 1 }) == 1)
    C_LFGList.GetSearchResults = function() return 2, { 1, 2 } end
    where, acts = "Elwynn Forest", { 1, 2 }
    SlashCmdList.LFGWHEREABOUTS("list")
    for i = #log - 1, #log do print("  " .. tostring(log[i])) end
    print("  /where debug:")
    for _, line in ipairs(ns.WorldReport()) do print("    " .. line) end
    print("  places known: zones", (function() local n = 0 for _ in pairs(ns.World().zones) do n = n + 1 end return n end)(),
          " entrance pins", (function() local n = 0 for _ in pairs(ns.World().entrances) do n = n + 1 end return n end)())
end

-- LFG Whereabouts 1.4: LFG Forever's players list
if addonName == "LFGWhereabouts" then
    print("LFG Whereabouts 1.4: colours in LFG Forever's list")
    local db = LFGWhereaboutsDB
    db.enabled, db.colourBy, db.fade, db.lfgForever, db.closeYards = true, "dungeon", "none", true, 3500
    -- hooksecurefunc on an object, as the game has it
    local oldHook = hooksecurefunc
    hooksecurefunc = function(a, b, c)
        if type(a) == "table" then
            local orig = a[b]
            rawset(a, b, function(...) local r = { orig(...) }; c(...); return unpack(r) end)
        else
            return oldHook(a, b)
        end
    end
    -- the listings: by result ID
    local ZONES = { [1] = "Westfall", [2] = "Un'Goro Crater", [3] = "Tirisfal Glades", [4] = "Westfall" }
    C_LFGList.GetSearchResultInfo = function(id) return ZONES[id] and { numMembers = 1, activityIDs = { 1 } } end
    C_LFGList.GetSearchResultPlayerInfo = function(id) return { areaName = ZONES[id] } end
    -- LFG Forever's rows redraw like its UpdateRow: zone text, then its grey on the zone
    local rows = {}
    local function redraw(row)
        row.LFGFZone:SetText("| " .. tostring(ZONES[row.resultID]))
        row.LFGFZone:SetTextColor(0.5, 0.5, 0.5)
    end
    local function newRow(id)
        local row = CreateFrame("Button")
        rawset(row, "resultID", id)
        rawset(row, "LFGFZone", row:CreateFontString())
        row.LFGFZone:Show()
        rows[#rows + 1] = row
        return row
    end
    for id = 1, 3 do newRow(id) end
    local box = { ForEachFrame = function(self, fn) for _, r in ipairs(rows) do fn(r) end end }
    local function colour(i)
        local c = rows[i].LFGFZone._color or {}
        if c[1] == 0.3 and c[2] == 1 then return "GREEN" end
        if c[1] == 1 and c[2] == 0.85 then return "YELLOW" end
        if c[1] == 1 and c[2] == 0.3 then return "RED" end
        return "their grey"
    end
    -- LFG Forever is installed, its window not built yet
    C_AddOns.IsAddOnLoaded = function(n) return n == "LFGForever" end
    fire("PLAYER_LOGIN")
    print("  window not built yet, attached:", tostring(ns.AttachLFGForever()))
    assert(not ns.AttachLFGForever())
    -- first time it's opened
    LFGForeverFrame = CreateFrame("Frame")
    rawset(LFGForeverFrame, "Content", { ListPanel = { ScrollBox = box } })
    assert(ns.AttachLFGForever(), "finds the window once it exists")
    LFGForeverFrame:Show()
    ns.RefreshLFGForever()
    print("  opened: Westfall", colour(1), " Un'Goro", colour(2), " Tirisfal", colour(3))
    assert(colour(1) == "GREEN" and colour(2) == "RED" and colour(3) == "YELLOW")
    -- LFG Forever redraws a row (a new search result in it): our colour goes straight back on
    rawset(rows[1], "resultID", 2); ZONES[2] = "Un'Goro Crater"; redraw(rows[1])
    print("  row redrawn for another player:", colour(1))
    assert(colour(1) == "RED")
    rawset(rows[1], "resultID", 1); redraw(rows[1])
    assert(colour(1) == "GREEN")
    -- a new row (scrolling) is picked up by the next sweep
    newRow(4); redraw(rows[4])
    print("  new row before the sweep:", colour(4))
    ns.RefreshLFGForever()
    print("  after the sweep:", colour(4))
    assert(colour(4) == "GREEN")
    -- delisted keeps their grey
    rawset(rows[2], "isDelisted", true); redraw(rows[2])
    print("  delisted:", colour(2))
    assert(colour(2) == "their grey")
    rawset(rows[2], "isDelisted", nil); redraw(rows[2])
    -- a zone the game hides: left as it is
    issecretvalue = function(v) return v == "SECRET" end
    ZONES[3] = "SECRET"; redraw(rows[3])
    print("  hidden zone:", colour(3))
    assert(colour(3) == "their grey")
    issecretvalue = nil; ZONES[3] = "Tirisfal Glades"; redraw(rows[3])
    -- the fade works on its rows too
    db.fade = "red"; ns.RefreshLFGForever()
    print("  fade red: Un'Goro row alpha", rows[2]._alpha, " Westfall", rows[1]._alpha or 1)
    assert(rows[2]._alpha == 0.35 and (rows[1]._alpha or 1) == 1)
    db.fade = "none"; ns.RefreshLFGForever()
    assert(rows[2]._alpha == 1, "fade undone")
    -- turned off on the settings page: LFG Forever's own colour stays
    db.lfgForever = false
    for _, r in ipairs(rows) do redraw(r) end
    print("  turned off:", colour(1), colour(2), colour(3))
    assert(colour(1) == "their grey" and colour(2) == "their grey")
    db.lfgForever = true
    -- colour by your zone
    db.colourBy = "you"; GetRealZoneText = function() return "Westfall" end
    for _, r in ipairs(rows) do redraw(r) end
    print("  green if in your zone: Westfall", colour(1), " Un'Goro", colour(2))
    assert(colour(1) == "GREEN" and colour(2) == "their grey")
    db.colourBy = "dungeon"
    -- a hook can't loop: our own SetTextColor doesn't set it off again
    local calls = 0
    local fs = rows[1].LFGFZone
    local inner = rawget(fs, "SetTextColor")
    rawset(fs, "SetTextColor", function(...) calls = calls + 1; return inner(...) end)
    redraw(rows[1])
    print("  colour sets for one redraw:", calls)
    assert(calls <= 3)
    LFGForeverFrame:Hide()
    LFGForeverFrame = nil
    hooksecurefunc = oldHook
end

if addonName == "WhatBiome" then
    print("What Biome: the biome you're in, and your items it boosts")
    local db = WhatBiomeDB
    local t = ns.text
    local bf = t.frame
    local function plain() return bf._shown and (tostring(bf.text._text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) or "(hidden)" end
    local oldSub, oldZone, oldInv, oldCont, oldItem = GetSubZoneText, ZONE_NOW, GetInventoryItemID, C_Container, C_Item
    local NAMES = { [19120] = "Rune of the Guard Captain", [11819] = "Second Wind", [12930] = "Briarwood Reed",
                    [5000] = "Staff of Westfall", [6000] = "Hearthstone", [7000] = "Mark of Tyranny" }
    local WORN, BAG = { [13] = 19120 }, { 11819, 6000, 5000, 7000 }
    GetSubZoneText = function() return SUB_NOW or "" end
    GetInventoryItemID = function(_, slot) return WORN[slot] end
    C_Container = { GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end,
                    GetContainerItemID = function(b, s) return b == 0 and BAG[s] or nil end }
    C_Item = { GetItemNameByID = function(id) return NAMES[id] end }
    local chat = {}
    DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) chat[#chat + 1] = m end }
    local function show(where, sub) ZONE_NOW, SUB_NOW = where, sub or ""; t:Update() return plain() end

    print("  your biome items:")
    for _, i in ipairs(ns.YourItems()) do print("   ", i.name, i.equipped and "equipped" or "bags", table.concat(i.biomes or i.places, ",")) end
    assert(#ns.YourItems() == 4, "the hearthstone isn't a biome item")

    local s = show("Elwynn Forest")
    print("  Elwynn Forest:", (s:gsub("\n", " / ")))
    assert(s:find("Biome: Forest") and s:find("Boosted: Rune of the Guard Captain") and s:find("In your bags: Staff of Westfall"))
    assert(not s:find("Second Wind"), "Second Wind is for mountains")
    s = show("Loch Modan")
    print("  Loch Modan:", (s:gsub("\n", " / ")))
    assert(s:find("Boosted: Rune of the Guard Captain") and s:find("In your bags: Second Wind"))
    s = show("Tanaris", "Gadgetzan")
    print("  Gadgetzan:", (s:gsub("\n", " / ")))
    assert(s == "Biome: City\nIn your bags: Mark of Tyranny (boosted here)")
    s = show("Tanaris")
    print("  Tanaris outside town:", s)
    assert(s == "Biome: Wasteland, Desert")
    -- items off: just the biome
    db.items = false
    s = show("Loch Modan")
    assert(s == "Biome: Forest, Mountain")
    db.items = true
    -- too many: three lines, then "and N more"
    WORN[14] = 21565; NAMES[21565] = "Rune of Perfection"; BAG[#BAG + 1] = 271903; NAMES[271903] = "Enriched Seal"
    s = show("Elwynn Forest")
    print("  lots boosted:", (s:gsub("\n", " / ")))
    assert(s:find("and 2 more") and select(2, s:gsub("\n", "")) == 3)
    WORN[14] = nil; BAG[#BAG] = nil
    -- the chat nudge: once per place, only for bag items
    chat = {}
    ZONE_NOW, SUB_NOW = "Loch Modan", ""
    local ev  -- What Biome's own event frame (the one that also had PLAYER_LOGIN)
    for _, f in ipairs(frames) do
        if f._events and f._events.ZONE_CHANGED_NEW_AREA and f._events.PLAYER_LOGIN and f._events.ADDON_LOADED then ev = f end
    end
    scripts[ev].OnEvent(ev, "ZONE_CHANGED_NEW_AREA")
    scripts[ev].OnEvent(ev, "ZONE_CHANGED")
    print("  nudge:", table.concat(chat, " | "))
    assert(#chat == 1 and chat[1]:find("Second Wind is boosted here %(Loch Modan%)"))
    db.nudge = false
    ZONE_NOW = "Redridge Mountains"
    scripts[ev].OnEvent(ev, "ZONE_CHANGED_NEW_AREA")
    assert(#chat == 1, "nudge off")
    db.nudge = true
    -- 1.3.0 (suggestion on CurseForge): no nudge while flying over places on a flight path;
    -- it says so where you land instead (PLAYER_CONTROL_GAINED)
    local oldTaxi, onTaxi = UnitOnTaxi, true
    UnitOnTaxi = function(u) return u == "player" and onTaxi end
    chat = {}
    ZONE_NOW, SUB_NOW = "Dun Morogh", ""      -- flying over: Mountainous, Second Wind in the bags
    scripts[ev].OnEvent(ev, "ZONE_CHANGED_NEW_AREA")
    assert(#chat == 0, "no nudge while on a flight path")
    ZONE_NOW = "Elwynn Forest"                -- still flying: Forest, Staff of Westfall in the bags
    scripts[ev].OnEvent(ev, "ZONE_CHANGED_NEW_AREA")
    assert(#chat == 0, "no nudge while on a flight path")
    onTaxi = false                            -- landed in Elwynn Forest
    assert(ev._events.PLAYER_CONTROL_GAINED, "listens for landing")
    scripts[ev].OnEvent(ev, "PLAYER_CONTROL_GAINED")
    print("  landed after a flight:", table.concat(chat, " | "))
    assert(#chat == 1 and chat[1]:find("Staff of Westfall is boosted here %(Elwynn Forest%)"), "nudge where you land")
    -- unticked: a nudge for each place you fly over, as before
    db.quietTaxi = false
    onTaxi = true
    chat = {}
    ZONE_NOW = "Dun Morogh"
    scripts[ev].OnEvent(ev, "ZONE_CHANGED_NEW_AREA")
    assert(#chat == 1 and chat[1]:find("Second Wind is boosted here %(Dun Morogh%)"), "nudge on a flight path when asked")
    db.quietTaxi = true
    UnitOnTaxi, onTaxi = oldTaxi, false
    -- the tooltip lists every biome item and where it counts
    local lines = {}
    local tt = setmetatable({}, { __index = function() return function() end end })
    tt.AddLine = function(_, l) lines[#lines + 1] = l end
    tt.AddDoubleLine = function(_, a, b) lines[#lines + 1] = a .. " = " .. b end
    ZONE_NOW = "Loch Modan"
    GameTooltip = tt
    scripts[bf].OnEnter(bf)
    print("  tooltip:", table.concat(lines, " | "))
    assert(table.concat(lines, "|"):find("Second Wind %(bags%) = Mountainous"))
    -- 1.0.1: a reported place: "(reported)", and items there are "likely" boosted
    -- 1.2.1: The Rootspire goes by Hyjal Summit's set (test server data, reported)
    lines = {}
    ZONE_NOW, SUB_NOW = "Hyjal Summit", "The Rootspire"
    s = show("Hyjal Summit", "The Rootspire")
    print("  The Rootspire:", (s:gsub("\n", " / ")))
    assert(s:find("^Biome: Forest, Mountain %(reported%)\nLikely boosted: Rune of the Guard Captain"), s)
    scripts[bf].OnEnter(bf)
    print("  tooltip there:", table.concat(lines, " | "):sub(1, 200))
    assert(table.concat(lines, "|"):find("Reported: from the test server's game data"))
    BAG[#BAG + 1] = 249469; NAMES[249469] = "Frozen Heart of the Mountain"  -- snowy
    chat = {}
    ZONE_NOW, SUB_NOW = "Hyjal Summit", "Southern Peaks"
    scripts[ev].OnEvent(ev, "ZONE_CHANGED")
    print("  nudge at Southern Peaks:", table.concat(chat, " | "))
    assert(#chat == 1 and chat[1]:find("Frozen Heart of the Mountain is likely boosted here %(Southern Peaks, reported, not confirmed yet%)"))
    s = show("Hyjal Summit", "Southern Peaks")
    assert(s == "Biome: Snow (reported)\nIn your bags: Frozen Heart of the Mountain (likely boosted here)", s)
    SlashCmdList.WHATBIOME("where")
    assert(chat[#chat]:find("Southern Peaks: Snowy %(reported, not confirmed"))
    BAG[#BAG] = nil
    -- 1.2.1: The Undergrove is Marsh, Haunted and Cavernous (test server data, reported)
    BAG[#BAG + 1] = 12930  -- Briarwood Reed, marsh
    chat = {}
    ZONE_NOW, SUB_NOW = "Hyjal Summit", "The Undergrove"
    scripts[ev].OnEvent(ev, "ZONE_CHANGED")
    print("  nudge at The Undergrove:", table.concat(chat, " | "))
    assert(#chat == 1 and chat[1]:find("Briarwood Reed is likely boosted here %(The Undergrove, reported"))
    s = show("Hyjal Summit", "The Undergrove")
    print("  The Undergrove:", (s:gsub("\n", " / ")))
    assert(s:find("^Biome: Marsh, Haunted, Cavern %(reported%)") and s:find("In your bags: Briarwood Reed %(likely boosted here%)"), s)
    SlashCmdList.WHATBIOME("where")
    assert(chat[#chat]:find("The Undergrove: Marsh and Swamp, Haunted, Cavernous or Underground %(reported"))
    BAG[#BAG] = nil
    -- 1.2.1: no nudge where the biome isn't known
    BAG[#BAG + 1] = 12930
    chat = {}
    ZONE_NOW, SUB_NOW = "Deeprun Tram", ""
    scripts[ev].OnEvent(ev, "ZONE_CHANGED")
    assert(#chat == 0, "no nudge where the biome isn't known")
    SlashCmdList.WHATBIOME("where")
    assert(chat[#chat]:find("Deeprun Tram: not known yet"))
    BAG[#BAG] = nil
    -- 1.1.1: Rusthowl's Worn Collar counts in Mount Hyjal (a zone item), not elsewhere
    BAG[#BAG + 1] = 281598; NAMES[281598] = "Rusthowl's Worn Collar"
    s = show("Mount Hyjal")
    print("  Mount Hyjal:", (s:gsub("\n", " / ")))
    assert(s:find("In your bags: Rusthowl's Worn Collar"), s)
    s = show("Winterspring")
    assert(not s:find("Rusthowl"), s)
    BAG[#BAG] = nil
    -- 1.2.2: biome items from the 1.60.2 data count by ID (Loop of Lingering Echoes, Haunted)
    BAG[#BAG + 1] = 278433; NAMES[278433] = "Loop of Lingering Echoes"
    s = show("Duskwood")
    print("  Duskwood:", (s:gsub("\n", " / ")))
    assert(s:find("In your bags: Loop of Lingering Echoes"), s)
    s = show("Elwynn Forest")
    assert(not s:find("Loop of Lingering Echoes"), s)
    BAG[#BAG] = nil
    -- an area of that name outside Hyjal Summit goes by its zone
    s = show("Winterspring", "Southern Peaks")
    print("  a \"Southern Peaks\" in Winterspring:", s)
    assert(not s:find("reported"))
    -- somewhere unknown: says so, with the area; test still shows a sample
    ZONE_NOW, SUB_NOW = "Deeprun Tram", ""
    t:Update()
    print("  Deeprun Tram:", plain())
    assert(plain() == "Biome: not known yet (Deeprun Tram)")
    SlashCmdList.WHATBIOME("test")
    print("  test at Deeprun Tram:", (plain():gsub("\n", " / ")))
    assert(plain():find("Biome: Forest, Mountain") and plain():find("Rune of the Guard Captain"))
    SlashCmdList.WHATBIOME("test")
    SlashCmdList.WHATBIOME("where")
    SlashCmdList.WHATBIOME("items")
    print("  /whatbiome where, items:", table.concat(chat, " | "):sub(-300))
    -- 1.2.0: Buff Notice installed too: What Biome switches off, and says so
    do
        local oldLoaded, oldCO = C_AddOns.IsAddOnLoaded, ns.CreateOptions
        local spec
        ns.CreateOptions = function(s) spec = s end
        C_AddOns.IsAddOnLoaded = function(n) return n == "BattleShoutReminder" end
        assert(ns.BuffNoticeFirst())
        chat = {}
        scripts[ev].OnEvent(ev, "PLAYER_LOGIN")
        print("  Buff Notice installed, at login:", chat[1])
        assert(chat[1]:find("Buff Notice is installed, so What Biome is switched off"))
        assert(spec.controls[1].label == "Switched off: Buff Notice has priority")
        for _, c in ipairs(spec.controls) do assert(c.key ~= "biomeShow", "no controls that do nothing") end
        s = show("Elwynn Forest")
        assert(s == "(hidden)", "the line is off")
        chat = {}
        ZONE_NOW, SUB_NOW = "Loch Modan", ""
        scripts[ev].OnEvent(ev, "ZONE_CHANGED_NEW_AREA")
        assert(#chat == 0, "no nudge while off")
        SlashCmdList.WHATBIOME("move")
        assert(chat[1]:find("switched off") and not t:IsMoving(), "move says it's off")
        SlashCmdList.WHATBIOME("test")
        assert(not t:IsTesting() and plain() == "(hidden)")
        chat = {}
        SlashCmdList.WHATBIOME("where")
        print("  /whatbiome where while off:", chat[1])
        assert(chat[1]:find("Loch Modan: Forest and Grassland, Mountainous"), chat[1])
        -- an older Buff Notice steps aside itself: What Biome stays on
        local oldMeta = C_AddOns.GetAddOnMetadata
        C_AddOns.GetAddOnMetadata = function(n, f) if n == "BattleShoutReminder" and f == "Version" then return "2.6.1" end return oldMeta(n, f) end
        assert(not ns.BuffNoticeFirst())
        s = show("Elwynn Forest")
        assert(s:find("Biome: Forest"), s)
        C_AddOns.GetAddOnMetadata, C_AddOns.IsAddOnLoaded, ns.CreateOptions = oldMeta, oldLoaded, oldCO
        s = show("Elwynn Forest")
        assert(s:find("Biome: Forest"), s)
    end
    -- Buff Notice's line isn't here to clash: this addon makes its own frame
    assert(_G.WhatBiomeText == bf)
    GetSubZoneText, ZONE_NOW, SUB_NOW, GetInventoryItemID, C_Container, C_Item = oldSub, oldZone, nil, oldInv, oldCont, oldItem
    DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) note("chat: " .. m) end }
end

if addonName == "LootTheReal" then
    print("Loot the Real: reminders to loot the Undermine Real")
    C_Timer.After = function(_, f) f() end -- run the delayed reminder straight away
    local where, kind = "Stratholme", "party"
    GetInstanceInfo = function() return where, kind end
    UnitLevel = function() return 60 end
    local have, cap = 40, 250
    C_CurrencyInfo = {
        GetCurrencyInfo = function(id) if id == 3065 then return { name = "Tarnished Undermine Real", quantity = have, maxQuantity = cap, iconFileID = 123 } end end,
        GetCurrencyListSize = function() return 2 end,
        GetCurrencyListInfo = function(i) return i == 1 and { name = "Dungeon and Raid", isHeader = true } or { name = "Tarnished Undermine Real", isHeader = false } end,
        GetCurrencyListLink = function(i) return i == 2 and "|cffffffff|Hcurrency:3065:0|h[Tarnished Undermine Real]|h|r" end,
    }
    C_DateAndTime = { GetSecondsUntilDailyReset = function() return 3600 end }
    local LOOT = {}
    GetNumLootItems = function() return #LOOT end
    GetLootSlotInfo = function(i) local l = LOOT[i]; return 1, l.name, 1, l.currencyID end
    local target
    UnitExists = function(u) if u == "target" then return target ~= nil end return true end
    UnitIsDead = function(u) return u == "target" and target ~= nil end
    UnitName = function(u) if u == "target" then return target end return "Mitch" end
    local db = LootTheRealDB
    db.enabled, db.sound, db.onPull, db.onLeave, db.everyDungeon, db.delay = true, true, true, true, false, 0
    local b = ns.banner
    local function banner() return b._shown and tostring(b.text._text) or "(no banner)" end
    local function lastChat() return tostring(log[#log]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
    -- 1.2.1: a wrong ID picked up from the loot window (it left the banner's icon blank)
    db.realID = 2
    fire("PLAYER_LOGIN")
    print("  a wrong ID was remembered; found the Real's currency ID from the list:", db.realID)
    local realAfter = C_Timer.After
    C_Timer.After = function() end -- nothing waits: it has to show on its own
    fire("ENCOUNTER_END", 1, "Baron Rivendare", 1, 5, 1)
    print("  the moment the boss dies:", banner())
    C_Timer.After = realAfter
    have = 41; fire("CURRENCY_DISPLAY_UPDATE", 3065, 41, 1)
    print("  looted it:", banner())
    fire("ENCOUNTER_END", 1, "Baron Rivendare", 1, 5, 1)
    print("  same boss again today:", banner())
    fire("ENCOUNTER_END", 2, "Ramstein the Gorger", 1, 5, 0)
    print("  a wipe (not a kill):", banner())
    where = "The Deadmines"
    fire("ENCOUNTER_END", 3, "Edwin VanCleef", 1, 5, 1)
    print("  a dungeon without Reals:", banner())
    db.everyDungeon = true
    fire("ENCOUNTER_END", 3, "Edwin VanCleef", 1, 5, 1)
    print("  ...with 'every dungeon at 55+' on:", banner())
    fire("PLAYER_ENTERING_WORLD"); where = "Stormwind City"; kind = "none"; fire("PLAYER_ENTERING_WORLD")
    print("  left the dungeon without it:", lastChat(), "| banner:", banner())
    db.everyDungeon = false
    where, kind = "Scholomance", "party"
    have = 250
    fire("ENCOUNTER_END", 4, "Darkmaster Gandling", 1, 5, 1)
    print("  at the cap:", banner(), "|", lastChat())
    have = 41
    fire("ENCOUNTER_END", 4, "Darkmaster Gandling", 1, 5, 1)
    print("  Gandling down:", banner())
    target = "Darkmaster Gandling"; LOOT = { { name = "Ebon Hilt of Marduk" } }
    fire("LOOT_OPENED"); fire("LOOT_CLOSED")
    print("  opened his corpse, no Real in it:", banner())
    fire("ENCOUNTER_END", 5, "Ras Frostwhisper", 1, 5, 1)
    target = "Ras Frostwhisper"; LOOT = { { name = "Tarnished Undermine Real", currencyID = 3065 } }
    fire("LOOT_OPENED"); fire("LOOT_CLOSED")
    print("  closed the loot with the Real still in it:", banner())
    target = nil
    fire("PLAYER_REGEN_DISABLED"); b._shown = false
    fire("ENCOUNTER_START", 6, "Jandice Barov", 1, 5)
    print("  pulled the next boss with it still waiting:", banner())
    fire("PLAYER_REGEN_ENABLED")
    where = "Blackmaw Hold"
    have = 42; fire("CURRENCY_DISPLAY_UPDATE", 3065, 42, 1)
    print("  a Real in a dungeon it didn't know:", lastChat(), " learned:", tostring(db.learned["blackmaw hold"]))
    -- 1.3.0: mini bosses with no Real
    fire("PLAYER_ENTERING_WORLD"); where = "Stratholme"; fire("PLAYER_ENTERING_WORLD")
    db.looted = {}
    fire("ENCOUNTER_END", 7, "Hearthsinger Forresten", 1, 5, 1)
    fire("ENCOUNTER_END", 8, "Timmy the Cruel", 1, 5, 1)
    print("  mini boss not looted, then the next boss dies:", banner())
    fire("ENCOUNTER_START", 9, "Malor the Zealous", 1, 5)
    print("  pull the next one:", banner())
    scripts_click = b:GetScript("OnClick"); scripts_click(b)
    fire("ENCOUNTER_START", 10, "Cannon Master Willey", 1, 5)
    print("  after clicking it away, pull the next one:", banner())
    local n0 = #log
    fire("PLAYER_ENTERING_WORLD"); where = "Stormwind City"; kind = "none"; fire("PLAYER_ENTERING_WORLD")
    print("  left: anything listed in chat?", #log > n0 and lastChat() or "no")
    where, kind = "Stratholme", "party"; fire("PLAYER_ENTERING_WORLD")
    -- its corpse is empty (looted by mouse-over, not targeted), on two runs: skipped from then on
    local mouse
    UnitExists = function(u) if u == "target" then return target ~= nil end if u == "mouseover" then return mouse ~= nil end return true end
    UnitIsDead = function(u) return (u == "target" and target ~= nil) or (u == "mouseover" and mouse ~= nil) end
    UnitName = function(u) if u == "target" then return target end if u == "mouseover" then return mouse end return "Mitch" end
    for run = 1, 2 do
        fire("ENCOUNTER_END", 7, "Hearthsinger Forresten", 1, 5, 1)
        mouse = "Hearthsinger Forresten"; LOOT = { { name = "Linen Cloth" } }
        fire("LOOT_OPENED"); fire("LOOT_CLOSED"); mouse = nil
        print("  run " .. run .. ", his corpse had no Real:", banner())
    end
    fire("ENCOUNTER_END", 7, "Hearthsinger Forresten", 1, 5, 1)
    print("  run 3, he dies:", banner())
    -- a boss known to drop one stays on the reminder when the next dies, and is listed when you leave
    db.bosses["Baron Rivendare"] = "real"
    fire("ENCOUNTER_END", 1, "Baron Rivendare", 1, 5, 1)
    fire("ENCOUNTER_END", 8, "Timmy the Cruel", 1, 5, 1)
    print("  the Baron (drops one) not looted, then Timmy dies:", banner())
    fire("PLAYER_ENTERING_WORLD"); where = "Stormwind City"; kind = "none"; fire("PLAYER_ENTERING_WORLD")
    print("  left after moving on from the Baron:", lastChat())
    where, kind = "Scholomance", "party"
    SlashCmdList.LOOTTHEREAL("status")
    for i = #log - 3, #log do print("   ", (tostring(log[i]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) end
    SlashCmdList.LOOTTHEREAL("forget"); print("   ", lastChat())
    SlashCmdList.LOOTTHEREAL("status")
    for i = #log - 2, #log do print("   ", (tostring(log[i]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) end
    -- 1.1: sounds and effects
    local played = {}
    PlaySound = function(id, ch) played[#played + 1] = "kit " .. tostring(id) .. " " .. tostring(ch) end
    local files = { ["Interface\\AddOns\\LootTheReal\\Sounds\\real.ogg"] = true }
    PlaySoundFile = function(path, ch) played[#played + 1] = "file " .. path; return files[path] or false end
    local function last() return played[#played] or "(nothing)" end
    db.sound = true
    for _, choice in ipairs({ "raid", "coins", "legendary" }) do
        db.soundChoice = choice; ns.PlayReminderSound(); print("  sound " .. choice .. ":", last())
    end
    db.soundChoice = "custom"; db.soundFile = "real.ogg"; ns.PlayReminderSound()
    print("  my own file:", last())
    db.soundFile = "missing.mp3"; ns.PlayReminderSound()
    print("  my own file, not there:", played[#played - 1], "-> fell back to", last())
    print("  where a file name goes:", ns.SoundPath("ding"), " a full path stays:", ns.SoundPath("Sound/Doodad/Bell.ogg"))
    db.sound = false; local n = #played; ns.PlayReminderSound(); print("  sound off, nothing played:", #played == n)
    db.sound = true; db.soundChoice = "raid"
    for _, fx in ipairs({ "all", "glow", "none" }) do
        db.effects = fx
        ns.Show("Loot the Undermine Real from Baron Rivendare!", false)
        print(("  effects %-5s glow shown: %-5s shine shown: %s"):format(fx, tostring(b.glow._shown ~= false), tostring(b.shine._shown)))
    end
    db.effects = "all"
    -- 1.2.1: the coin bobs in place for as long as the banner's up (it used to fly off)
    do
        local lo, hi = 0, 0
        b.icon.SetPoint = function(self, _, _, _, x, y) if y then lo, hi = math.min(lo, y), math.max(hi, y) end end
        ns.Show("Loot the Undermine Real from Baron Rivendare!", false)
        local onUpdate = b:GetScript("OnUpdate")
        for _ = 1, 60 * 30 do onUpdate(b, 1 / 60) end -- 30 seconds at 60 fps
        print(("  coin after 30 seconds: stays between %.1f and %.1f"):format(lo, hi))
        b.icon.SetPoint = nil
    end
    -- 1.2.1: the icon is the one the game can actually show
    local CAN_LOAD = { ["Interface\\Icons\\INV_Misc_Coin_17"] = true, [123] = true, [5001] = true }
    b.icon.SetTexture = function(self, f) self._tex = f; return CAN_LOAD[f] or false end
    ns.Show("Loot the Undermine Real from Baron Rivendare!", false)
    print("  icon before seeing a Real in a loot window:", b.icon._tex)
    target = "Baron Rivendare"; LOOT = { { name = "Tarnished Undermine Real", currencyID = 3065 } }
    GetLootSlotInfo = function(i) local l = LOOT[i]; return 5001, l.name, 1, l.currencyID end
    fire("LOOT_OPENED"); fire("LOOT_CLOSED"); target = nil
    ns.Show("Loot the Undermine Real from Baron Rivendare!", false)
    print("  icon after (as the loot window showed it):", b.icon._tex)
    CAN_LOAD[5001], CAN_LOAD[123] = nil, nil
    ns.Show("Loot the Undermine Real from Baron Rivendare!", false)
    print("  neither icon loads, falls back to:", b.icon._tex)
    CAN_LOAD[5001], CAN_LOAD[123] = true, true
    -- a loot window whose 4th value isn't a currency ID doesn't overwrite the right one
    LOOT = { { name = "Tarnished Undermine Real", currencyID = 2 } }; db.realID = nil
    fire("LOOT_OPENED"); fire("LOOT_CLOSED")
    print("  learned nothing from a non-currency ID:", tostring(db.realID))
    db.realID = 3065
    -- 1.3.x: test and move work with reminders off; the Move button turns into Lock
    b._shown = false; db.enabled = false
    SlashCmdList.LOOTTHEREAL("test")
    print("  reminders off, Test still shows it:", banner())
    b:GetScript("OnClick")(b)
    print("  clicked away:", banner())
    SlashCmdList.LOOTTHEREAL("move")
    print("  reminders off, Move shows it:", banner(), " drags:", tostring(b._mouse ~= false))
    b:GetScript("OnClick")(b)
    print("  a click while moving keeps it up:", b._shown == true)
    SlashCmdList.LOOTTHEREAL("lock")
    print("  locked:", banner())
    db.enabled = true
    -- 1.3.2: knows the boss's corpse by ID, and goes away by itself
    do
        local oldGUID, oldSrc, oldSecret = UnitGUID, GetLootSourceInfo, issecretvalue
        local guids, src = {}, nil
        local function G(id) return "Creature-0-5-329-1-" .. id .. "-0000ABCDEF" end
        UnitGUID = function(u) return guids[u] end
        GetLootSourceInfo = function() if src then return unpack(src) end end
        GetLootSlotInfo = function(i) local l = LOOT[i]; return 1, l.name, 1, l.currencyID end
        where, kind = "Stratholme", "party"; fire("PLAYER_ENTERING_WORLD")
        local function kill(name, units) db.looted, db.bosses = {}, {}; b:GetScript("OnClick")(b)
            fire("ENCOUNTER_END", 1, name, 1, 5, 1, units); assert(b._shown, name .. ": reminder up") end
        local function loot(items) LOOT = items; fire("LOOT_OPENED"); fire("LOOT_CLOSED") end
        local cloth = { { name = "Linen Cloth" } }
        local function unit(id, name) return { creatureID = id, creatureName = name, remainingHealthPercent = 0 } end
        target, mouse = nil, nil
        -- fight named differently from its boss; nothing targeted, the loot says where it's from
        kill("The Unforgiven Fight", { unit(10516, "The Unforgiven") })
        src = { G(10516), 1 }; loot(cloth)
        assert(not b._shown and db.bosses["The Unforgiven Fight"] == 1, "cleared by loot source")
        -- an empty corpse has no loot to ask about: your target's ID, its name hidden
        kill("The Unforgiven Fight", { unit(10516, "The Unforgiven") })
        src = nil; target = "SECRET"; guids.target = G(10516); issecretvalue = function(v) return v == "SECRET" end
        loot({}); assert(not b._shown, "cleared by target's ID")
        -- or its name, with the ID hidden
        kill("The Unforgiven Fight", { unit(10516, "The Unforgiven") })
        target = "The Unforgiven"; guids.target = "SECRET"
        loot({}); assert(not b._shown, "cleared by the unit's name")
        -- trash looted while the dead boss is still targeted: the reminder stays, no strike
        kill("Baron Rivendare", { unit(10440, "Baron Rivendare"), unit(11030, "Mindless Undead") })
        target = "Baron Rivendare"; guids.target = G(10440); src = { G(10405), 1 }
        loot(cloth); assert(b._shown and db.bosses["Baron Rivendare"] == nil, "trash isn't the boss")
        src = { G(11030), 1 }; loot(cloth); assert(b._shown, "nor is his add")
        -- several corpses in one loot window, the boss among them
        src = { G(10405), 1, G(10440), 1 }; loot(cloth); assert(not b._shown, "area loot with the boss in it")
        -- a fight with several bosses: gone once the last of them is looted
        target, guids.target = nil, nil
        kill("The Council", { unit(1, "One"), unit(2, "Two") })
        src = { G(1), 1 }; loot(cloth); assert(b._shown and db.bosses["The Council"] == nil, "one left")
        src = { G(2), 1 }; loot(cloth); assert(not b._shown and db.bosses["The Council"] == 1, "both looted")
        -- secret or missing unit list: the old way, by name
        kill("Baron Rivendare", { unit("SECRET", "SECRET") })
        src = nil; target = "Baron Rivendare"; loot(cloth); assert(not b._shown, "by name as before")
        target = nil
        -- goes away by itself after a minute, comes back on the next pull and is listed when you leave
        local onUpdate = b:GetScript("OnUpdate")
        local function wait(s) for _ = 1, s * 10 do if b._shown then onUpdate(b, 0.1) end end end
        assert(db.hideAfter == 60)
        kill("Baron Rivendare", { unit(10440, "Baron Rivendare") })
        wait(55); assert(b._shown, "still up at 55 seconds")
        wait(10); assert(not b._shown, "gone after a minute")
        fire("ENCOUNTER_START", 9, "Malor the Zealous", 1, 5); assert(b._shown, "back on the next pull")
        wait(65); assert(not b._shown)
        db.hideAfter = 0
        fire("ENCOUNTER_START", 9, "Malor the Zealous", 1, 5); wait(400); assert(b._shown, "0 = stays")
        db.hideAfter = 60
        SlashCmdList.LOOTTHEREAL("move"); wait(70); assert(b._shown, "stays while you're moving it")
        SlashCmdList.LOOTTHEREAL("lock")
        where, kind = "Stormwind City", "none"; fire("PLAYER_ENTERING_WORLD")
        assert(lastChat():find("Baron Rivendare"), "listed when you leave")
        where, kind = "Stratholme", "party"; fire("PLAYER_ENTERING_WORLD")
        -- with a delay: one reminder once the fight's over, not after every later fight
        local realNow, now = GetTime, 5000
        GetTime = function() return now end
        db.delay = 5
        db.looted, db.bosses = {}, {}
        fire("PLAYER_REGEN_DISABLED"); b._shown = false
        fire("ENCOUNTER_END", 1, "Baron Rivendare", 1, 5, 1, { unit(10440, "Baron Rivendare") })
        assert(not b._shown, "waits while fighting")
        now = now + 20; fire("PLAYER_REGEN_ENABLED"); assert(b._shown, "reminds after the fight")
        wait(65); now = now + 100
        fire("PLAYER_REGEN_DISABLED"); fire("PLAYER_REGEN_ENABLED"); assert(not b._shown, "not after every fight")
        db.delay = 0; GetTime = realNow
        b:GetScript("OnClick")(b)
        UnitGUID, GetLootSourceInfo, issecretvalue = oldGUID, oldSrc, oldSecret
        print("  1.3.2: corpse by ID, several bosses, trash, the minute and the delay: OK")
    end
end

if addonName == "PartyCC" then
    print("Party CC: who's crowd controlled, the healer warning, and telling the group")
    local clock = 1000
    GetTime = function() clock = clock + 5; return clock end
    local db = PartyCCDB
    local inGroup, instanceGroup = true, false
    IsInGroup = function(cat) if cat then return instanceGroup end return inGroup end
    IsInRaid = function() return false end
    local MEMBERS = {
        player = { "Mitch", "WARRIOR", "DAMAGER" },
        party1 = { "Frosty", "MAGE", "DAMAGER" },
        party2 = { "Healbot", "PRIEST", "HEALER" },
    }
    UnitExists = function(u) return MEMBERS[u] ~= nil or u == "target" end
    UnitName = function(u) return MEMBERS[u] and MEMBERS[u][1] or "Nobody" end
    UnitClass = function(u) local m = MEMBERS[u]; return m and m[2], m and m[2] end
    UnitGroupRolesAssigned = function(u) return MEMBERS[u] and MEMBERS[u][3] or "NONE" end
    UnitIsDeadOrGhost = function() return false end
    UnitIsCharmed = function() return false end
    RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 }, PRIEST = { r = 1, g = 1, b = 1 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
    AuraUtil = { AuraFilters = { CrowdControl = "CROWD_CONTROL" } }
    local AURAS = { player = {}, party1 = {}, party2 = {} }
    local hide = false -- the game hiding aura names (in combat)
    C_UnitAuras = {
        GetAuraDataByIndex = function(u, i, filter)
            local out = {}
            for _, a in ipairs(AURAS[u] or {}) do
                if not filter:find("CROWD_CONTROL", 1, true) or a.cc then out[#out + 1] = a end
            end
            local a = out[i]
            if not a then return nil end
            return { name = hide and "SECRET" or a.name, icon = "icon-" .. a.name, expirationTime = hide and "SECRET" or clock + 6, auraInstanceID = i }
        end,
    }
    issecretvalue = function(v) return v == "SECRET" end
    local LOC = {}
    C_LossOfControl = {
        GetActiveLossOfControlDataCount = function() return #LOC end,
        GetActiveLossOfControlData = function(i) return LOC[i] end,
    }
    SPELLS = { [853] = "Hammer of Justice" }
    local sound = #PLAYED
    local function rows()
        local out = {}
        for _, r in ipairs(ns.rows) do
            if r._shown then out[#out + 1] = tostring(r.name._text) .. " " .. tostring(r.what._text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
        end
        return #out > 0 and table.concat(out, ", ") or "(none)"
    end
    local function banner() return ns.banner._shown and (tostring(ns.banner.text._text) .. " " .. tostring(ns.banner.name._text) .. " " .. tostring(ns.banner.spell._text)) or "(no warning)" end
    local function said() return SENT_CHAT[#SENT_CHAT] or "(nothing)" end

    db.enabled, db.healerAlert, db.healerSound, db.partySound, db.roots, db.showSelf = true, true, true, false, false, false
    db.healer, db.announce, db.channel, db.announceMsg = nil, "healer", "auto", "{who} {cc}{spell}!"
    ns.Rebuild()
    local hu, why = ns.Healer()
    print("  healer:", hu, why)
    assert(hu == "party2", "the healer role should make party2 the healer")

    AURAS.party1 = { { name = "Hamstring", cc = true } }
    ns.Update()
    print("  a slow (the game's CC filter includes slows):", rows())
    assert(rows() == "(none)", "slows aren't CC")

    AURAS.party1 = { { name = "Frost Nova", cc = true } }
    ns.Update()
    print("  a root:", rows())
    assert(rows() == "(none)", "roots aren't loss of control")
    AURAS.party1 = { { name = "Wing Buffet", cc = true } }
    ns.Update()
    print("  a debuff the game calls CC but isn't a known loss of control:", rows())
    assert(rows() == "(none)")

    AURAS.party1 = { { name = "Polymorph", cc = true } }
    ns.Update()
    print("  party member polymorphed:", rows(), " warning:", banner())
    assert(rows():find("Frosty polymorphed"), "the polymorphed mage should be listed")
    assert(not ns.banner._shown, "no healer warning for a DPS")

    -- 1.3: the icon on their party frame too
    local pf = {}
    for i = 1, 2 do
        pf[i] = CreateFrame("Button"); rawset(pf[i], "unit", "party" .. i)
        pf[i].IsVisible = function() return true end
        _G["PartyMemberFrame" .. i] = pf[i]
    end
    ns.Update()
    local m1 = ns.frameMarks.party1
    print("  on the mage's party frame:", m1 and m1._shown, " on the healer's:", ns.frameMarks.party2 and ns.frameMarks.party2._shown)
    assert(m1 and m1._shown and not (ns.frameMarks.party2 and ns.frameMarks.party2._shown))
    -- classic party frames: the icon goes over the portrait
    local portrait = CreateFrame("Frame"); portrait:Show(); portrait.GetHeight = function() return 40 end
    pf[1].portrait = portrait
    local anchoredTo, size
    rawset(m1, "SetPoint", function(_, _, rel) anchoredTo = rel end)
    rawset(m1, "SetSize", function(_, w) size = w end)
    ns.Update()
    print("  over the portrait:", anchoredTo == portrait, " size:", size)
    assert(anchoredTo == portrait and size == 32)
    pf[1].portrait = nil
    ns.Update()
    assert(anchoredTo == pf[1], "no portrait: middle of the frame")
    AURAS.party2 = { { name = "Silence", cc = true } }
    ns.Update()
    print("  healer silenced:", banner(), " sound played:", #PLAYED > sound)
    print("  healer's frame icon:", ns.frameMarks.party2 and ns.frameMarks.party2._shown)
    assert(ns.frameMarks.party2._shown)
    db.onFrames = false; ns.Update()
    print("  frame icons off:", ns.frameMarks.party1._shown, ns.frameMarks.party2._shown)
    assert(not ns.frameMarks.party1._shown and not ns.frameMarks.party2._shown)
    db.onFrames = true
    assert(banner():find("Healer silenced!") and banner():find("Healbot"), "the healer warning should show")
    assert(#PLAYED > sound, "the healer warning should play a sound")
    print("  list:", rows())

    AURAS.party2 = {}
    AURAS.party1 = {}
    ns.Update()
    print("  CC over:", rows(), banner())
    assert(not ns.frameMarks.party1._shown, "the frame icon goes when the CC ends")
    assert(rows() == "(none)" and not ns.banner._shown, "everything clears when the CC ends")

    -- 1.3.2: testing on your own, the healer's sample icon goes on your player frame
    do
        local saved = { _G.PartyMemberFrame1, _G.PartyMemberFrame2 }
        _G.PartyMemberFrame1, _G.PartyMemberFrame2 = nil, nil
        PlayerFrame = CreateFrame("Button"); PlayerFrame.IsVisible = function() return true end
        local on
        local m2 = ns.frameMarks.party2
        rawset(m2, "SetPoint", function(_, _, rel) on = rel end)
        ns.DrawFrameIcons({ party1 = { kind = "poly", icon = "x" }, party2 = { kind = "silence", icon = "y", healer = true } }, true, nil)
        print("  solo test: healer icon on your frame:", on == PlayerFrame and m2._shown, " mage icon (no frame):", ns.frameMarks.party1._shown)
        assert(on == PlayerFrame and m2._shown and not ns.frameMarks.party1._shown)
        ns.DrawFrameIcons({ party2 = { kind = "silence", icon = "y", healer = true } }, false, nil)
        print("  outside a test it stays off your frame:", m2._shown)
        assert(not m2._shown)
        rawset(m2, "SetPoint", nil)
        PlayerFrame = nil
        _G.PartyMemberFrame1, _G.PartyMemberFrame2 = saved[1], saved[2]
        ns.Update()
    end

    -- battlegrounds: off by default
    local zone = "none"
    IsInInstance = function() return zone ~= "none", zone end
    zone = "pvp"
    db.offInBattlegrounds = true
    AURAS.party1 = { { name = "Polymorph", cc = true } }
    AURAS.party2 = { { name = "Silence", cc = true } }
    ns.Update()
    print("  in a battleground, turned off:", rows(), banner())
    assert(rows() == "(none)" and not ns.banner._shown, "nothing in battlegrounds with the setting on")
    db.offInBattlegrounds = false
    ns.Update()
    print("  in a battleground, turned on:", rows(), banner())
    assert(rows():find("Frosty") and ns.banner._shown)
    db.offInBattlegrounds = true
    ns.Update()
    print("  setting back on mid-CC:", rows(), banner())
    assert(rows() == "(none)" and not ns.banner._shown)
    zone = "party"
    ns.Update()
    print("  in a dungeon, setting on:", rows(), banner())
    assert(rows():find("Frosty") and ns.banner._shown, "dungeons aren't battlegrounds")
    AURAS.party1, AURAS.party2 = {}, {}
    ns.Update()

    -- in combat the game can hide the names: without the type, nothing is guessed
    hide = true
    AURAS.party2 = { { name = "Psychic Scream", cc = true } }
    ns.Update()
    print("  healer CC'd, names hidden, no loss of control data:", banner())
    assert(not ns.banner._shown, "nothing it can't confirm is loss of control")
    hide = false
    AURAS.party2 = {}
    ns.Update()

    -- interrupts (the clock only moves when the test moves it)
    local ticking = GetTime
    GetTime = function() return clock end
    UnitGUID = function(u) return "GUID-" .. u end
    ns.OnInterrupted("party2", 2060, nil); ns.Update()
    print("  healer's cast stopped by moving:", banner())
    assert(not ns.banner._shown)
    ns.OnInterrupted("party2", 2060, "GUID-party2"); ns.Update()
    print("  healer cancelled their own cast:", banner())
    assert(not ns.banner._shown)
    SPELLS[2060] = "Greater Heal"
    ns.OnInterrupted("party2", 2060, "Creature-0-1-2-3-4"); ns.Update()
    print("  healer kicked by a mob:", banner(), " list:", rows())
    assert(banner():find("Healer interrupted!") and banner():find("Greater Heal"))
    assert(rows():find("Healbot interrupted"))
    fire("UNIT_SPELLCAST_START", "party2", "cast-2", 2061)
    print("  healer casting again:", banner())
    assert(not ns.banner._shown, "a new cast means they're not locked out")
    ns.OnInterrupted("party2", 2060, "SECRET"); ns.Update()
    print("  kicked, the game hiding who did it:", banner())
    assert(banner():find("Healer interrupted!"))
    clock = clock + 10; ns.Update()
    print("  a few seconds later:", banner())
    assert(not ns.banner._shown, "the lockout runs out")
    fire("UNIT_SPELLCAST_INTERRUPTED", "party1", "cast-3", 116, "Creature-0-1-2-3-5")
    print("  the mage kicked (event):", rows())
    assert(rows():find("Frosty interrupted"))
    clock = clock + 10; ns.Update()
    -- the game's own loss of control types: roots and disarms don't count, hidden types aren't guessed
    LOC[1] = { locType = "ROOT" }; ns.Update()
    LOC[2] = nil
    print("  me rooted (loss of control data):", ns.active.player and ns.active.player.kind or "nothing")
    assert(not ns.active.player)
    LOC[1] = { locType = "DISARM" }; ns.Update()
    assert(not ns.active.player)
    LOC[1] = { locType = "SECRET" }; ns.Update()
    print("  me, type hidden:", ns.active.player and ns.active.player.kind or "nothing")
    assert(not ns.active.player)
    LOC[1] = nil; ns.Update()
    GetTime = ticking

    -- mind control
    UnitIsCharmed = function(u) return u == "party2" end
    ns.Update()
    print("  healer mind controlled:", banner())
    assert(banner():find("mind controlled"))
    UnitIsCharmed = function() return false end
    ns.Update()

    -- telling the group: you're not the healer, so off by default
    local before = #SENT_CHAT
    LOC[1] = { locType = "STUN_MECHANIC", spellID = 853, startTime = clock, duration = 5 }
    ns.Update()
    print("  I'm stunned, not the healer, default setting:", #SENT_CHAT == before and "not announced" or said())
    assert(#SENT_CHAT == before, "no announcement unless you're the healer (by default)")
    LOC[1] = nil; ns.Update()

    -- you're the healer: on by default
    MEMBERS.player[3], MEMBERS.party2[3] = "HEALER", "DAMAGER"
    ns.Rebuild()
    print("  healer now:", ns.Healer())
    LOC[1] = { locType = "STUN_MECHANIC", spellID = 853, startTime = clock, duration = 5 }
    ns.Update()
    print("  I'm stunned, I'm the healer:", said())
    assert(said() == "PARTY Healer stunned (Hammer of Justice)!", "the healer's stun should be announced in party")
    assert(not ns.banner._shown, "no big warning about yourself")
    LOC[1] = nil; ns.Update()
    -- silenced, with the spell hidden
    clock = clock + 10
    LOC[1] = { locType = "SILENCE", spellID = "SECRET" }
    ns.Update()
    print("  I'm silenced, spell hidden:", said())
    assert(said() == "PARTY Healer silenced!")
    LOC[1] = nil; ns.Update()
    -- a battleground: nothing posted
    zone = "pvp"
    before = #SENT_CHAT
    clock = clock + 10
    LOC[1] = { locType = "STUN" }
    ns.Update()
    print("  stunned in a battleground:", #SENT_CHAT == before and "not posted" or said())
    assert(#SENT_CHAT == before)
    LOC[1] = nil; ns.Update()
    zone = "party"
    -- a boss fight: the game locks chat, so nothing is posted
    C_ChatInfo.InChatMessagingLockdown = function() return true end
    before = #SENT_CHAT
    clock = clock + 10
    LOC[1] = { locType = "FEAR" }
    ns.Update()
    print("  feared during a boss fight:", #SENT_CHAT == before and "not posted (chat locked)" or said())
    assert(#SENT_CHAT == before)
    LOC[1] = nil; ns.Update()
    C_ChatInfo.InChatMessagingLockdown = nil
    -- not the healer, but set to always
    MEMBERS.player[3], MEMBERS.party2[3] = "DAMAGER", "HEALER"
    ns.Rebuild()
    db.announce = "always"
    clock = clock + 10
    LOC[1] = { locType = "CONFUSE", spellID = 853 }
    ns.Update()
    print("  announce always, not the healer:", said())
    assert(said() == "PARTY I'm incapacitated (Hammer of Justice)!")
    LOC[1] = nil; ns.Update()
    db.announce = "healer"
    -- a raid
    IsInRaid = function() return true end
    MEMBERS.player[3], MEMBERS.party2[3] = "HEALER", "DAMAGER"
    ns.Rebuild()
    clock = clock + 10
    LOC[1] = { locType = "STUN" }
    ns.Update()
    print("  in a raid:", said())
    assert(said():find("^RAID Healer stunned!"))
    LOC[1] = nil; ns.Update()
    IsInRaid = function() return false end
    -- a group from the dungeon finder: instance chat
    instanceGroup = true
    clock = clock + 10
    LOC[1] = { locType = "STUN" }
    ns.Update()
    print("  dungeon finder group:", said())
    assert(said():find("^INSTANCE_CHAT Healer stunned!"))
    LOC[1] = nil; ns.Update()
    instanceGroup = false

    -- no roles: the only healing class is the healer
    MEMBERS.player[3], MEMBERS.party1[3], MEMBERS.party2[3] = "NONE", "NONE", "NONE"
    ns.Rebuild()
    print("  no roles:", ns.Healer())
    assert(ns.Healer() == "party2")
    -- picked by hand wins
    db.healer = "Frosty"; ns.Rebuild()
    print("  picked by hand:", ns.Healer())
    assert(ns.Healer() == "party1")
    db.healer = nil; ns.Rebuild()
    -- two healing classes and no roles: no guessing
    MEMBERS.party1[2] = "DRUID"; ns.Rebuild()
    print("  two healing classes, no roles:", ns.Healer() or "no healer", " ", (ns.HealerLine():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    assert(ns.Healer() == nil)

    -- the message template
    db.announceMsg = "{cc}{spell}, need a hand!"
    print("  own message:", ns.AnnounceText({ kind = "silence", name = "Silence" }))
    db.announceMsg = "{who} {cc}{spell}!"

    -- probe and status, with and without a group
    local key
    for k in pairs(SlashCmdList) do key = k end
    AURAS.party1 = { { name = "Polymorph", cc = true } }
    SlashCmdList[key]("test")
    print("  /pcc test, not the healer:", (tostring(log[#log]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    assert(tostring(log[#log]):find("would say") and not tostring(log[#log]):find("says"))
    MEMBERS.party1[2] = "MAGE"; MEMBERS.player[3], MEMBERS.party2[3] = "HEALER", "DAMAGER"; ns.Rebuild()
    SlashCmdList[key]("test")
    print("  /pcc test, the healer:", (tostring(log[#log]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    assert(tostring(log[#log]):find("in party chat"))
    SlashCmdList[key]("probe")
    SlashCmdList[key]("status")
    for i = #log - 6, #log do if log[i] then print("   ", (tostring(log[i]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))) end end
    inGroup = false
    ns.Rebuild(); ns.Update()
    print("  out of the group:", rows())
    assert(rows() == "(none)")
end

-- Mage Services 2.3: trade water
if addonName == "MageServices" then
    print("Mage Services 2.3: trade water to a water customer")
    local db = MageServicesDB
    db.tradeButton, db.tradeWater, db.tradeFood, db.tradeTheirs = true, 2, 1, true
    local old = { C_Container, ClickTradeButton, InitiateTrade, GetUnitName, UnitFullName, UnitExists, GetTradePlayerItemInfo, TradeFrame, C_Item, InCombatLockdown, ClearCursor }
    local BAG = { [0] = { 8079, 8079, 1205, 8076 }, [1] = { 8078, 8079 } }
    local NAMES = { [8079] = "Conjured Crystal Water", [8078] = "Conjured Sparkling Water", [8076] = "Conjured Sweet Roll", [1205] = "Melon Juice", [9999] = "Conjured Mana Biscuit" }
    C_Item = { GetItemNameByID = function(id) return NAMES[id] end }
    local cursor, trade, opened = nil, {}, nil
    C_Container = {
        GetContainerNumSlots = function(b) return BAG[b] and #BAG[b] or 0 end,
        GetContainerItemID = function(b, sl) return BAG[b] and BAG[b][sl] end,
        PickupContainerItem = function(b, sl) cursor = BAG[b][sl] end,
    }
    ClickTradeButton = function(i) trade[i] = cursor; cursor = nil end
    ClearCursor = function() cursor = nil end
    GetTradePlayerItemInfo = function(i) return trade[i] and NAMES[trade[i]] end
    InitiateTrade = function(u) opened = u end
    local NAMEOF = { party1 = "Lil Waters", NPC = "Lil Waters" }
    GetUnitName = function(u) return NAMEOF[u] end
    UnitFullName = function(u) return NAMEOF[u] end
    UnitExists = function(u) return NAMEOF[u] ~= nil end
    InCombatLockdown = function() return false end
    local stacks = ns.ConjuredStacks("water")
    local names = {}
    for _, st in ipairs(stacks) do names[#names + 1] = NAMES[st.id] end
    print("  water in the bags, best first:", table.concat(names, ", "))
    assert(#stacks == 4 and NAMES[stacks[1].id] == "Conjured Crystal Water", "Melon Juice isn't conjured")
    ns.TradeWater({ sender = "Lil Waters", display = "Lil Waters", info = { kind = "water" } })
    print("  Trade clicked: opened trade with", opened)
    assert(opened == "party1")
    fire("TRADE_SHOW"); ns.FillTrade()
    local got = {}
    for i = 1, 6 do if trade[i] then got[#got + 1] = NAMES[trade[i]] end end
    print("  in the trade window:", table.concat(got, ", "))
    assert(#got == 3 and got[3] == "Conjured Sweet Roll", "2 water and 1 food")
    -- clicking Trade again with the window open: the stacks already in it are locked, so
    -- only new ones go in, and a stack that won't pick up isn't counted
    local inTrade = {}
    local oldCursorHas = CursorHasItem
    CursorHasItem = function() return cursor ~= nil end
    local pick = C_Container.PickupContainerItem
    C_Container.PickupContainerItem = function(b, sl) if not inTrade[b .. ":" .. sl] then cursor = BAG[b][sl]; inTrade[b .. ":" .. sl] = true end end
    C_Container.GetContainerItemInfo = function(b, sl) return { isLocked = inTrade[b .. ":" .. sl] or false } end
    trade = {}
    local first = ns.FillTrade()
    local second = ns.FillTrade()
    got = {}
    for i = 1, 6 do if trade[i] then got[#got + 1] = NAMES[trade[i]] end end
    print("  filled twice:", first, "then", second, "->", table.concat(got, ", "))
    assert(first == 3 and second == 2 and #got == 5, "second fill uses the 2 water stacks left (the only food is in already)")
    local seen = {}
    for b = 0, 1 do for sl = 1, #BAG[b] do if inTrade[b .. ":" .. sl] then seen[#seen + 1] = b .. ":" .. sl end end end
    assert(#seen == 5, "five different stacks")
    -- every stack locked: nothing is counted
    trade = {}
    local third = ns.FillTrade()
    print("  everything already in a trade:", third)
    assert(third == 0)
    C_Container.PickupContainerItem, C_Container.GetContainerItemInfo, CursorHasItem = pick, nil, oldCursorHas
    -- not in the group or targeted: says so
    trade = {}; opened = nil
    ns.TradeWater({ sender = "Far Away", display = "Far Away", info = { kind = "water" } })
    print("  someone not nearby:", opened == nil and "no trade opened" or opened, " ", tostring(log[#log]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    assert(opened == nil)
    -- no water left
    local bagWas = BAG; BAG = { [0] = { 1205 } }
    ns.TradeWater({ sender = "Lil Waters", display = "Lil Waters", info = { kind = "water" } })
    print("  no conjured water:", tostring(log[#log]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    BAG = bagWas
    -- a new Forever conjured water, found by name
    BAG[2] = { 9999 }
    NAMES[9999] = "Conjured Mana Refreshment"
    print("  new conjured refreshment counts as water:", #ns.ConjuredStacks("water"))
    assert(#ns.ConjuredStacks("water") == 5)
    BAG[2] = nil
    C_Container, ClickTradeButton, InitiateTrade, GetUnitName, UnitFullName, UnitExists, GetTradePlayerItemInfo, TradeFrame, C_Item, InCombatLockdown, ClearCursor =
        old[1], old[2], old[3], old[4], old[5], old[6], old[7], old[8], old[9], old[10], old[11]
end

if addonName == "MageServices" or addonName == "CraftServices" then
    print(addonName .. ": your own alert sound")
    local played = {}
    PlaySound = function(id) played[#played + 1] = "kit " .. tostring(id) end
    local have = { ["Interface\\AddOns\\" .. addonName .. "\\Sounds\\alert.ogg"] = true }
    PlaySoundFile = function(path) played[#played + 1] = "file " .. path; return have[path] or false end
    local db = _G[addonName .. "DB"]
    local opts = ns.SoundOptions()
    print("  last choice in the list:", opts[#opts].label, opts[#opts].value)
    db.soundKey, db.soundFile = "CUSTOM", "alert.ogg"; ns.PlayAlertSound()
    print("  my own file:", played[#played])
    db.soundFile = "nope"; ns.PlayAlertSound()
    print("  not there:", played[#played - 1], "-> fell back to", played[#played])
    local key
    for k in pairs(SlashCmdList) do key = k end
    SlashCmdList[key]("soundfile ding.mp3")
    print("  slash command:", db.soundKey, db.soundFile, played[#played])
    db.soundKey = "TELL_MESSAGE"; ns.PlayAlertSound(); print("  back to a game sound:", played[#played])
end

-- Buff Notice 2.6.0 / What Biome 1.1.0: a glow on items boosted where you are, and a line on
-- their tooltips (shared code in BiomeText.lua, so both addons run the same checks)
if addonName == "BattleShoutReminder" or addonName == "WhatBiome" then
    local label = addonName == "WhatBiome" and "What Biome 1.1.0" or "Buff Notice 2.6.0"
    print(label .. ": glow on boosted items, and the tooltip line")
    local glow = addonName == "WhatBiome" and ns.glow or ns.biomeGlow
    local db = _G[addonName .. "DB"]
    assert(glow, "the glow was set up")
    assert(db.biomeGlow == true and db.biomeTip == true, "on by default, for new and updated users")
    local key = glow.key
    local old = { GetSubZoneText, ZONE_NOW, SUB_NOW, GetInventoryItemID, C_Container, C_Item, hooksecurefunc,
                  ContainerFrameContainer, ContainerFrameCombinedBags, ContainerFrameUtil_EnumerateContainerFrames,
                  BankPanelItemButtonMixin, BankPanel, PaperDollItemSlotButton_Update, CharacterTrinket0Slot,
                  TooltipDataProcessor, Enum, issecretvalue, C_AddOns.IsAddOnLoaded }
    local NAMES = { [19120] = "Rune of the Guard Captain", [11819] = "Second Wind", [5000] = "Staff of Westfall",
                    [6000] = "Hearthstone" }
    local WORN, BAG = { [13] = 19120 }, { 11819, 6000, 5000, 19120 }
    GetSubZoneText = function() return SUB_NOW or "" end
    GetInventoryItemID = function(_, slot) return WORN[slot] end
    C_Container = { GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end,
                    GetContainerItemID = function(b, sl) return b == 0 and BAG[sl] or nil end }
    C_Item = { GetItemNameByID = function(id) return NAMES[id] end }
    -- hooksecurefunc as the game has it: on a table's method, or on a global function
    local hookCount = 0
    hooksecurefunc = function(a, b, c)
        hookCount = hookCount + 1
        if type(a) == "table" then
            local orig = a[b]
            rawset(a, b, function(...) local r = { orig(...) }; c(...); return unpack(r) end)
        else
            local orig = _G[a]
            _G[a] = function(...) local r = { orig(...) }; b(...); return unpack(r) end
        end
    end
    -- the game's bags: one bag frame with four item buttons, and the combined bag
    local function ItemButton(bag, slot)
        local b = CreateFrame("ItemButton")
        b.GetBagID = function() return bag end
        b.GetID = function() return slot end
        return b
    end
    local buttons = {}
    for i = 1, #BAG do buttons[i] = ItemButton(0, i) end
    local function BagFrame()
        local f = CreateFrame("Frame")
        f._shown = true
        f.UpdateItems = function() end
        f.EnumerateValidItems = function() return ipairs(buttons) end
        return f
    end
    local bag, combined = BagFrame(), BagFrame()
    ContainerFrameContainer = { ContainerFrames = { bag } }
    ContainerFrameCombinedBags = combined
    ContainerFrameUtil_EnumerateContainerFrames = function() return ipairs({ bag }) end
    -- the bank: pooled buttons with their item info, and the Refresh each one runs
    BankPanelItemButtonMixin = { Refresh = function() end }
    local bankButton = CreateFrame("ItemButton")
    bankButton.itemInfo = { itemID = 11819 }
    BankPanel = CreateFrame("Frame")
    BankPanel._shown = true
    BankPanel.itemButtonPool = { EnumerateActive = function() return pairs({ [bankButton] = true }) end }
    -- the character window's trinket slot
    PaperDollItemSlotButton_Update = function() end
    CharacterTrinket0Slot = CreateFrame("ItemButton")
    CharacterTrinket0Slot.GetID = function() return 13 end
    -- item tooltips
    local tipHook
    TooltipDataProcessor = { AddTooltipPostCall = function(_, f) tipHook = f end }
    Enum = Enum or {}
    Enum.TooltipDataType = { Item = 0 }

    glow:Hook()
    local hooks = hookCount
    glow:Hook()
    assert(hookCount == hooks and hooks == 4, "hooked bag, combined bag, bank and character once each: " .. hooks)
    assert(tipHook, "tooltip hook added")

    local function lit(b) local parts = rawget(b, key); return parts and parts[1]._shown or false end
    local function bagState() local t = {} for i, b in ipairs(buttons) do t[i] = lit(b) and NAMES[BAG[i]] or "-" end return table.concat(t, ", ") end

    -- Elwynn Forest: the Rune (forest) and the Staff of Westfall (names Elwynn Forest) glow
    ZONE_NOW, SUB_NOW = "Elwynn Forest", ""
    bag:UpdateItems()
    print("  Elwynn Forest, bags:", bagState())
    assert(not lit(buttons[1]) and not lit(buttons[2]) and lit(buttons[3]) and lit(buttons[4]))
    PaperDollItemSlotButton_Update(CharacterTrinket0Slot)
    assert(lit(CharacterTrinket0Slot), "the equipped Rune glows on the character window")
    BankPanelItemButtonMixin.Refresh(bankButton)
    assert(not lit(bankButton), "Second Wind in the bank: not in a forest")
    -- the combined bag is hooked too
    for _, b in ipairs(buttons) do glow.Mark(b, nil) end
    combined:UpdateItems()
    assert(lit(buttons[4]), "combined bags glow too")
    -- Loch Modan (forest and mountains): moving there redoes what's on screen
    ZONE_NOW = "Loch Modan"
    glow:Refresh()
    print("  Loch Modan, bags:", bagState(), " bank Second Wind:", lit(bankButton))
    assert(lit(buttons[1]) and not lit(buttons[3]) and lit(buttons[4]) and lit(bankButton))

    -- the tooltip line
    local function tip(id)
        local lines = {}
        local tt = { AddLine = function(_, l, r, g) lines[#lines + 1] = l end }
        tipHook(tt, { id = id })
        return lines[1]
    end
    print("  tooltips in Loch Modan:", tip(19120), "|", tip(5000), "|", tostring(tip(6000)))
    assert(tip(19120) == "Biome bonus active here")
    assert(tip(5000) == "Zone bonus in Elwynn Forest, Redridge Mountains, The Deadmines, Westfall")
    assert(tip(6000) == nil, "not a biome item: no line")
    ZONE_NOW = "Elwynn Forest"
    assert(tip(11819) == "Biome bonus in Mountainous", tip(11819))
    ZONE_NOW, SUB_NOW = "Hyjal Summit", "The Rootspire"
    print("  tooltip in The Rootspire:", tip(19120))
    assert(tip(19120) == "Biome bonus active here (reported)")
    -- a hidden value in combat: no line, no error
    issecretvalue = function(v) return v == "secret" end
    assert(tip("secret") == nil)
    issecretvalue = old[17]

    -- settings: glow off clears it; tooltip line off
    ZONE_NOW, SUB_NOW = "Elwynn Forest", ""
    db.biomeGlow = false
    glow:Refresh()
    assert(not lit(buttons[3]) and not lit(buttons[4]) and not lit(CharacterTrinket0Slot), "glow off")
    db.biomeGlow = true
    glow:Refresh()
    assert(lit(buttons[4]))
    db.biomeTip = false
    assert(tip(19120) == nil, "tooltip line off")
    db.biomeTip = true
    -- a button the game set up oddly doesn't break anything
    local odd = CreateFrame("ItemButton")
    odd.GetBagID = function() error("broken") end
    odd.GetID = function() return 1 end
    buttons[#buttons + 1] = odd
    bag:UpdateItems()
    buttons[#buttons] = nil
    -- 2.7.0 / 1.2.0: with both installed, Buff Notice keeps the glow and What Biome switches off
    if addonName == "BattleShoutReminder" then
        C_AddOns.IsAddOnLoaded = function(n) return n == "WhatBiome" end
        glow:Refresh()
        print("  with What Biome installed: glow", lit(buttons[4]), " tooltip", tostring(tip(19120)))
        assert(lit(buttons[4]) and tip(19120), "Buff Notice keeps the glow and tooltip line")
    else
        local oldMeta = C_AddOns.GetAddOnMetadata
        C_AddOns.IsAddOnLoaded = function(n) return n == "BattleShoutReminder" end
        glow:Refresh()
        print("  with Buff Notice installed: glow", lit(buttons[4]), " tooltip", tostring(tip(19120)))
        assert(not lit(buttons[4]) and tip(19120) == nil, "Buff Notice does it instead")
        -- an older Buff Notice steps aside for What Biome itself, so What Biome stays on
        C_AddOns.GetAddOnMetadata = function(n, f) if n == "BattleShoutReminder" and f == "Version" then return "2.6.1" end return oldMeta(n, f) end
        glow:Refresh()
        print("  with Buff Notice 2.6.1 installed: glow", lit(buttons[4]), " tooltip", tostring(tip(19120)))
        assert(lit(buttons[4]) and tip(19120), "What Biome stays on for an old Buff Notice")
        C_AddOns.GetAddOnMetadata = oldMeta
    end

    GetSubZoneText, ZONE_NOW, SUB_NOW, GetInventoryItemID, C_Container, C_Item, hooksecurefunc,
    ContainerFrameContainer, ContainerFrameCombinedBags, ContainerFrameUtil_EnumerateContainerFrames,
    BankPanelItemButtonMixin, BankPanel, PaperDollItemSlotButton_Update, CharacterTrinket0Slot,
    TooltipDataProcessor, Enum, issecretvalue, C_AddOns.IsAddOnLoaded = unpack(old, 1, 18)
end

if addonName == "MageServices" then
    -- 2.5.0: auto-invite at most this many customers at a time
    local oldTime, oldUnits, oldExpire, oldScope = GetTime, PARTY_UNITS, ns.db.expire, ns.db.scope
    local T = 50000
    GetTime = function() return T end
    PARTY_UNITS = {}; fire("GROUP_ROSTER_UPDATE")
    wipe(ns.requests); wipe(ns.invited)
    if ns.SetPaused then ns.SetPaused(false) end
    ns.db.scope = "all"; ns.db.expire = 600; ns.db.autoInvite = true; ns.db.autoInviteMax = 1
    local before = #INVITES
    local function since() local g = {} for i = before + 1, #INVITES do g[#g + 1] = INVITES[i] end return table.concat(g, ", ") end
    ns.HandleChat("LF port to UC pls", "Eve Onefold", "local"); T = T + 1
    ns.HandleChat("anyone port undercity", "Fay Twofold", "local"); T = T + 1
    ns.HandleChat("LF portal to UC", "Gil Threefold", "local")
    print("  limit 1, three asked:", since())
    assert(since() == "Eve Onefold", "limit 1 should invite only the first customer")
    T = T + 10; ns.AutoInviteNext()
    print("  invite unanswered after 10s:", since())
    assert(since() == "Eve Onefold", "a pending invite should hold the place")
    PARTY_UNITS.party1 = "Eve Onefold"; fire("GROUP_ROSTER_UPDATE"); T = T + 70; ns.AutoInviteNext()
    print("  Eve in the group a minute later:", since())
    assert(since() == "Eve Onefold", "a customer in the group should hold the place")
    PARTY_UNITS.party1 = nil; fire("GROUP_ROSTER_UPDATE"); T = T + 1; ns.AutoInviteNext()
    print("  Eve left:", since())
    assert(since() == "Eve Onefold, Fay Twofold", "the longest-waiting customer should be invited next")
    -- Fay never answers: after a minute her place goes to Gil
    T = T + 61; ns.AutoInviteNext()
    print("  Fay didn't answer:", since())
    assert(since() == "Eve Onefold, Fay Twofold, Gil Threefold", "an unanswered invite should free its place after a minute")
    T = T + 61; ns.AutoInviteNext()
    assert(since() == "Eve Onefold, Fay Twofold, Gil Threefold", "nobody is invited twice")
    -- a friend in the group doesn't count
    wipe(ns.requests); wipe(ns.invited); before = #INVITES
    PARTY_UNITS.party1 = "Pal Friendly"; fire("GROUP_ROSTER_UPDATE")
    ns.HandleChat("LF port to UC pls", "Hal Fourfold", "local")
    print("  friend grouped, limit 1:", since())
    assert(since() == "Hal Fourfold", "friends you grouped yourself don't count")
    -- no limit, as before
    PARTY_UNITS = {}; fire("GROUP_ROSTER_UPDATE")
    wipe(ns.requests); wipe(ns.invited); before = #INVITES; ns.db.autoInviteMax = 0
    ns.HandleChat("LF port to UC pls", "Ida Fivefold", "local"); T = T + 1
    ns.HandleChat("LF port to UC pls", "Jon Sixfold", "local")
    print("  no limit:", since())
    assert(since() == "Ida Fivefold, Jon Sixfold", "no limit should invite everyone")
    -- test requests are never invited later
    wipe(ns.requests); wipe(ns.invited); before = #INVITES; ns.db.autoInviteMax = 1
    SlashCmdList.MAGESERVICES("test"); T = T + 5; ns.AutoInviteNext()
    assert(since() == "", "sample requests must never be invited")
    SlashCmdList.MAGESERVICES("invitemax 3"); assert(ns.db.autoInviteMax == 3)
    SlashCmdList.MAGESERVICES("invitemax 0"); assert(ns.db.autoInviteMax == 0)
    print("  /ms invitemax:", (log[#log] or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
    wipe(ns.requests); wipe(ns.invited)
    ns.db.autoInvite = false; ns.db.expire, ns.db.scope = oldExpire, oldScope
    GetTime, PARTY_UNITS = oldTime, oldUnits; fire("GROUP_ROSTER_UPDATE")
end

if addonName == "MageServices" then
    -- 2.6.0: whisper when auto-invite brings someone in
    local oldTime, oldUnits, oldExpire, oldScope = GetTime, PARTY_UNITS, ns.db.expire, ns.db.scope
    local T = 60000
    GetTime = function() return T end
    PARTY_UNITS = {}; fire("GROUP_ROSTER_UPDATE")
    wipe(ns.requests); wipe(ns.invited)
    if ns.SetPaused then ns.SetPaused(false) end
    ns.db.scope = "all"; ns.db.expire = 600; ns.db.autoInvite = true; ns.db.autoInviteMax = 0
    local sent0 = #SENT_CHAT
    local function sentSince() local g = {} for i = sent0 + 1, #SENT_CHAT do g[#g + 1] = SENT_CHAT[i] end return g end
    -- off (the default): no whisper
    ns.db.inviteWhisper = false
    ns.HandleChat("LF port to UC pls", "Kim Quiet", "local")
    assert(#sentSince() == 0, "no whisper on auto-invite unless it's turned on")
    -- on: one whisper with the portal reply
    ns.db.inviteWhisper = true; T = T + 1
    ns.HandleChat("LF port to UC pls", "Lou Loud", "local")
    local got = sentSince()
    print("  whisper on auto-invite:", got[1])
    assert(#got == 1 and got[1]:find("^WHISPER:Lou Loud ") and got[1]:find("Undercity"), "auto-invite should whisper the portal reply")
    -- asks again a minute later: invited again, but not whispered again within the gap
    T = T + 60; ns.HandleChat("LF port to UC pls", "Lou Loud", "local")
    assert(#sentSince() == 1, "no second whisper within the gap")
    -- whispered you with automatic replies on: one message, not two
    sent0 = #SENT_CHAT; ns.db.autoReply = true; T = T + 1
    ns.HandleChat("can i get a port to undercity", "Max Whisper", "whisper", true)
    got = sentSince()
    print("  whispered, auto-reply on too:", #got, "message(s)")
    assert(#got == 1, "someone who whispered should get one message, not two")
    ns.db.autoReply = false
    -- a place opening up under the limit whispers too
    wipe(ns.requests); wipe(ns.invited); sent0 = #SENT_CHAT; ns.db.autoInviteMax = 1; T = T + 400
    ns.HandleChat("LF port to UC pls", "Ned First", "local"); T = T + 1
    ns.HandleChat("LF port to UC pls", "Oz Second", "local")
    assert(#sentSince() == 1, "only the invited customer is whispered")
    T = T + 61; ns.AutoInviteNext()
    got = sentSince()
    assert(#got == 2 and got[2]:find("^WHISPER:Oz Second "), "the next customer is whispered when invited")
    -- sample requests are never whispered
    wipe(ns.requests); sent0 = #SENT_CHAT
    SlashCmdList.MAGESERVICES("test")
    assert(#sentSince() == 0, "sample requests must never be whispered")
    ns.db.inviteWhisper = false; ns.db.autoInviteMax = 0

    -- 2.6.1: customers who've had their port and left aren't auto-invited again
    do
        wipe(ns.requests); wipe(ns.invited); wipe(ns.served); PARTY_UNITS = {}; fire("GROUP_ROSTER_UPDATE")
        ns.db.autoInvite = true; ns.db.autoInviteMax = 0; T = T + 1000
        local before = #INVITES
        local function since() local g = {} for i = before + 1, #INVITES do g[#g + 1] = INVITES[i] end return table.concat(g, ", ") end
        ns.HandleChat("LF port to UC pls", "Rex Served", "local")
        assert(since() == "Rex Served")
        T = T + 5; PARTY_UNITS.party1 = "Rex Served"; fire("GROUP_ROSTER_UPDATE")
        T = T + 30; PARTY_UNITS.party1 = nil; fire("GROUP_ROSTER_UPDATE")
        T = T + 10; ns.HandleChat("thanks for the port to UC", "Rex Served", "local")
        print("  left the group, posted again:", since())
        assert(since() == "Rex Served", "a customer who's had their port isn't invited again")
        -- asked twice within a few seconds, never joined yet: one invite
        ns.HandleChat("LF port to UC pls", "Sam Twice", "local"); T = T + 5
        ns.HandleChat("LF port to UC pls!!", "Sam Twice", "local")
        assert(since() == "Rex Served, Sam Twice", "no second invite while the first is waiting")
        -- missed the invite and asks again two minutes later: invited again
        T = T + 120; ns.HandleChat("LF port to UC pls", "Sam Twice", "local")
        print("  missed the invite, asked again:", since())
        assert(since() == "Rex Served, Sam Twice, Sam Twice", "someone who never joined can be invited again")
        -- with a limit: removed after the portal while the request is still listed
        wipe(ns.requests); wipe(ns.invited); wipe(ns.served); before = #INVITES; ns.db.autoInviteMax = 1; T = T + 2000
        ns.HandleChat("LF port to UC pls", "Tia Kicked", "local")
        T = T + 5; PARTY_UNITS.party1 = "Tia Kicked"; fire("GROUP_ROSTER_UPDATE")
        T = T + 20; PARTY_UNITS.party1 = nil; ns.invited[ns.NameKey("Tia Kicked")] = nil; fire("GROUP_ROSTER_UPDATE")
        T = T + 1; ns.AutoInviteNext()
        print("  removed after the portal, limit 1:", since())
        assert(since() == "Tia Kicked", "someone removed after the portal isn't invited straight back")
        -- half an hour later they can be again
        T = T + 31 * 60; ns.HandleChat("LF port to UC pls", "Tia Kicked", "local")
        assert(since() == "Tia Kicked, Tia Kicked", "after half an hour they can be invited again")
        wipe(ns.requests); wipe(ns.invited); wipe(ns.served); ns.db.autoInviteMax = 0
    end

    -- 2.6.2: a marker over your head once a customer joins. The game forbids addons from
    -- calling SetRaidTarget (ADDON_ACTION_FORBIDDEN in 2.6.0), so it's a secure button
    -- (type raidtarget) the player clicks; the addon itself must never call it.
    local oldGroup, oldSet, oldGet, oldRaid, oldLock = IsInGroup, SetRaidTarget, GetRaidTargetIndex, IsInRaid, InCombatLockdown
    assert(ns.defaults.markSelf == true, "the marker is on by default")
    local mark, secure = nil, false
    SetRaidTarget = function(u, i)
        assert(secure, "ADDON_ACTION_FORBIDDEN: the addon called SetRaidTarget itself")
        assert(u == "player"); mark = i
    end
    GetRaidTargetIndex = function(u) return u == "player" and mark or nil end
    local btn = _G.MageServicesMarkButton
    assert(btn, "the marker button exists")
    assert(btn:GetAttribute("type1") == "raidtarget" and btn:GetAttribute("action") == "set"
        and btn:GetAttribute("unit") == "player", "it's a secure raidtarget button for you")
    assert(btn:GetAttribute("type") == nil and btn:GetAttribute("type2") == nil, "right-click does nothing secure")
    -- a click the way the game does it: the secure action (left button only), then PostClick
    local function click(button)
        button = button or "LeftButton"
        assert(btn:IsShown(), "clicked a hidden marker button")
        if button == "LeftButton" then
            secure = true; SetRaidTarget(btn:GetAttribute("unit"), btn:GetAttribute("raidtarget")); secure = false
        end
        btn:GetScript("PostClick")(btn, button)
    end
    local fighting = false
    InCombatLockdown = function() return fighting end
    local grouped = false
    IsInGroup = function() return grouped end
    wipe(ns.requests); wipe(ns.invited); PARTY_UNITS = {}; fire("GROUP_ROSTER_UPDATE")
    ns.db.markSelf = false
    ns.HandleChat("LF port to UC pls", "Pia Mark", "local")
    grouped = true; PARTY_UNITS.party1 = "Pia Mark"; fire("GROUP_ROSTER_UPDATE")
    assert(not btn:IsShown(), "no marker button unless it's turned on")
    grouped = false; PARTY_UNITS = {}; fire("GROUP_ROSTER_UPDATE")
    ns.db.markSelf = true; ns.db.markIcon = 1
    -- a friend joining doesn't count
    grouped = true; PARTY_UNITS.party1 = "Pal Friendly"; fire("GROUP_ROSTER_UPDATE")
    assert(not btn:IsShown(), "a friend joining shouldn't offer the marker")
    PARTY_UNITS.party2 = "Pia Mark"; fire("GROUP_ROSTER_UPDATE")
    print("  marker button when the customer joined:", btn:IsShown(), btn:GetAttribute("raidtarget"), btn.customer)
    assert(btn:IsShown() and btn:GetAttribute("raidtarget") == 1, "the star button should show when a customer joins")
    assert(btn.customer == "Pia Mark", "its tooltip names the customer")
    assert(mark == nil, "nothing goes on until you click")
    btn:GetScript("OnEnter")(btn)
    click()
    assert(mark == 1 and not btn:IsShown(), "click: the star goes on and the button goes away")
    fire("GROUP_ROSTER_UPDATE"); ns.MarkSelfCheck()
    assert(not btn:IsShown(), "it isn't offered again in this group")
    -- taken off by hand: stays off for this group
    mark = nil; ns.HandleChat("LF port to UC pls", "Quin Mark", "local"); PARTY_UNITS.party3 = "Quin Mark"; fire("GROUP_ROSTER_UPDATE")
    assert(mark == nil and not btn:IsShown(), "a marker you took off stays off until the group breaks up")
    -- new group, already wearing another marker: left alone
    grouped = false; PARTY_UNITS = {}; fire("GROUP_ROSTER_UPDATE")
    mark = 5; ns.db.markIcon = 8
    grouped = true; PARTY_UNITS.party1 = "Quin Mark"; fire("GROUP_ROSTER_UPDATE")
    assert(mark == 5 and not btn:IsShown(), "a marker you already wear is left alone")
    -- new group, skull picked
    grouped = false; PARTY_UNITS = {}; mark = nil; fire("GROUP_ROSTER_UPDATE")
    grouped = true; PARTY_UNITS.party1 = "Quin Mark"; fire("GROUP_ROSTER_UPDATE")
    assert(btn:IsShown() and btn:GetAttribute("raidtarget") == 8, "the picked marker is offered")
    click()
    print("  next group, Skull picked:", mark)
    assert(mark == 8, "the picked marker should be used")
    -- new group, right-click: hidden for this group, nothing goes on
    grouped = false; PARTY_UNITS = {}; mark = nil; fire("GROUP_ROSTER_UPDATE")
    grouped = true; PARTY_UNITS.party1 = "Quin Mark"; fire("GROUP_ROSTER_UPDATE")
    click("RightButton")
    assert(mark == nil and not btn:IsShown(), "right-click hides it and puts nothing on")
    ns.MarkSelfCheck()
    assert(not btn:IsShown(), "right-clicked: stays hidden until the group breaks up")
    -- the group breaks up while the button is showing: it goes away
    grouped = false; PARTY_UNITS = {}; fire("GROUP_ROSTER_UPDATE")
    grouped = true; PARTY_UNITS.party1 = "Quin Mark"; fire("GROUP_ROSTER_UPDATE")
    assert(btn:IsShown())
    grouped = false; PARTY_UNITS = {}; fire("GROUP_ROSTER_UPDATE")
    assert(not btn:IsShown(), "no group, no marker button")
    -- in combat the secure button can't change: it catches up once combat ends
    fighting = true
    grouped = true; PARTY_UNITS.party1 = "Quin Mark"; fire("GROUP_ROSTER_UPDATE")
    assert(not btn:IsShown(), "not shown in combat")
    fighting = false; ns.MarkSelfCheck()
    assert(btn:IsShown(), "shown once combat ends")
    ns.db.markIcon = 3; ns.MarkSelfCheck()
    assert(btn:GetAttribute("raidtarget") == 3, "a new pick changes the button")
    ns.db.markSelf = false; ns.MarkSelfCheck()
    assert(not btn:IsShown(), "turning it off hides the button")
    ns.db.markSelf, ns.db.markIcon = true, 1
    -- in a raid without lead or assist: nothing
    grouped = false; PARTY_UNITS = {}; mark = nil; fire("GROUP_ROSTER_UPDATE")
    IsInRaid = function() return true end
    grouped = true; PARTY_UNITS.party1 = "Quin Mark"; fire("GROUP_ROSTER_UPDATE"); ns.MarkSelfCheck()
    assert(not btn:IsShown(), "no marker button in a raid unless you lead or assist")
    IsInRaid = oldRaid
    assert(#ns.MarkerOptions() == 8)
    ns.db.markSelf, ns.db.markIcon = false, 1
    IsInGroup, SetRaidTarget, GetRaidTargetIndex, InCombatLockdown = oldGroup, oldSet, oldGet, oldLock
    wipe(ns.requests); wipe(ns.invited)
    ns.db.autoInvite = false; ns.db.expire, ns.db.scope = oldExpire, oldScope
    GetTime, PARTY_UNITS = oldTime, oldUnits; fire("GROUP_ROSTER_UPDATE")
end

if addonName == "MageServices" then
    -- 2.7.0: the spellbook finds every portal in the Portals flyout once you know one, learned
    -- or not, so a level 40 mage (Org and UC, no Thunder Bluff) was auto-inviting people who
    -- wanted TB. The flyout's own entry says which portals you know.
    local oldClass, oldIPS, oldBook, oldFI, oldFSI, oldGSBII = UnitClass, IsPlayerSpell, C_SpellBook, GetFlyoutInfo, GetFlyoutSlotInfo, GetSpellBookItemInfo
    local oldScope, oldAuto, oldMax, oldTime = ns.db.scope, ns.db.autoInvite, ns.db.autoInviteMax, GetTime
    Enum.SpellBookItemType = Enum.SpellBookItemType or { Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 }
    UnitClass = function() return "Mage", "MAGE" end
    IsPlayerSpell = function() return false end -- this client doesn't report flyout portals here
    local FLYOUT = { { 11417, "Portal: Orgrimmar", true }, { 11418, "Portal: Undercity", true }, { 11420, "Portal: Thunder Bluff", false } }
    local function inFlyout(x) for _, f in ipairs(FLYOUT) do if x == f[1] or x == f[2] then return true end end end
    C_SpellBook = {
        FindSpellBookSlotForSpell = function(x) if inFlyout(x) then return 7, 0 end if x == "Conjure Water" then return 3, 0 end end,
        GetSpellBookItemInfo = function(slot) if slot == 7 then return { itemType = Enum.SpellBookItemType.Flyout, actionID = 12 } end
            return { itemType = Enum.SpellBookItemType.Spell, actionID = 5504, spellID = 5504 } end,
    }
    GetFlyoutInfo = function(id) if id == 12 then return "Portals", "", #FLYOUT, true end end
    GetFlyoutSlotInfo = function(id, i) local f = FLYOUT[i]; return f[1], f[1], f[3], f[2], 0 end
    ns.SpellsChanged()
    assert(ns.KnowsSpell("Portal: Thunder Bluff") == false, "a portal the flyout says you don't know isn't known")
    assert(ns.KnowsSpell("Portal: Undercity") == true and ns.KnowsSpell("Portal: Orgrimmar") == true, "learned flyout portals are known")
    assert(ns.KnowsSpell("Conjure Water") == true, "a plain spellbook spell is still known")
    assert(ns.CantCast({ kind = "port", dest = "Thunder Bluff" }), "TB is can't-help at level 40")
    assert(ns.CantCast({ kind = "port", dest = "Undercity" }) == nil, "UC is fine")
    -- auto-invite leaves the TB customer alone and still invites the UC one
    local now = 90000
    GetTime = function() return now end
    wipe(ns.requests); wipe(ns.invited); wipe(ns.served)
    ZONE_NOW = "Orgrimmar"; fire("PLAYER_ENTERING_WORLD")
    ns.db.scope, ns.db.autoInvite, ns.db.autoInviteMax = "all", true, 0
    ns.HandleChat("LF port to thunderbluff", "Shuck Tbwanter", "local")
    ns.HandleChat("LF port to UC", "Uccy Wanter", "local")
    local tb, uc
    for _, r in ipairs(ns.requests) do
        if r.display == "Shuck Tbwanter" then tb = r elseif r.display == "Uccy Wanter" then uc = r end
    end
    print("  level 40, TB request:", tb.priority, tb.reason, "| invited:", tostring(ns.invited[tb.key] ~= nil))
    assert(tb.priority == 1 and tb.reason:find("Thunder Bluff"), "TB request ranked can't-help")
    assert(ns.invited[tb.key] == nil, "no auto-invite for a portal you haven't learned")
    assert(ns.invited[uc.key] ~= nil, "a portal you know is still auto-invited")
    -- learning TB at 50: the flyout says known, the check reruns
    FLYOUT[3][3] = true; fire("SPELLS_CHANGED")
    assert(ns.KnowsSpell("Portal: Thunder Bluff") == true, "learned TB is known after SPELLS_CHANGED")
    -- older clients: the global GetSpellBookItemInfo says "FLYOUT"
    FLYOUT[3][3] = false
    C_SpellBook.GetSpellBookItemInfo = nil
    GetSpellBookItemInfo = function(slot) if slot == 7 then return "FLYOUT", 12 end return "SPELL", 5504 end
    ns.SpellsChanged()
    assert(ns.KnowsSpell("Portal: Thunder Bluff") == false and ns.KnowsSpell("Portal: Undercity") == true, "older flyout API works too")
    -- no flyout API at all: the spellbook's answer stands, as before
    GetFlyoutInfo, GetFlyoutSlotInfo = nil, nil; ns.SpellsChanged()
    assert(ns.KnowsSpell("Portal: Thunder Bluff") == true, "without a flyout API the spellbook answer stands")
    UnitClass, IsPlayerSpell, C_SpellBook, GetFlyoutInfo, GetFlyoutSlotInfo, GetSpellBookItemInfo = oldClass, oldIPS, oldBook, oldFI, oldFSI, oldGSBII
    ns.SpellsChanged()
    wipe(ns.requests); wipe(ns.invited); wipe(ns.served)
    ns.db.scope, ns.db.autoInvite, ns.db.autoInviteMax = oldScope, oldAuto, oldMax

    -- 2.7.0: post your advert in any channel you're in, picked by number or name
    local function strip(x) return (tostring(x):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    UnitFactionGroup = function() return "Horde" end
    IsPlayerSpell = function(id) return id == 11418 end
    ns.SpellsChanged()
    ns.db.adMsg, ns.db.adGap = ns.defaults.adMsg, 1
    local chans = { 1, "General", false, 2, "Trade", false, 5, "LookingForGroup", false, 6, "World", false, 7, "Services", false }
    GetChannelList = function() return unpack(chans) end
    local labels = {}
    for _, o in ipairs(ns.AdChannelOptions()) do labels[#labels + 1] = o.label end
    print("  advert channels: " .. table.concat(labels, ", "))
    assert(table.concat(labels, ","):find("Trade,General,Say,Yell,", 1, true) == 1, "the usual four come first")
    assert(table.concat(labels, ","):find("/6 World", 1, true) and table.concat(labels, ","):find("/7 Services", 1, true), "every joined channel is listed by number")
    SlashCmdList.MAGESERVICES("adchannel 6")
    assert(ns.db.adChannel == "channel:World", "/ms adchannel 6 picks World, saved by name")
    local before = #SENT_CHAT
    now = now + 1000; SlashCmdList.MAGESERVICES("ad")
    print("  posted: " .. tostring(SENT_CHAT[before + 1]))
    assert(SENT_CHAT[before + 1] and SENT_CHAT[before + 1]:find("^CHANNEL:6 "), "the advert goes to /6")
    -- channel numbers change (rejoined in another order): it follows the name
    chans = { 1, "General", false, 2, "Trade", false, 5, "Services", false, 8, "World", false }
    now = now + 1000; SlashCmdList.MAGESERVICES("ad")
    assert(SENT_CHAT[before + 2] and SENT_CHAT[before + 2]:find("^CHANNEL:8 "), "follows the channel to its new number")
    assert(ns.AdChannelLabel() == "/8 World")
    -- left the channel: told, nothing posted, still picked
    chans = { 1, "General", false, 2, "Trade", false }
    now = now + 1000; SlashCmdList.MAGESERVICES("ad")
    assert(#SENT_CHAT == before + 2 and strip(log[#log] or ""):find("not in World chat"), "not in it: told, nothing posted")
    local found
    for _, o in ipairs(ns.AdChannelOptions()) do if o.value == "channel:World" then found = o.label end end
    assert(found == "World (not joined here)", "the saved pick stays in the list")
    -- by name, and back to Trade; an unknown number changes nothing
    chans = { 1, "General", false, 2, "Trade", false, 5, "LookingForGroup", false }
    SlashCmdList.MAGESERVICES("adchannel lookingfor")
    assert(ns.db.adChannel == "channel:LookingForGroup", "a name (or its start) works")
    SlashCmdList.MAGESERVICES("adchannel 9")
    assert(ns.db.adChannel == "channel:LookingForGroup" and strip(log[#log] or ""):find("not in a channel /9"), "unknown number: unchanged")
    SlashCmdList.MAGESERVICES("adchannel Trade")
    assert(ns.db.adChannel == "trade")
    now = now + 1000; SlashCmdList.MAGESERVICES("ad")
    assert(SENT_CHAT[before + 3] and SENT_CHAT[before + 3]:find("^CHANNEL:2 "), "Trade still works as before")
    GetTime, IsPlayerSpell, GetChannelList = oldTime, oldIPS, nil; ns.SpellsChanged()
end

-- "What's new" list on the settings page
for _, r in ipairs(REGIONS) do
    local t = rawget(r, "_text")
    if type(t) == "string" and t:find("\226\128\162") then
        print("  what's new:\n" .. (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("\226\128\162", "*"):gsub("([^\n]+)", "      %1")))
    end
end
-- update notice: a guildmate with a newer version, one with an older version, another addon
do
    local function lastChat() return log[#log] or "" end
    local before = #log
    fire("CHAT_MSG_ADDON", "MiffVer", addonName .. ":99.0.0", "GUILD", "Newer Guy")
    local newer = #log > before and lastChat() or "(nothing)"
    fire("CHAT_MSG_ADDON", "MiffVer", addonName .. ":99.1.0", "GUILD", "Newest Guy")
    local once = #log == before + 1
    local sentBefore = #ADDON_SENT
    fire("CHAT_MSG_ADDON", "MiffVer", addonName .. ":1.0.0", "GUILD", "Older Guy")
    local reply = ADDON_SENT[sentBefore + 1] or "(nothing)"
    local n2 = #log
    fire("CHAT_MSG_ADDON", "MiffVer", "SomeOtherAddon:50.0.0", "GUILD", "X")
    fire("CHAT_MSG_ADDON", "OtherPrefix", addonName .. ":50.0.0", "GUILD", "X")
    local ignored = #log == n2
    local db = _G[addonName .. "DB"]
    print("  update notice:", (newer:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")))
    print("  told once per session:", once, " newest stored:", db.newestVersion, " older copy answered:", reply, " others ignored:", ignored)
end
print(string.format("%-20s OK  controls pressed: %d  chat lines: %d", addonName, pressed, #log))
