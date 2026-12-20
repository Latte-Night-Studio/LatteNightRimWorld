[CmdletBinding()]
param(
    [string]$Root
)

# Validates Languages/uk-UA against the English translation-source.
# ASCII-only on purpose: Windows PowerShell 5.1 reads BOM-less scripts as ANSI.

$ErrorActionPreference = "Stop"
if (-not $Root) { $Root = Split-Path -Parent $PSScriptRoot }

$SourceDir = Join-Path $Root "translation-source"
$LangDir = Join-Path $Root "Languages\uk-UA"

if (-not (Test-Path $SourceDir)) { throw "Missing translation-source: $SourceDir" }
if (-not (Test-Path $LangDir)) { throw "Missing language folder: $LangDir" }

$errors = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]
$fileCount = 0
$entryCount = 0

$russianOnly = @(
    [char]0x044B, [char]0x044D, [char]0x0451, [char]0x044A,
    [char]0x042B, [char]0x042D, [char]0x0401, [char]0x042A
)

$latinAllow = @(
    'RimWorld', 'Ludeon', 'Studios', 'Latte', 'Night', 'Studio',
    'RoyalBed', 'BlastingCharges', 'Tynan', 'Sylvester'
)

function Get-TranslatableText([string]$text) {
    $value = $text
    # Rule-pack symbol before -> carries no prose.
    $value = [regex]::Replace($value, '^[A-Za-z0-9_]+(?:\([^)]*\))?->', '')
    # Bracket tokens, grammar expressions and rich-text tags.
    $value = [regex]::Replace($value, '\[[^\]\n]+\]', ' ')
    $value = [regex]::Replace($value, '\{[^}\n]+\}', ' ')
    $value = [regex]::Replace($value, '<[^>]+>', ' ')
    return $value
}

function Get-LatinWords([string]$text) {
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($m in [regex]::Matches($text, '\b[A-Za-z]{3,}\b')) {
        if ($script:latinAllow -notcontains $m.Value) { $list.Add($m.Value) }
    }
    return ($list -join ',')
}

function Get-Placeholders([string]$text) {
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($m in [regex]::Matches($text, '\{[0-9]+\}')) { $list.Add($m.Value) }
    $list.Sort()
    return ($list -join ",")
}

function Get-TagSignature([string]$text) {
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($m in [regex]::Matches($text, '</?[a-zA-Z][a-zA-Z0-9]*(?:\s+[^<>]*?)?/?>')) { $list.Add($m.Value) }
    return ($list -join "")
}

function Get-TokenSignature([string]$text) {
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($m in [regex]::Matches($text, '\[[^\]\n]+\]')) { $list.Add($m.Value) }
    $list.Sort()
    return ($list -join ",")
}

function Get-NormalizedTokenSignature([string]$text) {
    # A grammar rewrite may replace \"[ROOT_name]'s\" with \"[ROOT_possessive]\"
    # (the shared polish step only does this for roots that expose a possessive
    # grammar token). Accept that signature as an alternative, but do not require
    # machine translation to use it everywhere.
    $roots = @(
        'ANIMAL', 'ANYPAWN', 'ATTACKER', 'BUYER', 'COLONIST', 'EXECUTIONER',
        'HUMAN', 'HUNTER', 'INITIATOR', 'KILLER', 'MOTHER', 'PAWN', 'PRISONER',
        'RECIPIENT', 'SELLER', 'SPOUSE1', 'STRIPPED', 'SURGEON', 'TRADER',
        'TRAINER', 'VICTIM', 'asker', 'joiner'
    )
    $normalized = [regex]::Replace($text, '\[([A-Za-z0-9_]+)\](?:''s|\u2019s)', {
        param($m)
        $root = ($m.Groups[1].Value -split '_')[0]
        if ($roots -contains $root) { return "[${root}_possessive]" }
        return $m.Value
    })
    return (Get-TokenSignature $normalized)
}

function Get-TargetSignature([string]$text) {
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($m in [regex]::Matches($text, 'Target[A-D]\b')) { $list.Add($m.Value) }
    return ($list -join ",")
}

function Get-MarkupSignature([string]$text) {
    $list = New-Object System.Collections.Generic.List[string]
    foreach ($m in [regex]::Matches($text, '\(\s*(?:\*|/)\s*[A-Za-z][^)]*\)')) { $list.Add($m.Value) }
    return ($list -join "")
}

function Get-NewlineCount([string]$text) {
    # A literal \n escape and a real XML line break both render as a break.
    return ([regex]::Matches($text, '\\n|\r?\n')).Count
}

