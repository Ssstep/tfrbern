Add-Type -AssemblyName System.Drawing

$decDir = "c:\Users\ssste\Desktop\The fire rises Bernkastel USA\gfx\interface\decisions"
$leadersDir = "c:\Users\ssste\Desktop\The fire rises Bernkastel USA\gfx\leaders\USA"
$fmt = [System.Drawing.Imaging.ImageFormat]::Png

Write-Host "=== 1. BUILDING GRAND CATBOX UI BACKGROUND (500x790) ==="

$w = 500
$h = 790
$bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

# 1. Base deep indigo-night gradient
$baseBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
    [System.Drawing.PointF]::new(0.0, 0.0),
    [System.Drawing.PointF]::new(0.0, [float]$h),
    [System.Drawing.Color]::FromArgb(255, 11, 13, 23),
    [System.Drawing.Color]::FromArgb(255, 7, 8, 15)
)
$g.FillRectangle($baseBrush, 0, 0, $w, $h)
$baseBrush.Dispose()

Write-Host "=== 0. CLEANING BAKED TEXT FROM bern_gui_architecture_bg.png ==="
$existingArchPath = "$decDir\bern_gui_architecture_bg.png"
if (Test-Path $existingArchPath) {
    $archSrc = [System.Drawing.Bitmap]::FromFile($existingArchPath)
    $archClean = New-Object System.Drawing.Bitmap($archSrc.Width, $archSrc.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $ag = [System.Drawing.Graphics]::FromImage($archClean)
    $ag.DrawImage($archSrc, 0, 0, $archSrc.Width, $archSrc.Height)
    $archSrc.Dispose()

    # 1) Erase baked title "АРХИТЕКТУРА ИСПОЛНИТЕЛЬНОЙ ВЛАСТИ ВЕДЬМЫ ЧУДЕС" above banner
    $skyBr = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 20, 22, 28))
    $ag.FillRectangle($skyBr, 114, 152, 314, 21)
    $skyBr.Dispose()

    # 2) Erase baked "ПРЕЗИДЕНТ ФРЕДЕРИКА БЕРНКАСТЕЛЬ..." in center crystal banner
    $bannerBr = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        [System.Drawing.PointF]::new(0.0, 185.0),
        [System.Drawing.PointF]::new(0.0, 232.0),
        [System.Drawing.Color]::FromArgb(255, 36, 33, 62),
        [System.Drawing.Color]::FromArgb(255, 44, 41, 78)
    )
    $ag.FillRectangle($bannerBr, 188, 185, 156, 46)
    $bannerBr.Dispose()

    # 3) Erase baked plaque subtitles under the 3 pillars (covering y=365..406 cleanly inside plaque boxes)
    $plaqueBlue = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 56, 86, 122))
    $ag.FillRectangle($plaqueBlue, 64, 368, 122, 38)
    $plaqueBlue.Dispose()

    $plaqueRed = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 104, 42, 60))
    $ag.FillRectangle($plaqueRed, 200, 368, 134, 38)
    $plaqueRed.Dispose()

    $plaqueGrey = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 54, 62, 70))
    $ag.FillRectangle($plaqueGrey, 352, 368, 118, 38)
    $plaqueGrey.Dispose()

    # 4) Erase baked bottom chessboard rim subtitle
    $rimBr = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 56, 68, 84))
    $ag.FillRectangle($rimBr, 110, 507, 315, 15)
    $rimBr.Dispose()

    $ag.Dispose()
    $archClean.Save($existingArchPath, $fmt)
    $archClean.Dispose()
    Write-Host "Cleaned baked Russian text from bern_gui_architecture_bg.png"
}

