---
type: concept
tags: [open-question]
aliases: [Open questions, Undecided, Not verified, Known limitations]
updated: 2026-12-08
reviewed: true
---
# Open questions

Everything raised but not decided, and everything built but not verified. When one is settled, move the outcome to the relevant page's Decisions section and delete it here.

## Current design

**Undecided design**

| Question | Raised | Notes |
|---|---|---|
| What else should levels do? | 2026-12-07 | Level 8 lets a player carry two wands or staffs, and every level shows a notification with a sound ([[progression]], [[equipment]]). The other levels grant nothing. Proposed, not decided: a small spell-damage bonus per level, a third carry place |
| What else does defeating the boss give? | 2026-12-07 | It completes the mission, with a bonus of 150 coins the first time and 50 after, besides its 100 coins and 200 XP ([[missions]], [[crystal-guardian]]). Proposed, not decided: something to show for it, such as a title or wand glow |
| What follows the 15th defeat? | 2026-12-07 | All runes are unlocked and no goal remains. Proposed, not decided: a fourth, sealed rune in each spellbook row to show the system goes deeper |
| How is enemy difficulty signposted? | 2026-12-07 | Nothing tells a player the golems or boss are a step up before they walk in |
| Final balance | 2026-12-07 | Every number is a first guess, including the enemies' health and resistances (set on 2026-12-08 from computed times to kill, not from play: [[enemy-behavior]]), the ten items' prices and bonuses, the coins enemies pay and the completion bonus ([[equipment]], [[progression]]). A run of Mission 1 pays 350 coins the first time and 250 after: all five wands take about 11 runs, and the staffs (2,000 to 9,000) are meant for later missions that pay more |
| Should Fireball balance exactly? | 2026-12-07 | Held down, it drains about 0.3 mana per second, so after about 5½ minutes "Not enough mana" shows about once a second while it keeps casting ([[mana-and-cooldowns]]). Possible fixes, none decided: regeneration 12.5, or a 0.67 s cooldown |
| Checkpoints | 2026-12-07 | A player who dies on a run comes back at the mission's start with their progress kept, about 400 studs from the boss; the owner chose that over checkpoints on 2026-12-08 ([[missions]]). Revisit if the walk back proves too long |
| A place per mission, or per group of missions? | 2026-12-07 | Missions that share a look (a forest world, an ice world) could share one place and differ in enemies and route ([[level-structure]]) |
| What does the Spells Market sell? | 2026-12-07 | The owner is unsure and asked for an opinion. Proposed, not decided: it sells spell charges, mission progress widens what it stocks, coins pay, and the forge at its counter writes a spell into a wand slot for one charge ([[progression]]). Coins exist since 2026-12-08; charges were left out of that build on purpose. Then also open: prices, starting charges, and whether the tutorial gets a stop at the forge ([[onboarding]]) |
| Charges: the details | 2026-12-07 | Decided and not built: forging uses one charge ([[spell-system]]). Open: whether a charge belongs to an element rune (suggested) or to one exact combination; whether Test Spell stays free ([[hud-and-spellbook]]). The wand questions are settled on [[equipment]] |
| Mission map details | 2026-12-07 | Decided: a spiral web round the lobby, square pictures, numbers above, locked ones dark with a lock ([[hud-and-spellbook]]). Open: whether a locked picture shows under the overlay, how far ahead the spiral reaches, the phone layout, and the mission pictures, to be generated later |
| Lobby: the remaining calls | 2026-12-07 | Walks are studded loam, which reads close to the reference's brick; brick tiles are still possible. The first-kill clock starts on arriving in Mission 1, about 27 studs from the nearest slime ([[lobby-layout-plan]]) |
| The owner's hand edits in the lobby | 2026-12-08 | The owner moved and removed a few lobby pieces by hand in Studio. They are in the place. Two are now in `studio/build_map.luau` (the stair-foot lanterns at x ±17.5, the small crystals removed); the rest are not, so the next rebuild would undo them. Read which pieces changed from the place and write them into the script ([[lobby]]) |
| What do the salesmen do? | 2026-12-08 | The Wand Merchant opens the Wands & Staffs shop ([[equipment]]). Open for either merchant: greetings or turning towards a nearby player. The Spell Merchant still idles beside the forge ([[lobby]]). |
| Camera zoom over the high wall? | 2026-12-08 | The high wall behind the gate hides Mission 1 from a player on the gate's landing, but the camera can zoom out to 128 studs and look over it. Limit the zoom in the lobby, or leave it ([[lobby]])? |
| Test Spell outside the training ground? | 2026-12-07 | Casting in the lobby works only on the training ground's lawn, but Test Spell from the Spell Forge still works at the Spells Market, about 64 studs away, since it is not a cast. Should it need the player on the lawn too ([[lobby]], [[hud-and-spellbook]])? |
| Our own classic stud images? | 2026-12-07 | The studs use the Resurface plugin's classic Studs maps, images that belong to the plugin's author. Redrawing them in the same style with `assets/kit/stud_texture.py` and uploading them to the owner's account would end that dependence ([[art-style]]) |
| Does Mission 1 keep the stud texture? | 2026-12-07 | The owner asked for studs in the lobby; the shared `Kit` module put them on Mission 1 as well ([[art-style]], [[mission-1-forest-path]]) |
| Water in Mission 1? | 2026-12-07 | The scene reference has waterfalls. The lobby's stream, pond, waterfall and bridge are map pack pieces ([[studded-map-pack]]); Mission 1 has no water, and the box kit and Lantern Court have no water pieces ([[asset-kit]]) |
| Should the map pack's lamps glow? | 2026-12-07 | The bridge's four globes and the two pillar lamps by the crossroads are matt cream by the lobby's glow rule, which allows only the pink crystals to glow ([[lobby]]). The owner may want an exception for them |
| Snow and ice ground | 2026-12-07 | Lantern Court has no snow tiles, and tinted meadow tiles looked like rugs, so the frost glade has meadow underfoot and only its spruces are frosted ([[mission-1-forest-path]]). Needs snow and snow-transition tiles in the library |
| What is Quests? | 2026-12-07 | The HUD has a Quests button from the owner's GUI concept, but it only says "Quests are coming soon" ([[hud-and-spellbook]]) |
| Level-locked slots and enemy levels? | 2026-12-07 | The GUI concept locks slots 2 and 3 until levels 3 and 5 and shows "Lv. 1" on enemies. Neither is built: the slots are those of the wand or staff in hand ([[equipment]]), and enemies have no levels ([[gui-concepts-2026-12-07]]) |
| Infernal Storm's mana cost | 2026-12-07 | The GUI concept shows 47; the code gives 56 from the rune multipliers ([[spell-system]]). The game shows 56. Change the numbers only if 47 was meant |
| Which music takes? | 2026-12-07 | fal.ai made two takes of each track; take 2 of both is in the game, chosen because take 1 of the lobby track drops to near silence for a few seconds. Both takes of both tracks are in `assets/audio/music/` on the Windows PC for the owner to compare by ear ([[audio]]) |
| Music and sound settings | 2026-12-07 | There is no volume slider or mute for music or effects |
| Repair Lantern Court's assembled trees? | 2026-12-07 | The eight assembled trees and `lc_path_and_plaza` are broken in the place (every piece at the origin). `Kit.tree` replaces the trees, so they could also be deleted ([[asset-kit]]) |

