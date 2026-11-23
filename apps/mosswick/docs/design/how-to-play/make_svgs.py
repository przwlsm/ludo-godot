"""Draws the Mosswick How to Play guide (5 pages) as Figma-ready SVG frames.

Usage: python howto_svg.py <art_dir> <out_dir>
Tokens mirror src/presentation/theme/palette.gd and storybook_paper.json, in
Figma px (390-wide frames).
"""
import os
import re
import sys

ART, OUT = sys.argv[1], sys.argv[2]
W, H = 390, 884

PAGE = "#FFF6F1"; CARD = "#FFFBF8"; CARD_LINE = "#F3D9CA"
INK = "#3A2A22"; INK_SOFT = "#7A5C4E"
LEAF = "#62A05C"; LEAF_DARK = "#40743F"
FOREST = "#3E6B40"; FOREST_DARK = "#274827"
BERRY = "#D6363A"; BERRY_DARK = "#8E1E22"
CREAM = "#FCE3D6"; CREAM_DARK = "#E8C2AE"
HONEY = "#F3B43C"; HONEY_DARK = "#B97B12"
WOOD = "#8E5230"; WOOD_DARK = "#5E3119"
BAD = "#E0473F"; GLOW = "#FFD27A"
TRAY = "#EED9B6"; POOL = "#FBF3E2"; LINE = "#6B4A35"
REGION = ["#F2B0A0", "#F1D88E", "#A9D3B4", "#A8CBE8", "#CDB3E3"]

REGIONS = "aabbb" "aabbe" "cadde" "ccdde" "ccdee"
SOLUTION = [1, 8, 10, 17, 24]

PAGES = [
    dict(title="Fill every line and patch",
         text="Place one panda in every row, every column and every coloured patch.",
         pandas=SOLUTION, leaves=[], bad=[], back="Skip", next="Next"),
    dict(title="Pandas never touch",
         text="Not side by side, and not even corner to corner. Pandas that break a rule glow red.",
         pandas=[10, 16], leaves=[], bad=[10, 16], back="Back", next="Next"),
    dict(title="Leaves are your notes",
         text="Tap a tile once for a leaf: no panda there. Tap again for a panda, once more to clear. Drag to lay many leaves.",
         pandas=[], leaves=[6, 20, 21, 22, 23], bad=[], tap=6, drag=(20, 23), back="Back", next="Next"),
    dict(title="One spot left? It's there",
         text="When leaves cover all but one tile of a row, column or patch, the panda must go in that tile.",
         pandas=[24], leaves=[9, 14, 19, 23], bad=[], glow="e", back="Back", next="Next"),
    dict(title="Stuck? Ask Barnaby",
         text="Tap the lamp for a hint. Barnaby lights up the next step and tells you why. Each hint uses one lamp.",
         owl=True, back="Back", next="Let's play!"),
]

_uid = [0]


def uid(p):
    _uid[0] += 1
    return f"{p}{_uid[0]}"


def inner(name):
    s = open(os.path.join(ART, name), encoding="utf-8").read()
    return re.sub(r"^.*?<svg[^>]*>|</svg>\s*$", "", s, flags=re.S)


def panda(cx, cy, size):
    """Tail, body, calm face and Village scarf, as the board draws them."""
    fur = uid("fur")
    body = inner("body.svg").replace('id="fur"', f'id="{fur}"').replace("url(#fur)", f"url(#{fur})")
    s = size / 128.0
    return (f'<g id="Red panda" transform="translate({cx - size / 2:.2f} {cy - size / 2:.2f}) scale({s:.4f})">'
            + inner("tail.svg") + body + inner("face-calm.svg") + inner("acc-scarf.svg") + "</g>")


