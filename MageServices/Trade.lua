-- Mage Services: trade water to a water customer.
-- The Trade button on a water request opens a trade with them (they have to be close by:
-- in your group, or your target) and puts your conjured water, and food if you like, in
-- it. If a water customer opens the trade with you instead, it fills it the same way.
-- Nothing is accepted for you: you still click Trade to finish.

local _, ns = ...

local function IsSecret(v)
    return issecretvalue and issecretvalue(v) or false
end

local function Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff69ccf0Mage Services:|r " .. msg)
end

-- conjured water and food, best first (Classic item IDs; Forever's new ones are found by name)
local WATER = { 8079, 8078, 8077, 3772, 2136, 2288, 5350 }
local FOOD = { 8076, 8075, 1487, 1114, 1113, 5349 }
local TRADE_SLOTS = 6

function ns.CanConjureWater()
    if not ns.KnowsSpell then return true end
    return ns.KnowsSpell("Conjure Water") ~= false or ns.KnowsSpell("Conjure Food") ~= false
end

local function ItemName(id)
    local get = (C_Item and C_Item.GetItemNameByID) or GetItemInfo
    if not get then return nil end
    local ok, name = pcall(get, id)
    if ok and type(name) == "string" and not IsSecret(name) then return name end
end

local function Rank(list, id, name)
    for i, x in ipairs(list) do if x == id then return i end end
    if name and name:find("^Conjured") then return #list + 1 end -- a new conjured one
end

local function IsWater(id, name)
    if Rank(WATER, id) then return true end
    return name and name:find("^Conjured") and (name:find("Water") or name:find("Refreshment") or name:find("Juice")) and true or false
end

local function IsFood(id, name)
    if Rank(FOOD, id) then return true end
    return name and name:find("^Conjured") and not IsWater(id, name) and true or false
end

-- every stack of conjured water (or food) in your bags, best first: { bag, slot, id }
local function Stacks(want)
    local out = {}
    local numSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
    local itemID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
    if not (numSlots and itemID) then return out end
    for bag = 0, 4 do
        local ok, n = pcall(numSlots, bag)
        for slot = 1, (ok and n or 0) do
            local okI, id = pcall(itemID, bag, slot)
            if okI and id and not IsSecret(id) then
                local name = ItemName(id)
                local match = (want == "water" and IsWater(id, name)) or (want == "food" and IsFood(id, name))
                if match then
                    out[#out + 1] = { bag = bag, slot = slot, id = id,
                                      rank = Rank(want == "water" and WATER or FOOD, id, name) or 99 }
                end
            end
        end
    end
    table.sort(out, function(a, b) return a.rank < b.rank end)
    return out
end
ns.ConjuredStacks = Stacks

-- the unit for a name, if they're close enough to have one (your target or your group)
local function UnitFor(sender)
    local key = ns.NameKey and ns.NameKey(sender) or sender
    local units = { "target" }
    for i = 1, 4 do units[#units + 1] = "party" .. i end
    for i = 1, 40 do units[#units + 1] = "raid" .. i end
    for _, u in ipairs(units) do
        local ok, there = pcall(UnitExists, u)
        if ok and there and not IsSecret(there) then
            local full = ns.UnitFull and ns.UnitFull(u)
            if full and ((ns.NameKey and ns.NameKey(full)) or full) == key then return u end
        end
    end
end
ns.TradeUnitFor = UnitFor

local pending -- { key, until } after you click Trade

local function FirstEmptyTradeSlot(used)
    for i = 1, TRADE_SLOTS do
        if not used[i] then
            local has = GetTradePlayerItemInfo and select(1, GetTradePlayerItemInfo(i))
            if not has or IsSecret(has) then return i end
        end
    end
end

-- already in the trade window (or otherwise locked)?
local function Locked(bag, slot)
    if C_Container and C_Container.GetContainerItemInfo then
        local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
        if ok and type(info) == "table" and info.isLocked and not IsSecret(info.isLocked) then return true end
    end
    return false
end

-- put the water (and food) in the open trade window
local function Fill()
    local db = ns.db
    if not (C_Container and C_Container.PickupContainerItem and ClickTradeButton) then return 0 end
    if InCombatLockdown and InCombatLockdown() then return 0 end
    local put, used = 0, {}
    for _, want in ipairs({ { "water", db.tradeWater or 2 }, { "food", db.tradeFood or 0 } }) do
        local stacks, n = Stacks(want[1]), 0
        for _, s in ipairs(stacks) do
            if n >= want[2] then break end
            if not Locked(s.bag, s.slot) then
                local slot = FirstEmptyTradeSlot(used)
                if not slot then return put end
                if ClearCursor then ClearCursor() end
                pcall(C_Container.PickupContainerItem, s.bag, s.slot)
                if not CursorHasItem or CursorHasItem() then
                    pcall(ClickTradeButton, slot)
                    used[slot] = true
                    put, n = put + 1, n + 1
                end
            end
        end
    end
    if ClearCursor then ClearCursor() end
    return put
end
ns.FillTrade = Fill

function ns.TradeWater(req)
    if InCombatLockdown and InCombatLockdown() then Print("can't trade in combat.") return end
    if #Stacks("water") == 0 and ((ns.db.tradeFood or 0) == 0 or #Stacks("food") == 0) then
        Print("no conjured water in your bags. Conjure some first.")
        return
    end
    local unit = UnitFor(req.sender)
    if not unit then
        Print((req.display or req.sender) .. " needs to be your target or in your group to trade. Invite them first.")
        return
    end
    pending = { key = ns.NameKey and ns.NameKey(req.sender) or req.sender, untilT = GetTime() + 20 }
    if TradeFrame and TradeFrame:IsShown() then
        Fill()
        return
    end
    if InitiateTrade then pcall(InitiateTrade, unit) end
end

-- is the trade partner a water customer (or the one you just clicked Trade on)?
local function WaterCustomer()
    local full = ns.UnitFull and ns.UnitFull("NPC")
    if not full then return false end
    local key = ns.NameKey and ns.NameKey(full) or full
    if pending and pending.key == key and GetTime() < pending.untilT then return true, "clicked" end
    if not ns.db.tradeTheirs then return false end
    for _, r in ipairs(ns.requests or {}) do
        local rk = ns.NameKey and ns.NameKey(r.sender) or r.sender
        if r.info and r.info.kind == "water" and rk == key then return true, "asked" end
    end
    return false
end

local ev = CreateFrame("Frame")
pcall(ev.RegisterEvent, ev, "TRADE_SHOW")
ev:SetScript("OnEvent", function()
    if not ns.db or not ns.db.tradeButton then return end
    local yes = WaterCustomer()
    pending = nil
    if yes then
        -- a moment for the window to be ready
        if C_Timer and C_Timer.After then C_Timer.After(0.1, Fill) else Fill() end
    end
end)