# 2. Draw cleaned architecture art if present, with heavy dimming (65% darkness + cold indigo tint #0b0d17)
if (Test-Path $existingArchPath) {
    $existing = [System.Drawing.Bitmap]::FromFile($existingArchPath)
    # Draw stretched to cover top dome and pillars
    $g.DrawImage($existing, 0, 0, $w, [Math]::Min(550, $existing.Height))
    $existing.Dispose()

    # Dimming overlay: 65% darkness + cold indigo tint (#0b0d17 at alpha ~185)
    $dimBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(185, 11, 13, 23))
    $g.FillRectangle($dimBrush, 0, 0, $w, 550)
    $dimBrush.Dispose()
}

# 3. Semi-transparent dark terminal panels (#090b12, alpha 225) strictly matching .gui coordinates

$panelFill = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(225, 9, 11, 18))
$slotFill = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(240, 13, 16, 26))

# Panel 1: Upper Gamemaster & Meta-Indicators (y = 45..232)
# Relative to bg (x = GUI.x - 5): x = 7, y = 45, w = 486, h = 188
$topPanelRect = New-Object System.Drawing.Rectangle(7, 45, 486, 188)
$g.FillRectangle($panelFill, $topPanelRect)
$topBorderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(180, 65, 45, 105), 1)
$g.DrawRectangle($topBorderPen, $topPanelRect)
$topBorderPen.Dispose()

# Panel 2: Three Inquisition Pillar Cards (y = 240..435, h = 195)
# Erika (Cyan) - GUI: x = 22 -> relative: x = 17, w = 148, h = 195
$erikaRect = New-Object System.Drawing.Rectangle(17, 240, 148, 195)
$g.FillRectangle($panelFill, $erikaRect)
$erikaBorderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 0, 229, 255), 1)
$g.DrawRectangle($erikaBorderPen, $erikaRect)
$erikaBorderPen.Dispose()

# Dlanor (Crimson) - GUI: x = 186 -> relative: x = 181, w = 148, h = 195
$dlanorRect = New-Object System.Drawing.Rectangle(181, 240, 148, 195)
$g.FillRectangle($panelFill, $dlanorRect)
$dlanorBorderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 255, 42, 85), 1)
$g.DrawRectangle($dlanorBorderPen, $dlanorRect)
$dlanorBorderPen.Dispose()

# Willard (Amber) - GUI: x = 350 -> relative: x = 345, w = 148, h = 195
$willardRect = New-Object System.Drawing.Rectangle(345, 240, 148, 195)
$g.FillRectangle($panelFill, $willardRect)
$willardBorderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 255, 176, 32), 1)
$g.DrawRectangle($willardBorderPen, $willardRect)
$willardBorderPen.Dispose()

# Panel 3: Clair Chessboard Tray (y = 442..550, h = 110)
# GUI: x = 12 -> relative: x = 7, w = 486, h = 110
$trayRect = New-Object System.Drawing.Rectangle(7, 442, 486, 110)
$g.FillRectangle($panelFill, $trayRect)
$trayGoldPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(220, 212, 165, 75), 1)
$trayPurpPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(180, 168, 56, 208), 1)
$g.DrawRectangle($trayGoldPen, $trayRect)
$g.DrawRectangle($trayPurpPen, 9, 444, 482, 106)
$trayGoldPen.Dispose()
$trayPurpPen.Dispose()

# Panel 4: Grand Gameboard Matrix (y = 558..780, h = 225)
# GUI: x = 10 -> relative: x = 5, w = 490, h = 225
$matrixRect = New-Object System.Drawing.Rectangle(5, 558, 490, 225)
$g.FillRectangle($panelFill, $matrixRect)
$matrixBorderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(200, 58, 40, 80), 1)
$g.DrawRectangle($matrixBorderPen, $matrixRect)
$matrixBorderPen.Dispose()

# Subtle Chessboard Grid pattern on Matrix background
$chessPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(18, 255, 255, 255), 1)
for ($cx = 15; $cx -lt 485; $cx += 35) {
    $g.DrawLine($chessPen, $cx, 560, $cx, 780)
}
for ($cy = 565; $cy -lt 780; $cy += 35) {
    $g.DrawLine($chessPen, 10, $cy, 485, $cy)
}
$chessPen.Dispose()

