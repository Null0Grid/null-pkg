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

### The start menu (`plasmoids/org.nullos.start`)

Settings > Taskbar > Start menu, or `null-bar start terminal|grid|rail|hud|kickoff`:

| Look | What it is |
|---|---|
| Terminal | a prompt (`admin@nullos $`), pinned apps as key caps (Alt + the letter), recent files as lines, power as words |
| Grid | a search bar, pinned apps as tiles, All apps, recent files, you and a power button; opens in the middle of the screen above the bar, like Windows |
| Rail | a slim rail (all apps, pinned, recent files, your files, you, power) beside an A–Z list |
| HUD | covers the screen: pinned apps on a ring around the Null mark, search in the middle, power at the top of the ring (lock, sleep, restart, shut down), every app a click away |
| KDE menu | Plasma's own Kickoff, as before (the default) |

Null Start is one widget with four looks: switching between them changes it at once;
switching to or from Kickoff rebuilds the bar. Apps, search, recent files and pinned apps come
from Plasma's own Kicker models (the ones Kickoff uses), power from Plasma's session
management, and the Meta key opens it (`X-Plasma-Provides: org.kde.plasma.launchermenu`).
Right-click an app for Pin to Start, Add to desktop and Pin to taskbar; pinned apps are its own list (first run: Null File,
Konsole, Settings and a few more if installed).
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

Pages are grouped like KDE's, with a search box.

| Group | Page | What it does | Through |
|---|---|---|---|
| Network | Wi-Fi & Network | nearby networks, connect, join with a password, forget; wired status | nmcli; NetworkManager over D-Bus for passwords |
| | Bluetooth & Signals | Bluetooth devices: name, MAC, maker, Classic/LE, 2.4 GHz, RSSI; pair, connect, forget. Wi-Fi access points: BSSID, maker, band, MHz, channel | BlueZ over D-Bus; nmcli; hwdata's oui.txt |
| Hardware | Display | resolution, refresh rate, scale, brightness | kscreen-doctor |
| | Sound | output and input device, volume, mute | pactl (PipeWire) |
| | Mouse & Touchpad | which mice and touchpads work (see below); per device: on/off, speed, acceleration, left-handed, natural scrolling, scroll speed; touchpads: tap to click, off while typing, two-finger scrolling; double-click speed | KWin's input devices over D-Bus (KWin saves to kcminputrc); kdeglobals |
| | Keyboard | which keyboards work (see below); layouts (add, remove, main one), hold-a-key, repeat delay and speed, Num Lock at start, Caps Lock and Compose keys, test box; shortcuts open KDE's editor | kxkbrc + KWin's reloadConfig; kcminputrc; xkb's evdev.lst |
| | Printers | printers, default, test page, queue, add a network printer (driverless IPP Everywhere), remove; offers to install CUPS when missing | lpstat, lpoptions, lp, cancel; lpadmin via pkexec |
| Look | Appearance | Dark / Color / White | null-mode |
| | Taskbar | wall, floating or full, hiding | null-bar |
| | Login & Loading | login screen (seven nullos styles) and loading screen (those seven, plus Terminal, Pulse, Scan and Minimal), picked on their own from pictures that play when you hover them, in the mode's look or a fixed one; other SDDM themes, other splashes, none; test and preview | null-login; /etc/sddm.conf.d via pkexec tee |
| Apps | Default Apps | browser, email, files, terminal, text, pictures, video, music, PDF | ~/.config/mimeapps.list, kdeglobals |
| | Apps & Updates | check, install updates, install and remove apps | null via pkexec (builds as the null-build service, log in /var/log/null-build.log) |
| | Autostart | apps that open at sign-in; switch off system ones | ~/.config/autostart |
| | Notifications | Do Not Disturb (1 h, 4 h, till morning, till off), where pop-ups show and for how long, test, what's quiet when presenting, low-priority, progress, badges | plasmanotifyrc (Plasma watches it) |
| Security | Permissions | camera, microphone, location, notifications, screenshots, background, screen sharing per app | the portal permission store over D-Bus |
| | Screen Locking | lock after, lock on wake, grace period, lock now | kscreenlockerrc |
| Language & Time | Region & Language | display language; region, numbers, dates, currency, measurement, paper; build more locales | plasma-localerc; localedef via pkexec |
| | Spell Check | language, check as you type, skip caps / run-together words | Sonnet (QSettings), aspell |
| | Date & Time | time zone by city (looked up online), or on a world map when offline; internet time, set by hand, 24-hour and seconds on the bar | Open-Meteo's geocoder via curl (only the city name is sent); zone1970.tab for the map; timedatectl; the bar clock's config |
| | Day-Night Cycle | day and night modes, when night is (location or times), night light | kdeglobals, knighttimerc, kwinrc |
| System | Storage | free space per drive, what fills your home folder, drives plugged in (open, eject), empty the Trash, clear caches | df, du, lsblk, udisksctl |
| | Accessibility | text and pointer size, animations, zoom, inverted colors, color-blindness filter, screen reader (Orca), sticky / slow / bounce keys, visual bell | kdeglobals, kcminputrc, kaccessrc, kwinrc + KWin reconfigure |
| | About this System | versions, hardware, rename the computer | hostnamectl via pkexec |
| | Power Management | dim, screen off, sleep, power button, lid; plugged in / on battery | powerdevilrc |
| | Users | picture, full name, password | ~/.face.icon; chfn, chpasswd via pkexec (password on stdin) |
| | Session | on sign-in: reopen / saved / empty; confirm; sign out, restart, shut down | ksmserverrc; org.kde.Shutdown |

