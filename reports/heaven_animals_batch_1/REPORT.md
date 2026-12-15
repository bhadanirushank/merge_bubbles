# Heaven Kingdom — First 4 Heaven Animals (`reports/heaven_animals_batch_1/`)

**Date:** 2026-12-15  
**Scope:** Generation, alpha extraction, OpenGL 3.3 pose variant baking, shader/kinematic animation wiring, UI/Map/Rescue integration, and regression verification for Batch 1 of Heaven Kingdom mascots (`Cloud Garden`, `Golden Gates`, `Floating Paradise`, `Celestial Lotus`).

---

## 1. Mascots & Theme Assignments

| Theme ID | Theme Name | Unlock | Mascot ID | Name | Species Index | Animation Profile |
|---|---|---:|---|---|---:|---|
| `heaven_cloud_garden` | Cloud Garden | 180 | `mascot_heaven_bunny` | Angel Bunny | 22 | `bunny_halo_wings` |
| `heaven_golden_gates` | Golden Gates | 300 | `mascot_heaven_pegasus` | Baby Pegasus | 23 | `pegasus_wings_mane` |
| `heaven_floating_paradise` | Floating Paradise | 460 | `mascot_heaven_unicorn` | Celestial Unicorn | 24 | `unicorn_horn_rainbow` |
| `heaven_celestial_lotus` | Celestial Lotus | 660 | `mascot_heaven_swan` | Divine Swan | 25 | `swan_feathers_lotus` |

- Remaining 4 Heaven themes (`heaven_moon_palace`, `heaven_rainbow_sanctuary`, `heaven_divine_sanctuary`, `heaven_eternal_paradise`) continue to resolve safely (`mascot_heaven_bunny` same-kingdom fallback in Animal Rescue via `MascotCatalog.get_rescue_mascot_id_for_theme`, `DEFAULT_MASCOT_ID` elsewhere) until Batch 2 is requested.

---

## 2. Asset Pipeline & Runtime Files

- **Original 3D Source Renders (`reports/heaven_animals_batch_1/raw/`):**
  - `mascot_heaven_bunny_raw.jpg`, `mascot_heaven_pegasus_raw.jpg`, `mascot_heaven_unicorn_raw.jpg`, `mascot_heaven_swan_raw.jpg` generated via `image-generator`.
- **Runtime Transparent RGBA Assets (`cohere/assets/textures/mascots/`):**
  - Per-mascot `512x512` `_home.png`, `_win.png`, `_sad.png`, `_splash.png`, and `128x128` `_portrait.png` (`20` `.png` files total + `.import`).
  - Zero-fringe edge-connected flood-fill alpha extraction with top crown/halo inner cutout preservation, white boundary defringing, and OpenGL 3.3 pose variant baking via `cohere/tools/bake_heaven_mascot_variants.gd`.
- **Catalog, Shader & UI Wiring:**
  - `cohere/scripts/core/mascot_catalog.gd`: Added `species_index` `22..25` with measured iris/pupil coordinates (`eye_l`, `eye_r`, `eye_rad`) and pearl/cream lid colors.
  - `cohere/scripts/core/theme_catalog.gd`: Bound `mascot_id` on all 4 Batch 1 Heaven themes.
  - `cohere/shaders/mascot_character.gdshader`: Added species motion and glow pulses for `species_id` `22..25` (bunny halo/ear/wing flutter & golden halo radiance, pegasus wing flap & golden mane sheen, unicorn rainbow mane/tail flow & horn glow pulse, swan wing glide & rose-gold lotus glow).
  - `cohere/scripts/ui/mascot_display.gd`: Added species idle/celebration kinematics (`angel_bunny`, `baby_pegasus`, `celestial_unicorn`, `divine_swan`) and 4-point celestial sparkle glints on Heaven tap/celebration bursts.
  - `cohere/scripts/ui/kingdom_trail_view.gd`: Added hopping/winged aerial trail travel gaits matching Heaven species.
  - `cohere/tests/test_heaven_mascots.gd`, `cohere/tests/test_fire_mascots.gd`, `cohere/tests/test_ice_mascots.gd`.

---

## 3. Verification Results (Run After All Final Edits)

- **15-Suite Regression Sweep (`HEAVEN_REGRESSION TOTAL=15 FAILED=0 []`):**
  - `compile_shaders.gd`: `SHADERS_COMPILED count=15 failed=0`
  - `smoke.gd`: `SMOKE_OK`
  - `test_heaven_mascots.gd`: `HEAVEN_MASCOTS_TEST_SUMMARY passed=97 failed=0`
  - `test_fire_mascots.gd`: `FIRE_MASCOTS_TEST_SUMMARY passed=97 failed=0`
  - `test_ice_mascots.gd`: `ICE_MASCOTS_TEST_SUMMARY passed=105 failed=0`
  - `test_ocean_mascots.gd`: `OCEAN_MASCOT_TESTS passed=112 failed=0 | OCEAN_MASCOTS_OK`
  - `test_elemental_animal_rescue.gd`: `RESCUE_TESTS passed=54 failed=0`
  - `test_elemental_kingdoms.gd`: `ELEMENTAL_TESTS passed=185 failed=0 | ELEMENTAL_OK`
  - `test_adventure_map.gd`: `ADVENTURE_MAP_TESTS passed=2486 failed=0`
  - `test_mixed_map_and_stars.gd`: `MIXED_STAR_TESTS passed=135 failed=0`
  - `test_gallery_settings_languages.gd`: `GAL_SET_LANG_TESTS passed=156 failed=0 | GAL_SET_LANG_OK`
  - `test_ui_layout.gd`: `UI_LAYOUT_SUMMARY viewports=8 failed=0 | UI_LAYOUT_OK`
  - `test_premium_ui.gd`: `PREMIUM_UI_TESTS passed=24 failed=0 | PREMIUM_UI_OK`
  - `test_persistence.gd`: `PERSIST_TESTS passed=17 failed=0 | PERSIST_OK`
  - `test_performance.gd`: `PERF_SUMMARY load_ms=439.988 bubbles=12 avg_ms=0.796 p95_ms=1.979 p99_ms=2.213 max_ms=2.517 orphan_delta=0 | PERF_OK`

---

## 4. Visual Evidence (`reports/heaven_animals_batch_1/`)

- `matte_check_on_heaven.png` — Alpha matte verification of all 4 Heaven renders over Heaven sky (`#4A3D6E`).
- `heaven_mascots_5_poses_sheet.png` — `4x5` matrix showing `idle`, `win`, `sad`, `sleep`, and `portrait` across all 4 species.
- `heaven_mascots_4_home_sheet.png` — Live Home stage captures (`Cloud Garden`, `Golden Gates`, `Floating Paradise`, `Celestial Lotus`).
- `heaven_mascots_integrations_sheet.png` — Live OpenGL 3.3 Win modal, Fail modal, Splash sleep view, Heaven Gallery cameos, Animal Rescue board, and Adventure Map Shrine.
- `heaven_mascots_showcase.mp4` — `540x960`, `30 FPS`, `17.93s` (`h264`) Movie Maker showcase (local verification capture; excluded from git).
