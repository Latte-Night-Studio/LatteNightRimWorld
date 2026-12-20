[CmdletBinding()]
param(
    [string]$CorePath = "C:\Program Files (x86)\Steam\steamapps\common\RimWorld\Data\Core",
    [string]$OfficialTarDir = "C:\Users\Sunny\AppData\Local\Temp\opencode\uk_official",
    [string]$OutputDir
)

# Builds an English-only translation source for RimWorld 1.7.
#
# Keyed strings come from the English language folder shipped with Core.
# DefInjected strings come from the English <!-- EN: ... --> comments in the
# official Ukrainian language pack. Only the comments (English source) are
# used; the Ukrainian values in that pack are never read into the output.
# The mod's own defs are extracted directly from Defs/*.xml.
#
# ASCII-only on purpose: Windows PowerShell 5.1 reads BOM-less scripts as ANSI.

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent $PSScriptRoot
if (-not $OutputDir) { $OutputDir = Join-Path $Root "translation-source" }
$WorkPath = Join-Path $Root "translation-work.json"

if (-not (Test-Path $CorePath)) { throw "Core not found: $CorePath" }
if (-not (Test-Path $OfficialTarDir)) { throw "Official Ukrainian pack not found: $OfficialTarDir" }

if (Test-Path $OutputDir) { Remove-Item $OutputDir -Recurse -Force }
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
if (Test-Path $WorkPath) { Remove-Item $WorkPath -Force }

$units = New-Object System.Collections.Generic.List[object]

