# Firefox Impure Config

脱离 Nix、面向 macOS / NixOS / 通用 Linux 的 **纯 Profile 级** Firefox 配置方案。

## 设计原则

- **纯 Profile 级、免 `sudo`**：只写入目标 Profile 目录（`user.js`、`extensions/`、可选 `chrome/`），不碰系统级 `policies.json`，其他新建 Profile 保持绝对干净，也不受 macOS `brew upgrade` 覆盖影响。
- **跨平台单份配置**：macOS / NixOS / Linux 共用一份 `user.js`（靠注释条件指令区分平台）和一份 `extensions.toml`。
- **宽松增量模式**：不锁插件版本、不做强制 prune；新机一键装齐，日常可随时在 `about:addons` 自由装卸，插件更新交给 Firefox 自动完成。

---

## 快速使用

> 新机首次使用前，先打开一次 Firefox 让它生成默认 Profile（`profiles.ini`），再执行部署并重启 Firefox。

```bash
# 列出所有子命令
just impure firefox

# 仅部署 user.js（及可选 chrome/），纯离线秒级执行
just impure firefox prefs

# 仅下载缺失插件到目标 Profile
just impure firefox exts

# 全部部署（prefs + exts，新机初始化用）
just impure firefox all
```

所有子命令都支持 `--dry-run`（`-n`）预览和指定 Profile 名（默认自动解析 `profiles.ini` 中 `[Install*]` 绑定的主 Profile）：

```bash
just impure firefox prefs --dry-run
just impure firefox exts --dry-run default
just impure firefox all work
```

---

## 目录结构

| 文件 | 作用 |
| --- | --- |
| `user.js` | 偏好设置（`about:config`），支持平台条件预处理指令 |
| `extensions.toml` | 无锁插件清单，支持为插件附加 `user.js` 钩子 |
| `deploy.sh` | 跨平台部署脚本（自动识别 macOS / Linux / NixOS 与 Profile 路径） |
| `justfile` | 挂载在 `just impure firefox` 下的子命令入口 |
| `chrome/`（可选） | 若存在非空 `chrome/` 目录（如 `userChrome.css`），`prefs` 模式会自动同步 |

---

## `user.js` 与平台条件指令

### 原生机制与自动回滚

Firefox 每次启动时会读取 `<profile>/user.js`，将其中的 `user_pref("key", value);` 覆写进运行时数据库 `prefs.js`：

- 运行时在 `about:config` 修改了 `user.js` 中已定义的项，下次重启会被 `user.js` 覆盖回来。
- Firefox 原生不会在删除 `user.js` 条目后回滚 `prefs.js`，但 `deploy.sh` 做了**精准自动回滚**：
  - 每次 `prefs` 部署会对比**旧 `<profile>/user.js`** 与**新渲染结果**，自动找出被移除的 key（包括从 `extensions.toml` 移除的钩子）。
  - 仅从 `<profile>/prefs.js` 中删除这些被移除的 key（绝不影响你在界面或 `about:config` 里改的其他设置）。
  - 若检测到需要回滚且 Firefox 正在运行，脚本会先中止并提示关闭 Firefox，避免 Firefox 退出时把内存中的旧值刷回 `prefs.js`。

### 条件预处理拓展

Firefox 原生 `user.js` 不支持条件判断。`deploy.sh` 在部署前会解析注释形式的条件指令（保持合法 JS 注释语法，不影响编辑器高亮）：

- `// @if <tag1> [tag2 ...]`：任意一个 tag 命中即输出该块（OR 关系，支持嵌套）
- `// @else`：取反当前块
- `// @endif`：结束当前块（漏写会直接报错中止，防止写入残缺文件）

平台 tag 对应关系：

| 运行环境 | 激活的 tag | 适用场景 |
| --- | --- | --- |
| macOS | `darwin` | 仅 macOS 生效的配置 |
| 通用 Linux | `linux` | 所有 Linux 发行版（含 NixOS）通用配置，如 VA-API |
| NixOS（存在 `/etc/NIXOS`） | `linux` + `nixos` | `nixos` 用于仅 NixOS 需要的特定配置 |

