{ paths, ... }:
let
  inherit (paths) osProfiles;
in
{
  imports = [
    "${osProfiles}/core"
    "${osProfiles}/core/nix-index.nix"
    "${osProfiles}/desktop"
    "${osProfiles}/programs/wireshark.nix"
    "${osProfiles}/programs/podman.nix"
    "${osProfiles}/hardware/gaomon.nix"
    "${osProfiles}/hardware/network-printers.nix"
  ];
}
