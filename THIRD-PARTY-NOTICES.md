# Third-party notices

## Google Antigravity

- 官网：https://antigravity.google/
- 本仓库仅包含获取与运行官方 Linux 发行包的 Nix 表达式，不分发其二进制；使用须遵守 Google 的服务条款。
- 本仓库在构建产物中对 `app.asar` 做了 observer HUD 注入（见下），但**官方安装包与官方 tarball 本身不被修改**。

## antigravity-observer

- 仓库：https://github.com/yunjuanyunshu114-byte/antigravity-observer
- 许可：MIT License
- 使用方式：构建时把 `hud/main_bridge.js` 与 `hud/preload_hud.js` 拼进 `app.asar` 的
  `dist/main.js` / `dist/preload.js` 副本（见 `pkgs/inject-observer-hud.cjs`），用于在应用内
  显示上下文观察窗与猫娘挂件；上游代码不修改，许可证随包分发。
