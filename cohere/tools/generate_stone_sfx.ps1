param(
    [string]$OutDir = (Join-Path $PSScriptRoot "..\assets\audio\stone")
)

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$cs = @"
using System;
using System.IO;

public static class StoneSynth
{
    public const int SR = 44100;

    static double[] MakeBuf(double sec)
    {
        return new double[(int)Math.Ceiling(sec * SR)];
    }

    public class Rng
    {
        private ulong s;
        public Rng(ulong seed) { s = seed == 0 ? 91827364551234567UL : seed; }
        public double Next01()
        {
            s ^= s << 13;
            s ^= s >> 7;
            s ^= s << 17;
            return (s & 0xFFFFFFFFUL) / 4294967296.0;
        }
        public double NextRange(double a, double b) { return a + (b - a) * Next01(); }
        public double NextSigned() { return Next01() * 2.0 - 1.0; }
    }

    // Damped solid-rock modal resonance (low-mid weight, fast viscoelastic decay -> matte basalt, zero metallic/crystal ring)
    static void AddMode(double[] buf, double startSec, double freq0, double freq1, double tauSec, double amp, double phase = 0.0)
    {
        int i0 = Math.Max(0, (int)(startSec * SR));
        int len = Math.Min(buf.Length - i0, (int)(tauSec * 6.5 * SR));
        if (len <= 2) return;
        double p = phase;
        double sweepDur = Math.Max(tauSec * 3.5, 0.008);
        for (int k = 0; k < len; k++)
        {
            double t = k / (double)SR;
            double f = freq0 + (freq1 - freq0) * Math.Min(1.0, t / sweepDur);
            p += 2.0 * Math.PI * f / SR;
            double atk = Math.Min(1.0, t / 0.0020);
            double env = atk * Math.Exp(-t / tauSec);
            buf[i0 + k] += Math.Sin(p) * env * amp;
        }
    }

    // Band-limited coarse basalt rock impact/crack burst (warm matte silicate density, zero high-Q glass ringing)
    static void AddRockCrack(double[] buf, Rng r, double startSec, double centerHz, double qWidth, double decaySec, double amp)
    {
        int i0 = Math.Max(0, (int)(startSec * SR));
        int len = Math.Min(buf.Length - i0, (int)Math.Ceiling(decaySec * 5.0 * SR));
        if (len <= 4) return;
        double w0 = 2.0 * Math.PI * centerHz / SR;
        double bw = w0 / Math.Max(0.7, qWidth);
        double rad = Math.Exp(-bw * 0.5);
        double a1 = -2.0 * rad * Math.Cos(w0);
        double a2 = rad * rad;
        double y1 = 0.0, y2 = 0.0;
        for (int k = 0; k < len; k++)
        {
            double t = k / (double)SR;
            double exc = (t < 0.0032) ? r.NextSigned() * Math.Exp(-t / 0.0014) : r.NextSigned() * 0.06 * Math.Exp(-t / decaySec);
            double y = exc - a1 * y1 - a2 * y2;
            y2 = y1; y1 = y;
            buf[i0 + k] += y * amp * Math.Exp(-t / Math.Max(0.003, decaySec));
        }
    }

    // Coarse granular rock-on-rock friction / grinding noise modulated gently over time
    static void AddStoneGrind(double[] buf, Rng r, double startSec, double durSec, double loHz, double hiHz, double amp, double gritHz = 38.0)
    {
        int i0 = Math.Max(0, (int)(startSec * SR));
        int len = Math.Min(buf.Length - i0, (int)(durSec * SR));
        if (len <= 4) return;
        double dt = 1.0 / SR;
        double rcHi = 1.0 / (2.0 * Math.PI * hiHz);
        double aLp = dt / (rcHi + dt);
        double rcLo = 1.0 / (2.0 * Math.PI * loHz);
        double aHp = rcLo / (rcLo + dt);
        double lp = 0.0, hp = 0.0, prevLp = 0.0;
        double modPh = r.NextRange(0.0, 6.28);
        for (int k = 0; k < len; k++)
        {
            double t = k / (double)SR;
            double raw = r.NextSigned();
            lp += aLp * (raw - lp);
            hp = aHp * (hp + lp - prevLp);
            prevLp = lp;
            modPh += 2.0 * Math.PI * gritHz / SR;
            double coarse = 0.62 + 0.38 * Math.Sin(modPh);
            double norm = k / (double)Math.Max(1, len - 1);
            double atk = Math.Min(1.0, t / 0.012);
            double dec = Math.Exp(-norm * 2.8) * (1.0 - Math.Pow(norm, 5.0));
            buf[i0 + k] += hp * coarse * atk * dec * amp;
        }
    }

