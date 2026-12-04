-- Buff Notice: in Scholomance and Stratholme, a reminder to wear an Argent Dawn trinket
-- (the Argent Dawn Commission, or the Seal or Rune of the Dawn from "The Active Agent"),
-- so undead drop Scourgestones. In any other dungeon or raid, a warning that one is still
-- on. Each is a box you can dismiss, with a button to swap: put the Argent Dawn trinket
-- on, or put back the trinket it replaced. Once a visit, never in combat, and it goes away
-- by itself when the swap's done.

local _, ns = ...

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

-- best first: the quest's Seal or Rune also counts as the Commission
local TRINKETS = {
    { id = 13209, name = "Seal of the Dawn" },
    { id = 19812, name = "Rune of the Dawn" },
    { id = 12846, name = "Argent Dawn Commission" },
}
local BY_ID, BY_NAME = {}, {}
for _, t in ipairs(TRINKETS) do BY_ID[t.id] = t; BY_NAME[t.name:lower()] = t end
ns.ARGENT_TRINKETS = TRINKETS

local PLACES = { "scholomance", "stratholme" }
local TRINKET_SLOTS = { 13, 14 }
local SLOT_TO_FILL = 14 -- the bottom trinket

local function ItemName(id)
    local get = (C_Item and C_Item.GetItemNameByID) or (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not get then return nil end
    local ok, name = pcall(get, id)
    if ok and type(name) == "string" and not IsSecret(name) then return name end
end

local function SlotItem(slot)
    if not GetInventoryItemID then return nil end
    local ok, id = pcall(GetInventoryItemID, "player", slot)
    if ok and id and not IsSecret(id) then return id end
end

-- the slot and trinket if you're wearing one of them, else nil
local function Wearing()
    for _, slot in ipairs(TRINKET_SLOTS) do
        local id = SlotItem(slot)
        if id then
            if BY_ID[id] then return slot, BY_ID[id] end
            local name = ItemName(id)
            if name and BY_NAME[name:lower()] then return slot, BY_NAME[name:lower()] end -- Forever may use new IDs
        end
    end
end
ns.WearingArgent = Wearing

local function Count(id)
    local get = (C_Item and C_Item.GetItemCount) or GetItemCount
    if not get then return 0 end
    local ok, n = pcall(get, id)
    if ok and type(n) == "number" and not IsSecret(n) then return n end
    return 0
end

-- the best one in your bags, or nil
local function InBags()
    for _, t in ipairs(TRINKETS) do
        if Count(t.id) > 0 then return t end
    end
end
ns.ArgentInBags = InBags

-- the dungeon or raid you're in (as the game names it) and whether it's Scholomance or
-- Stratholme; nil outside dungeons and raids
local function Where()
    if not GetInstanceInfo then return nil end
    local ok, name, kind = pcall(GetInstanceInfo)
    if not ok or IsSecret(name) or type(name) ~= "string" then return nil end
    if kind ~= "party" and kind ~= "raid" then return nil end
    local low = name:lower()
    for _, place in ipairs(PLACES) do
        if low:sub(1, #place) == place then return name, true end -- "Stratholme - Service Gate" too
    end
    return name, false
end
ns.ArgentPlace = Where

---------------------------------------------------------------------------
-- The boxes
---------------------------------------------------------------------------
local POPUP_ON, POPUP_OFF = "BUFFNOTICE_ARGENT_ON", "BUFFNOTICE_ARGENT_OFF"
local remindedFor     -- the dungeon you've been reminded about (or dismissed) this visit
local offer           -- what the open box's button would put on: { id, name }

local function Busy()
    return InCombatLockdown and InCombatLockdown()
end

local function EquipInto(id, slot)
    local equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
    if equip and not Busy() then pcall(equip, id, slot) end
end

-- put the Argent Dawn trinket on, remembering what it replaces
local function PutOn()
    local t = offer
    if not t then return end
    local db = ns.db
    local was = SlotItem(SLOT_TO_FILL)
    if db and was and not BY_ID[was] then db.argentSwapped = was end
    EquipInto(t.id, SLOT_TO_FILL)
end
ns.PutOnArgent = PutOn

-- put back the trinket it replaced
local function PutBack()
    local slot = Wearing()
    if offer and slot then EquipInto(offer.id, slot) end
end
ns.PutBackTrinket = PutBack

local function OnMessage(place, t)
    if t then
        return ("You're in %s without an Argent Dawn trinket on, so undead won't drop Scourgestones.\n\n"
            .. "Put on your %s? It replaces your bottom trinket."):format(place, t.name)
    end
    return ("You're in %s without an Argent Dawn trinket on, so undead won't drop Scourgestones.\n\n"
        .. "There isn't an Argent Dawn Commission, Seal of the Dawn or Rune of the Dawn in your bags."):format(place)
end
ns.ArgentMessage = OnMessage

local function OffMessage(place, worn, back)
    if back then
        return ("You're in %s with your %s still on. It only helps in Scholomance, Stratholme and the Plaguelands.\n\n"
            .. "Put your %s back on?"):format(place, worn.name, back.name)
    end
    return ("You're in %s with your %s still on. It only helps in Scholomance, Stratholme and the Plaguelands."):format(place, worn.name)
end
ns.ArgentOffMessage = OffMessage

local function Dialog(accept)
    return {
        text = "%s",
        button1 = accept,
        button2 = "Dismiss",
        OnShow = function(self)
            -- nothing to swap: just the Dismiss button
            if not offer and self.button1 then self.button1:Hide() end
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end
if StaticPopupDialogs then
    StaticPopupDialogs[POPUP_ON] = Dialog("Put it on")
    StaticPopupDialogs[POPUP_ON].OnAccept = function() PutOn() end
    StaticPopupDialogs[POPUP_OFF] = Dialog("Put it back")
    StaticPopupDialogs[POPUP_OFF].OnAccept = function() PutBack() end
end

local function Hide()
    if StaticPopup_Hide then
        pcall(StaticPopup_Hide, POPUP_ON)
        pcall(StaticPopup_Hide, POPUP_OFF)
    end
    ns.argentShown = nil
end

local function Show(which, text)
    ns.argentShown = which
    ns.argentText = text
    if StaticPopup_Show and StaticPopupDialogs and StaticPopupDialogs[which] then
        local shown = StaticPopup_Show(which, text)
        if shown then return end
    end
    -- no popups on this client: say it in chat instead
    DEFAULT_CHAT_FRAME:AddMessage("|cff4cd964Buff Notice:|r " .. text:gsub("\n\n", " "))
end

-- the trinket it replaced, if it's back in your bags
local function Replaced()
    local db = ns.db
    local id = db and db.argentSwapped
    if id and Count(id) > 0 then return { id = id, name = ItemName(id) or "other trinket" } end
end

-- look again: a new dungeon, a trinket change, or leaving combat
local function Check()
    local db = ns.db
    local place, argentPlace = Where()
    local slot, worn = Wearing()
    if not place then
        remindedFor = nil
        if ns.argentShown then Hide() end
        return
    end
    -- the swap's been done (by the button or by hand): close the box
    if (ns.argentShown == POPUP_ON and slot) or (ns.argentShown == POPUP_OFF and not slot) then Hide() end
    if not (db and db.argent) or remindedFor == place then return end
    if UnitAffectingCombat and UnitAffectingCombat("player") then return end -- after the fight
    if argentPlace and not slot then
        remindedFor = place
        offer = InBags()
        Show(POPUP_ON, OnMessage(place, offer))
    elseif not argentPlace and slot then
        remindedFor = place
        offer = Replaced()
        Show(POPUP_OFF, OffMessage(place, worn, offer))
    elseif argentPlace or slot == nil then
        remindedFor = place -- nothing to say in this one
    end
end
ns.CheckArgent = Check

-- /bsn argent: what the box would say here (or a sample, outside those dungeons)
function ns.TestArgent()
    local place, argentPlace = Where()
    local slot, worn = Wearing()
    if place and not argentPlace and slot then
        offer = Replaced()
        Show(POPUP_OFF, OffMessage(place, worn, offer))
    else
        offer = InBags()
        Show(POPUP_ON, OnMessage(place and argentPlace and place or "Stratholme", offer))
    end
end

local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_EQUIPMENT_CHANGED",
                     "PLAYER_REGEN_ENABLED", "BAG_UPDATE_DELAYED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        -- give the game a moment to load your items after a loading screen
        if C_Timer and C_Timer.After then C_Timer.After(3, Check) else Check() end
    else
        Check()
    end
end)
