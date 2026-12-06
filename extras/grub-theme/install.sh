#!/bin/bash
# Install the Null Arcade GRUB theme and the nullos boot menu. Run as root.
#   sudo ./install.sh            install, keeping a backup of the old menu
#   sudo ./install.sh --restore  put the backed-up menu back
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cfg=/boot/grub/grub.cfg
backup=/boot/grub/grub.cfg.before-null-arcade
dest=/boot/grub/themes/null-arcade

[ "$(id -u)" -eq 0 ] || { echo "run this with sudo"; exit 1; }

if [ "${1:-}" = "--restore" ]; then
    [ -f "$backup" ] || { echo "no backup at $backup"; exit 1; }
    cp -v "$backup" "$cfg"
    echo "restored the previous boot menu"
    exit 0
fi

command -v grub-script-check >/dev/null || { echo "grub-script-check not found - install GRUB first"; exit 1; }

root_uuid=$(findmnt -no UUID /)
root_partuuid=$(findmnt -no PARTUUID /)
kernel=$(ls /boot/vmlinuz-* | grep -v '\.old$' | sort -V | tail -1)
[ -n "$root_uuid" ] && [ -n "$root_partuuid" ] && [ -n "$kernel" ] || { echo "could not work out the root disk or kernel"; exit 1; }

echo "root UUID      $root_uuid"
echo "root PARTUUID  $root_partuuid"
echo "kernel         $kernel"

install -d "$dest"
cp -r "$here/null-arcade/." "$dest/"
find "$dest" -type d -exec chmod 755 {} + ; find "$dest" -type f -exec chmod 644 {} +

others=$(mktemp)
echo "looking for other operating systems..."
"$here/find-other-os.sh" "$dest/icons" > "$others" || true
find "$dest/icons" -type f -exec chmod 644 {} +

new=$(mktemp)
sed -e "s|@ROOT_UUID@|$root_uuid|g" -e "s|@ROOT_PARTUUID@|$root_partuuid|g" -e "s|@KERNEL@|$kernel|g" \
    "$here/grub.cfg.in" | sed -e "/^#@OTHER_OS@$/r $others" -e "/^#@OTHER_OS@$/d" > "$new"
grub-script-check "$new"            # stop here if the menu has a syntax error

[ -f "$backup" ] || cp -v "$cfg" "$backup"
install -m 644 "$new" "$cfg"
rm -f "$new" "$others"
echo "ok - Null Arcade installed. Reboot to see it. Undo with: sudo $0 --restore"
