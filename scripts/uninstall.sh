#!/bin/bash
set -euo pipefail

if [[ $EUID -ne 0 || -z "${SUDO_USER:-}" ]]; then
    echo "Run from your own account with sudo: sudo ./scripts/uninstall.sh"
    exit 1
fi

support="/Library/Application Support/Kitsu"

if grep -q '"isOn":true' "$support/state.json" 2>/dev/null; then
    echo "A plan is still on. Turn every plan off before uninstalling."
    exit 1
fi

user="$SUDO_USER"
uid=$(id -u "$user")
home=$(dscl . -read "/Users/$user" NFSHomeDirectory | awk '{print $2}')

launchctl bootout "gui/$uid/com.kitsu.app" 2>/dev/null || true
launchctl bootout system/com.kitsu.daemon 2>/dev/null || true

rm -rf /Applications/Kitsu.app "$support"
rm -f /Library/PrivilegedHelperTools/kitsud
rm -f /Library/LaunchDaemons/com.kitsu.daemon.plist /Library/LaunchAgents/com.kitsu.app.plist
rm -f "$home/Library/Application Support/Google/Chrome/NativeMessagingHosts/com.kitsu.host.json"

echo "Kitsu is uninstalled. Remove the Chrome extension from chrome://extensions."
