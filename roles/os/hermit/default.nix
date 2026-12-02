{ paths, ... }:
# 孤独的小寄居蟹nix-darwin, 寄生在macOS上
let
  inherit (paths) osProfiles;
in
{
  imports = [
    "${osProfiles}/core/nix.nix"
    "${osProfiles}/core/preferences.nix"
    "${osProfiles}/core/utils.nix"
    "${osProfiles}/core/nix-index.nix"
    ./adhoc.nix
  ];
}