def leaf(cx, cy, size, color=LINE, alpha=0.5):
    k = size / 20.0
    return (f'<g id="Leaf" transform="translate({cx:.2f} {cy:.2f}) scale({k:.3f})" opacity="{alpha}">'
            f'<path d="M-8 8 C-9.5 -2 -2 -9.5 9 -9 C9.5 2 2 9.5 -8 8 Z" fill="{color}"/>'
            f'<path d="M-6.5 6.5 L4.5 -4.5" stroke="{POOL}" stroke-width="1.6" stroke-linecap="round"/></g>')


def text(x, y, s, size, color, family="Nunito", weight=600, anchor="middle", extra=""):
    s = s.replace("&", "&amp;").replace("<", "&lt;").replace("'", "&#8217;")
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-family="{family}" font-weight="{weight}" '
            f'font-size="{size}" fill="{color}" text-anchor="{anchor}" {extra}>{s}</text>')


def wrap(s, max_w, char_w):
    lines, cur = [], ""
    for word in s.split():
        trial = (cur + " " + word).strip()
        if len(trial) * char_w > max_w and cur:
            lines.append(cur)
            cur = word
        else:
            cur = trial
    lines.append(cur)
    return lines


def balanced(s, max_w, char_w):
    """Wraps to the fewest lines, then narrows so the lines come out even."""
    n = len(wrap(s, max_w, char_w))
    w = max_w
    while w > 60 and len(wrap(s, w - 4, char_w)) == n:
        w -= 4
    return wrap(s, w, char_w)


def candy(x, y, w, h, face, lip, label, ink, arrow=False, name="Button"):
    r = h / 2
    lip_h = round(h * 0.08) + 1
    fh = h - lip_h
    out = [f'<g id="{name}">',
           f'<rect x="{x + 3}" y="{y + lip_h + 4}" width="{w - 6}" height="{fh}" rx="{fh / 2}" fill="#4D2610" opacity="0.10"/>',
           f'<rect x="{x}" y="{y + lip_h}" width="{w}" height="{fh}" rx="{fh / 2}" fill="{lip}"/>',
           f'<rect x="{x}" y="{y}" width="{w}" height="{fh}" rx="{fh / 2}" fill="{face}"/>',
           f'<rect x="{x + r * 0.6:.1f}" y="{y + fh * 0.1:.1f}" width="{w - r * 1.2:.1f}" height="{fh * 0.22:.1f}" rx="{fh * 0.11:.1f}" fill="#FFFFFF" opacity="0.22"/>']
    cy = y + fh / 2 + 6
    if arrow:
        tw = len(label) * 10.5
        out.append(text(x + w / 2 - 9, cy, label, 17, ink, "Comfortaa", 700))
        ax = x + w / 2 - 9 + tw / 2 + 13
        ay = y + fh / 2
        out.append(f'<path id="Arrow" d="M{ax - 6:.1f} {ay:.1f} H{ax + 6:.1f} M{ax + 1:.1f} {ay - 5:.1f} L{ax + 6:.1f} {ay:.1f} L{ax + 1:.1f} {ay + 5:.1f}" '
                   f'fill="none" stroke="{ink}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>')
    else:
        out.append(text(x + w / 2, cy, label, 17, ink, "Comfortaa", 700))
    out.append("</g>")
    return "".join(out)


