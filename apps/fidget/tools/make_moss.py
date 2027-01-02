"""The height of moss tufts, repeating at its edges: python tools/make_moss.py assets/garden/moss.png"""
import sys
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(4)
x, y = np.meshgrid(np.arange(N), np.arange(N))
height = np.zeros((N, N))
# Many little star-shaped tips, the later ones on top of the earlier.
for size, count in ((26, 240), (15, 900), (8, 2600)):
    for cx, cy, turn, lift in zip(rng.random(count) * N, rng.random(count) * N, rng.random(count) * 6.3, rng.random(count)):
        r = int(size)
        i = (np.arange(-r, r + 1) + int(cx)) % N
        j = (np.arange(-r, r + 1) + int(cy)) % N
        dx, dy = np.meshgrid(np.arange(-r, r + 1), np.arange(-r, r + 1))
        away = np.hypot(dx, dy) / size
        rays = 0.72 + 0.28 * np.cos(np.arctan2(dy, dx) * 7 + turn)
        tip = np.clip(1 - away / rays, 0, 1) ** 0.8 * (0.45 + 0.55 * lift)
        part = height[np.ix_(j, i)]
        height[np.ix_(j, i)] = np.maximum(part * (1 - 0.35 * (tip > 0)), tip)
height = (height - height.min()) / (height.max() - height.min())
Image.fromarray((height * 255).astype(np.uint8)).save(sys.argv[1], optimize=True)
