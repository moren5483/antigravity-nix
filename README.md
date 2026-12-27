# antigravity-nix

在 NixOS 上安装 **Google Antigravity App**（2.x agent 平台，不是 IDE）。

- 使用官方 Google 发布的 Linux tarball（当前 2.43.1）
- **2.43.1 起客户端已自带简体中文界面**，不再需要第三方汉化补丁
- 提供单个桌面项：**Antigravity App**（命令 `antigravity-app`）
- 构建期把 [antigravity-observer](https://github.com/yunjuanyunshu114-byte/antigravity-observer)（MIT）的上下文观察窗 HUD 与猫娘挂件注入 `app.asar` 的副本

## 安装

```nix
# flake.nix
{
  inputs.antigravity-nix.url = "github:moren5483/antigravity-nix";

  outputs = { self, nixpkgs, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [
        antigravity-nix.nixosModules.default
        ./configuration.nix
      ];
    };
  };
}
```

```bash
sudo nixos-rebuild switch --flake .#myhost
```

装完后启动器里会出现「Antigravity App」。

## 用法

- 启动器点「Antigravity App」，或终端 `antigravity-app`
- 界面语言由客户端自带的多语言支持提供（简体中文已内置）

> App 是单实例的，启动新实例前先完全退出已有实例。

## 来源 / Credits

- **App 本体**：Google 官方发布，从 `storage.googleapis.com/antigravity-public/...` 获取，本仓库不分发二进制
- **观察窗 HUD**：[yunjuanyunshu114-byte/antigravity-observer](https://github.com/yunjuanyunshu114-byte/antigravity-observer)（MIT License）
  - 构建时把 `hud/main_bridge.js` 与 `hud/preload_hud.js` 拼进 `app.asar` 副本的 `dist/main.js` / `dist/preload.js`，不修改上游源码
- 不再使用 `antigravity_chinese_v2` 等第三方汉化工具

## 已知限制

- **登录地区限制**：Antigravity 需要 Google 账号，部分国家/地区会提示 "not available in your location"。这与打包无关，本仓库不提供解锁。
- App 与 [Antigravity IDE](https://antigravity.google/) 是两个产品；本仓库只打包 App。
- App 的 `app.asar` 是 Google 的闭源产物，本仓库只提供获取与运行方式，不分发其二进制。
- 版本升级需要同步修改 `pkgs/antigravity-app.nix` 里的 `version`、`build` 与 `hash`（哈希可先用 `nix store prefetch-file` 取得）。
- 2.43.x 的官方可执行文件已从 `antigravity` 改名为 `antigravity-app`；升级到更新版本时需确认 launcher 里的文件名。
- observer 上游目前只实测适配到 2.35.2，2.43.1 上未做运行验证；构建期注入成功不代表运行时一定正常。
- `flake.lock` 已提交，`nixos-unstable` 被锁定到具体 commit；需要跟进 unstable 时执行 `nix flake update nixpkgs`。

## 许可

- 本仓库的 Nix 表达式：MIT
- 观察窗 `antigravity-observer`：MIT
- Antigravity 本体：Google 的专有软件，需遵守其服务条款
