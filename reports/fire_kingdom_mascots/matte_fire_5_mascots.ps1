Add-Type -AssemblyName System.Drawing

$CSharpMatte5 = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class MascotMatte5 {
    public static void MatteTealBg(string srcPath, string outHome512, string outPortrait128, double bgDiffGuard = 34.0) {
        Bitmap orig = new Bitmap(srcPath);
        int w = orig.Width, h = orig.Height;
        Bitmap argb = new Bitmap(w, h, PixelFormat.Format32bppArgb);
        using (Graphics g = Graphics.FromImage(argb)) { g.DrawImage(orig, 0, 0, w, h); }
        orig.Dispose();

        Rectangle rect = new Rectangle(0, 0, w, h);
        BitmapData bd = argb.LockBits(rect, ImageLockMode.ReadWrite, PixelFormat.Format32bppArgb);
        int stride = bd.Stride;
        byte[] px = new byte[stride * h];
        Marshal.Copy(bd.Scan0, px, 0, px.Length);

        // Estimate background teal chroma from 4 inset corners
        double bgR = 0, bgG = 0, bgB = 0;
        int[][] corners = new int[][] { new int[]{4,4}, new int[]{w-5,4}, new int[]{4,h-5}, new int[]{w-5,h-5} };
        foreach (int[] c in corners) {
            int cp = c[1] * stride + c[0] * 4;
            bgB += px[cp]; bgG += px[cp + 1]; bgR += px[cp + 2];
        }
        bgR /= 4.0; bgG /= 4.0; bgB /= 4.0;

        bool[] isBg = new bool[w * h];
        Queue<int> q = new Queue<int>();

        Func<int, int, double> distToBg = (x, y) => {
            int p = y * stride + x * 4;
            double dR = px[p + 2] - bgR;
            double dG = px[p + 1] - bgG;
            double dB = px[p] - bgB;
            return Math.Sqrt(dR * dR + dG * dG + dB * dB);
        };

        // Flood fill from all 4 outer borders + seed any trapped teal pockets (e.g. between tail plumes)
        Func<double, double, double, bool> isTealBackdrop = (r, g, b) => {
            double maxc = Math.Max(r, Math.Max(g, b));
            double minc = Math.Min(r, Math.Min(g, b));
            double delta = maxc - minc;
            if (maxc < 18.0) return false;
            // Neutral charcoal fur check: stop flood if pixel is nearly neutral (Obsidian Wolf dark fur)
            if (b - r < 14.0 && g - r < 10.0) return false;
            // Warm pixel check: never flood orange/gold/peach/cream/red
            if (r >= g - 2.0 || r >= b - 4.0) return false;
            // Teal hue check: G and B noticeably stronger than R (ivory-gold feathers ALWAYS have R >= G, R > B)
            return (b - r >= 14.0 && g - r >= 10.0 && maxc <= 248.0 && delta >= 14.0);
        };

        for (int x = 0; x < w; x++) {
            int p0 = x * 4;
            if (isTealBackdrop(px[p0+2], px[p0+1], px[p0])) { int id = x; isBg[id] = true; q.Enqueue(id); }
            int p1 = (h - 1) * stride + x * 4;
            if (isTealBackdrop(px[p1+2], px[p1+1], px[p1])) { int id = (h - 1) * w + x; isBg[id] = true; q.Enqueue(id); }
        }
        for (int y = 0; y < h; y++) {
            int p0 = y * stride;
            if (isTealBackdrop(px[p0+2], px[p0+1], px[p0])) { int id = y * w; if (!isBg[id]) { isBg[id] = true; q.Enqueue(id); } }
            int p1 = y * stride + (w - 1) * 4;
            if (isTealBackdrop(px[p1+2], px[p1+1], px[p1])) { int id = y * w + (w - 1); if (!isBg[id]) { isBg[id] = true; q.Enqueue(id); } }
        }

        // Seed interior trapped teal pockets strictly away from sapphire eyes (e.g. between crest/tail feathers)
        for (int y = 16; y < h - 16; y++) {
            for (int x = 16; x < w - 16; x++) {
                int p = y * stride + x * 4;
                double r = px[p + 2], g = px[p + 1], b = px[p];
                if ((b - r) > 18.0 && (g - r) > 15.0 && Math.Abs(b - g) < 28.0 && distToBg(x, y) < 88.0) {
                    int id = y * w + x;
                    if (!isBg[id]) { isBg[id] = true; q.Enqueue(id); }
                }
            }
        }

        int[] dx = { -1, 1, 0, 0 };
        int[] dy = { 0, 0, -1, 1 };
        while (q.Count > 0) {
            int cur = q.Dequeue();
            int cx = cur % w, cy = cur / w;
            for (int k = 0; k < 4; k++) {
                int nx = cx + dx[k], ny = cy + dy[k];
                if (nx < 0 || nx >= w || ny < 0 || ny >= h) continue;
                int nid = ny * w + nx;
                if (isBg[nid]) continue;
                int np = ny * stride + nx * 4;
                double r = px[np + 2], g = px[np + 1], b = px[np];
                if (isTealBackdrop(r, g, b)) {
                    isBg[nid] = true;
                    q.Enqueue(nid);
                }
            }
        }

        // Remove any soft greenish-teal glow spill on transition pixels adjacent to background
        for (int y = 4; y < h - 4; y++) {
            for (int x = 4; x < w - 4; x++) {
                int id = y * w + x;
                int p = y * stride + x * 4;
                if (isBg[id]) {
                    px[p] = 0; px[p + 1] = 0; px[p + 2] = 0; px[p + 3] = 0;
                    continue;
                }
                int bgNeighbors = 0;
                for (int ky = -4; ky <= 4; ky++)
                    for (int kx = -4; kx <= 4; kx++)
                        if (isBg[(y + ky) * w + (x + kx)]) bgNeighbors++;
                if (bgNeighbors > 0) {
                    double b = px[p], g = px[p + 1], r = px[p + 2];
                    double d = distToBg(x, y);
                    double tealPull = Math.Max(0.0, Math.Min(b, g) - r);
                    // Feather edge alpha cleanly
                    double a = Math.Min(1.0, Math.Max(0.0, (d - 22.0) / 42.0));
                    if (tealPull > 4.0) a = Math.Min(a, Math.Max(0.0, 1.0 - tealPull / 24.0));
                    if (bgNeighbors >= 36) a *= 0.45;
                    // Despill teal fringe toward neutral/warm edge color
                    if (b > r + 2.0 || g > r + 2.0) {
                        double strength = Math.Min(1.0, bgNeighbors / 28.0);
                        px[p]     = (byte)Math.Round(b + (Math.Min(b, r * 0.96) - b) * strength);
                        px[p + 1] = (byte)Math.Round(g + (Math.Min(g, r * 1.02) - g) * strength);
                    }
                    px[p + 3] = (byte)Math.Round(a * 255.0);
                } else {
                    px[p + 3] = 255;
                }
            }
        }
        for (int y = 0; y < h; y++) {
            for (int x = 0; x < w; x++) {
                if (x < 4 || x >= w - 4 || y < 4 || y >= h - 4) {
                    int p = y * stride + x * 4;
                    px[p] = 0; px[p + 1] = 0; px[p + 2] = 0; px[p + 3] = 0;
                }
            }
        }

        Marshal.Copy(px, 0, bd.Scan0, px.Length);
        argb.UnlockBits(bd);

        Bitmap home512 = new Bitmap(512, 512, PixelFormat.Format32bppArgb);
        using (Graphics gh = Graphics.FromImage(home512)) {
            gh.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
            gh.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.HighQuality;
            gh.DrawImage(argb, 0, 0, 512, 512);
        }
        home512.Save(outHome512, ImageFormat.Png);
        home512.Dispose();

        Bitmap port128 = new Bitmap(128, 128, PixelFormat.Format32bppArgb);
        using (Graphics gp = Graphics.FromImage(port128)) {
            gp.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
            gp.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.HighQuality;
            gp.DrawImage(argb, 0, 0, 128, 128);
        }
        port128.Save(outPortrait128, ImageFormat.Png);
        port128.Dispose();
        argb.Dispose();
    }
}
"@
Add-Type -TypeDefinition $CSharpMatte5 -ReferencedAssemblies "System.Drawing.dll"

