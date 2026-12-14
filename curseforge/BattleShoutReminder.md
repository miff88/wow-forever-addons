# Buff Notice

**Never pull without your buffs or consumables again.** Buff Notice (formerly Battle Shout Notice) shows an icon when a buff your class keeps up is missing or about to run out, shows the raid consumables you're missing, and tells you how many of your group are missing the buffs you hand out. Click any icon to cast the buff or use the consumable.

Made for **World of Warcraft: Forever**. Every class.

## Features

### Your class's buffs
- **Warrior:** Battle Shout, while you're fighting, exactly as before.
- **Mage:** Arcane Intellect, and Frost, Ice or Mage Armor.
- **Priest:** Power Word: Fortitude, Inner Fire, Divine Spirit.
- **Druid:** Mark of the Wild, Omen of Clarity, Thorns (off unless you turn it on).
- **Paladin:** a Blessing, Righteous Fury (off unless you turn it on).
- **Warlock:** Demon Skin or Demon Armor.
- **Shaman:** Lightning Shield and a weapon imbue.
- **Hunter:** an Aspect, Trueshot Aura.
- **Rogue:** poison on your main hand and off hand.
- Only buffs you've learned are watched, and each one can be turned off.

### Your group
- For group buffs (Intellect, Fortitude, Spirit, Mark of the Wild) the icon shows how many nearby party or raid members are missing yours.
- Intellect and Spirit skip warriors and rogues, who don't use mana.

### Click to cast
- Click a reminder icon to cast the missing buff (the version you last had, if it's yours to cast), or to use your sleeping bag. Out of combat only: the game doesn't let addons cast from new buttons in combat.

### Raid consumables
- In raids, an icon for each consumable your class uses that you're missing, or that has under 5 minutes left: flask, the elixir for each stat, food, and a sharpening stone, weightstone or oil on each weapon (the off hand only when you hold a weapon there).
- **One click to use it:** click a consumable's icon to use it from your bags. A stone or oil goes straight onto the right weapon.
- Each class gets a suggested set from the WoW Forever raid guides, including Forever's new elixirs (Grizzly, Phalanx, Greater Cleric's, Greater Mageblood, Nature Power, the Owl, Sages) and the Natural flasks. One slot per stat, since two elixirs for the same stat don't add up on Forever.
- Pick which ones to track, set the warning time, and turn it on for dungeons too if you like.
- Optional: Juju Power, Juju Might and R.O.I.D.S., each with its own box (off unless you tick it). A click uses a Juju on you, whatever you're targeting.
- **Your own:** track any consumable you like. Type its name on the settings page, or `/bsn add` and shift-click it. Untick the suggested ones to track only your own.
- **Preview anywhere:** `/bsn raid` (or the button on the settings page) shows what you'd see in a raid right now, from your real buffs, bags and weapons, and the icons can be clicked.
- Checked out of combat, since Forever hides buffs in combat.

### Food and flasks in dungeons
- Optional: in dungeons, a reminder when you're not Well Fed or have no flask or elixir.

### Levelling
- While levelling, a reminder for Well Fed and for the Cozy Sleeping Bag's Well Rested XP bonus, out of combat and only if you carry the food or the bag. Can be turned off.

### Argent Dawn trinket
- Entering Scholomance or Stratholme without your Argent Dawn Commission, Seal of the Dawn or Rune of the Dawn on, a box reminds you, with a button to put it on in place of your bottom trinket.
- Entering any other dungeon or raid with one still on, a box warns you, with a button to put your old trinket back.
- Both can be dismissed, show once a visit and wait until you're out of combat. Turn them off on the settings page, where a button shows you the box.

