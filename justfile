mod impure

default:
    just --list

probe-mirrors *probe_args:
    ./scripts/nix-mirror-probe -w -n 3 {{ probe_args }}

[arg('probe_mirrors', long='probe-mirrors', value='true')]
[arg('mirror_top', long='mirror-top')]
deploy-nixos probe_mirrors="false" mirror_top="3":
    #!/usr/bin/env bash
    set -euo pipefail
    if [ "{{ probe_mirrors }}" = "true" ]; then
      NIX_CONFIG="$(./scripts/nix-mirror-probe -w -n "{{ mirror_top }}" --nix-config)"
    fi
    if [ -n "${NIX_CONFIG:-}" ]; then
      sudo env "NIX_CONFIG=$NIX_CONFIG" nixos-rebuild switch --flake "$(pwd)#$(hostname)"
    else
      sudo nixos-rebuild switch --flake "$(pwd)#$(hostname)"
    fi

[arg('probe_mirrors', long='probe-mirrors', value='true')]
[arg('mirror_top', long='mirror-top')]
deploy-home probe_mirrors="false" mirror_top="3":
    #!/usr/bin/env bash
    set -euo pipefail
    if [ "{{ probe_mirrors }}" = "true" ]; then
      NIX_CONFIG="$(./scripts/nix-mirror-probe -n "{{ mirror_top }}" --nix-config)"
      export NIX_CONFIG
    fi
    home-manager switch --flake "$(pwd)#$(id -un)@$(hostname)" -b bak

[arg('probe_mirrors', long='probe-mirrors', value='true')]
[arg('mirror_top', long='mirror-top')]
deploy-both probe_mirrors="false" mirror_top="3":
    #!/usr/bin/env bash
    set -euo pipefail
    if [ "{{ probe_mirrors }}" = "true" ]; then
      NIX_CONFIG="$(./scripts/nix-mirror-probe -w -n "{{ mirror_top }}" --nix-config)"
      export NIX_CONFIG
    fi
    just deploy-nixos
    just deploy-home

[arg('probe_mirrors', long='probe-mirrors', value='true')]
[arg('mirror_top', long='mirror-top')]
deploy-darwin probe_mirrors="false" mirror_top="3":
    #!/usr/bin/env bash
    set -euo pipefail
    if [ "{{ probe_mirrors }}" = "true" ]; then
      NIX_CONFIG="$(./scripts/nix-mirror-probe -w -n "{{ mirror_top }}" --nix-config)"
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
