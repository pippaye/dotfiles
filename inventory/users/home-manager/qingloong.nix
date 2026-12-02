{ paths, ... }:
let
  inherit (paths) hmProfiles;
in
{
  imports = [
    "${hmProfiles}/quirks/github-access-limits.nix"
    "${hmProfiles}/core"
    "${hmProfiles}/dev/cli.nix"
    "${hmProfiles}/features/topology/ssh.nix"
  ];
}
