Add-Type -AssemblyName System.Drawing

$CSharpIce = @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class IceMaskBuilder {
    private static double Clamp01(double v) { return v < 0.0 ? 0.0 : (v > 1.0 ? 1.0 : v); }
    private static double Smoothstep(double e0, double e1, double x) {
        double t = Clamp01((x - e0) / Math.Max(e1 - e0, 1e-6));
        return t * t * (3.0 - 2.0 * t);
    }
    private static double[] Blur(double[] src, int w, int h, int radius) {
        double[] tmp = new double[w * h];
        double[] dst = new double[w * h];
        double inv = 1.0 / (2 * radius + 1);
        for (int y = 0; y < h; y++) {
            int row = y * w;
            double acc = 0.0;
            for (int dx = -radius; dx <= radius; dx++) acc += src[row + Math.Max(0, Math.Min(w - 1, dx))];
            for (int x = 0; x < w; x++) {
                tmp[row + x] = acc * inv;
                int rem = Math.Max(0, x - radius);
                int add = Math.Min(w - 1, x + radius + 1);
                acc += src[row + add] - src[row + rem];
            }
        }
        for (int x = 0; x < w; x++) {
            double acc = 0.0;
            for (int dy = -radius; dy <= radius; dy++) acc += tmp[Math.Max(0, Math.Min(h - 1, dy)) * w + x];
            for (int y = 0; y < h; y++) {
                dst[y * w + x] = acc * inv;
                int rem = Math.Max(0, y - radius);
                int add = Math.Min(h - 1, y + radius + 1);
                acc += tmp[add * w + x] - tmp[rem * w + x];
            }
        }
        return dst;
    }

    public static void BuildMask(string id, Bitmap bgBmp, string outMaskPath) {
        int mw = 270, mh = 480;
        Bitmap small = new Bitmap(mw, mh, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(small)) {
            g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBilinear;
            g.DrawImage(bgBmp, 0, 0, mw, mh);
        }
        Rectangle rect = new Rectangle(0, 0, mw, mh);
        BitmapData bd = small.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        byte[] bytes = new byte[mw * mh * 4];
        Marshal.Copy(bd.Scan0, bytes, 0, bytes.Length);
        small.UnlockBits(bd);
        small.Dispose();

        int n = mw * mh;
        double[] rArr = new double[n];
        double[] gArr = new double[n];
        double[] bArr = new double[n];

        for (int y = 0; y < mh; y++) {
            double ny = y / (double)(mh - 1);
            for (int x = 0; x < mw; x++) {
                double nx = x / (double)(mw - 1);
                int idx = y * mw + x;
                int p = idx * 4;
                double B = bytes[p] / 255.0;
                double G = bytes[p + 1] / 255.0;
                double R = bytes[p + 2] / 255.0;

                double lum = 0.299 * R + 0.587 * G + 0.114 * B;
                double coolCyan = Clamp01((B * 0.6 + G * 0.4 - R) * 2.2);
                double iceBlue  = Clamp01((B - R) * 2.0);
                double edgeDist = Math.Abs(nx - 0.5);

                if (id == "ice_frost_valley") {
                    // R: faceted cyan glacier formations along cliffs; G: drifting cold valley mist; B: sunlit alpine haze
                    double cliffBand = Smoothstep(0.14, 0.30, edgeDist) * Smoothstep(0.26, 0.42, ny);
                    rArr[idx] = cliffBand * Smoothstep(0.16, 0.46, coolCyan * 0.65 + lum * 0.35);
                    gArr[idx] = Smoothstep(0.24, 0.40, ny) * (1.0 - Smoothstep(0.76, 0.92, ny)) * Smoothstep(0.32, 0.68, lum);
                    bArr[idx] = (1.0 - Smoothstep(0.08, 0.46, ny)) * Smoothstep(0.45, 0.85, lum);
                } else if (id == "ice_crystal_woods") {
                    // R: luminous cyan crystal spires along lower forest banks; G: arching branches & canopy; B: moon & reflected snowbanks
                    double lowBank = Smoothstep(0.44, 0.62, ny) * Smoothstep(0.06, 0.24, edgeDist);
                    double crystalGlow = Smoothstep(0.26, 0.64, iceBlue * 0.55 + lum * 0.45);
                    rArr[idx] = lowBank * crystalGlow;
                    double arch = Math.Max(1.0 - Smoothstep(0.16, 0.34, ny), Smoothstep(0.22, 0.40, edgeDist) * (1.0 - Smoothstep(0.55, 0.72, ny)));
                    gArr[idx] = arch * 0.92;
                    double snowReflect = Smoothstep(0.60, 0.84, ny) * Smoothstep(0.36, 0.78, lum);
                    double moonTop = (1.0 - Smoothstep(0.12, 0.36, ny)) * Smoothstep(0.42, 0.78, lum);
                    bArr[idx] = Clamp01(Math.Max(snowReflect, moonTop * 0.85));
                } else if (id == "ice_glacier_palace") {
                    // R: glowing diamond lattice windows & spires; G: reflective crystal courtyard tiles; B: cold diagonal twilight beams
                    double sideTowers = Smoothstep(0.16, 0.30, edgeDist) * Smoothstep(0.06, 0.18, ny) * (1.0 - Smoothstep(0.68, 0.78, ny));
                    rArr[idx] = sideTowers * Smoothstep(0.44, 0.78, lum * 0.7 + iceBlue * 0.3);
                    gArr[idx] = Smoothstep(0.72, 0.84, ny) * Smoothstep(0.30, 0.72, lum);
                    bArr[idx] = (1.0 - Smoothstep(0.10, 0.54, ny)) * Smoothstep(0.24, 0.62, lum);
                }
            }
        }

        double[] rBlur = Blur(rArr, mw, mh, 3);
        double[] gBlur = Blur(gArr, mw, mh, 4);
        double[] bBlur = Blur(bArr, mw, mh, 5);

        Bitmap outHalf = new Bitmap(mw, mh, PixelFormat.Format24bppRgb);
        BitmapData outBd = outHalf.LockBits(rect, ImageLockMode.WriteOnly, PixelFormat.Format24bppRgb);
        int stride = outBd.Stride;
        byte[] outBytes = new byte[stride * mh];
        for (int y = 0; y < mh; y++) {
            for (int x = 0; x < mw; x++) {
                int i = y * mw + x;
                int p = y * stride + x * 3;
                outBytes[p]     = (byte)Math.Round(Clamp01(bBlur[i]) * 255.0);
                outBytes[p + 1] = (byte)Math.Round(Clamp01(gBlur[i]) * 255.0);
                outBytes[p + 2] = (byte)Math.Round(Clamp01(rBlur[i]) * 255.0);
            }
        }
        Marshal.Copy(outBytes, 0, outBd.Scan0, outBytes.Length);
        outHalf.UnlockBits(outBd);

        Bitmap maskFull = new Bitmap(540, 960, PixelFormat.Format24bppRgb);
        using (Graphics mg = Graphics.FromImage(maskFull)) {
            mg.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
            mg.DrawImage(outHalf, 0, 0, 540, 960);
        }
        outHalf.Dispose();
        maskFull.Save(outMaskPath, ImageFormat.Png);
        maskFull.Dispose();
    }
}
"@
Add-Type -TypeDefinition $CSharpIce -ReferencedAssemblies "System.Drawing.dll"

