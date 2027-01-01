#!/usr/bin/env bash
# Save or restore KDE settings.
#   ./backup.sh             save a copy
#   ./backup.sh list        list saved copies
#   ./backup.sh restore ID  put a copy back, then log out and in
set -euo pipefail
STORE=${XDG_STATE_HOME:-$HOME/.local/state}/arch-mac-desktop/backups
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
FILES=(kdeglobals kwinrc kxkbrc kcminputrc kglobalshortcutsrc plasmarc plasmashellrc
       plasma-org.kde.plasma.desktop-appletsrc kscreenlockerrc krunnerrc plasmanotifyrc ksplashrc
       dolphinrc konsolerc breezerc auroraerc gtk-3.0/settings.ini gtk-4.0/settings.ini
       fontconfig/fonts.conf
       kdedefaults/kdeglobals kdedefaults/kcminputrc kdedefaults/kwinrc kdedefaults/plasmarc
       kdedefaults/ksplashrc kdedefaults/package)
save() {
  local id dir f; id=$(date +%Y%m%d-%H%M%S)${1:-}; dir=$STORE/$id
  mkdir -p "$dir"; chmod 700 "$STORE" "$dir"
  for f in "${FILES[@]}"; do
    if [[ -f $CONFIG/$f ]]; then install -D -m600 "$CONFIG/$f" "$dir/$f"; else echo "$f" >> "$dir/.absent"; fi
  done
  echo "Saved: $id"
}
case ${1:-} in
  '')   save ;;
  list) ls "$STORE" 2>/dev/null || echo 'No copies yet.' ;;
  restore)
    [[ ${2:-} =~ ^[0-9]{8}-[0-9]{6}[a-z-]*$ && -d $STORE/$2 ]] || { echo 'No such copy. See: ./backup.sh list' >&2; exit 1; }
    save -before-restore
    # The panel would write its current state over the restored files.
    systemctl --user stop plasma-plasmashell || true
    for f in "${FILES[@]}"; do
      if [[ -f $STORE/$2/$f ]]; then install -D -m600 "$STORE/$2/$f" "$CONFIG/$f"
      elif grep -qxF "$f" "$STORE/$2/.absent" 2>/dev/null; then rm -f "$CONFIG/$f"; fi
    done
    systemctl --user start plasma-plasmashell || true
    echo 'Restored. Log out and back in now, before changing other settings.' ;;
  *) sed -n '2,5p' "$0"; exit 2 ;;
esac
