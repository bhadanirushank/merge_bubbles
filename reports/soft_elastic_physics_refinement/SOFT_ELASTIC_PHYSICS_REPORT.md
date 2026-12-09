# Soft Elastic Bubble Physics, Squash & Stretch, and Collision Reconstruction Report

## 1. Video Analysis & Root Causes (`Screen Recording 2026-12-09 102453.mp4` vs `VID_20261207_162939.mp4`)

- **Latest Recording Metadata**: `540 x 988`, `30 FPS`, `28.77s`.
- **Target Scenarios Inspected**:
  - **11.6–12.7s (`Summer -> Winter`)**: In the prior recording, `Summer` fell onto `Winter`'s shoulder, remained circular, barely rebounded vertically, and slid heavily downward onto the floor.
  - **16.6–18.5s (`Autumn -> Spring`)**: `Autumn` made rigid circular contact with `Spring` and slid down its curve with negligible rebound or spring response.
- **Confirmed Source-Code Root Causes**:
  1. **No Directional Collision Deformation**: `BubbleEntity` only updated an axis-aligned velocity `squash` factor (`glass_bubble.gdshader`), lacking collision-normal orientation or damped spring impact recovery.
  2. **Restitution Step Cliff (`BoardController._physics_process`)**: `BUBBLE_RESTITUTION := 0.26` was gated by `vn < -95.0`, causing medium/diagonal collisions (`vn` between `-45` and `-95`) to collapse cleanly to `0.0` restitution (inelastic marble slide).
  3. **Aggressive Floor Bounce Cancellation (`FLOOR_STOP_VY`)**: `absf(velocity.y) < 92.0 * y_scale` zeroed floor rebounds on short/medium rebounds before transferred impact energy could rebound back into falling bubbles.
  4. **Flight Stretch Competing With Contact Compression**: Axis-aligned speed stretch remained active during collision frames.

## 2. Implemented Architecture & Tuning

### Directional Shader & Damped Spring (`glass_bubble.gdshader`, `bubble_entity.gd`)
- **Shader (`cohere/shaders/glass_bubble.gdshader`)**: Added `impact_axis` (`vec2`) and `impact_strain` (`float`) uniforms computing area-preserving deformation (`sn = clamp(1.0 - impact_strain, 0.84, 1.18)`, `st = 1.0 / sn`) along the collision normal and perpendicular tangent BEFORE evaluating `r`, `fresnel`, `soft_rim`, `dome_soft`, `gloss_spot`, `bottom_bounce`, and `outer_aura`. Expanded `_sphere_rect` & UV scale cleanly (`2.48 * radius`) so max deformation never clips borders.
- **Persistent Spring (`BubbleEntity`)**: Sub-stepped underdamped oscillator (`ELASTIC_SPRING_STIFFNESS := 380.0`, `ELASTIC_SPRING_DAMPING := 14.5`) hitting peak compression around `~55 ms`, recovering smoothly in `~165 ms` with subtle overshoot (`~21–28%`) and settling calmly (`0.0`) within `~0.28s` identically at `30 / 60 / 120 FPS`.
- **Word Stability**: `_word_labels` never rotate or stretch text glyphs; `_word_container` stays upright with only a gentle `7% * strain` micro-cushion returning to `Vector2.ZERO`.

### Soft Physical Collision & Gating (`animation_config.gd`, `board_controller.gd`)
- **Smooth Restitution Ramp**: `BUBBLE_RESTITUTION := 0.38`, `FLOOR_BOUNCE := 0.36`, `WALL_BOUNCE := 0.32`, ramped smoothly from `RESTITUTION_DEADZONE_VN := 42.0` to `RESTITUTION_FULL_VN := 115.0`, and lowered floor stop threshold (`FLOOR_STOP_VY := 54.0`).
- **Floor-Braced Support Compliance & Per-Contact Gating**: Softened pairwise positional separation (`COLLISION_POS_COMPLIANCE := 0.64`) and gated deformation dispatch cleanly via `_contact_gates` so sustained resting contacts generate zero vibration while first impacts and real rebounds trigger proportional deformation (`~2–14.5%` across `44–620 px/s`).

## 3. Visual & Performance Comparison

- **Movie Maker Benchmarks (`540x960` @ 30 FPS)**:
  - `before_soft_elastic.mp4` (`CPU 2.25 ms/frame`, `GPU 2.33 ms/frame`) vs `after_soft_elastic.mp4` (`CPU 1.15 ms/frame`, `GPU 1.14 ms/frame`).
  - Side-by-side contact comparison saved at `reports/soft_elastic_physics_refinement/compare_impacts.png`.
  - Both `Summer -> Winter` and `Autumn -> Spring` show aligned diagonal compression on both contacting bubbles, crisp elastic rebounds, natural neighbor cushioning, upright readable text, and calm rest with zero lingering vibration.

## 4. Automated Verification Results (18 / 18 Suites Passed)

| Suite | Result | Verified Output |
| :--- | :---: | :--- |
| `compile_shaders.gd` | PASS | `SHADERS_COMPILED count=2 failed=0` |
| `smoke.gd` | PASS | `SMOKE_OK` |
| `test_soft_elastic_physics.gd` | PASS | `SOFT_ELASTIC_TESTS passed=497 failed=0` |
| `test_free_drag_physics.gd` | PASS | `FREE_DRAG_TESTS passed=334 failed=0 free_trials=54 sup_trials=52` |
| `test_spawn_physics.gd` | PASS | `SPAWN_PHYS_TESTS passed=18 failed=0` |
| `test_audio_and_drag.gd` | PASS | `AUDIO_DRAG_TESTS passed=589 failed=0 max_land_err=0.0000px max_settle_err=9.6064px` |
| `test_physics_stress.gd` | PASS | `STRESS_SUMMARY scenarios=50 max_overlap=8.51px max_settle_frames=210 passed=8564 failed=0` |
| `test_bubble_gravity.gd` | PASS | `GRAVITY_TESTS passed=28 failed=0` |
| `test_bubble_support.gd` | PASS | `SUPPORT_TESTS passed=6 failed=0` |
| `test_rules.gd` | PASS | `RULES_TESTS passed=40 failed=0` |
| `test_solver.gd` | PASS | `SOLVER_SUMMARY total=35 failed=0` |
| `test_persistence.gd` | PASS | `PERSIST_TESTS passed=14 failed=0` |
| `test_interactions.gd` | PASS | `INTERACTIONS_TESTS passed=6 failed=0` |
| `test_word_animations.gd` | PASS | `WORD_ANIM_TESTS passed=16 failed=0` |
| `test_premium_ui.gd` | PASS | `PREMIUM_UI_TESTS passed=23 failed=0` |
| `test_tutorial_and_spawning.gd` | PASS | `TUT_PHYS_TESTS passed=60 failed=0` |
| `test_ui_layout.gd` | PASS | `UI_LAYOUT_SUMMARY viewports=8 failed=0` |
| `test_performance.gd` | PASS | `PERF_SUMMARY load_ms=28.633 avg_ms=0.380 p95_ms=0.862 orphan_delta=0` |
