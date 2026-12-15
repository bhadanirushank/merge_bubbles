# Elemental Mystery Capsules — Implementation & Verification Report

**Date:** 2026-12-15
**Project:** Merge Bubbles (`cohere`, Godot v4.7.2.stable, `gl_compatibility`, `540x960`)

## 1. Architecture & Implemented Changes

- **Data & Rules (`LevelSchema`, `LevelRepository`, `MergeRuleEngine`, `LevelSolver`):**
  - Normalized optional `"capsules"` entries (`id`, `required_categories`, `words` of 2–3 hidden words, optional `kingdom`) in [level_schema.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/core/level_schema.gd) and exposed `has_capsules`, `capsule_count`, `capsule_words_count` in [level_repository.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/core/level_repository.gd).
  - Implemented countdown tracking (`_tick_capsules_on_pop`), duplicate-pop immunity, 0-move opening & hidden-word spawning, booster compatibility (`find_lightbulb_hint`, `apply_booster_link`, `apply_booster_compass`), snapshot serialization/deserialization, and victory gating (`are_all_capsules_opened`) in [merge_rule_engine.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/core/merge_rule_engine.gd).
  - Extended [level_solver.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/core/level_solver.gd) to verify capsule word membership, unique wave/capsule/subcategory partitioning, acyclic dependency reachability (rejecting circular capsule dependencies), combined Chain Lock + Animal Rescue + Capsule solvability, and actual move budgets across all `2,350` levels.
- **3D Artwork, Shader & Entity (`MysteryCapsuleEntity`, `ParticleManager`, `mystery_capsule.gdshader`):**
  - Baked `512x512` transparent 3D PBR heightfield sprites for all 4 kingdoms via [bake_capsule_assets.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/tools/bake_capsule_assets.gd) (`capsule_ocean_shell.png`, `capsule_fire_phoenix_egg.png`, `capsule_ice_crystal.png`, `capsule_heaven_lotus.png`). Note: `image-generator` hit HTTP 429 `RESOURCE_EXHAUSTED` (quota reset ~4h24m), so high-craft OpenGL 3.3 shader-baked 3D sprites were used (hot-swappable with external 3D renders later).
  - Built [mystery_capsule.gdshader](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/shaders/mystery_capsule.gdshader) and [mystery_capsule_entity.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/mystery_capsule_entity.gd) with large readable countdown numerals, compact 2/3-word dot+number indicators, animated magical energy, progressive fissure cracks, and kingdom-specific opening transformations + [particle_manager.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/particle_manager.gd) VFX (mother-of-pearl beads, fire embers & phoenix feathers, ice crystal shards, celestial lotus petals).
- **Board Physics, Tutorial & Adventure Map (`BoardController`, `TutorialController`, `Main`, `MapLevelNode`, `Modals`):**
  - Integrated capsules into [board_controller.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/board_controller.gd) for gravity, soft-bounce physics, free drag repositioning, zero-move non-merge rejection, elemental energy trails, safe collision-body removal & non-overlapping word release, live theme switching, and mid-level save/restore.
  - Added Level 60 `capsule_intro` tutorial (`"Complete categories to open Mystery Capsules and release hidden words!"`) in [tutorial_controller.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/tutorial_controller.gd) and [main.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/main.gd), plus compact indicators on Adventure Map pedestals ([map_level_node.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/ui/map_level_node.gd)) and preview modals ([modals.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/ui/modals.gd)).
- **Level Catalog (`L60..2350`):**
  - Augmented `464` levels (`702` total capsules: `310` 3-word, `215` multi-capsule, `315` mixed-category, `388` with Chain Lock, `18` with Animal Rescue, `16` with all three combined) via [apply_mystery_capsules.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/tools/apply_mystery_capsules.gd), keeping `L1..59` and breather levels untouched.

## 2. Observed Verification Results

- **2,350-Level Solver (`test_solver.gd`):** `SOLVER_SUMMARY total=2350 failed=0` (`SOLVER_OK`)
- **Shader Compilation (`compile_shaders.gd`):** `SHADERS_COMPILED count=14 failed=0`
- **Mystery Capsules Suite (`test_mystery_capsules.gd`):** `CAPSULE_TESTS passed=63 failed=0` (`CAPSULE_OK`)
- **Core, Physics, Map, UI & Performance Regression Suites (21/21 passed):**
  - `test_rules.gd`: `40/40`
  - `test_chain_lock.gd`: `57/57`
  - `test_elemental_animal_rescue.gd`: `54/54`
  - `test_level_balance.gd`: `3900/3900`
  - `test_adventure_map.gd`: `2486/2486`
  - `test_mixed_map_and_stars.gd`: `135/135`
  - `test_persistence.gd`: `17/17`
  - `test_audio_and_drag.gd`: `580/580` (`max_land_err=0.0000px`)
  - `test_physics_stress.gd`: `4518/4518` (`max_overlap=6.41px`, `max_settle_frames=177`)
  - `test_bubble_gravity.gd`: `24/24`, `test_bubble_support.gd`: `6/6`, `test_free_drag_physics.gd`: `330/330`, `test_soft_elastic_physics.gd`: `493/493`, `test_angled_collision_physics.gd`: `57/57`
  - `test_word_animations.gd`: `16/16`, `test_category_title_layout.gd`: `1721/1721`, `test_tutorial_and_spawning.gd`: `60/60`, `test_interactions.gd`: `6/6`, `smoke.gd`: `SMOKE_OK`
  - `test_performance.gd`: `load_ms=436.920`, `avg_ms=2.550`, `p99_ms=3.345`, `orphan_delta=0`

## 3. Visual Evidence

- 4-Kingdom Capsules: `screens/kingdom_01_ocean_shell.png`, `screens/kingdom_02_fire_phoenix_egg.png`, `screens/kingdom_03_ice_crystal.png`, `screens/kingdom_04_heaven_lotus.png`
- Tutorial & Opening: `screens/l60_tutorial_highlight.png`, `screens/l60_opened_released_words.png`
- Multi-Capsule, Combined & Map/Tablet: `screens/multi_capsule_level.png`, `screens/combined_capsule_chain_rescue.png`, `screens/adventure_map_capsule_node.png`, `screens/preview_modal_capsule_badge.png`, `screens/tablet_800x1280_heaven_lotus.png`
- 30 FPS Movie Maker Demo: `capsule_showcase.mp4` (`540x960`, `30 fps`, `295 frames`, `9.83s`, git-ignored) + `movie_keyframes_sheet.png`

## 4. Remaining Limitations

- External `image-generator` AI rendering was quota-blocked (HTTP 429 `RESOURCE_EXHAUSTED`), so the 4 capsule textures use deterministic `512x512` OpenGL 3.3 PBR heightfield renders generated by `bake_capsule_assets.gd`; they can be hot-swapped at any time without code changes.
- Note: the codebase uses `Lightbulb`, `Link`, and `Compass` boosters (no separate `Shuffle` booster exists in the current build).
