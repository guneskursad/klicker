#!/usr/bin/env bash
# Build Klicker.app: release binary + Info.plist + icon + bundled sound packs, ad-hoc signed.
# ./build.sh --install  also moves the app to /Applications.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release --product Klicker
bin="$(swift build -c release --product Klicker --show-bin-path)/Klicker"

app=Klicker.app
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$bin" "$app/Contents/MacOS/Klicker"
cp -R sounds "$app/Contents/Resources/sounds"
# Personal-use packs: kept out of git, bundled only into the local build.
if [ -d sounds-local ]; then cp -R sounds-local/. "$app/Contents/Resources/sounds/"; fi
cp design/icon/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"

cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>io.github.guneskursad.klicker</string>
    <key>CFBundleName</key><string>Klicker</string>
    <key>CFBundleExecutable</key><string>Klicker</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1.1</string>
    <key>CFBundleVersion</key><string>2</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force -s - "$app"
echo "Built $app"

if [ "${1:-}" = "--install" ]; then
    pkill -x Klicker || true
    rm -rf "/Applications/$app"
    mv "$app" /Applications/
    echo "Installed /Applications/$app"
fi
