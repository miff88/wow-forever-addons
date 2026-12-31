# Changelog

## 2027-01-01

Mage Services 2.8.0 (suggestion on CurseForge)
- Export to CSV: the button under Earnings on the settings page, or `/ms export`, opens your trades and totals in a box to copy into a spreadsheet. The game doesn't let addons save files, so it's copy and paste.
- Each paid customer trade is now recorded for it: date, time, character, customer, service, city, gold and items. It keeps the newest 2,000. Trades before this version were only kept as totals, and those are in the export too. `/ms earnings reset all yes` clears the recorded trades as well.

## 2026-12-28

Loot the Real 1.3.2 (bug report on CurseForge)
- The banner goes away more reliably once you've looted a boss with no Real. It only knew a boss's corpse by the name of the fight, so a fight named differently, or a corpse you weren't targeting or pointing at, left the banner up. Now it uses the boss's ID and where the loot came from, and falls back to the name.
- The banner also goes away by itself after a minute. You're still reminded when you pull the next boss and when you leave. "Seconds before it goes away by itself" on the settings page changes the time, and 0 keeps it up as before.
- With a delay set, the reminder no longer comes back after every later fight.

## 2026-12-25

Plate Threat 1.7.4 (bug report on CurseForge)
- The threat number on nameplates and the target frame box get a colour even when the game hides the exact value. Forever was hiding every threat number for DPS players, so the percentage stayed white as it climbed. It now falls back to your threat status, which the game still shares: green while you're safe, yellow once you're above the tank, orange and red when tanking.

## 2026-12-24

Mage Services 2.7.0 (suggestion and bug report on CurseForge)
- Post your advert in any channel. "Post it in" under Advertise on the settings page now lists every channel you're in by number (/5, /6, /7 and so on) as well as Trade, General, say and yell, and `/ms adchannel 6` (or a channel name) picks one too. The choice is kept by channel name, so it still works if the number changes.
- Portals you haven't learned yet count as "can't help" again, so auto-invite leaves those people alone and the portal button doesn't offer them. A level 40 mage was getting people who wanted Thunder Bluff, because once you know one portal the game lists all of them in the Portals flyout, learned or not. Mage Services now checks the flyout's own entry for each portal.

## 2026-12-23

What Biome 1.3.0 (suggestion on CurseForge)
- No more chat notes about boosted items while you're on a flight path. Flying over places used to bring a note for each one with an item in your bags boosted there; now it waits and tells you about the place where you land. To hear about every place you fly over, untick "Not while I'm on a flight path" under What it shows on the settings page (`/whatbiome`).

## 2026-12-19

What Biome 1.2.2
- 15 more biome items count: they glow where they're boosted and their tooltip says whether the bonus is active here. Haunted: Loop of Lingering Echoes, Phantomspeaker Mask. The others are known so far only by their bonus (the game shows their names): Forest and Grassland (Grovewalker, Foreststalker, Guidance of Ursoc, Wisdom of Ursol), Snowy (Fang of the Forlorn, Froststrider, Bitter Cold, Snowrunners), Mountainous (Living Granite, Pauldrons of Shattered Summits, Talusguard), Marsh and Swamp (Sporebloom) and Wasteland (Fallen Grove Walker).
- They come from the same test server data (client 1.60.2) as Hyjal Summit and The Barrow Deeps, as published by Forever Codex.

Buff Notice 2.7.2
- The same biome data: 15 more biome items glow where they're boosted and say so in their tooltip, among them Loop of Lingering Echoes and Phantomspeaker Mask (Haunted).

## 2026-12-18

Mage Services 2.6.2 (bug report on CurseForge)
- Fixes the ADDON_ACTION_FORBIDDEN error from the marker over your head. The game doesn't let an addon put a raid marker on you by itself, so 2.6.0's marker never went on and showed that error instead. Now, once someone you invited joins, a small marker button (your chosen marker, Star to start with) appears under the portal button: click it to put the marker on. You can bind a key to it too ("Put your marker over your head" under Mage Services in Key Bindings). Right-click hides it until the group breaks up. Still once per group, still left alone if you already wear a marker, and "Offer a marker over your head once a customer joins your group" under Runes and your group turns it off.

## 2026-12-17

Mage Services 2.6.1 (bug report on CurseForge)
- Auto-invite no longer invites customers again once they've had their port and left the group. It happened when someone whispered or posted again afterwards ("thanks for the port to UC"), and, with a customer limit set, when "remove customers once they've gone through" took them out of the group while their request was still in the list. Now anyone you invited who's been in your group in the last half hour is left alone by auto-invite, and so is anyone whose invite is still waiting for an answer. Someone who missed or declined the invite can still be invited when they ask again, and the Invite button always works.

What Biome 1.2.1
- Hyjal Summit (Forest and Grassland, Mountainous) and The Barrow Deeps (Haunted, Cavernous) now show their biomes, and so do 12 areas inside them: Southern Peaks (Snowy), Verdant Labyrinth (Haunted), The Undergrove (Marsh, Haunted, Cavernous), Blackmaw Den, Fungi Forest and Lair of the Seer (Forest, Marsh), Silken Hollow (Marsh), Lucent Grotto, Seat of the Raven and Shimmering Cavern (Snowy, Cavernous), Vault of Chains and Vor'danaar Prison (Wasteland, Cavernous). Other areas, The Rootspire included, go by their raid's.
- They come from the test server's game data (client 1.60.2), not the live game's yet, so they show with "(reported)" and your items there as likely boosted until the live game confirms them.

Buff Notice 2.7.1
- The same biome data: Hyjal Summit, The Barrow Deeps and 12 areas inside them now show their biomes, marked "(reported)" until the live game confirms them.

Mage Services 2.6.0 (two suggestions on CurseForge)
- Whisper on auto-invite: tick "Whisper them your reply when they're invited automatically", under When someone asks on the settings page. When auto-invite brings someone in, they get your reply (the same one the Whisper button uses, "Hi Lil, I can port you to Undercity. Sending you an invite now."), so people who asked in Trade or General know who the invite is from. It works for the invite when a place opens up under the customer limit too. Someone who whispered you and just got an automatic reply isn't sent it twice. Off by default.
- Marker over your head, on by default: once someone you invited from Mage Services joins your group, a raid marker (Star to start with) goes on you so they can spot you in a crowd. Pick another marker, or turn it off, with "Put a marker over your head once a customer joins your group" under Runes and your group. Once per group: take it off and it stays off until the group breaks up. A marker you're already wearing is left alone. In a raid you need to be leader or assistant.

## 2026-12-14

Buff Notice 2.7.0
- Buff Notice now has priority over What Biome. With both installed, Buff Notice keeps the biome line, the glow and the tooltip line, and What Biome 1.2.0 switches itself off, so the two no longer fight over them. With What Biome 1.1.1 or older still installed, Buff Notice says in chat to update it.
- Settings: the glow and tooltip options have their own Biome gear section, under Biome, so the Biome section is just the line: what it shows, its look and where it sits.

What Biome 1.2.0
- With Buff Notice 2.7.0 or newer installed too, What Biome switches itself off: no line, glow, tooltip line or chat note about boosted items. It says so in chat at login and on its settings page, which points to Buff Notice's Biome settings. `/whatbiome where` and `/whatbiome items` still work. To use What Biome instead, disable Buff Notice. With an older Buff Notice, which steps aside on its own, What Biome stays on.

## 2026-12-13

What Biome 1.1.1
- Rusthowl's Worn Collar now counts in Mount Hyjal, like the other zone items: it lights up there and its tooltip says so.
- The Undergrove in Hyjal Summit is back to "not known yet", naming the area. The one guide that gave it Marsh and Swamp (Warcraft Tavern) no longer does, so nothing backs it. The Rootspire and Southern Peaks still show "(reported)".

Buff Notice 2.6.1
- The same biome data: Rusthowl's Worn Collar counts in Mount Hyjal, and The Undergrove in Hyjal Summit is back to "not known yet".

Mage Services 2.5.0 (suggestion on CurseForge)
- Auto-invite limit: "At most this many customers at a time", under When someone asks on the settings page, or `/ms invitemax <number>`. Set it to 1 and auto-invite brings in one customer, then waits until they've left the group before inviting the next person still in the list. It counts customers you invited and invites waiting for an answer, not friends you grouped yourself. Any (0) means no limit, as before.

## 2026-12-12

