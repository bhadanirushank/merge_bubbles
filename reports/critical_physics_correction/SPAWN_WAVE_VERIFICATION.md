# Wave Spawning Verification

`_spawn_wave_views()` in [board_controller.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/board_controller.gd):

- Spawns waves strictly above visible `play_bounds` behind top HUD (`base_top_y = -_base_bubble_radius * 0.65`, stacked cleanly above any airborne bubbles).
- Uses compact centered cluster widths (`0.46 * W` for `<= 4` orbs, `0.74 * W` for `5..11`, `0.86 * W` for `12+`) with staggered alternating valley offsets (`hex_shift = 0.72 * R`) and pairwise overlap resolution (`min_sep = 2.06 * _base_bubble_radius`) before spawn.
- Assigns deterministic `_rng` initial velocities (`vy = 185..235 * y_scale`, gentle centerward bias) and calls `reset_physics_interpolation()` on birth.
- Verified across Level 1 Waves 0/1/2 (`test_spawn_physics.gd`: `18/18` passing) and `50` deterministic seeded waves (`test_physics_stress.gd`: `8564/8564` passing, `0` escaped bubbles, `0` unsupported stationary bubbles).
