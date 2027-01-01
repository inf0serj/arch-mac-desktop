# A macOS-like KDE Plasma desktop on Arch

These scripts give KDE Plasma Mac shortcuts, a menu bar, a dock and a matching login screen. The desktop is stock KDE and Breeze with a few additions: a Plasma style for the dock, two small KWin scripts, wallpapers, and the MacTahoe icons and cursors. `keyd` and a small helper for the Fn key run in the background.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="screenshots/dark.jpg">
  <img src="screenshots/light.jpg" alt="Plasma desktop with a menu bar at the top, a dock at the bottom, Dolphin and Konsole">
</picture>

The [light](screenshots/light.jpg) and [dark](screenshots/dark.jpg) themes switch with the time of day.

Tested on one machine, a MacBook Pro 16" 2019 (MacBookPro16,1, T2) with Plasma 6.8 on Wayland. Other models need changes, see [Other hardware](#other-hardware).

## Install

Run everything as a regular user. The scripts call `sudo` themselves when they need it.

1. Save the current settings. `undo.sh` returns to this copy.

   ```bash
   ./backup.sh
   ```

2. Install the packages.

   ```bash
   sudo pacman -S --needed python keyd inter-font ttf-jetbrains-mono plasma-login-manager
   ```

3. Try the shortcuts. They turn off by themselves after 10 minutes. If the keyboard misbehaves, press Backspace + Escape + Enter to stop `keyd`.

   ```bash
   ./keyboard/keyboard.sh try
   ```

   To keep them, run `./keyboard/keyboard.sh on`, then log out and back in. `./keyboard/keyboard.sh tabs` adds Command+T to Konsole.

4. Set up the look. This replaces all your current panels. The icons are [MacTahoe](https://github.com/vinceliuice/MacTahoe-icon-theme), downloaded from GitHub and checked against a pinned checksum. Leave out `night` if you do not want warmer colors in the evening.

   ```bash
   for step in fonts windows switcher panels icons style night theme pinch swipes taps; do ./look/look.sh $step || break; done
   ```

   Then log out and back in. The `taps` step stops a three-finger tap or a middle click from pasting the last selected text.

5. Change the login screen. First check that you can log in on a text console (Control+Option+F5, back with Control+Option+F2, or F1 if F2 shows no desktop). You will need it if a login screen fails.

   ```bash
   ./login/login.sh lock
   ./login/login.sh on
   ```

   The change takes effect after a reboot. Keep SDDM installed: it is set to start if the new login screen fails, though that was not tested. The login screen uses copies of your settings, so run `./login/login.sh on` again after you change the display scale, keyboard layouts, language, fonts or trackpad settings.

6. If your disk is encrypted and you use GRUB and mkinitcpio, you can add a graphical disk password screen. It has its own boot image and becomes the first menu entry, the one that starts by default. If it fails, pick plain "Arch Linux" in the boot menu.

   ```bash
   sudo pacman -S --needed plymouth librsvg
   ./boot/splash.sh build
   ./boot/splash.sh on
   ```

   A progress bar is shown until the keyboard works, then the password field appears. You can try the password as many times as you need. The screen flickers once before the login screen appears.

## Undo

```bash
./undo.sh
```

It asks first, then brings back SDDM, removes the shortcuts and the password screen, and restores the oldest saved settings. Changes you made to those KDE settings since then are lost, but the script saves a copy of the current ones first. It also works in a text console. If a step fails, it finishes the others and lists what to repeat.

To undo one part, run `./keyboard/keyboard.sh off`, `./keyboard/keyboard.sh tabs-off`, `./login/login.sh off`, `./boot/splash.sh off`, or `./look/look.sh` with `night-off`, `pinch-off`, `swipes-off` or `taps-off`. For the rest of the look, pick a copy from `./backup.sh list` and run `./backup.sh restore ID`.

## Shortcuts

| Keys | Action |
|---|---|
| Command+C, V | Copy and paste, in terminals too |
| Command+Space | Search |
| Command+Tab | Switch programs, one preview each. Press ` to go back |
| Command+` | Switch windows of the same program |
| Command+Q | Close the window |
| Command+H, M | Minimize the window |
| Command+[, ] | Back, forward |
| Command+arrows | Start and end of a line or document |
| Left Option+arrows, Backspace, Delete | Move and delete by word |
| Command+Shift+3, 4, 5 | Screenshot of the screen, an area, or Spectacle |
| Command+Control+Q | Lock the screen |
| Control+left, right | Previous, next desktop |
| Control+up | Overview |
| Swipe left, right with three fingers | Next, previous desktop |
| Pinch with four fingers | Search |

The shortcuts work on the built-in keyboard only. All other Command shortcuts are sent as Ctrl, so Command+S saves and Command+W closes a tab. KDE shortcuts that use the Meta key no longer work, except where the table covers them.

## Firefox menus in the top panel

They are off by default. To turn them on, install `libdbusmenu-gtk3`, set `widget.gtk.global-menu.enabled` and `widget.gtk.global-menu.wayland.enabled` to `true` in `about:config`, then restart Firefox. If you get [an empty bar](https://bugzilla.mozilla.org/show_bug.cgi?id=1995226) in the window, set both back to `false`.

This menu can overheat the Mac. On a MacBookPro16,1 with KDE Plasma 6.8 it twice kept Firefox and `plasmashell` busy, and the second time they were sending each other menu updates nonstop. Together they used more than one CPU core, and with a GPU test running the CPU reached 100 °C. Setting both options to `false` and restarting Firefox stopped it. If the fans get loud while Firefox is open, check these two processes in `top`.

## Other hardware

- `keyboard/mac.conf` holds the full keyboard id. Look yours up with `sudo keyd monitor` and change it there. This was not tried on a PC keyboard, where the Windows key is not next to the space bar.
- `boot/splash.sh` uses the kernel you are running and needs GRUB, mkinitcpio and the `sd-encrypt` hook. It was tried with `linux-t2` only.

## License

[MIT](LICENSE). The wallpapers, which also appear in the screenshots, have their own authors and licenses, listed in [look/wallpapers/CREDITS.md](look/wallpapers/CREDITS.md). The MacTahoe icons are not in this repository and have their own license.
