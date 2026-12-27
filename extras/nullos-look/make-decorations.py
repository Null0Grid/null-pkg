#!/usr/bin/env python3
# Generates the nullos window decorations (KWin Aurorae SVG themes) NullDark, NullColor and
# NullWhite: Neon Lab title bar, Mac-style dots on the right (pink close, cyan maximize, dim cyan
# minimize; Dec 27: amber and green weren't nullos colors) that are lit in the active window and go quiet in background windows (design #8).
# Hovering a dot shows its glyph. No window title in the bar (Luke, Dec 25). Run here; the output is committed under decorations/.
import os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "decorations")
MODES = {
 "NullDark":  dict(name="Null Dark", bg="#0c0e16", bg_a=1, border="#ffffff", border_a=0.10, bw=1, text="201,207,220", itext="139,146,168",
                   pink="#ff2e88", amber="#06717f", green="#00e5ff", glow=True, off="#3a4152", offring=None, glyph="#0a0a0f"),
 "NullColor": dict(name="Null Color", bg="#ffffff", bg_a=1, border="#1d2b3a", border_a=0.12, bw=1, text="52,72,92", itext="91,111,134",
                   pink="#d9417f", amber="#94c3e3", green="#2a85c6", glow=False, off="#d3dbe4", offring=None, glyph="#1d2b3a"),
 "NullWhite": dict(name="Null White", bg="#ffffff", border="#000000", border_a=1.0, bw=2, text="0,0,0", itext="0,0,0",
                   pink="#000000", amber="#000000", green="#000000", glow=False, off="#ffffff", offring="#000000", glyph="#ffffff"),
}
R = 12          # corner radius of the title bar
GLYPH = {"minimize": "M7 10h6", "maximize": "M7.2 7.2h5.6v5.6h-5.6z", "restore": "M7.2 7.2h5.6v5.6h-5.6z",
         "close": "M7.4 7.4l5.2 5.2M12.6 7.4l-5.2 5.2"}
COLOR = {"minimize": "amber", "maximize": "green", "restore": "green", "close": "pink"}

def frame(c, prefix, rounded=True):
    """9-part frame: rounded top corners (square when maximized), square bottom, a thin border."""
    b, a, w = c["border"], c["border_a"], c["bw"]
    # the bar is glass like the terminal under it, solid in White
    bg = f'{c["bg"]}" fill-opacity="{c.get("bg_a", 1)}'

    st = f'fill="{b}" fill-opacity="{a}"'
    h = w / 2
    parts = []
    if not rounded:   # maximized: square corners, border on the outer edges
        parts.append(f'<g id="{prefix}-topleft"><rect width="{R}" height="{R}" fill="{bg}"/><rect width="{R}" height="{w}" {st}/><rect width="{w}" height="{R}" {st}/></g>')
        parts.append(f'<g id="{prefix}-topright" transform="translate({3*R+40} 0)"><rect width="{R}" height="{R}" fill="{bg}"/><rect width="{R}" height="{w}" {st}/><rect x="{R-w}" width="{w}" height="{R}" {st}/></g>')
    # top-left / top-right corners: rounded, filled, with the border on the curve
    if rounded: parts.append(f'<g id="{prefix}-topleft"><rect x="0" y="0" width="{R}" height="{R}" fill="none"/>'
                 f'<path d="M0 {R}V{R}A{R} {R} 0 0 1 {R} 0H{R}V{R}Z" fill="{bg}"/>'
                 f'<path d="M{h} {R}A{R-h} {R-h} 0 0 1 {R} {h}" fill="none" stroke="{b}" stroke-opacity="{a}" stroke-width="{w}"/></g>')
    if rounded: parts.append(f'<g id="{prefix}-topright" transform="translate({3*R+40} 0)"><rect x="0" y="0" width="{R}" height="{R}" fill="none"/>'
                 f'<path d="M0 0A{R} {R} 0 0 1 {R} {R}H0Z" fill="{bg}"/>'
                 f'<path d="M0 {h}A{R-h} {R-h} 0 0 1 {R-h} {R}" fill="none" stroke="{b}" stroke-opacity="{a}" stroke-width="{w}"/></g>')
    # top edge, middle, sides
    parts.append(f'<g id="{prefix}-top" transform="translate({R+20} 0)"><rect width="{R}" height="{R}" fill="{bg}"/><rect width="{R}" height="{w}" {st}/></g>')
    parts.append(f'<g id="{prefix}-left" transform="translate(0 {R+20})"><rect width="{R}" height="{R}" fill="{bg}"/><rect width="{w}" height="{R}" {st}/></g>')
    parts.append(f'<g id="{prefix}-center" transform="translate({R+20} {R+20})"><rect width="{R}" height="{R}" fill="{bg}"/></g>')
    parts.append(f'<g id="{prefix}-right" transform="translate({3*R+40} {R+20})"><rect width="{R}" height="{R}" fill="{bg}"/><rect x="{R-w}" width="{w}" height="{R}" {st}/></g>')
    # bottom: square corners under the window
    y = 2 * R + 40
    parts.append(f'<g id="{prefix}-bottomleft" transform="translate(0 {y})"><rect width="{R}" height="{R}" fill="{bg}"/><rect width="{w}" height="{R}" {st}/><rect y="{R-w}" width="{R}" height="{w}" {st}/></g>')
    parts.append(f'<g id="{prefix}-bottom" transform="translate({R+20} {y})"><rect width="{R}" height="{R}" fill="{bg}"/><rect y="{R-w}" width="{R}" height="{w}" {st}/></g>')
    parts.append(f'<g id="{prefix}-bottomright" transform="translate({3*R+40} {y})"><rect width="{R}" height="{R}" fill="{bg}"/><rect x="{R-w}" width="{w}" height="{R}" {st}/><rect y="{R-w}" width="{R}" height="{w}" {st}/></g>')
    return "\n".join(parts)

