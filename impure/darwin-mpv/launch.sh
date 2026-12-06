#!/bin/bash
set -euo pipefail

MACOS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IFS= read -r BREW_PREFIX < "$MACOS_DIR/../Resources/brew-prefix"
export PATH="$BREW_PREFIX/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
export MPVBUNDLE=true
LOG_DIR="$HOME/Library/Logs/mpv-launcher"
mkdir -p "$LOG_DIR"
cd "$HOME"
# Replace the launcher process; mpv remains inside the bundle and owns its Dock entry.
exec "$MACOS_DIR/mpv" --idle=yes --force-window=yes "$@" \
  </dev/null >>"$LOG_DIR/mpv.log" 2>&1
