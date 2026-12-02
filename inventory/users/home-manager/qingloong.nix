{ paths, ... }:
let
  inherit (paths) hmProfiles hmQuirks sharedProfiles;
in
{
  imports = [
    "${hmQuirks}/github-access-limits.nix"
    "${hmProfiles}/common.nix"
    "${hmProfiles}/sops.nix"
    "${hmProfiles}/dev/cli.nix"
    "${hmProfiles}/features/topology/ssh.nix"
  ];
}