### The lock screen (`login/lockscreen/`)

The lock screen is Plasma's screen locker, not SDDM, and takes its look from the Plasma theme.
`install.sh` copies the login theme into each nullos theme's `contents/lockscreen` with
`LockScreen.qml`, which stands in for SDDM (same names: `sddm`, `keyboard`, `config`) so every
login style works unchanged, and unlocks through the locker's `authenticator`. Only the person
who locked can unlock; there are no power buttons while locked. `nullos-login-look` writes
`Choice.js` (look, style, computer name), so it always matches the login screen.
If it ever won't unlock: from SSH, `loginctl unlock-session` (or `loginctl unlock-sessions`).

### Which keyboards and mice work (`input-guard/`)

`null-input-guard` (in `/usr/libexec`) decides which keyboards, mice and touchpads work. udev runs
it whenever one comes or goes. A device that must not work is switched off in the kernel
(`/sys/class/input/inputN/inhibited`), so its keys reach nothing: not the desktop, the login
screen or a console. Settings > Keyboard and Mouse & Touchpad are built around it: a **Main**
device (just a title for the first one), **Add keyboard / Add mouse** (lists what is plugged in but
not added; adding asks for your password), and a green box picking the device whose **options**
follow: its ID (Bluetooth MAC, or USB IDs and serial), On/Off, and for a keyboard its own
**Layout** (with **Detect**: press Q, Z and the key right of left Shift), for a mouse its speed and
scrolling. Typing and Extra keys stay shared by every keyboard; Linux has no per-keyboard
repeat speed or Caps Lock.

Each keyboard's layout lives in `~/.config/nullos-keyboards.json`, by its ID. `null-input-watch`
(a root service) notes which keyboard you typed on last in `/run/nullos/active-keyboard`, only its
ID and never the keys, and `nullos-keyboard-layouts` (in your session) switches Plasma to that
keyboard's layout. The first key on a newly used keyboard may still use the old layout.

- **Block new keyboards and mice**: anything plugged in (USB) or connected (Bluetooth) later
  stays off, with a notification, until you press Allow. That needs your password, so a device
  can't allow itself. Turning it on allows what is plugged in at that moment.
- Each allowed device has its own switch; two work at once only if both are on. Forget removes it.
- The built-in keyboard and touchpad are **Always on** or **Off while another works**: then you
  can rest things on the laptop's keyboard, and it comes back when the other one is gone.
- There's always one keyboard and one mouse or touchpad: it refuses to switch off or remove the
  last working one, and Settings greys out that switch. In a virtual machine the PS/2 mouse
  doesn't count (VirtualBox moves the USB tablet, not it).
- Locked out anyway (your only allowed keyboard broke)? Add `nullos.input=open` to the kernel line
  at the boot menu: everything works for that boot.
- Never touched: the power button, lid, sound jacks, and virtual devices made by programs.
- Limit: a device is known by its USB IDs and serial, or its Bluetooth address. A malicious USB
  device that copies the exact IDs of a keyboard you allowed gets in.

The rules live in `/etc/nullos/input-guard.json`.

The offline map's dots (`settings/qml/WorldDots.js`) are made by `settings/make-worldmap.py`
from Natural Earth's 110m land outlines (public domain).

