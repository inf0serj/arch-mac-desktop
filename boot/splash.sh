#!/usr/bin/env bash
# Graphical disk password screen (Plymouth). Run as a regular user.
#   ./boot/splash.sh build  make a separate boot image; the boot menu does not change
#   ./boot/splash.sh on     add it to the boot menu as the first entry
#   ./boot/splash.sh off    remove the menu entry, the image and the theme
# The usual boot image and its menu entries stay as they are: they are the way back.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
(( EUID != 0 )) || { echo 'Run this as a regular user.' >&2; exit 1; }
CONF=/etc/mkinitcpio-splash.conf
THEME=/usr/share/plymouth/themes/archmac
MENU=/etc/grub.d/09_splash
HOOK=/etc/initcpio/install/archmac-splash
LIB=/usr/local/lib/arch-mac-desktop
MARK='# arch-mac-desktop splash'

# The kernel that already has the screen, otherwise the running one.
PRESET=$(grep -lF "$MARK" /etc/mkinitcpio.d/*.preset 2>/dev/null | head -1 || true)
if [[ -n $PRESET ]]; then KERNEL=$(basename "$PRESET" .preset)
else
  KERNEL=$(cat "/usr/lib/modules/$(uname -r)/pkgbase" 2>/dev/null) || { echo 'The running kernel was replaced by an update. Reboot first.' >&2; exit 1; }
  PRESET=/etc/mkinitcpio.d/$KERNEL.preset
fi
IMAGE=/boot/initramfs-$KERNEL-splash.img

# What the image must contain: Plymouth, disk decryption, the modules this computer loads
# early and the keyboard drivers of the usual image.
missing() { # missing USUAL_LIST NEW_LIST
  local f
  {
    printf '%s\n' plymouthd themes/archmac/archmac.script plymouth/script.so systemd-cryptsetup \
      splash-keyboard.sh plymouth-start.service.wants/splash-keyboard.service
    ( source mkinitcpio-splash.conf; printf '%s\n' "${MODULES[@]}" )
    grep -oE '/drivers/hid/.*\.ko' <<<"$1" || true
  } | tr - _ | while read -r f; do
    [[ -z $f ]] || grep -qF -- "$f" <<<"${2//-/_}" || echo "$f"
  done
}

strip_preset() { [[ ! -f $PRESET ]] || sudo sed -i "/$MARK\$/d" "$PRESET"; }

case ${1:-} in
  build)
    for c in plymouth rsvg-convert; do
      command -v "$c" >/dev/null || { echo 'Install first: sudo pacman -S plymouth librsvg' >&2; exit 1; }
    done
    [[ -f $PRESET ]] || { echo "$PRESET not found." >&2; exit 1; }
    ( source mkinitcpio-splash.conf; [[ " ${HOOKS[*]} " == *' plymouth archmac-splash sd-encrypt '* ]] ) ||
      { echo 'This needs an encrypted disk and the sd-encrypt hook in mkinitcpio. Nothing changed.' >&2; exit 1; }
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    python3 make-splash.py "$tmp"
    sudo install -d -m755 "$THEME"
    sudo install -m644 "$tmp"/* "$THEME/"
    sudo plymouth-set-default-theme archmac
    sudo install -D -m755 splash-keyboard.sh "$LIB/splash-keyboard.sh"
    sudo install -D -m644 splash-keyboard.service "$LIB/splash-keyboard.service"
    sudo install -D -m644 splash-hook "$HOOK"
    sudo install -m644 mkinitcpio-splash.conf "$CONF"
    # Rebuilt together with the usual image on every kernel update.
    strip_preset
    printf '%s\n' "PRESETS+=('splash') $MARK" "splash_config=$CONF $MARK" "splash_image=$IMAGE $MARK" |
      sudo tee -a "$PRESET" >/dev/null
    sudo mkinitcpio -k "/boot/vmlinuz-$KERNEL" -c "$CONF" -g "$IMAGE"
    # Separate lines, so that an unreadable image stops the script.
    usual=$(sudo lsinitcpio "/boot/initramfs-$KERNEL.img")
    new=$(sudo lsinitcpio "$IMAGE")
    lost=$(missing "$usual" "$new")
    if [[ -n $lost ]]; then
      sudo rm -f "$IMAGE"; strip_preset
      printf 'Missing in the image, so it was removed:\n%s\n' "$lost" >&2; exit 1
    fi
    echo 'Built and checked. Next: ./boot/splash.sh on' ;;
  on)
    sudo test -s "$IMAGE" || { echo 'Run first: ./boot/splash.sh build' >&2; exit 1; }
    sed "s/@KERNEL@/$KERNEL/" 09_splash | sudo install -m755 /dev/stdin "$MENU"
    if ! { sudo grub-mkconfig -o /boot/grub/grub.cfg.new &&
           sudo grub-script-check /boot/grub/grub.cfg.new &&
           sudo grep -q "initramfs-$KERNEL-splash.img" /boot/grub/grub.cfg.new &&
           sudo grep -qE "initrd.*/initramfs-$KERNEL.img" /boot/grub/grub.cfg.new; }; then
      sudo rm -f "$MENU" /boot/grub/grub.cfg.new
      echo 'The new boot menu is not right, the old one stays.' >&2; exit 1
    fi
    sudo mv /boot/grub/grub.cfg.new /boot/grub/grub.cfg
    echo 'On. If the new screen fails, power off and pick plain "Arch Linux" in the boot menu.' ;;
  off)
    sudo rm -f "$MENU"
    sudo grub-mkconfig -o /boot/grub/grub.cfg
    strip_preset
    if command -v plymouth-set-default-theme >/dev/null; then sudo plymouth-set-default-theme --reset; fi
    sudo rm -f "$IMAGE" "$CONF" "$HOOK" "$LIB"/splash-keyboard.{sh,service}
    sudo rm -rf "$THEME"
    sudo rmdir "$LIB" 2>/dev/null || true
    echo 'Off. Plymouth itself can go too: sudo pacman -Rns plymouth' ;;
  *) sed -n '3,5p' splash.sh; exit 2 ;;
esac
