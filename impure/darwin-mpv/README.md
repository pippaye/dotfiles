# macOS mpv 启动入口

为 Homebrew 原版 mpv 生成 `/Applications/mpv.app`，用于从启动台打开或拖入视频文件。

## 部署

在 dotfiles 根目录运行：

```sh
brew install mpv
just impure::darwin-mpv
```

需要 macOS、Homebrew，以及 `/Applications` 的写权限。mpv 也已加入 `impure/brew/Brewfile`。

部署脚本自动检测 Homebrew 前缀，从安装的 mpv 提取图标，编译 AppleScript 应用，进行本地 ad hoc 签名，并注册到 Launch Services。最后重启 Dock 以刷新启动台图标。可以重复部署；只会替换具有相同 bundle ID 的入口，遇到其他来源的 `mpv.app` 会报错。

## 行为

- 点击图标启动原版 mpv；也支持将一个或多个文件拖入图标。
- 使用 mpv 自己的配置查找机制，正常读取 `~/.config/mpv`，不复制或改写播放器配置。
- 仅额外传入 `--idle=yes --force-window=yes`，使无文件时也显示窗口并等待拖入视频。
- AppleScript 调用应用内的 `launch.sh`；运行不依赖此仓库的位置。
- 使用 Homebrew 前缀下的 `bin/mpv`，不绑定 Cellar 版本，`brew upgrade mpv` 后无需重新部署。
- 不读取交互式 shell 初始化文件；若配置依赖 shell 中设置的环境变量，需要在 `launch.sh` 中显式设置。
- mpv 输出追加到 `~/Library/Logs/mpv-launcher/mpv.log`。缺少 mpv 时弹窗提示；播放器启动后的错误查看此日志。

`launcher.applescript` 是应用入口，`launch.sh` 负责启动播放器，`deploy.sh` 生成并安装应用包。迁移 Homebrew 路径或修改源文件后重新运行部署命令即可。

删除 `/Applications/mpv.app` 即可移除入口，不影响 mpv 和 `~/.config/mpv`。
