function mkcd {
  mkdir -p "$1" && cd "$1" || exit
}

function ns {
  nix search nixpkgs $@
}

function nd {
  nix develop ${1:=.}
}

function nsh {
  local args=()
  for arg in $@; do
  args+=("nixpkgs#$arg");
  done
  nix shell ${args[@]};
}

function nr {
  local pkg=$1
  shift
  nix run "nixpkgs#$pkg" -- "$@"
}

function np {
  nix build --print-out-paths --no-link nixpkgs#$1
}

# nbu <format> <drivation>
# <format> ::= arx | rpm | deb | dockerimage | appimage
function nbu {
  local format="$1"
  local derivation="$2"
  if [ -z "$format" ]; then
    echo "Error: <format> is required"
    echo "Usage: nbu <format> <derivation>"
    return 1
  fi
  if [ -z "$derivation" ]; then
    echo "Error: <derivation> is required"
    echo "Usage: nbu <format> <derivation>"
    return 1
  fi
  local bundler=""
  case "$format" in
    arx) bundler="github:Nixos/bundlers#toArx";;
    rpm) bundler="github:Nixos/bundlers#toRPM";;
    deb) bundler="github:Nixos/bundlers#toDEB";;
    dockerimage) bundler="github:Nixos/bundlers#toDockerImage";;
    appimage) bundler="github:ralismark/nix-appimage";;
    *) echo "Unknown format: $format"; return 1;;
  esac
  nix bundle --bundler "$bundler" "$derivation"
}

function append_path {
  for dir in "$@"; do
    if [ -d "$dir" ] && [[ ":$PATH:" != *":$dir:"* ]]; then
      export PATH="$PATH:$dir"
    fi
  done
}

function cwt {
  mkdir -p .codex/worktrees
  git worktree add .codex/worktrees/$1 -b $1
}