function Get-Entries([string]$path) {
    [xml]$doc = Get-Content $path -Raw -Encoding UTF8
    $entries = New-Object System.Collections.Generic.List[object]
    foreach ($n in $doc.DocumentElement.ChildNodes) {
        if ($n.NodeType -ne 'Element') { continue }
        $lines = New-Object System.Collections.Generic.List[string]
        $listMode = $false
        foreach ($child in $n.ChildNodes) {
            if ($child.NodeType -eq 'Element' -and $child.LocalName -ieq 'li') {
                $listMode = $true
                $lines.Add($child.InnerText)
            }
        }
        if (-not $listMode) {
            $lines.Add($n.InnerText)
        }
        $entries.Add([pscustomobject]@{
            Key   = $n.LocalName
            Mode  = if ($listMode) { "list" } else { "simple" }
            Lines = $lines
        })
    }
    return $entries
}

function Test-TextPair {
    param([string]$Rel, [string]$Key, [string]$Source, [string]$Target)
    if ([string]::IsNullOrWhiteSpace($Target)) {
        $errors.Add("EMPTY: $Rel :: $Key")
        return
    }
    if ((Get-Placeholders $Source) -ne (Get-Placeholders $Target)) {
        $errors.Add("PLACEHOLDER: $Rel :: $Key")
    }
    if ((Get-TagSignature $Source) -ne (Get-TagSignature $Target)) {
        $errors.Add("TAGS: $Rel :: $Key")
    }
    if ((Get-TokenSignature $Source) -ne (Get-TokenSignature $Target) -and (Get-NormalizedTokenSignature $Source) -ne (Get-TokenSignature $Target)) {
        if ($Source -match '->') {
            $errors.Add("BRACKET TOKENS: $Rel :: $Key")
        }
        else {
            $warnings.Add("BRACKET TOKENS: $Rel :: $Key")
        }
    }
    if ((Get-TargetSignature $Source) -ne (Get-TargetSignature $Target)) {
        $errors.Add("TARGET PLACEHOLDERS: $Rel :: $Key")
    }
    if ((Get-MarkupSignature $Source) -ne (Get-MarkupSignature $Target)) {
        $errors.Add("INLINE MARKUP: $Rel :: $Key")
    }
    if ((Get-NewlineCount $Source) -ne (Get-NewlineCount $Target)) {
        $warnings.Add("NEWLINES: $Rel :: $Key")
    }
    $sourceText = Get-TranslatableText $Source
    $targetText = Get-TranslatableText $Target
    if ($Source -eq $Target -and $sourceText -match '[A-Za-z]{3,}') {
        $warnings.Add("UNTRANSLATED: $Rel :: $Key")
    }
    if ($Target.IndexOf([char]0xFFFD) -ge 0) {
        $errors.Add("REPLACEMENT CHARACTER: $Rel :: $Key")
    }
    if ($Target.Contains('§LN')) {
        $errors.Add("UNRESTORED TOKEN: $Rel :: $Key")
    }
    if ($Target.Contains('<<<')) {
        $errors.Add("LEFTOVER MARKER: $Rel :: $Key")
    }
    $cyrillic = ([regex]::Matches($Target, '[\u0400-\u04FF]')).Count
    if ($cyrillic -eq 0 -and $sourceText -match '[A-Za-z]{3,}') {
        $warnings.Add("NO CYRILLIC: $Rel :: $Key")
    }
    $latin = Get-LatinWords $targetText
    if ($cyrillic -gt 0 -and $latin) {
        $warnings.Add("MIXED LATIN: $Rel :: $Key [$latin]")
    }
    foreach ($ch in $russianOnly) {
        if ($Target.IndexOf($ch) -ge 0) {
            $errors.Add("RUSSIAN LETTER U+{0:X4}: $Rel :: $Key" -f [int]$ch)
        }
    }
}

