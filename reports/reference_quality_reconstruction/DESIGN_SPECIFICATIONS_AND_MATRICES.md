# Bubble Material, Physics, Cluster Spawn & Tutorial Matrices

## 1. Bubble Material & Font Specification (`BUBBLE_MATERIAL_SPECIFICATION`)
- **Geometry / UV:** Keep quad extent crisp (`radius * 2.28`) so soft Fresnel/aura bloom never clips; match visual rim radius tightly (`1.00 * radius`) to collision radius.
- **Volume & Fresnel (`glass_bubble.gdshader`):**
  - Replace thin double-white wireframe rim (`crisp_edge * 0.72 + inner_rim_glow`) with continuous smooth radial glass lighting: translucent sapphire-cyan interior (`0.22..0.32` center alpha for base orbs, soft radial volumetric lift toward upper-left), soft milky-white dome highlight patch (blurred radial crescent), soft bottom caustic bounce, and single smooth anti-aliased specular rim (`alpha ~ 0.55..0.68`).
  - **States:** Base glass (sky-slate glass), Picked/Hover (enlarged `1.08x` + soft warm luminous halo), Partial Stack (`stack_pink` soft magenta-violet volumetric mist), Near-Complete (`stack_green` radiant emerald-lime spherical glow), Completed (`category_cyan` azure glow + soft twinkling internal diamond stars), Error (smooth soft coral blush fade), Frozen/Locked (frosted crystal veil / corner lock).
- **Typography:** Bundle open-licensed **Fredoka Bold/SemiBold** (`OFL-1.1`) in `cohere/assets/fonts/Fredoka.ttf` via `FontVariation` (`wght = 700`). Thick smooth dark navy outline (`outline_size = 4..5`) + subtle drop shadow (`y = 2`) for zero washout over nebula or cyan fills.

## 2. Physics & Cluster Spawning (`PHYSICS_MEASUREMENT_MATRIX` & `SPAWN_CLUSTER_COMPARISON`)
- **Tangent Spacing:** Increase `AnimationConfig.SOFT_OVERLAP_FACTOR` from `0.94` to `0.992` + stronger pair separation compliance (`0.84`) so resting clusters sit tangent-touching with zero text overlap (`cur_highres_gameplay.png` defect eliminated).
- **Organic Cluster Spawning (`_spawn_wave_views`):**
  - Center clusters horizontally (`0.5 * W`) with compact multi-row hex/organic grouping (`~3` to `4` wide rather than wall-to-wall edge spread).
  - Wave 0 Level 1 (4 bubbles) spawns in a tight center diamond/cluster (`x ~ 0.34..0.66`), staggered vertically by `0.7..2.3 * R` with slight inward & staggered downward velocities (`110..175 px/s`).
  - Multi-bubble Wave 1+ (`8..16` bubbles) uses compact concentric cluster rows (~74% board width centered, golden-angle & hex offset jitter verified overlap-free before birth) so waves pour organically from behind the HUD without flat horizontal bar formations or stragglers stuck on outer walls.
- **Smooth Absorption & Fountain VFX:**
  - Merge donor sweeps swiftly (`0.13s`) to `keep_node` at `0.58x` scale fading out smoothly (`EASE_OUT`) while target absorbs with juicy squash/stretch punch (`Vector2(1.16, 0.88) -> ONE`), eliminating lingering tiny-label artifacts.
  - Category Pop triggers `32` buoyant translucent miniature glass bubbles (shaded spherical gradient + soft rim + specular dot) erupting directly from `pop_pos` upward toward the top progress bar.

## 3. Tutorial & Suggestion Matrix (`TUTORIAL_ANIMATION_MATRIX`)
- **Level 1 Timing:** Settle cluster completely -> `0.25s` hold -> smooth fade-in of focus dim (`bg_dim ~ 0.58`) + wide banner (`~0.88 W`) -> 3D white glove enters (`0.18s`), presses (`0.14s`), carries soft translucent `GhostBubble` (`0.46` alpha, faint outline so source/target labels stay clean!) across (`0.58s`), holds briefly (`0.16s`), fades cleanly (`0.20s`), loops smoothly while waiting.
- **Level 2 Contextual:** Zero upfront banner/dim; only activates subtle hand + ghost suggestion after `4.2s` of settled board inactivity.
