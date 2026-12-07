-- Mage Services: chat matching.
-- Works out whether a chat line is someone asking for a portal, for water/food, or for
-- one of your own custom phrases. Matching is loose: case and punctuation are ignored,
-- and longer words can be one letter off ("portl", "watr", "orgrimar").

local ADDON_NAME, ns = ...

---------------------------------------------------------------------------
-- Word lists
---------------------------------------------------------------------------
local PORT_WORDS  = { "port", "ports", "portal", "portals", "teleport" }
local WATER_WORDS = { "water", "waters", "food", "conjured", "refreshment", "table", "bread" }
-- words that make it a request rather than a statement
local ASK_WORDS   = { "wtb", "lf", "lfm", "need", "needs", "buy", "buying", "any", "anyone", "mage",
                      "plz", "pls", "please", "can", "someone" }
-- words that mean it's another mage advertising, not a customer
local SELL_WORDS  = { "wts", "selling", "sell", "offering", "lfw" }
-- "water" used for something other than drinks
local NOT_DRINK   = { "walking", "breathing", "elemental", "elementals", "totem" }

-- Adverts that don't say "WTS" or "selling": other mages, enchanters and the like
-- offering their services. Each is a run of words next to each other.
local AD_RUNS = {
    { "mage", "here" }, { "lf", "customers" }, { "lf", "customer" }, { "lf", "clients" },
    { "lf", "work" }, { "lf", "job" }, { "lf", "jobs" }, { "for", "hire" }, { "taking", "orders" },
    { "tips", "appreciated" }, { "tips", "welcome" }, { "tips", "accepted" }, { "tip", "appreciated" },
    { "free", "port" }, { "free", "ports" }, { "free", "portal" }, { "free", "portals" },
    { "free", "water" }, { "free", "food" }, { "all", "cities" }, { "all", "capitals" },
    { "mage", "service" }, { "mage", "services" }, { "portal", "service" }, { "portal", "services" },
    { "port", "service" }, { "port", "services" },
}
-- words a customer uses: with these, "mage services" is someone asking for them
local BUYING = { wtb = true, lf = true, lfm = true, need = true, needs = true, buying = true, buy = true }
-- "any mage here?" is a customer: these before "mage here" make it a question
local ASKING_BEFORE = { any = true, anyone = true, a = true, is = true, some = true, someone = true }
-- an enchanter (or other crafter) advertising, not someone after a portal or water
local CRAFT_WORDS = { enchanter = true, enchanting = true, enchants = true, enchant = true, ench = true }

-- Places a mage can't portal to on WoW Forever: a request for one of these is skipped
local ELSEWHERE = { "dalaran", "dala", "dal", "dalar", "shattrath", "shatt", "shat", "exodar", "exo",
                    "silvermoon", "theramore", "stonard" }

-- Destinations. Short aliases match exactly; longer ones allow one typo.
-- strict = only counts straight after "to", "port" or "portal" (for "if", a common word).
ns.DESTINATIONS = {
    Horde = {
        { name = "Orgrimmar",     icon = "Interface\\Icons\\Spell_Arcane_PortalOrgrimmar",
          aliases = { "org", "orgri", "ogri", "orgrimmar", "ogrimmar" } },
        { name = "Undercity",     icon = "Interface\\Icons\\Spell_Arcane_PortalUnderCity",
          aliases = { "uc", "undercity", "under city" } },
        { name = "Thunder Bluff", icon = "Interface\\Icons\\Spell_Arcane_PortalThunderBluff",
          aliases = { "tb", "thunderbluff", "thunder bluff", "bluff" } },
    },
    Alliance = {
        { name = "Stormwind",     icon = "Interface\\Icons\\Spell_Arcane_PortalStormWind",
          aliases = { "sw", "stormwind", "storm wind" } },
        { name = "Ironforge",     icon = "Interface\\Icons\\Spell_Arcane_PortalIronForge",
          aliases = { "ironforge", "iron forge", { word = "if", strict = true } } },
        { name = "Darnassus",     icon = "Interface\\Icons\\Spell_Arcane_PortalDarnassus",
          aliases = { "darn", "darna", "darnassus", "darnasus" } },
    },
}

ns.ICONS = {
    port   = "Interface\\Icons\\Spell_Nature_AstralRecal",
    water  = "Interface\\Icons\\INV_Drink_18",
    custom = "Interface\\Icons\\INV_Misc_Note_01",
}

