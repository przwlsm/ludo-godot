"""Makes assets/slime/marble.png: how colours lie in the slime before it is
stirred. Red and green: two swirls. Blue: fine pearl streaks along them.

Run again only to change it: python tools/make_marble.py (needs numpy, cv2).
"""
import os

import cv2
import numpy as np

SIZE = 512
rng = np.random.default_rng(23)


def cloud(size, seed_shape):
    small = rng.random((seed_shape, seed_shape)).astype(np.float32)
    big = cv2.resize(np.tile(small, (3, 3)), (3 * size, 3 * size), interpolation=cv2.INTER_CUBIC)
    return big[size:2 * size, size:2 * size] - 0.5


y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
wx = (cloud(SIZE, 3) * 260 + cloud(SIZE, 7) * 90)
wy = (cloud(SIZE, 3) * 260 + cloud(SIZE, 7) * 90)
put = lambda a: cv2.remap(a.astype(np.float32), (x + wx) % (SIZE - 1), (y + wy) % (SIZE - 1), cv2.INTER_LINEAR)
one = put(np.sin(2 * np.pi * (2 * x / SIZE + 1 * y / SIZE)))
two = put(np.sin(2 * np.pi * (1 * x / SIZE - 2 * y / SIZE) + 1.0))
streak = put(np.sin(2 * np.pi * (14 * x / SIZE + 7 * y / SIZE)) * 0.5 + np.sin(2 * np.pi * (31 * x / SIZE + 12 * y / SIZE) + 2) * 0.35)
to_byte = lambda a: np.clip(a * 127 + 128, 0, 255).astype(np.uint8)
out = os.path.join(os.path.dirname(__file__), "..", "assets", "slime", "marble.png")
cv2.imwrite(out, cv2.GaussianBlur(np.dstack([to_byte(streak), to_byte(two), to_byte(one)]), (0, 0), 0.8), [cv2.IMWRITE_PNG_COMPRESSION, 9])
print(os.path.getsize(out) // 1024, "KB")
