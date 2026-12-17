import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// Curated fixes for visible Core UI strings, keyed by English source text.
// Reads the English value from Core so overrides always match the source.

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const root = path.dirname(scriptDir);
const coreKeyed = 'C:/Program Files (x86)/Steam/steamapps/common/RimWorld/Data/Core/Languages/English/Keyed';
const overridesPath = path.join(scriptDir, 'translation-overrides.json');
const overrides = JSON.parse(fs.readFileSync(overridesPath, 'utf8').replace(/^\uFEFF/, ''));

const ui = [
  ['Alerts.xml', 'ColonistsIdle', '{0} колоністів простоюють'],
  ['Designators.xml', 'DesignatorCutPlants', 'Зрізати рослини'],
  ['Designators.xml', 'CantTameScaria', 'Тварин, заражених скарією, не можна приручати.'],
  ['Dialogs_Various.xml', 'CannotShoot', 'Неможливо стріляти'],
  ['Dialogs_Various.xml', 'LoadingDefs', 'Завантаження дефів'],
  ['Dialogs_Various.xml', 'PermadeathModeSaveSuffix', '(Режим смерті)'],
  ['Dialogs_Various.xml', 'OfficialContent', 'Офіційний контент'],
  ['Dialogs_Various.xml', 'ContentActive', 'Активний'],
  ['Dialogs_Various.xml', 'ChooseNewWanderers', 'Вибрати нових мандрівників'],
  ['Dialogs_Various.xml', 'ShotsBeforeRearm', 'Пострілів до перезаряджання'],
  ['Dialogs_Various.xml', 'ChooseAColor', 'Виберіть колір'],
  ['Dialogs_Various.xml', 'Red', 'Червоний'],
  ['Dialogs_Various.xml', 'Green', 'Зелений'],
  ['Dialogs_Various.xml', 'Blue', 'Синій'],
  ['Dialogs_Various.xml', 'Hue', 'Відтінок'],
  ['Dialogs_Various.xml', 'Saturation', 'Насиченість'],
  ['Dialogs_Various.xml', 'ColorValue', 'Значення'],
  ['Dialogs_Various.xml', 'Darklight', 'Темне світло'],
  ['Dialogs_Various.xml', 'NotDarklight', 'Не темне світло'],
  ['Dialogs_Various.xml', 'TargetSelf', 'себе'],
  ['Enums.xml', 'ContentSource_OfficialModsFolder', 'Офіційна папка модів'],
  ['Enums.xml', 'ContentSource_SteamWorkshop', 'Майстерня Steam'],
  ['FloatMenu.xml', 'IsNotDraftedLower', 'не мобілізований'],
  ['FloatMenu.xml', 'IsIncapableOfShootingLower', '{0_labelShort} не вміє стріляти'],
  ['FloatMenu.xml', 'OrderManThing', 'Керувати: {1_labelShort}'],
  ['FloatMenu.xml', 'CannotManThing', 'Не можна керувати {1_labelShort}'],
  ['FloatMenu.xml', 'MeleeAttack', 'Атака в ближньому бою: {1_labelShort}'],
  ['FloatMenu.xml', 'NoIngredient', 'Немає {0_label}'],
  ['FloatMenu.xml', 'BeingCarriedBy', 'Несе {0_labelShort}'],
  ['FloatMenu.xml', 'TakingToBed', 'Віднести {0_labelShort} до ліжка'],
  ['FloatMenu.xml', 'CannotRescuePawn', 'Не вдається врятувати {PAWN_labelShort}'],
  ['FloatMenu.xml', 'ToDropSupplies', 'Скинути припаси'],
  ['GameplayCommands.xml', 'CommandForbiddenDesc', 'Заборонено: вашим колоністам заборонено взаємодіяти з цим. Клацніть, щоб дозволити.'],
  ['GameplayCommands.xml', 'CommandCancelLoad', 'Скасувати завантаження'],
  ['GameplayCommands.xml', 'CommandLeaveRitual', 'Покинути {RITUAL_label}'],
  ['GameplayCommands.xml', 'CommandReload_NoCharges', 'Не залишилося {CHARGENOUN_plural}.'],
  ['Dialog_StatsReports.xml', 'HealthFactorMaxImpact', 'Максимум: {0}'],
  ['Dialog_StatsReports.xml', 'StatsReport_MeleeDPSExplanation', 'DPS = шкода в ближньому бою × шанс удару в ближньому бою / час перезаряджання в секундах'],
  ['Dialogs_Various.xml', 'MeditationFocusEnabledByTitle', 'має титул: {TITLE} ({FACTION_name}).'],
];

function readKeyed(file) {
  const full = path.join(coreKeyed, file);
  const xml = fs.readFileSync(full, 'utf8');
  const map = new Map();
  const re = /<([A-Za-z_][A-Za-z0-9_.]*)[^>]*>([^<]*)<\/\1>/g;
  let match;
  while ((match = re.exec(xml))) {
    const key = match[1];
    let text = match[2]
      .replace(/&lt;/g, '<')
      .replace(/&gt;/g, '>')
      .replace(/&quot;/g, '"')
      .replace(/&apos;/g, "'")
      .replace(/&amp;/g, '&');
    if (!map.has(key)) map.set(key, []);
    map.get(key).push(text);
  }
  return map;
}

const cache = new Map();
let added = 0;
let missing = 0;
for (const [file, key, uk] of ui) {
  if (!cache.has(file)) cache.set(file, readKeyed(file));
  const values = cache.get(file).get(key);
  if (!values) {
    console.error(`MISSING KEY: ${file} :: ${key}`);
    missing++;
    continue;
  }
  for (const source of values) {
    if (overrides[source] === undefined) added++;
    overrides[source] = uk;
  }
}

fs.writeFileSync(overridesPath, JSON.stringify(overrides, null, 2) + '\n', 'utf8');
console.log(`Added ${added} UI overrides; missing keys: ${missing}; total: ${Object.keys(overrides).length}`);
