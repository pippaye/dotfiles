{ paths, ... }:
# 孤独的小寄居蟹nix-darwin, 寄生在macOS上
let
  inherit (paths) osProfiles;
in
{
  imports = [
    "${osProfiles}/core"
    "${osProfiles}/core/nix-index.nix"
    "${osProfiles}/darwin"
    "${osProfiles}/desktop/fonts.nix"
  ];
}
