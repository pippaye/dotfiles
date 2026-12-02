{ paths, ... }:
let
  inherit (paths) hmProfiles hmQuirks infra;
in
{
  imports = [
    "${hmQuirks}/github-access-limits.nix"
    "${hmProfiles}/common.nix"
    "${hmProfiles}/sops.nix"
    "${hmProfiles}/tools.nix"
    "${hmProfiles}/desktop"
    "${hmProfiles}/dev"
    "${hmProfiles}/mpv"
    "${infra}/ssh"
  ];
  hmProfiles.dev.daily = true;
  hmProfiles.dev.lite = false;
}
