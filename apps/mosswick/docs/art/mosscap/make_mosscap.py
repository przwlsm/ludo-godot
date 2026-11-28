"""Draws the Mosscap piece set as layered SVGs (128x128), matching the
layer scheme of data/piece_sets/*.json:

  tail.svg        a sprout on top of the cap that sways (pivot at its base)
  body.svg        stem, mossy feet and the red Village cap
  face-*.svg      six moods, drawn on the stem
  acc-*.svg       one cap per district, drawn over the Village cap

Usage: python make_mosscap.py <output folder>
Also writes a Godot .import next to each SVG (lossy, svg/scale 3, like the
red pandas) when one doesn't exist yet.
"""
import os
import sys

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)

OUTLINE = "#5E2A1A"
STEM_LINE = "#8B5E3C"
EYE = "#2E1E1A"
CAP = "M12 70 Q14 18 64 14 Q114 18 116 70 Q92 80 64 78 Q36 80 12 70 Z"
FACE_X, FACE_Y = 64, 92


def svg(body):
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">\n' + body + "\n</svg>\n"


def cap(fill, dots, extra=""):
    spots = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{dots}"/>' for x, y, r in [(38, 40, 8), (68, 28, 9.5), (94, 46, 6.5), (54, 58, 5), (84, 66, 3.5), (24, 60, 4)])
    shine = '<ellipse cx="46" cy="27" rx="12" ry="4.5" transform="rotate(-18 46 27)" fill="#fff" opacity="0.35"/>'
    return f'<path d="{CAP}" fill="{fill}" stroke="{OUTLINE}" stroke-width="3.5" stroke-linejoin="round"/>' + spots + extra + shine


def eyes(open_=True, look=(0, 0)):
    dx, dy = look
    if not open_:
        return ""
    return (f'<ellipse cx="{FACE_X - 9 + dx}" cy="{FACE_Y + dy}" rx="3.6" ry="4.6" fill="{EYE}"/>'
            f'<ellipse cx="{FACE_X + 9 + dx}" cy="{FACE_Y + dy}" rx="3.6" ry="4.6" fill="{EYE}"/>'
            f'<circle cx="{FACE_X - 7.8 + dx}" cy="{FACE_Y - 1.8 + dy}" r="1.3" fill="#fff"/>'
            f'<circle cx="{FACE_X + 10.2 + dx}" cy="{FACE_Y - 1.8 + dy}" r="1.3" fill="#fff"/>')


def blush(size=1.0):
    return (f'<g fill="#FF8FA8" opacity="0.6"><ellipse cx="{FACE_X - 15}" cy="{FACE_Y + 6}" rx="{4.4 * size}" ry="{2.6 * size}"/>'
            f'<ellipse cx="{FACE_X + 15}" cy="{FACE_Y + 6}" rx="{4.4 * size}" ry="{2.6 * size}"/></g>')


def line(d, width=2.4):
    return f'<path d="{d}" fill="none" stroke="{EYE}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"/>'


x, y = FACE_X, FACE_Y
FACES = {
    "calm": blush() + eyes() + line(f"M{x - 4} {y + 7} Q{x} {y + 10.5} {x + 4} {y + 7}"),
    "hi": blush() + eyes() + f'<path d="M{x - 6} {y + 6} Q{x} {y + 15} {x + 6} {y + 6} Z" fill="#7A2E2A" stroke="{EYE}" stroke-width="1.8" stroke-linejoin="round"/>',
    "yay": blush(1.2) + line(f"M{x - 13} {y + 1} Q{x - 9} {y - 5} {x - 5} {y + 1}") + line(f"M{x + 5} {y + 1} Q{x + 9} {y - 5} {x + 13} {y + 1}")
           + f'<path d="M{x - 7} {y + 6} Q{x} {y + 17} {x + 7} {y + 6} Z" fill="#7A2E2A" stroke="{EYE}" stroke-width="1.8" stroke-linejoin="round"/>',
    "hmm": eyes(look=(1, 0)) + line(f"M{x + 4} {y - 8} L{x + 13} {y - 10}", 2.2) + line(f"M{x - 4} {y + 8} Q{x - 1} {y + 6} {x + 1} {y + 8} Q{x + 3} {y + 10} {x + 5} {y + 8}", 2.2),
    "shy": blush(1.5) + eyes(look=(-2, 2)) + line(f"M{x - 2} {y + 9} Q{x} {y + 10.5} {x + 2} {y + 9}", 2.0),
    "sleepy": blush(0.9) + line(f"M{x - 13} {y} Q{x - 9} {y + 3} {x - 5} {y}") + line(f"M{x + 5} {y} Q{x + 9} {y + 3} {x + 13} {y}")
              + f'<ellipse cx="{x}" cy="{y + 9}" rx="2.2" ry="2.6" fill="#7A2E2A"/>',
}

