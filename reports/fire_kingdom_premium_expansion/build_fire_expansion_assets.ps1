Add-Type -AssemblyName System.Drawing

$CSharpSrc = @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class FireMaskBuilder {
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
                double warmth = Clamp01((R - B) * 1.35);
                double gold   = Clamp01(((R + G) * 0.5 - B) * 1.45);
                double hotGlow = Smoothstep(0.52, 0.88, lum * 0.65 + warmth * 0.35);
                double edgeDist = Math.Abs(nx - 0.5);

                if (id == "fire_molten_caverns") {
                    double sideWall = Smoothstep(0.14, 0.28, edgeDist);
                    double wfBand = Smoothstep(0.36, 0.44, ny) * (1.0 - Smoothstep(0.72, 0.82, ny));
                    double poolBand = Smoothstep(0.66, 0.78, ny);
                    double crystZone = sideWall * Smoothstep(0.24, 0.32, ny) * (1.0 - Smoothstep(0.84, 0.92, ny));
                    double isGoldCrystal = Smoothstep(0.46, 0.76, gold * 0.55 + lum * 0.45);
                    double isMolten = Smoothstep(0.48, 0.80, (R - B) * 0.55 + (R * 0.7 + G * 0.3) * 0.45);
                    rArr[idx] = sideWall * wfBand * isMolten * Smoothstep(0.44, 0.72, R);
                    gArr[idx] = poolBand * isMolten;
                    bArr[idx] = crystZone * isGoldCrystal;
                } else if (id == "fire_crimson_dunes") {
                    double lowCrevice = Smoothstep(0.56, 0.68, ny) * Smoothstep(0.08, 0.24, edgeDist);
                    double moltenVein = Smoothstep(0.44, 0.74, gold * 0.55 + lum * 0.45);
                    rArr[idx] = lowCrevice * moltenVein;
                    gArr[idx] = Smoothstep(0.50, 0.62, ny) * (1.0 - moltenVein * 0.55);
                    double horGlow = Smoothstep(0.28, 0.40, ny) * (1.0 - Smoothstep(0.48, 0.60, ny));
                    bArr[idx] = Clamp01(horGlow * 0.75 + lowCrevice * moltenVein);
                } else if (id == "fire_phoenix_temple") {
                    double floorBand = Smoothstep(0.72, 0.78, ny) * Smoothstep(0.14, 0.26, edgeDist);
                    double hotGold = Smoothstep(0.56, 0.88, gold * 0.5 + lum * 0.5);
                    double brazBand = Smoothstep(0.42, 0.48, ny) * (1.0 - Smoothstep(0.70, 0.76, ny)) * Smoothstep(0.16, 0.28, edgeDist);
                    rArr[idx] = floorBand * hotGold;
                    gArr[idx] = brazBand * Smoothstep(0.60, 0.88, lum * 0.65 + warmth * 0.35);
                    bArr[idx] = (1.0 - Smoothstep(0.05, 0.52, ny)) * Smoothstep(0.42, 0.75, lum);
                } else if (id == "fire_obsidian_fortress") {
                    double spoutZone = Smoothstep(0.57, 0.62, ny) * (1.0 - Smoothstep(0.74, 0.79, ny)) * Smoothstep(0.32, 0.40, edgeDist);
                    double moatZone = Smoothstep(0.73, 0.82, ny);
                    double winZone = Smoothstep(0.16, 0.22, ny) * (1.0 - Smoothstep(0.76, 0.84, ny)) * Smoothstep(0.24, 0.34, edgeDist);
                    rArr[idx] = spoutZone * hotGlow;
                    gArr[idx] = moatZone * Smoothstep(0.48, 0.82, warmth * 0.45 + lum * 0.55);
                    bArr[idx] = Clamp01(winZone * Smoothstep(0.36, 0.68, warmth * 0.5 + lum * 0.5) * 1.45);
                } else if (id == "fire_blazing_forest") {
                    double streamZone = Smoothstep(0.68, 0.78, ny) * Smoothstep(0.08, 0.22, edgeDist);
                    double canopyZone = (1.0 - Smoothstep(0.14, 0.38, ny)) * (0.45 + 0.55 * Smoothstep(0.06, 0.24, edgeDist));
                    double outerFlora = Smoothstep(0.24, 0.94, ny) * Smoothstep(0.14, 0.30, edgeDist);
                    double flowerGlow = Smoothstep(0.40, 0.70, gold * 0.48 + lum * 0.52);
                    rArr[idx] = streamZone * Smoothstep(0.42, 0.72, gold * 0.5 + lum * 0.5);
                    gArr[idx] = canopyZone * 0.90;
                    bArr[idx] = Clamp01(outerFlora * flowerGlow + streamZone * flowerGlow * 0.45);
                } else if (id == "fire_dragon_summit") {
                    double cliffLava = Smoothstep(0.36, 0.44, ny) * Smoothstep(0.18, 0.32, edgeDist) * Smoothstep(0.52, 0.84, warmth * 0.48 + lum * 0.52);
                    double dx = (nx - 0.50);
                    double dy = (ny - 0.158) * (16.0 / 9.0);
                    double dist = Math.Sqrt(dx * dx + dy * dy);
                    double corona = Smoothstep(0.14, 0.20, dist) * (1.0 - Smoothstep(0.26, 0.36, dist));
                    double mistBand = Smoothstep(0.18, 0.30, ny) * (1.0 - Smoothstep(0.74, 0.90, ny));
                    rArr[idx] = cliffLava;
                    gArr[idx] = Clamp01(corona * 1.15);
                    bArr[idx] = mistBand * 0.65;
                } else if (id == "fire_eternal_sun") {
                    double goldFalls = Smoothstep(0.31, 0.38, ny) * Smoothstep(0.14, 0.24, edgeDist) * Smoothstep(0.56, 0.86, gold * 0.4 + lum * 0.6);
                    double dx = (nx - 0.50);
                    double dy = (ny - 0.145) * (16.0 / 9.0);
                    double sdist = Math.Sqrt(dx * dx + dy * dy);
                    double sunCorona = 1.0 - Smoothstep(0.08, 0.38, sdist);
                    double cloudBand = (1.0 - Smoothstep(0.18, 0.38, ny)) * Smoothstep(0.48, 0.82, lum);
                    rArr[idx] = goldFalls;
                    gArr[idx] = Clamp01(Math.Max(sunCorona * 0.9, cloudBand * 0.75));
                    bArr[idx] = Smoothstep(0.76, 0.96, ny);
                }
            }
        }

        double[] rBlur = Blur(rArr, mw, mh, 3);
        double[] gBlur = Blur(gArr, mw, mh, 3);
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
Add-Type -TypeDefinition $CSharpSrc -ReferencedAssemblies "System.Drawing.dll"

