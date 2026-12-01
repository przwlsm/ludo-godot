"""Cuts the Firefly Forest "Painted Skin" art out of the Gemini pictures in
this folder and writes game-ready PNGs to assets/theme/forest/.

  python cut_forest_art.py            (needs pillow, numpy, opencv-python-headless)

What it does:
- removes Gemini's sparkle watermark (found near the given spot, then painted
  over from its surroundings);
- keys out the flat magenta (#FF00FF) background with soft edges, taking the
  magenta tint out of glowing edges;
- crops each piece to what is drawn and shrinks it to the size the game needs;
- prints the frame's inner hole (where the board goes), as fractions of the
  cut frame, for data/board_themes/firefly_forest.json.
"""

import os
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "..", "assets", "theme", "forest"))
KEY = np.array([252.0, 2.0, 250.0])


def load(name):
    return np.asarray(Image.open(os.path.join(HERE, name)).convert("RGB")).astype(np.float32)


def save(rgba, name, width=None):
    image = Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA" if rgba.shape[2] == 4 else "RGB")
    if width and image.width > width:
        image = image.resize((width, round(image.height * width / image.width)), Image.LANCZOS)
    image.save(os.path.join(OUT, name), optimize=True)
    print("wrote", name, image.size)


def remove_sparkle(rgb, centre, search=40, radius=28):
    """Gemini's watermark: a pale grey four-point star about 50 px across.
    Finds its middle near `centre` (the grey, low-saturation blob), then
    paints a star-shaped patch a little bigger than it over from around."""
    x0, y0 = max(0, centre[0] - search), max(0, centre[1] - search)
    window = rgb[y0:centre[1] + search, x0:centre[0] + search]
    top = window.max(axis=2)
    grey = (top > 90) & (top - window.min(axis=2) < 40)
    ys, xs = np.where(grey)
    cx, cy = (x0 + int(xs.mean()), y0 + int(ys.mean())) if len(xs) > 30 else centre
    yy, xx = np.mgrid[0:rgb.shape[0], 0:rgb.shape[1]]
    star = (np.abs(xx - cx) / radius) ** (2 / 3) + (np.abs(yy - cy) / radius) ** (2 / 3) <= 1.0
    mask = cv2.dilate(star.astype(np.uint8) * 255, np.ones((3, 3), np.uint8), iterations=3)
    print("  sparkle at", (cx, cy))
    return cv2.inpaint(rgb.astype(np.uint8), mask, 9, cv2.INPAINT_TELEA).astype(np.float32)


def _star(shape, centre, radius):
    yy, xx = np.mgrid[0:shape[0], 0:shape[1]]
    return (np.abs(xx - centre[0]) / radius) ** (2 / 3) + (np.abs(yy - centre[1]) / radius) ** (2 / 3) <= 1.0


def mirror_patch(rgb, centre, radius=34):
    """Covers the watermark with the same spot from the other side of a
    symmetric picture (flipped left to right), blended in softly."""
    w = rgb.shape[1]
    cx, cy = centre
    mx = w - 1 - cx
    r = radius + 8
    source = rgb[cy - r:cy + r, mx - r:mx + r][:, ::-1]
    yy, xx = np.mgrid[-r:r, -r:r]
    weight = np.clip((radius + 6 - np.sqrt(xx ** 2 + yy ** 2)) / 8.0, 0.0, 1.0)[..., None]
    out = rgb.copy()
    out[cy - r:cy + r, cx - r:cx + r] = weight * source + (1 - weight) * rgb[cy - r:cy + r, cx - r:cx + r]
    return out


def clear_sparkle_on_key(rgb, centre, radius=30):
    """A watermark lying on the magenta: its pinkish pixels go back to magenta
    (the piece's own grey or coloured pixels are left alone)."""
    star = cv2.dilate(_star(rgb.shape, centre, radius).astype(np.uint8), np.ones((3, 3), np.uint8), iterations=2) > 0
    pinkish = (np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]) > 18
    out = rgb.copy()
    out[star & pinkish] = KEY
    return out


def key_out(rgb):
    """Soft alpha from how magenta each pixel is, then the magenta taken back
    out of the colour (so glows and edges keep their own colour)."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    magenta = np.minimum(r, b) - g
    alpha = 1.0 - np.clip((magenta - 15.0) / 200.0, 0.0, 1.0)
    a = alpha[..., None]
    colour = (rgb - (1.0 - a) * KEY) / np.maximum(a, 0.05)
    # Despill: no pixel keeps a magenta cast (red and blue both above green).
    # These pieces have no purple in them, so this only cleans the edges.
    colour = np.clip(colour, 0, 255)
    excess = np.maximum(0.0, np.minimum(colour[..., 0], colour[..., 2]) - colour[..., 1])
    colour[..., 0] -= excess * 0.9
    colour[..., 2] -= excess * 0.9
    return np.dstack([colour, alpha * 255.0])


def crop(rgba, pad=2, floor=8):
    """Crops to the drawn part. Pixels fainter than `floor` (a soft shadow
    Gemini left on the magenta) are dropped first."""
    rgba = rgba.copy()
    rgba[..., 3] = np.where(rgba[..., 3] < floor, 0, rgba[..., 3])
    ys, xs = np.where(rgba[..., 3] > 0)
    x0, y0 = max(0, xs.min() - pad), max(0, ys.min() - pad)
    x1, y1 = min(rgba.shape[1], xs.max() + pad + 1), min(rgba.shape[0], ys.max() + pad + 1)
    return rgba[y0:y1, x0:x1], (x0, y0)


def main():
    os.makedirs(OUT, exist_ok=True)
    print("background")
    bg = remove_sparkle(load("pzlthemBoard.png"), (647, 1256))
    save(bg, "background.png")

    print("frame")
    frame = mirror_patch(load("pzlTheme.png"), (903, 902))
    hole = (145, 172, 880, 899)  # the magenta middle: x0, y0, x1, y1 (inclusive)
    cut, (ox, oy) = crop(key_out(frame))
    h, w = cut.shape[:2]
    print("  hole as fractions [x, y, w, h]:", [round((hole[0] - ox) / w, 4), round((hole[1] - oy) / h, 4),
          round((hole[2] - hole[0] + 1) / w, 4), round((hole[3] - hole[1] + 1) / h, 4)])
    save(cut, "frame.png")

    print("tile")
    save(crop(key_out(clear_sparkle_on_key(load("waterThme.png"), (905, 905))), 1, 64)[0], "tile.png", 256)
    print("button")
    save(crop(key_out(clear_sparkle_on_key(load("waterThme2.png"), (905, 905))), 1, 64)[0], "button.png", 256)
    print("panel")
    panel = remove_sparkle(load("waterTheme3.png"), (1255, 650))
    save(crop(key_out(panel), 1, 64)[0], "panel.png", 700)
    print("owl")
    save(crop(key_out(clear_sparkle_on_key(load("water Theme4.png"), (905, 905))))[0], "owl.png", 320)


if __name__ == "__main__":
    sys.exit(main())
