{
  pkgs,
  outputs,
  meta,
  isLinux,
  isDarwin,
  lib,
  ...
}:
{
  nixpkgs = {
    config = meta.nixpkgsConfig;
    overlays = builtins.attrValues outputs.overlays;
  };

  nix = {
    package = pkgs.nix;
    optimise.automatic = lib.mkDefault true;
    channel.enable = false;
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
        "pipe-operators"
      ];
      substituters = [
        "https://mirrors.ustc.edu.cn/nix-channels/store"
        # "https://mirror.sjtu.edu.cn/nix-channels/store"
        # "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
        "https://nix-community.cachix.org"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
      trusted-users =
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
    };
    gc =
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
        throw "core/nix.nix: Unsupported platform";
  };

  system.stateVersion = if isLinux then meta.stateVersion else meta.darwinStateVersion;
}
