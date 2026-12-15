# Frost Valley — Rounded Ice Blocks Prototype Report

**Date:** 2026-12-15  
**Scope:** Production-quality prototype replacing normal word bubbles strictly in **Frost Valley (`ice_frost_valley`)** via modular `WordObjectProfile` profile `rounded_ice_block`. All other 7 Ice Kingdom themes (`ice_crystal_woods`, `ice_frozen_falls`, `ice_glacier_palace`, `ice_aurora_lake`, `ice_winter_bloom`, `ice_frost_dragon`, `ice_eternal_winter`), `molten_stone` (`fire_ember_valley`), `ocean_pearl` (`ocean_coral_lagoon`), and remaining 27 `glass_orb` themes remain unchanged pending visual approval.

---

## 1. Architecture & Implementation Summary

- **Appearance Profile (`WordObjectProfile`, [word_object_profile.gd](../../cohere/scripts/core/word_object_profile.gd)):**
  - Added `PROFILE_ROUNDED_ICE_BLOCK := "rounded_ice_block"` strictly scoped to `ice_frost_valley`.
  - Lazy-loads and caches `ice_block_base.png`, `ice_block_royal.png`, `ice_block_relief.png`, and `rounded_ice_block.gdshader` only when Frost Valley is active; releases them cleanly when switching away.
- **Shader & 3D Surface ([rounded_ice_block.gdshader](../../cohere/shaders/rounded_ice_block.gdshader)):**
  - Rounded-square SDF (`sd_rounded_box`, `b=0.84`, `r=0.28`) inside existing collider radius bounds, `0.24` solid-ice strain factor (zero rubbery stretching), calm central surface for high-contrast word typography, corner frost highlights, and crisp red perimeter `error_flash`.
  - Supports **8 natural mineral ice color variations** (`ice_variant 0..7` mapped deterministically via `posmod(bubble_id, 8)` without introducing color-matching rules):
    - `0: Glacier Blue`, `1: Frozen Cyan`, `2: Arctic White`, `3: Lavender Frost`, `4: Frozen Mint`, `5: Rose Quartz Ice`, `6: Sapphire Blue`, `7: Golden Frost`.
  - **4 Distinct Merge Stages:** Stage 1 Normal -> Stage 2 Fused (`stack_pink` internal crystals + freeze surge) -> Stage 3 Charged (`stack_green` amplified reflections + frost formations) -> Stage 4 Royal Ice Block (`ice_royal_albedo` + illuminating fissure cracks + `shatter_progress`).
- **Realistic Physical-Modeling Ice Audio (`AudioManager`, [audio_manager.gd](../../cohere/scripts/services/audio_manager.gd)):**
  - Preserves all 25 base `STREAMS` keys untouched; registers **19 lazy-loaded WAV streams** in `ICE_STREAMS` activated solely when `set_sound_profile("rounded_ice_block")` is active.
  - Physical synthesis via [generate_ice_sfx.ps1](../../cohere/tools/generate_ice_sfx.ps1): inharmonic damped crystal modes, bandlimited brittle micro-fractures, filtered snow/frost air grain, and non-metallic low ice knocks.
  - Impact velocity thresholds (`ICE_MIN_COLLIDE_SPEED = 72.0` px/s, `ICE_MIN_LAND_SPEED = 68.0` px/s), per-event cooldowns (`55..140 ms`), simultaneous collision voice cap (`ICE_MAX_CONCURRENT_COLLIDES = 2`), pitch jitter, and priority hierarchy protecting merge/crack/shatter events (`ice_shatter = 94`, `ice_complete = 91`, `ice_crack = 88`, `ice_merge_2 = 82`, `ice_merge_1 = 78`) over minor collisions (`ice_collide = 26`).
