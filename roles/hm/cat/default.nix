{ paths, ... }:
let
  inherit (paths) hmProfiles hmQuirks infra;
in
{
  imports = [
    "${hmQuirks}/github-access-limits.nix"
    "${hmProfiles}/common.nix"
    "${hmProfiles}/sops.nix"
    "${hmProfiles}/dev"
    "${hmProfiles}/kitty.nix"
    "${hmProfiles}/mpv"
    "${hmProfiles}/desktop"
    "${infra}/ssh"
  ];
  hmProfiles.dev.tier = "daily";
}
