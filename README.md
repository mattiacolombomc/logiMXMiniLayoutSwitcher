# Logitech MX Keyboard Layout Switcher

Auto-switch macOS keyboard layout when Logitech USB receiver connects/disconnects.

- **Connected** → British (GB) layout
- **Disconnected** → Italian-Pro layout

Works with USB dongle (Logi Bolt/Unifying) connected directly or via dock.

## Install

```bash
# Compile
swiftc -O -o KeyboardLayoutSwitcher KeyboardLayoutSwitcher.swift -framework IOKit -framework Carbon

# Edit paths in plist and install.sh to match your setup, then:
./install.sh
```

## Customize

Edit `KeyboardLayoutSwitcher.swift`:
- `LOGITECH_VENDOR_ID` / `LOGITECH_PRODUCT_ID` - your USB device IDs (find with `ioreg -p IOUSB`)
- `BRITISH_LAYOUT` / `ITALIAN_LAYOUT` - your keyboard layout IDs

## Commands

```bash
launchctl unload ~/Library/LaunchAgents/com.mattiacolombo.keyboardlayoutswitcher.plist  # stop
launchctl load ~/Library/LaunchAgents/com.mattiacolombo.keyboardlayoutswitcher.plist    # start
```
