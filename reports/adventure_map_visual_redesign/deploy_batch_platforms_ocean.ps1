Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = "Stop"

$brain = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$cohere = "D:\antigravity workspace\game\merge_bubbles\cohere"

New-Item -ItemType Directory -Force -Path "$cohere\assets\textures\map\platforms" | Out-Null
New-Item -ItemType Directory -Force -Path "$cohere\assets\textures\map\territories" | Out-Null

function ClampInt([int]$v, [int]$lo, [int]$hi) {
    if ($v -lt $lo) { return $lo }
    if ($v -gt $hi) { return $hi }
    return $v
}

function Matte-Quadrant($srcBmp, [System.Drawing.Rectangle]$roi, [int]$outSize, [string]$outPath, [double[]]$extraSeeds = @()) {
    $w = $roi.Width; $h = $roi.Height
    $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.DrawImage($srcBmp, (New-Object System.Drawing.Rectangle(0, 0, $w, $h)), $roi, [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()

    $rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
    $data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadWrite, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $stride = $data.Stride
    $bytes = New-Object byte[] ($stride * $h)
    [System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $bytes, 0, $bytes.Length)

    $cx1 = 2; $cy1 = 2; $cx2 = $w - 3; $cy2 = $h - 3
    $bgB = ($bytes[$cy1*$stride + $cx1*4] + $bytes[$cy1*$stride + $cx2*4] + $bytes[$cy2*$stride + $cx1*4] + $bytes[$cy2*$stride + $cx2*4]) / 4.0
    $bgG = ($bytes[$cy1*$stride + $cx1*4 + 1] + $bytes[$cy1*$stride + $cx2*4 + 1] + $bytes[$cy2*$stride + $cx1*4 + 1] + $bytes[$cy2*$stride + $cx2*4 + 1]) / 4.0
    $bgR = ($bytes[$cy1*$stride + $cx1*4 + 2] + $bytes[$cy1*$stride + $cx2*4 + 2] + $bytes[$cy2*$stride + $cx1*4 + 2] + $bytes[$cy2*$stride + $cx2*4 + 2]) / 4.0

    $visited = New-Object bool[] ($w * $h)
    $queue = New-Object 'System.Collections.Generic.Queue[int]'
    for ($x = 0; $x -lt $w; $x++) { $queue.Enqueue($x); $queue.Enqueue(($h - 1)*$w + $x) }
    for ($y = 1; $y -lt ($h - 1); $y++) { $queue.Enqueue($y*$w); $queue.Enqueue($y*$w + ($w - 1)) }
    for ($si = 0; $si -lt $extraSeeds.Count; $si += 2) {
        $sx = [int]($w * $extraSeeds[$si]); $sy = [int]($h * $extraSeeds[$si + 1])
        $queue.Enqueue($sy * $w + $sx)
    }

    $hard = 22.0; $soft = 46.0
    while ($queue.Count -gt 0) {
        $pos = $queue.Dequeue()
        if ($visited[$pos]) { continue }
        $visited[$pos] = $true
        $x = $pos % $w; $y = [int][Math]::Floor($pos / $w)
        $i = $y * $stride + $x * 4
        $b = $bytes[$i]; $gr = $bytes[$i+1]; $r = $bytes[$i+2]
        $d = [Math]::Sqrt(($r-$bgR)*($r-$bgR) + ($gr-$bgG)*($gr-$bgG) + ($b-$bgB)*($b-$bgB))
        if ($d -le $soft) {
            if ($d -le $hard) { $bytes[$i+3] = 0 } else {
                $t = ($d - $hard) / ($soft - $hard)
                $bytes[$i+3] = [byte](ClampInt ([int]($t * 255)) 0 255)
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
            if ($bytes[$y*$stride + $x*4 + 3] -gt 20) {
                if ($x -lt $minX) { $minX = $x }; if ($x -gt $maxX) { $maxX = $x }
                if ($y -lt $minY) { $minY = $y }; if ($y -gt $maxY) { $maxY = $y }
            }
        }
    }
    [System.Runtime.InteropServices.Marshal]::Copy($bytes, 0, $data.Scan0, $bytes.Length)
    $bmp.UnlockBits($data)

    $bw = $maxX - $minX + 1; $bh = $maxY - $minY + 1
    $side = [int]([Math]::Max($bw, $bh) * 1.12)
    $cx = ($minX + $maxX) * 0.5; $cy = ($minY + $maxY) * 0.5
    $cropX = [int]($cx - $side*0.5); $cropY = [int]($cy - $side*0.5)
    $sx = [Math]::Max(0, $cropX); $sy = [Math]::Max(0, $cropY)
    $ex = [Math]::Min($w, ($cropX + $side)); $ey = [Math]::Min($h, ($cropY + $side))
    $dx = [single](($sx - $cropX) * ($outSize / [double]$side))
    $dy = [single](($sy - $cropY) * ($outSize / [double]$side))
    $dw = [single](($ex - $sx) * ($outSize / [double]$side))
    $dh = [single](($ey - $sy) * ($outSize / [double]$side))

    $out = New-Object System.Drawing.Bitmap($outSize, $outSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $og = [System.Drawing.Graphics]::FromImage($out)
    $og.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $og.Clear([System.Drawing.Color]::Transparent)
    $og.DrawImage($bmp, (New-Object System.Drawing.RectangleF($dx, $dy, $dw, $dh)), (New-Object System.Drawing.RectangleF([single]$sx, [single]$sy, [single]($ex - $sx), [single]($ey - $sy))), [System.Drawing.GraphicsUnit]::Pixel)
    $og.Dispose()
    $out.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $out.Dispose(); $bmp.Dispose()
}

function Save-Scaled-Map($srcPath, $outPath) {
    $src = [System.Drawing.Bitmap]::FromFile($srcPath)
    $out = New-Object System.Drawing.Bitmap(1080, 1920, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($out)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, 1080, 1920)), (New-Object System.Drawing.Rectangle(0, 0, $src.Width, $src.Height)), [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose(); $src.Dispose()
    $out.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $out.Dispose()
}

function Slice-Sheet($sheetPath, $kingdom, $landmarkSeeds = @()) {
    $sh = [System.Drawing.Bitmap]::FromFile($sheetPath)
    $qw = [int]($sh.Width / 2); $qh = [int]($sh.Height / 2)
    Matte-Quadrant $sh (New-Object System.Drawing.Rectangle(4, 4, ($qw - 8), ($qh - 8))) 256 "$cohere\assets\textures\map\platforms\${kingdom}_completed.png"
    Matte-Quadrant $sh (New-Object System.Drawing.Rectangle(($qw + 4), 4, ($sh.Width - $qw - 8), ($qh - 8))) 256 "$cohere\assets\textures\map\platforms\${kingdom}_current.png"
    Matte-Quadrant $sh (New-Object System.Drawing.Rectangle(4, ($qh + 4), ($qw - 8), ($sh.Height - $qh - 8))) 256 "$cohere\assets\textures\map\platforms\${kingdom}_locked.png"
    Matte-Quadrant $sh (New-Object System.Drawing.Rectangle(($qw + 4), ($qh + 4), ($sh.Width - $qw - 8), ($sh.Height - $qh - 8))) 256 "$cohere\assets\textures\map\platforms\${kingdom}_landmark.png" $landmarkSeeds
    $sh.Dispose()
    Write-Output "PLATFORMS_DONE: $kingdom"
}

Slice-Sheet "$brain\fire_kingdom_pedestals_2x2_1797310656161.jpg" "fire"
Slice-Sheet "$brain\ice_kingdom_pedestals_2x2_1797310726917.jpg" "ice" @(0.42, 0.34)
Slice-Sheet "$brain\heaven_kingdom_pedestals_sheet_v2_1797310754668.jpg" "heaven" @(0.54, 0.34)

Save-Scaled-Map "$brain\ocean_jellyfish_forest_map_final_1797310702865.jpg" "$cohere\assets\textures\map\territories\ocean_jellyfish_forest.png"
Save-Scaled-Map "$brain\ocean_treasure_bay_map_v2_1797310754044.jpg" "$cohere\assets\textures\map\territories\ocean_treasure_bay.png"
Save-Scaled-Map "$brain\ocean_pearl_cavern_map_v2_1797310751846.jpg" "$cohere\assets\textures\map\territories\ocean_pearl_cavern.png"
Save-Scaled-Map "$brain\ocean_midnight_map_1797310723126.jpg" "$cohere\assets\textures\map\territories\ocean_midnight.png"
Write-Output "OCEAN_6_OF_6_AND_ALL_16_PLATFORMS_DONE"
