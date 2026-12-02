{ paths, ... }:
let
  inherit (paths) hmProfiles hmQuirks infra;
in
{
  imports = [
    "${hmQuirks}/github-access-limits.nix"
    "${hmProfiles}/core"
    "${hmProfiles}/dev"
    "${hmProfiles}/programs/kitty.nix"
    "${hmProfiles}/programs/mpv"
    "${hmProfiles}/desktop"
    "${infra}/ssh"
  ];
  hmProfiles.dev.tier = "daily";
}
