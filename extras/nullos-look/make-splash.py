#!/usr/bin/env python3
"""Builds the sign-in splash for each mode into lookandfeel/org.nullos.<mode>.desktop/contents/splash.

    python3 make-splash.py WALLPAPERS     (needs numpy and Pillow)

WALLPAPERS is a folder with the Horizon wallpapers from null-os-art, /usr/share/wallpapers on
nullos. The finished picture is that wallpaper at 1920x1080; the layers in front of it (mark,
sun, empty sky) use the same geometry as null-os's tools/art, at half size, so they line up.
"""
import math, shutil, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
W, H, SS, HY = 1920, 1080, 4, 669
YY, XX = np.mgrid[0:H, 0:W].astype(np.float32)

def hexc(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255
def shape(draw):
    """A mask drawn at 4x and scaled down."""
    img = Image.new("L", (W * SS, H * SS), 0); draw(ImageDraw.Draw(img))
    return img.resize((W, H), Image.LANCZOS)
def arr(img, blur=0): return np.asarray(img.filter(ImageFilter.GaussianBlur(blur)) if blur else img, np.float32) / 255
def mark(cy, r, w):
    def draw(d):
        cx, y, R, wd = W / 2 * SS, cy * SS, r * SS, int(w * SS)
        d.ellipse([cx - R, y - R, cx + R, y + R], outline=255, width=wd)
        a = math.radians(62); dx, dy, L = math.cos(a), -math.sin(a), 1.32 * R
        for off in (-0.27 * R, 0.27 * R):
            d.line([cx + off - dx * L, y - dy * L, cx + off + dx * L, y + dy * L], fill=255, width=wd)
    return shape(draw)
def over(layers):
    """Stack (color, alpha) layers, bottom first, into one RGBA picture."""
    rgb, al = np.zeros((H, W, 3), np.float32), np.zeros((H, W), np.float32)
    for col, a in layers:
        out = a + al * (1 - a)
        rgb = (col * a[..., None] + rgb * (al * (1 - a))[..., None]) / np.maximum(out, 1e-6)[..., None]
        al = out
    return np.dstack([rgb, al])
def save_png(rgba, box, path):
    x0, y0, x1, y1 = box
    Image.fromarray((np.clip(rgba[y0:y1, x0:x1], 0, 1) * 255 + 0.5).astype(np.uint8)).save(path)
def save_jpg(rgb, path):
    rgb = rgb + (np.random.default_rng(7).random(rgb.shape, np.float32) - 0.5) / 255 * 1.5   # dither
    Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path, quality=93, subsampling=0)
def vgrad(top, bottom, y0, y1):
    t = np.clip((YY - y0) / (y1 - y0), 0, 1)[..., None]
    return hexc(top) * (1 - t) + hexc(bottom) * t

def back_dark():
    d = np.clip(np.sqrt(((XX / W - .5) * 1.6) ** 2 + (YY / H - .6) ** 2) / .85, 0, 1)[..., None]
    acc = np.array([20, 18, 34], np.float32) / 255 * (1 - d) + np.array([10, 10, 15], np.float32) / 255 * d
    v = 1 - .35 * np.clip(((XX / W - .5) ** 2 + (YY / H - .5) ** 2) * 2.2, 0, 1)
    return 1 - np.exp(-acc * v[..., None] * 1.04)
def back_color():
    sky, floor = vgrad("#89cff0", "#ffdaea", 0, HY), vgrad("#f8fbff", "#c8e6fa", HY, H)
    return np.where((YY < HY)[..., None], sky, floor)

