# Ocean Kingdom UI Redesign Report (`UI_REDESIGN_REPORT.md`)

## 1. Centralized Ocean Kingdom UITheme (`cohere/scripts/ui/ui_theme.gd`)
Rebuilt the centralized 9-slice style and typography token table around the locked Ocean Kingdom palette without altering button geometry, safe-area margins, focus navigation, or kinetic scroll handling:
- **`OceanModal` Panels (`make_modal_panel_style`, `make_tray_style`, `make_recessed_purple_tray_style`):** Upper sunlit Ocean Teal `#0E7C94` fading into `#095974` and `#063752`, bordered by Aqua Glass `#54E3DA` inner rim and Pearl Gold `#FFE0A3` outer accent.
- **Button Hierarchy (`style_button`):**
  - `framed_green` / `green` (Play Level, Retry, Support, Claim Reward): Sea-emerald `#17D488`–`#4CF6B3` face with Pearl Gold `#FFE0A3` outer frame on `framed_green`.
  - `gold` (Claim Coins, Spin): Warm Pearl Gold `#FFC857`–`#FFE79E` with `#042438` deep ocean ink.
  - `coral` (Quit): Warm Coral Pink `#FF6A73`–`#FF9EA3` (`#AD2336` lip).
  - `blue` (Languages, Privacy, Terms, Copy User-Id): Clear ocean sky-aqua `#23B5DF`–`#62E3FC`.
  - `light_circle` / `lavender` / `pill` / `squircle_unlocked`: Pearl White `#E9FFF8` surfaces with Deep Ocean `#064B63` glyph/icon ink (`icon_music`, `icon_sfx`, `icon_haptics`, `icon_gear`, `icon_close`, `icon_palette`).

## 2. Transformed Screens & Modals
- **Splash & Loading (`cohere/scripts/ui/splash_view.gd`):** Deep-ocean caustic light-ray splash (`"cohere"`), extruded `MERGE BUBBLES - OCEAN KINGDOM` 3D title, sleeping baby octopus in giant pearl (`mascot_splash.png`), Ocean Kingdom quote card, and `#42D9D0`–`#E9FFF8` progress bar.
- **Main Menu (`cohere/scripts/ui/home_view.gd`):** Top Explorer cameo badge (`icon_home_feature_card.png`), Coral Heart counter (`icon_heart.png`), Seashell Coin counter (`icon_coin.png`), Pearl White Settings Gear, animated baby octopus inside translucent central water pearl (`mascot_home.png`), three independently drifting glass water-pearls (`DecorOrb_1..3`), and bottom Pearl Gallery (`icon_gallery.png`) / Play Level / Ocean Chalice (`icon_trophy.png`).
- **Gameplay HUD & Bottom Dock (`cohere/scripts/ui/game_hud.gd`):** Deep-ocean glass `MOVES`, `Level N` / progress capsule, seashell coin pill, glowing streak pips (`#2AE4A8`), Tutorial Banner (`#FFE0A3` heading, `#E9FFF8` body), and compact Bottom Ocean Dock (`#063B57` top gold rim, Swirling Link `icon_link.png`, Starfish Hint `icon_lightbulb.png`, Golden Shell Compass `icon_compass.png`).
- **Ocean Gallery & Modals (`cohere/scripts/ui/modals.gd`):** 3-column Ocean World grid (`Coral Lagoon`, `Lost Atlantis`, `Jellyfish Forest`, `Treasure Bay`, `Pearl Cavern`, `Midnight Ocean` + higher ocean worlds), unified OceanModal Settings, Languages, Lives, Shop, Daily Spin, Quit Level, Level Failed (`mascot_sad.png` + `icon_heart_x.png`), and Perfect Win (`mascot_win.png`).
