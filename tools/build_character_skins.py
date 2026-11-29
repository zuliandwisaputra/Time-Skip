"""Builds the NOVA, ZERO, REX and ASTRA runner art from the Julian and Salsa seeds.

Follows the create-game-assets workflow (awesome-gamedev-agent-skills): a controlled edit
of approved seeds, so pose, proportions, shading and alpha stay identical and only the
material colours change. Each material (hair, skin, jacket, panels, emblem, trousers, shoe
accent) is isolated by colour and position, then remapped through a gradient that keeps
the seed's luminance, so folds, rim light and shadows survive the recolour.

    python3 tools/build_character_skins.py

Outputs:
  assets/art/characters/<id>_motion.png   6x3 cells of 313 px, same layout as runner_motion
  assets/art/characters/fronts.png        4x1 cells: nova, zero, rex, astra menu poses
"""
import os

import numpy as np
from PIL import Image, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), '..')
MOTION = os.path.join(ROOT, 'assets', 'art', 'world', 'runner_motion.png')
SEED_FRONTS = os.path.join(ROOT, 'assets', 'art', 'phase_a', 'runners.png')
OUT = os.path.join(ROOT, 'assets', 'art', 'characters')
CELL = 313
COLS, ROWS = 6, 3
FRAMES = 17


def hexrgb(value):
    value = value.lstrip('#')
    return np.array([int(value[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


# Gradient stops per material: shadow -> mid -> highlight. None keeps the seed colour.
SKINS = {
    'nova': {
        'seed': 'salsa',
        'hair': ('#4E5F86', '#A9BCE0', '#EEF4FF'),
        'jacket': ('#0E1534', '#1F2D63', '#4A5FA6'),
        'panel': ('#0A6E86', '#2FD2EE', '#C9FBFF'),
        'emblem': ('#3FC6E8', '#BFF6FF', '#FFFFFF'),
        'pants': ('#0D1428', '#25365E', '#4E6596'),
        'shoe': ('#0A6E86', '#2FD2EE', '#C9FBFF'),
    },
    'zero': {
        'seed': 'kai',
        'hair': ('#0B0912', '#2A2240', '#6A55A8'),
        'jacket': ('#101016', '#2A2A35', '#55556A'),
        'panel': ('#2E1A6B', '#7A55E6', '#C9B6FF'),
        'emblem': ('#8C78E6', '#D6C9FF', '#FFFFFF'),
        'pants': ('#08080C', '#16161E', '#34343F'),
        'shoe': ('#2E1A6B', '#7A55E6', '#C9B6FF'),
    },
    'rex': {
        'seed': 'kai',
        'hair': ('#4A0F0A', '#C2361C', '#FF9A4A'),
        'jacket': ('#8A6E4A', '#D9C49A', '#FFF4DC'),
        'panel': ('#6E1E08', '#D2501C', '#FFA060'),
        'emblem': ('#B8650E', '#FFC23A', '#FFF2B0'),
        'pants': ('#1E2010', '#3E4222', '#6E7244'),
        'shoe': ('#6E1E08', '#D2501C', '#FFA060'),
    },
    'astra': {
        'seed': 'salsa',
        'hair': ('#6A4210', '#D9A441', '#FFE9A8'),
        'jacket': ('#A79C86', '#EFE8D8', '#FFFFFF'),
        'panel': ('#7A520E', '#E2AE38', '#FFE79A'),
        'emblem': ('#E2B648', '#FFF1C2', '#FFFFFF'),
        'pants': ('#8C8470', '#D2CAB4', '#FAF6EA'),
        'shoe': ('#7A520E', '#E2AE38', '#FFE79A'),
    },
}


# (left, top, right, bottom) in seed front-cell pixels: eyes+brows, whole face.
FACE_BOXES = {
    'kai': ((137, 29, 175, 41), (134, 26, 178, 58)),
    'salsa': ((141, 40, 184, 54), (138, 37, 186, 69)),
}


def to_hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    h = np.zeros_like(mx)
    m = d > 1e-6
    rr = (mx == r) & m
    gg = (mx == g) & m & ~rr
    bb = m & ~rr & ~gg
    h[rr] = ((g - b)[rr] / d[rr]) % 6
    h[gg] = ((b - r)[gg] / d[gg]) + 2
    h[bb] = ((r - g)[bb] / d[bb]) + 4
    s = np.where(mx > 0, d / np.maximum(mx, 1e-6), 0)
    return h * 60, s, mx


def luminance(rgb):
    return rgb[..., 0] * .2126 + rgb[..., 1] * .7152 + rgb[..., 2] * .0722


def materials(rgba, seed, front=False):
    """Soft masks per material for one cell, using colour plus position on the body."""
    rgb, alpha = rgba[..., :3], rgba[..., 3]
    h, s, v = to_hsv(rgb)
    solid = alpha > .05
    rows = np.where((alpha > .5).any(axis=1))[0]
    top, bottom = (rows.min(), rows.max()) if len(rows) else (0, CELL - 1)
    height = max(bottom - top, 1)
    y = np.arange(CELL)[:, None].repeat(CELL, 1)
    warm = ((h < 48) | (h > 348)) & (s > .2)
    head_band = y < top + (115 if seed == 'salsa' else 74)
    hair = warm & head_band & (v < .64) & solid
    if seed == 'salsa':
        # The ponytail swings below the head; it is darker than skin everywhere.
        hair |= warm & (v < .5) & (s > .35) & (y < top + height * .55) & solid
    skin = warm & ~hair & solid
    feet = y > top + height * .86
    if seed == 'kai':
        panel = (h > 195) & (h < 265) & (s > .22) & solid
        emblem = (h > 34) & (h < 72) & (s > .35) & (v > .4) & solid
    else:
        panel = (h > 280) & (h < 349) & (s > .22) & solid
        emblem = (h > 160) & (h < 205) & (s > .25) & solid
    neutral = (s < .24) & solid & ~warm
    pants = neutral & (v < .4)
    jacket = neutral & (v >= .4) & ~feet
    shoe = (panel | emblem) & feet
    panel &= ~feet
    emblem &= ~feet
    masks = {
        'hair': hair, 'skin': skin, 'panel': panel, 'emblem': emblem,
        'pants': pants, 'jacket': jacket, 'shoe': shoe,
    }
    if front:
        # Menu poses face the camera. Keep the painted eyes, lids and brows, and stop
        # fabric ramps from reaching the face (eye whites and teeth are neutral too).
        # Boxes are measured on the seed cells (see the face grid in the brief).
        x = np.arange(CELL)[None, :].repeat(CELL, 0)
        features, face = FACE_BOXES[seed]
        keep = (y >= features[1]) & (y <= features[3]) & (x >= features[0]) & (x <= features[2])
        skin_box = (y >= face[1]) & (y <= face[3]) & (x >= face[0]) & (x <= face[2])
        for name in ('jacket', 'pants', 'panel', 'emblem', 'shoe'):
            masks[name] = masks[name] & ~skin_box
        masks['hair'] = masks['hair'] & ~keep
    out = {}
    for name, mask in masks.items():
        img = Image.fromarray((mask * 255).astype(np.uint8))
        out[name] = np.array(img.filter(ImageFilter.GaussianBlur(.7)), np.float32) / 255
    return out


def ramp(lum, stops):
    """Three-stop gradient map: luminance 0..1 -> shadow, mid, highlight."""
    a, b, c = (hexrgb(x) for x in stops)
    t = np.clip(lum, 0, 1)[..., None]
    low = a + (b - a) * np.clip(t * 2, 0, 1)
    high = b + (c - b) * np.clip(t * 2 - 1, 0, 1)
    return np.where(t < .5, low, high)


def recolour(rgba, seed, skin, front=False):
    rgb = rgba[..., :3].copy()
    lum = luminance(rgb)
    masks = materials(rgba, seed, front)
    for name, mask in masks.items():
        stops = skin.get(name)
        if stops is None:
            continue
        region = mask > .5
        if region.sum() < 4:
            continue
        lo, hi = np.percentile(lum[region], [3, 97])
        norm = (lum - lo) / max(hi - lo, 1e-3)
        coloured = ramp(norm, stops)
        rgb = rgb * (1 - mask[..., None]) + coloured * mask[..., None]
    return np.dstack([np.clip(rgb, 0, 1), rgba[..., 3]])


def seed_cells(seed):
    atlas = np.array(Image.open(MOTION).convert('RGBA'), np.float32) / 255
    base_row = 0 if seed == 'kai' else ROWS
    cells = []
    for index in range(FRAMES):
        row, col = base_row + index // COLS, index % COLS
        cells.append(atlas[row * CELL:(row + 1) * CELL, col * CELL:(col + 1) * CELL])
    return cells


def seed_front(seed):
    atlas = np.array(Image.open(SEED_FRONTS).convert('RGBA'), np.float32) / 255
    pitch = atlas.shape[1] / 4
    index = 7 if seed == 'kai' else 15
    x0, y0 = int(round((index % 4) * pitch)), int(round((index // 4) * pitch))
    return atlas[y0:y0 + CELL, x0:x0 + CELL]


def save(array, path):
    Image.fromarray((np.clip(array, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA').save(
        path, optimize=True)


def main():
    os.makedirs(OUT, exist_ok=True)
    fronts = np.zeros((CELL, CELL * len(SKINS), 4), np.float32)
    for slot, (name, skin) in enumerate(SKINS.items()):
        atlas = np.zeros((CELL * ROWS, CELL * COLS, 4), np.float32)
        for index, cell in enumerate(seed_cells(skin['seed'])):
            row, col = index // COLS, index % COLS
            atlas[row * CELL:(row + 1) * CELL, col * CELL:(col + 1) * CELL] = recolour(
                cell, skin['seed'], skin)
        save(atlas, os.path.join(OUT, f'{name}_motion.png'))
        fronts[:, slot * CELL:(slot + 1) * CELL] = recolour(
            seed_front(skin['seed']), skin['seed'], skin, front=True)
        print('wrote', name)
    save(fronts, os.path.join(OUT, 'fronts.png'))
    print('wrote fronts')


if __name__ == '__main__':
    main()
