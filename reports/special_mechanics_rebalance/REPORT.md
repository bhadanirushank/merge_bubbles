# Merge Bubbles (`cohere`) — Special Gameplay Mechanics Rebalance Report

**Date:** 2026-12-16  
**Status:** Verified & Complete (`2,350 / 2,350` solver passes, `24 / 24` test & verification suites passed with `0` failures, OpenGL 3.3 visual QA verified)

---

## 1. Objective & Early Onboarding Schedule

Rebalanced the entire `2,350`-level campaign in `cohere/tools/rebalance_levels.gd` (`cohere/data/levels/levels.json`) so players encounter all three core special gameplay mechanics inside the first `9` levels while preserving easy early vocabulary, gradual difficulty progression, generous move allowances, and full solvability without purchases or paid boosters:

- **Levels 1–2:** Normal word merging and basic onboarding (`2` categories, `8` words, `0` special mechanics).
- **Level 3:** Introduces **Category Chain Lock** (`chain_lock` tutorial moved from Level 21 -> Level 3; `Fruits` + `Animals` with `Tiger` lock=`1`, `16` moves).
- **Level 4:** Shifted `subcategories` intro from Level 3 -> Level 4 so Level 3 introduces Chain Lock cleanly in isolation.
- **Level 6:** Introduces **Elemental Animal Rescue** (`rescue_intro` tutorial moved from Level 31 -> Level 6; `Colors`, `Vegetables`, `Birds`, `1` trapped animal requiring `1` category, `20` moves).
- **Level 9:** Introduces **Elemental Mystery Capsule** (`capsule_intro` tutorial moved from Level 60 -> Level 9; `Kitchen Items`, `Weather`, `School Items`, `1` capsule hiding `["Desk", "Ruler"]` requiring `1` category, `20` moves).
- **Level 15:** Introduces the first **Double-Feature** level (`Chain Lock` + `Animal Rescue`).
- **Level 61+:** Introduces occasional **Triple-Feature** combinations (`Chain Lock` + `Animal Rescue` + `Mystery Capsule`).

Tutorial hooks in `cohere/scripts/game/tutorial_controller.gd`, Adventure Map feature badges (`MapLevelNode`), level preview dialogs, and affected test assertions were aligned with the new introduction schedule (`Level 3`, `Level 6`, `Level 9`).

---

## 2. Campaign-Wide Audit Summary (`2,350` Levels)

Full machine-readable exports are stored in:
- [`level_audit_2350.csv`](./level_audit_2350.csv)
- [`level_audit_2350.json`](./level_audit_2350.json)

| Metric | Observed Result | Target / Guardrail |
|---|---:|---|
| Total levels audited & solver-verified | **2,350 / 2,350 PASS** | `100%` pass |
| First Category Chain Lock level | **Level 3** | Level 3 |
| First Elemental Animal Rescue level | **Level 6** | Level 6 |
| First Mystery Capsule level | **Level 9** | Level 9 |
| Total Chain Lock levels / total chained objects | **920** levels / **1,241** locks | Balanced representation |
| Total Animal Rescue levels / total trapped animals | **921** levels / **921** rescues | Balanced representation |
| Total Mystery Capsule levels / total capsules | **920** levels / **1,182** capsules | Balanced representation |
| Single-feature levels (`distinct_mechanics = 1`) | **841** | Natural mix |
| Double-feature levels (`distinct_mechanics = 2`) | **591** | Natural mix (`L15+`) |
| Triple-feature levels (`distinct_mechanics = 3`) | **246** | Occasional (`L61+`) |
| Max consecutive normal levels from Level 3 onward | **2** | `<= 2` |
| Max special objects in any single level | **3** | `<= 3` |
| Max hidden words in any single level | **9** | Safe wave staging (`<= 16` active) |

### Bracket Breakdown

| Level Range | Levels | Normal | 1-Feature | 2-Feature | 3-Feature | Chain | Rescue | Capsule | Max Special | Avg Total Words | Avg Moves |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `1–2` | 2 | 2 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 8.0 | 16.0 |
| `3–14` | 12 | 7 | 5 | 0 | 0 | 1 | 2 | 2 | 1 | 10.6 | 17.8 |
| `15–30` | 16 | 6 | 5 | 5 | 0 | 5 | 5 | 5 | 2 | 13.0 | 18.4 |
| `31–60` | 30 | 5 | 18 | 7 | 0 | 11 | 10 | 11 | 2 | 16.8 | 21.6 |
| `61–100` | 40 | 10 | 13 | 14 | 3 | 16 | 17 | 17 | 3 | 18.2 | 22.1 |
| `101–250` | 150 | 37 | 56 | 41 | 16 | 63 | 62 | 61 | 3 | 22.3 | 24.2 |
| `251–500` | 250 | 69 | 96 | 65 | 20 | 96 | 95 | 95 | 3 | 26.3 | 27.0 |
| `501–750` | 250 | 68 | 89 | 61 | 32 | 102 | 103 | 102 | 3 | 30.3 | 29.1 |
| `751–1000` | 250 | 78 | 85 | 57 | 30 | 96 | 96 | 97 | 3 | 33.2 | 31.2 |
| `1001–2350` | 1,350 | 390 | 474 | 341 | 145 | 530 | 531 | 530 | 3 | 39.0 | 35.3 |

