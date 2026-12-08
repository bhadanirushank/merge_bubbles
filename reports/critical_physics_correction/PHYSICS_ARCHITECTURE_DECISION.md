# Physics Architecture Decision

Evaluated per Section 8 via isolated Godot `RigidBody2D + CircleShape2D` benchmark (`tests/bench_rigidbody_vs_custom.gd`) vs repaired Floor-Rooted Graph Circle Solver (`BoardController`).

## Benchmark Comparison (20-Bubble Cascade)

| Metric | Godot `RigidBody2D + CircleShape2D` (`bench_rigidbody_vs_custom.gd`) | Graph-Supported Custom Circle Solver (`test_performance.gd` & `test_physics_stress.gd`) |
|---|---|---|
| **Settle Behavior** | `settle_frame=97`, `sleeping=20/20`, `max_overlap=0.30px` | Settles `<= 1.7s` on L1 (`max_settle_frames <= 210` across 50 seeds), `sleeping=20/20`, `max_overlap <= 13.24px` (`<= 8%` slop across tall stacks) |
| **CPU Physics Cost** | Built-in C++ `GodotPhysics2D` (`16.34ms` wall-clock per awaited physics tick) | `0.405 ms` average frame time (`p95=0.781ms`, `orphan_delta=0`) |
| **Drag Return & Dynamic Radius** | Requires bypassing solver via `_integrate_forces` / mutating `CircleShape2D` RID on merge | Preserves immutable `DragSession` return (`0.0000px` land error) & clean live radius updates |
| **Support & Sleep Guarantee** | Godot 2D sleep relies on velocity deactivation thresholds | Explicit floor-rooted BFS support graph (`_compute_supported_graph`) guarantees **0 midair sleeping bodies** |

## Decision
**Preserve and repair the custom sub-stepped circle solver** inside [board_controller.gd](file:///D:/antigravity%20workspace/game/merge_bubbles/cohere/scripts/game/board_controller.gd), upgrading it with:
1. Pure relative-velocity normal & sliding impulses (eliminating shared fall braking).
2. Floor-rooted BFS support graph (`floor_y` -> vertical normal `>= 0.20`, bilateral saddle `left+right`, and container wall-wedge `left_w`/`right_w` support).
3. Zero blind global sleeping and immediate automatic wake-up whenever a sleeping bubble loses floor-chain connectivity.