    // Molten lava thermal sizzling (gentle crackling ember pockets + soft filtered vapor flow)
    static void AddLavaSizzle(double[] buf, Rng r, double startSec, double durSec, double amp)
    {
        int i0 = Math.Max(0, (int)(startSec * SR));
        int len = Math.Min(buf.Length - i0, (int)(durSec * SR));
        if (len <= 4) return;
        // Soft pressurized lava vapor bed (band-limited 1100..3600 Hz -> warm, never harsh)
        double dt = 1.0 / SR;
        double aLp = dt / ((1.0 / (2.0 * Math.PI * 3400.0)) + dt);
        double rcLo = 1.0 / (2.0 * Math.PI * 1050.0);
        double aHp = rcLo / (rcLo + dt);
        double lp = 0.0, hp = 0.0, prevLp = 0.0;
        for (int k = 0; k < len; k++)
        {
            double t = k / (double)SR;
            double raw = r.NextSigned();
            lp += aLp * (raw - lp);
            hp = aHp * (hp + lp - prevLp);
            prevLp = lp;
            double norm = k / (double)Math.Max(1, len - 1);
            double env = Math.Min(1.0, t / 0.018) * Math.Exp(-norm * 3.1) * (1.0 - Math.Pow(norm, 5.0));
            buf[i0 + k] += hp * env * amp * 0.42;
        }
        // Organic popping lava micro-crackles
        int pops = Math.Max(4, (int)(durSec * 36.0));
        for (int p = 0; p < pops; p++)
        {
            double pt = startSec + r.NextRange(0.01, Math.Max(0.02, durSec * 0.85));
            double norm = (pt - startSec) / Math.Max(0.01, durSec);
            AddRockCrack(buf, r, pt, r.NextRange(1500.0, 3200.0), 1.8, r.NextRange(0.0025, 0.0055), amp * 0.48 * (1.0 - 0.65 * norm));
        }
    }

    // Controlled volcanic sub-rumble (warm 48..95 Hz slow low-passed weight)
    static void AddVolcanicRumble(double[] buf, Rng r, double startSec, double durSec, double centerHz, double amp)
    {
        AddMode(buf, startSec, centerHz * 1.15, centerHz * 0.78, durSec * 0.48, amp * 0.72);
        AddMode(buf, startSec + 0.008, centerHz * 1.62, centerHz * 1.24, durSec * 0.36, amp * 0.42);
        AddStoneGrind(buf, r, startSec, durSec, 48.0, 210.0, amp * 0.55, 22.0);
    }

    // Dry matte tumbling stone clack (heavy rock body + coarse transient, zero crystal/ice chime)
    static void AddStoneTumble(double[] buf, Rng r, double startSec, double bodyHz, double tauSec, double amp)
    {
        AddMode(buf, startSec, bodyHz, bodyHz * 0.84, tauSec, amp * 0.70, r.NextRange(0.0, 6.28));
        AddMode(buf, startSec, bodyHz * 1.78, bodyHz * 1.56, tauSec * 0.65, amp * 0.38, r.NextRange(0.0, 6.28));
        AddRockCrack(buf, r, startSec, bodyHz * 2.55, 1.35, 0.006, amp * 0.52);
    }

    static void FinalizeAndSave(double[] buf, string path, double targetPeak = 0.84)
    {
        int n = buf.Length;
        int fadeIn = Math.Min(n / 4, (int)(0.003 * SR));
        int fadeOut = Math.Min(n / 3, (int)(0.016 * SR));
        double mean = 0.0;
        for (int i = 0; i < n; i++) mean += buf[i];
        mean /= Math.Max(1, n);

        double maxAbs = 1e-6;
        for (int i = 0; i < n; i++)
        {
            buf[i] -= mean;
            if (i < fadeIn) buf[i] *= i / (double)fadeIn;
            if (i >= n - fadeOut) buf[i] *= (n - 1 - i) / (double)Math.Max(1, fadeOut);
            double a = Math.Abs(buf[i]);
            if (a > maxAbs) maxAbs = a;
        }
        double gain = targetPeak / maxAbs;

        using (var fs = new FileStream(path, FileMode.Create, FileAccess.Write))
        using (var bw = new BinaryWriter(fs))
        {
            int dataBytes = n * 2;
            bw.Write(new char[] { 'R', 'I', 'F', 'F' });
            bw.Write(36 + dataBytes);
            bw.Write(new char[] { 'W', 'A', 'V', 'E' });
            bw.Write(new char[] { 'f', 'm', 't', ' ' });
            bw.Write(16);
            bw.Write((short)1);
            bw.Write((short)1);
            bw.Write(SR);
            bw.Write(SR * 2);
            bw.Write((short)2);
            bw.Write((short)16);
            bw.Write(new char[] { 'd', 'a', 't', 'a' });
            bw.Write(dataBytes);
            for (int i = 0; i < n; i++)
            {
                double s = Math.Tanh(buf[i] * gain * 1.08) / 1.08;
                short v = (short)Math.Max(-32767, Math.Min(32767, Math.Round(s * 32767.0)));
                bw.Write(v);
            }
        }
    }

