#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MODE="all"
PROFILE_NAME=""
DRY_RUN=0

for arg in "$@"; do
  case "$arg" in
    all|prefs|exts)
      MODE="$arg"
      ;;
    --dry-run|-n)
      DRY_RUN=1
      ;;
    -h|--help)
      echo "Usage: $0 [all|prefs|exts] [--dry-run|-n] [profile-name]"
      exit 0
      ;;
    *)
      PROFILE_NAME="$arg"
      ;;
  esac
done

OS="$(uname -s)"
TAGS=""
case "$OS" in
  Darwin)
    TAGS="darwin"
    ;;
  Linux)
    TAGS="linux"
    if [[ -f /etc/NIXOS ]]; then
      TAGS="linux nixos"
    fi
    ;;
  *)
    echo "error: unsupported OS: $OS" >&2
    exit 1
    ;;
esac

find_profile_base() {
  case "$OS" in
    Darwin)
      echo "$HOME/Library/Application Support/Firefox"
      ;;
    Linux)
      local xdg_dir="${XDG_CONFIG_HOME:-$HOME/.config}/mozilla/firefox"
      if [[ -f "$HOME/.mozilla/firefox/profiles.ini" ]]; then
        echo "$HOME/.mozilla/firefox"
      elif [[ -f "$xdg_dir/profiles.ini" ]]; then
        echo "$xdg_dir"
      else
        echo "$HOME/.mozilla/firefox"
      fi
      ;;
  esac
}

