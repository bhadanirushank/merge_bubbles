# 13 — Performance Report

## 1. Benchmark Methodology (`cohere/tests/test_performance.gd`)

Executed on the **final build** (`Godot Engine v4.7.2.stable.official`) against **Level 35 (`Grand Cosmic Finale`)** — the heaviest campaign board containing multi-branch subcategories, modifiers, and physics circle interactions inside `BoardController`.

- **Measured Steps:** Initial level parse + spawn load (`load_ms`), followed by **600 consecutive simulation steps** calling `BoardController._physics_process(1.0 / 60.0)` and `BoardController._process(1.0 / 60.0)` (4 substeps per frame = 2,400 physics substeps total).
- **Memory / Leak Check:** Compared `Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)` before creation and 4 frames after `queue_free()`.

## 2. Observed Benchmark Results (`PERF_SUMMARY`)

| Metric | Observed Value | Target Mobile Budget (60 FPS = 16.67 ms) | Status |
|---|---|---|---|
| **Level 35 Init & Spawn (`load_ms`)** | `21.485 ms` | `< 50 ms` | **PASS** |
| **Initial Active Bubbles** | `12` (`waves` deferred safely) | `<= 25` | **PASS** |
| **Average Frame Time (`avg_ms`)** | `0.310 ms` | `< 4.00 ms` | **PASS (< 2% of frame budget)** |
| **95th Percentile (`p95_ms`)** | `0.433 ms` | `< 8.00 ms` | **PASS** |
| **99th Percentile (`p99_ms`)** | `0.685 ms` | `< 10.00 ms` | **PASS** |
| **Peak Step (`max_ms`)** | `1.083 ms` | `< 12.00 ms` | **PASS** |
| **Orphan Node Delta (`orphan_delta`)** | `0` | `0` | **PASS (Zero leaked scene nodes)** |

## 3. Architectural Optimizations Contributing to Budget

1. **Zero Per-Frame Physics Node Churn:** Bubbles are simulated directly in `BoardController._physics_process` via lightweight `BubbleEntity` `Node2D` circle integration (`4` substeps) rather than heavy `RigidBody2D` solver bodies.
2. **Preloaded Audio & Shader Reuse:** All 12 WAV streams preload once into `AudioManager._cache`, and `BubbleEntity` duplicates a compact compiled `glass_bubble.gdshader` `ShaderMaterial` per bubble.
3. **Bounded Wave Queueing:** `MergeRuleEngine` releases waves progressively as categories clear, bounding simultaneous active bodies (`<= 16–20`) and preserving circle readability on mobile screens.
4. **One-Shot GPU/Tween VFX Pools:** `ParticleManager` auto-frees sparkle burst sprites and flying coin/streak curves on completion cleanly (`orphan_delta=0`).
