# Art direction brief: Time Skip runner family

Written with the `create-game-assets` skill (awesome-gamedev-agent-skills). It covers the
six playable runners. Julian and Salsa are the approved seeds; NOVA, ZERO, REX and ASTRA are
a family derived from them.

## Game frame

- Player fantasy: a young time runner who carries a Chrono Device through three eras.
- Core verbs: run, change lane, jump, slide, Time Shift.
- Engine and renderer: Flutter 3.47 + Flame 1.38, Impeller on Android (Skia in tests).
- Target platforms: Android phones, portrait.
- Camera/view/facing: third-person chase camera behind the runner; gameplay frames show the
  back, menus show the front.
- Native viewport and common display scale: 390×844 logical px at 2.75–3× device pixel ratio.
- Typical asset size on screen: an upright runner is ~120 logical px tall (~330–360 device px).

## Visual system

- Shape language: rounded, chunky, stylised 3D render; soft volumes, big hands and shoes.
- Silhouette priorities: head and hair mass first, then the jacket's hood and sleeves, then the
  shoes. Every variant keeps the seed silhouette so collision reads identically.
- Value structure: a light jacket or a dark jacket against mid-value roads; hair is the darkest
  or the brightest mass so the runner separates from the road in every era.
- Palette roles (per runner): hair, skin, jacket body, jacket panels, emblem/glow, trousers,
  shoe accent. Exact swatches live in `tools/build_character_skins.py` (`SKINS`).
- Materials and surface cues: matte fabric, slightly glossy trims, emissive emblem on the back.
- Edge/line treatment: no outline; anti-aliased alpha edges bled from the opaque core.
- Lighting direction and contrast: key light from the upper left, soft fill; the in-game
  ambient tint per era is applied at runtime, never baked into the art.
- Detail density and focal hierarchy: the emblem on the back and the hair are the focal points
  from the chase camera.
- Motion character: energetic sprint; identity must not drift between frames.
- Explicit exclusions: text, logos, outlines, baked shadows, baked backgrounds.

## The four new runners

| ID | Seed | Description in game | Identity |
| --- | --- | --- | --- |
| `nova` | Salsa | A spark beyond the horizon. | Ice-silver hair, deep navy jacket with cyan circuit panels, white-cyan glow. |
| `zero` | Julian | Leave a trace between timelines. | Jet-black hair with a violet sheen, charcoal jacket, violet panels, lavender emblem. |
| `rex` | Julian | Run with the fire of the past. | Flame-red hair, sand jacket, burnt-orange panels, ember-gold emblem, olive cargo pants. |
| `astra` | Salsa | Follow the light of tomorrow. | Golden-blonde hair, pearl jacket, gold panels, starlight emblem, cream trousers. |

## Technical contract

- Asset dimensions/aspect: 313×313 cells, the same cells as the seed atlas.
- Alpha/background: straight RGBA, real alpha, no matte colour in the transparent area.
- Grid/tile/frame size: motion atlas 6×3 cells (17 frames: 12 run, idle, rise, tuck, fall,
  slide); front atlas 4×1 cells (one menu pose per new runner).
- Anchor/pivot/baseline: unchanged from the seed: bottom-centre, ground line at y = 306
  (slide 287 / 291).
- Filtering/mipmaps/compression: linear filtering with mipmaps (FilterQuality.medium), PNG.
- Color space: sRGB colour textures.
- Texture budget: one motion atlas (1878×939, ~7 MB decoded) is loaded only for the selected
  runner; the 4-pose front atlas (1252×313, ~1.6 MB) is shared by the menus.
- Naming and folders: `assets/art/characters/<id>_motion.png`, `assets/art/characters/fronts.png`,
  manifest in `docs/character-asset-manifest.json`.

## Visual target

- Approved seed/reference paths: `assets/art/world/runner_motion.png` (gameplay),
  `assets/art/phase_a/runners.png` cells 7 and 15 (menu poses).
- Production path: no image-generation tool was available in this environment, so following
  the skill ("Existing asset needs a controlled change: edit the original"), each runner is a
  controlled material edit of its seed: per-material gradient maps that keep the seed's shading,
  proportions, pose and alpha. Silhouettes are therefore shared with the seed; new hairstyles or
  outfits would need a new generation pass from an approved seed.
- Native-scale gameplay capture: `docs/showcase/characters/` (in-game, 390×844 at 3×).
- Approval owner/date: delegated by the user ("rombak semua juga tidak papa asalkan mengikuti
  panduan skill"), decision recorded 2026-11-28; final sign-off is the user's on-device check.
