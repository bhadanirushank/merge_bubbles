param(
    [string]$OutDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\audio\cloud"
)

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$SR = 44100

function Write-Wav([string]$Path, [double[]]$Samples) {
    $peak = 0.0
    for ($i = 0; $i -lt $Samples.Length; $i++) {
        $a = [Math]::Abs($Samples[$i])
        if ($a -gt $peak) { $peak = $a }
    }
    $norm = if ($peak -gt 0.90) { 0.88 / $peak } else { 1.0 }

    $fs = [System.IO.File]::Open($Path, [System.IO.FileMode]::Create)
    $bw = New-Object System.IO.BinaryWriter($fs)
    $dataBytes = $Samples.Length * 2
    $bw.Write([System.Text.Encoding]::ASCII.GetBytes("RIFF"))
    $bw.Write([int](36 + $dataBytes))
    $bw.Write([System.Text.Encoding]::ASCII.GetBytes("WAVE"))
    $bw.Write([System.Text.Encoding]::ASCII.GetBytes("fmt "))
    $bw.Write([int]16)
    $bw.Write([int16]1)
    $bw.Write([int16]1)
    $bw.Write([int]$SR)
    $bw.Write([int]($SR * 2))
    $bw.Write([int16]2)
    $bw.Write([int16]16)
    $bw.Write([System.Text.Encoding]::ASCII.GetBytes("data"))
    $bw.Write([int]$dataBytes)
    for ($i = 0; $i -lt $Samples.Length; $i++) {
        $v = [Math]::Max(-1.0, [Math]::Min(1.0, $Samples[$i] * $norm))
        $bw.Write([int16]([Math]::Round($v * 32767.0)))
    }
    $bw.Close()
    $fs.Close()
}

function New-Buf([double]$Dur) {
    return New-Object double[] ([int]([Math]::Ceiling($Dur * $SR)))
}

function Add-Chime([double[]]$Buf, [double]$StartSec, [double]$DurSec, [double]$Freq, [double]$Amp, [double]$AttackSec = 0.008) {
    $i0 = [int]($StartSec * $SR)
    $len = [int]($DurSec * $SR)
    $atk = [Math]::Max(1, [int]($AttackSec * $SR))
    $phase = 0.0
    for ($k = 0; $k -lt $len; $k++) {
        $idx = $i0 + $k
        if ($idx -ge $Buf.Length) { break }
        $t = $k / [double]$SR
        $envAtk = if ($k -lt $atk) { $k / [double]$atk } else { 1.0 }
        $envDec = [Math]::Exp(-$t * (4.6 / [Math]::Max(0.12, $DurSec)))
        $sig = (0.72 * [Math]::Sin(2.0 * [Math]::PI * $Freq * $t) +
                0.20 * [Math]::Sin(2.0 * [Math]::PI * $Freq * 2.0 * $t) * [Math]::Exp(-$t * 8.0) +
                0.08 * [Math]::Sin(2.0 * [Math]::PI * $Freq * 3.0 * $t) * [Math]::Exp(-$t * 14.0))
        $Buf[$idx] += $sig * $envAtk * $envDec * $Amp
    }
}

function Add-AirPoof([double[]]$Buf, [double]$StartSec, [double]$DurSec, [double]$CenterHz, [double]$SweepHz, [double]$Amp, [int]$Seed) {
    $rng = New-Object System.Random($Seed)
    $i0 = [int]($StartSec * $SR)
    $len = [int]($DurSec * $SR)
    $lp = 0.0
    $lp2 = 0.0
    $bp = 0.0
    for ($k = 0; $k -lt $len; $k++) {
        $idx = $i0 + $k
        if ($idx -ge $Buf.Length) { break }
        $u = $k / [double][Math]::Max(1, $len)
        $t = $k / [double]$SR
        $env = [Math]::Sin([Math]::PI * [Math]::Pow($u, 0.62)) * [Math]::Exp(-$u * 2.4)
        $white = ($rng.NextDouble() * 2.0 - 1.0)
        $f = $CenterHz + ($SweepHz - $CenterHz) * $u
        $alpha = [Math]::Min(0.45, (2.0 * [Math]::PI * $f) / $SR)
        $lp += $alpha * ($white - $lp)
        $lp2 += ($alpha * 0.55) * ($lp - $lp2)
        $band = $lp - $lp2 * 0.45
        # Soft airy sub-puff cosine cushion
        $thump = [Math]::Sin(2.0 * [Math]::PI * (120.0 + 95.0 * (1.0 - $u)) * $t) * [Math]::Exp(-$t * 28.0) * 0.35
        $Buf[$idx] += ($band * 1.9 + $thump) * $env * $Amp
    }
}

