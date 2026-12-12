{
  config,
  lib,
  pkgs,
  ...
}:
{
  # 壁纸目录保持原样，交给 noctalia 自己的壁纸引擎轮换
  xdg.configFile."wallpapers".source = "${pkgs.my-pkgs.wallpapers}";

  programs.noctalia = {
    enable = true;
    # 由 systemd user service 拉起（wayland.systemd.target = graphical-session.target，
    # 与原先 waybar/swaync/swayidle 的启动方式一致），所以 niri 里不再写 spawn-at-startup。
    systemd.enable = true;

    settings = {
      shell = {
        # stylix 的 noctalia target 会把 font_family 设成 fonts.sansSerif（LXGW Neo XiHei），
        # 这里覆盖成等宽字体；中文由 fontconfig fallback 到 LXGW/Noto CJK。
        font_family = lib.mkForce "JetBrains Mono";
        time_format = "{:%H:%M}";
        date_format = "%e %b %Y";
        app_icon_source = "desktop";
        # 继续用 NixOS 侧的 polkit-gnome agent（见 profiles/os/desktop/services.nix）
        polkit_agent = false;
      };

      # 配色交给 stylix 的 noctalia target（modules/noctalia/hm.nix 里会写
      # theme.source = "custom" + customPalettes.stylix），不在这里重复定义。

      wallpaper = {
        enabled = true;
        directory = "${config.home.homeDirectory}/.config/wallpapers";
        fill_mode = "crop";
        transition = [
          "fade"
          "wipe"
          "zoom"
        ];
        transition_duration = 1500;
        automation = {
          enabled = true;
          interval_seconds = 1800; # 原先 systemd timer 的 *:0/30
          order = "random";
          recursive = true;
        };
      };

      notification = {
        enable_daemon = true;
        # 与原 swaync 一致：留在 top 层，避免抢焦点
        layer = "top";
        show_actions = true;
        follow_focused_output = false;
      };

      lockscreen = {
        enabled = true;
        blurred_desktop = false;
        transition = [ "fade" ];
        blur_intensity = 0.5;
        tint_intensity = 0.5;
      };

      # 原 swayidle：300s 锁屏，无 suspend
      idle.behavior = {
        lock = {
          enabled = true;
          timeout = 300;
          action = "lock";
        };
        screen-off = {
          enabled = false;
          timeout = 360;
          action = "screen_off";
        };
      };

      control_center.sidebar = "compact";

      bar.main = {
        layer = "top";
        position = "top";
        thickness = 30;
        reserve_space = true;
        start = [
          "launcher"
          "workspaces"
          "active_window"
        ];
        end = [
          "volume"
          "network"
          "cpu"
          "ram"
          "temp"
          "battery"
          "tray"
          "notifications"
          "clock"
        ];
      };

      widget = {
        workspaces = {
          style = "minimal";
          show_labels = true;
          label_source = "id";
        };

        active_window = {
          display = "icon_and_text";
          max_length = 400;
          title_scroll = "on_hover";
        };

        cpu = {
          type = "sysmon";
          stat = "cpu_usage";
          visualization = "none";
        };

        ram = {
          type = "sysmon";
          stat = "ram_used";
          visualization = "none";
        };

        temp = {
          type = "sysmon";
          stat = "cpu_temp";
          visualization = "none";
        };

        battery = {
          display_mode = "glyph";
          label_content = "percent";
        };

        clock.format = "{:%H:%M}\n{:%e %b %Y}";
      };
    };
  };
}
