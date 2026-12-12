{
  pkgs,
  lib,
  isLinux,
  ...
}:
{
  home.packages =
    with pkgs;
    [
      # Desktop utilities
      wl-clipboard
      nautilus
      file-roller
      # 提供 `gio`（GLib 的 CLI）。Electron（Chromium platform_util_linux.cc）
      # 和部分 GTK/Qt 应用删文件时是直接 fork `gio trash <path>`，PATH 里没有
      # gio 就报 "Failed to move item to trash"。Obsidian 默认删除策略就是
      # 系统回收站（app.json 无 trashOption 时按 "system" 处理），因此必须装它。
      glib

      # Editors
      vscode
      gimp3

      # Instant messengers
      discord
      telegram-desktop

      # Remote desktop & Streaming
      tigervnc
      obs-studio
      moonlight-qt
    ]
    ++ (lib.optionals isLinux [
      # Downloading
      qbittorrent-enhanced

      # Knowledge
      typora
      obsidian
      pdfannots2json # for zotero integration plugin pdf utility
      xournalpp
      # zotero # TODO: firefox-esr-140 EOL, marked insecure
    ]);

  # Viewers
  programs.imv.enable = true;

  # Phone integration
  services.kdeconnect = {
    enable = true;
    indicator = true;
  };

  # Distrobox (for FHS / Chinese desktop apps via rootless podman)
  programs.distrobox = {
    enable = true;
    settings = {
      container_manager = "podman";
    };
  };
}
