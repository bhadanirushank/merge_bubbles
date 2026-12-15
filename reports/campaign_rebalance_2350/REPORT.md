# Merge Bubbles (`cohere`) — 2,350-Level Natural Difficulty Progression Rebalance

**Date:** 2026-12-15  
**Scope:** Full 2,350-level campaign difficulty rebalance, catalog verification, test alignment, OpenGL 3.3 visual capture, and full solver + regression validation.

---

## 1. Summary of Changes

- **Vocabulary Catalog (`cohere/data/levels/category_word_catalog.json`):**
  - Preserved & cleaned existing catalog (`612` categories, `3,102` words; `460` easy categories, `152` medium categories / `706` medium words).
  - Normalized `number_words` title to `"Numbers"` and added `"orchestra_stage"` (`"Orchestra"`: `["Orchestra", "Accordion", "Cello", "Clarinet", "Bassoon"]`, `tier: "medium"`, `conflict_groups: ["cg_music"]`).
- **Level Generator (`cohere/tools/rebalance_levels.gd`) & Campaign (`cohere/data/levels/levels.json`):**
  - Replaced steep early boards (`L1` 6 categories / 24 words, `L2` 4 categories / 16 words, `L6–12` abstract/verb categories) with curated everyday noun onboarding for `L1–20`:
    - **Level 1:** `Fruits (Apple, Mango, Banana, Orange)` + `Animals (Dog, Cat, Lion, Tiger)` (`2` categories, `8` words, `16` moves, `first_merge` tutorial).
    - **Level 2:** `Colors (Red, Blue, Green, Yellow)` + `Drinks (Water, Milk, Juice, Tea)` (`2` categories, `8` words, `16` moves, `contextual_idle` tutorial).
    - **Level 3:** `Pastry (Flour, Sugar, Butter, Yeast)` + `Breakfast (Brioche, Oatmeal, Pancake, Waffle)` (`2` categories, `8` words, `14` moves, `subcategories` tutorial preserved).
    - **Level 6:** `Colors (Red, Blue, Green, Yellow)` + `Vegetables (Potato, Tomato, Carrot, Onion)` + `Birds (Crow, Eagle, Parrot, Pigeon)` (`3` categories, `12` words, `19` moves).
    - Preserved mechanic tutorials: `lightbulb_booster` (L5), `compass_booster` (L8), `frozen` (L11), `locked` (L14), `hidden` (L17), `scrambled` (L20), `chain_lock` (L21), `rescue_intro` (L31), and `capsule_intro` (L60).
  - Scaled category counts, word counts, Easy/Medium ratios, wave staging (`<= 16` active bubbles at once), Chain Locks, Animal Rescue, Mystery Capsules, and generous move budgets smoothly across all `13` campaign brackets through `L2350`.
- **Legacy Test & QA Script Updates:**
  - Updated hardcoded legacy L1/L2 word assertions (`Spring`/`Summer`/`Seasons`/`Copper`/`Bronze`/`Lemon`) and multi-wave assumptions in `cohere/tests/smoke.gd`, `test_rules.gd`, `test_angled_collision_physics.gd`, `test_category_title_layout.gd`, `test_free_drag_physics.gd`, `test_gallery_settings_languages.gd`, `test_mixed_map_and_stars.gd`, `test_soft_elastic_physics.gd`, `test_spawn_physics.gd`, `test_tutorial_and_spawning.gd`, and `test_word_animations.gd` without relaxing physics or gameplay invariants.
  - Updated `cohere/tools/qa_level_balance.gd` to capture key milestone boards `[1, 2, 6, 21, 31, 60, 250, 1000, 2350]`.

---

## 2. Verified 13-Bracket Progression Audit (`levels.json`)

