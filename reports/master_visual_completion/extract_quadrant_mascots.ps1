Add-Type -AssemblyName System.Drawing

$Code = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class SheetMatte {
    public static void Extract2x2(string srcPath, string mode, string outDir, string prefix) {
        Bitmap src = new Bitmap(srcPath);
        int hw = src.Width / 2;
        int hh = src.Height / 2;
        string[] tags = { "home", "win", "sad", "splash" };
        int[,] rects = { {0, 0}, {hw, 0}, {0, hh}, {hw, hh} };

        for (int q = 0; q < 4; q++) {
            Bitmap sub = new Bitmap(hw, hh, PixelFormat.Format32bppArgb);
            using (Graphics g = Graphics.FromImage(sub)) {
                g.DrawImage(src, new Rectangle(0, 0, hw, hh), new Rectangle(rects[q, 0], rects[q, 1], hw, hh), GraphicsUnit.Pixel);
            }
            MatteQuad(sub, mode);
            string out512 = System.IO.Path.Combine(outDir, prefix + "_" + tags[q] + ".png");
            NormalizeCentered(sub, 512, 0.84f, out512);
            if (q == 0) {
                string out128 = System.IO.Path.Combine(outDir, prefix + "_portrait.png");
                NormalizeCentered(sub, 128, 0.90f, out128);
            }
            sub.Dispose();
        }
        src.Dispose();
    }

    private static void MatteQuad(Bitmap bmp, string mode) {
        int w = bmp.Width, h = bmp.Height;
        BitmapData bd = bmp.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
        int stride = bd.Stride;
        byte[] px = new byte[stride * h];
        Marshal.Copy(bd.Scan0, px, 0, px.Length);

        Func<double, double, double, bool> isBg = (r, g, b) => {
            if (mode == "black") {
                double mx = Math.Max(r, Math.Max(g, b));
                return mx <= 24.0;
            } else {
                // #0E5F5E teal chroma key
                if (r >= g - 6.0 || r >= b - 6.0) return false;
                return (g - r >= 22.0 && b - r >= 20.0 && r <= 120.0 && Math.Max(g, b) <= 165.0);
            }
        };

        bool[] mask = new bool[w * h];
        Queue<int> q = new Queue<int>();
        for (int x = 0; x < w; x++) {
            int p0 = x * 4;
            if (isBg(px[p0+2], px[p0+1], px[p0])) { mask[x] = true; q.Enqueue(x); }
            int p1 = (h - 1) * stride + x * 4;
            if (isBg(px[p1+2], px[p1+1], px[p1])) { int id = (h - 1) * w + x; mask[id] = true; q.Enqueue(id); }
        }
        for (int y = 0; y < h; y++) {
            int p0 = y * stride;
            if (isBg(px[p0+2], px[p0+1], px[p0])) { int id = y * w; if (!mask[id]) { mask[id] = true; q.Enqueue(id); } }
            int p1 = y * stride + (w - 1) * 4;
            if (isBg(px[p1+2], px[p1+1], px[p1])) { int id = y * w + w - 1; if (!mask[id]) { mask[id] = true; q.Enqueue(id); } }
        }

        int[] dx = {-1, 1, 0, 0};
        int[] dy = {0, 0, -1, 1};
        while (q.Count > 0) {
            int cur = q.Dequeue();
            int cx = cur % w, cy = cur / w;
            for (int k = 0; k < 4; k++) {
                int nx = cx + dx[k], ny = cy + dy[k];
                if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
                int nid = ny * w + nx;
                if (mask[nid]) continue;
                int np = ny * stride + nx * 4;
                if (isBg(px[np+2], px[np+1], px[np])) { mask[nid] = true; q.Enqueue(nid); }
            }
        }

        for (int y = 0; y < h; y++) {
            for (int x = 0; x < w; x++) {
                int id = y * w + x;
                int p = y * stride + x * 4;
                if (mask[id]) {
                    px[p] = 0; px[p+1] = 0; px[p+2] = 0; px[p+3] = 0;
                    continue;
                }
                int bgN = 0;
                for (int oy = -1; oy <= 1; oy++) {
                    for (int ox = -1; ox <= 1; ox++) {
                        int nx = x + ox, ny = y + oy;
                        if (nx >= 0 && nx < w && ny >= 0 && ny < h && mask[ny * w + nx]) bgN++;
                    }
                }
                if (bgN > 0) {
                    // Clean soft anti-aliased edge feathering & color despill
                    double alpha = Math.Max(0.25, 1.0 - bgN * 0.11);
                    px[p+3] = (byte)(px[p+3] * alpha);
                    if (mode == "teal" && px[p+1] > px[p+2] + 6 && px[p] > px[p+2] + 6) {
                        byte cap = (byte)Math.Min(255, (int)px[p+2] + 18);
                        px[p+1] = Math.Min(px[p+1], cap);
                        px[p] = Math.Min(px[p], cap);
                    }
                }
            }
        }
        Marshal.Copy(px, 0, bd.Scan0, px.Length);
        bmp.UnlockBits(bd);
    }

    private static void NormalizeCentered(Bitmap sub, int outSize, float fillRatio, string outPath) {
        int minX = sub.Width, minY = sub.Height, maxX = -1, maxY = -1;
        BitmapData bd = sub.LockBits(new Rectangle(0, 0, sub.Width, sub.Height), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
        int stride = bd.Stride;
        byte[] px = new byte[stride * sub.Height];
        Marshal.Copy(bd.Scan0, px, 0, px.Length);
        for (int y = 0; y < sub.Height; y++) {
            for (int x = 0; x < sub.Width; x++) {
                if (px[y * stride + x * 4 + 3] > 28) {
                    if (x < minX) minX = x;
                    if (y < minY) minY = y;
                    if (x > maxX) maxX = x;
                    if (y > maxY) maxY = y;
                }
            }
        }
        sub.UnlockBits(bd);

        Bitmap dst = new Bitmap(outSize, outSize, PixelFormat.Format32bppArgb);
        if (maxX > minX && maxY > minY) {
            int cw = maxX - minX + 1;
            int ch = maxY - minY + 1;
            float sc = Math.Min((outSize * fillRatio) / cw, (outSize * fillRatio) / ch);
            float dw = cw * sc;
            float dh = ch * sc;
            float dx = (outSize - dw) * 0.5f;
            float dy = (outSize - dh) * 0.5f;
            using (Graphics g = Graphics.FromImage(dst)) {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.SmoothingMode = SmoothingMode.HighQuality;
                g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                g.DrawImage(sub, new RectangleF(dx, dy, dw, dh), new RectangleF(minX, minY, cw, ch), GraphicsUnit.Pixel);
            }
        }
        dst.Save(outPath, ImageFormat.Png);
        dst.Dispose();
    }
}
"@
Add-Type -TypeDefinition $Code -ReferencedAssemblies System.Drawing

$outDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\mascots"
$artDir = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
[SheetMatte]::Extract2x2((Join-Path $artDir "mascot_ice_arctic_hare_sheet_1797241650869.jpg"), "black", $outDir, "mascot_ice_arctic_hare")
[SheetMatte]::Extract2x2((Join-Path $artDir "mascot_ice_polar_bear_3d_sheet_1797241727091.jpg"), "teal", $outDir, "mascot_ice_polar_bear")
Write-Output "EXTRACTED_HARE_AND_POLAR_BEAR"
