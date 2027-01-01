#!/usr/bin/env bash
# macOS-like look for KDE Plasma. No sudo needed.
#   ./look/look.sh fonts    Inter for the interface, JetBrains Mono for code
#   ./look/look.sh windows  window buttons on the left
#   ./look/look.sh switcher Command+Tab shows one window preview per program
#   ./look/look.sh panels   menu bar and dock; replaces ALL current panels
#   ./look/look.sh battery  keep the battery icon visible when fully charged
#   ./look/look.sh icons    download MacTahoe icons and cursors for this user only
#   ./look/look.sh style    rounded dock with dots, penguin and trash icons, wallpapers, notifications at the top right
#   ./look/look.sh night    warmer screen colors in the evening (night-off undoes it)
#   ./look/look.sh theme    light and dark global themes that switch with the time of day
#   ./look/look.sh pinch    pinch with four fingers to open search (pinch-off undoes it)
#   ./look/look.sh swipes   shorter three-finger swipes switch desktops (swipes-off undoes it)
#   ./look/look.sh taps     three-finger tap stops pasting selected text (taps-off undoes it)
# Make a copy first: ./backup.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
(( EUID != 0 )) || { echo 'Run this as a regular user.' >&2; exit 1; }
g() { kwriteconfig6 --file kdeglobals --group "$1" --key "$2" --notify "$3"; }
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
ICONS=$DATA/icons
make_theme() { # make_theme Light|Dark color-scheme icon-theme
  local id=local.archmac.${1,,}
  local dir=$DATA/plasma/look-and-feel/$id
  mkdir -p "$dir/contents"
  cat > "$dir/metadata.json" <<END
{
    "KPackageStructure": "Plasma/LookAndFeel",
    "KPlugin": { "Id": "$id", "Name": "Arch Mac $1", "Description": "Breeze with macOS-like icons", "License": "MIT" },
    "X-Plasma-APIVersion": "2"
}
END
  cat > "$dir/contents/defaults" <<END
[kdeglobals][KDE]
widgetStyle=Breeze

[kdeglobals][General]
ColorScheme=$2

[kdeglobals][Icons]
Theme=$3

[plasmarc][Theme]
name=archmac

[Wallpaper]
Image=ArchMacTahoe

[kcminputrc][Mouse]
cursorTheme=MacTahoe-cursors

[kwinrc][org.kde.kdecoration2]
library=org.kde.breeze
theme=Breeze

[ksplashrc][KSplash]
Theme=org.kde.breeze.desktop
END
}
kwin_script() { # kwin_script folder true|false
  local id=archmac-$1
  local dir=$DATA/kwin/scripts/$id
  scripting() { gdbus call --session --dest org.kde.KWin --object-path /Scripting --method "org.kde.kwin.Scripting.$1" "${@:2}" >/dev/null; }
  kwriteconfig6 --file kwinrc --group Plugins --key "${id}Enabled" --type bool "$2"
  scripting unloadScript "$id"
  rm -rf "$dir"
  [[ $2 == true ]] || return 0
  mkdir -p "${dir%/*}"
  cp -r "$1" "$dir"
  # KWin does not notice a new script right away, so load it by path.
  scripting loadDeclarativeScript "$dir/contents/ui/main.qml" "$id"
  scripting start
}

