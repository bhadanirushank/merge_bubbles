# Automated Test Results (Post-Refinement Final Build)

All checks below ran after the final edit using `C:\Users\rushank\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe` (`4.7.2.stable.official.ed1daf0bf`).

## 1. Headless & Script Verification Matrix

| Suite / Check | Script / Flags | Exit Code | Observed Output | Coverage |
|---|---|---|---|---|
| **Static Script Compile** | `check_scripts_compile.gd` | `0` | `scripts checked: 31, broken: 0` | All 31 GDScript files across core, services, game, UI, tests |
| **Audio Bus Audit** | `check_audio_buses.gd` | `0` | `buses in layout: Master, Music, SFX, UI; unknown bus references: 0` | Bus routing integrity across `AudioManager` & `default_bus_layout.tres` |
| **GLSL Shader Compile** | `res://tests/compile_shaders.gd` | `0` | `SHADERS_COMPILED count=2 failed=0` | Compiles `glass_bubble.gdshader` & `starfield_bg.gdshader` |
| **Game Rules Unit Suite** | `res://tests/test_rules.gd` | `0` | `RULES_TESTS passed=40 failed=0` (`RULES_OK`) | Merge rules, invalid move/streak penalty, last-move pop safety, waves, subcategories, modifiers, boosters, hearts, spin |
| **35-Level Solver Check** | `res://tests/test_solver.gd` | `0` | `SOLVER_SUMMARY total=35 failed=0` (`SOLVER_OK`) | Full deadlock & move-budget verification across L01–L35 |
| **Persistence & Backup** | `res://tests/test_persistence.gd` | `0` | `PERSIST_TESTS passed=14 failed=0` (`PERSIST_OK`) | Atomic write, `.bak` recovery, schema sanitization |
| **Responsive UI & Focus** | `res://tests/test_ui_layout.gd` | `0` | `UI_LAYOUT_SUMMARY viewports=4 failed=0` (`UI_LAYOUT_OK`) | Non-overlap, bounds & focus ownership at `540x960`, `540x1200`, `720x960`, `360x640` |
| **Heavy-Board Benchmark** | `res://tests/test_performance.gd` | `0` | `PERF_SUMMARY load_ms=29.733 bubbles=12 avg_ms=0.304 p95_ms=0.439 p99_ms=0.677 max_ms=0.921 orphan_delta=0` (`PERF_OK`) | 600-frame physics/render tick timing on L35 + node leak check |
| **Interaction & Rebound** | `res://tests/test_interactions.gd` | `0` | `INTERACTIONS_TESTS passed=6 failed=0` (`INTERACTIONS_OK`) | Modal input lock, 8x rapid taps safety, invalid merge move/streak/entity preservation, Out of Moves revive, `_pick_topmost()` |
| **End-to-End Smoke** | `res://tests/smoke.gd` | `0` | `SMOKE_OK` | Splash -> Home -> L01 tutorial drag merge (`moves=49`) -> Settings modal -> L03 Subcategories -> Link swoop -> Win modal |
| **Main Scene 240f Soak** | `--headless --quit-after 240` | `0` | Clean 240-frame teardown, 0 script errors | Full `res://scenes/main.tscn` autoload + scene boot |

## 2. Live OpenGL 3.3 GPU Profiling (`--fixed-fps 60 --write-movie`)

Executed on `NVIDIA - GeForce GTX 1650` (`540 × 960`, `347` frames = `5.47 s`, `updated_gameplay.mp4`):
- **CPU render time:** `1.24 ms/frame` average (`0.43 s` total across 347 frames)
- **GPU render time:** `1.00 ms/frame` average (`0.35 s` total across 347 frames)
- **Encoding time:** `6.72 ms/frame` average (`83%` real-time Movie Maker speed)
