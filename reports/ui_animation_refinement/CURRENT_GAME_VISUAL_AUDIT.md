# Current Game Visual Audit (Pre-Refinement Baseline)

Baseline renders captured prior to refinement edits are archived in `reports/ui_animation_refinement/before_screenshots/` (`01_splash.png` .. `07_perfect_win.png`, `540 × 960`, OpenGL 3.3).

## 1. Visual & Behavioral Baseline Assessment

- **Logic & Functionality:** Core rules (`40/40`), solver (`35/35`), persistence (`14/14`), and smoke tests (`SMOKE_OK`) already functioned reliably.
- **Observed Visual & Feel Deficiencies Compared Against `17-40-41` Reference:**
  1. **Bubble Glass Shading (`glass_bubble.gdshader`):** Center sphere tint looked slightly milky/grayish-dark (`0.55 + 0.45 * normal.z`), diminishing starfield clarity through single-word bubbles, and the highlight read as a flat fuzzy oval dot rather than a curved spherical top glass dome reflection.
  2. **Lost Stack Color Identity (`bubble_entity.gd`):** `play_merge_punch()` flashed `stack_pink = 1.0` and faded it back down to `0.35`, so 2-word merged stacks lost the signature vibrant violet core + pink-lavender rim observed persistently on `"Butter / Flour"`, `"Petra / Pyramids"`, `"Colosseum / Stonehenge"`, and `"Foundation / Blush"`.
  3. **Oversized Base Bubbles & Small Text:** Base bubble radius was larger relative to board width (`play_bounds.x / 10.6` with uniform `4`-col spawn), leaving fewer bubbles per row and slightly smaller font scale inside wide orbs without crisp vertical drop shadow.
  4. **Dark HUD Contrast Mismatch (`game_hud.gd`, `home_view.gd`):** Top pills used very dark indigo (`#2B1F63`) rather than the cohesive luminous royal-violet `#5B42D8` shared with the bottom dock and modal cards; booster tiles used circles instead of squircles, and `"Level N"` progress bar lacked the stacked double-capsule silhouette.
  5. **Home Screen Clutter (`02_home.png`):** A redundant `"MERGE BUBBLES"` title hovered above the mascot, `PlayLevelButton` lacked the reference white-lavender outer bevel frame, and `"Daily Spin NEW!"` sat directly above `Level 1`.
  6. **Generic Showcase & Fail Popups:** `"Subcategories"` appeared inside a small boxed dialog rather than a dark full-screen animated transformation showcase with `"Tap to continue"`, `"Out of Moves!"` lacked the large green swap-arrows graphic and side-by-side button columns, and `"Level failed!"` did not use `"Level N"` as header title.
  7. **Missing Level-Entry Curtain & Neighbor Push:** Entering/retrying levels cut abruptly without a fade-to-black curtain, and invalid merges pushed away along contact normal instead of springing gently back toward the drag origin.
