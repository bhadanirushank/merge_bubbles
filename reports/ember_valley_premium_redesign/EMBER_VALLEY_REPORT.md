# Ember Valley (`fire_ember_valley`) — Premium Redesign Report

## Summary
- **Scope:** Redesigned ONLY **`fire_ember_valley`** (Fire Kingdom, unlock level `120`) to match Ocean Kingdom (`ocean_coral_lagoon`) environmental immersion, depth, lighting, and animated atmosphere while leaving all 29 other themes, mascot logic, physics, and 2,350 levels intact.
- **Artwork & Textures:**
  - `cohere/assets/textures/themes/fire_ember_valley.png` (`1080x1920` optimized 9:16 painted volcanic basalt canyon with tiered molten waterfalls, cooling crust magma pools, rock fissures, caldera light shafts, and calm dark center corridor).
  - `cohere/assets/textures/themes/previews/fire_ember_valley.png` (`200x310` Gallery preview card texture).
  - `cohere/assets/textures/themes/ember_valley_masks/ember_lava_mask.png` (`540x960` lossless pixel-aligned RGB mask: `R` waterfall cascades, `G` molten pools/fissures, `B` warm rock bounce illumination).
  - Protected against accidental overwrite in `cohere/tools/bake_fire_kingdom_art.gd`.

## Environmental Animation & Readability
- **`cohere/shaders/ember_valley_env.gdshader`:** Single-pass GL Compatibility fragment shader layering downward waterfall streaks & ledge impact glow, drifting cooling magma crust & incandescent channels, out-of-phase rock fissure pulsing, localized heat distortion over edge cascades/pools only, 7 FBM licking edge flames, gently pulsing upper caldera rays, edge smoke plumes, and a calm dark gameplay center scrim.
- **`cohere/scripts/ui/ember_valley_env.gd` (`EmberValleyEnv`):** Lazy-loads textures strictly while `fire_ember_valley` is active, switches dim levels cleanly (`"home"` vs `"game"`), renders `26` rising glowing cinders/sparks along cliffs and pools (`_EmberSparksOverlay`), suspends processing on pause/focus-out, and releases textures cleanly when leaving Ember Valley.
- **`cohere/shaders/glass_bubble.gdshader` & `cohere/scripts/game/bubble_entity.gd`:** Added theme-scoped `ember_boost` uniform (`0.0` default on all other themes; `1.0` on `fire_ember_valley`) to deepen Fire bubble core legibility against bright magma edges.

## Verification & Visual Evidence
- **Visual Captures (`reports/ember_valley_premium_redesign/`):**
  - `ember_vs_coral_side_by_side.png` — Home & Level 5 side-by-side comparison against `Coral Lagoon`.
  - `ember_showcase_sheet.png` — Clean animated env, Home screen, Gameplay Level 5, and Gallery card preview.
  - `ember_lava_closeup.png` — Native close-up animation strips across `2.6s` (`EMBER_ANIM_DELTA_AVG=1.34`).
  - `ember_valley_17s_animation.mp4` (`17.40s`, `522` frames @ `30 FPS`, GPU avg `2.52 ms/frame`, CPU avg `1.67 ms/frame` via Movie Maker, inspected at `2s`, `8.5s`, `14.5s`).
- **Automated Suites (`11/11` passed):**
  - `compile_shaders.gd`: `SHADERS_COMPILED count=4 failed=0`
  - `smoke.gd`: `SMOKE_OK`
  - `test_ember_valley.gd`: `passed=22 failed=0`
  - `test_elemental_kingdoms.gd`: `passed=185 failed=0`
  - `test_ocean_mascots.gd`: `passed=112 failed=0`
  - `test_gallery_settings_languages.gd`: `passed=156 failed=0`
  - `test_premium_ui.gd`: `passed=24 failed=0`
  - `test_ui_layout.gd`: `viewports=8 failed=0`
  - `test_rules.gd`: `passed=40 failed=0`
  - `test_persistence.gd`: `passed=17 failed=0`
  - `test_performance.gd`: `load_ms=303.190 bubbles=8 avg_ms=0.228 p95_ms=0.524 p99_ms=0.673 max_ms=1.214 orphan_delta=0` (`PERF_OK`)

## Remaining Scope
- Remaining 7 Fire Kingdom themes (`fire_molten_caverns` through `fire_eternal_sun`) are intentionally preserved unchanged pending user approval of Ember Valley.
