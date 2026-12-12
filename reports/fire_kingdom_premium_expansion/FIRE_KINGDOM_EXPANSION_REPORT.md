# Fire Kingdom Expansion — Seven Animated Environments Report

## Summary
- **Scope:** Redesigned all 7 remaining Fire Kingdom themes using stylized 3D painterly portrait (`9:16`) artwork, pixel-accurate RGB effect masks, biome-specific shaders, and distinct animated particles while keeping approved `fire_ember_valley` and all Ocean/Ice/Heaven themes untouched.
- **Themes Upgraded (`ThemeCatalog` IDs, names & unlock milestones preserved):**
  1. `fire_molten_caverns` (*Molten Caverns*, Level `220`) — basalt stalactite treasure cavern, glowing amber faceted crystals pulsing softly, molten cascades, floor magma convection pools, and rising sparks.
  2. `fire_crimson_dunes` (*Crimson Dunes*, Level `350`) — open crimson-copper volcanic sunset desert, sculpted sandstone arches, wind-swept sand sheen, subtle desert mirage haze, molten rock veins, and horizontal wind-blown dust/sparks.
  3. `fire_phoenix_temple` (*Phoenix Temple*, Level `520`) — antique-gold & ivory colonnades with carved phoenix reliefs, flickering side brazier flames, surging ritual floor energy channels, amber god-rays, and floating golden phoenix feathers.
  4. `fire_obsidian_fortress` (*Obsidian Fortress*, Level `740`) — dark obsidian bastion spires, flickering amber arched windows/torches, gargoyle lava spouts, swirling lava moat, drifting top ash clouds, and rising sparks.
  5. `fire_blazing_forest` (*Blazing Forest*, Level `1000`) — enchanted warm autumn/fire forest glade with living canopy breeze sway, breathing glowing flowers & spirit bark veins, gentle liquid-amber brooks, slanted golden sunbeams, and drifting leaves/fireflies.
  6. `fire_dragon_summit` (*Dragon's Summit*, Level `1350`) — high-altitude basalt peaks & dragon cliff reliefs under a rotating annular solar eclipse corona, drifting gorge mist, and stepped lava cascades.
  7. `fire_eternal_sun` (*Eternal Sun*, Level `1850`) — radiant celestial zenith sun orb + rose-gold clouds over floating sanctuary islands pouring liquid-gold waterfalls, crowned by drifting solar star motes & sparkles.

## Architecture & Mobile Optimization
- **Runtime Assets:** `cohere/assets/textures/themes/<id>.png` (`1080x1920`), `cohere/assets/textures/themes/previews/<id>.png` (`200x310`), and lossless pixel-aligned effect masks `cohere/assets/textures/themes/fire_masks/<id>_mask.png` (`540x960`).
- **Unified Multi-Biome Controller & Shader:** `FireKingdomEnv` ([fire_kingdom_env.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/ui/fire_kingdom_env.gd)) + [fire_kingdom_env.gdshader](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/shaders/fire_kingdom_env.gdshader) wired in [main.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/main.gd) alongside (and mutually exclusive with) `EmberValleyEnv`. Only active theme textures stay in memory; switching out or pausing stops processing and releases texture references (`2` texture samples per fragment, `PARTICLE_BUDGET = 24`).
- **Legacy Overwrite Guard:** [bake_fire_kingdom_art.gd](file:///d:/antigravity%20workspace/game/merge_bubbles/cohere/tools/bake_fire_kingdom_art.gd) exits with `SKIP_LEGACY_SVG` unless `FORCE_LEGACY_SVG=1` is explicitly supplied.

## Visual Evidence & Test Results
- **Visual Captures (`reports/fire_kingdom_premium_expansion/`):**
  - `fire_8_themes_comparison_sheet.png` — Side-by-side 8-column × 2-row comparison (Home + Gameplay L5) including preserved Ember Valley.
  - `fire_gallery_updated.png` — Fire Kingdom Gallery showing all 8 custom cards.
  - `fire_7_masks_sheet.png` & `screens/01_* .. 08_*` — Individual Home and Level 5 Gameplay screenshots (`anim_delta = 10.68..14.16`).
  - `fire_kingdom_7_themes_21s.mp4` (`21.13s`, `634` frames @ `30 FPS`, CPU avg `1.28 ms/frame`, GPU avg `2.27 ms/frame` via Movie Maker).
- **Automated Verification (`12/12` suites passed):**
  - `compile_shaders.gd`: `SHADERS_COMPILED count=5 failed=0`
  - `smoke.gd`: `SMOKE_OK`
  - `test_fire_kingdom_expansion.gd`: `passed=92 failed=0`
  - `test_ember_valley.gd`: `passed=22 failed=0`
  - `test_elemental_kingdoms.gd`: `passed=185 failed=0`
  - `test_ocean_mascots.gd`: `passed=112 failed=0`
  - `test_gallery_settings_languages.gd`: `passed=156 failed=0`
  - `test_premium_ui.gd`: `passed=24 failed=0`
  - `test_ui_layout.gd`: `viewports=8 failed=0`
  - `test_rules.gd`: `passed=40 failed=0`
  - `test_persistence.gd`: `passed=17 failed=0`
  - `test_performance.gd`: `load_ms=283.860 bubbles=8 avg_ms=0.214 p95_ms=0.485 p99_ms=0.578 max_ms=0.876 orphan_delta=0` (`PERF_OK`)
