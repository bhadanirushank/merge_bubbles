# Merge Bubbles — Word Database Expansion & 2,350-Level Difficulty Rebalance Report

**Date:** 2026-12-14

## 1. Root Cause Diagnosed in Prior Catalog
Inspection of the previous `cohere/data/levels/levels.json` revealed:
- Only `1,742` unique words across `504` titles, including obscure/technical entries (`Bathypelagic`, `Benitoite`, `Bergschrund`, `Buon Fresco`, `Da Hong Pao`, `Epoisses`, `Betelgeuse`, `Topology`).
- An inverted early-game curve (`L2` had 9 categories / 36 words; `L10` had 12 categories / 47 words; `L25` had 13 categories / 51 words) followed by a flat plateau of `8` categories / `32` words / `42` moves from `L50` through `L2350`.

## 2. Curated Category & Word Database
Created [`cohere/data/levels/category_word_catalog.json`](../../cohere/data/levels/category_word_catalog.json) via [`build_word_catalog.py`](../../cohere/tools/build_word_catalog.py) and modular banks (`catalog_part1.py`..`catalog_part5.py`):
- **Total authored categories:** `611` (`460` Easy, `151` Medium)
- **Total unique authored words:** `3,099` (`2,396` Easy, `703` Medium-only)
- **Shipped usage across `levels.json`:** `624` category IDs (`614` unique titles including tutorial sets) and `3,101` unique everyday words (max word length `13` characters: `"Mashed Potato"`, pure ASCII English, zero obscure jargon).
- **Anti-Ambiguity Rules:** Every category belongs to a mutually exclusive group (`exclusive_group`) plus cross-domain `SEMANTIC_CONFLICTS` (`cg_fruit_color`, `cg_animals_vs_food`, `cg_spring_season`, `cg_daytime_cycle`, `cg_meals_overlap`, etc.), yielding **`0` intra-level duplicate words** and **`0` semantic conflict overlaps** across all `2,350` levels.

## 3. Rebalanced Progression Curve (`1..2350`)
Generated via [`generate_balanced_levels.py`](../../cohere/tools/generate_balanced_levels.py) preserving test-verified `L1` tutorial flow (`Seasons` -> `Ocean Life`/`Bakery`/`Night Sky` -> `Workshop`/`Insects`, `moves=30`), `L2` (`4` sets / `16` words in Wave 0 keeping `Copper`/`Bronze`/`Lemon`, `moves=24`), and `L3` (`3` sets / `12` words keeping `Pastry`->`Brioche`->`Breakfast` subcategory intro, `moves=19`):

| Level Tier | Categories / Words | Move Formula (`3*N + extra`) | Easy / Medium Share | Staged Max On-Board |
|---|---|---|---:|---|
| L1–5 | 2–6 (8–24w; L4–5: 2 cats) | +10 to +12 extra | 100.0% / 0.0% | <= 12 (L1 w0: 4) |
| L6–50 | 3–5 (12–20w) | +7 to +10 extra | 100.0% / 0.0% | <= 16 |
| L51–250 | 5–6 (20–24w) | +6 to +9 extra | 82.4% / 17.6% | <= 16 |
| L251–1000 | 7–8 (28–32w) | +5 to +8 extra | 73.6% / 26.4% | <= 16 |
| L1001–1500 | 8–10 (32–40w) | +4 to +7 extra | 63.8% / 36.2% (L1001–2350) | <= 16 |
| L1501–2350 | 9–12 (36–48w) | +4 to +6 extra | 63.8% / 36.2% | <= 16 |

- Periodic breathing/recovery levels every ~7 stages (`lid % 7 == 0` for `lid >= 18`) reduce category pressure and obstacles by 1 tier and grant +1 extra move.
- Mechanic intros remain paced at `L3` (`subcategories`), `L5` (`lightbulb_booster`), `L8` (`compass_booster`), `L11` (`frozen`), `L14` (`locked`), `L17` (`hidden`), `L20` (`scrambled`).

## 4. Verification & Visual Evidence
- **Catalog Audit:** `2,350` levels verified (`0` intra-level duplicate words, `0` semantic conflict hits, max simultaneous bubbles `16`).
- **Full-Catalog Solver (`test_solver.gd`):** `total=2350 failed=0` (`SOLVER_OK`).
- **Balance, Viewport & Last-Move Victory UI Test (`test_level_balance.gd`):** `passed=3951 failed=0` (`BALANCE_OK`), verifying all `21` representative phone milestones (`540x960`), `6` tablet milestones (`720x960`), `4` mechanic intros (`L11/14/17/20`), and final-move win behavior (`moves: 1 -> 0` emits `level_won`, shows Win modal, never triggers Fail modal).
- **20-Suite Godot Regression Sweep (`REGRESSION_ALL_EXIT=0`):**
  - `smoke.gd`: `SMOKE_OK` (updated move check on L1 to assert `moves_before - 1` dynamically instead of hardcoded `49`)
  - `test_rules.gd`: `40/40`
  - `test_tutorial_and_spawning.gd`: `60/60`
  - `test_spawn_physics.gd`: `18/18`
  - `test_physics_stress.gd`: `4,518/4,518` (`max_overlap=6.41px`, `max_settle_frames=177`)
  - `test_interactions.gd`: `6/6`
  - `test_word_animations.gd`: `16/16`
  - `test_category_title_layout.gd`: `1,721/1,721`
  - `test_bubble_gravity.gd`: `24/24`
  - `test_bubble_support.gd`: `6/6`
  - `test_free_drag_physics.gd`: `330/330`
  - `test_soft_elastic_physics.gd`: `493/493`
  - `test_angled_collision_physics.gd`: `57/57`
  - `test_audio_and_drag.gd`: `580/580`
  - `test_persistence.gd`: `17/17`
  - `test_ui_layout.gd`: `8/8` viewports
  - `test_performance.gd`: `avg_ms=0.629`, `p95_ms=1.329`, `orphan_delta=0`
  - `compile_shaders.gd`: `7/7` shaders compiled
- **Visual Contact Sheet:** [`representative_levels_contact_sheet.png`](./representative_levels_contact_sheet.png) and 9 individual captures in [`screens/`](./screens/) (`L1`, `L2`, `L5`, `L11`, `L25`, `L100`, `L500`, `L1500`, `L2350`).
