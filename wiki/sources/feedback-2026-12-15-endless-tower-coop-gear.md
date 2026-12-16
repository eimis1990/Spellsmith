---
type: source
tags: [map, progression, enemies, ui, workflow]
aliases: [Endless tower request, Private enemies, Tag and hide, Co-op maps in three difficulties, Gear screen request, Enchanting, The redesign of 2026-12-15, Redesign roadmap]
updated: 2026-12-15
reviewed: true
---
# Feedback 2026-12-15: an endless single-player tower, co-op maps in three difficulties, a gear screen

On 2026-12-15, after Claude's review of the game ([[review-2026-12-15-first-minutes-and-market]]), the owner chose to rework Spellsmith instead of starting a new game. Over one conversation they asked for an endless single-player map that starts in front of the spawn, co-op maps in three difficulties in place of many hand-built solo missions, and a gear screen where equipment is upgraded. Saved unchanged in `raw/2026-12-15-feedback-endless-tower-coop-gear.md`; the pictures sent with it are not kept (other games' screenshots, generated concepts, and a lobby view that shows the licensed map pack: [[studded-map-pack]]). Nothing was built on the Mac. **The first project was built the same day on the Windows PC** ([[endless-tower]], [[tower-map]], [[onboarding]], [[lobby]]), with the lobby rearranged to a new drawing of the owner's instead of the south plaza ([[feedback-2026-12-15-new-lobby-layout]]); what is left is the owner's: the trial at full load on a phone, the player limit of 20, the stopwatch run and a second account.

Where it is written down:

| Document | What it holds |
|---|---|
| `docs/superpowers/plans/2026-12-15-redesign-roadmap.md` | The whole redesign: the three projects, their order, everything decided, everything still open, and how to continue |
| `docs/superpowers/specs/2026-12-15-endless-tower-design.md` | The first project's design, approved by the owner on 2026-12-15 ("Approve it") |
| `docs/superpowers/plans/2026-12-15-endless-tower.md` | The first project's build plan, task by task |

## Current design

Everything below was agreed; project 1 (the tower, the first minute and the lobby) is built as recorded on its pages, the lobby to the owner's later drawing rather than the south plaza below. "The owner" marks the owner's own decision; "Claude's call" a choice the owner approved with the design; "proposed" something Claude suggested that the owner has not confirmed.

**The order** (the owner: "Yes!"): 1. the tower with the new first minute and the lobby move; 2. the gear screen and enchanting; 3. co-op maps. One at a time, each with its own design.

**1. The endless tower** (design approved)

