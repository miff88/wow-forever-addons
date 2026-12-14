-- WoW Forever biomes: a line of text saying which biome you're in, movable, with your choice
-- of font, size, outline and colour, and a glow and tooltip line on items boosted where you
-- are (ns.BiomeGlow, further down). Shared by Buff Notice and What Biome (one copy in the
-- repo's shared folder, copied into each addon). Needs Biomes.lua loaded first.
--
-- local text = ns.BiomeText({
--     db = db,                       -- saved settings; the biome* keys below live here
--     name = "WhatBiomeText",        -- global frame name
--     enabled = function() return true end,  -- extra condition (What Biome: Buff Notice isn't doing it)
--     extraLines = function(biomes, place) return { "line", ... } end,  -- optional, under the biome
--     testLines = { "line" },        -- optional, shown in test mode
--     tooltip = function(tt, biomes, place) end,  -- optional: hovering shows this (else no mouse)
--     print = function(msg) end,
-- })
-- text:Update()  text:SetMoving(on)  text:SetTest(on)  text:Reset()  text:IsMoving()  text:IsTesting()
-- ns.BiomeTextControls(text, slashMove) returns the settings page controls.

local _, ns = ...

ns.BIOME_TEXT_DEFAULTS = {
    biomeShow    = true,           -- show the line at all
    biomeFont    = "Friz Quadrata",
    biomeSize    = 14,
    biomeOutline = "outline",      -- none / outline / thick
    biomeColours = "each biome",   -- each biome / one colour
    biomeColour  = { 1, 0.82, 0 }, -- for "one colour"
    biomeNames   = "short",        -- short (Forest, Mountain) / full (Forest and Grassland...)
    biomeLabel   = true,           -- start with "Biome:"
    biomeAlign   = "center",       -- left / center / right
    biomeUnknown = true,           -- show "not known yet (area)" where the table has nothing
    biomeCombat  = true,           -- keep it up in combat
    biomePoint   = nil,            -- { point, relativePoint, x, y } once moved
    biomeGlow    = true,           -- glow on items boosted here: bags, bank, character pane
    biomeTip     = true,           -- an item's tooltip says whether its bonus is active here
}

local SHORT = {
    forest = "Forest", marsh = "Marsh", wasteland = "Wasteland", desert = "Desert", snowy = "Snow",
    mountain = "Mountain", haunted = "Haunted", cavern = "Cavern", city = "City", volcanic = "Volcanic",
}

ns.BIOME_COLOURS = {
    forest = { 0.40, 0.85, 0.35 }, marsh = { 0.45, 0.75, 0.55 }, wasteland = { 0.80, 0.62, 0.38 },
    desert = { 1.00, 0.86, 0.45 }, snowy = { 0.75, 0.90, 1.00 }, mountain = { 0.72, 0.72, 0.78 },
    haunted = { 0.72, 0.52, 0.95 }, cavern = { 0.66, 0.58, 0.50 }, city = { 1.00, 0.82, 0.00 },
    volcanic = { 1.00, 0.42, 0.20 },
}

local GAME_FONTS = {
    { "Friz Quadrata", "Fonts\\FRIZQT__.TTF" },
    { "Arial Narrow", "Fonts\\ARIALN.TTF" },
    { "Morpheus", "Fonts\\MORPHEUS.TTF" },
    { "Skurri", "Fonts\\SKURRI.TTF" },
}

local function Media()
    if not LibStub then return nil end
    local ok, lib = pcall(LibStub, "LibSharedMedia-3.0", true)
    if ok then return lib end
end

-- the game's fonts, plus any SharedMedia fonts you have
function ns.BiomeFonts()
    local out, seen = {}, {}
    for _, f in ipairs(GAME_FONTS) do
        out[#out + 1] = { value = f[1], label = f[1] }
        seen[f[1]] = true
    end
    local lsm = Media()
    if lsm and lsm.List then
        local ok, list = pcall(lsm.List, lsm, "font")
        if ok and type(list) == "table" then
            for _, name in ipairs(list) do
                if not seen[name] then out[#out + 1] = { value = name, label = name }; seen[name] = true end
            end
        end
    end
    return out
end

local function FontFile(name)
    for _, f in ipairs(GAME_FONTS) do if f[1] == name then return f[2] end end
    local lsm = Media()
    if lsm and lsm.Fetch then
        local ok, path = pcall(lsm.Fetch, lsm, "font", name, true)
        if ok and type(path) == "string" then return path end
    end
    return GAME_FONTS[1][2]
end

local function Hex(c)
    return ("|cff%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
end

-- "Biome: Forest, Mountain", coloured to the settings
function ns.BiomeLine(db, biomes)
    local parts = {}
    local one = db.biomeColours == "one colour" and Hex(db.biomeColour or { 1, 1, 1 })
    for _, b in ipairs(biomes or {}) do
        local name = db.biomeNames == "full" and ns.BIOME_NAMES[b] or SHORT[b] or b
        parts[#parts + 1] = (one or Hex(ns.BIOME_COLOURS[b] or { 1, 1, 1 })) .. name .. "|r"
    end
    local label = db.biomeLabel and ((one or "|cffe6e6e6") .. "Biome:|r ") or ""
    -- from one guide only, not the game's data yet
    local reported = type(biomes) == "table" and biomes.reported and " |cff999999(reported)|r" or ""
    return label .. table.concat(parts, ", ") .. reported
end

local SAMPLE = { "forest", "mountain" }

function ns.BiomeText(opts)
    local db = opts.db
    for k, v in pairs(ns.BIOME_TEXT_DEFAULTS) do
        if db[k] == nil then
            if type(v) == "table" then db[k] = { v[1], v[2], v[3] } else db[k] = v end
        end
    end
    -- "not known yet" was off by default at first (Buff Notice 2.5.0); on now, once, so the
    -- area's name shows in the new raids. A later choice of yours is kept.
    if not db.biomeUnknownOn then db.biomeUnknown = true; db.biomeUnknownOn = true end

    local self = {}
    local moving, testing = false, false

    local f = CreateFrame("Button", opts.name, UIParent)
    f:SetSize(160, 20)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    f.bg:SetColorTexture(0.1, 0.4, 0.8, 0.35)
    f.bg:Hide()
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.text:SetPoint("CENTER")
    self.frame = f

    local function Place()
        f:ClearAllPoints()
        local p = db.biomePoint
        if type(p) == "table" and p[1] then
            f:SetPoint(p[1], UIParent, p[2] or p[1], p[3] or 0, p[4] or 0)
        else
            f:SetPoint("TOP", UIParent, "TOP", 0, -120)  -- top of the screen, clear of the minimap
        end
    end

    f:SetScript("OnDragStart", function() if moving then f:StartMoving() end end)
    f:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local point, _, rel, x, y = f:GetPoint()
        db.biomePoint = { point, rel, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
    end)
    f:SetScript("OnEnter", function()
        if not opts.tooltip or not GameTooltip then return end
        GameTooltip:SetOwner(f, "ANCHOR_BOTTOM")
        local biomes, place = ns.BiomesHere()
        opts.tooltip(GameTooltip, biomes, place)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

    local styled
    local function Style()
        local key = table.concat({ tostring(db.biomeFont), tostring(db.biomeSize), tostring(db.biomeOutline), tostring(db.biomeAlign) }, "|")
        if key == styled then return end
        styled = key
        local flags = (db.biomeOutline == "thick" and "THICKOUTLINE") or (db.biomeOutline == "outline" and "OUTLINE") or ""
        if f.text:SetFont(FontFile(db.biomeFont), db.biomeSize or 14, flags) == false then
            f.text:SetFont(GAME_FONTS[1][2], db.biomeSize or 14, flags)  -- a font file that's gone
        end
        local align = (db.biomeAlign == "left" and "LEFT") or (db.biomeAlign == "right" and "RIGHT") or "CENTER"
        f.text:ClearAllPoints()
        f.text:SetPoint(align)
        f.text:SetJustifyH(align)
    end
    self.Style = function() styled = nil; Style() end

    local function InCombat()
        return InCombatLockdown and InCombatLockdown() or false
    end

    function self:Update()
        Style()
        local on = db.biomeShow and (not opts.enabled or opts.enabled())
        if not on and not moving and not testing then f:Hide(); return end
        local biomes, place = ns.BiomesHere()
        if testing or moving then biomes = biomes or SAMPLE end
        local lines = {}
        if biomes then
            lines[1] = ns.BiomeLine(db, biomes)
        elseif db.biomeUnknown then
            lines[1] = (db.biomeLabel and "|cffe6e6e6Biome:|r " or "") .. "|cff999999not known yet"
                .. ((place and place ~= "") and (" (" .. place .. ")") or "") .. "|r"
        end
        if opts.extraLines then
            local extra = (testing and opts.testLines) or opts.extraLines(biomes, place) or {}
            for _, l in ipairs(extra) do lines[#lines + 1] = l end
        end
        if moving then lines[#lines + 1] = "|cff99ccffdrag me, then Lock|r" end
        if #lines == 0 or (not db.biomeCombat and InCombat() and not moving and not testing) then
            f:Hide(); return
        end
        f.text:SetText(table.concat(lines, "\n"))
        local w, h = f.text:GetStringWidth(), f.text:GetStringHeight()
        if type(w) ~= "number" then w = 160 end
        if type(h) ~= "number" then h = 20 end
        f:SetSize(math.max(60, w + 12), math.max(16, h + 6))
        f.bg:SetShown(moving)
        f:EnableMouse(moving or opts.tooltip ~= nil)
        f:Show()
    end

    function self:SetMoving(on)
        moving = on and true or false
        self:Update()
    end
    function self:SetTest(on)
        testing = on and true or false
        self:Update()
    end
    function self:IsMoving() return moving end
    function self:IsTesting() return testing end
    function self:Reset()
        db.biomePoint = nil
        Place()
        self:Update()
    end

    function self:PickColour()
        if not (ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow) then
            if opts.print then opts.print("the colour picker isn't available here.") end
            return
        end
        local r, g, b = unpack(db.biomeColour)
        ColorPickerFrame:SetupColorPickerAndShow({
            r = r, g = g, b = b, hasOpacity = false,
            swatchFunc = function()
                local nr, ng, nb = ColorPickerFrame:GetColorRGB()
                db.biomeColour = { nr, ng, nb }
                db.biomeColours = "one colour"
                self:Update()
                if ns.RefreshOptions then ns.RefreshOptions() end
            end,
            cancelFunc = function(prev)
                if prev then db.biomeColour = { prev.r, prev.g, prev.b } end
                self:Update()
                if ns.RefreshOptions then ns.RefreshOptions() end
            end,
        })
    end

    Place()

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
                         "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    for _, e in ipairs(opts.events or {}) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", function() self:Update() end)

    self:Update()
    return self
end

-- the settings page controls for the line (the caller adds its own headers and notes).
-- part: "show" (what's on it), "look" (font, size, colour...), "place" (move, reset, test);
-- nil for all of them in that order.
function ns.BiomeTextControls(text, part)
    local show = {
        { type = "check", key = "biomeShow", label = "Show the biome you're in" },
        { type = "check", key = "biomeUnknown", label = "Where the biome isn't known yet, say so, with the area's name" },
        { type = "check", key = "biomeCombat", label = "Keep it on screen in combat" },
    }
    local look = {
        { type = "dropdown", key = "biomeFont", label = "Font", options = function() return ns.BiomeFonts() end },
        { type = "range", key = "biomeSize", label = "Text size", min = 8, max = 36, step = 1 },
        { type = "choice", key = "biomeOutline", label = "Outline", values = { "none", "outline", "thick" } },
        { type = "choice", key = "biomeColours", label = "Colour", values = { "each biome", "one colour" } },
        { type = "button", label = "Pick a colour", func = function() text:PickColour() end },
        { type = "choice", key = "biomeNames", label = "Biome names", values = { "short", "full" } },
        { type = "check", key = "biomeLabel", label = "Start the line with \"Biome:\"" },
        { type = "choice", key = "biomeAlign", label = "Line up text", values = { "left", "center", "right" } },
    }
    local place = {
        { type = "button", label = "Move the text",
          dynamicLabel = function() return text:IsMoving() and "Lock the text" or "Move the text" end,
          func = function() text:SetMoving(not text:IsMoving()) end },
        { type = "button", label = "Reset position", func = function() text:Reset() end },
        { type = "button", label = "Test",
          dynamicLabel = function() return text:IsTesting() and "Stop the test" or "Test" end,
          func = function() text:SetTest(not text:IsTesting()) end },
    }
    local items = {
        { type = "check", key = "biomeGlow", label = "Glow on items boosted where you are (bags, bank and character window)" },
        { type = "check", key = "biomeTip", label = "Say on a biome item's tooltip whether its bonus is active here" },
    }
    if part == "show" then return show elseif part == "look" then return look elseif part == "place" then return place
    elseif part == "items" then return items end
    local all = {}
    for _, list in ipairs({ show, items, look, place }) do for _, c in ipairs(list) do all[#all + 1] = c end end
    return all
end

---------------------------------------------------------------------------
-- Boosted items: a glow on their slots (bags, bank, character window) and a line on their tooltip
---------------------------------------------------------------------------
-- local glow = ns.BiomeGlow({
--     db = db,                 -- biomeGlow and biomeTip live here
--     key = "WhatBiome",       -- names this addon's glow textures, so two addons never share one
--     enabled = function() return true end,  -- extra condition (What Biome: Buff Notice isn't doing it)
-- })
-- glow:Hook()     hook the game's bags, bank, character window and tooltips (safe to call again)
-- glow:Refresh()  redo every slot on screen, after a zone change or a setting
-- It draws its own textures on the game's item buttons: nothing secure is touched, so it's
-- safe in combat.

local SLOT_NAMES = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands",
                     "Waist", "Legs", "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1",
                     "MainHand", "SecondaryHand", "Ranged", "Ammo" }
local pulsing = {}   -- glows on screen: one driver pulses them all together
local pulser

local function Pulse()
    if pulser then pulser:Show() return end
    pulser = CreateFrame("Frame")
    local t = 0
    pulser:SetScript("OnUpdate", function(self, elapsed)
        t = t + elapsed
        local a = 0.65 + 0.35 * math.sin(t * 4)
        local any = false
        for parts in pairs(pulsing) do
            any = true
            for _, tex in ipairs(parts) do tex:SetAlpha(a) end
        end
        if not any then self:Hide() end
    end)
end

-- a soft green glow and a bright green edge, drawn on the button the first time it's needed
local function GlowParts(button, key)
    local parts = rawget(button, key)
    if parts then return parts end
    parts = {}
    local glow = button:CreateTexture(nil, "OVERLAY", nil, 6)
    if not (glow.SetAtlas and glow:SetAtlas("bags-glow-green")) then glow:SetColorTexture(0.25, 1, 0.25, 0.3) end
    glow:SetAllPoints(button)
    glow:SetBlendMode("ADD")
    parts[1] = glow
    local edges = {
        { "TOPLEFT", -1, 1, "TOPRIGHT", 1, 1, "h" }, { "BOTTOMLEFT", -1, -1, "BOTTOMRIGHT", 1, -1, "h" },
        { "TOPLEFT", -1, 1, "BOTTOMLEFT", -1, -1, "w" }, { "TOPRIGHT", 1, 1, "BOTTOMRIGHT", 1, -1, "w" },
    }
    for _, e in ipairs(edges) do
        local line = button:CreateTexture(nil, "OVERLAY", nil, 7)
        line:SetColorTexture(0.25, 1, 0.25, 1)
        line:SetPoint(e[1], button, e[1], e[2], e[3])
        line:SetPoint(e[4], button, e[4], e[5], e[6])
        if e[7] == "h" then line:SetHeight(2) else line:SetWidth(2) end
        parts[#parts + 1] = line
    end
    button[key] = parts
    return parts
end

local function SetGlow(button, key, on)
    if type(button) ~= "table" then return end
    local parts = rawget(button, key)
    if on then
        parts = parts or GlowParts(button, key)
        for _, tex in ipairs(parts) do tex:Show() end
        pulsing[parts] = true
        Pulse()
    elseif parts then
        for _, tex in ipairs(parts) do tex:Hide() end
        pulsing[parts] = nil
    end
end

function ns.BiomeGlow(opts)
    local db, key = opts.db, "biomeGlow" .. (opts.key or "")
    for _, k in ipairs({ "biomeGlow", "biomeTip", "biomeNames" }) do
        if db[k] == nil then db[k] = ns.BIOME_TEXT_DEFAULTS[k] end
    end
    local g, hooked = { key = key }, {}
    local function active(setting) return db[setting] and (not opts.enabled or opts.enabled()) and true or false end

    local function Mark(button, id)
        local on = false
        if active("biomeGlow") and id then
            local ok, boosted = pcall(ns.BoostedHere, id)
            on = ok and boosted
        end
        SetGlow(button, key, on)
    end
    g.Mark = Mark

    local function BagItems(frame)
        if not (frame and frame.EnumerateValidItems) then return end
        local itemAt = C_Container and C_Container.GetContainerItemID
        for _, b in frame:EnumerateValidItems() do
            local id
            if itemAt and b.GetBagID and b.GetID then
                local ok, v = pcall(itemAt, b:GetBagID(), b:GetID())
                if ok then id = v end
            end
            Mark(b, id)
        end
    end
    local function BankItem(b) Mark(b, b and b.itemInfo and b.itemInfo.itemID) end
    local function SlotItem(b)
        local id
        if b and b.GetID and GetInventoryItemID then
            local ok, v = pcall(GetInventoryItemID, "player", b:GetID())
            if ok then id = v end
        end
        Mark(b, id)
    end

    -- the tooltip line: active here (green), or where it would be (grey)
    local function TipLine(tt, data)
        if not active("biomeTip") or not tt or not tt.AddLine then return end
        local id = data and data.id
        local boosted, info, biomes = ns.BoostedHere(id)
        if not info then return end
        local kind = info.biomes and "Biome" or "Zone"
        if boosted then
            local reported = info.biomes and type(biomes) == "table" and biomes.reported
            tt:AddLine(kind .. " bonus active here" .. (reported and " (reported)" or ""), 0.25, 1, 0.25)
        else
            local where = {}
            for _, b in ipairs(info.biomes or {}) do where[#where + 1] = ns.BIOME_NAMES[b] or b end
            for _, p in ipairs(info.places or {}) do where[#where + 1] = p end
            tt:AddLine(kind .. " bonus in " .. table.concat(where, ", "), 0.6, 0.6, 0.6, true)
        end
    end

    local function HookOnce(name, target, method, fn)
        if hooked[name] or not target then return end
        if type(target) == "table" and type(target[method]) ~= "function" then return end
        hooked[name] = true
        if type(target) == "table" then
            hooksecurefunc(target, method, function(...) pcall(fn, ...) end)
        else
            hooksecurefunc(target, function(...) pcall(fn, ...) end)
        end
    end

    function g:Hook()
        if not hooksecurefunc then return end
        local frames = ContainerFrameContainer and ContainerFrameContainer.ContainerFrames
        if type(frames) == "table" then
            for i, f in ipairs(frames) do HookOnce("bag" .. i, f, "UpdateItems", BagItems) end
        end
        HookOnce("combined", ContainerFrameCombinedBags, "UpdateItems", BagItems)
        -- the bank's buttons come from a pool when it opens; Camelot's Refresh calls this one
        HookOnce("bank", BankPanelItemButtonMixin, "Refresh", BankItem)
        if type(PaperDollItemSlotButton_Update) == "function" then
            HookOnce("character", "PaperDollItemSlotButton_Update", nil, SlotItem)
        end
        if not hooked.tip and TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
            and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
            hooked.tip = true
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data) pcall(TipLine, tt, data) end)
        end
    end

    function g:Refresh()
        if ContainerFrameUtil_EnumerateContainerFrames then
            local ok, iter, state, start = pcall(ContainerFrameUtil_EnumerateContainerFrames)
            if ok and iter then
                for _, f in iter, state, start do
                    if f.IsShown and f:IsShown() then BagItems(f) end
                end
            end
        end
        local pool = BankPanel and BankPanel.itemButtonPool
        if pool and pool.EnumerateActive and BankPanel:IsShown() then
            for b in pool:EnumerateActive() do BankItem(b) end
        end
        for _, slot in ipairs(SLOT_NAMES) do
            local b = _G["Character" .. slot .. "Slot"]
            if b then SlotItem(b) end
        end
    end

    -- where you are decides what's boosted: redo the slots on screen when that changes
    local ev = CreateFrame("Frame")
    local waiting = false
    local function Soon()
        if waiting then return end
        if C_Timer and C_Timer.After then
            waiting = true
            C_Timer.After(0.2, function() waiting = false; g:Refresh() end)
        else
            g:Refresh()
        end
    end
    for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
                         "ZONE_CHANGED_NEW_AREA", "GET_ITEM_INFO_RECEIVED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then g:Hook() end
        if event == "GET_ITEM_INFO_RECEIVED" then Soon() else g:Refresh() end
    end)
    g:Hook()
    return g
end
