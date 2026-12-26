#!/usr/bin/env node
// Small-files rule (altbryson.com/.claude/memory/workspace.md "SMALL FILES, HARD RULES") for CI, on the files a push or
// pull request changes: code over 300 lines = warning; over 400 = failure unless it is an old file that did not grow;
// lines over 160 characters = failure when their count grew (URLs and data: URIs do not count; HTML is exempt).
// Memory files over 120 lines and folder CLAUDE.md files over 40 = warning. usage: filesize.mjs <base commit>
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';

const base = process.argv[2];
const git = (...a) => execFileSync('git', a, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] });
const old = (f) => { try { return git('show', `${base}:${f}`); } catch { return null; } };
const LONG = 160;
const longLines = (t) => t.split('\n').filter((l) => l.length > LONG && !/^\s*(\S*https?:\/\/\S+|.*data:[a-z]+\/)/.test(l)).length;
const SKIP = /(node_modules|\/lib\/|vendor|\.min\.|\/dist\/|\/data\/|archive\/|backup20|Cargo\.lock|package-lock)/;
const CODE = /\.(js|mjs|cjs|ts|tsx|jsx|css|scss|html|py|java|kt|sh|rs|c|h)$/;

let files;
try {
  files = git('diff', '--name-only', '--diff-filter=AM', base, 'HEAD').split('\n').filter(Boolean);
} catch {
  console.log(`::error::filesize: git diff against "${base}" failed, nothing was checked`);
  process.exit(2);
}
let fail = 0;
const note = (lvl, f, msg) => { console.log(`::${lvl} file=${f}::${msg}`); if (lvl === 'error') fail++; };
for (const f of files) {
  if (!fs.existsSync(f) || SKIP.test(f)) continue;
  const text = fs.readFileSync(f, 'utf8');
  if (/^\s*(\/\/|#|<!--)\s*GENERATED/i.test(text)) continue;
  const n = text.split('\n').length;
  const was = old(f);
  if (/\.claude\/memory\/.+\.md$/.test(f) && n > 120) note('warning', f, `memory file is ${n} lines (limit 120)`);
  const folderClaude = /(^|\/)CLAUDE\.md$/.test(f) && !/\.claude\//.test(f) && f.split('/').length > 2;
  if (folderClaude && n > 40) note('warning', f, `folder CLAUDE.md is ${n} lines (limit 40)`);
  if (!CODE.test(f)) continue;
  const n0 = was === null ? null : was.split('\n').length;
  if (n > 400 && (n0 === null || n > n0)) note('error', f, `${n} lines (hard stop 400; was ${n0 ?? 'new'}): split it`);
  else if (n > 300) note('warning', f, `${n} lines (limit 300)`);
  if (!/\.html$/.test(f)) {
    const now = longLines(text), before = was === null ? 0 : longLines(was);
    if (now > before) note('error', f, `${now} line(s) over ${LONG} characters (was ${before}): break them up`);
  }
}
console.log(`filesize: ${files.length} changed file(s) checked, ${fail} failure(s)`);
process.exit(fail ? 1 : 0);