$ArtDir   = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$ThemeDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\themes"
$PrevDir  = Join-Path $ThemeDir "previews"
$MaskDir  = Join-Path $ThemeDir "ice_masks"
$RepDir   = "D:\antigravity workspace\game\merge_bubbles\reports\ice_kingdom_expansion"

New-Item -ItemType Directory -Force -Path $MaskDir, $RepDir | Out-Null

$Themes = @(
    @{ Id = "ice_frost_valley";   File = "ice_frost_valley_1797225917828.jpg" },
    @{ Id = "ice_crystal_woods";  File = "ice_crystal_woods_1797225915437.jpg" },
    @{ Id = "ice_glacier_palace"; File = "ice_glacier_palace_1797225916627.jpg" }
)

$ContactPanels = @()

foreach ($t in $Themes) {
    $id = $t.Id
    $srcPath = Join-Path $ArtDir $t.File
    $src = [System.Drawing.Image]::FromFile($srcPath)

    $bgOut = New-Object System.Drawing.Bitmap 1080, 1920, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $gBg = [System.Drawing.Graphics]::FromImage($bgOut)
    $gBg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $gBg.PixelOffsetMode   = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $gBg.DrawImage($src, 0, 0, 1080, 1920)
    $gBg.Dispose()
    $bgOut.Save((Join-Path $ThemeDir "$id.png"), [System.Drawing.Imaging.ImageFormat]::Png)

    $pw = 200; $ph = 310
    $cropH = [int][Math]::Round($src.Width * ($ph / [double]$pw))
    $cropY = [int][Math]::Max(0, [Math]::Round(($src.Height - $cropH) * 0.45))
    $prevOut = New-Object System.Drawing.Bitmap $pw, $ph, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $gPr = [System.Drawing.Graphics]::FromImage($prevOut)
    $gPr.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $gPr.PixelOffsetMode   = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $gPr.DrawImage($src, (New-Object System.Drawing.Rectangle 0, 0, $pw, $ph), (New-Object System.Drawing.Rectangle 0, $cropY, $src.Width, $cropH), [System.Drawing.GraphicsUnit]::Pixel)
    $gPr.Dispose()
    $prevOut.Save((Join-Path $PrevDir "$id.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $prevOut.Dispose()

    $maskPath = Join-Path $MaskDir "${id}_mask.png"
    [IceMaskBuilder]::BuildMask($id, $bgOut, $maskPath)
    $ContactPanels += $maskPath

    $bgOut.Dispose()
    $src.Dispose()
    Write-Output "BUILT $id"
}

$cw = 220; $ch = 390; $pad = 12
$sheet = New-Object System.Drawing.Bitmap ($pad * 4 + $cw * 3), ($ch + $pad * 2), ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$gs = [System.Drawing.Graphics]::FromImage($sheet)
$gs.Clear([System.Drawing.Color]::FromArgb(10, 16, 26))
$gs.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
for ($i = 0; $i -lt $ContactPanels.Count; $i++) {
    $mImg = [System.Drawing.Image]::FromFile($ContactPanels[$i])
    $gs.DrawImage($mImg, ($pad + $i * ($cw + $pad)), $pad, $cw, $ch)
    $mImg.Dispose()
}
$gs.Dispose()
$sheet.Save((Join-Path $RepDir "ice_3_masks_sheet.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$sheet.Dispose()
Write-Output "ICE_EXPANSION_ASSETS_BUILT_OK"