# 5 Telemetry Slots inside the Matrix
$slots = @(
    @{ Y = 566; H = 38; Pen = [System.Drawing.Color]::FromArgb(140, 0, 229, 255) },   # Main Core (Cyan)
    @{ Y = 608; H = 38; Pen = [System.Drawing.Color]::FromArgb(140, 180, 48, 224) }, # PEADs (Purple)
    @{ Y = 650; H = 38; Pen = [System.Drawing.Color]::FromArgb(140, 255, 176, 32) }, # Mint (Gold)
    @{ Y = 692; H = 38; Pen = [System.Drawing.Color]::FromArgb(140, 180, 48, 224) }, # Impound (Purple)
    @{ Y = 734; H = 44; Pen = [System.Drawing.Color]::FromArgb(140, 255, 42, 85) }   # Schelling (Red)
)

foreach ($slot in $slots) {
    $sRect = New-Object System.Drawing.Rectangle(9, $slot.Y, 482, $slot.H)
    $g.FillRectangle($slotFill, $sRect)
    $sPen = New-Object System.Drawing.Pen($slot.Pen, 1)
    $g.DrawRectangle($sPen, $sRect)
    $sPen.Dispose()
}

# Outer UI frame bevel (Dark Steel #242834)
$outerPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 36, 40, 52), 1.5)
$g.DrawRectangle($outerPen, 1, 1, $w - 2, $h - 2)
$outerPen.Dispose()

$panelFill.Dispose()
$slotFill.Dispose()
$g.Dispose()

$bgOutPath = "$decDir\bern_gui_catbox_grand_bg.png"
$bmp.Save($bgOutPath, $fmt)
$bmp.Dispose()
Write-Host "Created bern_gui_catbox_grand_bg.png (500x790)"


Write-Host "`n=== 2. RUNNING CANONICAL UMINEKO PORTRAITS PIPELINE ==="
& (Join-Path $PSScriptRoot "build_canonical_portraits.ps1")

# Small Bernkastel leader portrait (80x96) crisp downscale from portrait_frederica_bernkastel.png (no muddy yellow wash)
$bernLeaderSrc = [System.Drawing.Bitmap]::FromFile((Resolve-Path "$leadersDir\portrait_frederica_bernkastel.png").Path)
$bernSmall = New-Object System.Drawing.Bitmap(80, 96, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$bsg = [System.Drawing.Graphics]::FromImage($bernSmall)
$bsg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$bsg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$bsg.DrawImage($bernLeaderSrc, (New-Object System.Drawing.Rectangle(0, 0, 80, 96)), (New-Object System.Drawing.Rectangle(0, 8, $bernLeaderSrc.Width, [int]($bernLeaderSrc.Width * 96 / 80))), [System.Drawing.GraphicsUnit]::Pixel)
$outerBern = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 36, 40, 52), 2)
$innerBern = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255, 184, 64, 224), 1)
$bsg.DrawRectangle($outerBern, 1, 1, 78, 94)
$bsg.DrawRectangle($innerBern, 2, 2, 75, 91)
$outerBern.Dispose(); $innerBern.Dispose(); $bsg.Dispose(); $bernLeaderSrc.Dispose()
$bernSmall.Save("$leadersDir\portrait_frederica_bernkastel_small.png", $fmt)
$bernSmall.Dispose()
Copy-Item "$leadersDir\portrait_frederica_bernkastel_small.png" "$decDir\portrait_frederica_bernkastel_small.png" -Force
Write-Host "Updated portrait_frederica_bernkastel_small.png (80x96)"


Write-Host "`n=== 3. BUILDING INTERACTIVE TUMBLERS (2 FRAMES: OFF / ON) ==="

