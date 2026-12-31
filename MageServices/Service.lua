-- Mage Services: the portal button and payment receipts.
--
-- Portal button: one secure spell button (the big icon at the top-left of the window)
-- that casts the portal for the selected request, or Conjure Water for a water request.
-- The top request is selected automatically; click a row to pick another. Secure buttons
-- can't be changed in combat, so it updates as soon as combat ends.
--
-- Payment receipts: when you trade with a customer, posts what happened in party chat
-- (or whispers them if they've left the group): payment received, cancelled, failed,
-- or completed with no payment.

local ADDON_NAME, ns = ...

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

---------------------------------------------------------------------------
-- Portal button
---------------------------------------------------------------------------
local cast = CreateFrame("Button", "MageServicesCastButton", UIParent, "SecureActionButtonTemplate")
cast:SetSize(40, 40)
cast:SetFrameStrata("MEDIUM")
cast:SetClampedToScreen(true)
cast:SetMovable(true)
cast:RegisterForClicks("AnyUp", "AnyDown")
cast:SetAttribute("type", "spell")
cast:Hide()

cast.icon = cast:CreateTexture(nil, "ARTWORK")
cast.icon:SetAllPoints()
cast.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

-- 1px frame in the window's border colour, so the button and window read as one piece
cast.border = cast:CreateTexture(nil, "BACKGROUND")
cast.border:SetPoint("TOPLEFT", -1, 1)
cast.border:SetPoint("BOTTOMRIGHT", 1, -1)
cast.border:SetColorTexture(0.41, 0.8, 0.94, 1)

cast.hl = cast:CreateTexture(nil, "HIGHLIGHT")
cast.hl:SetAllPoints()
cast.hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
cast.hl:SetBlendMode("ADD")

-- destination name inside the bottom of the icon, like a macro name on an action button
cast.strip = cast:CreateTexture(nil, "OVERLAY")
cast.strip:SetPoint("BOTTOMLEFT")
cast.strip:SetPoint("BOTTOMRIGHT")
cast.strip:SetHeight(12)
cast.strip:SetColorTexture(0, 0, 0, 0.6)

cast.label = cast:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
cast.label:SetPoint("BOTTOMLEFT", 1, 1)
cast.label:SetPoint("BOTTOMRIGHT", -1, 1)
cast.label:SetHeight(11)
cast.label:SetWordWrap(false)
pcall(cast.label.SetFont, cast.label, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 9, "OUTLINE")

function ns.ApplyCastTheme(t)
    cast.border:SetColorTexture(t.border[1], t.border[2], t.border[3], 1)
end

cast:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if self.spell then
        GameTooltip:AddLine("Cast " .. self.spell, 0.41, 0.8, 0.94)
        if self.req then GameTooltip:AddLine("For " .. self.req.display .. ": " .. self.req.msg, 1, 1, 1, true) end
        GameTooltip:AddLine("Click a row in the list to pick a different request. Drag to move.", 0.7, 0.7, 0.7, true)
    else
        GameTooltip:AddLine("No request selected")
    end
    GameTooltip:Show()
end)
cast:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- Dragging the icon or the window moves both (out of combat only).
local function StartMove()
    if not InCombatLockdown() then cast:StartMoving() end
end
local function StopMove()
    cast:StopMovingOrSizing()
    local p, _, rp, x, y = cast:GetPoint()
    if ns.db and p then ns.db.point = { p, rp, x, y } end
end
cast:RegisterForDrag("LeftButton")
cast:SetScript("OnDragStart", StartMove)
cast:SetScript("OnDragStop", StopMove)

function ns.PositionCast()
    local win = ns.win
    if InCombatLockdown() then return end
    cast:ClearAllPoints()
    local p = ns.db.point
    cast:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    win:ClearAllPoints()
    win:SetPoint("TOPLEFT", cast, "TOPRIGHT", 5, 1) -- tops line up, borders included
    win:SetScript("OnDragStart", StartMove)
    win:SetScript("OnDragStop", StopMove)
end

local function SpellFor(req)
    if not req then return nil end
    if ns.CantCast and ns.CantCast(req.info) then return nil end -- don't offer a spell you don't have
    if req.info.kind == "port" and req.info.dest then return "Portal: " .. req.info.dest end
    if req.info.kind == "water" then return "Conjure Water" end
    return nil
