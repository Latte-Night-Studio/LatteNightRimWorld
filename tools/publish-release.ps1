[CmdletBinding()]
param(
    [string]$Version = "1.0.0",
    [string]$Repo = "Latte-Night-Studio/LatteNightRimWorld",
    [string]$NotesPath,
    [string]$Token
)

# Publishes a GitHub release and uploads the packaged zip.
# Token lookup order: -Token, $env:GITHUB_TOKEN, stored git credential for github.com.
# ASCII-only on purpose: Windows PowerShell 5.1 reads BOM-less scripts as ANSI.

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
if (-not $NotesPath) { $NotesPath = Join-Path $Root "docs\release-notes-v$Version.md" }
$ZipPath = Join-Path $Root ("dist\LatteNightStarter-v{0}.zip" -f $Version)
$Tag = "v$Version"

if (-not (Test-Path $ZipPath)) { throw "Missing release archive: $ZipPath. Run tools/package.ps1 -Version $Version first." }
if (-not (Test-Path $NotesPath)) { throw "Missing release notes: $NotesPath" }

function Get-GitHubToken {
    if ($Token) { return $Token }
    if ($env:GITHUB_TOKEN) { return $env:GITHUB_TOKEN }

    $input = "protocol=https`nhost=github.com`n`n"
    $lines = $input | git credential fill 2>$null
    foreach ($line in $lines) {
        if ($line -match '^password=(.+)$') { return $Matches[1] }
    }
    throw "No GitHub token. Pass -Token, set GITHUB_TOKEN, or store a git credential for github.com."
}

$Token = Get-GitHubToken
$Headers = @{
    Authorization          = "Bearer $Token"
    Accept                 = "application/vnd.github+json"
    "X-GitHub-Api-Version" = "2022-11-28"
    "User-Agent"           = "LatteNightStudio-Release"
}

$ReleaseBody = Get-Content $NotesPath -Raw -Encoding UTF8
$Payload = @{
    tag_name         = $Tag
    target_commitish = "main"
    name             = "Latte Night Starter $Tag"
    body             = $ReleaseBody
    draft            = $false
    prerelease       = $false
} | ConvertTo-Json -Depth 4

Write-Host "Creating release $Tag in $Repo..."
$Release = Invoke-RestMethod -Method Post -Uri "https://api.github.com/repos/$Repo/releases" -Headers $Headers -Body $Payload -ContentType "application/json; charset=utf-8"

$AssetName = Split-Path $ZipPath -Leaf
$UploadUri = "https://uploads.github.com/repos/$Repo/releases/$($Release.id)/assets?name=$([uri]::EscapeDataString($AssetName))"
Write-Host "Uploading $AssetName ($([math]::Round((Get-Item $ZipPath).Length / 1KB, 1)) KB)..."
$Asset = Invoke-RestMethod -Method Post -Uri $UploadUri -Headers $Headers -Body ([System.IO.File]::ReadAllBytes($ZipPath)) -ContentType "application/zip"

Write-Host "Release: $($Release.html_url)"
Write-Host "Asset:   $($Asset.browser_download_url) ($($Asset.size) bytes)"
