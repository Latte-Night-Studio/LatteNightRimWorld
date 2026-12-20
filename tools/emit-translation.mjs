import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { polishLine } from './polish.mjs';

// Writes Languages/uk-UA from translation-output.json.
// The output is grouped by the source file recorded in each unit.

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const root = path.dirname(scriptDir);
const outputPath = path.join(root, 'translation-output.json');
const workPath = path.join(root, 'translation-work.json');
const overridesPath = path.join(scriptDir, 'translation-overrides.json');
const keyOverridesPath = path.join(scriptDir, 'translation-key-overrides.json');
const exclusionsPath = path.join(scriptDir, 'translation-exclusions.json');
const langDir = path.join(root, 'Languages', 'uk-UA');

if (!fs.existsSync(outputPath)) {
  console.error('Missing translation-output.json. Run tools/translate.mjs first.');
  process.exit(1);
}

function stripBom(text) {
  return text.charCodeAt(0) === 0xFEFF ? text.slice(1) : text;
}

const output = JSON.parse(stripBom(fs.readFileSync(outputPath, 'utf8')));
if (!Array.isArray(output.units)) {
  console.error('translation-output.json has no units array.');
  process.exit(1);
}

// Overrides may be added after a translation run. Match output units back to
// their English source lines and apply any curated text that was not in the
// run's override table.
const work = JSON.parse(stripBom(fs.readFileSync(workPath, 'utf8')));
const overrides = JSON.parse(stripBom(fs.readFileSync(overridesPath, 'utf8')));
const keyOverrides = fs.existsSync(keyOverridesPath)
  ? JSON.parse(stripBom(fs.readFileSync(keyOverridesPath, 'utf8')))
  : {};
// Entries from the official translation pack that reference defs or list
// elements removed in RimWorld 1.7. Keep them out of the emitted language.
const exclusions = new Set(
  (fs.existsSync(exclusionsPath)
    ? JSON.parse(stripBom(fs.readFileSync(exclusionsPath, 'utf8')))
    : []
  ).map((id) => id.replace(/\\/g, '/')),
);
function isExcluded(unit) {
  return exclusions.has(unit.file.replace(/\\/g, '/') + '#' + unit.key);
}
const sourceQueues = new Map();
for (const unit of work.units) {
  const id = unit.file + '\u0000' + unit.key;
  if (!sourceQueues.has(id)) sourceQueues.set(id, []);
  sourceQueues.get(id).push(unit.lines);
}
let appliedOverrides = 0;
for (const unit of output.units) {
  const queue = sourceQueues.get(unit.file + '\u0000' + unit.key);
  const sources = queue && queue.length > 0 ? queue.shift() : null;
  if (!sources || sources.length !== unit.lines.length) continue;
  if (/\.rulePack\.rulesFiles$/.test(unit.key)) {
    for (let i = 0; i < unit.lines.length; i++) {
      if (unit.lines[i] !== sources[i]) {
        unit.lines[i] = sources[i];
        appliedOverrides++;
      }
    }
    continue;
  }
  const keyValue = keyOverrides[unit.file + '#' + unit.key];
  for (let i = 0; i < unit.lines.length; i++) {
    const specific = Array.isArray(keyValue) ? keyValue[i] : (unit.lines.length === 1 ? keyValue : undefined);
    const curated = specific !== undefined ? specific : overrides[sources[i]];
    if (curated !== undefined && curated !== unit.lines[i]) {
      unit.lines[i] = curated;
      appliedOverrides++;
    }
  }
}

function escapeXmlRaw(text) {
  return text
    .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\uFFFE\uFFFF]/g, '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

function escapeXml(text, raw = false) {
  if (raw) return escapeXmlRaw(text);
  return polishLine(text)
    .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\uFFFE\uFFFF]/g, '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

const files = new Map();
for (const unit of output.units) {
  if (isExcluded(unit)) continue;
  if (!files.has(unit.file)) files.set(unit.file, []);
  files.get(unit.file).push(unit);
}

// The language folder is generated output. Remove old files so renamed or
// removed keys cannot survive from a previous emission.
fs.rmSync(langDir, { recursive: true, force: true });

for (const [file, units] of files) {
  const lines = [];
  lines.push('<?xml version="1.0" encoding="utf-8"?>');
  lines.push('<LanguageData>');
  for (const unit of units) {
    const raw = /\.rulePack\.rulesFiles$/.test(unit.key);
    if (unit.mode === 'list') {
      lines.push(`\t<${unit.key}>`);
      for (const value of unit.lines) {
        lines.push(`\t\t<li>${escapeXml(value, raw)}</li>`);
      }
      lines.push(`\t</${unit.key}>`);
    } else {
      const value = unit.lines.length > 0 ? unit.lines[0] : '';
      lines.push(`\t<${unit.key}>${escapeXml(value, raw)}</${unit.key}>`);
    }
  }
  lines.push('</LanguageData>');
  lines.push('');
  const target = path.join(langDir, file);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  fs.writeFileSync(target, '\uFEFF' + lines.join('\r\n'), 'utf8');
}

const languageInfo = `\uFEFF<?xml version="1.0" encoding="utf-8"?>
<LanguageInfo>
  <friendlyNameNative>Українська (Latte Night)</friendlyNameNative>
  <friendlyNameEnglish>Ukrainian (Latte Night)</friendlyNameEnglish>
  <canBeTiny>true</canBeTiny>
  <credits>
    <li Class="CreditRecord_Role">
      <roleKey>Переклад</roleKey>
      <creditee>Latte Night Studio</creditee>
    </li>
  </credits>
</LanguageInfo>
`;
fs.mkdirSync(langDir, { recursive: true });
fs.writeFileSync(path.join(langDir, 'LanguageInfo.xml'), languageInfo, 'utf8');

const about = `Українська локалізація для RimWorld 1.7.

Переклад: Latte Night Studio
Мова: українська (uk-UA)

Перекладено інтерфейс гри, назви й описи дефів Core, а також увесь контент
мода Latte Night Starter, включно з багатоповерховими сходами.

Термінологія та правила перекладу: docs/uk-translation-glossary.md
Повідомити про помилку: https://github.com/Latte-Night-Studio/LatteNightRimWorld/issues
`;
fs.writeFileSync(path.join(langDir, 'About.txt'), about, 'utf8');

if (appliedOverrides > 0) {
  console.log(`Applied ${appliedOverrides} curated overrides not covered by the translation run`);
}
console.log(`Wrote ${files.size} files to ${langDir}`);
