# Automated Test Results (All 14 Suites Post-Final Edit)

Executed sequentially in headless Godot `4.7.2.stable.official.ed1daf0bf` after final edits to `board_controller.gd`, `animation_config.gd`, `bubble_entity.gd`, and tests:

| Test Suite | Result | Details |
|---|---|---|
| `res://tests/compile_shaders.gd` | PASS (`EXIT=0`) | `SHADERS_COMPILED count=2 failed=0` |
| `res://tests/test_rules.gd` | PASS (`EXIT=0`) | `RULES_TESTS passed=40 failed=0` |
| `res://tests/test_solver.gd` | PASS (`EXIT=0`) | `SOLVER_SUMMARY total=35 failed=0` (all 35 authored levels) |
| `res://tests/test_persistence.gd` | PASS (`EXIT=0`) | `PERSIST_TESTS passed=14 failed=0` |
| `res://tests/test_interactions.gd` | PASS (`EXIT=0`) | `INTERACTIONS_TESTS passed=6 failed=0` |
| `res://tests/test_audio_and_drag.gd` | PASS (`EXIT=0`) | `AUDIO_DRAG_TESTS passed=587 failed=0 attempts_55=55 max_land_err=0.0000px max_settle_err=0.0779px` |
| `res://tests/test_tutorial_and_spawning.gd` | PASS (`EXIT=0`) | `TUT_PHYS_TESTS passed=60 failed=0` |
| `res://tests/test_ui_layout.gd` | PASS (`EXIT=0`) | `UI_LAYOUT_SUMMARY viewports=8 failed=0` |
| `res://tests/test_performance.gd` | PASS (`EXIT=0`) | `PERF_SUMMARY load_ms=30.801 bubbles=12 avg_ms=0.405 p95_ms=0.781 p99_ms=1.004 max_ms=1.263 orphan_delta=0` |
| `res://tests/smoke.gd` | PASS (`EXIT=0`) | `SMOKE_OK` |
| `res://tests/test_bubble_gravity.gd` | PASS (`EXIT=0`) | `GRAVITY_TESTS passed=28 failed=0` (midair isolated/pair sleep prevention & detector) |
| `res://tests/test_bubble_support.gd` | PASS (`EXIT=0`) | `SUPPORT_TESTS passed=6 failed=0` (bottom pop wake propagation, rearrangement & debug overlay toggle) |
| `res://tests/test_spawn_physics.gd` | PASS (`EXIT=0`) | `SPAWN_PHYS_TESTS passed=18 failed=0` (reproduces & clears Defects A–F on L1/L2) |
| `res://tests/test_physics_stress.gd` | PASS (`EXIT=0`) | `STRESS_SUMMARY scenarios=50 max_overlap=13.24px max_settle_frames=210 passed=8564 failed=0` |

Total suites passed: **14 / 14**, failures: **0**, skipped: **0**.
