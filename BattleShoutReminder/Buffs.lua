-- Buff Notice: the buffs each class keeps up, by spell ID (spells WoW Forever didn't change
-- keep their Classic IDs). The names are fallbacks; the game's own names are used when it
-- has them, so any rank of a spell matches.
--
-- Fields:
--   key      saved settings key
--   ids      spell IDs: knowing any of them means you can cast it; any of their buffs counts
--   ranks    the other ranks' spell IDs (the game may only list your highest rank as known)
--   names    fallback buff names, same order as ids
--   label    what the icon says when it's missing
--   when     "fight": only while fighting (Battle Shout); default: whenever you're out and about
--   group    also count party and raid members who are missing it
--   manaOnly when counting the group, skip warriors and rogues (Intellect, Spirit)
--   weapon   "main" / "off": a temporary weapon enchant (poisons, imbues) instead of a buff
--   off      not reminded unless turned on (situational buffs)

local _, ns = ...

ns.CLASS_BUFFS = {
    WARRIOR = {
        { key = "shout", ids = { 6673 }, names = { "Battle Shout" }, label = "Battle Shout!", when = "fight",
          ranks = { 5242, 6192, 11549, 11550, 11551, 25289 } },
    },
    MAGE = {
        { key = "intellect", ids = { 1459, 23028 }, names = { "Arcane Intellect", "Arcane Brilliance" },
          label = "Arcane Intellect", group = true, manaOnly = true, ranks = { 1460, 1461, 10156, 10157 } },
        { key = "armor", ids = { 168, 7302, 6117 }, names = { "Frost Armor", "Ice Armor", "Mage Armor" },
          label = "Armor", ranks = { 7300, 7301, 7320, 10219, 10220, 22782, 22783 } },
    },
    PRIEST = {
        { key = "fortitude", ids = { 1243, 21562 }, names = { "Power Word: Fortitude", "Prayer of Fortitude" },
          label = "Fortitude", group = true, ranks = { 1244, 1245, 2791, 10937, 10938, 21564 } },
        { key = "innerfire", ids = { 588 }, names = { "Inner Fire" }, label = "Inner Fire",
          ranks = { 7128, 602, 1006, 10951, 10952 } },
        { key = "spirit", ids = { 14752, 27681 }, names = { "Divine Spirit", "Prayer of Spirit" },
          label = "Divine Spirit", group = true, manaOnly = true, ranks = { 14818, 14819, 27841 } },
    },
    DRUID = {
        { key = "wild", ids = { 1126, 21849 }, names = { "Mark of the Wild", "Gift of the Wild" },
          label = "Mark of the Wild", group = true, ranks = { 5232, 6756, 5234, 8907, 9884, 9885, 21850 } },
        { key = "omen", ids = { 16864 }, names = { "Omen of Clarity" }, label = "Omen of Clarity" },
        { key = "thorns", ids = { 467 }, names = { "Thorns" }, label = "Thorns", off = true,
          ranks = { 782, 1075, 8914, 9756, 9910 } },
    },
    PALADIN = {
        { key = "blessing",
          ids = { 19740, 19742, 20217, 1038, 19977, 20911, 25782, 25894, 25898, 25895, 25890, 25899 },
          names = { "Blessing of Might", "Blessing of Wisdom", "Blessing of Kings", "Blessing of Salvation",
                    "Blessing of Light", "Blessing of Sanctuary", "Greater Blessing of Might",
                    "Greater Blessing of Wisdom", "Greater Blessing of Kings", "Greater Blessing of Salvation",
                    "Greater Blessing of Light", "Greater Blessing of Sanctuary" },
          label = "Blessing" },
        { key = "fury", ids = { 25780 }, names = { "Righteous Fury" }, label = "Righteous Fury", off = true },
    },
    WARLOCK = {
        { key = "armor", ids = { 687, 706 }, names = { "Demon Skin", "Demon Armor" }, label = "Demon Armor",
          ranks = { 696, 1086, 11733, 11734, 11735 } },
    },
    SHAMAN = {
        { key = "shield", ids = { 324 }, names = { "Lightning Shield" }, label = "Lightning Shield",
          ranks = { 325, 905, 945, 8134, 10431, 10432 } },
        { key = "imbue", ids = { 8017, 8024, 8033, 8232 },
          names = { "Rockbiter Weapon", "Flametongue Weapon", "Frostbrand Weapon", "Windfury Weapon" },
          label = "Weapon imbue", weapon = "main" },
    },
    HUNTER = {
        { key = "aspect", ids = { 13165, 13163, 5118, 13159, 20043, 13161 },
          names = { "Aspect of the Hawk", "Aspect of the Monkey", "Aspect of the Cheetah", "Aspect of the Pack",
                    "Aspect of the Wild", "Aspect of the Beast" },
          label = "Aspect" },
        { key = "trueshot", ids = { 19506 }, names = { "Trueshot Aura" }, label = "Trueshot Aura" },
    },
    ROGUE = {
        { key = "poisonMain", ids = { 2842 }, names = { "Poisons" }, label = "Main-hand poison", weapon = "main",
          icon = "Interface\\Icons\\Ability_Poisons" },
        { key = "poisonOff", ids = { 2842 }, names = { "Poisons" }, label = "Off-hand poison", weapon = "off",
          icon = "Interface\\Icons\\Ability_Poisons" },
    },
}

