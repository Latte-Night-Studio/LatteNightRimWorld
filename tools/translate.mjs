import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { polishLine } from './polish.mjs';

// Machine-assisted translation of the extracted English source into Ukrainian.
// Only translation-source / translation-work.json is read. The official
// Ukrainian pack is never used as a value source.
//
// Usage:
//   node tools/translate.mjs [--limit N] [--workers N]
//
// --limit N translates only the first N units (for a quick smoke test).
// Progress and the cache survive interruptions; rerun to continue.

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const root = path.dirname(scriptDir);
const workPath = path.join(root, 'translation-work.json');
const outputPath = path.join(root, 'translation-output.json');
const cachePath = path.join(root, 'translation-cache.json');
const reportPath = path.join(root, 'translation-report.json');
const overridesPath = path.join(scriptDir, 'translation-overrides.json');
const keyOverridesPath = path.join(scriptDir, 'translation-key-overrides.json');

const args = process.argv.slice(2);
function argValue(name, fallback) {
  const index = args.indexOf(name);
  if (index >= 0 && index + 1 < args.length) return Number(args[index + 1]);
  return fallback;
}
const unitLimit = argValue('--limit', 0);
const workerCount = Math.max(1, argValue('--workers', 2));
const dryRun = args.includes('--dry-run');

const BING_HOME = 'https://www.bing.com/translator';
const BING_UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';
const SEP = '§LNSEP§';
const TOKEN_RE = /§LN([TGV])(\d+)§/g;

if (!fs.existsSync(workPath)) {
  console.error('Missing translation-work.json. Run tools/build-translation-source.ps1 first.');
  process.exit(1);
}

const work = JSON.parse(stripBom(fs.readFileSync(workPath, 'utf8')));
let units = work.units;
if (!Array.isArray(units)) {
  console.error('translation-work.json has no units array.');
  process.exit(1);
}
if (unitLimit > 0) units = units.slice(0, unitLimit);

const overrides = readJson(overridesPath, {});
const keyOverrides = readJson(keyOverridesPath, {});
let cache = readJson(cachePath, { simple: {}, templates: {}, rules: {} });
cache.simple ??= {};
cache.templates ??= {};
cache.rules ??= {};

const report = {
  startedAt: new Date().toISOString(),
  units: units.length,
  lines: 0,
  translatedLines: 0,
  overriddenLines: 0,
  cachedLines: 0,
  fallbackLines: 0,
  failures: [],
  warnings: [],
};

let tokenCounter = 0;
function newToken(kind, value, extra) {
  const token = `§LN${kind}${tokenCounter++}§`;
  return { token, kind, value, ...extra };
}

function stripBom(text) {
  return text.charCodeAt(0) === 0xFEFF ? text.slice(1) : text;
}

function readJson(file, fallback) {
  if (!fs.existsSync(file)) return fallback;
  try {
    return JSON.parse(stripBom(fs.readFileSync(file, 'utf8')));
  } catch (error) {
    console.error(`Could not parse ${file}: ${error.message}`);
    return fallback;
  }
}

