# 11 — Device & Display Compatibility

## 1. Display & Aspect Ratio Scaling (`project.godot` + `UITheme`)

- **Base Resolution:** `540 × 960` (`window/size/viewport_width=540`, `viewport_height=960`)
- **Stretch Mode:** `canvas_items` with aspect `expand` (`window/stretch/mode="canvas_items"`, `aspect="expand"`), paired with `window/handheld/orientation=1` (portrait lock).
- **Shader Uniform Sync:** `Main._on_viewport_resized()` updates `viewport_size` in `starfield_bg.gdshader` on resize so stars remain circular across ultra-tall phones (`9:20` / `9:21`) and wider tablets (`3:4`).
- **Safe Area Handling:** `UITheme.get_safe_margins(viewport)` queries `DisplayServer.get_display_safe_area()` on `Android` and `iOS`, scaling pixel notch/home-indicator insets into viewport units and applying dynamic margins to `HomeView` (`apply_safe_area`), `GameHUD` (`apply_safe_area`), and `BoardController.configure_bounds(get_board_play_rect())`.

## 2. Verified Layout Coverage (`test_ui_layout.gd`)

All four viewports passed automated containment, overlap, play-area minimum (`>= 320×260`), and focus ownership checks (`failed=0`):

| Profile | Viewport Size | Aspect | Result |
|---|---|---|---|
| Base Portrait | `540 × 960` | `9:16` | PASS (0 overlaps, 0 clipping) |
| Modern Tall Android (matches `1220×2712` ratio) | `540 × 1200` | `9:20` | PASS (0 overlaps, 0 clipping) |
| Compact Phone | `360 × 640` | `9:16` narrow | PASS (minimum widths tuned cleanly) |
| Tablet Portrait | `720 × 960` | `3:4` | PASS (0 overlaps, 0 clipping) |

## 3. Touch, Mouse & Accessibility Input

- **Native Mobile Touch (`BoardController._unhandled_input`):** Tracks primary `_active_touch_index` on `InputEventScreenTouch` and `InputEventScreenDrag` so accidental second-finger palm touches do not hijack the dragged bubble.
- **Desktop Emulation & Mouse Testing:** `pointing/emulate_touch_from_mouse=true` enabled alongside direct `InputEventMouseButton` / `InputEventMouseMotion` handling.
- **Tap-to-Merge Accessibility:** `tap_assist` setting inside Menu Settings supports one-tap-select + second-tap-merge for players with limited drag mobility, while keeping drag-and-drop as the authentic default.
- **Platform-Safe Haptics (`HapticManager`):** Guards `Input.vibrate_handheld()` behind `OS.get_name() == "Android" or OS.get_name() == "iOS"` so desktop/headless platforms avoid unsupported-feature errors.

## 4. Android Export Status

- **Observed Host Status:** `%APPDATA%\Godot\export_templates` currently contains no installed Android export templates, and no `export_presets.cfg` was generated. Project is verified on Windows OpenGL 3.3 (`GeForce GTX 1650`) and headless Linux/Windows-compatible Godot `4.7.2.stable`. Installing official `4.7.2.stable` Android export templates and adding a Gradle/APK preset enables direct sideloading to `QCTCRO79MJMZW8GI` (`Android 16`, `arm64-v8a`).
