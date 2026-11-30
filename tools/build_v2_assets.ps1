Add-Type -AssemblyName System.Drawing

$root = "c:\Users\ssste\Desktop\The fire rises Bernkastel USA"
$brainDir = "C:\Users\ssste\.gemini\antigravity\brain\1c6de0ea-f058-4842-96c5-0b3f82aea265"
$tfrGoals = "C:\Program Files (x86)\Steam\steamapps\workshop\content\394360\3350890356\gfx\interface\goals"
$tfrEvents = "C:\Program Files (x86)\Steam\steamapps\workshop\content\394360\3350890356\gfx\event_pictures"

$goalsOutDir = Join-Path $root "gfx\interface\goals"
$eventsOutDir = Join-Path $root "gfx\event_pictures"
$seOutDir = Join-Path $root "gfx\superevents"
$decOutDir = Join-Path $root "gfx\interface\decisions"

# ==============================================================================
# 1. FOCUS ICONS (35 NEW TFR-STYLE 160x140 SEAMLESS PNGs)
# ==============================================================================
$targetW = 160
$targetH = 140

function Convert-TfrFocusIconSeamless($srcPath, $dstPath, $tint) {
    if (-not (Test-Path $srcPath)) {
        throw "Missing focus source: $srcPath"
    }
    $srcImg = [System.Drawing.Bitmap]::FromFile($srcPath)
    $bmp = New-Object System.Drawing.Bitmap($targetW, $targetH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)

    $cropMarginX = [int]($srcImg.Width * 0.08)
    $cropMarginY = [int]($srcImg.Height * 0.08)
    $cropW = [Math]::Max(16, $srcImg.Width - ($cropMarginX * 2))
    $cropH = [Math]::Max(16, $srcImg.Height - ($cropMarginY * 2))
    $cropRect = New-Object System.Drawing.Rectangle($cropMarginX, $cropMarginY, $cropW, $cropH)
    $destRect = New-Object System.Drawing.Rectangle(4, 2, 152, 118)
    $g.DrawImage($srcImg, $destRect, $cropRect, [System.Drawing.GraphicsUnit]::Pixel)
    $srcImg.Dispose()
    $g.Dispose()

    $rect = New-Object System.Drawing.Rectangle(0, 0, $targetW, $targetH)
    $bmpData = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadWrite, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $bytes = [Math]::Abs($bmpData.Stride) * $targetH
    $rgbValues = New-Object byte[] $bytes
    [System.Runtime.InteropServices.Marshal]::Copy($bmpData.Scan0, $rgbValues, 0, $bytes)

    $stride = $bmpData.Stride
    $tempCopy = [byte[]]$rgbValues.Clone()

    for ($y = 0; $y -lt $targetH; $y++) {
        $isScanline = ($y % 2 -eq 0)
        $bottomFade = 1.0
        if ($y -gt 105) {
            $bottomFade = [Math]::Max(0.0, [double](140 - $y) / 35.0)
            $bottomFade = $bottomFade * $bottomFade
        }

        for ($x = 0; $x -lt $targetW; $x++) {
            $idx = ($y * $stride) + ($x * 4)
            $origA = $tempCopy[$idx + 3]

            if ($origA -gt 5) {
                $r = $tempCopy[$idx + 2]
                $gVal = $tempCopy[$idx + 1]
                $b = $tempCopy[$idx + 0]

                if ($x -gt 0) {
                    $leftIdx = ($y * $stride) + (($x - 1) * 4)
                    $r = [byte][Math]::Min(255, [int]($r * 0.75 + $tempCopy[$leftIdx + 2] * 0.35))
                }
                if ($x -lt ($targetW - 1)) {
                    $rightIdx = ($y * $stride) + (($x + 1) * 4)
                    $b = [byte][Math]::Min(255, [int]($b * 0.75 + $tempCopy[$rightIdx + 0] * 0.35))
                }

                $valR = [double]$r / 255.0
                $valG = [double]$gVal / 255.0
                $valB = [double]$b / 255.0

                if ($valR -lt 0.22) { $valR = [Math]::Max(0.0, $valR * 0.6) } else { $valR = [Math]::Min(1.0, 0.22 + ($valR - 0.22) * 1.25) }
                if ($valG -lt 0.22) { $valG = [Math]::Max(0.0, $valG * 0.6) } else { $valG = [Math]::Min(1.0, 0.22 + ($valG - 0.22) * 1.25) }
                if ($valB -lt 0.22) { $valB = [Math]::Max(0.0, $valB * 0.6) } else { $valB = [Math]::Min(1.0, 0.22 + ($valB - 0.22) * 1.25) }

                switch ($tint) {
                    "purple" {
                        $valR = [Math]::Min(1.0, $valR * 1.08 + 0.04)
                        $valB = [Math]::Min(1.0, $valB * 1.15 + 0.07)
                    }
                    "crimson" {
                        $valR = [Math]::Min(1.0, $valR * 1.20 + 0.08)
                        $valG = [Math]::Max(0.0, $valG * 0.92)
                        $valB = [Math]::Max(0.0, $valB * 0.92)
                    }
                    "cyan" {
                        $valG = [Math]::Min(1.0, $valG * 1.08 + 0.04)
                        $valB = [Math]::Min(1.0, $valB * 1.20 + 0.08)
                    }
                    "gold" {
                        $valR = [Math]::Min(1.0, $valR * 1.18 + 0.06)
                        $valG = [Math]::Min(1.0, $valG * 1.10 + 0.03)
                        $valB = [Math]::Max(0.0, $valB * 0.88)
                    }
                }

                if ($isScanline) {
                    $valR *= 0.88; $valG *= 0.88; $valB *= 0.88
                }

                $rgbValues[$idx + 0] = [byte]($valB * 255.0)
                $rgbValues[$idx + 1] = [byte]($valG * 255.0)
                $rgbValues[$idx + 2] = [byte]($valR * 255.0)

                $distX = [Math]::Min($x, ($targetW - 1) - $x)
                $edgeFactor = 1.0
                if ($distX -lt 18) {
                    $edgeFactor *= [Math]::Min(1.0, [double]$distX / 18.0)
                }
                if ($y -lt 10) {
                    $edgeFactor *= [Math]::Min(1.0, [double]$y / 10.0)
                }
                $edgeFactor *= $bottomFade

                $maxC = [Math]::Max($r, [Math]::Max($gVal, $b))
                $darkFade = 1.0
                if ($maxC -lt 24) {
                    $darkFade = 0.0
                } elseif ($maxC -lt 55) {
                    $darkFade = [double]($maxC - 24) / 31.0
                }

                $finalA = [int]($origA * $edgeFactor * $darkFade)
                $rgbValues[$idx + 3] = [byte][Math]::Max(0, [Math]::Min(255, $finalA))
            } else {
                $rgbValues[$idx + 3] = 0
            }
        }
    }

    [System.Runtime.InteropServices.Marshal]::Copy($rgbValues, 0, $bmpData.Scan0, $bytes)
    $bmp.UnlockBits($bmpData)
    $bmp.Save($dstPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

$newFocusIcons = @(
    @{ Name = "focus_bern_casa_injunction"; Source = (Join-Path $tfrGoals "USB\USB_no_amendment_is_absolute.png"); Tint = "purple" },
    @{ Name = "focus_bern_slaughter_gavel"; Source = (Join-Path $tfrGoals "USC\USC_ensure_court_loyalty.png"); Tint = "crimson" },
    @{ Name = "focus_bern_cook_fed_seal"; Source = (Join-Path $tfrGoals "USC\USC_future_of_federal_reserve.png"); Tint = "crimson" },
    @{ Name = "focus_bern_fomc_tribunal"; Source = (Join-Path $tfrGoals "USC\USC_crush_the_federal_reserve.png"); Tint = "purple" },
    @{ Name = "focus_bern_dpa_priority"; Source = (Join-Path $tfrGoals "USC\USC_expand_the_defense_production_act.png"); Tint = "gold" },
    @{ Name = "focus_bern_exile_erika"; Source = (Join-Path $tfrGoals "USB\USB_end_the_traitors.png"); Tint = "cyan" },
    @{ Name = "focus_bern_esf_vault"; Source = (Join-Path $tfrGoals "USC\USC_all_american_banking_system.png"); Tint = "purple" },
    @{ Name = "focus_bern_aids_vaccine_bar"; Source = (Join-Path $tfrGoals "USB\USB_public_health_safety_act.png"); Tint = "crimson" },
    @{ Name = "focus_bern_premium_bond"; Source = (Join-Path $tfrGoals "USB\USB_clergy_of_finance_and_state.png"); Tint = "gold" },
    @{ Name = "focus_bern_fed_h41_loss"; Source = (Join-Path $tfrGoals "generic\generic_bank.png"); Tint = "crimson" },
    @{ Name = "focus_bern_14th_amendment"; Source = (Join-Path $tfrGoals "USC\USC_god_approved_constitution.png"); Tint = "gold" },
    @{ Name = "focus_bern_eur_cds_short"; Source = (Join-Path $tfrGoals "USB\USB_provide_economic_incentives.png"); Tint = "purple" },
    @{ Name = "focus_bern_isda_repo_break"; Source = (Join-Path $tfrGoals "USC\USC_inflation_annihilation.png"); Tint = "crimson" },
    @{ Name = "focus_bern_ieepa_collapse"; Source = (Join-Path $tfrGoals "USC\USC_smash_the_import_economy.png"); Tint = "crimson" },
    @{ Name = "focus_bern_sec_122"; Source = (Join-Path $tfrGoals "USC\USC_economic_adrenaline_shots.png"); Tint = "cyan" },
    @{ Name = "focus_bern_sec_232_301"; Source = (Join-Path $tfrGoals "USC\USC_economic_patriotism.png"); Tint = "purple" },
    @{ Name = "focus_bern_section_338_anchor"; Source = (Join-Path $tfrGoals "USC\USC_made_in_usa.png"); Tint = "crimson" },
    @{ Name = "focus_bern_ofac_sanctions"; Source = (Join-Path $tfrGoals "USB\USB_destabilize_their_regimes.png"); Tint = "purple" },
    @{ Name = "focus_bern_gold_flight_bullion"; Source = (Join-Path $tfrGoals "USC\USC_gold_dollar.png"); Tint = "gold" },
    @{ Name = "focus_bern_gold_autarky"; Source = (Join-Path $tfrGoals "generic\generic_revive_the_gold_standard.png"); Tint = "gold" },
    @{ Name = "focus_bern_nato_veto"; Source = (Join-Path $tfrGoals "generic\generic_uphold_nato_doctrine.png"); Tint = "cyan" },
    @{ Name = "focus_bern_pacific_umbrella"; Source = (Join-Path $tfrGoals "USB\USB_operation_pacific_rim.png"); Tint = "cyan" },
    @{ Name = "focus_bern_korea_1954"; Source = (Join-Path $tfrGoals "KOR\KOR_securing_our_ports.png"); Tint = "cyan" },
    @{ Name = "focus_bern_rio_veto"; Source = (Join-Path $tfrGoals "USA_shared\USA_secure_the_south.png"); Tint = "purple" },
    @{ Name = "focus_bern_wto_void"; Source = (Join-Path $tfrGoals "USB\USB_global_cooperation.png"); Tint = "purple" },
    @{ Name = "focus_bern_unsc_vienna"; Source = (Join-Path $tfrGoals "USB\USB_appeal_to_the_un.png"); Tint = "crimson" },
    @{ Name = "focus_bern_kahn_ladder"; Source = (Join-Path $tfrGoals "USC\USC_american_nuclear_enhancement.png"); Tint = "crimson" },
    @{ Name = "focus_bern_nixon_doomsday"; Source = (Join-Path $tfrGoals "ATW\ATW_american_armageddon.png"); Tint = "purple" },
    @{ Name = "focus_bern_nmcc_biscuit"; Source = (Join-Path $tfrGoals "USB\USB_control_the_president.png"); Tint = "crimson" },
    @{ Name = "focus_bern_aehf_satellite"; Source = (Join-Path $tfrGoals "USB\USB_ensure_aerospace_dominance.png"); Tint = "cyan" },
    @{ Name = "focus_bern_loac_scale"; Source = (Join-Path $tfrGoals "USB\USB_maintain_constitutionalism.png"); Tint = "gold" },
    @{ Name = "focus_bern_willard_offutt"; Source = (Join-Path $tfrGoals "ATW\ATW_reuse_minutemen_bombs.png"); Tint = "gold" },
    @{ Name = "focus_bern_apex_catbox"; Source = (Join-Path $tfrGoals "USB\USB_a_new_world_order_closed.png"); Tint = "purple" },
    @{ Name = "focus_bern_golden_sunset"; Source = (Join-Path $tfrGoals "USC\USC_resurrect_the_dream.png"); Tint = "gold" },
    @{ Name = "focus_bern_doomsday_2578916"; Source = (Join-Path $tfrGoals "ATW\ATW_accelerate_into_the_end.png"); Tint = "crimson" }
)

foreach ($item in $newFocusIcons) {
    $dst = Join-Path $goalsOutDir "$($item.Name).png"
    Convert-TfrFocusIconSeamless -srcPath $item.Source -dstPath $dst -tint $item.Tint
}
Write-Host "Rendered 35 new TFR-style focus icons."

# ==============================================================================
# 2. EVENT PICTURES (12 x 500x250 PNGs WITH TFR CRT NEWSROOM STYLE)
# ==============================================================================
function Render-TfrEventPicture($srcPath, $dstPath, $overlayPath, $overlayAlpha, $tintR, $tintG, $tintB) {
    if (-not (Test-Path $srcPath)) { throw "Missing event source: $srcPath" }
    $w = 500
    $h = 250
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality

    $src = [System.Drawing.Bitmap]::FromFile($srcPath)
    $targetRatio = 2.0
    $srcRatio = [double]$src.Width / [double]$src.Height
    if ($srcRatio -lt $targetRatio) {
        $cw = $src.Width
        $ch = [int]($cw / $targetRatio)
        $cx = 0
        $cy = [int](($src.Height - $ch) / 2)
    } else {
        $ch = $src.Height
        $cw = [int]($ch * $targetRatio)
        $cx = [int](($src.Width - $cw) / 2)
        $cy = 0
    }
    $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, $w, $h)), (New-Object System.Drawing.Rectangle($cx, $cy, $cw, $ch)), [System.Drawing.GraphicsUnit]::Pixel)
    $src.Dispose()

    if ($overlayPath -and (Test-Path $overlayPath)) {
        $ov = [System.Drawing.Bitmap]::FromFile($overlayPath)
        $ia = New-Object System.Drawing.Imaging.ImageAttributes
        $cm = New-Object System.Drawing.Imaging.ColorMatrix
        $cm.Matrix33 = $overlayAlpha
        $ia.SetColorMatrix($cm)
        $g.DrawImage($ov, (New-Object System.Drawing.Rectangle(0, 0, $w, $h)), 0, 0, $ov.Width, $ov.Height, [System.Drawing.GraphicsUnit]::Pixel, $ia)
        $ia.Dispose()
        $ov.Dispose()
    }

    # Subtle dark vignette + CRT newsroom border
    $tintBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(24, $tintR, $tintG, $tintB))
    $g.FillRectangle($tintBrush, 0, 0, $w, $h)
    $tintBrush.Dispose()

    for ($y = 0; $y -lt $h; $y += 2) {
        $scanPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(22, 0, 0, 0), 1)
        $g.DrawLine($scanPen, 0, $y, $w, $y)
        $scanPen.Dispose()
    }

    $borderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(180, 15, 18, 28), 4)
    $g.DrawRectangle($borderPen, 1, 1, $w - 3, $h - 3)
    $borderPen.Dispose()
    $g.Dispose()

    $bmp.Save($dstPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

$evSpecs = @(
    @{ Out = "report_event_bern_slaughter_scotus.png"; Src = (Join-Path $brainDir "bern_ev_slaughter_scotus_1795655104160.jpg"); Ov = $null; OvA = 0.0; R = 60; G = 20; B = 95 },
    @{ Out = "report_event_bern_cook_fed_hearing.png"; Src = (Join-Path $brainDir "bern_ev_cook_fed_hearing_1795655174331.jpg"); Ov = $null; OvA = 0.0; R = 85; G = 15; B = 35 },
    @{ Out = "report_event_bern_premium_bonds.png"; Src = (Join-Path $brainDir "bern_ev_premium_bonds_1795655106244.jpg"); Ov = $null; OvA = 0.0; R = 70; G = 45; B = 20 },
    @{ Out = "report_event_bern_repo_default.png"; Src = (Join-Path $brainDir "bern_ev_repo_default_1795655119847.jpg"); Ov = $null; OvA = 0.0; R = 95; G = 15; B = 20 },
    @{ Out = "report_event_bern_section_338.png"; Src = (Join-Path $brainDir "bern_ev_section_338_v2_1795655296952.jpg"); Ov = $null; OvA = 0.0; R = 20; G = 40; B = 75 },
    @{ Out = "report_event_bern_wto_void.png"; Src = (Join-Path $brainDir "bern_ev_wto_void_1795655276433.jpg"); Ov = $null; OvA = 0.0; R = 50; G = 20; B = 85 },
    @{ Out = "report_event_bern_nato_veto.png"; Src = (Join-Path $brainDir "bern_ev_nato_veto_1795655328406.jpg"); Ov = $null; OvA = 0.0; R = 30; G = 40; B = 75 },
    @{ Out = "report_event_bern_pacific_treaties.png"; Src = (Join-Path $brainDir "bern_ev_pacific_treaties_1795655279312.jpg"); Ov = $null; OvA = 0.0; R = 15; G = 55; B = 85 },
    @{ Out = "report_event_bern_kahn_nc3.png"; Src = (Join-Path $brainDir "tfr_cockpit_console_bg_1794926183071.jpg"); Ov = (Join-Path $tfrEvents "GER_moscow_nuke.png"); OvA = 0.38; R = 110; G = 10; B = 35 },
    @{ Out = "report_event_bern_loac_refusal.png"; Src = (Join-Path $brainDir "hoi4_tfr_event_dossier_confrontation_1794356436461.jpg"); Ov = (Join-Path $tfrEvents "FRA_nukes.png"); OvA = 0.30; R = 20; G = 50; B = 95 },
    @{ Out = "report_event_bern_gold_flight.png"; Src = (Join-Path $tfrEvents "JAP_economic_crisis.png"); Ov = (Join-Path $brainDir "tfr_idea_willard_golden_rule_1794923480512.jpg"); OvA = 0.35; R = 95; G = 65; B = 15 },
    @{ Out = "report_event_bern_pocket_midnight.png"; Src = (Join-Path $brainDir "tfr_bernkastel_crisis_event_1794356435578.jpg"); Ov = (Join-Path $tfrEvents "USA_money.png"); OvA = 0.30; R = 60; G = 15; B = 80 }
)

foreach ($ev in $evSpecs) {
    Render-TfrEventPicture -srcPath $ev.Src -dstPath (Join-Path $eventsOutDir $ev.Out) -overlayPath $ev.Ov -overlayAlpha $ev.OvA -tintR $ev.R -tintG $ev.G -tintB $ev.B
}
Write-Host "Rendered 12 event pictures (500x250 PNG)."

# ==============================================================================
# 3. SUPEREVENT #2: OUTCOME 2,578,916 (556x320 UNCOMPRESSED 32-BIT BGRA8 DDS)
# ==============================================================================
function Save-Dds-Uncompressed([System.Drawing.Bitmap]$bmp, [string]$outPath) {
    $w = $bmp.Width
    $h = $bmp.Height
    $header = New-Object byte[] 128
    $header[0] = [byte][char]'D'; $header[1] = [byte][char]'D'; $header[2] = [byte][char]'S'; $header[3] = [byte][char]' '
    [BitConverter]::GetBytes([uint32]124).CopyTo($header, 4)
    [BitConverter]::GetBytes([uint32]0x00001007).CopyTo($header, 8)
    [BitConverter]::GetBytes([uint32]$h).CopyTo($header, 12)
    [BitConverter]::GetBytes([uint32]$w).CopyTo($header, 16)
    [BitConverter]::GetBytes([uint32]($w * 4)).CopyTo($header, 20)
    [BitConverter]::GetBytes([uint32]0).CopyTo($header, 24)
    [BitConverter]::GetBytes([uint32]0).CopyTo($header, 28)
    [BitConverter]::GetBytes([uint32]32).CopyTo($header, 76)
    [BitConverter]::GetBytes([uint32]0x00000041).CopyTo($header, 80)
    # 0x00000041 = DDPF_ALPHAPIXELS | DDPF_RGB, FourCC=0 (NO DX10!)
    [BitConverter]::GetBytes([uint32]32).CopyTo($header, 88)
    [BitConverter]::GetBytes([uint32]0x00FF0000).CopyTo($header, 92)
    [BitConverter]::GetBytes([uint32]0x0000FF00).CopyTo($header, 96)
    [BitConverter]::GetBytes([uint32]0x000000FF).CopyTo($header, 100)
    [BitConverter]::GetBytes([uint32]4278190080).CopyTo($header, 104)
    [BitConverter]::GetBytes([uint32]0x00001000).CopyTo($header, 108)

    $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
    $bd = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $pixelLen = $w * $h * 4
    $pixels = New-Object byte[] $pixelLen
    for ($row = 0; $row -lt $h; $row++) {
        $srcPtr = [IntPtr]::Add($bd.Scan0, $row * $bd.Stride)
        [System.Runtime.InteropServices.Marshal]::Copy($srcPtr, $pixels, $row * ($w * 4), $w * 4)
    }
    $bmp.UnlockBits($bd)

    $fs = [System.IO.File]::Open($outPath, [System.IO.FileMode]::Create, [System.IO.FileAccess]::Write)
    $fs.Write($header, 0, 128)
    $fs.Write($pixels, 0, $pixelLen)
    $fs.Close()
}

$seW = 556; $seH = 320
$seBmp = New-Object System.Drawing.Bitmap($seW, $seH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$gSe = [System.Drawing.Graphics]::FromImage($seBmp)
$gSe.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$seSrc = [System.Drawing.Bitmap]::FromFile((Join-Path $brainDir "tfr_duel_lambdadelta_1794926167252.jpg"))
$gSe.DrawImage($seSrc, (New-Object System.Drawing.Rectangle(0, 0, $seW, $seH)), 0, 0, $seSrc.Width, $seSrc.Height, [System.Drawing.GraphicsUnit]::Pixel)
$seSrc.Dispose()
$nukeOv = [System.Drawing.Bitmap]::FromFile((Join-Path $tfrEvents "SOV_launch.png"))
$iaSe = New-Object System.Drawing.Imaging.ImageAttributes
$cmSe = New-Object System.Drawing.Imaging.ColorMatrix
$cmSe.Matrix33 = 0.32
$iaSe.SetColorMatrix($cmSe)
$gSe.DrawImage($nukeOv, (New-Object System.Drawing.Rectangle(0, 0, $seW, $seH)), 0, 0, $nukeOv.Width, $nukeOv.Height, [System.Drawing.GraphicsUnit]::Pixel, $iaSe)
$iaSe.Dispose()
$nukeOv.Dispose()

for ($y = 0; $y -lt $seH; $y += 2) {
    $p = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(30, 0, 0, 0), 1)
    $gSe.DrawLine($p, 0, $y, $seW, $y)
    $p.Dispose()
}
$gSe.DrawRectangle((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(220, 180, 60, 255), 2)), 1, 1, $seW - 3, $seH - 3)
$gSe.Dispose()
Save-Dds-Uncompressed $seBmp (Join-Path $seOutDir "bern_doomsday_superevent.dds")
$seBmp.Dispose()
Write-Host "Rendered Superevent #2 (556x320 BGRA8 DDS no DX10)."