function writeJson(file, value) {
  fs.writeFileSync(file, JSON.stringify(value, null, 2), 'utf8');
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

// ------------------------------------------------------------ protection ----

function protectChunk(text, tokens) {
  let result = text;

  const push = (value) => {
    const token = newToken('T', value);
    tokens.push(token);
    return token.token;
  };

  // Rich-text / XML tags. Tokens themselves never match because of the
  // doubled angle bracket, so this can run before the other rules.
  result = result.replace(/<\/?[a-zA-Z][a-zA-Z0-9]*(?:\s+[^<>]*?)?\/?>/g, push);
  // RimWorld placeholders.
  result = result.replace(/\{[0-9]+\}/g, push);
  // Escaped control sequences.
  result = result.replace(/\\[nrt]/g, push);
  // Rule-pack symbol references and other bracketed tokens.
  result = result.replace(/\[[^\]\n]+\]/g, push);
  // URLs and identifiers.
  result = result.replace(/https?:\/\/[^\s<>"']+/g, push);
  result = result.replace(/\b(?:RimWorld|Ludeon Studios|Latte Night Studio|RoyalBed|BlastingCharges|Tynan Sylvester)\b/g, push);
  result = result.replace(/\bLN_[A-Za-z0-9_]+\b/g, push);

  return result;
}

function splitTernary(content) {
  let depth = 0;
  let question = -1;
  for (let i = 0; i < content.length; i++) {
    const ch = content[i];
    if (ch === '{') depth++;
    else if (ch === '}') depth--;
    else if (depth === 0 && ch === '?' && question < 0) question = i;
    else if (depth === 0 && ch === ':' && question >= 0) {
      return {
        condition: content.slice(0, question).trim(),
        trueText: content.slice(question + 1, i).trim(),
        falseText: content.slice(i + 1).trim(),
      };
    }
  }
  return null;
}

function prepareInline(text) {
  const tokens = [];
  const grammar = [];
  let result = '';
  let i = 0;

  while (i < text.length) {
    if (text[i] === '{') {
      let depth = 0;
      let end = -1;
      for (let j = i; j < text.length; j++) {
        if (text[j] === '{') depth++;
        else if (text[j] === '}') {
          depth--;
          if (depth === 0) {
            end = j;
            break;
          }
        }
      }
      if (end < 0) {
        result += protectChunk(text.slice(i), tokens);
        break;
      }
      const content = text.slice(i + 1, end);
      const ternary = splitTernary(content);
      if (ternary) {
        const node = {
          type: 'grammar',
          condition: ternary.condition,
          trueText: ternary.trueText,
          falseText: ternary.falseText,
          true: prepareInline(ternary.trueText),
          false: prepareInline(ternary.falseText),
        };
        const token = newToken('G', null, { node });
        grammar.push(token);
        result += token.token;
      } else {
        const token = newToken('V', text.slice(i, end + 1));
        tokens.push(token);
        result += token.token;
      }
      i = end + 1;
      continue;
    }

    let next = text.indexOf('{', i);
    if (next < 0) next = text.length;
    result += protectChunk(text.slice(i, next), tokens);
    i = next;
  }

  return { source: text, template: result, tokens, grammar };
}

function prepareLine(text) {
  const prefixMatch = text.match(/^[A-Za-z0-9_]+(?:\([^)]*\))?->/);
  if (!prefixMatch) {
    const inline = prepareInline(text);
    return { ...inline, kind: 'simple' };
  }

  const prefix = prefixMatch[0];
  const rest = text.slice(prefix.length);
  const inline = prepareInline(rest);
  const tokens = inline.tokens;
  const prefixToken = newToken('V', prefix);
  tokens.unshift(prefixToken);
  return {
    ...inline,
    kind: 'rule',
    source: text,
    template: prefixToken.token + inline.template,
    tokens,
  };
}


function isRuleLine(text) {
  if (/^[A-Za-z0-9_]+(?:\([^)]*\))?->/.test(text)) return true;
  if (/\[[^\]]+\]/.test(text) && /\{[^}]*\?[^}]*:/.test(text)) return true;
  return false;
}

// --------------------------------------------------------------- collect ----

const jobs = new Map(); // template -> { template, source }
const preparedByUnit = [];

function collectInline(inline) {
  if (!inline) return;
  if (inline.template && !onlyTokens(inline.template) && !cache.templates[inline.template]) {
    if (!jobs.has(inline.template)) {
      jobs.set(inline.template, { template: inline.template, source: inline.source });
    }
  }
  for (const token of inline.grammar) {
    collectInline(token.node.true);
    collectInline(token.node.false);
  }
}

function onlyTokens(text) {
  const stripped = text.replace(/§LN[TGV]\d+§/g, '').trim();
  return stripped.length === 0;
}

for (const unit of units) {
  const preparedLines = [];
  const literal = /\.rulePack\.rulesFiles$/.test(unit.key);
  for (const line of unit.lines) {
    report.lines++;
    if (literal) {
      preparedLines.push({ source: line, kind: 'literal' });
      continue;
    }
    const prepared = isRuleLine(line) ? prepareLine(line) : { ...prepareInline(line), kind: 'simple' };
    preparedLines.push(prepared);
    collectInline(prepared);
  }
  preparedByUnit.push({ unit, preparedLines });
}

const templateList = [...jobs.values()];
console.log(`Unique translation templates: ${templateList.length}`);

// --------------------------------------------------------------- Google -----

let bingSession = null;
let bingSessionRefresh = null;

function bingCookieHeader(response) {
  if (typeof response.headers.getSetCookie === 'function') {
    return response.headers.getSetCookie().map((cookie) => cookie.split(';')[0]).join('; ');
  }
  return '';
}

