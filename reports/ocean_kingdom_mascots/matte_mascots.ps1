Add-Type -AssemblyName System.Drawing
$cs = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class MascotMatte {
    public static void WhiteToPng(string srcPath, string dstPath, int outSize, double padFrac, int thresh, bool punchPockets) {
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

            if (punchPockets) {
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
                                if (n >= 0 && !bg[n] && isBg(n, 240)) {
                                    bg[n] = true;
                                    pq.Enqueue(n);
                                }
                            }
                        }
                        if (comp.Count < 450) {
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
                        double luma = 0.299 * r + 0.587 * g + 0.114 * b;
                        if (near > 0 && luma > 212) {
                            double t = Math.Max(0.0, Math.Min(1.0, (254.0 - luma) / 42.0));
                            px[o + 3] = (byte)Math.Round(255.0 * t);
                        } else {
                            px[o + 3] = 255;
                        }
                        if (px[o + 3] > 28) {
                            if (x < minX) minX = x;
                            if (x > maxX) maxX = x;
                            if (y < minY) minY = y;
                            if (y > maxY) maxY = y;
                        }
                    }
                }
            }

            if (maxX < minX) { minX = 0; maxX = w - 1; minY = 0; maxY = h - 1; }
            int cw = maxX - minX + 1, ch = maxY - minY + 1;

            using (Bitmap cropped = new Bitmap(cw, ch, PixelFormat.Format32bppArgb)) {
                BitmapData cbd = cropped.LockBits(new Rectangle(0, 0, cw, ch), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
                for (int y = 0; y < ch; y++) {
                    Marshal.Copy(px, ((minY + y) * w + minX) * 4, IntPtr.Add(cbd.Scan0, y * cbd.Stride), cw * 4);
                }
                cropped.UnlockBits(cbd);

                double avail = outSize * (1.0 - 2.0 * padFrac);
                double scale = Math.Min(avail / cw, avail / ch);
                int dw = Math.Max(1, (int)Math.Round(cw * scale));
                int dh = Math.Max(1, (int)Math.Round(ch * scale));
                int ox = (outSize - dw) / 2;
                int oy = (outSize - dh) / 2;

                using (Bitmap outBmp = new Bitmap(outSize, outSize, PixelFormat.Format32bppArgb))
                using (Graphics gr = Graphics.FromImage(outBmp)) {
                    gr.Clear(Color.Transparent);
                    gr.CompositingQuality = CompositingQuality.HighQuality;
                    gr.InterpolationMode = InterpolationMode.HighQualityBicubic;
                    gr.SmoothingMode = SmoothingMode.HighQuality;
                    gr.PixelOffsetMode = PixelOffsetMode.HighQuality;
                    gr.DrawImage(cropped, new Rectangle(ox, oy, dw, dh));
                    System.IO.Directory.CreateDirectory(System.IO.Path.GetDirectoryName(dstPath));
                    outBmp.Save(dstPath, ImageFormat.Png);
                }
            }
        }
    }

    public static void MakePortrait(string pngPath, string dstPath, int size) {
        using (Bitmap src = new Bitmap(pngPath))
        using (Bitmap outBmp = new Bitmap(size, size, PixelFormat.Format32bppArgb))
        using (Graphics gr = Graphics.FromImage(outBmp)) {
            gr.Clear(Color.Transparent);
            gr.CompositingQuality = CompositingQuality.HighQuality;
            gr.InterpolationMode = InterpolationMode.HighQualityBicubic;
            gr.SmoothingMode = SmoothingMode.HighQuality;
            gr.DrawImage(src, new Rectangle(0, 0, size, size));
            System.IO.Directory.CreateDirectory(System.IO.Path.GetDirectoryName(dstPath));
            outBmp.Save(dstPath, ImageFormat.Png);
        }
    }
}
"@
Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing

$brain = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$dstDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\mascots"
$origDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures"

New-Item -ItemType Directory -Force -Path $dstDir | Out-Null

# Keep Octopus untouched, generate lightweight 128x128 portrait only
[MascotMatte]::MakePortrait("$origDir\mascot_home.png", "$dstDir\mascot_ocean_octopus_portrait.png", 128)

$jobs = @(
    @{ src="baby_sea_turtle_sprite_1797065152362.jpg"; dst="mascot_ocean_turtle_home.png"; pad=0.075; thresh=236; pockets=$false },
    @{ src="baby_sea_turtle_victory_sprite_1797065236633.jpg"; dst="mascot_ocean_turtle_win.png"; pad=0.065; thresh=236; pockets=$false },
    @{ src="baby_sea_turtle_sad_retry_sprite_1797065230127.jpg"; dst="mascot_ocean_turtle_sad.png"; pad=0.075; thresh=236; pockets=$false },
    @{ src="baby_sea_turtle_mascot_splash_v2_1797065249761.jpg"; dst="mascot_ocean_turtle_splash.png"; pad=0.055; thresh=242; pockets=$false },
    @{ src="baby_jellyfish_mascot_v3_1797065302539.jpg"; dst="mascot_ocean_jellyfish_home.png"; pad=0.065; thresh=238; pockets=$false },
    @{ src="baby_clownfish_mascot_1797065236371.jpg"; dst="mascot_ocean_clownfish_home.png"; pad=0.075; thresh=236; pockets=$false },
    @{ src="baby_seahorse_mascot_1797065244064.jpg"; dst="mascot_ocean_seahorse_home.png"; pad=0.065; thresh=236; pockets=$false },
    @{ src="baby_anglerfish_mascot_1797065231083.jpg"; dst="mascot_ocean_anglerfish_home.png"; pad=0.075; thresh=238; pockets=$false }
)

foreach ($j in $jobs) {
    $srcPath = Join-Path $brain $j.src
    $dstPath = Join-Path $dstDir $j.dst
    [MascotMatte]::WhiteToPng($srcPath, $dstPath, 512, [double]$j.pad, [int]$j.thresh, [bool]$j.pockets)
    Write-Output ("MATTED " + $j.dst)
}

foreach ($sp in @("turtle","jellyfish","clownfish","seahorse","anglerfish")) {
    [MascotMatte]::MakePortrait("$dstDir\mascot_ocean_${sp}_home.png", "$dstDir\mascot_ocean_${sp}_portrait.png", 128)
    Write-Output ("PORTRAIT " + $sp)
}
