Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = "Stop"

$srcPath = "C:\Users\rushank\Downloads\Gemini_Generated_Image_f56bf6d19235efb6.png"
if (-not (Test-Path $srcPath)) {
    throw "Source hammer spritesheet not found: $srcPath"
}

$rawCopyDir = "D:\antigravity workspace\game\merge_bubbles\reports\magic_hammer_booster\raw"
$reportDir  = "D:\antigravity workspace\game\merge_bubbles\reports\magic_hammer_booster"
$texHeroDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\hammer"
$texFrmDir  = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\hammer\frames"
$texHudDir  = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\ui_hud"

foreach ($d in @($rawCopyDir, $reportDir, $texHeroDir, $texFrmDir, $texHudDir)) {
    New-Item -ItemType Directory -Force -Path $d | Out-Null
}
Copy-Item $srcPath (Join-Path $rawCopyDir "Gemini_Generated_Image_f56bf6d19235efb6.png") -Force

$sheet = [System.Drawing.Bitmap]::FromFile($srcPath)
$cw = [int]($sheet.Width / 4)   # 720
$ch = [int]($sheet.Height / 2)  # 720

function Get-PixelsARGB([System.Drawing.Bitmap]$bmp) {
    $rect = [System.Drawing.Rectangle]::new(0, 0, $bmp.Width, $bmp.Height)
    $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $buf = New-Object byte[] ($bmp.Width * $bmp.Height * 4)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $buf, 0, $buf.Length)
    $bmp.UnlockBits($data)
    return $buf
}

function New-BitmapFromBytes([byte[]]$buf, [int]$w, [int]$h) {
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $rect = [System.Drawing.Rectangle]::new(0, 0, $w, $h)
    $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::WriteOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    [System.Runtime.InteropServices.Marshal]::Copy($buf, 0, $data.Scan0, $buf.Length)
    $bmp.UnlockBits($data)
    return $bmp
}

