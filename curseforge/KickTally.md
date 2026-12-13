# Kick Tally

**Know when your kick landed, and who's pulling their weight.** Kick Tally announces your successful interrupts in chat and keeps a small window with how many kicks each person in your party or raid has landed.

Made for **World of Warcraft: Forever**. Every class.

## Features

### Your kicks
- Announces each successful interrupt: "Pummel interrupted Defias Pillager's Fireball!"
- Post to auto (instance, raid or party chat), party, raid, instance, say or yell, or just your own chat window.
- Edit the message with `{target}`, `{spell}`, `{ability}` and `{count}`.
- Tells you (only you) when your kick didn't interrupt anything.
- Optional sound.

### The group's kicks
- A window styled like the game's own damage meter: class-coloured bars, C / O for this fight or overall, and a minimise button. Hover a row to see what that player kicked.
- Resize it by dragging the corner, and scroll with the mouse wheel when there are more players than fit.
- Show or hide it, or only show it in a party or raid. Bar height and background opacity are adjustable.
- **Interrupt cooldowns** count down over the class icons: yours, and your group's when they run Kick Tally too. See at a glance whose kick is up next.
- **Kick ready:** a green tick on everyone whose interrupt is off cooldown, and the window's title names who's up next: the ready kicker who used theirs longest ago.
- **More accurate with friends:** group members who also run Kick Tally send you their kicks directly, so their counts are exact instead of worked out from timing.
- `/ktally report` posts the tally to your group, and it can post a boss fight's tally automatically when the boss dies.

### What counts
- Pummel, Shield Bash, Kick, Counterspell, Earth Shock, Spell Lock, Feral Charge and Silence.
- Stuns and fears that stop a cast count too (you can turn this off): Hammer of Justice, Bash, Concussion Blow, Kidney Shot, Gouge, War Stomp, Intimidation and more.

## Commands

| Command | What it does |
|---|---|
| `/ktally` | Open settings |
| `/ktally test` | Sample window and message (drag and resize it even when locked) |
| `/ktally report` / `/ktally report total` | Post this fight's (or all) kicks to the group |
| `/ktally lock` / `/ktally unlock` | Lock or move the window |
| `/ktally show` / `/ktally hide` | Show or hide the window |
| `/ktally reset` / `/ktally reset position` | Clear all kick data (also in the window's C / O and gear menus) or reset the window position |
| `/ktally debug` | Print the casts and interrupts it sees |

## Good to know
- WoW Forever doesn't let addons read the combat log. Your own kicks are exact: Kick Tally sees your interrupt and the enemy's cast stopping. In combat the game hides which spells other players cast, so their kicks are counted when their cast lands at the same moment an enemy's cast is interrupted.
- Keep enemy nameplates on (V) so it sees every enemy, not just your target.
- The game blocks addon chat messages during boss fights. There your kicks show in your own chat window instead.
- In dungeon fights the game hides enemies' names and spells from addons. Kick Tally remembers names it saw before the pull and uses raid markers; a kick it can't name stays in your own chat window unless you turn on posting it anyway.
- Say and yell only work inside dungeons and raids; outdoors the game blocks addons from using them.

## More WoW Forever addons
- **[Proc City](https://www.curseforge.com/wow/addons/proc-city)**: your procs as a row of icons for every class, even in combat: Overpower on the mob that dodged you, Clearcasting, Shadow Trance, Spearing Strike on Giants and more.
- **[Mage Services](https://www.curseforge.com/wow/addons/mage-services)**: catches portal, food and water requests in chat, with one-click invite, whisper and portal.
- **[Craft Services](https://www.curseforge.com/wow/addons/craft-services)**: catches enchant, craft and lockbox requests in chat, checks your recipes and mats, and follows each customer to payment.
- **[Buff Notice](https://www.curseforge.com/wow/addons/battle-shout-notice)**: an icon when your class buffs or raid consumables are missing or running out, plus the biome you're in.
- **[Kill Clock](https://www.curseforge.com/wow/addons/kill-clock)**: how long until your target dies, and until it reaches execute range.
- **[Plate Threat](https://www.curseforge.com/wow/addons/plate-threat)**: your threat on every enemy nameplate, and a group warning that marks the mob you're losing or about to pull.
- **[Target Arrow](https://www.curseforge.com/wow/addons/target-arrow)**: an arrow over your target so you can find it in any crowd.
- **[LFG Whereabouts](https://www.curseforge.com/wow/addons/lfg-whereabouts)**: each player's current zone in the group finder, coloured by how far they are from the dungeon they're queued for.
- **[Loot the Real](https://www.curseforge.com/wow/addons/loot-the-real)**: a reminder the moment a dungeon boss dies to loot your Tarnished Undermine Real, with a sound of your choice.
- **[Party CC](https://www.curseforge.com/wow/addons/party-cc)**: shows who in your group is stunned, feared, silenced or interrupted, and warns you loudly when it's the healer.
- **[What Biome](https://www.curseforge.com/wow/addons/what-biome)**: which biome you're in, and which of your biome items it boosts, equipped or in your bags.

Created by Miff, supported by Claude. Source and changelog: [github.com/miff88/wow-forever-addons](https://github.com/miff88/wow-forever-addons)