end

local function IconFor(spell, req)
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, spell)
        if ok and tex and not IsSecret(tex) then return tex end
    end
    return req.info.icon
end

function ns.Select(req)
    if not req then return end
    for _, r in ipairs(ns.requests) do r.selected = nil end
    req.selected = true
    ns.Refresh()
end

local pendingUpdate = false

-- Called from Refresh with the list as shown.
function ns.UpdateCastButton(visible)
    if InCombatLockdown() then
        pendingUpdate = true
        return
    end
    pendingUpdate = false

    -- the picked request, or the top one that has a spell
    local chosen
    for _, r in ipairs(visible) do
        if r.selected and SpellFor(r) then chosen = r break end
    end
    if not chosen then
        for _, r in ipairs(visible) do
            if SpellFor(r) and r.priority > 1 then chosen = r break end
        end
    end
    if not chosen then
        for _, r in ipairs(visible) do
            if SpellFor(r) then chosen = r break end
        end
    end

    local spell = SpellFor(chosen)
    cast.req, cast.spell = chosen, spell
    if spell then
        cast:SetAttribute("spell", spell)
        cast.icon:SetTexture(IconFor(spell, chosen))
        cast.icon:SetDesaturated(false)
        local short = { ["Thunder Bluff"] = "TB", Undercity = "UC", Orgrimmar = "Org",
                        Stormwind = "SW", Ironforge = "IF", Darnassus = "Darn" }
        cast.label:SetText(short[chosen.info.dest] or chosen.info.dest or "Water")
        cast.strip:Show()
    else
        cast:SetAttribute("spell", nil)
        cast.icon:SetTexture(ns.ICONS.port)
        cast.icon:SetDesaturated(true)
        cast.label:SetText("")
        cast.strip:Hide()
    end

    if #visible > 0 then cast:Show() else cast:Hide() end
end

---------------------------------------------------------------------------
-- Marker button: puts your chosen raid marker over your head
---------------------------------------------------------------------------
-- The game only lets a marker be set from a click on a secure button (an addon calling
-- SetRaidTarget itself is blocked: ADDON_ACTION_FORBIDDEN), so once a customer joins, this
-- small button appears under the portal button. Left-click puts the marker on, right-click
-- hides it for this group. MarkSelfCheck (MageServices.lua) decides when it shows.
-- Secure buttons can't be shown, hidden or changed in combat; the check runs every second,
-- so it catches up once combat ends.
local mark = CreateFrame("Button", "MageServicesMarkButton", UIParent, "SecureActionButtonTemplate")
mark:SetSize(24, 24)
mark:SetFrameStrata("MEDIUM")
mark:SetPoint("TOP", cast, "BOTTOM", 0, -4)
mark:RegisterForClicks("AnyUp") -- once per click: the key binding and the mouse alike
mark:SetAttribute("type1", "raidtarget") -- left button only: right-click does nothing secure
mark:SetAttribute("action", "set")
mark:SetAttribute("unit", "player")
mark:SetAttribute("raidtarget", 1)
mark:Hide()

mark.icon = mark:CreateTexture(nil, "ARTWORK")
mark.icon:SetAllPoints()
mark.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")

mark.hl = mark:CreateTexture(nil, "HIGHLIGHT")
mark.hl:SetAllPoints()
mark.hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
mark.hl:SetBlendMode("ADD")

mark:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Put the " .. (self.markName or "marker") .. " over your head", 0.41, 0.8, 0.94)
    if self.customer then GameTooltip:AddLine("So " .. self.customer .. " can spot you in a crowd.", 1, 1, 1, true) end
    GameTooltip:AddLine("Right-click to hide this until the group breaks up.", 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end)
mark:SetScript("OnLeave", function() GameTooltip:Hide() end)

-- after the click: the marker is on (or you said no), so it's done for this group
mark:SetScript("PostClick", function(self)
    if ns.MarkDone then ns.MarkDone() end
    GameTooltip:Hide()
    if not InCombatLockdown() then self:Hide() end
end)

