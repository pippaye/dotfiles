#
# This file defines overlays/custom modifications to upstream packages
#
{ self, inputs, ... }:
let
  electronArgs = [
    "--ozone-platform-hint=auto"
    "--enable-wayland-ime"
    "--wayland-text-input-version=3"
  ];
in
{
  # This one contains whatever you want to overlay
  # You can change versions, add patches, set compilation flags, anything really.
  # https://nixos.wiki/wiki/Overlays
  modifications = final: prev: {
    vscode = prev.vscode.override {
      commandLineArgs = electronArgs;
    };
    # nixpkgs wrapper already adds wayland flags via NIXOS_OZONE_WL; only add IME
    # flags here. Pin electron 43: electron 44/45 pass an undefined `details.frame`
    # to Obsidian's app:// webRequest handler, crashing the main process with
    # "Cannot read properties of undefined (reading 'origin')" (reproduced on 44/45,
    # not on 43; upstream bug, remove pin once Obsidian guards `frame`).
    obsidian = prev.obsidian.override {
      electron = prev.electron_43;
      commandLineArgs = [
        "--enable-wayland-ime"
        "--wayland-text-input-version=3"
      ];
    };
    qq = prev.qq.override {
      commandLineArgs = electronArgs;
    };
    code-cursor = prev.code-cursor.override {
      commandLineArgs = (builtins.concatStringsSep " " electronArgs);
    };
  };
  # FIXME jetbrains-mono: Failure on dependency with python313Packages.picosvg
  # FIXME fastmcp: Test suite fails in sandbox / Darwin (timeouts and proxy regex mismatch)
  workaround = (
    final: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (python-final: python-prev: {
          picosvg = python-prev.picosvg.overridePythonAttrs (oldAttrs: {
            doCheck = false;
          });
          fastmcp = python-prev.fastmcp.overridePythonAttrs (oldAttrs: {
            doCheck = false;
          });
        })
      ];
    }
  );
  add-my-pkgs = final: prev: {
    pkgs-stable = import inputs.nixpkgs-stable {
      system = final.stdenv.hostPlatform.system;
      config = {
        allowUnfree = true;
        allowBroken = true;
      };
      overlays = [
        (final: prev: {
          qq = prev.qq.override {
            commandLineArgs = electronArgs;
          };
        })
      ];
    };
    pkgs-stable-with-openssl_1_1_w = import inputs.nixpkgs-stable {
      system = final.stdenv.hostPlatform.system;
      config = {
        allowUnfree = true;
        allowBroken = true;
        permittedInsecurePackages = [
          "openssl-1.1.1w"
        ];
      };
    };
    my-pkgs = self.packages."${final.stdenv.hostPlatform.system}" // {
      dingtalk = final.pkgs-stable-with-openssl_1_1_w.callPackage ../packages/dingtalk { };
      lazydc = inputs.lazydc.packages.${final.stdenv.hostPlatform.system}.default;
    };
  };
  dnsctl = inputs.dnsctl-nix.overlays.default;
  pi = inputs.pi-agent.overlays.default;
}
