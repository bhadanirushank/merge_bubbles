# Final Visual Comparison Report

## 1. Visual Evidence Generated

- **Reference Benchmark**: `Screen Recording 2026-12-09 094356.mp4` (`536x990`, 30 FPS, `10.60s`) and `Screen Recording 2026-12-09 094536.mp4` (`536x988`, 30 FPS, `19.77s`).
- **Automated Deterministic Re-captures**:
  - Baseline BEFORE capture: `reports/free_drag_physics_refinement/before_refinement.mp4` (`540x960`, 30 FPS, `499` frames).
  - Final AFTER capture: `reports/free_drag_physics_refinement/after_refinement.mp4` (`540x960`, 30 FPS, `499` frames).
  - Side-by-side comparison sheet: `reports/free_drag_physics_refinement/compare_scenarios.png` (top row BEFORE, bottom row AFTER).

## 2. Side-by-Side Findings (`compare_scenarios.png`)

1. **Column 1 — Home Screen Three Decorative Bubbles (`DecorOrb_1`, `DecorOrb_2`, `DecorOrb_3`)**:
   - **Before**: Minimal `4-10 px` motion sharing a `~6.6s` rate (`0.95 rad/s`), appearing visually stiff.
   - **After**: Smooth continuous multi-axis floating with distinct periods (`3.2s`, `4.1s`, `2.8s`), distinct phases, organic elliptical/harmonic trajectories (`8.5-15 px` Y, `4-6.5 px` X), and subtle breathing scale (`0.022-0.028`). Zero visible resets over `465` continuous frames (`15.5s`).
2. **Columns 2–3 — Copper Held Upward (`Support Removal`)**:
   - **Before**: An invisible reserved slot blocked `Lime`, `Waltz`, and `Trail` above `Copper`'s vacated space.
   - **After**: While `Copper` stays held at top-right, `Lime` immediately drops into the bottom-left corner, `Waltz` settles atop `Lime`, and `Trail` descends naturally.
3. **Columns 4–6 — Bronze Free Release Near Top of Screen**:
   - **Before**: Releasing `Bronze` in upper empty air forced an unwanted smooth return back down to the bottom row (`_return_bubble`).
   - **After**: Both `Copper` (upper-right release) and `Bronze` (top-center release) fall naturally from their drop points under gravity, deflect off lower bubbles, bounce softly, and settle on top of the pile with **35 moves untouched**.
