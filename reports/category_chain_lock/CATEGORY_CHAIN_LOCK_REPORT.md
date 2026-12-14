# Merge Bubbles — Category Chain Lock Implementation Report

**Date:** 2026-12-14

## 1. Mechanic Summary
Implemented **Category Chain Lock** across data schema, rules engine, dependency solver, procedural 4-kingdom chain shaders, particle trails/fractures, tutorial, persistence, and level progression (`L21–2,350`).

- **Authoritative Rule Engine ([merge_rule_engine.gd](../../cohere/scripts/core/merge_rule_engine.gd)):**
  - Bubbles carry `chain_lock_count` (`0..3`) and `chain_lock_initial`.
  - Locked bubbles (`chain_lock_count > 0`) cannot merge, be absorbed, complete their category, hover-highlight for merge, or be suggested/absorbed by Link, Lightbulb, or Compass boosters.
  - Attempting to merge with a locked bubble (source or destination) emits `"blocked"` (`reason="chain_lock"`), deducts **`0` moves**, resets **`0` streak**, triggers lock shake + padlock flash, and displays `"Complete N more category/ies to unlock."`.
  - Free dragging, gravity, bouncing, elastic deformation, and support physics remain 100% active (`BubbleEntity.is_draggable()` returns `true`).
  - Only full completed category pops (`resolve_category_pop()`, including valid booster-completed categories) decrement all currently active `chain_lock_count > 0` bubbles by `1`, guarded against duplicate pops (`resolved_pop_sets`) and negative counters.
- **Solvability & Dependency Validation ([level_solver.gd](../../cohere/scripts/core/level_solver.gd)):**
  - Validates `chain_lock_count` bounds (`0..3`) and executes `_validate_chain_dependencies()` to reject uncompletable initial states, cyclic/all-locked deadlocks, and lock counts exceeding remaining reachable pops before running full simulated playthroughs across all `2,350` levels.
- **4-Kingdom Chain Overlay & VFX ([chain_lock.gdshader](../../cohere/shaders/chain_lock.gdshader), [chain_lock_overlay.gd](../../cohere/scripts/game/chain_lock_overlay.gd), [particle_manager.gd](../../cohere/scripts/game/particle_manager.gd)):**
  - Procedural 3D metallic interlocking chains + centered padlock badge rendered inside `BubbleEntity._visual_root` (zero extra physics bodies; word shifted unobstructedly above the padlock at `-0.31r` with padlock centered at `+0.34r`).
  - Kingdom styling: **Ocean** (silver + pearl-cyan + water droplets), **Fire / Ember Valley Molten Stones** (volcanic forged iron + glowing molten seams + ember shards), **Ice** (frosted crystalline cyan + snowflakes/shards), **Heaven** (celestial gold + star motes).
  - Visual progression weakens secondary strand from Lock `3 -> 2 -> 1`, fires curved energy trails on category pop (`spawn_chain_energy_trail`), cracks chains (`2 -> 1`), and breaks open the shackle + burst at `0`.
- **Level 21 Tutorial & Progression (`L21–2,350`):**
  - [generate_balanced_levels.py](../../cohere/tools/generate_balanced_levels.py) introduces **Level 21** (`tutorial_id="chain_lock"`: `Fruits` + `Animals` with `Tiger` at Lock `1`), non-blocking banner `"Complete another category to break the chain!"`, seen tracking (`tutorials_seen["chain_lock"]`), and paced challenges (`L21–50` max 1/L1, `L51–250` up to 3/L2, `L251–2350` up to 3–6 / L1–3) with extra flex moves.
  - Added `export_board_snapshot()` / `restore_board_snapshot()` + `in_progress_board` persistence in `SaveManager` / `GameManager` / `Main`.

## 2. Verification & Visual Evidence
All **22 / 22** Godot headless suites passed (`ALL_SUITES_EXIT=0`):
- `test_chain_lock.gd`: `57/57` passed (`CHAIN_LOCK_OK`) — covers counters `1/2/3`, simultaneous decrements, partial/duplicate immunity, locked merge rejection (`0` moves), free drag & layout non-overlap, 4-kingdom hot-swap, Link/Lightbulb/Compass safety, restart/save-restore, cyclic/impossible rejection, and L21 tutorial.
- `test_solver.gd`: `2,350 / 2,350` solvable (`failed=0`, `SOLVER_OK`).
- `test_level_balance.gd`: `3,951 / 3,951` passed (`BALANCE_OK`).
- `compile_shaders.gd`: `8 / 8` shaders compiled (`failed=0`, including `chain_lock.gdshader`).
- `test_elemental_kingdoms.gd`: `185 / 185` (`ELEMENTAL_OK`).
- Core suites: `smoke.gd`, `test_rules.gd` (`40/40`), `test_tutorial_and_spawning.gd` (`60/60`), `test_spawn_physics.gd` (`18/18`), `test_physics_stress.gd` (`4,518/4,518`), `test_interactions.gd` (`6/6`), `test_word_animations.gd` (`16/16`), `test_category_title_layout.gd` (`1,721/1,721`), `test_bubble_gravity.gd` (`24/24`), `test_bubble_support.gd` (`6/6`), `test_free_drag_physics.gd` (`330/330`), `test_soft_elastic_physics.gd` (`493/493`), `test_angled_collision_physics.gd` (`57/57`), `test_audio_and_drag.gd` (`584/584`), `test_persistence.gd` (`17/17`), `test_ui_layout.gd` (`8/8` viewports), `test_performance.gd` (`avg_ms=0.662`, `orphan_delta=0`).
- **Visual Captures & Movie:**
  - [`chain_lock_4kingdoms_contact_sheet.png`](./chain_lock_4kingdoms_contact_sheet.png) (L21 tutorial, Ocean/Fire Molten Stone/Ice/Heaven counters, reject shake + toast)
  - [`demo_sequence_strip.png`](./demo_sequence_strip.png) and 30 FPS Movie Maker recording `chain_lock_unlock_demo.mp4` (`14.40s`, `540x960` @ 30 FPS, `1.60 ms/frame` CPU / `1.64 ms/frame` GPU).
