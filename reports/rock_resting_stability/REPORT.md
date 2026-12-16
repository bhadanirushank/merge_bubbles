# Fire Kingdom Molten Stone — Resting Stability & Shaking Fix Report

**Date:** 2026-12-16  
**Issue Source:** `Screen Recording 2026-12-16 134118.mp4` (`548x988` / `540x960` Fire Kingdom Level 8)  
**Status:** Verified & Complete (`test_resting_rock_stability.gd` `30/30` `drift_30s = 0.00000 px`, `24 / 24` regression suites passed with `0` failures, OpenGL 3.3 `fire_l8_after_stable.mp4` & comparison sheet verified)

---

## 1. Exact Root Causes Observed

Reproducing the exact Level 8 configuration (`Badger`, `Piano`, merged `Moose / Deer`, `Skunk`, merged `Violin / Flute / Drum`) showed why merged rocks kept oscillating (`EXACT_REPRO_MOVING_FRAMES = 300/300`, `max_vy = 111.10 px/s`):

1. **Phantom Gravity Accumulation in Shallow Supported Cradles (`board_controller.gd`):**
   - Five adjacent rocks in the `540x960` viewport (`inner_w = 512.0 px`) span `531.6 px` (`516.7 px` at `SOFT_OVERLAP_FACTOR = 0.972`), squeezing larger merged `2`-word (`r = 56.64`) and `3`-word (`r = 61.44`) rocks slightly upward in the shallow `~13°` saddle between smaller `r = 48.0` floor rocks (`Piano`, `Skunk`).
   - Positional compliance pushed `Moose / Deer` and `Violin / Flute / Drum` upward (`push_dy < 0`) each substep while gravity continued adding `grav_y * sub_dt` (`+21.3 px/s/frame`) and single-pass normal impulses along the nearly horizontal contact normal removed very little vertical velocity. Downward `vy` accumulated to `+67..+111 px/s` while the rock hovered above the floor, crossing `RESTITUTION_DEADZONE_VN = 42.0` (`FLOOR_BOUNCE`/`BUBBLE_RESTITUTION`) and triggering continuous upward bounces.
2. **Asymmetric Sleep Ping-Pong Wakeups (`board_controller.gd`):**
   - Static horizontal arch overlaps (`~1.2–2.0 px`) continuously triggered `(overlap > 1.2 and absf(normal.x) > 0.72 and (a.is_sleeping != b.is_sleeping))`, repeatedly waking neighboring sleeping rocks even at `vn ~ 0`.
3. **Contact Audio / Deformation Gate Flicker & Speed-Coupled Shader Seed (`board_controller.gd`, `bubble_entity.gd`):**
   - `_contact_gates` cleared immediately whenever pair distance exceeded `min_dist` by `0.0001 px` (and walls never cleared cleanly by distance), re-arming impact deformation (`>= 44 px/s`) and `AudioManager.play_stone_collision()` during micro-bounces.
   - `bubble_entity.gd` previously pushed `wobble_phase = float(bubble_id) + velocity.length() * 0.01`, causing `floor(wobble_phase)` in `molten_stone.gdshader` to shift texture orientation `id_ang` when speed crossed `100 px/s` while coupling tiny residual velocities to `squash`.

---

## 2. Implemented Fixes

1. **`cohere/scripts/game/board_controller.gd` (`_physics_process`):**
   - Added upward-support phantom velocity stabilization: for supported, slow-moving bodies (`is_supported` and `pos_delta <= 0.85 * y_scale`) experiencing upward pair-compliance lift (`push_dy < -0.0005` while `0 < vy < 120 * y_scale`), cancels phantom downward gravity buildup without affecting free falls, rebounds (`vy < 0`), lateral sliding (`vx`), or support-loss drops.
   - Updated the asymmetric sleep wakeup condition so static zero-speed horizontal compression no longer wakes sleeping neighbors (`overlap > 2.4 and vn < -12.0 * y_scale and absf(normal.x) > 0.72 and (a.is_sleeping != b.is_sleeping)`), while keeping immediate wakes on genuine impacts (`vn < -34.0 * y_scale`), deep overlap (`overlap > 3.5`), dragging, or support removal (`_compute_supported_graph`).
   - Added `2.5 px` separation hysteresis before resetting `_contact_gates` for floor, wall, and pair contacts (`near_contacts`), preventing repeated collision SFX and impact squash triggers from resting micro-contacts.
2. **`cohere/scripts/game/bubble_entity.gd` (`_process`, `_refresh_shader_state`):**
   - Pinned `wobble_phase = float(bubble_id)` so `molten_stone.gdshader` keeps continuous time-driven molten lava vein glow/scrolling without ever rotating or jittering rock geometry.
   - Applied a `28 px/s` speed deadzone before `squash` deformation in `_process`, keeping settled and near-settled word containers centered and visually steady.

---

## 3. Verification & Evidence

- **30-Second Untouched Reproduction & Cross-Kingdom Test** (`tests/test_resting_rock_stability.gd`): **`passed=30 failed=0`** (`settle_ticks=44`, `drift_30s=0.00000 px`, `max_spd < 0.05 px/s`, `woke_count=0`, `sfx_during_idle=0`, immediate wake + natural gravity drop on support removal, plus clean 1w/2w/3w resting stability across `ice_frost_valley`, `ocean_coral_lagoon`, and `ocean_lost_atlantis`).
- **Physics & Audio Suites (`9 / 9` Passed, `0` Failures):** `test_soft_elastic_physics.gd` (`493/493`), `test_bubble_gravity.gd` (`16/16`), `test_bubble_support.gd` (`6/6`), `test_free_drag_physics.gd` (`330/330`), `test_angled_collision_physics.gd` (`57/57`, `ws_slide=0.500s`, `sw_large_slide=0.317s`), `test_physics_stress.gd` (`3344/3344`, `max_overlap=5.37px`, `max_settle_frames=195`), `test_audio_and_drag.gd` (`577/577`), `test_molten_stone_audio.gd` (`77/77`), `test_tutorial_and_spawning.gd` (`98/98`).
- **Core, Shader, Feature & Map Suites (`15 / 15` Passed, `0` Failures):** `compile_shaders.gd` (`15/15`), `smoke.gd` (`SMOKE_OK`), `test_rules.gd` (`40/40`), `test_chain_lock.gd` (`57/57`), `test_elemental_animal_rescue.gd` (`54/54`), `test_mystery_capsules.gd` (`63/63`), `test_rounded_ice_blocks.gd` (`225/225`), `test_ocean_pearls.gd` (`49/49`), `test_category_title_layout.gd` (`1726/1726`), `test_adventure_map.gd` (`2486/2486`), `test_mixed_map_and_stars.gd` (`135/135`), `test_level_balance.gd` (`2914/2914`), `test_persistence.gd` (`17/17`), `test_performance.gd` (`PERF_OK`, `avg_ms=0.457`, `p95_ms=1.016`, `p99_ms=1.446`, `orphan_delta=0`).
- **OpenGL 3.3 Visual & Video Evidence (`reports/rock_resting_stability/`):**
  - Before recording (local): `fire_l8_before_shaking.mp4` (`548x988`, `5.61s`)
  - After recording (local OpenGL 3.3 Movie Maker): `fire_l8_after_stable.mp4` (`540x960 @ 30 FPS`, `18.90s`, H.264 + AAC)
  - Verification contact sheet: [`after_verification_sheet.png`](./after_verification_sheet.png) (`t=0s` settled -> `t=+4.0s` identical rock positions + live glowing lava veins -> `after_support_removed.png` immediate gravity collapse when `Skunk` is moved).
