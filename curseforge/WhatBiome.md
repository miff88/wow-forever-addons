# What Biome

**Know when your biome gear is boosted.** Some WoW Forever gear gets a bonus in the right biome: a trinket's attack power tripled in forests, a mana restore doubled in the mountains. What Biome shows which biome you're in, and which of your items that boosts.

Made for **World of Warcraft: Forever**. Works on every class.

![What Biome in Orgrimmar: "Biome: Wasteland, Desert, City", each biome in its own colour](https://media.forgecdn.net/attachments/2398/879/whatbiome-jpg.jpg)

## Features
- **The biome you're in**, as a line of text you can put anywhere: "Biome: Forest, Mountain". Places with several biomes show them all.
- **Your boosted items** underneath: green if it's equipped, orange if it's still in your bags.
- **A glow on boosted items** in your bags, bank and character window, a pulsing green edge that follows you from zone to zone, so you can see what to swap in.
- **A tooltip line** on every biome item: whether its bonus is active here, or where it would be. Works with bag addons too.
- **A nudge in chat** when you arrive somewhere that boosts an item in your bags, once per place. Quiet while you're on a flight path: it tells you where you land instead.
- **Hover the text** for every biome item you carry and where each one counts.
- **Zone items count too**: Staff of Westfall, Swamp Roamer's Band, Agamaggan's Clutch and the rest light up in the places they name.
- **Towns count on their own**: Everlook, Gadgetzan and Booty Bay have their own biomes, different from the zone around them.
- **Make it yours**: font (the game's, plus any SharedMedia fonts), size, outline, a colour per biome or one of your own, short or full names, left, centre or right.
- Test mode shows a sample line with sample items, so you can style and place it anywhere.

![Inside Orgrimmar's auction house the line still reads Wasteland, Desert, City](https://media.forgecdn.net/attachments/2398/880/whatbiome_city-jpg.jpg)

## Every biome
Forest and Grassland, Marsh and Swamp, Wasteland, Desert, Snowy, Mountainous, Haunted, Cavernous or Underground, Stronghold or City, and Volcanic. Every zone, town, dungeon and battleground is covered, and every raid; Hyjal Summit and The Barrow Deeps are reported so far (see below). No Volcanic place is known yet.

## Commands
| Command | What it does |
|---|---|
| `/whatbiome` | Open settings (`/wbiome` works too) |
| `/whatbiome where` | The biome you're in |
| `/whatbiome items` | Your biome items and where each one is boosted |
| `/whatbiome show` / `hide` | The biome text on or off |
| `/whatbiome move` / `lock` / `reset` | Place the text |
| `/whatbiome test` | A sample line to style and place |

## Good to know
- The game doesn't tell addons which biome you're in, so What Biome uses the game's own biome data for every place, taken from the game files.
- Hyjal Summit, The Barrow Deeps and the areas inside them (Verdant Labyrinth, The Undergrove, Lucent Grotto...) come from the test server's game data so far. They show with "(reported)", and your items there as likely boosted, until the live game confirms them.
- No Volcanic place is in the game's data yet. Where a biome isn't known, the text says so and names the area you're in, and it'll come in an update as soon as it's known.
- Using **[Buff Notice](https://www.curseforge.com/wow/addons/battle-shout-notice)** too? Buff Notice has priority: it shows the biome line, glow and tooltip line, and What Biome switches itself off and says so. Disable Buff Notice to use What Biome instead.

## More WoW Forever addons
- **[Proc City](https://www.curseforge.com/wow/addons/proc-city)**: your procs as a row of icons for every class, even in combat: Overpower on the mob that dodged you, Clearcasting, Shadow Trance, Spearing Strike on Giants and more.
- **[Mage Services](https://www.curseforge.com/wow/addons/mage-services)**: catches portal, food and water requests in chat, with one-click invite, whisper and portal.
- **[Craft Services](https://www.curseforge.com/wow/addons/craft-services)**: catches enchant, craft and lockbox requests in chat, checks your recipes and mats, and follows each customer to payment.
- **[Buff Notice](https://www.curseforge.com/wow/addons/battle-shout-notice)**: an icon when your class buffs or raid consumables are missing or running out, plus the biome you're in.
- **[Kick Tally](https://www.curseforge.com/wow/addons/kick-tally)**: announces your successful interrupts and counts your group's kicks.
- **[Kill Clock](https://www.curseforge.com/wow/addons/kill-clock)**: how long until your target dies, and until it reaches execute range.
- **[Plate Threat](https://www.curseforge.com/wow/addons/plate-threat)**: your threat on every enemy nameplate, and a group warning that marks the mob you're losing or about to pull.
- **[Loot the Real](https://www.curseforge.com/wow/addons/loot-the-real)**: a reminder the moment a dungeon boss dies to loot your Tarnished Undermine Real, with a sound of your choice.
- **[Target Arrow](https://www.curseforge.com/wow/addons/target-arrow)**: an arrow over your target so you can find it in any crowd.
- **[LFG Whereabouts](https://www.curseforge.com/wow/addons/lfg-whereabouts)**: each player's current zone in the group finder, coloured by how far they are from the dungeon they're queued for.
- **[Party CC](https://www.curseforge.com/wow/addons/party-cc)**: shows who in your group is stunned, feared, silenced or interrupted, and warns you loudly when it's the healer.

Created by Miff, supported by Claude. Source and changelog: [github.com/miff88/wow-forever-addons](https://github.com/miff88/wow-forever-addons)
