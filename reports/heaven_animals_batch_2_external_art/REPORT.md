# Heaven Kingdom Batch 2 Animals — External Art Integration Report

**Date:** 2026-12-15  
**Project:** `D:\antigravity workspace\game\merge_bubbles\cohere`  
**Engine:** Godot v4.7.2.stable (`gl_compatibility`, OpenGL 3.3 NVIDIA GeForce GTX 1650)

---

## 1. Mascot & Theme Assignments (Batch 2 — Complete `8/8` Heaven / `30/30` Total)

| Theme ID | Display Title | Unlock Level | Mascot ID | Species Name | `species_index` |
|---|---|---:|---|---|---:|
| `heaven_moon_palace` | Moon Palace | 910 | `mascot_heaven_moonlight_kitten` | Moonlight Kitten | 26 |
| `heaven_rainbow_sanctuary` | Rainbow Sanctuary | 1220 | `mascot_heaven_rainbow_peacock` | Rainbow Peacock | 27 |
| `heaven_divine_sanctuary` | Divine Sanctuary | 1670 | `mascot_heaven_golden_deer` | Golden Deer | 28 |
| `heaven_eternal_paradise` | Eternal Paradise | 2300 | `mascot_heaven_celestial_griffin` | Celestial Griffin | 29 |

Complete verified mascot roster in `MascotCatalog`: **30 unique animals** (`Ocean: 6`, `Fire: 8`, `Ice: 8`, `Heaven: 8`).

---

## 2. Source Artwork & Asset Preparation Inventory

Original downloads in `C:\Users\rushank\Downloads` were preserved untouched and archived to `reports/heaven_animals_batch_2_external_art/raw/`:

| Supplied Download Filename | Archived Raw Copy (`2048x2048` RGBA) | Animal Verified | Note |
|---|---|---|---|
| `Gemini_Generated_Image_w7g99xw7g99xw7g9.png` | `raw/mascot_heaven_moonlight_kitten_src.png` (8,301,657 B) | Moonlight Kitten | Corner sparks + perimeter haze removed |
| `Gemini_Generated_Image_w7g99xw7g99xw7g9 (1).png` | `raw/mascot_heaven_rainbow_peacock_src.png` (8,831,935 B) | Rainbow Peacock | Dual-layer `_body.png` + `_fan.png` extracted |
| `Gemini_Generated_Image_w7g99xw7g99xw7g9 (2).png` | `raw/mascot_heaven_golden_deer_src.png` (7,283,678 B) | Golden Deer | On disk as `.png` (not `.webp`) |
| `Gemini_Generated_Image_w7g99xw7g99xw7g9 (3).png` | `raw/mascot_heaven_celestial_griffin_src.png` (8,881,701 B) | Celestial Griffin | Full wing & tail silhouette preserved |

### Processed Game-Ready Assets (`cohere/assets/textures/mascots/`)

All runtime assets use straight transparent alpha, zero dark/white perimeter fringes (verified on `#FFFFFF`, `#16161E`, and `#7660B2` in `matte_check_3_bgs.png`), and OpenGL 3.3 baked poses (`cohere/tools/bake_heaven_batch2_variants.gd`):

- **Moonlight Kitten (`mascot_heaven_moonlight_kitten_*`):**
  - `_home.png` (`512x512`, 342,542 B), `_win.png` (`512x512`, 241,165 B), `_sad.png` (`512x512`, 203,706 B), `_splash.png` (`512x512`, 187,669 B), `_portrait.png` (`128x128`, 25,202 B), `_mask.png` (`256x256`, 2,805 B)
  - Eye UVs: `eye_l=(0.319, 0.352)`, `eye_r=(0.456, 0.365)`, `eye_rad=0.068`, `lid_color=#DBE0EA`
- **Rainbow Peacock (`mascot_heaven_rainbow_peacock_*`):**
  - `_home.png` (`512x512`, 385,284 B), `_body.png` (`512x512`, 124,288 B), `_fan.png` (`512x512`, 273,389 B), `_win.png` (`512x512`, 291,396 B), `_sad.png` (`512x512`, 257,205 B), `_splash.png` (`512x512`, 205,293 B), `_portrait.png` (`128x128`, 26,990 B), `_mask.png` (`256x256`, 18,509 B)
  - Eye UVs: `eye_l=(0.299, 0.389)`, `eye_r=(0.427, 0.392)`, `eye_rad=0.052`, `lid_color=#F5EFE6`
- **Golden Deer (`mascot_heaven_golden_deer_*`):**
  - `_home.png` (`512x512`, 179,517 B), `_win.png` (`512x512`, 159,998 B), `_sad.png` (`512x512`, 118,624 B), `_splash.png` (`512x512`, 148,436 B), `_portrait.png` (`128x128`, 14,310 B), `_mask.png` (`256x256`, 2,981 B)
  - Eye UVs: `eye_l=(0.354, 0.397)`, `eye_r=(0.494, 0.396)`, `eye_rad=0.055`, `lid_color=#F4EDE2`
