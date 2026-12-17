import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// Produces a human-review report for the generated translation.
// Usage: node tools/translation-qa.mjs [--all]

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const root = path.dirname(scriptDir);
const outputPath = path.join(root, 'translation-output.json');
const workPath = path.join(root, 'translation-work.json');
const overridesPath = path.join(scriptDir, 'translation-overrides.json');
const keyOverridesPath = path.join(scriptDir, 'translation-key-overrides.json');
const reportPath = path.join(root, 'translation-qa.txt');

if (!fs.existsSync(outputPath) || !fs.existsSync(workPath)) {
  console.error('Run tools/translate.mjs first.');
  process.exit(1);
}

function readJson(file) {
  return JSON.parse(fs.readFileSync(file, 'utf8').replace(/^\uFEFF/, ''));
}

const work = readJson(workPath);
const output = readJson(outputPath);
const overrides = fs.existsSync(overridesPath) ? readJson(overridesPath) : {};
const keyOverrides = fs.existsSync(keyOverridesPath) ? readJson(keyOverridesPath) : {};
const sourceQueues = new Map();
for (const unit of work.units) {
  const id = unit.file + '\u0000' + unit.key;
  if (!sourceQueues.has(id)) sourceQueues.set(id, []);
  sourceQueues.get(id).push(unit.lines);
}

const showAll = process.argv.includes('--all');
const lines = [];
const counts = new Map();
let flagged = 0;

function flag(reason, unit, value, srcValue) {
  flagged++;
  counts.set(reason, (counts.get(reason) || 0) + 1);
  lines.push(`[${reason}] ${unit.file} :: ${unit.key}`);
  lines.push(`  EN: ${srcValue}`);
  lines.push(`  UK: ${value}`);
}

for (const unit of output.units) {
  const queue = sourceQueues.get(unit.file + '\u0000' + unit.key);
  const src = queue && queue.length > 0 ? queue.shift() : null;
  if (!src) continue;
  const isKeyed = unit.file.startsWith('Keyed/');
  if (!isKeyed && !showAll) continue;

  const keyValue = keyOverrides[unit.file + '#' + unit.key];
  for (let i = 0; i < unit.lines.length; i++) {
    const srcValue = src[i] ?? '';
    const specific = Array.isArray(keyValue) ? keyValue[i] : (unit.lines.length === 1 ? keyValue : undefined);
    const value = specific !== undefined
      ? specific
      : (overrides[srcValue] !== undefined ? overrides[srcValue] : unit.lines[i]);
    if (value === srcValue && /[A-Za-z]{3,}/.test(srcValue)) flag('UNCHANGED', unit, value, srcValue);
    if (!/[\u0400-\u04FF]/.test(value) && /[A-Za-z]{3,}/.test(srcValue)) flag('NO-CYRILLIC', unit, value, srcValue);
    if (/[ыэёъЫЭЁЪ]/.test(value)) flag('RUSSIAN-LETTER', unit, value, srcValue);
    if (value.includes('§LN')) flag('TOKEN', unit, value, srcValue);
    if (value.includes('\uFFFD')) flag('REPLACEMENT', unit, value, srcValue);
    if (isKeyed && (value.length < 2 || value.length > 220)) flag('LENGTH', unit, value, srcValue);
  }
}

fs.writeFileSync(reportPath, lines.join('\r\n'), 'utf8');
console.log(`Flagged ${flagged} lines: ${[...counts.entries()].map(([k, v]) => `${k}=${v}`).join(', ')}`);
console.log(`Report: ${reportPath}`);