Every change applies at once. KDE's System Settings is removed (`sudo null remove systemsettings`); `systemsettings` is now
a small redirect (`settings/systemsettings`) that opens the matching nullos page when Plasma
calls it with a KDE page name, or KDE's standalone page (`kcmshell6`) where nullos has none.
`install.sh` builds it with cmake. `null list --json` gives the
Apps page its data.

`null-bar place bottom|left|right [float|full]` moves it (see nullos Settings below).

### The start menu (`plasmoids/org.nullos.start`)

Settings > Taskbar > Start menu, or `null-bar start terminal|grid|rail|hud|kickoff`:

| Look | What it is |
|---|---|
| Terminal | a prompt (`admin@nullos $`), pinned apps as key caps (Alt + the letter), recent files as lines, power as words |
| Grid | a search bar, pinned apps as tiles, All apps, recent files, you and a power button; opens in the middle of the screen above the bar, like Windows |
| Rail | a slim rail (all apps, pinned, recent files, your files, you, power) beside an A–Z list |
| HUD | covers the screen: pinned apps on a ring around the Null mark, search in the middle, power at the top of the ring (lock, sleep, restart, shut down), every app a click away |
| KDE menu | Plasma's own Kickoff, as before (the default) |

Null Start is one widget with four looks: switching between them changes it at once;
switching to or from Kickoff rebuilds the bar. Apps, search, recent files and pinned apps come
from Plasma's own Kicker models (the ones Kickoff uses), power from Plasma's session
management, and the Meta key opens it (`X-Plasma-Provides: org.kde.plasma.launchermenu`).
Right-click an app for Pin to Start, Add to desktop and Pin to taskbar; pinned apps are its own list (first run: Null File,
Konsole, Settings and a few more if installed).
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
`~/.config/nullos-bar` (`null-bar status` prints it).

