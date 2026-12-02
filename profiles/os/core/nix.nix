{
  pkgs,
  outputs,
  meta,
  hostInfo ? { },
  isLinux,
  isDarwin,
  lib,
  ...
}:
let
  isOversea = builtins.elem "oversea" (hostInfo.tags or [ ]);
in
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
      connect-timeout = 5;
      fallback = true;
      experimental-features = [
        "nix-command"
        "flakes"
        "pipe-operators"
      ];
      substituters =
        lib.optionals (!isOversea) [
          "https://mirrors.ustc.edu.cn/nix-channels/store"
          # "https://mirror.sjtu.edu.cn/nix-channels/store"
          # "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
        ]
        ++ [
          "https://cache.nixos.org"
        ];
      extra-substituters = [
        "https://nix-community.cachix.org"
      ];
      extra-trusted-public-keys = [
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
