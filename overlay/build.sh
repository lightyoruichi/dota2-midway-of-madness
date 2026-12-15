#!/bin/sh
# Builds overlay/build/Midway.app (menu-bar app, no Dock icon). Needs Xcode command line tools.
# UNIVERSAL=1 ./build.sh  → Apple silicon + Intel binary (for releases; twice the compile time).
set -e
cd "$(dirname "$0")"
APP=build/Midway.app
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
F="-O -swift-version 5"
if [ -n "$UNIVERSAL" ]; then
  swiftc $F -target arm64-apple-macos13.0 -o build/arm64 main.swift
  swiftc $F -target x86_64-apple-macos13.0 -o build/x86_64 main.swift
  lipo -create build/arm64 build/x86_64 -output "$APP/Contents/MacOS/Midway"; rm build/arm64 build/x86_64
else
  swiftc $F -target "$(uname -m)-apple-macos13.0" -o "$APP/Contents/MacOS/Midway" main.swift
fi
cp -RL ../skill "$APP/Contents/Resources/skill"   # fallback when ~/.claude/skills/dota2-midway isn't installed
VERSION=$(git describe --tags --abbrev=0 2>/dev/null | sed 's/^v//'); VERSION=${VERSION:-0.2}
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>Midway</string>
  <key>CFBundleIdentifier</key><string>local.midway-overlay</string>
  <key>CFBundleExecutable</key><string>Midway</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>LSUIElement</key><true/>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
</dict></plist>
PLIST
# stable identity (make-cert.sh) keeps Screen Recording permission across rebuilds; ad-hoc otherwise
if security find-certificate -c "Midway Local Signing" >/dev/null 2>&1; then ID="Midway Local Signing"; else ID=-; fi
codesign --force --sign "$ID" "$APP"
"$APP/Contents/MacOS/Midway" --selftest
echo "built $APP"
