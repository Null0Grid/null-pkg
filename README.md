# null

The package manager for **nullos**, by **Null Labs**: a hybrid of apt (system packages) and snap (sandboxed app bundles).

## Status: v0.4
| Command | What it does |
|---|---|
| `sudo null init` | Start tracking the hand-built base system (recipes marked `base = true`) |
| `null list` | Installed packages, where they came from (`base` / `null`) and update status |
| `null list --available` | Recipes you can install |
| `null info <pkg> [--files]` | Details for one package, optionally every file it installed |
| `sudo null update` | Check release-monitoring.org for newer versions (hard timeouts, 6 at once) |
| `sudo null install <pkg>...` | Install packages **and their dependencies**: download, **verify SHA256**, build as the unprivileged `nullbuild` user, stage, record every file, install |
| `sudo null upgrade [pkg...]` | Rebuild packages whose recipe has a newer version than what's installed (default: everything `null` installed) |
| `sudo null revert <app> [--to REV]` | Switch an app back to its previous revision (or any kept one), instantly |
| `sudo null remove <pkg>` | Delete exactly the files `null` installed, then list dependencies nothing needs any more |
| `null sha256 <url>` | Recipe helper: download a file and print its SHA256 and MD5 |

`install`, `upgrade` and `remove` support `--dry-run`, which shows the full plan. `install` and `upgrade` take `--check` (run the test suites) and `-j N`; `install` also has `--reinstall` and `--force`.

`upgrade` only builds versions that are in a recipe, because only a recipe has a checked SHA256. When release-monitoring.org knows a newer release than the recipe, `upgrade` tells you so the recipe can be updated.

## Safety rules
- HTTPS downloads only, and every download must match the recipe's SHA256.
- Builds never run as root; only the final copy into `/` does.
- Every package in a plan is checked (recipe, sha256, no loops, no core packages) before anything is built.
- File conflicts with other packages stop the install before anything is written.
- Shared index files such as `/usr/share/info/dir` are updated, never replaced or deleted.
- Core toolchain packages (glibc, gcc, binutils, linux) are never installed, upgraded or removed by `null`.
- Files are replaced atomically (written to a temp name, then renamed), so running programs never see half-written files.

## Two kinds of package
| | System package (`type = "source"`) | App bundle (`type = "app"`) |
|---|---|---|
| Comes from | Source code, built on the machine | The vendor's ready-made Linux tarball |
| Lives in | `/usr`, shared | `/var/lib/null/apps/<app>/<revision>/`, self-contained |
| Outside its folder | Everything it installs | Only a launcher in `/usr/bin` and an optional menu entry |
| Upgrade | Replaces the files | Adds a revision and switches `current` to it |
| Undo | No | `null revert`; the last 2 revisions are kept |

App bundles are unpacked as `nullbuild`, then owned by root, read-only for everyone else, with setuid bits removed. `null upgrade` leaves an app you reverted alone.

## Recipes
One TOML file per package in `/var/lib/null/recipes/`.

**System package:**

```toml
name = "which"
version = "2.25"
type = "source"
source = "https://ftpmirror.gnu.org/which/which-{version}.tar.gz"
sha256 = "..."              # get it with: null sha256 <url>  (check the MD5 against the BLFS book)
depends = []                # recipe names, installed first automatically

[build]
subdir = ""                 # optional: build in a subfolder (e.g. "build")
prepare = ""                # optional: patches / sed, run in the source folder
configure = "./configure --prefix=/usr"
make = "make"               # default
check = "make check"        # only with --check
install = "make DESTDIR=$DESTDIR install"   # default

[scripts]                   # optional, run as root after the files are in place
post_install = ""           # $NULL_ROOT is the target prefix ("" on a real system)
post_remove = ""

[upstream]
anitya_name = "which"       # or anitya_id = 1234
```

**Our own .deb packages** (the null-os-art wallpapers and icons): a `source` ending in `.deb`
is unpacked with `ar` + `tar` (its Debian scripts are never run) and the build starts in its
file tree, so the install step is just `cp -a usr $DESTDIR/`. Set `[upstream] github =
"Owner/repo"` and `null update` checks that repo's latest GitHub release instead of
release-monitoring.org.

