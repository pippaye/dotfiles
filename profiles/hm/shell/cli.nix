{
  pkgs,
  lib,
  config,
  me,
  ...
}:
{
  options.hmProfiles.shell.neovimPackage = lib.mkOption {
    type = lib.types.package;
    default = pkgs.my-pkgs.nvim-lite;
    description = "Neovim package to install (overridden to full nvim by dev/cli.nix).";
  };

  config = {
    home.packages = with pkgs; [
      config.hmProfiles.shell.neovimPackage
      lsd
      cloc
      bat
      tlrc
      fzf
      rclone
      sshpass
    ];

    # Git & Delta
    programs.delta = {
      enable = true;
      enableGitIntegration = true;
      options = {
        side-by-side = true;
        line-numbers = true;
        navigate = true;
        syntax-theme = "Nord";
      };
    };

    programs.git = {
      enable = true;
      lfs.enable = true;
      settings = {
        user = {
          inherit (me) name email;
        };
        merge = {
          conflictStyle = "zdiff3";
        };
        pull = {
          rebase = true;
        };
        rebase = {
          autoStash = true;
        };
      };
    };

    # SSH
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings = {
        "*" = {
          setEnv = "TERM=xterm-256color";
        };
        "github.com" = {
          hostname = "ssh.github.com";
          port = 443;
        };
      };
    };

    # Direnv
    programs.direnv = {
      enable = true;
      enableZshIntegration = false;
      nix-direnv.enable = true;
    };
    programs.zsh.initContent = ''
      [ -z "''${DISABLE_DIRENV-}" ] && eval "$(${lib.getExe config.programs.direnv.package} hook zsh)"
    '';

    # Yazi
    programs.yazi = {
      enable = true;
      enableZshIntegration = true;
      shellWrapperName = "y";
      settings = {
        opener = {
          open = [
            {
              run = ''xdg-open "$@"'';
              desc = "open";
              for = "linux";
            }
          ];
        };
      };
    };

    # Zoxide
    programs.zoxide = {
      enable = true;
      enableZshIntegration = true;
    };

    # Zellij
    xdg.configFile."zellij/config.kdl".text = ''
      theme "catppuccin-mocha"

      pane_frames false        // 隐藏窗格边框和标题栏，画面瞬间清爽（按 Ctrl+p 再按 z 可随时临时切换）
      ui {
          pane_frames {
              rounded_corners true      // 如果开启了边框，使用圆角
              hide_session_name true    // 隐藏边框上的 session 名称
          }
      }

      // 3. 手感与交互优化
      default_mode "locked"    // 强烈推荐给 Vim/Neovim 用户：默认锁定模式，避免 Ctrl+p/Ctrl+t 等快捷键冲突，按 Ctrl+g 解锁操作 Zellij
      mouse_mode true          // 开启鼠标支持（点击切换窗格、滚轮滚动）
      copy_on_select true      // 鼠标选中文本自动复制到系统剪贴板
      simplified_ui false      // 设为 false 以支持 Nerd Font 图标（需要你的终端字体是 Nerd Font）
      scroll_buffer_size 50000 // 增大历史滚动缓存

      keybinds {
          unbind "Ctrl g"
          locked {
              bind "Alt g" { SwitchToMode "Normal"; }
          }
          shared_except "locked" {
              bind "Alt g" { SwitchToMode "Locked"; }
          }
      }

      default_layout "compact"

      plugins {
          compact-bar location="zellij:compact-bar" {
              tooltip "Alt /"
          }
      }
    '';
  };
}
