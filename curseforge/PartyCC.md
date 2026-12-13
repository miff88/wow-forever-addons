# Party CC

**Know the moment your healer can't heal.** Party CC lists who in your group is crowd controlled, puts up a big warning when it's the healer (silences included), and can tell your group when you're CC'd.

Made for **World of Warcraft: Forever**. Works on every class.

![The Party CC healer warning, "Healer silenced!", and the list of who's CC'd](https://media.forgecdn.net/attachments/2329/100/partycc-jpg.jpg)

## Features
- **The healer can't heal:** a big red warning and a sound for as long as it lasts: "Healer silenced!", "Healer stunned!", "Healer feared!", "Healer interrupted!", "Healer mind controlled!"
- **Who's CC'd:** a small, movable list of group members who are stunned, feared, polymorphed, asleep, silenced, interrupted, mind controlled or banished, with the spell's icon and a timer when the game gives one.
- **On the party frames:** the CC's icon and time left on each party member's frame too, with a red edge for the healer.
- **Only loss of control counts.** Slows, roots and disarms never do, and neither does a cast stopped by moving.
- **Tell your group when you're CC'd:** "Healer stunned (Hammer of Justice)!" or "I'm feared!" in party, raid or instance chat. On by default when you're the healer, and you can set it to always or never, or write your own message.
- **Finds the healer for you:** whoever has the healer role, or, in a group with no roles, the only healing class. Or target them and pick them yourself.
- **Off in battlegrounds** by default, so it stays out of the way in PvP. One tick turns it back on there.
- Your choice of sound, sizes for the warning and the list, and a settings page under Options > AddOns.

![Party CC settings: the healer warning and the party list](https://media.forgecdn.net/attachments/2329/101/partycc_settings-jpg.jpg)

![Party CC settings: telling your group when you're CC'd](https://media.forgecdn.net/attachments/2329/102/partycc_settings2-jpg.jpg)

## Commands

| Command | What it does |
|---|---|
| `/pcc` | Open settings |
| `/pcc test` | Show a test list, healer warning and frame icons |
| `/pcc move` / `/pcc lock` / `/pcc reset` | Place the warning and the list |
| `/pcc healer` | Make your target the healer (`/pcc healer <name>`, `/pcc healer auto`) |
| `/pcc announce healer` / `always` / `off` | When to say in chat that you're CC'd |
| `/pcc on` / `/pcc off` | Turn the list and the warning on or off |
| `/pcc bg on` / `/pcc bg off` | Use it in battlegrounds, or not (off there by default) |
| `/pcc status` | Who's the healer and who's CC'd |
| `/pcc probe` | What the game is telling addons about CC right now |
| `/pcc help` | All commands |

## Good to know
- WoW Forever hides most aura details from addons in combat. Party CC uses the game's loss of control data, the debuff names, whether someone is mind controlled and whether someone's cast was interrupted. If the game won't say what an effect is, Party CC stays quiet rather than guess.
- The game doesn't let addons post in chat during boss fights, so CC in those isn't announced.
- In a raid it watches your own group (party 1 to 4).

## More WoW Forever addons
- **[Proc City](https://www.curseforge.com/wow/addons/proc-city)**: your procs as a row of icons for every class, even in combat: Overpower on the mob that dodged you, Clearcasting, Shadow Trance, Spearing Strike on Giants and more.
- **[Plate Threat](https://www.curseforge.com/wow/addons/plate-threat)**: your threat on every enemy nameplate, and a group warning that marks the mob you're losing or about to pull.
- **[Kick Tally](https://www.curseforge.com/wow/addons/kick-tally)**: announces your successful interrupts and counts your group's kicks.
- **[Kill Clock](https://www.curseforge.com/wow/addons/kill-clock)**: how long until your target dies, and until it reaches execute range.
- **[Loot the Real](https://www.curseforge.com/wow/addons/loot-the-real)**: a reminder the moment a dungeon boss dies to loot your Tarnished Undermine Real, with a sound of your choice.
- **[LFG Whereabouts](https://www.curseforge.com/wow/addons/lfg-whereabouts)**: each player's current zone in the group finder, coloured by how far they are from the dungeon they're queued for.
- **[Target Arrow](https://www.curseforge.com/wow/addons/target-arrow)**: an arrow over your target so you can find it in any crowd.
- **[Buff Notice](https://www.curseforge.com/wow/addons/battle-shout-notice)**: an icon when your class buffs or raid consumables are missing or running out, plus the biome you're in.
- **[Mage Services](https://www.curseforge.com/wow/addons/mage-services)**: catches portal, food and water requests in chat, with one-click invite, whisper and portal.
- **[Craft Services](https://www.curseforge.com/wow/addons/craft-services)**: catches enchant, craft and lockbox requests in chat, checks your recipes and mats, and follows each customer to payment.
- **[What Biome](https://www.curseforge.com/wow/addons/what-biome)**: which biome you're in, and which of your biome items it boosts, equipped or in your bags.

Created by Miff, supported by Claude. Source and changelog: [github.com/miff88/wow-forever-addons](https://github.com/miff88/wow-forever-addons)
