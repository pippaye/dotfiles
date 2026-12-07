{ paths, ... }:
let
  inherit (paths) hmProfiles infra;
in
{
  imports = [
    "${hmProfiles}/quirks/github-access-limits.nix"
    "${hmProfiles}/core"
    "${hmProfiles}/dev"
    "${hmProfiles}/programs/kitty.nix"
    "${hmProfiles}/programs/mpv"
    "${hmProfiles}/programs/zathura.nix"
    "${infra}/ssh"
  ];
  hmProfiles.dev.tier = "daily";
}
