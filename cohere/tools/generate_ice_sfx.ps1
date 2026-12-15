param(
    [string]$OutDir = (Join-Path $PSScriptRoot "..\assets\audio\ice")
)

$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$cs = @"
using System;
using System.IO;

public static class IceSynth
{
    public const int SR = 44100;

    static double[] MakeBuf(double sec)
    {
        return new double[(int)Math.Ceiling(sec * SR)];
    }

    // Simple seeded PRNG (xorshift64)
    public class Rng
    {
        private ulong s;
        public Rng(ulong seed) { s = seed == 0 ? 88172645463325252UL : seed; }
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

    // Add an exponentially damped modal sinusoid at startSec
    static void AddMode(double[] buf, double startSec, double freq0, double freq1, double tauSec, double amp, double phase = 0.0)
    {
        int i0 = Math.Max(0, (int)(startSec * SR));
        int len = Math.Min(buf.Length - i0, (int)(tauSec * 6.5 * SR));
        double p = phase;
        double dur = Math.Max(tauSec * 5.0, 0.01);
        for (int k = 0; k < len; k++)
        {
            double t = k / (double)SR;
            double f = freq0 + (freq1 - freq0) * Math.Min(1.0, t / dur);
            p += 2.0 * Math.PI * f / SR;
            double atk = Math.Min(1.0, t / 0.0018);
            double env = atk * Math.Exp(-t / tauSec);
            buf[i0 + k] += Math.Sin(p) * env * amp;
        }
    }

    // Add a brittle micro-fracture click/snap (band-limited impulse burst, zero metallic ring)
    static void AddFractureBurst(double[] buf, Rng r, double startSec, double centerHz, double qWidth, double decaySec, double amp)
    {
        int i0 = Math.Max(0, (int)(startSec * SR));
        int len = Math.Min(buf.Length - i0, (int)Math.Ceiling(decaySec * 5.5 * SR));
        if (len <= 4) return;
        // 2-pole resonator excited by brief white impulse
        double w0 = 2.0 * Math.PI * centerHz / SR;
        double bw = w0 / Math.Max(0.8, qWidth);
        double rad = Math.Exp(-bw * 0.5);
        double a1 = -2.0 * rad * Math.Cos(w0);
        double a2 = rad * rad;
        double y1 = 0.0, y2 = 0.0;
        for (int k = 0; k < len; k++)
        {
            double t = k / (double)SR;
            double exc = (t < 0.0022) ? r.NextSigned() * Math.Exp(-t / 0.0009) : r.NextSigned() * 0.04 * Math.Exp(-t / decaySec);
            double y = exc - a1 * y1 - a2 * y2;
            y2 = y1; y1 = y;
            buf[i0 + k] += y * amp * Math.Exp(-t / Math.Max(0.002, decaySec));
        }
    }

    // Add filtered frost / snow breath grain noise envelope
    static void AddFrostNoise(double[] buf, Rng r, double startSec, double durSec, double loHz, double hiHz, double amp, double attackSec = 0.006)
    {
        int i0 = Math.Max(0, (int)(startSec * SR));
        int len = Math.Min(buf.Length - i0, (int)(durSec * SR));
        if (len <= 4) return;
        double dt = 1.0 / SR;
        double rcHi = 1.0 / (2.0 * Math.PI * hiHz);
        double aLp = dt / (rcHi + dt);
        double rcLo = 1.0 / (2.0 * Math.PI * loHz);
        double aHp = rcLo / (rcLo + dt);
        double lp = 0.0, hp = 0.0, prevX = 0.0;
        for (int k = 0; k < len; k++)
        {
            double t = k / (double)SR;
            double raw = r.NextSigned();
            lp += aLp * (raw - lp);
            hp = aHp * (hp + lp - prevX);
            prevX = lp;
            double norm = k / (double)Math.Max(1, len - 1);
            double atk = Math.Min(1.0, t / Math.Max(0.001, attackSec));
            double dec = Math.Exp(-norm * 3.8) * (1.0 - Math.Pow(norm, 6.0));
            buf[i0 + k] += hp * atk * dec * amp;
        }
    }

    // Add a crystalline ice shard tinkle (3 inharmonic damped crystal modes, short decay so never metallic)
    static void AddCrystalTinkle(double[] buf, Rng r, double startSec, double baseHz, double tauSec, double amp)
    {
        double[] ratios = new double[] { 1.0, 1.47, 2.13 };
        double[] amps = new double[] { 1.0, 0.55, 0.30 };
        for (int m = 0; m < ratios.Length; m++)
        {
            double f = baseHz * ratios[m] * r.NextRange(0.97, 1.03);
            if (f > 9500.0) continue;
            AddMode(buf, startSec, f, f * 0.996, tauSec * (1.0 - 0.22 * m), amp * amps[m], r.NextRange(0.0, 6.28));
        }
        AddFractureBurst(buf, r, startSec, Math.Min(6200.0, baseHz * 1.4), 2.5, 0.004, amp * 0.14);
    }

