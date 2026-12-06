# macOS mpv 应用包

将 Homebrew 原版 mpv 打包为 `/Applications/mpv.app`，用于启动台、Dock 和拖入视频文件。播放器仍使用自己的 `~/.config/mpv` 配置和脚本。

## 部署和升级

在 dotfiles 根目录运行：

```sh
brew install mpv
just impure::darwin-mpv
```

需要 macOS、Homebrew，以及 `/Applications` 的写权限。mpv 已加入 `impure/brew/Brewfile`。

**升级 Homebrew 的 mpv 或其依赖后，退出应用并重新部署：**

```sh
brew upgrade mpv
just impure::darwin-mpv
```

应用包复制当前 mpv 可执行文件，动态库仍使用 Homebrew 提供的版本。它不是可脱离 Homebrew 使用的独立安装包。依赖的大版本升级可能需要重新部署以更新可执行文件。

部署脚本从 mpv 提取图标，为应用做本地 ad hoc 签名，注册到 Launch Services，并重启 Dock 刷新图标。支持重复部署，只替换具有相同 bundle ID 的应用。

## 应用身份与 Dock

`Info.plist` 定义应用，`launch.sh` 使用 `exec` 在同一进程中启动应用包内的 mpv，并通过 `MPVBUNDLE=true` 启用 mpv 自带的 macOS 应用集成。播放器的可执行文件必须位于包内，不能使用指向 Homebrew 命令的软链接，否则 Dock 可能固定到裸命令。

从 `/Applications/mpv.app` 启动后，可以对运行中的图标选择“在 Dock 中保留”。退出后图标仍对应应用包。再次打开应用通常激活已有实例；用 `open -n /Applications/mpv.app` 可显式新开实例。文件打开事件由 mpv 原生处理。

从旧版 AppleScript 启动器迁移时，旧进程和已固定的 Homebrew 命令不会自动变成新应用。退出旧播放器，移除原来的命令行 Dock 图标，再将 `/Applications/mpv.app` 拖入 Dock。

## 配置与日志

- 不复制或改写播放器配置，使用 mpv 自己的配置查找机制。
- 额外传入 `--idle=yes --force-window=yes`，无文件时显示窗口并等待拖入视频。
- 不读取交互式 shell 初始化文件；自定义环境变量可在 `launch.sh` 设置。
- 输出追加到 `~/Library/Logs/mpv-launcher/mpv.log`，启动失败时可检查此文件。
- 应用运行不依赖此仓库的位置。

删除 `/Applications/mpv.app` 即可移除应用，不影响 Homebrew mpv 和 `~/.config/mpv`。