function Build-Tumbler($fileName, $glowColor, $labelOff, $labelOn) {
    $tw = 160
    $th = 24
    $fw = 80
    $tbmp = New-Object System.Drawing.Bitmap($tw, $th, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $tg = [System.Drawing.Graphics]::FromImage($tbmp)
    $tg.Clear([System.Drawing.Color]::Transparent)
    $tg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $tg.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

    $tFont = New-Object System.Drawing.Font("Arial", 8, [System.Drawing.FontStyle]::Bold)
    $tsf = New-Object System.Drawing.StringFormat
    $tsf.Alignment = [System.Drawing.StringAlignment]::Center
    $tsf.LineAlignment = [System.Drawing.StringAlignment]::Center

    # --- FRAME 1: OFF (Lever Left / Dark) ---
    $f1Bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        [System.Drawing.PointF]::new(0.0, 0.0),
        [System.Drawing.PointF]::new(0.0, [float]$th),
        [System.Drawing.Color]::FromArgb(255, 24, 22, 32),
        [System.Drawing.Color]::FromArgb(255, 12, 10, 18)
    )
    $tg.FillRectangle($f1Bg, 1, 1, $fw - 2, $th - 2)
    $f1Border = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(180, 55, 50, 75), 1)
    $tg.DrawRectangle($f1Border, 1, 1, $fw - 3, $th - 3)

    # Lever slot
    $slotBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 8, 7, 12))
    $tg.FillRectangle($slotBrush, 4, 6, 20, 12)
    $leverOffBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 80, 75, 90))
    $tg.FillRectangle($leverOffBrush, 6, 8, 8, 8)

    # Text OFF
    $textBrushOff = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(200, 140, 135, 160))
    $tg.DrawString($labelOff, $tFont, $textBrushOff, [System.Drawing.RectangleF]::new(24, 0, $fw - 26, $th), $tsf)

    # --- FRAME 2: ON (Lever Right / Glowing) ---
    $f2Bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        [System.Drawing.PointF]::new([float]$fw, 0.0),
        [System.Drawing.PointF]::new([float]$fw, [float]$th),
        [System.Drawing.Color]::FromArgb(255, 36, 25, 48),
        [System.Drawing.Color]::FromArgb(255, 16, 12, 24)
    )
    $tg.FillRectangle($f2Bg, $fw + 1, 1, $fw - 2, $th - 2)
    $f2Border = New-Object System.Drawing.Pen($glowColor, 1)
    $tg.DrawRectangle($f2Border, $fw + 1, 1, $fw - 3, $th - 3)

    # Lever slot
    $tg.FillRectangle($slotBrush, $fw + 4, 6, 20, 12)
    # Glowing lever handle on right
    $leverOnBrush = New-Object System.Drawing.SolidBrush($glowColor)
    $tg.FillRectangle($leverOnBrush, $fw + 14, 8, 8, 8)
    # Glint
    $glintBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $tg.FillRectangle($glintBrush, $fw + 16, 10, 4, 4)

    # Text ON
    $textBrushOn = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $tg.DrawString($labelOn, $tFont, $textBrushOn, [System.Drawing.RectangleF]::new($fw + 24, 0, $fw - 26, $th), $tsf)

    $tbmp.Save("$decDir\$fileName", $fmt)
    $tbmp.Dispose()
    Write-Host "Created $fileName"
}

Build-Tumbler -fileName "bern_tumbler_gold.png"   -glowColor ([System.Drawing.Color]::FromArgb(255, 255, 190, 40))  -labelOff "OFF" -labelOn "ACTIVE"
Build-Tumbler -fileName "bern_tumbler_blue.png"   -glowColor ([System.Drawing.Color]::FromArgb(255, 0, 220, 255))   -labelOff "OFF" -labelOn "ACTIVE"
Build-Tumbler -fileName "bern_tumbler_red.png"    -glowColor ([System.Drawing.Color]::FromArgb(255, 255, 50, 70))   -labelOff "OFF" -labelOn "ACTIVE"
Build-Tumbler -fileName "bern_tumbler_purple.png" -glowColor ([System.Drawing.Color]::FromArgb(255, 190, 70, 255))  -labelOff "OFF" -labelOn "ACTIVE"

Write-Host "ALL GRAPHICS GENERATED SUCCESSFULLY!"
