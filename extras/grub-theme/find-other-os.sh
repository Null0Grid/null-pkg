#!/bin/bash
# Find other Linux installs on this machine and print a GRUB menu entry for each.
# Each OS supplies its own name and logo: the name comes from its os-release file,
# and the logo from the LOGO= icon name it lists there.
#
#   find-other-os.sh ICON_DIR      prints menu entries; copies each logo to ICON_DIR/<id>.png
#
# Run as root (it mounts other partitions read-only to look inside them).
# Limits: the other OS needs its kernel in its own root's /boot (the normal layout for
# Ubuntu, Debian, Kali, Parrot, Fedora...). LUKS-encrypted and LVM roots are skipped.
set -uo pipefail
icon_dir=${1:?usage: find-other-os.sh ICON_DIR}
here=$(cd "$(dirname "$0")" && pwd)
our_uuid=$(findmnt -no UUID /)
mnt=$(mktemp -d)
trap 'umount "$mnt" 2>/dev/null; rmdir "$mnt"' EXIT

log() { echo "$*" >&2; }

# Read KEY from an os-release file without running it as a script.
osr() { sed -n "s/^$1=//p" "$2" | head -1 | sed -e 's/^"//' -e 's/"$//' -e "s/^'//" -e "s/'$//"; }

# Find the OS's own logo file for icon name $1 inside the mounted root.
find_logo() {
    local name=$1 r=$mnt d
    for d in 256x256 192x192 128x128 96x96 72x72 64x64 48x48; do
        [ -f "$r/usr/share/icons/hicolor/$d/apps/$name.png" ] && { echo "$r/usr/share/icons/hicolor/$d/apps/$name.png"; return; }
    done
    [ -f "$r/usr/share/pixmaps/$name.png" ] && { echo "$r/usr/share/pixmaps/$name.png"; return; }
    for f in "$r/usr/share/icons/hicolor/scalable/apps/$name.svg" "$r/usr/share/pixmaps/$name.svg"; do
        [ -f "$f" ] && { echo "$f"; return; }
    done
}

# Turn the logo into a 64x64 PNG with its shape kept, or say why not.
make_icon() {
    local src=$1 out=$2
    case "$src" in
    *.svg)
        if command -v rsvg-convert >/dev/null; then
            rsvg-convert -w 64 -h 64 --keep-aspect-ratio -o "$out" "$src"
        elif command -v magick >/dev/null; then
            magick -background none "$src" -resize 64x64 "$out"
        else
            log "    logo is SVG and no rsvg-convert here - using the generic icon"; return 1
        fi ;;
    *)
        if command -v magick >/dev/null; then magick "$src" -resize 64x64 "$out"
        elif command -v convert >/dev/null; then convert "$src" -resize 64x64 "$out"
        else cp "$src" "$out"          # GRUB scales it down itself
        fi ;;
    esac
}

lsblk -rpno NAME | while read -r dev; do
    # ask blkid directly - it reads the disk, so it works even without udev
    fstype=$(blkid -s TYPE -o value "$dev" 2>/dev/null)
    uuid=$(blkid -s UUID -o value "$dev" 2>/dev/null)
    case "$fstype" in ext2|ext3|ext4|btrfs|xfs) ;; *) continue ;; esac
    [ -n "$uuid" ] || continue
    [ "$uuid" = "$our_uuid" ] && continue
    mount -o ro "$dev" "$mnt" 2>/dev/null || continue

    rel=$mnt/etc/os-release; [ -f "$rel" ] || rel=$mnt/usr/lib/os-release
    # os-release may be a link like ../usr/lib/os-release - read it inside the mount
    [ -L "$mnt/etc/os-release" ] && rel=$mnt/usr/lib/os-release
    if [ ! -f "$rel" ]; then umount "$mnt"; continue; fi

    id=$(osr ID "$rel" | tr -cd 'a-z0-9_-'); [ -n "$id" ] || id=linux
    name=$(osr PRETTY_NAME "$rel"); [ -n "$name" ] || name=$(osr NAME "$rel")
    logo=$(osr LOGO "$rel")
    kernel=$(cd "$mnt/boot" 2>/dev/null && ls vmlinuz-* 2>/dev/null | grep -v '\.old$' | sort -V | tail -1)
    if [ -z "$kernel" ]; then log "  $dev: $name - no kernel in /boot, skipped"; umount "$mnt"; continue; fi
    ver=${kernel#vmlinuz-}
    initrd=""
    for f in "initrd.img-$ver" "initramfs-$ver.img" "initrd-$ver"; do
        [ -f "$mnt/boot/$f" ] && { initrd=$f; break; }
    done

    class=linux
    src=""; [ -n "$logo" ] && src=$(find_logo "$logo")
    if [ -n "$src" ] && make_icon "$src" "$icon_dir/$id.png"; then
        class=$id
        log "  $dev: $name - logo ${src#$mnt}"
    else
        log "  $dev: $name - no logo found, using the generic icon"
    fi
    umount "$mnt"

    label=$(echo "$name" | tr '[:lower:]' '[:upper:]' | tr -d '"\\$')
    cat <<EOF
menuentry "$label" --class $class {
    search --no-floppy --fs-uuid --set=root $uuid
    linux /boot/$kernel root=UUID=$uuid ro quiet
EOF
    [ -n "$initrd" ] && echo "    initrd /boot/$initrd"
    echo "}"
    echo
done