case ${1:-} in
  fonts)
    fonts=$(fc-list : family)
    grep -qx 'Inter' <<<"$fonts" && grep -q '^JetBrains Mono' <<<"$fonts" ||
      { echo 'Install first: sudo pacman -S inter-font ttf-jetbrains-mono' >&2; exit 1; }
    tail=0,0,0,0,0,0,0,0,0,0,1
    g General font "Inter,10,-1,5,400,$tail"
    g General menuFont "Inter,10,-1,5,400,$tail"
    g General toolBarFont "Inter,10,-1,5,400,$tail"
    g General smallestReadableFont "Inter,8,-1,5,400,$tail"
    g General fixed "JetBrains Mono,10,-1,5,400,$tail"
    g WM activeFont "Inter,10,-1,5,600,$tail"
    gdbus emit --session --object-path /KDEPlatformTheme --signal org.kde.KDEPlatformTheme.refreshFonts ;;
  windows)
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft XIA
    kwriteconfig6 --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight ''
    gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure >/dev/null ;;
  switcher)
    t() { kwriteconfig6 --file kwinrc --group TabBox --key "$@"; }
    t ApplicationsMode 1  # one window per program
    t DesktopMode 0       # programs from all desktops
    gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure >/dev/null ;;
  panels)
    apps=
    for a in org.kde.dolphin firefox org.kde.konsole systemsettings; do
      if [[ -f /usr/share/applications/$a.desktop ]]; then apps+="${apps:+,}\"applications:$a.desktop\""; fi
    done
    js=$(<panels.js)
    result=$(gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell \
      --method org.kde.PlasmaShell.evaluateScript "${js//LAUNCHERS/[$apps]}")
    [[ $result == "('ok"* ]] || { echo "The panels were not created: $result" >&2; exit 1; }
    ./look.sh battery ;;
  battery)
    gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell \
      --method org.kde.PlasmaShell.evaluateScript "
        panels().forEach(function (p) { p.widgets('org.kde.plasma.systemtray').forEach(function (w) {
          w.currentConfigGroup = ['General'];
          var shown = String(w.readConfig('shownItems', '')).split(',').filter(Boolean);
          if (shown.indexOf('org.kde.plasma.battery') < 0) shown.push('org.kde.plasma.battery');
          w.writeConfig('shownItems', shown); w.reloadConfig(); }) })" >/dev/null ;;
  icons)
    tag=2026-09-10
    sum=6330369e9e10a28cfc8da598ebf63a7204be705403519963ff84e1cb84719d35
    tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
    curl -fL --progress-bar -o "$tmp/icons.tar.gz" \
      "https://github.com/vinceliuice/MacTahoe-icon-theme/archive/refs/tags/$tag.tar.gz"
    sha256sum -c --quiet <<<"$sum  $tmp/icons.tar.gz" || { echo 'Checksum mismatch, nothing installed.' >&2; exit 1; }
    mkdir "$tmp/src"; tar -xzf "$tmp/icons.tar.gz" -C "$tmp/src" --strip-components=1 --no-same-owner
    # The cursors are installed below as a separate theme, so skip the embedded copies.
    sed -i 's/install_theme && install_cursor_theme/install_theme/' "$tmp/src/install.sh"
    mkdir -p "$ICONS"
    bash "$tmp/src/install.sh" -d "$ICONS"
    # Icons missing from the dark theme must come from the dark Breeze.
    sed -i 's/^Inherits=.*/Inherits=breeze-dark,hicolor/' "$ICONS/MacTahoe-dark/index.theme"
    sed -i 's/^Inherits=.*/Inherits=breeze,hicolor/' "$ICONS"/MacTahoe{,-light}/index.theme
    rm -rf "$ICONS/MacTahoe-cursors"
    cp -r "$tmp/src/cursors/dist" "$ICONS/MacTahoe-cursors"
    echo "Installed to $ICONS. Next: ./look/look.sh style" ;;
  night|night-off)
    on=false
    if [[ $1 == night ]]; then
      on=true
      kwriteconfig6 --file kwinrc --group NightColor --key NightTemperature 4500
    fi
    # KWin reacts only to a value that changes.
    kwriteconfig6 --file kwinrc --group NightColor --key Active --delete
    kwriteconfig6 --notify --file kwinrc --group NightColor --key Active --type bool "$on" ;;
  pinch)      kwin_script pinch-search true ;;
  pinch-off)  kwin_script pinch-search false ;;
  swipes)     kwin_script short-swipes true ;;
  swipes-off) kwin_script short-swipes false ;;
  taps)
    kwriteconfig6 --file kwinrc --group Wayland --key EnablePrimarySelection --type bool false
    echo 'Log out and back in to apply it.' ;;
  taps-off)
    kwriteconfig6 --file kwinrc --group Wayland --key EnablePrimarySelection --delete
    echo 'Log out and back in to apply it.' ;;
  style)
    python3 make-assets.py "$DATA"
    # The trash widget asks for the outline icon; give it the full-color one.
    if [[ -d $ICONS/MacTahoe ]]; then
      for t in MacTahoe MacTahoe-dark; do
        for n in user-trash user-trash-full; do
          rm -f "$ICONS/$t/places/symbolic/$n-symbolic.svg"
          cp -L "$ICONS/MacTahoe/places/scalable/$n.svg" "$ICONS/$t/places/symbolic/$n-symbolic.svg"
        done
        gtk-update-icon-cache -q "$ICONS/$t" || true
      done
    fi
    gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell \
      --method org.kde.PlasmaShell.evaluateScript "
        panels().forEach(function (p) { p.widgets('org.kde.plasma.kickoff').forEach(function (w) {
          w.currentConfigGroup = ['General']; w.writeConfig('icon', '$DATA/archmac/penguin.svg'); w.reloadConfig(); }); });" >/dev/null
    kwriteconfig6 --file plasmanotifyrc --group Notifications --key PopupPosition TopRight
    kwriteconfig6 --file plasmanotifyrc --group Notifications --key ShowPopupTimeout --type bool false
    plasma-apply-desktoptheme archmac
    plasma-apply-wallpaperimage "$DATA/wallpapers/ArchMacTahoe" ;;
  theme)
    [[ -d $ICONS/MacTahoe-light && -d $ICONS/MacTahoe-cursors ]] || { echo 'Run first: ./look/look.sh icons' >&2; exit 1; }
    [[ -d $DATA/plasma/desktoptheme/archmac ]] || { echo 'Run first: ./look/look.sh style' >&2; exit 1; }
    make_theme Light BreezeLight MacTahoe-light
    make_theme Dark BreezeDark MacTahoe-dark
    kwriteconfig6 --file kdeglobals --group KDE --key DefaultLightLookAndFeel local.archmac.light
    kwriteconfig6 --file kdeglobals --group KDE --key DefaultDarkLookAndFeel local.archmac.dark
    plasma-apply-lookandfeel -a local.archmac.light
    kwriteconfig6 --file kdeglobals --group KDE --key AutomaticLookAndFeel --type bool --notify true ;;
  *) sed -n '2,15p' look.sh; exit 2 ;;
esac
