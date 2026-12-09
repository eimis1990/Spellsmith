# Spells Market checkpoint 2: effects and sounds — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the seven new elements, the seven new behaviors, the acting modifiers and the new statuses their own effects from the owner's two VFX places, and the new runes and behaviors their own sounds on a third sound sheet.

**Architecture:** Effects stay data in the place: `studio/build_vfx.luau` builds `ReplicatedStorage.SpellsmithVFX` from the pack copies in `ServerStorage.Spellsmith.VFXSource`, and `SpellEffectsController.luau` plays its stages, with plain fallbacks. This checkpoint widens the stage format (meshes, lights, beam bodies, tinting, a vortex floor), adapts the beam, wave, meteor, rain, pool, modifier and hit handlers to it, then fills the library element by element. Sounds follow the existing sheet pipeline (`tools/audio/`, fal.ai sonilo) as a third sheet.

**Tech Stack:** Roblox Luau; the Roblox Studio MCP through `tools/ui_art/studio_mcp.py`, `tools/push_src.py` and `tools/run_checks.py`; Python 3 with `requests`, `pillow` and `numpy` in a throwaway venv (the system `python3` lacks them), `FAL_KEY` from the shell; `ffmpeg` for video frames.

**Spec:** `docs/superpowers/specs/2026-12-08-spells-market-design.md`: "Effects and sounds", "Delivery in three checkpoints" and "What is left to the builder". Checkpoint 1 is done (commit 760def0 on `main`). This plan replaces the coarse Tasks 11–14 of `docs/superpowers/plans/2026-12-08-spells-market.md`; ready spells' signatures and the art stay in checkpoint 3.

## Global Constraints

- Follow `AGENTS.md`: the wiki changes with the game, `python3 tools/wiki_lint.py` reports 0 problems, and `src/` equals the place (`python3 tools/push_src.py <id> --check` reports 0 differences) at every commit.
- Studio ids change when Studio reconnects. Take them from the MCP's `list_roblox_studios`: "Spellsmith (placeId: 83850065815448)", "VFX Effects 1 (placeId: 82408213269659)", "VFX Effects 2 (placeId: 76432408234165)".
- Edit-mode scripts run with `python3 tools/ui_art/studio_mcp.py execute_luau --code-file <file> --studio <id> --dm Edit`. Scripts that read module data require a clone of `ReplicatedStorage.Spellsmith` (Studio caches the first `require`).
- Branch `spells-market-effects` from `main`. Each task commits "wip(spells-market-effects): task N …"; after the final review the branch is squashed into one commit, "Give the new elements and behaviors their own effects and sounds", ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Never push.
- Nothing from the packs goes into the repo. Effects reach the game only through `studio/build_vfx.luau` and `ServerStorage.Spellsmith.VFXSource`. Transfer and review tools, catalogs, contact sheets and recordings stay in the git-ignored `assets/vfx/`. Pack scripts are never copied into the place.
- The owner's save is live. A playtest that unlocks, buys or levels runs in a `devRestore` session (never saved) or with saving switched off in the Studio copy of `ProgressionService`, and ends with `python3 tools/push_src.py <id>`.
- Palettes come from `SpellDefinitions/Elements.luau` (`color` / `color2`): Earth c88c3c/6e4b28, Wind f5fffa/96ebbe, Water 3c8ceb/3cd7cd, Nature 46be46/bef050, Light ffd750/fffff0, Shadow 5f2896/0f0a19, Arcane ff64c8/be1e96 (Fire, Frost and Lightning keep their library looks; Lightning is violet). Every element must be told apart from every other at a glance.
- Daylight: an emitter whose largest particle is 4 studs or more has `Brightness` ≤ 2.5, any other ≤ 4; a `PointLight` has `Brightness` ≤ 2.
- Particle budget per stage at k = 1, counted as Σ(`Rate` × `Lifetime.Max`) for running emitters plus Σ `EmitCount` for one-shots: Cast, Impact, Ground and Strike ≤ 80; Bolt ≤ 60; Burst, Vortex, Beam (all parts) and Wave ≤ 300; a Status set ≤ 40; a Modifiers set ≤ 80. These are first guesses; record any change in the wiki.
- Only the stage format below may connect the game to the library; no game code names a pack piece.

