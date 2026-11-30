Add-Type -AssemblyName System.Drawing

$root = "c:\Users\ssste\Desktop\The fire rises Bernkastel USA"
$brainDir = "C:\Users\ssste\.gemini\antigravity\brain\1c6de0ea-f058-4842-96c5-0b3f82aea265"
$tfrGoals = "C:\Program Files (x86)\Steam\steamapps\workshop\content\394360\3350890356\gfx\interface\goals"
$goalsOutDir = Join-Path $root "gfx\interface\goals"
$eventsOutDir = Join-Path $root "gfx\event_pictures"

function Save-Dds-Uncompressed($bmp, $path) {
    $w = $bmp.Width
    $h = $bmp.Height
    $header = New-Object byte[] 128
    $header[0] = 68; $header[1] = 68; $header[2] = 83; $header[3] = 32
    [BitConverter]::GetBytes([uint32]124).CopyTo($header, 4)
    [BitConverter]::GetBytes([uint32]0x0002100F).CopyTo($header, 8)
    [BitConverter]::GetBytes([uint32]$h).CopyTo($header, 12)
    [BitConverter]::GetBytes([uint32]$w).CopyTo($header, 16)
    [BitConverter]::GetBytes([uint32]($w * 4)).CopyTo($header, 20)
    [BitConverter]::GetBytes([uint32]0).CopyTo($header, 24)
    [BitConverter]::GetBytes([uint32]1).CopyTo($header, 28)

    [BitConverter]::GetBytes([uint32]32).CopyTo($header, 76)
    [BitConverter]::GetBytes([uint32]0x00000041).CopyTo($header, 80)
    [BitConverter]::GetBytes([uint32]0).CopyTo($header, 84)
    [BitConverter]::GetBytes([uint32]32).CopyTo($header, 88)
    [BitConverter]::GetBytes([uint32]0x00FF0000).CopyTo($header, 92)
    [BitConverter]::GetBytes([uint32]0x0000FF00).CopyTo($header, 96)
    [BitConverter]::GetBytes([uint32]0x000000FF).CopyTo($header, 100)
    [BitConverter]::GetBytes([int32]-16777216).CopyTo($header, 104)
    [BitConverter]::GetBytes([uint32]0x1000).CopyTo($header, 108)

    $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
    $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $bytes = [Math]::Abs($data.Stride) * $h
    $buf = New-Object byte[] $bytes
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $buf, 0, $bytes)
    $bmp.UnlockBits($data)

    $fs = [System.IO.File]::Create($path)
    $fs.Write($header, 0, 128)
    $fs.Write($buf, 0, $bytes)
    $fs.Dispose()
}

function Strip-StudioGreyBorder($srcBmp) {
    $w = $srcBmp.Width
    $h = $srcBmp.Height
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.DrawImage($srcBmp, 0, 0, $w, $h)
    $g.Dispose()

    $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
    $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadWrite, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $stride = $data.Stride
    $bytes = [Math]::Abs($stride) * $h
    $buf = New-Object byte[] $bytes
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $buf, 0, $bytes)

    $visited = New-Object bool[] ($w * $h)
    $q = New-Object 'System.Collections.Generic.Queue[int]'

    $enqueueIfBg = {
        param($px, $py)
        if ($px -lt 0 -or $px -ge $w -or $py -lt 0 -or $py -ge $h) { return }
        $pxIdx = ($py * $w) + $px
        if ($visited[$pxIdx]) { return }
        $idx = ($py * $stride) + ($px * 4)
        $b = [int]$buf[$idx + 0]; $gg = [int]$buf[$idx + 1]; $r = [int]$buf[$idx + 2]
        $maxC = [Math]::Max($r, [Math]::Max($gg, $b))
        $minC = [Math]::Min($r, [Math]::Min($gg, $b))
        # Studio backdrop is neutral grey (low saturation) and lighter than dark outline
        if (($maxC - $minC) -le 18 -and $maxC -ge 28 -and $maxC -le 175) {
            $visited[$pxIdx] = $true
            $q.Enqueue($pxIdx)
        }
    }

    for ($x = 0; $x -lt $w; $x++) { & $enqueueIfBg $x 0; & $enqueueIfBg $x ($h - 1) }
    for ($y = 0; $y -lt $h; $y++) { & $enqueueIfBg 0 $y; & $enqueueIfBg ($w - 1) $y }

    while ($q.Count -gt 0) {
        $cur = $q.Dequeue()
        $cx = $cur % $w
        $cy = [Math]::Floor($cur / $w)
        $idx = ($cy * $stride) + ($cx * 4)
        $buf[$idx + 0] = 0; $buf[$idx + 1] = 0; $buf[$idx + 2] = 0; $buf[$idx + 3] = 0

        $neighbors = @(
            @(($cx - 1), $cy), @(($cx + 1), $cy),
            @($cx, ($cy - 1)), @($cx, ($cy + 1))
        )
        foreach ($n in $neighbors) {
            $nx = $n[0]; $ny = $n[1]
            if ($nx -ge 0 -and $nx -lt $w -and $ny -ge 0 -and $ny -lt $h) {
                $nid = ($ny * $w) + $nx
                if (-not $visited[$nid]) {
                    $nidx = ($ny * $stride) + ($nx * 4)
                    $b = [int]$buf[$nidx + 0]; $gg = [int]$buf[$nidx + 1]; $r = [int]$buf[$nidx + 2]
                    $maxC = [Math]::Max($r, [Math]::Max($gg, $b))
                    $minC = [Math]::Min($r, [Math]::Min($gg, $b))
                    if (($maxC - $minC) -le 18 -and $maxC -ge 28 -and $maxC -le 175) {
                        $visited[$nid] = $true
                        $q.Enqueue($nid)
                    }
                }
            }
        }
    }

    [System.Runtime.InteropServices.Marshal]::Copy($buf, 0, $data.Scan0, $bytes)
    $bmp.UnlockBits($data)
    return $bmp
}

