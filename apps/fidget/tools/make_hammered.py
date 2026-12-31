"""Makes assets/bowl/hammered.png: metal beaten by hand, for the singing bowls.

Red and green: which way the surface leans. Blue: how polished it is there.
Run again only to change it: python tools/make_hammered.py (needs numpy, cv2).
"""
import os

import cv2
import numpy as np

SIZE, DENTS = 256, 90
rng = np.random.default_rng(11)
y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
high = np.zeros((SIZE, SIZE), np.float32)
for _ in range(DENTS):
    cx, cy, r = rng.uniform(0, SIZE), rng.uniform(0, SIZE), rng.uniform(15, 27)
    dx = (x - cx + SIZE / 2) % SIZE - SIZE / 2
    dy = (y - cy + SIZE / 2) % SIZE - SIZE / 2
    far = np.sqrt(dx * dx + dy * dy) / r
    # Each blow is a shallow bowl of its own; the last one there wins.
    dent = rng.uniform(0.6, 1.0) * r * (far ** 2 - 1.0) * 0.10
    high = np.where(far < 1.0, high * 0.15 + dent, high)
wide = cv2.GaussianBlur(np.tile(high, (3, 3)), (0, 0), 1.6)[SIZE:2 * SIZE, SIZE:2 * SIZE]
gx = (np.roll(wide, -1, 1) - np.roll(wide, 1, 1)) / 2
gy = (np.roll(wide, -1, 0) - np.roll(wide, 1, 0)) / 2
rough = cv2.GaussianBlur(np.tile(rng.random((SIZE, SIZE)).astype(np.float32), (3, 3)), (0, 0), 5)[SIZE:2 * SIZE, SIZE:2 * SIZE]
rough = (rough - rough.min()) / (rough.max() - rough.min())
to_byte = lambda a: np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
out = os.path.join(os.path.dirname(__file__), "..", "assets", "bowl", "hammered.png")
cv2.imwrite(out, np.dstack([to_byte(rough), to_byte(gy * 1.6 + 0.5), to_byte(gx * 1.6 + 0.5)]), [cv2.IMWRITE_PNG_COMPRESSION, 9])
print(os.path.getsize(out) // 1024, "KB, steepest", float(np.abs(gx).max()))
