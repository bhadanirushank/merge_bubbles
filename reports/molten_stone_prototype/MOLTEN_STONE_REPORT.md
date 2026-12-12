# Ember Valley Molten Stone Word Objects — Prototype Report

## Summary
- **Scope:** Implemented realistic 3D **Molten Stone** word objects strictly in **`fire_ember_valley`** (`Ember Valley`) via a modular theme-scoped `WordObjectProfile` system while leaving all other 29 themes, gameplay mechanics, collision bodies, physics parameters, word typography, mascots, saves, and 2,350 levels completely intact.
- **Asset Sourcing Under Image Quota Block:** `image-generator` returned `HTTP 429 RESOURCE_EXHAUSTED` (resets ~1h54m from `2026-12-12T11:51Z`). Per Section 10, original painted volcanic basalt rock textures from our approved `fire_molten_caverns.png` and `fire_ember_valley.png` assets were spherically mapped and paired with multi-scale rock relief & jagged fracture channels (`512x512` `molten_basalt_albedo.png` + `molten_basalt_relief.png` via [build_stone_assets.ps1](file:///d:/antigravity%20workspace/game/merge_bubbles/reports/molten_stone_prototype/build_stone_assets.ps1)).

## Architecture & Visual Features
- **Reusable Appearance Profile ([word_object_profile.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/core/word_object_profile.gd)):** Separates surface rendering/VFX from `BubbleEntity`/`BoardController` collision and merge rules. Activates `molten_stone` strictly for `fire_ember_valley`, preserves `glass_orb` across the remaining 29 themes, and releases basalt GPU textures automatically on theme switch (`_albedo_tex = null`).
- **Four-Stage Stone Material ([molten_stone.gdshader](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/shaders/molten_stone.gdshader)):**
  - Chipped irregular basalt rock silhouettes bounded inside existing collision radii, 3D bump-mapped lighting, calm dark center reading pads, and 0.36x dampened visual squash compression (preserving physical kinematics unchanged).
  - **Stage 1 (Dormant):** Dark basalt + warm amber outer fissures.
  - **Stage 2 (Awakened 2/4):** Brighter inner fissures + rose-magenta crystal rim highlight.
  - **Stage 3 (Charged 3/4):** Strong golden fissures + jade-gold alchemy energy rim & pulse.
  - **Stage 4 (Magma Core 4/4):** Incandescent golden magma core + centered wrapped category title + radial fracture surge leading into destruction.
- **Cosmetic Fusion, Scorch & Shatter VFX ([particle_manager.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/particle_manager.gd), [bubble_entity.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/bubble_entity.gd), [board_controller.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/board_controller.gd)):**
  - Valid merge: `merge_surge` fissure flare + `spawn_stone_fusion` ember arc.
  - Invalid merge: Crimson fissure flash + shake + `spawn_stone_rejection` sparks.
  - Category pop: Pre-shatter fissure bloom (`shatter_progress`) + `spawn_stone_shatter` spawning 16 non-colliding tumbling rock fragments, expanding molten shockwave ring, and 28 dispersed sparks.

## Verification & Performance (`18/18` Suites Passed)
- **Visual Captures (`reports/molten_stone_prototype/`):**
  - `molten_4_stages_sheet.png` — Stages 1–4, `Solar System` long title, Invalid Scorch, Frozen/Locked states.
  - `molten_vs_glass_comparison.png` — Side-by-side Level 5 Fire Glass Orbs vs Ember Valley Molten Stones.
  - `ember_gameplay_stones_l5.png`, `ember_shatter_moment.png`, `stone_maps_preview.png`.
  - `molten_stone_15s_gameplay.mp4` (`15.73s`, `472` frames @ `30 FPS`, CPU avg `2.65 ms/frame`, GPU avg `3.83 ms/frame`; dragging, invalid scorch, Stage 1–4 merges, Magma Core shatter, cascading settlement).
- **Automated Suites (`18/18` passed):**
  - `compile_shaders.gd`: `SHADERS_COMPILED count=6 failed=0`
  - `smoke.gd`: `SMOKE_OK`
  - `test_molten_stone.gd`: `passed=48 failed=0`
  - `test_ember_valley.gd` (`22/22`), `test_fire_kingdom_expansion.gd` (`92/92`), `test_fire_mascots.gd` (`51/51`), `test_ocean_mascots.gd` (`112/112`), `test_elemental_kingdoms.gd` (`185/185`)
  - Physics & Typography: `test_soft_elastic_physics.gd` (`497/497`), `test_angled_collision_physics.gd` (`61/61`), `test_free_drag_physics.gd` (`334/334`), `test_bubble_gravity.gd` (`28/28`), `test_bubble_support.gd` (`6/6`), `test_word_animations.gd` (`16/16`), `test_category_title_layout.gd` (`1721/1721`), `test_rules.gd` (`40/40`), `test_persistence.gd` (`17/17`)
  - `test_performance.gd`: `load_ms=366.433 bubbles=8 avg_ms=0.282 p95_ms=0.626 p99_ms=0.731 max_ms=0.916 orphan_delta=0` (`PERF_OK`)

## Remaining Scope
- Molten Stones are intentionally enabled **only on Ember Valley (`fire_ember_valley`)** pending user review and approval before expanding to the other 7 Fire Kingdom themes.
