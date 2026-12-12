# Fire Kingdom Animal Mascots — Status & Implementation Report

## Summary
- **Implemented (3/8 Styled 3D Mascots Complete & Integrated):**
  1. **Ember Valley (Lvl 120) — `mascot_fire_dragon` (*Baby Fire Dragon*):** Sculpted 3D dragon with golden horns, open amber wings, tiny talons, creamy belly scales, and glowing flame tail; independent L/R wing-flapping, tail/flame sway, flame-tip luminescence, muzzle reaction sparkle, and flutter-bob idle (`dragon_wings_tail`).
  2. **Molten Caverns (Lvl 220) — `mascot_fire_magma_turtle` (*Magma Turtle*):** Distinct volcanic tortoise silhouette with rough basalt dome, molten lava fissures, and apricot-orange legs; independent leg paddling, curious head nod, small tail wag, and breathing glowing shell fissures (`magma_shell_legs`).
  3. **Crimson Dunes (Lvl 350) — `mascot_fire_salamander` (*Fire Salamander*):** Stylized 3D golden-orange salamander with coral-crimson gill frills, spotted flanks, and long curled tail; independent feathery gill fluttering, sinuous tail sway, and bioluminescent spot pulsing (`salamander_frills_tail`).
- **Quota Block (5/8 Remaining):**
  - `mascot_fire_phoenix` (Phoenix Temple), `mascot_fire_obsidian_wolf` (Obsidian Fortress), `mascot_fire_fox` (Blazing Forest), `mascot_fire_flame_lion` (Dragon's Summit), and `mascot_fire_solar_bird` (Eternal Sun) could not be generated because the `image-generator` model hit **`RESOURCE_EXHAUSTED` (HTTP 429; capacity resets after ~4h24m from `2026-12-12T11:11Z`)**.
  - Per workspace rules and user directive, no flat vectors or low-quality geometric placeholders were substituted; those 5 themes temporarily retain safe `mascot_ocean_octopus` (`DEFAULT_MASCOT_ID`) fallback until quota resets.

## Technical Integration
- **`cohere/scripts/core/mascot_catalog.gd` & `theme_catalog.gd`:** Added all 3 Fire entries (`species_index = 6, 7, 8`) with `512x512` `idle`, `win`, `sad`, `sleep`, `128x128` `portrait`, eye blink geometry, and theme mappings (`9` total active mascots: `6` Ocean + `3` Fire).
- **`cohere/shaders/mascot_character.gdshader` & `cohere/scripts/ui/mascot_display.gd`:** Added per-species secondary UV motion (`species_id = 6..8`), emission pulsing, blinking lids, and idle/tap reaction kinematics across Home, Splash, Gallery cameos, Win, and Failed modals.
- **`cohere/tools/bake_fire_mascot_variants.gd` & `reports/fire_kingdom_mascots/matte_fire_mascots.ps1`:** Clean border matte extraction (zero dark-teal fringes) + warm golden-crown `win`, tearful `sad`, and warm amber-dome `splash` pose baking.

## Verification & Visual Evidence
- **Visual Captures (`reports/fire_kingdom_mascots/`):**
  - `fire_mascots_3_home_sheet.png` — Home screen comparison for Ember Valley, Molten Caverns, and Crimson Dunes.
  - `fire_mascots_poses_sheet.png` — All 5 poses (`idle`, `win`, `sad`, `sleep`, `portrait`) across all 3 implemented Fire mascots.
  - `fire_mascots_modals_and_splash.png` — Gallery portrait badges, Victory modal (`WinMascotDisplay`), and Failed modal (`FailedMascotDisplay`).
  - `fire_3_matte_eye_check.png` — Verified matte silhouettes & eyelid reticles.
  - `fire_mascots_33s_showcase.mp4` (`33.33s`, `1000` frames @ `30 FPS`, CPU avg `1.42 ms/frame`, GPU avg `2.36 ms/frame` via Movie Maker; >10.5s idle/blink/tap per mascot + live theme switching).
- **Automated Suites (`13/13` passed):**
  - `compile_shaders.gd`: `SHADERS_COMPILED count=5 failed=0`
  - `smoke.gd`: `SMOKE_OK`
  - `test_fire_mascots.gd`: `passed=51 failed=0`
  - `test_ocean_mascots.gd`: `passed=112 failed=0`
  - `test_fire_kingdom_expansion.gd`: `passed=92 failed=0`
  - `test_ember_valley.gd`: `passed=22 failed=0`
  - `test_elemental_kingdoms.gd`: `passed=185 failed=0`
  - `test_gallery_settings_languages.gd`: `passed=156 failed=0`
  - `test_premium_ui.gd`: `passed=24 failed=0`
  - `test_ui_layout.gd`: `viewports=8 failed=0`
  - `test_rules.gd`: `passed=40 failed=0`
  - `test_persistence.gd`: `passed=17 failed=0`
  - `test_performance.gd`: `load_ms=280.719 bubbles=8 avg_ms=0.212 p95_ms=0.474 p99_ms=0.565 max_ms=0.595 orphan_delta=0` (`PERF_OK`)
