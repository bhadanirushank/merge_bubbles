Add-Type -AssemblyName System.Drawing

$src = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6\ember_valley_bg_1797071753191.jpg"
$bgOut = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\themes\fire_ember_valley.png"
$prevOut = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\themes\previews\fire_ember_valley.png"
$maskDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\themes\ember_valley_masks"
$maskOut = "$maskDir\ember_lava_mask.png"
New-Item -ItemType Directory -Force -Path $maskDir | Out-Null

$cs = @"
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class EmberAssets {
    public static void BuildAll(string srcPath, string bgOut, string prevOut, string maskOut) {
        using (Bitmap orig = new Bitmap(srcPath)) {
            // 1. High-res 1080x1920 runtime background
            using (Bitmap hi = new Bitmap(1080, 1920, PixelFormat.Format32bppArgb))
            using (Graphics g = Graphics.FromImage(hi)) {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.SmoothingMode = SmoothingMode.HighQuality;
                g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                g.DrawImage(orig, new Rectangle(0, 0, 1080, 1920));
                hi.Save(bgOut, ImageFormat.Png);
            }

            // 2. Gallery 200x310 preview (aspect-covered crop, zero stretching)
            using (Bitmap prev = new Bitmap(200, 310, PixelFormat.Format32bppArgb))
            using (Graphics g = Graphics.FromImage(prev)) {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.SmoothingMode = SmoothingMode.HighQuality;
                double srcAspect = (double)orig.Width / orig.Height; // 0.5625
                double dstAspect = 200.0 / 310.0; // 0.645
                // Crop slightly vertically to match 200:310 cleanly without stretch
                int cropH = (int)Math.Round(orig.Width / dstAspect);
                int cropY = Math.Max(0, (orig.Height - cropH) / 2);
                g.DrawImage(orig, new Rectangle(0, 0, 200, 310), new Rectangle(0, cropY, orig.Width, cropH), GraphicsUnit.Pixel);
                prev.Save(prevOut, ImageFormat.Png);
            }

            // 3. Derive 540x960 RGBA semantic mask directly from painting pixels:
            //    R = cascading waterfalls, G = molten pools/fissures, B = flame vents, A = rock bounce halo
            int mw = 540, mh = 960;
            using (Bitmap small = new Bitmap(mw, mh, PixelFormat.Format32bppArgb))
            using (Graphics g = Graphics.FromImage(small)) {
                g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                g.DrawImage(orig, new Rectangle(0, 0, mw, mh));

                BitmapData sbd = small.LockBits(new Rectangle(0, 0, mw, mh), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
                byte[] spx = new byte[mw * mh * 4];
                Marshal.Copy(sbd.Scan0, spx, 0, spx.Length);
                small.UnlockBits(sbd);

                double[] wf = new double[mw * mh];
                double[] lava = new double[mw * mh];
                double[] vent = new double[mw * mh];
                double[] halo = new double[mw * mh];

                for (int y = 0; y < mh; y++) {
                    double ny = (double)y / mh;
                    for (int x = 0; x < mw; x++) {
                        double nx = (double)x / mw;
                        int idx = y * mw + x;
                        int o = idx * 4;
                        double b = spx[o], gr = spx[o + 1], r = spx[o + 2];
                        if (ny < 0.28) continue; // Keep upper caldera sky static & non-distorted

                        double warmDelta = r - b;
                        double luma = (r + gr + b) / 3.0;
                        // Incandescent molten lava mask (glowing orange/gold channels)
                        double isLava = Math.Max(0.0, Math.Min(1.0, (warmDelta - 65.0) / 85.0))
                                      * Math.Max(0.0, Math.Min(1.0, (r - 150.0) / 70.0))
                                      * Math.Max(0.0, Math.Min(1.0, (gr - 45.0) / 80.0));
                        // Exclude calm center band (keep x in 0.29..0.71, y < 0.81 mostly rock/shadow only)
                        double edgeWeight = (nx < 0.34 || nx > 0.66 || ny > 0.81) ? 1.0 : 0.15;
                        isLava *= edgeWeight;

                        lava[idx] = isLava;
                        // Cascades along vertical drops (left & right cliff waterfalls, smoothly feathered before bottom basin)
                        bool inWaterfallX = (nx > 0.03 && nx < 0.28) || (nx > 0.72 && nx < 0.96);
                        if (inWaterfallX && ny > 0.34 && ny < 0.90) {
                            double wFade = Math.Max(0.0, Math.Min(1.0, (0.89 - ny) / 0.11));
                            wf[idx] = isLava * wFade;
                        }
                    }
                }

                // Soft upward smear for flame zones & soft separable box blur for rock light bounce halo
                double[] haloTmp = new double[mw * mh];
                int rad = 11;
                for (int y = 0; y < mh; y++) {
                    for (int x = 0; x < mw; x++) {
                        double acc = 0;
                        int cnt = 0;
                        for (int dx = -rad; dx <= rad; dx += 2) {
                            int xx = Math.Max(0, Math.Min(mw - 1, x + dx));
                            acc += lava[y * mw + xx];
                            cnt++;
                        }
                        haloTmp[y * mw + x] = acc / cnt;
                    }
                }
                for (int y = 0; y < mh; y++) {
                    for (int x = 0; x < mw; x++) {
                        double acc = 0;
                        int cnt = 0;
                        for (int dy = -rad; dy <= rad; dy += 2) {
                            int yy = Math.Max(0, Math.Min(mh - 1, y + dy));
                            acc += haloTmp[yy * mw + x];
                            cnt++;
                        }
                        halo[y * mw + x] = Math.Min(1.0, (acc / cnt) * 1.45);
                    }
                }

                byte[] mpx = new byte[mw * mh * 4];
                for (int i = 0; i < mw * mh; i++) {
                    int o = i * 4;
                    mpx[o]     = (byte)Math.Round(Math.Max(0.0, Math.Min(1.0, halo[i])) * 255.0); // B: rock light bounce halo
                    mpx[o + 1] = (byte)Math.Round(Math.Max(0.0, Math.Min(1.0, lava[i])) * 255.0); // G: molten pools & fissures
                    mpx[o + 2] = (byte)Math.Round(Math.Max(0.0, Math.Min(1.0, wf[i])) * 255.0);   // R: waterfall streams
                    mpx[o + 3] = 255;                                                               // Opaque to prevent GPU compression color bleed
                }
                using (Bitmap maskBmp = new Bitmap(mw, mh, PixelFormat.Format32bppArgb)) {
                    BitmapData mbd = maskBmp.LockBits(new Rectangle(0, 0, mw, mh), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
                    Marshal.Copy(mpx, 0, mbd.Scan0, mpx.Length);
                    maskBmp.UnlockBits(mbd);
                    maskBmp.Save(maskOut, ImageFormat.Png);
                }
            }
        }
    }
}
"@
Add-Type -TypeDefinition $cs -ReferencedAssemblies System.Drawing
[EmberAssets]::BuildAll($src, $bgOut, $prevOut, $maskOut)
Write-Output "EMBER_ASSETS_BUILT_OK"
