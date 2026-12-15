# Ice Kingdom — 12 Natural Ice Shapes & Progressive Merge Color Transformation Report

**Date:** 2026-12-15  
**Scope:** Extension of `rounded_ice_block` appearance profile (`ice_frost_valley` active scope). Replaces identical ice block silhouettes and multicolored Stage 1 blocks with **12 natural 3D-sculpted ice shapes**, **uniform initial icy-blue coloration**, **contact-fusion morph animations**, and a **progressive 4-stage merge color transformation system**. All other Ice themes (`glass_orb`), Fire `molten_stone`, Ocean `ocean_pearl`, Heaven themes, physics, collision shapes, and dedicated Ice SFX remain preserved.

---

## 1. Visual & Architectural Upgrades

- **12 Natural 3D Ice Shapes ([rounded_ice_block.gdshader](../../cohere/shaders/rounded_ice_block.gdshader)):**
  - `0`: Rounded square ice block
  - `1`: Rounded rectangular ice block
  - `2`: Rounded triangular ice crystal
  - `3`: Pentagon-shaped ice block
  - `4`: Hexagonal ice block
  - `5`: Rounded diamond-shaped ice crystal
  - `6`: Irregular natural ice chunk
  - `7`: Rounded trapezoidal ice block
  - `8`: Oval frozen crystal
  - `9`: Asymmetrical glacier fragment
  - `10`: Rounded octagonal ice block
  - `11`: Smooth naturally fractured ice block
  - Each silhouette is fitted inside existing collision bounds (`r <= 0.94`), shaded with finite-difference SDF bevel normals, internal frost corners, calm center zones, and crystal relief lookup jitter (`wobble_phase`).
- **Balanced Seeded Random Shape Assignment ([board_controller.gd](../../cohere/scripts/game/board_controller.gd)):**
  - `_reset_ice_shape_bag()` + `_assign_ice_shape_for_id()` use a deterministic seeded Fisher-Yates 12-shape bag keyed by `(seed, level_index)` — category-independent, balanced (`<= 2` copies per shape on a 16-block board), preserved across drag/fall/collision, and persisted in `export_board_snapshot()` / `restore_board_snapshot()`.
- **Uniform Initial Color & Progressive Stage Transformations ([bubble_entity.gd](../../cohere/scripts/game/bubble_entity.gd), [particle_manager.gd](../../cohere/scripts/game/particle_manager.gd)):**
  - **Stage 1 (1 word — Natural Ice):** Identical translucent icy blue (`core=(0.110, 0.305, 0.510)`, `edge=(0.415, 0.760, 0.955)`) across all unmerged ice pieces.
  - **Stage 2 (2 words — Awakened Ice):** Smoothly sweeps into glowing turquoise (`core=(0.055, 0.365, 0.425)`, `edge=(0.195, 0.855, 0.815)`) with crystalline veins and aqua fusion burst.
  - **Stage 3 (3 words — Enchanted Ice):** Smoothly sweeps into lavender-purple (`core=(0.235, 0.135, 0.435)`, `edge=(0.640, 0.445, 0.895)`) with richer internal illumination and amethyst shard bursts.
  - **Stage 4 (4 words — Royal Ice):** Transforms into radiant golden-white ice (`core=(0.405, 0.305, 0.130)`, `edge=(0.955, 0.825, 0.425)`), illuminates fractures, and shatters via `spawn_ice_shatter()` into **alternating golden and icy blue translucent `_IceShardNode` fragments**, matching snowflakes, and synchronized ice-shatter SFX (`ice_crack` → `ice_shatter` → `ice_shards_fall`).
- **Physical Contact Shape-Fusion Morph & Word Fitting:**
  - `BubbleEntity.play_ice_shape_fusion()` drives smooth `smin_ice` welding across `fuse_dir`, frost weld shimmer, and radial stage-color sweep (`fuse_progress: 0.0 -> 1.0` over `0.44s`), paired with `_ice_shape_safe_width_scale()` so labels stay upright and unclipped across all 12 shapes.