function Convert-TfrFocusIconDds($srcPath, $dstDdsPath, $tint, $stripGrey = $false) {
    if (-not (Test-Path $srcPath)) {
        throw "Missing focus source: $srcPath"
    }
    $targetW = 160
    $targetH = 140

    $rawSrc = [System.Drawing.Bitmap]::FromFile($srcPath)
    if ($stripGrey) {
        $srcImg = Strip-StudioGreyBorder $rawSrc
        $rawSrc.Dispose()
    } else {
        $srcImg = $rawSrc
    }

    $bmp = New-Object System.Drawing.Bitmap($targetW, $targetH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.Clear([System.Drawing.Color]::Transparent)

    $cropMarginX = [int]($srcImg.Width * 0.06)
    $cropMarginY = [int]($srcImg.Height * 0.06)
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
                if ($distX -lt 16) { $edgeFactor *= [Math]::Min(1.0, [double]$distX / 16.0) }
                if ($y -lt 10) { $edgeFactor *= [Math]::Min(1.0, [double]$y / 10.0) }
                $edgeFactor *= $bottomFade

                $maxC = [Math]::Max($r, [Math]::Max($gVal, $b))
                $darkFade = 1.0
                if ($maxC -lt 22) {
                    $darkFade = 0.0
                } elseif ($maxC -lt 50) {
                    $darkFade = [double]($maxC - 22) / 28.0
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

    Save-Dds-Uncompressed $bmp $dstDdsPath
    $bmp.Dispose()
}

function Render-TfrEventPictureDds($srcPath, $dstDdsPath, $tintR, $tintG, $tintB) {
    if (-not (Test-Path $srcPath)) { throw "Missing event source: $srcPath" }
    $w = 500; $h = 250
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality

    $src = [System.Drawing.Bitmap]::FromFile($srcPath)
    $targetRatio = 2.0
    $srcRatio = [double]$src.Width / [double]$src.Height
    if ($srcRatio -lt $targetRatio) {
        $cw = $src.Width; $ch = [int]($cw / $targetRatio)
        $cx = 0; $cy = [int](($src.Height - $ch) / 2)
    } else {
        $ch = $src.Height; $cw = [int]($ch * $targetRatio)
        $cx = [int](($src.Width - $cw) / 2); $cy = 0
    }
    $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, $w, $h)), (New-Object System.Drawing.Rectangle($cx, $cy, $cw, $ch)), [System.Drawing.GraphicsUnit]::Pixel)
    $src.Dispose()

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

    Save-Dds-Uncompressed $bmp $dstDdsPath
    $bmp.Dispose()
}