SUN_R, SUN_CY = 235, HY - 20
SUN_BOX = (W // 2 - 300, SUN_CY - 300, W // 2 + 300, HY)
def sun_color():
    disc = shape(lambda d: d.ellipse([(W / 2 - SUN_R) * SS, (SUN_CY - SUN_R) * SS, (W / 2 + SUN_R) * SS, (SUN_CY + SUN_R) * SS], fill=255))
    cuts = shape(lambda d: [d.rectangle([0, (HY - 20 - i * 26) * SS, W * SS, (HY - 20 - i * 26 + 8 - i) * SS], fill=255) for i in range(6)])
    t = np.clip((YY - (SUN_CY - SUN_R)) / (2 * SUN_R), 0, 1)[..., None]
    col = hexc("#ffdaea") * (1 - t) + hexc("#ff78b2") * t
    a = arr(disc)
    return over([(hexc("#ffffff"), arr(disc, 30) * .35), (col, a), (hexc("#ffdaea"), arr(cuts) * a)])
def sun_white():
    def draw(d):
        d.pieslice([(W / 2 - SUN_R) * SS, (SUN_CY - SUN_R) * SS, (W / 2 + SUN_R) * SS, (SUN_CY + SUN_R) * SS], 180, 360, fill=255)
        d.rectangle([(W / 2 - SUN_R) * SS, SUN_CY * SS, (W / 2 + SUN_R) * SS, HY * SS], fill=255)
        for i in range(7):
            y = HY - (15 + i * 28); d.rectangle([0, y * SS, W * SS, (y + 12 - i * 1.5) * SS], fill=0)
    return over([(hexc("#000000"), arr(shape(draw)))])

def mark_dark():
    m = mark(HY - 210, 150, 11)
    return over([(hexc("#00e5ff"), np.clip(arr(m, 5) * .55 + arr(m, 20) * .45 + arr(m, 60) * .3, 0, 1)), (hexc("#a6e3ea"), arr(m))]), m
def mark_color():
    m = mark(SUN_CY - 30, 125, 11)
    down = m.transform(m.size, Image.AFFINE, (1, 0, 0, 0, 1, -6))
    return over([(hexc("#4ea6e2"), arr(down, 9) * .35), (hexc("#ffffff"), arr(m))]), m
def mark_white():
    m = mark(SUN_CY - 30, 125, 12)
    return over([(hexc("#ffffff"), arr(mark(SUN_CY - 30, 125, 28))), (hexc("#000000"), arr(m))]), m

MODES = {
    "dark": dict(wall="Null-Focus-Grid-Horizon", back=back_dark, sun=None, mark=mark_dark, cy=HY - 210, pad=260,
        look=dict(backdrop="#0a0a0f", ink="#e8ecf5", quiet="#8b92a8", bar="#00e5ff", head="#e8ecf5", splitA="#00e5ff", splitB="#ff2e88",
                  glow=True, barHeight=3, textY=752)),
    "color": dict(wall="Null-Fun-Pastel-Horizon", back=back_color, sun=sun_color, mark=mark_color, cy=SUN_CY - 30, pad=200,
        look=dict(backdrop="#c8e6fa", ink="#1d2b3a", quiet="#34485c", bar="#2a85c6", head="#e0588f", splitA="#2a85c6", splitB="#e0588f",
                  glow=False, barHeight=4, textY=812)),
    # White: black and white only, no glow; the split copies are black too, so it tears without color
    "white": dict(wall="Null-Whiteout-Mono-Horizon", back=lambda: np.ones((H, W, 3), np.float32), sun=sun_white, mark=mark_white, cy=SUN_CY - 30, pad=200,
        look=dict(backdrop="#ffffff", ink="#000000", quiet="#000000", bar="#000000", head="#000000", splitA="#000000", splitB="#000000",
                  glow=False, barHeight=4, textY=812)),
}

walls = Path(sys.argv[1] if len(sys.argv) > 1 else "/usr/share/wallpapers")
for name, m in MODES.items():
    out = HERE / f"lookandfeel/org.nullos.{name}.desktop/contents/splash"
    shutil.rmtree(out, ignore_errors=True); (out / "images").mkdir(parents=True)
    img = out / "images"
    wall = next(walls.rglob(f"{m['wall']}/contents/images/3840x2160.png"))
    Image.open(wall).convert("RGB").resize((W, H), Image.LANCZOS).save(img / "scene.jpg", quality=93, subsampling=0)
    save_jpg(m["back"](), img / "back.jpg")
    look = dict(m["look"], sun=m["sun"] is not None, sunX=SUN_BOX[0], sunY=SUN_BOX[1])
    if m["sun"]: save_png(m["sun"](), SUN_BOX, img / "sun.png")
    rgba, plain = m["mark"]()
    box = (W // 2 - m["pad"], m["cy"] - m["pad"], W // 2 + m["pad"], m["cy"] + m["pad"])
    save_png(rgba, box, img / "mark.png")
    for f, c in (("mark-a.png", look["splitA"]), ("mark-b.png", look["splitB"])):
        save_png(over([(hexc(c), arr(plain))]), box, img / f)
    look.update(markX=box[0], markY=box[1], markW=2 * m["pad"], markH=2 * m["pad"])
    js = lambda v: str(v).lower() if isinstance(v, bool) else f'"{v}"' if isinstance(v, str) else v
    (out / "Look.js").write_text("// Generated by make-splash.py: the look of this mode's splash\n.pragma library\n"
                                 + "".join(f"var {k} = {js(v)};\n" for k, v in look.items()))
    shutil.copy(HERE / "splash/Splash.qml", out)
    shutil.copytree(HERE / "splash/animations", out / "animations")   # the loading animations to pick from
    print(name, "splash:", sum(f.stat().st_size for f in out.rglob("*") if f.is_file()) // 1024, "KB")