| Should the Guardian's summoned slimes pay? | 2026-12-08 | They pay 4 coins and 10 XP like any slime, so a long boss fight pays more than a short one ([[progression]]) |
| A lock on saves | 2026-12-08 | Saves have no session lock. Safe with one place; needed once a teleport to a mission place can start a new server before the old one has saved ([[progression]], [[level-structure]]) |
| Should enemies also be weak to an element? | 2026-12-08 | Every enemy resists one element ([[enemy-behavior]]). A weakness (extra damage, for example fire on the Frost Slime) would reward the right spell as well as punish the wrong one. Not asked for and not built |
| What else uses the item reveal? | 2026-12-08 | It shows for a bought wand or staff ([[item-reveal]]). Open: things collected in a mission (none exist yet; in a fight the reveal would hold the player's casts while enemies keep attacking, so it needs a smaller version or a pause), and whether a level, a discovered rune or a completion reward should use it |
| Should a carried item show on the character? | 2026-12-08 | Only the item in hand is seen. The other could hang on the back ([[equipment]]) |
| Where do the two VFX packs come from? | 2026-12-08 | The effects of the items, spells and status effects are copies from the owner's places "VFX Effects 1" and "VFX Effects 2". Their origin, licence and any credit owed are not recorded; until they are, the copies stay out of the repo like the bought map pack ([[vfx-library]]) |

| The mission's own place | 2026-12-08 | The trip is built to teleport to a place per mission, and waits for the owner to add one: publish a copy of the place as a new place of the experience, put its id in `Config.Missions[1].place`, publish both, and try it in the Roblox client ([[missions]]). Until then the trip moves the player inside the one place, and players of one server share a run |
| A pier in the mouth of the Guardian's court | 2026-12-08 | A tall pier stands at (0, −419), beside the trail where it enters the court ([[mission-1-forest-path]]). Meant, or a leftover? |
| The trail head is close to the lobby's wall | 2026-12-08 | A player who arrives in Mission 1 stands 7 studs in front of the lobby's back wall, so the camera sits close behind them until they walk on ([[missions]]) |

**Not verified**

| Item | Status as of 2026-12-07 |
|---|---|
| Multiplayer | Only one client was ever run. Shared enemies and per-player kill credit are untested with two players |
| Audio | The generated effects and music load and play in a Studio playtest, each effect from its own region of the sheet, and the music switches at the portal. Nobody has listened to them: the volumes, how each effect fits its moment, and the music's loop points are untested by ear ([[audio]]) |
| Casting gestures, aim circle, crosshair | Seen in a Studio playtest on desktop: all three gestures and the three off hands frozen mid-pose and looked at from the side, front and behind; the Frost Nova circle on the ground; the crosshair turning red over the training dummy; real casts with the mouse. Not seen: the crosshair on a phone (it sits at the aim assist's point), another player's gestures (needs two clients), an R6 avatar ([[combat-and-controls]]) |
| Real touch device | Tested only in Studio's iPhone emulation, and there only the cast button was pressed. Dash, slot taps and spellbook taps on a phone are untested |
| Fire and Lightning vortex visuals | All three storms were looked at in a Studio playtest on 2026-12-08, drawn with the [[vfx-library]]; the fire storm's burning floor reads as a flat orange disc from above |
| Pacing | "First kill within 10 seconds" and "all runes in 3–5 minutes" were not timed with a human player |
| Rojo sync and rebuild on a new machine | `rojo build` passes; live sync and a fresh rebuild were not tried. The repo-to-Studio import (`studio/import_scripts.luau`) was used successfully |
| Mission gate in Roblox | Placed in the lobby and playtested on desktop in Studio: walking into the portal moves the player to Mission 1. Not seen on a phone or with a second player ([[mission-gate]]) |
| Training ground in Roblox | Placed in the lobby; its dummy was hit by Test Spell from the forge counter (across the stream since 2026-12-07) and from beside the spawn circle, and by a Fireball through the fence. Not tried: walking into the fence and through the gap ([[training-ground]]) |
| Rebuilt lobby | Playtested on desktop in Studio on 2026-12-07: spawn, the forge prompt at the Spells Market, Test Spell at the dummy, the portal; again after the map pack: the walk over the bridge and up the Grass Stairs into the portal, Test Spell across the stream. Not tried: stepping into the stream and climbing out, phones, a second player, the lobby full of 20 players ([[lobby]]) |
| Teleports between places | The code for them is written and has never run: the trip moves players within the place until a mission has a place of its own. Teleports do not run in Studio playtests, so every change to them needs a test in the published experience ([[missions]], [[architecture]]) |
| Moving the place to another PC | The place has been published to Roblox: the Windows PC opened it from the cloud. Studio-made assets such as Lantern Court travel only with the place, so changes made in Studio must be saved to Roblox before work moves. The world itself can always be regenerated with `studio/build_map.luau` in a place that has the Lantern Court library |
| New GUI on phones and in multiplayer | Playtested on desktop in Studio: HUD, forge, rune selection, Create & Equip, Test Spell, toasts, a cast with its cooldown, enemy plates. Not seen: the rune notification and the boss bar in the new style, the touch layout (the forge scales to about 0.52 on a phone), and a second player |
| Performance of the world | 12,343 parts as of 2026-12-08 (forest 4,081, ground 2,671, lobby 5,392 with the bigger training ground and the high wall), 8,779 of them with the stud texture, 188 Neon, and no lights in the map; each client adds the portal's light and 19 emitters near it; before the Lantern Court rebuild it was about 16,300 parts and 17 lights. Frame rate could not be measured: Studio throttles an unfocused playtest window to about 15 fps. Untested on phones. Trees outside the walls are the first lever |
| The portal effect at real speed, on phones, for a second player | Looked at in Studio from the stairs and the side, with the flash slowed down; not seen at real speed by eye, on a phone or low graphics quality, or by a second player, who should hear the portal sound at the portal ([[mission-gate]]) |

| Equipment, coins and the tutorial | Playtested in Studio on desktop with one player on 2026-12-08: the shop, both kinds of item in the hand, the bonuses in numbers, swapping, the fourth slot, coins from defeats, saving across rejoins, the trail, the portal and the forge refusing a player without a wand ([[equipment]], [[progression]], [[onboarding]]). Not seen or heard: the hovering arrow as players see it, the coin popup and the level notification (Studio's screen capture leaves out overlays that show through everything, and the last two were not captured), the four new sounds, phones, a second player, a staff while walking, wands II to V and staffs II to V in the hand |

| Mission runs, loading screens, the cinematic | Playtested in Studio on desktop with one player on 2026-12-08, with the Guardian's health lowered for the test: the whole trip there and back, dying, completing twice, leaving early ([[missions]]). Not seen: the cinematic at full length, a full fight with the real Guardian, phones, two players sharing a run, any real teleport |

| Item reveal | Looked at frame by frame in a Studio playtest on desktop on 2026-12-08, for a wand and for a staff over the open shop, started by the server's `bought` event without a purchase. Not verified: its two sounds by ear, a purchase from the Buy button after the change, two reveals in a row, phones ([[item-reveal]]) |

| Enemy resistances and the new health | Checked in a Studio playtest on desktop on 2026-12-08 with real casts: each enemy's resisted hit (15, 5, 11, 10), full damage from the other elements, no status from the resisted one, the plate's line and the boss bar's. Not verified: how long the fights take a human player, whether the plate's line reads on a phone ([[enemy-behavior]]) |

| The VFX library's effects | Looked at in a Studio playtest on desktop on 2026-12-08, in the lobby by day: all ten items on the shop's rack and wall, Staff V in the hand, the three elements' bolts, impacts, bursts and storms, an Echo, a Lightning chain, the three status effects on stand-ins; bursts recorded at real speed. The spells were played from the server's `Fx` events, not real casts, so the save was untouched. Not verified: real casts of each spell, enemies really burning, chilled or stunned, Mission 1's lighting, phones and low graphics quality, a second player, the owner's own look ([[vfx-library]]) |

**Known limitations**

- The four Forest Path enemy rigs have been playtested with one desktop client. Phone performance and two players observing the same attack are still untested. See [[animated-forest-path-enemies-2026-12-08]].
- The projectile appears on server confirmation; only the cast flash and sound are instant.
- Hit detection is 2D and assumes a flat map ([[mission-1-forest-path]]).
- A boss warning disc stays visible if the boss dies mid-windup (it deals no damage).
- On a phone the Spell Forge window scales to about 0.52, so its rune buttons are small.
- Every new rune needs preview pictures for its combinations, generated with the GUI art pipeline ([[gui-art]]).
- The tutorial's arrows follow a route of fixed coordinates: if the lobby's paths move, `GuideArrows.luau` must follow ([[onboarding]]).
- A Studio playtest uses the live saves ([[architecture]]).

## Decisions

- **2026-12-07 — Open items are tracked on this one page.** *Why:* so nothing raised in a session is lost, and the owner has one place to see what is still undecided.

## Related

[[progression]] · [[architecture]] · [[poc-build-session-2026-12-07]]
