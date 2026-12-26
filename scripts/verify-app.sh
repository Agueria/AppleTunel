#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
APP="$ROOT/dist/AppleTunel.app"

cd "$ROOT"
swift test

if [[ ! -x "$APP/Contents/MacOS/AppleTunel" ]]; then
  "$ROOT/scripts/build.sh"
fi

if [[ ! -x "$APP/Contents/MacOS/AppleTunel" ]]; then
  echo "AppleTunel.app is incomplete"
  exit 1
fi

echo "== codesign =="
codesign -dv --verbose=2 "$APP"
codesign --verify --verbose=2 "$APP"
echo "== spctl =="
spctl --assess --type execute -vv "$APP" || true
echo "== architectures =="
file "$APP/Contents/MacOS/AppleTunel"
lipo -info "$APP/Contents/MacOS/AppleTunel" || true
echo "== helper ping =="
"$APP/Contents/Library/LaunchServices/AppleTunelHelper" ping
echo "== NE stub =="
"$APP/Contents/MacOS/AppleTunelProxy" || true
echo "== PAC currently =="
networksetup -getautoproxyurl Wi-Fi || true
echo "verify complete"