What Biome 1.1.0
- Your items boosted where you are now glow, with a pulsing green edge, in your bags, bank and character window. It updates as you move between zones and areas, so you can see what to swap in.
- A biome item's tooltip says whether its bonus is active here (green), or where it would be (grey). It works anywhere you hover an item, bag addons included.
- Both are on by default and can be turned off under What it shows. The glow is on the game's own bags; bag addons draw their own slots and aren't covered yet.

Buff Notice 2.6.0
- Biome items boosted where you are now glow, with a pulsing green edge, in your bags, bank and character window, and a biome item's tooltip says whether its bonus is active here, or where it would be. Both are on by default, under Biome on the settings page. With What Biome installed it does both instead, so you never get two.

## 2026-12-11

What Biome 1.0.1
- Three Hyjal Summit areas now show their biome: The Rootspire (Forest and Grassland), The Undergrove (Marsh and Swamp) and Southern Peaks (Snowy). Only one guide (Warcraft Tavern) reports them so far, so the text says "(reported)" and your items there show as likely boosted, until the game's data or a second source confirms them. The rest of Hyjal Summit and The Barrow Deeps still names the area you're in.

Buff Notice 2.5.3
- The biome line now covers three Hyjal Summit areas: The Rootspire (Forest and Grassland), The Undergrove (Marsh and Swamp) and Southern Peaks (Snowy). Only one guide (Warcraft Tavern) reports them so far, so the line says "(reported)" until the game's data or a second source confirms them.

## 2026-12-08

Mage Services 2.4.0 (suggestions on CurseForge)
- A minimap icon: click to show or hide the request window, right-click for settings, drag it round the minimap. While the window's hidden, requests still alert you and the icon shows how many are waiting. Turn it off on the settings page or with `/ms icon`.
- Clicking Mage Services on the minimap's addon button shows or hides the window too (right-click for settings), and so do `/ms show`, `/ms hide` and a new key binding. Shown by hand, the window stays up as a slim bar until you close it with x.
- Ignore players: shift-click the x on a request, type their name under Ignored players on the settings page, or `/ms ignore <name>` (or with them targeted). They're never listed, alerted, invited or replied to, on any of your characters. `/ms ignored` lists them and `/ms unignore` takes someone off.

## 2026-12-10

Buff Notice 2.5.2
- Where the biome isn't known yet (Hyjal Summit, The Barrow Deeps), the biome line says so and names the area you're in, like Verdant Labyrinth or Southern Peaks. On for everyone once; turn it off under Biome if you'd rather.

Buff Notice 2.5.1
- Updating while the game is running no longer stops Buff Notice starting up. 2.5.0 added new files, which the game only loads when it starts, so after a `/reload` Buff Notice's startup stopped partway (no biome line, settings page not built). Now it starts normally without the biome line and asks you to restart the game to finish.

Plate Threat 1.7.3
- The same for anyone updating from before 1.7.0 without restarting: the threat list buttons wait for a restart instead of erroring.

Proc City 2.3.6
- The same for anyone updating from before 2.3.0 without restarting: the sound list waits for a restart instead of erroring.

What Biome 1.0.0
- New addon: which biome you're in (forest, desert, haunted...), as movable text with your choice of font, size, outline and colours.
- Your biome items that are boosted here, green if equipped and orange if in your bags, and a note in chat when one in your bags is boosted where you've arrived. Hover for every biome item you have and where it counts.
- Uses the game's own biome data for every zone, town, dungeon, raid and battleground. Hyjal Summit, The Barrow Deeps and Volcanic places aren't known yet.

Buff Notice 2.5.0
- Shows the biome you're in, so you know when biome gear gets its bonus. Move it anywhere and pick its font, size, outline and colours (settings page, under Biome). Hidden when What Biome is installed, which shows it instead.
- Test shows the biome line too. `/bsn biome` turns it on or off, `/bsn biome move|lock|reset` places it.

Proc City 2.3.5
- Raids: Forever hides a mob's type, name and ID there even before the pull (seen in Onyxia's Lair), so Proc City goes by where you are. Every enemy in Onyxia's Lair counts as Dragonkin, and so does every Blackwing Lair boss, so Spearing Strike (and Hibernate) light up there.
- `/proc debug` shows the instance and whether your target is a boss.

Buff Notice 2.4.4
- Names under the icons no longer run into each other. Raid consumables use short names (Flask, Str, Agi, AP, Spell, Food, MH, OH), and every name stays within its own icon, wrapping or trimming if it's long.
- Names have an outline so they read over any background, and stay solid while a missing icon pulses.
- Missing icons pulse together instead of out of step.

## 2026-12-07

Settings pages tidied across the addons: each one now reads top to bottom from what the addon does, to how it tells you, to how it looks, with sizing, moving and Test together in the last section and a line saying what Test shows.

Buff Notice 2.4.3
- Settings in order: Your buffs, Raid consumables, Other consumables, Argent Dawn trinket, then Icons.
- Juju Power, Juju Might and R.O.I.D.S. each get their own box under Raid consumables, marked optional. If you'd turned on 2.4.1's switch, the ones for your class stay on.
- A Show the reminder button for the Argent Dawn trinket.

Proc City 2.3.4
- Settings in order: what to show, what stays on screen, alerts, Overpower (warriors), then the icons with Move and Test.

Plate Threat 1.7.2
- The Test button has its own section at the bottom.

Kill Clock 1.2.1
- Settings in order: when to show it, execute range, focus clock, nameplates, look, then position and test.

Kick Tally 1.5.2
- Window size, position and Test have their own section.
- While testing, a locked window can still be dragged and resized, so you can place it.

Party CC 1.3.2
- Sizes, Move, Reset positions and Test are together at the bottom. Move turns into Lock while you're placing them.
- Testing on your own puts the healer's sample icon on your player frame, so you can see it.

Mage Services 2.3.3
- Settings in order: what to look for and who counts, where requests come from, how you're told, replies, trading, payments, your group, advertising, earnings, then the window and test.

Craft Services 1.2.1
- Settings in order: your professions, where requests come from, how you're told, prices and replies, trading, advertising, earnings, then the window and test.

Loot the Real 1.3.1
- Test and Move work even with reminders turned off.
- Move turns into Lock while you're placing the banner, and there's a Reset position button.

Buff Notice 2.4.2
- Preview raid consumables anywhere: the button under Raid consumables, or `/bsn raid`. It checks your real buffs, bags and weapons and the icons can be clicked, so you can try it before a raid. Test mode shows sample consumable icons too.
- Track consumables of your own: type the item's name under Raid consumables, or `/bsn add` and shift-click it (`/bsn remove <number>`, `/bsn consumes`). Each gets its own icon and one-click use; a stone or oil of your own is checked on your main-hand weapon. Untick the suggested ones to track only your own.

Buff Notice 2.4.1
- Optional: also track Juju Power, Juju Might and R.O.I.D.S. (turn it on under Raid consumables). Each has its own icon on top of the elixirs, and a click uses a Juju on you, whatever you're targeting.

Buff Notice 2.4.0
- Raid consumables. In raids, an icon for each consumable your class uses that you're missing or that has under 5 minutes left: flask, the elixir for each stat, food, and a stone or oil on each weapon (the off hand only when you hold a weapon there). Out of combat, since Forever hides buffs in combat.
- Click one to use it from your bags. A stone or oil goes straight onto the right weapon.
- Each class gets a suggested set from the WoW Forever raid guides, including Forever's new elixirs (Grizzly, Phalanx, Greater Cleric's, Greater Mageblood, Nature Power, the Owl, Sages, Cunning, Ferocity, Distilled Firewater) and the Natural flasks. One slot per stat, since two elixirs for the same stat don't add up on Forever. Pick your own under Raid consumables, set the warning time, and turn it on for dungeons if you like.
- Buff names for Forever's new consumables are learned from the ones in your bags, so they're recognised even if the buff is named differently from the item.

Buff Notice 2.3.2
- Just the icons if you like: turn off "Show the buff's name under each icon" on the settings page (thanks Blesito).
- The icons now sit under the game's windows (bags, character, map) instead of on top of them. "Draw the icons above the game's windows" puts them back on top.

