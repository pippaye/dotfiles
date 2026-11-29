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

extract_pref_keys() {
  awk '
    {
      line = $0
      sub(/\r$/, "", line)
      if (line ~ /^[[:space:]]*user_pref\([[:space:]]*"[^"]+"[[:space:]]*,/) {
        sub(/^[[:space:]]*user_pref\([[:space:]]*"/, "", line)
        sub(/"[[:space:]]*,.*$/, "", line)
        print line
      }
    }
  '
}

is_firefox_running() {
  local profile_dir="$1"
  case "$OS" in
    Darwin)
      pgrep -x firefox >/dev/null 2>&1
      ;;
    Linux)
      if [[ -L "$profile_dir/lock" ]]; then
        local target pid
        target="$(readlink "$profile_dir/lock" || true)"
        pid="${target##*+}"
        if [[ "$pid" =~ ^[0-9]+$ ]] && kill -0 "$pid" 2>/dev/null; then
          return 0
        fi
      fi
      pgrep -x firefox >/dev/null 2>&1 || pgrep -x .firefox-wrappe >/dev/null 2>&1
      ;;
    *)
      return 1
      ;;
  esac
}

rollback_removed_prefs() {
  local profile_dir="$1"
  local new_rendered="$2"
  local old_user_js="$profile_dir/user.js"
  local prefs_js="$profile_dir/prefs.js"

  [[ -f "$old_user_js" ]] || return 0
  [[ -f "$prefs_js" ]] || return 0

  local old_keys new_keys removed_keys
  old_keys="$(extract_pref_keys < "$old_user_js" | sort -u)"
  new_keys="$(printf '%s\n' "$new_rendered" | extract_pref_keys | sort -u)"

  removed_keys="$(awk '
    NR == FNR { keep[$0] = 1; next }
    $0 != "" && !($0 in keep) { print $0 }
  ' <(printf '%s\n' "$new_keys") <(printf '%s\n' "$old_keys"))"

  [[ -n "$removed_keys" ]] || return 0

  # Filter to keys that actually exist in prefs.js
  local present_removed
  present_removed="$(awk '
    NR == FNR { rem[$0] = 1; next }
    {
      line = $0
      sub(/\r$/, "", line)
      if (line ~ /^[[:space:]]*user_pref\([[:space:]]*"[^"]+"[[:space:]]*,/) {
        k = line
        sub(/^[[:space:]]*user_pref\([[:space:]]*"/, "", k)
        sub(/"[[:space:]]*,.*$/, "", k)
        if (k in rem) print k
      }
    }
  ' <(printf '%s\n' "$removed_keys") "$prefs_js" | sort -u)"

  [[ -n "$present_removed" ]] || return 0

  if [[ "$DRY_RUN" == "1" ]]; then
    while IFS= read -r k; do
      [[ -n "$k" ]] && echo "[dry-run] rollback pref -> $k (from prefs.js)"
    done <<< "$present_removed"
    return 0
  fi

  if is_firefox_running "$profile_dir"; then
    echo "error: detected removed pref(s) that must be rolled back from prefs.js:" >&2
    while IFS= read -r k; do
      [[ -n "$k" ]] && echo "  - $k" >&2
    done <<< "$present_removed"
    echo "Please quit Firefox first, then re-run so prefs.js can be cleaned without being overwritten on exit." >&2
    exit 1
  fi

  local tmp="$profile_dir/.tmp.prefs.js"
  awk '
    NR == FNR { rem[$0] = 1; next }
    {
      line = $0
      sub(/\r$/, "", line)
      if (line ~ /^[[:space:]]*user_pref\([[:space:]]*"[^"]+"[[:space:]]*,/) {
        k = line
        sub(/^[[:space:]]*user_pref\([[:space:]]*"/, "", k)
        sub(/"[[:space:]]*,.*$/, "", k)
        if (k in rem) next
      }
      print $0
    }
  ' <(printf '%s\n' "$present_removed") "$prefs_js" > "$tmp"
  mv "$tmp" "$prefs_js"

  while IFS= read -r k; do
    [[ -n "$k" ]] && echo "rolled back pref       -> $k (removed from prefs.js)"
  done <<< "$present_removed"
}

render_ext_prefs() {
  local toml_file="$1"
  [[ -f "$toml_file" ]] || return 0
  command -v python3 >/dev/null 2>&1 || return 0

  python3 - "$toml_file" <<'PYEOF'
import json
import sys

toml_file = sys.argv[1]
try:
    import tomllib
except ImportError:
    sys.exit(0)

with open(toml_file, "rb") as f:
    addons = tomllib.load(f)

blocks = []
for name, cfg in addons.items():
    if not isinstance(cfg, dict):
        continue
    lines = []
    prefs = cfg.get("prefs")
    if isinstance(prefs, dict):
        for k, v in prefs.items():
            lines.append(f"user_pref({json.dumps(k)}, {json.dumps(v)});")
    raw_js = cfg.get("user_js")
    if isinstance(raw_js, str) and raw_js.strip():
        lines.append(raw_js.strip())
    if lines:
        blocks.append(f"// Extension: {name}\n" + "\n".join(lines))

if blocks:
    print("\n// --- Extension hooks (from extensions.toml) ---")
    print("\n\n".join(blocks))
PYEOF
}

deploy_extensions() {
  local profile_dir="$1"
  local toml_file="$SCRIPT_DIR/extensions.toml"
  local ext_dir="$profile_dir/extensions"

  [[ -f "$toml_file" ]] || return 0

  if ! command -v python3 >/dev/null 2>&1; then
    echo "error: python3 is required to install extensions from extensions.toml" >&2
    exit 1
  fi

  python3 - "$toml_file" "$ext_dir" "$DRY_RUN" <<'PYEOF'
import concurrent.futures
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request
import zipfile

toml_file, ext_dir, dry_run_arg = sys.argv[1], sys.argv[2], sys.argv[3]
dry_run = dry_run_arg == "1"

def load_toml(path):
    try:
        import tomllib
        with open(path, "rb") as f:
            return tomllib.load(f)
    except ImportError:
        # Minimal fallback for Python < 3.11 (supports [section] and key = "val")
        data = {}
        current = None
        with open(path, "r", encoding="utf-8") as f:
            for raw in f:
                line = raw.split("#", 1)[0].strip()
                if not line:
                    continue
                m = re.match(r"^\[([^\]]+)\]$", line)
                if m:
                    current = m.group(1).strip().strip('"').strip("'")
                    data.setdefault(current, {})
                    continue
                if "=" in line and current is not None:
                    k, v = line.split("=", 1)
                    data[current][k.strip()] = v.strip().strip('"').strip("'")
        return data

def fetch_bytes(url, timeout=15, retries=3):
    last_err = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return r.read()
        except Exception as e:
            last_err = e
            if attempt + 1 < retries:
                time.sleep(0.5 * (attempt + 1))
    raise last_err

def amo_resolve(slug):
    url = f"https://addons.mozilla.org/api/v5/addons/addon/{urllib.parse.quote(slug, safe='')}/"
    meta = json.loads(fetch_bytes(url, timeout=15))
    guid = meta.get("guid")
    file_url = (meta.get("current_version") or {}).get("file", {}).get("url")
    if not file_url:
        file_url = f"https://addons.mozilla.org/firefox/downloads/latest/{urllib.parse.quote(slug, safe='')}/latest.xpi"
    return guid, file_url

def extract_id_from_xpi(xpi_path):
    with zipfile.ZipFile(xpi_path) as z:
        m = json.loads(z.read("manifest.json"))
    return (
        (m.get("browser_specific_settings") or {}).get("gecko", {}).get("id")
        or (m.get("applications") or {}).get("gecko", {}).get("id")
    )

def resolve_entry(name, cfg):
    if "url" in cfg:
        return name, cfg.get("id"), cfg["url"], None
    slug = cfg.get("slug", name)
    try:
        guid, file_url = amo_resolve(slug)
        if not guid:
            return name, None, None, f"AMO returned no guid for slug '{slug}'"
        return name, guid, file_url, None
    except Exception as e:
        return name, None, None, f"AMO lookup failed for '{slug}': {e}"

addons = load_toml(toml_file)
if not dry_run:
    os.makedirs(ext_dir, exist_ok=True)

with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
    futures = [pool.submit(resolve_entry, name, cfg or {}) for name, cfg in addons.items()]
    results = [f.result() for f in futures]

installed = 0
skipped = 0
failed = 0

for name, addon_id, url, err in results:
    if err:
        print(f"warn: {name}: {err}", file=sys.stderr)
        failed += 1
        continue

    if addon_id:
        dst = os.path.join(ext_dir, f"{addon_id}.xpi")
        if os.path.exists(dst):
            skipped += 1
            continue
        if dry_run:
            print(f"[dry-run] {name:30s} -> {addon_id}.xpi")
            installed += 1
            continue
    elif dry_run:
        print(f"[dry-run] {name:30s} -> (id resolved on download) {url}")
        installed += 1
        continue

    print(f"downloading {name} ...")
    tmp = os.path.join(ext_dir, f".tmp.{name}.xpi")
    try:
        data = fetch_bytes(url, timeout=30)
        with open(tmp, "wb") as out:
            out.write(data)
        if not addon_id:
            addon_id = extract_id_from_xpi(tmp)
            if not addon_id:
                raise RuntimeError("manifest.json missing gecko.id")
        dst = os.path.join(ext_dir, f"{addon_id}.xpi")
        if os.path.exists(dst):
            os.remove(tmp)
            skipped += 1
        else:
            os.replace(tmp, dst)
            installed += 1
    except Exception as e:
        if os.path.exists(tmp):
            os.remove(tmp)
        print(f"warn: failed to download {name} ({url}): {e}", file=sys.stderr)
        failed += 1

prefix = "[dry-run] extensions  " if dry_run else "deployed extensions   "
action = "to download" if dry_run else "downloaded"
msg = f"{prefix} -> {installed} {action}, {skipped} already present"
if failed:
    msg += f", {failed} failed"
print(msg)
if failed:
    sys.exit(1)
PYEOF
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
    local rendered ext_prefs
    rendered="$(render_user_js "$SCRIPT_DIR/user.js")"
    ext_prefs="$(render_ext_prefs "$SCRIPT_DIR/extensions.toml")"
    if [[ -n "$ext_prefs" ]]; then
      rendered="${rendered}"$'\n'"${ext_prefs}"
    fi

    rollback_removed_prefs "$profile_dir" "$rendered"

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
