#!/usr/bin/env python3
"""Draws the pictures for the City and Holo styles into styles/{city,holo}/<mode>/ (needs numpy, Pillow).
Run it after changing something here; the results are committed. Arcade is drawn in QML."""
import math, random
from pathlib import Path
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent / "styles"
W, H, S = 1920, 1080, 2
def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
def tint(mask, color): return Image.merge("RGBA", [Image.new("L", mask.size, c) for c in rgb(color)] + [mask])

# ---- City: a sky, two rows of towers, and the same towers with the lights on
CITY = {
    "dark":  dict(sky=["#07070c", "#0f0d1c", "#2a1232"], far="#11111d", near="#0b0c14", edge="#232a40", off="#171b29", offnear="#141826",
                  lit=["#00e5ff"] * 5 + ["#e8ecf5"] * 5 + ["#ff2e88"] * 2, glow=True, street="#00e5ff"),
    "color": dict(sky=["#89cff0", "#cfe0f4", "#ffdaea"], far="#c3dcf0", near="#f4f9fd", edge="#a5c9e4", off="#b2d1e8", offnear="#d3e5f3",
                  lit=["#2a85c6"] * 5 + ["#e0588f"] * 3, glow=False, street="#e0588f"),
    "white": dict(sky=["#ffffff"] * 3, far="#ffffff", near="#ffffff", edge="#000000", off=None, offnear=None, lit=["#000000"], glow=False, street="#000000"),
}
def city(mode, c):
    rnd = random.Random(443)
    t = np.linspace(0, 1, H)[:, None]
    a, b, d = (np.array(rgb(x), float) for x in c["sky"])
    sky = np.where(t < .55, a + (b - a) * t / .55, b + (d - b) * (t - .55) / .45)
    base = Image.fromarray(np.repeat(sky[:, None], W, 1).astype(np.uint8))
    lit = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    B, L = ImageDraw.Draw(base), ImageDraw.Draw(lit)
    line = 2 if mode == "white" else 1
    blocks = []
    def tower(x, w, top, near):
        if near: blocks.append((x, top))
        body = c["near"] if near else c["far"]
        L.rectangle([x, top, x + w, H], fill=(0, 0, 0, 0))              # it hides the lights behind it
        B.rectangle([x, top, x + w, H + 4], fill=body, outline=c["edge"], width=line)
        if near and w > 90 and rnd.random() < .6:                       # roof step and mast
            iw = w // 3; ix = x + rnd.randint(10, w - iw - 10); ih = rnd.randint(14, 34)
            B.rectangle([ix, top - ih, ix + iw, top], fill=body, outline=c["edge"], width=line)
            B.line([ix + iw // 2, top - ih - 46, ix + iw // 2, top - ih], fill=c["edge"], width=2)
        ww, wh, gx, gy = (10, 14, 20, 28) if near else (6, 8, 13, 18)
        nx = (w - 16) // gx; m = (w - nx * gx + gx - ww) // 2
        warm = rnd.random() * .3 + .35
        for j in range((H - 108 - top - 16) // gy):
            for i in range(nx):
                X, Y = x + m + i * gx, top + 16 + j * gy
                off = c["offnear"] if near else c["off"]
                if off: B.rectangle([X, Y, X + ww, Y + wh], fill=off)
                elif near: B.rectangle([X, Y, X + ww, Y + wh], outline="#000000")
                if rnd.random() < warm: L.rectangle([X, Y, X + ww, Y + wh], fill=rgb(rnd.choice(c["lit"])) + (255 if near or mode == "white" else 150,))
    x = -10
    while x < W:
        w = rnd.randint(70, 130); mid = 1 - abs(x + w / 2 - W / 2) / (W / 2)
        tower(x, w, int(600 - 170 * mid * rnd.random() - rnd.randint(0, 90)), False); x += w - 6
    x = -20
    while x < W:
        w = rnd.randint(110, 190)
        if 600 < x + w and x < 1320:                                    # room for the tower with the sign
            if x < 740: w = 740 - x if 740 - x < 200 else w
            if x + w > 740 and x < 1180 and x >= 736: x = 1180; continue
        tower(x, w, rnd.randint(640, 850) if 560 < x < 1360 else rnd.randint(480, 780), True); x += w + rnd.randint(0, 8)
    tower(740, 440, 560, True)
    B.rectangle([0, H - 92, W, H], fill=c["near"]); L.rectangle([0, H - 108, W, H], fill=(0, 0, 0, 0))
    B.line([0, H - 92, W, H - 92], fill=c["edge"], width=line)
    if c["glow"]:
        g = lit.filter(ImageFilter.GaussianBlur(7)); g.putalpha(g.getchannel("A").point(lambda v: min(255, int(v * .8))))
        lit = Image.alpha_composite(g, lit)
    out = HERE / "city" / mode; out.mkdir(parents=True, exist_ok=True)
    base.save(out / "off.png"); lit.save(out / "lit.png")
    # each block runs to the next tower, and its lights climb by that tower's floors
    xs = [b[0] for b in blocks[1:]] + [W + 20]
    return [[x, nx - x, top] for (x, top), nx in zip(blocks, xs)]

# ---- Holo: three rings and the two bolts that complete the Null mark
HOLO = {"dark": ("#00e5ff", "#e8ecf5", True), "color": ("#2a85c6", "#e0588f", False), "white": ("#000000", "#000000", False)}
N = 900
def ring_mask(draw):
    m = Image.new("L", (N * 4, N * 4), 0); draw(ImageDraw.Draw(m)); return m.resize((N, N), Image.LANCZOS)
def arcs(d, r, w, spans):
    c = N * 2
    for a, b in spans: d.arc([c - r * 4, c - r * 4, c + r * 4, c + r * 4], a, b, fill=255, width=int(w * 4))
def ticks(d, r, n, length, w, skip=None):
    c = N * 2
    for i in range(n):
        if skip and skip(i): continue
        a = 2 * math.pi * i / n; k = length * (2 if i % 10 == 0 else 1)
        d.line([c + r * 4 * math.cos(a), c + r * 4 * math.sin(a), c + (r + k) * 4 * math.cos(a), c + (r + k) * 4 * math.sin(a)], fill=255, width=int(w * 4))
def holo(mode, spec):
    main, hot, glow = spec
    def save(m, name, color=main, soft=.8):
        img = tint(m, color)
        if glow:
            g = m.filter(ImageFilter.GaussianBlur(9)).point(lambda v: min(255, int(v * 1.5 * soft)))
            img = Image.alpha_composite(tint(g, main), img)
        out = HERE / "holo" / mode; out.mkdir(parents=True, exist_ok=True); img.save(out / f"{name}.png")
    save(ring_mask(lambda d: (arcs(d, 392, 1.5, [(0, 360)]), ticks(d, 398, 180, 7, 1.5, lambda i: 18 < i % 60 < 30))), "outer", soft=.4)
    save(ring_mask(lambda d: (arcs(d, 366, 12, [(-28, 28), (92, 128), (152, 208), (272, 308)]), arcs(d, 352, 2, [(34, 86), (214, 266)]))), "middle", soft=.7)
    save(ring_mask(lambda d: (arcs(d, 322, 2, [(0, 80), (100, 260), (280, 360)]), arcs(d, 312, 6, [(80, 100), (260, 280)]))), "inner", soft=.6)
    save(ring_mask(lambda d: arcs(d, 262, 14, [(0, 360)])), "mark", color=hot if mode == "dark" else main)
    def bolts(d):
        c, r, a = N * 2, 262 * 4, math.radians(62); L = 1.32 * r
        for off in (-.27 * r, .27 * r):
            d.line([c + off - math.cos(a) * L, c + math.sin(a) * L, c + off + math.cos(a) * L, c - math.sin(a) * L], fill=255, width=14 * 4)
    save(ring_mask(bolts), "bolts", color=hot if mode == "dark" else main)

towers = {m: city(m, c) for m, c in CITY.items()}
(HERE / "city/Towers.js").write_text("// Generated by make-styles.py: x, width and roof of each tower\n.pragma library\n"
    + "".join(f"var {m} = {t};\n" for m, t in towers.items()))
for m, c in HOLO.items(): holo(m, c)
print("done:", sum(f.stat().st_size for f in HERE.rglob("*.png")) // 1024, "KB")
