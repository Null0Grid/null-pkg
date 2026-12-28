#!/bin/sh
# Installs the nullos look (checklist step 37): three Plasma color schemes, three
# Konsole profiles, the null-mode switch and the floating bar (null-bar). Run from this folder:  sudo ./install.sh
# Then, as yourself:  null-mode focus
set -e
cd "$(dirname "$0")"
[ "$(id -u)" -eq 0 ] || { echo "run with sudo" >&2; exit 1; }
install -d /usr/share/color-schemes /usr/share/konsole
install -m644 color-schemes/*.colors /usr/share/color-schemes/
# the modes were renamed (Focus/Fun/Whiteout -> Dark/Color/White): drop the old files
rm -f /usr/share/color-schemes/NullFocus.colors /usr/share/color-schemes/NullFun.colors /usr/share/color-schemes/NullWhiteout.colors
rm -f /usr/share/konsole/NullFocus.colorscheme /usr/share/konsole/NullFun.colorscheme /usr/share/konsole/NullWhiteout.colorscheme
rm -f "/usr/share/konsole/Null Focus.profile" "/usr/share/konsole/Null Fun.profile" "/usr/share/konsole/Null Whiteout.profile"
install -m644 konsole/*.colorscheme konsole/*.profile /usr/share/konsole/
install -m755 null-mode /usr/bin/null-mode
# Konsole keeps its own toolbars (an earlier version replaced its layout files to hide them)
rm -f /usr/share/kxmlgui5/konsole/konsoleui.rc /usr/share/kxmlgui5/konsole/sessionui.rc
# Null Mono: JetBrains Mono plus the Null mark at U+E900 (built from Null OS's patch-font.py;
# OFL), for the prompt and fastfetch
install -d /usr/share/fonts/null-mono
install -m644 fonts/NullMono-*.ttf fonts/OFL.txt /usr/share/fonts/null-mono/
fc-cache -f /usr/share/fonts/null-mono >/dev/null 2>&1 || true
# fastfetch with the Null logo (step 44)
install -d /usr/share/nullos /etc/xdg/fastfetch
install -m644 fastfetch/fastfetch-logo.txt /usr/share/nullos/
install -m644 fastfetch/config.jsonc /etc/xdg/fastfetch/config.jsonc
# the floating bar (step 38)
install -d /usr/share/nullos /usr/share/icons/hicolor/scalable/apps /usr/share/applications
install -m644 bar/nullos-bar.js /usr/share/nullos/
rm -f /usr/share/nullos/nullos-tray.js   # replaced by a config edit in null-bar
rm -f /usr/share/icons/hicolor/scalable/apps/nullos-taskview.svg   # renamed to nullos-task-view
install -m644 bar/*.desktop /usr/share/applications/
# the bar's own widgets: Null Stats (2x2 readout) and Null Levels (vol / bri / bat)
for w in plasmoids/*/; do d=/usr/share/plasma/plasmoids/$(basename $w); rm -rf $d; cp -r $w $d; done
install -m644 icons/*.svg /usr/share/icons/hicolor/scalable/apps/
# base icon theme the NullLine themes inherit from (null-os-art v1.0.0 has none)
install -d /usr/share/icons/NullLine/scalable/apps && install -m644 icons/NullLine/index.theme /usr/share/icons/NullLine/
rm -f /usr/share/icons/NullLine/scalable/apps/org.kde.spectacle.svg   # moved into each mode's theme
# icons NullLine doesn't draw (Screenshot, Home, Trash), in each theme's style (make-app-icons.py)
for m in Focus Fun Whiteout; do
  [ -d /usr/share/icons/NullLine-$m/scalable/apps ] && install -m644 icons/apps/NullLine-$m/*.svg /usr/share/icons/NullLine-$m/scalable/apps/
done
# Null File Phosphor asks for its own colored icon; on nullos it uses the mode's NullLine
# null-file icon instead (/usr/local/share comes before /usr/share)
if [ -f /usr/share/applications/null-file-phosphor.desktop ]; then
  install -d /usr/local/share/applications
  sed 's/^Icon=.*/Icon=null-file/' /usr/share/applications/null-file-phosphor.desktop > /usr/local/share/applications/null-file-phosphor.desktop
