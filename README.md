# Latte Night Starter

Стартовий мод для **RimWorld 1.7 (1.7.5028)** зі справжніми багатоповерховими будівлями та повною українською локалізацією.

- **Мод:** Latte Night Starter
- **Папка:** `LatteNightStarter`
- **packageId:** `LatteNightStudio.LatteNightStarter`
- **Автор:** Latte Night Studio
- **Репозиторій:** https://github.com/Latte-Night-Studio/LatteNightRimWorld

## Що це

Невеликий, але повністю робочий каркас моду: приклад будівлі, дослідження, текстури, C#-реалізація поверхів, повний український переклад, скрипти збірки та перевірки. Його можна використовувати як основу для власного моду або як готовий демонстраційний контент.

Мод не замінює ванільні дефи й не залежить від інших модів. Усі власні дефи мають префікс `LN_`.

## Можливості

- **Справжні багатоповерхові сходи** (`LN_Stairs`) — кожен поверх є окремою картою-кишенею, яка зберігається разом із колонією.
- **Багатоповерхове будівництво** — дослідження, яке відкриває сходи.
- **Студійний банер** — декоративна будівля 1×1.
- **Студійне ремесло** — дослідження банера.
- **Королівське ліжко** — приклад RoyalBed, перенесений під іменем `LN_RoyalBed`.
- **Підривний заряд** — приклад BlastingCharges, перенесений під іменем `LN_BlastingCharge`.
- **Підривні заряди** — дослідження, яке відкриває заряд.
- **Повна українська локалізація** для інтерфейсу, дефів Core і всього контенту мода.

## Справжні поверхи

1. Дослідіть **Багатоповерхове будівництво** і поставте **багатоповерхові сходи** всередині будівлі.
2. Виберіть сходи. У нижній панелі з'являться команди **«Піднятися на поверх вище»** і, на верхніх поверхах, **«Спуститися на поверх нижче»**.
3. Наказ переміщує всіх вільних колоністів у радіусі 8 клітинок від сходів. Решта залишається на своєму поверсі.
4. Перший підйом створює новий поверх. Він копіює з нижньої карти місцевість, фундаменти, фарбу, дахи, стіни, двері та природний камінь. Меблі, предмети, рослини й істоти не копіюються.
5. Кожен поверх — це окрема карта-кишеня (`PocketMapParent`) усередині збереження. Після завантаження сходи знаходять свій поверх за ланцюгом і номером, а не за іменами файлів.
6. Сходи, побудовані на верхньому поверсі, автоматично приєднуються до ланцюга цього поверху. Можна будувати скільки завгодно поверхів вище.

Важливо:

- Багатоповерховість експериментальна. Перед важливою грою зробіть резервну копію збереження.
- Верхній поверх копіює всю площу нижньої карти, а не лише кімнату навколо сходів. Це зроблено навмисно: так поверх завжди має коректні межі, дахи та несучі стіни.
- Не видаляйте карту-кишеню через dev-інструменти, якщо на ній є колоністи.
- Збереження Alpha 4 несумісні з 1.7: старі поверхи зберігалися в окремих файлах `Saves/LN_Floors`, а нові — всередині збереження.

## Українська локалізація

Папка `Languages/uk-UA` перекладає:

- усі рядки інтерфейсу Core (`Keyed/*.xml`);
- назви й описи дефів Core (`DefInjected/<DefType>/*.xml`);
- контент цього моду та перенесених прикладів.

Переклад створено з нуля з англійського джерела. Англійські рядки Core беруться з `Data/Core/Languages/English/Keyed`, а англійські коментарі до дефів — з офіційного українського мовного пакета. Значення офіційного перекладу не використовуються: лише структура ключів і англійські коментарі `<!-- EN: ... -->`.

Мова має назву **Українська (Latte Night)**, щоб не плутати її з офіційним українським пакетом, якщо він теж установлений.

Увімкнення:

1. `Options` → `Language` → виберіть **Українська (Latte Night)**.
2. Перезапустіть гру, якщо мова не застосувалася одразу.

Конвеєр перекладу:

```powershell
# 1. Витягти англійське джерело (потрібен розпакований офіційний український пакет)
powershell -ExecutionPolicy Bypass -File tools/build-translation-source.ps1 `
  -OfficialTarDir "C:\path\to\uk_official"

# 2. Перекласти (кеш дозволяє продовжити після переривання)
node tools/translate.mjs

# 3. Зібрати Languages/uk-UA
node tools/emit-translation.mjs

# 4. Перевірити ключі, плейсхолдери, теги й російські літери
powershell -ExecutionPolicy Bypass -File tools/validate-translation.ps1