BODY = (
    '<ellipse cx="64" cy="118" rx="36" ry="6" fill="#5A3A20" opacity="0.18"/>'
    '<path d="M44 66 Q41 100 46 112 Q64 118 82 112 Q87 100 84 66 Z" fill="#FFF1DE" stroke="' + STEM_LINE + '" stroke-width="3" stroke-linejoin="round"/>'
    '<path d="M52 72 Q50 96 54 108" fill="none" stroke="#F1DCC0" stroke-width="5" stroke-linecap="round"/>'
    '<path d="M30 114 Q40 104 50 110 Q58 102 66 109 Q76 101 84 110 Q92 105 98 114 Q64 122 30 114 Z" fill="#7CC160" stroke="#3E7A38" stroke-width="2.2" stroke-linejoin="round"/>'
    '<g fill="#A7DB8A"><circle cx="44" cy="110" r="2.4"/><circle cx="74" cy="108" r="2.2"/><circle cx="88" cy="111" r="1.8"/></g>'
    + cap("#D9534F", "#FFF6EA")
)

TAIL = (
    '<path d="M64 20 Q63 10 66 3" fill="none" stroke="#3E7A38" stroke-width="3.2" stroke-linecap="round"/>'
    '<path d="M65.5 8 Q54 -1 46 6 Q54 14 65 10 Z" fill="#7CC160" stroke="#2F5E2C" stroke-width="1.8" stroke-linejoin="round"/>'
    '<path d="M66 6 Q76 -3 84 3 Q77 12 66 9 Z" fill="#8FD06E" stroke="#2F5E2C" stroke-width="1.8" stroke-linejoin="round"/>'
)


def star(cx, cy, r, fill):
    import math
    points = []
    for i in range(10):
        a = math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        points.append(f"{cx + math.cos(a) * rr:.1f},{cy - math.sin(a) * rr:.1f}")
    return f'<polygon points="{" ".join(points)}" fill="{fill}"/>'


ACCESSORIES = {
    # Village: the red cap is the body's own; a leaf clip marks the outfit.
    "village": '<path d="M96 30 Q112 18 120 28 Q110 40 98 36 Z" fill="#7CC160" stroke="#2F5E2C" stroke-width="2" stroke-linejoin="round"/>'
               '<path d="M98 34 L116 26" stroke="#2F5E2C" stroke-width="1.4" stroke-linecap="round"/>',
    "observatory": cap("#4F5BB5", "#FFE9A8").replace('fill="#FFE9A8"/>', 'fill="#FFE9A8" opacity="0.25"/>')
                   + star(38, 40, 8, "#FFE9A8") + star(70, 28, 7, "#FFE9A8") + star(94, 50, 5.5, "#FFE9A8")
                   + '<path d="M50 60 A7 7 0 1 0 58 52 A5.5 5.5 0 1 1 50 60 Z" fill="#FFF6D0"/>',
    "lantern_garden": cap("#F0A030", "#FFF6C8")
                      + "".join(f'<circle cx="{px}" cy="{py}" r="{pr}" fill="none" stroke="#FFF6C8" stroke-width="1.6" opacity="0.7"/>' for px, py, pr in [(38, 40, 12), (68, 28, 13.5), (94, 46, 10)]),
    "woods": cap("#6FA35A", "#D7F0B8")
             + '<path d="M28 52 Q46 30 70 24" fill="none" stroke="#2F5E2C" stroke-width="2.4" stroke-linecap="round"/>'
             + "".join(f'<path d="M{px} {py} q-7 -5 -10 2 q6 4 10 -2 Z" fill="#2F5E2C"/>' for px, py in [(40, 40), (52, 32), (64, 27)]),
    "dragon_roost": cap("#8E3A8E", "#FFC0E0")
                    + '<path d="M14 64 L28 56 L38 64 L50 54 L62 64 L74 54 L86 64 L98 54 L114 64" fill="none" stroke="#FFE2F0" stroke-width="2.6" stroke-linejoin="round"/>'
                    + '<g fill="#FF8A3D"><circle cx="40" cy="30" r="2.6"/><circle cx="86" cy="34" r="2.2"/><circle cx="62" cy="44" r="1.8"/></g>',
}

FILES = {"tail.svg": TAIL, "body.svg": BODY}
for mood, face in FACES.items():
    FILES[f"face-{mood}.svg"] = face
for district, art in ACCESSORIES.items():
    FILES[f"acc-{district.replace('_', '-')}.svg"] = art

IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"
metadata={{
"vram_texture": false
}}

[deps]

source_file="res://assets/pieces/mosscap/{name}"

[params]

compress/mode=1
compress/high_quality=false
compress/lossy_quality=0.85
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
svg/scale=3.0
editor/scale_with_editor_scale=false
editor/convert_colors_with_editor_theme=false
"""

for name, art in FILES.items():
    with open(os.path.join(OUT, name), "w", encoding="utf-8") as f:
        f.write(svg(art))
    imp = os.path.join(OUT, name + ".import")
    if not os.path.exists(imp):
        with open(imp, "w", encoding="utf-8") as f:
            f.write(IMPORT.format(name=name))
print("wrote", len(FILES), "pictures to", OUT)
