# LFG Whereabouts

**See where everyone in the group finder is right now, and how far they are from the dungeon.** LFG Whereabouts puts each player's current zone in the top right of their group finder listing, coloured by how far they are from the dungeon they're queued for, so you can tell at a glance who's around the corner and who's on the other side of the world.

Made for **World of Warcraft: Forever**. Works on every class.

![LFG Whereabouts in the group finder: zones in green, yellow and red](https://media.forgecdn.net/attachments/2317/561/lfgwhereabouts-jpg.jpg)

## Why
The line under a player's name in the group finder is what they're queued for, like a dungeon or "5 activities", not where they are. The game does send each player's current zone along with their listing, it just doesn't show it. LFG Whereabouts shows it. No /who needed.

## Features
- Each player's current zone in the top right of their listing.
- Coloured by how far they are from the dungeon they're queued for:
  - **Green**: close by (in the dungeon's zone, or about the next zone over).
  - **Yellow**: further away on the same continent.
  - **Red**: on another continent.
- For several dungeons, the closest one counts. How close counts as green is adjustable.
- Knows Forever's new zones and all nine new dungeons, plus the new raids.
- For a group, shows where the leader is.
- **Fade the far ones (optional):** listings on another continent, or everyone who isn't close, are faded so the close ones stand out.
- **Works with LFG Forever:** the zones in LFG Forever's players list get the same distance colours (and the fade, if it's on).
- In battlegrounds and arenas the game hides where players are from addons, so the zone shows in white there and gets its colour back when you leave.
- Delisted entries are greyed out like the rest of the listing.
- Settings page under Options > AddOns, with an entry on the minimap's addon button.

Players listed on their own show where they are too:

![Players listed on their own for Scholomance: The Hinterlands and Western Plaguelands in green, Azshara in yellow, Orgrimmar in red](https://media.forgecdn.net/attachments/2329/17/lfgwhereabouts_players-jpg.jpg)

The settings page:

![The LFG Whereabouts settings page](https://media.forgecdn.net/attachments/2329/18/lfgwhereabouts_settings-jpg.jpg)

## Commands

| Command | What it does |
|---|---|
| `/where` (or `/lfgw`) | Open settings |
| `/where on` / `/where off` | Show zones in the group finder, or not |
| `/where groups` | Show where a group's leader is, or not |
| `/where dungeon` | Colour by distance to their dungeon (the default) |
| `/where you` / `/where none` | Green if they're in your zone instead, or no colour |
| `/where list` | Each listing's zone and how far it is from their dungeon, in yards |
| `/where help` | All commands |

## More WoW Forever addons
- **[Proc City](https://www.curseforge.com/wow/addons/proc-city)**: your procs as a row of icons for every class, even in combat: Overpower on the mob that dodged you, Clearcasting, Shadow Trance, Spearing Strike on Giants and more.
- **[Mage Services](https://www.curseforge.com/wow/addons/mage-services)**: catches portal, food and water requests in chat, with one-click invite, whisper and portal.
- **[Craft Services](https://www.curseforge.com/wow/addons/craft-services)**: catches enchant, craft and lockbox requests in chat, checks your recipes and mats, and follows each customer to payment.
- **[Buff Notice](https://www.curseforge.com/wow/addons/battle-shout-notice)**: an icon when your class buffs or raid consumables are missing or running out, plus the biome you're in.
- **[Kick Tally](https://www.curseforge.com/wow/addons/kick-tally)**: announces your successful interrupts and counts your group's kicks.
- **[Kill Clock](https://www.curseforge.com/wow/addons/kill-clock)**: how long until your target dies, and until it reaches execute range.
- **[Plate Threat](https://www.curseforge.com/wow/addons/plate-threat)**: your threat on every enemy nameplate, and a group warning that marks the mob you're losing or about to pull.
- **[Target Arrow](https://www.curseforge.com/wow/addons/target-arrow)**: an arrow over your target so you can find it in any crowd.
- **[Loot the Real](https://www.curseforge.com/wow/addons/loot-the-real)**: a reminder the moment a dungeon boss dies to loot your Tarnished Undermine Real, with a sound of your choice.
- **[Party CC](https://www.curseforge.com/wow/addons/party-cc)**: shows who in your group is stunned, feared, silenced or interrupted, and warns you loudly when it's the healer.
- **[What Biome](https://www.curseforge.com/wow/addons/what-biome)**: which biome you're in, and which of your biome items it boosts, equipped or in your bags.

Created by Miff, supported by Claude. Source and changelog: [github.com/miff88/wow-forever-addons](https://github.com/miff88/wow-forever-addons)
