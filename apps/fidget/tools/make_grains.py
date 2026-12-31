"""Makes assets/sand/grains.png: a tile of loose sand seen from above.

Red and green: which way each grain's surface leans. Blue: light reaching it
(dark in the gaps). Alpha: its tone, from dark mineral to clear quartz.
Run again only to change the sand: python tools/make_grains.py (needs numpy, cv2).
"""
import os

import cv2
import numpy as np

SIZE, FINE = 384, 2
PER_MM = 12.0  # pixels of the finished tile
rng = np.random.default_rng(7)
n = SIZE * FINE
high = np.full((n, n), -9.0, np.float32)
lean = np.zeros((n, n, 2), np.float32)
tone = np.full((n, n), 0.4, np.float32)
count = int((SIZE / PER_MM / 0.27) ** 2 * 3.2)
for i in range(count):
    r = np.clip(rng.lognormal(np.log(0.15), 0.28), 0.08, 0.30) * PER_MM * FINE
    cx, cy = rng.uniform(0, n, 2)
    turn, flat = rng.uniform(0, np.pi), rng.uniform(0.68, 1.0)
    reach = int(np.ceil(r)) + 1
    ys, xs = np.mgrid[int(cy) - reach:int(cy) + reach + 1, int(cx) - reach:int(cx) + reach + 1]
    dx, dy = xs - cx, ys - cy
    u = (dx * np.cos(turn) + dy * np.sin(turn)) / r
    v = (-dx * np.sin(turn) + dy * np.cos(turn)) / (r * flat)
    # Worn corners: rounder than a box, squarer than a ball.
    far = (np.abs(u) ** 2.6 + np.abs(v) ** 2.6) ** (1 / 2.6)
    inside = far < 1.0
    dome = np.sqrt(np.maximum(1.0 - far ** 2, 0.0))
    z = dome * r * 0.7 + rng.uniform(0.0, 1.0) * PER_MM * FINE * 0.16
    yy, xx = ys % n, xs % n
    over = inside & (z > high[yy, xx])
    yy, xx = yy[over], xx[over]
    facet = rng.normal(0.0, 0.26, 2)
    high[yy, xx] = z[over]
    lean[yy, xx, 0] = (dx[over] / r) * 0.62 + facet[0]
    lean[yy, xx, 1] = (dy[over] / r) * 0.62 + facet[1]
    pick = rng.uniform()
    tone[yy, xx] = rng.uniform(0.0, 0.15) if pick < 0.05 else rng.uniform(0.22, 0.42) if pick < 0.27 else rng.uniform(0.44, 0.62) if pick < 0.84 else rng.uniform(0.75, 1.0)
high = np.maximum(high, 0.0)
wide = np.tile(high, (3, 3))
around = cv2.GaussianBlur(wide, (0, 0), 2.6 * FINE)[n:2 * n, n:2 * n]
light = np.clip(0.80 + (high - around) / (PER_MM * FINE) * 2.6, 0.45, 1.0)
small = lambda a: cv2.resize(a, (SIZE, SIZE), interpolation=cv2.INTER_AREA)
to_byte = lambda a: np.clip(small(a) * 255.0 + 0.5, 0, 255).astype(np.uint8)
# OpenCV writes blue first.
tile = np.dstack([to_byte(light), to_byte(lean[..., 1] * 0.5 + 0.5), to_byte(lean[..., 0] * 0.5 + 0.5), to_byte(tone)])
out = os.path.join(os.path.dirname(__file__), "..", "assets", "sand", "grains.png")
cv2.imwrite(out, tile, [cv2.IMWRITE_PNG_COMPRESSION, 9])
print(count, "grains,", os.path.getsize(out) // 1024, "KB, mean light", round(float(light.mean()), 3), "tone", round(float(tone.mean()), 3))
