#!/usr/bin/env python3
# Icons NullLine (null-os-art v1.0.0) doesn't draw, in each theme's own style: white lines
# (Focus, used by Dark), Fun's pastel tile with blue lines and a pink accent (used by Color),
# black lines (Whiteout, used by White). Output: icons/apps/NullLine-<theme>/<name>.svg,
# installed into each NullLine theme by install.sh.
import os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "icons", "apps")
# name: (main strokes, accent strokes)  -- 64x64 grid, NullLine's 3.8 px stroke
ICONS = {
 "org.kde.spectacle": ("M9 22V14a5 5 0 0 1 5-5h8M42 9h8a5 5 0 0 1 5 5v8M55 42v8a5 5 0 0 1-5 5h-8M22 55h-8a5 5 0 0 1-5-5v-8",
                       "M40.5 32a8.5 8.5 0 1 1-17 0a8.5 8.5 0 1 1 17 0z"),
 "user-home":         ("M10 31L32 12L54 31M16 26v24a3 3 0 0 0 3 3h26a3 3 0 0 0 3-3V26",
                       "M27 53V40h10v13"),
 "user-trash":        ("M12 19h40M25 19v-5h14v5M17 19l3 31a3 3 0 0 0 3 3h18a3 3 0 0 0 3-3l3-31",
                       "M28 28v16M36 28v16"),
}
ICONS["user-trash-full"] = ICONS["user-trash"]
def lines(color, d, w=3.8):
    return f'<g fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"><path d="{d}"/></g>'
for theme in ("Focus", "Fun", "Whiteout"):
    os.makedirs(os.path.join(OUT, f"NullLine-{theme}"), exist_ok=True)
    for name, (main, accent) in ICONS.items():
        head = f'<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><!-- {name} in NullLine {theme} style (nullos addition) -->'
        if theme == "Fun":
            body = ('<defs><linearGradient id="rim" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#89cff0"/><stop offset="1" stop-color="#ffaacd"/></linearGradient></defs>'
                    '<rect x="2" y="2" width="60" height="60" rx="15" fill="url(#rim)"/><rect x="4.5" y="4.5" width="55" height="55" rx="12.5" fill="#ffffff"/>'
                    '<g transform="translate(32 32) scale(0.74) translate(-32 -32)">' + lines("#3f95d6", main, 3.6) + lines("#ff6fae", accent, 3.6) + '</g>')
        else:
            c = "#ffffff" if theme == "Focus" else "#000000"
            body = lines(c, main) + lines(c, accent)
        open(os.path.join(OUT, f"NullLine-{theme}", f"{name}.svg"), "w").write(head + body + "</svg>\n")
print("icons:", ", ".join(ICONS))
