# Merge Bubbles (`cohere`) — Mixed Elemental Map Progression & Three-Star Rating Verification Report

**Date:** 2026-12-15  
**Target Environment:** `D:\antigravity workspace\game\merge_bubbles\cohere` (`Godot v4.7.2.stable`, OpenGL 3.3 `gl_compatibility` on Windows desktop / NVIDIA GeForce GTX 1650; not verified on physical Android hardware)

---

## 1. Summary of Implemented Systems

1. **Interleaved 30-Territory Elemental Adventure Map (`scripts/core/map_catalog.gd`)**
   - Interleaved all 30 territories across Ocean (`6`), Fire (`8`), Ice (`8`), and Heaven (`8`) via `Ocean -> Fire -> Ice -> Heaven -> ... -> Fire -> Ice -> Heaven`, ensuring zero consecutive territories from the same kingdom while preserving internal kingdom order and partitioning all `2,350` stable level IDs (`TERRITORY_CHAPTER_LENGTHS` summing to `2,350`).
   - Preserved `ThemeCatalog` gameplay theme unlock progression independently from Adventure Map terrain order (`WorldMapView` and `KingdomTrailView` gate islands/sections on campaign frontier reachability rather than theme unlock ownership).

2. **Seamless Cross-Kingdom Environment & Path Transitions (`shaders/map_section_bg.gdshader`, `shaders/map_trail_path.gdshader`, `scripts/ui/kingdom_trail_view.gd`)**
   - `map_section_bg.gdshader` blends organic terrain/atmosphere seams across adjacent differing kingdoms using `top_kingdom_id`, `bottom_kingdom_id`, `top_seam_color`, and `bottom_seam_color` (`72px` crossfade window).
   - `map_trail_path.gdshader` decodes dual-kingdom trail encoding (`(ka*4 + kb + 0.5)/16.0` in `COLOR.r` and crossfade `COLOR.a`) so winding paths smoothly transition between coral sand, molten basalt stone, icy crystal, and golden heaven paving.

3. **Three-Star Move-Efficiency Rating & Persistence (`scripts/core/star_rating.gd`, `scripts/core/merge_rule_engine.gd`, `scripts/services/save_manager.gd`, `scripts/services/game_manager.gd`)**
   - Added `StarRating` (`get_min_required_moves`, `get_thresholds`, `calculate_stars`, `evaluate_board_win`, `get_rating_headline`) computing ratings from `Spare Move Allowance = initial_moves - min_required_moves` (`>= 60%` remaining -> 3★ `"Perfect Victory!"`, `>= 25%` -> 2★ `"Great Job!"`, `< 25%` -> 1★ `"Level Completed!"`; 0-spare unrevived optimal clears earn 3★).
   - `MergeRuleEngine` tracks `"initial_moves"`, `"moves_from_revive"`, and `"min_required_moves"` across `new_board`, `revive_add_moves`, and `_copy_board`, preventing Out-of-Moves revives from inflating star ratings while keeping Link/Lightbulb/Compass free of move penalties.
   - `SaveManager` persists `level_stars` (conservatively migrating legacy completed levels once to `1` star) and `map_state.pending_celebration`; `GameManager` tracks best star records (`get_total_stars`, `get_max_stars() == 7050`, `get_territory_star_progress`, `get_kingdom_star_progress`) and keeps replay frontier position and one-time rewards safe.

4. **Victory Modal Stars, Auto-Map Return & Celebration Choreography (`cohere/tools/bake_star_icons.gd`, `assets/textures/icon_star_*.png`, `scripts/main.gd`, `scripts/ui/modals.gd`, `scripts/ui/map_level_node.gd`, `scripts/ui/kingdom_trail_view.gd`)**
   - Generated `256x256` RGBA sculpted 3D faceted golden and empty socket star textures (`icon_star_gold.png`, `icon_star_empty.png`) via OpenGL 3.3 shader baking (`bake_star_icons.gd`) while `image-generator` was rate-limited (`HTTP 429`).
   - Added animated 3D star reveal (`VictoryStarRow`), moves remaining, and replay improvement callouts in `Modals`, automatic Victory -> Adventure Map return (`Main.continue_after_win` -> `show_kingdom_trail`), miniature bottom-rim 3D stars on completed pedestals (`MapLevelNode`), completed-node celebration + star reveal + territory transition banner + species-matched Cubic Bezier mascot travel with camera follow and interaction skip in `KingdomTrailView`.