-- dungeons and raids: food and a flask or elixir (off unless turned on)
ns.CONSUMABLES = {
    { key = "food", label = "Well Fed", match = { "Well Fed" }, icon = "Interface\\Icons\\INV_Misc_Food_14" },
    { key = "flask", label = "Flask / elixir", match = { "Flask", "Elixir" }, icon = "Interface\\Icons\\INV_Potion_97" },
}

-- while levelling: the XP buffs (WoW Forever). Cooked food's Well Fed adds kill XP, and
-- resting on a Cozy Sleeping Bag gives Well Rested, up to 3% more XP for two hours.
-- The sleeping bag one only shows if you carry the bag; clicking it uses the bag.
ns.LEVELLING = {
    { key = "xpfood", label = "Well Fed (XP)", match = { "Well Fed" }, icon = "Interface\\Icons\\INV_Misc_Food_14" },
    { key = "sleepingbag", label = "Sleeping bag", match = { "Well Rested", "Well-Rested" },
      item = { 211527 }, itemName = "Cozy Sleeping Bag", icon = "Interface\\Icons\\INV_Misc_Bag_EnchantedRunecloth" },
}

-- Raid consumables (WoW Forever), one slot per stat: on Forever there's no battle and
-- guardian elixir split, but two elixirs for the same stat don't add up, so each slot is
-- "any one of these". Each class gets a suggested set from the WoW Forever raid guides
-- (icy-veins, conquestcapped, rankedboost); every slot can be turned on or off.
--
-- match: words found in the buff's name (the buff is usually named after the item; the
-- classic ones that aren't are listed by their buff name). exact: buff names that must
-- match exactly (short ones like "Regeneration" that would catch other buffs).
-- items: the item names; a carried one is what a click uses, and the game is asked for
-- its buff name, so new Forever items are recognised even if their buff is named
-- differently. icon: an item ID (its icon) or a texture path.
local ALL = { WARRIOR = true, ROGUE = true, HUNTER = true, MAGE = true, WARLOCK = true,
              PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true }
