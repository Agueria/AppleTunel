#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/dist/AppleTunel.app"

if [[ -z "${APPLE_CERTIFICATE_BASE64:-}" || -z "${APPLE_CERTIFICATE_PASSWORD:-}" ]]; then
  echo "No Developer ID secrets; keeping the ad-hoc signed app."
  exit 0
fi

KEYCHAIN="$RUNNER_TEMP/appletunel-signing.keychain-db"
KEYCHAIN_PASSWORD="$(openssl rand -hex 16)"
CERT_PATH="$RUNNER_TEMP/developer-id.p12"

echo "$APPLE_CERTIFICATE_BASE64" | base64 --decode > "$CERT_PATH"
security create-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security set-keychain-settings -lut 21600 "$KEYCHAIN"
security unlock-keychain -p "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security import "$CERT_PATH" -k "$KEYCHAIN" -P "$APPLE_CERTIFICATE_PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$KEYCHAIN_PASSWORD" "$KEYCHAIN"
security list-keychains -d user -s "$KEYCHAIN" login.keychain

IDENTITY="$(security find-identity -v -p codesigning "$KEYCHAIN" | awk -F'\"' '/Developer ID Application/ {print $2; exit}')"
if [[ -z "$IDENTITY" ]]; then
  echo "Developer ID Application identity not found"
  exit 1
fi

codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP/Contents/MacOS/AppleTunelProxy"
codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP/Contents/Library/LaunchServices/AppleTunelHelper"
if [[ -d "$APP/Contents/Library/SystemExtensions/app.appletunel.AppleTunelProxy.systemextension" ]]; then
  codesign --force --options runtime --timestamp --entitlements "$ROOT/App/AppleTunelProxy/AppleTunelProxy.entitlements" --sign "$IDENTITY" \
    "$APP/Contents/Library/SystemExtensions/app.appletunel.AppleTunelProxy.systemextension"
fi
codesign --force --options runtime --timestamp --sign "$IDENTITY" "$APP/Contents/MacOS/AppleTunel"
codesign --force --options runtime --timestamp --entitlements "$ROOT/App/AppleTunel/AppleTunel.entitlements" --sign "$IDENTITY" "$APP"

if [[ -n "${APPLE_ID:-}" && -n "${APPLE_TEAM_ID:-}" && -n "${APPLE_APP_PASSWORD:-}" ]]; then
  ditto -c -k --keepParent "$APP" "$ROOT/dist/AppleTunel-notarize.zip"
  xcrun notarytool submit "$ROOT/dist/AppleTunel-notarize.zip" \
    --apple-id "$APPLE_ID" \
    --team-id "$APPLE_TEAM_ID" \
    --password "$APPLE_APP_PASSWORD" \
    --wait
  xcrun stapler staple "$APP"
fi

(
  cd "$ROOT/dist"
  ditto -c -k --keepParent AppleTunel.app AppleTunel.zip
  shasum -a 256 AppleTunel.zip | tee AppleTunel.zip.sha256
)
