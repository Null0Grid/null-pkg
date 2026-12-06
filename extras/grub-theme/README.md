# Null Arcade - GRUB theme for nullos

Retro arcade cabinet boot menu: lit `GRUB` marquee, neon side art,
a green-phosphor CRT screen with **NULLOS 0.1**, **WINDOWS 10** and **ADVANCED**
(previous kernel, firmware setup, reboot, power off), and a `CREDIT 01 · 5` countdown.

```bash
sudo ./install.sh            # install the theme + boot menu (keeps a backup)
sudo ./install.sh --restore  # put the previous boot menu back
```

- The **Windows 10** entry finds Windows by itself on a dual-boot PC (UEFI or legacy BIOS);
  on a machine without Windows it shows a short note instead.
- Made for 1920x1080. GRUB falls back to 1600x900 / 1280x720 if the screen can't do it.
- Fonts: Press Start 2P and VT323 (SIL Open Font License 1.1), converted to GRUB's
  `.pf2` format as "Null Arcade" and "Null Term". Licenses in `null-arcade/fonts/`.

## Other Linux installs

`install.sh` runs `find-other-os.sh`, which looks at every other ext2/3/4, btrfs or xfs
partition (mounted read-only). For each one with an `os-release` file and a kernel in
its `/boot`, it adds a menu entry. The name comes from the OS's `PRETTY_NAME`. The logo
comes from the icon named on its `LOGO=` line, found in the OS's own
`/usr/share/icons/hicolor` or `/usr/share/pixmaps`. Ubuntu, Debian, Kali and Parrot
all ship one.

SVG logos (Ubuntu's, for example) need `rsvg-convert` to turn them into a PNG. Without
it, the entry uses the generic `icons/linux.png`. LUKS/LVM roots and a separate `/boot`
partition are not handled yet.

Tested: a real Ubuntu 24.04 install was found, shown with its own logo, and booted from
the menu (QEMU, GRUB 2.12).