- **Celestial Griffin (`mascot_heaven_celestial_griffin_*`):**
  - `_home.png` (`512x512`, 306,694 B), `_win.png` (`512x512`, 230,764 B), `_sad.png` (`512x512`, 194,581 B), `_splash.png` (`512x512`, 175,836 B), `_portrait.png` (`128x128`, 22,644 B), `_mask.png` (`256x256`, 4,001 B)
  - Eye UVs: `eye_l=(0.323, 0.302)`, `eye_r=(0.479, 0.312)`, `eye_rad=0.067`, `lid_color=#F5EFE8`

---

## 3. Runtime Animation & Screen Integration

- **`cohere/scripts/core/mascot_catalog.gd`:** Registered `species_index` `26..29` with localized `part_mask` paths and Rainbow Peacock dual-layer `body_layer` / `fan_layer` paths.
- **`cohere/scripts/core/theme_catalog.gd`:** Assigned `mascot_heaven_moonlight_kitten`, `mascot_heaven_rainbow_peacock`, `mascot_heaven_golden_deer`, and `mascot_heaven_celestial_griffin` while keeping unlock milestones `910`, `1220`, `1670`, and `2300` unchanged.
- **`cohere/shaders/mascot_character.gdshader`:** Added `part_mask` / `has_part_mask` localized deformation channels (`R` ears/crest/antlers/tufts, `G` wings/fan/paws/hooves, `B` tail) plus species `26..29` crescent moon glow, rainbow shimmer, golden antler constellation shimmer, and Griffin celestial feather illumination.
- **`cohere/scripts/ui/mascot_display.gd`:** Added behind-body `_fan_sprite` support on Rainbow Peacock (`get_active_child_sprite_count()` preserved at `1`), `part_mask` binding, species kinematics `26..29`, and pastel rainbow sparkle bursts for Peacock.
- **`cohere/scripts/ui/kingdom_trail_view.gd`:** Added species-specific Adventure Map gaits (`celestial_griffin` flight, `rainbow_peacock` strut dance, `moonlight_kitten` prowl, `golden_deer` graceful trot/leap).

---

## 4. Verification Summary

### Visual & Video Evidence
- **Matte & Eye Checks:** `matte_check_3_bgs.png`, `eye_crosshair_check.png`, `heaven_b2_5_poses_sheet.png`
- **Home & Integration Contact Sheets (`qa_heaven_batch2.gd` / `--rendering-driver opengl3`):**
  - `heaven_b2_4_home_sheet.png` (Batch 2 Home showcase)
  - `heaven_all_8_home_sheet.png` (Complete `8/8` Heaven Home showcase)
  - `heaven_b2_integrations_sheet.png` (Perfect Victory Griffin, Fail Deer, Splash Kitten, Heaven 8/8 Theme Gallery, Level 31 Rescue Peacock, Heaven Trail Griffin)
  - Individual screens under `screens/01_*.png` .. `screens/14_*.png`
- **Movie Maker Showcase:** `heaven_b2_showcase.mp4` (`540x960`, `30 FPS`, `17.93s`, `H.264`, `3,337,881 B`; CPU avg `0.93 ms/frame`, GPU avg `2.18 ms/frame`, recorded at `121%` real-time speed via `tools/capture_heaven_batch2_movies.gd`). Representative extracted keyframes (`t=2s` Moonlight Kitten Home, `t=16s` Celestial Griffin Victory) visually inspected and temporary frame files deleted.

### Automated Test Results (`16 / 16` Passed, `0` Failed)

| Suite | Result |
|---|---|
| `tests/compile_shaders.gd` | `SHADERS_COMPILED count=15 failed=0` |
| `tests/smoke.gd` | `SMOKE_OK` |
| `tests/test_heaven_mascots.gd` | `passed=97 failed=0` |
| `tests/test_heaven_mascots_batch2.gd` | `passed=161 failed=0` |
| `tests/test_fire_mascots.gd` | `passed=97 failed=0` |
| `tests/test_ice_mascots.gd` | `passed=105 failed=0` |
| `tests/test_ocean_mascots.gd` | `passed=112 failed=0` (`OCEAN_MASCOTS_OK`) |
| `tests/test_elemental_animal_rescue.gd` | `passed=54 failed=0` |
| `tests/test_elemental_kingdoms.gd` | `passed=185 failed=0` (`ELEMENTAL_OK`) |
| `tests/test_adventure_map.gd` | `passed=2486 failed=0` |
| `tests/test_mixed_map_and_stars.gd` | `passed=135 failed=0` |
| `tests/test_gallery_settings_languages.gd` | `passed=156 failed=0` (`GAL_SET_LANG_OK`) |
| `tests/test_ui_layout.gd` | `viewports=8 failed=0` (`UI_LAYOUT_OK`) |
| `tests/test_premium_ui.gd` | `passed=24 failed=0` (`PREMIUM_UI_OK`) |
| `tests/test_persistence.gd` | `passed=17 failed=0` (`PERSIST_OK`) |
| `tests/test_performance.gd` | `load_ms=432.469 avg_ms=0.778 p95_ms=1.936 p99_ms=2.133 max_ms=2.586 orphan_delta=0` (`PERF_OK`) |