$ArtDir   = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$ThemeDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\themes"
$PrevDir  = Join-Path $ThemeDir "previews"
$MaskDir  = Join-Path $ThemeDir "fire_masks"
$RepDir   = "D:\antigravity workspace\game\merge_bubbles\reports\fire_kingdom_premium_expansion"

New-Item -ItemType Directory -Force -Path $MaskDir, $RepDir | Out-Null

$Themes = @(
    @{ Id = "fire_molten_caverns";   File = "molten_caverns_bg_1797072979979.jpg" },
    @{ Id = "fire_crimson_dunes";    File = "crimson_dunes_bg_1797072979440.jpg" },
    @{ Id = "fire_phoenix_temple";   File = "phoenix_temple_bg_1797072982591.jpg" },
    @{ Id = "fire_obsidian_fortress";File = "obsidian_fortress_bg_1797072979217.jpg" },
    @{ Id = "fire_blazing_forest";   File = "blazing_forest_bg_1797072990790.jpg" },
    @{ Id = "fire_dragon_summit";    File = "dragons_summit_bg_v2_1797073013453.jpg" },
    @{ Id = "fire_eternal_sun";      File = "eternal_sun_bg_v2_1797073011916.jpg" }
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
    [FireMaskBuilder]::BuildMask($id, $bgOut, $maskPath)
    $ContactPanels += $maskPath

    $bgOut.Dispose()
    $src.Dispose()
    Write-Output "BUILT $id"
}

$cw = 180; $ch = 320; $pad = 10
$sheet = New-Object System.Drawing.Bitmap ($pad * 8 + $cw * 7), ($ch + $pad * 2), ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$gs = [System.Drawing.Graphics]::FromImage($sheet)
$gs.Clear([System.Drawing.Color]::FromArgb(14, 10, 16))
$gs.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
for ($i = 0; $i -lt $ContactPanels.Count; $i++) {
    $mImg = [System.Drawing.Image]::FromFile($ContactPanels[$i])
    $gs.DrawImage($mImg, ($pad + $i * ($cw + $pad)), $pad, $cw, $ch)
    $mImg.Dispose()
}
$gs.Dispose()
$sheet.Save((Join-Path $RepDir "fire_7_masks_sheet.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$sheet.Dispose()
Write-Output "FIRE_EXPANSION_ASSETS_BUILT_OK"
