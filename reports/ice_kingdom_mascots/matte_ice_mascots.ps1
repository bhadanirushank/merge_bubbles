Add-Type -AssemblyName System.Drawing

$CSharpIceMatte = @"
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class MascotMatteIce {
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

        double bgR = 0, bgG = 0, bgB = 0;
        int[][] corners = new int[][] { new int[]{4,4}, new int[]{w-5,4}, new int[]{4,h-5}, new int[]{w-5,h-5} };
        foreach (int[] c in corners) {
            int cp = c[1] * stride + c[0] * 4;
            bgB += px[cp]; bgG += px[cp + 1]; bgR += px[cp + 2];
        }
        bgR /= 4.0; bgG /= 4.0; bgB /= 4.0;

        Func<int, int, double> distToBg = (x, y) => {
            int p = y * stride + x * 4;
            double dR = px[p + 2] - bgR;
            double dG = px[p + 1] - bgG;
            double dB = px[p] - bgB;
            return Math.Sqrt(dR * dR + dG * dG + dB * dB);
        };

        // Backdrop is flat #0E5F5E (R~14, G~95, B~94): strong G-R and B-R gap cleanly separates
        // white fur, pale ice-blue shadows, AND baby penguin slate-navy feathers.
        Func<double, double, double, bool> isTealBg = (r, g, b) => {
            double maxc = Math.Max(r, Math.Max(g, b));
            if (r >= g - 8.0 || r >= b - 8.0) return false;
            return (g - r >= 22.0 && b - r >= 20.0 && r <= 125.0 && maxc <= 165.0);
        };

        bool[] isBg = new bool[w * h];
        Queue<int> q = new Queue<int>();

        for (int x = 0; x < w; x++) {
            int p0 = x * 4;
            if (isTealBg(px[p0+2], px[p0+1], px[p0])) { int id = x; isBg[id] = true; q.Enqueue(id); }
            int p1 = (h - 1) * stride + x * 4;
            if (isTealBg(px[p1+2], px[p1+1], px[p1])) { int id = (h - 1) * w + x; isBg[id] = true; q.Enqueue(id); }
        }
        for (int y = 0; y < h; y++) {
            int p0 = y * stride;
            if (isTealBg(px[p0+2], px[p0+1], px[p0])) { int id = y * w; if (!isBg[id]) { isBg[id] = true; q.Enqueue(id); } }
            int p1 = y * stride + (w - 1) * 4;
            if (isTealBg(px[p1+2], px[p1+1], px[p1])) { int id = y * w + (w - 1); if (!isBg[id]) { isBg[id] = true; q.Enqueue(id); } }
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
                if (isTealBg(px[np + 2], px[np + 1], px[np])) {
                    isBg[nid] = true;
                    q.Enqueue(nid);
                }
            }
        }

        for (int y = 3; y < h - 3; y++) {
            for (int x = 3; x < w - 3; x++) {
                int id = y * w + x;
                int p = y * stride + x * 4;
                if (isBg[id]) {
                    px[p] = 0; px[p + 1] = 0; px[p + 2] = 0; px[p + 3] = 0;
                    continue;
                }
                int bgNeighbors = 0;
                for (int ky = -3; ky <= 3; ky++)
                    for (int kx = -3; kx <= 3; kx++)
                        if (isBg[(y + ky) * w + (x + kx)]) bgNeighbors++;
                if (bgNeighbors > 0) {
                    double b = px[p], g = px[p + 1], r = px[p + 2];
                    double d = distToBg(x, y);
                    double tealPull = Math.Max(0.0, Math.Min(b, g) - r);
                    double a = Math.Min(1.0, Math.Max(0.0, (d - 22.0) / 48.0));
                    if (tealPull > 12.0 && r < 110.0) a = Math.Min(a, Math.Max(0.0, 1.0 - (tealPull - 10.0) / 28.0));
                    if (bgNeighbors >= 24) a *= 0.50;
                    // Neutralize teal spill on fluffy white/slate edges
                    if (g > r + 4.0 && b > r + 4.0) {
                        double strength = Math.Min(1.0, bgNeighbors / 20.0);
                        double targetB = Math.Min(b, r + 14.0);
                        double targetG = Math.Min(g, r + 6.0);
                        px[p]     = (byte)Math.Round(b + (targetB - b) * strength);
                        px[p + 1] = (byte)Math.Round(g + (targetG - g) * strength);
                    }
                    px[p + 3] = (byte)Math.Round(a * 255.0);
                } else {
                    px[p + 3] = 255;
                }
            }
        }
        for (int y = 0; y < h; y++) {
            for (int x = 0; x < w; x++) {
                if (x < 3 || x >= w - 3 || y < 3 || y >= h - 3) {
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
Add-Type -TypeDefinition $CSharpIceMatte -ReferencedAssemblies "System.Drawing.dll"

$ArtDir = "C:\Users\rushank\.gemini\antigravity\brain\6df775a7-0ade-4d63-b744-43ca5e7159d6"
$OutDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\textures\mascots"
$RepDir = "D:\antigravity workspace\game\merge_bubbles\reports\ice_kingdom_mascots"
New-Item -ItemType Directory -Force -Path $OutDir, $RepDir | Out-Null

$Items = @(
    @{ Id = "mascot_ice_penguin";    File = "mascot_ice_penguin_1797227282987.jpg";    EL = @(0.435, 0.362); ER = @(0.578, 0.362); R = 0.044 },
    @{ Id = "mascot_ice_arctic_fox"; File = "mascot_ice_arctic_fox_1797227288722.jpg"; EL = @(0.388, 0.386); ER = @(0.556, 0.390); R = 0.052 },
    @{ Id = "mascot_ice_seal";       File = "mascot_ice_seal_1797227330773.jpg";       EL = @(0.354, 0.352); ER = @(0.506, 0.372); R = 0.044 },
    @{ Id = "mascot_ice_snowy_owl";  File = "mascot_ice_snowy_owl_1797227331023.jpg";  EL = @(0.365, 0.340); ER = @(0.514, 0.340); R = 0.050 },
    @{ Id = "mascot_ice_reindeer";   File = "mascot_ice_reindeer_1797227387853.jpg";   EL = @(0.402, 0.406); ER = @(0.572, 0.412); R = 0.052 }
)

$CheckSheet = New-Object System.Drawing.Bitmap (512 * $Items.Count), 512, ([System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$gc = [System.Drawing.Graphics]::FromImage($CheckSheet)
$gc.Clear([System.Drawing.Color]::FromArgb(20, 32, 54))

for ($i = 0; $i -lt $Items.Count; $i++) {
    $it = $Items[$i]
    $homeP = Join-Path $OutDir "$($it.Id)_home.png"
    $portP = Join-Path $OutDir "$($it.Id)_portrait.png"
    [MascotMatteIce]::MatteTealBg((Join-Path $ArtDir $it.File), $homeP, $portP)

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
$CheckSheet.Save((Join-Path $RepDir "ice_5_matte_eye_check.png"), [System.Drawing.Imaging.ImageFormat]::Png)
$CheckSheet.Dispose()
Write-Output "ICE_MATTE_5_OK"
