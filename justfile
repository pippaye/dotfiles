mod impure

default:
    just --list

probe-mirrors top="3":
    ./scripts/nix-mirror-probe -w -n {{ top }}

deploy-nixos probe="1" top="3":
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -z "${NIX_CONFIG:-}" ] && [ "{{ probe }}" != "0" ]; then
      NIX_CONFIG="$(./scripts/nix-mirror-probe -w -n "{{ top }}" --nix-config)"
    fi
    if [ -n "${NIX_CONFIG:-}" ]; then
      sudo env "NIX_CONFIG=$NIX_CONFIG" nixos-rebuild switch --flake "$(pwd)#$(hostname)"
    else
      sudo nixos-rebuild switch --flake "$(pwd)#$(hostname)"
    fi

deploy-home probe="1" top="3":
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -z "${NIX_CONFIG:-}" ] && [ "{{ probe }}" != "0" ]; then
      NIX_CONFIG="$(./scripts/nix-mirror-probe -n "{{ top }}" --nix-config)"
      export NIX_CONFIG
    fi
    home-manager switch --flake "$(pwd)#$(id -un)@$(hostname)" -b bak

deploy-both probe="1" top="3":
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -z "${NIX_CONFIG:-}" ] && [ "{{ probe }}" != "0" ]; then
      NIX_CONFIG="$(./scripts/nix-mirror-probe -w -n "{{ top }}" --nix-config)"
      export NIX_CONFIG
    fi
    just deploy-nixos probe=0
    just deploy-home probe=0

deploy-darwin probe="1" top="3":
    #!/usr/bin/env bash
    set -euo pipefail
    if [ -z "${NIX_CONFIG:-}" ] && [ "{{ probe }}" != "0" ]; then
      NIX_CONFIG="$(./scripts/nix-mirror-probe -w -n "{{ top }}" --nix-config)"
    fi
    if [ -n "${NIX_CONFIG:-}" ]; then
      sudo env "NIX_CONFIG=$NIX_CONFIG" darwin-rebuild switch
    else
      sudo darwin-rebuild switch
    fi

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
