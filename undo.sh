#!/usr/bin/env bash
# Put everything back: login screen, disk password screen, keyboard and saved KDE settings.
#   ./undo.sh             return to the oldest copy made by backup.sh
#   ./undo.sh BACKUP_ID   return to another copy (see ./backup.sh list)
# Asks before changing anything. Works in a text console too.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
(( EUID != 0 )) || { echo 'Run this as a regular user.' >&2; exit 1; }
STORE=${XDG_STATE_HOME:-$HOME/.local/state}/arch-mac-desktop/backups
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
id=${1:-$(find "$STORE" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' 2>/dev/null | grep -E '^[0-9]{8}-[0-9]{6}$' | sort | sed -n 1p || true)}
[[ $id =~ ^[0-9]{8}-[0-9]{6}[a-z-]*$ && -d $STORE/$id ]] || { echo 'No copy to return to. See: ./backup.sh list' >&2; exit 1; }

cat <<END
This will:
  - switch the login screen back to SDDM
  - remove the graphical disk password screen, if it was set up
  - remove the keyd shortcuts
  - restore KDE settings from $id; later changes to those settings are lost
    (the current ones are saved first)
END
read -rp 'Type yes to continue: ' answer
[[ $answer == yes ]] || { echo 'Nothing changed.'; exit 1; }

failed=()
# A step that fails must not stop the others.
step() { "$@" || failed+=("$*"); }

if [[ -e /etc/systemd/system/plasmalogin.service.d/arch-mac-desktop.conf ]]; then step ./login/login.sh off; fi
if [[ -e /etc/mkinitcpio-splash.conf ]]; then step ./boot/splash.sh off; fi
if [[ -e /etc/keyd/mac.conf ]]; then step ./keyboard/keyboard.sh off; fi
step ./keyboard/keyboard.sh tabs-off
step ./backup.sh restore "$id"
if (( ${#failed[@]} )); then
  printf '\nThese steps failed, everything else is done. Run them again before you reboot:\n' >&2
  printf '  %s\n' "${failed[@]}" >&2
  exit 1
fi
printf '\nDone. Reboot now.\n'
shopt -s nullglob
left=("$DATA"/{archmac,wallpapers/ArchMacTahoe,plasma/desktoptheme/archmac} "$DATA"/plasma/look-and-feel/local.archmac.*
      "$DATA"/icons/MacTahoe* "$DATA"/kwin/scripts/archmac-*)
found=()
for f in "${left[@]}"; do if [[ -e $f ]]; then found+=("$f"); fi; done
if (( ${#found[@]} )); then
  echo 'Themes, icons and wallpapers stay on disk but are no longer used. To delete them after the reboot:'
  printf '  rm -r'; printf ' %q' "${found[@]}"; echo
fi
