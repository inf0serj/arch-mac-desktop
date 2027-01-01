#!/usr/bin/env bash
# Login and lock screens in the same style. Run as a regular user.
#   ./login/login.sh lock   put our wallpaper on the lock screen
#   ./login/login.sh on     use Plasma Login Manager instead of SDDM from the next boot
#   ./login/login.sh off    go back to SDDM from the next boot (also works in a text console)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
(( EUID != 0 )) || { echo 'Run this as a regular user.' >&2; exit 1; }
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
PAPER=${XDG_DATA_HOME:-$HOME/.local/share}/wallpapers/ArchMacTahoe
GREETER=/var/lib/plasmalogin
CONF=/etc/plasmalogin.conf
DROPIN=/etc/systemd/system/plasmalogin.service.d/arch-mac-desktop.conf
MARK='# Written by arch-mac-desktop'  # tells our file from yours
COPIED=(kdeglobals kxkbrc kcminputrc kwinoutputconfig.json plasma-localerc)

need_paper() { [[ -d $PAPER ]] || { echo 'Run first: ./look/look.sh style' >&2; exit 1; }; }

# The login screen runs as another user and cannot read this home folder,
# so it gets copies: display scale, keyboard layouts, language, trackpad and fonts.
stage() {
  local f
  for f in "${COPIED[@]}"; do
    if [[ -f $CONFIG/$f ]]; then cp "$CONFIG/$f" "$1/$f"; fi
  done
  set_key() { kwriteconfig6 --file "$1/kdeglobals" --group "$2" --key "$3" "$4"; }
  # Themes from the home folder are not visible there.
  set_key "$1" KDE LookAndFeelPackage org.kde.breezedark.desktop
  set_key "$1" KDE AutomaticLookAndFeel false
  set_key "$1" General ColorScheme BreezeDark
  set_key "$1" Icons Theme breeze-dark
  cat > "$1/plasmalogin.conf" <<EOF
$MARK
[Greeter]
WallpaperPluginId=org.kde.image

[Greeter][Wallpaper][org.kde.image][General]
Image=file://$GREETER/wallpapers/ArchMacTahoe
EOF
  printf '[Unit]\nOnFailure=sddm.service\n' > "$1/dropin.conf"
}

case ${1:-} in
  lock)
    need_paper
    kwriteconfig6 --file kscreenlockerrc --group Greeter --key WallpaperPlugin org.kde.image
    kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image \
      --group General --key Image "file://$PAPER"
    echo 'Done. Lock the screen to see it.' ;;
  on)
    need_paper
    [[ -x /usr/bin/plasmalogin ]] || { echo 'Install first: sudo pacman -S plasma-login-manager' >&2; exit 1; }
    [[ -x /usr/bin/sddm ]] || { echo 'SDDM is the fallback and must stay installed.' >&2; exit 1; }
    if [[ -e $CONF ]] && ! grep -qxF "$MARK" "$CONF"; then
      echo "$CONF has other settings, not touching anything." >&2; exit 1
    fi
    # The text console is the way back if the login screen fails. Ask only the first time.
    if ! systemctl is-enabled --quiet plasmalogin; then
      read -rp 'Did you log in on a text console (Control+Option+F5, back with F2 or F1) and see it work? Type yes: ' answer
      [[ $answer == yes ]] || { echo 'Try that first. Nothing changed.' >&2; exit 1; }
    fi
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    stage "$tmp"
    own=(-o plasmalogin -g plasmalogin)
    sudo install -d -m755 "${own[@]}" "$GREETER/.config" "$GREETER/wallpapers"
    for f in "${COPIED[@]}"; do
      if [[ -f $tmp/$f ]]; then sudo install -m644 "${own[@]}" "$tmp/$f" "$GREETER/.config/$f"; fi
    done
    (cd "$PAPER" && find . -type f -print0) | while IFS= read -r -d '' f; do
      sudo install -D -m644 "${own[@]}" "$PAPER/$f" "$GREETER/wallpapers/ArchMacTahoe/$f" </dev/null
    done
    sudo chown -R plasmalogin:plasmalogin "$GREETER/wallpapers/ArchMacTahoe"
    sudo install -m644 "$tmp/plasmalogin.conf" "$CONF"
    sudo install -D -m644 "$tmp/dropin.conf" "$DROPIN"
    sudo systemctl disable sddm
    sudo systemctl enable plasmalogin || { sudo systemctl enable sddm; echo 'Failed, SDDM is back.' >&2; exit 1; }
    echo 'On from the next boot. The desktop is then on Control+Option+F2. The way back: ./login/login.sh off, then reboot.' ;;
  off)
    [[ -x /usr/bin/sddm ]] || { echo 'Install SDDM first: sudo pacman -S sddm. Nothing changed.' >&2; exit 1; }
    # It may be uninstalled already. --force: SDDM takes over even if a link to it is left.
    sudo systemctl disable plasmalogin || true
    sudo systemctl enable --force sddm
    if [[ -e $CONF ]] && grep -qxF "$MARK" "$CONF"; then sudo rm -f "$CONF"; fi
    sudo rm -f "$DROPIN" "${COPIED[@]/#/$GREETER/.config/}"
    sudo rm -rf "$GREETER/wallpapers/ArchMacTahoe"
    sudo rmdir "${DROPIN%/*}" 2>/dev/null || true
    sudo systemctl daemon-reload
    echo 'SDDM is back from the next boot.' ;;
  *) sed -n '3,5p' login.sh; exit 2 ;;
esac
