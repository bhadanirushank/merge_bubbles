# Performance Benchmark & Resource Memory Results

## Headless Frame & Memory Benchmark (`res://tests/test_performance.gd`)
- **Command:** `Godot_v4.7.2_console.exe --headless --path cohere --script res://tests/test_performance.gd`
- **Measured Output:**
  - `load_ms`: `366.535 ms`
  - `bubbles`: `8`
  - `avg_ms`: `0.274 ms`
  - `p95_ms`: `0.713 ms`
  - `p99_ms`: `1.101 ms`
  - `max_ms`: `1.823 ms`
  - `orphan_delta`: `0` (zero leaked nodes)

## GPU / Memory Bounded Resource Strategy
1. **Bounded Background Texture LRU Cache (`ThemeCatalog.MAX_BG_CACHE = 3`):**
   - Full-resolution `720x1280` paintings are loaded lazily on demand (`ThemeCatalog.load_background_texture(id)`) rather than `preload()`-ing 30 large textures into memory at boot.
   - Least-recently-used textures beyond the active 3-entry ring are automatically evicted and released.
2. **Separate Lightweight Gallery Previews (`200x310`):**
   - The 30-card Gallery grid loads only lightweight `200x310` thumbnails (`res://assets/textures/themes/previews/<id>.png`) instead of full `720x1280` backgrounds.
3. **Shader Consolidation & Pooled VFX:**
   - All 4 kingdoms share two unified OpenGL 3.3 GL Compatibility shaders (`starfield_bg.gdshader`, `glass_bubble.gdshader`) switched by `uniform int kingdom_id` without shader recompilation hitches during live switching.
   - `ParticleManager` reuses a pre-warmed 48-node `_MoteNode` pool for ocean bubbles, fire embers, ice snowflakes, and heaven stardust.
4. **GPU Particle Budget Note:**
   - Mobile ambient atmosphere is driven inside `starfield_bg.gdshader` fragment evaluation rather than spawning dozens of additive fullscreen sprite nodes per frame.