local MELEE = { WARRIOR = true, ROGUE = true, HUNTER = true }
local CASTER = { MAGE = true, WARLOCK = true }
local HEALER = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true }
ns.RAID_CONSUMES = {
    { key = "flask", label = "Flask", short = "Flask", for_ = ALL, icon = 13510,
      match = { "Flask", "Titans", "Supreme Power", "Distilled Wisdom", "Chromatic Resistance",
                "Natural Aggression", "Natural Accuracy", "Natural Precision", "Natural Swiftness" },
      items = { "Flask of the Titans", "Flask of Supreme Power", "Flask of Distilled Wisdom",
                "Flask of Natural Aggression", "Flask of Natural Accuracy", "Flask of Natural Precision",
                "Flask of Natural Swiftness", "Flask of Chromatic Resistance" } },
    { key = "strength", label = "Strength elixir", short = "Str", for_ = { WARRIOR = true }, icon = 9206,
      match = { "Grizzly", "Brute Force", "Giants", "Greater Strength", "Juju Power", "Rage of Ages" },
      items = { "Elixir of the Grizzly", "Elixir of Brute Force", "Elixir of Giants", "Elixir of Greater Strength" } },
    { key = "agility", label = "Agility elixir", short = "Agi", for_ = MELEE, icon = 13452,
      match = { "Mongoose", "Greater Agility", "Strike of the Scorpok", "Cunning" },
      items = { "Elixir of the Mongoose", "Elixir of Greater Agility", "Elixir of Cunning" } },
    { key = "attack", label = "Attack power", short = "AP", for_ = { WARRIOR = true, ROGUE = true }, icon = 12820,
      match = { "Firewater", "Ferocity", "Juju Might" },
      items = { "Distilled Firewater", "Winterfall Firewater", "Elixir of Ferocity" } },
    { key = "spell", label = "Spell power elixir", short = "Spell", for_ = CASTER, icon = 13454,
      match = { "Arcane Elixir" },
      items = { "Greater Arcane Elixir", "Arcane Elixir", "Lesser Arcane Elixir" } },
    { key = "school", label = "Second caster elixir", short = "School", for_ = CASTER, icon = 9264,
      match = { "Shadow Power", "Firepower", "Fire Power", "Frost Power", "Nature Power", "the Owl" },
      items = { "Elixir of Shadow Power", "Elixir of Greater Firepower", "Elixir of Frost Power",
                "Elixir of Nature Power", "Elixir of the Owl" } },
    { key = "healing", label = "Healing elixir", short = "Heal", for_ = HEALER, icon = "Interface\\Icons\\INV_Potion_76",
      match = { "Cleric", "Holy Power" },
      items = { "Greater Cleric's Elixir", "Elixir of Holy Power" } },
    { key = "mana", label = "Mana elixir", short = "Mana", for_ = HEALER, icon = 20007,
      match = { "Mageblood", "Mana Regeneration", "Sages", "the Whale" },
      items = { "Greater Mageblood Elixir", "Mageblood Potion", "Elixir of Sages", "Elixir of the Sages", "Elixir of the Whale" } },
    { key = "tank", label = "Tank elixir", short = "Tank", for_ = {}, icon = 13445,
      match = { "Phalanx", "Greater Armor", "Greater Defense", "Superior Defense", "Troll's Blood",
                "Greater Fortitude", "Health II" },
      exact = { "Regeneration" },
      items = { "Elixir of the Phalanx", "Elixir of Superior Defense", "Elixir of Greater Defense",
                "Major Troll's Blood Elixir", "Elixir of Greater Fortitude", "Elixir of Fortitude" } },
    { key = "food", label = "Food", short = "Food", for_ = ALL, icon = "Interface\\Icons\\INV_Misc_Food_14",
      match = { "Well Fed" } },
    -- a sharpening stone, weightstone or oil on each weapon (rogues and shamans use those
    -- slots for poisons and imbues, already covered by their own reminders). The off hand
    -- only counts when you hold a weapon there, not a shield or an off-hand item.
    { key = "weapon", label = "Main-hand stone or oil", short = "MH", weaponItem = "main", icon = 12404, casterIcon = 20749,
      for_ = { WARRIOR = true, PALADIN = true, PRIEST = true, MAGE = true, WARLOCK = true, DRUID = true },
      items = { "Elemental Sharpening Stone", "Dense Sharpening Stone", "Dense Weightstone",
                "Brilliant Wizard Oil", "Brilliant Mana Oil", "Wizard Oil", "Lesser Mana Oil" } },
    { key = "weaponOff", label = "Off-hand stone", short = "OH", weaponItem = "off", icon = 12404,
      for_ = { WARRIOR = true },
      items = { "Elemental Sharpening Stone", "Dense Sharpening Stone", "Dense Weightstone" } },
    -- Juju and R.O.I.D.S.: their own slots on top of the elixirs, off unless you tick them.
    -- (extraFor: who 2.4.1's "Also track Juju and R.O.I.D.S." switch turned them on for.)
    -- Jujus go on your target, so a click uses them on you.
    { key = "jujupower", label = "Juju Power", short = "Juju P", extra = true, onSelf = true, icon = 12451, for_ = {},
      extraFor = { WARRIOR = true }, match = { "Juju Power" }, items = { "Juju Power" } },
    { key = "jujumight", label = "Juju Might", short = "Juju M", extra = true, onSelf = true, icon = 12460, for_ = {},
      extraFor = { WARRIOR = true, ROGUE = true, HUNTER = true }, match = { "Juju Might" }, items = { "Juju Might" } },
    { key = "roids", label = "R.O.I.D.S.", short = "ROIDS", extra = true, icon = 8410, for_ = {},
      extraFor = { WARRIOR = true, ROGUE = true }, match = { "Rage of Ages" }, items = { "R.O.I.D.S." } },
}