Mage Services 2.3.2
- Fewer wrong requests (thanks pektics). Other people's adverts are skipped even without "WTS": "mage here", "LF customers", "tips appreciated", "free ports", enchanters, and lines listing every city. That person's other lines are skipped for 20 minutes too, so an advertiser isn't auto-invited a minute later. Other mages are skipped as well.
- Portal requests for places a mage can't portal to (Dalaran, Shattrath, Exodar, Silvermoon, Theramore, Stonard) are skipped. A request that also names a city you can port to still counts.
- All three can be turned off under Who counts as a customer on the settings page.

Proc City 2.3.3
- Spearing Strike in dungeons, take two. Once you're fighting, the game hides a mob's type, name and ID from addons, so it has to be learned before the pull: Proc City now checks every nameplate on screen once a second while you're out of combat, keeps your target's type through the pull until you change target, and finds your target's nameplate more ways.
- `/proc debug` counts how many types the game showed out of combat and hid in combat where you are.

Proc City 2.3.2
- Spearing Strike (and the other abilities your target is weak to) lights up in dungeons too. The game hides a mob's creature type there, so Proc City learns it from nameplates as mobs come into view, your target and your mouseover, and remembers each kind of mob between sessions. Sunken Temple's dragonkin are known from the start.
- `/proc debug` says what the game will and won't tell about your target.

## 2026-12-06

LFG Whereabouts 1.4.0
- Works with LFG Forever: the zones it shows in its players list get the same distance colours (green close to their dungeon, yellow further on the same continent, red on another continent), and the fade if it's on. Delisted rows and zones the game hides keep LFG Forever's grey. Nothing of LFG Forever's is changed, and it can be turned off on the settings page.

Buff Notice 2.3.1
- Click to cast never tries a buff you can't cast yourself (another paladin's Blessing of Kings, another mage's Arcane Brilliance): it casts your own instead.

Proc City 2.3.1
- Turning big text on or off while the icons are unlocked shows or hides it to drag straight away.

Mage Services 2.3.1
- Clicking Trade again with the trade window open adds only stacks that aren't in it yet.

Party CC 1.3.1
- On the classic party frames the icon sits on the portrait instead of across the health bar.

Kick Tally 1.5.1
- "Next" in the title leaves out the realm name and stops short of the window's buttons.

Plate Threat 1.7.1
- Move the list shows it to drag even while the list is turned off.

Buff Notice 2.3.0
- Click a reminder icon to cast the missing buff (the rank you last cast), or to use your Cozy Sleeping Bag. Out of combat only, since the game doesn't let addons cast from new buttons in combat.
- While levelling: reminders for Well Fed and the sleeping bag's Well Rested, out of combat and only if you carry the food or the bag. Both can be turned off on the settings page.

Proc City 2.3.0
- Pick the alert sound: the game's own, or any SharedMedia sound you have (from BigWigs, WeakAuras or a SharedMedia pack). The Overpower dodge has its own choice.
- Optional big text across the screen when a proc lights up ("OVERPOWER!"), with its size and position your choice.

LFG Whereabouts 1.3.0
- Fade listings that are far away so the close ones stand out: just the ones on another continent, or everyone who isn't close. Off unless you turn it on.
- Listed under Group Finder in the AddOns list.

Mage Services 2.3.0
- A Trade button on water requests: it opens a trade with them and puts your conjured water (and food, if you like) in it.
- When a water customer opens a trade with you, the water goes in by itself. You still click Trade to finish.

Party CC 1.3.0
- The CC's icon and time left on each party member's frame as well as the list, with a red edge for the healer. Can be turned off.

Kick Tally 1.5.0
- A green tick on everyone whose interrupt is ready (warriors, rogues, mages and shamans, plus anyone once they've used one).
- The window title says who's up next: the ready kicker who used theirs longest ago.

Plate Threat 1.7.0
- Optional threat list for your target: everyone in your group on its threat list as bars, highest first, with the tank marked. Shows in combat in a group. Turn it on under Threat list, or `/pth list`.

Kill Clock 1.2.0
- Optional time to die on enemy nameplates: every mob you're fighting gets its own small countdown, below its health bar or to one side. Turn it on under Nameplates, or `/kclock plates`.

## 2026-12-04

Buff Notice 2.2.0
- Entering Scholomance or Stratholme without an Argent Dawn Commission, Seal of the Dawn or Rune of the Dawn on, a box reminds you, with a button to put it on in place of your bottom trinket.
- Entering any other dungeon or raid with one still on, a box warns you, with a button to put back the trinket it replaced.
- Both can be dismissed, show once a visit, wait until you're out of combat and can be turned off. `/bsn argent` shows the box.

Proc City 2.2.4
- Spearing Strike, and the other abilities your target is weak to, now count as known when the game reports a talent through any of its spell checks, not just one. It wasn't lighting up on Dragonkin.
- `/proc debug` now says, for each of them, whether you know it, whether your target matches, and whether it's on cooldown.

Party CC 1.2.0
- Only reacts to loss of control: stuns, fears, incapacitates, sleeps, mind control, silences, banishes and interrupts. Slows, roots, disarms and effects the game won't name no longer count, and the roots setting is gone.
- Interrupts count for everyone in the group: "Healer interrupted!" when the healer is kicked, and "Healer interrupted (Greater Heal)!" in chat when it's you. Moving or cancelling a cast doesn't count.

Party CC 1.1.1
- Fixed the wording of the chat line `/pcc test` prints.

## 2026-12-03

Party CC 1.1.0
- Turned off in battlegrounds by default: no list, healer warning or chat there. Untick "Turn off in battlegrounds" on the settings page, or `/pcc bg on`, to use it there.

Party CC 1.0.0 (new)
- A list of who in your group is stunned, feared, polymorphed, asleep, silenced, mind controlled or banished. Slows never count; roots only if you turn them on.
- A big warning and a sound while the healer can't heal: CC'd, silenced, locked out or mind controlled.
- Says in chat when you're CC'd ("Healer stunned (Hammer of Justice)!"). On by default when you're the healer; can be set to always or never.
- `/pcc probe` shows what the game tells addons about CC right now, to check how much of it Forever lets through in combat.

Target Arrow 1.4.0
- Pick your arrow: the game's glowing arrow (still the default), the minimap arrow, or seven new ones that ship with the addon: a block arrow, thin arrow, triangle, chevron, double chevron, diamond and map pin. They're white with a dark outline, so every one takes any colour and stands out on any background. The settings page shows each one next to its name.
- `/tarrow style <name>` picks one from chat. An arrow the game can't load falls back to the glowing arrow.
- The second arrow (focus or raid marker) uses the same arrow.

Loot the Real 1.3.0
- Mini bosses with no Real stop nagging. Clicking the reminder away means those bosses aren't brought up again (not on the next pull, and not in the list when you leave). And when the next boss dies, its reminder replaces the last one's instead of adding to it, unless the last one is a boss you've seen drop a Real.
- Learns which bosses have no Real: once a boss's corpse has been empty on two runs, it's skipped from then on. `/real status` lists them and `/real forget` clears them.
- Notices the corpse you loot by mouse-over too, not just your target.

Loot the Real 1.2.2
- Fixed the coin flying off the screen a second after the reminder pops up (which is why it looked like an empty box). The bob and the light sweep are now moved by hand each frame instead of with the game's Translation animations, which misbehave on this client. The coin still bobs, but stays in its box, and the sweep stays inside the banner.

Loot the Real 1.2.1
- Fixed the coin icon on the reminder showing as an empty box. The addon could remember the wrong currency ID from the loot window, and then asked the game for an icon that wasn't there. It now checks the ID really is the Undermine Real, uses the icon the loot window shows for it, and falls back to a plain coin if an icon won't load.
- `/real status` now says which currency it found and where the banner's icon comes from.

## 2026-12-02 (late)

Proc City 2.2.3
- Overpower is much more reliable, especially after a white swing is dodged. A dodge that couldn't be matched to a nameplate now goes on your target's plate (your white swings only ever hit your target) instead of just the icon row. A second dodge while you hold a charge restarts the 5 seconds, since the game doesn't always add a charge for it. And Overpower stays up for as long as you still hold a charge, rather than dropping after 5 seconds.
- Overpower also starts when the game says it's castable or lights it on your bars, even if the dodge itself wasn't seen. Swapping into Battle Stance doesn't count as a dodge.
- Riposte, Revenge, Counterattack and Mongoose Bite get the same backups: they start the moment they become castable, a second parry or dodge restarts the timer, and they stay up while the game still says you can cast them. Being short on energy or rage no longer hides them or makes them flicker.
- `/proc debug` now shows what Overpower saw (charges, nameplate dodges, your target's dodges, and what started each one), to help track down any that are still missed.

## 2026-12-02 (evening)

Mage Services 2.2.0, Craft Services 1.2.0
- Your own alert sound: pick "My own sound file" in the sound list and put an .ogg or .mp3 in the addon's Sounds folder (Interface\AddOns\MageServices\Sounds or ...\CraftServices\Sounds), or use `/ms soundfile <name>` / `/cs soundfile <name>`. Restart the game after adding a file. If it can't be played, the whisper sound plays instead.

Loot the Real 1.2.0
- Renamed from Real Reminder to Loot the Real (CurseForge already had projects called Real Reminder and Undermine Real Reminder). Same addon: `/real` still works. If you had the test version called Real Reminder, delete its folder (Interface\AddOns\RealReminder); Loot the Real tells you if it's still there, since with both installed every reminder shows twice. Your own sound files now go in Interface\AddOns\LootTheReal\Sounds.
- Now on CurseForge: https://www.curseforge.com/wow/addons/loot-the-real

Real Reminder 1.1.0
- A much more eye-catching banner: it pops in, the coin glows and bobs, a band of light sweeps across it, and the text is big and outlined on one line (the banner fits the text instead of wrapping it). Choose all effects, the glowing coin only, or none (a simple pulse), and the banner's size, in settings.
- Pick the reminder sound: raid warning, ready check, alarm clock, coins, epic loot, legendary loot, boss whisper, queue pop or whisper, or your own .ogg or .mp3 file in the addon's Sounds folder (restart the game after adding one; if it can't be played, the raid warning plays instead). A button in settings plays it.

Real Reminder 1.0.1
- The reminder pops up the moment the boss dies, and goes away as soon as you loot the Real. If you'd rather it waited (for auto-loot), set a delay in settings; 0 means as it dies.

Real Reminder 1.0.0 (new)
- Reminds you to loot the Tarnished Undermine Real from every dungeon boss: a banner and a sound after the kill if your Reals haven't gone up, again when you pull the next boss, and a list in chat if you leave the dungeon without them. Quiet when you're at the Real cap, when you've already had that boss's Real today (they drop once a day), and when the corpse has no Real in it. Knows Blackrock Depths, Blackrock Spire, Dire Maul, Scholomance and Stratholme, and learns any other dungeon where one drops. Settings page and `/real`.

## 2026-12-02

LFG Whereabouts 1.2.0
- Renamed from Whereabouts to LFG Whereabouts (CurseForge already had a project called Whereabouts). Same addon: `/where` still works, and `/lfgw` too. If you had the test version called Whereabouts, delete its folder (Interface\AddOns\Whereabouts); LFG Whereabouts tells you if it's still there, since with both installed every zone shows twice.
- Now on CurseForge: https://www.curseforge.com/wow/addons/lfg-whereabouts

Whereabouts 1.1.2
- In battlegrounds and arenas the game hides group finder details like where players are from addons (it still displays them), so zones show white there. They now recolour as soon as you leave. `/where debug` says whether the game is hiding them.

Whereabouts 1.1.1
- Fixed: the distance colours didn't show (every zone stayed white) when you were somewhere that's a map of its own, like Darkspear Islands. Only your own map's tree was searched for zones; now Azeroth, Kalimdor and the Eastern Kingdoms are always searched too.
- `/where debug` shows what the game's map data gave, for tracking down problems.

Whereabouts 1.1.0
- The zone is coloured by how far they are from the dungeon they're queued for: green close by (in its zone, or within 4,000 yards, about the next zone over; adjustable), yellow further away on the same continent, red on another continent. For several dungeons, the closest one counts. It places every zone and dungeon entrance from the game's own map data, so Forever's new zones and dungeons are included, with a built-in list of which zone every dungeon and raid is in (Forever's nine new dungeons and its new raids included) as a fallback.
- `/where list` prints each listing's zone and its distance from their dungeon, in yards.