# 1. Soft cloud collisions (4 variations: pillowy airy poof + faint high dust shimmer)
$collideFreqs = @(1318.5, 1568.0, 1760.0, 1480.0)
for ($v = 1; $v -le 4; $v++) {
    $b = New-Buf 0.19
    Add-AirPoof $b 0.000 0.14 (520 + $v * 45) (260 + $v * 20) 0.32 (100 + $v)
    Add-Chime   $b 0.004 0.16 $collideFreqs[$v - 1] 0.11 0.010
    Write-Wav "$OutDir\cloud_collide_$v.wav" $b
}

# 2. Gentle pickup / grab (2 variations: airy upward brush + soft harp harmonic)
$grabNotes = @(880.0, 1046.5)
for ($v = 1; $v -le 2; $v++) {
    $b = New-Buf 0.22
    Add-AirPoof $b 0.000 0.15 360 760 0.26 (200 + $v)
    Add-Chime   $b 0.010 0.18 $grabNotes[$v - 1] 0.20 0.008
    Write-Wav "$OutDir\cloud_grab_$v.wav" $b
}

# 3. Soft cushioned cloud landing (3 variations)
$landNotes = @(659.25, 783.99, 698.46)
for ($v = 1; $v -le 3; $v++) {
    $b = New-Buf 0.24
    Add-AirPoof $b 0.000 0.19 (340 + $v * 30) 190 0.38 (300 + $v)
    Add-Chime   $b 0.006 0.20 $landNotes[$v - 1] 0.14 0.012
    Write-Wav "$OutDir\cloud_land_$v.wav" $b
}

# 4. First merge — soft poof + gentle 2-note magical sparkle chime (3 variants)
$m1Pairs = @(@(783.99, 1046.50), @(880.00, 1174.66), @(987.77, 1318.51))
$names3 = @("a", "b", "c")
for ($i = 0; $i -lt 3; $i++) {
    $b = New-Buf 0.44
    Add-AirPoof $b 0.000 0.22 440 820 0.34 (400 + $i)
    Add-Chime   $b 0.010 0.28 $m1Pairs[$i][0] 0.26 0.008
    Add-Chime   $b 0.075 0.34 $m1Pairs[$i][1] 0.30 0.008
    Write-Wav "$OutDir\cloud_merge_1_$($names3[$i]).wav" $b
}

# 5. Second merge (3-word) — richer airy swirl + warm 3-note celestial triad chime (3 variants)
$m2Triads = @(@(783.99, 987.77, 1479.98), @(880.00, 1174.66, 1567.98), @(987.77, 1318.51, 1760.00))
for ($i = 0; $i -lt 3; $i++) {
    $b = New-Buf 0.54
    Add-AirPoof $b 0.000 0.30 480 980 0.36 (500 + $i)
    Add-Chime   $b 0.008 0.34 $m2Triads[$i][0] 0.24 0.008
    Add-Chime   $b 0.055 0.38 $m2Triads[$i][1] 0.26 0.008
    Add-Chime   $b 0.110 0.42 $m2Triads[$i][2] 0.30 0.008
    Write-Wav "$OutDir\cloud_merge_2_$($names3[$i]).wav" $b
}

# 6. Category complete (4-word Royal Cloud lock-in) — heavenly harp/celesta Lydian rise
$bComp = New-Buf 0.85
Add-AirPoof $bComp 0.000 0.42 420 1100 0.32 601
$compFreqs = @(523.25, 659.25, 783.99, 987.77, 1174.66, 1567.98)
for ($i = 0; $i -lt $compFreqs.Length; $i++) {
    Add-Chime $bComp ($i * 0.055) 0.52 $compFreqs[$i] (0.20 + $i * 0.02) 0.008
}
Write-Wav "$OutDir\cloud_complete.wav" $bComp

# 7. Final dissolve — heavenly sparkle cascade + soft dispersive cloud burst
$bDis = New-Buf 0.92
Add-AirPoof $bDis 0.000 0.48 680 280 0.42 701
$disFreqs = @(1046.50, 1318.51, 1567.98, 1975.53, 2349.32, 2637.02)
for ($i = 0; $i -lt $disFreqs.Length; $i++) {
    Add-Chime $bDis (0.015 + $i * 0.048) 0.56 $disFreqs[$i] (0.24 - $i * 0.015) 0.006
}
Write-Wav "$OutDir\cloud_dissolve.wav" $bDis

# 8. Incorrect merge — gentle muted cotton poof + soft descending pastel sigh (2 variations)
for ($v = 1; $v -le 2; $v++) {
    $b = New-Buf 0.30
    Add-AirPoof $b 0.000 0.18 (280 + $v * 20) 150 0.42 (800 + $v)
    Add-Chime   $b 0.008 0.16 (440.0 - $v * 18.0) 0.18 0.010
    Add-Chime   $b 0.085 0.20 (349.23 - $v * 14.0) 0.16 0.010
    Write-Wav "$OutDir\cloud_reject_$v.wav" $b
}

Write-Host "CLOUD_SFX_GENERATED count=$((Get-ChildItem $OutDir\*.wav).Count)"
