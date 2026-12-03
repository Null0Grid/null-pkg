# null

The package manager for **nullos**, by **Null Labs**: a hybrid of apt (system packages) and snap (sandboxed app bundles).

## Status: v0.2
| Command | What it does |
|---|---|
| `sudo null init` | Start tracking the hand-built base system (recipes marked `base = true`) |
| `null list` | Installed packages, where they came from (`base` / `null`) and update status |
| `null list --available` | Recipes you can install |
| `null info <pkg> [--files]` | Details for one package, optionally every file it installed |
| `sudo null update` | Check release-monitoring.org for newer versions (hard timeouts, 6 at once) |
| `sudo null install <pkg>` | Download, **verify SHA256**, build as the unprivileged `nullbuild` user, stage, record every file, install |
| `sudo null remove <pkg>` | Delete exactly the files `null` installed |
| `null sha256 <url>` | Recipe helper: download a file and print its SHA256 and MD5 |

`install` and `remove` support `--dry-run`. `install` also has `--check` (run the test suite), `--reinstall` and `--force`.

## Safety rules
- HTTPS downloads only, and every download must match the recipe's SHA256.
- Builds never run as root; only the final copy into `/` does.
- File conflicts with other packages stop the install before anything is written.
- Core toolchain packages (glibc, gcc, binutils, linux) are never installed, upgraded or removed by `null`.
- Files are replaced atomically (written to a temp name, then renamed), so running programs never see half-written files.

## Recipes
One TOML file per package in `/var/lib/null/recipes/`:

```toml
name = "which"
version = "2.25"
type = "source"
source = "https://ftpmirror.gnu.org/which/which-{version}.tar.gz"
sha256 = "..."              # get it with: null sha256 <url>  (check the MD5 against the BLFS book)
depends = []

[build]
subdir = ""                 # optional: build in a subfolder (e.g. "build")
prepare = ""                # optional: patches / sed, run in the source folder
configure = "./configure --prefix=/usr"
make = "make"               # default
check = "make check"        # only with --check
install = "make DESTDIR=$DESTDIR install"   # default

[upstream]
anitya_name = "which"       # or anitya_id = 1234
```

## Install
    sudo install -m755 null /usr/bin/null
    sudo install -dm755 /var/lib/null/recipes
    sudo install -m644 recipes/*.toml /var/lib/null/recipes/
    sudo null init && sudo null update && null list

## Files
| Path | Purpose |
|---|---|
| `/var/lib/null/null.db` | SQLite database (packages, upstream versions, files) |
| `/var/lib/null/recipes/` | Recipes |
| `/var/cache/null/src/` | Downloaded source archives |
| `/var/cache/null/build/` | Build folders (kept only when a build fails) |
| `/var/log/null/` | One build log per package version |

## Roadmap
v0.3 upgrade + dependencies · v0.4 app bundles + revert · v0.5 bubblewrap sandbox · v0.6 channels + auto-refresh · v0.7 adopt · v1.0 signed prebuilt packages

## License
GPL-3.0-only. "Null", "Null Labs" and the Null mark are not covered by this license; forks must rebrand.