function Crop-Cell([System.Drawing.Bitmap]$srcBmp, [int]$col, [int]$row, [int]$w, [int]$h) {
    $cell = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($cell)
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.DrawImage($srcBmp, [System.Drawing.Rectangle]::new(0, 0, $w, $h), [System.Drawing.Rectangle]::new($col * $w, $row * $h, $w, $h), [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()
    return $cell
}

# 1. Extract PURE Hammer Mesh from Cell 0 (r=0, c=0) via Connected Components above y=396
$cell0 = Crop-Cell $sheet 0 0 $cw $ch
$bytes0 = Get-PixelsARGB $cell0

# Restrict region strictly above demo bubble (y < 394)
for ($y = 394; $y -lt $ch; $y++) {
    for ($x = 0; $x -lt $cw; $x++) {
        $idx = ($y * $cw + $x) * 4
        $bytes0[$idx] = 0; $bytes0[$idx+1] = 0; $bytes0[$idx+2] = 0; $bytes0[$idx+3] = 0
    }
}

# Connected component BFS on alpha >= 28 to isolate ONLY the solid 3D hammer from ambient sparks
$visited = New-Object bool[] ($cw * $ch)
$bestPixels = $null
$bestCount = 0
$qX = New-Object System.Collections.Generic.Queue[int]
$qY = New-Object System.Collections.Generic.Queue[int]

for ($y = 40; $y -lt 394; $y++) {
    for ($x = 120; $x -lt 700; $x++) {
        $p = $y * $cw + $x
        if ($visited[$p]) { continue }
        $a = $bytes0[$p * 4 + 3]
        if ($a -lt 28) { continue }

        $comp = New-Object System.Collections.Generic.List[int]
        $visited[$p] = $true
        $qX.Enqueue($x); $qY.Enqueue($y)
        while ($qX.Count -gt 0) {
            $cx = $qX.Dequeue(); $cy = $qY.Dequeue()
            $cp = $cy * $cw + $cx
            $comp.Add($cp)
            foreach ($off in @(@(-1,0),@(1,0),@(0,-1),@(0,1),@(-1,-1),@(1,-1),@(-1,1),@(1,1))) {
                $nx = $cx + $off[0]; $ny = $cy + $off[1]
                if ($nx -ge 0 -and $nx -lt $cw -and $ny -ge 0 -and $ny -lt 394) {
                    $np = $ny * $cw + $nx
                    if (-not $visited[$np] -and $bytes0[$np * 4 + 3] -ge 28) {
                        $visited[$np] = $true
                        $qX.Enqueue($nx); $qY.Enqueue($ny)
                    }
                }
            }
        }
        if ($comp.Count -gt $bestCount) {
            $bestCount = $comp.Count
            $bestPixels = $comp
        }
    }
}

$keepMask = New-Object bool[] ($cw * $ch)
foreach ($p in $bestPixels) { $keepMask[$p] = $true }

# Preserve smooth anti-aliased edge + warm rim glow within 4px of the hammer core
$finalMask = New-Object bool[] ($cw * $ch)
for ($y = 30; $y -lt 394; $y++) {
    for ($x = 110; $x -lt 710; $x++) {
        $p = $y * $cw + $x
        if (-not $keepMask[$p]) { continue }
        for ($dy = -4; $dy -le 4; $dy++) {
            for ($dx = -4; $dx -le 4; $dx++) {
                $nx = $x + $dx; $ny = $y + $dy
                if ($nx -ge 0 -and $nx -lt $cw -and $ny -ge 0 -and $ny -lt 394) {
                    $finalMask[$ny * $cw + $nx] = $true
                }
            }
        }
    }
}

$minX = $cw; $maxX = -1; $minY = $ch; $maxY = -1
$clean0 = New-Object byte[] ($cw * $ch * 4)
for ($y = 0; $y -lt $ch; $y++) {
    for ($x = 0; $x -lt $cw; $x++) {
        $p = $y * $cw + $x
        if ($finalMask[$p]) {
            $idx = $p * 4
            $a = [int]$bytes0[$idx + 3]
            if ($a -gt 6) {
                $clean0[$idx] = $bytes0[$idx]
                $clean0[$idx+1] = $bytes0[$idx+1]
                $clean0[$idx+2] = $bytes0[$idx+2]
                $clean0[$idx+3] = $bytes0[$idx+3]
                if ($a -ge 40) {
                    if ($x -lt $minX) { $minX = $x }
                    if ($x -gt $maxX) { $maxX = $x }
                    if ($y -lt $minY) { $minY = $y }
                    if ($y -gt $maxY) { $maxY = $y }
                }
            }
        }
    }
}
$isolatedBmp = New-BitmapFromBytes $clean0 $cw $ch
$cropW = $maxX - $minX + 1
$cropH = $maxY - $minY + 1
Write-Output "IsolatedHammer componentPixels=$bestCount tightBBox=($minX,$minY)-($maxX,$maxY) size=${cropW}x${cropH}"

# Save 512x512 hammer_hero.png centered nicely around tight bbox (with 12% margin)
$heroSize = 512
$heroBmp = New-Object System.Drawing.Bitmap($heroSize, $heroSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$gh = [System.Drawing.Graphics]::FromImage($heroBmp)
$gh.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$gh.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$gh.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$gh.Clear([System.Drawing.Color]::Transparent)
$maxSpan = [Math]::Max($cropW, $cropH)
$drawSpan = [float]($heroSize * 0.80)
$scHero = $drawSpan / [float]$maxSpan
$dstW = [float]$cropW * $scHero
$dstH = [float]$cropH * $scHero
$dstX = ([float]$heroSize - $dstW) * 0.5
$dstY = ([float]$heroSize - $dstH) * 0.5
$gh.DrawImage($isolatedBmp, [System.Drawing.RectangleF]::new($dstX, $dstY, $dstW, $dstH), [System.Drawing.RectangleF]::new($minX, $minY, $cropW, $cropH), [System.Drawing.GraphicsUnit]::Pixel)
$gh.Dispose()
$heroPath = Join-Path $texHeroDir "hammer_hero.png"
$heroBmp.Save($heroPath, [System.Drawing.Imaging.ImageFormat]::Png)

# Locate bottom of hammer head inside hammer_hero.png for exact impact-anchor metadata
$hb = Get-PixelsARGB $heroBmp
$headSumX = 0.0; $headBotY = 0; $headCnt = 0
for ($y = 0; $y -lt $heroSize; $y++) {
    for ($x = 0; $x -lt [int]($heroSize * 0.52); $x++) {
        $a = $hb[($y * $heroSize + $x) * 4 + 3]
        if ($a -gt 128) {
            if ($y -gt $headBotY) { $headBotY = $y; $headSumX = $x }
            $headCnt++
        }
    }
}
Write-Output "HeroHammer bottomStrikePixel~=($headSumX,$headBotY) center=(256,256)"

# Save 256x256 HUD / UI booster icon (tight crisp framing matching existing 256x256 HUD icons)
$iconSize = 256
$iconBmp = New-Object System.Drawing.Bitmap($iconSize, $iconSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$gi = [System.Drawing.Graphics]::FromImage($iconBmp)
$gi.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$gi.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$gi.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$gi.Clear([System.Drawing.Color]::Transparent)
$iSpan = [float]($iconSize * 0.86)
$scI = $iSpan / [float]$maxSpan
$idW = [float]$cropW * $scI; $idH = [float]$cropH * $scI
$gi.DrawImage($isolatedBmp, [System.Drawing.RectangleF]::new(([float]$iconSize - $idW) * 0.5, ([float]$iconSize - $idH) * 0.5, $idW, $idH), [System.Drawing.RectangleF]::new($minX, $minY, $cropW, $cropH), [System.Drawing.GraphicsUnit]::Pixel)
$gi.Dispose()
$iconPath = Join-Path $texHudDir "ui_booster_hammer.png"
$iconBmp.Save($iconPath, [System.Drawing.Imaging.ImageFormat]::Png)

# 2. Extract & clean all 8 individual animation sequence frames (removing baked blue bubble + watermark)
$cleanFrames = New-Object System.Collections.Generic.List[System.Drawing.Bitmap]
for ($r = 0; $r -lt 2; $r++) {
    for ($c = 0; $c -lt 4; $c++) {
        $idx = $r * 4 + $c
        $cb = Crop-Cell $sheet $c $r $cw $ch
        $px = Get-PixelsARGB $cb
        for ($y = 0; $y -lt $ch; $y++) {
            for ($x = 0; $x -lt $cw; $x++) {
                $i4 = ($y * $cw + $x) * 4
                $b = [int]$px[$i4]; $gC = [int]$px[$i4+1]; $rC = [int]$px[$i4+2]; $a = [int]$px[$i4+3]
                if ($a -lt 8) {
                    $px[$i4] = 0; $px[$i4+1] = 0; $px[$i4+2] = 0; $px[$i4+3] = 0
                    continue
                }
                $erase = $false
                if ($idx -le 2 -and $y -ge 396) { $erase = $true }
                elseif ($idx -eq 3 -and $y -ge 398) { $erase = $true }
                elseif ($idx -eq 4) {
                    # Erase cracked demonstration bubble below y=496 and inside lower bubble dome
                    $dxB = $x - 340.0; $dyB = $y - 575.0
                    if ($y -ge 492 -and ($dxB*$dxB + $dyB*$dyB) -lt (132.0*132.0)) { $erase = $true }
                    elseif ($y -ge 520) { $erase = $true }
                }
                elseif ($idx -eq 5) {
                    # Erase cracked blue bubble debris ring in lower arc
                    if ($y -ge 478 -and $b -gt ($rC + 10)) { $erase = $true }
                    elseif ($y -ge 548) { $erase = $true }
                }
                elseif ($idx -eq 6) {
                    # Erase blue shards at bottom & outer puffs below y=535
                    if ($y -ge 535 -or ($y -ge 435 -and ($x -lt 205 -or $x -gt 520) -and $b -gt ($rC + 8))) { $erase = $true }
                }
                elseif ($idx -eq 7) {
                    # Erase Gemini bottom-right grey star watermark cleanly
                    if ($x -ge 575 -and $y -ge 585) { $erase = $true }
                }
                if ($erase) {
                    $px[$i4] = 0; $px[$i4+1] = 0; $px[$i4+2] = 0; $px[$i4+3] = 0
                }
            }
        }
        $cleaned = New-BitmapFromBytes $px $cw $ch
        $norm = New-Object System.Drawing.Bitmap(512, 512, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $gn = [System.Drawing.Graphics]::FromImage($norm)
        $gn.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $gn.Clear([System.Drawing.Color]::Transparent)
        $gn.DrawImage($cleaned, 0, 0, 512, 512)
        $gn.Dispose()
        $cleaned.Dispose(); $cb.Dispose()
        $fpath = Join-Path $texFrmDir ("hammer_frame_{0}.png" -f $idx)
        $norm.Save($fpath, [System.Drawing.Imaging.ImageFormat]::Png)
        $cleanFrames.Add($norm)
    }
}

# 3. Generate verification contact sheet (checker + dark + light preview of hero/icon + 8 cleaned frames)
$cs = New-Object System.Drawing.Bitmap(1320, 920)
$gcs = [System.Drawing.Graphics]::FromImage($cs)
$gcs.Clear([System.Drawing.Color]::FromArgb(18, 28, 42))
$fnt = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)
$wBr = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::White)
$cBr = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(130, 235, 255))
$dkBr = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(24, 32, 46))
$ltBr = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(238, 242, 248))

