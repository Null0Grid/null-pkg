# Null Arcade - GRUB theme for nullos

Retro arcade cabinet boot menu: lit `NULL//OS` marquee, neon side art,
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