fi
install -m755 bar/null-bar /usr/bin/null-bar
# nullos Settings, our own settings app (step 45): mode and taskbar, built here
find /usr/lib /usr/lib64 -name kcm_nullos.so -delete 2>/dev/null || true   # an earlier version was a System Settings page
rm -f /usr/share/applications/kcm_nullos.desktop
B=$(mktemp -d)
cmake -S settings -B "$B" -D CMAKE_INSTALL_PREFIX=/usr -D CMAKE_BUILD_TYPE=Release -Wno-dev >/dev/null
cmake --build "$B" -j"$(nproc)" >/dev/null
cmake --install "$B" >/dev/null
rm -rf "$B"
echo "nullos Settings installed (null-settings)"
# Null Store (step 48b): apps from null and Flathub, built the same way
B=$(mktemp -d)
cmake -S store -B "$B" -D CMAKE_INSTALL_PREFIX=/usr -D CMAKE_BUILD_TYPE=Release -Wno-dev >/dev/null
cmake --build "$B" -j"$(nproc)" >/dev/null
cmake --install "$B" >/dev/null
rm -rf "$B"
update-desktop-database -q /usr/share/applications 2>/dev/null || true
gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor 2>/dev/null || true
echo "Null Store installed (null-store)"
# nullos Settings replaces KDE's System Settings. Once KDE's is removed
# (sudo null remove systemsettings), "systemsettings" opens the matching nullos page, since
# parts of Plasma still call it (Configure Display Settings, the volume popup's Configure...)
install -d /usr/local/share/applications
if [ -x /usr/bin/systemsettings ] && head -c 4 /usr/bin/systemsettings | grep -q "ELF"; then
  # KDE's is still installed: keep it out of the menus and search
  for f in systemsettings.desktop org.kde.systemsettings.desktop kdesystemsettings.desktop; do
    [ -f /usr/share/applications/$f ] && { sed '/^NoDisplay=/d' /usr/share/applications/$f; echo NoDisplay=true; } > /usr/local/share/applications/$f
  done
  echo "KDE's System Settings is still installed; remove it with: sudo null remove systemsettings (then run this again)"
else
  install -m755 settings/systemsettings /usr/bin/systemsettings
  rm -f /usr/local/share/applications/systemsettings.desktop /usr/local/share/applications/org.kde.systemsettings.desktop /usr/local/share/applications/kdesystemsettings.desktop
  # and KDE's app IDs, for the parts of Plasma that look System Settings up by name instead of
  # running it: they find nullos Settings (hidden from menus: nullos-settings.desktop is the entry)
  for id in org.kde.systemsettings systemsettings; do
    install -m644 settings/org.kde.systemsettings.desktop /usr/share/applications/$id.desktop
  done
  update-desktop-database -q /usr/share/applications 2>/dev/null || true
