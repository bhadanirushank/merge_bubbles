# Decorative Bubble Animation Analysis (Part A)

## 1. Reference Recording Observation (`Screen Recording 2026-12-09 094356.mp4`)

- **Metadata**: `536 x 990`, `30.0 FPS`, `10.60s` (`318` video frames).
- **Screen & Elements Inspected**: Home Screen (`HomeView` in `cohere/scripts/ui/home_view.gd`), containing three small decorative glass orbs surrounding the central hero mascot and large centerpiece glass bubble:
  1. **DecorOrb_1** (foreground bottom-left rim bubble, `64.0 px`, child of `_hero_stage`, `local_base = Vector2(44, 278)`).
  2. **DecorOrb_2** (left upper ambient bubble, `44.0 px`, anchor `Vector2(0.24, 0.35)`).
  3. **DecorOrb_3** (right ambient bubble, `34.0 px`, anchor `Vector2(0.79, 0.42)`).

## 2. Root Cause of Stiff Appearance

In the prior `HomeView._process()` implementation:
- All three orbs advanced at a uniform angular rate `0.95 rad/s` (`~6.61s` cycle), producing nearly flat sinusoidal trajectories of only `4.0-8.0 px` horizontal and `5.0-10.0 px` vertical displacement.
- Without distinct periods, phases, harmonic axis ratios, or subtle breathing scale, the three decorative bubbles looked nearly stationary across short home-screen views.

## 3. Solution Implemented (`cohere/scripts/ui/home_view.gd`)

Each decorative bubble now runs an independent, continuous, `delta`-driven periodic loop (`_bob_time += delta`) with zero tween restarts or position snaps:

| Bubble | Size (px) | Period (s) | Amp Y (px) | Amp X (px) | Initial Phase (rad) | Scale Amp | Scale Period (s) |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `DecorOrb_1` | 64.0 | 3.2 | 10.0 | 4.0 | 0.45 | 0.022 | 3.9 |
| `DecorOrb_2` | 44.0 | 4.1 | 15.0 | 6.5 | 2.35 | 0.028 | 4.7 |
| `DecorOrb_3` | 34.0 | 2.8 | 8.5 | 4.5 | 4.65 | 0.025 | 3.4 |

- **Smooth Continuity**: Uses `sin(ph0 + _bob_time * (TAU / period))` vertically and `cos(ph0 * 0.73 + _bob_time * (omega * 0.87))` horizontally, scaled by `ui_s = clampf(minf(vis.x / 540.0, vis.y / 960.0), 0.78, 1.45)` with centered `pivot_offset = orb.size * 0.5`.
- **Visual Verification**: Verified in `after_refinement.mp4` (`after_frames/after_sheet_01.png`) and `compare_scenarios.png`, as well as automated `>= 15.5s` (`465`-frame) continuous sampling in `test_free_drag_physics.gd`.
