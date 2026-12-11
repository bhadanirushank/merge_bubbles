$ErrorActionPreference = "Stop"
$artDir = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$rawDir = "D:\antigravity workspace\game\merge_bubbles\reports\ocean_kingdom_transformation\raw_gen"
$texDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures"
$themeDir = Join-Path $texDir "themes"

New-Item -ItemType Directory -Force -Path $rawDir | Out-Null
New-Item -ItemType Directory -Force -Path $themeDir | Out-Null

Add-Type -AssemblyName System.Drawing
$cs = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class OceanMatte {
    public static void MatteToPng(string srcPath, string dstPath, int outW, int outH, double padFrac, int thresh, bool punchWhitePockets, int minPocketArea) {
        using (Bitmap src = new Bitmap(srcPath)) {
            int w = src.Width, h = src.Height;
            BitmapData bd = src.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
            byte[] px = new byte[w * h * 4];
            Marshal.Copy(bd.Scan0, px, 0, px.Length);
            src.UnlockBits(bd);

            bool[] visited = new bool[w * h];
            bool[] bg = new bool[w * h];
            Queue<int> q = new Queue<int>();

            Func<int, int, bool> isBg = (idx, tr) => {
                int o = idx * 4;
                int b = px[o], g = px[o + 1], r = px[o + 2];
                int minc = Math.Min(r, Math.Min(g, b));
                int maxc = Math.Max(r, Math.Max(g, b));
                return (minc >= tr && (maxc - minc) <= 22);
            };

            for (int x = 0; x < w; x++) {
                int i1 = x, i2 = (h - 1) * w + x;
                if (!visited[i1] && isBg(i1, thresh)) { visited[i1] = true; bg[i1] = true; q.Enqueue(i1); }
                if (!visited[i2] && isBg(i2, thresh)) { visited[i2] = true; bg[i2] = true; q.Enqueue(i2); }
            }
            for (int y = 0; y < h; y++) {
                int i1 = y * w, i2 = y * w + (w - 1);
                if (!visited[i1] && isBg(i1, thresh)) { visited[i1] = true; bg[i1] = true; q.Enqueue(i1); }
                if (!visited[i2] && isBg(i2, thresh)) { visited[i2] = true; bg[i2] = true; q.Enqueue(i2); }
            }

            while (q.Count > 0) {
                int c = q.Dequeue();
                int cx = c % w, cy = c / w;
                if (cx > 0) { int n = c - 1; if (!visited[n]) { visited[n] = true; if (isBg(n, thresh)) { bg[n] = true; q.Enqueue(n); } } }
                if (cx < w - 1) { int n = c + 1; if (!visited[n]) { visited[n] = true; if (isBg(n, thresh)) { bg[n] = true; q.Enqueue(n); } } }
                if (cy > 0) { int n = c - w; if (!visited[n]) { visited[n] = true; if (isBg(n, thresh)) { bg[n] = true; q.Enqueue(n); } } }
                if (cy < h - 1) { int n = c + w; if (!visited[n]) { visited[n] = true; if (isBg(n, thresh)) { bg[n] = true; q.Enqueue(n); } } }
            }

            if (punchWhitePockets) {
                for (int i = 0; i < w * h; i++) {
                    if (!bg[i] && isBg(i, 246)) {
                        List<int> comp = new List<int>();
                        Queue<int> pq = new Queue<int>();
                        bg[i] = true;
                        pq.Enqueue(i);
                        while (pq.Count > 0) {
                            int c = pq.Dequeue();
                            comp.Add(c);
                            int cx = c % w, cy = c / w;
                            int[] ns = new int[] {
                                cx > 0 ? c - 1 : -1,
                                cx < w - 1 ? c + 1 : -1,
                                cy > 0 ? c - w : -1,
                                cy < h - 1 ? c + w : -1
                            };
                            foreach (int n in ns) {
                                if (n >= 0 && !bg[n] && isBg(n, 238)) {
                                    bg[n] = true;
                                    pq.Enqueue(n);
                                }
                            }
                        }
                        if (comp.Count < minPocketArea) {
                            foreach (int c in comp) bg[c] = false;
                        }
                    }
                }
            }

            int minX = w, minY = h, maxX = -1, maxY = -1;
            for (int y = 0; y < h; y++) {
                for (int x = 0; x < w; x++) {
                    int idx = y * w + x, o = idx * 4;
                    if (bg[idx]) {
                        px[o] = 0; px[o + 1] = 0; px[o + 2] = 0; px[o + 3] = 0;
                    } else {
                        int near = 0;
                        for (int dy = -2; dy <= 2; dy++) {
                            for (int dx = -2; dx <= 2; dx++) {
                                int nx = x + dx, ny = y + dy;
                                if (nx >= 0 && nx < w && ny >= 0 && ny < h && bg[ny * w + nx]) near++;
                            }
                        }
                        int b = px[o], g = px[o + 1], r = px[o + 2];
                        int minc = Math.Min(r, Math.Min(g, b));
                        double luma = 0.299 * r + 0.587 * g + 0.114 * b;
                        if (near > 0 && minc > 150) {
                            double dist = 255.0 - luma;
                            int alpha = Math.Max(12, Math.Min(255, (int)(dist * 3.0)));
                            px[o + 3] = (byte)alpha;
                            double k = 255.0 / Math.Max(alpha, 20);
                            px[o] = (byte)Math.Max(0, Math.Min(255, (int)((b - (255 - alpha)) * k)));
                            px[o + 1] = (byte)Math.Max(0, Math.Min(255, (int)((g - (255 - alpha)) * k)));
                            px[o + 2] = (byte)Math.Max(0, Math.Min(255, (int)((r - (255 - alpha)) * k)));
                        } else {
                            px[o + 3] = 255;
                        }
                        if (px[o + 3] > 10) {
                            if (x < minX) minX = x; if (y < minY) minY = y;
                            if (x > maxX) maxX = x; if (y > maxY) maxY = y;
                        }
                    }
                }
            }

            using (Bitmap argb = new Bitmap(w, h, PixelFormat.Format32bppArgb)) {
                BitmapData dd = argb.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
                Marshal.Copy(px, 0, dd.Scan0, px.Length);
                argb.UnlockBits(dd);
                if (maxX <= minX || maxY <= minY) { minX = 0; minY = 0; maxX = w - 1; maxY = h - 1; }
                int cw = maxX - minX + 1, ch = maxY - minY + 1;
                using (Bitmap outBmp = new Bitmap(outW, outH, PixelFormat.Format32bppArgb)) {
                    using (Graphics g = Graphics.FromImage(outBmp)) {
                        g.Clear(Color.Transparent);
                        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                        g.SmoothingMode = SmoothingMode.HighQuality;
                        g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                        double tw = outW * (1.0 - 2.0 * padFrac);
                        double th = outH * (1.0 - 2.0 * padFrac);
                        double sc = Math.Min(tw / cw, th / ch);
                        float dw = (float)(cw * sc), dh = (float)(ch * sc);
                        float dx = (float)((outW - dw) * 0.5), dy = (float)((outH - dh) * 0.5);
                        g.DrawImage(argb, new RectangleF(dx, dy, dw, dh), new RectangleF(minX, minY, cw, ch), GraphicsUnit.Pixel);
                    }
                    outBmp.Save(dstPath, ImageFormat.Png);
                }
            }
        }
    }

    public static void ResizeCoverPng(string srcPath, string dstPath, int outW, int outH) {
        using (Bitmap src = new Bitmap(srcPath))
        using (Bitmap outBmp = new Bitmap(outW, outH, PixelFormat.Format32bppArgb)) {
            using (Graphics g = Graphics.FromImage(outBmp)) {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.SmoothingMode = SmoothingMode.HighQuality;
                g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                double srcRatio = (double)src.Width / src.Height;
                double dstRatio = (double)outW / outH;
                int sx = 0, sy = 0, sw = src.Width, sh = src.Height;
                if (srcRatio > dstRatio) {
                    sw = (int)Math.Round(src.Height * dstRatio);
                    sx = (src.Width - sw) / 2;
                } else if (srcRatio < dstRatio) {
                    sh = (int)Math.Round(src.Width / dstRatio);
                    sy = (src.Height - sh) / 2;
                }
                g.DrawImage(src, new Rectangle(0, 0, outW, outH), new Rectangle(sx, sy, sw, sh), GraphicsUnit.Pixel);
            }
            outBmp.Save(dstPath, ImageFormat.Png);
        }
    }
}
"@
Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing

$rawFiles = @(
    "baby_octopus_mascot_1796987755956.jpg",
    "loading_octopus_bubble_3d_1796987783225.jpg",
    "victory_octopus_mascot_1796987770004.jpg",
    "mascot_octopus_retry_1796987772972.jpg",
    "merge_bubbles_logo_1796987756454.jpg",
    "coral_heart_icon_1796987782445.jpg",
    "merge_link_booster_icon_1796987789559.jpg",
    "coral_lagoon_bg_1796987769101.jpg",
    "lost_atlantis_background_1796987766933.jpg",
    "jellyfish_forest_bg_1796987767832.jpg",
    "pearl_cavern_bg_1796987786958.jpg",
    "midnight_ocean_bg_1796987782718.jpg"
)
foreach ($rf in $rawFiles) {
    Copy-Item -Force (Join-Path $artDir $rf) (Join-Path $rawDir $rf)
}

[OceanMatte]::MatteToPng((Join-Path $rawDir "baby_octopus_mascot_1796987755956.jpg"), (Join-Path $texDir "mascot_home.png"), 512, 512, 0.04, 240, $false, 300)
[OceanMatte]::MatteToPng((Join-Path $rawDir "loading_octopus_bubble_3d_1796987783225.jpg"), (Join-Path $texDir "mascot_splash.png"), 512, 512, 0.03, 243, $false, 300)
[OceanMatte]::MatteToPng((Join-Path $rawDir "victory_octopus_mascot_1796987770004.jpg"), (Join-Path $texDir "mascot_win.png"), 512, 512, 0.04, 240, $true, 4500)
[OceanMatte]::MatteToPng((Join-Path $rawDir "mascot_octopus_retry_1796987772972.jpg"), (Join-Path $texDir "mascot_sad.png"), 512, 512, 0.05, 240, $false, 300)
[OceanMatte]::MatteToPng((Join-Path $rawDir "merge_bubbles_logo_1796987756454.jpg"), (Join-Path $texDir "logo_merge_bubbles.png"), 920, 560, 0.03, 240, $true, 180)
[OceanMatte]::MatteToPng((Join-Path $rawDir "coral_heart_icon_1796987782445.jpg"), (Join-Path $texDir "icon_heart.png"), 256, 256, 0.08, 240, $false, 300)
[OceanMatte]::MatteToPng((Join-Path $rawDir "merge_link_booster_icon_1796987789559.jpg"), (Join-Path $texDir "icon_link.png"), 256, 256, 0.06, 240, $false, 350)

[OceanMatte]::ResizeCoverPng((Join-Path $rawDir "coral_lagoon_bg_1796987769101.jpg"), (Join-Path $themeDir "coral_lagoon.png"), 540, 960)
[OceanMatte]::ResizeCoverPng((Join-Path $rawDir "lost_atlantis_background_1796987766933.jpg"), (Join-Path $themeDir "lost_atlantis.png"), 540, 960)
[OceanMatte]::ResizeCoverPng((Join-Path $rawDir "jellyfish_forest_bg_1796987767832.jpg"), (Join-Path $themeDir "jellyfish_forest.png"), 540, 960)
[OceanMatte]::ResizeCoverPng((Join-Path $rawDir "pearl_cavern_bg_1796987786958.jpg"), (Join-Path $themeDir "pearl_cavern.png"), 540, 960)
[OceanMatte]::ResizeCoverPng((Join-Path $rawDir "midnight_ocean_bg_1796987782718.jpg"), (Join-Path $themeDir "midnight_ocean.png"), 540, 960)

Write-Host "OCEAN_MATTE_COMPLETE"
