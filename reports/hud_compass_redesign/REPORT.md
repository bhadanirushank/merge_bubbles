# Premium Gameplay HUD, Adaptive Board Composition & Adventure Map Elemental Compass Redesign Report

**Date:** 2026-12-16
**Scope:** Redesign Gameplay HUD (`GameHUD`), fix early/sparse-level visual emptiness via adaptive object sizing & organic width spread (`BoardController`), and replace the crowded Adventure Map top bar (`KingdomTrailView`) with the **Elemental Compass HUD**, preserving all backgrounds, mascots, word object styles, mechanics, levels, economy, and Home UI.

---

## 1. Visual Assets & Shader Architecture

- **`cohere/tools/bake_hud_compass_icons.gd` -> `cohere/assets/textures/ui_hud/` (`12` GPU PBR SDF `256x256` RGBA PNG icons):**
  - Gameplay HUD: `ui_moves_arrows.png`, `ui_booster_link.png`, `ui_booster_hint.png`, `ui_booster_shuffle.png`, `ui_streak_gem_on.png`, `ui_streak_gem_off.png`.
  - Elemental Compass HUD: `ui_world_back.png`, `ui_elem_all.png`, `ui_elem_ocean.png`, `ui_elem_fire.png`, `ui_elem_ice.png`, `ui_elem_heaven.png`.
- **[`hud_compass_ui.gdshader`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/shaders/hud_compass_ui.gdshader):** 5-mode OpenGL 3.3 GL Compatibility shader providing dimensional beveled jewel HUD frames (`mode=0`), animated liquid elemental category completion meter with live category-pop flash (`mode=1`), compact translucent kingdom bottom toolbar (`mode=2`), Elemental Compass frosted obsidian-glass & gold filigree panel (`mode=3`), and illuminated kingdom-specific filter/booster plaques (`mode=4`).

---

## 2. Screen Changes

1. **Gameplay Screen ([`game_hud.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/ui/game_hud.gd), [`board_controller.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/board_controller.gd)):**
   - **Top HUD:** Prominent dimensional **Moves** crest (`ui_moves_arrows.png`, scaled `23..28px` countdown), stacked `Level N` plaque over an animated liquid-energy **Category Progress Meter**, `HudCoinsButton`, and **5 connected faceted Streak Gemstones** along a golden conduit bar.
   - **Bottom Booster Toolbar:** Eliminated the dead empty gap by distributing **Settings**, **Swap/Link**, **Hint**, and **Shuffle** evenly across 4 flexible toolbar columns over a compact translucent kingdom-themed dock (`dock_h = 88px` phone / `102px` tablet). Upgraded boosters with larger 3D icons (`34..42px`) and integrated charge/price badges (`xN` emerald / `1200` gold or muted slate / padlock).
   - **Adaptive Board Composition:** Updated `BoardController._base_radius_from_width()` (`divisor` scaling smoothly from `8.20` on 8-word sparse boards to `10.5` on 11+ / capsule boards) and cluster width ratios (`width_frac`), giving early levels larger readable objects and wider organic layout while preserving `GRAVITY`, restitution `0.38`, physics sleeping, and full settling invariants.
   - **Physics Settle Invariant:** Added residual impact strain gating (`max_strain < 0.0018`) to `_is_board_settled` so `board_settled` fires strictly after both motion and elastic rebound oscillation calm.

2. **Adventure Map Navigation ([`kingdom_trail_view.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/ui/kingdom_trail_view.gd)):**
   - Replaced the opaque cyan-bordered two-row panel and uniform reddish filter buttons with the translucent **Elemental Compass HUD** (`World` globe-arrow button, emerald `Lvl N` shortcut, compact frosted-gold `Realms` selector, jeweled Star & Coin badges) above **5 individually styled Elemental Filter Tabs** (`All (30)` prismatic teal, `Ocean` turquoise/pearl, `Fire` amber/bronze, `Ice` crystalline blue/silver, `Heaven` ivory/celestial gold) with radiant selected illumination.

---

## 3. Observed Post-Edit Verification Results

All **16** executed post-edit suites passed with `0` failures:
- `compile_shaders.gd`: `SHADERS_COMPILED count=18 failed=0`
- `smoke.gd`: `SMOKE_OK`
- `test_ui_layout.gd`: `UI_LAYOUT_SUMMARY viewports=8 failed=0`
- `test_global_buttons.gd`: `GLOBAL_BTN_TESTS passed=47 failed=0`
- `test_soft_elastic_physics.gd`: `SOFT_ELASTIC_TESTS passed=493 failed=0`
- `test_angled_collision_physics.gd`: `ANGLED_TESTS passed=57 failed=0`
- `test_resting_rock_stability.gd`: `REST_STAB_SUMMARY passed=30 failed=0 settle_ticks=63 drift_30s=0.00000`
- `test_free_drag_physics.gd`: `FREE_DRAG_TESTS passed=322 failed=0 free_trials=54 sup_trials=52`
- `test_bubble_gravity.gd`: `GRAVITY_TESTS passed=16 failed=0`
- `test_bubble_support.gd`: `SUPPORT_TESTS passed=6 failed=0`
- `test_kingdom_appearances_all.gd`: `KINGDOM_APPEARANCES_ALL_SUMMARY passed=1023 failed=0`
- `test_mystery_capsules.gd`: `CAPSULE_TESTS passed=63 failed=0`
- `test_elemental_animal_rescue.gd`: `RESCUE_TESTS passed=54 failed=0`
- `test_chain_lock.gd`: `CHAIN_LOCK_TESTS passed=57 failed=0`
- `test_adventure_map.gd`: `ADVENTURE_MAP_TESTS passed=2486 failed=0`
- `test_performance.gd`: `PERF_SUMMARY load_ms=434.588 bubbles=10 avg_ms=0.456 p95_ms=1.005 max_ms=1.488 orphan_delta=0`

## 4. Visual Evidence

- Icons sheet: [`icons_contact_sheet.png`](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/hud_compass_redesign/icons_contact_sheet.png)
- Gameplay before/after sheet: [`gameplay_comparison_sheet.png`](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/hud_compass_redesign/gameplay_comparison_sheet.png)
- Map Compass before/after sheet: [`map_comparison_sheet.png`](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/hud_compass_redesign/map_comparison_sheet.png)
- Individual OpenGL `3.3` captures: [`after/`](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/hud_compass_redesign/after/) & [`before/`](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/hud_compass_redesign/before/)
