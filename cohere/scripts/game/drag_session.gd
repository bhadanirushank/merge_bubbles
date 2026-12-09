class_name DragSession
extends RefCounted

## Pre-drag snapshot and state machine for one bubble drag gesture.
## Tracks historical origin for invalid-merge/cancel return without reserving empty board space.

enum State {
	IDLE,
	PICKED_UP,
	DRAGGING,
	VALIDATING_DROP,
	MERGING,
	MERGE_COMPLETE,
	FREE_RELEASED,
	REJECTED,
	RETURNING_TO_ORIGIN,
	CANCELLED,
}

var bubble_id: int = -1
var pointer_id: int = -1

var origin_global_pos := Vector2.ZERO
var origin_pos := Vector2.ZERO
var origin_rotation: float = 0.0
var origin_scale := Vector2.ONE
var origin_radius: float = 48.0
var origin_z_index: int = 1
var origin_collision_enabled: bool = true
var origin_words := PackedStringArray()
var origin_set_id: String = ""

var drag_start_pos := Vector2.ZERO
var drag_offset := Vector2.ZERO
var moved_beyond_tap: bool = false
var slot_reserved: bool = false
var drop_target_id: int = -1
var state: State = State.IDLE


static func capture(ent: BubbleEntity, local_pointer: Vector2, p_id: int) -> DragSession:
	var s := DragSession.new()
	s.bubble_id = ent.bubble_id
	s.pointer_id = p_id
	s.origin_global_pos = ent.global_position
	s.origin_pos = ent.position
	s.origin_rotation = ent.rotation
	s.origin_scale = Vector2.ONE
	s.origin_radius = ent.radius
	s.origin_z_index = 1
	s.origin_collision_enabled = true
	s.origin_words = ent.words.duplicate()
	s.origin_set_id = ent.set_id
	s.drag_start_pos = local_pointer
	s.drag_offset = ent.position - local_pointer
	s.moved_beyond_tap = false
	s.slot_reserved = false
	s.state = State.PICKED_UP
	return s


func transition_to(next_state: State) -> bool:
	match state:
		State.IDLE:
			if next_state == State.PICKED_UP:
				state = next_state
				return true
		State.PICKED_UP:
			if next_state in [State.DRAGGING, State.VALIDATING_DROP, State.FREE_RELEASED, State.CANCELLED]:
				state = next_state
				return true
		State.DRAGGING:
			if next_state in [State.VALIDATING_DROP, State.FREE_RELEASED, State.CANCELLED]:
				state = next_state
				return true
		State.VALIDATING_DROP:
			if next_state in [State.MERGING, State.FREE_RELEASED, State.REJECTED, State.CANCELLED]:
				state = next_state
				return true
		State.MERGING:
			if next_state in [State.MERGE_COMPLETE, State.IDLE]:
				state = next_state
				return true
		State.MERGE_COMPLETE, State.FREE_RELEASED:
			if next_state == State.IDLE:
				state = next_state
				return true
		State.REJECTED, State.CANCELLED:
			if next_state in [State.RETURNING_TO_ORIGIN, State.IDLE]:
				state = next_state
				return true
		State.RETURNING_TO_ORIGIN:
			if next_state == State.IDLE:
				state = next_state
				return true
	return false
