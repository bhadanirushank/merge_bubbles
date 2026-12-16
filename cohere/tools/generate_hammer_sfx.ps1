param(
    [string]$OutDir = "D:\antigravity workspace\game\merge_bubbles\cohere\assets\audio\hammer"
)

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$SR = 44100

function Write-Wav([string]$Path, [double[]]$Samples) {
    $peak = 0.0
    for ($i = 0; $i -lt $Samples.Length; $i++) {
        $a = [Math]::Abs($Samples[$i])
        if ($a -gt $peak) { $peak = $a }
    }
    $norm = if ($peak -gt 0.88) { 0.85 / $peak } else { 1.0 }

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

# 1. hammer_whoosh.wav — upward magical anticipation chime + accelerating downward air swoosh (0.36s)
$whoosh = New-Object double[] ([int](0.36 * $SR))
$rng = New-Object System.Random(4102)
$lp = 0.0; $lp2 = 0.0
for ($i = 0; $i -lt $whoosh.Length; $i++) {
    $t = $i / [double]$SR
    $u = $t / 0.36
    # Rising pitch swoosh peaking cleanly right near the end of downswing (u ~ 0.78)
    $env = [Math]::Pow([Math]::Sin([Math]::PI * [Math]::Pow($u, 0.78)), 1.35)
    $cf = 240.0 + 1850.0 * [Math]::Pow($u, 1.8)
    $alpha = [Math]::Min(0.65, (2.0 * [Math]::PI * $cf) / $SR)
    $w = $rng.NextDouble() * 2.0 - 1.0
    $lp += $alpha * ($w - $lp)
    $lp2 += ($alpha * 0.45) * ($lp - $lp2)
    $band = ($lp - $lp2 * 0.52) * 1.9
    # Shimmer harmonic glissando
    $shimmer = 0.14 * [Math]::Sin(2.0 * [Math]::PI * (620.0 + 880.0 * $u * $u) * $t) * [Math]::Exp(-[Math]::Abs($u - 0.65) * 4.0)
    $whoosh[$i] = ($band * 0.68 + $shimmer) * $env
}
Write-Wav (Join-Path $OutDir "hammer_whoosh.wav") $whoosh

# 2. hammer_impact_magic.wav — resonant golden anvil/gemstone chime + crisp sub impact (0.52s)
$imp = New-Object double[] ([int](0.52 * $SR))
for ($i = 0; $i -lt $imp.Length; $i++) {
    $t = $i / [double]$SR
    # Crisp low sub punch (160Hz -> 55Hz exponential drop)
    $subF = 55.0 + 145.0 * [Math]::Exp(-$t * 42.0)
    $sub = 0.62 * [Math]::Sin(2.0 * [Math]::PI * $subF * $t) * [Math]::Exp(-$t * 22.0)
    # Metallic golden mallet strike (harmonic partial stack)
    $ringEnv = [Math]::Exp(-$t * 7.2)
    $atk = [Math]::Min(1.0, $t / 0.004)
    $bell = (0.42 * [Math]::Sin(2.0 * [Math]::PI * 587.33 * $t) +
             0.30 * [Math]::Sin(2.0 * [Math]::PI * 880.00 * $t) +
             0.20 * [Math]::Sin(2.0 * [Math]::PI * 1174.66 * $t) +
             0.14 * [Math]::Sin(2.0 * [Math]::PI * 1760.00 * $t) * [Math]::Exp(-$t * 14.0)) * $ringEnv
    # Turquoise gem sparkle tail
    $spark = 0.12 * [Math]::Sin(2.0 * [Math]::PI * 2349.32 * $t) * [Math]::Exp(-$t * 10.5)
    $imp[$i] = ($sub + ($bell + $spark) * 0.72) * $atk
}
Write-Wav (Join-Path $OutDir "hammer_impact_magic.wav") $imp

# 3. hammer_ocean_splash.wav — aquatic bubble pop + sparkling water splash droplets (0.55s)
$spl = New-Object double[] ([int](0.55 * $SR))
$rngS = New-Object System.Random(8841)
$lpS = 0.0
for ($i = 0; $i -lt $spl.Length; $i++) {
    $t = $i / [double]$SR
    $popF = 290.0 + 420.0 * [Math]::Min(1.0, $t / 0.045)
    $pop = 0.55 * [Math]::Sin(2.0 * [Math]::PI * $popF * $t) * [Math]::Exp(-$t * 28.0)
    # Water fizz/spray filtered noise
    $wS = $rngS.NextDouble() * 2.0 - 1.0
    $cfS = 1400.0 + 1800.0 * [Math]::Exp(-$t * 5.0)
    $aS = [Math]::Min(0.55, (2.0 * [Math]::PI * $cfS) / $SR)
    $lpS += $aS * ($wS - $lpS)
    $splashEnv = [Math]::Min(1.0, $t / 0.012) * [Math]::Exp(-$t * 5.2)
    # Layered droplet blips
    $drop1 = 0.22 * [Math]::Sin(2.0 * [Math]::PI * (640.0 + 520.0 * [Math]::Max(0.0, $t - 0.05)) * $t) * [Math]::Exp(-[Math]::Max(0.0, $t - 0.05) * 32.0) * $(if ($t -gt 0.05) { 1.0 } else { 0.0 })
    $drop2 = 0.18 * [Math]::Sin(2.0 * [Math]::PI * (780.0 + 480.0 * [Math]::Max(0.0, $t - 0.12)) * $t) * [Math]::Exp(-[Math]::Max(0.0, $t - 0.12) * 30.0) * $(if ($t -gt 0.12) { 1.0 } else { 0.0 })
    $spl[$i] = $pop + ($lpS * 0.45 * $splashEnv) + $drop1 + $drop2
}
Write-Wav (Join-Path $OutDir "hammer_ocean_splash.wav") $spl

Write-Output "HAMMER_SFX_GENERATED -> $OutDir"