def decoration(c):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{4*R+40}" height="{3*R+40}" viewBox="0 0 {4*R+40} {3*R+40}">\n'
            + frame(c, "decoration") + "\n" + frame(c, "decoration-inactive") + "\n"
            + frame(c, "decoration-maximized", rounded=False) + "\n"
            + frame(c, "decoration-maximized-inactive", rounded=False) + "\n</svg>\n")

def dot(c, kind, state, x):
    """One 20x20 button state. state: lit | hover | pressed | off"""
    col = c[COLOR[kind]]
    g = [f'<g id="{state_id(state)}-center" transform="translate({x} 0)"><rect width="20" height="20" fill="none"/>']
    if state == "off":
        if c["offring"]:
            g.append(f'<circle cx="10" cy="10" r="6.25" fill="{c["off"]}" stroke="{c["offring"]}" stroke-width="1.5"/>')
        else:
            g.append(f'<circle cx="10" cy="10" r="7" fill="{c["off"]}"/>')
    else:
        if c["glow"]:
            g.append(f'<circle cx="10" cy="10" r="10" fill="url(#halo-{kind})"/>')
        g.append(f'<circle cx="10" cy="10" r="7" fill="{col}"{" fill-opacity=\"0.8\"" if (state == "pressed" and not c["offring"]) else ""}/>')
        if state in ("hover", "pressed"):
            g.append(f'<path d="{GLYPH[kind]}" fill="none" stroke="{c["glyph"]}" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>')
    g.append("</g>")
    return "".join(g)

def state_id(s):
    return s
def button(c, kind):
    col = c[COLOR[kind]]
    defs = (f'<defs><radialGradient id="halo-{kind}"><stop offset="0.55" stop-color="{col}" stop-opacity="0.55"/>'
            f'<stop offset="1" stop-color="{col}" stop-opacity="0"/></radialGradient></defs>') if c["glow"] else ""
    # Aurorae prefixes: active (lit), hover, pressed, inactive (background window),
    # hover-inactive / pressed-inactive (pointing at a background window's dot: lit + glyph),
    # deactivated (button not available)
    states = [("active", "lit"), ("hover", "hover"), ("pressed", "pressed"), ("inactive", "off"),
              ("hover-inactive", "hover"), ("pressed-inactive", "pressed"), ("deactivated", "off"), ("deactivated-inactive", "off")]
    body = []
    for i, (prefix, look) in enumerate(states):
        body.append(dot(c, kind, look, i * 24).replace(f'id="{look}-center"', f'id="{prefix}-center"', 1))
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{len(states)*24}" height="20" viewBox="0 0 {len(states)*24} 20">\n'
            + defs + "\n" + "\n".join(body) + "\n</svg>\n")

def rc(c):
    b = c["bw"]
    return f"""[General]
ActiveTextColor=0,0,0,0
InactiveTextColor=0,0,0,0
TitleAlignment=Center
TitleVerticalAlignment=Center
Animation=120
ButtonGroupHover=false

[Layout]
BorderLeft={b}
BorderRight={b}
BorderBottom={b}
BorderTop=0
TitleEdgeTop=10
TitleEdgeBottom=10
TitleEdgeLeft=14
TitleEdgeRight=14
TitleEdgeTopMaximized=8
TitleEdgeBottomMaximized=8
TitleEdgeLeftMaximized=10
TitleEdgeRightMaximized=10
TitleBorderLeft=10
TitleBorderRight=10
TitleHeight=20
ButtonWidth=20
ButtonHeight=20
ButtonSpacing=4
ButtonMarginTop=0
ExplicitButtonSpacer=10
PaddingLeft=0
PaddingRight=0
PaddingTop=0
PaddingBottom=0
"""

for theme, c in MODES.items():
    d = os.path.join(OUT, theme)
    os.makedirs(d, exist_ok=True)
    open(os.path.join(d, "metadata.desktop"), "w").write(
        f"[Desktop Entry]\nName={c['name']}\nComment=nullos window decoration: Neon Lab dots that go quiet in background windows\n"
        f"X-KDE-PluginInfo-Name={theme}\nX-KDE-PluginInfo-Author=Null Labs\nX-KDE-PluginInfo-License=GPL-3.0-only\n")
    open(os.path.join(d, f"{theme}rc"), "w").write(rc(c))
    open(os.path.join(d, "decoration.svg"), "w").write(decoration(c))
    for kind in ("minimize", "maximize", "restore", "close"):
        open(os.path.join(d, f"{kind}.svg"), "w").write(button(c, kind))
    print(theme, "written")
