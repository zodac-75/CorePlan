# AllClassPlan 0.1.53

- **Profession cooldowns for all your characters.** Mooncloth, transmutes, Salt Shaker and any other recipe with a cooldown are remembered per character (open the profession window once to catch WoW Forever's own ones), and the plan window shows a Cooldowns line with the next ones; click it for My characters. When one is ready, a popup shows (plus a chat message), on whichever character you play; it waits until you're out of combat. Turn the messages or just the popup off under Professions in the settings (/acp cooldowns, /acp cdpopup).
- **My characters** (/acp alts, or the button in the quick menu and settings): every character's level, gold, professions, rested XP, where it logged out and its profession cooldowns, plus your gold on all characters. Right-click a name to forget a character.
- **Repair warning.** Entering a dungeon or raid with gear under 30% durability gives a warning and a sound. Turn it off under Gear and bags (or /acp repairwarn).
- **Bug reports that help.** When the addon hits a Lua error it keeps a copy and tells you once; /acp bug opens the text to copy into a comment on CurseForge. The game's own error handling (and BugSack) work as before.
- **Set bonuses work better and in every language.** Bonuses you already have ("Set: ..." without a count) now count too, and the bonus texts are read with the game's own stat texts, so German, French and the other clients get set bonuses in the upgrade score.
- **Weapon oil with mage scroll imbues on non-English clients.** The oil is recognised by its item name, so an unknown imbue no longer hides the oil icon.
- **Artisan Cooking and First Aid, step by step.** While your cap is 225, the crafting window lists what the Artisan quests need and where to get it: the Giant Eggs, Zesty Clam Meat and Alterac Swiss for Dirge in Gadgetzan, and how the Triage test works (for your faction).
- **German campfire talk**: the 558 lines added in 0.1.50 are now in German too.

# AllClassPlan 0.1.52

- **Mage: Polymorph warning at the right time for every rank.** When the game didn't tell which rank you cast, the alert assumed rank 1 (20 seconds) and warned far too early with a higher rank. It now knows each rank and Pig/Turtle by spell ID, reads the exact time from the sheep when the game allows it, and otherwise uses your highest rank from the spell book (or your level).
- **Fishing: Nat Pagle's four fish.** While your Fishing cap is 225, the fishing part of the crafting window lists the Artisan quest's four fish and exactly where they bite: Feralas Ahi in the Verdantis River (Feralas), Misty Reed Mahi Mahi on the Misty Reed Strand (Swamp of Sorrows), Sar'theris Striker on the Sar'theris Strand (Desolace) and Savage Coast Blue Sailfin on the Savage Coast (Stranglethorn Vale).

# AllClassPlan 0.1.51

- **Set bonuses count in the "all stats weighted" upgrade score.** A set piece now gets the bonus it would turn on with what you wear: wearing one piece of a two-piece set, the second piece also brings the "(2) Set:" bonus. Swapping out a set piece counts the bonus you'd lose. Works on English game clients (other clients leave set bonuses out as before). Thanks to Arcanak for the idea!

# AllClassPlan 0.1.50

- **Much more campfire talk.** Over 550 new lines: jokes, greetings, food and fire talk, lines for snow, rain, desert, swamp, spooky and green zones, for night, morning and evening, and 16 new lines for every class. The campfire now has over 1,000 lines, so you rarely hear the same one twice.

# AllClassPlan 0.1.49

- **Priest: no more "train Lightwell".** Lightwell is still in WoW Forever's game files, but the priest trainers don't teach it, so the trainer list stopped suggesting it at level 40. Thanks for the report!

# AllClassPlan 0.1.48

- **Weapon oil only in dungeons.** Don't want the oil and stone icon while you quest? Tick "Weapon oil only in dungeons and raids" under Buffs and reminders in the settings (or type /acp oildungeon), and it only shows inside dungeons and raids.
- **Weapon oil with a mage scroll imbue.** Imbue Manablade and the other mage scroll imbues stack with an oil, but the game reported the weapon as already buffed, so the oil icon stayed away. It now reads the weapon's tooltip and only counts the oil or stone.
- `/acp buffdebug` now also shows the weapon buff: time left, the item a click would use and your oil settings.

# AllClassPlan 0.1.47

- **Weapon oil by spec, or your own pick.** Shadow priests and Balance druids now get Wizard Oil first, Holy paladins Mana Oil, the other healers Mana Oil as before. Want something else? Right-click the oil icon to switch between Auto (by spec) and each kind you carry; the tooltip shows what is picked. If the picked oil runs out, it falls back to the next best you have.

# AllClassPlan 0.1.46

- **Weapon oil and stone reminder.** If you carry a wizard or mana oil (casters), or a sharpening stone or weightstone that fits your weapon (warriors, paladins, hunters), and your main hand has nothing on it or it is about to run out, an icon shows in the buff row. One click puts the best one you carry on your weapon. It picks sharpening stones for swords, axes and daggers and weightstones for maces and staves. Turn it off with the other buff icons in the settings. Rogues keep their poison icons, shamans their imbues.

# AllClassPlan 0.1.45

- **Fix: Horde mages no longer get told to learn Alliance teleports.** The mage plan suggested Teleport: Stormwind, Ironforge and Darnassus to everyone. Horde mages now get Teleport: Orgrimmar and Undercity at 20 and Thunder Bluff at 30, and the rune and supply check recognises them on every client language. Thanks for the report!

# AllClassPlan 0.1.44

- **Campfire talk in German.** On a German game client the campfire button now says its lines in German, so the players around the fire can read them: all the greetings, jokes, zone and weather lines and class lines, translated by Morgrasha with the puns adapted, plus a handful of extra mage jokes for mages. Prefer English? Tick "Campfire lines in English" under the campfire option in the settings, or type /acp campfire english. Other clients keep the English lines.

# AllClassPlan 0.1.43

- **Warrior: new talent plan "Englundz Arms".** Arms with a two-hander all the way to 60 (34/17/0), in the leveling order from LudiDeo's Arms guide on Mobalytics: Improved Overpower and Deflection early, Weaponmaster and Improved Slam in the 30s, Mortal Strike at 40, Spearing Strike at 46, then Cruelty, Unbridled Wrath and Enrage in Fury. Pick it in the settings or with /war plan.

# AllClassPlan 0.1.42

- **Fix: buff reminders on non-English clients.** On German, French and other clients the buff watcher kept asking for buffs you already had (Arcane Intellect, Frost Armor and the like), because it compared the game's translated buff names with the English ones. Thanks to Morgrasha for finding it and sending the fix.

# AllClassPlan 0.1.41

- **More profession trainers:** the trainer lists (and the arrow to the trainer) now include the WoW Forever places players have found: Master Mycologist Shurome in the Emerald Sanctuary (Felwood) teaches Alchemy to every rank for both factions, Kaylaena Springwhisper on Mount Hyjal teaches Engineering to every rank, Dalaran has Alchemy, Enchanting and Tailoring up to Expert for the Alliance, Melanie Sable in Riverglades teaches Expert Enchanting, Shen'dralas has Tailoring and Leatherworking up to Expert after its quest chain, and Valanaar on Zephras Isle has Blacksmithing, Leatherworking and Tailoring up to Journeyman.

# AllClassPlan 0.1.40

- **Easter eggs split in two:** the gathering surprises (herbs, ore, hides, rare finds) now have their own tick box in Settings > Look, next to the other Easter eggs (emotes, dings), and their own command `/acp gathereggs`. If you had the Easter eggs off, both stay off.

# AllClassPlan 0.1.39

- **Fix:** a /reload in the middle of a fight gave an "action forbidden" error, because the addon made its protected buttons in combat. It now starts up as soon as the fight is over.
- **Mage: the Fingers of Frost icon is gone again.** WoW Forever hides the proc from addons during combat (by name, spell ID, buff list and aura messages alike), so it could only show after the fight. Your normal buff bar still shows it.

# AllClassPlan 0.1.38

- **Mage: Fingers of Frost icon.** While the proc is up, its icon sits on your screen with the charges and seconds left, flashes and pings once when it lands. Works without a target. In combat the game can hide the buff from addons; then the icon follows the Ice Lance proc glow, and `/acp fofdebug` shows what the game tells the addon (please share it if the icon stays away in a fight). Move it with Unlock UI, Ctrl+wheel to resize. Tick boxes in the settings (`/acp fof`, `/acp fofsound`).
- **Priest: Divine Spirit** in the buff watcher (yourself, and mana users in your party), like Power Word: Fortitude.
- **Talent plan:** some clients give the talent trees in two parts instead of three, which mixed up Beast Mastery and Marksmanship (the next talent said "Beast Mastery" for a Marksmanship talent). The trees now come out right either way.
- **Talent plan:** if you skipped a talent in a row above the next one (right-click on the next talent), the addon now tells you in chat and how to undo it (`/acp skip reset`). `/acp talentui` lists your skipped talents.

# AllClassPlan 0.1.37

- **Rare finds:** Black Lotus and Arcane Crystal now each show their own picture (the game did not always give out the icon, so it fell back to a crystal). `/acp egg rare` takes turns between them; `/acp egg lotus` and `/acp egg crystal` pick one.
- **Upgrade check in tooltips:** now two lines. The first is the plain change in your main stat (spell power, healing or attack power), the second the overall score with all stats weighted (Intellect, Stamina and so on), e.g. "Spell power: -2" and "Better overall: +0.6". Settings > Items lets you show both, only the main stat or only the overall score.
- **Talent plan:** if the next talent in your plan can't be found in the game's talent tree, the addon no longer jumps ahead to a talent further down (with its row still closed). It stays on that talent and says so in chat once; right-click it or use `/acp skip` to go past it. `/acp talentui` (with the talent window open) now also lists every talent the addon finds in the game's tree, for bug reports.

# AllClassPlan 0.1.36

- **Profession guide, checked against the game's own skill colours:** Blacksmithing uses Rough Bronze Leggings at 95-100 and 112-125 (Patterned Bronze Bracers is only taught at 120), and Engineering stops Heavy Blasting Powder at 145, where it turns grey, and makes Whirring Bronze Gizmos to 150 (you need them for Explosive Sheep anyway).
- **Profession names:** Elixir of Firepower, Elixir of Detect Undead and Mithril Head Trout had the wrong names in the guide, so they showed in English on other client languages.
- **Fresh quest and dungeon data** from QuestieDB (new translations, a few moved quest givers).

# AllClassPlan 0.1.35

- **More campfire talk:** about 150 new lines, now 490 in total. 45 of them are for when you target another player (30 new greetings), plus new jokes, fire, food and weather talk and four new lines for every class.
- **Rare finds:** loot a Black Lotus or an Arcane Crystal and everyone in your group who has the addon sees the item fall across their screen with "<Name> just got a bit richer". Always, no dice. It also shows for you. `/acp egg rare` previews it.
- **Fix:** a Lua error when the game sent a hidden (secret) chat message about a profession skill-up or experience. Those messages are now skipped. Names and item tooltips from the game are handled the same way.
- **Profession guide:** Blacksmithing 75-80 is now Silver Rod (Runed Copper Belt is taught at 80 in WoW Forever), and Enchanting goes 70-85 with Enchant Chest - Inferior Stamina before Enchant Bracer - Minor Stamina.

# AllClassPlan 0.1.34

- **Rank check: low ranks on purpose.** A lower rank next to the best rank of the same spell (a cheap Arcane Explosion rank 1, a small heal) is no longer reported. To allow old ranks of a spell even on their own, use `/acp ranks keep <spell>` (again to undo, `/acp ranks keep` lists them).
- **Buff food:** when Well Fed lands while you eat, the food bar turns gold, says "Well Fed!" and pings, so you know you can stop.

# AllClassPlan 0.1.33

- **Bandage bar:** a third row for bandages that works in combat too. It counts down the 8 seconds of bandaging with your health and %, then shows how long until you can bandage again (Recently Bandaged). Its own tick box in the settings (Buffs), or `/acp bandagebar`.

# AllClassPlan 0.1.32

- **Eating and drinking bars show %:** your health % at the end of the food bar and your mana % at the end of the drink bar (the game fills in the mana number itself, since WoW Forever hides it from addons).

# AllClassPlan 0.1.31

- **Eating and drinking bars:** food and drink each get their own timer that counts down, with your health filling up under the food bar and your mana under the drink bar. A bar says "Full!" when that one is full. Turn it on or off in the settings (Buffs) or with `/acp eatbar`; move it with "Unlock UI".
- **Tailoring 250-300 follows WoW Forever now:** Runecloth Cuffs from 250 (pattern from Pexmit in Mount Hyjal, or the Horde quest Threading a Solution), then Runecloth Shoulders to 300, instead of the old Earthenweave route.

# AllClassPlan 0.1.30

- **Bag check: AH prices from Auctioneer and TSM too.** If you don't use Auctionator, the bag check and the item tooltips now take AH prices from Auctioneer or TradeSkillMaster instead (Auctionator first, then Auctioneer, then TSM's market value).

