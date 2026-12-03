# Physics Comparison & Tuning Report

## 1. Reference Physics Behavior (`Screenrecorder-2026-12-03-17-40-41-614.mp4`)

Observed in `sheet_home_to_subcat.jpg`, `key_board_1220.png`, and `sheet_butter_flour_60fps_01..02.jpg`:
- **Pile Formation:** ~20 bubbles pack naturally into a staggered hexagonal pile filling the bottom ~55% of the play area with slight soft edge deformation (`SOFT_OVERLAP_FACTOR = 0.94`) and zero vertical bounce jitter once settled.
- **Radius Expansion on Merge:** When a bubble grows from 1 word to 2 or 3 words, adjacent spheres slide gently outward cleanly without teleporting or exploding out of bounds.
- **Invalid Drag Return:** Releasing a bubble on an unrelated bubble (`Butter` dropped near `Marshmallow`) springs it cleanly back toward its home neighborhood while flashing crimson.
- **Wave Entry:** New bubbles fall smoothly from the top with soft collisions into open gaps without hanging mid-air.

## 2. Physics Tuning Applied (`BoardController` & `AnimationConfig`)

| Parameter / Mechanism | Pre-Refinement State | Final Tuned State | Reason / Impact |
|---|---|---|---|
| **Sub-stepped Circle Integration** | `PHYSICS_SUBSTEPS = 4`, `GRAVITY = 1480.0`, `WALL_BOUNCE = 0.30`, `FLOOR_BOUNCE = 0.20` | Preserved `4` substeps + added normal-only collision impulse damping (`restitution = 0.15`) | Prevents horizontal contact clusters from artificially braking downward gravity while keeping stacks tight |
| **Board Width Density** | `play_bounds.size.x / 10.6` (`4` cols in wave) | `play_bounds.size.x / 10.9` + staggered 5-col hex row offset (`hex_shift = R * 0.42`) | Matches reference `~5.2` bubbles per staggered row and organic pyramid packing |
| **Stack Radius Curve** | Linear `+6.5 px` per word | Tiered `1.0x` (1 word), `1.18x` (2 words), `1.28x` (3 words), `1.35x` (4+ words) | Gives immediate visual weight & readability room matching reference stacks |
| **Neighbor Radial Push** | Pairwise overlap resolution only | `_push_neighbors()` impulse (`strength = 90.0`, reach `2.5 * R`) on merge | Reproduces subtle outward ripple of surrounding bubbles when stacks expand |
| **Invalid Drop Rebound** | Pushed solely away from target (`keep_ent`) | Springs toward `_drag_origin_pos` when `dist > 16 px` | Dragged bubble reliably glides back toward where the player lifted it |
| **Top Play Boundary** | Unbounded upward bounce | Clamped downward if `y < play_bounds.position.y + R` while moving up | Prevents bubbles bouncing behind top HUD |

## 3. Stability & Performance Verification

- Verified zero tunneling, zero out-of-bounds escapes, `0` orphan leaks, and `0.304 ms` average / `0.439 ms` p95 CPU step cost across 600 frames on Level 35 (`test_performance.gd`).
- Verified rapid taps (`8x` taps) and drag-return rejection state consistency (`test_interactions.gd`, `6/6` passed).
