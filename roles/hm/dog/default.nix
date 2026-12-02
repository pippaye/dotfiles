{ paths, lib, ... }:
let
  inherit (paths) hmProfiles infra;
in
{
  imports = [
    "${hmProfiles}/quirks/github-access-limits.nix"
    "${hmProfiles}/core"
    "${hmProfiles}/dev"
    "${infra}/ssh"
  ];
}
