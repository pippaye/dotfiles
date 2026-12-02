{
  pkgs,
  lib,
  config,
  ...
}:
let
  cfg = config.hmProfiles.dev;
in
{
  options.hmProfiles.dev = {
    lite = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };
    daily = lib.mkOption {
      type = lib.types.bool;
      default = false;
    };
  };

  imports = [
    ./cli
    ./code.nix
    ./git.nix
    ./kitty.nix
    ./neovim.nix
    ./ssh.nix
    ./zsh
    ./dnsctl.nix
    ./scripts
    ./python.nix
  ];

  config = lib.mkIf cfg.daily {
    home.packages = [
      pkgs.playwright-mcp
      pkgs.mcp-nixos
      pkgs.nodejs
      pkgs.pnpm
    ];
  };
}