async function loadBingSession() {
  const response = await fetch(BING_HOME, {
    headers: { 'User-Agent': BING_UA, 'Accept-Language': 'en-US,en;q=0.9' },
  });
  if (!response.ok) throw new Error(`Bing session HTTP ${response.status}`);
  const html = await response.text();
  const ig = html.match(/IG:"([^"]+)"/)?.[1];
  const abuse = html.match(/params_AbusePreventionHelper\s*=\s*\[([^\]]+)\]/)?.[1];
  if (!ig || !abuse) throw new Error('Bing session parse failed');
  const parts = abuse.split(',').map((part) => part.trim().replace(/^"|"$/g, ''));
  const ttl = Number(parts[2]) || 3600000;
  return {
    ig,
    cookies: bingCookieHeader(response),
    key: parts[0],
    token: parts[1],
    expiresAt: Date.now() + Math.max(60000, ttl - 120000),
  };
}

async function getBingSession(force = false) {
  if (!force && bingSession && Date.now() < bingSession.expiresAt) return bingSession;
  if (bingSessionRefresh) return bingSessionRefresh;
  bingSessionRefresh = loadBingSession()
    .then((session) => {
      bingSession = session;
      return session;
    })
    .finally(() => {
      bingSessionRefresh = null;
    });
  return bingSessionRefresh;
}

async function requestTranslation(text) {
  let session = await getBingSession();
  for (let attempt = 0; attempt < 2; attempt++) {
    const body = new URLSearchParams({
      fromLang: 'en',
      to: 'uk',
      text,
      token: session.token,
      key: session.key,
    });
    const response = await fetch(
      `https://www.bing.com/ttranslatev3?isVertical=1&&IG=${encodeURIComponent(session.ig)}&IID=translator.5028.1`,
      {
        method: 'POST',
        headers: {
          'User-Agent': BING_UA,
          'Content-Type': 'application/x-www-form-urlencoded',
          'Referer': BING_HOME,
          'Cookie': session.cookies,
        },
        body,
      },
    );
    if ((response.status === 401 || response.status === 403 || response.status === 429) && attempt === 0) {
      session = await getBingSession(true);
      continue;
    }
    if (!response.ok) throw new Error(`HTTP ${response.status}`);
    const json = await response.json();
    const translated = json?.[0]?.translations?.[0]?.text;
    if (typeof translated !== 'string') throw new Error('Unexpected response');
    if (translated.trim() === '') throw new Error('Empty translation');
    return translated;
  }
  throw new Error('Bing session failed');
}

async function translateBatch(texts) {
  if (texts.length === 0) return [];
  const joined = texts.join(SEP);
  const raw = await requestTranslation(joined);
  const parts = raw.split(SEP);
  if (parts.length !== texts.length) {
    throw new Error(`Separator mismatch: sent ${texts.length}, got ${parts.length}`);
  }
  return parts.map((part) => part.trim());
}

function makeBatches(items) {
  const batches = [];
  let current = [];
  let length = 0;
  for (const item of items) {
    const size = item.template.length;
    if (current.length > 0 && (current.length >= 15 || length + size > 2500)) {
      batches.push(current);
      current = [];
      length = 0;
    }
    current.push(item);
    length += size;
  }
  if (current.length > 0) batches.push(current);
  return batches;
}

function retryDelay(error, attempt) {
  const base = /429|rate/i.test(String(error)) ? 2000 : 600;
  return Math.min(10000, base * Math.pow(2, attempt)) + Math.floor(Math.random() * 400);
}

async function translateOne(template) {
  let lastError = null;
  for (let attempt = 0; attempt < 4; attempt++) {
    try {
      const result = await requestTranslation(template);
      return result.trim();
    } catch (error) {
      lastError = error;
      await sleep(retryDelay(error, attempt));
    }
  }
  throw lastError;
}

async function processBatch(batch) {
  const texts = batch.map((item) => item.template);
  if (process.env.LN_DEBUG_BATCH) {
    fs.writeFileSync(path.join(root, 'translation-batch-debug.json'), JSON.stringify({ texts, joined: texts.join(SEP) }, null, 2), 'utf8');
  }

  let results = null;
  let lastError = null;
  for (let attempt = 0; attempt < 3; attempt++) {
    try {
      results = await translateBatch(texts);
      break;
    } catch (error) {
      lastError = error;
      await sleep(retryDelay(error, attempt));
    }
  }

  if (results) {
    for (let i = 0; i < batch.length; i++) {
      cache.templates[batch[i].template] = results[i];
    }
    return;
  }

  // A single odd string can poison a batch. Retry one by one so the rest of
  // the work still completes; record only the strings that really failed.
  for (const item of batch) {
    try {
      cache.templates[item.template] = await translateOne(item.template);
    } catch (error) {
      report.failures.push({ template: item.template, error: String(error) });
      console.log(`FAILED: ${item.template.slice(0, 100)} [${error}]`);
    }
  }
}