---

## 2. Visual, Audible & Performance Verification

- **Audible Gameplay Showcase Video:** [ice_shapes_and_colors_showcase.mp4](./ice_shapes_and_colors_showcase.mp4) (`540x960` H.264 @ `30 FPS`, `18.40s`, **48 kHz stereo AAC audio**).
  - `ffmpeg volumedetect` / `ebur128`: `n_samples=1,766,400`, `mean_volume=-26.6 dB`, `max_volume=-2.8 dB`, `Integrated loudness=-22.8 LUFS`, `True peak=-2.7 dBFS`.
- **Screenshots & Keyframes:**
  - [01_frost_valley_board.png](./01_frost_valley_board.png) — Live Frost Valley board showing varied random shapes in uniform Natural Icy Blue
  - [02_all_12_ice_shapes_gallery.png](./02_all_12_ice_shapes_gallery.png) — Clean gallery of all 12 labeled 3D ice shapes
  - [03_all_4_merge_stages.png](./03_all_4_merge_stages.png) — Progressive colors (Stage 1 Icy Blue → Stage 2 Turquoise → Stage 3 Lavender-Purple → Stage 4 Golden-White Royal)
  - [04_combo_mechanics.png](./04_combo_mechanics.png) — Coexistence with Frozen Crystal Mystery Capsule & Lightbulb hint
  - [05_tablet_layout.png](./05_tablet_layout.png) — `900x1200` Tablet layout verification
  - [movie_keyframes_sheet.png](./movie_keyframes_sheet.png) — Extracted keyframes of fusion morph, stage colors, and shatter
- **Live OpenGL 3.3 Benchmark (`qa_rounded_ice_blocks.gd`):** `avg_frame_ms = 16.37 ms` (`61.1 FPS`), `p95_frame_ms = 17.41 ms`.

---

## 3. Regression Results (`16 / 16` Passed on Final Code)

| Suite | Result |
|---|---|
| `tests/compile_shaders.gd` | `SHADERS_COMPILED count=15 failed=0` |
| `tests/test_rounded_ice_blocks.gd` | `ROUNDED_ICE_SUMMARY passed=288 failed=0` |
| `tests/test_molten_stone_audio.gd` | `MOLTEN_STONE_AUDIO_SUMMARY passed=77 failed=0` |
| `tests/test_molten_stone.gd` | `MOLTEN_STONE_TEST_SUMMARY passed=48 failed=0` |
| `tests/test_ocean_pearls.gd` | `OCEAN_PEARL_TEST_SUMMARY passed=49 failed=0` |
| `tests/test_audio_and_drag.gd` | `AUDIO_DRAG_TESTS passed=581 failed=0` (clean run after transient Attempt 43 frame drift `43.046 px` under prior multi-suite run) |
| `tests/test_physics_stress.gd` | `STRESS_SUMMARY scenarios=50 max_overlap=6.41px passed=4518 failed=0` |
| `tests/test_free_drag_physics.gd` | `FREE_DRAG_TESTS passed=330 failed=0` |
| `tests/test_soft_elastic_physics.gd` | `SOFT_ELASTIC_TESTS passed=493 failed=0` |
| `tests/test_word_animations.gd` | `WORD_ANIM_TESTS passed=16 failed=0` |
| `tests/test_category_title_layout.gd` | `CAT_TITLE_TESTS passed=1721 failed=0` |
| `tests/test_chain_lock.gd` | `CHAIN_LOCK_TESTS passed=57 failed=0` |
| `tests/test_elemental_animal_rescue.gd` | `RESCUE_TESTS passed=54 failed=0` |
| `tests/test_mystery_capsules.gd` | `CAPSULE_TESTS passed=63 failed=0` |
| `tests/test_performance.gd` | `PERF_SUMMARY avg_ms=2.625 p95_ms=3.069 orphan_delta=0` |
| `tests/smoke.gd` | `SMOKE_OK` |
