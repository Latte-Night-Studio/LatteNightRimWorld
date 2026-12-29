# Українська локалізація RimWorld

Повна українська локалізація ванільного RimWorld (Core), створена **з нуля**.

## Структура

```
About/About.xml                        метадані моду
Languages/Ukrainian/
  LanguageInfo.xml                     опис мови
  Keyed/*.xml                          інтерфейс, повідомлення, події
  DefInjected/<DefType>/*.xml          назви/описи предметів, будівель, досліджень тощо
  Strings/                             списки слів, імена
tools/
  extract_source.py                    витягує англійські вихідні рядки з гри
  prepare_batches.py                   розбиває рядки на завдання для перекладу
  validate.py                          перевіряє повноту, XML, плейсхолдери
docs/
  GLOSSARY.md                          глосарій і стиль перекладу
  PROGRESS.md                          прогрес
translation-source/                    (генерується, не комітиться)
```

## Робочий процес

```powershell
# 1. Витягти англійські рядки з установленого RimWorld
python tools/extract_source.py

# 2. Перегенерувати завдання для перекладу
python tools/prepare_batches.py

# 3. Перекласти завдання з translation-source/batches/*.json
#    (див. docs/GLOSSARY.md; жодних запозичень з офіційного українського перекладу)

# 4. Перевірити результат
python tools/validate.py
python tools/validate.py --task keyed-misc-01
```

## Встановлення

Скопіюйте теку проєкту (або зібраний архів) до `RimWorld/Mods`, увімкніть мод
«Українська локалізація RimWorld» і виберіть українську мову в налаштуваннях гри.