# Compare every source XML with its target.
Get-ChildItem $SourceDir -Recurse -Filter *.xml | ForEach-Object {
    $rel = $_.FullName.Substring($SourceDir.Length + 1)
    $target = Join-Path $LangDir $rel
    if (-not (Test-Path $target)) {
        $errors.Add("MISSING FILE: $rel")
        return
    }
    try { $srcEntries = Get-Entries $_.FullName }
    catch { $errors.Add("BAD SOURCE XML: $rel"); return }
    try { $dstEntries = Get-Entries $target }
    catch { $errors.Add("BAD TRANSLATION XML: $rel"); return }

    $fileCount++
    $srcMap = @{}
    foreach ($entry in $srcEntries) {
        if ($srcMap.ContainsKey($entry.Key)) { $warnings.Add("DUPLICATE SOURCE KEY: $rel :: $($entry.Key)") }
        $srcMap[$entry.Key] = $entry
    }
    $dstMap = @{}
    foreach ($entry in $dstEntries) {
        if ($dstMap.ContainsKey($entry.Key)) { $warnings.Add("DUPLICATE KEY: $rel :: $($entry.Key)") }
        $dstMap[$entry.Key] = $entry
    }

    foreach ($key in $srcMap.Keys) {
        if (-not $dstMap.ContainsKey($key)) { $errors.Add("MISSING KEY: $rel :: $key"); continue }
        $entryCount++
        $src = $srcMap[$key]
        $dst = $dstMap[$key]
        if ($src.Mode -ne $dst.Mode) {
            $errors.Add("MODE MISMATCH: $rel :: $key ($($src.Mode) vs $($dst.Mode))")
            continue
        }
        if ($src.Lines.Count -ne $dst.Lines.Count) {
            $errors.Add("LINE COUNT: $rel :: $key ($($src.Lines.Count) vs $($dst.Lines.Count))")
            continue
        }
        for ($i = 0; $i -lt $src.Lines.Count; $i++) {
            Test-TextPair $rel $key $src.Lines[$i] $dst.Lines[$i]
        }
    }
    foreach ($key in $dstMap.Keys) {
        if (-not $srcMap.ContainsKey($key)) { $errors.Add("EXTRA KEY: $rel :: $key") }
    }
}

# Keyed keys are global: duplicates across files silently override each other.
$keyedKeys = @{}
$keyedDir = Join-Path $LangDir "Keyed"
if (Test-Path $keyedDir) {
    Get-ChildItem $keyedDir -Filter *.xml | ForEach-Object {
        $file = $_.Name
        try { [xml]$x = Get-Content $_.FullName -Raw -Encoding UTF8 } catch { return }
        foreach ($n in $x.DocumentElement.ChildNodes) {
            if ($n.NodeType -ne 'Element') { continue }
            $key = $n.LocalName
            if ($keyedKeys.ContainsKey($key)) {
                # Core itself has duplicate keyed keys; the last loaded value wins.
                $warnings.Add("DUPLICATE KEYED KEY: $key ($($keyedKeys[$key]) + $file)")
            }
            else { $keyedKeys[$key] = $file }
        }
    }
}

# Language metadata.
$languageInfo = Join-Path $LangDir "LanguageInfo.xml"
if (-not (Test-Path $languageInfo)) {
    $errors.Add("MISSING LanguageInfo.xml")
}
else {
    try { [xml]$li = Get-Content $languageInfo -Raw -Encoding UTF8 } catch { $errors.Add("BAD XML: LanguageInfo.xml") }
    if ($li -and -not $li.LanguageInfo.friendlyNameNative) { $errors.Add("LanguageInfo.xml: missing friendlyNameNative") }
    if ($li -and -not $li.LanguageInfo.friendlyNameEnglish) { $errors.Add("LanguageInfo.xml: missing friendlyNameEnglish") }
}
if (-not (Test-Path (Join-Path $LangDir "About.txt"))) {
    $warnings.Add("MISSING About.txt")
}

# Warn about extra translated XML files that are not in the source.
if (Test-Path $LangDir) {
    Get-ChildItem $LangDir -Recurse -Filter *.xml | ForEach-Object {
        $rel = $_.FullName.Substring($LangDir.Length + 1)
        if ($rel -eq "LanguageInfo.xml") { return }
        if (-not (Test-Path (Join-Path $SourceDir $rel))) {
            $warnings.Add("EXTRA FILE: $rel")
        }
    }
}

Write-Host "Validated files: $fileCount"
Write-Host "Validated entries: $entryCount"
Write-Host "Errors: $($errors.Count)"
Write-Host "Warnings: $($warnings.Count)"

$report = New-Object System.Collections.Generic.List[string]
$report.Add("ERRORS: $($errors.Count)")
foreach ($line in $errors) { $report.Add("E: $line") }
$report.Add("WARNINGS: $($warnings.Count)")
foreach ($line in $warnings) { $report.Add("W: $line") }
$reportPath = Join-Path $Root "translation-validation.txt"
[System.IO.File]::WriteAllLines($reportPath, $report, (New-Object System.Text.UTF8Encoding($false)))
if ($errors.Count -gt 0) {
    Write-Host ""
    Write-Host "--- ERRORS ---"
    $errors | ForEach-Object { Write-Host $_ }
}
if ($warnings.Count -gt 0) {
    Write-Host ""
    Write-Host "--- WARNINGS ---"
    $warnings | Select-Object -First 80 | ForEach-Object { Write-Host $_ }
    if ($warnings.Count -gt 80) { Write-Host "... and $($warnings.Count - 80) more" }
}

if ($errors.Count -gt 0) { exit 1 }
exit 0
