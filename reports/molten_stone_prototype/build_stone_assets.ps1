Add-Type -AssemblyName System.Drawing

$CSharpStone = @"
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class BasaltStoneAssetBuilder {
    private static double Clamp01(double v) { return v < 0.0 ? 0.0 : (v > 1.0 ? 1.0 : v); }
    private static double Smoothstep(double e0, double e1, double x) {
        double t = Clamp01((x - e0) / Math.Max(e1 - e0, 1e-6));
        return t * t * (3.0 - 2.0 * t);
    }

    private static double Hash2(int x, int y, int seed) {
        int n = x * 374761393 + y * 668265263 + seed * 1442695041;
        n = (n ^ (n >> 13)) * 1274126177;
        n = n ^ (n >> 16);
        return (n & 0x7FFFFFFF) / (double)0x7FFFFFFF;
    }

    private static double Noise(double x, double y, int seed) {
        int ix = (int)Math.Floor(x), iy = (int)Math.Floor(y);
        double fx = x - ix, fy = y - iy;
        fx = fx * fx * (3.0 - 2.0 * fx);
        fy = fy * fy * (3.0 - 2.0 * fy);
        double a = Hash2(ix, iy, seed);
        double b = Hash2(ix + 1, iy, seed);
        double c = Hash2(ix, iy + 1, seed);
        double d = Hash2(ix + 1, iy + 1, seed);
        return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy;
    }

    private static double Fbm(double x, double y, int seed) {
        double v = 0, a = 0.52;
        for (int i = 0; i < 4; i++) {
            v += Noise(x, y, seed + i * 31) * a;
            x = x * 2.06 + 5.7;
            y = y * 2.06 + 9.2;
            a *= 0.48;
        }
        return v;
    }

    private static void JaggedVoronoi(double nx, double ny, double freq, int seed, out double f1, out double jaggedEdge) {
        // Multi-scale domain warp breaks every straight Voronoi border into craggy basalt rock fractures
        double w1x = (Fbm(nx * 3.8 + 1.1, ny * 3.8 + 2.4, seed + 51) - 0.5) * 0.72;
        double w1y = (Fbm(nx * 3.8 + 8.3, ny * 3.8 + 5.7, seed + 87) - 0.5) * 0.72;
        double w2x = (Noise(nx * 14.0, ny * 14.0, seed + 123) - 0.5) * 0.22;
        double w2y = (Noise(nx * 14.0 + 4.4, ny * 14.0 + 9.9, seed + 167) - 0.5) * 0.22;

        double px = (nx * 0.5 + 0.5) * freq + w1x + w2x;
        double py = (ny * 0.5 + 0.5) * freq + w1y + w2y;
        int ix = (int)Math.Floor(px), iy = (int)Math.Floor(py);

        double d1 = 99.0, d2 = 99.0;
        for (int dy = -1; dy <= 1; dy++) {
            for (int dx = -1; dx <= 1; dx++) {
                int cx = ix + dx, cy = iy + dy;
                double ox = Hash2(cx, cy, seed) * 0.80 + 0.10;
                double oy = Hash2(cx, cy, seed + 13) * 0.80 + 0.10;
                double rx = (cx + ox) - px;
                double ry = (cy + oy) - py;
                double dist = Math.Sqrt(rx * rx + ry * ry);
                if (dist < d1) { d2 = d1; d1 = dist; }
                else if (dist < d2) { d2 = dist; }
            }
        }
        f1 = d1;
        // High-frequency crack pinch modulation so lava thickness narrows & widens organically
        double pinch = (Noise(nx * 18.0 + seed, ny * 18.0, seed + 201) - 0.5) * 0.045;
        jaggedEdge = (d2 - d1) + pinch;
    }

    private static byte[] ExtractCrop(string path, int cx, int cy, int cw, int ch, int outSize) {
        Bitmap src = new Bitmap(path);
        int rx = Math.Max(0, Math.Min(src.Width - cw, cx));
        int ry = Math.Max(0, Math.Min(src.Height - ch, cy));
        Bitmap patch = new Bitmap(outSize, outSize, PixelFormat.Format24bppRgb);
        using (Graphics g = Graphics.FromImage(patch)) {
            g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
            g.DrawImage(src, new Rectangle(0, 0, outSize, outSize), new Rectangle(rx, ry, cw, ch), GraphicsUnit.Pixel);
        }
        src.Dispose();
        Rectangle rect = new Rectangle(0, 0, outSize, outSize);
        BitmapData bd = patch.LockBits(rect, ImageLockMode.ReadOnly, PixelFormat.Format24bppRgb);
        byte[] buf = new byte[bd.Stride * outSize];
        Marshal.Copy(bd.Scan0, buf, 0, buf.Length);
        byte[] tight = new byte[outSize * outSize * 3];
        for (int y = 0; y < outSize; y++)
            Array.Copy(buf, y * bd.Stride, tight, y * outSize * 3, outSize * 3);
        patch.UnlockBits(bd);
        patch.Dispose();
        return tight;
    }

    public static void Build(string emberPath, string cavernsPath, string outAlbedo, string outRelief, string outSheet) {
        const int S = 512;
        // Two clean non-mirrored painted volcanic basalt swatches (no seam, no mirror axis)
        byte[] patchA = ExtractCrop(cavernsPath, 340, 1280, 420, 420, S); // cavern stone slabs
        byte[] patchB = ExtractCrop(emberPath, 45, 360, 260, 260, S);    // volcanic cliff rock grain

        Bitmap alb = new Bitmap(S, S, PixelFormat.Format24bppRgb);
        Bitmap rel = new Bitmap(S, S, PixelFormat.Format24bppRgb);
        Rectangle rect = new Rectangle(0, 0, S, S);
        BitmapData bdA = alb.LockBits(rect, ImageLockMode.WriteOnly, PixelFormat.Format24bppRgb);
        BitmapData bdR = rel.LockBits(rect, ImageLockMode.WriteOnly, PixelFormat.Format24bppRgb);
        int stA = bdA.Stride, stR = bdR.Stride;
        byte[] pxA = new byte[stA * S];
        byte[] pxR = new byte[stR * S];

        for (int y = 0; y < S; y++) {
            double ny = (y / (double)(S - 1)) * 2.0 - 1.0;
            for (int x = 0; x < S; x++) {
                double nx = (x / (double)(S - 1)) * 2.0 - 1.0;
                double r = Math.Sqrt(nx * nx + ny * ny);
                double ang = Math.Atan2(ny, nx);

                // Spherical projection warp so flat basalt artwork wraps smoothly over a 3D rounded stone!
                double z = Math.Sqrt(Math.Max(0.0, 1.0 - Math.Min(r * r * 0.78, 0.96)));
                double sx = Clamp01(0.5 + (nx / (z + 0.65)) * 0.36);
                double sy = Clamp01(0.5 + (ny / (z + 0.65)) * 0.36);
                int pxIdx = ((int)(sy * (S - 1)) * S + (int)(sx * (S - 1))) * 3;
                int altIdx = ((int)(sy * 0.8 * (S - 1)) * S + (int)(sx * 0.8 * (S - 1))) * 3;

                double blendW = Fbm(nx * 3.0 + 5.2, ny * 3.0 - 2.1, 17);
                double lumA = (patchA[pxIdx + 2] * 0.30 + patchA[pxIdx + 1] * 0.59 + patchA[pxIdx] * 0.11) / 255.0;
                double lumB = (patchB[altIdx + 2] * 0.30 + patchB[altIdx + 1] * 0.59 + patchB[altIdx] * 0.11) / 255.0;
                double rockVal = lumA * (0.45 + 0.35 * blendW) + lumB * (0.55 - 0.35 * blendW);

                double microGrain = Fbm(nx * 16.0 + 3.2, ny * 16.0 + 7.1, 41);
                double strata = Noise(nx * 6.5 + Math.Sin(ny * 4.0) * 0.4, ny * 11.0, 73);

                double f1P, edP, f1S, edS;
                JaggedVoronoi(nx, ny, 4.4, 307, out f1P, out edP);
                JaggedVoronoi(nx, ny, 7.8, 619, out f1S, out edS);

                // Keep central circle (r < 0.38) calm, smooth basalt for word crispness; concentrate main magma cracks at r=0.40..0.98
                double ringMask = Smoothstep(0.30, 0.68, r) * (1.0 - Smoothstep(0.90, 1.04, r));
                double innerMask = Smoothstep(0.14, 0.54, r) * (1.0 - Smoothstep(0.90, 1.04, r));

                double primaryCrack = (1.0 - Smoothstep(0.014, 0.115, edP)) * ringMask;
                double secondaryCrack = (1.0 - Smoothstep(0.012, 0.095, edS)) * innerMask;

                // Darken crevices into deep rock channels + highlight bevel shoulders cleanly
                double ridgeHeight = Clamp01(0.36 + rockVal * 0.38 + microGrain * 0.16 + strata * 0.14 - primaryCrack * 0.34 - secondaryCrack * 0.22);
                double centerPad = 1.0 - Smoothstep(0.22, 0.52, r);
                double baseTone = Clamp01(0.10 + rockVal * 0.36 + microGrain * 0.12 + strata * 0.08);
                baseTone *= (1.0 - centerPad * 0.24) * (1.0 - primaryCrack * 0.72 - secondaryCrack * 0.35);

                // Dark basalt volcanic palette (#1C1517 .. #463737)
                double aR = Clamp01(baseTone * 1.08 + 0.04) * 255.0;
                double aG = Clamp01(baseTone * 0.86 + 0.03) * 255.0;
                double aB = Clamp01(baseTone * 0.84 + 0.035) * 255.0;

                int pa = y * stA + x * 3;
                pxA[pa]     = (byte)Math.Round(aB);
                pxA[pa + 1] = (byte)Math.Round(aG);
                pxA[pa + 2] = (byte)Math.Round(aR);

                int pr = y * stR + x * 3;
                pxR[pr]     = (byte)Math.Round(Clamp01(secondaryCrack * 1.15) * 255.0);
                pxR[pr + 1] = (byte)Math.Round(Clamp01(primaryCrack * 1.25) * 255.0);
                pxR[pr + 2] = (byte)Math.Round(ridgeHeight * 255.0);
            }
        }

        Marshal.Copy(pxA, 0, bdA.Scan0, pxA.Length);
        Marshal.Copy(pxR, 0, bdR.Scan0, pxR.Length);
        alb.UnlockBits(bdA);
        rel.UnlockBits(bdR);

        alb.Save(outAlbedo, ImageFormat.Png);
        rel.Save(outRelief, ImageFormat.Png);

        Bitmap sheet = new Bitmap(S * 2 + 24, S + 24, PixelFormat.Format24bppRgb);
        using (Graphics gs = Graphics.FromImage(sheet)) {
            gs.Clear(Color.FromArgb(14, 10, 14));
            gs.DrawImage(alb, 8, 12, S, S);
            gs.DrawImage(rel, S + 16, 12, S, S);
        }
        sheet.Save(outSheet, ImageFormat.Png);
        sheet.Dispose();
        alb.Dispose();
        rel.Dispose();
    }
}
"@
Add-Type -TypeDefinition $CSharpStone -ReferencedAssemblies "System.Drawing.dll"

$ThemeDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\themes"
$StoneDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\stones"
$RepDir   = "D:\antigravity workspace\game\merge_bubbles\reports\molten_stone_prototype"
New-Item -ItemType Directory -Force -Path $StoneDir, $RepDir | Out-Null

[BasaltStoneAssetBuilder]::Build(
    (Join-Path $ThemeDir "fire_ember_valley.png"),
    (Join-Path $ThemeDir "fire_molten_caverns.png"),
    (Join-Path $StoneDir "molten_basalt_albedo.png"),
    (Join-Path $StoneDir "molten_basalt_relief.png"),
    (Join-Path $RepDir   "stone_maps_preview.png")
)
Write-Output "STONE_MAPS_BUILT_OK"