-- icon: 1 Star .. 8 Skull, or nil to hide. Returns false if combat stopped the change.
function ns.ShowMarkButton(icon, markName, customer)
    mark.markName, mark.customer = markName, customer
    if InCombatLockdown() then return false end
    if not icon then
        mark:Hide()
        return true
    end
    if mark:GetAttribute("raidtarget") ~= icon then
        mark:SetAttribute("raidtarget", icon)
        mark.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. icon)
    end
    mark:Show()
    return true
end

---------------------------------------------------------------------------
-- Payment receipts
---------------------------------------------------------------------------
local trade      -- { key, sender, first, money, items = {}, done }
ns.customers = {} -- [name key] = { time, kind, dest, sender } from their latest request

local CUSTOMER_WINDOW = 30 * 60 -- a request counts for 30 minutes

local function Money(copper)
    copper = copper or 0
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if s > 0 then parts[#parts + 1] = s .. "s" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
    return table.concat(parts, " ")
end
ns.Money = Money

local function IsCustomer(key)
    if not key or key == "" then return false end
    if ns.db.receiptAll then return true end
    if ns.InGroupWith(key) then return true end
    local c = ns.customers[key]
    return c ~= nil and GetTime() - c.time < CUSTOMER_WINDOW
end

-- Works out who you're trading with. If the game only gives a first name, it is matched
-- to a recent customer with that first name, but only when exactly one fits.
local function TradePartner()
    local full = ns.UnitFull("NPC")
    if not full then return nil end
    local key = ns.NameKey(full)
    if ns.customers[key] then
        return key, ns.customers[key].sender
    end
    if not full:find("[%s%-]") then
        local firstKey, found, foundKey = key, 0, nil
        for k in pairs(ns.customers) do
            if k:sub(1, #firstKey) == firstKey then found, foundKey = found + 1, k end
        end
        if found == 1 then return foundKey, ns.customers[foundKey].sender end
    end
    return key, full
end

local function SendChat(text, chatType, target)
    if C_ChatInfo and C_ChatInfo.SendChatMessage then
        return pcall(C_ChatInfo.SendChatMessage, text, chatType, nil, target)
    elseif SendChatMessage then
        return pcall(SendChatMessage, text, chatType, nil, target)
    end
    return false
end

ns.SendChat = SendChat

local function OpenChat(line)
    if ChatFrameUtil and ChatFrameUtil.OpenChat then
        ChatFrameUtil.OpenChat(line)
    elseif ChatFrame_OpenChat then
        ChatFrame_OpenChat(line)
    end
end

-- Party chat if they're still in the group, otherwise a whisper to their full name.
local function Post(t, text)
    local mode = ns.db.receiptMode
    if mode == "off" then return end

    local grouped = ns.InGroupWith(t.key)
    local raid = grouped and IsInRaid and IsInRaid()

    if mode == "prefill" then
        if grouped then OpenChat((raid and "/ra " or "/p ") .. text)
        else ns.OpenWhisperTo(t.sender, text) end
        return
    end

    local ok
    if grouped then ok = SendChat(text, raid and "RAID" or "PARTY")
    else ok = SendChat(text, "WHISPER", t.sender) end
    if not ok then -- couldn't send: leave it typed, ready to press Enter
        if grouped then OpenChat((raid and "/ra " or "/p ") .. text)
        else ns.OpenWhisperTo(t.sender, text) end
    end
end

local function Fill(template, name, extra)
    local out = template:gsub("{name}", name)
    for k, v in pairs(extra or {}) do out = out:gsub("{" .. k .. "}", v) end
    return out
end

local function ItemsText(items)
    if #items == 0 then return "" end
    local parts = {}
    for _, it in ipairs(items) do
        parts[#parts + 1] = (it.count and it.count > 1) and (it.count .. "x " .. it.name) or it.name
    end
    return table.concat(parts, ", ")
end

local function ReadTrade()
    if not trade then return end
    if GetTargetTradeMoney then
        local ok, m = pcall(GetTargetTradeMoney)
        if ok and type(m) == "number" and not IsSecret(m) then trade.money = m end
    end
    local items = {}
    if GetTradeTargetItemInfo then
        for i = 1, 6 do
            local ok, name, _, count = pcall(GetTradeTargetItemInfo, i)
            if ok and type(name) == "string" and not IsSecret(name) then
                items[#items + 1] = { name = name, count = count }
            end
        end
    end
    trade.items = items
end

---------------------------------------------------------------------------
-- Earnings (per character, plus this session)
---------------------------------------------------------------------------
local function NewTotals()
    return { total = 0, port = 0, water = 0, other = 0, count = { port = 0, water = 0, other = 0 }, dest = {} }
end
ns.session = NewTotals()

local function FillTotals(t)
    for k, v in pairs(NewTotals()) do if t[k] == nil then t[k] = v end end
    return t
end

-- Saved in the addon's saved variables, so they survive logouts, reloads and restarts:
--   ns.earnings : this character, from services
--   ns.lifetime : every character on the account, from services, since the date it began
--   ns.allTrades: every character, all gold received in any completed trade
function ns.InitEarnings()
    MageServicesCharDB = MageServicesCharDB or {}
    MageServicesCharDB.earnings = FillTotals(MageServicesCharDB.earnings or NewTotals())
    ns.earnings = MageServicesCharDB.earnings

    local db = ns.db
    if not db.lifetime then
        -- first run of this version: start the account total from this character's history
        db.lifetime = FillTotals({})
        local e = ns.earnings
        db.lifetime.total, db.lifetime.port, db.lifetime.water, db.lifetime.other = e.total, e.port, e.water, e.other
        for k, v in pairs(e.count) do db.lifetime.count[k] = v end
        for k, v in pairs(e.dest) do db.lifetime.dest[k] = v end
    end
    ns.lifetime = FillTotals(db.lifetime)
    db.lifetimeSince = db.lifetimeSince or (date and date("%d %b %Y")) or "install"
    db.allTrades = db.allTrades or { total = 0, count = 0 }
    ns.allTrades = db.allTrades
    -- 2.8.0: every paid customer trade, oldest first, for the CSV export
    if type(db.tradeLog) ~= "table" then db.tradeLog = {} end
    db.tradeLogSince = db.tradeLogSince or (date and date("%d %b %Y")) or "install"
end

local LOG_MAX = 2000 -- keep the newest this many, so the saved file stays small

local function CharacterName()
    local name = UnitName("player")
    if type(name) ~= "string" or IsSecret(name) then name = "?" end
    local realm = GetRealmName and GetRealmName()
    if type(realm) == "string" and not IsSecret(realm) and realm ~= "" then name = name .. " - " .. realm end
    return name
end

local function LogTrade(t, itemsText)
    local log = ns.db.tradeLog
    if not log then return end
    local c = ns.customers[t.key]
    log[#log + 1] = {
        time = time(), char = CharacterName(), who = ns.DisplayName(t.sender),
        kind = c and c.kind or "other", dest = c and c.kind == "port" and c.dest or nil,
        copper = t.money or 0, items = itemsText ~= "" and itemsText or nil,
    }
    while #log > LOG_MAX do table.remove(log, 1) end
end

---------------------------------------------------------------------------
-- Export: the trades and totals as CSV, in a box to copy from (addons can't write files)
---------------------------------------------------------------------------
local function CSVRow(...)
    local out = {}
    for i = 1, select("#", ...) do
        local v = tostring((select(i, ...)) or "")
        if v:find('[,"\r\n]') then v = '"' .. v:gsub('"', '""') .. '"' end
        out[i] = v
    end
    return table.concat(out, ",")
end

local function Gold(copper) return ("%.4f"):format((copper or 0) / 10000) end
local KIND_LABEL = { port = "Portal", water = "Food & water", other = "Other" }

local function TotalRows(lines, who, since, t)
    for _, kind in ipairs({ "port", "water", "other" }) do
        lines[#lines + 1] = CSVRow(who, since, KIND_LABEL[kind], "", Gold(t[kind]), t.count[kind] or 0)
    end
    lines[#lines + 1] = CSVRow(who, since, "All services", "", Gold(t.total),
        (t.count.port or 0) + (t.count.water or 0) + (t.count.other or 0))
    local cities = {}
    for name in pairs(t.dest) do cities[#cities + 1] = name end
    table.sort(cities)
    for _, name in ipairs(cities) do
        lines[#lines + 1] = CSVRow(who, since, "Portal", name, Gold(t.dest[name]), "")
    end
end

function ns.ExportText()
    local db = ns.db
    local lines = { CSVRow("Date", "Time", "Character", "Customer", "Service", "City", "Gold", "Items") }
    for _, r in ipairs(db.tradeLog or {}) do
        lines[#lines + 1] = CSVRow(date("%Y-%m-%d", r.time), date("%H:%M", r.time), r.char, r.who,
            KIND_LABEL[r.kind] or KIND_LABEL.other, r.dest, Gold(r.copper), r.items)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = CSVRow("Totals for", "Since", "Service", "City", "Gold", "Trades")
    TotalRows(lines, "All characters", db.lifetimeSince, ns.lifetime)
    TotalRows(lines, CharacterName(), "", ns.earnings)
    lines[#lines + 1] = CSVRow("Every trade, customer or not", "", "", "", Gold(ns.allTrades.total), ns.allTrades.count)
    return table.concat(lines, "\n")
end

local exportWin
local function BuildExport()
    local f = CreateFrame("Frame", "MageServicesExport", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    f:SetSize(620, 400)
    f:SetPoint("CENTER")
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
        f:SetBackdropColor(0.05, 0.06, 0.08, 0.97)
        f:SetBackdropBorderColor(0.41, 0.8, 0.94, 1)
    end
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("TOPLEFT", 14, -12)
    f.title:SetText("Mage Services: export to CSV")
    f.note = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.note:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -6)
    f.note:SetWidth(590)
    f.note:SetJustifyH("LEFT")
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() f:Hide() end)

    local scroll = CreateFrame("ScrollFrame", "MageServicesExportScroll", f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -72)
    scroll:SetPoint("BOTTOMRIGHT", -34, 14)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    if box.SetMaxLetters then box:SetMaxLetters(0) end
    box:SetFontObject("ChatFontNormal")
    box:SetWidth(560)
    box:SetScript("OnEscapePressed", function() f:Hide() end)
    -- for copying only: put the text back if a key changes it
    box:SetScript("OnTextChanged", function(self, byUser)
        if byUser then self:SetText(f.csv or ""); self:HighlightText() end
    end)
    scroll:SetScrollChild(box)
    f.box = box
    f:Hide()
    return f
end

function ns.ShowExport()
    exportWin = exportWin or BuildExport()
    local f, n = exportWin, #(ns.db.tradeLog or {})
    f.csv = ns.ExportText()
    f.note:SetText(("Press Ctrl+C (Cmd+C on a Mac) to copy, then paste it into a spreadsheet or a text file saved as .csv. "
        .. "%d trade%s since %s, plus your totals. It keeps the newest %d trades."):format(
        n, n == 1 and "" or "s", tostring(ns.db.tradeLogSince), LOG_MAX))
    f:Show()
    f.box:SetText(f.csv)
    f.box:SetFocus()
    f.box:HighlightText()
end

local function AddTo(t, kind, dest, copper)
    t.total = t.total + copper
    t[kind] = (t[kind] or 0) + copper
    t.count[kind] = (t.count[kind] or 0) + 1
    if kind == "port" and dest then t.dest[dest] = (t.dest[dest] or 0) + copper end
end

local function RecordEarning(key, copper)
    if not copper or copper <= 0 or not ns.earnings then return end
    local c = ns.customers[key]
    local kind = c and c.kind or "other"
    if kind ~= "port" and kind ~= "water" then kind = "other" end
    local dest = c and c.dest
    AddTo(ns.earnings, kind, dest, copper)
    AddTo(ns.lifetime, kind, dest, copper)
    AddTo(ns.session, kind, dest, copper)
end

-- Any completed trade that brought in gold, customer or not.
local function RecordAnyTrade(copper)
    if not copper or copper <= 0 or not ns.allTrades then return end
    ns.allTrades.total = ns.allTrades.total + copper
    ns.allTrades.count = ns.allTrades.count + 1
end

-- One-line summary for the bottom of the window.
function ns.EarningsLine()
    local e, s, l = ns.earnings, ns.session, ns.lifetime
    if not e then return "" end
    local muted = ns.Theme and ns.Theme().muted or "aaaaaa"
    return ("All characters %s  |cff%s(portals %s, food & water %s)   this character %s   session %s|r"):format(
        Money(l.total), muted, Money(l.port), Money(l.water), Money(e.total), Money(s.total))
end

-- Portals / food & water / other, each on its own line, for one set of totals.
local function Breakdown(lines, t)
    lines[#lines + 1] = ("     Portals:  %s  from %d"):format(Money(t.port), t.count.port or 0)
    lines[#lines + 1] = ("     Food & water:  %s  from %d"):format(Money(t.water), t.count.water or 0)
    if (t.other or 0) > 0 then
        lines[#lines + 1] = ("     Other:  %s  from %d"):format(Money(t.other), t.count.other or 0)
    end
end

-- Full breakdown for chat and the settings page.
function ns.EarningsLines()
    local e, s, l, a = ns.earnings, ns.session, ns.lifetime, ns.allTrades
    if not e then return {} end
    local lines = {}

    lines[#lines + 1] = ("All characters, all time (since %s):  %s"):format(ns.db.lifetimeSince or "install", Money(l.total))
    Breakdown(lines, l)

    lines[#lines + 1] = ("This character:  %s"):format(Money(e.total))
    Breakdown(lines, e)

    lines[#lines + 1] = ("This session:  %s"):format(Money(s.total))
    Breakdown(lines, s)

    local cities = {}
    for name, copper in pairs(l.dest) do cities[#cities + 1] = { name = name, copper = copper } end
    table.sort(cities, function(x, y) return x.copper > y.copper end)
    if #cities > 0 then
        local parts = {}
        for _, c in ipairs(cities) do parts[#parts + 1] = c.name .. " " .. Money(c.copper) end
        lines[#lines + 1] = "Portals by city (all characters):  " .. table.concat(parts, ", ")
    end

    lines[#lines + 1] = ("Every trade while the addon was on:  %s  from %d trades"):format(Money(a.total), a.count)
    return lines
end

-- what = "character" (this character only) or "all" (everything, every character)
function ns.ResetEarnings(what)
    MageServicesCharDB.earnings = NewTotals()
    ns.earnings = MageServicesCharDB.earnings
    ns.session = NewTotals()
    if what == "all" then
        ns.db.lifetime = NewTotals()
        ns.lifetime = ns.db.lifetime
        ns.db.lifetimeSince = (date and date("%d %b %Y")) or "reset"
        ns.db.allTrades = { total = 0, count = 0 }
        ns.allTrades = ns.db.allTrades
        ns.db.tradeLog = {}
        ns.db.tradeLogSince = ns.db.lifetimeSince
    end
end

local function MarkPaid(key, copper)
    for _, r in ipairs(ns.requests) do
        if r.key == key then r.paid = copper end
    end
    ns.Refresh()
end

local function Finish(result, reason)
    if not trade or trade.done then return end
    trade.done = true
    local t, db = trade, ns.db
    -- the window can empty as the trade goes through: use what was there when you accepted
    if result == "complete" and t.snap then t.money, t.items = t.snap.money, t.snap.items end
    if result == "complete" and not t.test then RecordAnyTrade(t.money or 0) end
    if not t.key or not IsCustomer(t.key) then trade = nil return end
    local name = t.first

    if result == "complete" then
        local itemsText = ItemsText(trade.items or {})
        if (trade.money or 0) > 0 or itemsText ~= "" then
            local paid = Money(trade.money)
            if (trade.money or 0) == 0 then paid = itemsText
            elseif itemsText ~= "" then paid = paid .. " + " .. itemsText end
            -- the amount stays private unless you choose to share it
            if db.hideAmount then
                Post(t, Fill(db.paidMsgPrivate, name))
            else
                Post(t, Fill(db.paidMsg, name, { amount = paid }))
            end
            if not t.test then
                RecordEarning(t.key, t.money or 0)
                LogTrade(t, itemsText)
            end
            MarkPaid(t.key, t.money or 0)
            ns.Print("payment from " .. ns.DisplayName(t.sender) .. ": " .. paid)
        else
            Post(t, Fill(db.noPayMsg, name))
        end
    elseif result == "cancelled" then
        Post(t, Fill(db.cancelMsg, name))
    else
        Post(t, Fill(db.failMsg, name, { reason = (reason or "unknown reason"):gsub("%.%s*$", "") }))
    end
    trade = nil
end

-- A game format string ("%s is busy.") as a Lua pattern that matches the filled-in text.
local function FormatPattern(fmt)
    local p = fmt:gsub("([%^%$%(%)%.%[%]%*%+%-%?%%])", "%%%1")
    p = p:gsub("%%%%%%%%", "%%%%"):gsub("%%%%s", ".+"):gsub("%%%%d", "%%d+")
    return "^" .. p .. "$"
end

-- Any of the game's ERR_TRADE_* messages counts as a failed trade.
local tradeErrors
function ns.IsTradeError(msg)
    if not tradeErrors then
        tradeErrors = {}
        for k, v in pairs(_G) do
            if type(k) == "string" and k:find("^ERR_TRADE_") and type(v) == "string"
                and k ~= "ERR_TRADE_COMPLETE" and k ~= "ERR_TRADE_CANCELLED" then
                tradeErrors[#tradeErrors + 1] = FormatPattern(v)
            end
        end
    end
    for _, pat in ipairs(tradeErrors) do
        if msg:find(pat) then return true end
    end
    return msg:lower():find("trade") ~= nil
end

local ev = CreateFrame("Frame")
local function SafeRegister(e) return pcall(ev.RegisterEvent, ev, e) end
for _, e in ipairs({ "TRADE_SHOW", "TRADE_MONEY_CHANGED", "TRADE_TARGET_ITEM_CHANGED", "TRADE_ACCEPT_UPDATE",
                     "TRADE_CLOSED", "TRADE_REQUEST_CANCEL", "UI_INFO_MESSAGE", "UI_ERROR_MESSAGE",
                     "PLAYER_REGEN_ENABLED" }) do
    SafeRegister(e)
end

ev:SetScript("OnEvent", function(_, event, arg1, arg2)
    if not ns.db then return end

    if event == "PLAYER_REGEN_ENABLED" then
        if pendingUpdate then ns.Refresh() end

    elseif event == "TRADE_SHOW" then
        local key, sender = TradePartner()
        trade = { key = key, sender = sender, first = ns.FirstName(sender), money = 0, items = {} }
        ReadTrade()

    elseif event == "TRADE_MONEY_CHANGED" or event == "TRADE_TARGET_ITEM_CHANGED" or event == "TRADE_ACCEPT_UPDATE" then
        ReadTrade()
        if event == "TRADE_ACCEPT_UPDATE" and trade then
            -- once you accept, nothing can change without the game clearing both accepts,
            -- so what's in the window now is what will be traded
            trade.iAccepted = (arg1 == 1 or arg1 == true)
            trade.theyAccepted = (arg2 == 1 or arg2 == true)
            trade.snap = trade.iAccepted and { money = trade.money, items = trade.items } or nil
        end

    elseif event == "UI_INFO_MESSAGE" then
        -- arg2 = message text
        if trade and arg2 == ERR_TRADE_COMPLETE then Finish("complete") end

    elseif event == "UI_ERROR_MESSAGE" then
        if trade and type(arg2) == "string" and not IsSecret(arg2) then
            if arg2 == ERR_TRADE_CANCELLED then
                Finish("cancelled")
            elseif ns.IsTradeError(arg2) then
                Finish("failed", arg2)
            end
        end

    elseif event == "TRADE_REQUEST_CANCEL" then
        if trade then Finish("cancelled") end

    elseif event == "TRADE_CLOSED" then
        -- the complete/cancel message can arrive just after the window closes; if both
        -- of you had accepted and no error came, the trade went through
        local t = trade
        if t then
            C_Timer.After(0.6, function()
                if trade == t and not t.done then Finish((t.iAccepted and t.theyAccepted) and "complete" or "cancelled") end
            end)
        end
    end
end)

-- For /ms test-trade: run a fake trade through the same path.
function ns.TestTrade(result)
    trade = { key = "testbuyerexample", sender = "Testbuyer Example", first = "Testbuyer",
              money = 15000, items = { { name = "Silk Cloth", count = 5 } }, test = true }
    ns.customers.testbuyerexample = { time = GetTime(), kind = "port", dest = "Undercity", sender = "Testbuyer Example" }
    local mode = ns.db.receiptMode
    ns.db.receiptMode = "prefill" -- never send a real message from a test
    if result == "complete" then Finish("complete")
    elseif result == "failed" then Finish("failed", "Target is too far away.")
    else Finish("cancelled") end
    ns.db.receiptMode = mode
end
