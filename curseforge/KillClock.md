# Kill Clock

**Know when it's going to die.** Kill Clock shows a countdown right beside the target frame with roughly how long until your target dies, so you can time cooldowns, executes and potions.

Made for **World of Warcraft: Forever**. Every class.

## Features
- Minutes and seconds (`1:24`), worked out from how fast your target has lost health so far.
- Sits just right of the target frame's portrait. Drag it anywhere you like.
- Standard game font with your choice of size, outline and colour: white, yellow, orange, red, green, blue, purple, pink, or any colour from the colour picker.
- Optional "Dies in" label.
- Can be limited to elites, rares and bosses.
- **Execute range:** a smaller line underneath shows how long until the target reaches 20% (`20% in 0:12`), so you know when Execute or Hammer of Wrath comes up. On by default for warriors and paladins, and the percentage can be changed for any class. Where the game allows it, the line turns red once the target is in range.
- **Focus clock:** an optional second clock beside the focus frame, for keeping an eye on a second mob or a boss while you kill adds.
- **Nameplates:** optionally, every mob you're fighting gets its own small countdown on its nameplate, below the health bar or to either side. Handy for picking which add to finish first.

## Commands

| Command | What it does |
|---|---|
| `/kclock` | Open settings |
| `/kclock test` | Show a sample time on the target, focus and nameplates (whichever are on) |
| `/kclock move` / `/kclock lock` | Move the clock |
| `/kclock reset` | Back beside the target frame |
| `/kclock size <n>` | Text size |
| `/kclock colour <name>` | white, yellow, orange, red, green, blue, purple or pink; no name opens the colour picker |
| `/kclock execute` | Execute range line on or off |
| `/kclock execute <n>` | Execute range at n% |
| `/kclock focus` | Focus clock on or off |
| `/kclock plates` | Nameplate times on or off |
| `/kclock debug` | Print what it's timing from |

## Good to know
- It's an estimate: how long the target takes if it keeps losing health at the pace it has so far.
- WoW Forever hides enemy health from addons in combat. Kill Clock never reads it: it gives the game a lookup from health left to time left, and the game shows the answer.
- Keep enemy nameplates on (V) so it knows when each mob started taking damage, even after you switch targets.

## More WoW Forever addons
- **[Proc City](https://www.curseforge.com/wow/addons/proc-city)**: your procs as a row of icons for every class, even in combat: Overpower on the mob that dodged you, Clearcasting, Shadow Trance, Spearing Strike on Giants and more.
- **[Mage Services](https://www.curseforge.com/wow/addons/mage-services)**: catches portal, food and water requests in chat, with one-click invite, whisper and portal.
- **[Craft Services](https://www.curseforge.com/wow/addons/craft-services)**: catches enchant, craft and lockbox requests in chat, checks your recipes and mats, and follows each customer to payment.
- **[Buff Notice](https://www.curseforge.com/wow/addons/battle-shout-notice)**: an icon when your class buffs or raid consumables are missing or running out, plus the biome you're in.
- **[Kick Tally](https://www.curseforge.com/wow/addons/kick-tally)**: announces your successful interrupts and counts your group's kicks.
- **[Plate Threat](https://www.curseforge.com/wow/addons/plate-threat)**: your threat on every enemy nameplate, and a group warning that marks the mob you're losing or about to pull.
- **[Target Arrow](https://www.curseforge.com/wow/addons/target-arrow)**: an arrow over your target so you can find it in any crowd.
- **[LFG Whereabouts](https://www.curseforge.com/wow/addons/lfg-whereabouts)**: each player's current zone in the group finder, coloured by how far they are from the dungeon they're queued for.
- **[Loot the Real](https://www.curseforge.com/wow/addons/loot-the-real)**: a reminder the moment a dungeon boss dies to loot your Tarnished Undermine Real, with a sound of your choice.
- **[Party CC](https://www.curseforge.com/wow/addons/party-cc)**: shows who in your group is stunned, feared, silenced or interrupted, and warns you loudly when it's the healer.
- **[What Biome](https://www.curseforge.com/wow/addons/what-biome)**: which biome you're in, and which of your biome items it boosts, equipped or in your bags.

Created by Miff, supported by Claude. Source and changelog: [github.com/miff88/wow-forever-addons](https://github.com/miff88/wow-forever-addons)
