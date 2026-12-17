[CmdletBinding()]
param(
    [string]$Version = "1.0.0",
    [string]$OutputDir
)

$ErrorActionPreference = "Stop"

$ModName = "LatteNightStarter"
$Root = Split-Path -Parent $PSScriptRoot
if (-not $OutputDir) { $OutputDir = Join-Path $Root "dist" }

$StageRoot = Join-Path $OutputDir "staging"
$StageMod = Join-Path $StageRoot $ModName
$ZipPath = Join-Path $OutputDir ("{0}-v{1}.zip" -f $ModName, $Version)
$Dll = Join-Path $Root "Assemblies\LatteNightStarter.dll"

if (-not (Test-Path $Dll)) {
    throw "Missing $Dll. Run tools/build.ps1 first."
}
if (-not (Test-Path (Join-Path $Root "Languages\uk-UA\LanguageInfo.xml"))) {
    throw "Missing Ukrainian language. Run the translation pipeline and tools/emit-translation.mjs first."
}

if (Test-Path $StageRoot) { Remove-Item $StageRoot -Recurse -Force }
New-Item -ItemType Directory -Path $StageMod -Force | Out-Null

$Includes = @("About", "Defs", "Textures", "Languages", "Assemblies", "README.md", "CHANGELOG.md")
foreach ($item in $Includes) {
    $src = Join-Path $Root $item
    if (Test-Path $src) {
        Copy-Item $src -Destination $StageMod -Recurse -Force
    }
}

# Never ship development leftovers.
$junk = @(
    (Join-Path $StageMod "Assemblies\LatteNightStarter.pdb"),
    (Join-Path $StageMod "Assemblies\LatteNightStarter.xml")
)
foreach ($path in $junk) {
    if (Test-Path $path) { Remove-Item $path -Force }
}

if (Test-Path $ZipPath) { Remove-Item $ZipPath -Force }
Compress-Archive -Path $StageMod -DestinationPath $ZipPath -CompressionLevel Optimal
Remove-Item $StageRoot -Recurse -Force

$size = [math]::Round((Get-Item $ZipPath).Length / 1KB, 1)
Write-Host "Packaged: $ZipPath ($size KB)"
