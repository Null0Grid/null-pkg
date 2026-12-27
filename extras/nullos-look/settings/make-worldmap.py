#!/usr/bin/env python3
"""Make qml/WorldDots.js, the offline time zone map's dot grid, from Natural Earth's
110m land outlines (public domain):
  curl -LO https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_110m_land.geojson
  python3 make-worldmap.py ne_110m_land.geojson
Equirectangular, longitude -180..180, latitude 84 (top) to -60 (bottom; Antarctica left out)."""
import json, sys
from PIL import Image, ImageDraw
W, TOP, BOT, STEP = 1442, 84.0, -60.0, 7
H = round(W * (TOP - BOT) / 360)
mask = Image.new("L", (W, H), 0)
d = ImageDraw.Draw(mask)
xy = lambda lon, lat: ((lon + 180) / 360 * W, (TOP - lat) / (TOP - BOT) * H)
for f in json.load(open(sys.argv[1]))["features"]:
    g = f["geometry"]
    for poly in ([g["coordinates"]] if g["type"] == "Polygon" else g["coordinates"]):
        d.polygon([xy(*p) for p in poly[0]], fill=255)
        for hole in poly[1:]:
            d.polygon([xy(*p) for p in hole], fill=0)
px = mask.load()
cols, rows = W // STEP, H // STEP
lines = ["".join("1" if px[c * STEP + STEP // 2, r * STEP + STEP // 2] else "0" for c in range(cols)) for r in range(rows)]
with open("qml/WorldDots.js", "w") as out:
    out.write("// The world as a dot grid for the time zone map: made by make-worldmap.py from Natural\n"
              "// Earth's 110m land outlines (public domain). Each string is one row, '1' = land.\n"
              f".pragma library\nvar top = {TOP}, bottom = {BOT}\nvar rows = [\n")
    out.write(",\n".join('"%s"' % l for l in lines))
    out.write("\n]\n")
print(cols, rows, sum(l.count("1") for l in lines), "dots")
