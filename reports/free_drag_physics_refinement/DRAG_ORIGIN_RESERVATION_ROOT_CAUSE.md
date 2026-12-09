# Drag-Origin Reservation Root Cause Analysis (Part B)

## 1. Defect Observed (`Screen Recording 2026-12-09 094536.mp4` & `before_refinement.mp4`)

- **Metadata**: `536 x 988`, `30.0 FPS`, `19.77s`.
- **Copper Scenario Defect**: When dragging `Copper` from the bottom-left corner, its original circular slot stayed visibly hollow underneath stacked neighbors (`Lime`, `Waltz`, `Trail`), preventing upper bubbles from descending into the vacated space while held.
- **Bronze Scenario Defect**: When dragging `Bronze` into open upper gameplay space and releasing, `Bronze` snapped smoothly back down to its previous bottom-row slot instead of remaining released and falling naturally under gravity.

## 2. Exact Source-Code Root Causes Identified

1. **Invisible Origin Collider During Active Drag (`cohere/scripts/game/drag_session.gd` & `board_controller.gd`)**:
   - `DragSession.capture()` initialized `s.slot_reserved = true`.
   - `BoardController._physics_process()` appended `drag_session.origin_pos` to `reserved_slots` (`line 1057`) and applied normal repulsion forces against all non-dragging bubbles (`lines 1187-1199`), functioning as an invisible solid sphere blocking gravity.
2. **Transitive Support Chain Not Immediately Woken (`BoardController._begin_pointer`)**:
   - Only `_wake_near(hit.position, hit.radius * 4.0)` was called without walking transitive upward contacts resting atop the lifted bubble.
3. **Empty-Space Drop Routed Back to Origin (`BoardController._end_pointer`)**:
   - When `target == null` (dropped in open empty air), `_end_pointer()` unconditionally transitioned to `DragSession.State.CANCELLED` and called `_return_bubble(...)`, invoking `play_return_to_origin()` and `_returning_slots`.
4. **Restrictive Playable Release Check**:
   - Releasing slightly above `play_bounds.position.y` near the top HUD could fall outside `play_bounds.grow(10.0)` and trigger cancellation instead of a top-of-screen free drop.

## 3. Structural Resolution

- Changed `DragSession.slot_reserved` default to `false` and removed all active/returning invisible `reserved_slots` obstacles from `BoardController._physics_process()`.
- Preserved `DragSession.origin_pos` strictly as historical metadata for `OUTCOME B` (invalid-merge rejection) and `OUTCOME E` (interrupted/cancelled drag).
- Added `_collect_upper_contact_chain()` and `_wake_unsupported_and_near()` in `BoardController._begin_pointer()` so stacked neighbors immediately wake and fall under gravity while the supporting bubble is still held.
- Added safe collision-aware `_find_safe_return_pos()` for `OUTCOME B` so if another bubble filled the vacated origin during drag, the rejected bubble returns smoothly to the closest open space without overlapping or teleporting neighbors.