    static void FinalizeAndSave(double[] buf, string path, double targetPeak = 0.84)
    {
        int n = buf.Length;
        // Fade edges cleanly (3ms in, 12ms out) & DC remove
        int fadeIn = Math.Min(n / 4, (int)(0.003 * SR));
        int fadeOut = Math.Min(n / 3, (int)(0.014 * SR));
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
            bw.Write((short)1); // PCM
            bw.Write((short)1); // Mono
            bw.Write(SR);
            bw.Write(SR * 2);
            bw.Write((short)2);
            bw.Write((short)16);
            bw.Write(new char[] { 'd', 'a', 't', 'a' });
            bw.Write(dataBytes);
            for (int i = 0; i < n; i++)
            {
                double s = Math.Tanh(buf[i] * gain * 1.05) / 1.05;
                short v = (short)Math.Max(-32767, Math.Min(32767, Math.Round(s * 32767.0)));
                bw.Write(v);
            }
        }
    }

    public static void GenerateAll(string outDir)
    {
        // 1. Light ice-to-ice collisions (3 variations): crisp dry crystal clink + frost scuff
        for (int v = 1; v <= 3; v++)
        {
            var r = new Rng(1000UL + (ulong)v * 73UL);
            var b = MakeBuf(0.16);
            double f0 = 920.0 + (v - 1) * 145.0;
            AddMode(b, 0.000, f0, f0 * 0.99, 0.022, 0.42);
            AddMode(b, 0.000, f0 * 1.46, f0 * 1.44, 0.018, 0.34);
            AddMode(b, 0.000, f0 * 2.28, f0 * 2.25, 0.013, 0.22);
            AddMode(b, 0.002, 230.0 + v * 22.0, 175.0, 0.014, 0.35);
            AddFractureBurst(b, r, 0.000, 3100.0 + v * 320.0, 2.2, 0.0045, 0.26);
            AddFrostNoise(b, r, 0.000, 0.045, 2200.0, 6200.0, 0.20, 0.002);
            FinalizeAndSave(b, Path.Combine(outDir, "ice_collide_" + v + ".wav"), 0.70);
        }

        // 2. Ice pickup (2 variations): soft frost lift + clean dry crystal tap
        for (int v = 1; v <= 2; v++)
        {
            var r = new Rng(2000UL + (ulong)v * 41UL);
            var b = MakeBuf(0.12);
            double f0 = 1120.0 + (v - 1) * 130.0;
            AddFrostNoise(b, r, 0.000, 0.048, 2400.0, 6800.0, 0.32, 0.004);
            AddMode(b, 0.004, f0, f0 * 1.12, 0.020, 0.38);
            AddMode(b, 0.014, f0 * 1.42, f0 * 1.50, 0.024, 0.30);
            AddMode(b, 0.000, 260.0, 320.0, 0.016, 0.22);
            FinalizeAndSave(b, Path.Combine(outDir, "ice_grab_" + v + ".wav"), 0.65);
        }

        // 3. Ice release & landing (3 variations): solid ice body thud + dry knock + snow dust
        for (int v = 1; v <= 3; v++)
        {
            var r = new Rng(3000UL + (ulong)v * 59UL);
            var b = MakeBuf(0.17);
            AddMode(b, 0.000, 185.0 + v * 14.0, 118.0, 0.026, 0.72);
            AddMode(b, 0.000, 620.0 + v * 45.0, 595.0, 0.020, 0.34);
            AddMode(b, 0.002, 1180.0 + v * 90.0, 1150.0, 0.016, 0.22);
            AddFractureBurst(b, r, 0.001, 2100.0 + v * 260.0, 2.0, 0.006, 0.24);
            AddFrostNoise(b, r, 0.002, 0.065, 1600.0, 5200.0, 0.24, 0.003);
            FinalizeAndSave(b, Path.Combine(outDir, "ice_land_" + v + ".wav"), 0.74);
        }

        // 4. First successful merge - Stage 2 Fused (2 variations): sliding frost + fracture snaps + cool fusion shimmer
        for (int v = 1; v <= 2; v++)
        {
            var r = new Rng(4000UL + (ulong)v * 89UL);
            var b = MakeBuf(0.36);
            double shift = (v == 1) ? 1.0 : 1.07;
            // Two blocks colliding cleanly
            AddCrystalTinkle(b, r, 0.000, 1080.0 * shift, 0.036, 0.44);
            AddCrystalTinkle(b, r, 0.024, 1460.0 * shift, 0.042, 0.40);
            // Internal freezing crackle impulses
            double[] snapTimes = new double[] { 0.045, 0.072, 0.105, 0.145, 0.190 };
            foreach (double st in snapTimes)
            {
                AddFractureBurst(b, r, st, r.NextRange(1900.0, 4400.0), 2.4, 0.007, r.NextRange(0.20, 0.36));
                AddCrystalTinkle(b, r, st + 0.004, r.NextRange(1700.0, 3200.0), 0.022, 0.14);
            }
            // Subtle magical freezing mist swell (non-electronic, airy breath + delicate overtones)
            AddFrostNoise(b, r, 0.018, 0.26, 1800.0, 6500.0, 0.36, 0.015);
            AddMode(b, 0.030, 880.0 * shift, 1180.0 * shift, 0.095, 0.22);
            AddMode(b, 0.045, 1320.0 * shift, 1760.0 * shift, 0.085, 0.15);
            FinalizeAndSave(b, Path.Combine(outDir, "ice_merge_1_" + (v == 1 ? "a" : "b") + ".wav"), 0.85);
        }

        // 5. Second successful merge - Stage 3 Charged (2 variations): deeper & richer crystalline fusion + deeper cracks
        for (int v = 1; v <= 2; v++)
        {
            var r = new Rng(5000UL + (ulong)v * 97UL);
            var b = MakeBuf(0.45);
            double shift = (v == 1) ? 1.0 : 1.06;
            // Deep solid fusion body
            AddMode(b, 0.000, 295.0 * shift, 230.0 * shift, 0.065, 0.55);
            AddMode(b, 0.018, 460.0 * shift, 520.0 * shift, 0.085, 0.42);
            AddMode(b, 0.035, 740.0 * shift, 880.0 * shift, 0.095, 0.32);
            AddCrystalTinkle(b, r, 0.002, 1240.0 * shift, 0.048, 0.46);
            AddCrystalTinkle(b, r, 0.042, 1780.0 * shift, 0.052, 0.40);
            // Deeper cracking lattice
            for (int c = 0; c < 8; c++)
            {
                double st = 0.035 + c * 0.028 + r.NextRange(0.0, 0.012);
                AddFractureBurst(b, r, st, r.NextRange(1400.0, 4800.0), 2.8, 0.008, r.NextRange(0.22, 0.40));
                AddCrystalTinkle(b, r, st + 0.003, r.NextRange(1500.0, 3800.0), 0.028, 0.16);
            }
            AddFrostNoise(b, r, 0.015, 0.34, 1500.0, 7200.0, 0.42, 0.018);
            AddMode(b, 0.065, 1180.0 * shift, 1560.0 * shift, 0.11, 0.24);
            FinalizeAndSave(b, Path.Combine(outDir, "ice_merge_2_" + (v == 1 ? "a" : "b") + ".wav"), 0.88);
        }

        // 6. Stage 4 Royal Ice transformation (ice_complete.wav): deep crystalline buildup + frost wind
        {
            var r = new Rng(6011UL);
            var b = MakeBuf(0.46);
            AddMode(b, 0.000, 340.0, 410.0, 0.10, 0.48);
            AddMode(b, 0.020, 560.0, 720.0, 0.11, 0.38);
            AddCrystalTinkle(b, r, 0.000, 1380.0, 0.06, 0.42);
            AddCrystalTinkle(b, r, 0.055, 1860.0, 0.065, 0.36);
            AddCrystalTinkle(b, r, 0.120, 2320.0, 0.070, 0.30);
            for (int c = 0; c < 9; c++)
            {
                double st = 0.04 + c * 0.032;
                AddFractureBurst(b, r, st, r.NextRange(1600.0, 4600.0), 2.6, 0.007, 0.28);
            }
            AddFrostNoise(b, r, 0.010, 0.38, 1200.0, 7000.0, 0.38, 0.020);
            FinalizeAndSave(b, Path.Combine(outDir, "ice_complete.wav"), 0.86);
        }

        // 7. Progressive ice cracking (2 variations): brittle tensile crack spread across the block
        for (int v = 1; v <= 2; v++)
        {
            var r = new Rng(7000UL + (ulong)v * 101UL);
            var b = MakeBuf(0.36);
            // Low glacial tension stress
            AddMode(b, 0.000, 145.0, 195.0, 0.09, 0.34);
            // Accelerating sequence of dry ice fracture snaps
            double t = 0.004;
            for (int i = 0; i < 18; i++)
            {
                double progress = i / 17.0;
                double fCrack = 1350.0 + progress * 2900.0 + r.NextRange(-250.0, 250.0);
                double amp = 0.22 + 0.42 * progress;
                AddFractureBurst(b, r, t, fCrack, 2.2, r.NextRange(0.003, 0.008), amp);
                if (i % 3 == 1)
                {
                    AddCrystalTinkle(b, r, t + 0.002, r.NextRange(1800.0, 3600.0), 0.016, 0.14);
                }
                t += r.NextRange(0.008, 0.024) * (1.15 - 0.55 * progress);
            }
            AddFrostNoise(b, r, 0.02, 0.24, 1800.0, 5600.0, 0.18, 0.012);
            FinalizeAndSave(b, Path.Combine(outDir, "ice_crack_" + v + ".wav"), 0.82);
        }

        // 8. Final category ice shatter (ice_shatter.wav): deep crisp break + dense shower of crystalline shards
        {
            var r = new Rng(8088UL);
            var b = MakeBuf(0.82);
            // Solid ice cleavage impact
            AddMode(b, 0.000, 125.0, 56.0, 0.075, 0.82);
            AddMode(b, 0.000, 380.0, 290.0, 0.050, 0.52);
            // Sharp multilayered crack burst at t=0..0.07s
            for (int k = 0; k < 12; k++)
            {
                double st = k * 0.0055 + r.NextRange(0.0, 0.003);
                AddFractureBurst(b, r, st, r.NextRange(1200.0, 5200.0), 1.8, r.NextRange(0.006, 0.014), r.NextRange(0.35, 0.65));
            }
            // Scattering crystalline shards (28 staggered delicate ice fragments)
            for (int s = 0; s < 28; s++)
            {
                double st = 0.012 + Math.Pow(s / 27.0, 1.35) * 0.48 + r.NextRange(0.0, 0.025);
                double fBase = r.NextRange(1150.0, 4200.0);
                double tau = r.NextRange(0.016, 0.044);
                double amp = (0.34 - 0.22 * (s / 27.0)) * r.NextRange(0.75, 1.15);
                AddCrystalTinkle(b, r, st, fBase, tau, amp);
            }
            // Swirling cold frost mist & air dispersion
            AddFrostNoise(b, r, 0.004, 0.52, 900.0, 5800.0, 0.52, 0.005);
            FinalizeAndSave(b, Path.Combine(outDir, "ice_shatter.wav"), 0.90);
        }

        // 9. Falling ice fragments (ice_shards_fall.wav): delicate secondary crystal settles
        {
            var r = new Rng(9012UL);
            var b = MakeBuf(0.60);
            for (int s = 0; s < 16; s++)
            {
                double st = s * 0.028 + r.NextRange(0.0, 0.018);
                double fBase = r.NextRange(1500.0, 4400.0);
                double amp = (0.36 - 0.24 * (s / 15.0)) * r.NextRange(0.7, 1.1);
                AddCrystalTinkle(b, r, st, fBase, r.NextRange(0.012, 0.028), amp);
            }
            AddFrostNoise(b, r, 0.010, 0.36, 1800.0, 5400.0, 0.22, 0.010);
            FinalizeAndSave(b, Path.Combine(outDir, "ice_shards_fall.wav"), 0.72);
        }

        // 10. Invalid merge rejection (2 variations): subtle hard ice double-knock (wooden/frozen solidity, zero beep)
        for (int v = 1; v <= 2; v++)
        {
            var r = new Rng(10000UL + (ulong)v * 67UL);
            var b = MakeBuf(0.22);
            double shift = (v == 1) ? 1.0 : 0.94;
            // First firm knock
            AddMode(b, 0.000, 235.0 * shift, 170.0 * shift, 0.022, 0.68);
            AddMode(b, 0.000, 495.0 * shift, 460.0 * shift, 0.015, 0.34);
            AddFractureBurst(b, r, 0.000, 1450.0, 1.6, 0.005, 0.26);
            // Second lower knock 68ms later ("reject")
            AddMode(b, 0.068, 178.0 * shift, 128.0 * shift, 0.024, 0.66);
            AddMode(b, 0.068, 375.0 * shift, 345.0 * shift, 0.015, 0.28);
            AddFractureBurst(b, r, 0.068, 1180.0, 1.6, 0.005, 0.22);
            AddFrostNoise(b, r, 0.000, 0.11, 1400.0, 4200.0, 0.14, 0.003);
            FinalizeAndSave(b, Path.Combine(outDir, "ice_reject_" + v + ".wav"), 0.76);
        }
    }
}
"@

Add-Type -TypeDefinition $cs -Language CSharp
[IceSynth]::GenerateAll((Resolve-Path $OutDir).Path)
$files = Get-ChildItem -Path $OutDir -Filter "*.wav" | Sort-Object Name
Write-Host ("GENERATED_ICE_WAV_COUNT=" + $files.Count)
$files | ForEach-Object { Write-Host ("  " + $_.Name + " (" + $_.Length + " bytes)") }
