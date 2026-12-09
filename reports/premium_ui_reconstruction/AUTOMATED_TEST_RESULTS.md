# Automated Test & Render Verification Results

Executed all 16 Godot 4.7.2 headless suites sequentially after the final edit (`TOTAL_SUITE_FAILURES=0`):

| Suite | Result |
| :--- | :--- |
| `compile_shaders.gd` | `SHADERS_COMPILED count=2 failed=0` |
| `test_rules.gd` | `RULES_TESTS passed=40 failed=0` |
| `test_solver.gd` | `SOLVER_SUMMARY total=35 failed=0` |
| `test_persistence.gd` | `PERSIST_TESTS passed=14 failed=0` |
| `test_interactions.gd` | `INTERACTIONS_TESTS passed=6 failed=0` |
| `test_audio_and_drag.gd` | `AUDIO_DRAG_TESTS passed=587 failed=0 max_land_err=0.0000px` |
| `test_tutorial_and_spawning.gd` | `TUT_PHYS_TESTS passed=60 failed=0` |
| `test_ui_layout.gd` | `UI_LAYOUT_SUMMARY viewports=8 failed=0` |
| `test_performance.gd` | `PERF_SUMMARY load_ms=26.076 avg_ms=0.375 p95_ms=0.742 orphan_delta=0` |
| `smoke.gd` | `SMOKE_OK` |
| `test_bubble_gravity.gd` | `GRAVITY_TESTS passed=28 failed=0` |
| `test_bubble_support.gd` | `SUPPORT_TESTS passed=6 failed=0` |
| `test_spawn_physics.gd` | `SPAWN_PHYS_TESTS passed=18 failed=0` |
| `test_physics_stress.gd` | `STRESS_SUMMARY scenarios=50 passed=8564 failed=0` |
| `test_word_animations.gd` | `WORD_ANIM_TESTS passed=16 failed=0` |
| `test_premium_ui.gd` | `PREMIUM_UI_TESTS passed=23 failed=0` |

**OpenGL 3.3 Movie Maker Profiling (`540x960 @ 30 FPS`, GTX 1650):**
- `after_ui_flow.mp4`: 182 frames rendered at `1.06 ms/frame` CPU and `1.15 ms/frame` GPU (`6.84 ms/frame` encode).
