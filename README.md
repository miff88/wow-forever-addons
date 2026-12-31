# WoW Forever Addons

Small addons for World of Warcraft: Forever (Interface 16001). They all work on any class; Craft Services is for anyone with a profession (and rogues, for lockboxes), and Mage Services is made for mages. None of them use the combat log, which Forever blocks for addons.

## Install

Copy whichever addon folders you want into `World of Warcraft\_forever_\Interface\AddOns` and `/reload`. Each addon works on its own. Enemy nameplates (V) need to be on for Target Arrow, Plate Threat's numbers and Proc City's Overpower icon, and Kick Tally and Kill Clock work best with them on.

## Settings

Every addon has a settings page under **Options > AddOns**, and an entry on the minimap's addon button. Typing the slash command on its own (for example `/proc`) opens the page, and adding `help` (`/proc help`) lists the chat commands. The top of each page has a short "What's new" list for the last few versions. Each page runs from what the addon watches, to how it tells you, to how it looks, and ends with sizing, moving and a Test button that shows every part of the addon you can see or drag, with a line saying what it shows.

**Update notice.** Addons can't go online, so each addon quietly tells guild and group members running it which version it's on. If someone has a newer one, you get a chat message saying it's out, and a reminder at each login until you update through the CurseForge app. Turn it off under "Updates" on the settings page.

## Any class

### Target Arrow (`/tarrow`)
<img src="logos/TargetArrow.png" alt="TargetArrow logo" width="96">

A bobbing arrow above your target's nameplate so you can pick it out of a crowd. It sits high enough to clear Proc City's Overpower nameplate icon if you use both.

An optional second, smaller arrow marks your focus or a raid marker (skull by default) in its own colour, and hides when it would point at your target.

- `/tarrow colour <red|yellow|green|blue|white|purple|orange>`
- `/tarrow size <n>`, `/tarrow offset <n>`, `/tarrow bob`, `/tarrow enemies`
- `/tarrow focus`, `/tarrow marker <skull|cross|square|moon|triangle|diamond|circle|star>`, `/tarrow second <colour|off>`

### LFG Whereabouts (`/where`, also `/lfgw`)
<img src="logos/LFGWhereabouts.png" alt="LFG Whereabouts logo" width="96">

Shows where each player in the group finder is right now, in the top right of their listing. The line under a player's name is what they're queued for (a dungeon, or "5 activities"), not where they are. The game sends each player's current zone along with their listing but doesn't show it; LFG Whereabouts does. No /who needed.

The zone is coloured by how far they are from the dungeon they're queued for: green close by (in its zone, or about the next zone over), yellow further away on the same continent, red on another continent. For several dungeons, the closest one counts. It uses the game's own map data, so Forever's new zones (the Riverglades, Shen'dralas, Mount Hyjal, Zephras Isle) and dungeons are included, with a built-in list of which zone every dungeon and raid is in as a fallback. For a group, it shows where the leader is.

Optionally fade the listings that are far away so the close ones stand out: only those on another continent, or everyone who isn't close (settings page, off by default).

