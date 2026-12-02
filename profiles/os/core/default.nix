{ lib, isLinux, ... }:
{
  imports =
    [
      ./nix.nix
      ./preferences.nix
      ./utils.nix
    ]
    ++ lib.optionals isLinux [
      ./base.nix
      ./services.nix
      ./nur.nix
      ./sops.nix
    ];
}
