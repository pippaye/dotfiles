{ paths, ... }:
let
  inherit (paths) hmProfiles hmQuirks infra;
in
{
  imports = [
    "${hmQuirks}/github-access-limits.nix"
    "${hmProfiles}/common.nix"
    "${hmProfiles}/sops.nix"
    "${hmProfiles}/shell"
    "${hmProfiles}/dev"
    "${hmProfiles}/daily.nix"
    "${hmProfiles}/mpv"
    "${hmProfiles}/desktop"
    "${infra}/ssh"
  ];
}
