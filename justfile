mod impure

default:
    just --list

probe-mirrors *probe_args:
    ./scripts/nix-mirror-probe -w -n 3 {{ probe_args }}

deploy-nixos:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -n "${NIX_CONFIG:-}" ]; then
      sudo env "NIX_CONFIG=$NIX_CONFIG" nixos-rebuild switch --flake "$(pwd)#$(hostname)"
    else
      sudo nixos-rebuild switch --flake "$(pwd)#$(hostname)"
    fi

deploy-home:
    home-manager switch --flake "$(pwd)#$(id -un)@$(hostname)" -b bak

deploy-both: deploy-nixos deploy-home

deploy-darwin:
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -n "${NIX_CONFIG:-}" ]; then
      sudo env "NIX_CONFIG=$NIX_CONFIG" darwin-rebuild switch
    else
      sudo darwin-rebuild switch
    fi

# 自动探测并更新镜像源后执行部署（target: nixos | home | both | darwin），额外参数透传给 nix-mirror-probe
probe-deploy target *probe_args:
    #!/usr/bin/env bash
    set -euo pipefail
    case "{{ target }}" in
      nixos|both|darwin)
        NIX_CONFIG="$(./scripts/nix-mirror-probe -w -n 3 {{ probe_args }} --nix-config)"
        ;;
      home)
        NIX_CONFIG="$(./scripts/nix-mirror-probe -n 3 {{ probe_args }} --nix-config)"
        ;;
      *)
        echo "probe-deploy: unknown target '{{ target }}' (expected: nixos, home, both, darwin)" >&2
        exit 2
        ;;
    esac
    export NIX_CONFIG
    just "deploy-{{ target }}"

check-nixpkgs-stable:
    #!/usr/bin/env bash
    set -euo pipefail
    current=$(sed -nE 's/.*nixpkgs-stable\.url = "github:nixos\/nixpkgs\/(nixos-[0-9]{2}\.[0-9]{2})".*/\1/p' flake.nix)
    latest=$(git ls-remote --heads https://github.com/NixOS/nixpkgs.git 'nixos-[0-9][0-9].[0-9][0-9]' 2>/dev/null | awk -F/ '{print $NF}' | sort | tail -n 1 || true)
    if [ -n "$current" ] && [ -n "$latest" ] && [ "$current" != "$latest" ]; then
      printf '\033[1;33mWARNING!!! nixpkgs-stable in flake.nix is %s, latest stable branch is %s\033[0m\n' "$current" "$latest"
    fi

update-flake: check-nixpkgs-stable
    nix flake update

# 1.运行deploy生成密钥 2.把生成的密钥添加到文件.sops.yaml 3.更新密钥文件
update-sops $SOPS_AGE_KEY path-to-file:
    nix-shell -p sops --run 'sops updatekeys --yes {{ path-to-file }}'

clean older-than:
    sudo nix profile wipe-history --profile /nix/var/nix/profiles/system  --older-than {{ older-than }}

# garbage collect all unused nix store entries
gc:
    sudo nix store gc --debug
    sudo nix-collect-garbage --delete-old

# generate a new age key

# sops default lookup path $XDG_CONFIG_HOME/sops/age/key.txt
gen-age-key path:
    mkdir -p $(dirname {{ path }})
    nix-shell -p age --run 'age-keygen -o {{ path }}'

# print host age-key
get-host-age-key:
    @sudo grep '^AGE-SECRET-KEY' /var/lib/sops-nix/keys.txt

fmt:
    nix fmt .
