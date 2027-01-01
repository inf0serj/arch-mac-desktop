#!/usr/bin/env bash
# macOS-like shortcuts through keyd. Run as a regular user.
#   ./keyboard/keyboard.sh try   turn on for 10 minutes, then off by itself
#   ./keyboard/keyboard.sh on    turn on permanently
#   ./keyboard/keyboard.sh off   turn off and remove the settings
#   ./keyboard/keyboard.sh tabs  Command+T opens a tab in Konsole (tabs-off undoes it), no sudo
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
CONF=/etc/keyd/mac.conf
ID=$(sed -n 's/^k://p' mac.conf)
QUIRKS=/etc/libinput/local-overrides.quirks
BRIDGE=/usr/local/lib/arch-mac-desktop/fn-bridge.py
UNIT=/etc/systemd/system/keyd-fn-bridge.service
TABS=${XDG_DATA_HOME:-$HOME/.local/share}/kxmlgui5/konsole/konsoleui.rc
(( EUID != 0 )) || { echo 'Run this as a regular user.' >&2; exit 1; }

# libinput reads only this one file, so replace our section and keep all others.
set_section() { # set_section FILE on|off
  local name tmp; name=$(sed -n 1p "$1"); tmp=$(mktemp)
  {
    if [[ -e $QUIRKS ]]; then awk -v h="$name" '/^\[/ { skip = ($0 == h) } !skip' "$QUIRKS"; fi
    if [[ $2 == on ]]; then echo; cat "$1"; fi
  } | cat -s > "$tmp"
  if grep -q '[^[:space:]]' "$tmp"; then sudo install -D -m644 "$tmp" "$QUIRKS"; else sudo rm -f "$QUIRKS"; fi
  rm -f "$tmp"
}

put() {
  command -v keyd >/dev/null || { echo 'Install it first: sudo pacman -S keyd' >&2; exit 1; }
  keyd check mac.conf
  [[ $ID =~ ^[0-9a-f:]+$ ]] || { echo 'mac.conf must name exactly one keyboard, like k:05ac:0340:4fb92200' >&2; exit 1; }
  local other
  other=$(find /etc/keyd -name '*.conf' ! -name mac.conf 2>/dev/null || true)
  [[ -z $other ]] || { echo "Other keyd settings found, not touching anything: $other" >&2; exit 1; }
  sudo install -D -m644 mac.conf "$CONF"
  set_section keyd.quirks on
  if [[ -x /usr/bin/tiny-dfr ]]; then
    sudo install -D -m644 fn-bridge.py "$BRIDGE"
    sudo install -D -m644 fn-bridge.service "$UNIT"
    sudo systemctl daemon-reload
  fi
}
# keyd takes Fn away from the Touch Bar, fn-bridge.py gives it back. Only for Macs that have one.
bridge() {
  [[ -e $UNIT ]] || return 0
  sudo systemctl restart keyd-fn-bridge; sleep 2
  systemctl is-active --quiet keyd-fn-bridge ||
    echo 'Fn will not switch the Touch Bar. See: journalctl -u keyd-fn-bridge' >&2
}
# keyd must hold the keyboard and leave the trackpad alone.
verify() {
  sleep 2
  local log; log=$(journalctl -u keyd --no-pager -o cat _SYSTEMD_INVOCATION_ID="$(systemctl show -P InvocationID keyd)" | grep 'DEVICE: match' || true)
  if [[ $(grep -c . <<<"$log") != 1 || $log != *"$ID"* ]]; then
    sudo systemctl disable --now keyd
    printf 'Unexpected devices, keyd is off:\n%s\n' "$log" >&2; exit 1
  fi
}
cancel_timer() { sudo systemctl stop keyd-try.timer 2>/dev/null || true; }

case ${1:-} in
  try) if systemctl is-enabled --quiet keyd; then echo 'Already on permanently. Turn it off first: ./keyboard/keyboard.sh off' >&2; exit 1; fi
       put; cancel_timer
       sudo systemd-run --quiet --collect --unit=keyd-try --on-active=10min systemctl stop keyd
       sudo systemctl restart keyd; verify; bridge
       echo 'On for 10 minutes. Emergency stop: Backspace + Escape + Enter.' ;;
  on)  put; cancel_timer; sudo systemctl restart keyd; verify; bridge
       sudo systemctl enable keyd
       if [[ -e $UNIT ]]; then sudo systemctl enable keyd-fn-bridge; fi
       echo 'On. Log out and back in so that the trackpad ignores touches while you type.' ;;
  off) cancel_timer
       if [[ -e $UNIT ]]; then sudo systemctl disable --now keyd-fn-bridge || true; fi
       # keyd may be uninstalled already, our files must go anyway.
       sudo systemctl disable --now keyd || true
       sudo rm -f "$CONF" "$UNIT" "$BRIDGE"
       sudo rmdir "${BRIDGE%/*}" 2>/dev/null || true
       sudo systemctl daemon-reload
       set_section keyd.quirks off
       echo 'Off.' ;;
  tabs) # Konsole rewrites this file and keeps custom shortcuts in it, so never replace one.
       [[ ! -e $TABS ]] || { echo "$TABS already exists, not touching it." >&2; exit 1; }
       install -D -m644 konsoleui.rc "$TABS"; echo 'Done. Open a new Konsole window.' ;;
  tabs-off)
       if grep -qs 'shortcut="Ctrl+Shift+T; Ctrl+T"' "$TABS"; then mv "$TABS" "$TABS.off"; fi; echo 'Done. Open a new Konsole window.' ;;
  *)   sed -n '2,6p' keyboard.sh; exit 2 ;;
esac
