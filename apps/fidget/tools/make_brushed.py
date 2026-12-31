"""Makes assets/lighter/brushed.png: the fine lines of brushed metal.

Run again only to change it: python tools/make_brushed.py (needs numpy, cv2).
"""
import os

import cv2
import numpy as np

SIZE = 256
rng = np.random.default_rng(4)
wide = np.tile(rng.random((SIZE, SIZE)).astype(np.float32), (1, 3))
lines = cv2.blur(wide, (97, 1))[:, SIZE:2 * SIZE]
short = cv2.blur(wide, (25, 1))[:, SIZE:2 * SIZE]
out = (lines - lines.mean()) / lines.std() * 0.7 + (short - short.mean()) / short.std() * 0.3
out = np.clip(out * 0.17 + 0.5, 0, 1)
path = os.path.join(os.path.dirname(__file__), "..", "assets", "lighter", "brushed.png")
os.makedirs(os.path.dirname(path), exist_ok=True)
cv2.imwrite(path, (out * 255).astype(np.uint8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
print(os.path.getsize(path) // 1024, "KB")