## Stage format v2 (Task 2 builds it, Tasks 3–5 fill it)

A stage is a Folder `SpellsmithVFX.Spells.<element>.<stage>`. As today: emitters directly in it fill the host part, whose size is its `Volume` attribute (× k); Attachments emit from a point, their positions × k; an emitter with `EmitCount` is emitted once after `EmitDelay`; others run while the host exists. Added:

- **Meshes.** A `MeshPart` (or a `Part` with a `SpecialMesh`) in a stage is placed at the host's CFrame × its `Offset` attribute (Vector3 × k, default zero), sized × k, never collides, and moves with the host. Its attributes animate it: `Life` (seconds; 0 = stays while the host exists; default 0.6), `Grow` (size factor reached at the end of `Life`, default 1), `Spin` (degrees a second about the host's up axis, default 0), `Rise` (studs up over `Life`, × k, default 0), `FadeIn` (seconds, default 0) and `FadeTo` (transparency at the end of `Life`, default 1).
- **Lights.** A `PointLight` in a stage keeps its colour; its `Range` is × k.
- **Tint.** A stage folder with `Tint = true` is recoloured when played: emitters to `ColorSequence(color2 → color)` of the spell's element, meshes to `color`.
- **Beam.** `Spells.<element>.Beam` holds four children: `Body` (a `Beam` whose Texture, TextureLength, TextureSpeed, TextureMode, Color, Transparency, LightEmission, LightInfluence, CurveSize0/1, FaceCamera, Segments and Width0/1 the client copies onto the spell's beam; widths × the spell's width ÷ `Body`'s `Width` attribute, default 3), `Muzzle` (a stage dressed on the charge ball), `Line` (a stage whose emitters fill a part stretched along the visible beam; rates × visible length ÷ `Line`'s `Length` attribute, default 45) and `End` (a stage dressed at the beam's far end while it fires).
- **Wave.** `Spells.<element>.Wave` rides the wall part (Volume 12 × 4.5 × 0.8, scaled to the wave's width); its `Wall` attribute is the wall part's own transparency (default 1).
- **Strike** is a one-shot at a ground point: something strikes down from the sky onto it, drawn for a radius of 4 (k = radius ÷ 4). Rain plays it at each drop; Meteor plays it where it lands. Meteor's falling body is the element's **Bolt** at k = body size ÷ 2.4. (This replaces ruling R22's "Meteor's falling body uses the Strike stage".)
- **Vortex floor.** Children of a Vortex stage with `Floor = true` make its floor. A Lingering pool plays only those, k = radius ÷ 12.
- **Modifiers.** `SpellsmithVFX.Modifiers.Shards` (shards or spikes flying out from a point, one-shot, drawn for 4 studs, `Tint`), `Modifiers.Gravity` (an inward swirl closing on a point, one-shot, drawn for radius 6, `Tint`) and `Modifiers.Siphon` (a mana-blue wisp body dressed on a moving part, running, not tinted). Volatile stays the element's Burst at its small radius.
- **Statuses.** `Status.Crack`, `Status.Soak`, `Status.Poison` and `Status.Daze` are emitters, like `Burn` (EnemyService already uses them by name). `Status.DrainWisp` is a wisp body like `Siphon`, in green-gold; `Status.Knock` is a one-shot puff at a hit (drawn for a slime).

## Looks (what each stage must read as; sources are the builder's choice)

| Stage | Earth | Wind | Water | Nature | Light | Shadow | Arcane |
|---|---|---|---|---|---|---|---|
| Cast | dust and grit | a small gust swirl | a splash of droplets | leaves and pollen | a gold flash with rays | a puff of dark smoke | a rune flash |
| Bolt | a tumbling rock with a dust trail | a whirling ball of wind streaks | a water orb trailing droplets | a thorn seed trailing leaves | a radiant star with sparkles | a shadow orb trailing smoke | an arcane orb with rune sparks |
| Impact | rock chips, dust ring | a gust of streaks | a splash | leaves, green sparks | a holy flash | a dark splash, purple sparks | a rune burst |
| Burst | spikes erupting from a crack ring, dust, flying rocks | a ring of wind streaks with a white flash | a big splash dome, spray, ripples | thorns erupting, leaves, pollen | a holy explosion with rays and a halo ring | a dark implosion, then a smoke blast | a magic circle flash, power motes |
| Ground | a cracked-earth rune | a swirl glyph | a ripple rune | a vine and leaf rune | a sun glyph | a dark glyph | a turning rune circle |
| Vortex | a sandstorm with orbiting rocks (floor: churning sand) | a tornado (floor: dust swirl) | a whirlpool (floor: swirling water) | a whirl of leaves and vines (floor: toxic haze) | a pillar of light with rising motes (floor: glowing disc) | a black hole (floor: creeping dark) | turning rune circles with power motes (floor: the circle) |
| Strike | a boulder smashing down | a downdraft slam | a column of water pouring down | a falling thorn lash | a sunbeam from the sky | a shadow spear from above | an arcane pillar |
| Beam | a stream of sand and grit | a gale stream | a pressurised water jet | a vine beam streaming leaves | a thick golden beam, bright muzzle and end flare | a void beam: black core, purple edges | an arcane laser |
| Wave | a rolling wall of rock spikes and dust | a crescent of wind | a tidal wall with foam | a wall of thorns and leaves | a wall of light | a creeping wall of darkness | a wall of runes |

Fire, Frost and Lightning gain **Beam** (a fire stream with embers; an ice ray in frost mist; a crackling violet arc) and **Wave** (a wall of flame; a wall of ice spikes and snow; a wall of crackling arcs); Fire and Frost gain **Strike** (a fireball falling onto the point; an ice shard falling). Statuses: Crack (chips and dust falling off the body), Soak (dripping water), Poison (green gas bubbles), Daze (stars circling over the head), DrainWisp (green-gold), Knock (a gust puff).

## Review Focus

1. **A place with no library, or a stage missing** (a fresh rebuild; an element half done): every Fx kind still draws its plain look and the client logs no error. Task 2's "vfx: bare" check.
2. **Many effects at once** (Meteor Storm's 24 meteors, Rain, five Barrage bolts, two casters, Echo): no part stays in `workspace.Effects` after the effects end, and nothing errors. Task 2's "vfx: leftovers" check, run again in Task 7.
3. **Stages far from their design size** (a Rain drop's Strike at k 0.8, a big Nova, Echo × 0.85, a status on the Guardian at k 2.6): particles, meshes, offsets and lights scale, and nothing blows out. Contact sheets at k 0.5, 1 and 2 in Tasks 2–5, and a status on a Guardian-sized stand-in.
4. **Daylight against the forest**: an effect reads in the lobby by day without washing out the screen, and is visible in Mission 1. Captures in both in Tasks 3–5.
5. **Beams and loops cut short** (a wall in the way, `beamEnd` before the charge ends, the caster dying or leaving): the beam stops at the wall, its loop sound stops, nothing stays. Task 2's "vfx: beam wall" and "vfx: beam early" checks, and Task 6's "sound: loops" check.

---

### Task 1: More VFX sources

**Files:**
- Modify: `wiki/entities/vfx-library.md` ("Where things are", "What was reviewed and left out", "Changing an effect"), `wiki/log.md`
- Working files (git-ignored): `assets/vfx/tools/` (the earlier transfer, review and catalog tools, copied there on 2026-12-09), `assets/vfx/sheets2/`, `assets/vfx/casting.md`

**Interfaces:**
- Produces: models in `ServerStorage.Spellsmith.VFXSource`, each named "<code> <name>" with a `Source` attribute equal to its code (`V1-<n>` or `V2-<n>`, the piece's place in that place's catalog, `assets/vfx/tools/cat1.json` and `cat2.json`); `assets/vfx/casting.md`, which lists for each element of the Looks table and each stage at least two candidate codes with one line on each.

- [ ] **Step 1: Check the places are open.** `list_roblox_studios` lists both VFX places and Spellsmith. If "VFX Effects 2" is missing, report NEEDS_CONTEXT: the owner opens it.
- [ ] **Step 2: Extend the transfer** in `assets/vfx/tools/` (`transfer.py`, `serialize_tail.luau`, `build_source_tail.luau`) to MeshParts (`AssetService:CreateMeshPartAsync(MeshId)`, then TextureID, Size, Material, Color, Transparency), Parts with SpecialMeshes, Beams with their attachments, Decals and Textures, and PointLights. Check: one mesh piece and one beam piece from "VFX Effects 2" arrive in a scratch folder of Spellsmith and render in an Edit-mode capture.
- [ ] **Step 3: Photograph the groups not reviewed on 2026-12-08** with `review.py`, over a dark plate and in daylight, into `assets/vfx/sheets2/`: water (V1-92…98; V2-11, 25, 32, 44, 58, 61, 67, 70, 93, 102, 109, 137, 147, 154, 159, 162, 187, 195, 198, 202, 222), smoke and fog (V1-86…91; V2-84, 142, 143, 161, 171, 172, 175, 176, 245), poison, venom and gas (V1-43, 47, 50, 51; V2-39, 173, 181, 184, 207), nature, earth, sand and wind (V2-4, 17, 29, 65, 89, 148, 209, 224), holy and light (V1-19, 31, 35, 36, 42, 49; V2-19, 23, 81, 128, 216), shadow (V1-99, 100; V2-8, 21, 31, 50, 57, 117), arcane and power (V1-20, 21, 24, 32, 33, 38, 39, 40, 41, 45, 56, 58, 60; V2-20, 24, 26, 140, 182, 192), and the meshes and texture boards V2-258…313. The earlier sheets are in `assets/vfx/sheets_2026-12-08/`.
- [ ] **Step 4: Copy the candidates into `VFXSource`**: for every element and stage of the Looks table, at least two (scripts left out). Include meshes for Earth's rocks and spikes, Nature's leaves and thorns, Wind's tornado and streaks, shockwave rings, and beam textures for the Beam bodies. Where nothing fits, say so in `casting.md`; Tasks 3–5 then build it from parts, meshes or a generated texture.
- [ ] **Step 5: Verify.** An Edit-mode listing of `VFXSource` gives each new model's emitter, mesh and beam counts, and finds no Script. Each new source, previewed alone in daylight, shows its textures and meshes in `assets/vfx/sheets2/sources_*.jpg`.
- [ ] **Step 6: Wiki and commit.** Update `vfx-library.md`: what was reviewed, what the transfer now carries, the new source count. Add a log bullet. Lint reports 0 problems. Commit "wip(spells-market-effects): task 1 …".

### Task 2: Stage format v2, handlers and checks

**Files:**
- Modify: `src/StarterPlayerScripts/Spellsmith/SpellsmithClient/SpellEffectsController.luau` (`dress`, `play`, handlers `beam`, `beamEnd`, `wave`, `meteor`, `drop`, `pool`, `shards`, `gravity`, `siphon`, `hits`, and `Effects.update` for the beam)
- Modify: `src/ServerScriptService/Spellsmith/SpellService/init.luau` (the `hits` Fx payload)
- Modify: `studio/build_vfx.luau` (helpers; `Modifiers`; Beam and Wave for Fire, Frost and Lightning; Strike for Fire and Frost; `Floor` flags on the three Vortex stages)
- Create: `studio/check_vfx.luau`
- Create: `studio/preview_vfx.luau`
- Modify: `studio/check_casts.luau` (a new section "vfx:", marked `alone`)
- Modify: `wiki/entities/vfx-library.md`, `wiki/concepts/effects-and-audio.md`, `wiki/log.md`

**Interfaces:**
- Produces:
  - Stage format v2, as above.
  - `build_vfx.luau` helpers, beside `take(id, which, o)`:
    - `mesh(id, which, o)`: a tuned copy of a source's MeshPart or SpecialMesh part. `o` takes `scale`, `color`, `transparency`, `offset`, `life`, `grow`, `spin`, `rise`, `fadeIn` and `fadeTo`, written as the stage attributes.
    - `beamBody(id, which, o)`: a tuned copy of a source's Beam. `o` takes `texture`, `color`, `width`, `speed`, `length` and `light`.
    - `light(color, range, brightness)`.
    - `stage(element, name, volume, list, attrs)` gains `attrs`, set on the folder (`Tint`, `Wall`).
    - `beamStage(element, body, muzzle, line, ending, length)`: builds `Spells.<element>.Beam` from a `beamBody(...)` and three emitter lists; `length` (default 45) becomes `Line`'s `Length`, and the body's design width becomes `Body`'s `Width`.
  - `Fx "hits"` carries `player`, the caster (nil for burn and poison ticks).
  - `studio/check_vfx.luau`: `local ONLY = nil` (or a list of set names) and returns `"ok: vfx library"` or one line per problem. It checks:
    - each element in `Defs.Elements` has `Cast, Bolt, Impact, Burst, Ground, Vortex, Strike, Beam, Wave`;
    - `Beam` has `Body` (a Beam), `Muzzle`, `Line` and `End`;
    - every Vortex has at least one `Floor` child;
    - `Status` has `Burn, Chill, Shock, Crack, Soak, Poison, Daze, DrainWisp, Knock`;
    - `Modifiers` has `Shards, Gravity, Siphon`;
    - no Script anywhere;
    - every emitter has a Texture;
    - every BasePart cannot collide, query or touch;
    - a folder with emitters at its root has `Volume`;
    - the daylight caps and the particle budgets hold.
  - `studio/preview_vfx.luau`: `local ELEMENT, STAGES, KS, CLEAR`. In Edit mode it lays the stages of one element (or a Status or Modifiers set) out on a plate in front of the camera, at each k in `KS`, and re-emits the one-shots every 1.5 s until it is run with `CLEAR = true`. It is for contact sheets.
  - `check_casts.luau` section "vfx:" (run with `python3 tools/run_checks.py <id> "vfx:"`), with four checks:
    - "vfx: bare": with `Spells` and `Modifiers` renamed on the client, every behavior and modifier is cast once and the client logs no error;
    - "vfx: leftovers": every behavior cast twice at three dummies, with Echo, Shards, Lingering and Gravity, leaves `workspace.Effects` at its starting count 12 s later;
    - "vfx: beam wall": a beam cast at a wall ends within 1 stud of the wall's face;
    - "vfx: beam early": `beamEnd` sent before the charge ends leaves no Beam enabled and no beam part 1 s later.

- [ ] **Step 1: Write `check_vfx.luau` and run it on the place as it is.** Expected: problems for every new element, for Beam and Wave of Fire, Frost and Lightning, for Strike of Fire and Frost, for the missing Floor flags, the new statuses and Modifiers.
- [ ] **Step 2: Write the "vfx:" checks and run them.** Expected: "beam wall" FAILS (the client beam passes through walls today); the others may pass on the plain looks.
- [ ] **Step 3: Implement the client side of format v2.** This covers meshes, lights and Tint in `dress`, and the handlers:
  - beam: Body, Muzzle, Line and End. Each frame the beam is cut at the first wall by a ray that mirrors `Exec.Beam`'s ray in `SpellService/Behaviors.luau`.
  - wave: the `Wall` attribute.
  - meteor: Bolt body, Strike at the landing.
  - drop: Strike at k = radius ÷ 4, and a small Impact at k = radius ÷ 5 (the spec's "Strikes at the drops + small Impacts").
  - pool: the Vortex floor, k = radius ÷ 12.
  - shards and gravity: `Modifiers` stages, tinted.
  - siphon: `Modifiers.Siphon` on each wisp.
  - hits: `Status.Knock` at each hit of a knockback element; a `Status.DrainWisp` from each hit to `d.player` for a drain element.

  Every handler keeps its plain look where the stage is missing. Then add `player` to the `hits` payload.
- [ ] **Step 4: Build the old elements' new stages** in `build_vfx.luau`: the Looks table's Beam and Wave for Fire, Frost and Lightning, Strike for Fire and Frost, `Floor` flags on the three Vortex stages, and `Modifiers.Shards`, `Gravity` and `Siphon`. Run it; it returns "Built ReplicatedStorage.SpellsmithVFX: N emitters".
- [ ] **Step 5: Verify.**
  - `check_vfx.luau` with `ONLY = { "Fire", "Frost", "Lightning", "Shards", "Gravity", "Siphon" }` returns "ok: vfx library".
  - `push_src.py` reports 0 differences.
  - "vfx:" reports ALL PASS, and the plain `check_casts` still passes 53/53.
  - A contact sheet from `preview_vfx.luau` at k 0.5, 1 and 2 shows the new stages and the modifier sets.
  - Recordings at real speed in the training ground, by day, show a Fire, a Frost and a Lightning Beam, Wave, Meteor and Rain. Cut frames into `assets/vfx/shots/task2/`.
- [ ] **Step 6: Wiki and commit.**
  - `vfx-library.md`: the format, the new stages.
  - `effects-and-audio.md`: how each behavior draws, and decision entries for the beam's wall cut, Meteor's body (superseding the Strike part of R22), Strike as a one-shot and the hits payload.
  - Log. Lint reports 0 problems. Commit.

### Task 3: Earth and Nature

**Files:**
- Modify: `studio/build_vfx.luau` (Earth and Nature, all nine stages; `Status.Crack`, `Status.Poison`)
- Modify: `wiki/entities/vfx-library.md` (Earth and Nature columns, two status rows), `wiki/concepts/status-effects.md` (what Crack and Poison show), `wiki/log.md`

**Interfaces:**
- Consumes: format v2, the helpers, `check_vfx.luau`, `preview_vfx.luau` and the "vfx:" checks (Task 2); `assets/vfx/casting.md` (Task 1).
- Produces: `Spells.Earth.*`, `Spells.Nature.*`, `Status.Crack`, `Status.Poison`.

- [ ] **Step 1: Run `check_vfx.luau` with `ONLY = { "Earth", "Nature", "Crack", "Poison" }`.** Expected: every stage missing.
- [ ] **Step 2: Build the two elements' stages** to the Looks table, from `casting.md`. Earth's rocks and spikes and Nature's leaves and thorns are meshes where no particle reads as them.
- [ ] **Step 3: Verify.**
  - `check_vfx.luau` with the same `ONLY` returns "ok: vfx library".
  - Contact sheets at k 0.5, 1 and 2 go into `assets/vfx/sheets2/earth.jpg` and `nature.jpg`.
  - Recordings of all ten behaviors for each element, by day in the training ground, then Burst, Vortex and Beam in Mission 1. Cut frames into `assets/vfx/shots/task3/`.
  - Crack and Poison on a slime and on a Guardian-sized stand-in.
  - "vfx: leftovers" still passes.
- [ ] **Step 4: Wiki and commit.**

### Task 4: Water and Wind

As Task 3, for Water and Wind, with `Status.Soak` and `Status.Knock`. Knock is checked on a Wind bolt hitting a slime; Soak on a slime and the stand-in. `ONLY = { "Water", "Wind", "Soak", "Knock" }`; shots in `assets/vfx/shots/task4/`.

### Task 5: Light, Shadow and Arcane

As Task 3, for Light, Shadow and Arcane, with `Status.Daze` and `Status.DrainWisp`. DrainWisp is checked on a Shadow bolt hitting a slime: the wisp reaches the caster. `ONLY = { "Light", "Shadow", "Arcane", "Daze", "DrainWisp" }`; shots in `assets/vfx/shots/task5/`. Then run `check_vfx.luau` with `ONLY = nil`; it must return "ok: vfx library".

### Task 6: The third sound sheet

**Files:**
- Modify: `tools/audio/make_audio.py` (an `SFX3` table; commands `sfx3` and `sheet3`)
- Modify: `tools/audio/build_audio_module.py` (writes `sheet3` and `regions3`, keeping `sheet`, `regions`, `sheet2` and `regions2` as they are in `AudioAssets.luau`)
- Modify (generated): `src/StarterPlayerScripts/Spellsmith/SpellsmithClient/AudioAssets.luau`
- Modify: `SpellEffectsController.luau` (`sfx`, a looping variant, the handlers that play behavior sounds, the start-up preload of sheet 3)
- Modify: `ItemReveal.luau` (the reveal's sound for a rune and for a ready spell)
- Modify: `studio/check_casts.luau` (a section "sound:", marked `alone`)
- Modify: `wiki/concepts/audio.md`, `wiki/concepts/effects-and-audio.md`, `wiki/log.md`

**Interfaces:**
- Produces:
  - **Sheet 3's 38 regions:**
    - `cast_`, `impact_`, `burst_` and `vortex_` for Earth, Wind, Water, Nature, Light, Shadow and Arcane (28);
    - `beam_charge`, `beam_loop`, `meteor_fall`, `rain`, `nova`, `wave`, `orb` and `barrage` (8);
    - `learned_rune` and `learned_spell` (2).
  - **`sfx(name, where, pitch, volume, elementId)` lookup order:** `regions` then `regions3` for `name_<element>`; then `regions`, `regions2` and `regions3` for `name`; then Fire's, re-pitched, as today.
  - **`sfxLoop(name, where, volume)`:** returns a looping Sound over the region (`LoopRegion`, `Looped`), which the caller stops.
  - **Who plays what:**
    - the beam: `beam_charge` at its charge, `beam_loop` from firing to `endBeam`;
    - an orb: `orb`, looped, until `orbEnd`;
    - rain: `rain`, looped, until `rainEnd`;
    - a meteor: `meteor_fall` over its delay;
    - a nova: `nova`; a wave: `wave`;
    - a Barrage cast: `barrage`;
    - the reveal: `learned_rune` for a rune, `learned_spell` for a ready spell.

    Volumes and layering with the element's own sounds are set by ear in the playtest.
  - **check_casts section "sound:":**
    - "sound: sheet": the sheet loads, and its length is at least the last region's end;
    - "sound: plays": casting each new behavior with a new element starts a Sound on sheet 3 whose region is the expected one;
    - "sound: loops": a beam, orb or rain ended early leaves none of its loops playing 0.5 s later.

- [ ] **Step 1: Write the "sound:" checks and run them.** Expected: FAIL (there is no sheet 3).
- [ ] **Step 2: Write the 38 prompts in `SFX3`.** Use the existing style line; the loops are written as seamless loops. Generate them from `assets/audio/` (git-ignored; make a venv with `requests`, `pillow` and `numpy`), then build `sfx_sheet3.wav` and `sheet3.json`.
- [ ] **Step 3: Upload and wire the sheet.**
  - Upload the sheet once with `upload_audio.py`. The creator user id is `game.CreatorId` of the Spellsmith place, read in Studio. Roblox limits monthly audio uploads; checkpoint 3 rebuilds this sheet once more, with the ten signature sounds.
  - Run `build_audio_module.py`.
  - Wire `sfx`, `sfxLoop` and the handlers.
  - Run `push_src.py`.
- [ ] **Step 4: Verify.** "sound:" reports ALL PASS; the plain `check_casts` passes; the server log is clean.
- [ ] **Step 5: Wiki and commit.** `audio.md` covers sheet 3: its asset, regions, prompts in short, and who plays what.

### Task 7: Final playtest, wiki, the owner's reel

**Files:**
- Modify: the wiki pages above as needed, `wiki/concepts/open-questions.md`, `wiki/index.md` if a page is added, `wiki/log.md`
- Add (untracked until now): `docs/superpowers/plans/2026-12-09-spells-market-effects-and-sounds.md`

- [ ] **Step 1: Run the whole set of checks.**
  - `check_vfx.luau` (all) → "ok: vfx library".
  - `check_spells.luau` → "ok: 1010 spells".
  - In a playtest with saving off:
    - the plain `check_casts` passes;
    - "vfx:", "sound:", "mission", "tutorial:", "forge:" and "hud:" each report ALL PASS;
    - the server log is clean.
  - `push_src.py --check` reports 0 differences. Lint reports 0 problems.
- [ ] **Step 2: Record the owner's reel.** One recording per element (all ten behaviors, by day), cut to frames and kept in `assets/vfx/review/`. The report lists them, with what was and was not looked at.
- [ ] **Step 3: Wiki.**
  - The decisions of this checkpoint are dated 2026-12-09.
  - `open-questions.md` drops what is settled and adds what is not verified: phones, other players, frame rate, and sounds nobody has listened to.
  - Log entry.
- [ ] **Step 4: Commit** "wip(spells-market-effects): task 7 …" with the plan file. The squash into one commit comes after the final review.