Works with LFG Forever: the zones LFG Forever shows in its own players list get the same distance colours (and the fade, if it's on). Nothing of LFG Forever's is changed; it can be turned off on the settings page.

- `/where` opens the settings, `/where on|off`, `/where groups`
- `/where dungeon|you|none` colours by distance to their dungeon, green if they're in your zone, or no colour
- `/where list` prints each listing's zone and how far it is from their dungeon, in yards; `/where debug` shows what the map data gave

### Loot the Real (`/real`)
<img src="logos/LootTheReal.png" alt="Loot the Real logo" width="96">

Reminds you to loot the Tarnished Undermine Real from every dungeon boss. Reals drop from the bosses of the level 55+ dungeons (Blackrock Depths, Blackrock Spire, Dire Maul, Scholomance, Stratholme) and every player loots their own, so it's easy to walk past one. The moment a boss dies, a banner and a sound remind you (it goes away as soon as you loot the Real, or by itself after a minute, adjustable); again when you pull the next boss, and a list in chat if you leave the dungeon without them. It stays quiet when you're at the Real cap, when you've already had that boss's Real today, and when the corpse has no Real in it. Any other dungeon where a Real drops is learned and added.

- `/real` opens the settings, `/real test` (works with reminders off), `/real move` / `/real lock` / `/real reset` to place the banner
- `/real on|off`, `/real status` (your Reals, what's waiting, what you've looted today)
- Settings: the sound (nine of the game's, or your own .ogg/.mp3 in `LootTheReal\Sounds`), the banner's effects (pop in, glow, shine) and size

### What Biome (`/whatbiome`, also `/wbiome`)
<img src="logos/WhatBiome.png" alt="What Biome logo" width="96">

Some Forever gear gets a bonus in the right biome: a trinket's attack power tripled in forests, a mana restore doubled in the mountains. What Biome shows which biome you're in as a line of text you can put anywhere, and under it the biome items you carry that are boosted here: green if equipped, orange if they're still in your bags. Arrive somewhere that boosts an item in your bags and it says so in chat, once (not while you're on a flight path: it tells you where you land instead). Hover the text for every biome item you have and where each one counts. Zone items (Staff of Westfall, Swamp Roamer's Band and so on) count in the places they name. Items boosted where you are glow (a pulsing green edge) in the game's bags, bank and character window, and a biome item's tooltip says whether its bonus is active here or where it would be; the tooltip line works with bag addons too.

With Buff Notice installed too, What Biome switches itself off and says so in chat and on its settings page: Buff Notice has priority and shows the biome line, the glow and the tooltip line. `/whatbiome where` and `/whatbiome items` still work. Disable Buff Notice to use What Biome instead.

The game doesn't tell addons which biome you're in, so What Biome uses the game's own biome data for every zone, town, dungeon, raid and battleground (the same table as Buff Notice's biome line, in `shared/Biomes.lua`). A town with its own biome (Everlook, Gadgetzan, Booty Bay) counts instead of its zone. Hyjal Summit, The Barrow Deeps and the areas inside them (the game gives addons the area's name inside raids) come from the test server's game data so far, so they show with "(reported)", and items there as likely boosted, until the live game confirms them. Volcanic places aren't known yet; where a biome isn't known, it names the area you're in.

- `/whatbiome` opens the settings: font (the game's and any SharedMedia fonts), size, outline, a colour per biome or one of your own, short or full names, alignment, in combat or not
- `/whatbiome where`, `/whatbiome items`, `/whatbiome show|hide`, `/whatbiome move` / `lock` / `reset`, `/whatbiome test`

### Party CC (`/pcc`)
<img src="logos/PartyCC.png" alt="Party CC logo" width="96">

Tells you who in your group is crowd controlled, and shouts when it's the healer.

- **Only loss of control counts:** stuns, fears, incapacitates (polymorph, sap, gouge...), sleeps, mind control, silences, banishes and interrupts. Slows, roots, disarms and anything the game won't name never count.
- **A small list** of group members under one of those, with the spell's icon, in class colours.
- **The healer can't heal:** a big red warning and a sound ("Healer silenced!", "Healer stunned!", "Healer interrupted!") for as long as it lasts. An interrupt counts when the game says someone stopped their cast; moving or cancelling doesn't. The healer is whoever has the healer role, or the one you pick (`/pcc healer` with them targeted), or, in a group with no roles, the only healing class.
- **Tell your group when you're CC'd:** "Healer stunned (Hammer of Justice)!" or "I'm feared!" in party, raid or instance chat. On by default when you're the healer, and can be set to always or never. The game blocks addon chat during boss fights, so those aren't posted.
- **Battlegrounds:** off there by default (no list, warning or chat). Untick "Turn off in battlegrounds" in settings, or `/pcc bg on`, to use it there.
- **On the party frames:** the CC's icon and time left on each party member's frame, with a red edge for the healer. Can be turned off.

How it works on Forever: the game hides most aura details from addons in combat. Party CC uses the game's loss of control data (which says "Stunned", "Silenced", "Interrupted"), the debuff's name when it's shown, whether someone is mind controlled, and whether someone's cast was interrupted. If the game won't say what an effect is, Party CC stays quiet rather than guess. `/pcc probe` shows what the game is telling addons right now.

- `/pcc test` (sample list, healer warning and frame icons; on your own frame when you're solo), `/pcc move` / `/pcc lock` / `/pcc reset` to place the warning and the list
- `/pcc healer` (your target), `/pcc healer <name>`, `/pcc healer auto`
- `/pcc announce healer|always|off`, `/pcc on|off`, `/pcc status`, `/pcc probe`, `/pcc debug`
- `/pcc bg on|off` use it in battlegrounds (off there by default)

### Plate Threat (`/pth`)
<img src="logos/PlateThreat.png" alt="PlateThreat logo" width="96">

Shows your threat percentage on the left of each enemy nameplate in combat (100% = you have aggro), clear of the level box. Forever returns threat as secret values, so the number is displayed directly. It's coloured by the value when the game lets it be read, otherwise by your threat status (green while safe, yellow once you're above the tank), and white only if both are hidden. It can sit on the right of the health bar instead (Side of the health bar, on the settings page). May not show in instances.

Also adds a retail-style threat box on top of the target frame, coloured by your threat level. It can be moved or turned off on the settings page.

**Aggro warning** (in a party or raid): a big flashing message and a sound. Not tanking, it says "About to pull aggro" when you're above the tank and "You have aggro!" once a mob turns to you. Tanking, it says "Losing aggro" when someone is close to taking a mob and "Lost aggro!" when they have. With one mob it names it ("Lost aggro: Defias Thug!"), and the mob itself is marked on its nameplate with a pulsing border and a warning sign (orange while it's slipping, red once it's gone). It treats you as the tank in Defensive Stance, Bear Form or Dire Bear Form, with Righteous Fury on (read before the pull, since Forever hides buffs in combat), or with a tank role, and you can set it yourself.

**Threat list** (optional, off by default): a small movable list of everyone in your group on your target's threat list, as class-coloured bars with their threat %, highest first and the tank marked. Shows in combat in a party or raid. When Forever hides the numbers the bars still fill, but the list keeps your group's order with the tank first.

- `/pth test` (sample numbers, target box, aggro warning and threat list), `/pth left`, `/pth right`, `/pth size <n>`, `/pth gap <n>`, `/pth portrait`
- `/pth warn` aggro warning on or off, `/pth tank`, `/pth dps`, `/pth auto`, `/pth move` place the warning
- `/pth list` the threat list on or off (place it from the settings page)

### Proc City (`/proc`)
<img src="logos/ProcCity.png" alt="ProcCity logo" width="96">

Your procs as a movable row of icons, for every class and in combat, with the button to press lit on your action bars (Blizzard bars, Bartender4, ElvUI and Dominos):

- **Warriors:** Overpower after a mob dodges you (also marked on that mob's nameplate), Revenge after you block, dodge or parry, Victory Rush after a kill, and Spearing Strike while you're targeting a Giant or Dragonkin (an extra 80% weapon damage on them). **Rogues:** Riposte. **Hunters:** Counterattack and Mongoose Bite.
- **Mages:** Clearcasting, Presence of Mind, Heating Up, Missile Barrage. **Druids:** Clearcasting, Nature's Swiftness, Nature's Grace, Eclipse. **Shamans:** Clearcasting, Nature's Swiftness, Maelstrom Weapon. **Warlocks:** Shadow Trance, Decimation. **Priests:** Inner Focus. **Paladins:** Infusion of Light.
- Anything else the game lights up on your action bars shows too.
- **More abilities your target is weak to:** Exorcism and Holy Wrath on Undead and Demons, Turn Undead, Shackle Undead, Banish, Enslave Demon, Hibernate, Soothe Animal and Scare Beast, shown while you're targeting that type of enemy. In a dungeon fight the game hides a mob's creature type, so Proc City learns it before the pull, from the nameplates on screen, your target and your mouseover, and matches your target to it during the fight. Raids hide the type, name and ID even before the pull, so there it goes by where you are: every enemy in Onyxia's Lair is Dragonkin, and so is every Blackwing Lair boss.

**How it works in combat.** WoW Forever hides your buffs from addons in combat, so Proc City doesn't read them. It sees each proc through what it does to your spells, which stay readable: Clearcasting makes your next spell cost nothing, Shadow Trance makes Shadow Bolt instant, Heating Up makes Pyroblast cast faster. It learns each spell's normal cost and cast time per character (and relearns when your talents change), and a "faster" proc only counts if your other spells aren't faster too, so haste doesn't fool it. The abilities after a dodge, parry, block or kill come from the game saying they can be cast. Overpower's nameplate icon only counts a dodge when your Overpower charge goes up at the same moment, so dodges against other players are ignored. Forever hides cooldown timers in combat but still says whether a cooldown is running, so an ability on cooldown stays hidden (and unlit) until you can press it.

**Pinned.** Pin the ones you build around on the settings page or with `/proc pin <name>`. They keep their place, greyed out while they're down (by default only in combat).

**Sounds and big text.** Pick the alert sound from the game's own or any SharedMedia sound you have (BigWigs, WeakAuras and SharedMedia packs add them), with a separate choice for the Overpower dodge. Optional big text across the screen ("OVERPOWER!") when one lights up, sized and placed where you like.

**Not covered:** procs that don't change a spell (Flurry, Crusader, Enrage, trinkets). Use the game's Cooldown Manager for those: Options > Gameplay > Advanced, then Tracked Buffs.

- `/proc test` show test icons (with the sound, big text, button glow and Overpower nameplate icon), `/proc move` move them (`/proc lock` when done), `/proc reset`
- `/proc grow left|right`, `/proc size <n>`
- `/proc list` what's shown for your class, `/proc off <name>` / `/proc on <name>`
- `/proc pin <name>` / `/proc unpin <name>` keep it on screen, greyed out while it's down
- `/proc glow` the action button glow, `/proc plates` the Overpower nameplate icon
- `/proc debug` what Proc City sees: each spell's cost and cast time now and normally, what the game has lit up, Overpower charges and your action buttons

### Kick Tally (`/ktally`, also `/kicks`)
<img src="logos/KickTally.png" alt="KickTally logo" width="96">

Announces your successful interrupts in chat ("Pummel interrupted Defias Pillager's Fireball!") and keeps a window, styled like the game's own damage meter, with how many kicks each person in your party or raid has landed: class-coloured bars, C / O for this fight or overall, a gear menu and a minimise button. Hover a row to see what that player kicked. Counts Pummel, Shield Bash, Kick, Counterspell, Earth Shock, Spell Lock, Feral Charge and Silence, plus (optionally) stuns and fears that stop a cast, like Hammer of Justice or Kidney Shot. It also tells you, in your own chat window, when your kick didn't interrupt anything.

How it works on Forever: your own kicks are exact. Kick Tally sees you cast the interrupt and the enemy's cast being interrupted. In combat the game hides which spells other players cast, so a party or raid member's kick is counted when their cast lands at the same moment an enemy's cast is interrupted. Group members who also run Kick Tally send you their own kicks instead, which is exact (addons can't message each other during boss fights, M+ or PvP, so there it goes back to timing). Keep enemy nameplates on so it sees every enemy. The game blocks addon chat messages during boss fights, so there your kicks go to your own chat window, and the fight's tally can be posted to the group when the boss dies. In dungeon fights the game also hides enemies' names and spells, so Kick Tally remembers names from before the pull (nameplates, your target) and uses raid markers; a kick it can't name goes only to your own chat window unless you choose otherwise.

- Announce to auto (instance, raid or party chat), party, raid, instance, say or yell (say and yell only inside instances), or only yourself. The message is editable: `{target}`, `{spell}`, `{ability}`, `{count}`.
- Interrupt cooldowns show over the class icons, counting down: yours, and those of group members who run Kick Tally (or whose kick the game shows).
- A green tick shows who has their kick ready, and the window's title names who's up next: the ready kicker who used theirs longest ago.
- Drag the bottom-right corner to resize it; the mouse wheel scrolls when there are more players than fit. Show or hide the window, or only show it in a party or raid. Bar height, background and window opacity are on the settings page.
- `/ktally test` (sample window and message; drag and resize it even when locked), `/ktally report` (or `report total`) post the tally to the group, `/ktally lock|unlock`, `/ktally show|hide`, `/ktally reset` (or `reset position`); "Reset all data" is also in the window's C / O and gear menus
- `/ktally debug` print the casts and interrupts it sees

### Kill Clock (`/kclock`)
<img src="logos/KillClock.png" alt="KillClock logo" width="96">

A countdown just right of the target frame's portrait showing roughly how long until your target dies (`1:24`), so you can time cooldowns and executes. It's how long the target will take at the pace it has lost health so far. Drag it anywhere; pick the text size, a colour (white, yellow, orange, red, green, blue, purple, pink, or any colour from the colour picker), an outline and an optional "Dies in" label. It can be limited to elites, rares and bosses.

A smaller line underneath shows how long until the target reaches execute range (`20% in 0:12`), on by default for warriors and paladins; the percentage can be changed. An optional second clock sits beside the focus frame.

Optional time to die on enemy nameplates: every mob you're fighting gets its own small countdown, below its health bar or to either side.

How it works on Forever: the game hides enemy health from addons in combat, so they can show it but can't do maths with it. Kill Clock never reads the health. Twice a second it gives the game a lookup ("curve") from health left to time left at the current pace, and the game applies it to the hidden health and shows the answer. Keep enemy nameplates on so it knows when each mob started taking damage, even after you switch targets.

- `/kclock test` (target, focus and nameplate clocks), `/kclock move` (`/kclock lock` when done), `/kclock reset` (back beside the target frame)
- `/kclock size <n>`, `/kclock colour <name>` (no name opens the colour picker), `/kclock debug`
- `/kclock execute` the execute line on or off, `/kclock execute <n>` sets its percentage, `/kclock focus` the focus clock
- `/kclock plates` the nameplate times on or off

### Buff Notice (`/bsn`, also `/bsr`)
<img src="logos/BattleShoutReminder.png" alt="Buff Notice logo" width="96">

Formerly Battle Shout Notice. Shows an icon when a buff your class keeps up is missing or about to run out: Battle Shout (while fighting), Arcane Intellect and mage armors, Fortitude, Inner Fire and Divine Spirit, Mark of the Wild and Omen of Clarity, Blessings, Demon Armor, Lightning Shield and shaman weapon imbues, Aspects and Trueshot Aura, and rogue poisons on each weapon. Only buffs you know are watched, and each can be turned off.

- Red and pulsing: missing. Gold with seconds: running out (10 seconds for short buffs, 60 for long ones, both adjustable).
- Blue with a number: that many party or raid members nearby are missing your group buff (Intellect and Spirit skip warriors and rogues).
- **Raid consumables:** in raids, an icon for each consumable your class uses that you're missing, or that has under 5 minutes left: flask, the elixir for each stat, food, and a stone or oil on each weapon (the off hand only when it's a weapon). Each class gets a suggested set from the WoW Forever raid guides, including Forever's new elixirs; pick your own on the settings page, and turn it on for dungeons too if you like. Juju Power, Juju Might and R.O.I.D.S. have a box each too (off unless you tick them), and so can any consumable of your own: type its name on the settings page or `/bsn add` and shift-click it. Preview it all anywhere with `/bsn raid` (your real buffs, bags and weapons, clickable). Out of combat only, since Forever hides buffs in combat.
- Click a consumable's icon to use it from your bags (a stone or oil goes straight onto the right weapon).
- Optional food and flask/elixir reminder in dungeons.
- Click an icon to cast the missing buff, out of combat (the game doesn't allow it in combat).
- While levelling: reminders for Well Fed and the Cozy Sleeping Bag's Well Rested, if you carry the food or the bag.
- Argent Dawn trinket: entering Scholomance or Stratholme without your Argent Dawn Commission, Seal of the Dawn or Rune of the Dawn on, a box reminds you, with a button to put it on; entering any other dungeon or raid with one still on, a box offers to put your old trinket back. Both can be dismissed and show once a visit.
- **Biome:** a line of text saying which biome you're in (Forest, Desert, Haunted...), so you know when biome gear gets its bonus. Move it anywhere and pick its font, size, outline and colours. It goes by the game's own biome data (the game doesn't tell addons); Hyjal Summit and The Barrow Deeps come from the test server's data so far and show with "(reported)", and where a biome isn't known yet it names the area you're in. Biome items boosted where you are glow in your bags, bank and character window, and their tooltips say whether the bonus is active here. Buff Notice has priority: with What Biome installed too, Buff Notice keeps all of this and What Biome switches itself off.
- Names under the icons, or just the icons. The icons sit under the game's windows (bags, character, map) unless you ask for them on top.
- Quiet in cities and inns. Forever hides buffs from addons in combat, so it checks them out of combat and times them from your own casts in between.
- `/bsn unlock`, `/bsn lock` move the icons, `/bsn test` sample buff and consumable icons, `/bsn raid` preview raid consumables, `/bsn add <item>` / `/bsn remove <n>` / `/bsn consumes` your own consumables, `/bsn list` the buffs it watches, `/bsn time <n>`, `/bsn size <n>`, `/bsn sound`, `/bsn reset`, `/bsn argent` (test the trinket box, `/bsn argent on|off`), `/bsn biome` (on or off, `/bsn biome move|lock|reset`)

## Professions

### Craft Services (`/cs`)
<img src="logos/CraftServices.png" alt="CraftServices logo" width="96">

Spots people asking for enchants, crafts and lockboxes in chat, for every profession: Enchanting, Blacksmithing, Leatherworking, Tailoring, Alchemy, Engineering, Jewelcrafting, Inscription, Cooking and First Aid, plus Lockpicking for rogues. Requests are listed in a small window with **Invite** and **Whisper** buttons, like Mage Services.

**It knows your recipes.** Open each profession window once and it reads every recipe you've learned, with its materials and description (it updates whenever you learn something). That's how it tells "you know this and have the mats" from "you don't have this recipe".

**Matching.** It understands links (recipe, item or enchant), recipe names ("runecloth bag"), and enchant nicknames: "crusader", "+7 agi gloves", "minor speed boots", "2h int". When a nickname could mean two enchants it asks what they want rather than guessing. It notices who brings the mats ("have mats", "your mats"), ignores other crafters' adverts ("WTS", "LFW") and never picks up mage requests (ports, water). Typos are allowed ("firey", "enchnter") as long as the first letter is right.

**Which professions.** It only watches the professions ticked on the settings page. The ones you've trained start ticked; tick any others you want to see, such as one an alt has.

**Replies** fill in the recipe, your price, the mats, what you're short of and their place in the queue: "Hi Ana, I can do Enchant Weapon - Crusader for you for 5g. You're #2 in line. Sending you an invite." Edit them on the settings page. Automatic replies (whispers only) and automatic invites (only when you know the recipe and have the mats, or they bring them) are there but off by default.

**Customers, start to finish.** Each request moves through *replied*, *invited*, *in your group*, *mats received*, *trading* and *paid*, and the title shows how many are in your queue. People you're helping stay listed while you work, and come back to the list if they leave and return. Repeat customers are tagged "regular".

**Trade helper.** A panel beside the trade window shows what they asked for, a mats checklist (what's in your bags and what they're handing over), their item in the "will not be traded" slot (whether the enchant fits it, or for a lockbox whether it's locked and your lockpicking is high enough), and what they're offering against your price. Its buttons:
- **Enchant their item**: the first click opens the recipe, the next one puts the enchant on their item.
- **Pick Lock**: casts it on their box.
- **Open recipe**: opens your profession at the recipe.
- **Ask to pay** and **Ask for mats**: a whisper (or party message) with your price or what's still missing.

**Profession button.** The big icon at the top-left of the window opens your profession at the recipe the selected request wants (or casts Pick Lock for a lockbox). Bind it to a key under Key Bindings > AddOns.

**Prices and advert.** Set prices with `/cs price crusader 5g` or on the settings page; they go into replies and the trade panel. Mark recipes to feature with `/cs feature crusader`, and the **Advertise** button posts "LFW Enchanter and Tailor in Orgrimmar: Crusader, Minor Speed. Whisper me!" in Trade (at most every 3 minutes; the game only allows it from a click or key press). Featured recipes you don't have the mats for are left out unless you choose otherwise.

**Payments and earnings.** After a trade it posts the result (payment received, mats received, cancelled or failed) in party chat or a whisper, and totals your earnings by profession and by recipe, per character and across all characters. Optionally (off by default) customers who've paid are removed from your group after a short wait, but only people you invited, only while you lead, and never in combat.

Forever hides chat text from addons inside dungeons, raids, M+ and PvP, so it only works out in the world.

- `/cs recipes` what it knows of your professions; `/cs can <recipe>` do you know it and have the mats
- `/cs price <recipe> <amount>`, `/cs prices`; `/cs feature <recipe>`, `/cs featured`
- `/cs ad` post your advert; `/cs shopping` mats you're short of for the current requests
- `/cs customers` your best customers (`/cs customers forget yes` clears them)
- `/cs autoreply`, `/cs autoinvite` turn those on or off
- `/cs pause`, `/cs resume`; `/cs filter here|nearby|all`; `/cs zone [auto|city]`
- `/cs add <phrase>`, `/cs list`, `/cs remove <n>`; `/cs exclude <phrase>`, `/cs excludes`, `/cs unexclude <n>`
- `/cs earnings`, `/cs receipts [auto|prefill|off]`, `/cs theme`, `/cs sounds`, `/cs soundfile <name>` (your own .ogg/.mp3 in `CraftServices\Sounds`)
- `/cs test` add sample requests, `/cs testtrade [complete|mats|cancelled|failed]` preview a payment message, `/cs show`

## Mage

### Mage Services (`/ms`)
<img src="logos/MageServices.png" alt="MageServices logo" width="96">

Spots people asking for portals or water in chat and lists them in a small window, each with **Invite** and **Whisper** buttons. Whisper opens your chat box with a reply already typed, so you just press Enter. The replies are edited on the settings page (`{name}`, `{dest}` and `{zone}` are filled in), and there's an optional automatic reply for people who whisper you directly: never for Trade or General posts, at most once per player every few minutes, with a separate reply when you can't help. Matching is loose: it ignores case and punctuation, allows small typos, understands city shorthand (UC, TB, Org, SW, IF, Darn), and ignores other people's adverts ("WTS portals", "mage here", "LF customers", enchanters, ports to every city) along with their other lines for 20 minutes, other mages, and portals you can't make (Dalaran, Shattrath and the like). Auto-invite is available but off by default, and can be limited to a number of customers at a time: it waits for a place to open up before inviting the next. It can also whisper your reply to the people it invites, so someone who asked in Trade or General knows who the invite is from. Works on any class, but it's made for mages.

**Location priority.** Requests are ranked against where you are (detected automatically, or pick a city with `/ms zone`):
- **Your zone:** asked in your zone's General or LocalDefense channel, in say/yell where you're standing, said they're asking from your zone ("port to UC from Org"), is a guildmate or friend whose list entry shows your zone, or a /who shows them there.
- **Unknown:** Trade chat reaches every city, so Trade (and whispers) only count as your zone if one of the above applies. Click **?** on the row to run a /who; the game only allows /who from a click, so it can't run automatically.
- **Elsewhere:** they're in another zone, want a port to the city you're already in, or want a portal you don't have yet.

**Show requests from** (settings, or `/ms filter here|nearby|all`): *Your city only*, *Your city + unknown* (the default), or *Everywhere* with the rest dimmed. The window title shows how many were hidden.

**Show or hide the window.** A small Mage Services icon on the edge of the minimap shows or hides the request window with a click (right-click opens the settings, drag it to move it round the minimap). While it's hidden, requests still come in and alert you as usual, and the icon shows how many are waiting. Clicking Mage Services on the minimap's addon button does the same (right-click for settings), and so do `/ms show`, `/ms hide` and a key binding. Shown by hand, the window stays up as a slim bar even when there are no requests, until you close it with x.

**Ignore players.** Shift-click the x on a request, type their name under Ignored players on the settings page, or use `/ms ignore <name>` (or `/ms ignore` with them targeted). Ignored players are never listed, alerted, invited or replied to, on any of your characters.

**Pause.** The window's **Pause** button (or `/ms pause`, or a key binding) stops taking requests on that character: no list, alerts, glows or replies until you press **Resume**. While paused the window shrinks to a slim bar with the Resume button; close it with x if you like. Payment messages for people you've already served still work.

**Group trips.** When two or more people want the same city, their rows get an **All** button (e.g. "All 3") that invites everyone going there at once, so one portal serves them all. Optionally (off by default), once your portal is up, customers who were standing with you are removed from the group as they go through, so there's room for the next lot. It only removes people you invited from Mage Services or who asked you in chat, and only while you lead the group. Once someone you invited from Mage Services joins, a small marker button (Star unless you pick another) appears under the portal button: one click, or its key binding, puts the marker over your head so customers can spot you in a crowd. It's offered once per group (right-click hides it) and can be turned off. The game only lets a marker go on with a click, so it can't be automatic.

**Advertise.** The **Advertise** button on the window (or `/ms ad`, or a key binding) posts your own advert in Trade, General, say, yell or any other channel you're in (picked by number on the settings page, or `/ms adchannel 6`): by default "Mage in Orgrimmar selling portals to UC and TB, plus food and water. Whisper me!", listing the portals this character actually has. It goes out at most once every 3 minutes (adjustable), and the button counts down until the next one. The game only lets addons post in channels from a click or key press, so it never posts by itself. The text is edited on the settings page, and an optional slim bar keeps the button on screen when there are no requests.

**Runes.** The bottom right of the window shows how many Runes of Teleportation and Runes of Portals you carry, and you get a chat warning when Runes of Portals drop below 5 (adjustable). The warning starts once it has seen a portal use a rune.

**On-screen alerts.** The matching Portal or Conjure button on your action bars glows (Blizzard bars, Bartender4, ElvUI and Dominos), a message shows at the top of the screen, and the screen edges flash. Each can be turned off.

**Portal button.** A big icon at the top-left of the window casts the portal for the selected request (or Conjure Water for a water request). The top request is picked automatically; click a row to pick another. It can be bound to a key under Key Bindings > AddOns. It updates as soon as combat ends, since the game doesn't allow spell buttons to change during combat.

**Trading water.** Water requests get a **Trade** button that opens a trade and puts your conjured water in (how many stacks, and food too, are on the settings page). When a water customer opens a trade with you, the water goes in by itself. You still click Trade to finish.

**Payment messages.** After a trade with someone who asked (or is in your group), it posts the result: payment received (gold and any items), completed with no payment, cancelled, or failed with the reason. It uses party chat if they're still in your group, otherwise it whispers them. Choose whether it sends automatically, only types it into your chat box for you to send, or stays off.

**Earnings.** Gold received is totalled per character, split into portals (with a per-city breakdown), water/food and other, plus a total for the current session. It's shown at the bottom of the window, on the settings page and with `/ms earnings`. **Export to CSV** (under Earnings on the settings page, or `/ms export`) opens each paid trade, recorded from 2.8.0 on, and your totals in a box to copy into a spreadsheet.

Forever hides chat text from addons inside dungeons, raids, M+ and PvP, so it only works out in the world.

- `/ms theme [dark|light]` window theme (also on the settings page)
- `/ms sounds`, `/ms sound <number>` list and pick the alert sound (also a dropdown on the settings page); `/ms soundfile <name>` uses your own .ogg/.mp3 from `MageServices\Sounds`
- `/ms earnings` totals (all characters, this character, this session, split into portals and food & water); `/ms earnings reset` for clearing options
- `/ms export` your trades and totals as CSV, to copy into a spreadsheet
- `/ms receipts [auto|prefill|off]` how payment messages are posted
- `/ms paidmsg`, `/ms nopaymsg`, `/ms cancelmsg`, `/ms failmsg <text>` change them (`{name}`, `{amount}`, `{reason}` are filled in)
- `/ms testtrade [complete|cancelled|failed]` preview a payment message (typed only, never sent)
- `/ms zone [auto|city|zone]` show or set your location, e.g. `/ms zone uc`
- `/ms pause`, `/ms resume` stop or start taking requests on this character
- `/ms filter here|nearby|all` which requests to show
- `/ms add <phrase>` watch for your own phrase too, e.g. `/ms add lf summon`; `/ms list`, `/ms remove <n>`
- `/ms exclude <phrase>` never match lines containing it; `/ms excludes`, `/ms unexclude <n>`
- `/ms portmsg <text>`, `/ms watermsg <text>`, `/ms custommsg <text>`, `/ms cantmsg <text>` change the replies
- `/ms autoreply` turns automatic replies to whispers on or off
- `/ms ad` post your advert
- `/ms adchannel <number or name>` where your advert goes, e.g. `/ms adchannel 6` or `/ms adchannel trade`
- `/ms ignore <name>` (or with them targeted) never list or reply to that player; `/ms ignored`, `/ms unignore <name or n>`
- `/ms show`, `/ms hide` show or hide the request window; `/ms icon` turns the minimap icon on or off
- `/ms test` add sample requests

## Retired

**Proc Plates** (formerly Overpower Plates) is now part of Proc City. Its last version hands over to Proc City 1.4.0 or later, which brings its settings with it, so the `OverpowerPlates` folder can be deleted once Proc City is installed.

## Problems and ideas

Found a bug or want something changed? [Open an issue](https://github.com/miff88/wow-forever-addons/issues/new/choose) and pick the addon. For errors, include the Lua error text (type `/console scriptErrors 1`, then `/reload`, to see them).

## Licence

All rights reserved. The addons are free to download and use, but please don't copy or republish them. See [LICENSE](LICENSE).

## Releasing

Releases are automatic. When a new version (the `## Version:` line in an addon's .toc) reaches `main`, the "Release addons" workflow uploads it to CurseForge as a WoW Forever (1.60.1) file and creates a GitHub release and tag `<Addon>-v<version>` with the same zip. Only addons listed in `curseforge.json` are released. CurseForge uploads need the `CF_API_TOKEN` repository secret. The workflow can also be run by hand from the Actions tab, and a failed upload is retried on the next run.

**Shared files.** Code and data used by more than one addon lives once in `shared/` and is copied into each addon by `tools/sync_shared.py`. The biome table (`Biomes.lua`) and the biome text (`BiomeText.lua`) are shared by Buff Notice and What Biome, so any biome change goes into both and both get a new version together. The tests refuse a release if the copies differ, or if a shared file changed while one of those addons kept a version that's already out.
