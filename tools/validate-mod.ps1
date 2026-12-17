[CmdletBinding()]
param(
    [string]$Root,
    [string]$CorePath = "C:\Program Files (x86)\Steam\steamapps\common\RimWorld\Data\Core"
)

# Static checks for a RimWorld 1.7 mod folder.
# ASCII-only on purpose: Windows PowerShell 5.1 reads BOM-less scripts as ANSI.

$ErrorActionPreference = "Stop"
if (-not $Root) { $Root = Split-Path -Parent $PSScriptRoot }

$DefsDir = Join-Path $Root "Defs"
$TexDir = Join-Path $Root "Textures"
$LangDir = Join-Path $Root "Languages\uk-UA"

if (-not (Test-Path $DefsDir)) { throw "Missing Defs folder: $DefsDir" }

$errors = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]

function Get-ChildElementText {
    param([System.Xml.XmlElement]$Element, [string]$Name)
    foreach ($child in $Element.ChildNodes) {
        if ($child.NodeType -eq 'Element' -and $child.LocalName -ieq $Name) {
            return $child.InnerText
        }
    }
    return $null
}

# Collect defs grouped by element type (ThingDef, ResearchProjectDef, ...).
$byType = @{}
$files = Get-ChildItem $DefsDir -Recurse -Filter *.xml

foreach ($file in $files) {
    try { [xml]$doc = Get-Content $file.FullName -Raw -Encoding UTF8 }
    catch {
        $errors.Add("BAD XML: $($file.Name): $($_.Exception.Message)")
        continue
    }
    foreach ($def in $doc.DocumentElement.ChildNodes) {
        if ($def.NodeType -ne 'Element') { continue }
        $type = $def.LocalName
        if (-not $byType.ContainsKey($type)) { $byType[$type] = New-Object System.Collections.ArrayList }
        $defName = Get-ChildElementText $def "defName"
        $name = $def.GetAttribute('Name')
        [void]$byType[$type].Add([pscustomobject]@{
            Node     = $def
            DefName  = $defName
            Name     = $name
            Abstract = ($def.GetAttribute('Abstract') -eq 'True')
            File     = $file.FullName.Substring($Root.Length + 1)
        })
    }
}

# 1. defName and Name uniqueness within each def type.
$seenDefNames = @{}
$seenNames = @{}
foreach ($type in $byType.Keys) {
    foreach ($d in $byType[$type]) {
        if ($d.DefName) {
            $id = "$type/$($d.DefName)"
            if ($seenDefNames.ContainsKey($id)) {
                $errors.Add("DUPLICATE defName: $id ($($d.File) and $($seenDefNames[$id]))")
            }
            else { $seenDefNames[$id] = $d.File }
            if (-not $d.DefName.StartsWith("LN_")) {
                $warnings.Add("defName without LN_ prefix: $id ($($d.File))")
            }
        }
        if ($d.Name) {
            $id = "$type|$($d.Name)"
            if ($seenNames.ContainsKey($id)) {
                $errors.Add("DUPLICATE Name: $id ($($d.File) and $($seenNames[$id]))")
            }
            else { $seenNames[$id] = $d.File }
        }
    }
}

# 2. Mod-defined abstract parents must resolve. Vanilla parents are not
#    checked here; the game validates those when it loads the defs.
foreach ($type in $byType.Keys) {
    foreach ($d in $byType[$type]) {
        $parent = $d.Node.GetAttribute('ParentName')
        if ($parent -and $parent.StartsWith("LN_") -and -not $seenNames.ContainsKey("$type|$parent")) {
            $errors.Add("UNRESOLVED ParentName: $type/$($d.DefName) -> $parent ($($d.File))")
        }
    }
}

# 3. Texture paths in graphicData/texPath and uiIconPath exist.
if (Test-Path $TexDir) {
    foreach ($d in $byType['ThingDef']) {
        $paths = New-Object System.Collections.Generic.List[string]
        $texNode = $d.Node.SelectSingleNode("graphicData/texPath")
        if ($texNode) { $paths.Add($texNode.InnerText) }
        $uiIcon = Get-ChildElementText $d.Node "uiIconPath"
        if ($uiIcon) { $paths.Add($uiIcon) }
        foreach ($path in $paths) {
            if ([string]::IsNullOrWhiteSpace($path)) { continue }
            $rel = $path.Trim()
            $png = Join-Path $TexDir ($rel + ".png")
            if (-not (Test-Path $png)) {
                $errors.Add("MISSING TEXTURE: $($d.DefName) -> Textures/$rel.png")
            }
        }
    }
}

