# Elemental Animal Rescue — Implementation & Verification Report

**Date:** 2026-12-14  
**Scope:** Elemental Animal Rescue mechanic across rules, solver, physics, shaders, HUD, Level 31 tutorial, persistence, 2,350-level catalog, automated tests, and visual verification.

## 1. Architecture Summary

- **Schema & Engine (`level_schema.gd`, `merge_rule_engine.gd`, `level_solver.gd`):**
  - Added normalized `rescue: {"enabled": bool, "targets": [{"id", "required", "remaining", "rescued", "mascot_id"}]}` state.
  - Rescue counters tick **only** inside `MergeRuleEngine.resolve_category_pop()` (guarded by `resolved_pop_sets` duplicate prevention) and emit `rescue_decremented` / `animal_rescued`.
  - Partial merges, invalid merges, dragging, collisions, and Compass/Lightbulb/non-completing Link actions do not decrement counters.
  - Level completion requires `cleared >= goal` **and** `is_all_rescued(board)` (preserving simultaneous final-move rescue + final category completion before evaluating out-of-moves).
  - `LevelSolver.validate_level` verifies `1 <= required_categories <= goal` and checks `is_all_rescued(board)` after greedy wave-respecting clearance.
- **Visual & Physics Entity (`rescue_bubble_entity.gd`, `rescue_prison.gdshader`, `mascot_catalog.gd`, `particle_manager.gd`):**
  - `RescueBubbleEntity` embeds a live animated `MascotDisplay` inside a dual-pass kingdom shader (`Ocean` Water Prison, `Fire` crystal-transparent Molten Energy Prison even alongside `Ember Valley` Molten Stones, `Ice` Frozen Prison, `Heaven` Celestial Prison).
  - `MascotCatalog.get_rescue_mascot_id_for_theme()` resolves theme-matched mascots with safe same-kingdom fallback when a kingdom theme lacks a dedicated mascot.
  - Bottom-mounted countdown pill sits cleanly below the mascot face (`y = radius * 0.66`); progressive Voronoi cracks intensify as remaining categories drop (`damage_level`).
  - Participates in `BoardController` gravity, floor/wall/bubble elastic collisions, free dragging into empty space, and zero-move non-merge rejection (`rescue_merge_rejected`).
  - Reaching `0` bursts the sphere with kingdom particles (`ParticleManager.spawn_rescue_break`), switches the mascot to joyful `win` pose, and animates a species-specific swim/fly/hop escape arc.
- **UI, Tutorial, Persistence & Levels (`game_hud.gd`, `tutorial_controller.gd`, `save_manager.gd`, `game_manager.gd`, `main.gd`, `modals.gd`, `tools/generate_balanced_levels.py`):**
  - Added compact theme-styled `RescueObjectiveBar` in `GameHUD` showing the active theme's mascot portrait and remaining count (turning emerald on rescue).
  - Live mid-level theme switching refreshes trapped mascot identity, prison shader palette, and HUD label (`BoardController.refresh_rescue_theme()`).
  - Level 31 (`tutorial_id: "rescue_intro"`) introduces the mechanic with 3 Easy sets, `required_categories: 2`, `"Animal Rescue"` banner, and zero distractions.
  - Selected rescue levels scale across Levels `31–2350` (including combined Chain Lock + Animal Rescue challenges like Level `107` and finale Level `2350`).
  - `rescue_stats` (`total_rescued`, `by_species`, `rewarded_levels`) saves atomically in `SaveManager`, granting a `+25` coin rescue bonus once per rescued level completion.

## 2. Verification Results

- **Shader Compilation (`compile_shaders.gd`):** `9/9` shaders compiled cleanly (`failed=0`), including `shaders/rescue_prison.gdshader`.
- **Full Level Solver (`test_solver.gd`):** `total=2350`, `failed=0` (`SOLVER_OK`, all 2,350 levels including combined Chain Lock + Rescue validated).
- **Rescue Test Suite (`test_elemental_animal_rescue.gd`):** `54/54` assertions passed (`failed=0`).
- **Full Headless Regression (`compile_shaders.gd`, `smoke.gd`, 30 `test_*.gd` suites):** `32/32` scripts passed (`TOTAL=32 FAILED=0`).

## 3. Visual & Video Evidence

All visual assets saved under `reports/elemental_animal_rescue/`:
- `four_kingdom_prisons.png` — Side-by-side Ocean, Fire (transparent prison over Ember Valley Molten Stones), Ice, and Heaven prisons.
- `screens/l31_tutorial_stage_2.png` — Level 31 Animal Rescue tutorial & settled pile.
- `screens/l31_cracked_stage_1.png` — Progressive fracture cracks and `1` counter step after category pop.
- `screens/combined_chain_rescue_107.png` — Combined Chain Lock (`Onion`) + Magma Turtle rescue (`3 Left`) in Molten Caverns.
- `rescue_demo_strip.png` (contact sheet from `540x960` @ `30 FPS`, `12.93s` / `388` frames Movie Maker capture `rescue_demo.mp4` showing reject feedback -> `2 -> 1 -> 0` break -> Baby Fire Dragon escape -> `+75 Coins` Win Modal).

## 4. Remaining Limitations

- Per workspace continuity, pre-existing incomplete mascot art (`mascot_ice_arctic_hare`, `mascot_ice_polar_bear`, `mascot_ice_mammoth` and 8 Heaven mascots) safely reuse the completed same-kingdom / `mascot_ocean_octopus` rescue fallback via `MascotCatalog.get_rescue_mascot_id_for_theme()` until those mascot packs are generated.
