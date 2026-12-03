# Responsive Layout Test Report

## 1. Responsive Scaling Architecture (`project.godot`, `UITheme`, `GameHUD`, `HomeView`)

- **Stretch Configuration:** `viewport_width=540`, `viewport_height=960`, `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`, portrait lock `window/handheld/orientation=1`.
- **Safe Area Handling (`UITheme.get_safe_margins`):** On `Android` and `iOS`, `DisplayServer.get_display_safe_area()` is scaled from physical screen pixels into UI units and applied via `MarginContainer` insets on `HomeView`, `GameHUD`, and `BoardController.configure_bounds()`.
- **Adaptive Board Geometry:** `BoardController._base_radius_from_width()` computes `clampf(play_bounds.size.x / 10.9, 36.0, 62.0)` dynamically so small phones (`360px`) and tablets (`720px`) preserve ~5.2 bubbles per row with readable text and unobstructed HUD pills.

## 2. Automated Viewport Sweep (`cohere/tests/test_ui_layout.gd`)

Executed on the final refined build (`Godot 4.7.2.stable`, `--headless`):

| Target Device Profile | Viewport Size (`px`) | Aspect Ratio | Play Bounds Minimum | Overlaps / Clipping | Modal Focus Owner | Result |
|---|---|---|---|---|---|---|
| Base Portrait (Pixel / Galaxy S baseline) | `540 × 960` | `9:16` | Verified (`>= 320×260`) | `0` | `SettingsThemesButton` focused | **PASS** |
| Modern Tall Android (matches `1220×2712` Xiaomi/Poco/OnePlus) | `540 × 1200` | `9:20` | Verified (`>= 320×260`) | `0` | `SettingsThemesButton` focused | **PASS** |
| Tablet Portrait (iPad / Android Tab) | `720 × 960` | `3:4` | Verified (`>= 320×260`) | `0` | `SettingsThemesButton` focused | **PASS** |
| Compact Small Phone | `360 × 640` | `9:16` narrow | Verified (`>= 320×260`) | `0` | `SettingsThemesButton` focused | **PASS** |

- **Output:** `UI_LAYOUT_SUMMARY viewports=4 failed=0`, `UI_LAYOUT_OK`, exit code **`0`**.
