# Implementation Changes Summary

## 1. Cosmic Nebula Background & Themes
- Generated original multi-octave domain-warped nebula + Milky Way dust texture [bg_nebula_clouds.png](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/assets/textures/bg_nebula_clouds.png) (`540x960`).
- Rebuilt [starfield_bg.gdshader](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/shaders/starfield_bg.gdshader) to composite the diagonal Milky Way nebula cloud texture (`nebula_tex`) over deep vertical cosmic gradients with four crisp multi-scale twinkling star tiers (`11px`, `24px`, `52px`, `118px` cells) weighted along nebula density.
- Tuned the default `"space"` palette in [theme_catalog.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/core/theme_catalog.gd) (`top: Color(0.018, 0.048, 0.125)`, `mid: Color(0.032, 0.145, 0.275)`, `glow: Color(0.058, 0.255, 0.415)`) and wired `nebula_tex` in [main.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/main.gd).

## 2. Volumetric Glass Bubble Shader & Rounded Bold Typography
- Bundled open-licensed SIL `OFL-1.1` variable rounded typeface [Fredoka.ttf](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/assets/fonts/Fredoka.ttf) + [OFL.txt](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/assets/fonts/OFL.txt).
- Added `UITheme.get_rounded_font(weight)` in [ui_theme.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/ui/ui_theme.gd) using explicit integer OpenType axis tags (`2003265652` for `wght`, `2003072104` for `wdth`, plus subtle embolden at bold weights >= `650`).
- Rebuilt [glass_bubble.gdshader](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/shaders/glass_bubble.gdshader) replacing harsh dual chalk rings around dark cores with continuous Fresnel glass refraction, soft broad milky upper-left dome reflection, translucent colored partial/green/cyan volumetric interiors, and internal 4-point sparkle glints on category completion.
- Updated [bubble_entity.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/bubble_entity.gd) to match visual quad sizing (`radius * 2.28`), apply `Fredoka 700` bold text, and soften `TutorialGhostBubble` proxy alpha (`0.68x` + reduced text outline) so moving suggestions do not cause harsh doubled typography.

## 3. Top HUD Capsules & Flush Bottom Dock
- Overhauled [game_hud.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/ui/game_hud.gd):
  - Removed `SIZE_EXPAND_FILL` stretching on `lvl_wrap` / `_lvl_pill`, adding symmetric side spacers and responsive clamping (`clampf(vis.x * 0.34, 134.0, 224.0)`).
  - Replaced flat cyan progress fill with emerald-green rounded `Panel` fill (`#2FE45D` with `#86FFAC` lip).
  - Expanded responsive Tutorial Banner (`clampf(vis.x * 0.84, 290.0, 480.0)`) and lowered vertical separation (`24px`) below Top HUD.
  - Grounded the Bottom Dock flush to bottom/left/right viewport edges (`margin = 0`, top-only `26px` rounded corners, deep indigo `#4B36BD`), pinned a strictly circular `Settings` gear button (`SIZE_SHRINK_CENTER`) on the left, and grouped the three booster trays on the right.

## 4. Organic Cluster Spawning, Soft Tangent Physics, Merge Absorption & Bubble Fountain VFX
- Updated [animation_config.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/core/animation_config.gd): `PHYSICS_SUBSTEPS := 8`, `GRAVITY := 1220.0`, `SOFT_OVERLAP_FACTOR := 0.968`, `SETTLE_SPEED_THRESHOLD := 18.0`, `MERGE_CONVERGE_TIME := 0.135`.
- Updated [board_controller.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/board_controller.gd):
  - Scaled `_base_bubble_radius` to `clampf(play_bounds.size.x / 10.5, 35.0, 64.0)`.
  - Replaced rigid wall-to-wall lane spawning in `_spawn_wave_views` with centered staggered cluster layouts + pairwise birth overlap rejection (`min_sep = 2.06 * _base_bubble_radius`) + inward drift bias.
  - Removed separation overshoot multiplier (`1.55`) in `_physics_process` and fixed sleep persistence (`if n.is_sleeping: continue`) so settled stacks remain strictly stationary without micro-creep.
  - Refined `_commit_valid_merge` absorption (`0.58` scale fade instead of `0.2` lingering mini-label artifact) and triggered category fountain directly from `pop_pos` (`32` bubbles).
- Upgraded [particle_manager.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/particle_manager.gd) (`48`-mote pool, buoyant rising miniature glass spheres with volumetric fill, glass arc, top-left glossy highlight, and gentle sinusoidal wobble).
