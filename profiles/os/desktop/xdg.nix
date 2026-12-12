{
  pkgs,
  ...
}:
{
  environment.systemPackages = with pkgs; [
    xdg-utils
  ];
  xdg = {
    terminal-exec = {
      enable = true;
      package = pkgs.kitty;
      settings = {
        default = [
          "kitty.desktop"
        ];
      };
    };
    portal = {
      enable = true;
      wlr.enable = true;
      extraPortals = [
        pkgs.xdg-desktop-portal-gnome
        pkgs.xdg-desktop-portal-gtk
      ];
      config = {
        common = {
          default = [
            # "gnome"
            "gtk"
          ];
        };
        # niri 下 gnome 后端的 ScreenCast/Screenshot 依赖 gnome-shell，用不了；
        # niri 实现了 wlr-screencopy，交给 xdg-desktop-portal-wlr。
        niri = {
          "org.freedesktop.impl.portal.ScreenCast" = "wlr";
          "org.freedesktop.impl.portal.Screenshot" = "wlr";
        };
      };
    };
  };
}
