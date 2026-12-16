# Elemental World Overview Removal Report

**Date:** 2026-12-16
**Scope:** Remove the intermediate Elemental World overview screen (`WorldMapView`), wire `Home -> Map` directly to the Adventure Trail (`KingdomTrailView`), auto-scroll to the current unlocked level with its territory animal, replace the top-left `World` button with a 3D `Home` back button, and preserve all 30 territory landscapes, filters, Realms picker, three-star ratings, mascot transitions, and victory flow.

---

## 1. Changes Implemented

- Removed [`world_map_view.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/ui/world_map_view.gd) (along with its `.uid` file), removing the `WorldMapView` overview screen, four-kingdom cards, zoom buttons, and `Explore Trail` CTA while preserving `MapCatalog` and all shared territory art.
- [`main.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/main.gd):
  - Connected `HomeView.adventure_map_pressed` directly to `show_kingdom_trail("all", cur_lvl)` so tapping `Map` opens the Adventure Trail scrolled directly to the current unlocked level.
  - Replaced `back_to_world_pressed` / `show_world_map()` with `KingdomTrailView.back_to_home_pressed` -> `show_home()` and wired Android/system back from `kingdom_trail` directly to `show_home()`.
  - Preserved `_on_level_won` victory-to-trail continuation (`show_kingdom_trail("all", lvl_num)`).
- [`kingdom_trail_view.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/ui/kingdom_trail_view.gd) & [`bake_hud_compass_icons.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tools/bake_hud_compass_icons.gd):
  - Renamed `signal back_to_world_pressed` -> `signal back_to_home_pressed` and `TrailBackWorldButton` -> `TrailBackHomeButton` (`tr("Home")`) paired with the newly baked 3D `ui_home_back.png` house-and-arrow crest.
- Updated [`test_adventure_map.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/test_adventure_map.gd), [`test_adventure_map_territory_mascots.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/test_adventure_map_territory_mascots.gd), [`test_heaven_mascots.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/test_heaven_mascots.gd), and [`capture_global_buttons_showcase.gd`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/tests/capture_global_buttons_showcase.gd) to verify direct `Home <-> Trail` routing and `WorldMapView` removal.

---

## 2. Observed Verification Results (`11 / 11` Suites Passed)

- `compile_shaders.gd`: `SHADERS_COMPILED count=18 failed=0`
- `smoke.gd`: `SMOKE_OK`
- `test_adventure_map.gd`: `ADVENTURE_MAP_TESTS passed=2485 failed=0` (`Home -> Adventure Trail -> L125 -> Home`, replay frontier safety, Realms filter, 390/800 viewports)
- `test_adventure_map_territory_mascots.gd`: `MAP_TERR_MASCOTS_SUMMARY passed=244 failed=0`
- `test_mixed_map_and_stars.gd`: `MIXED_STAR_TESTS passed=135 failed=0` (Victory-to-Trail auto-transition + star celebration)
- `test_heaven_mascots.gd`: `HEAVEN_MASCOTS_TEST_SUMMARY passed=96 failed=0`
- `test_heaven_mascots_batch2.gd`: `HEAVEN_B2_TEST_SUMMARY passed=161 failed=0`
- `test_global_buttons.gd`: `GLOBAL_BTN_TESTS passed=47 failed=0`
- `test_ui_layout.gd`: `UI_LAYOUT_SUMMARY viewports=8 failed=0`
- `test_home_redesign.gd`: `HOME_REDESIGN_TESTS passed=118 failed=0`
- `test_premium_ui.gd`: `PREMIUM_UI_TESTS passed=25 failed=0`

## 3. Visual Evidence

- Updated Elemental Compass HUD (`TrailBackHomeButton`): [`06_map_trail_all.png`](file:///D:/antigravity%20workspace/game/merge_bubbles/reports/remove_elemental_world/after/06_map_trail_all.png)
- Baked 3D Home Back icon: [`ui_home_back.png`](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/assets/textures/ui_hud/ui_home_back.png)
