#!/usr/bin/env node
'use strict';
// Applies local, reversible display/integration patches to the isolated copy of DSH Desktop.
// Usage: node patch-app.cjs <IsolatedAppDir> <InstallRoot>
process.noAsar = true;
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const appDir = path.resolve(process.argv[2] || '');
const rootDir = path.resolve(process.argv[3] || '');
if (!process.argv[2] || !process.argv[3]) {
  console.error('Usage: node patch-app.cjs <IsolatedAppDir> <InstallRoot>');
  process.exit(1);
}
const assetsDir = path.join(rootDir, 'assets');
const scriptsDir = path.join(rootDir, 'scripts');
const asarPath = path.join(appDir, 'resources', 'app.asar');
const toJsString = (v) => JSON.stringify(String(v).replace(/\\/g, '\\\\'));
const iconPathJs = toJsString(path.join(assetsDir, 'claude.ico'));
const aboutIconJs = toJsString(path.join(assetsDir, 'claude-256.png'));
const trayIconJs = toJsString(path.join(assetsDir, 'claude-tray.ico'));
const selfUpdateJs = toJsString(path.join(scriptsDir, 'self-update.ps1'));
const log = (m) => console.log('[patch-app] ' + m);

for (const [src, dst] of [['claude-tray.ico', 'tray.ico'], ['claude-256.png', 'icon.png']]) {
  const from = path.join(assetsDir, src);
  const to = path.join(appDir, 'resources', dst);
  if (!fs.existsSync(from)) throw new Error('missing asset: ' + from);
  if (fs.existsSync(to)) {
    fs.copyFileSync(from, to);
    log('replaced resources/' + dst);
  }
}

if (!fs.existsSync(asarPath)) throw new Error('missing ' + asarPath);
const fd = fs.openSync(asarPath, 'r+');
const hdr = Buffer.alloc(16);
fs.readSync(fd, hdr, 0, 16, 0);
const headerSize = hdr.readUInt32LE(4);
const jsonSize = hdr.readUInt32LE(12);
const headerBuf = Buffer.alloc(jsonSize);
fs.readSync(fd, headerBuf, 0, jsonSize, 16);
const header = JSON.parse(headerBuf.toString('utf8'));
const entry = header.files && header.files.lib && header.files.lib.files && header.files.lib.files['main.js'];
if (!entry) throw new Error('main.js entry not found in app.asar');
const base = 8 + headerSize;
const offset = base + Number(entry.offset);
const origBuf = Buffer.alloc(entry.size);
fs.readSync(fd, origBuf, 0, entry.size, offset);
const origText = origBuf.toString('utf8');
let s = origText;

function replaceOnce(from, to, label) {
  const idx = s.indexOf(from);
  if (idx === -1) throw new Error('pattern not found: ' + label);
  if (s.indexOf(from, idx + from.length) !== -1) throw new Error('pattern not unique: ' + label);
  s = s.slice(0, idx) + to + s.slice(idx + from.length);
  log('patched ' + label);
}

// 1. Claude-specific AppUserModelID
if (!s.includes('app.setAppUserModelId("com.claude.dsh.fdrive")')) {
  const marker = '//#region \\0rolldown/runtime.js\n';
  const line = 'if (process.platform === "win32") app.setAppUserModelId("com.claude.dsh.fdrive");\n';
  if (s.includes(marker)) s = s.replace(marker, line + marker);
  else {
    const m = s.match(/^(?:import[^\n]*\n)+/m);
    if (!m) throw new Error('cannot locate import block for AUMID');
    s = s.slice(0, m[0].length) + line + s.slice(m[0].length);
  }
  log('patched AUMID');
}

