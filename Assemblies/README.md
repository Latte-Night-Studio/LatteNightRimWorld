# Assemblies

`LatteNightStarter.dll` contains the 1.7 multi-storey implementation:
`Building_LN_Stairs`, `LN_MultiFloorMapComponent`, `LN_MultiFloor` and
`GenStep_LN_Empty`.

Build it from the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File tools/build.ps1
```

RimWorld 1.7 runs on .NET 10 (Waylith). The SDK-style project references
`Assembly-CSharp.dll`, `RimWorld.dll`, `Waylith.dll` and `UnityStubs.dll` from
the game root. The compiled DLL is copied here and is included in release
packages. Point a def at a custom class with:

```xml
<thingClass>LatteNightStarter.Building_LN_Stairs</thingClass>
```

Do not ship `.pdb`, `.xml` or `.deps.json` files.
