# Phase A artwork

Original generated artwork created with OpenAI image generation for the approved
Time Skip Julian / Salsa / Prehistoric direction, November 2026. The user-supplied
concept boards are visual references, not shipped backgrounds or source sprites.
No third-party stock asset pack, font, or 3D model is bundled here. This note
records provenance; it does not purport to grant an external stock license or
certify exclusive rights. Keep this record with exported assets.

| File | Pixels | Layout / role |
| --- | --- | --- |
| `runners.png` | 1254×1254 RGBA | 4×4 atlas: Julian frames 0–7; Salsa 8–15 |
| `prehistoric_props.png` | 1536×1024 RGBA | 4×2: tree, palm, rock, log, fern, pillar, arch, crystal |
| `dirt.png` | 1254×1254 RGB | Repeating UV material; independent of track geometry |
| `prehistoric_distance.png` | 1536×1024 RGB | Sky, cliffs/waterfalls, volcano and distant wildlife; no road/UI |

Per-character frames: four running poses, idle, jump, slide, front menu pose.
Lane lean is procedural; Boost/Shift use sprite echoes with the existing FX;
Rewind reverses the running cycle with existing rewind feedback. Jump/slide body
poses remain visible during powers. These are generated sprite poses, **not a
rigged 3D animation or a production-quality motion capture cycle**.

`PhaseAArt` decodes four images once, computes alpha bounds once, and shares the
atlases between menu and gameplay. Atlas rectangles are selected at runtime;
PNG source files are not programmatically cropped or painted. Characters retain
aspect ratio and a bottom-center anchor; slide artwork fits the shorter body.
Props are tightly bounded; obstacle artwork is composed to explain the unchanged
world-space collider. Decorative palms are outside the playable silhouettes.

Total compressed PNG size: 8,259,856 bytes (~7.88 MiB). Four decoded RGBA textures:
25,163,040 bytes (~24.0 MiB), excluding CPU copies, renderer/GPU overhead and
transient decode/alpha inspection buffers. This is a calculated texture budget,
not a measured device memory profile. Scenery uses three existing fixed Flame
layers and a bounded draw count; no image decode or pixel scan occurs per frame.

Production replacement specification:
- Source: consistent Julian/Salsa rig, matched lighting and rear camera; retain
  outfits, hair, watch, proportions and ground pivot from approved references.
- Export run 12–16 frames; jump 6–8; slide 4–6; lane lean 3–4 per side; dedicated
  Boost/Rewind/Shift poses as needed. Start at 256×384 or 384×512 RGBA per frame.
- Deliver padded/extruded atlases plus explicit bounds/pivot/frame timing JSON;
  atlas dimensions ideally <=2048 on the intended low-end device tier.
- Separate ground shadow and effects; verify temporal continuity and transparent
  edges on light and dark backgrounds. Current generated atlas has limited pose
  continuity and residual edge tint; no claim of final animation quality.
- Replace repeated rock tower with a deliberately modeled tall blocker that
  matches a 1.45-unit footprint and 4-unit collision height; use distinct low
  fallen log and overhead branch silhouettes for jump and slide.
- Additional lava, giant plant, dinosaur footprint/moving dinosaur, warning and
  falling rock assets belong to later hazard work; they are not present here.
