# Implementation Changes

- **`cohere/assets/textures/icon_music.png`, `icon_sfx.png`, `icon_haptics.png`, `icon_support.png` (`tools/bake_settings_icons.gd`):**
  Baked crisp `256x256` RGBA rounded outlined purple toggle icons and white dual-bubble `?` Support icon matching the reference design language.
- **`cohere/scripts/core/localization.gd` (`Localization`):**
  Added a 9-language UI `Translation` registry (`English`, `Türkçe`, `Español`, `日本語`, `Deutsch`, `Français`, `Português`, `Русский`, `한국어`) wired via `TranslationServer` while keeping `LevelRepository` gameplay bubble word sets isolated.
- **`cohere/scripts/services/game_manager.gd` & `save_manager.gd`:**
  Normalizes and applies saved `language` via `Localization.apply_language(...)` on startup and on preference change.
- **`cohere/scripts/ui/ui_theme.gd`:**
  - Attached bold Unicode `SystemFont` fallbacks (`Noto Sans` / `Segoe UI` / `Noto Sans CJK JP` / `Yu Gothic` / `Noto Sans CJK KR` / `Malgun Gothic`) to `get_rounded_font()`.
  - Added 3D glossy cyan-blue capsule texture styling (`variant == "blue"`), `make_recessed_purple_tray_style()`, `fit_button_font_size()`, balanced phone/tablet modal widths (`get_modal_width()`), and kinetic drag/inertia scrolling with swipe-vs-tap suppression (`attach_kinetic_scroll()`, `is_scroll_drag_suppressing_tap()`).
  - Fixed pre-existing `pulse_ui` -> `pulse_button` call on `HapticManager` inside `attach_press_bounce()`.
- **`cohere/scripts/ui/modals.gd`, `home_view.gd`, `game_hud.gd`, `main.gd`:**
  - Connected Home `GalleryButton` directly to the 3-column `1:1.55` portrait `Theme` grid (`show_gallery_modal()` -> `show_themes_modal()`), updating the white selection ring in-place without scroll jumps.
  - Reconstructed `show_menu_settings()` to match the reference order (recessed 3-circle toggle tray with animated red diagonal disabled slash preserving circle brightness, full-width cyan-blue Language button, equal side-by-side `Privacy` | `Terms`, `Copy User-Id` copying persistent ID to clipboard + crisp bottom toast while keeping Settings open, bright green `Support` button with `icon_support.png`), excluding `THEMES` / `Quit Level` from Home Settings while preserving separate `show_in_game_settings()`.
  - Reconstructed `show_languages_modal()` displaying all 9 native languages (selected green, others cyan-blue) inside a kinetic-scrolling recessed tray, popping cleanly back to Settings while hiding covered modal overlays so background dim never double-darkens or ghosts.
  - Isolated background `focus_behavior_recursive` and `mouse_behavior_recursive` in `main.gd` and modal stack transitions, and localized `HomeView` and `GameHUD` strings cleanly.
