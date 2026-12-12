# Gameplay Regression & Functional Verification Results

All **23** automated headless verification suites ran cleanly against the completed 6-mascot Ocean Kingdom integration via Godot `v4.7.2.stable`. Zero core gameplay, physics, solver, word-animation, localization, or progression mechanics were changed.

| Suite | Result | Duration (ms) | Marker Output |
|---|---|---:|---|
| `res://tests/compile_shaders.gd` | PASS | 849 | `SHADERS_COMPILED count=3 failed=0` |
| `res://tests/smoke.gd` | PASS | 6819 | `SMOKE_OK` |
| `res://tests/test_ocean_mascots.gd` | PASS | 9395 | `OCEAN_MASCOTS_OK` (`112/112` assertions) |
| `res://tests/test_elemental_kingdoms.gd` | PASS | 6741 | `ELEMENTAL_OK` |
| `res://tests/test_rules.gd` | PASS | 1562 | `RULES_OK` |
| `res://tests/test_persistence.gd` | PASS | 824 | `PERSIST_OK` |
| `res://tests/test_interactions.gd` | PASS | 5598 | `INTERACTIONS_OK` |
| `res://tests/test_audio_and_drag.gd` | PASS | 35261 | `AUDIO_DRAG_OK` |
| `res://tests/test_gallery_settings_languages.gd` | PASS | 12815 | `GAL_SET_LANG_OK` |
| `res://tests/test_premium_ui.gd` | PASS | 7034 | `PREMIUM_UI_OK` |
| `res://tests/test_ui_layout.gd` | PASS | 4104 | `UI_LAYOUT_OK` |
| `res://tests/test_bubble_gravity.gd` | PASS | 11215 | `GRAVITY_OK` |
| `res://tests/test_bubble_support.gd` | PASS | 6748 | `SUPPORT_OK` |
| `res://tests/test_spawn_physics.gd` | PASS | 26889 | `SPAWN_PHYS_OK` |
| `res://tests/test_tutorial_and_spawning.gd` | PASS | 20539 | `TUT_PHYS_OK` |
| `res://tests/test_physics_stress.gd` | PASS | 111328 | `STRESS_OK` |
| `res://tests/test_free_drag_physics.gd` | PASS | 41480 | `FREE_DRAG_OK` |
| `res://tests/test_soft_elastic_physics.gd` | PASS | 5256 | `SOFT_ELASTIC_OK` |
| `res://tests/test_angled_collision_physics.gd` | PASS | 4373 | `ANGLED_OK` |
| `res://tests/test_word_animations.gd` | PASS | 8398 | `WORD_ANIM_OK` |
| `res://tests/test_category_title_layout.gd` | PASS | 15944 | `CAT_TITLE_OK` |
| `res://tests/test_performance.gd` | PASS | 2488 | `PERF_OK` |
| `res://tests/test_solver.gd` | PASS | 15646 | `SOLVER_OK` |

**Totals:** `23 passed`, `0 failed`, `0 skipped`.
