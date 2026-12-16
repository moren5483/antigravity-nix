# Google Antigravity App（2.x agent 平台），返回英文原版与中文版两套可复用组件。
{ pkgs }:

let
  version = "2.41.1";
  build = "6030960702128128";

  src = pkgs.fetchurl {
    url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/${version}-${build}/linux-x64/Antigravity.tar.gz";
    hash = "sha256-2bpA/8ZzPGzhnOUuPcuSw1RQWowg8dp1OLENZZHKKDk=";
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

  # 两个 FHS 环境共用同一套运行时依赖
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

  launcher = pkgs.writeShellScript "antigravity-app" ''
    # 某些桌面环境会带 ELECTRON_RUN_AS_NODE，Electron 会退化成 Node 而不是 GUI
    unset ELECTRON_RUN_AS_NODE NODE_OPTIONS
    exec ${app}/opt/antigravity/antigravity "$@"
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

  # 汉化：antigravity_chinese_v2（MIT）引擎与词典
  # 来源：https://github.com/nianshou555qiansui/antigravity_chinese_v2
  # 钉死 commit 而不是 refs/heads/main：否则上游每 push 一次，hash 就失配、所有人都构建失败。
  # 升级步骤：把 zhRev 换成新的 commit，重新取 hash（nix store prefetch-file <url>）。
  zhRev = "12638705420653ac312bb2b7a20461f401bed0d4";

  zhTool = pkgs.stdenvNoCC.mkDerivation {
    pname = "antigravity-chinese-v2";
    version = "unstable-${builtins.substring 0 7 zhRev}";
    src = pkgs.fetchurl {
      url = "https://codeload.github.com/nianshou555qiansui/antigravity_chinese_v2/tar.gz/${zhRev}";
      hash = "sha256-KaPXXvar+WiEFx8WRmROkre8/izxogLcIzJPzyBIMmw=";
    };

    unpackPhase = "tar -xzf $src";
    sourceRoot = "antigravity_chinese_v2-${zhRev}";
    nativeBuildInputs = [ pkgs.python3 ];
    postPatch = ''
      ${pkgs.python3}/bin/python3 ${./antigravity-zh-linux.py} .
    '';
    installPhase = ''
      mkdir -p $out/share/antigravity-zh
      cp -r . $out/share/antigravity-zh/
    '';
  };

  pythonEnv = pkgs.python3.withPackages (ps: [ ps.websockets ]);

  # 观察窗 & 右下角猫娘挂件：antigravity-observer（https://github.com/yunjuanyunshu114-byte/antigravity-observer）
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

  # 中文版：构建期把翻译引擎与观察窗 HUD 注入 app.asar 的副本。
  # 这样不需要 --remote-debugging-port、不需要常驻的注入器进程，
  # 页面重载后也不会丢汉化（见 pkgs/inject-zh-preload.py 顶部说明）。
  appZh = pkgs.runCommand "antigravity-app-zh-unwrapped-${version}" {
    nativeBuildInputs = [
      pythonEnv
      pkgs.nodejs
    ];
  } ''
    mkdir -p $out/opt
    cp -a ${app}/opt/antigravity $out/opt/antigravity
    chmod -R u+w $out/opt/antigravity
    python3 ${./inject-zh-preload.py} \
      --asar $out/opt/antigravity/resources/app.asar \
      --engine-dir ${zhTool}/share/antigravity-zh
    node ${./inject-observer-hud.cjs} \
      --asar $out/opt/antigravity/resources/app.asar \
      --observer-dir ${observerSrc}
  '';

  zhLauncher = pkgs.writeShellScript "antigravity-app-zh" ''
    unset ELECTRON_RUN_AS_NODE NODE_OPTIONS
    exec ${appZh}/opt/antigravity/antigravity "$@"
  '';

  wrappedZh = pkgs.buildFHSEnv {
    name = "antigravity-app-zh";
    targetPkgs = fhsLibs;
    runScript = zhLauncher;
  };

  # 上游引擎与词典按 MIT 分发，许可证随包提供
  zhLicenses = pkgs.runCommand "antigravity-zh-licenses" { } ''
    mkdir -p $out/share/antigravity-zh
    cp ${zhTool}/share/antigravity-zh/LICENSE $out/share/antigravity-zh/LICENSE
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

  desktopZh = pkgs.makeDesktopItem {
    name = "antigravity-app-zh";
    exec = "antigravity-app-zh %U";
    desktopName = "Antigravity App 中文";
    icon = "antigravity-app";
    comment = "Google Antigravity App（构建期注入简体中文）";
    genericName = "Antigravity 中文";
    categories = [ "Development" ];
    mimeTypes = [ "x-scheme-handler/antigravity" ];
  };
in
{
  inherit
    app
    wrapped
    appZh
    wrappedZh
    icons
    zhTool
    zhLicenses
    desktop
    desktopZh
    version
    ;
}
