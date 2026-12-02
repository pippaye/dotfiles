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

      # Editors & Office
      vscode
      gimp3
      pkgs.pkgs-stable.wpsoffice-cn

      # Instant messengers
      wechat
      qq
      wemeet
      my-pkgs.dingtalk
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
}