def ribbon(x, y, w, h, label):
    tail = h * 0.62
    band_h = h * 0.78
    sag = h * 0.10
    top = y + (h - band_h) / 2 - 2
    out = ['<g id="Ribbon">']
    bx0, bx1 = x + tail * 0.9, x + w - tail * 0.9
    ty = top + band_h * 0.42
    for side in (-1, 1):
        edge = x if side < 0 else x + w      # outer edge of the tail
        dx = -side                            # points inward
        under = edge + dx * tail * 1.3        # tucked under the band
        notch = edge + dx * tail * 0.38
        pts = [(under, ty), (edge, ty), (notch, ty + band_h / 2), (edge, ty + band_h), (under, ty + band_h)]
        d = "M" + " L".join(f"{px:.1f} {py:.1f}" for px, py in pts) + " Z"
        out.append(f'<path id="Tail" d="{d}" fill="{LEAF_DARK}"/>')
        end = bx0 if side < 0 else bx1
        fold = (f"M{end:.1f} {top + band_h + sag - 2:.1f} L{end:.1f} {ty + band_h:.1f} "
                f"L{end + dx * tail * 0.45:.1f} {top + band_h + sag - 2:.1f} Z")
        out.append(f'<path id="Fold" d="{fold}" fill="#2E5530"/>')
    mid = (bx0 + bx1) / 2
    band = (f"M{bx0:.1f} {top + sag:.1f} Q{mid:.1f} {top - sag:.1f} {bx1:.1f} {top + sag:.1f} "
            f"L{bx1:.1f} {top + band_h + sag:.1f} Q{mid:.1f} {top + band_h - sag:.1f} {bx0:.1f} {top + band_h + sag:.1f} Z")
    lip = band.replace(f"{top + band_h + sag:.1f}", f"{top + band_h + sag + 4:.1f}").replace(f"{top + band_h - sag:.1f}", f"{top + band_h - sag + 4:.1f}")
    out.append(f'<path id="Band lip" d="{lip}" fill="{LEAF_DARK}"/>')
    out.append(f'<path id="Band" d="{band}" fill="{LEAF}"/>')
    out.append(f'<path id="Stitch" d="M{bx0 + 8:.1f} {top + sag + 4:.1f} Q{mid:.1f} {top - sag + 4:.1f} {bx1 - 8:.1f} {top + sag + 4:.1f}" '
               f'fill="none" stroke="#FFFFFF" stroke-opacity="0.35" stroke-width="1.4" stroke-dasharray="4 4"/>')
    ty = top + band_h / 2 + 7
    out.append(text(mid, ty + 1.5, label, 20, LEAF_DARK, "Comfortaa", 700, extra='opacity="0.5"'))
    out.append(text(mid, ty, label, 20, "#FFFFFF", "Comfortaa", 700))
    out.append("</g>")
    return "".join(out)


def round_button(cx, cy, r, face, lip):
    return (f'<g id="Close button">'
            f'<circle cx="{cx}" cy="{cy + 4}" r="{r}" fill="#4D2610" opacity="0.10"/>'
            f'<circle cx="{cx}" cy="{cy + 3}" r="{r}" fill="{lip}"/>'
            f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{face}"/>'
            f'<ellipse cx="{cx}" cy="{cy - r * 0.55:.1f}" rx="{r * 0.55:.1f}" ry="{r * 0.2:.1f}" fill="#FFFFFF" opacity="0.25"/>'
            f'<path id="Close icon" d="M{cx - 7} {cy - 7} L{cx + 7} {cy + 7} M{cx + 7} {cy - 7} L{cx - 7} {cy + 7}" stroke="#FFFFFF" stroke-width="3.4" stroke-linecap="round"/>'
            f'</g>')