# ==============================================================================
# 4. COSMOLOT 2.0 HUD: 3 TAB BUTTONS + 2 DARK UMINEKO+TFR CONTOUR PANELS
# ==============================================================================
function Build-Hud-Tab-Btn($fileName, $label, $accentColor) {
    $fw = 160; $w = 320; $h = 26
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $font = New-Object System.Drawing.Font("Arial", 8.5, [System.Drawing.FontStyle]::Bold)
    $sf = New-Object System.Drawing.StringFormat
    $sf.Alignment = [System.Drawing.StringAlignment]::Center
    $sf.LineAlignment = [System.Drawing.StringAlignment]::Center

    # Frame 1: Inactive
    $b1 = New-Object System.Drawing.Drawing2D.LinearGradientBrush([System.Drawing.PointF]::new(0,0), [System.Drawing.PointF]::new(0,$h), [System.Drawing.Color]::FromArgb(255,20,24,36), [System.Drawing.Color]::FromArgb(255,10,12,20))
    $g.FillRectangle($b1, 1, 1, $fw - 2, $h - 2)
    $g.DrawRectangle((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255,60,70,95), 1)), 1, 1, $fw - 3, $h - 3)
    $g.DrawString($label, $font, (New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255,170,185,210))), [System.Drawing.RectangleF]::new(0,0,$fw,$h), $sf)

    # Frame 2: Active/Hover
    $b2 = New-Object System.Drawing.Drawing2D.LinearGradientBrush([System.Drawing.PointF]::new($fw,0), [System.Drawing.PointF]::new($fw,$h), [System.Drawing.Color]::FromArgb(255,44,32,68), [System.Drawing.Color]::FromArgb(255,18,16,32))
    $g.FillRectangle($b2, $fw + 1, 1, $fw - 2, $h - 2)
    $g.DrawLine((New-Object System.Drawing.Pen($accentColor, 2)), $fw + 2, 2, $w - 3, 2)
    $g.DrawRectangle((New-Object System.Drawing.Pen($accentColor, 1)), $fw + 1, 1, $fw - 3, $h - 3)
    $g.DrawString($label, $font, [System.Drawing.Brushes]::White, [System.Drawing.RectangleF]::new($fw,0,$fw,$h), $sf)

    $g.Dispose()
    $bmp.Save((Join-Path $decOutDir $fileName), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

Build-Hud-Tab-Btn "bern_gui_tab_1.png" "I. АРХИТЕКТУРА" ([System.Drawing.Color]::FromArgb(255, 215, 140, 255))
Build-Hud-Tab-Btn "bern_gui_tab_2.png" "II. ФРС И ЗОЛОТО" ([System.Drawing.Color]::FromArgb(255, 255, 210, 80))
Build-Hud-Tab-Btn "bern_gui_tab_3.png" "III. МИР И NC3" ([System.Drawing.Color]::FromArgb(255, 0, 230, 255))

function Build-Contour-Panel($fileName, $accentColor) {
    $w = 500; $h = 790
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush([System.Drawing.PointF]::new(0,0), [System.Drawing.PointF]::new(0,$h), [System.Drawing.Color]::FromArgb(255,11,13,22), [System.Drawing.Color]::FromArgb(255,16,12,24))
    $g.FillRectangle($bgBrush, 0, 0, $w, $h)
    $bgBrush.Dispose()

    # Subtle gothic CRT grid & scanlines
    $gridPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(24, 140, 120, 220), 1)
    for ($gx = 25; $gx -lt $w; $gx += 45) { $g.DrawLine($gridPen, $gx, 44, $gx, $h - 10) }
    for ($gy = 44; $gy -lt $h; $gy += 45) { $g.DrawLine($gridPen, 10, $gy, $w - 10, $gy) }
    $gridPen.Dispose()

    for ($sy = 0; $sy -lt $h; $sy += 2) {
        $sp = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(20, 0, 0, 0), 1)
        $g.DrawLine($sp, 0, $sy, $w, $sy)
        $sp.Dispose()
    }

    # Framed cards below tab strip (y=42)
    $cardBg = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(195, 16, 20, 32))
    $cardBorder = New-Object System.Drawing.Pen($accentColor, 1)
    $boxes = @(
        @(12, 46, 476, 170),
        @(12, 226, 476, 220),
        @(12, 456, 476, 320)
    )
    foreach ($b in $boxes) {
        $g.FillRectangle($cardBg, $b[0], $b[1], $b[2], $b[3])
        $g.DrawRectangle($cardBorder, $b[0], $b[1], $b[2], $b[3])
    }
    $g.DrawRectangle((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(200, 90, 100, 140), 2)), 1, 1, $w - 3, $h - 3)
    $cardBg.Dispose()
    $cardBorder.Dispose()
    $g.Dispose()
    $bmp.Save((Join-Path $decOutDir $fileName), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

Build-Contour-Panel "bern_gui_contours_econ_bg.png" ([System.Drawing.Color]::FromArgb(190, 255, 205, 80))
Build-Contour-Panel "bern_gui_contours_nc3_bg.png" ([System.Drawing.Color]::FromArgb(190, 0, 215, 245))
Write-Host "Rendered HUD tab buttons and contour panel backgrounds."
