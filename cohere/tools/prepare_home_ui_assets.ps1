Add-Type -AssemblyName System.Drawing

$cs = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class HomeAssetMatte {
    public static void BlackToPng(string srcPath, string dstPath, int outSize, double padFrac, int blackThresh, bool punchBlackPockets) {
        using (Bitmap src = new Bitmap(srcPath)) {
            int w = src.Width, h = src.Height;
            BitmapData bd = src.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
            byte[] px = new byte[w * h * 4];
            Marshal.Copy(bd.Scan0, px, 0, px.Length);
            src.UnlockBits(bd);

            bool[] visited = new bool[w * h];
            bool[] bg = new bool[w * h];
            Queue<int> q = new Queue<int>();

            Func<int, int, bool> isBlackBg = (idx, tr) => {
                int o = idx * 4;
                int b = px[o], g = px[o + 1], r = px[o + 2];
                int maxc = Math.Max(r, Math.Max(g, b));
                int minc = Math.Min(r, Math.Min(g, b));
                return (maxc <= tr && (maxc - minc) <= 26);
            };

            for (int x = 0; x < w; x++) {
                int i1 = x, i2 = (h - 1) * w + x;
                if (!visited[i1] && isBlackBg(i1, blackThresh)) { visited[i1] = true; bg[i1] = true; q.Enqueue(i1); }
                if (!visited[i2] && isBlackBg(i2, blackThresh)) { visited[i2] = true; bg[i2] = true; q.Enqueue(i2); }
            }
            for (int y = 0; y < h; y++) {
                int i1 = y * w, i2 = y * w + (w - 1);
                if (!visited[i1] && isBlackBg(i1, blackThresh)) { visited[i1] = true; bg[i1] = true; q.Enqueue(i1); }
                if (!visited[i2] && isBlackBg(i2, blackThresh)) { visited[i2] = true; bg[i2] = true; q.Enqueue(i2); }
            }

            while (q.Count > 0) {
                int c = q.Dequeue();
                int cx = c % w, cy = c / w;
                if (cx > 0) { int n = c - 1; if (!visited[n]) { visited[n] = true; if (isBlackBg(n, blackThresh)) { bg[n] = true; q.Enqueue(n); } } }
                if (cx < w - 1) { int n = c + 1; if (!visited[n]) { visited[n] = true; if (isBlackBg(n, blackThresh)) { bg[n] = true; q.Enqueue(n); } } }
                if (cy > 0) { int n = c - w; if (!visited[n]) { visited[n] = true; if (isBlackBg(n, blackThresh)) { bg[n] = true; q.Enqueue(n); } } }
                if (cy < h - 1) { int n = c + w; if (!visited[n]) { visited[n] = true; if (isBlackBg(n, blackThresh)) { bg[n] = true; q.Enqueue(n); } } }
            }

            if (punchBlackPockets) {
                for (int i = 0; i < w * h; i++) {
                    if (!bg[i] && isBlackBg(i, Math.Min(blackThresh, 12))) {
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
                                if (n >= 0 && !bg[n] && isBlackBg(n, Math.Min(blackThresh + 4, 18))) {
                                    bg[n] = true;
                                    pq.Enqueue(n);
                                }
                            }
                        }
                        if (comp.Count < 420) {
                            foreach (int c in comp) bg[c] = false;
                        }
                    }
                }
            }

            // 2-pass dark outer-fringe cleanup when requested on deep jewels with dark gold shadow rings
            if (blackThresh >= 35) {
                for (int pass = 0; pass < 2; pass++) {
                    bool[] toRemove = new bool[w * h];
                    for (int y = 1; y < h - 1; y++) {
                        for (int x = 1; x < w - 1; x++) {
                            int idx = y * w + x;
                            if (bg[idx]) continue;
                            bool adj = bg[idx - 1] || bg[idx + 1] || bg[idx - w] || bg[idx + w];
                            if (!adj) continue;
                            int o = idx * 4;
                            int maxc = Math.Max(px[o + 2], Math.Max(px[o + 1], px[o]));
                            if (maxc < 68) {
                                toRemove[idx] = true;
                            }
                        }
                    }
                    for (int i = 0; i < w * h; i++) if (toRemove[i]) bg[i] = true;
                }
            }

            // Compute distance-from-bg (2-px AA feather + defringe against pure black matte)
            bool[] nearBg = new bool[w * h];
            for (int y = 1; y < h - 1; y++) {
                for (int x = 1; x < w - 1; x++) {
                    int idx = y * w + x;
                    if (bg[idx]) continue;
                    if (bg[idx - 1] || bg[idx + 1] || bg[idx - w] || bg[idx + w] ||
                        bg[idx - w - 1] || bg[idx - w + 1] || bg[idx + w - 1] || bg[idx + w + 1]) {
                        nearBg[idx] = true;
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
                        byte a = 255;
                        int b = px[o], g = px[o + 1], r = px[o + 2];
                        int maxc = Math.Max(r, Math.Max(g, b));
                        if (nearBg[idx] && maxc < 64) {
                            double af = Math.Max(0.0, Math.Min(1.0, (maxc - (double)blackThresh * 0.45) / (64.0 - (double)blackThresh * 0.45)));
                            a = (byte)Math.Round(af * 255.0);
                            if (af > 0.08) {
                                px[o] = (byte)Math.Min(255, Math.Round(b / af));
                                px[o + 1] = (byte)Math.Min(255, Math.Round(g / af));
                                px[o + 2] = (byte)Math.Min(255, Math.Round(r / af));
                            }
                        }
                        px[o + 3] = a;
                        if (a > 12) {
                            if (x < minX) minX = x;
                            if (y < minY) minY = y;
                            if (x > maxX) maxX = x;
                            if (y > maxY) maxY = y;
                        }
                    }
                }
            }

            if (maxX < minX || maxY < minY) { minX = 0; minY = 0; maxX = w - 1; maxY = h - 1; }
            int cw = maxX - minX + 1;
            int ch = maxY - minY + 1;
            int side = Math.Max(cw, ch);
            int pad = (int)Math.Round(side * padFrac);

            using (Bitmap cropped = new Bitmap(w, h, PixelFormat.Format32bppArgb)) {
                BitmapData cbd = cropped.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
                Marshal.Copy(px, 0, cbd.Scan0, px.Length);
                cropped.UnlockBits(cbd);

                using (Bitmap dst = new Bitmap(outSize, outSize, PixelFormat.Format32bppArgb)) {
                    using (Graphics g = Graphics.FromImage(dst)) {
                        g.Clear(Color.Transparent);
                        g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                        g.SmoothingMode = SmoothingMode.HighQuality;
                        g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                        g.CompositingQuality = CompositingQuality.HighQuality;

                        double scale = (outSize * (1.0 - 2.0 * padFrac)) / (double)side;
                        float dw = (float)(cw * scale);
                        float dh = (float)(ch * scale);
                        float dx = (outSize - dw) * 0.5f;
                        float dy = (outSize - dh) * 0.5f;
                        g.DrawImage(cropped, new RectangleF(dx, dy, dw, dh), new RectangleF(minX, minY, cw, ch), GraphicsUnit.Pixel);
                    }
                    System.IO.Directory.CreateDirectory(System.IO.Path.GetDirectoryName(dstPath));
                    dst.Save(dstPath, ImageFormat.Png);
                }
            }
        }
    }
}
"@

Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing

$artifactDir = "C:\Users\rushank\.gemini\antigravity\brain\833518c0-15a5-4a62-85b4-64bb4a2a4254"
$outDir = "d:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\ui_home"
$rawCopyDir = "d:\antigravity workspace\game\merge_bubbles\reports\home_ui_transformation\raw"
New-Item -ItemType Directory -Force -Path $outDir, $rawCopyDir | Out-Null

$items = @(
    @{ src = "ui_heart_gem_raw_1797414443215.jpg"; dst = "ui_heart_gem.png"; size = 256; pad = 0.06; thr = 42; pocket = $false },
    @{ src = "ui_coin_medallion_raw_1797414443454.jpg"; dst = "ui_coin_medallion.png"; size = 256; pad = 0.06; thr = 18; pocket = $false },
    @{ src = "ui_gear_medallion_raw_1797414444608.jpg"; dst = "ui_gear_medallion.png"; size = 256; pad = 0.05; thr = 18; pocket = $false },
    @{ src = "ui_gallery_frame_raw_1797414443994.jpg"; dst = "ui_gallery_frame.png"; size = 256; pad = 0.05; thr = 18; pocket = $true },
    @{ src = "ui_map_scroll_raw_1797414447863.jpg"; dst = "ui_map_scroll.png"; size = 256; pad = 0.05; thr = 18; pocket = $false },
    @{ src = "ui_trophy_chalice_raw_1797414453079.jpg"; dst = "ui_trophy_chalice.png"; size = 256; pad = 0.05; thr = 18; pocket = $true }
)

foreach ($it in $items) {
    $srcPath = Join-Path $artifactDir $it.src
    $rawArchive = Join-Path $rawCopyDir $it.src
    Copy-Item -Path $srcPath -Destination $rawArchive -Force
    $dstPath = Join-Path $outDir $it.dst
    [HomeAssetMatte]::BlackToPng($srcPath, $dstPath, $it.size, $it.pad, $it.thr, $it.pocket)
    Write-Output "Matted $($it.dst)"
}

# Build a verification sheet on dark, light, and mid-teal tiles to check edge cleanliness
$sheet = New-Object System.Drawing.Bitmap(1536, 512, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$sg = [System.Drawing.Graphics]::FromImage($sheet)
$sg.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$bgs = @(
    [System.Drawing.Color]::FromArgb(14, 24, 48),
    [System.Drawing.Color]::FromArgb(245, 242, 236)
)
for ($r = 0; $r -lt 2; $r++) {
    $brush = New-Object System.Drawing.SolidBrush($bgs[$r])
    $sg.FillRectangle($brush, 0, $r * 256, 1536, 256)
    $brush.Dispose()
    for ($i = 0; $i -lt $items.Count; $i++) {
        $p = Join-Path $outDir $items[$i].dst
        $img = [System.Drawing.Image]::FromFile($p)
        $sg.DrawImage($img, $i * 256 + 16, $r * 256 + 16, 224, 224)
        $img.Dispose()
    }
}
$sg.Dispose()
$sheetPath = "d:\antigravity workspace\game\merge_bubbles\reports\home_ui_transformation\ui_icons_alpha_sheet.png"
$sheet.Save($sheetPath, [System.Drawing.Imaging.ImageFormat]::Png)
$sheet.Dispose()
Write-Output "Saved $sheetPath"
