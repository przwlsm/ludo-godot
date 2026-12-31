"""Makes assets/slime/flakes.png: 25 mm of glitter. Red: a flake lies here.
Green and blue: which way it leans.

Run again only to change it: python tools/make_flakes.py (needs numpy, cv2).
"""
import os

import cv2
import numpy as np

SIZE = 1024
rng = np.random.default_rng(8)
cover = np.zeros((SIZE, SIZE), np.float32)
way = np.full((SIZE, SIZE, 2), 128, np.uint8)
for i in range(620):
    big = i > 520
    at = rng.random(2) * SIZE
    long = rng.uniform(13, 20) if big else rng.uniform(5, 11)
    wide = long * rng.uniform(0.45, 0.8)
    turn = rng.random() * 180
    lean = [int(v) for v in rng.integers(0, 256, 2)]
    for sx in (-SIZE, 0, SIZE):
        for sy in (-SIZE, 0, SIZE):
            box = cv2.boxPoints(((at[0] + sx, at[1] + sy), (long, wide), turn))
            if box.max() < -4 or box.min() > SIZE + 4:
                continue
            fat = cv2.boxPoints(((at[0] + sx, at[1] + sy), (long + 5, wide + 5), turn))
            cv2.fillConvexPoly(way, np.int32(fat), lean)
            layer = np.zeros((SIZE, SIZE), np.uint8)
            cv2.fillConvexPoly(layer, np.int32(box * 16), 255, cv2.LINE_AA, 4)
            cover = np.maximum(cover, layer / 255.0)
out = os.path.join(os.path.dirname(__file__), "..", "assets", "slime", "flakes.png")
cv2.imwrite(out, np.dstack([way[..., 1], way[..., 0], (cover * 255).astype(np.uint8)]), [cv2.IMWRITE_PNG_COMPRESSION, 9])
print(os.path.getsize(out) // 1024, "KB")
