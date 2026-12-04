#!/bin/bash
set -euo pipefail

if [[ $EUID -ne 0 || -z "${SUDO_USER:-}" ]]; then
    echo "Run from your own account with sudo: sudo ./scripts/install.sh"
    exit 1
fi

cd "$(dirname "$0")/.."

user="$SUDO_USER"
uid=$(id -u "$user")
home=$(dscl . -read "/Users/$user" NFSHomeDirectory | awk '{print $2}')
build=(sudo -u "$user" env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift build -c release)

"${build[@]}"
bin=$("${build[@]}" --show-bin-path)

launchctl bootout "gui/$uid/com.notchcat.app" 2>/dev/null || true
launchctl bootout system/com.notchcat.daemon 2>/dev/null || true

app="/Applications/Notch Cat.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Support/Info.plist "$app/Contents/"
cp Support/mascot.png Support/AppIcon.icns "$app/Contents/Resources/"
cp "$bin/NotchCat" "$bin/notchcat-host" "$app/Contents/MacOS/"
codesign --force --sign - "$app/Contents/MacOS/notchcat-host"
codesign --force --sign - "$app"
pkill -f "$app/Contents/MacOS/notchcat-host" || true

install -d /Library/PrivilegedHelperTools
install -m 755 "$bin/notchcatd" /Library/PrivilegedHelperTools/notchcatd
codesign --force --sign - /Library/PrivilegedHelperTools/notchcatd

install -m 644 Support/com.notchcat.daemon.plist /Library/LaunchDaemons/
install -m 644 Support/com.notchcat.app.plist /Library/LaunchAgents/

support="/Library/Application Support/Notch Cat"
install -d "$support"
rm -rf "$support/Extension"
cp -R Extension "$support/Extension"

hosts_dir="$home/Library/Application Support/Google/Chrome/NativeMessagingHosts"
sudo -u "$user" mkdir -p "$hosts_dir"
install -o "$user" -m 644 Support/com.notchcat.host.json "$hosts_dir/"

launchctl bootstrap system /Library/LaunchDaemons/com.notchcat.daemon.plist
launchctl bootstrap "gui/$uid" /Library/LaunchAgents/com.notchcat.app.plist

echo
echo "Notch Cat is installed. Click the notch or press Option-N."
echo "Chrome extension (one time): chrome://extensions → Developer mode → Load unpacked →"
echo "  $support/Extension"
