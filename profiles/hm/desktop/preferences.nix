{
  config,
  inputs,
  pkgs,
  ...
}:
let
  preferences = with pkgs; {
    terminal = {
      pkg = kitty;
      desktopEntry = "kitty.desktop";
      binname = "kitty";
    };
    shell = {
      pkg = zsh;
      desktopEntry = "zsh.desktop";
      binname = "zsh";
    };
    editor = {
      pkg = neovim;
      desktopEntry = "nvim.desktop";
      binname = "nvim";
    };
    browser = {
      desktopEntry = "firefox.desktop";
      binname = "firefox";
    };
    file-manager = {
      pkg = yazi;
      desktopEntry = "yazi.desktop";
      binname = "yazi";
    };
    img-viewer = {
      pkg = imv;
      desktopEntry = "imv.desktop";
      binname = "imv";
    };
    pdf-viewer = {
      pkg = zathura;
      desktopEntry = "org.pwmt.zathura.desktop";
      binname = "zathura";
    };
    video-player = {
      pkg = mpv;
      desktopEntry = "mpv.desktop";
      binname = "mpv";
    };
  };
in
{
  imports = [
    inputs.stylix.homeModules.stylix
  ];

  # Default programs & XDG
  home.sessionVariables = {
    EDITOR = preferences.editor.binname;
    VISUAL = preferences.editor.binname;
    BROWSER = preferences.browser.binname;
    TERMINAL = preferences.terminal.binname;
    # TODO
    SHELL = "$HOME/.nix-profile/bin/zsh";
    # XDG Base Directory Specification
    XDG_BIN_HOME = "$HOME/.local/bin";
    XDG_DATA_HOME = "$HOME/.local/share";
    XDG_CONFIG_HOME = "$HOME/.config";
    XDG_CACHE_HOME = "$HOME/.cache";
    XDG_STATE_HOME = "$HOME/.local/state";
  };

  xdg.mimeApps = rec {
    enable = true;
    associations.added = defaultApplications;
    defaultApplications = {
      "inode/directory" = preferences.file-manager.desktopEntry;
      "x-scheme-handler/http" = preferences.browser.desktopEntry;
      "x-scheme-handler/https" = preferences.browser.desktopEntry;
      "application/xhtml+xml" = preferences.browser.desktopEntry;
      "application/x-xopp" = [ "com.github.xournalpp.xournalpp.desktop" ];
      "text/html" = preferences.browser.desktopEntry;
      "text/plain" = preferences.editor.desktopEntry;
      "text/markdown" = preferences.editor.desktopEntry;
      "text/x-markdown" = preferences.editor.desktopEntry;
      "application/pdf" = preferences.pdf-viewer.desktopEntry;
      "image/jpeg" = preferences.img-viewer.desktopEntry;
      "image/bmp" = preferences.img-viewer.desktopEntry;
      "image/gif" = preferences.img-viewer.desktopEntry;
      "image/jpg" = preferences.img-viewer.desktopEntry;
      "image/pjpeg" = preferences.img-viewer.desktopEntry;
      "image/png" = preferences.img-viewer.desktopEntry;
      "image/tiff" = preferences.img-viewer.desktopEntry;
      "image/webp" = preferences.img-viewer.desktopEntry;
      "image/x-bmp" = preferences.img-viewer.desktopEntry;
      "image/x-gray" = preferences.img-viewer.desktopEntry;
      "image/x-icb" = preferences.img-viewer.desktopEntry;
      "image/x-ico" = preferences.img-viewer.desktopEntry;
      "image/x-png" = preferences.img-viewer.desktopEntry;
      "image/x-portable-anymap" = preferences.img-viewer.desktopEntry;
      "image/x-portable-bitmap" = preferences.img-viewer.desktopEntry;
      "image/x-portable-graymap" = preferences.img-viewer.desktopEntry;
      "image/x-portable-pixmap" = preferences.img-viewer.desktopEntry;
      "image/x-xbitmap" = preferences.img-viewer.desktopEntry;
      "image/x-xpixmap" = preferences.img-viewer.desktopEntry;
      "image/x-pcx" = preferences.img-viewer.desktopEntry;
      "image/svg+xml" = preferences.img-viewer.desktopEntry;
      "image/svg+xml-compressed" = preferences.img-viewer.desktopEntry;
      "image/vnd.wap.wbmp" = preferences.img-viewer.desktopEntry;
      "image/x-icns" = preferences.img-viewer.desktopEntry;
      "x-scheme-handler/mailto" = preferences.browser.desktopEntry;
    };
  };

  # Theme (GTK / dconf / Stylix)
  gtk.gtk4.theme = config.gtk.theme;

  dconf = {
    enable = true;
    settings = {
      "org/gnome/desktop/sound" = {
        allow-volume-above-100-percent = true;
        event-sounds = false;
      };
      "org/gnome/desktop/interface/color-scheme" = {
        default = "prefer-dark";
      };
    };
  };

  home.packages = with pkgs; [
    dconf
  ];

  stylix = {
    enable = true;
    targets.neovim.enable = false;
    targets.nixvim.enable = false;
    targets.kitty.enable = true;
    targets.qt = {
      enable = true;
      platform = "qtct";
    };

    # Edited catppuccin
    base16Scheme = {
      base00 = "10101a"; # Default Background
      base01 = "16161f"; # Lighter Background (Used for status bars, line number and folding marks)
      base02 = "2b2b2b"; # Selection Background
      base03 = "45475a"; # Comments, Invisibles, Line Highlighting
      base04 = "585b70"; # Dark Foreground (Used for status bars)
      base05 = "fcfcfc"; # Default Foreground, Caret, Delimiters, Operators
      base06 = "f5e0dc"; # Light Foreground (Not often used)
      base07 = "b4befe"; # Light Background (Not often used)
      base08 = "f38ba8"; # Variables, XML Tags, Markup Link Text, Markup Lists, Diff Deleted
      base09 = "fab387"; # Integers, Boolean, Constants, XML Attributes, Markup Link Url
      base0A = "f9e2af"; # Classes, Markup Bold, Search Text Background
      base0B = "a6e3a1"; # Strings, Inherited Class, Markup Code, Diff Inserted
      base0C = "94e2d5"; # Support, Regular Expressions, Escape Characters, Markup Quotes
      base0D = "A594FD"; # Functions, Methods, Attribute IDs, Headings, Accent color
      base0E = "cba6f7"; # Keywords, Storage, Selector, Markup Italic, Diff Changed
      base0F = "f2cdcd"; # Deprecated, Opening/Closing Embedded Language Tags, e.g. <?php ?>
    };

    cursor = {
      package = pkgs.apple-cursor;
      name = "Apple Cursor";
      size = 24;
    };

    fonts = with pkgs; {
      monospace = {
        package = nerd-fonts.fira-code;
        name = "FiraCode Nerd Font";
      };
      sansSerif = {
        package = lxgw-wenkai;
        name = "LXGW WenKai";
      };
      serif = {
        package = lxgw-wenkai-screen;
        name = "LXGW WenKai Screen";
      };
      emoji = {
        package = pkgs.noto-fonts-color-emoji;
        name = "Noto Color Emoji";
      };
      sizes = {
        applications = 13;
        desktop = 13;
        popups = 13;
        terminal = 13;
      };
    };
    icons = {
      enable = true;
      package = pkgs.whitesur-icon-theme;
      dark = "WhiteSur-dark";
      light = "WhiteSur-light";
    };
    polarity = "dark";
  };
}