def board(x, y, size, page):
    pad = 8
    pool = size - pad * 2
    c = pool / 5
    px, py = x + pad, y + pad
    reg = lambda i: ord(REGIONS[i]) - 97
    out = ['<g id="Example board">',
           f'<rect x="{x + 2}" y="{y + 5}" width="{size - 4}" height="{size}" rx="10" fill="#4D2610" opacity="0.10"/>',
           f'<rect id="Paper" x="{x}" y="{y}" width="{size}" height="{size}" rx="10" fill="{TRAY}"/>',
           f'<rect id="Pool" x="{px}" y="{py}" width="{pool}" height="{pool}" fill="{POOL}"/>']
    out.append('<g id="Regions">')
    for i in range(25):
        cx, cy = px + (i % 5) * c, py + (i // 5) * c
        out.append(f'<rect x="{cx:.2f}" y="{cy:.2f}" width="{c + 0.3:.2f}" height="{c + 0.3:.2f}" fill="{REGION[reg(i)]}" opacity="0.78"/>')
    out.append("</g>")
    glow = page.get("glow")
    if glow:
        g = ord(glow) - 97
        out.append('<g id="Hint glow">')
        for i in range(25):
            if reg(i) == g:
                cx, cy = px + (i % 5) * c, py + (i // 5) * c
                out.append(f'<rect x="{cx:.2f}" y="{cy:.2f}" width="{c:.2f}" height="{c:.2f}" fill="{GLOW}" opacity="0.55"/>')
        out.append("</g>")
    # thin grid lines
    out.append(f'<g id="Grid" stroke="{LINE}" stroke-opacity="0.16" stroke-width="1">')
    for k in range(1, 5):
        out.append(f'<path d="M{px + k * c:.2f} {py} V{py + pool}"/><path d="M{px} {py + k * c:.2f} H{px + pool}"/>')
    out.append("</g>")
    # region borders (ink)
    segs = []
    for i in range(25):
        r_, col = divmod(i, 5)
        if col < 4 and REGIONS[i] != REGIONS[i + 1]:
            segs.append((px + (col + 1) * c, py + r_ * c, px + (col + 1) * c, py + (r_ + 1) * c, i, i + 1))
        if r_ < 4 and REGIONS[i] != REGIONS[i + 5]:
            segs.append((px + col * c, py + (r_ + 1) * c, px + (col + 1) * c, py + (r_ + 1) * c, i, i + 5))
    if glow:
        out.append(f'<g id="Hint outline" stroke="{HONEY}" stroke-width="7" stroke-linecap="round" opacity="0.8">')
        for x0, y0, x1, y1, a, b in segs:
            if REGIONS[a] == glow or REGIONS[b] == glow:
                out.append(f'<path d="M{x0:.2f} {y0:.2f} L{x1:.2f} {y1:.2f}"/>')
        out.append("</g>")
    lw = c * 0.065
    out.append(f'<g id="Region borders" stroke="{LINE}" stroke-width="{lw:.2f}" stroke-linecap="round">')
    for x0, y0, x1, y1, _, _ in segs:
        out.append(f'<path d="M{x0:.2f} {y0:.2f} L{x1:.2f} {y1:.2f}"/>')
    out.append("</g>")
    out.append(f'<rect id="Ink frame" x="{px}" y="{py}" width="{pool}" height="{pool}" fill="none" stroke="{LINE}" stroke-width="{lw * 1.4:.2f}" rx="2"/>')
    centre = lambda i: (px + (i % 5 + 0.5) * c, py + (i // 5 + 0.5) * c)
    # conflicts
    for i in page.get("bad", []):
        cx, cy = centre(i)
        out.append(f'<rect id="Rule break" x="{cx - c / 2 + 2.5:.2f}" y="{cy - c / 2 + 2.5:.2f}" width="{c - 5:.2f}" height="{c - 5:.2f}" rx="7" '
                   f'fill="{BAD}" fill-opacity="0.22" stroke="{BAD}" stroke-width="2.6"/>')
    for i in page.get("leaves", []):
        cx, cy = centre(i)
        out.append(leaf(cx, cy, c * 0.42))
    drag = page.get("drag")
    if drag:
        (ax, ay), (bx, by) = centre(drag[0]), centre(drag[1])
        ay -= c * 0.38
        by -= c * 0.38
        out.append(f'<g id="Drag hint"><path d="M{ax - 4:.1f} {ay:.1f} H{bx + 6:.1f}" stroke="{FOREST}" stroke-width="3" stroke-linecap="round" stroke-dasharray="1 7"/>'
                   f'<path d="M{bx + 1:.1f} {ay - 5:.1f} L{bx + 7:.1f} {ay:.1f} L{bx + 1:.1f} {ay + 5:.1f}" fill="none" stroke="{FOREST}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/></g>')
    tap = page.get("tap")
    if tap is not None:
        cx, cy = centre(tap)
        out.append(f'<g id="Tap hint"><circle cx="{cx:.1f}" cy="{cy:.1f}" r="{c * 0.44:.1f}" fill="none" stroke="{FOREST}" stroke-width="2.4"/>'
                   f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{c * 0.62:.1f}" fill="none" stroke="{FOREST}" stroke-width="1.6" opacity="0.4"/></g>')
    for i in page.get("pandas", []):
        cx, cy = centre(i)
        if glow:
            out.append(f'<circle id="Answer glow" cx="{cx:.1f}" cy="{cy:.1f}" r="{c * 0.5:.1f}" fill="#FFFFFF" opacity="0.55"/>')
        out.append(panda(cx, cy, c * 0.96))
    out.append("</g>")
    return "".join(out)


def owl(cx, cy):
    """Barnaby: a round brown owl in a green scarf, holding a lit lamp."""
    s = 1.0
    o = [f'<g id="Barnaby" transform="translate({cx} {cy})">',
         '<ellipse cx="0" cy="96" rx="62" ry="8" fill="#4D2610" opacity="0.12"/>',
         # lamp glow behind
         f'<circle id="Lamp glow" cx="70" cy="30" r="44" fill="{GLOW}" opacity="0.35"/>',
         f'<circle cx="70" cy="30" r="26" fill="{GLOW}" opacity="0.45"/>',
         # ear tufts
         f'<path d="M-44 -62 L-30 -96 L-14 -66 Z" fill="#7A4A2C" stroke="{WOOD_DARK}" stroke-width="3" stroke-linejoin="round"/>',
         f'<path d="M44 -62 L30 -96 L14 -66 Z" fill="#7A4A2C" stroke="{WOOD_DARK}" stroke-width="3" stroke-linejoin="round"/>',
         # body
         f'<ellipse id="Body" cx="0" cy="8" rx="64" ry="82" fill="#9C6440" stroke="{WOOD_DARK}" stroke-width="3.5"/>',
         '<ellipse id="Belly" cx="0" cy="34" rx="40" ry="50" fill="#F6E3C8"/>',
         '<g id="Feathers" fill="none" stroke="#D9B48E" stroke-width="2.4" stroke-linecap="round">'
         '<path d="M-20 22 q6 6 12 0 q6 6 12 0 q6 6 12 0"/><path d="M-26 40 q6 6 12 0 q6 6 12 0 q6 6 12 0 q6 6 12 0"/>'
         '<path d="M-20 58 q6 6 12 0 q6 6 12 0 q6 6 12 0"/></g>',
         # wings
         f'<path id="Wing left" d="M-60 -4 C-84 24 -76 62 -50 74 C-46 46 -46 20 -60 -4 Z" fill="#7A4A2C" stroke="{WOOD_DARK}" stroke-width="3" stroke-linejoin="round"/>',
         f'<path id="Wing right" d="M58 -2 C76 6 84 18 82 30 C70 40 60 44 52 46 C54 28 56 12 58 -2 Z" fill="#7A4A2C" stroke="{WOOD_DARK}" stroke-width="3" stroke-linejoin="round"/>',
         # face discs
         '<circle cx="-24" cy="-36" r="27" fill="#EBCBA4"/><circle cx="24" cy="-36" r="27" fill="#EBCBA4"/>',
         # eyes
         f'<circle cx="-24" cy="-36" r="17" fill="#FFFFFF" stroke="{WOOD_DARK}" stroke-width="2"/><circle cx="24" cy="-36" r="17" fill="#FFFFFF" stroke="{WOOD_DARK}" stroke-width="2"/>',
         '<circle cx="-21" cy="-34" r="9" fill="#2E1E1A"/><circle cx="21" cy="-34" r="9" fill="#2E1E1A"/>',
         '<circle cx="-18" cy="-38" r="3.4" fill="#FFFFFF"/><circle cx="24" cy="-38" r="3.4" fill="#FFFFFF"/>',
         # brows (friendly)
         f'<path d="M-40 -60 Q-26 -66 -12 -58" fill="none" stroke="{WOOD_DARK}" stroke-width="3" stroke-linecap="round"/>',
         f'<path d="M40 -60 Q26 -66 12 -58" fill="none" stroke="{WOOD_DARK}" stroke-width="3" stroke-linecap="round"/>',
         # beak
         f'<path id="Beak" d="M-8 -18 L8 -18 L0 -4 Z" fill="{HONEY}" stroke="{HONEY_DARK}" stroke-width="2" stroke-linejoin="round"/>',
         # cheeks
         '<ellipse cx="-42" cy="-14" rx="7" ry="4" fill="#FF8FA8" opacity="0.55"/><ellipse cx="42" cy="-14" rx="7" ry="4" fill="#FF8FA8" opacity="0.55"/>',
         # scarf
         f'<path id="Scarf" d="M-48 4 Q0 24 48 4 L50 18 Q0 40 -50 18 Z" fill="{LEAF}" stroke="{LEAF_DARK}" stroke-width="2.5" stroke-linejoin="round"/>',
         f'<path id="Scarf tail" d="M-34 18 L-42 52 L-26 56 L-20 24 Z" fill="{LEAF}" stroke="{LEAF_DARK}" stroke-width="2.5" stroke-linejoin="round"/>',
         '<g stroke="#FFF6EA" stroke-width="2.2" stroke-linecap="round" opacity="0.85"><path d="M-30 14 L-30 22"/><path d="M-10 19 L-10 27"/><path d="M10 19 L10 27"/><path d="M30 14 L30 22"/></g>',
         # feet
         f'<g fill="{HONEY}" stroke="{HONEY_DARK}" stroke-width="2"><ellipse cx="-22" cy="88" rx="13" ry="6"/><ellipse cx="22" cy="88" rx="13" ry="6"/></g>',
         # lamp held by right wing
         '<g id="Lamp">',
         f'<path d="M70 -4 Q70 -14 62 -14" fill="none" stroke="{WOOD_DARK}" stroke-width="3" stroke-linecap="round"/>',
         f'<rect x="58" y="2" width="24" height="7" rx="3" fill="{WOOD}" stroke="{WOOD_DARK}" stroke-width="2"/>',
         f'<rect x="60" y="9" width="20" height="30" rx="7" fill="{GLOW}" stroke="{WOOD_DARK}" stroke-width="2.5"/>',
         '<path d="M70 16 C65 23 66 30 70 33 C74 30 75 23 70 16 Z" fill="#F08A4B"/>',
         f'<rect x="57" y="38" width="26" height="7" rx="3" fill="{WOOD}" stroke="{WOOD_DARK}" stroke-width="2"/>',
         '<rect x="63" y="12" width="4" height="18" rx="2" fill="#FFFFFF" opacity="0.6"/>',
         '</g>',
         '</g>']
    return "".join(o)


def backdrop():
    """The puzzle screen the guide opens over, dimmed by the scrim."""
    o = ['<g id="Puzzle screen (behind)">',
         f'<rect width="{W}" height="{H}" fill="{PAGE}"/>',
         f'<circle cx="38" cy="66" r="20" fill="{WOOD}"/>',
         f'<rect x="125" y="48" width="140" height="36" rx="18" fill="{CARD}" stroke="{CARD_LINE}" stroke-width="2"/>',
         f'<rect x="290" y="50" width="78" height="32" rx="16" fill="{CARD}" stroke="{CARD_LINE}" stroke-width="2"/>',
         f'<rect x="20" y="200" width="350" height="350" rx="14" fill="{TRAY}"/>']
    cols = ["#F2B0A0", "#F5C690", "#F1D88E", "#D3DF96", "#A9D3B4", "#97D0C6", "#A8CBE8"]
    for i in range(49):
        r_, c_ = divmod(i, 7)
        col = cols[(r_ // 2 + c_ // 3 + (r_ * c_) % 2) % 7]
        o.append(f'<rect x="{30 + c_ * 47.1:.1f}" y="{210 + r_ * 47.1:.1f}" width="47.6" height="47.6" fill="{col}" opacity="0.78"/>')
    for k, x in enumerate([75, 155, 235, 315]):
        o.append(f'<circle cx="{x}" cy="640" r="28" fill="{CARD}" stroke="{CARD_LINE}" stroke-width="2"/>')
    o.append(f'<rect x="0" y="790" width="{W}" height="94" fill="{CARD}"/>')
    o.append(f'<rect id="Scrim" width="{W}" height="{H}" fill="#2A1A12" opacity="0.55"/>')
    o.append("</g>")
    return "".join(o)


def page_frame(i, page, ox):
    card_w, pad = 358, 20
    inner_w = card_w - pad * 2
    card_h = 540
    cx0, cy0 = (W - card_w) / 2, (H - card_h) / 2
    o = [f'<g id="How to Play {i + 1} - {page["title"].replace(chr(39), "")}" transform="translate({ox} 0)">', backdrop()]
    o.append('<g id="Guide card">')
    o.append(f'<rect x="{cx0 + 2}" y="{cy0 + 8}" width="{card_w - 4}" height="{card_h}" rx="24" fill="#1A0E08" opacity="0.18"/>')
    o.append(f'<rect id="Card" x="{cx0}" y="{cy0}" width="{card_w}" height="{card_h}" rx="24" fill="{CARD}" stroke="{CARD_LINE}" stroke-width="2"/>')
    x, y = cx0 + pad, cy0 + pad
    o.append(ribbon(x, y, inner_w - 52, 48, "How to play"))
    o.append(round_button(x + inner_w - 22, y + 22, 22, BERRY, BERRY_DARK))
    y += 48 + 14
    stage = 228
    if page.get("owl"):
        o.append(owl(W / 2 - 6, y + stage / 2 + 2))
    else:
        o.append(board(W / 2 - stage / 2, y, stage, page))
    y += stage + 18
    o.append(text(W / 2, y + 18, page["title"], 19, INK, "Comfortaa", 700, extra='id="Title"'))
    y += 24 + 12
    lines = balanced(page["text"], inner_w - 12, 7.35)
    o.append('<g id="Body text">')
    for k, line in enumerate(lines):
        o.append(text(W / 2, y + 16 + k * 21, line, 15, INK_SOFT))
    o.append("</g>")
    y += 64 + 10
    # dots
    o.append('<g id="Page dots">')
    gap = 16
    start = W / 2 - gap * 2
    for k in range(5):
        dx = start + gap * k
        if k == i:
            o.append(f'<rect x="{dx - 8.5}" y="{y + 2}" width="17" height="8" rx="4" fill="{FOREST}"/>')
        else:
            o.append(f'<circle cx="{dx}" cy="{y + 6}" r="3.3" fill="{CARD_LINE}"/>')
    o.append("</g>")
    y += 12 + 16
    bw = (inner_w - 9) / 2
    o.append(candy(x, y, bw, 52, CREAM, CREAM_DARK, page["back"], INK, name=f'{page["back"]} button'))
    last = i == len(PAGES) - 1
    o.append(candy(x + bw + 9, y, bw, 52, FOREST, FOREST_DARK, page["next"], "#FFFFFF", arrow=not last, name="Next button"))
    o.append("</g></g>")
    return "".join(o)


def svg(body, width):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{H}" viewBox="0 0 {width} {H}">'
            + body + "</svg>")


os.makedirs(OUT, exist_ok=True)
GAP = 60
frames = []
for i, page in enumerate(PAGES):
    frame = page_frame(i, page, 0)
    open(os.path.join(OUT, f"how-to-play-{i + 1}.svg"), "w", encoding="utf-8").write(svg(frame, W))
    frames.append(page_frame(i, page, i * (W + GAP)))
total = len(PAGES) * W + (len(PAGES) - 1) * GAP
open(os.path.join(OUT, "how-to-play-all.svg"), "w", encoding="utf-8").write(svg("".join(frames), total))
print("wrote", OUT)
