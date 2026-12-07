#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
BUILD_DIR="${PET_BUILD_DIR:-$PWD/build}"
BUNDLE_ID="${PET_BUNDLE_ID:-org.desktop-pet.mote.demo}"
MACOS_MIN="${MACOSX_DEPLOYMENT_TARGET:-13.0}"
TARGET="$(uname -m)-apple-macosx$MACOS_MIN"
mkdir -p "$BUILD_DIR"
stage="$(mktemp -d "$BUILD_DIR/.mote.XXXXXX")"
trap 'rm -rf "$stage"' EXIT
app="$stage/Mote.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Info.plist "$app/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$app/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :LSMinimumSystemVersion $MACOS_MIN" "$app/Contents/Info.plist"
cp -R Resources/. "$app/Contents/Resources/"
xcrun --sdk macosx swiftc -target "$TARGET" -module-cache-path "$BUILD_DIR/ModuleCache" -O \
    Sources/*.swift -o "$app/Contents/MacOS/Mote"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
if [[ -e "$BUILD_DIR/Mote.app" ]]; then
    mv "$BUILD_DIR/Mote.app" "$stage/old.app"
    if ! mv "$app" "$BUILD_DIR/Mote.app"; then
        mv "$stage/old.app" "$BUILD_DIR/Mote.app"
        exit 1
    fi
else
    mv "$app" "$BUILD_DIR/Mote.app"
fi
printf '%s\n' "$BUILD_DIR/Mote.app"
