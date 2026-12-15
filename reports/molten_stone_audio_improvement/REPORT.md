# Fire Kingdom — Molten Stone Realistic Audio Report

**Date:** 2026-12-15  
**Scope:** Audio-only improvement replacing generic bubble sounds with synthesized volcanic basalt stone & molten lava sound effects whenever the `molten_stone` appearance profile is active (`fire_ember_valley`). All artwork, sizes, collision shapes, physics, drag-and-drop, animations, word labels, move rules, special mechanics, and other kingdom sound profiles (`rounded_ice_block`, `ocean_pearl`, `glass_orb`) remain untouched.

---

## 1. Architecture & Integration

- **Dedicated `molten_stone` Sound Profile ([audio_manager.gd](../../cohere/scripts/services/audio_manager.gd), [word_object_profile.gd](../../cohere/scripts/core/word_object_profile.gd)):**
  - Keeps all 25 base `STREAMS` keys untouched (`get_stream_keys().size() == 25`).
  - Registers **22 mono 16-bit 44.1 kHz WAV assets** under `STONE_STREAMS` (`560 KB` total), lazy-loaded strictly when `set_sound_profile("molten_stone")` is active and freed via `release_stone_streams()` when leaving Ember Valley.
  - Shares the parameterized `_trigger_profile_logical()` playback pipeline with `ICE_STREAMS` using velocity thresholds (`STONE_MIN_COLLIDE_SPEED = 72.0` px/s, `STONE_MIN_LAND_SPEED = 68.0` px/s), cooldowns (`55..140 ms`), concurrent collision cap (`STONE_MAX_CONCURRENT_COLLIDES = 2`), pitch jitter, and priority hierarchy protecting merges, cracking, and destruction (`stone_shatter = 94`, `stone_complete = 91`, `stone_crack = 88`, `stone_debris_fall = 84`, `stone_merge_2 = 82`, `stone_merge_1 = 78`, `stone_reject = 74`) above minor collisions (`stone_collide = 26`).
  - Routes `"grab"`, `"deselect"`, `"merge"`, `"partial_green"`, `"error"`, `"subcat_transform"`, and `"pop"` cleanly when `is_stone_sound_profile_active()` is true, while respecting SFX/Music settings, pause/backgrounding notifications, and transient resets on restart.
- **Exact Visual-Audio Synchronization ([board_controller.gd](../../cohere/scripts/game/board_controller.gd)):**
  - Physical rock-to-rock & rock-to-floor impacts fire `play_stone_collision` / `play_stone_land` at actual physics contact ticks.
  - Stage 1 (2 words) -> `stone_merge_1_a..c`, Stage 2 (3 words) -> `stone_merge_2_a..c`, Stage 3/4 fusion (4 words) -> `stone_complete` on confirmed fusion.
  - Pre-pop volcanic fissure glow triggers `play_stone_crack()` at `hold * 0.34` without altering visual timing.
  - Category pop triggers synchronized `stone_shatter.wav` + staggered `stone_debris_fall.wav` (`+115 ms`) matching `_RockShardNode` debris animation.

---

## 2. Volcanic Stone Audio Inventory

Synthesized via [generate_stone_sfx.ps1](../../cohere/tools/generate_stone_sfx.ps1) under `cohere/assets/audio/stone/`:

| Key / File | Duration (s) | Size (bytes) | Role & Sonic Texture |
|---|---:|---:|---|
| `stone_collide_1..4.wav` | 0.150 | 13,274 ea | Short dry basalt stone-on-stone contact thud + rough volcanic grain (4 variants, prio 26) |
| `stone_grab_1..2.wav` | 0.120 | 10,628 ea | Basalt heft lift + mineral scrape on pickup (2 variants, prio 52) |
| `stone_land_1..3.wav` | 0.190 | 16,802 ea | Heavy low basalt landing thud + gravel settle & micro-grind (3 variants, prio 56) |
| `stone_merge_1_a..c.wav` | 0.390 | 34,442 ea | Stage 1 light stone fusion: twin clack + grinding + gentle lava sizzle + small crack (3 variants, prio 78) |
| `stone_merge_2_a..c.wav` | 0.490 | 43,262 ea | Stage 2 medium volcanic fusion: deeper weight + richer grind + internal cracks + magma rumble (3 variants, prio 82) |
| `stone_complete.wav` | 0.480 | 42,380 | 4-word completion fusion lock-in with volcanic rumble & sizzle (prio 91) |
| `stone_crack_1..2.wav` | 0.390 | 34,442 ea | Tectonic stress groan + accelerating basalt fissure snaps + vapor vent hiss (2 variants, prio 88) |
| `stone_shatter.wav` | 0.860 | 75,896 | Controlled low-frequency impact + rock fracture cleavage + lava burst + initial chunks (prio 94) |
| `stone_debris_fall.wav` | 0.680 | 60,022 | Staggered tumbling rock clacks + delicate ember ash sizzle (prio 84) |
| `stone_reject_1..2.wav` | 0.210 | 18,566 ea | Short blunt double stone knock on rejected merge (2 variants, prio 74) |

---

## 3. Audible Gameplay Capture & Measurements

- **Audible Showcase Video:** [molten_stone_audio_showcase.mp4](./molten_stone_audio_showcase.mp4) (`540x960` H.264 @ `30 FPS`, `18.77s`, **48 kHz stereo AAC audio**).
  - `ffmpeg volumedetect` / `ebur128`: `n_samples=1,801,600`, `mean_volume=-28.5 dB`, `max_volume=-3.1 dB`, `Integrated loudness=-26.1 LUFS`, `True peak=-3.1 dBFS` (verified non-silent, unclipped volcanic audio across gravity drops, pickup/release, invalid knock, Stage 1/2/3 merges, cracking, rock destruction, and debris settle).
- **Keyframe Contact Sheet:** [movie_keyframes_sheet.png](./movie_keyframes_sheet.png) (Ember Valley visuals & physics verified 100% intact).

---

## 4. Regression Verification (13 / 13 Passed)

| Suite | Result |
|---|---|
| `tests/compile_shaders.gd` | `SHADERS_COMPILED count=15 failed=0` |
| `tests/test_molten_stone_audio.gd` | `MOLTEN_STONE_AUDIO_SUMMARY passed=77 failed=0` |
| `tests/test_molten_stone.gd` | `MOLTEN_STONE_TEST_SUMMARY passed=48 failed=0` |
| `tests/test_rounded_ice_blocks.gd` | `ROUNDED_ICE_SUMMARY passed=213 failed=0` |
| `tests/test_ocean_pearls.gd` | `OCEAN_PEARL_TEST_SUMMARY passed=49 failed=0` |
| `tests/test_audio_and_drag.gd` | `AUDIO_DRAG_TESTS passed=583 failed=0 attempts_55=55 max_land_err=0.0000px max_settle_err=21.6998px` |
| `tests/test_free_drag_physics.gd` | `FREE_DRAG_TESTS passed=330 failed=0` |
| `tests/test_soft_elastic_physics.gd` | `SOFT_ELASTIC_TESTS passed=493 failed=0` |
| `tests/test_chain_lock.gd` | `CHAIN_LOCK_TESTS passed=57 failed=0` |
| `tests/test_elemental_animal_rescue.gd` | `RESCUE_TESTS passed=54 failed=0` |
| `tests/test_mystery_capsules.gd` | `CAPSULE_TESTS passed=63 failed=0` |
| `tests/test_performance.gd` | `PERF_SUMMARY avg_ms=2.566 p95_ms=3.017 orphan_delta=0` |
| `tests/smoke.gd` | `SMOKE_OK` |
