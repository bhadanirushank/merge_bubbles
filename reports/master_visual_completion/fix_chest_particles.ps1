Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = "Stop"

$brain = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$cohere = "D:\antigravity workspace\game\merge_bubbles\cohere"

function ClampInt([int]$v, [int]$lo, [int]$hi) {
    if ($v -lt $lo) { return $lo }
    if ($v -gt $hi) { return $hi }
    return $v
}

# 1. Clean trapped teal pocket inside icon_treasure_chest.png
$chestPath = "$cohere\assets\textures\map\icon_treasure_chest.png"
$chestBytes = [System.IO.File]::ReadAllBytes($chestPath)
$ms = New-Object System.IO.MemoryStream(, $chestBytes)
$bmp = [System.Drawing.Bitmap]::FromStream($ms)
$w = $bmp.Width; $h = $bmp.Height
$rect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
$data = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadWrite, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$stride = $data.Stride
$px = New-Object byte[] ($stride * $h)
[System.Runtime.InteropServices.Marshal]::Copy($data.Scan0, $px, 0, $px.Length)

for ($y = [int]($h * 0.30); $y -lt [int]($h * 0.56); $y++) {
    for ($x = [int]($w * 0.08); $x -lt [int]($w * 0.34); $x++) {
        $i = $y * $stride + $x * 4
        $a = $px[$i + 3]
        if ($a -eq 0) { continue }
        $b = $px[$i]; $g = $px[$i + 1]; $r = $px[$i + 2]
        # Background teal signature: green/blue significantly exceed red, and low warmth
        if (($g - $r) -gt 14 -and ($b - $r) -gt 10 -and $r -lt 90) {
            $tealness = [Math]::Min(($g - $r), ($b - $r))
            if ($tealness -ge 22) {
                $px[$i + 3] = 0
            } else {
                $fade = ClampInt ([int]((1.0 - ($tealness - 14.0) / 8.0) * $a)) 0 255
                $px[$i + 3] = [byte]$fade
            }
        }
    }
}
[System.Runtime.InteropServices.Marshal]::Copy($px, 0, $data.Scan0, $px.Length)
$bmp.UnlockBits($data)
$bmp.Save($chestPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
$ms.Dispose()

# 2. Extract clean additive-friendly single pearl bead + particle sheet with de-haloed alpha
$sheet = [System.Drawing.Bitmap]::FromFile("$brain\magical_ocean_pearls_texture_sheet_1797241778089.jpg")
$pw = $sheet.Width; $ph = $sheet.Height
$qw = [int]($pw / 2); $qh = [int]($ph / 2)
$brW = $pw - $qw - 16; $brH = $ph - $qh - 16
$brBmp = New-Object System.Drawing.Bitmap($brW, $brH, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($brBmp)
$g.DrawImage($sheet, (New-Object System.Drawing.Rectangle(0, 0, $brW, $brH)), (New-Object System.Drawing.Rectangle(($qw + 8), ($qh + 8), $brW, $brH)), [System.Drawing.GraphicsUnit]::Pixel)
$g.Dispose()
$sheet.Dispose()

# Floodfill with higher soft threshold & un-premultiply black out of glow pixels so halo turns translucent white instead of black!
$rBR = New-Object System.Drawing.Rectangle(0, 0, $brW, $brH)
$dBR = $brBmp.LockBits($rBR, [System.Drawing.Imaging.ImageLockMode]::ReadWrite, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$st = $dBR.Stride
$bBR = New-Object byte[] ($st * $brH)
[System.Runtime.InteropServices.Marshal]::Copy($dBR.Scan0, $bBR, 0, $bBR.Length)
for ($y = 0; $y -lt $brH; $y++) {
    for ($x = 0; $x -lt $brW; $x++) {
        $i = $y * $st + $x * 4
        $b = $bBR[$i]; $gr = $bBR[$i+1]; $r = $bBR[$i+2]
        $mx = [Math]::Max($r, [Math]::Max($gr, $b))
        if ($mx -le 18) {
            $bBR[$i+3] = 0
        } elseif ($mx -lt 110) {
            # Un-premultiply dark background glow into smooth white-aqua alpha
            $af = ($mx - 18.0) / (110.0 - 18.0)
            $bBR[$i+3] = [byte](ClampInt ([int]($af * 255)) 0 255)
            $inv = 255.0 / [Math]::Max(32.0, [double]$mx)
            $bBR[$i] = [byte](ClampInt ([int]($b * $inv)) 0 255)
            $bBR[$i+1] = [byte](ClampInt ([int]($gr * $inv)) 0 255)
            $bBR[$i+2] = [byte](ClampInt ([int]($r * $inv)) 0 255)
        } else {
            $bBR[$i+3] = 255
        }
    }
}
[System.Runtime.InteropServices.Marshal]::Copy($bBR, 0, $dBR.Scan0, $bBR.Length)
$brBmp.UnlockBits($dBR)
$out512 = New-Object System.Drawing.Bitmap(512, 512, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$og = [System.Drawing.Graphics]::FromImage($out512)
$og.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$og.DrawImage($brBmp, 0, 0, 512, 512)
$og.Dispose()
$brBmp.Dispose()
$out512.Save("$cohere\assets\textures\pearls\ocean_pearl_particles.png", [System.Drawing.Imaging.ImageFormat]::Png)
$out512.Dispose()

Write-Output "CLEANUP_DONE"
