# A macOS-like KDE Plasma desktop on Arch

These scripts make KDE Plasma look and work more like macOS.

Tested on one machine, a MacBook Pro 16" 2019 (MacBookPro16,1, T2) with Plasma 6.8 on Wayland. Other models need changes, see [Other hardware](#other-hardware).

## Install

Run everything as a regular user. The scripts call `sudo` themselves when they need it.

1. Save the current settings. `backup.sh restore` puts a copy back.

   ```bash
   ./backup.sh
   ```

2. Install the packages.

   ```bash
   sudo pacman -S --needed python keyd
   ```

3. Try the shortcuts. They turn off by themselves after 10 minutes. If the keyboard misbehaves, press Backspace + Escape + Enter to stop `keyd`.

   ```bash
   ./keyboard/keyboard.sh try
   ```

   To keep them, run `./keyboard/keyboard.sh on`, then log out and back in. `./keyboard/keyboard.sh tabs` adds Command+T to Konsole.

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

The shortcuts work on the built-in keyboard only. All other Command shortcuts are sent as Ctrl, so Command+S saves and Command+W closes a tab. KDE shortcuts that use the Meta key no longer work, except where the table covers them.

## Other hardware

- `keyboard/mac.conf` holds the full keyboard id. Look yours up with `sudo keyd monitor` and change it there. This was not tried on a PC keyboard, where the Windows key is not next to the space bar.

## License

[MIT](LICENSE).
