# NixOS 模块：安装 Antigravity App + 桌面项
{ pkgs, ... }:

let
  p = import ../pkgs/antigravity-app.nix { inherit pkgs; };
in
{
  environment.systemPackages = [
    p.wrapped
    p.icons
    p.desktop
  ];

  # 浏览器 OAuth 回调 antigravity:// 交给 App
  xdg.mime.defaultApplications."x-scheme-handler/antigravity" = "antigravity-app.desktop";
}
