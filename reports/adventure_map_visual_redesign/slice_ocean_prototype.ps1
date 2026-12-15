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

function Matte-Quadrant($srcBmp, [System.Drawing.Rectangle]$roi, [int]$outSize, [string]$outPath, [bool]$hasInnerArchSeed = $false) {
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
    if ($hasInnerArchSeed) {
        $archX = [int]($w * 0.62); $archY = [int]($h * 0.24)
        $queue.Enqueue($archY * $w + $archX)
    }

    $hard = 24.0; $soft = 48.0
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

$sheet = [System.Drawing.Bitmap]::FromFile("$brain\ocean_kingdom_pedestals_sheet_1797309559728.jpg")
$qw = [int]($sheet.Width / 2); $qh = [int]($sheet.Height / 2)
Matte-Quadrant $sheet (New-Object System.Drawing.Rectangle(4, 4, ($qw - 8), ($qh - 8))) 256 "$cohere\assets\textures\map\platforms\ocean_completed.png"
Matte-Quadrant $sheet (New-Object System.Drawing.Rectangle(($qw + 4), 4, ($sheet.Width - $qw - 8), ($qh - 8))) 256 "$cohere\assets\textures\map\platforms\ocean_current.png"
Matte-Quadrant $sheet (New-Object System.Drawing.Rectangle(4, ($qh + 4), ($qw - 8), ($sheet.Height - $qh - 8))) 256 "$cohere\assets\textures\map\platforms\ocean_locked.png"
Matte-Quadrant $sheet (New-Object System.Drawing.Rectangle(($qw + 4), ($qh + 4), ($sheet.Width - $qw - 8), ($sheet.Height - $qh - 8))) 256 "$cohere\assets\textures\map\platforms\ocean_landmark.png" $true
$sheet.Dispose()

Save-Scaled-Map "$brain\ocean_coral_lagoon_map_1797309557615.jpg" "$cohere\assets\textures\map\territories\ocean_coral_lagoon.png"
Save-Scaled-Map "$brain\ocean_lost_atlantis_map_1797309556890.jpg" "$cohere\assets\textures\map\territories\ocean_lost_atlantis.png"

Write-Output "OCEAN_PROTOTYPE_SLICED_OK"
