#!/bin/bash

# Installation script for Logitech MX Keyboard Layout Switcher

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLIST_NAME="com.mattiacolombo.keyboardlayoutswitcher.plist"
LAUNCH_AGENTS_DIR="$HOME/Library/LaunchAgents"

echo "Installing Keyboard Layout Switcher..."

# Create LaunchAgents directory if it doesn't exist
mkdir -p "$LAUNCH_AGENTS_DIR"

# Stop existing service if running
launchctl unload "$LAUNCH_AGENTS_DIR/$PLIST_NAME" 2>/dev/null

# Copy plist to LaunchAgents
cp "$SCRIPT_DIR/$PLIST_NAME" "$LAUNCH_AGENTS_DIR/"

# Load the service
launchctl load "$LAUNCH_AGENTS_DIR/$PLIST_NAME"

echo ""
echo "Installation complete!"
echo ""
echo "The service is now running. It will:"
echo "  - Switch to British layout when Logitech receiver is connected"
echo "  - Switch to Italian-Pro layout when disconnected"
echo "  - Start automatically at login"
echo ""
echo "Log file: $SCRIPT_DIR/switcher.log"
echo ""
echo "Commands:"
echo "  Stop:    launchctl unload ~/Library/LaunchAgents/$PLIST_NAME"
echo "  Start:   launchctl load ~/Library/LaunchAgents/$PLIST_NAME"
echo "  Status:  launchctl list | grep keyboardlayoutswitcher"
