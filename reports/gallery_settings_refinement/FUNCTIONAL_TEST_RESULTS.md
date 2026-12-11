# Functional & Regression Test Results

All `21/21` Godot test suites passed with `exit=0` (`0` failures) after the final UI, localization, and icon refinements:

| Suite | Result |
| --- | --- |
| `tests/compile_shaders.gd` | `SHADERS_COMPILED count=2 failed=0` |
| `tests/smoke.gd` | `SMOKE_OK` |
| `tests/test_gallery_settings_languages.gd` | `GAL_SET_LANG_TESTS passed=156 failed=0` (`GAL_SET_LANG_OK`) |
| `tests/test_premium_ui.gd` | `PREMIUM_UI_TESTS passed=24 failed=0` (`PREMIUM_UI_OK`) |
| `tests/test_ui_layout.gd` | `UI_LAYOUT_SUMMARY viewports=8 failed=0` (`UI_LAYOUT_OK`) |
| `tests/test_audio_and_drag.gd` | `AUDIO_DRAG_TESTS passed=580 failed=0 attempts_55=55 max_land_err=0.0000px max_settle_err=14.5447px` (`AUDIO_DRAG_OK`) |
| `tests/test_persistence.gd` | `PERSIST_TESTS passed=14 failed=0` (`PERSIST_OK`) |
| `tests/test_interactions.gd` | `INTERACTIONS_TESTS passed=6 failed=0` (`INTERACTIONS_OK`) |
| `tests/test_category_title_layout.gd` | `CAT_TITLE_TESTS passed=1713 failed=0 transforms=120` (`CAT_TITLE_OK`) |
| `tests/test_word_animations.gd` | `WORD_ANIM_TESTS passed=16 failed=0` (`WORD_ANIM_OK`) |
| `tests/test_angled_collision_physics.gd` | `ANGLED_TESTS passed=61 failed=0 ws_slide=0.500s sw_large_slide=0.317s` (`ANGLED_OK`) |
| `tests/test_soft_elastic_physics.gd` | `SOFT_ELASTIC_TESTS passed=497 failed=0` (`SOFT_ELASTIC_OK`) |
| `tests/test_free_drag_physics.gd` | `FREE_DRAG_TESTS passed=334 failed=0 free_trials=54 sup_trials=52` (`FREE_DRAG_OK`) |
| `tests/test_spawn_physics.gd` | `SPAWN_PHYS_TESTS passed=18 failed=0` (`SPAWN_PHYS_OK`) |
| `tests/test_bubble_gravity.gd` | `GRAVITY_TESTS passed=28 failed=0` (`GRAVITY_OK`) |
| `tests/test_bubble_support.gd` | `SUPPORT_TESTS passed=6 failed=0` (`SUPPORT_OK`) |
| `tests/test_rules.gd` | `RULES_TESTS passed=40 failed=0` (`RULES_OK`) |
| `tests/test_solver.gd` | `SOLVER_SUMMARY total=35 failed=0` (`SOLVER_OK`) |
| `tests/test_tutorial_and_spawning.gd` | `TUT_PHYS_TESTS passed=60 failed=0` (`TUT_PHYS_OK`) |
| `tests/test_performance.gd` | `PERF_SUMMARY load_ms=58.952 bubbles=12 avg_ms=0.426 p95_ms=0.941 p99_ms=1.062 max_ms=3.579 orphan_delta=0` (`PERF_OK`) |
| `tests/test_physics_stress.gd` | `STRESS_SUMMARY scenarios=50 max_overlap=7.41px max_settle_frames=210 passed=8564 failed=0` (`STRESS_OK`) |
