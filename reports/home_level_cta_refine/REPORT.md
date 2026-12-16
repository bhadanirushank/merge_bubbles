# Home Screen Level CTA Upgrade & Explorer Hub / Leaderboard Removal — Verification Report

## 1. Summary of Changes
- **Upgraded Only the Main Play / Level Button (`PlayLevelButton` in `cohere/scripts/ui/home_view.gd`, `cohere/shaders/home_chrome_ui.gdshader` `mode=4`, `cohere/tools/bake_home_crest_icons.gd`):**
  - Added bespoke `mode=4` Royal 3D Emerald-Teal Plinth shader (`PlayButtonJewelPlinth`): thick extruded dark teal-emerald plinth lip, double-beveled burnished gold fantasy frame with top specular rim, side diamond crystal studs, rich multi-stop emerald dome gradient with candy-glass highlight, animated diagonal starlight sheen, corner sparkle, and soft ground shadow.
  - Upgraded `ui_play_chevron.png` (`256x256`) to a domed ivory-pearl & burnished gold Play jewel emblem cleanly centered beside bold outlined `"Level N"` typography.
  - Wired tactile press/release juice (`_attach_play_button_juice` + `_play_pressed_down` guard): smooth vertical squash (`0.955 x 0.925`), `press_depth` plinth sink (`0.0 -> 1.0`), `press_glow` highlight flash, audio/haptics, and `TRANS_BACK` overshoot rebound returning to exact `Vector2.ONE`.
- **Clean Removal of Leaderboard & Explorer Hub from Home (`cohere/scripts/ui/home_view.gd`, `cohere/scripts/main.gd`):**
  - Removed `ProfileButton` (`Explorer Hub`) from Top Bar and `LeaderboardButton` from Bottom Utility Dock along with their signal connections in `main.gd`.
  - Preserved exact visuals and artwork of `HeartsPillButton`, `CoinsPillButton`, `HomeSettingsButton`, `GalleryButton`, `AdventureMapButton`, `HeroMascotDisplay`, 3 ambient orbs, and all 4 kingdom backgrounds.
  - Rebalanced Top Bar (`Hearts` & `Coins` centered symmetrically in available header space next to `Settings`) and Bottom Dock (`Gallery` & `Map` centered cleanly beneath `PlayLevelButton`).

## 2. Visual Evidence
- Before vs After: `reports/home_level_cta_refine/home_before_vs_after_sheet.png`
- All 4 Kingdoms (Level 13): `reports/home_level_cta_refine/home_4kingdoms_v2_sheet.png`
- Responsive (`390x844`, `540x960`, `800x1280`): `reports/home_level_cta_refine/home_responsive_v2_sheet.png`
- Movie Maker Showcase (`30 FPS`, `246` frames, `8.2s`, `1.42 ms/frame` CPU / `1.24 ms/frame` GPU): `reports/home_level_cta_refine/home_level_cta_showcase.mp4` and `video_press_frames_check.png`

## 3. Observed Regression Results (`11 / 11` Passed, `0` Failures)
- `compile_shaders.gd`: `SHADERS_COMPILED count=17 failed=0`
- `smoke.gd`: `SMOKE_OK`
- `test_home_redesign.gd`: `passed=112 failed=0`
- `test_ui_layout.gd`: `viewports=8 failed=0` (`UI_LAYOUT_OK`)
- `test_premium_ui.gd`: `passed=25 failed=0` (`PREMIUM_UI_OK`)
- `test_gallery_settings_languages.gd`: `passed=156 failed=0`
- `test_adventure_map.gd`: `passed=2486 failed=0`
- `test_free_drag_physics.gd`: `passed=330 failed=0`
- `test_ocean_mascots.gd`: `passed=112 failed=0`
- `test_persistence.gd`: `passed=17 failed=0`
- `test_performance.gd`: `load_ms=699.137 avg_ms=0.726 p95_ms=1.573 p99_ms=2.278 max_ms=2.827 orphan_delta=0`
