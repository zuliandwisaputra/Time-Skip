"""Generates the tileable ground textures used beside the running road.

Deterministic (fixed seeds) so the committed PNGs can be rebuilt exactly:
    python3 tools/build_world_textures.py
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'art', 'world')
N = 512


def periodic_noise(rng, size, falloff, lo=0, hi=None):
    """Tileable fractal noise produced by shaping white noise in frequency space."""
    white = rng.standard_normal((size, size))
    f = np.fft.fftfreq(size)[:, None] ** 2 + np.fft.fftfreq(size)[None, :] ** 2
    f = np.sqrt(f) * size
    shape = 1.0 / np.maximum(f, 1.0) ** falloff
    if hi is not None:
        shape *= (f <= hi)
    shape *= (f >= lo)
    out = np.real(np.fft.ifft2(np.fft.fft2(white) * shape))
    out -= out.min()
    return out / max(out.max(), 1e-9)


def tiled_draw(size, scale, painter):
    """Draws shapes on a 3x3 wrapped canvas so the centre tile is seamless."""
    big = Image.new('RGBA', (size * scale * 3, size * scale * 3), (0, 0, 0, 0))
    draw = ImageDraw.Draw(big)
    for ox in (-1, 0, 1):
        for oy in (-1, 0, 1):
            painter(draw, (ox + 1) * size * scale, (oy + 1) * size * scale)
    tile = big.crop((size * scale, size * scale, 2 * size * scale, 2 * size * scale))
    return tile.resize((size, size), Image.LANCZOS)


def lerp(a, b, t):
    return a + (b - a) * t[..., None]


def jungle():
    rng = np.random.default_rng(11)
    low = periodic_noise(rng, N, 1.6, hi=12)
    mid = periodic_noise(rng, N, 1.0, lo=8, hi=80)
    fine = periodic_noise(rng, N, 0.3, lo=60)
    moss = np.array([92, 140, 52], float)
    deep = np.array([38, 74, 34], float)
    soil = np.array([96, 78, 46], float)
    base = lerp(deep, moss, np.clip(low * 1.3 - .1, 0, 1))
    base = lerp(base, soil, np.clip((mid - .62) * 3.2, 0, 1) * .55)
    base *= (0.82 + fine[..., None] * .36)
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).convert('RGBA')
    leaf_rng = np.random.default_rng(5)
    leaves = [(leaf_rng.uniform(0, N), leaf_rng.uniform(0, N), leaf_rng.uniform(0, math.pi),
               leaf_rng.uniform(5, 13), leaf_rng.integers(0, 4)) for _ in range(420)]
    palette = [(120, 170, 60, 230), (70, 118, 44, 235), (150, 160, 70, 220), (104, 82, 46, 210)]

    def paint_leaves(draw, ox, oy):
        s = 3
        for x, y, a, r, c in leaves:
            cx, cy = ox + x * s, oy + y * s
            pts = []
            for k in range(12):
                t = k / 12 * 2 * math.pi
                px, py = math.cos(t) * r * s, math.sin(t) * r * s * .38
                pts.append((cx + px * math.cos(a) - py * math.sin(a), cy + px * math.sin(a) + py * math.cos(a)))
            draw.polygon(pts, fill=palette[c])
    img.alpha_composite(tiled_draw(N, 3, paint_leaves))
    blade_rng = np.random.default_rng(9)
    blades = [(blade_rng.uniform(0, N), blade_rng.uniform(0, N), blade_rng.uniform(-.6, .6),
               blade_rng.uniform(6, 16)) for _ in range(1500)]

    def paint_blades(draw, ox, oy):
        s = 3
        for x, y, a, l in blades:
            x0, y0 = ox + x * s, oy + y * s
            draw.line([(x0, y0), (x0 + math.sin(a) * l * s, y0 - math.cos(a) * l * s)],
                      fill=(150, 200, 80, 120), width=s)
    img.alpha_composite(tiled_draw(N, 3, paint_blades))
    return img.convert('RGB').filter(ImageFilter.UnsharpMask(1.2, 40, 2))


def city():
    rng = np.random.default_rng(21)
    slabs = 4
    cell = N // slabs
    fine = periodic_noise(rng, N, 0.2, lo=40)
    stain = periodic_noise(rng, N, 1.5, hi=10)
    tone = rng.uniform(.9, 1.06, (slabs, slabs))
    base_color = np.array([196, 192, 182], float)
    yy, xx = np.mgrid[0:N, 0:N]
    t = tone[(yy // cell) % slabs, (xx // cell) % slabs]
    img = base_color * t[..., None] * (0.9 + fine[..., None] * .2)
    img *= (1 - np.clip(stain - .6, 0, 1)[..., None] * .18)
    gx, gy = xx % cell, yy % cell
    grout = (np.minimum(gx, cell - 1 - gx) < 3) | (np.minimum(gy, cell - 1 - gy) < 3)
    bevel = (np.minimum(gx, cell - 1 - gx) < 7) | (np.minimum(gy, cell - 1 - gy) < 7)
    img[bevel & ~grout] *= .94
    img[grout] = np.array([118, 116, 112]) * (0.9 + fine[grout][..., None] * .2)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.6))


def cyber():
    rng = np.random.default_rng(31)
    fine = periodic_noise(rng, N, 0.2, lo=40)
    brushed = periodic_noise(rng, N, 0.8, lo=4)
    yy, xx = np.mgrid[0:N, 0:N]
    cell = N // 2
    base = np.array([58, 70, 104], float)
    img = base * (0.88 + fine[..., None] * .16 + brushed[..., None] * .1)
    gx, gy = xx % cell, yy % cell
    seam = (np.minimum(gx, cell - 1 - gx) < 3) | (np.minimum(gy, cell - 1 - gy) < 3)
    inner = (np.abs(gx - cell / 2) < 2) & (np.abs(gy - cell / 2) > cell * .18)
    img[seam] = [24, 30, 48]
    img[inner] = [86, 214, 238]
    glow = Image.fromarray(np.where((seam | inner)[..., None], img, 0).astype(np.uint8))
    out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
    halo = glow.filter(ImageFilter.GaussianBlur(4))
    return Image.fromarray(np.clip(np.array(out, float) + np.array(halo, float) * .35, 0, 255).astype(np.uint8))


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    jungle().save(os.path.join(OUT, 'ground_jungle.png'), optimize=True)
    city().save(os.path.join(OUT, 'ground_city.png'), optimize=True)
    cyber().save(os.path.join(OUT, 'ground_cyber.png'), optimize=True)
    print('wrote', sorted(os.listdir(OUT)))
