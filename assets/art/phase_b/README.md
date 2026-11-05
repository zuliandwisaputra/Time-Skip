# Modern City — original Phase B assets

Created with OpenAI image generation for the user's approved Modern City concept
direction in November 2026. The concept board is a reference, not a shipped scene
or sprite. These are original generated game textures/atlases, not an imported
stock pack. This provenance note does not assert an external stock license or
exclusive rights. No character artwork was regenerated or replaced.

| Asset | Source | Runtime role |
| --- | --- | --- |
| `city_props.png` | 1536×1024 RGBA, 4×2 | glass building, cafe building, planter tree, streetlight/traffic light, billboard, pedestrian bridge, excavator/crane, bench/railing |
| `city_hazards.png` | 1536×1024 RGBA, 4×2 | cargo car, bus, barrier, cones, material pallet, tyres, overhead beam, road sign |
| `city_skyline.png` | 1536×1024 RGB | atmospheric skyline; decoded at width 1024 |
| `asphalt.png` | 1254×1254 RGB | repeating surface material; decoded at 768×768 |

Compressed PNG total: 9,794,115 bytes (~9.34 MiB). Runtime image budget roughly
16.9 MiB RGBA for the city, about 40.9 MiB combined with the four Phase A images.
This excludes CPU/GPU copies, renderer overhead and transient decoding buffers;
it is not an Android memory measurement.

`ModernCityArt` decodes once before the gameplay scene loads and shares atlases
through every portal/rewind/restart. Sprite bounds are measured once from alpha.
Original PNGs are retained; atlas source rectangles are sampled during rendering.
Texture decode downscaling is a runtime memory optimization, not a source rewrite.

The track is a 64-strip mesh with moving UVs; the skyline is only a distant layer.
Buildings and street props are independent sprites ordered by depth. Scenery has
three fixed Flame layers, stable cyclic IDs, bounded draw counts and no endless
allocation of scenery Components. Collision models stay independent of artwork.

The overhead gantry's textured beam is sampled separately so its lower edge
matches the 0.8-unit slide clearance. Its supports remain on the ground during
movement. Vehicle/blocker height is 1.6–1.8 world units, above the existing jump
apex but less stretched than the old four-unit blocker. Material crates use
stacked sprites; dynamic versions reuse the same atlas as static obstacles.

Production limitations: sprites have baked lighting and generated alpha edges;
views are fixed rather than a rigged 3D vehicle. Bus/car wheels have no separate
spin atlas. Street assets repeat, and the construction vehicle reuses a combined
crane/excavator sprite. Some silhouettes still need dedicated production geometry
and renderer profiling on phones. No external asset licensing claim is implied.
