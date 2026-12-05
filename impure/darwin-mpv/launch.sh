#!/bin/bash
set -euo pipefail

RESOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
IFS= read -r BREW_PREFIX < "$RESOURCE_DIR/brew-prefix"
export PATH="$BREW_PREFIX/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
MPV="$BREW_PREFIX/bin/mpv"
LOG_DIR="$HOME/Library/Logs/mpv-launcher"

if [[ ! -x "$MPV" ]]; then
  printf 'mpv was not found at %s. Run brew install mpv, then redeploy the launcher.\n' "$MPV" >&2
  exit 1
fi

mkdir -p "$LOG_DIR"
cd "$HOME"
nohup "$MPV" --idle=yes --force-window=yes -- "$@" \
  </dev/null >>"$LOG_DIR/mpv.log" 2>&1 &
