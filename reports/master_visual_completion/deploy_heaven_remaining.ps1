Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = "Stop"

$brain = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$cohere = "D:\antigravity workspace\game\merge_bubbles\cohere"

$items = @(
    @{ Id = "heaven_golden_gates";      Src = "$brain\heaven_golden_gates_1797308543031.jpg" },
    @{ Id = "heaven_celestial_lotus";   Src = "$brain\heaven_celestial_lotus_1797308548339.jpg" },
    @{ Id = "heaven_moon_palace";       Src = "$brain\heaven_moon_palace_1797308651134.jpg" },
    @{ Id = "heaven_rainbow_sanctuary"; Src = "$brain\heaven_rainbow_sanctuary_1797308605899.jpg" },
    @{ Id = "heaven_divine_sanctuary";  Src = "$brain\heaven_divine_sanctuary_1797308593378.jpg" },
    @{ Id = "heaven_eternal_paradise";  Src = "$brain\heaven_eternal_paradise_1797308613638.jpg" }
)

function Save-Scaled($srcBmp, [int]$w, [int]$h, [string]$outPath) {
    $out = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($out)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $g.DrawImage($srcBmp, (New-Object System.Drawing.Rectangle(0, 0, $w, $h)), (New-Object System.Drawing.Rectangle(0, 0, $srcBmp.Width, $srcBmp.Height)), [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()
    $out.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $out.Dispose()
}

foreach ($it in $items) {
    $bmp = [System.Drawing.Bitmap]::FromFile($it.Src)
    $id = $it.Id
    Save-Scaled $bmp 1080 1920 "$cohere\assets\textures\themes\$id.png"
    Save-Scaled $bmp 1080 1920 "$cohere\assets\textures\map\territories\$id.png"
    Save-Scaled $bmp 200 310 "$cohere\assets\textures\themes\previews\$id.png"
    $bmp.Dispose()
    Write-Output "DEPLOYED: $id"
}
Write-Output "HEAVEN_8_OF_8_DEPLOYED"
