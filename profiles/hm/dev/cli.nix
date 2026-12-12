{
  pkgs,
  lib,
  config,
  paths,
  meta,
  ...
}:
let
  inherit (config.hmProfiles.dev) tier;
  isFull = tier != "lite";
  isDaily = tier == "daily";
in
{
  options.hmProfiles.dev.tier = lib.mkOption {
    type = lib.types.enum [
      "lite"
      "full"
      "daily"
    ];
    default = "lite";
    description = "Dev/CLI toolset tier: lite (minimal/VPS), full (dev/server), or daily (workstation).";
  };

  config = lib.mkMerge [
    {
      home.packages =
        with pkgs;
        [
          (if isFull then my-pkgs.nvim else my-pkgs.nvim-lite)

          # Base CLI (lite)
          lsd
          cloc
          bat
          tlrc
          fzf
          rclone
          sshpass
          tmux
        ]
        ++ lib.optionals isFull [
          # Dev / server CLI (full)
          lazygit
          devenv
          deploy-rs
          lazydocker
          glow
          ast-grep
          gh
          glab
          dust
          comma
        ]
        ++ lib.optionals isDaily [
          # Daily workstation / media & document tools (daily)
          imagemagick
          mozjpeg
          pngquant
          oxipng
          libwebp
          libavif
          texliveFull
          typst
          aria2
          ariang
          pi
          dnsctl
          nodejs
          pnpm
          playwright-mcp
          mcp-nixos
          # Media downloaders
          yt-dlp
          duckdb
          fastfetch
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
            inherit (meta.me) name email;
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
    }

    (lib.mkIf isDaily {
      sops.secrets = {
        CF_PIPPAYE_ZONE_EDIT_TOKEN = {
          mode = "0400";
          sopsFile = "${paths.secrets}/api-tokens.yaml";
        };
      };
    })
  ];
}
