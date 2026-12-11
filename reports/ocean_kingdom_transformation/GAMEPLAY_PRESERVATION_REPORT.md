# Gameplay Preservation & QA Verification Report (`GAMEPLAY_PRESERVATION_REPORT.md`)

## Protected Gameplay Invariants
The Ocean Kingdom visual identity transformation modified zero physics rules, gravity constants, collision impulse parameters, drag/free-release logic, category merge engine logic, move budgets, or level difficulty definitions (`board_controller.gd`, `drag_session.gd`, `merge_rule_engine.gd`, `animation_config.gd`, `levels.json` untouched).

Only the shader/color/outline presentation layers and safe Ocean Kingdom theme ID migration (`ThemeCatalog.migrate_theme_id` + `SaveManager.validate_and_sanitize`) were updated.

## Post-Edit Verification Results (All 21 Headless Suites)
- `tests/compile_shaders.gd`: `SHADERS_COMPILED count=2 failed=0`
- `tests/smoke.gd`: `SMOKE_OK`
- `tests/test_rules.gd`: `RULES_TESTS passed=40 failed=0` (`RULES_OK`)
- `tests/test_persistence.gd`: `PERSIST_TESTS passed=17 failed=0` (`PERSIST_OK`, includes legacy theme migration assertions)
- `tests/test_interactions.gd`: `INTERACTIONS_TESTS passed=6 failed=0` (`INTERACTIONS_OK`)
- `tests/test_audio_and_drag.gd`: `AUDIO_DRAG_TESTS passed=581 failed=0 attempts_55=55 max_land_err=0.0000px max_settle_err=15.6139px`
- `tests/test_gallery_settings_languages.gd`: `GAL_SET_LANG_TESTS passed=156 failed=0` (`GAL_SET_LANG_OK`)
- `tests/test_premium_ui.gd`: `PREMIUM_UI_TESTS passed=24 failed=0` (`PREMIUM_UI_OK`)
- `tests/test_ui_layout.gd`: `UI_LAYOUT_SUMMARY viewports=8 failed=0` (`UI_LAYOUT_OK`)
- `tests/test_bubble_gravity.gd`: `GRAVITY_TESTS passed=28 failed=0` (`GRAVITY_OK`)
- `tests/test_bubble_support.gd`: `SUPPORT_TESTS passed=6 failed=0` (`SUPPORT_OK`)
- `tests/test_spawn_physics.gd`: `SPAWN_PHYS_TESTS passed=18 failed=0` (`SPAWN_PHYS_OK`)
- `tests/test_tutorial_and_spawning.gd`: `TUT_PHYS_TESTS passed=60 failed=0` (`TUT_PHYS_OK`)
- `tests/test_physics_stress.gd`: `STRESS_SUMMARY scenarios=50 max_overlap=7.41px max_settle_frames=210 passed=8564 failed=0`
- `tests/test_free_drag_physics.gd`: `FREE_DRAG_TESTS passed=334 failed=0 free_trials=54 sup_trials=52`
- `tests/test_soft_elastic_physics.gd`: `SOFT_ELASTIC_TESTS passed=497 failed=0` (`SOFT_ELASTIC_OK`)
- `tests/test_angled_collision_physics.gd`: `ANGLED_TESTS passed=61 failed=0 ws_slide=0.500s sw_large_slide=0.317s`
- `tests/test_word_animations.gd`: `WORD_ANIM_TESTS passed=16 failed=0` (`WORD_ANIM_OK`)
- `tests/test_category_title_layout.gd`: `CAT_TITLE_TESTS passed=1717 failed=0 transforms=120`
- `tests/test_performance.gd`: `PERF_SUMMARY load_ms=333.487 bubbles=8 avg_ms=0.245 p95_ms=0.528 p99_ms=0.789 max_ms=1.312 orphan_delta=0`
- `tests/test_solver.gd`: `SOLVER_SUMMARY total=2350 failed=0` (`SOLVER_OK`)

## Rendered Video Performance (`--write-movie`, 540×960 @ 30 FPS)
- `ocean_ui_walkthrough.mp4` (`182 frames`): average CPU `1.31 ms/frame`, GPU `1.71 ms/frame`.
- `ocean_gameplay_l1.mp4` (`548 frames`): average CPU `1.51 ms/frame`, GPU `1.62 ms/frame`.
