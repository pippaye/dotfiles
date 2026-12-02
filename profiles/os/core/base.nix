{
  lib,
  config,
  pkgs,
  ...
}:
let
  bootloader = config.osProfiles.common.bootloader;
in
{
  options.osProfiles.common.bootloader =
    with lib;
    mkOption {
      type = types.enum [
        "grub"
        "systemd-boot"
        "none"
      ];
      default = "systemd-boot";
    };

  config = {
    boot.kernelPackages = pkgs.linuxPackages_latest;
    boot.loader = {
      grub.enable = bootloader == "grub";
      systemd-boot.enable = bootloader == "systemd-boot";
      # efi.canTouchEfiVariables = true;
    };

    time.timeZone = lib.mkDefault "Asia/Shanghai";
    i18n.defaultLocale = "en_US.UTF-8";
  };
}
