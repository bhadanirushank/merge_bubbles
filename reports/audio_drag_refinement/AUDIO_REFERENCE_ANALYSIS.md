# Audio Reference Analysis — Merge Bubbles

## 1. Reference Recording Metadata
- **Source Video:** `C:\Users\rushank\Desktop\Screenrecorder-2026-12-03-17-40-41-614.mp4` (`1220x2712`, `~71.98s`, contains audio track)
- **Analysis Extract (Not Redistributed):** `reports/audio_drag_refinement/audio_analysis/ref_audio.wav` (`6,348,878` bytes, `71.98s`, `44.1 kHz` 16-bit mono PCM)

## 2. EBU R128 Loudness & Spectral Dynamics (`ffmpeg ebur128`)
| Metric | Measured Reference (`ref_audio.wav`) | Measured Godot OpenGL Mix (`after_audio.wav`) |
|---|---:|---:|
| Integrated Loudness (`I`) | `-21.1 LUFS` | `-23.2 LUFS` |
| Loudness Range (`LRA`) | `2.9 LU` | `2.8 LU` |
| True Peak | `-1.4 dBFS` | `< -3.5 dBFS` (individual clips capped `-4.2 dB`) |
| Background Window Median | `-16.9 dB` (p10 `-20.8 dB`, p90 `-14.1 dB`) | `-26..-28 LUFS` bed + `-16..-18 LUFS` SFX peaks |

## 3. Observed Reference Timeline & Acoustic Signature
1. **Continuous Ambient Music (`0.0s – 71.98s`):**
   - Soft ambient cosmic synth pad plays uninterrupted across Home (`0.0–4.3s`), Subcategories modal (`5.2–9.2s`), Level 3 gameplay, Out-of-Moves / Level Failed, and Retry (`55–72s`).
   - Zero restarts on modal opens/closes or level transitions; low dynamic variance (`LRA 2.9 LU`) keeps gameplay readable and relaxing.
2. **Bubble Pickup (`~26.22–26.385s`):**
   - Short glassy high-frequency attack (`high band: -40.8 -> -32.4 dB`) synchronized with finger touch-down (`Skincare` bubble lifted, white pickup halo).
3. **Invalid Merge Rejection (`~26.654–26.759s`):**
   - Muted low-mid downward boop/thud (`low band: -14.2 dB` vs `-21.0 dB` baseline median), avoiding harsh buzzer tones, clearly contrasted against high chimes.
4. **Valid Merge Chimes (`17.239–17.344s` `Butter+Flour`, `27.119s` `Foundation+Blush`):**
   - Bright glassy upward bell/water-pop transient (`high band: -27.3 dB` and `-25.8 dB`).

## 4. Design Calibration Applied to Original Godot Audio
- Generated 25 original synthesized PCM WAV assets (`44.1 kHz`, DC-removed, 4ms soft tails) rather than copying proprietary APK audio.
- Dedicated `Music` (`-4.0 dB`), `SFX` (`-1.5 dB`), and `UI` (`-2.5 dB`) sub-buses ensure crisp SFX separation above the continuous `16.00s` seamless-loop space pad (`ambient_cosmos.wav`).
