#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="${1:-$ROOT/dist/AppleTunel.app}"
SUPPORT="$HOME/Library/Application Support/AppleTunel"
SNAPSHOT="$SUPPORT/network-snapshot.json"

if [[ -x "$APP/Contents/MacOS/AppleTunel" ]]; then
  "$APP/Contents/MacOS/AppleTunel" --uninstall || true
fi

if [[ -f "$SNAPSHOT" && -x "$APP/Contents/Library/LaunchServices/AppleTunelHelper" ]]; then
  "$APP/Contents/Library/LaunchServices/AppleTunelHelper" restore "$SNAPSHOT" || true
fi

if [[ ! -f "$SNAPSHOT" ]]; then
  echo "No snapshot found. Turning auto proxy off on enabled services only."
  while IFS= read -r service; do
    [[ -z "$service" || "$service" == An\ asterisk* || "$service" == \** ]] && continue
    networksetup -setautoproxystate "$service" off || true
    networksetup -setwebproxystate "$service" off || true
    networksetup -setsecurewebproxystate "$service" off || true
    networksetup -setsocksfirewallproxystate "$service" off || true
  done < <(networksetup -listallnetworkservices)
  for key in HTTP_PROXY HTTPS_PROXY ALL_PROXY NO_PROXY http_proxy https_proxy all_proxy no_proxy; do
    launchctl unsetenv "$key" || true
  done
fi

rm -rf "$SUPPORT"
echo "AppleTunel support files removed. Move the app to Trash to finish uninstall."
