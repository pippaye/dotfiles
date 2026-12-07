# 跨平台 GUI 应用管理哲学

## 核心原则：二进制归平台，配置归声明

在 Linux（NixOS）和 macOS（Darwin）共存的 dotfiles 仓库中，GUI 应用管理最容易踩的坑是**试图用同一种手段解决两个不同性质的问题**：

- **二进制分发**强依赖宿主操作系统生态；
- **用户配置**本质上是跨平台的纯文本状态。

因此本仓库采用**「安装与配置解耦」**的原则：

1. **配置一律走 Nix（Home Manager）声明式管理**，保证跨平台行为一致、可追踪、可回滚。
2. **二进制按平台择优分发**：Linux 交给 Nix；macOS 的 GUI 应用交给原生生态（Homebrew），不强求用 Nix 打包所有 macOS GUI。
3. **副作用显式隔离到 `impure/`**：凡是依赖 Homebrew、`/Applications` 写权限、Launch Services 注册、插件软链接等不可纯化的步骤，不塞进 Nix activation script，而是作为幂等脚本放在 `impure/` 下，由 `just impure::*` 显式触发。

---

## 为什么 macOS GUI 不强求全走 Nix

- **系统集成成本高**：macOS GUI 依赖 `.app` bundle、签名/公证、Dock/Launchpad 注册、文件关联与权限弹窗（TCC），Nix 打包的 GUI 往往在这些体验上存在割裂。
- **更新与构建开销**：许多闭源或大型 macOS 应用在 Homebrew Cask 上是开箱即用的官方分发包，而用 Nix 维护成本高、更新滞后。
- **保持 Nix 层纯净**：让 Nix 专注做它最擅长的事——CLI/开发工具链、系统基础配置与纯文本配置文件生成。

---

## 三层架构与目录分工

| 层次 | 负责内容 | Linux (NixOS) | macOS (Darwin) |
| --- | --- | --- | --- |
| **配置层 (Pure)** | 应用配置、快捷键、插件配置 | `profiles/hm/programs/` | `profiles/hm/programs/`（同一份） |
| **安装层** | 应用二进制与依赖 | Nix / Home Manager | `impure/brew/Brewfile` |
| **胶水层 (Impure)** | 平台特定集成（`.app`、插件链接、profile 注入） | 通常不需要（Nix 原生解决） | `impure/<app>/` + `impure/justfile` |

### 1. 配置层：`profiles/hm/programs/`

- 凡是**跨平台共享配置**的 GUI 应用，都从 Linux 专属的 `profiles/hm/desktop/` 抽离到 `profiles/hm/programs/`，由 `roles/hm/cat.nix`（Linux 桌面）和 `roles/hm/hermit.nix`（macOS）共同导入。
- 仅限 Linux 桌面的组件（如 Waybar、Niri、Fuzzel、imv）继续留在 `profiles/hm/desktop/`。
- 在 Home Manager 模块中，按模块能力二选一解耦二进制安装：
  - **模式 A（优先，HM 模块支持 `package = null`）**：
    ```nix
    programs.zathura = {
      enable = true;
      package = lib.mkIf isDarwin null; # macOS 仅生成配置，不安装 Nix 包
      options = { ... };
    };
    ```
    示例：`profiles/hm/programs/kitty.nix`、`profiles/hm/programs/zathura.nix`。
  - **模式 B（需细粒度控制或直接管理配置文件）**：
    ```nix
    programs.mpv.enable = isLinux;
    xdg.configFile."mpv/mpv.conf".source = ./mpv.conf;
    ```
    示例：`profiles/hm/programs/mpv/default.nix`。

### 2. 安装层：`impure/brew/Brewfile`

- macOS 端 GUI 应用和带 GUI/系统集成依赖的 formula 统一声明在 `impure/brew/Brewfile`，通过 `just impure::brew` 同步。
- 仅记录「要装什么」，保持清单声明式、可读。

### 3. 胶水层：`impure/` 与 `impure/justfile`

当 Homebrew 安装后仍需要额外步骤才能在 macOS 上获得完整体验时，在 `impure/` 下提供**幂等**的部署入口：

- `just impure::darwin-zathura`：将 Homebrew 安装的 `zathura-*` 插件 `.dylib` 软链接到 Zathura 插件目录。
- `just impure::darwin-mpv`：将 Homebrew `mpv` 封装为 `/Applications/mpv.app`，接入 Launchpad、Dock 与文件打开事件。
- `just impure::firefox`：向原生 Firefox profile 同步 `user.js` 与扩展配置。

---

## 新增跨平台 GUI 应用的决策清单

准备把一个新 GUI 应用纳入 dotfiles 时，按顺序回答以下问题：

1. **只在 Linux 桌面用，还是双平台都用？**
   - 仅 Linux → 放在 `profiles/hm/desktop/`。
   - 双平台 → 在 `profiles/hm/programs/` 新建独立模块，并在 `roles/hm/cat.nix` 与 `roles/hm/hermit.nix` 中同时导入。
2. **macOS 上怎么装最省心？**
   - 有原生 Cask 或成熟 Formula → 写入 `impure/brew/Brewfile`，HM 模块里用 `isDarwin` 跳过 Nix 二进制安装。
3. **Homebrew 装完就能直接用吗？**
   - 能 → 结束。
   - 不能（缺插件链接、缺 `.app` 入口、需要写非 XDG 目录配置等）→ 在 `impure/justfile`（必要时配 `impure/<name>/`）补一个幂等 recipe。
4. **日常维护节奏**
   - 改配置：`just deploy-home`
   - 装/升 macOS GUI：`just impure::brew`，有对应胶水步骤时顺手跑 `just impure::darwin-<app>`
