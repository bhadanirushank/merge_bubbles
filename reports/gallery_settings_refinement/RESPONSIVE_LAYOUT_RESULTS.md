# Responsive Layout Results

Verified across `UITheme.get_modal_width()`, `HomeView`, `GameHUD`, `ThemeGrid`, and `Settings` / `Languages` modals in `tests/test_ui_layout.gd` and `tests/test_gallery_settings_languages.gd`:

| Viewport | Profile | Gallery Grid Columns | Circular Toggle | Privacy / Terms Symmetry | Modal Width Behavior | Status |
| --- | --- | :---: | :---: | :---: | --- | --- |
| `360 x 640` | Compact Android | `3` | `1:1` (`<= 2px`) | Equal (`<= 2px`) | `~92%` W, enclosed | Pass |
| `390 x 844` | Modern iPhone | `3` | `1:1` (`<= 2px`) | Equal (`<= 2px`) | `~92%` W, enclosed | Pass |
| `540 x 960` | Base Phone | `3` | `1:1` (`<= 2px`) | Equal (`<= 2px`) | `~92%` W, enclosed | Pass |
| `540 x 1200` | Tall Portrait Phone | `3` | `1:1` (`<= 2px`) | Equal (`<= 2px`) | `~92%` W, enclosed | Pass |
| `720 x 960` | Portrait Tablet | `4` | `1:1` (`<= 2px`) | Equal (`<= 2px`) | Capped `<= 520px` | Pass |
| `860 x 1920` | Reference Tall Android | `4` | `1:1` (`<= 2px`) | Equal (`<= 2px`) | Capped `<= 540px` | Pass |
| `1080 x 2400` | High-Res Tall Android | `4` | `1:1` (`<= 2px`) | Equal (`<= 2px`) | Capped `<= 540px` | Pass |
| `1220 x 2712` | Ultra High-Res Phone/Tab | `4` (`test_ui_layout`) | Verified (`test_ui_layout`) | Verified (`test_ui_layout`) | Enclosed | Pass |

All 9 languages render with zero missing Unicode glyphs (`FontVariation.has_char()` passed for `English`, `Türkçe`, `Español`, `日本語`, `Deutsch`, `Français`, `Português`, `Русский`, `한국어`) and auto-fit cleanly inside button widths via `UITheme.fit_button_font_size()`.
