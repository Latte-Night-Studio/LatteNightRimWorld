[CmdletBinding()]
param(
    [string]$RimWorldPath,
    [switch]$Enable
)

$ErrorActionPreference = "Stop"

$ModName = "LatteNightStarter"
$PackageId = "lattenightstudio.lattenightstarter"
$Root = Split-Path -Parent $PSScriptRoot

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

if (-not $RimWorldPath) { $RimWorldPath = Find-RimWorld }
if (-not $RimWorldPath) {
    throw "RimWorld not found. Pass -RimWorldPath 'X:\path\to\RimWorld'."
}
if (-not (Test-Path (Join-Path $RimWorldPath "RimWorld.exe"))) {
    throw "Invalid RimWorld path: $RimWorldPath"
}
if (-not (Test-Path (Join-Path $Root "Assemblies\LatteNightStarter.dll"))) {
    throw "Missing Assemblies\LatteNightStarter.dll. Run tools/build.ps1 first."
}

$ModsDir = Join-Path $RimWorldPath "Mods"
$Dest = Join-Path $ModsDir $ModName

if (Test-Path $Dest) {
    try {
        Remove-Item $Dest -Recurse -Force
    }
    catch {
        throw "Could not replace $Dest. Close RimWorld and try again. $($_.Exception.Message)"
    }
}
New-Item -ItemType Directory -Path $Dest -Force | Out-Null

$Includes = @("About", "Defs", "Textures", "Languages", "Assemblies", "README.md", "CHANGELOG.md")
foreach ($item in $Includes) {
    $src = Join-Path $Root $item
    if (Test-Path $src) {
        Copy-Item $src -Destination $Dest -Recurse -Force
    }
}

Write-Host "Installed: $Dest"

if ($Enable) {
    $configPath = Join-Path $env:USERPROFILE "AppData\LocalLow\Ludeon Studios\RimWorld by Ludeon Studios\Config\ModsConfig.xml"
    if (-not (Test-Path $configPath)) {
        Write-Warning "ModsConfig.xml not found. Enable the mod manually in Options -> Mods."
    }
    else {
        Copy-Item $configPath "$configPath.bak" -Force
        [xml]$config = Get-Content $configPath -Raw -Encoding UTF8
        $active = $config.DocumentElement.SelectSingleNode("activeMods")
        if (-not $active) {
            $active = $config.CreateElement("activeMods")
            [void]$config.DocumentElement.AppendChild($active)
        }
        $present = $false
        foreach ($li in $active.ChildNodes) {
            if ($li.NodeType -eq 'Element' -and $li.InnerText.Trim().ToLowerInvariant() -eq $PackageId) {
                $present = $true
                break
            }
        }
        if (-not $present) {
            $li = $config.CreateElement("li")
            $li.InnerText = $PackageId
            [void]$active.AppendChild($li)
        }
        $config.Save($configPath)
        Write-Host "Enabled in ModsConfig.xml (backup: $configPath.bak)."
    }
}
else {
    Write-Host "Enable 'Latte Night Starter' in Options -> Mods."
}
