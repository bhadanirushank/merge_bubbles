# Home Screen Circle & Floating Bubble Removal Report

**Date:** 2026-12-16
**Scope:** Remove the decorative circular sanctuary ring (`HeroSanctuaryHalo`) and floating glass bubble orbs (`DecorOrb_1..3` / `_orb_layer` / `_ambient_orbs`) around the central mascot on `HomeView` across all 4 kingdoms (Ocean, Fire, Ice, Heaven) and all responsive layouts, while preserving all backgrounds, mascot art/animations, HUD counters, Play Level button, Gallery, Map, Settings, and gameplay.

---

## 1. Changes Implemented

- [`home_view.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/ui/home_view.gd):
  - Removed `_sanctuary_halo` (`HeroSanctuaryHalo`, `home_chrome_ui.gdshader` `mode=0` circle/pedestal ring) from `_hero_stage`.
  - Removed `_orb_layer`, `_ambient_orbs`, and `_spawn_orbs()` (`DecorOrb_1`, `DecorOrb_2`, `DecorOrb_3`) plus their `_process()` orbital updates, layout anchoring, and `apply_kingdom_theme()` tint syncing.
  - Preserved `_hero_stage` and `_mascot` (`HeroMascotDisplay`) size, centered positioning, idle/tap animations, top HUD bar, `PlayLevelButton`, `GalleryButton`, `AdventureMapButton`, backgrounds, and environmental effects untouched.
- [`capture_home_redesign.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/capture_home_redesign.gd#L36-L39): Added optional `HOME_CAP_OUT` override for clean `before/` and `after/` OpenGL `3.3` captures.
- [`test_home_redesign.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/test_home_redesign.gd) & [`test_free_drag_physics.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/test_free_drag_physics.gd): Replaced old halo/3-orb assertions with explicit checks verifying `HeroSanctuaryHalo` and `DecorOrb_1..3` stay absent across all 4 kingdoms while `HeroMascotDisplay` remains intact.

---

## 2. Verification Results

| Check | Scope | Result |
|---|---|---|
| `compile_shaders.gd` | All 17 shaders | `count=17 failed=0` |
| `smoke.gd` | Core boot + board smoke | `SMOKE_OK` |
| `test_home_redesign.gd` | Home UI inventory, 4-kingdom mascot sync, ring/orb absence, 3 viewports | `passed=118 failed=0` |
| `test_free_drag_physics.gd` | Clean Home mascot stage + free drag/support physics | `passed=322 failed=0 free_trials=54 sup_trials=52` |
| `test_global_buttons.gd` | Global button design system | `passed=47 failed=0` |
| `test_ui_layout.gd` | Phone & tablet responsive layouts | `viewports=8 failed=0` |
| `test_premium_ui.gd` | Premium UI navigation & popups | `passed=25 failed=0` |
| `test_ocean_mascots.gd` | Ocean mascots (6/6) | `passed=112 failed=0` |
| `test_fire_mascots.gd` | Fire mascots (8/8) | `passed=97 failed=0` |
| `test_ice_mascots.gd` | Ice mascots (8/8) | `passed=105 failed=0` |
| `test_heaven_mascots.gd` | Heaven mascots batch 1 (4/8) | `passed=97 failed=0` |
| `test_heaven_mascots_batch2.gd` | Heaven mascots batch 2 (8/8) | `passed=161 failed=0` |

## 3. Visual Evidence

- Before/After 4-Kingdom Comparison Sheet: [`comparison_sheet.png`](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/home_remove_circles_bubbles/comparison_sheet.png)
- Before captures (`6` screens): [`before/`](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/home_remove_circles_bubbles/before/)
- After captures (`6` screens): [`after/`](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/home_remove_circles_bubbles/after/)
