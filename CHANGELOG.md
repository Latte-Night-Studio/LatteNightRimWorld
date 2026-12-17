# Changelog

## 1.0.0 — 2026-12-14

- Ported **Latte Night Starter** from RimWorld Alpha 4 to **RimWorld 1.7.5028** (.NET 10 / Waylith).
- Replaced the old external storey files (`Saves\LN_Floors\<chain>\f<level>.rim`) with **real pocket maps stored inside the save**. Each storey map carries an `LN_MultiFloorMapComponent` with its chain id and level; stairs carry the same pair.
- Storeys are found by scanning `Find.Maps`, so save/load, level 2+ and returning to an existing storey work without file names or external state.
- The storey generator creates a `PocketMapParent` and copies terrain, foundations, paint, roofs, walls, doors and natural rock from the lower map in `extraInitBeforeContentGen`. Furniture, items, plants and pawns are not copied.
- Added `LN_StoreyMapGenerator` (one no-op gen step) and `LN_StoreyBiome` (no wild plants, animals or extra gen steps) for upper storeys.
- Rebuilt all defs for the 1.7 schema: `constructEffect`, `<researchPrerequisites><li>...</li></researchPrerequisites>`, modern designation categories and parent defs.
- Rebuilt the **entire Ukrainian localization from scratch** for 1.7:
  - all Core Keyed strings;
  - Core DefInjected labels and descriptions, using the English `<!-- EN: ... -->` comments as the source;
  - all mod content, including the new storey commands and inspect strings.
- The language folder is `Languages/uk-UA` and appears as **Українська (Latte Night)**. The official Ukrainian values are not reused.
- Updated `About/About.xml` for 1.7: `packageId`, `modVersion`, `supportedVersions` and the new repository URL.
- Added the 1.7 build, packaging, install and validation pipeline, plus the translation extraction/translation/emission scripts.
- Validated save/load persistence for two stacked storeys: 3 maps (surface + 2 pocket maps), both chain ids and levels, stairs and pawn positions survived a full save and load.
- Moved development to `https://github.com/Latte-Night-Studio/LatteNightRimWorld`. The Alpha 4 line is frozen at 0.3.1 and archived.

## 0.3.1 — 2026-12-08

- Fixed UI text overflow in the research list: shortened the `NutrientResynthesis` label to «Ресинтез поживи» and the mod research label to «Багатоповерховість».
- Fixed English text in research-complete letters: added explicit `descriptionDiscovered` translations for all Core and mod research projects.
- Fixed English race names in generated meat labels: added explicit Ukrainian labels and descriptions for human/animal meat and corpses (`MeatDefs.xml`).
- Fixed English labels on generated blueprint and frame defs: added explicit Ukrainian labels and frame descriptions for every Core and mod buildable (`GeneratedBuildables.xml`).
- `tools/build-translation-source.ps1` now emits `descriptionDiscovered` keys automatically; the translation validator checks the new generated-def files.

## 0.3.0 — 2026-12-07

- Added **true multi-storey stairs** (`LN_Stairs`). Each storey is a separate map, not a fake floor or terrain overlay. The feature is experimental; keep backups of important saves.
- Added up/down commands that move every free colonist within 8 cells of the stairs.
- A new storey is created from the current map: terrain, roofs, walls and doors are kept; furniture, items, plants and pawns stay below.
- Storeys are saved to `Saves\LN_Floors\<chain>\f<level>.rim` with a `meta.txt` journal and survive save/load and game restarts. A normal save made on an upper storey remembers its chain and level, so loading it restores the correct storey context.
- Added the **Multi-storey construction** research and Ukrainian/English names, descriptions and command strings.
- Added the compiled `Assemblies/LatteNightStarter.dll` and `tools/build.ps1`.
- Added stairs, command icons and an updated `About/Preview.png`.

## 0.2.1 — 2026-12-04

- Fixed the Royal bed and Blasting charge failing to load with `Failed to find inheritance parent named LN_BuildingBase`.
- Alpha 4 resolves `Name`/`ParentName` only within a single XML file, so the ported examples now use a file-local base def (`LN_ExampleBuildingBase`).
- `tools/validate-mod.ps1` now rejects `ParentName` references that point to a different XML file.

## 0.2.0 — 2026-12-04

- Added a full Ukrainian localization (`Languages/uk-UA`): interface, Core defs, and this mod's content.
- Added the **Royal bed** building, ported from the vanilla RoyalBed example (`LN_RoyalBed`).
- Added the **Blasting charge** building and the **Blasting charges** research, ported from the vanilla BlastingCharges example (`LN_BlastingCharge`, `LN_BlastingCharges`).
- Added a translation glossary and validation/extraction tooling under `tools/`.
- Updated `About/Preview.png` for the Ukrainian edition.

## 0.1.0 — 2026-12-02

- Initial foundation for RimWorld Alpha 4 (0.4.460).
- Added the **Studio banner** decorative building.
- Added the **Studio craftsmanship** research project.
- Added placeholder textures and an `About/Preview.png`.
- Added en-US language injection.
- Added packaging and local install scripts.
