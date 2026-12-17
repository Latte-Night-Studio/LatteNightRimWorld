# Ukrainian translation guide — RimWorld 1.7

## Style rules

- Natural, concise Ukrainian. Avoid calques and Russianisms.
- UI labels: sentence case, no trailing period. Example: `Save` → `Зберегти`.
- Descriptions and help text: full sentences with a period.
- Thoughts are first-person. Prefer gender-neutral wording:
  - Good: `Мені хочеться їсти`, `Я відчуваю голод`.
  - Avoid: `Я голодний` / `Я голодна` unless the source is explicitly gendered.
- Address the player as `ви` in tutorials/help; use impersonal phrasing in tooltips.
- Preserve placeholders and markup exactly: `{0}`, `{1}`, `{2}`, `\n`, `<b>...</b>`, `<i>...</i>`, `<color=...>...</color>`.
- Preserve rule-pack syntax: `[PAWN_nameDef]` references, `symbol->` prefixes and `{TOKEN_gender ? ... : ...}` expressions. Translate only the text inside the branches.
- Keep numbers, units (`kg`, `°C`), formulas, def names and file paths unchanged.
- Do not translate real names (Tynan Sylvester, Ludeon Studios), the mod name, or the studio name.
- Use Ukrainian punctuation: «» for quotes, — for dashes, ’ for the apostrophe.
- Do not add, remove or reorder XML elements. Translate only the text inside them.

## Glossary

| English | Ukrainian | Notes |
|---|---|---|
| colony | колонія | |
| colonist | колоніст | |
| settler | поселенець | |
| pawn / character | персонаж | `пішак` only in technical contexts |
| faction | фракція | |
| tribe | плем'я | |
| tribal | племінний | |
| outlander | чужинець | |
| pirate | пірат | |
| raider | рейдер | |
| mechanoid | механоїд | |
| animal | тварина | |
| predator | хижак | |
| manhunter pack | скажена зграя | |
| work | робота | |
| job | завдання | |
| bill | замовлення | production bill |
| power | енергія | for the resource; a device's on/off state is `живлення` |
| power supply | живлення | |
| blueprint | креслення | |
| frame | каркас | building under construction |
| draft / undraft | мобілізувати / демобілізувати | |
| stockpile | склад | |
| dumping stockpile | звалище | |
| zone | зона | |
| growing zone | зона вирощування | |
| home region | домашній регіон | |
| room | кімната | |
| roof | дах | |
| wall | стіна | |
| door | двері | |
| floor | підлога | |
| storey | поверх | |
| multi-storey | багатоповерховий | |
| upper storey | верхній поверх | |
| lower storey | нижній поверх | |
| stairs | сходи | |
| pocket map | карта-кишеня | technical map type |
| terrain | місцевість | |
| map | карта | |
| world | світ | |
| caravan | караван | |
| trade | торгівля | |
| trader | торговець | |
| silver | срібло | |
| metal / steel | метал / сталь | 1.7 uses `Steel` as a stuff category |
| wood | дерево | |
| stone blocks | кам'яні блоки | |
| rock debris | кам'яні уламки | |
| slag | шлак | |
| components | компоненти | |
| medicine | ліки | |
| herbal medicine | трав'яні ліки | |
| apparel | одяг | |
| weapon | зброя | |
| gun | вогнепальна зброя | |
| melee weapon | холодна зброя | |
| turret | турель | |
| trap | пастка | |
| explosive | вибухівка | |
| blasting charge | підривний заряд | |
| research | дослідження | |
| technology | технологія | |
| health | здоров'я | |
| injury | поранення | |
| bleeding | кровотеча | |
| infection | інфекція | |
| immunity | імунітет | |
| mood | настрій | |
| mental break | нервовий зрив | |
| needs | потреби | |
| food | їжа | |
| meal | страва | |
| raw food | сира їжа | |
| nutrition | поживність | |
| rest | відпочинок | |
| comfort | комфорт | |
| beauty | краса | |
| cleanliness | чистота | |
| temperature | температура | |
| power | енергія | |
| battery | акумулятор | |
| conduit | провід | |
| solar panel | сонячна панель | |
| wind turbine | вітряк | |
| geothermal generator | геотермальний генератор | |
| prison | в'язниця | |
| prisoner | в'язень | |
| slave | раб | |
| doctor | лікар | |
| patient | пацієнт | |
| surgery | операція | |
| taming | приручення | |
| training | дресирування | |
| hunting | полювання | |
| butchering | оброблення туші | |
| mining | видобуток | |
| construction | будівництво | |
| crafting | ремесло | |
| cooking | кулінарія | |
| plants | рослини | |
| growing | вирощування | |
| harvesting | збирання врожаю | |
| sowing | посів | |
| storyteller | оповідач | |
| difficulty | складність | |
| scenario | сценарій | |
| incident | подія | |
| raid | набіг | |
| siege | облога | |
| solar flare | сонячний спалах | |
| eclipse | затемнення | |
| toxic fallout | токсичні опади | |
| cold snap | похолодання | |
| heat wave | спека | |
| blight | гниль | |
| psychic drone | психічний гул | |
| ship | корабель | |
| victory | перемога | |
| defeat | поразка | |

## UI verbs

| English | Ukrainian |
|---|---|
| Save | Зберегти |
| Load | Завантажити |
| Options | Налаштування |
| Mods | Моди |
| Credits | Автори |
| New Colony | Нова колонія |
| Back to Game | Повернутися до гри |
| Quit to Main Menu | Вийти в головне меню |
| Quit to OS | Вийти з гри |
| Start | Почати |
| Next | Далі |
| Back | Назад |
| Cancel | Скасувати |
| Confirm | Підтвердити |
| Yes | Так |
| No | Ні |
| Randomize | Випадково |
| Male | Чоловіча |
| Female | Жіноча |
| Age | Вік |
| Skills | Навички |
| Traits | Риси |
| Backstory | Біографія |
| Childhood | Дитинство |
| Adulthood | Доросле життя |
| Work | Робота |
| Assign | Призначити |
| Overview | Огляд |
| Architect | Архітектор |
| Orders | Накази |
| Schedule | Розклад |
| Assignments | Призначення |
| Research | Дослідження |
| World | Світ |
| Menu | Меню |

## Notes for translators

- RimWorld 1.7 has grammatical gender metadata in rule packs. Use `{TOKEN_gender ? ... : ...}` when the source does, and keep the condition token unchanged.
- Prefer gender-neutral wording in ordinary descriptions when the source allows it: «Мені хочеться їсти», «Я відчуваю голод».
- Keep the original meaning and tone. Do not add jokes or explanations.
- If a term is not in the glossary, choose a consistent Ukrainian equivalent and record it in this file.
- Validate each output file as XML before finishing.
- The mod's translation lives in `Languages/uk-UA`. Do not merge it into the official Ukrainian pack: duplicate keyed keys and different folder names can conflict.