---

## 2. Automated Verification Results (Desktop Headless & OpenGL 3.3)

All `13` targeted verification scripts ran after the final code edit with **0 failures**:

| Suite | Command / Script | Result |
|---|---|---|
| Shader Compilation | `res://tests/compile_shaders.gd` (OpenGL 3.3) | `SHADERS_COMPILED count=13 failed=0` (`exit=0`) |
| Smoke Boot | `res://tests/smoke.gd` (OpenGL 3.3) | `SMOKE_OK` (`exit=0`) |
| Mixed Map & Star System | `res://tests/test_mixed_map_and_stars.gd` | `MIXED_STAR_TESTS passed=135 failed=0` (`exit=0`) |
| Adventure Map Partition & Safety | `res://tests/test_adventure_map.gd` | `ADVENTURE_MAP_TESTS passed=2486 failed=0` (`exit=0`) |
| UI Responsive Layout | `res://tests/test_ui_layout.gd` | `UI_LAYOUT_SUMMARY viewports=8 failed=0` (`exit=0`) |
| Persistence & Migration | `res://tests/test_persistence.gd` | `PERSIST_TESTS passed=17 failed=0` (`exit=0`) |
| Performance Budget | `res://tests/test_performance.gd` | `load_ms=410.002 avg_ms=0.837 p95_ms=2.000 p99_ms=2.177 max_ms=2.720 orphan_delta=0` (`exit=0`) |
| Category Chain Lock | `res://tests/test_chain_lock.gd` | `CHAIN_LOCK_TESTS passed=57 failed=0` (`exit=0`) |
| Elemental Animal Rescue | `res://tests/test_elemental_animal_rescue.gd` | `RESCUE_TESTS passed=54 failed=0` (`exit=0`) |
| Elemental Kingdoms | `res://tests/test_elemental_kingdoms.gd` | `ELEMENTAL_TESTS passed=185 failed=0` (`exit=0`) |
| Merge Rules | `res://tests/test_rules.gd` | `RULES_TESTS passed=40 failed=0` (`exit=0`) |
| 2,350-Level Solver | `res://tests/test_solver.gd` | `SOLVER_SUMMARY total=2350 failed=0` (`exit=0`) |
| Audio & Physics Drag | `res://tests/test_audio_and_drag.gd` | `AUDIO_DRAG_TESTS passed=581 failed=0` (`exit=0`) |

---

## 3. Visual & Video Evidence

Captured via OpenGL 3.3 (`cohere/tools/qa_mixed_map_and_stars.gd`):
- Contact Sheet: `reports/mixed_kingdom_map_and_star_progression/mixed_map_stars_contact_sheet.png`
- Individual Renders (`screens/`):
  - `01_mixed_map_ocean_to_fire.png`
  - `02_mixed_map_fire_to_ice.png`
  - `03_mixed_map_ice_to_heaven.png`
  - `04_victory_1star.png`, `05_victory_2star.png`, `06_victory_3star_replay_upgrade.png`
  - `07_map_node_celebration_and_travel.png`, `08_map_arrived_fire_ember_valley.png`
  - `09_phone_390x844.png`, `10_tablet_800x1280.png`
- Movie Maker Showcase: `reports/mixed_kingdom_map_and_star_progression/mixed_map_stars_showcase.mp4` (`481` frames @ `30 FPS`, `00:00:16:01`, CPU `1.67 ms/frame`, GPU `3.36 ms/frame`).

Visual inspection confirmed crisp `18px/22px` map pedestal stars alongside checkmarks without overlap, `62px/76px` sculpted golden stars and replay upgrade labels on Victory modals, organic wavy kingdom seam blends (`Ocean -> Fire -> Ice -> Heaven`), live `"Coral Lagoon Complete! ★ 30/30 / Entering Fire • Ember Valley"` transition banner, mascot travel, and clean Phone (`390x844`) & Tablet (`800x1280`) framing.

---

## 4. Remaining Limitations

- Verification ran on Windows desktop OpenGL 3.3; physical Android touch & thermal run remains unexecuted in this session.
- `image-generator` returned `HTTP 429`; 3D star UI icons were baked via OpenGL shader (`bake_star_icons.gd`), and the previously deferred `2` Ice + `8` Heaven dedicated isometric pathway maps noted in `MASTER_PENDING_TASKS.md` remain unchanged.