$ArtDir = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$OutDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\mascots"
$RepDir = "D:\antigravity workspace\game\merge_bubbles\reports\fire_kingdom_mascots"
New-Item -ItemType Directory -Force -Path $OutDir, $RepDir | Out-Null

$Items = @(
    @{ Id = "mascot_fire_phoenix";       File = "mascot_fire_phoenix_v2_1797224604952.jpg";       EL = @(0.412, 0.398); ER = @(0.584, 0.422); R = 0.056 },
    @{ Id = "mascot_fire_obsidian_wolf"; File = "mascot_fire_obsidian_wolf_1797224571219.jpg";    EL = @(0.392, 0.392); ER = @(0.566, 0.394); R = 0.050 },
    @{ Id = "mascot_fire_fox";           File = "mascot_fire_fox_final_1797224618902.jpg";        EL = @(0.356, 0.378); ER = @(0.514, 0.384); R = 0.050 },
    @{ Id = "mascot_fire_flame_lion";    File = "mascot_fire_flame_lion_clean_1797224630982.jpg"; EL = @(0.376, 0.370); ER = @(0.542, 0.376); R = 0.054 },
    @{ Id = "mascot_fire_solar_bird";    File = "mascot_fire_solar_bird_v2_1797224646565.jpg";    EL = @(0.370, 0.402); ER = @(0.498, 0.405); R = 0.045 }
)

$CheckSheet = New-Object System.Drawing.Bitmap (512 * $Items.Count), 512, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$gc = [System.Drawing.Graphics]::FromImage($CheckSheet)
$gc.Clear([System.Drawing.Color]::FromArgb(40, 24, 34))

for ($i = 0; $i -lt $Items.Count; $i++) {
    $it = $Items[$i]
    $homeP = Join-Path $OutDir "$($it.Id)_home.png"
    $portP = Join-Path $OutDir "$($it.Id)_portrait.png"
    [MascotMatte5]::MatteTealBg((Join-Path $ArtDir $it.File), $homeP, $portP, 34.0)

    $spr = [System.Drawing.Image]::FromFile($homeP)
    $ox = $i * 512
    $gc.DrawImage($spr, $ox, 0, 512, 512)
    $spr.Dispose()

    $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(220, 0, 255, 160)), 2.5
    $rad = [float]($it.R * 512.0)
    $elx = [float]($ox + $it.EL[0] * 512.0); $ely = [float]($it.EL[1] * 512.0)
    $erx = [float]($ox + $it.ER[0] * 512.0); $ery = [float]($it.ER[1] * 512.0)
    $gc.DrawEllipse($pen, $elx - $rad, $ely - $rad, $rad * 2, $rad * 2)
    $gc.DrawEllipse($pen, $erx - $rad, $ery - $rad, $rad * 2, $rad * 2)
    $pen.Dispose()
    Write-Output "MATTED $($it.Id)"
}
$gc.Dispose()
$CheckSheet.Save((Join-Path $RepDir "fire_5_matte_eye_check.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$CheckSheet.Dispose()
Write-Output "FIRE_MATTE_5_OK"
