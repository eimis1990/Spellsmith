# Spellsmith — rules for every AI agent and person working in this repo

Read this file at the start of every session. It is the single set of rules for all tools (Claude Code, Codex, Cursor, Gemini, Copilot and others) and all machines. `CLAUDE.md` and `GEMINI.md` only point here.

## What this repo is

Spellsmith is a Roblox magic action RPG where players combine runes (Element + Behavior + Modifier) into their own spells. This repo holds the code, the asset kit, the script that generates the world, and the wiki of design decisions. It holds no large binary assets: the Roblox place file and the Blender file are not here.

| Path | What it is |
|---|---|
| `wiki/` | The design wiki. The record of what the game is and why. Start at `wiki/index.md`. |
| `raw/` | Source documents exactly as received (briefs, art references, playtest notes, feedback). Never edit them. |
| `src/` | The game's Luau scripts, laid out for Rojo. Must always equal the scripts in the Studio place. |
| `assets/kit/` | The stud-style asset kit: `kit.py` (the definitions, run in headless Blender) and `previews/` (rendered review sheets). See `wiki/concepts/asset-kit.md`. |
| `assets/models/` | Mesh assets built from reference images with the `blender-image-to-3d` skill, one folder each with its brief, build scripts and preview; the `.blend`, renders and GLB are rebuilt by the scripts and not committed. `capes/` paints and builds the ten wizard capes from code (`paint.py` with Pillow, its layouts repainted by fal.ai's Nano Banana 3 through `gen_art.py`, then `build.py` in headless Blender, and `props.py` for their moving parts' meshes, `upload.py`, `write_data.py`; `wiki/entities/wizard-capes.md`). `mission2_enemies/` turns the owner's own Tripo models (kept outside the repo) into rigged, glowing enemies: `build.py` in headless Blender, then `upload.py`, `write_data.py` (`wiki/entities/mission-2-enemies.md`). See `wiki/concepts/asset-kit.md`. |
| `studio/` | Scripts to run inside Roblox Studio: `build_map.luau` generates the lobby (the missions are made in Studio and it leaves them alone), `build_arena.luau` generates the Battle Arena at x −3000 (`Map.Arena`, `Map.Ground.Arena`; `wiki/entities/battle-arena-map.md`), `export_scripts.luau` copies Studio's scripts to `src/`, `import_scripts.luau` copies `src/` into Studio, `build_kit_libraries.luau` builds the box kit's mission gate and training ground into the place's asset library, `terrain_water.luau` turns the map pack's blue stud water in a Studio-made map (Mission1B's, by default) into Terrain water, `mission1_tidy.luau` (run once on 2026-12-11; it refuses a second run) cleaned Mission 1's paths and joined its river walls to the Rune Bridge and the Boss Gate, `build_vfx.luau` builds the effect library (`ReplicatedStorage.SpellsmithVFX`) from the VFX pack copies in the place. `build_mission2_enemies.luau` assembles Mission 2's four skinned enemies from their uploaded models into `ServerStorage.Spellsmith.Mission2EnemyModels` (kept in the place; `wiki/entities/mission-2-enemies.md`), `mission2_markers.luau` puts Mission 2's enemy markers on the floor (re-runnable), and `mission2_tidy.luau` (run once on 2026-12-13; it refuses a second run) tidied Mission 2's map (`wiki/entities/mission-2-map.md`). `build_capes.luau` assembles the wizard capes from their uploaded models into `ServerStorage.Spellsmith.Capes`, and `build_cape_fx.luau` builds their moving parts and particles into `ReplicatedStorage.SpellsmithCapeFX` from the props model and the VFX pack copies (both kept in the place; `wiki/entities/wizard-capes.md`). `build_impact.luau` loads the broken ground's rock pieces (made by `tools/vfx/impact_rocks.py` in headless Blender) into `ReplicatedStorage.SpellsmithImpact` (`wiki/concepts/spell-tiers.md`). `check_vfx.luau` checks that library against its stage format (`wiki/entities/vfx-library.md`): run it in Edit mode (`local ONLY` picks sets by name; nil checks the whole library), and it returns "ok: vfx library", with notes on the stages of 2026-12-08. `preview_vfx.luau` lays one set's stages out on a plate, scaled and tinted as the client plays them, for contact sheets (Edit mode, or a playtest's Client datamodel, where the particles move while Studio is behind another window). `check_spells.luau` checks the rune and ready-spell data and `SpellFactory` (all 1,000 combinations and the ten ready spells must build); run it in Edit mode through the MCP's `execute_luau`, and it returns "ok: 1010 spells". `check_casts.luau` checks spells, statuses, modifiers, buying, saves and the tutorial in a running playtest: run it in the Client datamodel (`local ONLY` picks the checks whose names contain it; the sections marked `alone` run only when picked), then run it once more in the Server datamodel to read the server's errors. It changes the player's progress, so first switch saving off: make the place's copy of `ProgressionService`'s `save` return at its first line, and run `tools/push_src.py` afterwards. Its Mission 1 section ("mission") wants a test save past the tutorial with Wand I in hand (its numbers assume Wand I's ×1.0 damage) and the player hurt first. Its "vfx:" section (the client playing the effect library) and "sound:" section (the third sound sheet) are `alone`: run each with `tools/run_checks.py`. "vfx: leftovers" wants three training dummies: before that playtest, make the place's copy of `Main.server.luau` spawn two more (the one-liner is in the section's comment), and run `tools/push_src.py` afterwards. |
| `tools/` | `studio_bridge.py` (serves the repo to Studio for the scripts above), `push_src.py` (imports `src/` through the Studio MCP where the bridge is blocked, and checks the place against `src/`), `wiki_lint.py` (checks the wiki), `run_checks.py` (`python3 tools/run_checks.py <studio id> "<ONLY>"` runs `studio/check_casts.luau` in a running playtest and performs the key presses and clicks its checks ask for in the player's `CheckInput` attribute; the tutorial's checks need it), and the art and audio pipelines (`ui_art/`, `audio/`, `vfx/`; the fourth sound sheet is `audio/make_impact_audio.py`, the broken ground's images and rocks `vfx/impact_textures.py` and `vfx/impact_rocks.py`, the Battle Arena's textures `vfx/arena_textures.py`, the shop's particle sprites `vfx/shop_particle_sprites.py`). |
| `default.project.json` | Rojo project mapping `src/` into the place. |

Commands in this file are written for macOS. On Windows, run Python as `python` instead of `python3` (there `python3` is only a Microsoft Store shortcut), and use the Windows Blender command given under "Keeping Studio and src in sync".

## Rule 1: the wiki is updated in the same change as the game

The owner uses the wiki to look up the current decision on anything: spells, enemies, the map, progression, UI, architecture. It is only useful if it is never behind. A task is not finished until all of these are true:

1. Every wiki page the change touches states the new truth in its "Current design" section. Numbers in the wiki match the code.
2. If a decision was made, changed or reversed, the page's `## Decisions` section has a new dated entry saying what was decided, why, and what was rejected.
3. `wiki/log.md` has a new entry at the bottom.
4. `wiki/index.md` lists any new page.
5. `python3 tools/wiki_lint.py` reports 0 problems.
6. `src/` matches the scripts in Studio (see "Keeping Studio and src in sync").

This applies to any of the following, however small: gameplay logic, a balance number, a spell, enemy, status effect or rune, the map, a mission, a spawn position, an asset or the art style, controls, HUD or spellbook, effects or audio, architecture, the workflow itself, and anything the owner decides in conversation even when no code changes. If a session ends with a design question raised but unresolved, add it to `wiki/concepts/open-questions.md`.

Before changing or proposing a design, read the wiki page for that area first, so the change builds on earlier decisions and does not silently contradict them. When a new decision replaces an old one, keep the old entry and mark it `Superseded on <date> by …`. Never delete history.

At the end of a session, tell the owner which wiki pages changed. If you were unable to update the wiki, say so plainly.

## Wiki format

The wiki follows Andrej Karpathy's LLM-wiki pattern and the folder layout of the Obsidian plugin "Karpathy LLM Wiki" (`karpathywiki`), so the repo can be opened as an Obsidian vault.

- `wiki/index.md`: catalog of every page with a one-line summary, grouped by kind.
- `wiki/log.md`: append-only history, oldest first. Entry heading: `## [YYYY-MM-DD] kind | title`, where kind is `build`, `change`, `decision`, `ingest` or `lint`. Under it, bullets naming what changed and linking the pages touched.
- `wiki/concepts/`: systems and rules (how spells work, progression, enemy behavior, architecture).
- `wiki/entities/`: concrete things in the game (a rune group, an enemy, the map).
- `wiki/sources/`: one summary page per document in `raw/` or per build session.

Every page:

- File name in kebab-case, unique across the whole wiki. Links are Obsidian wikilinks by file name: `[[spell-system]]` or `[[spell-system|the spell system]]`.
- Frontmatter with `type` (`concept`, `entity`, `source`, `index` or `log`), `tags` (from: spells, enemies, map, progression, combat, ui, effects, architecture, balance, workflow, open-question), `aliases`, `updated` (date of last edit) and `reviewed: true` (stops the Obsidian plugin overwriting hand-maintained pages).
- Body in this order: one-paragraph summary; `## Current design` (the truth today, with tables for numbers and the code file they come from); `## Decisions` (dated entries, newest last); `## Open questions` when there are any; `## Related` (links).

Decision entry format:

```
- **2026-12-07 — Short title.** What was decided. *Why:* the reason. *Instead of:* what was rejected.
```

## Wiki operations

- **Ingest** (a new brief, playtest notes, owner feedback): save it unchanged in `raw/` as `YYYY-MM-DD-title.md`, write a summary page in `wiki/sources/`, update every page it affects, add a log entry.
- **Query** ("what did we decide about X?"): answer from the wiki, starting at `wiki/index.md`, and name the pages used. If the answer is not in the wiki but is in the code, answer from the code and then add it to the wiki.
- **Lint**: run `python3 tools/wiki_lint.py`. Also read for pages that contradict each other or the code, and fix the wiki to match the code unless the code is the bug.

## Keeping Studio and src in sync

The game runs from a Roblox Studio place. `src/` is the code of record and must equal the scripts in that place whenever you commit.

Start the bridge first for any of the Studio steps below: `python3 tools/studio_bridge.py`. Studio scripts can then be run from the Roblox Studio MCP `execute_luau` tool with `loadstring(game:GetService("HttpService"):GetAsync("http://127.0.0.1:34873/studio/<file>"))()`, or pasted into the command bar (which needs Allow HTTP Requests).

- **You edited scripts in Studio** (for example through the Roblox Studio MCP): run `studio/export_scripts.luau` in Edit mode. It rewrites `src/` to match Studio exactly.
- **You edited files in `src/`**: run `studio/import_scripts.luau` in Edit mode before playtesting (or use Rojo: `rojo serve`, then Connect in the Studio Rojo plugin; untested live as of 2026-12-07). Where the bridge is blocked, `python3 tools/push_src.py <studio id>` does the same without it (see the notes below).
- **You added a RemoteEvent**: add it to `default.project.json` and create it in the place's `ReplicatedStorage.Spellsmith.Remotes` folder; the import scripts only handle scripts.
- **New machine or new place**: open an empty Baseplate, import `src/`, then run `studio/build_map.luau` once to generate the world, lighting and enemy spawn markers. This path had not been tried end to end as of 2026-12-07.
- **World changes** are made in `studio/build_map.luau` and re-run, never by hand-moving parts, so the world stays reproducible from the repo.
- **Asset changes** are made in `assets/kit/kit.py`, then: run `/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python assets/kit/kit.py` (on Windows, in PowerShell: `& "C:\Program Files\Blender Foundation\Blender <version>\blender.exe" -b --factory-startup --python assets/kit/kit.py`, or `C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe` for a Steam install; add `-- --only <category>` to render one sheet), which rewrites the previews and the `KitData/` folder; look at the sheet, import `src/` into Studio, re-run `studio/build_map.luau` (and `studio/build_kit_libraries.luau` if a gate or training ground piece changed). Never edit `KitData/` by hand, and never treat hand edits in the `.blend` as saved: the script is the source.

## Working conventions

- Balance numbers live in `src/ReplicatedStorage/Spellsmith/Config.luau`, the four data modules in `SpellDefinitions/` (`Elements`, `Behaviors`, `Modifiers` and `Spells`, the ready spells) and the `Types` table in `EnemyService.luau`. Change them there, not inline.
- The server decides damage, unlocks, mana and cooldowns. The client only predicts them for feel. Never trust a value sent by a client.
- No spell combination is implemented individually. A new element is data; a new behavior or modifier is data plus one executor. See `wiki/concepts/spell-system.md`.
- Playtest after gameplay changes and say what was and was not verified.
- Players' progress is saved in a DataStore, and a Studio playtest uses the same saves as the live game. When a test changed the owner's save (bought items, coins, levels), finish with "DEV: reset progress" in the Wands & Staffs shop, or the `Gear` remote's `devReset`, unless the owner wants to keep it.

Notes for agents driving Studio through the Roblox Studio MCP:

- Scripts can only be edited in Edit mode: stop the playtest first.
- Code run with `execute_luau` during a playtest cannot share module state with the running game (a `require` there is a separate copy). Drive the game through its RemoteEvents from the Client datamodel instead.
- Under device emulation, simulated mouse input lands off-target; log `UserInputService.InputBegan` positions to calibrate.
- Studio caches a module's first `require` result for the whole edit session. Edit-time scripts that need fresh module data must require a `:Clone()` of the module, as `build_map.luau` does with Kit.
- Moving a player's character with `Humanoid:Move` from the server does not work (the client's controls override it). To test walking, set the camera on the client and send keyboard input.
- A camera set by `execute_luau` does not stay: after the call, Studio's Assistant puts the camera type back (the client's log says "The execute_luau changed camera type. Resetting"), so the game's own camera takes over. On 2026-12-09 a click on the dummy's point on screen, worked out for a still camera set that way, cast at the ground beside the dummy instead. To hold a still camera for a recording or aimed clicks, set it every frame from the call instead: `RunService:BindToRenderStep` at `Enum.RenderPriority.Camera.Value + 1`, setting `CameraType = Scriptable` and the `CFrame`; unbind it to give the camera back.
- Studio throttles an unfocused playtest window (about 15 fps), so frame rate measured through the MCP is not meaningful.
- Studio does not render while the Mac's display is asleep. A playtest then stays on the loading screen at 0% (image preloading never finishes), the game ignores input, and `screen_capture` and other MCP calls time out. Checks that need input or images fail for that reason alone. `caffeinate -u -t 1` wakes the display, and Studio renders again behind a locked screen. Under the lock screen, though, the display turns itself off again after a short while, and `caffeinate -d -t <seconds>` does not stop that. What kept it lit for a whole run was `caffeinate -u -t 1` repeated every few seconds, run in the background for the length of the run and stopped at the end: `end=$((SECONDS+1800)); while [ $SECONDS -lt $end ]; do caffeinate -u -t 1; sleep 3; done`. `caffeinate -u` and `caffeinate -d` change no setting. A locked screen does not stop rendering while the display is lit; never try to unlock it.
- **The bridge can be blocked.** Code run through the MCP (`execute_luau`) may only reach domains in that place's Studio Assistant HTTP allowlist. If a bridge step fails with `HttpService request denied: domain 127.0.0.1:34873 is not in the Assistant HTTP allowlist` (seen in the Team Create place on 2026-12-08), ask the owner to add `127.0.0.1:34873` in Studio under Assistant Settings → MCP Permissions → Connect to the internet → HTTP domain allow list. The setting is per place. Do not work around the block by running the game or other execution contexts. Until it is added:
  - to check that the place and `src/` match, run `python3 tools/push_src.py <studio id> --check` (the id comes from the MCP's `list_roblox_studios`). It runs `studio/script_checksums.luau` through the MCP and compares, with no HTTP. By hand: run that script, save its output to a file, and run `python3 tools/compare_scripts.py <file>`;
  - to get `src/` into the place, edit the files in `src/` and run `python3 tools/push_src.py <studio id>` in Edit mode. It hands the changed scripts to Studio through the MCP's `execute_luau` and checks the result. It needs Studio's MCP program, which it finds on macOS and Windows;
  - a script edited in Studio with the MCP's script tools must still be copied into `src/` by hand and confirmed with the check.
- `get_console_output` returns the whole output log, which one repeating error can make enormous. To look for errors, run a few lines through `execute_luau` that read `LogService:GetLogHistory()` and return only the distinct messages that mention Spellsmith.
- Studio's `screen_capture` leaves out BillboardGuis that have `AlwaysOnTop` set. To look at one, turn `AlwaysOnTop` off for the capture.
- A playtest sometimes needs a temporary change to be quick (a boss with little health, a lower level requirement). Make it in the Studio copy of the script only, never in `src/`, and run `python3 tools/push_src.py <studio id>` afterwards: it puts `src/` back and proves the place matches. Say in the wiki what was changed for the test.
- To look at a pose in the middle of a gesture or any other clock-driven effect: in a playtest, clone the module beside the original, replace `os.clock()` in the clone's `Source` with `workspace:GetAttribute("...")`, require the clone, start the effect, and set the attribute to the moment to hold. Capture, then destroy the clone.
- To look at a short animation at its real speed (a pop-in, a fly-away), record the playtest with the MCP's `video_capture` (up to 30 s, about 15 frames a second), start the animation, stop the recording, and cut frames out of the file with `ffmpeg`; `pts.json` beside the video gives each frame's time in 1/90000 s.
- A client effect that an `Fx` event starts can be tried without changing a save: send the event from the Server datamodel, for example `Remotes.Fx:FireClient(player, "bought", { id = "Wand03" })` for the item reveal. Look at the save first (a refused `Gear` request makes the server send `State`): the owner plays on it too.
- Two captures are 9 to 16 seconds apart, so they cannot show which way a repeating pattern moves at its real speed (a scrolling beam texture, a spinning part). Slow it down until it moves well under half a repeat between captures, and compare the two image files in code.

## Git

- Commit code and wiki together, in one commit per change, with a message that says what changed in the game.
- Never commit place files, binary assets, or asset libraries made in Studio (such as Lantern Court in `ServerStorage.Spellsmith.LanternCourt`). Those live in the Roblox place, which is the only copy; `.gitignore` blocks their files and the Rojo project ignores them.
- Never commit bought assets or anything made from them: the map pack in `ServerStorage.Spellsmith.StuddedPack` is licensed for use, not redistribution, and keeps its creator credit (`wiki/entities/studded-map-pack.md`). No piece, part list, import script or screenshot of it goes into the repo. The same goes for the owner's VFX packs, copied into `ServerStorage.Spellsmith.VFXSource`: only `studio/build_vfx.luau`, which picks and tunes them, is in the repo (`wiki/entities/vfx-library.md`).
- To work on another PC, the place must come with you: save or publish it to Roblox (or copy the `.rbxl`). The repo alone rebuilds the scripts, the original kit and the world, but not Studio-made assets.
- The remote is public. Do not commit secrets, API keys or personal data.
- Push only when the owner has asked for it.
