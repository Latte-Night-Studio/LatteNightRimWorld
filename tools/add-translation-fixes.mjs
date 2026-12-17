import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// Adds curated translations for strings Google Translate could not preserve:
// token reordering, dropped placeholders and lost paragraph breaks.
// Every source string must exist verbatim in translation-work.json.

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const root = path.dirname(scriptDir);
const work = JSON.parse(fs.readFileSync(path.join(root, 'translation-work.json'), 'utf8').replace(/^\uFEFF/, ''));
const overridesPath = path.join(scriptDir, 'translation-overrides.json');
const overrides = JSON.parse(fs.readFileSync(overridesPath, 'utf8').replace(/^\uFEFF/, ''));

const fixes = [
  [
    String.raw`Hit {Key:TogglePause} to pause or unpause the game.\n\nYou can give orders while paused.\n\nRemember this - if things get hectic, just hit {Key:TogglePause}!`,
    String.raw`Натисніть {Key:TogglePause}, щоб призупинити або відновити гру.\n\nВи можете віддавати накази на паузі.\n\nЗапам’ятайте: якщо все стане напруженим, просто натисніть {Key:TogglePause}!`,
  ],
  [
    String.raw`Screenshot saved as: {0}`,
    String.raw`Знімок екрана збережено як: {0}`,
  ],
  [
    String.raw`{0} only`,
    String.raw`Лише {0}`,
  ],
  [
    String.raw`Effects at level {0}`,
    String.raw`Ефекти на рівні {0}`,
  ],
  [
    String.raw`War broke out in [PAWN_nameDef]'s home when [PAWN_pronoun] was a baby. [PAWN_possessive] parents fled with [PAWN_objective], seeking safety wherever they could find it. [PAWN_nameDef]'s earliest memories are of being taught how to defend [PAWN_objective]self.\n\nThe violence and destruction [PAWN_pronoun] witnessed left [PAWN_objective] scarred for life.`,
    String.raw`Війна спалахнула в домі [PAWN_nameDef], коли [PAWN_pronoun] був немовлям. Батьки [PAWN_possessive] втекли з [PAWN_objective], шукаючи безпечного місця, де тільки могли його знайти. Найперші спогади [PAWN_nameDef] пов’язані з тим, як його вчили захищати [PAWN_objective]саме.\n\nНасильство й руйнування, свідком яких став [PAWN_pronoun], назавжди залишили [PAWN_objective] зі шрамами.`,
  ],
  [
    String.raw`[PAWN_nameDef] decided to leave the oppressive dictatorship where [PAWN_pronoun] lived. [PAWN_possessive] defection was not well-received, and agents were sent after [PAWN_objective].\n\n[PAWN_pronoun] spent years on the run. Since [PAWN_pronoun] could trust no doctor, [PAWN_pronoun] treated [PAWN_possessive] own wounds. The ordeal made [PAWN_objective] bitter and untrusting.`,
    String.raw`[PAWN_nameDef] вирішив покинути гнітючу диктатуру, у якій жив [PAWN_pronoun]. [PAWN_possessive] втеча не була сприйнята добре, і за [PAWN_objective] відправили агентів.\n\n[PAWN_pronoun] провів роки в бігах. Оскільки [PAWN_pronoun] не міг довіряти жодному лікарю, [PAWN_pronoun] сам лікував [PAWN_possessive] рани. Випробування зробили [PAWN_objective] гірким і недовірливим.`,
  ],
  [
    String.raw`From [PAWN_possessive] youth, [PAWN_nameDef] developed connections in the underworld. There [PAWN_pronoun] trained in melee combat and became a trusted underworld advisor.\n\nAfter participating in a failed rebellion, [PAWN_pronoun] fled [PAWN_possessive] homeworld to travel with a pirate band.`,
    String.raw`У [PAWN_possessive] юності [PAWN_nameDef] завів зв’язки в підпіллі. Там [PAWN_pronoun] тренувався в ближньому бою й став довіреним радником підпілля.\n\nПісля участі в невдалому повстанні [PAWN_pronoun] утік із [PAWN_possessive] рідного світу, щоб мандрувати з піратською бандою.`,
  ],
  [
    String.raw`[PAWN_nameDef] spent many years as an investigative reporter. [PAWN_pronoun] was notorious for making chaotic reports from exotic locations.\n\nAlthough seen as a lightweight by [PAWN_possessive] critics, [PAWN_pronoun] managed to break several high-profile stories after lengthy investigations.`,
    String.raw`[PAWN_nameDef] багато років працював журналістом-розслідувачем. [PAWN_pronoun] був відомий хаотичними репортажами з екзотичних місць.\n\nХоча критики [PAWN_possessive] вважали [PAWN_pronoun] легковажним, після тривалих розслідувань він зумів розкрити кілька гучних історій.`,
  ],
  [
    String.raw`[PAWN_nameDef] tried [PAWN_possessive] hand at various jobs, including building space rabbit cages and working at a mutant wheat research project. Finally, [PAWN_pronoun] found [PAWN_possessive] true calling as a spacecraft salesman. Specializing in recreational spacecraft, [PAWN_possessive] smooth talk and charming nature served [PAWN_objective] well.`,
    String.raw`[PAWN_nameDef] пробував [PAWN_possessive] сили на різних роботах: будував клітки для космічних кроликів і працював над дослідницьким проєктом мутантної пшениці. Зрештою [PAWN_pronoun] знайшов [PAWN_possessive] справжнє покликання — продавати космічні апарати. Спеціалізуючись на розважальних космічних кораблях, [PAWN_possessive] вміння говорити й чарівність добре послужили [PAWN_objective].`,
  ],
  [
    String.raw`[PAWN_nameDef] was born into a famously skilled family of bodyguards. [PAWN_possessive] mothers Elena and Victoria forced [PAWN_objective] into many dangerous situations, training [PAWN_objective] to put [PAWN_possessive] client's well-being over [PAWN_possessive] own.\n\n[PAWN_nameDef] was taught about many herbs and natural poisons to help [PAWN_objective] prevent clients from being poisoned.`,
    String.raw`[PAWN_nameDef] народився в родині відомих охоронців. [PAWN_possessive] матері Олена та Вікторія змушували [PAWN_objective] потрапляти в небезпечні ситуації, навчаючи [PAWN_objective] ставити добробут [PAWN_possessive] клієнта вище за [PAWN_possessive] власний.\n\n[PAWN_nameDef] вивчав багато трав і природних отрут, щоб допомагати [PAWN_objective] не дати клієнтам отруїтися.`,
  ],
  [
    String.raw`Abandoned by [PAWN_possessive] parents, [PAWN_nameDef] learned how to survive by [PAWN_objective]self before [PAWN_pronoun] was ten years old.`,
    String.raw`Покинутий [PAWN_possessive] батьками, [PAWN_nameDef] навчився виживати [PAWN_objective] самотужки ще до того, як [PAWN_pronoun] виповнилося десять років.`,
  ],
  [
    String.raw`Born with a special mark on [PAWN_possessive] neck, [PAWN_nameDef]'s tribe chose to sacrifice [PAWN_objective] in a blood ritual. They left [PAWN_objective] in the forest to die. A pack of arctic wolves found and adopted [PAWN_objective].\n\nOver time, [PAWN_pronoun] learned to make tools to hunt with the pack.`,
    String.raw`Плем’я [PAWN_nameDef], яке народилося з особливою міткою на [PAWN_possessive] шиї, вирішило принести [PAWN_objective] в жертву в кривавому ритуалі. Вони залишили [PAWN_objective] у лісі помирати. Зграя арктичних вовків знайшла [PAWN_objective] й прийняла до себе.\n\nЗ часом [PAWN_pronoun] навчився виготовляти знаряддя для полювання разом зі зграєю.`,
  ],
  // Visible Core UI strings that machine translation left in English or broke.
  [String.raw`Mod`, String.raw`Мод`],
  [String.raw`Save and quit to OS`, String.raw`Зберегти й вийти з гри`],
  [String.raw`Generating translation report`, String.raw`Створення звіту про переклад`],
  [String.raw`Update translations files (TKey's)`, String.raw`Оновити файли перекладів (TKey)`],
  [String.raw`Dev quicktest`, String.raw`Швидкий тест розробника`],
  [String.raw`Fiction primer`, String.raw`Підручник з художньої літератури`],
  [String.raw`Ludeon blog`, String.raw`Блог Ludeon`],
  [String.raw`Subreddit`, String.raw`Сабреддіт`],
  [String.raw`Tynan's X`, String.raw`X Тайана`],
  [String.raw`Design`, String.raw`Дизайн`],
  [String.raw`Engineering`, String.raw`Інженерія`],
  [String.raw`Audio`, String.raw`Аудіо`],
  [String.raw`Art`, String.raw`Мистецтво`],
  [String.raw`{0}\n\nThe faction {1_nameDef} currently belongs to.\n\nClick to view faction.`, String.raw`{0}\n\nФракція, до якої належить {1_nameDef}.\n\nКлацніть, щоб переглянути фракцію.`],
  [String.raw`These colonists are in a very poor mood and may have a major mental break at any time:\n{0}`, String.raw`Ці колоністи перебувають у дуже поганому настрої та можуть мати серйозний психічний зрив у будь-який момент:\n{0}`],
  [String.raw`You have a prisoner, but no colonist has the Warden work type.\n\nAssign a colonist the Warden work type.`, String.raw`У вас є в’язень, але жоден колоніст не має типу роботи «Наглядач».\n\nПризначте колоністу тип роботи «Наглядач».`],
  [String.raw`You have no medicine left in storage.\n\nBuy more medicine from traders.`, String.raw`У вас не залишилося ліків у сховищі.\n\nКупуйте більше ліків у торговців.`],
  [String.raw`These colonists are incapacitated on the ground:\n{0}\n\nSend another colonist to rescue them and carry them back to bed.\n\n(To rescue, select another colonist, then press the left trigger button on the victim and select Rescue.)`, String.raw`Ці колоністи недієздатні на землі:\n{0}\n\nВідправте іншого колоніста, щоб урятувати їх і віднести назад до ліжка.\n\n(Щоб урятувати, виберіть іншого колоніста, потім натисніть ліву кнопку тригера на постраждалому й виберіть «Порятунок».)`],
  [String.raw`Respect system display scaling`, String.raw`Враховувати масштабування системи`],
  [String.raw`Disabled by {0} backstory`, String.raw`Вимкнено через передісторію {0}`],
  [String.raw`Disabled by {0} trait`, String.raw`Вимкнено через рису {0}`],
];

const sources = new Set();
for (const unit of work.units) for (const line of unit.lines) sources.add(line);

let added = 0;
for (const [source, target] of fixes) {
  if (!sources.has(source)) {
    console.error('SOURCE NOT FOUND: ' + source.slice(0, 100));
    process.exitCode = 1;
    continue;
  }
  if (!overrides[source]) added++;
  overrides[source] = target;
}

fs.writeFileSync(overridesPath, JSON.stringify(overrides, null, 2) + '\n', 'utf8');
console.log(`Added ${added} curated failures; overrides: ${Object.keys(overrides).length}`);
