{
  description = "just dotfiles";
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.11";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixvim = {
      url = "github:nix-community/nixvim/main";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-utils.url = "github:numtide/flake-utils";
    systems.url = "github:nix-systems/default/future-26.11";
    vscode-server.url = "github:nix-community/nixos-vscode-server";
    deploy-rs.url = "github:serokell/deploy-rs";
    microvm = {
      url = "github:microvm-nix/microvm.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    impermanence.url = "github:nix-community/impermanence";
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel";
    dnsctl-nix = {
      url = "github:pippaye/dnsctl.nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.bun2nix.inputs.systems.follows = "systems";
    };
    lazydc = {
      url = "github:pippaye/lazydc";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pi-agent = {
      url = "github:earendil-works/pi";
      inputs.nixpkgs-darwin-x64.follows = "nixpkgs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  nixConfig = {
    extra-substituters = [
      "https://nix-community.cachix.org"
      # "https://devenv.cachix.org"
    ];

    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      # "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
    ];
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      home-manager,
      ...
    }@inputs:
    let
      collectDnsctl = import ./infra/dnsctl/collector.nix {
        lib = nixpkgs.lib;
      };
      specialArgs = rec {
        inherit
          inputs
          ;
        paths = rec {
          root = "${self}";
          secrets = "${root}/secrets";
          osModules = "${root}/modules/os";
          hmModules = "${root}/modules/hm";
          myPackages = "${root}/packages";
          osProfiles = "${root}/profiles/os";
          hmProfiles = "${root}/profiles/hm";
          sharedProfiles = "${root}/profiles/shared";
          myOverlays = "${root}/overlays";
          osRoles = "${root}/roles/os";
          hmRoles = "${root}/roles/hm";
          osQuirks = "${root}/quirks/os";
          hmQuirks = "${root}/quirks/hm";
          infra = "${root}/infra";
        };
        helpers = import ./helpers specialArgs;
        me = import ./me;
        inventory = import ./inventory specialArgs;
        outputs = self;
        inherit specialArgs;
      };
      inherit (specialArgs) helpers inventory;
      supportedSystems = import inputs.systems;
    in
    (flake-utils.lib.eachSystem supportedSystems (
      system:
      let
        pkgs = import nixpkgs {
          inherit system;
          config = {
            allowUnfree = true;
            allowBroken = true;
          };
        };
      in
      {
        formatter = pkgs.nixfmt-tree;
        packages = import ./packages { inherit pkgs inputs; };
      }
    ))
    // rec {
      overlays = import ./overlays { inherit inputs self; };
      nixosConfigurations = helpers.mkNixosConfigs {
        inherit specialArgs;
        inherit (inventory) hosts;
      };
      darwinConfigurations = helpers.mkDarwinConfigs {
        inherit specialArgs;
        inherit (inventory) hosts;
      };
      homeConfigurations = helpers.mkHmConfigs {
        inherit specialArgs;
        inherit (inventory) users hosts;
      };
      deploy = import ./infra/remote-deploy specialArgs;
      dnsctl = collectDnsctl {
        inherit nixosConfigurations;
        providers = {
          pippaye = {
            type = "cloudflare";
            tokenFile = "~/.config/sops-nix/secrets/CF_PIPPAYE_ZONE_EDIT_TOKEN";
          };
        };
        zoneProviders = {
          "pippaye.top" = "pippaye";
        };
      };
    };
}
