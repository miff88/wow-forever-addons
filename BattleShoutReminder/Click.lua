-- Buff Notice: click an icon to cast the buff that's missing or running out (or to use
-- your Cozy Sleeping Bag). Out of combat only: the game doesn't let addons set up or move
-- clickable spell buttons during a fight, so they hide when combat starts and come back
-- after it.
--
-- The buttons are the game's own secure action buttons, kept over the icons. Which spell:
-- the version of the buff you last had (Mage Armor rather than Frost Armor, the Aspect you
-- use), or the first one you know. Poisons, food and flasks aren't clickable (which item
-- is up to you), and nor is the blue "party members missing it" icon.

local _, ns = ...

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function Busy()
    return InCombatLockdown and InCombatLockdown()
end

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, id)
        if ok and not IsSecret(name) and name then return name end
    end
end

-- do you know this spell? (the buff you last had may have come from someone else: another
-- paladin's Blessing of Kings, a mage's Arcane Brilliance)
local function KnowsName(name)
    if not name then return false end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, name)
        if ok then return info ~= nil end
    end
    if GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, name)
        if ok then return n ~= nil end
    end
    return true
end
ns.KnowsSpellName = KnowsName

-- what clicking this icon does: "spell", name / "item", name / nil
local function ActionFor(s)
    local b = s.b
    if not b or s.kind == "party" then return nil end
    if b.raid then
        local item = ns.CarriedItem and ns.CarriedItem(b)
        if not item then return nil end
        -- a stone or oil goes on the main-hand weapon
        if b.weaponItem then
            return "macro", "/use " .. item .. "\n/use " .. (b.weaponItem == "off" and 17 or 16)
        end
        -- a Juju goes on your target: use it on yourself
        if b.onSelf then return "macro", "/use [@player] " .. item end
        return "item", item
    end
    if b.levelling or b.consumable then
        if b.itemName then return "item", b.itemName end
        return nil
    end
    if b.key == "poisonMain" or b.key == "poisonOff" then return nil end
    local db = ns.db
    local last = db and db.lastCast and db.lastCast[b.key]
    if last and KnowsName(last) then return "spell", last end
    if ns.KnowsBuff then
        local known, id = ns.KnowsBuff(b)
        if known and id then return "spell", SpellName(id) or (b.realNames and b.realNames[1]) end
    end
    return "spell", b.realNames and b.realNames[1]
end
ns.ClickActionFor = ActionFor

local buttons = {}
ns.clickButtons = buttons

local function Button(i)
    if buttons[i] then return buttons[i] end
    if Busy() then return nil end
    local ok, b = pcall(CreateFrame, "Button", "BuffNoticeClick" .. i, UIParent,
        "SecureActionButtonTemplate, SecureHandlerStateTemplate")
    if not ok or not b then return nil end
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetFrameStrata(ns.Strata and ns.Strata() or "LOW")
    b:SetFrameLevel(50)
    b:Hide()
    -- hide in combat (secure code, so it works while the game locks things down), and
    -- come back afterwards if it's still wanted
    if RegisterStateDriver and b.SetAttribute then
        b:SetAttribute("_onstate-combat", [[
            if newstate == "1" then self:Hide() elseif self:GetAttribute("wanted") then self:Show() end
        ]])
        pcall(RegisterStateDriver, b, "combat", "[combat] 1; 0")
    end
    b:SetScript("OnEnter", function(self)
        if not GameTooltip or not self.what then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        if self.kind == "macro" then
            local onSelf = self.what:match("^/use %[@player%] (.+)$")
            GameTooltip:SetText(onSelf or self.what:match("^/use ([^\n]+)") or self.what)
            GameTooltip:AddLine(onSelf and "Click to use it on yourself"
                or self.what:find("/use 17", 1, true) and "Click to put it on your off-hand weapon"
                or "Click to put it on your main-hand weapon", 0.6, 0.8, 1)
        else
            GameTooltip:SetText(self.what)
            GameTooltip:AddLine(self.kind == "item" and "Click to use it" or "Click to cast it", 0.6, 0.8, 1)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    buttons[i] = b
    return b
end

local function Place(btn, icon)
    local x, y = icon:GetCenter()
    local w, h = icon:GetWidth(), icon:GetHeight()
    if not (x and y and w and h) then return false end
    local s = icon:GetEffectiveScale() / UIParent:GetEffectiveScale()
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * s, y * s)
    -- same layer as the icons, so a window covering them covers the button too
    local strata = ns.Strata and ns.Strata() or "LOW"
    if btn:GetFrameStrata() ~= strata then btn:SetFrameStrata(strata); btn:SetFrameLevel(50) end
    btn:SetSize(w * s, h * s)
    return true
end

local pending = false

-- after Buff Notice draws its icons: put a button over each one you can click
function ns.AfterDraw(shows, icons)
    if Busy() then pending = true return end
    pending = false
    local db = ns.db
    local on = db and db.click and not ns.IsMoving()
    local n = math.max(#shows, #buttons)
    for i = 1, n do
        local s = shows[i]
        local kind, what
        if on and s and icons[i] and icons[i]:IsShown() then kind, what = ActionFor(s) end
        local btn = (kind and what) and Button(i) or buttons[i]
        if btn then
            if kind and what and Place(btn, icons[i]) then
                btn:SetAttribute("type", kind)
                for _, k in ipairs({ "spell", "item", "macrotext" }) do btn:SetAttribute(k, nil) end
                btn:SetAttribute(kind == "macro" and "macrotext" or kind, what)
                btn:SetAttribute("unit", kind == "spell" and "player" or nil)
                btn:SetAttribute("wanted", true)
                btn.kind, btn.what = kind, what
                btn:Show()
            else
                btn:SetAttribute("wanted", false)
                btn:SetAttribute("type", nil)
                btn.kind, btn.what = nil, nil
                btn:Hide()
            end
        end
    end
end

-- anything left to do once the fight's over
local ev = CreateFrame("Frame")
pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
ev:SetScript("OnEvent", function()
    if pending and ns.Update then ns.Update() end
end)