$gcs.DrawString("Magic Hammer Extracted Assets - Isolated Hero, HUD Icon & 8 Cleaned Frames (Demo Bubble Removed)", $fnt, $cBr, 20, 14)
$gcs.FillRectangle($dkBr, 20, 52, 256, 256); $gcs.DrawImage($heroBmp, 20, 52, 256, 256); $gcs.DrawString("hammer_hero (dark)", $fnt, $wBr, 24, 314)
$gcs.FillRectangle($ltBr, 296, 52, 256, 256); $gcs.DrawImage($heroBmp, 296, 52, 256, 256); $gcs.DrawString("hammer_hero (light)", $fnt, $wBr, 300, 314)
$gcs.FillRectangle($dkBr, 572, 52, 160, 160); $gcs.DrawImage($iconBmp, 572, 52, 160, 160); $gcs.DrawString("ui_booster_hammer (dark)", $fnt, $wBr, 572, 218)
$gcs.FillRectangle($ltBr, 752, 52, 160, 160); $gcs.DrawImage($iconBmp, 752, 52, 160, 160); $gcs.DrawString("ui_booster_hammer (light)", $fnt, $wBr, 752, 218)

for ($i = 0; $i -lt 8; $i++) {
    $col = $i % 4; $row = [int][Math]::Floor($i / 4.0)
    $x = 20 + $col * 316; $y = 358 + $row * 276
    $gcs.FillRectangle($dkBr, $x, $y, 240, 240)
    $gcs.DrawImage($cleanFrames[$i], $x, $y, 240, 240)
    $gcs.DrawString("Clean Frame $i", $fnt, $wBr, $x + 4, $y + 244)
}

$sheetOut = Join-Path $reportDir "hammer_assets_contact_sheet.png"
$cs.Save($sheetOut, [System.Drawing.Imaging.ImageFormat]::Png)
foreach ($cf in $cleanFrames) { $cf.Dispose() }
$fnt.Dispose(); $wBr.Dispose(); $cBr.Dispose(); $dkBr.Dispose(); $ltBr.Dispose(); $gcs.Dispose(); $cs.Dispose()
$heroBmp.Dispose(); $iconBmp.Dispose(); $isolatedBmp.Dispose(); $cell0.Dispose(); $sheet.Dispose()
Write-Output "HAMMER_ASSETS_READY $sheetOut"