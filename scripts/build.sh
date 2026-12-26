#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
DIST="$ROOT/dist"
APP="$DIST/AppleTunel.app"
ARCH_FLAGS=()

cd "$ROOT"

UNIVERSAL=0
if swift build -c release --arch arm64 --arch x86_64 >/tmp/appletunel-universal.log 2>&1; then
  UNIVERSAL=1
else
  echo "Universal build failed; falling back to native arch. See /tmp/appletunel-universal.log"
  swift build -c release
fi

if [[ -x "$ROOT/.build/release/AppleTunel" ]]; then
  BIN_DIR="$ROOT/.build/release"
elif [[ -x "$ROOT/.build/apple/Products/Release/AppleTunel" ]]; then
  BIN_DIR="$ROOT/.build/apple/Products/Release"
elif [[ -x "$ROOT/.build/out/Products/Release/AppleTunel" ]]; then
  BIN_DIR="$ROOT/.build/out/Products/Release"
else
  echo "Release binary not found"
  exit 1
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Library/LaunchServices" "$APP/Contents/Library/LaunchDaemons"
SYSEXT="$APP/Contents/Library/SystemExtensions/app.appletunel.AppleTunelProxy.systemextension"
mkdir -p "$SYSEXT/Contents/MacOS"

cp "$BIN_DIR/AppleTunel" "$APP/Contents/MacOS/AppleTunel"
cp "$BIN_DIR/AppleTunelHelper" "$APP/Contents/Library/LaunchServices/AppleTunelHelper"
cp "$BIN_DIR/AppleTunelProxy" "$APP/Contents/MacOS/AppleTunelProxy"
cp "$BIN_DIR/AppleTunelProxy" "$SYSEXT/Contents/MacOS/AppleTunelProxy"
cp "$ROOT/App/AppleTunel/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/App/AppleTunelProxy/Info.plist" "$SYSEXT/Contents/Info.plist"
cp "$ROOT/Resources/exclusions.default.txt" "$APP/Contents/Resources/exclusions.default.txt"
cp "$ROOT/Resources/doh-servers.json" "$APP/Contents/Resources/doh-servers.json"
cp "$ROOT/App/AppleTunelHelper/app.appletunel.helper.plist" "$APP/Contents/Library/LaunchDaemons/app.appletunel.helper.plist"
if [[ -f "$ROOT/Resources/AppIcon.icns" ]]; then
  cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi

codesign --force --sign - "$APP/Contents/MacOS/AppleTunelProxy"
codesign --force --sign - --entitlements "$ROOT/App/AppleTunelProxy/AppleTunelProxy.entitlements" "$SYSEXT" || codesign --force --sign - "$SYSEXT"
codesign --force --sign - "$APP/Contents/Library/LaunchServices/AppleTunelHelper"
codesign --force --sign - "$APP/Contents/MacOS/AppleTunel"
codesign --force --sign - --entitlements "$ROOT/App/AppleTunel/AppleTunel.entitlements" "$APP"
codesign --verify --verbose=2 "$APP"

mkdir -p "$DIST"
(
  cd "$DIST"
  ditto -c -k --keepParent AppleTunel.app AppleTunel.zip
  shasum -a 256 AppleTunel.zip | tee AppleTunel.zip.sha256
)

echo "universal=$UNIVERSAL"
file "$APP/Contents/MacOS/AppleTunel"