# 4. Research prerequisites resolve against mod and Core research.
$researchNames = @{}
foreach ($d in $byType['ResearchProjectDef']) {
    if ($d.DefName) { $researchNames[$d.DefName] = $true }
}
if (Test-Path $CorePath) {
    Get-ChildItem $CorePath -Recurse -Filter *.xml -ErrorAction SilentlyContinue | ForEach-Object {
        try { [xml]$coreDoc = Get-Content $_.FullName -Raw -Encoding UTF8 } catch { return }
        foreach ($def in $coreDoc.DocumentElement.ChildNodes) {
            if ($def.NodeType -ne 'Element' -or $def.LocalName -ne 'ResearchProjectDef') { continue }
            $name = Get-ChildElementText $def "defName"
            if ($name) { $researchNames[$name] = $true }
        }
    }
}

foreach ($type in $byType.Keys) {
    foreach ($d in $byType[$type]) {
        foreach ($tag in @("researchPrerequisite")) {
            $old = $d.Node.ChildNodes | Where-Object { $_.NodeType -eq 'Element' -and $_.LocalName -ieq $tag } | Select-Object -First 1
            if ($old) { $errors.Add("DEPRECATED tag <$tag> on $type/$($d.DefName); use <researchPrerequisites><li>...</li></researchPrerequisites>") }
        }
        foreach ($tag in @("researchPrerequisites", "prerequisites")) {
            $list = $d.Node.ChildNodes | Where-Object { $_.NodeType -eq 'Element' -and $_.LocalName -ieq $tag } | Select-Object -First 1
            if (-not $list) { continue }
            foreach ($li in $list.ChildNodes) {
                if ($li.NodeType -ne 'Element') { continue }
                $value = $li.InnerText.Trim()
                if ($value -and -not $researchNames.ContainsKey($value)) {
                    $errors.Add("UNRESOLVED $tag on $type/$($d.DefName): $value")
                }
            }
        }
    }
}

# 5. Mod content should have uk-UA DefInjected entries.
$langDefDir = Join-Path $LangDir "DefInjected"
$translated = @{}
if (Test-Path $langDefDir) {
    Get-ChildItem $langDefDir -Recurse -Filter *.xml | ForEach-Object {
        try { [xml]$x = Get-Content $_.FullName -Raw -Encoding UTF8 } catch { return }
        foreach ($n in $x.DocumentElement.ChildNodes) {
            if ($n.NodeType -eq 'Element') {
                $translated[$n.LocalName.Split('.')[0]] = $true
            }
        }
    }
}
foreach ($type in @("ThingDef", "ResearchProjectDef", "BiomeDef")) {
    if (-not $byType.ContainsKey($type)) { continue }
    foreach ($d in $byType[$type]) {
        if ($d.DefName -and $d.DefName.StartsWith('LN_') -and -not $d.Abstract -and -not $translated.ContainsKey($d.DefName)) {
            $warnings.Add("No uk-UA DefInjected entry: $type/$($d.DefName)")
        }
    }
}

# 6. About.xml metadata.
$aboutPath = Join-Path $Root "About\About.xml"
if (-not (Test-Path $aboutPath)) {
    $errors.Add("MISSING About/About.xml")
}
else {
    try { [xml]$about = Get-Content $aboutPath -Raw -Encoding UTF8 }
    catch { $errors.Add("BAD XML: About/About.xml: $($_.Exception.Message)") }
    if ($about) {
        $meta = $about.ModMetaData
        if (-not $meta) { $errors.Add("About.xml has no ModMetaData root") }
        else {
            if (-not $meta.packageId) { $errors.Add("About.xml: missing packageId") }
            if (-not $meta.modVersion) { $errors.Add("About.xml: missing modVersion") }
            if (-not $meta.supportedVersions -or -not ($meta.supportedVersions.li -contains "1.7")) {
                $errors.Add("About.xml: supportedVersions must contain 1.7")
            }
            if ($meta.url -notmatch 'LatteNightRimWorld') {
                $warnings.Add("About.xml: url does not point to LatteNightRimWorld")
            }
        }
    }
}

# 7. Assembly and language folder.
if (-not (Test-Path (Join-Path $Root "Assemblies\LatteNightStarter.dll"))) {
    $errors.Add("MISSING Assemblies/LatteNightStarter.dll (run tools/build.ps1)")
}
if (-not (Test-Path (Join-Path $LangDir "LanguageInfo.xml"))) {
    $errors.Add("MISSING Languages/uk-UA/LanguageInfo.xml")
}

Write-Host "Def files: $($files.Count)"
Write-Host "Defs: $(($byType.Values | ForEach-Object { $_.Count } | Measure-Object -Sum).Sum)"
Write-Host "Errors: $($errors.Count)"
Write-Host "Warnings: $($warnings.Count)"

if ($errors.Count -gt 0) {
    Write-Host ""
    Write-Host "--- ERRORS ---"
    $errors | ForEach-Object { Write-Host $_ }
}
if ($warnings.Count -gt 0) {
    Write-Host ""
    Write-Host "--- WARNINGS ---"
    $warnings | ForEach-Object { Write-Host $_ }
}

if ($errors.Count -gt 0) { exit 1 }
exit 0