$focusReplacements = @(
    @{ Name = "focus_bern_fed_h41_loss"; Source = (Join-Path $brainDir "bern_ico_fed_h41_loss_1796057893885.jpg"); Tint = "crimson"; StripGrey = $false },
    @{ Name = "focus_bern_premium_bond"; Source = (Join-Path $brainDir "bern_ico_premium_bond_1796057904485.jpg"); Tint = "gold"; StripGrey = $false },
    @{ Name = "focus_bern_sec_232_301"; Source = (Join-Path $brainDir "bern_ico_sec_232_301_1796057918119.jpg"); Tint = "purple"; StripGrey = $false },
    @{ Name = "focus_bern_navy_v_egan"; Source = (Join-Path $brainDir "bern_ico_navy_v_egan_1796057888225.jpg"); Tint = "crimson"; StripGrey = $false },
    @{ Name = "focus_bern_sealed_room"; Source = (Join-Path $brainDir "bern_ico_sealed_room_1796057902172.jpg"); Tint = "purple"; StripGrey = $false },
    @{ Name = "focus_bern_nmcc_biscuit"; Source = (Join-Path $brainDir "bern_ico_nmcc_biscuit_1796057916473.jpg"); Tint = "crimson"; StripGrey = $true },
    @{ Name = "focus_bern_14th_amendment"; Source = (Join-Path $tfrGoals "USB\USB_constitutional_revisionism.png"); Tint = "gold"; StripGrey = $false },
    @{ Name = "focus_bern_esf_vault"; Source = (Join-Path $tfrGoals "USB\USB_expand_the_black_budget.png"); Tint = "purple"; StripGrey = $false },
    @{ Name = "focus_bern_knox_verdicts"; Source = (Join-Path $tfrGoals "FRA\FAF_Judge_Jury_Executioner.png"); Tint = "crimson"; StripGrey = $false },
    @{ Name = "focus_bern_slaughter_gavel"; Source = (Join-Path $tfrGoals "USB\USB_justice_reform.png"); Tint = "crimson"; StripGrey = $false },
    @{ Name = "focus_bern_nixon_doomsday"; Source = (Join-Path $tfrGoals "USB\USB_final_chord_of_the_cold_war.png"); Tint = "purple"; StripGrey = $false },
    @{ Name = "focus_bern_casa_injunction"; Source = (Join-Path $tfrGoals "PTF\PTF_Rebalance.png"); Tint = "purple"; StripGrey = $false },
    @{ Name = "focus_bern_korea_1954"; Source = (Join-Path $tfrGoals "JAP\JAP_korean_question.png"); Tint = "cyan"; StripGrey = $false },
    @{ Name = "focus_bern_unsc_vienna"; Source = (Join-Path $tfrGoals "FRA\Petition_UN_Peacekeepers.png"); Tint = "crimson"; StripGrey = $false },
    @{ Name = "focus_bern_loac_scale"; Source = (Join-Path $tfrGoals "GER\GER_pick_up_the_sword_of_damocles.png"); Tint = "gold"; StripGrey = $false },
    @{ Name = "focus_bern_willard_audit"; Source = (Join-Path $tfrGoals "SOV\SOV_bureaucrats_under_watch.png"); Tint = "cyan"; StripGrey = $false },
    @{ Name = "focus_bern_gold_flight_bullion"; Source = (Join-Path $tfrGoals "FRA\FAF_Fall_Back_on_Gold.png"); Tint = "gold"; StripGrey = $false },
    @{ Name = "focus_bern_ieepa_collapse"; Source = (Join-Path $tfrGoals "GER\GER_focus_on_trade_interdiction.png"); Tint = "crimson"; StripGrey = $false },
    @{ Name = "focus_bern_peads_blackbox"; Source = (Join-Path $tfrGoals "USB\USB_expand_the_cia_caligula.png"); Tint = "purple"; StripGrey = $false },
    @{ Name = "focus_bern_no_planned_harmony"; Source = (Join-Path $tfrGoals "FRA\FAF_Purge_Politicians.png"); Tint = "purple"; StripGrey = $false },
    @{ Name = "focus_bern_purple_truth"; Source = (Join-Path $tfrGoals "FRA\FPR_Dissolve_the_National_Congress.png"); Tint = "purple"; StripGrey = $false },
    @{ Name = "focus_bern_exile_erika"; Source = (Join-Path $tfrGoals "USB\USB_watchdog_of_the_world.png"); Tint = "cyan"; StripGrey = $false }
)

foreach ($item in $focusReplacements) {
    $dstDds = Join-Path $goalsOutDir "$($item.Name).dds"
    Convert-TfrFocusIconDds -srcPath $item.Source -dstDdsPath $dstDds -tint $item.Tint -stripGrey $item.StripGrey
    $oldPng = Join-Path $goalsOutDir "$($item.Name).png"
    if (Test-Path $oldPng) {
        Remove-Item -Path $oldPng -Force
    }
}
Write-Host "[OK] Replaced 22 focus icons with face-free 160x140 BGRA8 DDS assets."

$evSpecs = @(
    @{ Out = "report_event_bern_cit_customs_refund.dds"; Src = (Join-Path $brainDir "bern_ev_cit_refund_1796057743382.jpg"); R = 85; G = 15; B = 35 },
    @{ Out = "report_event_bern_iorb_fed_ledger.dds"; Src = (Join-Path $brainDir "bern_ev_iorb_ledger_1796057758234.jpg"); R = 60; G = 20; B = 95 },
    @{ Out = "report_event_bern_seventh_fleet_mist.dds"; Src = (Join-Path $brainDir "bern_ev_seventh_fleet_1796057710522.jpg"); R = 15; G = 55; B = 85 },
    @{ Out = "report_event_bern_olc_pentagon_rift.dds"; Src = (Join-Path $brainDir "bern_ev_olc_pentagon_1796057746418.jpg"); R = 95; G = 20; B = 20 }
)

foreach ($ev in $evSpecs) {
    $dstDds = Join-Path $eventsOutDir $ev.Out
    Render-TfrEventPictureDds -srcPath $ev.Src -dstDdsPath $dstDds -tintR $ev.R -tintG $ev.G -tintB $ev.B
}
Write-Host "[OK] Generated 4 event illustrations as 500x250 BGRA8 DDS assets."
