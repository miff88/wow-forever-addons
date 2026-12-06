-- Proc City: how a new proc gets your attention.
--   * a sound of your choice: the game's own, or any sound from SharedMedia packs you have
--     installed (LibSharedMedia-3.0, which BigWigs, WeakAuras and SharedMedia bring), for
--     procs and for the Overpower dodge separately
--   * optional big text across the middle of the screen ("OVERPOWER!"), sized and placed
--     where you like

local _, ns = ...

local GAME_SOUNDS = {
    { value = "whisper", label = "Whisper",        kit = "TELL_MESSAGE",                 id = 3081 },
    { value = "raid",    label = "Raid warning",   kit = "RAID_WARNING",                 id = 8959 },
    { value = "ready",   label = "Ready check",    kit = "READY_CHECK",                  id = 8960 },
    { value = "alarm",   label = "Alarm clock",    kit = "ALARM_CLOCK_WARNING_3",        id = 12889 },
    { value = "boss",    label = "Boss whisper",   kit = "UI_RAID_BOSS_WHISPER_WARNING", id = 37666 },
    { value = "queue",   label = "Queue pop",      kit = "PVP_THROUGH_QUEUE",            id = 8459 },
    { value = "ping",    label = "Map ping",       kit = "MAP_PING",                     id = 3175 },
    { value = "epic",    label = "Epic loot",      kit = "UI_EPICLOOT_TOAST",            id = 31578 },
}

local function LSM()
    if not LibStub then return nil end
    local ok, lib = pcall(LibStub, "LibSharedMedia-3.0", true)
    if ok then return lib end
end

-- every sound you can pick: the game's, then SharedMedia's (as "lsm:<name>")
function ns.SoundChoices()
    local out = {}
    for _, s in ipairs(GAME_SOUNDS) do out[#out + 1] = { value = s.value, label = s.label } end
    local lib = LSM()
    if lib and lib.List then
        local ok, list = pcall(lib.List, lib, "sound")
        if ok and type(list) == "table" then
            for _, name in ipairs(list) do
                if name ~= "None" then
                    out[#out + 1] = { value = "lsm:" .. name, label = "|cff999999SharedMedia:|r " .. name }
                end
            end
        end
    end
    return out
end

function ns.PlaySoundChoice(choice)
    if type(choice) == "string" and choice:sub(1, 4) == "lsm:" then
        local lib = LSM()
        if lib and lib.Fetch and PlaySoundFile then
            local ok, file = pcall(lib.Fetch, lib, "sound", choice:sub(5), true)
            if ok and file then pcall(PlaySoundFile, file, "Master") return end
        end
        choice = "whisper" -- that pack isn't installed any more
    end
    for _, s in ipairs(GAME_SOUNDS) do
        if s.value == choice then
            local id = SOUNDKIT and SOUNDKIT[s.kit] or s.id
            if PlaySound then pcall(PlaySound, id, "Master") end
            return
        end
    end
    if PlaySound then pcall(PlaySound, SOUNDKIT and SOUNDKIT.TELL_MESSAGE or 3081, "Master") end
end

---------------------------------------------------------------------------
-- Big text across the screen
---------------------------------------------------------------------------
local big = CreateFrame("Frame", "ProcCityBigText", UIParent)
big:SetSize(600, 80)
big:SetFrameStrata("HIGH")
big:SetMovable(true)
big:SetClampedToScreen(true)
big:EnableMouse(false)
if big.RegisterForDrag then big:RegisterForDrag("LeftButton") end
big:Hide()
big.text = big:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
big.text:SetPoint("CENTER")
big.text:SetTextColor(1, 0.82, 0)
big.text:SetShadowColor(0, 0, 0, 1)
big.text:SetShadowOffset(2, -2)
big.box = big:CreateTexture(nil, "BACKGROUND")
big.box:SetAllPoints()
big.box:SetColorTexture(1, 0.5, 0, 0.25)
big.box:Hide()
ns.bigText = big

big.anim = big:CreateAnimationGroup()
do
    local grow = big.anim:CreateAnimation("Scale")
    if grow.SetScaleFrom then grow:SetScaleFrom(1.5, 1.5); grow:SetScaleTo(1, 1) else grow:SetFromScale(1.5, 1.5); grow:SetToScale(1, 1) end
    grow:SetDuration(0.15)
    grow:SetSmoothing("OUT")
    local hold = big.anim:CreateAnimation("Alpha")
    hold:SetFromAlpha(1); hold:SetToAlpha(1)
    hold:SetDuration(1.1)
    hold:SetOrder(2)
    local fade = big.anim:CreateAnimation("Alpha")
    fade:SetFromAlpha(1); fade:SetToAlpha(0)
    fade:SetDuration(0.4)
    fade:SetOrder(3)
end
big.anim:SetScript("OnFinished", function() if not big.moving then big:Hide() end end)

function ns.PlaceBigText()
    local db = ns.db
    if not db then return end
    big:ClearAllPoints()
    local p = db.bigPos
    if p then big:SetPoint(p[1], UIParent, p[2], p[3], p[4])
    else big:SetPoint("CENTER", UIParent, "CENTER", 0, 180) end
    local font, _, flags = big.text:GetFont()
    if font then pcall(big.text.SetFont, big.text, font, db.bigSize or 36, "OUTLINE") end
end

big:SetScript("OnDragStart", function(self) if self.moving then self:StartMoving() end end)
big:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, rp, x, y = self:GetPoint()
    ns.db.bigPos = { p, rp, x, y }
end)

-- "OVERPOWER!" for a moment
function ns.ShowBigText(name)
    local db = ns.db
    if not (db and db.bigText) or big.moving then return end
    big.text:SetText((name or ""):upper() .. "!")
    big:SetAlpha(1)
    big:Show()
    big.anim:Stop()
    big.anim:Play()
end

-- shown and draggable while you move the icons
function ns.SetBigTextMoving(on)
    local db = ns.db
    big.moving = on and db and db.bigText or false
    big:EnableMouse(big.moving and true or false)
    big.box:SetShown(big.moving and true or false)
    if big.moving then
        big.anim:Stop()
        big.text:SetText("PROC TEXT")
        big:SetAlpha(1)
        big:Show()
    else
        big:Hide()
    end
end
