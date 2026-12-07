-- Party CC: the CC's icon and time left on each party member's own frame, with a red
-- edge when it's the healer. Works with the game's party frames (the classic ones or the
-- raid-style ones); it finds the frame showing each party unit and sits on top of it.
-- Only a picture on top: it never moves or changes the frames themselves, so it's fine in
-- combat.

local _, ns = ...

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function UnitOf(f)
    if type(f) ~= "table" then return nil end
    local u = rawget(f, "unit") or (f.GetAttribute and f:GetAttribute("unit"))
    if type(u) == "string" and not IsSecret(u) then return u end
end

-- every frame the game uses for party members (the ones that exist on this client)
local function Candidates()
    local out = {}
    for i = 1, 4 do
        out[#out + 1] = _G["PartyMemberFrame" .. i]
        if PartyFrame and PartyFrame["MemberFrame" .. i] then out[#out + 1] = PartyFrame["MemberFrame" .. i] end
        out[#out + 1] = _G["CompactPartyFrameMember" .. i]
    end
    for i = 1, 5 do out[#out + 1] = _G["CompactPartyFrameMember" .. i] end
    return out
end

-- the visible frame for a unit, if there is one
local function FrameFor(unit)
    for _, f in ipairs(Candidates()) do
        if f and UnitOf(f) == unit and f.IsVisible and f:IsVisible() then return f end
    end
end
ns.FrameFor = FrameFor

local marks = {}
ns.frameMarks = marks

local function Mark(unit)
    if marks[unit] then return marks[unit] end
    local m = CreateFrame("Frame", nil, UIParent)
    m:SetFrameStrata("HIGH")
    m:SetSize(28, 28)
    m.edge = m:CreateTexture(nil, "BACKGROUND")
    m.edge:SetPoint("TOPLEFT", -2, 2)
    m.edge:SetPoint("BOTTOMRIGHT", 2, -2)
    m.icon = m:CreateTexture(nil, "ARTWORK")
    m.icon:SetAllPoints()
    m.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    m.timer = m:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    m.timer:SetPoint("CENTER", 0, 0)
    m:Hide()
    marks[unit] = m
    return m
end

-- source: [unit] = what's on them; testing: the test's made-up party
function ns.DrawFrameIcons(source, testing, healerUnit)
    local db = ns.db
    local on = db and db.onFrames
    local seen = {}
    if on then
        for unit, cc in pairs(source) do
            if unit ~= "player" and type(cc) == "table" then
                local f = FrameFor(unit)
                -- testing on your own: no party frames, so the healer's sample goes on yours
                if not f and testing and cc.healer and PlayerFrame and PlayerFrame.IsVisible and PlayerFrame:IsVisible() then
                    f = PlayerFrame
                end
                if f then
                    local m = Mark(unit)
                    -- over the portrait on the classic frames, in the middle on the raid-style ones
                    local p = f.portrait or f.Portrait
                    local at = (type(p) == "table" and p.GetObjectType and p:IsShown()) and p or f
                    local h = at.GetHeight and at:GetHeight() or 40
                    local size = math.max(18, math.min(36, (at == f) and (h - 8) or h * 0.8))
                    m:SetSize(size, size)
                    m:ClearAllPoints()
                    m:SetPoint("CENTER", at, "CENTER", 0, 0)
                    m:SetFrameLevel((f:GetFrameLevel() or 1) + 20)
                    if ns.SetIcon then ns.SetIcon(m.icon, cc.icon, cc.kind) end
                    m.timer:SetText(ns.TimeLeft and ns.TimeLeft(cc.expires) or "")
                    if unit == healerUnit or cc.healer then
                        m.edge:SetColorTexture(1, 0.2, 0.2, 1)
                    else
                        m.edge:SetColorTexture(0, 0, 0, 0.8)
                    end
                    m:Show()
                    seen[unit] = true
                end
            end
        end
    end
    for unit, m in pairs(marks) do
        if not seen[unit] then m:Hide() end
    end
end
