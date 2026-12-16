#!/usr/bin/env node
/**
 * 构建期把 antigravity-observer 的猫娘挂件与上下文观察窗 HUD 注入 app.asar。
 *
 * 与运行期 setup.cjs 的区别：只修改构建产物里的 app.asar 副本，
 * 不写 ~/.gemini 也不留 .bak / staged 文件，可安全用于 Nix 沙盒构建，
 * 且与 inject-zh-preload.py 汉化注入兼容。
 *
 * 用法：
 *   node inject-observer-hud.cjs --asar <app.asar> --observer-dir <antigravity-observer目录>
 */
'use strict';

const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync } = require('node:child_process');

const HUD_BEGIN = '// ===== GEMINI_NEKO_HUD_BEGIN =====';
const HUD_END = '// ===== GEMINI_NEKO_HUD_END =====';

function parseArgs(argv) {
  const out = {};
  for (let i = 0; i < argv.length; i += 1) {
    if (argv[i] === '--asar') out.asar = argv[++i];
    else if (argv[i] === '--observer-dir') out.observerDir = argv[++i];
  }
  if (!out.asar || !out.observerDir) {
    console.error('Usage: node inject-observer-hud.cjs --asar <app.asar> --observer-dir <dir>');
    process.exit(2);
  }
  return out;
}

function stripHudMarkers(text) {
  const esc = (s) => s.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  const re = new RegExp(`\\n?${esc(HUD_BEGIN)}[\\s\\S]*?${esc(HUD_END)}\\n?`, 'g');
  return String(text || '').replace(re, '').trimEnd();
}

function main() {
  const { asar, observerDir } = parseArgs(process.argv.slice(2));
  const asarPath = path.resolve(asar);
  const obsRoot = path.resolve(observerDir);

  const { patchAsarArchive, validateAsarCandidate } = require(path.join(obsRoot, 'src', 'asar_patcher.js'));
  const mainBridge = fs.readFileSync(path.join(obsRoot, 'hud', 'main_bridge.js'), 'utf8').trim();
  const preloadHud = fs.readFileSync(path.join(obsRoot, 'hud', 'preload_hud.js'), 'utf8').trim();

  const tmpDir = fs.mkdtempSync(path.join(os.tmpdir(), 'neko-hud-build-'));
  try {
    const sourceCopy = path.join(tmpDir, 'source.asar');
    const candidatePath = path.join(tmpDir, 'candidate.asar');
    fs.copyFileSync(asarPath, sourceCopy);

    const modifierMap = new Map([
      ['dist/main.js', (orig) => `${stripHudMarkers(orig)}\n\n${mainBridge}\n`],
      ['dist/preload.js', (orig) => `${stripHudMarkers(orig)}\n\n${preloadHud}\n`],
    ]);

    const modified = patchAsarArchive(sourceCopy, candidatePath, modifierMap);
    if (!modified.has('dist/main.js') || !modified.has('dist/preload.js')) {
      throw new Error('app.asar is missing dist/main.js or dist/preload.js');
    }

    validateAsarCandidate(sourceCopy, candidatePath, ['dist/main.js', 'dist/preload.js'], [
      { file: 'dist/main.js', marker: HUD_BEGIN },
      { file: 'dist/preload.js', marker: HUD_BEGIN },
    ]);

    for (const [relPath, buf] of modified.entries()) {
      const checkPath = path.join(tmpDir, path.basename(relPath));
      fs.writeFileSync(checkPath, buf);
      execFileSync(process.execPath, ['--check', checkPath], { stdio: 'pipe' });
    }

    fs.copyFileSync(candidatePath, asarPath);
    console.log(`[inject-observer-hud] Patched ${asarPath} successfully.`);
  } finally {
    fs.rmSync(tmpDir, { recursive: true, force: true });
  }
}

main();
