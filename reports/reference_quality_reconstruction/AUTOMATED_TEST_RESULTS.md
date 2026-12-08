# Automated Test Results (Final Run After All Edits)

Executed sequentially in headless Godot `4.7.2.stable.official.ed1daf0bf` on Windows after all final edits (`board_controller.gd`, `bubble_entity.gd`, `game_hud.gd`, `ui_theme.gd`, `particle_manager.gd`, `animation_config.gd`, `theme_catalog.gd`, `main.gd`, `starfield_bg.gdshader`, `glass_bubble.gdshader`).

| Test Script | Result | Assertions / Coverage |
|---|---|---|
| `res://tests/compile_shaders.gd` | PASS (`EXIT=0`) | `SHADERS_COMPILED count=2 failed=0` (`glass_bubble.gdshader`, `starfield_bg.gdshader`) |
| `res://tests/test_rules.gd` | PASS (`EXIT=0`) | `RULES_TESTS passed=40 failed=0` |
| `res://tests/test_solver.gd` | PASS (`EXIT=0`) | `SOLVER_SUMMARY total=35 failed=0` (all 35 authored levels solvable cleanly) |
| `res://tests/test_persistence.gd` | PASS (`EXIT=0`) | `PERSIST_TESTS passed=14 failed=0` (atomic save + corruption recovery) |
| `res://tests/test_interactions.gd` | PASS (`EXIT=0`) | `INTERACTIONS_TESTS passed=6 failed=0` (drag/tap/invalid merge/modal lock) |
| `res://tests/test_audio_and_drag.gd` | PASS (`EXIT=0`) | `AUDIO_DRAG_TESTS passed=587 failed=0 attempts_55=55 max_land_err=0.0000px max_settle_err=0.1907px` |
| `res://tests/test_tutorial_and_spawning.gd` | PASS (`EXIT=0`) | `TUT_PHYS_TESTS passed=60 failed=0` (Wave 0 centered cluster, zero stationary creep, tangent pairwise spacing, Wave 1 top pour + settle, Level 2 20-bubble settle + contextual idle hint) |
| `res://tests/test_ui_layout.gd` | PASS (`EXIT=0`) | `UI_LAYOUT_SUMMARY viewports=8 failed=0` (`360x640`, `390x844`, `540x960`, `540x1200`, `720x960`, `860x1920`, `1080x2400`, `1220x2712`: compact Level bar `<= 0.44 W`, flush Dock edges, circular Gear button, zero overlap/clipping) |
| `res://tests/test_performance.gd` | PASS (`EXIT=0`) | `PERF_SUMMARY load_ms=27.994 bubbles=12 avg_ms=0.309 p95_ms=0.595 p99_ms=0.716 max_ms=0.919 orphan_delta=0` |
| `res://tests/smoke.gd` | PASS (`EXIT=0`) | `SMOKE_OK` (Splash -> Home -> Level 1 drag merge -> progression) |

Total test suites passed: **10 / 10**, failures: **0**, skipped: **0**.
