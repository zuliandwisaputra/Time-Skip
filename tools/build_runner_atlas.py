"""Builds assets/art/world/runner_motion.png from assets/art/phase_a/runners.png.

The source atlas has four running poses, a back idle, a jump tuck and a slide per
character. Gameplay needs a denser, evenly spaced cycle, so this tool:
  * orders the poses into a 12-frame stride (left half + mirrored right half),
  * synthesises in-betweens with dense optical flow between neighbouring poses,
  * synthesises rise/fall poses between idle and tuck,
  * removes the faint coloured halo left around the cut-outs.
Every frame keeps the source cell coordinates, so all poses share one scale.

    pip install opencv-python-headless numpy pillow
    python3 tools/build_runner_atlas.py
Prints the per-frame ground lines used by lib/features/game/rendering/runner_motion_art.dart.
"""
import os

import cv2
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..')
SRC = os.path.join(ROOT, 'assets', 'art', 'phase_a', 'runners.png')
OUT = os.path.join(ROOT, 'assets', 'art', 'world', 'runner_motion.png')
CELL = 313
COLS, ROWS_PER_CHARACTER = 6, 3
FRAMES = 17  # 12 run, idle, rise, tuck, fall, slide

src = np.array(Image.open(SRC).convert('RGBA')).astype(np.float32) / 255
pitch = src.shape[1] / 4
grid_y, grid_x = np.mgrid[0:CELL, 0:CELL]
flow_engine = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)


def cell(index):
    x0 = int(round((index % 4) * pitch))
    y0 = int(round((index // 4) * pitch))
    straight = src[y0:y0 + CELL, x0:x0 + CELL].copy()
    straight[..., :3] *= straight[..., 3:4]  # premultiply
    return straight


def luminance(premultiplied):
    composite = premultiplied[..., :3] + .5 * (1 - premultiplied[..., 3:4])
    return (cv2.cvtColor(composite, cv2.COLOR_RGB2GRAY) * 255).astype(np.uint8)


def warp(image, flow, t):
    map_x = (grid_x + flow[..., 0] * t).astype(np.float32)
    map_y = (grid_y + flow[..., 1] * t).astype(np.float32)
    return cv2.remap(image, map_x, map_y, cv2.INTER_LINEAR,
                     borderMode=cv2.BORDER_CONSTANT, borderValue=0)


def toward(a, b, t):
    """Warps pose `a` a fraction `t` of the way to pose `b`.

    A one-sided warp keeps a single, solid silhouette; cross-dissolving both
    warped poses leaves translucent double limbs.
    """
    flow = flow_engine.calc(luminance(b), luminance(a), None)
    return warp(a, flow, t)


def mirror(frame):
    return frame[:, ::-1].copy()


def clean(premultiplied):
    """Hard-ish alpha edge and halo-free colour bleeding from the opaque core."""
    alpha = premultiplied[..., 3]
    color = premultiplied[..., :3] / np.maximum(alpha[..., None], 1e-4)
    alpha = np.clip((alpha - .16) / .74, 0, 1)
    alpha = alpha * alpha * (3 - 2 * alpha)
    core = (alpha > .92).astype(np.float32)
    weights = cv2.GaussianBlur(core, (0, 0), 3)
    bled = cv2.GaussianBlur(color * core[..., None], (0, 0), 3) / np.maximum(weights[..., None], 1e-4)
    edge = np.clip((.92 - alpha) / .92, 0, 1)[..., None] * (weights[..., None] > 1e-3)
    color = color * (1 - edge) + bled * edge
    out = np.dstack([np.clip(color, 0, 1), alpha])
    out[alpha <= 0] = 0
    return out


def character_frames(base):
    run = [cell(base + i) for i in range(4)]
    idle, tuck, slide = cell(base + 4), cell(base + 5), cell(base + 6)
    half = [run[1], toward(run[1], run[0], .5), run[0],
            toward(run[0], run[2], .5), run[2], toward(mirror(run[1]), run[2], .5)]
    cycle = half + [mirror(frame) for frame in half]
    return cycle + [idle, toward(tuck, idle, .45), tuck, toward(tuck, idle, .25), slide]


def main():
    atlas = np.zeros((CELL * ROWS_PER_CHARACTER * 2, CELL * COLS, 4), np.float32)
    ground = []
    for character, base in enumerate((0, 8)):
        lines = []
        for index, frame in enumerate(character_frames(base)):
            frame = clean(frame)
            row = character * ROWS_PER_CHARACTER + index // COLS
            col = index % COLS
            atlas[row * CELL:(row + 1) * CELL, col * CELL:(col + 1) * CELL] = frame
            rows = np.where(frame[..., 3].max(axis=1) > .5)[0]
            lines.append(int(rows.max()) + 1 if len(rows) else CELL)
        ground.append(lines)
    image = Image.fromarray((atlas * 255 + .5).astype(np.uint8), 'RGBA')
    image.save(OUT, optimize=True)
    print('wrote', OUT, image.size)
    for name, lines in zip(('julian', 'salsa'), ground):
        print(name, lines)


if __name__ == '__main__':
    main()