| Part | Agreed |
|---|---|
| The map | The owner: a chain of round, clean arenas between side walls, "smth like steal an egg", running north from the bridge and starting "where the gate stand now". First guesses: 96 studs across, necks of 20. Each ten stages has its own colours: forest, mire, grotto |
| Stages | The owner: stronger enemies each stage, a boss with supporting minions every tenth. 30 stages at launch with the three bosses the game has: the [[crystal-guardian]] at 10, the [[mycelium-overlord]] at 20, the [[crystalline-spore-behemoth]] at 30. Stage 31 on repeats the arenas, stronger still. The owner pictures seven more bosses and 100 stages; those come as updates. Stage 1 is three or four Green Slimes, an easy win |
| Stages as data | One table in `Config.luau`: for each ten stages its theme, its enemies and its boss; a formula for how many and how strong |
| Private enemies | The owner: "each player sees only its enemies and its spells", other players "just running around". Built the owner's way A, "tag and hide": every tower enemy keeps its server character and gets an owner; it chases, hurts and pays only its owner and is hidden for everyone else. At most one stage's enemies are alive per player. A trial at full load (160 enemies, a real phone, a published private copy) comes before anything is built on it; if it fails, fewer enemies a stage (8, then 6, then 5), then models built on each device |
| Other wizards | Claude's calls: seen slightly faded, with their casting pose but not their spells; players do not collide with each other on a lobby server; tower enemies collide with the map only |
| Gates | The owner: holographic walls, green when the stage is unlocked, red when locked. Green up to the highest cleared stage plus one. Each shows its stage number, "Boss" on every tenth. The server never trusts a gate |
| Playing | Entering a stage brings its enemies; the last one falling clears it, pays a reward the first time, turns the gate ahead green and saves the highest stage. Entering a cleared stage brings its enemies again: a stuck player replays for coins. Coins and XP grow with the stage. Essence comes with the second project |
| Falling | Back at that stage's entrance; the stage starts over |
| Jumping ahead | A stone at the tower's entrance lists the highest stage and every boss stage beaten. The view is covered only until the place there has streamed in |
| On screen | The slim bar under the minimap shows the stage, the enemies left and Leave; the goals panel steps out in the tower, as on a mission run |
| Kept and saved | The highest stage is saved; a rebirth keeps it (Claude's call). A third leaderboard, "Highest Stage". The tower keeps the lobby's music |
| Where it runs | Only on lobby servers. Missions and the Battle Arena are untouched |
| Players a server | The owner: 20 (60 in the place today) |

**The new first minute** (part of the same design)

| Part | Agreed |
|---|---|
| Joining | The join screen lifts as soon as the progress and the ground round the spawn are there, with no fixed minimum; mission trips keep 5 s. This reverses the owner's request of 2026-12-12, which was pointed out before the approval |
| A new player | The owner: "first wand in hand and first fireball spell selected". Set Spark with Fireball. Claude's call: the purse starts at 0 |
| The steps | Go to Stage 1; pick a rune; forge a spell; done. Buying a wand, buying a rune, the five hits on the dummy and the portal step go. The owner: the arrows to Stage 1 show at once; every later hint keeps its 5 s delay |
| The first win | Clearing Stage 1 brings level 2 and a rune. Claude's call: Frost, Burst and Chain float in the middle of the cleared arena and the player walks into one; a pick not taken is kept for next time; it leads into the forge step |
| The level-up | The owner: "not in middle of screen". The burst goes; the XP bar flashes; the toast on the left and the sound stay |
| The portal | It refuses nobody. Entering a mission or the arena before the tutorial is done ends it; the rune stays owed |
| Shops and windows | Each shop is introduced by the hint that exists, the first time the purse can pay there. The daily reward's window and the Starter Pack notice wait until the tutorial is done and the player is outside the tower |
| Measured | A funnel of first-time steps: joined, first cast, first kill, Stage 1 cleared, rune picked, spell forged, Stages 2, 5 and 10 cleared |
| Success | On a phone with a new account: casting within about 5 s of loading, a first kill by about 15 s, Stage 1 cleared by 30 to 40 s, the first self-made spell by about 90 s |

**The lobby move** (part of the same design)

| Part | Agreed |
|---|---|
| What moves | The owner: both markets, the missions gate and the leaderboards go behind the spawn, "next to that orange tree it could go back more". With them the two salesmen and the gate's dressing |
| Where | A new south plaza, east of the training wing and south of today's south wall. Claude's proposal: the gate at the far south facing the spawn, a market at each side of the walk, the boards beside it. The owner sees it from above before it is built |
| North of the river | The owner: "we don't need there wooden paths to sides and anything else it should be clean". Everything but the bridge goes |
| The gate | It still opens Mission Select with the Battle Arena first. Its sign reads "Missions" until the co-op project, then "Co-op Missions" (the owner: "just call it co-op missions or smth like that") |
| How | Written into `studio/build_map.luau` and applied by a one-off script, as every lobby change since 2026-12-11; the no-cast box, the invisible walls, the minimap and the positions written into code follow |

**2. The gear screen and enchanting** (outline; built on 2026-12-16, its open calls handed to Claude: [[gear-and-enchanting]], [[feedback-2026-12-16-gear-and-enchanting]])

| Part | Agreed |
|---|---|
| Why | An endless tower needs power that keeps growing, and staffs stop at double damage. The owner: "a player gear view, where player sees what it has equipped and can use runes or smth to increase stats of items" |
| The slots | The owner, from their picture: Head, Cape, Wings, Robe, Boots; two weapon slots, Grimoire, Amulet, Ring. Cape and the two weapon slots are live; the other seven say "Coming" |
| The weapon slots | The owner: "Keep today's rule." One wand or staff in hand and one carried to swap to, not a staff and a wand worn together |
| The window | Proposed: one Wizard window that takes the Stats window's place (the menu already has ten buttons); the game's real stats (Power, health, mana, damage, defense, resistances), no set bonus yet; tapping a slot shows what is owned for it, with Equip and Upgrade; no dragging, for phones; the before-and-after panel of the owner's second picture |
| Upgrades | Proposed: the level ("+5") belongs to the slot and survives a better item; it costs coins and essence, a material dropped only in the tower and in co-op and never sold; it always succeeds (the picture showed "Success Rate: 85%"); the screen is called Enchanting, since "forge" and "runes" already mean spell-making |
| Later | Proposed: rune sockets, perhaps as attuning an item to an element rune already owned. Wings and capes both sit on the back and capes already levitate: to decide when Wings stops being "Coming" |

**3. Co-op maps** (outline; its own design comes later)

| Part | Agreed |
|---|---|
| The owner's request | Five maps at first, each in three difficulties, in place of a hand-built map per mission; the fights change with how many players come ("more enemies, enemies are stronger, enemies has more HP, maybe introduces more attack patterns"); two players at least and five at most |
| Accepted from Claude ("I agree with your suggestions") | No two-player minimum: one player may enter, and each extra wizard raises the pay, since a new game's servers are often nearly empty. The names Apprentice, Adept and Archmage. Harder levels add attack patterns and element shields that only the matching element breaks, not only health |
| The maps | The three missions the game has, and two more |
| Not designed yet | How a party forms, what co-op pays that the tower does not, the numbers, the two new maps |

## Decisions

- **2026-12-15 — Rework Spellsmith instead of a quick viral game.** The owner: "Let's work on this game instead of quick spike ones."
- **2026-12-15 — Three projects, one at a time: the tower with the new first minute and the lobby move; the gear screen and enchanting; co-op maps.** *Why:* the tower fixes the first session and carries the one technical risk; essence has no source until the tower exists. The owner: "Yes!"
- **2026-12-15 — Private enemies are built by tagging and hiding the server's enemies.** *Why:* every enemy type and boss keeps its behaviour, and missions and the arena keep the same code. *Instead of:* numbers on the server with models built on each player's device (the fallback if the trial fails), a shared corridor with respawning enemies (Claude's first pick), a private server for each player, or side-by-side lanes.
- **2026-12-15 — Thirty stages at launch, not a hundred.** The three bosses the game has cover stages 10, 20 and 30. *Why:* seven new bosses before any real player has tried the tower is the costliest part to get wrong. *Instead of:* the owner's first thought of ten bosses and 100 stages at once, which stays the aim for later updates.
- **2026-12-15 — The gear screen's weapon slots keep today's rule.** One wand or staff in hand and one carried to swap to. *Instead of:* a staff as main hand and a wand as offhand, worn together, as the owner's reference picture showed.
- **2026-12-15 — The tower's design is approved.** With it: the join screen loses its 5 s minimum (mission trips keep it), which reverses the owner's request of 2026-12-12 and was pointed out before the approval; and Stage 1's rune is offered as three runes floating in the cleared arena, which the player walks into (Claude's call; a strip on the HUD or a window of three cards were the others).
- **2026-12-15 — Nothing is built on the Mac; the work continues on the other PC.** The owner: "don't start building here, let's commit everything with wiki, so I could continue on other pc instead". The design, the plans and the wiki are on the branch `endless-tower`.
- The decisions this reverses on [[onboarding]], [[progression]], [[lobby]], [[missions]] and [[effects-and-audio]] are listed in the design; each page gets its "Superseded" note when the change is built.

## Open questions

- Enchanting's rules, which are proposals; whether tagged enemies are light enough with 20 players; the Mac's set-aside work; and what the review recommended beyond these three projects. All on [[open-questions]].

## Related

[[review-2026-12-15-first-minutes-and-market]] · [[onboarding]] · [[lobby]] · [[level-structure]] · [[missions]] · [[enemy-behavior]] · [[progression]] · [[equipment]] · [[player-stats]] · [[hud-and-spellbook]] · [[battle-arena]] · [[open-questions]] · [[feedback-2026-12-12-onboarding-and-goals]]