$ExclusionsPath = Join-Path $PSScriptRoot "translation-exclusions.json"
$exclusionSet = New-Object 'System.Collections.Generic.HashSet[string]'
if (Test-Path $ExclusionsPath) {
    $exclusionIds = Get-Content $ExclusionsPath -Raw -Encoding UTF8 | ConvertFrom-Json
    foreach ($id in $exclusionIds) {
        [void]$exclusionSet.Add(([string]$id).Replace('\', '/'))
    }
}

function Test-Excluded {
    param([string]$File, [string]$Key)
    $normalized = ([string]$File).Replace('\', '/').TrimStart('/')
    return $exclusionSet.Contains("$normalized#$Key")
}

function Add-Unit {
    param(
        [string]$File,
        [string]$Key,
        [string]$Mode,
        [string[]]$Lines
    )
    $units.Add([pscustomobject]@{
        id    = "$File#$Key"
        file  = $File
        key   = $Key
        mode  = $Mode
        lines = $Lines
    })
}

function Add-RenderNode {
    param(
        [System.Xml.XmlElement]$Node,
        [string]$NodePath
    )
    $label = $null
    $children = $null
    foreach ($c in $Node.ChildNodes) {
        if ($c.NodeType -ne 'Element') { continue }
        if ($c.LocalName -eq 'debugLabel') { $label = $c.InnerText }
        elseif ($c.LocalName -eq 'children') { $children = $c }
    }
    if (-not [string]::IsNullOrWhiteSpace($label)) {
        $script:treeEntries.Add([pscustomobject]@{
            Key  = "$NodePath.debugLabel"
            Text = $label
        })
    }
    if ($children) {
        $index = 0
        foreach ($li in $children.ChildNodes) {
            if ($li.NodeType -ne 'Element' -or $li.LocalName -ne 'li') { continue }
            if ($li.HasAttribute('MayRequire')) { continue }
            Add-RenderNode $li "$NodePath.children.$index"
            $index++
        }
    }
}

function Get-ActiveRenderTreeEntries {
    param([string]$Core)
    $treePath = Join-Path $Core "Defs\PawnRenderTreeDefs\PawnRenderTreeDefs.xml"
    [xml]$treeDoc = Get-Content $treePath -Raw -Encoding UTF8
    $defs = New-Object System.Collections.Generic.List[object]
    foreach ($n in $treeDoc.DocumentElement.ChildNodes) {
        if ($n.NodeType -ne 'Element' -or $n.LocalName -ne 'PawnRenderTreeDef') { continue }
        $defName = $null
        $root = $null
        foreach ($c in $n.ChildNodes) {
            if ($c.NodeType -ne 'Element') { continue }
            if ($c.LocalName -eq 'defName') { $defName = $c.InnerText }
            elseif ($c.LocalName -eq 'root') { $root = $c }
        }
        if (-not $defName -or -not $root) { continue }
        $defs.Add([pscustomobject]@{ Name = $defName; Root = $root })
    }
    $script:treeEntries = New-Object System.Collections.Generic.List[object]
    foreach ($def in ($defs | Sort-Object Name)) {
        Add-RenderNode $def.Root "$($def.Name).root"
    }
    return $script:treeEntries
}

function Decode-Entities {
    param([string]$Text)
    $value = [System.Net.WebUtility]::HtmlDecode($Text)
    $value = $value.Replace('&apos;', "'")
    return $value
}

function New-XmlWriter {
    param([string]$Path)
    $settings = New-Object System.Xml.XmlWriterSettings
    $settings.Indent = $true
    $settings.IndentChars = "  "
    $settings.Encoding = New-Object System.Text.UTF8Encoding($false)
    $settings.NewLineChars = "`r`n"
    $writer = [System.Xml.XmlWriter]::Create($Path, $settings)
    return $writer
}

function Save-XmlDocument {
    param([System.Xml.XmlDocument]$Document, [string]$Path)
    $parent = Split-Path -Parent $Path
    if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Path $parent -Force | Out-Null }
    $writer = New-XmlWriter $Path
    try { $Document.Save($writer) } finally { $writer.Close() }
}

function New-SourceDocument {
    $doc = New-Object System.Xml.XmlDocument
    $decl = $doc.CreateXmlDeclaration("1.0", "UTF-8", $null)
    [void]$doc.AppendChild($decl)
    $docRoot = $doc.CreateElement("LanguageData")
    [void]$doc.AppendChild($docRoot)
    return $doc
}

# --------------------------------------------------------------- Keyed ----
$keyedSrc = Join-Path $CorePath "Languages\English\Keyed"
$keyedOut = Join-Path $OutputDir "Keyed"
New-Item -ItemType Directory -Path $keyedOut -Force | Out-Null

$keyedFiles = 0
$keyedEntries = 0
Get-ChildItem $keyedSrc -Filter *.xml | Sort-Object Name | ForEach-Object {
    $keyedFiles++
    Copy-Item $_.FullName (Join-Path $keyedOut $_.Name) -Force
    [xml]$doc = Get-Content $_.FullName -Raw -Encoding UTF8
    foreach ($n in $doc.DocumentElement.ChildNodes) {
        if ($n.NodeType -ne 'Element') { continue }
        $keyedEntries++
        Add-Unit ("Keyed/" + $_.Name) $n.Name "simple" @($n.InnerText)
    }
}

$modKeyed = Join-Path $Root "Languages\English\Keyed"
if (Test-Path $modKeyed) {
    Get-ChildItem $modKeyed -Filter *.xml | Sort-Object Name | ForEach-Object {
        $keyedFiles++
        Copy-Item $_.FullName (Join-Path $keyedOut $_.Name) -Force
        [xml]$doc = Get-Content $_.FullName -Raw -Encoding UTF8
        foreach ($n in $doc.DocumentElement.ChildNodes) {
            if ($n.NodeType -ne 'Element') { continue }
            $keyedEntries++
            Add-Unit ("Keyed/" + $_.Name) $n.Name "simple" @($n.InnerText)
        }
    }
}

# ---------------------------------------------------------- DefInjected ----
$defSrc = Join-Path $OfficialTarDir "DefInjected"
$defOut = Join-Path $OutputDir "DefInjected"
$defFiles = 0
$defEntries = 0
$defLines = 0
$defSkipped = 0

Get-ChildItem $defSrc -Recurse -Filter *.xml | Sort-Object FullName | ForEach-Object {
    $rel = $_.FullName.Substring($defSrc.Length + 1)
    $relNorm = $rel.Replace('\', '/')
    $unitFile = "DefInjected/" + $rel
    $defFiles++
    [xml]$doc = Get-Content $_.FullName -Raw -Encoding UTF8
    $outDoc = New-SourceDocument
    $outRoot = $outDoc.DocumentElement

    if ($relNorm -eq 'PawnRenderTreeDef/PawnRenderTreeDefs.xml') {
        # Index keys in this pack predate 1.7. Rebuild them from the active
        # Core render tree (skipping DLC-gated MayRequire nodes).
        foreach ($entry in (Get-ActiveRenderTreeEntries $CorePath)) {
            $el = $outDoc.CreateElement($entry.Key)
            $el.InnerText = $entry.Text
            [void]$outRoot.AppendChild($el)
            $defEntries++
            $defLines++
            Add-Unit $unitFile $entry.Key "simple" @($entry.Text)
        }
        if ($outRoot.HasChildNodes) {
            Save-XmlDocument $outDoc (Join-Path $defOut $rel)
        }
        return
    }

    $lastEn = $null

    foreach ($n in $doc.DocumentElement.ChildNodes) {
        if ($n.NodeType -eq 'Comment') {
            $m = [regex]::Match($n.InnerText, '(?s)^\s*EN:\s*(.*)$')
            if ($m.Success) { $lastEn = $m.Groups[1].Value }
            continue
        }
        if ($n.NodeType -ne 'Element') { continue }

        $en = $lastEn
        $lastEn = $null
        if (Test-Excluded $unitFile $n.Name) { continue }
        if ([string]::IsNullOrWhiteSpace($en)) {
            $defSkipped++
            continue
        }

        $liMatches = [regex]::Matches($en, '(?s)<li>(.*?)</li>')
        if ($liMatches.Count -gt 0) {
            $lines = New-Object System.Collections.Generic.List[string]
            foreach ($m in $liMatches) {
                $lines.Add((Decode-Entities $m.Groups[1].Value))
            }
            $defEntries++
            $defLines += $lines.Count
            Add-Unit ("DefInjected/" + $rel) $n.Name "list" $lines.ToArray()
            $el = $outDoc.CreateElement($n.Name)
            foreach ($line in $lines) {
                $li = $outDoc.CreateElement("li")
                $li.InnerText = $line
                [void]$el.AppendChild($li)
            }
            [void]$outRoot.AppendChild($el)
        }
        else {
            $text = (Decode-Entities $en).Trim()
            if ([string]::IsNullOrWhiteSpace($text)) {
                $defSkipped++
                continue
            }
            $defEntries++
            $defLines++
            Add-Unit ("DefInjected/" + $rel) $n.Name "simple" @($text)
            $el = $outDoc.CreateElement($n.Name)
            $el.InnerText = $text
            [void]$outRoot.AppendChild($el)
        }
    }

    if ($outRoot.HasChildNodes) {
        Save-XmlDocument $outDoc (Join-Path $defOut $rel)
    }
}

# ------------------------------------------------------- Mod DefInjected ----
# Build these from the defs themselves so every LN_ def is covered, not only
# the entries that happened to be in Languages/English.
$modThingDoc = New-SourceDocument
$modResearchDoc = New-SourceDocument
$modBiomeDoc = New-SourceDocument
$modDefFiles = 0
$modDefEntries = 0

function Get-ChildElementText {
    param([System.Xml.XmlElement]$Element, [string]$Name)
    foreach ($child in $Element.ChildNodes) {
        if ($child.NodeType -eq 'Element' -and $child.LocalName -ieq $Name) {
            return $child.InnerText
        }
    }
    return $null
}

function Get-DefName {
    param([System.Xml.XmlElement]$Element)
    return (Get-ChildElementText $Element "defName")
}

function Add-ModDefUnit {
    param(
        [System.Xml.XmlDocument]$Document,
        [System.Xml.XmlElement]$Def,
        [string]$DefName,
        [string]$Field,
        [string]$Text
    )
    if ([string]::IsNullOrWhiteSpace($Text)) { return }
    $key = "$DefName.$Field"
    $el = $Document.CreateElement($key)
    $el.InnerText = $Text
    [void]$Document.DocumentElement.AppendChild($el)
    $script:modDefEntries++
    Add-Unit $script:modDefFile $key "simple" @($Text)
}

Get-ChildItem (Join-Path $Root "Defs") -Recurse -Filter *.xml | Sort-Object FullName | ForEach-Object {
    [xml]$doc = Get-Content $_.FullName -Raw -Encoding UTF8
    foreach ($def in $doc.DocumentElement.ChildNodes) {
        if ($def.NodeType -ne 'Element') { continue }
        $type = $def.LocalName
        if ($type -ne 'ThingDef' -and $type -ne 'ResearchProjectDef' -and $type -ne 'BiomeDef') { continue }
        if ($def.GetAttribute('Abstract') -eq 'True') { continue }
        $defName = Get-DefName $def
        if ([string]::IsNullOrWhiteSpace($defName)) { continue }
        if (-not $defName.StartsWith("LN_")) { continue }

        $modDefFiles++
        if ($type -eq 'ThingDef') {
            $script:modDefFile = "DefInjected/ThingDef/LN_ThingDefs.xml"
            Add-ModDefUnit $modThingDoc $def $defName "label" (Get-ChildElementText $def "label")
            Add-ModDefUnit $modThingDoc $def $defName "description" (Get-ChildElementText $def "description")
        }
        elseif ($type -eq 'ResearchProjectDef') {
            $script:modDefFile = "DefInjected/ResearchProjectDef/LN_Research.xml"
            $label = Get-ChildElementText $def "label"
            $description = Get-ChildElementText $def "description"
            Add-ModDefUnit $modResearchDoc $def $defName "label" $label
            Add-ModDefUnit $modResearchDoc $def $defName "description" $description
        }
        elseif ($type -eq 'BiomeDef') {
            $script:modDefFile = "DefInjected/BiomeDef/LN_StoreyBiome.xml"
            Add-ModDefUnit $modBiomeDoc $def $defName "label" (Get-ChildElementText $def "label")
            Add-ModDefUnit $modBiomeDoc $def $defName "description" (Get-ChildElementText $def "description")
        }
    }
}

if ($modThingDoc.DocumentElement.HasChildNodes) {
    Save-XmlDocument $modThingDoc (Join-Path $defOut "ThingDef\LN_ThingDefs.xml")
}
if ($modResearchDoc.DocumentElement.HasChildNodes) {
    Save-XmlDocument $modResearchDoc (Join-Path $defOut "ResearchProjectDef\LN_Research.xml")
}
if ($modBiomeDoc.DocumentElement.HasChildNodes) {
    Save-XmlDocument $modBiomeDoc (Join-Path $defOut "BiomeDef\LN_StoreyBiome.xml")
}

# --------------------------------------------------------------- Work ----
$work = [pscustomobject]@{
    version = 1
    units   = $units
}
$json = $work | ConvertTo-Json -Depth 8
[System.IO.File]::WriteAllText($WorkPath, $json, (New-Object System.Text.UTF8Encoding($false)))

$summary = @(
    "Translation source for RimWorld 1.7",
    "Keyed files: $keyedFiles ($keyedEntries entries)",
    "DefInjected files: $defFiles ($defEntries elements, $defLines lines)",
    "DefInjected entries skipped (no English comment): $defSkipped",
    "Mod def files: $modDefFiles ($modDefEntries entries)",
    "Work units: $($units.Count)",
    "Work file: $WorkPath"
)
$summary | Set-Content (Join-Path $OutputDir "README.txt") -Encoding UTF8

Write-Host "Keyed: $keyedFiles files, $keyedEntries entries"
Write-Host "DefInjected: $defFiles files, $defEntries elements, $defLines lines ($defSkipped skipped)"
Write-Host "Mod defs: $modDefFiles defs, $modDefEntries entries"
Write-Host "Work units: $($units.Count)"
Write-Host "Work file: $WorkPath"