示例：

```js
// 全平台生效
user_pref("browser.link.open_newwindow", 1);

// @if linux
user_pref("media.ffmpeg.vaapi.enabled", true);
// @endif

// @if darwin
// user_pref("widget.macos.native-context-menus", true);
// @endif
```

---

## `extensions.toml` 编写指南

部署插件时，`deploy.sh` 会通过 AMO API 解析每个插件的 `guid` 和最新 `.xpi` 下载地址，仅下载 `<profile>/extensions/<guid>.xpi` 中尚未存在的插件（已存在则跳过）。配合 `user.js` 中的 `extensions.autoDisableScopes = 0`，重启 Firefox 后会自动启用。

### 1. 添加 AMO 商店插件（最常见）

打开目标插件的 AMO 页面，查看地址栏中的 `<slug>`：

```text
https://addons.mozilla.org/en-US/firefox/addon/<slug>/
                                               ^^^^^^
```

- **section 名与 slug 一致**时，只写一行即可：

  ```toml
  # 对应 https://addons.mozilla.org/en-US/firefox/addon/ublock-origin/
  [ublock-origin]
  ```

- **想用更易读的名字，或 slug 是中文 / 带下划线**时，单独指定 `slug`（中文可直接写原文，脚本会自动 URL 编码）：

  ```toml
  # 对应 https://addons.mozilla.org/en-US/firefox/addon/videospeed/
  [video-speed-controller]
  slug = "videospeed"

  [saladict]
  slug = "非官方-沙拉查词-聚合词典划词翻译"
  ```

### 2. 添加非 AMO 插件（官网直链 `.xpi`）

填写 `url` 字段；建议补充人类可读的 `id`（插件 `manifest.json` 中的 `gecko.id`）以便已安装时直接跳过下载，不填也会在下载后自动从 `.xpi` 内部提取：

```toml
[zotero-connector]
id = "zotero@chnm.gmu.edu"
url = "https://www.zotero.org/download/connector/dl?browser=firefox"
```

### 3. 为插件附加 `user.js` 钩子

如果某个插件/主题需要搭配特定的 `about:config` 设置（例如自动激活主题），可以直接写在对应 section 里。`just impure firefox prefs` 会离线读取这些钩子并追加到目标 `user.js` 末尾；以后删除或注释掉该插件，对应偏好也会一并移除。

- **`prefs` 键值表**（推荐）：

  ```toml
  [sleeping-miku-animated]
  prefs."extensions.activeThemeID" = "sleeping-miku@example.com"
  ```

- **`user_js` 原始片段**（适合多行或需要带注释时）：

  ```toml
  [some-addon]
  user_js = '''
  user_pref("some.pref.key", true);
  '''
  ```

### 4. 更新与卸载

- **更新**：由 Firefox 后台自动更新，无需重新运行部署脚本。
- **卸载**：直接在 Firefox 的 `about:addons` 卸载即可；若以后不再需要，同步从 `extensions.toml` 删除或 `#` 注释掉该段。

---

## 参考文档

- [Firefox Profiles & `profiles.ini` (Mozilla Support)](https://support.mozilla.org/en-US/kb/profiles-where-firefox-stores-user-data)
- [`user.js` 机制说明 (MozillaZine KB)](https://kb.mozillazine.org/User.js_file)
- [Arkenfox `user.js` Wiki（深入理解 `user.js` 与 `prefs.js`）](https://github.com/arkenfox/user.js/wiki)
- [Add-on Sideloading & `extensions.autoDisableScopes` (Mozilla Extension Workshop)](https://extensionworkshop.com/documentation/publish/distribute-sideloading/)
- [Firefox Policy Templates（全局策略机制参考）](https://mozilla.github.io/policy-templates/)
- [Arch Wiki: Firefox（Linux 硬件视频解码与调优参考）](https://wiki.archlinux.org/title/Firefox)
