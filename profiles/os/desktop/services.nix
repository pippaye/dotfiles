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

  # Bluetooth
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };
  services.blueman.enable = true;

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

  # Polkit
  security.polkit.enable = true;
  environment.systemPackages = with pkgs; [
    blueman
    polkit
    polkit_gnome
  ];
  systemd.user.services.polkit-gnome-authentication-agent-1 = {
    description = "polkit-gnome-authentication-agent-1";
    wantedBy = [ "graphical-session.target" ];
    wants = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1";
      Restart = "on-failure";
      RestartSec = 1;
      TimeoutStopSec = 10;
    };
  };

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
