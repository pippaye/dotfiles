{ paths, ... }:
let
  inherit (paths) hmProfiles hmQuirks;
in
{
  imports = [
    "${hmQuirks}/github-access-limits.nix"
    "${hmProfiles}/core"
    "${hmProfiles}/dev/cli.nix"
    "${hmProfiles}/features/topology/ssh.nix"
  ];
}
