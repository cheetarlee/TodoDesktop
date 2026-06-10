#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

mkdir -p .build/cache .build/module-cache .swiftpm-home

export HOME="$ROOT_DIR/.swiftpm-home"
export CLANG_MODULE_CACHE_PATH="$ROOT_DIR/.build/module-cache"

echo "Building TodoDesktop..."
swift build --disable-sandbox --cache-path "$ROOT_DIR/.build/cache"

APP_DIR="$ROOT_DIR/dist/TodoDesktop.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "Packaging TodoDesktop.app..."
rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$ROOT_DIR/.build/debug/TodoDesktop" "$MACOS_DIR/TodoDesktop"

cat > "$CONTENTS_DIR/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>TodoDesktop</string>
    <key>CFBundleIdentifier</key>
    <string>local.codex.TodoDesktop</string>
    <key>CFBundleName</key>
    <string>TodoDesktop</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

printf "APPL????" > "$CONTENTS_DIR/PkgInfo"
echo "Signing TodoDesktop.app..."
codesign --force --deep --sign - "$APP_DIR" >/dev/null

echo "Opening TodoDesktop.app..."
open -n "$APP_DIR"
