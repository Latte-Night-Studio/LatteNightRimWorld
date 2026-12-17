[CmdletBinding()]
param(
    [string]$RimWorldPath
)

# Builds Source/LatteNightStarter into Assemblies/LatteNightStarter.dll.
# RimWorld 1.7 runs on .NET 10 (Waylith); the SDK-style csproj targets the
# assemblies shipped in the game root.

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
$Project = Join-Path $Root "Source\LatteNightStarter\LatteNightStarter.csproj"
$OutDir = Join-Path $Root "Assemblies"
$OutDll = Join-Path $OutDir "LatteNightStarter.dll"

function Find-RimWorld {
    $candidates = @(
        "C:\Program Files (x86)\Steam\steamapps\common\RimWorld",
        "C:\Program Files\Steam\steamapps\common\RimWorld",
        "D:\Steam\steamapps\common\RimWorld",
        "D:\SteamLibrary\steamapps\common\RimWorld",
        "E:\SteamLibrary\steamapps\common\RimWorld"
    )
    foreach ($candidate in $candidates) {
        if (Test-Path (Join-Path $candidate "RimWorld.exe")) { return $candidate }
    }
    return $null
}

function Find-DotNet {
    $candidates = @(
        "C:\Users\Sunny\AppData\Local\Microsoft\dotnet\dotnet.exe",
        (Join-Path $env:ProgramFiles "dotnet\dotnet.exe")
    )
    foreach ($candidate in $candidates) {
        if (Test-Path $candidate) { return $candidate }
    }
    $command = Get-Command dotnet -ErrorAction SilentlyContinue
    if ($command) { return $command.Source }
    return $null
}

if (-not $RimWorldPath) { $RimWorldPath = Find-RimWorld }
if (-not $RimWorldPath) {
    throw "RimWorld not found. Pass -RimWorldPath 'X:\path\to\RimWorld'."
}

$DotNet = Find-DotNet
if (-not $DotNet) { throw "The .NET SDK was not found." }

New-Item -ItemType Directory -Path $OutDir -Force | Out-Null

& $DotNet build $Project -c Release "-p:RimWorldPath=$RimWorldPath" "-p:OutputPath=$OutDir\"
if ($LASTEXITCODE -ne 0) { throw "Compilation failed with exit code $LASTEXITCODE." }

if (-not (Test-Path $OutDll)) { throw "Build finished but $OutDll was not produced." }
Write-Host "Built: $OutDll"