    public static void GenerateAll(string outDir)
    {
        // 1. Normal stone collision (4 variations): short, solid basalt clack + low weight + volcanic scuff
        for (int v = 1; v <= 4; v++)
        {
            var r = new Rng(11000UL + (ulong)v * 83UL);
            var b = MakeBuf(0.15);
            double f0 = 155.0 + (v - 1) * 19.0;
            AddMode(b, 0.000, f0, f0 * 0.74, 0.018, 0.70);
            AddMode(b, 0.000, f0 * 2.15, f0 * 1.92, 0.012, 0.42);
            AddMode(b, 0.001, f0 * 3.45, f0 * 3.10, 0.008, 0.24);
            AddRockCrack(b, r, 0.000, 680.0 + v * 95.0, 1.25, 0.0065, 0.56);
            AddStoneGrind(b, r, 0.002, 0.055, 240.0, 1250.0, 0.24, 42.0);
            FinalizeAndSave(b, Path.Combine(outDir, "stone_collide_" + v + ".wav"), 0.72);
        }

        // 2. Rock pickup (2 variations): solid basalt heft lift + brief dry mineral scrape
        for (int v = 1; v <= 2; v++)
        {
            var r = new Rng(12000UL + (ulong)v * 53UL);
            var b = MakeBuf(0.12);
            AddStoneGrind(b, r, 0.000, 0.055, 220.0, 1180.0, 0.42, 48.0);
            AddMode(b, 0.003, 118.0 + v * 12.0, 158.0, 0.019, 0.62);
            AddMode(b, 0.008, 290.0 + v * 28.0, 340.0, 0.012, 0.28);
            AddRockCrack(b, r, 0.004, 720.0, 1.3, 0.004, 0.28);
            FinalizeAndSave(b, Path.Combine(outDir, "stone_grab_" + v + ".wav"), 0.68);
        }

        // 3. Rock landing (3 variations): heavy basalt earth thud + grounded stone settle & tiny gravel grind
        for (int v = 1; v <= 3; v++)
        {
            var r = new Rng(13000UL + (ulong)v * 61UL);
            var b = MakeBuf(0.19);
            AddMode(b, 0.000, 115.0 + v * 10.0, 64.0, 0.030, 0.85);
            AddMode(b, 0.000, 245.0 + v * 18.0, 185.0, 0.018, 0.48);
            AddRockCrack(b, r, 0.000, 560.0 + v * 70.0, 1.2, 0.008, 0.50);
            AddStoneGrind(b, r, 0.006, 0.095, 190.0, 1100.0, 0.34, 34.0);
            AddStoneTumble(b, r, 0.038, 240.0 + v * 25.0, 0.014, 0.20);
            FinalizeAndSave(b, Path.Combine(outDir, "stone_land_" + v + ".wav"), 0.76);
        }

        // 4. First successful merge - Stage 1 Light Stone Fusion (3 variations):
        //    Twin stone impact + short stone grinding + subtle molten lava sizzle + small volcanic crack
        for (int v = 1; v <= 3; v++)
        {
            var r = new Rng(14000UL + (ulong)v * 97UL);
            var b = MakeBuf(0.39);
            double shift = 0.94 + (v - 1) * 0.06;
            // Solid twin stone contact
            AddStoneTumble(b, r, 0.000, 175.0 * shift, 0.022, 0.65);
            AddStoneTumble(b, r, 0.026, 215.0 * shift, 0.024, 0.56);
            // Stone-on-stone coarse grinding fuse
            AddStoneGrind(b, r, 0.010, 0.165, 210.0, 1380.0, 0.44, 36.0);
            // Small volcanic cracks setting in
            AddRockCrack(b, r, 0.048, 860.0 * shift, 1.4, 0.009, 0.34);
            AddRockCrack(b, r, 0.092, 1120.0 * shift, 1.5, 0.008, 0.30);
            AddRockCrack(b, r, 0.140, 980.0 * shift, 1.4, 0.009, 0.25);
            // Warm lava sizzle sealing the two rocks together
            AddLavaSizzle(b, r, 0.035, 0.27, 0.48);
            AddVolcanicRumble(b, r, 0.015, 0.20, 88.0 * shift, 0.30);
            FinalizeAndSave(b, Path.Combine(outDir, "stone_merge_1_" + (char)('a' + v - 1) + ".wav"), 0.82);
        }

        // 5. Second successful merge - Stage 2 Medium Volcanic Fusion (3 variations):
        //    Deeper heavier rock impact + richer fusion + internal cracking + warm magma rumble
        for (int v = 1; v <= 3; v++)
        {
            var r = new Rng(15000UL + (ulong)v * 109UL);
            var b = MakeBuf(0.49);
            double shift = 0.95 + (v - 1) * 0.05;
            // Heavier low-frequency impact body
            AddVolcanicRumble(b, r, 0.000, 0.34, 72.0 * shift, 0.62);
            AddStoneTumble(b, r, 0.000, 148.0 * shift, 0.030, 0.72);
            AddStoneTumble(b, r, 0.032, 195.0 * shift, 0.032, 0.62);
            // Richer grinding & pressurized rock lock
            AddStoneGrind(b, r, 0.014, 0.24, 180.0, 1420.0, 0.50, 30.0);
            // Internal volcanic fissure cracks
            for (int c = 0; c < 6; c++)
            {
                double st = 0.045 + c * 0.038 + r.NextRange(0.0, 0.012);
                AddRockCrack(b, r, st, r.NextRange(640.0, 1520.0), 1.5, 0.011, r.NextRange(0.28, 0.44));
                if (c % 2 == 1) AddStoneTumble(b, r, st + 0.003, r.NextRange(220.0, 380.0), 0.016, 0.22);
            }
            AddLavaSizzle(b, r, 0.045, 0.34, 0.58);
            FinalizeAndSave(b, Path.Combine(outDir, "stone_merge_2_" + (char)('a' + v - 1) + ".wav"), 0.85);
        }

        // 6. Stage 3 Category Fusion Transform (stone_complete.wav): heavy volcanic lock-in + pressurized rumble
        {
            var r = new Rng(16021UL);
            var b = MakeBuf(0.48);
            AddVolcanicRumble(b, r, 0.000, 0.38, 68.0, 0.72);
            AddStoneTumble(b, r, 0.000, 138.0, 0.034, 0.70);
            AddStoneTumble(b, r, 0.042, 182.0, 0.030, 0.54);
            AddStoneGrind(b, r, 0.015, 0.26, 160.0, 1350.0, 0.48, 28.0);
            for (int c = 0; c < 7; c++)
            {
                AddRockCrack(b, r, 0.05 + c * 0.045, r.NextRange(580.0, 1480.0), 1.4, 0.012, 0.34);
            }
            AddLavaSizzle(b, r, 0.055, 0.35, 0.52);
            FinalizeAndSave(b, Path.Combine(outDir, "stone_complete.wav"), 0.85);
        }

        // 7. Volcanic cracking (2 variations): tectonic stress groan + spreading dry basalt fracture snaps + magma vent hiss
        for (int v = 1; v <= 2; v++)
        {
            var r = new Rng(17000UL + (ulong)v * 113UL);
            var b = MakeBuf(0.39);
            AddVolcanicRumble(b, r, 0.000, 0.28, 62.0 + v * 6.0, 0.48);
            double t = 0.006;
            for (int i = 0; i < 14; i++)
            {
                double progress = i / 13.0;
                double fCrack = 480.0 + progress * 920.0 + r.NextRange(-110.0, 110.0);
                AddRockCrack(b, r, t, fCrack, 1.35, r.NextRange(0.007, 0.014), 0.28 + 0.46 * progress);
                if (i % 3 == 0)
                {
                    AddStoneTumble(b, r, t, r.NextRange(170.0, 310.0), 0.016, 0.24);
                }
                t += r.NextRange(0.011, 0.028) * (1.12 - 0.45 * progress);
            }
            AddLavaSizzle(b, r, 0.05, 0.28, 0.44);
            FinalizeAndSave(b, Path.Combine(outDir, "stone_crack_" + v + ".wav"), 0.82);
        }

        // 8. Final volcanic rock fracture & destruction (stone_shatter.wav):
        //    Controlled low-frequency impact + heavy solid rock fracture + molten lava burst + initial tumbling debris
        {
            var r = new Rng(18099UL);
            var b = MakeBuf(0.86);
            // Controlled volcanic sub-thump (deep, warm, never clipping or harsh)
            AddMode(b, 0.000, 92.0, 44.0, 0.115, 0.90);
            AddVolcanicRumble(b, r, 0.000, 0.48, 60.0, 0.72);
            // Heavy solid stone cleavage cracks at t=0..0.09s
            for (int k = 0; k < 10; k++)
            {
                double st = k * 0.0075 + r.NextRange(0.0, 0.004);
                AddRockCrack(b, r, st, r.NextRange(340.0, 1450.0), 1.25, r.NextRange(0.008, 0.018), r.NextRange(0.38, 0.68));
            }
            // Coarse rock grind blast as boulder splits
            AddStoneGrind(b, r, 0.004, 0.24, 140.0, 1280.0, 0.56, 32.0);
            // Molten lava burst sizzling softly out of core
            AddLavaSizzle(b, r, 0.015, 0.62, 0.62);
            // Heavy rock chunks tumbling immediately outward
            for (int s = 0; s < 14; s++)
            {
                double st = 0.035 + Math.Pow(s / 13.0, 1.3) * 0.46 + r.NextRange(0.0, 0.025);
                double fBody = r.NextRange(145.0, 390.0);
                double amp = (0.44 - 0.26 * (s / 13.0)) * r.NextRange(0.78, 1.12);
                AddStoneTumble(b, r, st, fBody, r.NextRange(0.016, 0.028), amp);
            }
            FinalizeAndSave(b, Path.Combine(outDir, "stone_shatter.wav"), 0.88);
        }

        // 9. Falling rock debris & ember ash sizzling (stone_debris_fall.wav)
        {
            var r = new Rng(19044UL);
            var b = MakeBuf(0.68);
            for (int s = 0; s < 14; s++)
            {
                double st = s * 0.034 + r.NextRange(0.0, 0.022);
                double fBody = r.NextRange(165.0, 440.0);
                double amp = (0.46 - 0.30 * (s / 13.0)) * r.NextRange(0.75, 1.15);
                AddStoneTumble(b, r, st, fBody, r.NextRange(0.012, 0.024), amp);
                if (s % 2 == 0)
                {
                    AddStoneGrind(b, r, st, 0.035, 220.0, 980.0, amp * 0.35, 44.0);
                }
            }
            AddLavaSizzle(b, r, 0.02, 0.52, 0.36);
            FinalizeAndSave(b, Path.Combine(outDir, "stone_debris_fall.wav"), 0.74);
        }

        // 10. Incorrect merge rejection (2 variations): short, blunt hard basalt double-knock
        for (int v = 1; v <= 2; v++)
        {
            var r = new Rng(20000UL + (ulong)v * 71UL);
            var b = MakeBuf(0.21);
            double shift = (v == 1) ? 1.0 : 0.94;
            // First blunt stone knock
            AddMode(b, 0.000, 175.0 * shift, 128.0 * shift, 0.019, 0.78);
            AddMode(b, 0.000, 390.0 * shift, 355.0 * shift, 0.012, 0.42);
            AddRockCrack(b, r, 0.000, 760.0, 1.25, 0.006, 0.44);
            // Second lower rejection knock 68ms later
            AddMode(b, 0.068, 134.0 * shift, 96.0 * shift, 0.021, 0.74);
            AddMode(b, 0.068, 305.0 * shift, 275.0 * shift, 0.012, 0.36);
            AddRockCrack(b, r, 0.068, 610.0, 1.25, 0.006, 0.36);
            FinalizeAndSave(b, Path.Combine(outDir, "stone_reject_" + v + ".wav"), 0.78);
        }
    }
}
"@

Add-Type -TypeDefinition $cs -Language CSharp
[StoneSynth]::GenerateAll((Resolve-Path $OutDir).Path)
$files = Get-ChildItem -Path $OutDir -Filter "*.wav" | Sort-Object Name
Write-Host ("GENERATED_STONE_WAV_COUNT=" + $files.Count)
$files | ForEach-Object { Write-Host ("  " + $_.Name + " (" + $_.Length + " bytes)") }