// 2. BrowserWindow icons
const iconMarker = path.join(assetsDir, 'claude.ico');
if (!s.includes(iconMarker.replace(/\\/g, '\\\\'))) {
  let n = 0;
  const iconProp = 'icon: ' + iconPathJs + ',';
  s = s.replace(/new BrowserWindow\(\{/g, (m) => { n++; return 'new BrowserWindow({ ' + iconProp; });
  const w = /function welcomeWindowOptions\(([^)]*)\) \{\n\treturn \{/;
  if (w.test(s)) s = s.replace(w, 'function welcomeWindowOptions($1) {\n\treturn {\n\t\t' + iconProp);
  else log('warning: welcomeWindowOptions pattern not found');
  log('patched BrowserWindow icons: ' + n + ' + welcome');
}

// 3. About / tray icon paths
if (!s.includes('claude-256.png')) {
  const re = /const applicationIconPath = [^\n]+;/;
  if (!re.test(s)) throw new Error('applicationIconPath pattern not found');
  s = s.replace(re, 'const applicationIconPath = ' + aboutIconJs + ';');
  log('patched applicationIconPath');
}
if (!s.includes('claude-tray.ico')) {
  const re = /const trayIconPath = [^\n]+;/;
  if (!re.test(s)) throw new Error('trayIconPath pattern not found');
  s = s.replace(re, 'const trayIconPath = ' + trayIconJs + ';');
  log('patched trayIconPath');
}

// 4. Closing the main window fully quits (no hidden tray/background process residue)
if (s.includes('hideMainWindow(window)')) {
  const cr = /(\t*)window\.on\("close", \(event\) => \{\n\1\tif \(quitting \|\| shellInstallerOwnsQuit \|\| sessionEnding\) return;\n\1\tevent\.preventDefault\(\);\n[\s\S]*?\n\1\}\);/;
  const m = s.match(cr);
  if (m && m[0].includes('hideMainWindow')) {
    const indent = m[1];
    const repl = indent + 'window.on("close", (event) => {\n' + indent + '\tif (quitting || shellInstallerOwnsQuit || sessionEnding) return;\n' + indent + '\tevent.preventDefault();\n' + indent + '\tfinishQuit();\n' + indent + '\treturn;\n' + indent + '});';
    s = s.replace(cr, () => repl);
    log('patched close handler');
  }
}

// 5. Redirect in-app update handoff to the isolated local updater (never runs the NSIS installer)
if (!s.includes('function __cu(')) {
  replaceOnce('this.updater.quitAndInstall(true, true);', '__cu(this.updater);return this.current;', 'local update call');
  const helper = [
    '',
    'function __cu(u) {',
    '\tconst p = u.installerPath;',
    '\tif (!p) throw new Error("local update: installer missing");',
    '\tconst c = spawn("cmd.exe", ["/c", "start", "", "/b", "powershell.exe", "-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-File", ' + selfUpdateJs + ', "-Installer", p, "-ProcessId", String(process.pid)], { stdio: "ignore", windowsHide: true });',
    '\tif (!c.pid) throw new Error("local update: helper failed to start");',
    '\tc.on("error", () => {});',
    '\tc.unref();',
    '\tsetTimeout(() => app.quit(), 1500);',
    '}',
    '',
    ''
  ].join('\n');
  const exp = '\nexport {};';
  if (s.includes(exp)) s = s.replace(exp, helper + 'export {};');
  else s = s + helper;
  log('added local update helper');
}

// Keep exact original main.js byte length so asar offsets stay valid.
const origBytes = Buffer.byteLength(origText, 'utf8');
let newBytes = Buffer.byteLength(s, 'utf8');
if (newBytes > origBytes) {
  let excess = newBytes - origBytes;
  log('trimming ' + excess + ' bytes from safe JSDoc comments');
  while (excess > 0) {
    const re = /\n\/\*\*[\s\S]*?\*\//g;
    let match;
    let chosen = null;
    while ((match = re.exec(s)) !== null) {
      const len = Buffer.byteLength(match[0], 'utf8');
      if (len > 0 && !match[0].includes('`') && (!chosen || len > Buffer.byteLength(chosen[0], 'utf8'))) chosen = match;
    }
    if (!chosen) throw new Error('cannot free enough bytes in main.js');
    s = s.slice(0, chosen.index) + s.slice(chosen.index + chosen[0].length);
    excess = Buffer.byteLength(s, 'utf8') - origBytes;
  }
  newBytes = Buffer.byteLength(s, 'utf8');
}
if (newBytes < origBytes) s += ' '.repeat(origBytes - newBytes);
const outBuf = Buffer.from(s, 'utf8');
if (outBuf.length !== entry.size) throw new Error('size mismatch after patch: ' + outBuf.length + ' vs ' + entry.size);

const newHash = crypto.createHash('sha256').update(outBuf).digest('hex');
entry.integrity.hash = newHash;
entry.integrity.blocks = [newHash];
const newHeader = Buffer.from(JSON.stringify(header), 'utf8');
if (newHeader.length !== headerBuf.length) throw new Error('header length changed: ' + headerBuf.length + ' -> ' + newHeader.length);
fs.writeSync(fd, outBuf, 0, outBuf.length, offset);
fs.writeSync(fd, newHeader, 0, newHeader.length, 16);
fs.closeSync(fd);
log('patched app.asar ok; main hash ' + newHash.slice(0, 12));