const pending = templateList.filter((item) => !cache.templates[item.template]);
const batches = makeBatches(pending);
console.log(`Batches to translate: ${batches.length}`);
if (dryRun) {
  console.log(`Pending templates: ${pending.length}`);
  console.log(pending.slice(0, 20).map((item) => `${item.source} => ${item.template}`).join('\n'));
  process.exit(0);
}

let nextBatch = 0;
let completedBatches = 0;
let cacheDirty = false;
let lastCacheSave = Date.now();

async function worker() {
  while (true) {
    const index = nextBatch++;
    if (index >= batches.length) return;
    const batch = batches[index];
    try {
      await processBatch(batch);
    } catch (error) {
      for (const item of batch) {
        report.failures.push({ template: item.template, error: String(error) });
      }
    }
    completedBatches++;
    cacheDirty = true;
    if (completedBatches % 3 === 0 || Date.now() - lastCacheSave > 12000) {
      writeJson(cachePath, cache);
      lastCacheSave = Date.now();
    }
    if (completedBatches % 5 === 0 || completedBatches === batches.length) {
      console.log(`Batches ${completedBatches}/${batches.length}`);
    }
    await sleep(150);
  }
}

await Promise.all(Array.from({ length: workerCount }, () => worker()));
writeJson(cachePath, cache);
console.log('Template translation finished.');

// -------------------------------------------------------------- assemble ----

function placeholders(text) {
  return [...text.matchAll(/\{[0-9]+\}/g)].map((m) => m[0]).sort().join(',');
}

function tagSignature(text) {
  return [...text.matchAll(/<\/?[a-zA-Z][a-zA-Z0-9]*(?:\s+[^<>]*?)?\/?>/g)].map((m) => m[0]).join('');
}

function newlineCount(text) {
  // A literal \n escape and a real line break both render as a newline.
  return (text.match(/\\n|\r?\n/g) || []).length;
}

function tokenSignature(text) {
  return [...text.matchAll(/\[[^\]\n]+\]/g)].map((m) => m[0]).sort().join(',');
}

function markupSignature(text) {
  return [...text.matchAll(/\(\s*(?:\*|\/)\s*[A-Za-z][^)]*\)/g)].map((m) => m[0]).join('');
}

function stripTokens(text) {
  return text.replace(TOKEN_RE, '');
}

function targetSignature(text) {
  return [...text.matchAll(/Target[A-D]\b/g)].map((m) => m[0]).join('');
}

// Google sometimes translates the tag names in RimWorld 1.7 inline markup
// ((*Name)...(/Name)). Put the source tag names back in source order.
function restoreMarkup(source, translated) {
  const opens = [...source.matchAll(/\(\s*\*\s*[^)]*\)/g)].map((m) => m[0]);
  const closes = [...source.matchAll(/\(\s*\/\s*[^)]*\)/g)].map((m) => m[0]);
  let openIndex = 0;
  let closeIndex = 0;
  let result = translated.replace(/\(\s*\*\s*[^)]*\)/g, () => opens[openIndex++] ?? '');
  result = result.replace(/\(\s*\/\s*[^)]*\)/g, () => closes[closeIndex++] ?? '');
  return result;
}

function restoreInline(inline) {
  if (!inline) return '';
  const source = inline.source;
  if (overrides[source] !== undefined) return overrides[source];

  let translated = cache.templates[inline.template] ?? source;
  if (translated === undefined || translated === null || translated === '') translated = source;

  translated = repairTokens(translated);
  // Restore grammar first. Grammar tokens contain no nested T/V tokens.
  for (const token of inline.grammar) {
    const node = token.node;
    const rendered = `{${node.condition} ? ${restoreInline(node.true)} : ${restoreInline(node.false)}}`;
    translated = translated.split(token.token).join(rendered);
  }
  for (const token of inline.tokens) {
    translated = translated.split(token.token).join(token.value);
  }

  translated = restoreMarkup(source, translated);
  // Google sometimes leaves harmless spaces around tokens. Collapse only
  // spaces that touch punctuation or duplicated spaces introduced by restore.
  translated = translated.replace(/[ \t]{2,}/g, ' ').trim();
  return translated;
}

