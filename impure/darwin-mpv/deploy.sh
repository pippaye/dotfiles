#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP="/Applications/mpv.app"
BUNDLE_ID="local.ashenye.mpv-launcher"
PLIST_BUDDY="/usr/libexec/PlistBuddy"

if [[ "$(uname -s)" != Darwin ]]; then
  echo 'error: this launcher requires macOS' >&2
  exit 1
fi
if ! command -v brew >/dev/null 2>&1; then
  echo 'error: install Homebrew and run brew install mpv first' >&2
  exit 1
fi
BREW_PREFIX="$(brew --prefix)"
MPV_PREFIX="$(brew --prefix mpv)"
ICON="$MPV_PREFIX/share/icons/hicolor/128x128/apps/mpv.png"
if [[ ! -x "$BREW_PREFIX/bin/mpv" || ! -f "$ICON" ]]; then
  echo 'error: run brew install mpv first (binary and icon are required)' >&2
  exit 1
fi

# Only replace an app created by this launcher, including the original local version.
if [[ -e "$APP" || -L "$APP" ]]; then
  EXISTING_ID="$("$PLIST_BUDDY" -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist" 2>/dev/null || true)"
  if [[ -L "$APP" || "$EXISTING_ID" != "$BUNDLE_ID" ]]; then
    printf 'error: refusing to replace an unrelated application: %s\n' "$APP" >&2
    exit 1
  fi
fi

# Build and verify before replacing the installed app, on the same filesystem.
STAGING_DIR="$(mktemp -d /Applications/.mpv-launcher.XXXXXX)"
trap 'rm -rf "$STAGING_DIR"' EXIT
STAGED_APP="$STAGING_DIR/mpv.app"
osacompile -o "$STAGED_APP" "$SCRIPT_DIR/launcher.applescript"
RESOURCES="$STAGED_APP/Contents/Resources"
PLIST="$STAGED_APP/Contents/Info.plist"
cp "$SCRIPT_DIR/launch.sh" "$RESOURCES/launch.sh"
chmod 755 "$RESOURCES/launch.sh"
printf '%s\n' "$BREW_PREFIX" > "$RESOURCES/brew-prefix"
sips -s format icns "$ICON" --out "$RESOURCES/mpv.icns" >/dev/null
"$PLIST_BUDDY" -c "Add :CFBundleIdentifier string $BUNDLE_ID" "$PLIST"
"$PLIST_BUDDY" -c 'Set :CFBundleName mpv' "$PLIST"
"$PLIST_BUDDY" -c 'Set :CFBundleIconFile mpv.icns' "$PLIST"
"$PLIST_BUDDY" -c 'Delete :CFBundleIconName' "$PLIST"
plutil -lint "$PLIST"
codesign --force --sign - "$STAGED_APP"
codesign --verify "$STAGED_APP"

if [[ -e "$APP" ]]; then
  mv "$APP" "$STAGING_DIR/previous.app"
fi
if ! mv "$STAGED_APP" "$APP"; then
  if [[ -e "$STAGING_DIR/previous.app" ]]; then
    mv "$STAGING_DIR/previous.app" "$APP"
  fi
  exit 1
fi
touch "$APP"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP"
# Refresh Launchpad's icon cache; Dock restarts automatically.
killall Dock 2>/dev/null || true
printf 'Installed %s\nmpv: %s/bin/mpv\nLog: ~/Library/Logs/mpv-launcher/mpv.log\n' "$APP" "$BREW_PREFIX"
