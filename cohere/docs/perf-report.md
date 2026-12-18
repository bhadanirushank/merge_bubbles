# Phase 12 Performance Report vs Phase 0 Baseline

- **Date:** 2026-12-18 (`phase-12`)
- **Platform:** Windows 11 desktop · Godot `4.7.2.stable` · OpenGL `3.3.0` (`gl_compatibility`, NVIDIA GeForce GTX 1650)

## 1. Gameplay Frame Budget & Load Comparison (`res://tests/test_performance.gd`)
| Metric | Phase 0 Baseline (`baseline.md`) | Phase 12 Measured | Delta | Budget |
|---|---|---|---|---|
| `load_ms` (Level + LevelRepository init) | `476.046 ms` | `434.108 ms` | `-8.8%` | `<= 1500 ms` |
| `avg_ms` (Physics + Process tick) | `0.465 ms` | `0.458 ms` | `-1.5%` | `<= 4.0 ms` |
| `p95_ms` | `1.023 ms` | `0.967 ms` | `-5.5%` | `<= 8.0 ms` |
| `p99_ms` | `1.445 ms` | `1.448 ms` | `+0.2%` | `<= 12.0 ms` |
| `max_ms` | `1.743 ms` | `1.519 ms` | `-12.8%` | `<= 16.6 ms` |
| `orphan_delta` | `0` | `0` | `0` | `== 0` |

## 2. Stress & Regression Suites (`tests/perf/`)
- `test_frame_budget.gd` (Level 2350 late-game dense board, 300 ticks @ 60 Hz): `load_ms = 435.725 ms`, `avg_ms = 0.561 ms`, `p95_ms = 1.320 ms` (`2/2 PASS`).
- `test_leaks.gd` (3× full 4-tab cycles on `ArkShell` + full `BoardController`/`LevelSession` mount/unmount): `orphan_delta = 0` (`2/2 PASS`).
- `test_contrast_tokens.gd`: `13/13 PASS` across `ArkTokens` and all 4 realm palettes (`>= 4.5:1` body/CTA, `>= 3.0:1` gold accent).