// Bing occasionally inserts spaces inside section-sign tokens, or drops one
// section sign. Repair those shapes before restoring the original values.
function repairTokens(text) {
  let result = String(text);
  // Bing sometimes inserts extra section signs between adjacent tokens, drops
  // one, or adds whitespace inside a token. Normalize every token-shaped run
  // (with or without surrounding section signs) back to the canonical shape.
  result = result.replace(
    /§*\s*L\s*N\s*([TGV])\s*(\d(?:\s*\d)*)\s*§*/g,
    (match, kind, digits) => `§LN${kind}${digits.replace(/\s+/g, '')}§`,
  );
  return result;
}

function validate(source, translated) {  if (placeholders(source) !== placeholders(translated)) return 'placeholder';
  if (tagSignature(source) !== tagSignature(translated)) return 'tags';
  if (markupSignature(source) !== markupSignature(translated)) return 'markup';
  if (newlineCount(source) !== newlineCount(translated)) return 'newlines';
  if (/^[ \t]/.test(source) !== /^[ \t]/.test(translated)) return 'leading-space';
  if (/[ \t]$/.test(source) !== /[ \t]$/.test(translated)) return 'trailing-space';
  if (tokenSignature(source) !== tokenSignature(translated)) return 'tokens';
  if (targetSignature(source) !== targetSignature(translated)) return 'targets';
  if (translated.includes('§LN')) return 'unrestored-token';
  if (translated.includes('§')) return 'stray-token-marker';
  if (translated.includes('\uFFFD')) return 'replacement-character';
  return null;
}

function keyOverride(unit, lineIndex) {
  const value = keyOverrides[unit.file + '#' + unit.key];
  if (value === undefined) return undefined;
  if (Array.isArray(value)) return value[lineIndex];
  return value;
}

function translatePrepared(prepared, unit, lineIndex) {
  const source = prepared.source;
  if (prepared.kind === 'literal') return source;
  const specific = keyOverride(unit, lineIndex);
  if (specific !== undefined) {
    report.overriddenLines++;
    return specific;
  }
  if (overrides[source] !== undefined) {
    report.overriddenLines++;
    return overrides[source];
  }

  let translated = restoreInline(prepared);
  // Labels are often concatenated ("Enemy of: " + name), so preserve the
  // source's leading/trailing spaces even though Google trims them.
  const lead = (source.match(/^[ \t]+/) || [''])[0];
  const trail = (source.match(/[ \t]+$/) || [''])[0];
  translated = lead + translated.replace(/^[ \t]+/, '').replace(/[ \t]+$/, '') + trail;
  if (translated === source && prepared.kind === 'simple' && /[A-Za-z]/.test(source)) {
    // Google legitimately leaves names and a few tokens alone; only warn,
    // do not replace with a different text.
    report.warnings.push({ source, reason: 'unchanged' });
  }
  const problem = validate(source, translated);
  if (problem) {
    report.failures.push({ source, problem, translated });
    return source;
  }
  if (prepared.kind === 'simple' && cache.simple[source] === undefined) {
    cache.simple[source] = translated;
  }
  if (prepared.kind === 'rule' && cache.rules[source] === undefined) {
    cache.rules[source] = translated;
  }
  report.translatedLines++;
  return translated;
}

const outputUnits = [];
for (const entry of preparedByUnit) {
  const literal = /\.rulePack\.rulesFiles$/.test(entry.unit.key);
  const lines = entry.preparedLines.map((prepared, index) =>
    literal ? prepared.source : polishLine(translatePrepared(prepared, entry.unit, index)),
  );
  outputUnits.push({
    file: entry.unit.file,
    key: entry.unit.key,
    mode: entry.unit.mode,
    lines,
  });
}

writeJson(cachePath, cache);
writeJson(outputPath, { version: 1, units: outputUnits });

report.finishedAt = new Date().toISOString();
report.uniqueTemplates = templateList.length;
report.failures = dedupe(report.failures, (x) => x.source + '|' + x.problem);
report.warnings = dedupe(report.warnings, (x) => x.source + '|' + x.reason);
writeJson(reportPath, report);

console.log(`Translated units: ${outputUnits.length}`);
console.log(`Warnings: ${report.warnings.length}`);
console.log(`Failures: ${report.failures.length}`);
if (report.failures.length > 0) {
  console.log('First failures:');
  for (const failure of report.failures.slice(0, 10)) {
    console.log('  ' + (failure.source || failure.template) + ' [' + (failure.problem || failure.error) + ']');
  }
}
console.log(`Output: ${outputPath}`);

function dedupe(list, keyFn) {
  const seen = new Set();
  const result = [];
  for (const item of list) {
    const key = keyFn(item);
    if (seen.has(key)) continue;
    seen.add(key);
    result.push(item);
  }
  return result;
}
