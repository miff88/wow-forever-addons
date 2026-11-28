-- Proc City: the abilities it watches for.
-- WoW Forever hides your buffs from addons in combat, so Proc City never reads them.
-- It watches what the game does still show in combat:
--   * abilities that become castable after a dodge, parry, block or kill (Reactive.lua)
--   * a proc's effect on your spells: one costing nothing (Clearcasting), turning
--     instant (Shadow Trance) or casting faster (Heating Up) (Signals.lua)
--   * any spell the game lights up on your action bars (Signals.lua)
-- For procs with none of these (Flurry, Crusader, Enrage...) use the game's Cooldown Manager.
--
--   key     unique id for settings
--   name    the ability's name in English
--   ids     spell IDs (all ranks)
--   dur     seconds it stays usable
--   class   only for this class
--   on      which of your own dodge / parry / block starts it (Reactive.lua)
--   target  after your target dodges
--   confirm only show it when the game confirms it can be cast
--   poll    starts when the game says it has become castable (Victory Rush after a kill)
--   glow    light this ability's buttons on your action bars while it's up
--   note    shown in the settings list
--   signal  (Signals.lua) test = "free" | "instant" | "faster" | "cheaper"
--           spells = the spells it changes (English names), control = spells it doesn't
--           change: if those change too, it's haste from something else

local _, ns = ...

ns.CATEGORIES = {
    { key = "reactive", label = "Abilities after a dodge, parry, block or kill" },
    { key = "proc", label = "Procs that change your spells (Clearcasting, Shadow Trance...)" },
    { key = "glow", label = "Any other spell the game lights up on your bars" },
}

ns.PROCS = {
    { key = "overpower", name = "Overpower", ids = { 7384, 7887, 11584, 11585 }, dur = 5,
      class = { WARRIOR = true }, cat = "reactive", react = true, glow = true,
      note = "after a mob dodges you; also marked on that mob's nameplate" },
    { key = "revenge", name = "Revenge", ids = { 6572, 6574, 7379, 11600, 11601, 25288 }, dur = 5,
      class = { WARRIOR = true }, cat = "reactive", react = true, glow = true,
      on = { BLOCK = true, DODGE = true, PARRY = true }, note = "after you block, dodge or parry" },
    { key = "victoryrush", name = "Victory Rush", ids = { 402927, 34428 }, dur = 20,
      class = { WARRIOR = true }, cat = "reactive", react = true, glow = true, poll = true,
      note = "after you kill something" },
    { key = "riposte", name = "Riposte", ids = { 14251 }, dur = 5,
      class = { ROGUE = true }, cat = "reactive", react = true, glow = true,
      on = { PARRY = true }, note = "after you parry" },
    { key = "counterattack", name = "Counterattack", ids = { 19306, 20909, 20910 }, dur = 5,
      class = { HUNTER = true }, cat = "reactive", react = true, glow = true,
      on = { PARRY = true }, note = "after you parry" },
    { key = "mongoose", name = "Mongoose Bite", ids = { 1495, 14269, 14270, 14271 }, dur = 5,
      class = { HUNTER = true }, cat = "reactive", react = true, glow = true,
      target = true, confirm = true, note = "after your target dodges" },

    -- Procs seen through your spells. Each one shows while its effect is on and goes the
    -- moment it's used up. No timer: the game won't say how long is left.
    { key = "clearcasting", name = "Clearcasting", ids = { 12536, 16870, 16246 }, cat = "proc",
      class = { MAGE = true, DRUID = true, SHAMAN = true }, note = "your next spell costs nothing",
      signal = { test = "free", spells = { "Frostbolt", "Fireball", "Arcane Missiles", "Arcane Explosion", "Blizzard",
          "Wrath", "Starfire", "Moonfire", "Healing Touch", "Regrowth", "Rejuvenation", "Shred", "Claw", "Maul", "Swipe",
          "Lightning Bolt", "Chain Lightning", "Earth Shock", "Flame Shock", "Healing Wave", "Chain Heal" } } },
    { key = "innerfocus", name = "Inner Focus", ids = { 14751 }, cat = "proc",
      class = { PRIEST = true }, note = "your next spell costs nothing",
      signal = { test = "free", spells = { "Greater Heal", "Flash Heal", "Heal", "Prayer of Healing", "Mind Blast", "Smite" } } },
    { key = "presenceofmind", name = "Presence of Mind", ids = { 12043 }, cat = "proc",
      class = { MAGE = true }, note = "your next spell is instant",
      signal = { test = "instant", spells = { "Frostbolt", "Fireball", "Pyroblast", "Polymorph", "Arcane Blast" } } },
    { key = "naturesswiftness", name = "Nature's Swiftness", ids = { 16188, 17116 }, cat = "proc",
      class = { SHAMAN = true, DRUID = true }, note = "your next Nature spell is instant",
      signal = { test = "instant", spells = { "Healing Wave", "Lesser Healing Wave", "Chain Heal", "Healing Touch", "Regrowth" } } },
    { key = "shadowtrance", name = "Shadow Trance", ids = { 17941 }, cat = "proc",
      class = { WARLOCK = true }, note = "Nightfall: Shadow Bolt is instant",
      signal = { test = "instant", spells = { "Shadow Bolt" } }, glow = { name = "Shadow Bolt" } },
    { key = "decimation", name = "Decimation", ids = {}, cat = "proc",
      class = { WARLOCK = true }, note = "Soul Fire casts faster",
      signal = { test = "faster", spells = { "Soul Fire" }, control = { "Shadow Bolt", "Immolate" } }, glow = { name = "Soul Fire" } },
    { key = "heatingup", name = "Heating Up", ids = {}, cat = "proc",
      class = { MAGE = true }, note = "Pyroblast casts faster",
      signal = { test = "faster", spells = { "Pyroblast" }, control = { "Fireball", "Frostbolt" } }, glow = { name = "Pyroblast" } },
    { key = "missilebarrage", name = "Missile Barrage", ids = {}, cat = "proc",
      class = { MAGE = true }, note = "Arcane Missiles costs less",
      signal = { test = "cheaper", spells = { "Arcane Missiles" }, control = { "Frostbolt", "Fireball" } }, glow = { name = "Arcane Missiles" } },
    { key = "eclipse", name = "Eclipse", ids = {}, cat = "proc",
      class = { DRUID = true }, note = "Starfire casts faster",
      signal = { test = "faster", spells = { "Starfire" }, control = { "Healing Touch", "Regrowth" } }, glow = { name = "Starfire" } },
    { key = "naturesgrace", name = "Nature's Grace", ids = { 16886 }, cat = "proc",
      class = { DRUID = true }, note = "your spells cast faster",
      signal = { test = "faster", spells = { "Wrath", "Healing Touch", "Regrowth" } } },
    { key = "infusionoflight", name = "Infusion of Light", ids = {}, cat = "proc",
      class = { PALADIN = true }, note = "Holy Light casts faster",
      signal = { test = "faster", spells = { "Holy Light" }, control = { "Flash of Light" } }, glow = { name = "Holy Light" } },
    { key = "maelstrom", name = "Maelstrom Weapon", ids = {}, cat = "proc",
      class = { SHAMAN = true }, note = "Lightning Bolt casts faster",
      signal = { test = "faster", spells = { "Lightning Bolt", "Chain Lightning" }, control = { "Healing Wave" } }, glow = { name = "Lightning Bolt" } },
}
