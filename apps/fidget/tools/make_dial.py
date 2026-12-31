"""Makes assets/lock/dial.png and digits.png: the ink on a combination lock's
dial, and the figures on its tag. White is ink.

Run again only to change them: python tools/make_dial.py (needs Pillow).
"""
import math
import os

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(__file__)
FONT = os.path.join(HERE, "..", "assets", "fonts", "Outfit.ttf")
OUT = os.path.join(HERE, "..", "assets", "lock")
BIG = 2048
SIZE = 1024


def font(size):
    made = ImageFont.truetype(FONT, size)
    made.set_variation_by_axes([600])
    return made


dial = Image.new("L", (BIG, BIG), 0)
draw = ImageDraw.Draw(dial)
half = BIG / 2
for mark in range(40):
    a = math.radians(mark * 9)
    out_of = (math.sin(a), -math.cos(a))
    long = mark % 5 == 0
    near, far, wide = (0.845 if long else 0.885), 0.965, (20 if long else 13)
    draw.line([(half + out_of[0] * half * r, half + out_of[1] * half * r) for r in (near, far)], fill=255, width=wide)
for number in range(0, 40, 5):
    tile = Image.new("L", (440, 440), 0)
    ImageDraw.Draw(tile).text((220, 220), str(number), font=font(235), fill=255, anchor="mm")
    turned = tile.rotate(-number * 9, resample=Image.BICUBIC)
    a = math.radians(number * 9)
    x, y = half + math.sin(a) * half * 0.705, half - math.cos(a) * half * 0.705
    dial.paste(255, (int(x - 220), int(y - 220)), turned)
dial.resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(OUT, "dial.png"), optimize=True)

# 0-9, then an arrow that turns right and one that turns left.
strip = Image.new("L", (12 * 128, 128), 0)
draw = ImageDraw.Draw(strip)
for digit in range(10):
    draw.text((digit * 128 + 64, 64), str(digit), font=font(118), fill=255, anchor="mm")
for at, way in ((10, 1), (11, -1)):
    tile = Image.new("L", (128, 128), 0)
    pen = ImageDraw.Draw(tile)
    pen.arc([26, 26, 102, 102], 150, 60, fill=255, width=11)
    tip = (64 + 33 * math.cos(math.radians(60)), 64 + 33 * math.sin(math.radians(60)))
    pen.polygon([(tip[0] - 22, tip[1] + 10), (tip[0] + 14, tip[1] - 18), (tip[0] + 18, tip[1] + 20)], fill=255)
    strip.paste(tile if way > 0 else tile.transpose(Image.FLIP_LEFT_RIGHT), (at * 128, 0))
strip.resize((12 * 64, 64), Image.LANCZOS).save(os.path.join(OUT, "digits.png"), optimize=True)
for name in ("dial.png", "digits.png"):
    print(name, os.path.getsize(os.path.join(OUT, name)) // 1024, "KB")
