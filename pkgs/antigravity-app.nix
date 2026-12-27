# Google Antigravity App（2.x agent 平台）。
# 2.43.1 起官方自带简体中文界面，不再需要汉化补丁。
{ pkgs }:

let
  version = "2.43.1";
  build = "4643048328658944";

  src = pkgs.fetchurl {
    url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/${version}-${build}/linux-x64/Antigravity.tar.gz";
    hash = "sha256-Ku1ZvFvoxQ32s7dQC6ebhz3M132AhgbofOVPGXHM5Eo=";
  };

  app = pkgs.stdenvNoCC.mkDerivation {
    pname = "antigravity-app-unwrapped";
    inherit version src;
    unpackPhase = "tar -xzf $src";
    installPhase = ''
      mkdir -p $out/opt
      cp -a Antigravity-x64 $out/opt/antigravity
    '';
  };

  fhsLibs =
    p: with p;
    [
      alsa-lib
      at-spi2-atk
      at-spi2-core
      cairo
      cups
      dbus
      expat
      glib
      gtk3
      libdrm
      libGL
      libgbm
      libnotify
      libpulseaudio
      libxkbcommon
      libsecret
      nspr
      nss
      pango
      systemd
      udev
      # xorg 包集已被 nixpkgs 弃用（aliases.nix, 2026-01-29），改用顶层小写属性
      libx11
      libxcomposite
      libxcursor
      libxdamage
      libxext
      libxfixes
      libxi
      libxrandr
      libxrender
      libxscrnsaver
      libxcb
      libxshmfence
    ];

  # 观察窗 & 右下角猫娘挂件：antigravity-observer
  # https://github.com/yunjuanyunshu114-byte/antigravity-observer
  observerRev = "d7d5eaf79f18c04ec4f1fb991b02a74d9ddbddf4";

  observerSrc = pkgs.stdenvNoCC.mkDerivation {
    pname = "antigravity-observer";
    version = "unstable-${builtins.substring 0 7 observerRev}";
    src = pkgs.fetchurl {
      url = "https://codeload.github.com/yunjuanyunshu114-byte/antigravity-observer/tar.gz/${observerRev}";
      hash = "sha256-gNJS6cH7Z+Ef/pvLI0BzImJJiyloyj++n+ZeDC56dEc=";
    };
    unpackPhase = "tar -xzf $src";
    sourceRoot = "antigravity-observer-${observerRev}";
    installPhase = ''
      mkdir -p $out
      cp -r . $out/
    '';
  };

  # 构建期把 observer 的 HUD 注入 app.asar 的副本。
  appPatched = pkgs.runCommand "antigravity-app-observer-${version}" {
    nativeBuildInputs = [ pkgs.nodejs ];
  } ''
    mkdir -p $out/opt
    cp -a ${app}/opt/antigravity $out/opt/antigravity
    chmod -R u+w $out/opt/antigravity
    node ${./inject-observer-hud.cjs} \
      --asar $out/opt/antigravity/resources/app.asar \
      --observer-dir ${observerSrc}
  '';

  launcher = pkgs.writeShellScript "antigravity-app" ''
    # 某些桌面环境会带 ELECTRON_RUN_AS_NODE，Electron 会退化成 Node 而不是 GUI
    unset ELECTRON_RUN_AS_NODE NODE_OPTIONS
    # 2.43.x 起官方可执行文件改名为 antigravity-app
    exec ${appPatched}/opt/antigravity/antigravity-app "$@"
  '';

  wrapped = pkgs.buildFHSEnv {
    name = "antigravity-app";
    targetPkgs = fhsLibs;
    runScript = launcher;
  };

  # 图标：Antigravity 把图标放在 app.asar 里，构建时提取
  icons = pkgs.runCommand "antigravity-app-icons" { nativeBuildInputs = [ pkgs.python3 ]; } ''
    mkdir -p $out/share/icons/hicolor/512x512/apps
    python3 ${./extract-asar-icon.py} \
      ${app}/opt/antigravity/resources/app.asar \
      $out/share/icons/hicolor/512x512/apps/antigravity-app.png
  '';

  desktop = pkgs.makeDesktopItem {
    name = "antigravity-app";
    exec = "antigravity-app %U";
    desktopName = "Antigravity App";
    icon = "antigravity-app";
    comment = "Google Antigravity agent platform";
    categories = [ "Development" ];
    mimeTypes = [ "x-scheme-handler/antigravity" ];
  };
in
{
  inherit
    app
    appPatched
    wrapped
    icons
    desktop
    version
    ;
}
