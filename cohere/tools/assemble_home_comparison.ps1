Add-Type -AssemblyName System.Drawing

$framesDir = "d:\antigravity workspace\game\merge_bubbles\reports\home_ui_transformation\frames"
$repDir = "d:\antigravity workspace\game\merge_bubbles\reports\home_ui_transformation"
$origCompare = "d:\antigravity workspace\game\merge_bubbles\reports\premium_ui_reconstruction\compare_home_and_loading.png"

function Make-Grid($paths, $outPath, $targetH) {
    $imgs = @()
    $totalW = 0
    $gap = 16
    foreach ($p in $paths) {
        if (Test-Path $p) {
            $im = [System.Drawing.Image]::FromFile($p)
            $imgs += $im
        }
    }
    if ($imgs.Count -eq 0) { return }
    $scaledW = @()
    foreach ($im in $imgs) {
        $sw = [int][Math]::Round($im.Width * ($targetH / [double]$im.Height))
        $scaledW += $sw
        $totalW += $sw
    }
    $totalW += $gap * ($imgs.Count + 1)
    $canvas = New-Object System.Drawing.Bitmap($totalW, ($targetH + $gap * 2), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($canvas)
    $g.Clear([System.Drawing.Color]::FromArgb(14, 18, 30))
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $x = $gap
    for ($i = 0; $i -lt $imgs.Count; $i++) {
        $g.DrawImage($imgs[$i], $x, $gap, $scaledW[$i], $targetH)
        $x += $scaledW[$i] + $gap
        $imgs[$i].Dispose()
    }
    $g.Dispose()
    $canvas.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $canvas.Dispose()
    Write-Output "Saved $outPath"
}

Make-Grid @(
    (Join-Path $framesDir "home_ocean_phone.png"),
    (Join-Path $framesDir "home_fire_phone.png"),
    (Join-Path $framesDir "home_ice_phone.png"),
    (Join-Path $framesDir "home_heaven_phone.png")
) (Join-Path $repDir "home_4kingdoms_sheet.png") 960

Make-Grid @(
    (Join-Path $framesDir "home_narrow_390.png"),
    (Join-Path $framesDir "home_ocean_phone.png"),
    (Join-Path $framesDir "home_tablet_800.png")
) (Join-Path $repDir "home_responsive_sheet.png") 960

# Extract Original Home panel (bottom-right tile of compare_home_and_loading.png = x: 2*w/3..w, y: h/2..h)
if (Test-Path $origCompare) {
    $src = [System.Drawing.Image]::FromFile($origCompare)
    $cw = [int]($src.Width / 3)
    $ch = [int]($src.Height / 2)
    $beforePath = Join-Path $framesDir "home_before_baseline.png"
    $crop = New-Object System.Drawing.Bitmap($cw, $ch, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $cg = [System.Drawing.Graphics]::FromImage($crop)
    $cg.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, $cw, $ch)), ($cw * 2), $ch, $cw, $ch, [System.Drawing.GraphicsUnit]::Pixel)
    $cg.Dispose()
    $crop.Save($beforePath, [System.Drawing.Imaging.ImageFormat]::Png)
    $crop.Dispose()
    $src.Dispose()

    Make-Grid @(
        $beforePath,
        (Join-Path $framesDir "home_ocean_phone.png"),
        (Join-Path $framesDir "home_heaven_phone.png")
    ) (Join-Path $repDir "home_before_after_comparison.png") 960
}