Whereabouts 1.0.0 (new)
- Shows where each player in the group finder is right now, in the top right of their listing. The line under a name is what they're queued for, not where they are; the game sends each player's current zone with their listing, and Whereabouts shows it. Green when they're in your zone; for a group, where the leader is. Settings page and `/where`.

Kick Tally 1.4.2
- Fixed a load error on a fresh install: "KickTally.lua:747: attempt to index upvalue 'db' (a nil value)". The game builds the Current fight / Overall menu as soon as the window is made and asks which option is ticked, which on some clients happens before your saved settings have loaded. It now reads "Current fight" until they have. Reported on GitHub (issue #1).

## 2026-11-29

Plate Threat 1.6.1
- The warning sign on a nameplate is attached to the threat number, so it sits just past it instead of overlapping a wide number like "100%".
- Much lighter on CPU in groups. Every threat change in a fight (each mob, each player) used to redraw every nameplate, the target box and the aggro warning straight away. Now those changes are gathered up and the redraw runs at most 10 times a second (4 times a second regardless in combat), and nothing runs out of combat. In a simulated raid fight it does a small fraction of the work it did.

Mage Services 2.1.4
- Lighter on CPU. Checking whether a requester is already in your group used to look up every group member's name, for every request, on every refresh; the group's names are now worked out once and kept until the group changes. Zone comparisons are remembered, and reading a chat line is about three times faster (exactly the same matches). In a simulated busy city with a raid, it does about a sixth of the work it did.

Craft Services 1.1.3
- Lighter on CPU. Reading a chat line is about two and a half times faster, with exactly the same matches: keyword phrases are split into words once instead of for every line, words are only compared with words that could be a typo of them, and recipe names and enchant text are prepared once.

Kill Clock 1.1.2
- Lighter on CPU. The countdown works by handing the game a lookup table from health left to time left, rebuilt as the fight goes on. Those tables are now about half the size (the minutes only need a point where they change), and they're rebuilt every half second early in a fight but less often later (every second a minute in, at most every 3 seconds), which keeps the estimate within about 2%. Health changes for units it doesn't time (the rest of your raid) are skipped straight away, and nothing runs out of combat when there's no clock on screen. In a simulated raid fight as a warrior with the execute line and focus clock on, it does about 55% less work.
- Turning the execute line on or off, or changing its percentage, now shows straight away instead of after the next rebuild.

Proc City 2.2.2
- Much lighter on CPU, especially in groups. Proc City used to recheck your spells every time anyone in your party or raid finished a cast, reading the same spells several times per check. Now only your own casts count, each spell is read once per check, and checks run at most 10 times a second. In a simulated 25-player fight as a mage, it uses about a sixth of the CPU it did.
- The "abilities your target is weak to" check now only listens to your target, not every unit's health, and is switched off entirely for classes that have none.
- Nothing runs on a timer when there's nothing to show.

Plate Threat 1.6.0
- The mob you're losing as a tank (or pulling as DPS) is marked on its nameplate: a pulsing border round its health bar and a warning sign next to the threat number. Orange while it's slipping, red once it's gone. Turn it off on the settings page.
- With one mob, the warning names it: "Lost aggro: Defias Thug!". If the game won't give the name it says "Lost aggro!" as before, and several mobs still read "Lost aggro on 2!".

Plate Threat 1.5.1
- Tanks are spotted properly, so "You have aggro!" stops flashing while you're tanking. Defensive Stance, Bear Form and Dire Bear Form now count even when your group role says damage (that role used to win), the stance is also read from the stance bar, and a paladin with Righteous Fury counts as the tank. Forever hides buffs in combat, so Righteous Fury is checked before the pull and remembered through the fight. `/pth tank` still forces it.

Proc City 2.2.1
- Abilities with a cooldown (Overpower, Revenge, Victory Rush, Riposte, Counterattack, Mongoose Bite, Spearing Strike, Exorcism, Holy Wrath, Turn Undead and the rest) only light up when you can actually press them. While one is cooling down it leaves the row and its button stops glowing, and it comes back as soon as it's ready if the reason it showed is still true. This works in combat: Forever hides cooldown timers from addons but still says whether a cooldown is running and whether it's just the global cooldown, which is ignored. Test mode still shows everything.

Proc City 2.2.0
- Abilities your target is weak to: Spearing Strike on Giants and Dragonkin, Exorcism and Holy Wrath on Undead and Demons, Turn Undead (Undead), Shackle Undead, Banish (Demons and Elementals), Enslave Demon, Hibernate (Beasts and Dragonkin), Soothe Animal and Scare Beast (Beasts). Each shows in the row, with its buttons lit, while you're targeting a living enemy of that type and know the ability. Forever still tells addons a target's creature type in combat. Turn them off as a group or one by one on the settings page.

Proc City 2.1.0
- Procs are back for every class, and they work in combat. Forever hides your buffs from addons in combat but not your spells, so Proc City now sees each proc through what it does to them: Clearcasting and Inner Focus (a spell costs nothing), Presence of Mind, Nature's Swiftness and Shadow Trance (a spell turns instant), Nature's Grace, Heating Up, Eclipse, Infusion of Light, Decimation and Maelstrom Weapon (a spell casts faster), and Missile Barrage (Arcane Missiles costs less).
- It learns each spell's normal cost and cast time per character, and relearns them when your talents change. A "faster" proc only counts when the class's other spells aren't faster too, so haste from Berserking or a potion isn't mistaken for it.
- Any other spell the game lights up on your action bars shows in the row with its own icon (turn this off on the settings page).
- The spell to press lights up on your bars: Shadow Bolt during Shadow Trance, Pyroblast with Heating Up, and so on.
- Procs that don't change a spell (Flurry, Crusader, Enrage, trinkets) still can't be seen in combat; the settings page points to the game's Cooldown Manager for those.

## 2026-11-28

Proc City 2.0.0
- Proc City now shows the abilities that light up in a fight: Overpower (with its icon on the nameplate of the mob that dodged you), Revenge, Victory Rush, Riposte, Counterattack and Mongoose Bite, with their action buttons lit.
- Victory Rush is new: it lights up when the game says it can be cast after a kill.
- Buff procs are gone (Flurry, Crusader, Clearcasting, trinkets, cooldowns, racials). WoW Forever hides your buffs from addons in combat, open world included: it hides their names, IDs and timers, and refuses to list them at all, so Proc City could only catch up once combat ended. The game's own Cooldown Manager can show them (Options > Gameplay > Advanced, then Tracked Buffs). Proc City says so once when you log in.
- Old buff settings and pins are cleared out. Your layout, the Overpower nameplate settings and pins for the abilities above are kept.

Proc City 1.7.1
- Fixed the row going blank in combat when the game hides your buffs. Drawing a hidden buff no longer tests or compares any of its hidden values (the game stops an addon that does), each icon is drawn on its own so one failure can't take down the rest of the row, and an empty buff list from the game mid-fight no longer counts as every buff having ended.
- With /proc debug on, Proc City says once per fight how many of your buffs the game listed and, if it can't draw them, why. /proc check also reports it.

Proc City 1.7.0
- Procs show in combat again when the game hides your buffs. In some fights (open world, for one) Forever hides every buff's name, spell ID, icon and timer from addons, so Proc City had nothing to go on until combat ended. Forever still lets an addon draw a hidden buff the way the buff bar does, without reading it. Proc City now does that: any buff of your own you gain mid-fight that it can't read appears in the row with its real icon, timer sweep, countdown and stacks, and goes when the buff ends. Out of combat everything is read and named as before.
- A proc Proc City read before the fight now drops off when its buff ends mid-fight, instead of running on a guessed timer.
- While hidden buffs are being drawn, greyed-out pinned procs are hidden, since Proc City can't tell they're really down.

Proc City 1.6.4
- New `/proc check <name>` (Crusader if no name): prints, in a few lines, whether that proc is showing and why, what the buff list says about it and about any hidden buffs, what the game says when asked by spell, and which icons are in play. Made to diagnose Crusader not showing in combat from a single screenshot.

Proc City 1.6.3
- Fixed a problem in 1.6.1 and 1.6.2: in combat, once any buff was hidden, Proc City also asked the game about each proc by spell, and believed it when the game said a buff wasn't there. In combat Forever answers "not there" for buffs that are up, so Flurry, Berserker Rage and the rest were wiped from the row as fast as they were read. The buff list now decides what has ended, and the per-spell answer can only add a proc the list couldn't see (Crusader).
- Crusader and other procs show the icon Forever puts on the buff itself (learned when Proc City sees it out of combat), so they match your buff bar. Crusader on Forever uses crossed swords, not the old Holy Strength icon.

Proc City 1.6.2
- Crusader still didn't show in combat for some players: the game hides the buff's name and spell ID, and won't confirm it when asked by spell either. Proc City now remembers each proc's icon from when it sees the buff out of combat, and in combat recognises a hidden buff by its icon when the game leaves that readable. Two hidden Crusaders count as both weapons.
- With /proc debug on, each hidden buff is described once per fight (its icon, time left and stacks, or "hidden"), so it's clear what Forever does and doesn't show.

Proc City 1.6.1
- Crusader (Holy Strength) didn't show in combat. In combat Forever hides a few buffs from addons and shows the rest. Proc City read the ones it could see and skipped the hidden ones, and only asked the game about each proc by spell when the whole list was hidden, so a hidden Crusader never showed until combat ended. It now asks about every tracked proc by spell whenever any buff is hidden.

## 2026-11-27

Proc City 1.6.0
- Tracks the WoW Forever talents and abilities that put a buff on you, for every class. Warrior: Shield Wall, Reckless Swings, Gore Drinker, Victorious (Victory Rush ready). Rogue: Evasion, Sprint, Ghostly Strike, Venom. Hunter: Deterrence, Rapid Killing, Rapid Recuperation, Resourcefulness, Expose Prey. Mage: Ice Block, Heating Up, Fingers of Frost, Missile Barrage, Arcane Blast. Priest: Focused Casting, Blessed Recovery, Dark Inspiration, Searing Light, Vampiric Embrace. Shaman: Elemental Devastation, Maelstrom Weapon, Stormstrike, Lightning Mastery, Rage of the Farseer. Paladin: Reckoning, Divine Shield, Divine Protection, Infusion of Light, Unsealed Wrath, Iron Creed, Shieldsworn, Templar's Bulwark, Voice of Truth. Druid: Eclipse, Barkskin, Dash, Frenzied Regeneration, Enrage (Bear). Warlock: Decimation, Shadow and Flame, Soul Harvest. Racial: Will of the Forsaken.
- Spells that are new in Forever are matched by name, and Proc City learns their spell ID, icon and duration the first time it sees them, so they also work in combat after that.
- Nature's Grace uses Forever's 3 second duration.
- Overpower shows for every charge you get. Before, a charge only showed if a mob's nameplate reported the dodge at the same moment, so Bloodthrill procs (Rend) and dodges from mobs without a nameplate never appeared. They now show in the row and light your buttons, just without a nameplate icon.
- Weapon procs only count while that weapon is on. A Swiftness Potion (its buff is also called "Speed") no longer shows as a Sprinter's Sword proc, and a druid's Enrage no longer shows as Ragehammer.
- `/proc debug` says which procs are new in Forever and not seen yet.
- Settings page: long labels no longer run into their buttons.

Proc Plates 2.1.1
- The same Overpower fix as Proc City 1.6.0: a charge from Bloodthrill or from a mob without a nameplate now lights your Overpower buttons and the screen icon.

Kick Tally 1.4.1
- Kicks are also recognised by the spell's name, so a kick whose Forever spell ID isn't in Kick Tally's list (a new rank or a reworked spell) still counts instead of being ignored.
- Settings page: long labels ("Width (or drag the bottom-right corner)") no longer run into their buttons.

Kill Clock 1.1.1, Mage Services 2.1.3, Craft Services 1.1.2
- Settings page: long labels no longer run into their buttons (Kill Clock's "Seconds of damage before the first estimate", Mage Services' "Warn when Runes of Portals fall below", Craft Services' "Where you are").

Proc City 1.5.3
- Blood Craze is now tracked. It was never in Proc City's list, so it didn't show at all. It's the Fury talent that heals you over 6 seconds after you take a critical hit, and shows for warriors who have it (any rank).

Buff Notice 2.1.0
- Battle Shout works again. 2.0.0 only checked whether you know rank 1 of each buff, and Forever doesn't list rank 1 once you've learned a higher rank, so a level 60 warrior got no Battle Shout reminders at all. It now recognises any rank, or the spell's name in your spellbook. The same fix applies to every class's buffs (Arcane Intellect, Fortitude, Mark of the Wild, armors and the rest).
- A clock-style sweep on the icon as a buff runs out, like Proc City.
- The settings page shows which of your buffs it's watching and which you haven't learned yet (also `/bsn list`).
- Tidier settings page: the warning-time labels no longer run into their buttons.

Buff Notice 2.0.1
- The same fix as Proc City 1.5.2: when the game hid one of your buffs in combat, the food and flask check gave up on the whole buff list. It now skips the hidden ones and reads the rest. A buff with more than one name (different ranks) is also still found if one of its names is hidden.

Proc City 1.5.2
- Procs update in combat again. Your debug screenshot showed the game still lets addons read your buffs in combat, but it hides some of them. One hidden buff made Proc City give up on the whole list, so nothing changed until combat ended. It now skips the hidden ones and reads the rest, and checks twice a second in combat as well as when your buffs change.
- `/proc debug` says how many of your buffs are readable and how many are hidden.

Proc City 1.5.1
- Procs show in combat again. The game hides your buff list from addons in combat, so pinned procs stayed grey until combat ended. Proc City now also asks the game about each proc you track by its spell, which it still answers in combat. Where the game gives the timer and stacks they're exact; where it only says the buff is there, the timer runs from when it appeared, using the duration learned out of combat.
- `/proc debug` now lists, for each proc you track, what the game says about it right now. If any still stay grey in combat, run it in combat with that proc up.

Craft Services 1.1.1
- Mats always show by name. Right after logging in the game may not have loaded an item's name yet, which showed as "short on 1 item 2836"; it now uses the name saved when it read your recipes, and fills it in as soon as the game has it.

Craft Services 1.1.0
- Choose which professions it watches: the settings page has a tick-box for every profession. The ones you've trained start ticked, and you can tick others (one an alt has, say). Nothing else is picked up. This replaces "Also list requests for professions you don't have".
- Never picks up mage requests. "looking for mage port uc to tb" was being read as a cooking request, because "looking" counted as a typo of "cooking". Typos now have to keep the first letter of the word, and lines about ports, portals, water or a mage are skipped unless a profession or recipe is named.
- Typos in enchant names are understood: "anyone do firey?" finds Fiery Weapon.
- A request that just names your profession ("LF cook") no longer says "open your Cooking window" next to it.
- Settings page: no more big gaps under your professions, prices and featured recipes; the "Payment messages" label isn't cut off; and the payment message used when the gold amount is kept private can now be edited (it's the one that's on by default).

Mage Services 2.1.2
- Settings page: the "Payment messages" label is no longer cut off.

Craft Services 1.0.0
- New addon: Mage Services for every profession. Spots people asking for enchants, crafts and lockboxes in chat (Enchanting, Blacksmithing, Leatherworking, Tailoring, Alchemy, Engineering, Jewelcrafting, Inscription, Cooking, First Aid, and Lockpicking for rogues) and lists them with Invite and Whisper buttons.
- Reads your recipes when you open a profession window, so it knows what you can make and whether you have the mats. Understands links, recipe names and enchant nicknames like "crusader" or "+7 agi gloves".
- Replies fill in the recipe, your price, the mats and their place in the queue. Optional automatic replies to whispers and automatic invites (only when you can do it).
- Follows each customer from invite to paid. A helper beside the trade window checks mats, their item and the payment, and has buttons to enchant their item, pick their lockbox, open the recipe, and ask for payment or missing mats.
- Prices, a featured-recipe advert, payment messages, earnings by profession and recipe, and customer history.

Mage Services 2.1.1
- Payment messages are more reliable: a trade both of you accepted now counts as completed even if the game doesn't send its "Trade complete" message (before, it could be reported as cancelled). The amount is taken from when you accepted, in case the window empties first.
- Trade errors that include a player's name are now recognised as failed trades.

Proc City 1.5.0
- Starter pins: the first time each class logs in with nothing pinned, the procs it usually builds around are pinned for you, if the character has them. Warriors get Overpower, Flurry and Crusader; rogues Riposte and Remorseless Attacks; hunters Quick Shots and Mongoose Bite; mages Clearcasting; priests Spirit Tap; warlocks Shadow Trance; paladins Vengeance and Crusader; shamans Flurry and Clearcasting; druids Clearcasting and Nature's Grace. A chat line says what was pinned. Unpin any you don't want and they stay unpinned.

Mage Services 2.1.0
- Advertise: a button on the window (also `/ms ad` and a key binding) posts your own advert in Trade, General, say or yell. By default it reads "Mage in Orgrimmar selling portals to UC and TB, plus food and water. Whisper me!", listing the portals this character has. At most once every 3 minutes (adjustable), and the button counts down to the next one. Edit the text on the settings page.
- Optional slim bar that keeps the window (and the Advertise button) on screen when there are no requests.

Proc City 1.4.0
- Proc Plates (formerly Overpower Plates) is now part of Proc City. Warriors get Overpower when a mob dodges you and Revenge after a block, dodge or parry; rogues get Riposte; hunters get Counterattack and Mongoose Bite. They join the icon row for their 5 second window, can be pinned, and only show while the game says you can cast them.
- Overpower also puts an icon on the nameplate of the mob that dodged you, as Proc Plates did (on by default, `/proc plates` to turn it off).
- Your action buttons glow while one of these is up, and Shadow Bolt lights up during Shadow Trance (`/proc glow` to turn it off).
- Proc Plates settings come across automatically the first time you log in with both installed.

Proc Plates 2.1.0
- The last Proc Plates update: it's now part of Proc City. With Proc City 1.4.0 or later installed, Proc City takes over with your settings and Proc Plates goes quiet (and `/opp` opens Proc City's settings), so you can delete it. Without Proc City it keeps working and reminds you at login.

Proc Plates 2.0.2
- Now called Proc Plates. `/procplates` opens the settings, and `/opp` still works. Nothing else changed.

Payback Time 2.0.1
- Named Payback Time (the name "Payback" was already taken on CurseForge), so the addon list, settings page and CurseForge page all match. Nothing else changed; `/payback` and `/opp` both still work.

Payback 2.0.0 (was Overpower Plates)
- Renamed, because it now covers rogues and hunters too, with a new logo.
- Revenge (warriors), Riposte (rogues), Counterattack and Mongoose Bite (hunters): a big icon in the middle of the screen with a 5 second sweep, and a glow on the spell's action buttons, after you block, dodge or parry (Mongoose Bite: after your target dodges). It only shows while the game says the spell can be cast, so one on cooldown stays hidden. Each can be turned off, and the icon moved, resized or turned off in favour of just the button glow.
- Overpower works exactly as before. Your settings carry over, and `/opp` still works alongside the new `/payback`.
- `/opp debug` now also shows the dodges and parries it has seen, to help if something doesn't light up.

Target Arrow 1.3.0
- An optional second arrow for your focus or a raid marker (skull by default), a little smaller and in its own colour (blue by default). It hides when it would point at your target. Set it up on the settings page, or with `/tarrow focus` and `/tarrow marker skull`.
- Purple and orange arrows.

Proc City 1.3.0
- Pinned procs: pin the procs you build around (Flurry, Crusader, Enrage, Clearcasting...) on the settings page or with `/proc pin <name>`. They come first, always in the same place, and show as a faint grey icon while they're down, so you can see at a glance when one's missing. By default the grey icons only show in combat; how faint they are is adjustable.
- `/proc pin crusader` works as well as `/proc pin holy strength`.

Kick Tally 1.4.0
- Group members who also run Kick Tally send you their own kicks, so their counts are exact instead of matched by timing. Addons can't message each other during boss fights, M+ or PvP, so there it goes back to timing as before. Can be turned off on the settings page.
- Interrupt cooldowns count down over the class icons on the window: yours, and those of group members who run Kick Tally (or whose kick the game shows). The tooltip says when it's ready. Can be turned off.

Mage Services 2.0.0
- When two or more people want the same city, their rows get an **All** button ("All 3") that invites everyone going there at once.
- Rune counts at the bottom right of the window (Runes of Teleportation and Runes of Portals), and a chat warning when Runes of Portals drop below 5. The threshold is on the settings page; the warning starts once it has seen a portal use a rune.
- Optional (off by default): after your portal, customers who were standing with you are removed from the group once they've gone through. Only people you invited from Mage Services or who asked you in chat, and only while you lead the group.

Kill Clock 1.1.0
- A smaller second line shows how long until your target reaches execute range, e.g. `20% in 0:12`. On by default for warriors and paladins (Execute, Hammer of Wrath); turn it on for any class and set the percentage on the settings page or with `/kclock execute <n>`. Where the game allows it, it turns red once the target is in range.
- An optional second clock beside the focus frame (`/kclock focus`). It hides while your focus is also your target.

Plate Threat 1.5.0
- Aggro warning in a party or raid: a big flashing message and a sound. Not tanking, "About to pull aggro" when you're above the tank and "You have aggro!" when a mob turns to you. Tanking, "Losing aggro" when someone is close to taking a mob and "Lost aggro!" when they have it, with a count when it's more than one mob.
- Works out whether you're the tank from your group role, or Defensive Stance and Bear Form. Set it yourself on the settings page or with `/pth tank`, `/pth dps` and `/pth auto`.
- The early warning and the sound can each be turned off. Move the message with `/pth move` or from the settings page, and change its size.

Buff Notice 2.0.0 (was Battle Shout Notice)
- New logo.
- Now for every class. Reminds you about the buffs your class keeps up: Battle Shout, Arcane Intellect and mage armors, Fortitude, Inner Fire and Divine Spirit, Mark of the Wild, Omen of Clarity and Thorns, Blessings and Righteous Fury, Demon Skin/Armor, Lightning Shield and weapon imbues, Aspects and Trueshot Aura, and rogue poisons on each weapon. Only buffs you know are watched, and each can be turned off on the settings page.
- Group buffs show how many nearby party or raid members are missing yours (Intellect and Spirit skip warriors and rogues).
- Optional food and flask/elixir reminder in dungeons and raids.
- Short buffs warn at 10 seconds and long ones at 60, both adjustable. Quiet in cities and inns.
- Warriors: Battle Shout works as before, and your settings and icon position carry over. `/bsn list` shows what it's watching; `/buffnotice` also opens the settings.

Kick Tally 1.3.2
- The chat command is now `/ktally`, because `/kick` (one letter off `/kicks`) is the game's own command for removing someone from your group. `/kicks` and `/kicktally` still work.

Kick Tally 1.3.1
- "Reset all data" on the window itself: in the C / O menu (like the damage meter) and the gear menu, as well as the arrow menu and the settings page. It asks before clearing this fight's and the overall counts. `/kicks reset` still clears them straight away.

Kill Clock 1.0.1
- The clock now starts just right of the target frame's portrait, level with it, instead of above the frame. If you've already moved it, it stays where you put it; `/kclock reset` brings it to the new spot.

Kill Clock 1.0.0 (new)
- A countdown just above the target frame showing roughly how long until your target dies, from how fast it has lost health so far. Shown as minutes and seconds (`1:24`), up to 20 minutes.
- Movable. Text size, outline, an optional "Dies in" label, and a colour: white, yellow, orange, red, green, blue, purple, pink or any colour from the colour picker.
- Can be limited to elites, rares and bosses, and waits a couple of seconds of damage before its first estimate.
- Works with WoW Forever's hidden enemy health: it never reads the health, it hands the game a lookup from health left to time left and the game shows the result. Times each mob from when its nameplate started losing health, so switching targets mid-fight keeps a good estimate.
- Sits above Plate Threat's threat box when that's on.

Kick Tally 1.3.0
- Fixed kick posts that only said "Interrupted!". In a dungeon fight the game hides the enemy's name and spell from addons, and won't let them post hidden text. Kick Tally now reads each enemy's name while it still can (when its nameplate appears or you target it before the pull) and uses that, falls back to the enemy's raid marker ({rt8} shows as a skull), and always names your ability.
- New default message: "{ability} interrupted {target}'s {spell}!", e.g. "Pummel interrupted Scorching Elemental's Fireball!". If you kept the old default it's switched over; a message you wrote yourself is left alone.
- When the game hides both the enemy and its spell, the kick goes only to your own chat window ("Pummel interrupted a cast!") instead of the group. Turn on "Post even when the game hides the enemy and its spell" to post it anyway.

Kick Tally 1.2.0
- Resize the window by dragging its bottom-right corner, with the damage meter's own corner handle (it shows while your mouse is over the window). The window lists as many players as fit; scroll with the mouse wheel to see the rest.
- Thinner bars (20, was 25) and a see-through background, closer to how the meter looks. Bar height, background opacity and window height are new settings, next to width and window opacity.
- "Reset position" also resets the size.

Kick Tally 1.1.0
- The tally window now looks like the game's own damage meter, using its art: the gold title bar, class-coloured bars with class icons, "1. Name" and the count with each player's share of the group's kicks.
- Title bar buttons like the meter's: C / O for this fight or overall, a gear menu (lock, only in a group, hide, settings) and a minimise button. The arrow by the title posts the tally, resets the counts or runs the test.
- Hover a row to see what that player kicked this fight.
- New settings: show the window (on/off), only while in a party or raid, width and opacity.

Kick Tally 1.0.0 (new)
- Announces your successful interrupts in chat. The message is editable, with `{target}`, `{spell}`, `{ability}` and `{count}`, and any part the game hides is left out cleanly.
- Choose where it goes: auto (instance, raid or party chat), party, raid, instance, say, yell (inside instances only) or just your own chat window.
- A movable window with each party or raid member's kicks this fight and in total. `/kicks report` posts it to the group, and it can post a boss fight's tally when the boss dies.
- Tells you when your kick didn't interrupt anything.
- Counts Pummel, Shield Bash, Kick, Counterspell, Earth Shock, Spell Lock, Feral Charge and Silence, and optionally stuns and fears that stop a cast.
- Works without the combat log: your kicks are matched to the enemy's interrupted cast; other players' kicks are matched by timing because Forever hides their spells in combat. During boss fights, when addons can't post in chat, your kicks show in your own chat window.

Proc City 1.2.0
- Tracks every WoW Forever weapon whose chance on hit or Use puts a buff on you (28 weapons, taken from Forever's item database):
  - Strength: Destiny, Arcanite Champion, Malown's Slam, Claymore of Two Moons (Wane).
  - Attack power and speed: The Jackhammer, Manual Crowd Pummeler, Ragehammer, Lord General's Sword, Argent Avenger, Sword of Zeal, Felstriker, Darkspear, Shawarmageddon, Ravager.
  - Defensive: Quel'Serrar, Guardian's Dualblade, Jang'thraze, Sang'thraze, Blade of the Basilisk, Truesilver Champion, Flame Wrath, Spire of the Stoneshaper, Reforged Spear, Julie's Dagger.
  - Casters: Hand of Edward the Odd, Wit's Edge, White Obsidian Wand. These clear when your next spell uses them.
  - Sprinter's Sword.
- In combat, a Strength jump only counts as a weapon's proc while that weapon is equipped, so Destiny can't be mistaken for two Crusaders.
- Buffs that share a name (Haste, Enrage, Holy Shield) are matched to the weapon you have on.

## 2026-11-26

Proc City 1.1.0
- Tracks the new WoW Forever weapon enchants Insight (+100% Spirit for 10 sec) and Revelation (next spell +100% crit). Their buff IDs aren't published yet, so they're matched by name, and Proc City learns the real ID and duration the first time it sees them out of combat.
- Revelation's icon goes away when you cast your next spell, since that spell uses it up.
- Recovery isn't shown: it's an instant heal with no buff to time.

Proc City 1.0.0 (new)
- A movable row of icons for your procs and short buffs, growing left or right, with the seconds left on each and an optional clock sweep.
- Every class: talent procs (Flurry, Enrage, Clearcasting, Vengeance, Nature's Grace, Shadow Trance, Quick Shots, Spirit Tap, Remorseless Attacks, Redoubt), class cooldowns, racials, Crusader, item procs and on-use trinkets. Any equipped trinket with a Use is picked up automatically.
- Crusader up on both weapons at once makes its icon glow.
- Reads your buffs exactly out of combat and learns their real durations; in combat it works from your casts, your Strength and the game's combat text, and corrects itself after combat. /proc debug prints what it sees.

Mage Services 1.9.0
- Pause / Resume button on the window. Pausing stops taking requests on that character (no list, alerts, glows or replies) until you resume, without turning the addon off. While paused the window shrinks to a slim bar with Resume. Also /ms pause, /ms resume and a key binding. Saved per character.
- Zone filter fixes: with your zone set to a city you're not standing in, people in your local General channel or using say/yell were counted as being in the picked city. They're now placed in the zone they're actually in.
- Guildmates and friends are placed automatically from the guild and friends lists, no /who needed.
- The two hide checkboxes are now one "Show requests from" setting: your city only, your city + unknown, or everywhere (rest dimmed). If neither box was ticked before, you get "your city + unknown". The window title shows how many requests were hidden. Also /ms filter here|nearby|all.

## 2026-11-25

Overpower Plates 1.5.1
- The action bar glow now finds your Overpower button more ways: it asks the game which bar slots hold Overpower, reads each button's slot several ways, and matches any rank of Overpower or a macro that casts it. Dominos bars are covered too.
- The glow is now part of the button, so it follows the bar's scale, and has a solid gold border that shows even if the glow texture is missing.
- /opp debug lists which action buttons it found Overpower on, to help track down setups where the glow still doesn't show.

Overpower Plates 1.5.0
- A gold glow now pulses around the nameplate icon for as long as Overpower is up (can be turned off).
- Your Overpower button on the action bars glows at the same time: Blizzard bars, Bartender4 and ElvUI. It follows the button when a stance swap pages your bars. On by default; /opp glow toggles it.
- Optional big Overpower icon in the middle of the screen, with a countdown sweep and your charge count. Off by default; turn it on in settings or with /opp screen, and place it with "Move screen icon" or /opp move.
- Test mode shows all of these.

Mage Services 1.8.1, Plate Threat 1.4.1, Overpower Plates 1.4.1, Target Arrow 1.2.1, Battle Shout Notice 1.3.1
- A short "What's new" list at the top of the settings page, covering the last few versions.

Mage Services 1.8.0
- The replies are now edited on the settings page, with a live example under each one. {zone} (where you are) can be used alongside {name} and {dest}. Emptying a box puts the original reply back.
- New, off by default: reply automatically when someone whispers you for a port or food. It only answers whispers, never Trade or General posts, and answers the same player at most once every 5 minutes (adjustable). When you can't help, such as a portal you don't have, it sends a separate "can't help" reply, which can be turned off. Rows you've auto-replied to are marked "replied".
- A warning shows if your replies promise an invite while "Invite them automatically" is off.
- New commands: /ms autoreply and /ms cantmsg.
- Update notice: addons can't go online, so Mage Services tells guild and group members running it which version it's on. If someone has a newer one, you get a chat message saying it's out and to update through the CurseForge app. Turn it off under "Updates" on the settings page.

Plate Threat 1.4.0, Overpower Plates 1.4.0, Target Arrow 1.2.0, Battle Shout Notice 1.3.0
- Update notice: addons can't go online, so each addon tells guild and group members running it which version it's on. If someone has a newer one, you get a chat message saying it's out and to update through the CurseForge app, with a reminder at each login until you do. Turn it off under "Updates" on the settings page.

Mage Services 1.7.0
- "Hide requests you can't help with" now also covers portals you don't have: ones you haven't learned yet, and the other faction's cities. Water requests count too until you can conjure water. The check reruns when you learn a spell.
- Before, it only hid people known to be in another zone and ports to the city you're already in. Requests that don't say where the player is (most Trade chat) stayed, because the addon can't tell. A new option hides those as well; leave it off if you want to use the ? lookup on them.
- Hidden requests no longer play a sound, flash or glow, and the portal button no longer offers a portal you don't have.

Battle Shout Notice 1.2.0
- Renamed from Battle Shout Reminder to Battle Shout Notice, to match its CurseForge page. The addon folder and your saved settings are unchanged.
- /bsn now works as well as /bsr.

Mage Services 1.6.0
- New setting, on by default: keep the gold amount out of payment messages, so what you charge isn't shared in party chat or whispers. Your earnings totals still record the real amounts. Turn it off on the settings page or with /ms amount; change the wording with /ms privatemsg.

Mage Services 1.5.0
- Whispers now work with WoW Forever's two-part names: Whisper opens a whisper aimed at the player's full name instead of typing "/w First Last", which went to the wrong player.
- Players are matched on their full name everywhere: requests, trades, payment messages and /who lookups, so two players with the same first name can't be mixed up. Greetings still use the first name.
- Earnings now include an all-characters, all-time total and a total of gold from every trade, all saved through logouts. Every total is split into portals and food & water.
- /ms earnings reset now clears this character only; /ms earnings reset all clears everything.

Overpower Plates 1.3.3, Battle Shout Reminder 1.1.3, Plate Threat 1.3.3, Target Arrow 1.1.3
- Credit line on the settings page: "Created by Miff, supported by Claude".

Mage Services 1.4.4
- Credit line on the settings page: "Created by Miff, supported by Claude".

All addons (Mage Services 1.4.3, Overpower Plates 1.3.2, Battle Shout Reminder 1.1.2, Plate Threat 1.3.2, Target Arrow 1.1.2)
- Settings page scrolling rebuilt from plain frames with its own scroll bar, instead of the game's scroll template, which didn't clip or show a bar in Forever. The page also clips anything past its edge.

All addons (Mage Services 1.4.2, Overpower Plates 1.3.1, Battle Shout Reminder 1.1.1, Plate Threat 1.3.1, Target Arrow 1.1.1)
- Settings pages now scroll, with a scroll bar and mouse wheel, so long pages no longer spill out of the options window.

Mage Services 1.4.1
- Re-checks your zone straight after loading screens (hearth, portals, instances), not just on zone changes.
- With a picked zone, the title also shows where you really are when they differ, e.g. "Thunder Bluff (picked, you're in Orgrimmar)".

Mage Services 1.4.0
- Dark and light themes for the window, portal button and on-screen message (settings page or /ms theme).
- Window rebuilt on a fixed grid with flat themed buttons: header buttons centred, row buttons share one right edge, two-line text centred on the icon, long titles and footer text cut off cleanly instead of running into buttons.
- Portal button's border matches the window and its top lines up with the window; the city name now sits inside the button (UC, TB, Org...) instead of spilling into the window.
- On-screen message has a panel, is sized to its text so it stays centred, and the two lines no longer overlap.
- Action button glow sized closer to the game's own.

Mage Services 1.3.0
- Choose the alert sound from a dropdown of the game's own sounds (or None), with a Play button to preview. Also /ms sounds and /ms sound <number>.

Mage Services 1.2.0
- Portal button that casts the selected request's portal (or Conjure Water), with a key binding.
- Payment messages after trades: received (gold and items), no payment, cancelled or failed, in party chat or by whisper if they've left the group. Auto, prefill or off.
- Earnings per character: portals by city, water/food, other, and this session. Shown in the window, settings page and /ms earnings.

Mage Services 1.1.0
- Location priority: requests ranked by where the person is compared with your zone (auto-detected or picked with /ms zone). Near you at the top, elsewhere or "port to where you already are" dimmed at the bottom, with an option to hide them.
- Understands "from X" / "in X" in requests, so "LF port from Org to UC" gets the right destination.
- "?" button on each request runs a /who to find their zone and re-rank it.
- On-screen alerts: glowing Portal/Conjure action button, message at the top of the screen, screen edge flash.

Mage Services 1.0.0
- New addon: spots portal and water requests in chat with Invite and Whisper buttons, custom phrases, exclusions and optional auto-invite.

## 2026-11-24 (later)

Plate Threat 1.3.0
- Retail-style threat box on top of the target frame, coloured by threat level. Can be moved or turned off.

## 2026-11-24

All addons
- Settings page for each addon under Options > AddOns.
- Entry on the minimap's addon button that opens the settings page.
- Icon and coloured name in the AddOns list, plus category and website.
- Slash command on its own opens settings; `help` lists chat commands with the version.

Overpower Plates 1.3.0
- Icon pops in with a quick scale animation (can be turned off).

Battle Shout Reminder 1.1.0
- Unlock, reset position and test from the settings page.

Plate Threat 1.2.0
- Side, font size and gap adjustable from the settings page.

Target Arrow 1.1.0
- Colour, size, height, bobbing and enemies-only adjustable from the settings page.

## Earlier

- Overpower Plates 1.2.0: only marks dodges against you, by matching nameplate dodges to your Overpower charges.
- Overpower Plates 1.1.0: rebuilt without the combat log, which Forever blocks for addons.
- Plate Threat 1.1.0: moved to the left of the health bar so it doesn't cover the level box.
- First versions of all four addons.
