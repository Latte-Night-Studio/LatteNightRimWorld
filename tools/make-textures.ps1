# Generates the placeholder textures used by the demo content.
# Requires Windows PowerShell 5.1+ (System.Drawing).

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$Root = Split-Path -Parent $PSScriptRoot
$TexDir = Join-Path $Root "Textures\Things\Building"
$AboutDir = Join-Path $Root "About"
New-Item -ItemType Directory -Path $TexDir -Force | Out-Null
New-Item -ItemType Directory -Path $AboutDir -Force | Out-Null

function New-Brush([string]$hex) {
    return [System.Drawing.SolidBrush]::new([System.Drawing.ColorTranslator]::FromHtml($hex))
}

function New-Pen([string]$hex, [single]$width) {
    return [System.Drawing.Pen]::new([System.Drawing.ColorTranslator]::FromHtml($hex), $width)
}

# ---------------------------------------------------------------- banner ----
$bannerPath = Join-Path $TexDir "LN_StudioBanner.png"
$bmp = [System.Drawing.Bitmap]::new(128, 128)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([System.Drawing.Color]::Transparent)

$dark       = New-Brush "#2B2118"
$wood       = New-Brush "#6B4A2F"
$woodLight  = New-Brush "#8A6340"
$cream      = New-Brush "#EADFC8"
$creamShade = New-Brush "#D8C7A8"
$gold       = New-Brush "#C9A227"
$accent     = New-Brush "#8B5E3C"
$shadow     = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(35, 0, 0, 0))

$darkPen    = New-Pen "#2B2118" 2
$darkThin   = New-Pen "#2B2118" 1.5
$accentPen  = New-Pen "#8B5E3C" 3
$steamPen   = New-Pen "#8B5E3C" 2

# soft ground shadow
$g.FillEllipse($shadow, 8, 116, 52, 10)

# pole
$g.FillRectangle($dark, 16, 8, 10, 114)
$g.FillRectangle($wood, 18, 8, 8, 112)
$g.FillRectangle($woodLight, 18, 8, 2, 112)

# finial
$g.FillEllipse($gold, 14, 0, 16, 16)
$g.DrawEllipse($darkThin, 14, 0, 16, 16)

# crossbar
$g.FillRectangle($dark, 18, 13, 92, 9)
$g.FillRectangle($wood, 20, 14, 88, 6)
$g.FillRectangle($woodLight, 20, 14, 88, 2)

# cloth
$cloth = @(
    [System.Drawing.PointF]::new(26, 21),
    [System.Drawing.PointF]::new(106, 21),
    [System.Drawing.PointF]::new(106, 88),
    [System.Drawing.PointF]::new(94, 100),
    [System.Drawing.PointF]::new(82, 88),
    [System.Drawing.PointF]::new(70, 100),
    [System.Drawing.PointF]::new(58, 88),
    [System.Drawing.PointF]::new(46, 100),
    [System.Drawing.PointF]::new(34, 88),
    [System.Drawing.PointF]::new(26, 94)
)
$g.FillPolygon($cream, $cloth)
$g.DrawPolygon($darkPen, $cloth)

# shading + gold stripe, clipped to the cloth
$clip = [System.Drawing.Drawing2D.GraphicsPath]::new()
$clip.AddPolygon($cloth)
$g.SetClip($clip)
$g.FillRectangle($creamShade, 98, 20, 10, 70)
$g.FillRectangle($gold, 26, 82, 80, 3)
$g.ResetClip()

# coffee cup emblem
$cup = @(
    [System.Drawing.PointF]::new(52, 44),
    [System.Drawing.PointF]::new(80, 44),
    [System.Drawing.PointF]::new(77, 70),
    [System.Drawing.PointF]::new(55, 70)
)
$g.FillPolygon($accent, $cup)
$g.DrawPolygon($darkThin, $cup)
$g.FillEllipse($dark, 56, 42, 20, 6)
$g.DrawArc($accentPen, 77, 48, 15, 15, -90, 180)

# saucer
$g.FillEllipse($accent, 48, 69, 36, 9)
$g.DrawEllipse($darkThin, 48, 69, 36, 9)