# AllClassPlan 0.1.29

- A few more surprises for gatherers in your group.
- **Dungeon guide: loot from the new dungeons.** City of Dalaran, Excavation Site, Ruins of Lordaeron and Hall of Thanes now list their boss loot (Dalaran had none before), and every dungeon's loot is refreshed from the latest WoW Forever data. Necks, rings, cloaks, off-hands and trinkets from the new dungeons are no longer left out.
- **Loot is ranked:** the biggest upgrade for you is at the top.
- **Buff watcher and scrolls:** a Scroll of Intellect, Stamina or Spirit that is stronger than your Arcane Intellect, Power Word: Fortitude or Divine Spirit now counts as that buff until it runs out (the game won't let your weaker rank replace it). A weaker scroll still gets the reminder, since your cast replaces it.

# AllClassPlan 0.1.28

- **Mage: range icon.** While you have an enemy target, an icon with Frostbolt (Fireball with the Fire plan) shows whether you can reach it: red out of range, full colour in range. Talents like Arctic Reach count. Move it with "Unlock UI"; turn it off in the settings or with `/acp range`.
- **Shaman: no more false "old rank" warnings for totems.** The rank check counted the game's hidden totem sets (and the vehicle bar), action slots you never see, and asked you to update a totem that wasn't on any of your bars. Those slots are skipped now.

# AllClassPlan 0.1.27

- **Mage: read your scrolls from the bag check.** If you know Comprehend Scroll, the bag check (`/acp de`) lists your undeciphered scrolls in their own group, lowest skill first. Click a row to decipher it. Scrolls you need more Comprehension skill for show the skill needed (English clients).
- **Gold goal in the settings:** a tick box turns the gold goal line on or off (it starts at 100 g if you had none; hiding it keeps the amount), and you type the amount in gold in a box under it. An empty box removes the goal. `/acp goal 100 mount` still works and keeps its label.

# AllClassPlan 0.1.26

- **Where to level:** a new line in the plan window suggests the one or two zones that fit your level best and the next one coming up, per faction (worked out from WoW Forever's quests, including Forever's own zones). Click it for an arrow to the zone's quest hub, right-click for the second zone. Turn it off in the settings or with `/acp levelzones`.
- **Hunter ammo tracker:** counts only ammo that fits your weapon (arrows for bows and crossbows, bullets for guns), shows your ammo and the next best you carry in the plan window, tells you when vendors sell better ammo for your level, and at a vendor says how many stacks to buy. New setting "Ammo to carry" (default: what your quiver or ammo pouch holds).
- **Shaman:** new plan "Enhancement (drakeosvr's build)" (17/26/8), a player's build: no Rage of the Farseer, Tidal Focus and Mindfulness, the rest in Elemental with Convection. Pick it with `/acp plan`.
- **Mage:** the Frost leveling plan takes Shatter (level 25-27) before Improved Frost Nova; it doesn't need Improved Frost Nova in WoW Forever.
- **Tailoring:** the 95-140 route follows WoW Forever's recipe levels: Woolen Boots (95-110), Double-stitched Woolen Shoulders from the trainer at 110 (110-125), then Gloves of Meditation (125-140).

# AllClassPlan 0.1.25

**Better on non-English game clients** (German, French, Spanish, Portuguese, Russian, Italian):
- **Upgrade check works on every client language.** It now reads the stats from the game's own stat list instead of the English tooltip text, so tooltips and the dungeon loot list show upgrades again.
- **Zone tips show up in every language.** Zones are matched by their ID, not their English name.
- **Names in your game's language:** the dungeon guide shows dungeon, quest and NPC names as your client names them, and the zone tips and profession help show trainers, vendors, places, items and recipes the same way (also on the map arrow). NPC and quest names come from QuestieDB's translations (not available for Italian); items, places and spells come from the game itself.

On English clients nothing changes.

# AllClassPlan 0.1.24

- **Dungeon guide on non-English game clients:** the loot list now shows all loot your class can wear, with a note that the comparison with your gear needs an English client. Before, it was empty and said nothing was better than what you wear.

# AllClassPlan 0.1.23

- **Shaman: the Maelstrom Weapon 5/5 call-out now works in combat.** The game doesn't list the talent as a known spell, so the call-out only checked the buff list, which is hidden in combat. It now always looks the buff up by name. `/acp mwdebug` also shows whether the talent is learned.
- **Shaman: new Enhancement talent plan** (12/31/8), after player feedback: gear is Strength now, so only 2/5 Ancestral Knowledge; Maelstrom Weapon was nerfed, so 2/5; Tidal Focus 5/5 (hit) and Mindfulness 3/3 (mana) from Restoration; the rest goes into Elemental (Concussion, Elemental Devastation, Call of Flame).
- **Dungeon guide: the loot list only shows upgrades** for you (also ones you are not high enough level for yet). Before, it also listed items that are worse than what you wear. When nothing is better, it says so instead of showing a raw text key.

# AllClassPlan 0.1.22

- **Fixed wrong "Downgrade" / "Upgrade" in item tooltips.** The upgrade check now understands more tooltip lines:
  - "Increases healing done by up to X and damage done by up to Y for all magical spells and effects" (damage counts for casters, healing for healers). Before, such items counted as 0 and could show as a downgrade.
  - Shaman and druid: damage to one school (for example Nature spell damage) now counts, a bit lower than general spell power.
  - "+X Mana per 5 sec" with a capital M now counts as mp5.
- **No longer counted as stats:** "Use:" and "Chance on hit:" effects (they only last a short time), bonuses that only work against some mobs ("when fighting Undead", "damage done to Undead"), and ranged attack power for shaman, druid, warrior and paladin.
- `/acp eggdebug` also shows addon messages from other players (for finding out why a group ding notice didn't show).

# AllClassPlan 0.1.21

- **One "Unlock UI" switch.** It replaces "Move shatter indicator & buffs" and "Lock windows". Tick it and you can drag the combat helper, the buff icons, the campfire button, the drink alert, the Walk on Air timer and all windows; Ctrl + mouse wheel changes their size. Untick it when you are done. It is in the minimap quick menu, in the settings under "Look & windows" and as `/acp unlock`. (`/acp lock` and `/acp move` still work.)
- `/acp buffdebug` also shows which tracking (Find Minerals / Find Herbs) the addon remembers, to find out why the reminder doesn't show.

# AllClassPlan 0.1.20

- **Works on more game languages.** Spells, buffs, talents and professions are now looked up by their spell ID instead of their English name, so the combat helper, buff watcher, rank check, talent plan and the rest also work on a German, French, Spanish, Portuguese, Russian or Italian game client (the game language is detected on its own). English clients behave exactly as before. I can only play on an English client myself, so please tell me if something is still off on yours. `/acp ids` shows which names the game gives back on your client.
- **Italian added** as an interface language (Italiano), next to English, Svenska, Deutsch, Русский, Français, Español and Português. Try `/acp lang it`.
- **The upgrade check in tooltips is off on non-English clients for now.** It reads the item tooltip text, which is English only. It works as before on English clients.
- Rank check also understands macros with a non-English rank in brackets, for example "(Rang 1)".
- Fixed a language check that wrongly reported a missing text.

# AllClassPlan 0.1.19

- **New: campfire talk.** Sit by a campfire and a button shows up when you have the "Campfire Nearby" buff. Click it and your character says a funny line (jokes, greetings, weather talk, hundreds to pick from). `/acp campfire` says one too, and there is a tick box to turn the button off.
- **Reminder for Find Minerals and Find Herbs.** When the tracking falls off (you died, say), an icon in the buff row reminds you and a click casts it again. It only shows for a tracking you know and have had on before, never while another tracking is active, and each one has its own tick box in the settings.
- **Shaman: Maelstrom Weapon 5/5 now works in combat.** The call-out looks the buff up by name instead of reading the buff list, which the game hides in combat. `/acp mwdebug` shows what the game tells the addon, if it still doesn't show.

# AllClassPlan 0.1.18

- **Arrow to your trainers.** Click the "Trainer: ..." line in the crafting window, or the "train Expert: ..." goal line in the plan, and an arrow points to the nearest profession trainer; click again for the next one. Right-click also opens the map there.
- **Arrow to your class trainer.** Click the "Train now: ..." line for an arrow to the nearest trainer of your class and faction (click again for the next). Right-click also opens the map. `/acp train` still lists what you can train in chat.
- **Fixed: Mark of the Wild reminder vanished with Might of Stormwind.** The buff watcher wrongly believed Might of Stormwind always blocks Mark of the Wild. It now reminds you; if the game really refuses the cast, the icon still hides itself for a while.

# AllClassPlan 0.1.17

- **The flower egg is calmer and only starts now and then.** The herbalist's own addon rolls the dice, 10% for each flower picked (change it with `/acp flowerchance 0-100`), and tells the party, so everybody sees it at the same moment. This means she needs this version for others to see it. The effect is also a little smaller and quieter.
- **New pictures for the easter eggs.** The disco ball, violin, fish, cake, heart, crown, cloud, note, beer mug, egg, pumpkin, rainbow, star and train are redrawn, and the flower is now an orchid, in one consistent, much nicer style.

# AllClassPlan 0.1.16

- **Windows hide in combat.** The plan window, crafting window, dungeon guide and settings go away when a fight starts and come back when it ends. New tick box "Show windows in combat" (`/acp combatwin`) keeps them open. A window you open yourself during the fight stays. The bag check is included: with the tick box on it stays open in combat, but its sell and destroy buttons don't work until the fight is over.

# AllClassPlan 0.1.15

- **The flower egg also starts from the loot line.** When the party sees that the herbalist receives an herb, the flower egg starts, so it works even if her addon is old or her cast isn't visible.

# AllClassPlan 0.1.14

- **New easter egg: a flower.** When a certain herbalist in your party goes astray to pick a flower, the whole screen lets you know. Preview it with `/acp egg flower`.
- **Roll eggs reach the whole group.** Pressing Need now starts the Need egg right away, and your addon tells the party about your Need, 1, 67 and 100 rolls, so everyone with the addon sees them even if the chat line never reaches their screen.

# AllClassPlan 0.1.13

- **Mage: bigger icons in the supplies line** (water, food and runes).

# AllClassPlan 0.1.12

- **Mage: the supplies line shows icons.** Water and food show the icon of the best water and food you carry, with how many you have.
- **Mage: runes in the supplies line.** Once you know a teleport, the supplies line also shows your Rune of Teleportation, and once you know a portal, your Rune of Portals: the rune's icon with how many you carry (red when you have none, yellow when you're down to the last two).

# AllClassPlan 0.1.11

- **Mage: the Frost Nova guess is safer and optional.** The target stops counting as frozen as soon as it moves (a missed or broken Nova), and you can turn the guess off in the settings ("Shatter: count your Frost Nova as frozen") or with `/acp novaguess`.
- `/acp shatterdebug` also checks whether your own buffs (Fingers of Frost and others) can be read by name in combat, whether Ice Lance glows, and whether your target is moving.
- The Frostbolt-without-Ice-Lance call-out is translated into every language.

# AllClassPlan 0.1.10

- **Mage: the shatter call-out sees a frozen target in combat.** The game refuses to show addons the auras on enemies in combat, so the frozen debuff couldn't be read. Now your own Frost Nova counts: for its 8 seconds the target in range is treated as frozen (until you cast Ice Lance). Fingers of Frost can't be seen in combat either; that one is still open.
- `/acp shatterdebug` also prints the full error text, what the game says about secret auras and when you last cast Frost Nova.

# AllClassPlan 0.1.9

- `/acp shatterdebug` now tries every way of reading auras (by name, by index with different filters, the old functions) and says which ones work, to find out why a frozen target isn't seen in the game.

# AllClassPlan 0.1.8

- **Mage: the shatter call-out shows Frostbolt on a frozen target even if you haven't learned Ice Lance yet** (it's a talent). Before, nothing showed until you had Ice Lance.

