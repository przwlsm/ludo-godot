"""Makes assets/tray/wood.png: how light or dark planed wood is, grain along y.

The trays multiply their wood's colour by it. Run again only to change the wood:
python tools/make_wood.py (needs numpy, cv2).
"""
import os

import cv2
import numpy as np

SIZE = 512
WIDE = 2.3  # shader units across; tray.gdshaderinc must agree
rng = np.random.default_rng(3)
y, x = np.mgrid[0:SIZE, 0:SIZE] * (WIDE / SIZE)


def noise(px, py):
    grid = rng.random((int(py.max()) + 3, int(px.max()) + 3))
    ix, iy = px.astype(int), py.astype(int)
    fx, fy = px - ix, py - iy
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    top = grid[iy, ix] * (1 - fx) + grid[iy, ix + 1] * fx
    low = grid[iy + 1, ix] * (1 - fx) + grid[iy + 1, ix + 1] * fx
    return top * (1 - fy) + low * fy


wave = noise(x * 5.0, y * 0.9) * 2.6 + noise(x * 15.0, y * 2.0) * 0.5
ring = 0.5 + 0.5 * np.sin((x * 7.0 + wave) * 7.0)
wood = (0.66 + 0.40 * ring * ring) * (0.80 + 0.28 * noise(x * 150.0, y * 9.0))
out = os.path.join(os.path.dirname(__file__), "..", "assets", "tray", "wood.png")
cv2.imwrite(out, np.clip(wood * 200.0 + 0.5, 0, 255).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
print(os.path.getsize(out) // 1024, "KB")
