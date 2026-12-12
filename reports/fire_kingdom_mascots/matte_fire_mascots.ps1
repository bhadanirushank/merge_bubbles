Add-Type -AssemblyName System.Drawing

$CSharpMatte = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class MascotMatte {
    public static void MatteTealBg(string srcPath, string outHome512, string outPortrait128) {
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

        // Estimate crisp edge background chroma from the 4 corners (handles subtle vignette cleanly)
        double bgR = 0, bgG = 0, bgB = 0;
        int[] corners = { 0, (w - 1) * 4, (h - 1) * stride, (h - 1) * stride + (w - 1) * 4 };
        foreach (int cp in corners) { bgB += px[cp]; bgG += px[cp + 1]; bgR += px[cp + 2]; }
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

        // Seed border flood fill cleanly
        for (int x = 0; x < w; x++) {
            if (distToBg(x, 0) < 38.0) { int id = x; isBg[id] = true; q.Enqueue(id); }
            if (distToBg(x, h - 1) < 38.0) { int id = (h - 1) * w + x; isBg[id] = true; q.Enqueue(id); }
        }
        for (int y = 0; y < h; y++) {
            if (distToBg(0, y) < 38.0) { int id = y * w; if (!isBg[id]) { isBg[id] = true; q.Enqueue(id); } }
            if (distToBg(w - 1, y) < 38.0) { int id = y * w + (w - 1); if (!isBg[id]) { isBg[id] = true; q.Enqueue(id); } }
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
                // Strict guard: keep warm pixels (R > B + 6) and dark charcoal shell/fur away from teal bg flood!
                double r = px[np + 2], g = px[np + 1], b = px[np];
                if (r > b + 6.0) continue;
                if (distToBg(nx, ny) < 30.0) {
                    isBg[nid] = true;
                    q.Enqueue(nid);
                }
            }
        }

        // Compute distance-to-bg-edge feather & de-fringe dark-teal spill cleanly
        byte[] alphaMap = new byte[w * h];
        for (int i = 0; i < w * h; i++) alphaMap[i] = isBg[i] ? (byte)0 : (byte)255;

        for (int y = 2; y < h - 2; y++) {
            for (int x = 2; x < w - 2; x++) {
                int id = y * w + x;
                if (isBg[id]) {
                    int p = y * stride + x * 4;
                    px[p] = 0; px[p + 1] = 0; px[p + 2] = 0; px[p + 3] = 0;
                    continue;
                }
                int bgNeighbors = 0;
                for (int ky = -2; ky <= 2; ky++)
                    for (int kx = -2; kx <= 2; kx++)
                        if (isBg[(y + ky) * w + (x + kx)]) bgNeighbors++;
                if (bgNeighbors > 0) {
                    int p = y * stride + x * 4;
                    double d = distToBg(x, y);
                    double a = Math.Min(1.0, Math.Max(0.0, (d - 22.0) / 36.0));
                    if (bgNeighbors >= 12) a *= 0.55;
                    // Gentle teal fringe removal & warm flame halo cleanup
                    double b = px[p], g = px[p + 1], r = px[p + 2];
                    if (b >= r - 2.0 && g >= r - 2.0 && d < 68.0) {
                        double k = 1.0 - Math.Min(1.0, d / 68.0);
                        px[p]     = (byte)Math.Max(0, b - (b - r) * k * 0.72);
                        px[p + 1] = (byte)Math.Max(0, g - (g - r) * k * 0.52);
                    }
                    px[p + 3] = (byte)Math.Round(a * 255.0);
                } else {
                    int p = y * stride + x * 4;
                    px[p + 3] = 255;
                }
            }
        }
        // Clear outer 2px border safely
        for (int y = 0; y < h; y++) {
            for (int x = 0; x < w; x++) {
                if (x < 2 || x >= w - 2 || y < 2 || y >= h - 2) {
                    int p = y * stride + x * 4;
                    px[p] = 0; px[p + 1] = 0; px[p + 2] = 0; px[p + 3] = 0;
                }
            }
        }

        Marshal.Copy(px, 0, bd.Scan0, px.Length);
        argb.UnlockBits(bd);

        // Save 512x512 home sprite
        Bitmap home512 = new Bitmap(512, 512, PixelFormat.Format32bppArgb);
        using (Graphics gh = Graphics.FromImage(home512)) {
            gh.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
            gh.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.HighQuality;
            gh.DrawImage(argb, 0, 0, 512, 512);
        }
        home512.Save(outHome512, ImageFormat.Png);
        home512.Dispose();

        // Save 128x128 portrait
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
Add-Type -TypeDefinition $CSharpMatte -ReferencedAssemblies "System.Drawing.dll"

$ArtDir = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$OutDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\mascots"
$RepDir = "D:\antigravity workspace\game\merge_bubbles\reports\fire_kingdom_mascots"
New-Item -ItemType Directory -Force -Path $OutDir, $RepDir | Out-Null

$Items = @(
    @{ Id = "mascot_fire_dragon";       File = "mascot_fire_dragon_1797073875694.jpg";       EL = @(0.370, 0.382); ER = @(0.548, 0.378); R = 0.056 },
    @{ Id = "mascot_fire_magma_turtle"; File = "mascot_fire_magma_turtle_1797073878353.jpg"; EL = @(0.228, 0.358); ER = @(0.382, 0.355); R = 0.060 },
    @{ Id = "mascot_fire_salamander";   File = "mascot_fire_salamander_1797073877613.jpg";   EL = @(0.340, 0.374); ER = @(0.510, 0.368); R = 0.060 }
)

$CheckSheet = New-Object System.Drawing.Bitmap 1536, 512, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$gc = [System.Drawing.Graphics]::FromImage($CheckSheet)
$gc.Clear([System.Drawing.Color]::FromArgb(40, 24, 34))

for ($i = 0; $i -lt $Items.Count; $i++) {
    $it = $Items[$i]
    $homeP = Join-Path $OutDir "$($it.Id)_home.png"
    $portP = Join-Path $OutDir "$($it.Id)_portrait.png"
    [MascotMatte]::MatteTealBg((Join-Path $ArtDir $it.File), $homeP, $portP)

    $spr = [System.Drawing.Image]::FromFile($homeP)
    $ox = $i * 512
    $gc.DrawImage($spr, $ox, 0, 512, 512)
    $spr.Dispose()

    # Draw eye reticle overlay to verify eye_l / eye_r / eye_rad precision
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
$CheckSheet.Save((Join-Path $RepDir "fire_3_matte_eye_check.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$CheckSheet.Dispose()
Write-Output "FIRE_MATTE_OK"
