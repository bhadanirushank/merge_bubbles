# Kingdom Object Appearance Assignment Fix Report

**Date:** 2026-12-16
**Scope:** Restore Fire Kingdom Molten Stones (`8/8` Fire themes) and Ice Kingdom Rounded Ice Blocks (`8/8` Ice themes) while preserving Ocean Pearls (`ocean_coral_lagoon`), Ocean Glass Orbs (remaining `5` Ocean themes), Heaven Magical Clouds (`8/8` Heaven themes), special gameplay mechanics, and UI/Map systems.

---

## 1. Root Cause Analysis

1. **Single-Theme Prototype Scoping in `WordObjectProfile.profile_id_for_theme()` (`cohere/scripts/core/word_object_profile.gd:54-66`):**
   - `profile_id_for_theme()` matched `canonical == "fire_ember_valley"` and `canonical == "ice_frost_valley"` only, whereas Heaven (`canonical.begins_with("heaven_")`) was already expanded kingdom-wide.
   - As a result, all **7 remaining Fire Kingdom themes** (`fire_molten_caverns`, `fire_crimson_dunes`, `fire_phoenix_temple`, `fire_obsidian_fortress`, `fire_blazing_forest`, `fire_dragon_summit`, `fire_eternal_sun` + legacy aliases) and all **7 remaining Ice Kingdom themes** (`ice_crystal_woods`, `ice_frozen_falls`, `ice_glacier_palace`, `ice_aurora_lake`, `ice_winter_bloom`, `ice_frost_dragon`, `ice_eternal_winter` + legacy aliases) fell back to `PROFILE_GLASS_ORB` (default generic bubbles) and standard bubble audio.
2. **Ember Boost Flag & Direct Board Start Sync (`cohere/scripts/main.gd:253`, `cohere/scripts/game/board_controller.gd:131-143`):**
   - `BubbleEntity.active_ember_boost` in `Main._apply_theme()` activated only for `fire_ember_valley` instead of all `kingdom == "fire"` themes.
   - `BoardController.start_level()` relied exclusively on prior `Main._apply_theme()` calls; direct `start_level()` / restart invocations now synchronize `BubbleEntity.active_kingdom_id`, `active_ember_boost`, `WordObjectProfile.activate_for_theme()`, and `AudioManager.set_sound_profile()` from `GameManager.get_selected_theme()`.

---

## 2. Changes Implemented

- [`word_object_profile.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/core/word_object_profile.gd#L54-L66): Mapped all `fire_*` canonical themes (+ legacy aliases) to `PROFILE_MOLTEN_STONE` and all `ice_*` canonical themes (+ legacy aliases) to `PROFILE_ROUNDED_ICE_BLOCK`, preserving `ocean_coral_lagoon` -> `PROFILE_OCEAN_PEARL`, remaining `ocean_*` -> `PROFILE_GLASS_ORB`, and `heaven_*` -> `PROFILE_MAGICAL_CLOUD`.
- [`main.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/main.gd#L251-L254): Set `BubbleEntity.active_ember_boost = 1.0 if kingdom == "fire" else 0.0` across all Fire Kingdom themes.
- [`board_controller.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/board_controller.gd#L131-L143): Added appearance/audio profile sync guard at the start of `BoardController.start_level()` before `_reset_shape_bags()` and wave spawning.
- Updated prototype isolation assertions in [`test_molten_stone.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/test_molten_stone.gd), [`test_molten_stone_audio.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/test_molten_stone_audio.gd), [`test_ocean_pearls.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/test_ocean_pearls.gd), and [`test_rounded_ice_blocks.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/test_rounded_ice_blocks.gd), and added exhaustive verification [`test_kingdom_appearances_all.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/test_kingdom_appearances_all.gd) + [`capture_kingdom_appearances.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/capture_kingdom_appearances.gd).

---

## 3. Verification Results

| Check | Scope | Result |
|---|---|---|
| `compile_shaders.gd` | All 17 shaders | `count=17 failed=0` |
| `smoke.gd` | Core boot + board smoke | `SMOKE_OK` |
| `test_kingdom_appearances_all.gd` | All 30 themes, legacy aliases, multi-level Fire/Ice, merges, shatter SFX, restarts, Ocean/Heaven preservation | `passed=1023 failed=0` |
| `test_molten_stone.gd` | Fire Molten Stones + shatter + shader | `passed=48 failed=0` |
| `test_molten_stone_audio.gd` | Stone collision/merge/crack/shatter/debris SFX | `passed=78 failed=0` |
| `test_rounded_ice_blocks.gd` | 12 SDF ice shapes, progressive merge stages, shatter SFX, persistence | `passed=229 failed=0` |
| `test_ocean_pearls.gd` | Ocean Pearl preservation | `passed=49 failed=0` |
| `test_magical_clouds.gd` | Heaven Magical Clouds preservation | `passed=159 failed=0` |
| `test_resting_rock_stability.gd` | Resting physics stability (`30s` settle) | `passed=30 failed=0 settle_ticks=44 drift_30s=0.00000` |
| `test_chain_lock.gd` | Chain Lock compatibility | `passed=57 failed=0` |
| `test_elemental_animal_rescue.gd` | Animal Rescue compatibility | `passed=54 failed=0` |
| `test_mystery_capsules.gd` | Mystery Capsules compatibility | `passed=63 failed=0` |
| `test_global_buttons.gd` | Global Button UI redesign | `passed=47 failed=0` |
| `test_ui_layout.gd` | Phone/tablet responsive layouts | `viewports=8 failed=0` |
| `test_persistence.gd` | Save/load persistence | `passed=17 failed=0` |
| `test_performance.gd` | Frame timing & orphan check | `avg_ms=0.453 p95_ms=0.993 orphan_delta=0` |

## 4. Visual Evidence

- Contact sheet: [`contact_sheet.png`](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/kingdom_object_appearance_fix/contact_sheet.png)
- Individual OpenGL `3.3` captures (`reports/kingdom_object_appearance_fix/frames/`):
  - Fire Kingdom (`fire_molten_caverns` L8 & merged molten fissures, `fire_phoenix_temple` L10 + Animal Rescue, `fire_dragon_summit` L12 + Phoenix Egg Capsule)
  - Ice Kingdom (`ice_crystal_woods` L8 & Stage 2 turquoise / Stage 3 lavender progressive colors, `ice_glacier_palace` L10 + Snowy Owl Rescue, `ice_aurora_lake` L12 + Frozen Crystal Capsule)
  - Regression baselines (`ocean_coral_lagoon` pearls, `heaven_moon_palace` magical clouds)
