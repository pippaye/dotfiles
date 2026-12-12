{
  lib,
  config,
  pkgs,
  hostInfo,
  ...
}:
{
  # Audio (PipeWire)
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };

  # Bluetooth（配对被 noctalia 控制中心接管，不再需要 blueman applet）
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # D-Bus & Keyring
  services.dbus.enable = true;
  services.gnome.gnome-keyring.enable = true;

  # Greetd
  services.greetd = {
    enable = true;
    settings =
      let
        priUser = hostInfo.priUser or null;
      in
      {
        default_session = {
          command = "${pkgs.tuigreet}/bin/tuigreet --time --asterisks --remember --remember-session --sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions";
          user = lib.mkIf (priUser != null) priUser;
        };
      }
      # initial_session 是以该用户身份直接启动「会话」实现自动登录的，必须给会话命令
      # 本身（niri-session），不能给 greeter：tuigreet 拿不到 GREETD_SOCK 会立刻退出，
      # greetd 随即回落到 default_session，表现就是「没有自动登录」。
      // lib.optionalAttrs (priUser != null) {
        initial_session = {
          command = "${config.programs.niri.package}/bin/niri-session";
          user = priUser;
        };
      };
  };

  # Keyd
  services.keyd = {
    enable = true;
    keyboards = {
      default = {
        ids = [
          "*"
          "-256c:0064:22ace4d0"
        ];
        settings = {
          main = {
            capslock = "overload(control, esc)";
            esc = "capslock";
          };
        };
      };
    };
  };

  # Polkit（认证对话框由 noctalia 的 polkit agent 提供，见 profiles/hm/desktop/noctalia.nix）
  security.polkit.enable = true;
  environment.systemPackages = with pkgs; [
    polkit
  ];

  # KDE Connect firewall ports
  networking.firewall = {
    allowedUDPPortRanges = [
      {
        from = 1714;
        to = 1764;
      }
    ];
    allowedTCPPortRanges = [
      {
        from = 1714;
        to = 1764;
      }
    ];
  };
}