| Bracket | Levels | Categories Range | Words Range | Easy % | Medium % | Moves Range | Avg Moves |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1–5 | 5 | 2–2 | 8–8 | 100.0% | 0.0% | 14–16 | 15.4 |
| 6–10 | 5 | 2–3 | 8–12 | 100.0% | 0.0% | 16–19 | 18.4 |
| 11–20 | 10 | 3–3 | 12–12 | 100.0% | 0.0% | 17–18 | 17.5 |
| 21–30 | 10 | 3–4 | 12–16 | 100.0% | 0.0% | 16–20 | 18.6 |
| 31–50 | 20 | 4–4 | 16–16 | 95.0% | 5.0% | 19–22 | 20.2 |
| 51–100 | 50 | 4–5 | 16–20 | 90.4% | 9.6% | 19–25 | 21.4 |
| 101–250 | 150 | 5–6 | 20–24 | 85.0% | 15.0% | 21–26 | 23.9 |
| 251–500 | 250 | 6–7 | 24–28 | 80.0% | 20.0% | 24–29 | 27.0 |
| 501–750 | 250 | 7–8 | 28–32 | 75.0% | 25.0% | 26–31 | 29.3 |
| 751–1000 | 250 | 7–9 | 28–36 | 70.0% | 30.0% | 28–34 | 31.4 |
| 1001–1500 | 500 | 8–10 | 32–40 | 65.0% | 35.0% | 29–37 | 33.0 |
| 1501–2000 | 500 | 9–11 | 36–44 | 60.0% | 40.0% | 32–40 | 36.0 |
| 2001–2350 | 350 | 10–12 | 40–48 | 55.0% | 45.0% | 34–43 | 38.1 |

---

## 3. Verification Results (All Runs Executed After Final Edits)

- **Full Test Suite Sweep (`38 / 38` passed, `0` failed):**
  - `compile_shaders.gd`: `SHADERS_COMPILED count=15 failed=0`
  - `smoke.gd`: `SMOKE_OK`
  - `test_solver.gd`: `SOLVER_SUMMARY total=2350 failed=0 | SOLVER_OK`
  - `test_level_balance.gd`: `BALANCE_TESTS passed=3315 failed=0 | BALANCE_OK`
  - `test_adventure_map.gd`: `ADVENTURE_MAP_TESTS passed=2486 failed=0`
  - `test_mixed_map_and_stars.gd`: `MIXED_STAR_TESTS passed=135 failed=0`
  - `test_rules.gd`: `RULES_TESTS passed=40 failed=0 | RULES_OK`
  - `test_angled_collision_physics.gd`: `ANGLED_TESTS passed=57 failed=0 ws_slide=0.500s sw_large_slide=0.317s | ANGLED_OK`
  - `test_audio_and_drag.gd`: `AUDIO_DRAG_TESTS passed=577 failed=0 attempts_55=55 max_land_err=0.0000px max_settle_err=13.7363px | AUDIO_DRAG_OK`
  - `test_free_drag_physics.gd`: `FREE_DRAG_TESTS passed=330 failed=0 free_trials=54 sup_trials=52 | FREE_DRAG_OK`
  - `test_soft_elastic_physics.gd`: `SOFT_ELASTIC_TESTS passed=493 failed=0 | SOFT_ELASTIC_OK`
  - `test_spawn_physics.gd`: `SPAWN_PHYS_TESTS passed=24 failed=0 | SPAWN_PHYS_OK`
  - `test_physics_stress.gd`: `STRESS_SUMMARY scenarios=50 max_overlap=5.53px max_settle_frames=172 passed=3344 failed=0 | STRESS_OK`
  - `test_tutorial_and_spawning.gd`: `TUT_PHYS_TESTS passed=98 failed=0 | TUT_PHYS_OK`
  - `test_category_title_layout.gd`: `CAT_TITLE_TESTS passed=1726 failed=0 transforms=120 | CAT_TITLE_OK`
  - `test_word_animations.gd`: `WORD_ANIM_TESTS passed=16 failed=0 | WORD_ANIM_OK`
  - `test_chain_lock.gd`: `57/57`, `test_elemental_animal_rescue.gd`: `54/54`, `test_mystery_capsules.gd`: `63/63`, `test_rounded_ice_blocks.gd`: `217/217`, `test_molten_stone.gd`: `48/48`, `test_molten_stone_audio.gd`: `77/77`, `test_ocean_pearls.gd`: `49/49`, `test_performance.gd`: `avg_ms=0.769 max_ms=2.919 orphan_delta=0 PERF_OK`, `test_ui_layout.gd`: `viewports=8 failed=0 UI_LAYOUT_OK`, `test_gallery_settings_languages.gd`: `156/156`, plus all Kingdom & Mascot suites (`failed=0`).
- **OpenGL 3.3 Visual Capture (`qa_level_balance.gd`):**
  - `campaign_milestones_sheet.png` (`[1, 2, 6, 21, 31, 60, 250, 1000, 2350]`) & `screens/level_*.png` rendered and visually verified clean spacing, readable upright labels, Chain Lock badges, Animal Rescue prisons, and Mystery Capsules without screen overcrowding.
