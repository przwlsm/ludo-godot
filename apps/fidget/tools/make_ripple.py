"""Makes assets/water/ripple.png: the ring a finger leaves on water, worked out
from the real rule for ripples (gravity, surface tension, a thin skin of dust).

Across: 0..160 mm from the finger. Down: 0..1.6 s. Red: height, green: slope,
both as shares of the row's largest; blue: how large that is (see below).

Run again only to change it: python tools/make_ripple.py (needs numpy, scipy, cv2).
"""
import os

import cv2
import numpy as np
from scipy.special import j0, j1

FAR, LONG, WIDE, HIGH = 0.160, 1.6, 320, 256
DENT = 0.006  # m, half the width of a fingertip's dent
G, TENSION, DENSITY, THICK = 9.81, 0.0728, 998.0, 1.0e-6

k = np.linspace(1.0, 1500.0, 6000)
turn = np.sqrt(G * k + TENSION * k ** 3 / DENSITY)
fade = 0.5 * k * np.sqrt(THICK * turn / 2.0)
# A round dent 1 high that keeps the water's volume, let go at once.
shape = 0.25 * DENT ** 4 * k ** 2 * np.exp(-(k * DENT) ** 2 / 4.0) * k
r = (np.arange(WIDE) + 0.5) / WIDE * FAR
near = np.outer(r, k)
waves, slopes = j0(near), -j1(near) * k
high, steep = np.zeros((HIGH, WIDE)), np.zeros((HIGH, WIDE))
for row in range(HIGH):
    t = row / (HIGH - 1) * LONG
    now = shape * np.cos(turn * t) * np.exp(-fade * t)
    high[row] = np.trapezoid(waves * now, k, axis=1)
    steep[row] = np.trapezoid(slopes * now, k, axis=1)
top = abs(high[0]).max()
high, steep = high / top, steep / top * 0.001  # slope for a dent of 1 mm
top_high, top_steep = abs(high).max(1, keepdims=True), abs(steep).max(1, keepdims=True)
# One scale for both: slopes are about `RATIO` times the height.
RATIO = 0.6
scale = np.maximum(top_high, top_steep / RATIO)
code = np.clip(1.0 + np.log10(scale) / 3.0, 0.0, 1.0)  # 1, 0.1, 0.01 ... as even steps
scale = 10.0 ** ((np.round(code * 255) / 255 - 1.0) * 3.0)
byte = lambda a: np.clip(np.round(a * 127.0 + 128.0), 0, 255).astype(np.uint8)
image = np.dstack([np.broadcast_to(np.round(code * 255), high.shape).astype(np.uint8), byte(steep / scale / RATIO), byte(high / scale)])
out = os.path.join(os.path.dirname(__file__), "..", "assets", "water", "ripple.png")
cv2.imwrite(out, image, [cv2.IMWRITE_PNG_COMPRESSION, 9])
for t in (0.1, 0.2, 0.3, 0.4):
    row = high[round(t / LONG * (HIGH - 1))]
    print("%.1f s: tallest crest at %.0f mm, %.3f" % (t, r[row.argmax()] * 1000, row.max()))
print("steepest", abs(steep[8:]).max(), os.path.getsize(out) // 1024, "KB")