# 5. Переглянути рядки, що лишилися англійськими (необов'язково)
node tools/translation-qa.mjs --all
```

Керовані виправлення для складних рядків лежать у `tools/translation-overrides.json` (за англійським текстом) і `tools/translation-key-overrides.json` (за конкретним ключем, зокрема для коротких позначень). Їх застосовує і перекладач, і `emit-translation.mjs`.

Правила стилю й глосарій: `docs/uk-translation-glossary.md`.

## Встановлення

1. Завантажте останній zip зі сторінки [Releases](https://github.com/Latte-Night-Studio/LatteNightRimWorld/releases).
2. Розпакуйте його в папку `Mods` гри:
   `C:\Program Files (x86)\Steam\steamapps\common\RimWorld\Mods\`
   Після розпакування має бути `Mods\LatteNightStarter\About\About.xml`.
3. Запустіть гру → `Options` → `Mods` → увімкніть **Latte Night Starter**.
4. Виберіть українську мову в `Options` → `Language`.

Локальне встановлення з репозиторію:

```powershell
powershell -ExecutionPolicy Bypass -File tools/build.ps1
powershell -ExecutionPolicy Bypass -File tools/package.ps1
powershell -ExecutionPolicy Bypass -File tools/install.ps1 -Enable
```

Скрипт `install.ps1` сам шукає Steam-бібліотеку; шлях можна передати вручну:

```powershell
powershell -ExecutionPolicy Bypass -File tools/install.ps1 `
  -RimWorldPath "D:\Steam\steamapps\common\RimWorld" -Enable
```

## Збірка з джерел

Потрібні:

- RimWorld 1.7.5028 або новіший;
- .NET 10 SDK;
- PowerShell 5.1 або новіший.

```powershell
powershell -ExecutionPolicy Bypass -File tools/build.ps1
```

Скрипт компілює `Source/LatteNightStarter/LatteNightStarter.csproj` у `Assemblies/LatteNightStarter.dll`. Проєкт посилається на `Assembly-CSharp.dll`, `RimWorld.dll`, `Waylith.dll` та `UnityStubs.dll` з кореня гри.

Перевірки:

```powershell
powershell -ExecutionPolicy Bypass -File tools/validate-mod.ps1
powershell -ExecutionPolicy Bypass -File tools/validate-translation.ps1
```

Пакування:

```powershell
powershell -ExecutionPolicy Bypass -File tools/package.ps1 -Version 1.0.0
```

Результат: `dist/LatteNightStarter-v1.0.0.zip` з папкою `LatteNightStarter/` всередині.

Публікація на GitHub (потрібен токен у `GITHUB_TOKEN` або збережений git credential для github.com):

```powershell
powershell -ExecutionPolicy Bypass -File tools/publish-release.ps1 -Version 1.0.0
```

## Структура

```
About/
  About.xml                 # назва, автор, packageId, supportedVersions
  Preview.png               # прев'ю в списку модів
Defs/
  BiomeDefs/                # LN_StoreyBiome
  MapGeneration/            # LN_StoreyMapGenerator
  ResearchProjectDefs/      # дослідження
  ThingDefs/                # будівлі
Textures/
  Things/Building/          # текстури будівель
  UI/Commands/              # іконки команд сходів
Languages/
  English/                  # англійські Keyed/DefInjected для моду
  uk-UA/                    # повна українська локалізація
Source/
  LatteNightStarter/        # C#-реалізація поверхів
Assemblies/                 # LatteNightStarter.dll
docs/
  uk-translation-glossary.md
tools/
  build.ps1
  package.ps1
  install.ps1
  validate-mod.ps1
  validate-translation.ps1
  build-translation-source.ps1
  translate.mjs
  emit-translation.mjs
  translation-qa.mjs
  translation-overrides.json
  translation-key-overrides.json
  publish-release.ps1
```

## C# і сумісність

Реалізація лежить у `Source/LatteNightStarter/LN_MultiFloor.cs`:

- `Building_LN_Stairs` зберігає `chainId` і `level` через `Scribe_Values`;
- `LN_MultiFloorMapComponent` позначає карту-кишеню як поверх;
- `LN_MultiFloor.TryTravel` створює або знаходить потрібну карту й переносить колоністів через `SkipUtility.SkipTo`;
- `LN_StoreyMapGenerator` має один порожній `GenStep`; копіювання виконується в `extraInitBeforeContentGen`, коли карта вже має компоненти;
- `LN_StoreyBiome` не spawnить дику природу на верхньому поверсі.

Мод розрахований на **RimWorld 1.7** і не підтримує Alpha 4. Стара лінія Alpha 4 закінчилася версією 0.3.1 і збережена в архіві.

## Автори та подяки

- **Latte Night Studio** — код, текстури банера, український переклад.
- **Ludeon Studios** — RimWorld, ванільні приклади RoyalBed і BlastingCharges, текстура Royal bed.
- **Tynan Sylvester** — оригінальні англійські тексти.

Переклад створено з англійського джерела за допомогою власного конвеєра машинного перекладу з подальшим редагуванням.

## Ліцензія

Файл `LICENSE` навмисно не додано: оберіть ліцензію самостійно перед публікацією.
