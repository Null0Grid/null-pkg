# nullos: Flatpak keeps your apps in ~/Applications/.store/flatpak, in terminals too
# (sign-in sessions get this from /usr/lib/environment.d/61-nullos-applications.conf)
export FLATPAK_USER_DIR="$HOME/Applications/.store/flatpak"
case ":${XDG_DATA_DIRS:-}:" in
  *":$FLATPAK_USER_DIR/exports/share:"*) ;;
  *) export XDG_DATA_DIRS="$FLATPAK_USER_DIR/exports/share:/var/lib/flatpak/exports/share:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}" ;;
esac
case ":$PATH:" in *":$HOME/.local/bin:"*) ;; *) export PATH="$HOME/.local/bin:$PATH" ;; esac
