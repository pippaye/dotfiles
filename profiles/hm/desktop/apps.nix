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
      wlogout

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
      zotero
    ]);

  # Viewers
  programs.imv.enable = true;
  programs.zathura = {
    enable = true;
    options = {
      selection-clipboard = "clipboard";
      synctex = true;
      synctex-editor-command = "code --goto %{input}:%{line}";
    };
  };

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