- **Gameplay, VFX & Sync ([bubble_entity.gd](../../cohere/scripts/game/bubble_entity.gd), [particle_manager.gd](../../cohere/scripts/game/particle_manager.gd), [board_controller.gd](../../cohere/scripts/game/board_controller.gd), [main.gd](../../cohere/scripts/main.gd)):**
  - Pooled impact sparkles on collisions `>= 135` px/s, Stage 2/3 freezing burst, red rejection sparks (never shattering), Stage 4 pre-pop crack illumination & `play_ice_crack()`, synchronized cosmetic `_IceShardNode` fragments + `_IceFlashNode` + `_WaveRingNode` + snowflakes on pop alongside `ice_shatter` + staggered `ice_shards_fall`.
  - Full coexistence with Category Chain Lock, Elemental Animal Rescue (Baby Penguin), Mystery Capsules (Frozen Crystal), Lightbulb/Compass/Link boosters, and Three-Star ratings.

---

## 2. Artwork Inventory

Baked in OpenGL 3.3 via [bake_ice_block_assets.gd](../../cohere/tools/bake_ice_block_assets.gd) (3D heightfield normals, C² squircle pillowing, domain-warped glacial facets, suspended air pockets, corner frost accumulation, and Voronoi fracture channels):

| File | Resolution | Role | Size (bytes) |
|---|---:|---|---:|
| `reports/rounded_ice_block_prototype/source_art/ice_block_base_1024.png` | 1024x1024 | High-res master albedo (Normal/Fused/Charged base) | 181,447 |
| `reports/rounded_ice_block_prototype/source_art/ice_block_royal_1024.png` | 1024x1024 | High-res master Stage 4 Royal Ice albedo | 253,772 |
| `reports/rounded_ice_block_prototype/source_art/ice_block_relief_1024.png` | 1024x1024 | High-res packed relief (`R=height, G=frost, B=cracks`) | 933,830 |
| `cohere/assets/textures/ice_blocks/ice_block_base.png` | 512x512 | Runtime shared base ice albedo texture | 71,494 |
| `cohere/assets/textures/ice_blocks/ice_block_royal.png` | 512x512 | Runtime shared Royal Ice albedo texture | 93,838 |
| `cohere/assets/textures/ice_blocks/ice_block_relief.png` | 512x512 | Runtime shared packed height/frost/crack map | 320,401 |

---

## 3. Audio Inventory

19 mono 16-bit 44.1 kHz PCM `.wav` assets under `cohere/assets/audio/ice/` (498 KB total):

| Key / File | Duration (s) | Size (bytes) | Role & Priority |
|---|---:|---:|---|
| `ice_collide_1.wav`, `ice_collide_2.wav`, `ice_collide_3.wav` | 0.160 | 14,156 ea | Light dry crystal collision clinks (prio 26, threshold 72 px/s) |
| `ice_grab_1.wav`, `ice_grab_2.wav` | 0.120 | 10,628 ea | Crisp frost surface pickup + crystal tap (prio 52) |
| `ice_land_1.wav`, `ice_land_2.wav`, `ice_land_3.wav` | 0.170 | 15,040 ea | Solid frost-cushioned release/landing thud (prio 56) |
| `ice_merge_1_a.wav`, `ice_merge_1_b.wav` | 0.360 | 31,796 ea | Stage 2 Fused merge: contact clink + fracture snap + freeze mist (prio 78) |
| `ice_merge_2_a.wav`, `ice_merge_2_b.wav` | 0.450 | 39,734 ea | Stage 3 Charged merge: deeper crystal resonance + richer crackle (prio 82) |
| `ice_complete.wav` | 0.460 | 40,616 | Stage 4 Royal Ice lock-in transformation chord (prio 91) |
| `ice_crack_1.wav`, `ice_crack_2.wav` | 0.360 | 31,796 ea | Progressive tensile ice fracture spread before shatter (prio 88) |
| `ice_shatter.wav` | 0.820 | 72,368 | Synchronized final category ice cleavage + crystal burst (prio 94) |
| `ice_shards_fall.wav` | 0.600 | 52,964 | Staggered falling ice shard tinkles settling on snow (prio 84) |
| `ice_reject_1.wav`, `ice_reject_2.wav` | 0.220 | 19,448 ea | Muted solid double-knock for invalid merge rejection (prio 74) |

---

## 4. Visual, Audible & Performance Verification

