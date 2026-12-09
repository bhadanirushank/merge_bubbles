# Support Removal & Dynamic Drag Physics Results

## 1. Test Coverage Summary (`cohere/tests/test_free_drag_physics.gd`)

Executed headless under Godot `v4.7.2.stable` against `Level 2` and `HomeView`:

1. **Mandatory Copper Scenario (`2.0s` active hold)**:
   - Located `Copper` in `Level 2` with stacked upper dependents (`Lime`, `Waltz`, `Trail`).
   - Verified `DragSession.slot_reserved == false` on pickup.
   - Held `Copper` in the upper-right area for `120` physics ticks (`2.0s`) without releasing.
   - **Result**: Stacked dependents woke immediately, descended `>= 28.0 px` under gravity, and filled `Copper`'s vacated space naturally while `Copper` remained held.
   - Tested `OUTCOME B` while `Copper`'s origin stayed occupied (invalid merge onto `Lemon`): `1` move deducted, `deep_ov <= 2.0 px` (returned cleanly to a safe unobstructed spot without teleporting the new occupant).

2. **Mandatory Bronze Scenario (Left / Center / Right Top-of-Screen Free Releases)**:
   - Released `Bronze` freely in upper empty air (`play_bounds.position.y + 44.0`) at `x = 0.22`, `0.52`, and `0.78` of board width.
   - **Result**: Every release deducted `0` moves, preserved `streak`, played `0` error SFX, skipped any return-to-origin tween, fell smoothly `> 110.0 px` downward under gravity, bounced softly, and settled with `is_supported == true` and `is_sleeping == true`.

3. **Randomized Stress Coverage**:
   - **54** randomized `OUTCOME C` empty-space drops (including near upper HUD edge): all fell downward toward supported rest with `0` moves spent, `0` errors played, and `0` out-of-bounds escapes.
   - **52** randomized support-removal drag pickups: immediate wake verified for upper dependents on tick 1 (`not deps[0].is_sleeping`) followed by natural dynamic settling with zero stalled mid-air bubbles.
