# nullos look: Dark, Color and White modes

Colors from the approved desktop handoff (`null-grid/nullos-desktop-handoff.md`).

| | Dark (default) | Color | White |
|---|---|---|---|
| Background | `#0c0e16` | `#f4f8fc` / white | white |
| Text | `#e8ecf5` | `#1d2b3a` | black |
| Accent | cyan `#00e5ff` | blue `#2a85c6` | black (selection inverts) |
| Effects | blur, shadows | blur, shadows | none |

Install: `sudo ./install.sh`, then `null-mode dark` (or `color`, `white`, `status`) as your own user.
The modes were called Focus, Fun and Whiteout until Dec 25, 2026; those names still work,
and null-os-art still uses them for its icon themes and wallpapers (NullLine-Focus, Null-Fun-...).

`null-mode` sets the Plasma color scheme, the UI fonts (Space Grotesk, JetBrains Mono),
the default Konsole profile and KWin effects. Once null-art is installed it also switches
the NullLine icon theme and the wallpaper. `gen.py` regenerates the color files.

## Floating bar (step 38)

`null-bar setup` replaces the current panel with the nullos bar: Null start button, Task View,
pinned Konsole / Null File / Spectacle, cpu / ram / temp readouts, the system tray (network,
volume, brightness, battery) and the clock (`HH:MM` over `dd / MM`). It floats and fits its
content. `null-bar place bottom|left|right [float|full]` moves it (see nullos Settings below).
The start and Task View icons take their colors from the current mode.

## System Settings (Quick Settings)

The modes are also Global Themes (`lookandfeel/org.nullos.{dark,color,white}.desktop`), and the
`plasma-desktop` recipe patches Quick Settings so its three theme boxes are Null Dark, Null Color
and Null White instead of Light / Dark / Automatic. Picking one there applies the colors and
icons; the `nullos-mode-sync` user service then runs `null-mode sync`, which does the rest
(wallpaper, Konsole profile, effects, bar icons). `null-mode` in turn tells Settings which mode
is active, so both stay in step.

## nullos Settings (step 45)

`settings/` is our own settings app, `null-settings` (the desktop's Settings shortcut;
`null-settings --page about` opens one page). It replaces KDE's System Settings in the menus.

| Page | What it does | Through |
|---|---|---|
| Wi-Fi & Network | nearby networks, connect, join with a password, forget; wired status | nmcli; NetworkManager over D-Bus for passwords |
| Display | resolution, refresh rate, scale, brightness | kscreen-doctor |
| Sound | output and input device, volume, mute | pactl (PipeWire) |
| Appearance | Dark / Color / White | null-mode |
| Taskbar | wall (left, bottom, right), floating or full, hiding | null-bar |
| Apps & Updates | check, install updates, install and remove apps | null (pkexec; builds run as the null-build service, log in /var/log/null-build.log) |
| Users | picture (~/.face.icon), full name, password | chfn, chpasswd (pkexec; the password goes on stdin) |
| About | nullos, kernel, Plasma, Qt and null versions; hardware; rename the computer | hostnamectl (pkexec) |

Every change applies at once. `install.sh` builds it with cmake. `null list --json` gives the
Apps page its data.

`null-bar place bottom|left|right [float|full]` moves it (see nullos Settings below).
The start and Task View icons take their colors from the current mode.

## System Settings (Quick Settings)

The modes are also Global Themes (`lookandfeel/org.nullos.{dark,color,white}.desktop`), and the
`plasma-desktop` recipe patches Quick Settings so its three theme boxes are Null Dark, Null Color
and Null White instead of Light / Dark / Automatic. Picking one there applies the colors and
icons; the `nullos-mode-sync` user service then runs `null-mode sync`, which does the rest
(wallpaper, Konsole profile, effects, bar icons). `null-mode` in turn tells Settings which mode
is active, so both stay in step.

## nullos Settings (step 45)

`settings/` is our own settings app, `null-settings` (the desktop's Settings shortcut opens
it). **Appearance** picks the mode; **Taskbar** picks the wall (left, bottom, right), the
style (floating in the middle of the wall, or full length with the icons still centred) and
the hiding. A click applies at once through `null-mode` or `null-bar`. **More settings**
opens KDE's System Settings for Wi-Fi, displays and the rest. `install.sh` builds it with cmake.

`null-bar place bottom|left|right [float|full]` moves the bar; it keeps where the bar is in
`~/.config/nullos-bar` (`null-bar status` prints it), and `null-desktop` keeps the desktop
shortcuts clear of a bar on a side wall.

## Status icons in the accent

`make-status-icons.py` (run by install.sh) builds the icon themes Null-Dark, Null-Color and
Null-White: the mode's NullLine app icons plus Breeze's status, applet and device icons (tray,
network, volume, battery) redrawn in the accent, cyan, blue or black, instead of grey.

## Desktop shortcuts (step 41)

`null-desktop` puts the system shortcuts (nullos, Home, Null File, Terminal, Trash) in a
column on the left and the app shortcuts (Null Grid, VS Code, Obsidian, Steam, Discord,
Settings) in a frameless column on the right edge, at 64 px. An app's shortcut appears once
the app is installed: run `null-desktop` again after installing one.