# AllClassPlan 0.1.7

- **Mage: the frozen-target / Fingers of Frost call-out looks the auras up by name**, which still works when the game hides the aura list from addons (in combat). Before it could miss a frozen target.
- New hidden command `/acp shatterdebug`: prints what the shatter indicator sees (target, Ice Lance, the auras on you and your target).

# AllClassPlan 0.1.6

- **No waiting time on the "somebody needs" egg either.** Everyone rolls at the same time, so every Need roll gets its egg right away.

# AllClassPlan 0.1.5

- **Fixed: the "somebody needs" easter egg didn't start in the real game.** The game doesn't say "X has selected Need", only "Need Roll - 55 for [item] by X"; AllClassPlan now reacts to that line too (and reads the player's name from links).

# AllClassPlan 0.1.4

- **No waiting time between roll eggs.** Every roll of 1, 67 or 100 gets its egg right away, also straight after another one.

# AllClassPlan 0.1.3

- **Fixed: a 100 (or 67) rolled soon after another roll egg didn't show.** Only identical roll lines are skipped now, not every roll for six seconds.
- `/acp eggdebug` now also prints an error if an egg effect fails.

# AllClassPlan 0.1.2

- New hidden command `/acp eggdebug`: prints every loot roll line as the game sends it and what the easter eggs made of it, to track down rolls that don't trigger an egg.

# AllClassPlan 0.1.1

- **Fixed: the roll easter eggs (1, 67, 100) didn't show in the real game.** The roller's name comes as a clickable link in loot roll lines, which AllClassPlan didn't recognise, so nothing happened. Names are now read from links too.

# AllClassPlan 0.1.0

First full release: all nine Plan addons (mage, shaman, druid, warrior, paladin, warlock, priest, hunter, rogue) in one install.

- **Your settings come along:** the first time a character logs in, the settings from MagePlan, PaladinPlan, ... are copied. Keep the old addon installed until every character has logged in once, then remove it.
- **All the old commands work:** `/mp`, `/sp`, `/dp`, `/war`, `/pal`, `/wl`, `/pp`, `/hp` and `/rp` go to AllClassPlan, next to `/acp`.
- **Seven languages:** English, Svenska, Deutsch, Русский, Français, Español and Português (BR).
- Language and layout profiles are shared by all your characters.
- Since beta6: settings only one class uses (the paladin's blessing picks, hidden buff icons, ...) survive the move, and hiding a buff icon on one class no longer hides another class's icon.

# AllClassPlan 0.1.0-beta7

- **Fixed: settings only one class uses were lost when a second class moved over.** The paladin's blessing picks, the shaman's Stormstrike call-out, the mage's Polymorph helper and your hidden buff icons now survive the first login with AllClassPlan, also when another character got there first.
- **Fixed: hiding the paladin's aura icon also hid the shaman's shield icon** (and the other way around), because all classes now share the layout profiles.
- If AllClassPlan can't start, it now says why in chat instead of staying silent.

# AllClassPlan 0.1.0-beta6

- New easter egg: roll a 1 and the screen feels your pain.

# AllClassPlan 0.1.0-beta5

- **Fixed: AllClassPlan didn't start** (no window, no minimap icon, "only active on ... characters"). It now starts properly at login.

# AllClassPlan 0.1.0-beta4

- New easter eggs: roll a 100 on loot (need or greed, or /roll) and the screen celebrates. Need 100 gets the big show. Roll a 67 and you'll see.

# AllClassPlan 0.1.0-beta3

- **New languages: Deutsch, Русский, Français, Español and Português (BR).** Every menu text, message and tip is translated. Until you pick a language yourself, the addon uses your game's language when it has it (otherwise English). Change it in the menu (Language) or with `/acp lang` (or `/acp lang de`, `ru`, `fr`, `es`, `pt`, `sv`, `en`).

# AllClassPlan 0.1.0-beta2

- **Class logos are back in the settings window:** each class shows its own logo again (the mage logo on a mage, and so on). The AllClassPlan icon stays in the addon list and on the minimap button.

# AllClassPlan 0.1.0-beta1

- **Your settings come along:** the first time a character logs in with AllClassPlan, the settings from MagePlan, PaladinPlan, ... are copied (plan, windows, text sizes, profiles, language). Keep the old addon installed until every character has logged in once.
- **All the old commands work:** `/mp`, `/sp`, `/dp`, `/war`, `/pal`, `/wl`, `/pp`, `/hp` and `/rp` all go to AllClassPlan, on every character. Help and chat now say `/acp` (for example `/acp egg dance`).
- **No doubles:** a stand-alone Plan addon that knows about AllClassPlan steps aside by itself. An older one keeps running and AllClassPlan stays out of the way on that character, until you update or remove it.

# AllClassPlan 0.1.0-alpha1

- **First test build:** all nine Plan addons in one install. It loads the part for the class you log in on. If the stand-alone addon for that class (MagePlan, PaladinPlan, ...) is also installed, that one runs and AllClassPlan stays out of the way on that character.
- Language and layout profiles are shared by all your characters.
- `/acp` works on every class, next to the class's own command (`/mp`, `/pal`, ...).
- Not on CurseForge yet.
