# 10 — Test Results

All checks below were executed on the **final unchanged workspace** after all edits using `Godot_v4.7.2-stable_win64_console.exe` (`4.7.2.stable.official.ed1daf0bf`).

## 1. Automated Verification Summary

| Check / Test Suite | Command | Exit Code | Result | Scope |
|---|---|---|---|---|
| **Static Script Compilation** | `--headless --path cohere --script .../check_scripts_compile.gd` | `0` | `scripts checked: 30, broken: 0` | Compiles all 30 GDScript files across core, services, game, UI, and tests |
| **Audio Bus Audit** | `--headless --path cohere --script .../check_audio_buses.gd` | `0` | `buses in layout: Master, Music, SFX, UI; unknown bus references: 0` | Verifies bus layout integrity & AudioManager references |
| **Shader Compilation** | `--headless --path cohere --script res://tests/compile_shaders.gd` | `0` | `SHADERS_COMPILED count=2 failed=0` | Loads & validates `glass_bubble.gdshader` and `starfield_bg.gdshader` |
| **Rule Engine Unit Tests** | `--headless --path cohere --script res://tests/test_rules.gd` | `0` | `RULES_TESTS passed=40 failed=0` (`RULES_OK`) | Merging, invalid move/streak penalty, last-move category save, streak bonus, wave triggers, subcategories, frozen/locked/hidden/scrambled modifiers, Link/Lightbulb/Compass boosters, Hearts timer, Daily Spin weighted PRNG |
| **35-Level Solvability Suite** | `--headless --path cohere --script res://tests/test_solver.gd` | `0` | `SOLVER_SUMMARY total=35 failed=0` (`SOLVER_OK`) | Simulates wave drops, subcategory transforms, modifier unlocks, and streak bonuses on L01–L35 |
| **Persistence & Migration** | `--headless --path cohere --script res://tests/test_persistence.gd` | `0` | `PERSIST_TESTS passed=14 failed=0` (`PERSIST_OK`) | Atomic write/rename, primary corruption `.bak` recovery, schema sanitization, offline persistence parity |
| **Responsive UI & Focus** | `--headless --path cohere --script res://tests/test_ui_layout.gd` | `0` | `UI_LAYOUT_SUMMARY viewports=4 failed=0` (`UI_LAYOUT_OK`) | Bounds containment, HUD/play-rect separation, non-overlapping buttons, and modal focus ownership across `540x960`, `540x1200`, `720x960`, `360x640` |
| **Heavy-Board Performance** | `--headless --path cohere --script res://tests/test_performance.gd` | `0` | `PERF_SUMMARY load_ms=21.485 bubbles=12 avg_ms=0.310 p95_ms=0.433 p99_ms=0.685 max_ms=1.083 orphan_delta=0` (`PERF_OK`) | 600-frame CPU step benchmark on Level 35 + orphan node leak assertion |
| **End-to-End Flow Smoke** | `--headless --path cohere --script res://tests/smoke.gd` | `0` | `SMOKE_OK` | Splash -> Home -> L01 Wave 0 physics settle -> simulated drag merge (`moves: 50 -> 49`, `merges_count: 1`) -> Settings modal -> L03 Subcategories modal -> Link booster swoop -> `PERFECT!` win modal |
| **Main Scene Boot Soak** | `--headless --path cohere --quit-after 240` | `0` | Clean 240-frame exit, 0 `SCRIPT ERROR` | Full project boot (`res://scenes/main.tscn` + autoloads) |
| **Live GPU Visual Renders** | `--rendering-driver opengl3 --script .../capture_visuals.gd` | `0` | `RENDERS_OK` (7 PNGs saved, visually inspected) | OpenGL 3.3 rendered frames at `540x960` for Splash, Home, L01 Tutorial, L02 Board, Settings, Reward, Win |

## 2. Notes & Test Environment Disclosures

- Headless engine exit emits Godot's stock `WARNING: 2 ObjectDB instances were leaked at exit` / `ERROR: 1 resources still in use at exit` on `--script` / `--quit-after` shutdown (pre-existing Godot CLI SceneTree teardown message; zero GDScript compile or runtime errors occurred).
- `test_ui_layout.gd` uses isolated `SubViewport` controls; all 4 viewport aspect ratios (`9:16`, `9:20`, `3:4`, compact `360x640`) passed with zero clipping and zero overlaps.
- Android device APK compilation/deployment of Cohere was not run because Android export templates are not installed in `%APPDATA%\Godot\export_templates`.