Rearranging: Settings > Taskbar > Rearrange (or `null-bar edit`) turns on Plasma's edit mode;
drag apps, the readouts, notifications, the tray and the clock, then Done. Notifications have
their own place on the bar (out of the tray) so they can move too. Every rebuild (moving the
bar, switching to or from KDE's menu) first reads your order and pinned apps from Plasma into
`~/.config/nullos-bar-layout` and builds in that order; widgets you added come back too.
`null-bar reset` goes back to nullos's own order.

The desktop works like Windows: whatever is in your Desktop folder shows as an icon, lined up
from the top left. In the start menu (any look, KDE's too), right-click an app and pick
**Add to desktop**; drag files there, or right-click the desktop for New. `null-desktop`
clears the fixed shortcut columns an earlier nullos placed.

## Sign-in styles

Seven ways to sign in. Each is a login screen and the splash that carries on from it, in all three modes:

| `null-login` | Login | Splash |
|---|---|---|
| `horizon` (default) | the nullos prompt on the horizon | the horizon is the loading bar |
| `arcade` | the boot menu's cabinet: 1UP, insert password | a row of blocks fills up |
| `city` | the rooftop sign over a dark city | the power comes on floor by floor |
| `holo` | a heads-up display; each key turns the rings | the lamps count up inside the finished Null mark |
| `plain` | flat background, account picture, name, password box | a name and a progress bar |
| `card` | a sign-in box in the middle | the same box with a progress bar |
| `side` | a panel on the left, the wallpaper on the right | the same panel with a progress bar |

`null-login holo` sets both screens; `null-login login holo` and `null-login loading city` set one, so
they can be mixed. Settings > Login & Loading shows all of them as pictures and runs the same command.
`null-login test city` plays a splash without signing out. The password handling is one shared
core (`login/theme/Main.qml`, `styles/common`); a style is only `styles/<name>/Login.qml` and
`Splash.qml`. If one fails to load, the login falls back to horizon. `make-styles.py` redraws
the City and Holo pictures.

## Login screen (SDDM)

`login/theme` is our own SDDM theme. The form is the nullos prompt, on the same horizon and
with the same mark as the splash that follows:

    ┌──(admin<mark>nullos)-[sign in]
    └─$ ••••••••

Press the name (or the Up key) to pick another user or type one. Sleep, restart and shut down are bottom right;
sessions and keyboard layouts show bottom left when there is more than one. `null-mode` switches
its look through `nullos-login-look`. Test it in a window (nothing really signs in):

    sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/nullos

Back to KDE's login screen: `sudo rm /etc/sddm.conf.d/20-nullos-theme.conf`

## Sign-in screen (splash)

`splash/Splash.qml` loads one of the animations in `splash/animations/` (Horizon, Terminal,
Pulse, Scan, Minimal; they share `Progress.qml`), chosen with `null-login loading pulse` or in
Settings > Login & Loading and kept
in `~/.config/nullos-splash.conf` (`[Splash] animation=`). `make-splash.py` copies `splash/`
into each mode's Global Theme.

Between the login screen and the desktop, nullos shows its own splash instead of KDE's logo.
The mark glitches in, and the horizon line is the loading bar: it draws outwards as Plasma
reports its startup steps. At the last step the picture becomes the mode's Horizon wallpaper.
`null-mode` switches it with the mode. See it without signing out (closes by itself in 8 seconds):

    ksplashqml org.nullos.dark.desktop --test

Edit `splash/Splash.qml` or `make-splash.py`, then run `python3 make-splash.py`: it rebuilds
the pictures from the Horizon wallpapers and copies everything into the three Global Themes.

## ~/Applications

Like Program Files on Windows: one folder per installed app, with the app's real files
(`~/Applications/Obsidian/`, `~/Applications/Neovim/`). Flatpak keeps your apps in
`~/Applications/.store/flatpak` (`FLATPAK_USER_DIR`, set for the session by
`61-nullos-applications.conf` and for shells by `/etc/profile.d/nullos-applications.sh` and
`/etc/zsh/zshenv`), so installing needs no password. `nullos-applications` adds Flathub for
you once and keeps the folders in step; the `nullos-applications.path` user unit runs it
whenever an app comes or goes. Apps still start from the menu, the taskbar or a shortcut,
in their sandbox. A real folder of yours with the same name is never touched.

## Status icons in the accent

`make-status-icons.py` (run by install.sh) builds the icon themes Null-Dark, Null-Color and
Null-White: the mode's NullLine app icons plus Breeze's status, applet and device icons (tray,
network, volume, battery) redrawn in the accent, cyan, blue or black, instead of grey.

## Desktop shortcuts (step 41)

`null-desktop` puts the system shortcuts (nullos, Home, Null File, Terminal, Trash) in a
column on the left and the app shortcuts (Null Grid, VS Code, Obsidian, Steam, Discord,
Settings) in a frameless column on the right edge, at 64 px. An app's shortcut appears once
the app is installed: run `null-desktop` again after installing one.

## Null Store

`null-store` (store/): apps from null's app recipes and Flathub in one place, in the
Settings layout with the Neon Lab title, featured banner and app tiles (design C). Discover
(picks in `store-featured.json`), one search across both (nullos first), each app's page with
its sandbox in words, and Installed with Update all. It installs your own apps with
`flatpak --user` (into ~/Applications/.store/flatpak) and `null` without sudo; system-wide null
apps go through pkexec. `null-store-backend` (in /usr/libexec) reads the Flathub listing that
Flatpak keeps (AppStream) and caches it in ~/.cache/null-store; it checks for updates on its own
every 6 hours. Open it on a page: `null-store --page updates`, `--app flathub:<id>`, or
`null-store file.flatpakref`.

Null Labs' own apps (Null Notes, Null Drive, Null Scribe, Null Grid, Null File Neon, NULL // PLAY;
the OURS list in null-store-backend) are nullos apps in the Store, in their own "Made by Null
Labs" row: installed from each repo's latest GitHub release the same way as community apps
(below), into ~/Applications/.store/null/<name>, with a sandbox that fits each app (Drive gets
the network and your home folder, for example). A new GitHub release is an update.

Community apps: the Store also lists the AppImageHub catalog (appimage.github.io, about 5,000
AppImages whose releases are on GitHub), tagged Community. Installing one takes the latest
GitHub release's x86_64 AppImage, checks it against the sha256 GitHub publishes for it (or the
release's checksum file; with neither it refuses), and keeps it in
~/Applications/.store/null/ai-<name> (the version before stays for one update), with a menu
entry that runs it through null-sandbox: windows, sound, GPU and the desktop portals, but no
network and no home folder until you allow them on its page (~/.config/null-sandbox/ai-<name>).
Updates come from its GitHub releases, checked with the rest. Its data stays in
~/.var/null/ai-<name> when you remove it.