# steam
$g.DrawBezier($steamPen, 60, 39, 56, 33, 64, 29, 60, 23)
$g.DrawBezier($steamPen, 72, 39, 68, 33, 76, 29, 72, 23)

$g.Dispose()
$bmp.Save($bannerPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# ------------------------------------------------------- blasting charge ----
$chargePath = Join-Path $TexDir "LN_BlastingCharge.png"
$bmp = [System.Drawing.Bitmap]::new(128, 128)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([System.Drawing.Color]::Transparent)

$chargeBody  = New-Brush "#4A4A42"
$chargeLight = New-Brush "#6B6B5E"
$chargeBand  = New-Brush "#8A8A7A"
$chargeRed   = New-Brush "#C0392B"
$chargeGlow  = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(70, 220, 60, 40))
$chargeWarn  = New-Brush "#E0B23A"

$g.FillEllipse($shadow, 16, 112, 96, 10)

# body
$bodyRect = [System.Drawing.Rectangle]::new(26, 42, 76, 66)
$g.FillRectangle($chargeBody, $bodyRect)
$g.DrawRectangle($darkPen, $bodyRect)
$g.FillRectangle($chargeLight, 26, 42, 76, 10)
$g.FillRectangle($chargeLight, 28, 52, 4, 54)

# metal bands
$g.FillRectangle($chargeBand, 26, 62, 76, 5)
$g.FillRectangle($chargeBand, 26, 92, 76, 5)

# warning triangle
$warning = @(
    [System.Drawing.PointF]::new(64, 68),
    [System.Drawing.PointF]::new(50, 88),
    [System.Drawing.PointF]::new(78, 88)
)
$g.FillPolygon($chargeWarn, $warning)
$g.DrawPolygon($darkThin, $warning)
$g.FillRectangle($dark, 62, 74, 4, 8)
$g.FillRectangle($dark, 62, 84, 4, 2)

# warning light
$g.FillEllipse($chargeGlow, 48, 18, 32, 32)
$g.FillEllipse($chargeRed, 56, 26, 16, 16)
$g.DrawEllipse($darkThin, 56, 26, 16, 16)
$g.DrawLine($darkThin, 64, 26, 64, 18)

# wires
$g.DrawBezier($darkThin, 40, 42, 34, 30, 48, 26, 42, 18)
$g.DrawBezier($darkThin, 88, 42, 94, 30, 80, 26, 86, 18)

$g.Dispose()
$bmp.Save($chargePath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# ---------------------------------------------------------------- stairs ----
$stairsPath = Join-Path $TexDir "LN_Stairs.png"
$bmp = [System.Drawing.Bitmap]::new(128, 128)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.Clear([System.Drawing.Color]::Transparent)

$stairDark   = New-Brush "#3A281B"
$stairWood   = New-Brush "#7A5333"
$stairLight  = New-Brush "#9A6C43"
$stairEdge   = New-Brush "#B98A5C"
$stairShadow = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(45, 0, 0, 0))

$g.FillEllipse($stairShadow, 20, 114, 88, 12)

# side stringers
$leftRail = @(
    [System.Drawing.PointF]::new(18, 120),
    [System.Drawing.PointF]::new(41, 14),
    [System.Drawing.PointF]::new(50, 14),
    [System.Drawing.PointF]::new(32, 120)
)
$rightRail = @(
    [System.Drawing.PointF]::new(110, 120),
    [System.Drawing.PointF]::new(87, 14),
    [System.Drawing.PointF]::new(78, 14),
    [System.Drawing.PointF]::new(96, 120)
)
$g.FillPolygon($stairDark, $leftRail)
$g.FillPolygon($stairDark, $rightRail)
$g.DrawPolygon($darkPen, $leftRail)
$g.DrawPolygon($darkPen, $rightRail)

# treads, narrowing towards the top
for ($i = 0; $i -lt 7; $i++) {
    $half = 44 - ($i * 4)
    $y = 112 - ($i * 14)
    $rect = [System.Drawing.Rectangle]::new((64 - $half), ($y - 11), ($half * 2), 12)
    $brush = if ($i % 2 -eq 0) { $stairWood } else { $stairLight }
    $g.FillRectangle($brush, $rect)
    $g.DrawRectangle($darkThin, $rect)
    $g.FillRectangle($stairEdge, (64 - $half + 2), ($y - 10), ($half * 2 - 4), 2)
}

