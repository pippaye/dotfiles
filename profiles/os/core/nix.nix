{
  paths,
  isLinux,
  isDarwin,
  lib,
  ...
}:
let
  inherit (paths) sharedProfiles;
in
{
  imports = [
    "${sharedProfiles}/nix-settings/nix-conf-settings.nix"
    "${sharedProfiles}/nix-settings/nixpkgs.nix"
  ];

  nix.optimise.automatic = lib.mkDefault true;
  nix.channel.enable = false;
  nix.settings.trusted-users =
    if isLinux then
      [
        "root"
        "@wheel"
      ]
    else
      [
        "root"
        "@admin"
      ];

  nix.gc =
    if isLinux then
      {
        automatic = true;
        persistent = true;
        dates = "weekly";
        options = "--delete-older-than 7d";
        randomizedDelaySec = "1h";
      }
    else if isDarwin then
      {
        automatic = true;
        options = "--delete-older-than 7d";
      }
    else
      throw "common/nix.nix: Unsupported platform";

  system.stateVersion =
    if isLinux then
      import "${sharedProfiles}/nix-settings/state-version.nix"
    else
      import "${sharedProfiles}/nix-settings/darwin-state-version.nix";
}