function xs {
  if [[ $# -lt 1 ]]; then
    echo "Usage: pssh proxy-ip:proxy-port [ssh args...]"
    return 1
  fi
  local proxy="$1"
  shift
  ssh -o "ProxyCommand=nc -x ${proxy} %h %p" "$@"
}

function kxs {
  if [[ $# -lt 1 ]]; then
    echo "Usage: pssh proxy-ip:proxy-port [ssh args...]"
    return 1
  fi
  local proxy="$1"
  shift
  kitten ssh -o "ProxyCommand=nc -x ${proxy} %h %p" "$@"
}

function up {
  local d=""
  local limit=${1:-1}
  for ((i=0; i<limit; i++)); do
    d+="../"
  done
  cd "$d"
}

function wttr {
  CITY=$(curl -s "https://r.inews.qq.com/api/ip2city" | jq '.city' -r)
  curl -s "wttr.in/${CITY}?lang=zh-cn" | bat
}

function pj_new {
  mkdir ~/repo/$1 && cd ~/repo/$1
}

function iv {
  fd --type=file | fzf --multi --preview 'bat --color=always --style=numbers --line-range=:100 {}' | xargs vim
}

function gtc {
    # 检查是否提供了仓库地址
    if [ -z "$1" ]; then
        echo "Usage: git_temp_clone <repository-url> [additional-git-clone-options]"
        return 1
    fi

    local repo_url="$1"
    shift # 移除第一个参数，方便将后续的参数传递给 git clone

    # 创建临时目录（兼顾 macOS 和 Linux 的 mktemp 命令差异）
    local temp_dir
    temp_dir=$(mktemp -d 2>/dev/null || mktemp -d -t 'git-tmp')

    if [ -z "$temp_dir" ] || [ ! -d "$temp_dir" ]; then
        echo "Error: Failed to create temporary directory."
        return 1
    fi

    echo "Created temporary directory: $temp_dir"

    # 执行克隆操作，将仓库直接克隆到该临时目录下
    if git clone "$repo_url" "$temp_dir" "$@"; then
        # 克隆成功后进入该目录
        cd "$temp_dir" || return 1
        echo "Successfully cloned and entered: $temp_dir"
    else
        # 如果克隆失败，清理刚刚创建的临时目录
        echo "Error: Git clone failed. Cleaning up temporary directory..."
        rm -rf "$temp_dir"
        return 1
    fi
}

function xctl {
    local action="${1:-status}"

    # ============================================================
    # Configuration
    #
    # Port priority:
    #   HTTP:  XCTL_HTTP_PORT  > XCTL_PORT > 7890
    #   SOCKS: XCTL_SOCKS_PORT > XCTL_PORT > 7890
    # ============================================================

    local host="${XCTL_HOST:-localhost}"

    local http_port="${XCTL_HTTP_PORT:-${XCTL_PORT:-7890}}"
    local socks_port="${XCTL_SOCKS_PORT:-${XCTL_PORT:-7890}}"

    local http_proxy_url="http://${host}:${http_port}"
    local socks_proxy_url="socks5h://${host}:${socks_port}"

    # 默认绕过
    local default_bypass="${XCTL_NO_PROXY:-localhost,127.0.0.1,::1}"
    local extra_bypass="${XCTL_NO_PROXY_EXTRA:-}"
    local bypass="${default_bypass}"

    if [[ -n "${extra_bypass}" ]]; then
        bypass="${bypass},${extra_bypass}"
    fi

    # ============================================================
    # Environment proxy
    # ============================================================

    case "${action}" in
        on)
            local mode="${2:-${XCTL_MODE:-all}}"

            # 切换前清理旧代理，避免模式残留
            unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY
            unset all_proxy ALL_PROXY
            unset no_proxy NO_PROXY

            case "${mode}" in
                http)
                    export http_proxy="${http_proxy_url}"
                    export https_proxy="${http_proxy_url}"
                    export HTTP_PROXY="${http_proxy_url}"
                    export HTTPS_PROXY="${http_proxy_url}"

                    echo "proxy on: HTTP"
                    echo "  http:   ${http_proxy_url}"
                    ;;

                socks)
                    export all_proxy="${socks_proxy_url}"
                    export ALL_PROXY="${socks_proxy_url}"

                    echo "proxy on: SOCKS5"
                    echo "  socks5: ${socks_proxy_url}"
                    ;;

                all)
                    export http_proxy="${http_proxy_url}"
                    export https_proxy="${http_proxy_url}"
                    export HTTP_PROXY="${http_proxy_url}"
                    export HTTPS_PROXY="${http_proxy_url}"

                    export all_proxy="${socks_proxy_url}"
                    export ALL_PROXY="${socks_proxy_url}"

                    echo "proxy on: HTTP + SOCKS5"
                    echo "  http:   ${http_proxy_url}"
                    echo "  socks5: ${socks_proxy_url}"
                    ;;

                *)
                    echo "unknown proxy mode: ${mode}"
                    echo "usage: xctl on [http|socks|all]"
                    return 1
                    ;;
            esac

            export no_proxy="${bypass}"
            export NO_PROXY="${bypass}"

            echo "  bypass: ${bypass}"
            ;;

        off)
            unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY
            unset all_proxy ALL_PROXY
            unset no_proxy NO_PROXY

            echo "proxy off"
            ;;

        status)
            if [[ -n "${http_proxy:-}" ]] ||
               [[ -n "${https_proxy:-}" ]] ||
               [[ -n "${all_proxy:-}" ]]; then
                echo "proxy: ON"
            else
                echo "proxy: OFF"
            fi

            echo
            echo "current:"
            echo "  http:   ${http_proxy:-<unset>}"
            echo "  https:  ${https_proxy:-<unset>}"
            echo "  socks5: ${all_proxy:-<unset>}"
            echo "  bypass: ${no_proxy:-<unset>}"

            echo
            echo "config:"
            echo "  mode:         ${XCTL_MODE:-all}"
            echo "  host:         ${host}"
            echo "  port:         ${XCTL_PORT:-7890}"
            echo "  http port:    ${http_port}"
            echo "  socks port:   ${socks_port}"
            echo "  no_proxy:     ${default_bypass}"
            echo "  extra bypass: ${extra_bypass:-<empty>}"
            ;;

        # ========================================================
        # Git proxy
        #
        # HTTPS remote:
        #   http_proxy / https_proxy
        #
        # SSH remote:
        #   GIT_SSH_COMMAND
        #
        # 不修改 ~/.gitconfig
        # 不修改 ~/.ssh/config
        # ========================================================

        git)
            local git_action="${2:-status}"
            local git_mode="${3:-${XCTL_GIT_MODE:-all}}"

            case "${git_action}" in
                on)
                    # 第一次启用时保存用户原来的 git alias
                    if [[ "${XCTL_GIT_ALIAS_SAVED:-0}" != "1" ]]; then
                        XCTL_GIT_ALIAS_BACKUP="$(alias git 2>/dev/null || true)"
                        XCTL_GIT_ALIAS_SAVED=1
                    fi

                    # 移除当前 git alias
                    unalias git 2>/dev/null || true

                    case "${git_mode}" in
                        http)
                            alias git="env \
http_proxy='${http_proxy_url}' \
https_proxy='${http_proxy_url}' \
HTTP_PROXY='${http_proxy_url}' \
HTTPS_PROXY='${http_proxy_url}' \
no_proxy='${bypass}' \
NO_PROXY='${bypass}' \
git"

                            XCTL_GIT_ACTIVE_MODE="http"

                            echo "git proxy on: HTTP"
                            echo "  http:   ${http_proxy_url}"
                            echo "  bypass: ${bypass}"
                            ;;

                        socks)
                            alias git="env \
GIT_SSH_COMMAND='ssh -o ProxyCommand=\"nc -x ${host}:${socks_port} -X 5 %h %p\"' \
git"

                            XCTL_GIT_ACTIVE_MODE="socks"

                            echo "git proxy on: SOCKS5"
                            echo "  socks5: ${host}:${socks_port}"
                            ;;

                        all)
                            alias git="env \
http_proxy='${http_proxy_url}' \
https_proxy='${http_proxy_url}' \
HTTP_PROXY='${http_proxy_url}' \
HTTPS_PROXY='${http_proxy_url}' \
no_proxy='${bypass}' \
NO_PROXY='${bypass}' \
GIT_SSH_COMMAND='ssh -o ProxyCommand=\"nc -x ${host}:${socks_port} -X 5 %h %p\"' \
git"

                            XCTL_GIT_ACTIVE_MODE="all"

                            echo "git proxy on: HTTP + SOCKS5"
                            echo "  http:   ${http_proxy_url}"
                            echo "  socks5: ${host}:${socks_port}"
                            echo "  bypass: ${bypass}"
                            ;;

                        *)
                            echo "unknown git proxy mode: ${git_mode}"
                            echo "usage: xctl git on [http|socks|all]"
                            return 1
                            ;;
                    esac
                    ;;

                off)
                    unalias git 2>/dev/null || true

                    # 恢复启用 xctl 前用户自己的 git alias
                    if [[ -n "${XCTL_GIT_ALIAS_BACKUP:-}" ]]; then
                        eval "${XCTL_GIT_ALIAS_BACKUP}"
                    fi

                    unset XCTL_GIT_ACTIVE_MODE
                    unset XCTL_GIT_ALIAS_BACKUP
                    unset XCTL_GIT_ALIAS_SAVED

                    echo "git proxy off"
                    ;;

                status)
                    if [[ -n "${XCTL_GIT_ACTIVE_MODE:-}" ]]; then
                        echo "git proxy: ON"
                        echo "  mode: ${XCTL_GIT_ACTIVE_MODE}"

                        case "${XCTL_GIT_ACTIVE_MODE}" in
                            http)
                                echo "  http:   ${http_proxy_url}"
                                echo "  bypass: ${bypass}"
                                ;;

                            socks)
                                echo "  socks5: ${host}:${socks_port}"
                                ;;

                            all)
                                echo "  http:   ${http_proxy_url}"
                                echo "  socks5: ${host}:${socks_port}"
                                echo "  bypass: ${bypass}"
                                ;;
                        esac

                        echo
                        echo "alias:"
                        alias git 2>/dev/null
                    else
                        echo "git proxy: OFF"

                        if alias git >/dev/null 2>&1; then
                            echo
                            echo "existing git alias:"
                            alias git
                        fi
                    fi

                    echo
                    echo "config:"
                    echo "  mode:       ${XCTL_GIT_MODE:-all}"
                    echo "  host:       ${host}"
                    echo "  http port:  ${http_port}"
                    echo "  socks port: ${socks_port}"
                    ;;

                *)
                    echo "usage:"
                    echo "  xctl git on [http|socks|all]"
                    echo "  xctl git off"
                    echo "  xctl git status"
                    return 1
                    ;;
            esac
            ;;

        # ========================================================
        # Help
        # ========================================================

        help|-h|--help)
            cat <<'EOF'
usage:

  Environment proxy:
    xctl on
    xctl on http
    xctl on socks
    xctl on all
    xctl off
    xctl status

  Git proxy:
    xctl git on
    xctl git on http
    xctl git on socks
    xctl git on all
    xctl git off
    xctl git status

Environment variables:

    XCTL_HOST

    XCTL_PORT
    XCTL_HTTP_PORT
    XCTL_SOCKS_PORT

    XCTL_MODE
    XCTL_GIT_MODE

    XCTL_NO_PROXY
    XCTL_NO_PROXY_EXTRA

Port priority:

    XCTL_HTTP_PORT  > XCTL_PORT > 7890
    XCTL_SOCKS_PORT > XCTL_PORT > 7890

Default mode:

    xctl on     == xctl on all
    xctl git on == xctl git on all
EOF
            ;;

        *)
            echo "unknown command: ${action}"
            echo "run: xctl help"
            return 1
            ;;
    esac
}

[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
