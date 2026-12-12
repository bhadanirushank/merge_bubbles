---
trigger: model_decision
description: Technical rules for Godot 4.7 visuals, 30 Elemental Kingdom themes, 6 Ocean animal mascots, shaders, and asset generation pipelines. Load when modifying artwork, textures, shaders, UI themes, Gallery, Splash, Home, or Modals.
---

# Visuals, Themes, Mascots & Shaders Guide

## Godot Engine & Rendering Baseline
- Engine: **Godot 4.7.2.stable** (`gl_compatibility`, OpenGL 3.3, ETC2/ASTC VRAM compression).
- Viewport: `540x960` portrait, `window/stretch/mode="canvas_items"`, `window/stretch/aspect="expand"`. Keep `content_scale_size = Vector2i(540, 960)` during responsive tests.
- Always run `--headless --path cohere --import` after adding/modifying `.png`, `.gdshader`, or `class_name` `.gd` files so `.godot/` registers types and textures cleanly.

## Themes & Environment Shaders
- Shared shaders (`cohere/shaders/starfield_bg.gdshader`, `glass_bubble.gdshader`, `mascot_character.gdshader`) compile in GL Compatibility 3.3 and are verified by `res://tests/compile_shaders.gd`.
- `ThemeCatalog.load_background_texture()` uses a bounded LRU cache (`MAX_BG_CACHE = 3`) for `720x1280`+ backgrounds; Gallery uses lightweight `200x310` thumbnails (`res://assets/textures/themes/previews/<id>.png`).
- Keep board center calm/readable for white bubble typography (`Latte`, `Ocean Life`) and keep interactive controls separate from background artwork.
- Never replace rejected or quota-blocked environment art with flat geometric SVGs or triangles.

## Ocean Animal Mascots
- Derived automatically from `selected_theme` via `ThemeCatalog.get_mascot_id_for_theme()` and rendered by reusable `MascotDisplay` (`cohere/scripts/ui/mascot_display.gd`) supporting 10 states (`Idle`, `Blink`, `Happy`, `Excited`, `Celebrate`, `Surprised`, `Disappointed`, `Sleep`, `Wake`, `TapReaction`).
- Keep Hero (`HomeView`), Sleep (`SplashView`), Win/Fail (`Modals`), and `128x128` Gallery cameos synchronized; never duplicate simultaneous hero sprites or allow taps to alter coins/progression.
