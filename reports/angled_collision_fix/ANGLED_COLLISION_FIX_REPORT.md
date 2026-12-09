# Targeted Physics Fix — Sticky Angled Collision Resolution Report

## 1. Defect Analysis (`Screen Recording 2026-12-09 105900.mp4`)

- **Metadata**: `542 x 990`, `30 FPS`, `7.00s` (`210` frames).
- **Observed Defect (`winter_summer_10fps.png`)**: When `Winter` dropped diagonally onto floor-anchored `Summer` (~`2.5–3.5s`), initial contact showed soft squash and light rebound, followed by an unnaturally slow **`~1.5–2.0s` downward crawl** along `Summer`'s curved flank before reaching the floor.
- **Confirmed Root Cause (`BoardController._physics_process`)**:
  - `PHYSICS_SUBSTEPS = 8` executes `480` collision solver passes per second at `60 Hz`.
  - Previously, `fric_impulse = -vt * RELATIVE_SLIDE_FRICTION / inv_sum` applied a fixed `0.032` tangential damping fraction on **every single substep** without scaling by `sub_dt`.
  - Over 1 second of curved contact, `(1 - 0.032)^480 = 1.67e-7`, removing `~99.99998%` of relative tangential speed per second and trapping sliding bubbles at a ~`58 px/s` viscous crawl velocity (`1.567–1.917s` slide duration).

## 2. Targeted Surgical Fix

Preserved all approved soft bounce constants (`BUBBLE_RESTITUTION := 0.38`, `FLOOR_BOUNCE := 0.36`, `WALL_BOUNCE := 0.32`), spring squash/stretch parameters (`ELASTIC_SPRING_STIFFNESS := 380.0`, `ELASTIC_SPRING_DAMPING := 14.5`, `IMPACT_MAX_STRAIN := 0.145`), and bubble shaders untouched.

- **Time-Consistent Dual-Regime Tangential Damping (`cohere/scripts/core/animation_config.gd`, `cohere/scripts/game/board_controller.gd`)**:
  - Added `RELATIVE_SLIDE_DAMPING_RATE := 0.72` (`/s`) so kinetic tangential slip scales smoothly by `sub_dt`: `1.0 - exp(-damp_rate * sub_dt)`.
  - Uses ultralight soap-bubble kinetic slip (`0.72 / s`) whenever `absf(vt) > 24.0 * y_scale`, preserving natural gravity acceleration along curved bubble surfaces, and gentle resting grip (`6.0 / s`) below `24.0 * y_scale` so multi-bubble piles lock down calmly without micro-creep.

## 3. Before vs After Telemetry & Visual Comparison

### Reproduction (`Winter` onto Right-Anchored `Summer`)
- **Diagnostic Sweep**:
  - `-0.25 R` offset: **`1.917s` BEFORE** -> **`0.567s` AFTER** (`3.38x` faster)
  - `-0.35 R` offset: **`1.567s` BEFORE** -> **`0.500s` AFTER** (`3.13x` faster)
  - `-0.50 R` offset: **`1.517s` BEFORE** -> **`0.483s` AFTER** (`3.14x` faster)
- **Movie Capture (`540x960` @ 30 FPS)**:
  - Initial impact bounce velocity preserved identically (`(-151.8, -43.8)` BEFORE vs `(-158.8, -42.5)` AFTER).
  - Floor arrival improved from `1.567s` to `0.500s`, and full post-impact settle improved from `2.183s` to `1.117s`.
  - Side-by-side comparison saved at `reports/angled_collision_fix/compare_angled_slide.png`.

## 4. Automated Regression Results (19 / 19 Suites Passed)

| Suite | Result | Verified Output |
| :--- | :---: | :--- |
| `test_angled_collision_physics.gd` | PASS | `ANGLED_TESTS passed=61 failed=0 ws_slide=0.500s sw_large_slide=0.317s` |
| `test_soft_elastic_physics.gd` | PASS | `SOFT_ELASTIC_TESTS passed=497 failed=0` |
| `test_physics_stress.gd` | PASS | `STRESS_SUMMARY scenarios=50 max_overlap=7.41px max_settle_frames=210 passed=8564 failed=0` |
| `test_audio_and_drag.gd` | PASS | `AUDIO_DRAG_TESTS passed=580 failed=0 attempts_55=55 max_land_err=0.0000px max_settle_err=15.6104px` |
| `test_free_drag_physics.gd` | PASS | `FREE_DRAG_TESTS passed=334 failed=0 free_trials=54 sup_trials=52` |
| `test_spawn_physics.gd` | PASS | `SPAWN_PHYS_TESTS passed=18 failed=0` |
| `test_performance.gd` | PASS | `PERF_SUMMARY load_ms=25.290 bubbles=12 avg_ms=0.423 p95_ms=0.933 orphan_delta=0` |
| All 12 remaining suites (`compile_shaders`, `smoke`, gravity, support, rules, solver, persistence, interactions, word anims, UI, tutorial) | PASS | `0` failures |