fi
# the desktop (step 41): your Desktop folder as icons; null-desktop clears the old shortcut columns
install -m644 desktop/nullos-desktop.js /usr/share/nullos/
install -m755 desktop/null-desktop /usr/bin/null-desktop
# the fixed shortcut columns are gone (the desktop shows your Desktop folder, Windows-style):
# drop the services that kept them in place
systemctl --global disable nullos-desktop.service nullos-desktop-refit.path >/dev/null 2>&1 || true
rm -f /usr/lib/systemd/user/nullos-desktop.service /usr/lib/systemd/user/nullos-desktop-refit.path /usr/lib/systemd/user/nullos-desktop-refit.service
gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor 2>/dev/null || true
# window decorations (design #8: Neon Lab dots, quiet in background windows)
install -d /usr/share/aurorae/themes
for d in decorations/*/; do t=/usr/share/aurorae/themes/$(basename $d); rm -rf $t; cp -r $d $t; done
# the three modes as Global Themes, so System Settings > Quick Settings offers them
install -d /usr/share/plasma/look-and-feel
for lnf in lookandfeel/*/; do d=/usr/share/plasma/look-and-feel/$(basename $lnf); rm -rf $d; cp -r $lnf $d; done
kwriteconfig6 --file /etc/xdg/kdeglobals --group KDE --key LookAndFeelPackage org.nullos.dark.desktop
kwriteconfig6 --file /etc/xdg/kdeglobals --group KDE --key DefaultDarkLookAndFeel org.nullos.dark.desktop
kwriteconfig6 --file /etc/xdg/kdeglobals --group KDE --key DefaultLightLookAndFeel org.nullos.color.desktop
# our own sign-in screen instead of KDE's logo (each mode's theme has one, see make-splash.py);
# this is the default for every user, null-mode switches it with the mode
kwriteconfig6 --file /etc/xdg/ksplashrc --group KSplash --key Theme org.nullos.dark.desktop
# the other sign-in styles' splashes (styles/), one Plasma theme for each style and mode
for st in arcade city holo plain card side; do for m in dark color white; do
  d=/usr/share/plasma/look-and-feel/org.nullos.splash.$st.$m.desktop; s=$d/contents/splash
  rm -rf $d; install -d $s
  install -m644 styles/$st/*.qml styles/common/Palette.js styles/common/Steps.qml styles/common/Bar.qml styles/common/Scene.qml $s/; rm -f $s/Login.qml
  for f in styles/$st/*.js; do [ -f "$f" ] && install -m644 "$f" $s/; done
  [ -d styles/$st/$m ] && cp -r styles/$st/$m $s/
  install -m644 lookandfeel/org.nullos.$m.desktop/contents/splash/images/scene.jpg $s/
  [ $st != card ] || install -m644 lookandfeel/org.nullos.$m.desktop/contents/splash/images/back.jpg $s/
  install -Dm644 styles/previews/$st-$m.png $d/contents/previews/splash.png
  printf '.pragma library\nvar mode = "%s";\n' $m > $s/Look.js
  printf '{ "KPlugin": { "Id": "org.nullos.splash.%s.%s.desktop", "Name": "Null %s splash (%s)", "Authors": [{ "Name": "Null Labs" }], "License": "GPL-3.0-only", "Version": "1.0" }, "KPackageStructure": "Plasma/LookAndFeel" }\n' $st $m $st $m > $d/metadata.json
done; done
install -m755 login/null-login /usr/bin/null-login
install -d /usr/share/nullos/login-previews /usr/share/nullos/loading-previews   # pictures for Settings
install -m644 login/previews/*.png /usr/share/nullos/login-previews/
install -d /usr/share/nullos/start-previews    # the start menu choices in Settings > Taskbar
install -m644 bar/start-previews/*.png /usr/share/nullos/start-previews/
install -m644 splash/previews/*.png /usr/share/nullos/loading-previews/
# the login screen (SDDM), with the splashes' pictures so one runs into the other
if [ -d /usr/share/sddm ]; then
  T=/usr/share/sddm/themes/nullos
  LOOK=$(sed -n 's/^look=//p' $T/theme.conf.user 2>/dev/null || true)     # keep the choice across updates
  STYLE=$(sed -n 's/^style=//p' $T/theme.conf.user 2>/dev/null || true)
  rm -rf $T && install -d $T && cp -r login/theme/. styles/common/. $T/
  for st in arcade city holo plain card side; do cp -r styles/$st $T/; rm -f $T/$st/Splash.qml; done
  for m in dark color white; do
    install -d $T/$m && install -m644 lookandfeel/org.nullos.$m.desktop/contents/splash/images/* $T/$m/
  done
  chmod -R a+rX $T
  # the lock screen: the same styles in each mode's Plasma theme, unlocking through Plasma's
  # screen locker (login/lockscreen); nullos-login-look keeps its Choice.js matching
  for m in dark color white; do
    L=/usr/share/plasma/look-and-feel/org.nullos.$m.desktop/contents/lockscreen
    rm -rf $L && install -d $L && cp -r $T/. $L/
    rm -f $L/Main.qml $L/metadata.desktop $L/theme.conf $L/theme.conf.user
    install -m644 login/lockscreen/LockScreen.qml $L/
    chmod -R a+rX $L
  done
  install -Dm755 login/nullos-login-look /usr/libexec/nullos-login-look
  install -Dm644 login/org.nullos.login-look.policy /usr/share/polkit-1/actions/org.nullos.login-look.policy
  /usr/libexec/nullos-login-look "${LOOK:-dark}" "${STYLE:-horizon}"
  install -d /etc/sddm.conf.d
  printf '%s\n' '[Theme]' 'Current=nullos' 'CursorTheme=breeze_cursors' > /etc/sddm.conf.d/20-nullos-theme.conf
fi
# Null-Dark / Null-Color / Null-White icon themes: NullLine apps + tray and status icons in
# the mode's accent instead of grey (built from the Breeze themes on this machine)
python3 make-status-icons.py
# animations stay on in VMs (KWin turns them off with software OpenGL): for the systemd
# user session and for Plasma's own start script
install -d /usr/lib/environment.d /etc/xdg/plasma-workspace/env
install -m644 session/90-nullos-kwin.conf /usr/lib/environment.d/
install -m644 session/nullos-kwin.sh /etc/xdg/plasma-workspace/env/
# keep null-mode in step with the mode picked in System Settings
install -m644 systemd/nullos-mode-sync.path systemd/nullos-mode-sync.service /usr/lib/systemd/user/
# ~/Applications: one folder per app with its real files, like Program Files; Flatpak keeps
# your apps in ~/Applications/.store/flatpak (sessions, terminals and zsh all get the path)
install -m755 applications/nullos-applications /usr/bin/nullos-applications
install -m644 applications/61-nullos-applications.conf /usr/lib/environment.d/
install -Dm644 applications/nullos-applications.sh /etc/profile.d/nullos-applications.sh
install -d /etc/zsh
grep -q nullos-applications /etc/zsh/zshenv 2>/dev/null ||
  printf '\n# nullos: Flatpak apps live in ~/Applications\n[ -r /etc/profile.d/nullos-applications.sh ] && . /etc/profile.d/nullos-applications.sh\n' >> /etc/zsh/zshenv
install -m644 systemd/nullos-applications.path systemd/nullos-applications.service /usr/lib/systemd/user/
systemctl --global enable nullos-applications.path nullos-applications.service >/dev/null 2>&1 || true
systemctl --global enable nullos-mode-sync.path >/dev/null 2>&1 || true
# which keyboards and mice work (null-input-guard): udev asks it whenever one comes or goes;
# Settings > Keyboard / Mouse & Touchpad change it with your password
install -Dm755 input-guard/null-input-guard /usr/libexec/null-input-guard
install -Dm644 input-guard/70-nullos-input-guard.rules /usr/lib/udev/rules.d/70-nullos-input-guard.rules
install -Dm644 input-guard/org.nullos.input-guard.policy /usr/share/polkit-1/actions/org.nullos.input-guard.policy
install -m644 input-guard/nullos-input-notify.path input-guard/nullos-input-notify.service /usr/lib/systemd/user/
systemctl --global enable nullos-input-notify.path >/dev/null 2>&1 || true
# each keyboard's own layout: a root service notes which keyboard you type on (never the keys),
# your session switches to that keyboard's layout (~/.config/nullos-keyboards.json)
install -m644 input-guard/null-input-watch.service /usr/lib/systemd/system/
install -m644 input-guard/nullos-keyboard-layouts.service /usr/lib/systemd/user/
systemctl daemon-reload 2>/dev/null || true
systemctl enable --now null-input-watch.service >/dev/null 2>&1 || echo "couldn't start null-input-watch (see: systemctl status null-input-watch)" >&2
systemctl --global enable nullos-keyboard-layouts.service >/dev/null 2>&1 || true
udevadm control --reload 2>/dev/null || true
/usr/libexec/null-input-guard apply || echo "keyboard and mouse lock: see the line above" >&2
# record all of it as the package nullos-look, so  null owns,  null audit  and
# null remove nullos-look  know these files (null adopt; it skips paths that aren't there)
if command -v null >/dev/null 2>&1 && null adopt --help >/dev/null 2>&1; then
  V=$(git -C "$(dirname "$0")" log -1 --format=%cd.%h --date=format:%Y.%m.%d 2>/dev/null || date +%Y.%m.%d)
  set --
  for f in color-schemes/*.colors; do set -- "$@" /usr/share/color-schemes/$(basename "$f"); done
  for f in konsole/*; do set -- "$@" "/usr/share/konsole/$(basename "$f")"; done
  for f in bar/*.desktop; do set -- "$@" /usr/share/applications/$(basename "$f"); done
  for f in icons/*.svg; do set -- "$@" /usr/share/icons/hicolor/scalable/apps/$(basename "$f"); done
  for w in plasmoids/*/; do set -- "$@" /usr/share/plasma/plasmoids/$(basename "$w"); done
  for d in decorations/*/; do set -- "$@" /usr/share/aurorae/themes/$(basename "$d"); done
  for m in Focus Fun Whiteout; do for f in icons/apps/NullLine-$m/*.svg; do
    set -- "$@" /usr/share/icons/NullLine-$m/scalable/apps/$(basename "$f"); done; done
  head -c 4 /usr/bin/systemsettings 2>/dev/null | grep -q ELF ||   # ours, not KDE's
    set -- "$@" /usr/bin/systemsettings /usr/share/applications/org.kde.systemsettings.desktop /usr/share/applications/systemsettings.desktop
  null adopt nullos-look "$V" "$@" \
    /usr/bin/null-store /usr/libexec/null-store-backend /usr/share/applications/nullos-store.desktop \
    /usr/share/icons/hicolor/scalable/apps/nullos-store.svg \
    /usr/bin/null-mode /usr/bin/null-bar /usr/bin/null-settings /usr/bin/null-desktop /usr/bin/null-login /usr/bin/nullos-applications \
    /usr/share/fonts/null-mono /usr/share/nullos /usr/share/applications/nullos-settings.desktop \
    /usr/share/icons/NullLine/index.theme /usr/share/icons/Null-Dark /usr/share/icons/Null-Color /usr/share/icons/Null-White \
    /usr/share/plasma/look-and-feel/org.nullos.* /usr/share/sddm/themes/nullos \
    /usr/local/share/applications/null-file-phosphor.desktop /usr/local/share/applications/systemsettings.desktop \
    /usr/local/share/applications/org.kde.systemsettings.desktop /usr/local/share/applications/kdesystemsettings.desktop \
    /usr/libexec/nullos-login-look /usr/libexec/null-input-guard \
    /usr/share/polkit-1/actions/org.nullos.login-look.policy /usr/share/polkit-1/actions/org.nullos.input-guard.policy \
    /usr/lib/environment.d/90-nullos-kwin.conf /usr/lib/environment.d/61-nullos-applications.conf \
    /usr/lib/systemd/user/nullos-* /usr/lib/systemd/system/null-input-watch.service \
    /usr/lib/udev/rules.d/70-nullos-input-guard.rules
else
  echo "(update null to 0.5.3 or later to have these files recorded: sudo ../../install.sh)" >&2
fi
echo "installed: Null Dark, Null Color, Null White"
echo "now run (as yourself, not sudo):  null-mode dark,  null-bar setup  and  null-desktop"
echo "(after an update, restart the desktop once:  systemctl --user restart plasma-plasmashell; animations need a log out and back in)"
