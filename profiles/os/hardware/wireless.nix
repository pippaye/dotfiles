{ pkgs, lib, ... }:
{
  environment.systemPackages = with pkgs; [
    wpa_supplicant_gui
  ];
  networking.useDHCP = lib.mkDefault true;
  networking.wireless = {
    enable = true;
    userControlled = true;
    # noctalia 的控制中心直接走 wpa_supplicant 的 D-Bus 接口（fi.w1.wpa_supplicant1）。
    # 只开 userControlled 时声明式配置在 store 里只读，UI 里新连的网络重启即丢；
    # 打开它后会额外生成可写的 /etc/wpa_supplicant/imperative.conf，noctalia 才能落盘。
    allowAuxiliaryImperativeNetworks = true;
    networks = {
      "ZJUNB" = { };
      "ZJUNB-GUEST" = { };
    };
  };
}
