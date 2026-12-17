---
type: index
tags: [index]
aliases: [Wiki index, Home, Spellsmith wiki]
updated: 2026-12-16
reviewed: true
---
# Spellsmith wiki

The record of what Spellsmith is and why. Each page states the current design first and the dated decisions behind it second. The rules for keeping it current are in `AGENTS.md` at the repo root.

## Concepts: systems and rules

- [[spell-system]] — Spell = Element + Behavior + Modifier, ten runes of each and 1,000 spells, plus twenty ready spells; how stats are derived and a cast is executed; the safety limits; how the wand or staff in hand stores the spells and scales them.
- [[spell-tiers]] — Every spell's tier 1-6 (forged 1-4 by behavior, Overcharge one more; ready spells 4-6, the sixth the mythic spells') and the weight it adds: sound layers, trauma camera shake, screen pulses from tier 4, and tier 5 ultimates with a 0.75 s invoke, a cinematic on the caster's camera and broken ground (glowing cracks, heaved slabs from Blender rocks).
- [[equipment]] — The ten wands and staffs: prices, bonuses, spell slots, carrying and swapping, the shop, the model in the hand.
- [[gear-and-enchanting]] — Since 2026-12-16 the Wizard Gear window (the menu's Gear button): a paper doll of ten slots round the wizard's own avatar (the weapon slots and the Cape live, seven dark under a padlock), an Enchant tab where coins and essence raise a slot +0 to +20 with every stat shown before and after, the level kept for a better item, a new look every five levels in the world, essence from the endless tower, and the Stats tab.
- [[endless-tower]] — The single-player mode in front of the spawn (since 2026-12-15): sixty arenas since 2026-12-16 (thirty before), a stage each, a boss every tenth (six bosses), endless in laps; each player's own enemies (owned, removed from other clients), gates green to best + 1, the stage bar, falls, Leave, the jump stone, the Highest Stage board; since that evening the enemies walk out of caves, cleared stages stay clear on a run, falls and the Lobby button lead to the lobby.
- [[onboarding]] — A new player's first minutes: since 2026-12-15 Set Spark with Fireball in hand and no coins, arrows to the endless tower's Stage 1 at once, three slimes, level 2 and a free rune floating in the cleared arena, then the forge; the portal refuses nobody; the tutorial's pointers dim the rest of the screen; the funnel of nine steps; contextual introductions, once each.
- [[item-reveal]] — The item acquisition screen: a bought wand or staff turning over a spinning sunburst with "ACQUIRED" and its name, or a rune or ready spell "LEARNED"; its two sounds, how it ends, and how a mission pickup can use it.
- [[mana-and-cooldowns]] — 100 mana (more with a staff, and since 2026-12-14 with levels and rebirths), 12 per second (more with levels); how cost and cooldown are checked; what the item in hand changes.
- [[status-effects]] — Burn, slow, stun, crack, knockback, soak, poison, daze, drain, root, and pulls; a ready spell's own status; how tough enemies shorten them, which enemies resist them, their known limits.
- [[progression]] — Coins, XP and levels; runes and ready spells bought once, for good, from their level; since 2026-12-14 the multipliers on coins and XP earned in play; what is saved and how, and how old saves are kept.
- [[player-stats]] — Since 2026-12-14: health, mana, regeneration, spell damage, defense, resistance and Power (all of them in one number) from the level, rebirths, the item in hand and the cape; the coins and XP multipliers; the Power badge, the Wizard Stats window, the name plates and the lobby's two leaderboards.
- [[rebirths]] — Since 2026-12-14: back to level 1 from level 25 (+5 per rebirth, ten at most) for permanent damage, coins, XP, health and mana; what is kept; the Rebirth window, its celebration and the Rebirth Altar; the top capes' rebirth requirement.
- [[shop]] — Since 2026-12-14: the Robux Shop's four tabs: five game passes (VIP, 2x Coins, 2x XP, Arcane Holster, Sky Walker), three potions, three bundles and the Coin Shop's packs, as tiles and banners beside one pane with the buy button; the floating displays in the Cape Hall; buying, and the passes and products on Roblox (made 2026-12-14).
- [[daily-rewards]] — Since 2026-12-14: the seven-day login streak, playtime gifts, three daily quests with a bonus, codes, and the bonuses for friends in the server, Premium, the group and invites.
- [[coin-store]] — The Coin Shop: five packs of coins for Robux (1,000 for 49 to 25,600 for 799, a bonus that grows), their cards and art, where the shop opens, how a purchase is paid exactly once (saved before it counts); since 2026-12-14 the Shop's Coins tab.
- [[admin-menu]] — The Admin button and panel: who gets it (`Config.Admins` on live servers, everyone in Studio), picking any player in the server, giving, taking or setting coins and levels, the unlocks, the limits, the server's check and log, and what saves.
- [[combat-and-controls]] — Desktop and mobile controls, aiming, hold-to-cast, swapping the item in hand, the teleport, the shield, levitation (a cape's double jump, since 2026-12-13; Jump again to land), where bolts and beams go (to the target's body, led, a beam swinging after the aim), the casting gestures, the aim circle and crosshair.
- [[enemy-behavior]] — Territory and aggro, provoking, the safe lobby, telegraphed attacks; no respawning.
- [[hud-and-spellbook]] — The HUD (with the goals panel since 2026-12-12: now, next and the long run; since 2026-12-14 a menu of ten round buttons in two rows of five (on phones four in Roblox's top bar and a Menu for all ten), the Power pill in the player panel, potion pills, announcements, name plates and the shared windows with their tabs, tiles and plates), the Spell Forge window (rows of ten runes, the Ready spells row) and the Wands & Staffs shop: layout, scaling, the purse, the hotbar's three or four slots, the Runes popover, toasts, notifications; the mission map (decided, not built).
- [[gui-art]] — The generated GUI images (icons, frames, buttons, 27 spell previews, the coin, the tutorial's arrows, the loading wallpapers, the Shop's pictures and the windows' tabs, tiles and plates), why tiles are never nine-sliced, the mythic spells' pictures cut from shots of the game, `RuneArt`'s fallbacks for runes and spells without art, the fal.ai pipeline in `tools/ui_art/`, and `UIAssets`.
- [[effects-and-audio]] — How visuals mirror the runes, each behavior's and modifier's look, the casting gestures and aim markers in brief, element sounds, the rewards' celebrations (number pops, coins flying to the purse, the level-up burst) and the tutorial's arrows.
- [[audio]] — The fal.ai sound effects and music (model links for next time), the five sound sheets (the fourth: heavier spell sounds, magic mixed with physics, and the tier layers; the fifth: the mythic spells' cues and the stun) and who plays what, the music loops and switch, `tools/audio/`, `AudioAssets`.
- [[level-structure]] — Lobby hub with one portal, straight missions with a boss near the end; separate places and solo runs decided, and the trip built to split.
- [[battle-arena]] — The Battle Arena: players fight each other inside its holographic ring, safe outside it; the trip from Mission Select and back, damage on players (0.75 of a spell's, at most 70% taken off), stuns that hold and the rest of crowd control halved, the 5 s teleport, statuses on players, kills and falls, respawning on spawn pads, the player slots across the top and the kill feed, its night look.
- [[missions]] — A mission as a run (since 2026-12-13 with checkpoints, chasm catch boxes, a reward vault and a puzzle as map features): the trip through the portal, loading screens, the cinematic, enemies that spawn once, the goal, completion and the way back; how the real split is switched on.
- [[art-style]] — The Lantern Court look with a stud texture on every piece, the lobby's glow rule, sizes against the player, the palette, the tile grid, lighting.
- [[asset-kit]] — The Lantern Court library the world is built from, `Kit.build` and `Kit.tree`, the Blender box kit (the mission gate, the lobby pieces and the training ground), and the stud texture. It also covers mesh assets made from images in `assets/models/`.
- [[architecture]] — Modules, server and client roles, remotes, instance streaming (on since 2026-12-12), saving, the checks run in Studio, where code, map and wiki live, getting `src/` into Studio.
- [[open-questions]] — Everything undecided, unverified or known to be limited.

## Entities: things in the game

- [[wizard-staffs]] — Five full-length staffs, their Blender construction, Studio model IDs, materials and diamond motion at Wands & Staffs.

- [[wand-upgrades]] — The first five market wands, their Blender construction, Studio model and texture IDs, idle motion and rebuild steps.

- [[tower-map]] — The endless tower's map (since 2026-12-15, `studio/build_tower.luau`): a funnel from the stream's bank, sixty octagonal arenas (thirty until 2026-12-16) 104 apart joined by necks with gates, a ridge of rock, the forest, mire, grotto, inferno, glacier and crypt looks, the jump stone, the marks the game reads; since that evening brown checked walls under grass, 96 caves (3 boss lairs), stronger gates with posts.
- [[lobby]] — The hub, since 2026-12-15 the owner's drawing: one walled plaza with the spawn in its middle facing the endless tower over the stream, the co-op portal north-west, four training grounds west, both markets north-east, the Cape Hall at the east end, three leaderboards along the south wall, the shop's annex south-east.
- [[lobby-layout-plan]] — The lobby plan from the owner's reference: zones, coordinates, pieces, build order, the owner's calls, and where the build differs. Built 2026-12-07; the place split is still to do.
- [[mission-gate]] — The mission gate from the owner's asset sheet: stone arch, portal, name plate, banners, lanterns, crystals, on a stair platform; its eight pieces and sizes. Stands in the lobby at scale 1.25.
- [[magic-circles]] — The ten magic circles (one per element: solar, frost, storm, terra, gale, tide, grove, dawn, umbra, astral): two counter-turning layers with rising sparkles and runes, any size and colour; the aim circle uses them.
- [[vfx-library]] — The effects of the wands and staffs, the spells and the status effects: the owner's two VFX places, the effects copied from them and kept only in the place (79 by 2026-12-09), `studio/build_vfx.luau` and `ReplicatedStorage.SpellsmithVFX`, the stage format the client plays and `studio/check_vfx.luau` checks, what each item, spell stage and Modifiers set shows.
- [[mythic-effects]] — The ten mythic spells' shows: `Spectacle.luau` and its recipes, the pieces a show is made of (pictures, meshes, beams, hoops), the moments that start them, the images and mesh pieces and how to rebuild them, what was learnt about Beams.
- [[studded-map-pack]] — The owner's bought "1000+ Studded Map Pack" by @EmperorDrJack: licence, the 14 pieces kept only in the place, and how the lobby uses them.
- [[training-ground]] — The fenced training yard from the owner's image: checkered round lawn (and a square one, and the long one of 69 × 45 that the lobby has four of since 2026-12-12), two-rail fence with a gap, wooden dummy with a star; its pieces and sizes.
- [[wizard-capes]] — The twenty wizard capes, tier I (the plain Wanderer's Cloak, free) to XX (the Archmage Regalia, 120,000 coins, level 50, five rebirths): their prices, levels, rebirths, rarities, damage and health, float, speed, cooldown, trails and elemental resistances; their glowing cloth, looks, particles and moving parts; the Cape Hall's stands and the full-screen cape viewer; buying and wearing; the fit to any avatar; the bones; the code-to-game pipeline (`assets/models/capes/`, `studio/build_capes.luau`, `studio/build_cape_fx.luau`).
- [[star-staff]] — The purple and gold staff with a floating star, built from the owner's image with the `blender-image-to-3d` skill: 9 meshes, 6,052 triangles, 1.50 m. It is the first mesh asset and is not in the game.
- [[wands-staffs-market-stall]] — The Wands & Staffs shop building mesh asset built in headless Blender from the owner's three-view turnaround: 11 meshes, 25,332 triangles, 5.04 m (18 studs), 10 packed PBR textures, GLB exported and roundtrip-verified; not yet imported into Studio.
- [[battle-arena-map]] — The Battle Arena's map at x −3000, built by `studio/build_arena.luau`: checkered grass, the square stone tournament stage with four spires, the magical ring wall (rising light, circling runes, sparkles, light pillars), sparse cover, the safe zone's spawn pads, return portal, stands, scoreboard, towers, stalls, trees and cliffs; its textures and minimap.
- [[mission-1-forest-path]] — The first Mission 1 map, deleted 2026-12-11 (history; Mission 1 is now the Studio-made Mission1B): an explorable forest with forking trails, three side pockets, ruins, a gorge, the Guardian whose defeat completes it, and a sealed end wall.
- [[spells-market]] — The shop of runes and ready spells at the Spell Merchant: tabs, rows, the button, prices and levels, the server's rules for buying.
- [[ready-spells]] — The twenty ready spells, the first ten and the ten mythic spells (tier VI): recipes, signature numbers, damage, cost, levels and prices, and how each plays.
- [[elements]] — The ten elements, Fire to Arcane: numbers, statuses, colours, prices and levels.
- [[behaviors]] — The ten behaviors, Projectile to Rain: numbers, shapes, prices and levels; the extra numbers only ready spells set (seeking bolts, a cone, a last blast, a wave that carries).
- [[modifiers]] — The ten modifiers, None to Volatile: numbers, effects, the budget, prices and levels.
- [[green-slime]] — Weakest enemy, first in Mission 1.
- [[frost-slime]] — Resists Frost, slows nearby players.
- [[armored-golem]] — Slow, one heavy telegraphed slam.
- [[crystal-guardian]] — Mini boss with a three-step cycle, guarding the end gate.
- [[mission-2-enemies]] — Mission 2's four enemies from the owner's Tripo models: the Blender pipeline (weld, decimate, glow mask, armature, weights), the uploads, the rigs kept in the place, the client bending their bones.
- [[venom-spitter]] — A ranged toad: Venom Glob with a lingering puddle, Toxic Spray, retreating hops; resists Water.
- [[spore-shaman]] — A mushroom mage: Spore Burst, Fungal Bloom, Mend for allies, Blink away; resists Arcane.
- [[mire-brute]] — A mossy stone giant: Ground Slam, Mire Charge, Boulder Toss; resists Earth.
- [[mycelium-overlord]] — Mission 2's boss: Claw Sweep, Spore Rain, Root Eruption, Summon; a roar at half health, then Mycelium Nova; the boss reveal.
- [[mission-2-map]] — The Whispering Mire, generated by `build_mission2.luau` since 2026-12-13 in Mission 3's clean stud-tile style: meadow, stream, mushroom hub, three key wings, the sanctum; stairs, walls, water, sunset look, particles, the 20 markers.
- [[mission-3-map]] — The Crystal Spore Grotto, built by `studio/build_mission3.luau` after the owner's layout: stud tiles and rock columns, the outpost, marsh, quarry, courtyard, caverns, arena and vault; the 25 enemies and the boss by zone; the Prism Seal puzzle, the checkpoint, the chasm's catch boxes, the Reward Vault and exit portal; its look.
- [[mission-4-map]] — The Frostfire Necropolis, built by `studio/build_mission4.luau` after Layout B: a citadel hub with the glacier and the Titan's throne west, the caldera and the Djinn's forge east, the necropolis and its Lava Sluices south-east, the Lich's sanctum and the vault north; crags with terraces filling every gap; the 30 enemies and three bosses; the night look with its green aurora
- [[mission-3-enemies]] — Mission 3's four enemies from the owner's Tripo models, through Mission 2's pipeline: the rigs, glow masks, lights, particles and ids.
- [[crystal-crawler]] — An armoured crystal tortoise: Crystal Charge, Shard Volley, Crushing Bite and a Crystal Guard that ends in a burst of spines; resists Earth.
- [[spore-stalker]] — A fungal treant: Spore Spit and Toxic Exhale (clouds that hurt and slow), Root Claw, Root Snare; resists Nature.
- [[crystal-wing-bat]] — A crystal-winged flyer circling the player: Sonic Screech, Dive Bomb, Spore Pods; resists Wind.
- [[tower-enemies]] — The endless tower's enemies of stages 31 to 60 (since 2026-12-16) from the owner's five Tripo models, through Mission 2's pipeline with materials read from their colours (matte lava rock, glossy ice, bone, iron, cloth), baked normal maps, the bosses' enlarged staffs on a motor that follows the hand, and two minions from scaled copies; rigs, ids, rebuild.
- [[cinder-scamp]] — The Inferno's imp: Firebolt with a burning patch, Ember Claws; and the Cinder Brute (the Scamp grown 1.65 times): Lava Lob with a lava pool, Magma Slam; resist Fire.
- [[frost-shardling]] — The Glacier's ice troll: Ice Shard and Frost Claws, both slowing; resists Frost.
- [[pyroclastic-djinn]] — Stage 40's boss, holding the Jeweled Crescent enlarged: Fireball Volley, Meteor Rain, Flame Wave, Lava Slam, Summon; a roar at half health, then Inferno Nova.
- [[glacial-titan]] — Stage 50's boss, holding the Silver Horns enlarged: Ice Spears, Hail, Frost Lances, Glacial Stomp (all slowing but the lances), Summon; then Blizzard Nova.
- [[soulreaver-lich]] — Stage 60's boss, the last: it floats; Soulfire Orb (the huge green fireballs), Grasping Graves, Soul Beam, Reaper's Sweep, Raise, Blink; then Requiem; and the Crypt Wraith, the Lich at a third, with Soul Bolt and Grave Slash.
- [[crystalline-spore-behemoth]] — Mission 3's boss: asleep until the gate seals, its awakening cinematic; Crystal Slam, Crystal Rain, Shard Lances, Spore Clouds, Summon; below half health a roar, Shatter Nova and Prism Beam.
- [[training-dummy]] — Immortal target with damage statistics, in the lobby's training ground.
- [[arena-map]] — The POC arena, retired 2026-12-07 (history).

## Sources

- [[feedback-2026-12-16-gear-and-enchanting]] — The owner's go-ahead for Project 2, the gear screen and enchanting, with their two pictures (a Rune Forge and a Character Equipment window) and the padlock on the slots that open later; Claude's calls on everything else; what was built and checked that day.
- [[feedback-2026-12-16-gear-window-and-casting]] — The owner's evening points on the gear window (its wizard should stand as in the lobby; Equip into an empty slot did nothing), both fixed that day, and their request to cast on a key press, built the same day as quick cast after Claude's suggestion.
- [[feedback-2026-12-16-tower-to-sixty]] — The owner's five Tripo models and three concept sheets: three bosses and two minions for the endless tower, sixty stages and a boss every ten, materials "not just shiny", flame and frost effects, careful rigs, ranged boss attacks; the Djinn and the Titan holding the game's staffs, the Lich's huge green fireballs; what was built.
- [[feedback-2026-12-17-mission-4]] — The owner's request for Mission 4 (a theme and two layouts, the new bosses in it) and their choice of Layout B, with essence from every mission, Missions 1 to 3 included
- [[feedback-2026-12-16-enchant-auras]] — The owner's night request, with four reference pictures: an aura that grows at every enchant level, one design in each item's own colour, fitted to the whole item, smooth and premium; and the "!" on the Enchant button's dot. Both built that night.

- [[feedback-2026-12-15-endless-tower-coop-gear]] — The owner's redesign of 2026-12-15 and everything agreed in it: an endless single-player tower in front of the spawn with private enemies, a new first minute, the lobby rearranged (design approved, built the same day); a gear screen with enchanting and co-op maps in three difficulties (outlines); the order, and where the plans are.
- [[feedback-2026-12-15-continue-and-plates]] — The owner's notes late on 2026-12-15: each band of stages its own walls and grounds, Continue to the furthest open stage (a hologram past the bridge, a button after a fall, the stone's every fifth stage), compact enemy plates green-orange-red, the gate's break 2 s after the clear, green gates more see-through; all built that night.
- [[feedback-2026-12-15-tower-polish]] — The owner's second notes on the tower (night of 2026-12-15): open gates fading as the camera nears, the camera kept out of the caves, the grass's uneven edge, the training lawn's grid with Universal studs on the stage ground, a red gate breaking into falling squares on a stage's unlock; all built that night.
- [[feedback-2026-12-15-tower-changes]] — The owner's changes after playing the endless tower (evening of 2026-12-15): walls of brown blocks under grass like their reference, caves the enemies walk out of, cleared stages staying clear on a run, a fall and a Lobby button back to the lobby, showers of coins with new sounds, strong gates with sounds; all built that evening.
- [[feedback-2026-12-15-new-lobby-layout]] — The owner's drawing of the new lobby (plaza, tower north, portal north-west, training west, markets north-east, capes east, boards south, shop annex south-east), the go-ahead to build the tower in phases with playtests and screenshots, and a dark overlay for the tutorial's pointers.
- [[review-2026-12-15-first-minutes-and-market]] — Claude's review of 2026-12-15: 2026's most played Roblox games and why, a video's six moments where players leave in the first three minutes, Spellsmith judged against both, what it lacks in order, and five ideas for new games that were set aside.
- [[feedback-2026-12-14-arena-combat-and-mythic-spells]] — The owner's request, the night of 2026-12-14, for a review of the fights in the Battle Arena (they "feels too slow"), a float that can be ended, a teleport that cannot be chained, bolts that go to the body, ten more spells that are the most powerful and the most epic with four reference videos, and a stun; why fights felt slow, and what was built.
- [[feedback-2026-12-14-ui-consistency]] — The owner's request, the evening of 2026-12-14, for a Shop, Daily Rewards and Rebirth that match the game's look without the tall cards' empty space, the altar's emblem on its podium spinning like a coin, all the menu's buttons in one style and off the movement controls on phones, and Power in place of the name plaque; the research on phone HUDs; what was built and checked.
- [[feedback-2026-12-14-compact-hud-and-run-speed]] — The owner's request, late on 2026-12-14, for quest counts clear of the CLAIM buttons, a level-up toast and goals panel about half the size on a computer, only the name and Leave on a run and in the Battle Arena, and players running 50% faster; what was built and checked.
- [[feedback-2026-12-14-capes-progression-monetization]] — The owner's request for ten more capes (twenty, damage rising to the last, glowing cloth, not neon stripes), a fancy two-row hall where capes levitate and open full screen, player stats and Power, rebirths, reasons to come back and invite friends, and strong monetization (passes, bundles and more, shown in the lobby); what was built and checked.
- [[feedback-2026-12-13-mission-3-crystal-spore-grotto]] — The owner's request for Mission 3 from a layout image, an enemy lineup and four models: a stud-style map close to the reference, enemies that move and glow with two or more attacks, a boss that shows off in its cinematic, keys and an easy logical puzzle; what was built and checked.
- [[feedback-2026-12-13-mission-2-map-rebuild]] — The owner's request to fix Mission 2: stairs, walls, a small reticle, a clean look with sky and particles, enemies that fight together; what was done.
- [[feedback-2026-12-13-arena-trail-select-music]] — The owner's next round: leaping frogs, no flicker, a layered cape trail, a scrolling Mission Select, the arena's healing pads and cover, music for each mission.
- [[feedback-2026-12-13-cape-looks]] — The owner's report of the Chrono Mantle's missing moving parts and its halo through their hat, and their request for fancier materials generated with Nano Banana 3; the cause and what was built.
- [[feedback-2026-12-13-ten-capes]] — The owner's request for ten capes as upgrades, simplest to most amazing, with moving parts and particles from the fifth, faster or longer floating, trails and elemental resistances; their answers (ten in all, bought with coins); what was built.
- [[feedback-2026-12-13-wizard-capes-and-levitation]] — The owner's request for three wizard capes on a podium near the spawn, put on with E for free, that let the wearer levitate for 5 s with a double press of Jump; what was built for each.
- [[feedback-2026-12-13-mission-2-enemies-and-map]] — The owner's request for Mission 2's enemies from their models (rigged, glowing, two or more attacks each), a reviewed and fixed map, and a boss cinematic; what was built and checked.
- [[feedback-2026-12-13-target-lock-first-shot]] — The owner's follow-up on the target lock: fire the first spell when a target is picked, and fix the reticle that blew up round a far Frost Slime; what was built.
- [[feedback-2026-12-12-target-lock]] — The owner's second round on phones: a slim shield bar, the books' titles on their side, and a target lock for touch and desktop with F to cast at the target and G for the shield; what was built for each.
- [[feedback-2026-12-12-mobile-hud]] — The owner's four fixes for the HUD on a phone: the minimap level with Roblox's buttons, the menu buttons in a row, a compact goals panel clear of the ability buttons, and the guide arrow never over the player; what was built for each.
- [[feedback-2026-12-12-coin-shop-and-sounds]] — The owner's request for a click on every button, a louder wand-to-staff swap, and a coin shop of at least four Robux packs with generated art and tempting prices; what was built for each.
- [[feedback-2026-12-12-onboarding-and-goals]] — The owner's request for new loading wallpapers with Nano Banana 3, and a checklist: loading screens of 5 s with instance streaming on, a tutorial of timed pointers instead of text, celebrated rewards, and goals always in sight; what was built for each.
- [[feedback-2026-12-12-training-wing]] — The owner's request for a larger training side with four training grounds, each longer on its entrance side, so more players can train at once, and the layout they chose (two rows of two in a wing grown south-west).
- [[feedback-2026-12-12-wand-staff-colours]] — The owner's request for the wands' and staffs' ornaments on both sides, a colour per tier instead of purple everywhere (named for each wand; the staffs after a sheet of five themed staffs), and the items' particle effects in the shop.
- [[feedback-2026-12-12-battle-arena]] — The owner's request for a PvP battle arena after a concept image (a safe zone round a holographic wall, a tournament stage, player slots with kills at the top, a choice at the portal, a wallpaper), and their follow-up: fewer objects, a more magical wall, checkered grass.
- [[feedback-2026-12-12-multiplayer-fixes]] — The owner's first live game with a friend: others' spells shaking the camera, a shared Mission 1 run, a friend's damage numbers over the lobby wall; all three fixed.
- [[feedback-2026-12-12-live-admin-menu]] — The owner's request for the admin menu in the real game, for their own account, and for giving coins and levels to the players in the server.
- [[feedback-2026-12-12-spell-impact-and-tiers]] — The owner's request for heavier spells: deeper sounds mixed with physics, broken ground, camera impact effects and five spell tiers with a cutscene at tier 5; and the research behind what was built.
- [[feedback-2026-12-11-mission-1-guide]] — The owner's request to save, delete the old Mission 1, and guide a new player through their first Mission 1; with the follow-up for straight arrows and top cards.
- [[feedback-2026-12-11-notifications-gate-forge-guide]] — The owner's requests for a compact notification, a clean Mission 1 path and Boss Gate, a first-forge walkthrough, and generated guide-card and ability-button art.
- [[feedback-2026-12-11-book-tabs-wands-shop]] — The owner's request to fix the book shops' tabs, give the Spellbook the Spells Market's look and size, and move Wands & Staffs to the book style after a mock-up.
- [[feedback-2026-12-11-shield-ability]] — The owner's request for a shield beside the teleport (half damage for 5 s, 10 s cooldown) with a reference image of a hexagon bubble.
- [[feedback-2026-12-11-magic-circles-and-portal]] — The owner's request for ten detailed magic circles with particles, after a reference sheet, and a black-hole or galaxy portal.
- [[feedback-2026-12-08-spells-market]] — The owner's request to make the Spells Market a shop of runes and ready spells, with seven new elements, behaviors and modifiers and ten ready spells, and their answers to Claude's questions.
- [[feedback-2026-12-08-vfx-for-items-and-spells]] — The owner's request to choose effects from their two VFX places for wands II to V, all five staffs (the first very small) and every spell.
- [[feedback-2026-12-08-enemy-health-and-resistances]] — The owner's request to check the enemies' health for a first mission and to give every enemy a partial immunity that fits what it is.
- [[feedback-2026-12-08-item-acquisition-animation]] — The owner's request for an item acquisition animation like a linked article's, with a title and two sounds.
- [[feedback-2026-12-08-training-step-and-cast]] — The owner's request for a training step after the first wand, a one-handed Fireball cast, and the ball leaving the wand's tip.

- [[feedback-2026-12-08-slime-and-crab-models]] — The owner’s model review and the revised jelly, fern, ice crest, crab spines and eyes.
- [[animated-forest-path-enemies-2026-12-08]] — Roblox model IDs, rig counts, attack poses and the Forest Path Studio playtest.
- [[forest-path-enemy-models-2026-12-08]] — The four editable Forest Path enemy models, the crab Guardian selection, rebuild command and Blender verification.

- [[feedback-2026-12-08-forest-enemy-silhouettes]] — Feedback on the first enemy sheet and revised Blender concepts for the golem and Guardian.

- [[feedback-2026-12-08-guide-arrows-from-player]] — The owner's correction that the tutorial's arrows should run from the player, with the guidance-beam article they pointed to.

- [[feedback-2026-12-08-mission-run-loading-cutscene]] — The owner's request to separate Mission 1 from the lobby, with loading screens, a cinematic, a goal and a completion view, and their two choices.

- [[feedback-2026-12-08-equipment-economy-tutorial]] — The owner's request to connect wands and staffs to the game: the rename to Wands & Staffs, coins, the first-wand tutorial, spells stored in the item, carrying more with level.

- [[feedback-2026-12-08-wands-market-awning]] — The taller Wands Market awning, matching striped wall and raised staff display.

- [[feedback-2026-12-08-staff-wall-display]] — Staffs replace the shelves behind the seller, with only the moon-arc diamond turning on IV.

- [[feedback-2026-12-08-staff-market]] — The first Studio installation of the five full-length staffs and their rotating shop previews.

- [[feedback-2026-12-08-staff-pommels-and-crown]] — The owner’s close-ups of the bottom diamonds on staffs II and IV and the lower compass crown on V.

- [[art-reference-wizard-staffs-2026-12-08]] — The owner’s five-staff lineup and directions for wood, leather, gold and suspended violet diamonds.

- [[feedback-2026-12-08-wand-merchant-ui]] — Playable full-screen wand shop, rotating inspector, preview purchases and equipment comparison.
- [[feedback-2026-12-08-market-equipment]] — Chosen celestial shop with a named inventory and an equipped-versus-selected stat comparison.
- [[feedback-2026-12-08-market-view]] — Three shopping views for the Wands Market, covering both wands and staffs.
- [[feedback-2026-12-08-wand-studio-import]] — The owner’s request to bring the five wands into Studio with their idle motion and particles on IV and V.

- [[feedback-2026-12-08-wand-mounts]] — The owner’s close-ups of the gold shaft mounts and direction to leave the surrounding trails for Studio particles.
- [[art-reference-wand-upgrades-2026-12-08]] — The owner’s five-wand reference sheet and directions for the diamonds and floating star.

- [[poc-brief]] — The owner's original brief, 2026-12-07.
- [[poc-build-session-2026-12-07]] — What the first build verified, changed and left open.
- [[build-session-2026-12-09-spells-market-effects]] — Checkpoint 2 of the Spells Market: what was built and verified, what waits on the owner, the rulings, and what to do before continuing on another PC.
- [[art-references-2026-12-07]] — The four art reference images and the first-map request.
- [[feedback-2026-12-07-deep-forest]] — Owner feedback: walk in a deep forest, sensible sizes.
- [[feedback-2026-12-07-explorable-forest]] — Owner feedback: layout B, a forest to wander in, built from the new assets, no neon.
- [[art-reference-lobby-2026-12-07]] — The owner's lobby image: spawn pad, portal on a stair dais, Spells and Wands Markets.
- [[art-reference-mission-gate-2026-12-07]] — The owner's "Mission 45" gate asset sheet: hero, front, side and top views and the modular pieces.
- [[art-reference-training-ground-2026-12-07]] — The owner's training ground image: a checkered lawn in a round wooden fence with a training dummy.
- [[art-reference-star-staff-2026-12-08]] — The owner's star staff image: a gold and violet staff with a floating eight-point star, crescent horns and two glowing rings.
- [[gui-concepts-2026-12-07]] — The owner's two GUI concepts: the gameplay HUD and the Spell Forge window.
- [[feedback-2026-12-07-lobby-decisions]] — The owner's calls: solo runs, the spiral mission map, wands and spell charges, glow only in the pink crystals; build the lobby with a stud texture.
- [[feedback-2026-12-07-casting-and-audio]] — The owner's request for casting gestures, ground circles and a crosshair, and fal.ai sound effects and music (with the model links).
- [[feedback-2026-12-07-classic-studs]] — The owner's request for small, real-looking studs with the Resurface plugin instead of the round stud texture.
- [[feedback-2026-12-07-lobby-wall-and-casting]] — The owner's requests to tidy the markets and face them to the path, wall the lobby, allow casting there only on the training ground, and double the map pack's trees.
- [[feedback-2026-12-08-training-ground-portal-wall]] — The owner's requests to follow the training ground they scaled up, make the portal glow and animate, and wall off the view behind the gate.
- [[feedback-2026-12-08-clean-gate-wall-crystals]] — The owner's requests to clean up the wall round the gate, make the crystals read as crystals, and put the top two on the bannered piers.
- [[feedback-2026-12-08-smooth-plates-markets-salesmen]] — The owner's requests to take the studs off the gate plate and the banners, fix the market signs and counter fronts, and add a salesman to each market, keeping their hand edits.
- [[feedback-2026-12-07-map-pack-lobby]] — The owner's request to use the bought map pack in the lobby: a path, a water corner, a bridge over the water, nicer stairs for the portal.
- [[feedback-2026-12-07-lobby-spawn-area]] — The owner's feedback on the lobby's spawn area: no random borders, a larger dirt circle instead of paving, the training ground beside it.

- [[gameplay-hud-reference-2026-12-09]] — The owner's gameplay HUD layout, equipment trays and compass artwork.

- [[feedback-2026-12-10-staff-holding-poses]] — The owner’s relaxed and combat-ready staff poses.
- [[art-reference-wands-staffs-market-stall-2026-12-10]] — The owner's three-view orthographic turnaround for the Wands & Staffs market stall shop building.

## History

- [[log]] — Every change to the game and this wiki, oldest first.
