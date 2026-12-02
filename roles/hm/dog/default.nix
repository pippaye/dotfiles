{ paths, lib, ... }:
let
  inherit (paths) hmProfiles hmQuirks infra;
in
{
  imports = [
    "${hmQuirks}/github-access-limits.nix"
    "${hmProfiles}/core"
    "${hmProfiles}/dev"
    "${infra}/ssh"
  ];
}