resolve_profile_dir() {
  local base="$1"
  local ini="$base/profiles.ini"
  local target="$2"

  local resolved
  resolved="$(awk -v target="$target" '
    { sub(/\r$/, "") }
    /^\[/ {
      sec = substr($0, 2, length($0) - 2)
      if (sec ~ /^Profile/) {
        p_idx++
        p_rel[p_idx] = 1
      }
      next
    }
    sec ~ /^Install/ && $0 ~ /^Default=/ {
      if (install_default == "") install_default = substr($0, 9)
    }
    sec ~ /^Profile/ {
      if ($0 ~ /^Name=/) p_name[p_idx] = substr($0, 6)
      else if ($0 ~ /^Path=/) p_path[p_idx] = substr($0, 6)
      else if ($0 ~ /^IsRelative=/) p_rel[p_idx] = substr($0, 12)
      else if ($0 ~ /^Default=1$/) p_def[p_idx] = 1
    }
    END {
      if (target != "") {
        for (i = 1; i <= p_idx; i++) {
          if (p_name[i] == target || p_path[i] == target) {
            print p_rel[i] "\t" p_path[i]
            exit 0
          }
        }
        exit 1
      }
      if (install_default != "") {
        print "1\t" install_default
        exit 0
      }
      for (i = 1; i <= p_idx; i++) {
        if (p_def[i] == 1 && p_path[i] != "") {
          print p_rel[i] "\t" p_path[i]
          exit 0
        }
      }
      if (p_idx == 1 && p_path[1] != "") {
        print p_rel[1] "\t" p_path[1]
        exit 0
      }
      exit 1
    }
  ' "$ini")" || return 1

  local is_rel="${resolved%%$'\t'*}"
  local rel_path="${resolved#*$'\t'}"
  if [[ "$is_rel" == "1" ]]; then
    echo "$base/$rel_path"
  else
    echo "$rel_path"
  fi
}

render_user_js() {
  local src="$1"
  awk -v tags="$TAGS" '
    BEGIN {
      n = split(tags, arr, /[[:space:]]+/)
      for (i = 1; i <= n; i++) {
        if (arr[i] != "") active[arr[i]] = 1
      }
      depth = 0
      emit[0] = 1
    }
    {
      line = $0
      sub(/\r$/, "", line)
      if (line ~ /^[[:space:]]*\/\/[[:space:]]*@if[[:space:]]+/) {
        cond = line
        sub(/^[[:space:]]*\/\/[[:space:]]*@if[[:space:]]+/, "", cond)
        matched = 0
        m = split(cond, req, /[[:space:]]+/)
        for (i = 1; i <= m; i++) {
          if (req[i] in active) matched = 1
        }
        depth++
        self_match[depth] = matched
        emit[depth] = (emit[depth - 1] && matched) ? 1 : 0
        next
      }
      if (line ~ /^[[:space:]]*\/\/[[:space:]]*@else([[:space:]]|$)/) {
        if (depth == 0) {
          print "error: unexpected @else at line " NR > "/dev/stderr"
          exit 1
        }
        emit[depth] = (emit[depth - 1] && !self_match[depth]) ? 1 : 0
        next
      }
      if (line ~ /^[[:space:]]*\/\/[[:space:]]*@endif([[:space:]]|$)/) {
        if (depth == 0) {
          print "error: unexpected @endif at line " NR > "/dev/stderr"
          exit 1
        }
        depth--
        next
      }
      if (emit[depth]) print line
    }
    END {
      if (depth != 0) {
        print "error: unclosed @if block in user.js" > "/dev/stderr"
        exit 1
      }
    }
  ' "$src"
}

deploy_extensions() {
  local profile_dir="$1"
  local list_file="$SCRIPT_DIR/extensions.txt"
  local ext_dir="$profile_dir/extensions"

  [[ -f "$list_file" ]] || return 0

  if [[ "$DRY_RUN" != "1" ]]; then
    mkdir -p "$ext_dir"
  fi

  local installed=0
  local skipped=0
  local line addon_id url dst tmp

  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    [[ -z "${line// }" ]] && continue
    [[ "$line" =~ ^[[:space:]]*# ]] && continue

    read -r addon_id url <<< "$line"
    dst="$ext_dir/$addon_id.xpi"

    if [[ -f "$dst" ]]; then
      skipped=$((skipped + 1))
      continue
    fi

    if [[ "$DRY_RUN" == "1" ]]; then
      echo "[dry-run] download     -> $dst"
      installed=$((installed + 1))
      continue
    fi

    echo "downloading $addon_id ..."
    tmp="$ext_dir/.tmp.$addon_id.xpi"
    if curl -fsSL "$url" -o "$tmp"; then
      mv "$tmp" "$dst"
      installed=$((installed + 1))
    else
      rm -f "$tmp"
      echo "warn: failed to download $addon_id ($url)" >&2
    fi
  done < "$list_file"

  if [[ "$DRY_RUN" == "1" ]]; then
    echo "[dry-run] extensions   -> $installed to download, $skipped already present"
  else
    echo "deployed extensions    -> $installed downloaded, $skipped already present"
  fi
}

main() {
  local base
  base="$(find_profile_base)"
  local ini="$base/profiles.ini"

  if [[ ! -f "$ini" ]]; then
    echo "error: $ini not found. Launch Firefox once to create a profile, then re-run." >&2
    exit 1
  fi

  local profile_dir
  if ! profile_dir="$(resolve_profile_dir "$base" "$PROFILE_NAME")"; then
    if [[ -n "$PROFILE_NAME" ]]; then
      echo "error: profile '$PROFILE_NAME' not found in $ini" >&2
    else
      echo "error: could not determine default profile from $ini" >&2
    fi
    exit 1
  fi

  if [[ ! -d "$profile_dir" ]]; then
    echo "error: resolved profile directory does not exist: $profile_dir" >&2
    exit 1
  fi

  echo "platform tags: $TAGS"
  echo "target profile: $profile_dir"

  if [[ "$MODE" == "all" || "$MODE" == "prefs" ]]; then
    local rendered
    rendered="$(render_user_js "$SCRIPT_DIR/user.js")"

    if [[ "$DRY_RUN" == "1" ]]; then
      echo "[dry-run] user.js      -> $profile_dir/user.js"
    else
      printf '%s\n' "$rendered" > "$profile_dir/user.js"
      echo "deployed user.js       -> $profile_dir/user.js"
    fi

    if [[ -d "$SCRIPT_DIR/chrome" ]] && [[ -n "$(ls -A "$SCRIPT_DIR/chrome")" ]]; then
      if [[ "$DRY_RUN" == "1" ]]; then
        echo "[dry-run] chrome/      -> $profile_dir/chrome/"
      else
        mkdir -p "$profile_dir/chrome"
        cp -R "$SCRIPT_DIR/chrome/." "$profile_dir/chrome/"
        echo "deployed chrome/       -> $profile_dir/chrome/"
      fi
    fi
  fi

  if [[ "$MODE" == "all" || "$MODE" == "exts" ]]; then
    deploy_extensions "$profile_dir"
  fi

  if [[ "$DRY_RUN" == "1" ]]; then
    echo "dry-run complete (no files written)."
  else
    echo "done. Restart Firefox for changes to take effect."
  fi
}

main
