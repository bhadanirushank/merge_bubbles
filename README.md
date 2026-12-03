# Merge Bubbles — Cohere (Godot 4.7.2)

Original cosmic word-bubble association puzzle implemented in **Godot 4.7.2.stable** with typed GDScript, custom GLSL shaders, procedural SDF textures, synthesized PCM audio, a solver-validated 35-level campaign, and automated headless verification.

## Repository Contents

- `cohere/` — Playable Godot 4.7.2 project (`project.godot`, `scenes/`, `scripts/`, `shaders/`, `data/levels/levels.json`, `assets/`, `tests/`)
- `reports/` — Full engineering audit, specifications, visual comparisons, performance benchmark, and final implementation reports (`01_`–`15_`)

## Quick Start

1. Open Godot `4.7.2.stable` and import `cohere/project.godot`, or run directly from PowerShell / terminal:
   ```powershell
   Godot_v4.7.2-stable_win64.exe --path cohere
   ```
2. Drag matching word bubbles together to merge them into categories (or enable **Tap-to-Merge Assist** inside Settings).

## Automated Tests

Run headless verification suites against `cohere/`:

```powershell
godot --headless --path cohere --script res://tests/test_rules.gd
godot --headless --path cohere --script res://tests/test_solver.gd
godot --headless --path cohere --script res://tests/test_persistence.gd
godot --headless --path cohere --script res://tests/test_ui_layout.gd
godot --headless --path cohere --script res://tests/test_performance.gd
godot --headless --path cohere --script res://tests/smoke.gd
```
