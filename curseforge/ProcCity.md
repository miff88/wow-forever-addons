# Proc City

**See your procs the moment they happen, even in combat.** Proc City shows your procs as a movable row of icons and lights their buttons on your action bars. Overpower also marks the mob that dodged you.

Made for **World of Warcraft: Forever**. Every class.

![Proc City: the row of icons with time left, Overpower on the nameplates of mobs that dodged, and the buttons to press lit](https://media.forgecdn.net/attachments/2330/648/proccity-jpg.jpg)

## Features

- **Warriors:** Overpower after a mob dodges you (every charge, Bloodthrill procs included), Revenge after you block, dodge or parry, and Victory Rush after a kill.
- **Spearing Strike:** Forever's new Arms ability lights up while you're targeting a Giant or Dragonkin, where it hits for an extra 80% weapon damage, and goes out when it's on cooldown.
- **Rogues:** Riposte. **Hunters:** Counterattack and Mongoose Bite.
- **Mages:** Clearcasting, Presence of Mind, and Forever's Heating Up and Missile Barrage.
- **Druids:** Clearcasting (Omen of Clarity), Nature's Swiftness, Nature's Grace and Forever's Eclipse.
- **Shamans:** Clearcasting, Nature's Swiftness and Forever's Maelstrom Weapon.
- **Warlocks:** Shadow Trance (Nightfall) and Forever's Decimation. **Priests:** Inner Focus. **Paladins:** Forever's Infusion of Light.
- **Anything else the game lights up** on your action bars shows too, with its own icon.
- **More abilities your target is weak to:** Exorcism and Holy Wrath on Undead and Demons, Turn Undead and Shackle Undead, Banish and Enslave Demon, Hibernate and Soothe Animal, Scare Beast. They show while you're targeting that type of enemy, with their buttons lit. In dungeon fights, where the game hides a mob's type, Proc City learns it before the pull from the nameplates on screen and your target. Raids hide it even before the pull, so there Proc City goes by where you are: every enemy in Onyxia's Lair counts as Dragonkin, and so does every Blackwing Lair boss.
- **Only when you can press it:** an ability on cooldown stays out of the row and off your bars until it's ready again. The global cooldown doesn't count.
- **Overpower on the right mob:** an Overpower icon sits above the nameplate of the mob that dodged you, including white swings your target dodges and Whirlwind and Cleave dodges on mobs you aren't targeting. Dodges against other players are ignored.
- **Doesn't drop early:** a second dodge or parry restarts the timer, and Overpower, Riposte, Revenge, Counterattack and Mongoose Bite stay up for as long as the game says you can still cast them, even if the dodge or parry itself wasn't seen.
- **Button glow:** the spell to press lights up (Overpower, Shadow Bolt during Shadow Trance, Pyroblast with Heating Up...), on Blizzard bars, Bartender4, ElvUI and Dominos.
- **Pinned:** pin the ones you build around and they keep their place, greyed out while they're down.
- **Your sound:** pick one of the game's sounds or any SharedMedia sound you have (BigWigs, WeakAuras and SharedMedia packs add them), with its own choice for the Overpower dodge.
- **Big text (optional):** "OVERPOWER!" across the screen when a proc lights up, with its size and spot your choice.
- Icons grow to the right or left, with an optional clock sweep. Drag it anywhere; test mode shows sample icons and plays the sound, big text, button glow and Overpower nameplate icon.

![Proc City settings: what's new and the row's layout](https://media.forgecdn.net/attachments/2330/649/proccity_settings-jpg.jpg)

![Proc City settings: what to show, button glow and the Overpower nameplate icon](https://media.forgecdn.net/attachments/2330/650/proccity_settings2-jpg.jpg)

## How it works in combat
WoW Forever hides your buffs from addons in combat. Proc City doesn't need them: it sees each proc through what it does to your spells, which Forever doesn't hide. Clearcasting makes your next spell cost nothing, Shadow Trance makes Shadow Bolt instant, Heating Up makes Pyroblast cast faster. It learns each spell's normal cost and cast time for your character, so it works with your ranks and talents.

Procs with no effect on a spell (Flurry, Crusader, Enrage) can't be seen this way. For those, use the game's own **Cooldown Manager**: Options > Gameplay > Advanced, then add them to its Tracked Buffs.

## Commands

| Command | What it does |
|---|---|
| `/proc` | Open settings |
| `/proc test` | Show test icons |
| `/proc move` / `/proc lock` | Move the icons |
| `/proc grow left` or `right` | Which way the icons grow |
| `/proc size <n>` | Icon size |
| `/proc reset` | Put the row back in its default spot |
| `/proc list` | What's shown for your class |
| `/proc off <name>` / `/proc on <name>` | Hide or show one |
| `/proc pin <name>` / `/proc unpin <name>` | Keep it on screen, greyed out while it's down |
| `/proc glow` | Turn the action button glow on or off |
| `/proc plates` | Turn the Overpower nameplate icon on or off (warriors) |
| `/proc debug` | What Proc City sees |

## More WoW Forever addons
- **[Mage Services](https://www.curseforge.com/wow/addons/mage-services)**: catches portal, food and water requests in chat, with one-click invite, whisper and portal.
- **[Craft Services](https://www.curseforge.com/wow/addons/craft-services)**: catches enchant, craft and lockbox requests in chat, checks your recipes and mats, and follows each customer to payment.
- **[Buff Notice](https://www.curseforge.com/wow/addons/battle-shout-notice)**: an icon when your class buffs or raid consumables are missing or running out, plus the biome you're in.
- **[Kick Tally](https://www.curseforge.com/wow/addons/kick-tally)**: announces your successful interrupts and counts your group's kicks.
- **[Kill Clock](https://www.curseforge.com/wow/addons/kill-clock)**: how long until your target dies, and until it reaches execute range.
- **[Plate Threat](https://www.curseforge.com/wow/addons/plate-threat)**: your threat on every enemy nameplate, and a group warning that marks the mob you're losing or about to pull.
- **[Target Arrow](https://www.curseforge.com/wow/addons/target-arrow)**: an arrow over your target so you can find it in any crowd.
- **[LFG Whereabouts](https://www.curseforge.com/wow/addons/lfg-whereabouts)**: each player's current zone in the group finder, coloured by how far they are from the dungeon they're queued for.
- **[Loot the Real](https://www.curseforge.com/wow/addons/loot-the-real)**: a reminder the moment a dungeon boss dies to loot your Tarnished Undermine Real, with a sound of your choice.
- **[Party CC](https://www.curseforge.com/wow/addons/party-cc)**: shows who in your group is stunned, feared, silenced or interrupted, and warns you loudly when it's the healer.
- **[What Biome](https://www.curseforge.com/wow/addons/what-biome)**: which biome you're in, and which of your biome items it boosts, equipped or in your bags.

Created by Miff, supported by Claude. Source and changelog: [github.com/miff88/wow-forever-addons](https://github.com/miff88/wow-forever-addons)
