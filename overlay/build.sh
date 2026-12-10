#!/bin/sh
# Builds overlay/build/Midway.app (menu-bar app, no Dock icon). Needs Xcode command line tools.
set -e
cd "$(dirname "$0")"
APP=build/Midway.app
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS"
swiftc -O -swift-version 5 -o "$APP/Contents/MacOS/Midway" main.swift
cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Midway</string>
  <key>CFBundleIdentifier</key><string>local.midway-overlay</string>
  <key>CFBundleExecutable</key><string>Midway</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>0.1</string>
  <key>LSUIElement</key><true/>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
</dict></plist>
EOF
# stable identity (make-cert.sh) keeps Screen Recording permission across rebuilds; ad-hoc otherwise
if security find-certificate -c "Midway Local Signing" >/dev/null 2>&1; then ID="Midway Local Signing"; else ID=-; fi
codesign --force --sign "$ID" "$APP"
"$APP/Contents/MacOS/Midway" --selftest
echo "built $APP"
