{ config, pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    niri
    xwayland-satellite
  ];
  programs.niri.enable = true;
  # nautilus 51.1 在 niri 下作为 portal FileChooser 后端会 SIGSEGV
  # （wl_proxy_get_version <- gxdp_wayland_set_x11_parent），导致 Electron 应用
  # （QQ/微信/腾讯会议）选文件对话框静默失败。关掉它让 FileChooser 走 gtk 后端。
  programs.niri.useNautilus = false;
  programs.sway.enable = true;
  programs.xwayland.enable = true;
  programs.nautilus-open-any-terminal = {
    enable = true;
    terminal = "kitty";
  };
  services = {
    gvfs.enable = true;
    devmon.enable = true;
    upower.enable = true;
    udisks2.enable = true;
    accounts-daemon.enable = true;
  };
  environment.sessionVariables = {
    # Tell apps to use Wayland
    NIXOS_OZONE_WL = "1"; # Fixes Electron apps under Wayland
    # Explicitly set the desktop portal (optional, but can help)
    XDG_CURRENT_DESKTOP = "wlroots"; # Or "sway" if Niri behaves like Sway
  };
}
