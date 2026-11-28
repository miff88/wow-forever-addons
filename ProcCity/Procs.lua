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
--   vs      (Target.lua) shows while your target is one of these creature types (English names)
--   signal  (Signals.lua) test = "free" | "instant" | "faster" | "cheaper"
--           spells = the spells it changes (English names), control = spells it doesn't
--           change: if those change too, it's haste from something else

local _, ns = ...

ns.CATEGORIES = {
    { key = "reactive", label = "Abilities after a dodge, parry, block or kill" },
    { key = "proc", label = "Procs that change your spells (Clearcasting, Shadow Trance...)" },
    { key = "glow", label = "Any other spell the game lights up on your bars" },
    { key = "target", label = "Abilities your target is weak to (Spearing Strike on Giants, Exorcism on Undead...)" },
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

    -- Abilities your target is weak to (Target.lua): shown while you're targeting an enemy of
    -- that creature type and know the ability. The game still tells addons a target's type in combat.
    { key = "spearingstrike", name = "Spearing Strike", ids = {}, cat = "target", glow = true,
      class = { WARRIOR = true }, vs = { "Giant", "Dragonkin" }, note = "extra damage to Giants and Dragonkin" },
    { key = "exorcism", name = "Exorcism", ids = { 879, 5614, 5615, 10312, 10313, 10314 }, cat = "target", glow = true,
      class = { PALADIN = true }, vs = { "Undead", "Demon" }, note = "only hits Undead and Demons" },
    { key = "holywrath", name = "Holy Wrath", ids = { 2812, 10318 }, cat = "target", glow = true,
      class = { PALADIN = true }, vs = { "Undead", "Demon" }, note = "only hits Undead and Demons" },
    { key = "turnundead", name = "Turn Undead", ids = { 2878, 5627, 10326 }, cat = "target", glow = true,
      class = { PALADIN = true }, vs = { "Undead" }, note = "only works on Undead" },
    { key = "shackle", name = "Shackle Undead", ids = { 9484, 9485, 10955 }, cat = "target", glow = true,
      class = { PRIEST = true }, vs = { "Undead" }, note = "only works on Undead" },
    { key = "banish", name = "Banish", ids = { 710, 18647 }, cat = "target", glow = true,
      class = { WARLOCK = true }, vs = { "Demon", "Elemental" }, note = "only works on Demons and Elementals" },
    { key = "enslave", name = "Enslave Demon", ids = { 1098, 11725, 11726 }, cat = "target", glow = true,
      class = { WARLOCK = true }, vs = { "Demon" }, note = "only works on Demons" },
    { key = "hibernate", name = "Hibernate", ids = { 2637, 18657, 18658 }, cat = "target", glow = true,
      class = { DRUID = true }, vs = { "Beast", "Dragonkin" }, note = "only works on Beasts and Dragonkin" },
    { key = "soothe", name = "Soothe Animal", ids = { 2908, 8955, 9901 }, cat = "target", glow = true,
      class = { DRUID = true }, vs = { "Beast" }, note = "only works on Beasts" },
    { key = "scarebeast", name = "Scare Beast", ids = { 1513, 14326, 14327 }, cat = "target", glow = true,
      class = { HUNTER = true }, vs = { "Beast" }, note = "only works on Beasts" },
}