---

## 3. Code & Physics Stability Fix

During sequential 21-level and 16-bubble dense board validation (`test_level_balance.gd` on `Phone_L1250` and `test_angled_collision_physics.gd` on `L32`), a pre-existing cradle/wall-pinch sleep sawtooth was observed in `cohere/scripts/game/board_controller.gd`: supported bubbles oscillating by `<= 0.065 px/frame` inside sleeping neighbor cradles could reset `calm_frames = 0` when one frame of gravity pushed `spd` just above `16.0 * y_scale`. Added `is_pinched_still` (`n.is_supported and pos_delta <= 0.065 * y_scale and spd < 85.0 * y_scale`) in `BoardController._physics_process()` so motionless cradled bubbles sleep cleanly without altering active collisions, soft-bounce physics, or tangential sliding.

---

## 4. Verification Results (`24 / 24` Suites Passed, `0` Failures)

All suites executed via Godot `v4.7.2.stable` after the final code edit:

1. `tests/compile_shaders.gd` — **15/15 shaders compiled** (`failed=0`)
2. `tests/smoke.gd` — **`SMOKE_OK`**
3. `tests/test_special_mechanics_rebalance.gd` — **`passed=4838 failed=0`** (validates all 2,350 catalog rules, cadence, bracket limits, 3-star spare allowance `>= 4`, live board settling `L1–30` + milestones, and Adventure Map `L3/L6/L9` badges)
4. `tests/test_solver.gd` — **`total=2350 failed=0`** (`SOLVER_OK`)
5. `tests/test_level_balance.gd` — **`passed=2914 failed=0`** (`BALANCE_OK`)
6. `tests/test_chain_lock.gd` — **`passed=57 failed=0`** (`CHAIN_LOCK_OK`)
7. `tests/test_elemental_animal_rescue.gd` — **`passed=54 failed=0`**
8. `tests/test_mystery_capsules.gd` — **`passed=63 failed=0`** (`CAPSULE_OK`)
9. `tests/test_rounded_ice_blocks.gd` — **`passed=225 failed=0`**
10. `tests/test_molten_stone_audio.gd` — **`passed=77 failed=0`**
11. `tests/test_ocean_pearls.gd` — **`passed=49 failed=0`**
12. `tests/test_heaven_mascots.gd` — **`passed=97 failed=0`**
13. `tests/test_heaven_mascots_batch2.gd` — **`passed=161 failed=0`**
14. `tests/test_adventure_map.gd` — **`passed=2486 failed=0`**
15. `tests/test_adventure_map_territory_mascots.gd` — **`passed=274 failed=0`**
16. `tests/test_mixed_map_and_stars.gd` — **`passed=135 failed=0`**
17. `tests/test_tutorial_and_spawning.gd` — **`passed=98 failed=0`** (`TUT_PHYS_OK`)
18. `tests/test_free_drag_physics.gd` — **`passed=330 failed=0`** (`FREE_DRAG_OK`)
19. `tests/test_soft_elastic_physics.gd` — **`passed=493 failed=0`** (`SOFT_ELASTIC_OK`)
20. `tests/test_angled_collision_physics.gd` — **`passed=57 failed=0`** (`ws_slide=0.500s`, `sw_large_slide=0.317s`, `ANGLED_OK`)
21. `tests/test_physics_stress.gd` — **`passed=3344 failed=0`** (`50` scenarios, `max_overlap=5.81px`, `max_settle_frames=172`, `STRESS_OK`)
22. `tests/test_audio_and_drag.gd` — **`passed=577 failed=0`** (`max_land_err=0.0000px`, `max_settle_err=3.8461px`, `AUDIO_DRAG_OK`)
23. `tests/test_persistence.gd` — **`passed=17 failed=0`** (`PERSIST_OK`)
24. `tests/test_performance.gd` — **`PERF_OK`** (`load_ms=409.991`, `avg_ms=0.466`, `p95_ms=1.293`, `p99_ms=1.597`, `orphan_delta=0`)

## 5. Visual Evidence (OpenGL 3.3)

Captured via `cohere/tools/qa_special_mechanics_rebalance.gd` (`NVIDIA GeForce GTX 1650`, `540x960`):
- Contact sheet: [`special_mechanics_sheet.png`](./special_mechanics_sheet.png)
- Individual frames in [`screens/`](./screens/): `l0001_normal_intro.png`, `l0003_chain_lock_tutorial.png`, `l0006_animal_rescue_tutorial.png`, `l0009_mystery_capsule_tutorial.png`, `l0015_first_double_feature.png`, `l0018_rescue_capsule_combo.png`, `l2350_triple_feature_endgame.png`, `map_l01_l10_feature_badges.png`, `map_preview_l0009_capsule.png`.
