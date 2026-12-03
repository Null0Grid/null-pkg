# null

The package manager for **nullos**, by **Null Labs**: a hybrid of apt (system packages) and snap (sandboxed app bundles).

## Status
v0.1.1: `null init`, `null list`, `null info <pkg>`, `null update` (checks release-monitoring.org for newer versions).

## Install
    sudo install -m755 null /usr/bin/null
    sudo install -dm755 /var/lib/null/recipes
    sudo install -m644 recipes/*.toml /var/lib/null/recipes/
    sudo null init && sudo null update && null list

## License
GPL-3.0-only. "Null", "Null Labs" and the Null mark are not covered by this license; forks must rebrand.
