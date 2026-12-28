#!/bin/sh
# Installs null itself (and its sandbox helper), and records them as the package "null",
# so null audit knows them and null owns /usr/bin/null answers.
#   sudo ./install.sh
set -e
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "run with sudo: sudo ./install.sh" >&2; exit 1; }
install -Dm755 null /usr/bin/null
install -Dm755 null-sandbox /usr/libexec/null-sandbox
V=$(sed -n 's/^VERSION = "\(.*\)"/\1/p' null)
/usr/bin/null adopt null "$V" /usr/bin/null /usr/libexec/null-sandbox
