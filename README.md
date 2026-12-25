# A macOS-like KDE Plasma desktop on Arch

These scripts make KDE Plasma look and work more like macOS.

Tested on one machine, a MacBook Pro 16" 2019 (MacBookPro16,1, T2) with Plasma 6.8 on Wayland.

## Install

Run everything as a regular user. The scripts call `sudo` themselves when they need it.

1. Save the current settings. `backup.sh restore` puts a copy back.

   ```bash
   ./backup.sh
   ```

## License

[MIT](LICENSE).
