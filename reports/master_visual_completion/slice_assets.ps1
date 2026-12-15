Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = "Stop"

$brain = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$cohere = "D:\antigravity workspace\game\merge_bubbles\cohere"

New-Item -ItemType Directory -Force -Path "$cohere\assets\textures\map" | Out-Null
New-Item -ItemType Directory -Force -Path "$cohere\assets\textures\map\territories" | Out-Null
New-Item -ItemType Directory -Force -Path "$cohere\assets\textures\pearls" | Out-Null
New-Item -ItemType Directory -Force -Path "$cohere\assets\textures\themes\previews" | Out-Null

function ClampInt([int]$v, [int]$lo, [int]$hi) {
    if ($v -lt $lo) { return $lo }
    if ($v -gt $hi) { return $hi }
    return $v
}

function Save-HighQualityPng($srcBmp, [System.Drawing.Rectangle]$cropRect, [int]$outW, [int]$outH, [string]$outPath) {
    $out = New-Object System.Drawing.Bitmap($outW, $outH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($out)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $dest = New-Object System.Drawing.Rectangle(0, 0, $outW, $outH)
    $g.DrawImage($srcBmp, $dest, $cropRect, [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()
    $out.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $out.Dispose()
}

function Matte-Floodfill-Crop($srcBmp, [System.Drawing.Rectangle]$roi, [bool]$isDarkBg, [double]$hardThresh, [double]$softThresh, [int]$outSize, [string]$outPath, [bool]$tightCrop = $true) {
    $w = $roi.Width
    $h = $roi.Height
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.DrawImage($srcBmp, (New-Object System.Drawing.Rectangle(0, 0, $w, $h)), $roi, [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()

    $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
    $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadWrite, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $stride = $data.Stride
    $bytes = New-Object byte[] ($stride * $h)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $bytes, 0, $bytes.Length)

    $cx1 = 2; $cy1 = 2
    $cx2 = ($w - 3); $cy2 = ($h - 3)
    $bgB = ($bytes[$cy1 * $stride + $cx1 * 4] + $bytes[$cy1 * $stride + $cx2 * 4] + $bytes[$cy2 * $stride + $cx1 * 4] + $bytes[$cy2 * $stride + $cx2 * 4]) / 4.0
    $bgG = ($bytes[$cy1 * $stride + $cx1 * 4 + 1] + $bytes[$cy1 * $stride + $cx2 * 4 + 1] + $bytes[$cy2 * $stride + $cx1 * 4 + 1] + $bytes[$cy2 * $stride + $cx2 * 4 + 1]) / 4.0
    $bgR = ($bytes[$cy1 * $stride + $cx1 * 4 + 2] + $bytes[$cy1 * $stride + $cx2 * 4 + 2] + $bytes[$cy2 * $stride + $cx1 * 4 + 2] + $bytes[$cy2 * $stride + $cx2 * 4 + 2]) / 4.0

    $visited = New-Object bool[] ($w * $h)
    $queue = New-Object 'System.Collections.Generic.Queue[int]'

    for ($x = 0; $x -lt $w; $x++) {
        $queue.Enqueue($x)
        $queue.Enqueue(($h - 1) * $w + $x)
    }
    for ($y = 1; $y -lt ($h - 1); $y++) {
        $queue.Enqueue($y * $w)
        $queue.Enqueue($y * $w + ($w - 1))
    }

    while ($queue.Count -gt 0) {
        $pos = $queue.Dequeue()
        if ($visited[$pos]) { continue }
        $visited[$pos] = $true
        $x = $pos % $w
        $y = [int][Math]::Floor($pos / $w)
        $idx = $y * $stride + $x * 4
        $b = $bytes[$idx]; $gr = $bytes[$idx + 1]; $r = $bytes[$idx + 2]

        $dist = [Math]::Sqrt(($r - $bgR)*($r - $bgR) + ($gr - $bgG)*($gr - $bgG) + ($b - $bgB)*($b - $bgB))
        $lum = ($r + $gr + $b) / 3.0
        $match = if ($isDarkBg) { $lum -le $softThresh } else { $dist -le $softThresh }
        if ($match) {
            if (($isDarkBg -and $lum -le $hardThresh) -or (-not $isDarkBg -and $dist -le $hardThresh)) {
                $bytes[$idx + 3] = 0
            } else {
                $t = if ($isDarkBg) { ($lum - $hardThresh) / ($softThresh - $hardThresh) } else { ($dist - $hardThresh) / ($softThresh - $hardThresh) }
                $bytes[$idx + 3] = [byte](ClampInt ([int]($t * 255)) 0 255)
            }
            if ($x -gt 0) { $n = $pos - 1; if (-not $visited[$n]) { $queue.Enqueue($n) } }
            if ($x -lt ($w - 1)) { $n = $pos + 1; if (-not $visited[$n]) { $queue.Enqueue($n) } }
            if ($y -gt 0) { $n = $pos - $w; if (-not $visited[$n]) { $queue.Enqueue($n) } }
            if ($y -lt ($h - 1)) { $n = $pos + $w; if (-not $visited[$n]) { $queue.Enqueue($n) } }
        }
    }

    $minX = $w; $minY = $h; $maxX = -1; $maxY = -1
    for ($y = 0; $y -lt $h; $y++) {
        for ($x = 0; $x -lt $w; $x++) {
            $a = $bytes[$y * $stride + $x * 4 + 3]
            if ($a -gt 24) {
                if ($x -lt $minX) { $minX = $x }
                if ($x -gt $maxX) { $maxX = $x }
                if ($y -lt $minY) { $minY = $y }
                if ($y -gt $maxY) { $maxY = $y }
            }
        }
    }

    [System.Runtime.InteropServices.Marshal]::Copy($bytes, 0, $data.Scan0, $bytes.Length)
    $bmp.UnlockBits($data)

    if ($tightCrop -and $maxX -gt $minX -and $maxY -gt $minY) {
        $bw = $maxX - $minX + 1
        $bh = $maxY - $minY + 1
        $side = [int]([Math]::Max($bw, $bh) * 1.12)
        $cx = ($minX + $maxX) * 0.5
        $cy = ($minY + $maxY) * 0.5
        $cropX = [int]($cx - $side * 0.5)
        $cropY = [int]($cy - $side * 0.5)
        $out = New-Object System.Drawing.Bitmap($outSize, $outSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $og = [System.Drawing.Graphics]::FromImage($out)
        $og.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $og.Clear([System.Drawing.Color]::Transparent)
        $sx = [Math]::Max(0, $cropX)
        $sy = [Math]::Max(0, $cropY)
        $ex = [Math]::Min($w, ($cropX + $side))
        $ey = [Math]::Min($h, ($cropY + $side))
        $dx = [single](($sx - $cropX) * ($outSize / [double]$side))
        $dy = [single](($sy - $cropY) * ($outSize / [double]$side))
        $dw = [single](($ex - $sx) * ($outSize / [double]$side))
        $dh = [single](($ey - $sy) * ($outSize / [double]$side))
        $destF = New-Object System.Drawing.RectangleF($dx, $dy, $dw, $dh)
        $srcF = New-Object System.Drawing.RectangleF([single]$sx, [single]$sy, [single]($ex - $sx), [single]($ey - $sy))
        $og.DrawImage($bmp, $destF, $srcF, [System.Drawing.GraphicsUnit]::Pixel)
        $og.Dispose()
        $out.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
        $out.Dispose()
    } else {
        Save-HighQualityPng $bmp (New-Object System.Drawing.Rectangle(0, 0, $w, $h)) $outSize $outSize $outPath
    }
    $bmp.Dispose()
}

function Find-Sphere-Crop($srcBmp, [System.Drawing.Rectangle]$roi, [int]$outSize, [string]$outPath) {
    $w = $roi.Width; $h = $roi.Height
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.DrawImage($srcBmp, (New-Object System.Drawing.Rectangle(0, 0, $w, $h)), $roi, [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()

    $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
    $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $stride = $data.Stride
    $bytes = New-Object byte[] ($stride * $h)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $bytes, 0, $bytes.Length)
    $bmp.UnlockBits($data)

    $idxCorner = 2 * $stride + 2 * 4
    $cB = $bytes[$idxCorner]; $cG = $bytes[$idxCorner+1]; $cR = $bytes[$idxCorner+2]
    $minX = $w; $minY = $h; $maxX = 0; $maxY = 0
    for ($y = 4; $y -lt ($h - 4); $y++) {
        for ($x = 4; $x -lt ($w - 4); $x++) {
            $idx = $y * $stride + $x * 4
            $dist = [Math]::Sqrt(($bytes[$idx+2]-$cR)*($bytes[$idx+2]-$cR) + ($bytes[$idx+1]-$cG)*($bytes[$idx+1]-$cG) + ($bytes[$idx]-$cB)*($bytes[$idx]-$cB))
            if ($dist -gt 28) {
                if ($x -lt $minX) { $minX = $x }
                if ($x -gt $maxX) { $maxX = $x }
                if ($y -lt $minY) { $minY = $y }
                if ($y -gt $maxY) { $maxY = $y }
            }
        }
    }
    $bw = $maxX - $minX; $bh = $maxY - $minY
    $inset = [int]([Math]::Max($bw, $bh) * 0.015)
    $crop = New-Object System.Drawing.Rectangle(($minX + $inset), ($minY + $inset), ($bw - $inset*2), ($bh - $inset*2))
    Save-HighQualityPng $bmp $crop $outSize $outSize $outPath
    $bmp.Dispose()
    Write-Output "Sphere crop ${outPath}: min=($minX,$minY) max=($maxX,$maxY)"
}

# 1. Home Icons 2x1
$iconsBmp = [System.Drawing.Bitmap]::FromFile("$brain\home_icons_sheet_2x1_v2_1797241859299.jpg")
$iw = $iconsBmp.Width; $ih = $iconsBmp.Height
$halfW = [int]($iw / 2)
$rIcon1 = New-Object System.Drawing.Rectangle(6, 6, ($halfW - 12), ($ih - 12))
$rIcon2 = New-Object System.Drawing.Rectangle(($halfW + 6), 6, ($iw - $halfW - 12), ($ih - 12))
Matte-Floodfill-Crop $iconsBmp $rIcon1 $false 28.0 54.0 256 "$cohere\assets\textures\map\icon_adventure_map.png" $true
Matte-Floodfill-Crop $iconsBmp $rIcon2 $false 28.0 54.0 256 "$cohere\assets\textures\map\icon_treasure_chest.png" $true
$iconsBmp.Dispose()

# 2. Magical Ocean Pearls 2x2
$pearlSheet = [System.Drawing.Bitmap]::FromFile("$brain\magical_ocean_pearls_texture_sheet_1797241778089.jpg")
$pw = $pearlSheet.Width; $ph = $pearlSheet.Height
$qw = [int]($pw / 2); $qh = [int]($ph / 2)
$rTL = New-Object System.Drawing.Rectangle(0, 0, ($qw - 4), ($qh - 4))
$rTR = New-Object System.Drawing.Rectangle(($qw + 4), 0, ($pw - $qw - 4), ($qh - 4))
$rBL = New-Object System.Drawing.Rectangle(8, ($qh + 8), ($qw - 16), ($ph - $qh - 16))
$rBR = New-Object System.Drawing.Rectangle(($qw + 8), ($qh + 8), ($pw - $qw - 16), ($ph - $qh - 16))
Find-Sphere-Crop $pearlSheet $rTL 512 "$cohere\assets\textures\pearls\ocean_pearl_albedo.png"
Find-Sphere-Crop $pearlSheet $rTR 512 "$cohere\assets\textures\pearls\ocean_royal_pearl_albedo.png"
Save-HighQualityPng $pearlSheet $rBL 512 512 "$cohere\assets\textures\pearls\ocean_pearl_relief.png"
Matte-Floodfill-Crop $pearlSheet $rBR $true 12.0 34.0 512 "$cohere\assets\textures\pearls\ocean_pearl_particles.png" $false
$pearlSheet.Dispose()

# 3. Heaven Territories (2 completed before HTTP 429)
$cg = [System.Drawing.Bitmap]::FromFile("$brain\heaven_cloud_garden_1797241860630.jpg")
$rCG = New-Object System.Drawing.Rectangle(0, 0, $cg.Width, $cg.Height)
Save-HighQualityPng $cg $rCG 1080 1920 "$cohere\assets\textures\themes\heaven_cloud_garden.png"
Save-HighQualityPng $cg $rCG 1080 1920 "$cohere\assets\textures\map\territories\heaven_cloud_garden.png"
Save-HighQualityPng $cg $rCG 200 310 "$cohere\assets\textures\themes\previews\heaven_cloud_garden.png"
$cg.Dispose()

$fp = [System.Drawing.Bitmap]::FromFile("$brain\heaven_floating_paradise_1797241861636.jpg")
$rFP = New-Object System.Drawing.Rectangle(0, 0, $fp.Width, $fp.Height)
Save-HighQualityPng $fp $rFP 1080 1920 "$cohere\assets\textures\themes\heaven_floating_paradise.png"
Save-HighQualityPng $fp $rFP 1080 1920 "$cohere\assets\textures\map\territories\heaven_floating_paradise.png"
Save-HighQualityPng $fp $rFP 200 310 "$cohere\assets\textures\themes\previews\heaven_floating_paradise.png"
$fp.Dispose()

Write-Output "SLICING_DONE"
