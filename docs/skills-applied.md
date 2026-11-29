# Gamedev agent skills applied to Time Skip

Skills from [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills)
(commit `c6ca6c4`), installed into the Claude Code session on 2026-11-28.

## Routing

Following the `router` skill: Time Skip runs on Flutter + Flame, which has no catalog engine
skill, so it takes the router's custom-engine path (`references/custom-engines.md`): keep the
existing engine and bind each discipline's concepts to verified project APIs. No genre skill
covers endless runners; no genre was loaded. Disciplines loaded:

| Skill | Why | Where it landed |
| --- | --- | --- |
| `create-game-assets` | Four runners (NOVA, ZERO, REX, ASTRA) still used placeholder vector robots | Art brief, manifest, derived art, QA |
| `game-feel` | Time Shift, portals and rewinds had sound and haptics but no camera response | Trauma shake tiers, impact flash |
| `game-ui-ux` | HUD audit for phones | Era label contrast |
| `performance-optimization` | New world rendering needed a measured budget | Vignette fill cost |

## create-game-assets

- Brief: [`docs/art-direction-characters.md`](art-direction-characters.md), from the skill's
  `assets/art-direction-brief.md` template.
- Manifest: [`docs/character-asset-manifest.json`](character-asset-manifest.json), from the
  skill's `assets/asset-manifest.json` template, with provenance per asset.
- Production path: no image-generation tool was available, so the skill's "edit the original"
  path applies. `tools/build_character_skins.py` recolours each material of the approved
  Julian/Salsa seeds through a three-stop gradient that keeps the seed's luminance, so all 17
  poses keep identical silhouette, proportions, baseline and alpha. Faces in the menu poses are
  protected by measured boxes so eyes, brows and lips keep their painted colours.
- Checks: `scripts/asset_report.py --require-alpha --expect-size` exit 0 for all five atlases;
  `scripts/build_preview_sheet.py` contact sheet reviewed; native-scale in-game captures in
  [`docs/showcase/characters/`](showcase/characters/).
- Runtime: only the selected runner's motion atlas is decoded (`CharacterArt.loadMotion`,
  ~7 MB decoded), the four menu poses share one 1252×313 atlas.
- Limit: these are recolours, so the new runners share their seed's hairstyle and outfit cut.
  New silhouettes need a generation pass from an approved seed.

## game-feel

- `CameraRig` gained trauma-based shake: trauma² × strength, summed sines at unrelated rates,
  decay 1.6/s, snapped to rest at zero, camera offset only (never the runner or colliders).
- Tiers: small (0.14) power-up and a fraction on landing; medium (0.38) Time Shift and Rewind;
  large (0.75) portal entry; game over gets a single 380 ms red impact flash (under the
  three-flashes-per-second limit).
- Reduce camera motion in Settings sets shake to zero.
- Hit-stop was not added: the only impact ends the run, and scaling simulation time would break
  the deterministic run replays the tests rely on.
- Check: `test/game/world_presentation_test.dart` fires two events 30 ms apart and asserts the
  trauma stacks, settles to exactly 0 within 1/decay seconds and is ignored with reduced motion.

## game-ui-ux

- The HUD is already event-driven (`ValueListenableBuilder`) inside `SafeArea`.
- The era label sat as 12 px white text straight on the road. On Modern City pavement its
  contrast fell below the 4.5:1 minimum. It now has a dark pill backing at 13 px: worst-case
  contrast 8.7:1.

## performance-optimization

Measured with a profile Linux build on Impeller (OpenGL ES through lavapipe), fixed seed,
reactive bot, 20 s per era after a warm-up. UI/build thread p95 is about 3 ms, far inside the
16.67 ms budget. Raster runs on a CPU rasterizer here, so absolute raster numbers do not predict
a phone GPU; they were used to rank costs.

| Experiment | Raster avg (prehistoric / modern / cyber) |
| --- | --- |
| Baseline | 57.9 / 48.8 / 49.0 ms |
| Without fog `saveLayer`s | 57.9 / 50.9 / 51.1 ms (no gain; kept) |
| Without scenery | 45.8 / 42.1 / 43.4 ms |
| Without screen effects | 45.3 / 37.7 / 37.5 ms |
| **Vignette drawn only on its visible ring** | **46.4 / 39.5 / 39.8 ms** |

The full-screen radial-gradient vignette was the single largest cost, although its inner 55 %
is transparent. Filling only the visible ring (even-odd path) keeps the image identical and
cuts raster time by about 19 %. FPS, thermal and battery still need a check on a real phone.
