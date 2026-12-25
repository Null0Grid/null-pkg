#!/usr/bin/env python3
# Builds the nullos icon themes Null-Dark, Null-Color and Null-White.
# Each one = the mode's NullLine app icons + KDE's Breeze status / applet / device icons
# (tray, network, volume, battery...) redrawn in the mode's accent instead of grey text.
# Run as root by install.sh, on the machine, from the Breeze themes installed there.
import configparser, os, re, shutil, sys

MODES = [  # (theme, Breeze source, accent, NullLine theme it builds on)
    ("Null-Dark",  "breeze-dark", "#00e5ff", "NullLine-Focus"),
    ("Null-Color", "breeze",      "#2a85c6", "NullLine-Fun"),
    ("Null-White", "breeze",      "#000000", "NullLine-Whiteout"),
]
KINDS = ("status/", "applets/", "devices/")
# tray icons KDE keeps elsewhere (with its settings icons): recolored wherever they are
EXTRA = re.compile(r"^(preferences-desktop-notification|notification|preferences-desktop-display|video-display|"
                   r"kscreen|brightness|plasmavault|preferences-system-power|battery|weather|"
                   r"preferences-desktop-sound|audio-|network-|preferences-system-network|bluetooth|"
                   r"drive-|media-|device-notifier|klipper|edit-paste|input-keyboard|preferences-desktop-keyboard)")
ICONS = "/usr/share/icons"
TEXT = re.compile(r"(\.ColorScheme-Text\s*\{[^}]*?color\s*:\s*)#[0-9a-fA-F]{3,8}")

def recolor(svg, accent):
    # fixed colors: rename the style block so KDE doesn't paint it back in the text color
    svg = TEXT.sub(lambda m: m.group(1) + accent, svg)
    return svg.replace('id="current-color-scheme"', 'id="nullos-fixed-colors"')

for name, src, accent, base in MODES:
    srcdir = os.path.join(ICONS, src)
    idx = configparser.RawConfigParser(strict=False); idx.optionxform = str
    if not idx.read(os.path.join(srcdir, "index.theme")):
        sys.exit(f"{src} icon theme not found")
    every = [d for d in (idx.get("Icon Theme", "Directories") + "," +
                          idx.get("Icon Theme", "ScaledDirectories", fallback="")).split(",") if d]
    dirs = [d for d in every if d.startswith(KINDS)]
    extra_dirs = [d for d in every if not d.startswith(KINDS)]
    out = os.path.join(ICONS, name)
    shutil.rmtree(out, ignore_errors=True)
    n = 0
    for d in dirs:
        sd = os.path.join(srcdir, d)
        if not os.path.isdir(sd):
            continue
        os.makedirs(os.path.join(out, d), exist_ok=True)
        for f in os.listdir(sd):
            if not f.endswith(".svg"):
                continue
            try:
                svg = open(os.path.join(sd, f), encoding="utf-8").read()   # follows symlinks
            except (OSError, UnicodeDecodeError):
                continue
            open(os.path.join(out, d, f), "w", encoding="utf-8").write(recolor(svg, accent))
            n += 1
    for d in extra_dirs:   # only the named tray icons from the other folders
        sd = os.path.join(srcdir, d)
        if not os.path.isdir(sd):
            continue
        picked = [f for f in os.listdir(sd) if f.endswith(".svg") and EXTRA.match(f)]
        if not picked:
            continue
        os.makedirs(os.path.join(out, d), exist_ok=True)
        dirs.append(d)
        for f in picked:
            try:
                svg = open(os.path.join(sd, f), encoding="utf-8").read()
            except (OSError, UnicodeDecodeError):
                continue
            open(os.path.join(out, d, f), "w", encoding="utf-8").write(recolor(svg, accent))
            n += 1
    theme = configparser.RawConfigParser(); theme.optionxform = str
    inherits = ",".join([base] if os.path.isdir(os.path.join(ICONS, base)) else []) + f",{src},hicolor"
    theme["Icon Theme"] = {"Name": name.replace("-", " "),
                           "Comment": f"nullos {name[5:]} mode: NullLine apps, Breeze status icons in {accent}",
                           "Inherits": inherits.lstrip(","), "Directories": ",".join(dirs)}
    for d in dirs:
        if idx.has_section(d):
            theme[d] = dict(idx[d])
    with open(os.path.join(out, "index.theme"), "w") as fh:
        theme.write(fh, space_around_delimiters=False)
    print(f"{name}: {n} status icons in {accent}")
