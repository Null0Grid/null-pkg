#!/bin/sh
# Installs the nullos look (checklist step 37): three Plasma color schemes, three
# Konsole profiles and the null-mode switch. Run from this folder:  sudo ./install.sh
# Then, as yourself:  null-mode focus
set -e
cd "$(dirname "$0")"
[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
install -d /usr/share/color-schemes /usr/share/konsole
install -m644 color-schemes/*.colors /usr/share/color-schemes/
install -m644 konsole/*.colorscheme konsole/*.profile /usr/share/konsole/
install -m755 null-mode /usr/bin/null-mode
echo "installed: Null Focus, Null Fun, Null Whiteout"
echo "now run (as yourself, not sudo):  null-mode focus"
