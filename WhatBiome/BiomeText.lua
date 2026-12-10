-- WoW Forever biomes: a line of text saying which biome you're in, movable, with your choice
-- of font, size, outline and colour. Shared by Buff Notice and What Biome (one copy in the
-- repo's shared folder, copied into each addon). Needs Biomes.lua loaded first.
--
-- local text = ns.BiomeText({
--     db = db,                       -- saved settings; the biome* keys below live here
--     name = "WhatBiomeText",        -- global frame name
--     enabled = function() return true end,  -- extra condition (Buff Notice: What Biome isn't loaded)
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
    if part == "show" then return show elseif part == "look" then return look elseif part == "place" then return place end
    local all = {}
    for _, list in ipairs({ show, look, place }) do for _, c in ipairs(list) do all[#all + 1] = c end end
    return all
end