- **Audible Gameplay Recording:** [ice_blocks_showcase.mp4](./ice_blocks_showcase.mp4) (`540x960` H.264 @ 30 FPS, `18.40s`, **48 kHz stereo AAC audio**, Movie Maker CPU `1.50 ms/frame`, GPU `3.01 ms/frame`).
  - `ffmpeg volumedetect` / `ebur128`: `n_samples=1,766,400`, `mean_volume=-26.7 dB`, `max_volume=-2.6 dB`, `Integrated loudness=-22.8 LUFS`, `True peak=-2.6 dBFS` (verified non-silent, unclipped mix covering gravity drops, pickup/release, invalid ice knock, Stage 2/3/4 merges, cracking, full shatter, and falling shards).
- **Screenshots & Contact Sheet:**
  - [01_frost_valley_board.png](./01_frost_valley_board.png) — Live Frost Valley gameplay board
  - [02_all_8_variants_gallery.png](./02_all_8_variants_gallery.png) — All 8 mineral ice color variations
  - [03_all_4_merge_stages.png](./03_all_4_merge_stages.png) — Side-by-side Stage 1..4 Royal Ice Block comparison
  - [04_combo_mechanics.png](./04_combo_mechanics.png) — Frost Valley with Frozen Crystal Mystery Capsule & Lightbulb hint
  - [05_tablet_layout.png](./05_tablet_layout.png) — `900x1200` Tablet layout verification
  - [movie_keyframes_sheet.png](./movie_keyframes_sheet.png) — Extracted keyframes of full merge & shatter sequence
- **Live OpenGL 3.3 Benchmark (`qa_rounded_ice_blocks.gd`, 120 frames):** `avg_frame_ms = 16.40 ms` (`~61.0 FPS` VSync-capped), `p95_frame_ms = 17.82 ms`.
- **Headless Performance (`test_performance.gd`):** `load_ms = 431.738`, `avg_ms = 2.568`, `p95_ms = 3.014`, `max_ms = 3.880`, `orphan_delta = 0` (`PERF_OK`).

---

## 5. Automated Regression Results (18 / 18 Suites Passed)

| Suite | Result |
|---|---|
| `tests/compile_shaders.gd` | `SHADERS_COMPILED count=15 failed=0` |
| `tests/test_rounded_ice_blocks.gd` | `ROUNDED_ICE_SUMMARY passed=213 failed=0` |
| `tests/test_audio_and_drag.gd` | `AUDIO_DRAG_TESTS passed=583 failed=0 attempts_55=55 max_land_err=0.0000px max_settle_err=21.8612px` |
| `tests/test_ocean_pearls.gd` | `OCEAN_PEARL_TEST_SUMMARY passed=49 failed=0` |
| `tests/test_molten_stone.gd` | `MOLTEN_STONE_TEST_SUMMARY passed=48 failed=0` |
| `tests/test_physics_stress.gd` | `STRESS_SUMMARY scenarios=50 max_overlap=6.41px max_settle_frames=177 passed=4518 failed=0` |
| `tests/test_bubble_gravity.gd` | `GRAVITY_TESTS passed=24 failed=0` |
| `tests/test_bubble_support.gd` | `SUPPORT_TESTS passed=6 failed=0` |
| `tests/test_free_drag_physics.gd` | `FREE_DRAG_TESTS passed=330 failed=0 free_trials=54 sup_trials=52` |
| `tests/test_soft_elastic_physics.gd` | `SOFT_ELASTIC_TESTS passed=493 failed=0` |
| `tests/test_angled_collision_physics.gd` | `ANGLED_TESTS passed=57 failed=0` |
| `tests/test_word_animations.gd` | `WORD_ANIM_TESTS passed=16 failed=0` |
| `tests/test_category_title_layout.gd` | `CAT_TITLE_TESTS passed=1721 failed=0 transforms=120` |
| `tests/test_chain_lock.gd` | `CHAIN_LOCK_TESTS passed=57 failed=0` |
| `tests/test_elemental_animal_rescue.gd` | `RESCUE_TESTS passed=54 failed=0` |
| `tests/test_mystery_capsules.gd` | `CAPSULE_TESTS passed=63 failed=0` |
| `tests/test_performance.gd` | `PERF_SUMMARY ... orphan_delta=0` |
| `tests/smoke.gd` | `SMOKE_OK` |
