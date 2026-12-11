# Ocean Shaders & Particle VFX Report (`SHADER_AND_VFX_REPORT.md`)

## 1. Underwater Environment Shader (`cohere/shaders/starfield_bg.gdshader`)
- Replaced cosmic starfield math with serene ocean depth gradients (`top_color`, `mid_color`, `glow_color`), animated top-down volumetric sunlight rays (`light_shafts`), slow ambient bubble/plankton motes (`ocean_bubble_motes`), and seamless compositing of painted `9:16` Ocean World backgrounds (`scene_tex`, `has_scene_tex`).
- Applied subtle center playfield readability softening (`scene_dim = 0.24` during active levels vs `0.08` on Home/Splash) inside `Main._apply_theme` (`cohere/scripts/main.gd`) so bubble text never competes with reef detail.

## 2. Luminous Water-Pearl Bubble Shader (`cohere/shaders/glass_bubble.gdshader`)
Preserved **100% of existing gameplay and soft-elastic physics uniforms** (`squash`, `impact_axis`, `impact_strain`, `drag_alpha`, `select_glow`, `hint_pulse`, `stack_pink`, `stack_green`, `category_cyan`, `error_flash`, `frozen_amount`, `locked_amount`, `hero_clarity`, `wobble_phase`):
- **1/4 Ordinary Pearl:** Translucent clear aqua-turquoise dome (`#42D9D0` rim halo, dark deep-teal interior center for crisp white text contrast).
- **2/4 Partial Merge (`stack_pink`):** Luminous Coral-Rose sea pearl iridescence (`#FF8D91`).
- **3/4 Near-Complete (`stack_green`):** Enchanted Emerald-Aqua shimmer (`#17D488`–`#42D9D0`).
- **4/4 Category Complete (`category_cyan`):** Radiant Royal Ocean Pearl with Pearl Gold (`#FFE0A3`) rim glow and 4 animated corner diamond sparkles positioned outside the center horizontal text chord.
- **Invalid / Frozen / Locked:** Coral-red warning flash (`error_flash`), crystalline ice facets (`frozen_amount`), and pearlescent muted steel shell (`locked_amount`).

## 3. Underwater Particle VFX (`cohere/scripts/game/particle_manager.gd`)
- Updated pooled `_MoteNode` bubble fountains to buoyant translucent turquoise water-pearl spheres with rising horizontal sinusoid wobble (`sin(_life * 11.0 + _rad * 2.1)`), warm pearl-gold sparkle glints, and Deep Ocean outlines on `+N` streak flyouts.
- Shader compiler verification (`tests/compile_shaders.gd`): `SHADERS_COMPILED count=2 failed=0`.