### Biome
- A line of text saying which biome you're in (Forest, Desert, Haunted...), so you know when your biome gear gets its bonus.
- Move it anywhere, and pick its font (SharedMedia fonts too), size, outline and colours: one per biome, or one of your own.
- Biome items boosted where you are glow in your bags, bank and character window, and a biome item's tooltip says whether its bonus is active here.
- From the game's own biome data, since the game doesn't tell addons. Where it isn't known yet (most of Hyjal Summit, The Barrow Deeps), the line says so and names the area you're in. Two Hyjal areas reported by one guide (The Rootspire, Southern Peaks) show with "(reported)". Install **[What Biome](https://www.curseforge.com/wow/addons/what-biome)** as well and it does the line, the glow and the tooltip line instead, with your biome items listed too.

![Buff Notice's biome line in Orgrimmar: "Biome: Wasteland, Desert, City"](https://media.forgecdn.net/attachments/2398/881/battleshoutnotice_biome-jpg.jpg)

### Shows up when it matters
- Red and pulsing when a buff is missing, gold with a countdown when it's running out.
- Short buffs warn at 10 seconds, long ones at 60. Both are adjustable.
- A sound when a buff drops off in combat.
- Quiet in cities and inns, on flight paths and while you're dead.

### Easy to set up
- Full settings page under Options > AddOns, with an entry on the minimap's addon button. It runs top to bottom: your buffs, raid consumables, other consumables, the Argent Dawn trinket, the biome line, then the icons.
- Drag the icons anywhere on screen and change their size. Test mode shows sample buff and raid consumable icons and the biome line, so you can size and place them.
- Names under the icons, or just the icons. The icons sit under the game's windows (bags, character, map), or on top if you prefer.
- Tells you when a newer version is out.

## Commands

| Command | What it does |
|---|---|
| `/bsn` | Open settings (`/bsr` and `/buffnotice` work too) |
| `/bsn unlock` / `/bsn lock` | Move the icons |
| `/bsn test` | Show sample buff and consumable icons |
| `/bsn list` | The buffs it's watching on this character |
| `/bsn raid` | Preview your raid consumables here (clickable) |
| `/bsn add <item>` | Track a consumable of your own (type the name or shift-click it) |
| `/bsn remove <n>` / `/bsn consumes` | Stop tracking one of your own / list them |
| `/bsn time <n>` | Short buffs: warn when this many seconds are left |
| `/bsn size <n>` | Icon size |
| `/bsn sound` | Turn the sound on or off |
| `/bsn reset` | Put the icons back in their default spot |
| `/bsn biome` | Biome line on or off (`/bsn biome move`, `lock`, `reset`) |
| `/bsn argent` | Show the Argent Dawn trinket box (`/bsn argent on` or `off`) |
| `/bsn help` | All commands |

## Good to know
- WoW Forever hides buff details from addons during combat. Buff Notice checks your real buffs whenever you're out of combat, and times them from your own casts in between.
- Because of that, a buff someone else puts on you during a fight is only picked up once combat ends, and the group count is only updated out of combat.
- Upgrading from Battle Shout Notice keeps your settings and icon position.

## More WoW Forever addons
- **[Proc City](https://www.curseforge.com/wow/addons/proc-city)**: your procs as a row of icons for every class, even in combat: Overpower on the mob that dodged you, Clearcasting, Shadow Trance, Spearing Strike on Giants and more.
- **[Mage Services](https://www.curseforge.com/wow/addons/mage-services)**: catches portal, food and water requests in chat, with one-click invite, whisper and portal.
- **[Craft Services](https://www.curseforge.com/wow/addons/craft-services)**: catches enchant, craft and lockbox requests in chat, checks your recipes and mats, and follows each customer to payment.
- **[Kick Tally](https://www.curseforge.com/wow/addons/kick-tally)**: announces your successful interrupts and counts your group's kicks.
- **[Kill Clock](https://www.curseforge.com/wow/addons/kill-clock)**: how long until your target dies, and until it reaches execute range.
- **[Plate Threat](https://www.curseforge.com/wow/addons/plate-threat)**: your threat on every enemy nameplate, and a group warning that marks the mob you're losing or about to pull.
- **[Target Arrow](https://www.curseforge.com/wow/addons/target-arrow)**: an arrow over your target so you can find it in any crowd.
- **[LFG Whereabouts](https://www.curseforge.com/wow/addons/lfg-whereabouts)**: each player's current zone in the group finder, coloured by how far they are from the dungeon they're queued for.
- **[Loot the Real](https://www.curseforge.com/wow/addons/loot-the-real)**: a reminder the moment a dungeon boss dies to loot your Tarnished Undermine Real, with a sound of your choice.
- **[Party CC](https://www.curseforge.com/wow/addons/party-cc)**: shows who in your group is stunned, feared, silenced or interrupted, and warns you loudly when it's the healer.
- **[What Biome](https://www.curseforge.com/wow/addons/what-biome)**: which biome you're in, and which of your biome items it boosts, equipped or in your bags.

Created by Miff, supported by Claude. Source and changelog: [github.com/miff88/wow-forever-addons](https://github.com/miff88/wow-forever-addons)
