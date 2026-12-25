# nullos look: Focus, Fun and Whiteout modes

Colors from the approved desktop handoff (`null-grid/nullos-desktop-handoff.md`).

| | Focus (default) | Fun | Whiteout |
|---|---|---|---|
| Background | `#0c0e16` | `#f4f8fc` / white | white |
| Text | `#e8ecf5` | `#1d2b3a` | black |
| Accent | cyan `#00e5ff` | blue `#2a85c6` | black (selection inverts) |
| Effects | blur, shadows | blur, shadows | none |

Install: `sudo ./install.sh`, then `null-mode focus` (or `fun`, `whiteout`, `status`) as your own user.

`null-mode` sets the Plasma color scheme, the UI fonts (Space Grotesk, JetBrains Mono),
the default Konsole profile and KWin effects. Once null-art is installed it also switches
the NullLine icon theme and the wallpaper. `gen.py` regenerates the color files.

## Floating bar (step 38)

`null-bar setup` replaces the current panel with the nullos bar: Null start button, Task View,
pinned Konsole / Null File / Spectacle, cpu / ram / temp readouts, the system tray (network,
volume, brightness, battery) and the clock (`HH:MM` over `dd / MM`). It floats and fits its
content. `null-bar left`, `null-bar center` (default) and `null-bar right` move it.
The start and Task View icons take their colors from the current mode.
