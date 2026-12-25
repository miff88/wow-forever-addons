# Plate Threat

**See how close you are to pulling aggro on every enemy, before it happens.** Plate Threat shows your threat percentage beside each enemy nameplate during combat, a retail-style threat box on your target frame, and a warning when aggro is about to change hands.

Made for **World of Warcraft: Forever**. Works on every class: damage dealers watching their threat, healers, and tanks checking they've got everything.

## Features

### Threat on every nameplate
- Your threat percentage next to each enemy's health bar while you're in combat. 100% means you have aggro.
- Sits on the left of the health bar, clear of the level box and of other nameplate icons above the bar, or on the right if you prefer (Side of the health bar, on the settings page).
- Coloured by threat level (green, yellow, orange, red). When the game hides the exact number, the colour comes from your threat status instead: green while you're safe, yellow once you're above the tank.
- Only shows on mobs you're actually on the threat table for.

### Threat on your target frame
- A small threat box on top of the default target frame, coloured by your threat level, like retail's.
- Can be turned off or nudged left, right, up or down if it doesn't line up with your setup.

### Aggro warning in groups
- In a party or raid, a big flashing message and a sound when aggro is about to change hands.
- Not tanking: "About to pull aggro" when you're above the tank, and "You have aggro!" when a mob turns to you.
- Tanking: "Losing aggro" when someone is close to taking a mob, and "Lost aggro!" once they have. Counts how many mobs, e.g. "Lost aggro on 2!", and names a single one: "Lost aggro: Defias Thug!".
- **The mob is marked on its nameplate:** a pulsing border round its health bar and a warning sign, orange while it's slipping and red once it's gone, so you can see which one to taunt.
- Treats you as the tank in Defensive Stance, Bear Form or Dire Bear Form, with Righteous Fury on, or with a tank role. You can also set it yourself.
- The early warnings and the sound can each be turned off, and the message can be moved and resized.

### Threat list for your group (optional)
- A small, movable list of everyone in your party or raid on your target's threat list: class-coloured bars with their threat %, highest first, the tank marked.
- Shows in combat in a group. Off unless you turn it on.
- When Forever hides the numbers, the bars still fill, and the list keeps your group's order with the tank first.

### Easy to set up
- Full settings page under Options > AddOns, with an entry on the minimap's addon button.
- Choose the side of the health bar, font size and gap.
- Test mode shows everything without fighting: sample numbers on every nameplate, the target box, the aggro warning with its marked nameplates, and the threat list if it's on.

## Commands

| Command | What it does |
|---|---|
| `/pth` | Open settings |
| `/pth test` | Show sample numbers, target box, aggro warning and threat list |
| `/pth left` / `/pth right` | Which side of the health bar |
| `/pth size <n>` | Font size |
| `/pth gap <n>` | Gap from the health bar |
| `/pth portrait` | Turn the target frame box on or off |
| `/pth warn` | Turn the aggro warning on or off |
| `/pth tank` / `/pth dps` / `/pth auto` | Who the warning treats you as |
| `/pth move` | Move the warning |
| `/pth list` | Turn the threat list on or off |
| `/pth help` | All commands |

## Good to know
- WoW Forever hides exact threat values from addons. Plate Threat displays the percentage the game provides, so it can't show how far ahead of the next player you are, and once you have aggro it reads 100%.
- Colours depend on the game sharing either the threat value or your threat status; if it hides both, the number shows in white.
- Inside dungeons and raids, Forever may hide threat on nameplates, so the numbers can drop out there. The aggro warning uses the game's threat status, which it usually still shares.
- The nameplate numbers need enemy nameplates switched on (V by default). The target frame box needs the default target frame.

## More WoW Forever addons
- **[Proc City](https://www.curseforge.com/wow/addons/proc-city)**: your procs as a row of icons for every class, even in combat: Overpower on the mob that dodged you, Clearcasting, Shadow Trance, Spearing Strike on Giants and more.
- **[Mage Services](https://www.curseforge.com/wow/addons/mage-services)**: catches portal, food and water requests in chat, with one-click invite, whisper and portal.
- **[Craft Services](https://www.curseforge.com/wow/addons/craft-services)**: catches enchant, craft and lockbox requests in chat, checks your recipes and mats, and follows each customer to payment.
- **[Buff Notice](https://www.curseforge.com/wow/addons/battle-shout-notice)**: an icon when your class buffs or raid consumables are missing or running out, plus the biome you're in.
- **[Kick Tally](https://www.curseforge.com/wow/addons/kick-tally)**: announces your successful interrupts and counts your group's kicks.
- **[Kill Clock](https://www.curseforge.com/wow/addons/kill-clock)**: how long until your target dies, and until it reaches execute range.
- **[Target Arrow](https://www.curseforge.com/wow/addons/target-arrow)**: an arrow over your target so you can find it in any crowd.
- **[LFG Whereabouts](https://www.curseforge.com/wow/addons/lfg-whereabouts)**: each player's current zone in the group finder, coloured by how far they are from the dungeon they're queued for.
- **[Loot the Real](https://www.curseforge.com/wow/addons/loot-the-real)**: a reminder the moment a dungeon boss dies to loot your Tarnished Undermine Real, with a sound of your choice.
- **[Party CC](https://www.curseforge.com/wow/addons/party-cc)**: shows who in your group is stunned, feared, silenced or interrupted, and warns you loudly when it's the healer.
- **[What Biome](https://www.curseforge.com/wow/addons/what-biome)**: which biome you're in, and which of your biome items it boosts, equipped or in your bags.

Created by Miff, supported by Claude. Source and changelog: [github.com/miff88/wow-forever-addons](https://github.com/miff88/wow-forever-addons)
