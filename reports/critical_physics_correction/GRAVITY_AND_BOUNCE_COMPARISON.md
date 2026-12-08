# Gravity, Bounce & Collision Solver Tuning

Parameters configured in [animation_config.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/core/animation_config.gd) and [board_controller.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/board_controller.gd):

- **Viewport-Normalized Gravity:** `GRAVITY := 1280.0` scaled by `y_scale = clampf(play_bounds.size.y / 760.0, 0.70, 3.20)` across `PHYSICS_SUBSTEPS := 8` fixed physics ticks (`physics/common/physics_interpolation = true`).
- **Portrait-Equivalent Physical Radius:** `_base_bubble_radius = clampf(minf(play_bounds.size.x, play_bounds.size.y * 0.68) / 10.5, 34.0, 92.0)` prevents oversized spheres on wide/landscape headless viewports while matching reference density on all phones.
- **Restitution & Relative Friction:**
  - `FLOOR_BOUNCE := 0.28`, `WALL_BOUNCE := 0.26`, `BUBBLE_RESTITUTION := 0.26` (engaged smoothly when incoming `vn < -95 px/s` for zero jitter at rest).
  - Removed whole-velocity `CONTACT_DAMPING` inside substeps; replaced with substep-normalized relative tangent slide friction (`RELATIVE_SLIDE_FRICTION := 0.025`) so falling neighbors keep `100%` of gravity.
  - Added gentle lateral scatter (`clampf(absf(vn) * 0.15, 22.0, 68.0)`) on near-vertical top-dead-center hits (`absf(normal.x) < 0.22`) so spheres scatter cleanly instead of balancing indefinitely at a neighbor's north pole.