---------------------------------------------------------------------------
-- Text helpers
---------------------------------------------------------------------------
-- At most one letter added, dropped or changed between a and b. Same answer as a full edit
-- distance <= 1, but walks the words once instead of building a table for every pair.
local function OneEdit(a, b)
    local la, lb = #a, #b
    if la > lb then a, b, la, lb = b, a, lb, la end -- a is the shorter
    if lb - la > 1 then return false end
    local i = 1
    while i <= la and a:byte(i) == b:byte(i) do i = i + 1 end
    if i > la then return true end -- a is b with (at most) one letter added at the end
    if la == lb then
        return a:sub(i + 1) == b:sub(i + 1) -- one letter changed
    end
    return a:sub(i) == b:sub(i + 1) -- one letter added in b
end

-- Same word, or one letter off when both are 5+ letters (so "port" won't match "post").
local function Close(a, b)
    if a == b then return true end
    if #a < 5 or #b < 5 or math.abs(#a - #b) > 1 then return false end
    return OneEdit(a, b)
end

function ns.Tokens(msg)
    local s = msg:lower()
    s = s:gsub("|h%[(.-)%]|h", "%1")      -- item/spell links: keep the name
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|h", ""):gsub("|H[^|]*", "")
    s = s:gsub("[^%w]", " ")
    local tokens = {}
    for w in s:gmatch("%S+") do tokens[#tokens + 1] = w end
    return tokens
end

-- A chat line's words are indexed once (where each word first appears, and which words
-- have which length), so looking for a word doesn't compare it against every word in the
-- line: only same-length-ish words can be one letter off. Gives the same first match as
-- checking each word in order.
local function Index(tokens)
    local idx = rawget(tokens, "_idx")
    if idx then return idx end
    idx = { first = {}, byLen = {} }
    for i, t in ipairs(tokens) do
        if not idx.first[t] then idx.first[t] = i end
        local n = #t
        if n >= 4 then
            local l = idx.byLen[n]
            if not l then l = {}; idx.byLen[n] = l end
            l[#l + 1] = i
        end
    end
    tokens._idx = idx
    return idx
end

local NONE = {}
local function FindWord(tokens, word)
    local idx = Index(tokens)
    local best = idx.first[word]
    local n = #word
    if n >= 5 then
        for len = n - 1, n + 1 do
            if len >= 5 then
                for _, i in ipairs(idx.byLen[len] or NONE) do
                    if best and i >= best then break end
                    if OneEdit(tokens[i], word) then best = i break end
                end
            end
        end
    end
    return best
end

local function HasAny(tokens, list)
    for _, w in ipairs(list) do
        if FindWord(tokens, w) then return true end
    end
    return false
end

-- Someone offering a service rather than asking for one
local function IsAdvert(tokens)
    local buying = false
    for _, t in ipairs(tokens) do if BUYING[t] then buying = true break end end
    for i = 1, #tokens - 1 do
        local a, b = tokens[i], tokens[i + 1]
        for _, run in ipairs(AD_RUNS) do
            if a == run[1] and b == run[2] then
                if run[1] == "mage" and run[2] == "here" then
                    if not ASKING_BEFORE[tokens[i - 1] or ""] then return true end
                elseif b == "service" or b == "services" then
                    if not buying then return true end
                else
                    return true
                end
            end
        end
    end
    for _, t in ipairs(tokens) do
        if CRAFT_WORDS[t] then return true end
    end
    return false
end
ns.IsAdvert = IsAdvert

-- Every word of the phrase appears somewhere in the message (order doesn't matter).
local function PhraseMatch(tokens, phrase)
    local any = false
    for w in phrase:lower():gsub("[^%w]", " "):gmatch("%S+") do
        any = true
        if not FindWord(tokens, w) then return false end
    end
    return any
end

local function AliasMatch(tokens, alias)
    if type(alias) == "table" then
        for i, t in ipairs(tokens) do
            if t == alias.word then
                local before = tokens[i - 1]
                if not alias.strict or before == "to" or before == "port" or before == "portal" then
                    return true
                end
            end
        end
        return false
    end
    return PhraseMatch(tokens, alias)
end

-- Words that introduce where the person is now: "from org", "in tb", "at uc".
local ORIGIN_MARKERS = { from = true, frm = true, ["in"] = true, at = true }

-- Finds where the person says they are. Returns the city (if it's one we know), the raw
-- words after "from" (for non-city zones like "crossroads"), and the token positions used.
local function FindOrigin(tokens)
    for i, t in ipairs(tokens) do
        if ORIGIN_MARKERS[t] then
            local window = { tokens[i + 1], tokens[i + 2] }
            for _, f in ipairs({ "Horde", "Alliance" }) do
                for _, d in ipairs(ns.DESTINATIONS[f]) do
                    for _, alias in ipairs(d.aliases) do
                        local a = type(alias) == "table" and alias.word or alias
                        if #window > 0 and PhraseMatch(window, a) then
                            return d, nil, { [i] = true, [i + 1] = true, [i + 2] = true }
                        end
                    end
                end
            end
            if t == "from" or t == "frm" then
                local words = {}
                for j = i + 1, math.min(i + 3, #tokens) do
                    if tokens[j] == "to" then break end
                    words[#words + 1] = tokens[j]
                end
                if #words > 0 then
                    local used = {}
                    for j = i, i + #words do used[j] = true end
                    return nil, table.concat(words, " "), used
                end
            end
        end
    end
end

-- True when every word of `phrase` appears in `text` (loosely). Used for zone names.
function ns.TextMatches(text, phrase)
    if type(text) ~= "string" or type(phrase) ~= "string" then return false end
    return PhraseMatch(ns.Tokens(text), phrase)
end

local function FindDestination(tokens, faction, allFactions)
    local sets = allFactions and { "Horde", "Alliance" } or { faction }
    for _, f in ipairs(sets) do
        for _, d in ipairs(ns.DESTINATIONS[f] or {}) do
            for _, alias in ipairs(d.aliases) do
                if AliasMatch(tokens, alias) then return d end
            end
        end
    end
end

---------------------------------------------------------------------------
-- Classify a chat line
-- returns nil, or { kind = "port"|"water"|"custom", dest = name|nil, icon = path, label = text }
-- When a line is skipped for a reason worth knowing, the second value says which:
-- "advert" (someone offering a service) or "elsewhere" (a portal you can't make).
---------------------------------------------------------------------------
function ns.Classify(msg, opts)
    if type(msg) ~= "string" or msg == "" then return nil end
    local tokens = ns.Tokens(msg)
    if #tokens == 0 then return nil end

    -- your own excluded words beat everything
    for _, ex in ipairs(opts.excludes or {}) do
        if PhraseMatch(tokens, ex) then return nil end
    end

    -- custom phrases are matched first, exactly as you wrote them (loosely)
    for _, phrase in ipairs(opts.custom or {}) do
        if PhraseMatch(tokens, phrase) then
            return { kind = "custom", icon = ns.ICONS.custom, label = phrase }
        end
    end

    if HasAny(tokens, SELL_WORDS) then return nil, "advert" end
    if opts.ignoreAds ~= false and IsAdvert(tokens) then return nil, "advert" end

    local asking = HasAny(tokens, ASK_WORDS) or msg:find("%?") ~= nil

    if opts.ports and asking and HasAny(tokens, PORT_WORDS) then
        -- work out where they are first, then look for the destination in the other words
        local origin, originText, used = FindOrigin(tokens)
        local rest = tokens
        if used then
            rest = {}
            for i, t in ipairs(tokens) do
                if not used[i] then rest[#rest + 1] = t end
            end
        end
        local d = FindDestination(rest, opts.faction, opts.allFactions)
        if not d and opts.ignoreElsewhere ~= false and HasAny(rest, ELSEWHERE) then
            return nil, "elsewhere" -- Dalaran and the like: no portal for it
        end
        -- listing three or more cities is an advert ("ports to Org, UC and TB")
        if opts.ignoreAds ~= false then
            local cities = 0
            for _, f in ipairs({ "Horde", "Alliance" }) do
                for _, dd in ipairs(ns.DESTINATIONS[f]) do
                    for _, alias in ipairs(dd.aliases) do
                        if AliasMatch(rest, alias) then cities = cities + 1 break end
                    end
                end
            end
            if cities >= 3 then return nil, "advert" end
        end
        return {
            kind = "port",
            dest = d and d.name or nil,
            icon = d and d.icon or ns.ICONS.port,
            label = d and ("Port: " .. d.name) or "Port",
            origin = origin and origin.name or nil,
            originText = originText,
        }
    end

    if opts.water and asking and HasAny(tokens, WATER_WORDS) and not HasAny(tokens, NOT_DRINK) then
        return { kind = "water", icon = ns.ICONS.water, label = "Water / food" }
    end

    return nil
end