**Files with no book checksum (fonts):** `pin = "https"` lets `fill-hashes` pin a recipe that has
no book MD5 at all, from a fresh HTTPS download from the project's own site. Sources can also be
a `.zip` (unpacked with Python's zipfile) or a single `.ttf`/`.otf`/`.ttc` file.

**Plain-HTTP sources:** null only downloads over HTTPS. A few upstreams (libndp.org) have no
HTTPS at all; such a recipe can set `allow_http = true`, which only works when the recipe
already has a pinned sha256 (checked against the book's MD5 before pinning). The download is
still refused if it doesn't match that sha256 byte for byte.

**Patches:** add one `[[patch]]` table per patch, with `url` and `sha256` (and `md5` if the
book lists one). null downloads each, checks its sha256, and puts it in `$PATCHES` for the
`prepare` step (`patch -Np1 -i $PATCHES/<file>`). `fill-hashes` fills patch checksums too. BLFS
lists no MD5 for its own patches, so those get pinned from an HTTPS download from
linuxfromscratch.org, and fill-hashes tells you where the file is so you can read it first.

**App bundle:**
```toml
name = "nvim"                      # also the launcher's name: /usr/bin/nvim
version = "0.12.6"
type = "app"
source = "https://github.com/neovim/neovim/releases/download/v{version}/nvim-linux-x86_64.tar.gz"
sha256 = "..."
exec = "nvim-linux-x86_64/bin/nvim"   # the program to start, inside the bundle

[desktop]                          # optional menu entry
name = "Neovim"
terminal = true
categories = "Utility;TextEditor;"
icon = "nvim-linux-x86_64/share/icons/hicolor/128x128/apps/nvim.png"

[sandbox]                          # what it may use (see Sandbox below); sandbox = false opts out
interfaces = ["home"]
```

## Your own apps (no sudo)
Run `null install <app>` without sudo and the app is yours: its files go in
`~/Applications/.store/null/<app>` (shown as `~/Applications/<App name>/` by nullos), its
launcher in `~/.local/bin`, its menu entry in `~/.local/share/applications`, and null keeps
track of it in `~/.local/share/null/apps.db`. No password needed. `null remove` and
`null revert` work the same way without sudo, and `null list` shows your apps alongside
the system's. System packages, and apps for everyone, still use sudo.

## Sandbox (v0.5)
Every app bundle runs inside bubblewrap through `/usr/libexec/null-sandbox`. With no
interfaces it gets the system read-only, its own bundle, a private home in
`~/.var/null/<app>`, a private `/tmp` and `/run`, no network, no other processes and a
cleaned environment (no `SSH_AUTH_SOCK`, no session bus). Each interface opens one door:

| Interface | Gives |
|---|---|
| `network` | the internet and the local network |
| `wayland`, `x11` | show windows |
| `audio` | PipeWire / PulseAudio sockets |
| `gpu` | `/dev/dri` and what Mesa reads in `/sys` |
| `camera` | `/dev/video*` |
| `home` | your home, but never `~/.ssh`, `~/.gnupg`, keyrings, the wallet, other apps' `~/.var`, `~/.config/null-sandbox`, or where something could be planted to run outside the sandbox later (`~/Applications/.store`, `~/.local/bin`, menu entries, autostart, user services). Shell start-up files are still reachable, as with Flatpak's `home`: give it only to apps you trust |
| `downloads` | `~/Downloads` only |
| `removable-media` | `/run/media`, `/media` |
| `desktop` | the session bus through xdg-dbus-proxy: portals, notifications, the tray watcher; nothing else |

null writes the list to `/var/lib/null/apps/<app>/sandbox`. Your own changes go in
`~/.config/null-sandbox/<app>`, one `+interface` or `-interface` per line (Settings >
Permissions writes it; the app itself can't). `null-sandbox <app> --show` prints the rules.
An unknown interface name in a recipe stops the install. Apps installed before v0.5 get
their sandbox with `sudo null install --reinstall <app>`.

## Install
    sudo install -m755 null /usr/bin/null
    sudo install -Dm755 null-sandbox /usr/libexec/null-sandbox
    sudo install -dm755 /var/lib/null/recipes
    sudo install -m644 recipes/*.toml /var/lib/null/recipes/
    sudo null init && sudo null update && null list

## Files
| Path | Purpose |
|---|---|
| `/var/lib/null/null.db` | SQLite database (packages, upstream versions, files) |
| `/var/lib/null/recipes/` | Recipes |
| `/var/lib/null/apps/` | App bundles, one folder per revision |
| `/var/cache/null/src/` | Downloaded source archives |
| `/var/cache/null/build/` | Build folders (kept only when a build fails) |
| `/var/log/null/` | One build log per package version |

## Roadmap
~~v0.3 upgrade + dependencies~~ · ~~v0.4 app bundles + revert~~ · ~~v0.5 bubblewrap sandbox~~ · v0.6 channels + auto-refresh · v0.7 adopt · v1.0 signed prebuilt packages

## License
GPL-3.0-only. "Null", "Null Labs" and the Null mark are not covered by this license; forks must rebrand.

### Is everything from a recipe?

    null audit              # files under /usr and /opt null didn't install, changed since null started tracking
    null audit --all        # also the hand-built LFS base from before null
    null owns /usr/bin/kwin_wayland

`audit` groups what it finds by library, program or folder, and skips caches the system makes
itself (icon caches, the mime database, ld.so.cache, kernel modules, docs). Anything it lists
was put there by hand and needs a recipe.