$g.Dispose()
$bmp.Save($stairsPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

# ------------------------------------------------------- command icons -----
$cmdDir = Join-Path $Root "Textures\UI\Commands"
New-Item -ItemType Directory -Path $cmdDir -Force | Out-Null

function New-ArrowIcon([string]$path, [bool]$up, [string]$hex) {
    $bmp = [System.Drawing.Bitmap]::new(64, 64)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.Clear([System.Drawing.Color]::Transparent)

    $back = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(215, 32, 24, 18))
    $outlinePen = [System.Drawing.Pen]::new([System.Drawing.ColorTranslator]::FromHtml("#1A120C"), 3)
    $arrowBrush = New-Brush $hex
    $glow = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(55, 255, 255, 255))

    $g.FillEllipse($glow, 4, 4, 56, 56)
    $g.FillEllipse($back, 7, 7, 50, 50)
    $g.DrawEllipse($outlinePen, 7, 7, 50, 50)

    if ($up) {
        $points = @(
            [System.Drawing.PointF]::new(32, 13),
            [System.Drawing.PointF]::new(52, 35),
            [System.Drawing.PointF]::new(40, 35),
            [System.Drawing.PointF]::new(40, 51),
            [System.Drawing.PointF]::new(24, 51),
            [System.Drawing.PointF]::new(24, 35),
            [System.Drawing.PointF]::new(12, 35)
        )
    } else {
        $points = @(
            [System.Drawing.PointF]::new(32, 51),
            [System.Drawing.PointF]::new(52, 29),
            [System.Drawing.PointF]::new(40, 29),
            [System.Drawing.PointF]::new(40, 13),
            [System.Drawing.PointF]::new(24, 13),
            [System.Drawing.PointF]::new(24, 29),
            [System.Drawing.PointF]::new(12, 29)
        )
    }

    $g.FillPolygon($arrowBrush, $points)
    $g.DrawPolygon($outlinePen, $points)

    $g.Dispose()
    $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

$upPath = Join-Path $cmdDir "LN_StairsUp.png"
$downPath = Join-Path $cmdDir "LN_StairsDown.png"
New-ArrowIcon $upPath $true "#8FBF5A"
New-ArrowIcon $downPath $false "#D8A052"

# --------------------------------------------------------------- preview ----
$previewPath = Join-Path $AboutDir "Preview.png"
$bmp = [System.Drawing.Bitmap]::new(400, 100)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

$rect = [System.Drawing.Rectangle]::new(0, 0, 400, 100)
$bg = [System.Drawing.Drawing2D.LinearGradientBrush]::new(
    $rect,
    [System.Drawing.ColorTranslator]::FromHtml("#2A1B12"),
    [System.Drawing.ColorTranslator]::FromHtml("#4A2F1E"),
    [single]0
)
$g.FillRectangle($bg, $rect)

$icon = [System.Drawing.Image]::FromFile($bannerPath)
$g.DrawImage($icon, [System.Drawing.Rectangle]::new(18, 14, 72, 72))
$icon.Dispose()

$stairsIcon = [System.Drawing.Image]::FromFile($stairsPath)
$g.DrawImage($stairsIcon, [System.Drawing.Rectangle]::new(326, 18, 64, 64))
$stairsIcon.Dispose()

$titleFont = [System.Drawing.Font]::new("Segoe UI Semibold", [single]21, [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
$subFont   = [System.Drawing.Font]::new("Segoe UI", [single]11, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)

$g.DrawString("Latte Night Starter", $titleFont, $cream, [System.Drawing.PointF]::new(104, 20))
$g.FillRectangle($gold, 106, 51, 210, 1)
$g.DrawString("1.7 - Ukrainian multi-storey mod", $subFont, $gold, [System.Drawing.PointF]::new(106, 60))

$g.Dispose()
$bmp.Save($previewPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()

Write-Host "Wrote $bannerPath"
Write-Host "Wrote $chargePath"
Write-Host "Wrote $stairsPath"
Write-Host "Wrote $upPath"
Write-Host "Wrote $downPath"
Write-Host "Wrote $previewPath"
