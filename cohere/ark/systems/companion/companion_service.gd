class_name CompanionService
extends RefCounted

## Phase 9 Companion perk management & start-of-level / in-level effects (spec §6.8).
## Strictly one active Companion perk applies at a time.


static func get_active_companion_id(state: Dictionary) -> String:
	var mid := str(state.get("companion", ""))
	if mid == "":
		return ""
	var roster: Variant = state.get("roster", [])
	if roster is Array and not (roster as Array).has(mid):
		return ""
	return mid


static func get_active_companion_meta(state: Dictionary) -> Dictionary:
	var mid := get_active_companion_id(state)
	if mid == "":
		return {}
	var meta := RosterService.get_friend(mid)
	if not meta.is_empty():
		return meta
	var fallback: Variant = state.get("companion_perk", {})
	if fallback is Dictionary:
		return (fallback as Dictionary).duplicate(true)
	return {}


static func set_companion(state: Dictionary, mascot_id: String) -> bool:
	if mascot_id == "":
		return false
	if not RosterService.is_unlocked(state, mascot_id):
		return false
	var meta := RosterService.get_friend(mascot_id)
	if meta.is_empty():
		return false
	state["companion"] = mascot_id
	state["companion_perk"] = meta
	return true


static func apply_start_perks(state: Dictionary, board: Dictionary) -> Dictionary:
	var out := {
		"applied": false,
		"companion_id": "",
		"perk_type": "",
		"extra_moves": 0,
		"revealed_id": -1,
		"cracked_id": -1,
	}
	var comp := get_active_companion_meta(state)
	if comp.is_empty() or board.is_empty():
		return out

	var perk_type := str(comp.get("perk_type", ""))
	var perk_val := maxi(int(comp.get("perk_value", 1)), 1)
	out["companion_id"] = str(comp.get("mascot_id", ""))
	out["perk_type"] = perk_type

	match perk_type:
		"extra_move":
			board["moves"] = int(board.get("moves", 0)) + perk_val
			if board.has("initial_moves"):
				board["initial_moves"] = int(board.get("initial_moves", 0)) + perk_val
			out["extra_moves"] = perk_val
			out["applied"] = true
		"reveal_hidden":
			var bubbles: Variant = board.get("bubbles", [])
			if bubbles is Array:
				var arr := bubbles as Array
				for i in arr.size():
					var b: Dictionary = arr[i] as Dictionary
					if bool(b.get("hidden", false)):
						b["hidden"] = false
						arr[i] = b
						out["revealed_id"] = int(b.get("id", -1))
						out["applied"] = true
						break
		"crack_frozen":
			var bubbles2: Variant = board.get("bubbles", [])
			if bubbles2 is Array:
				var arr2 := bubbles2 as Array
				for i in arr2.size():
					var b2: Dictionary = arr2[i] as Dictionary
					var fl := int(b2.get("frozen_layers", 0))
					if fl > 0:
						b2["frozen_layers"] = maxi(fl - perk_val, 0)
						arr2[i] = b2
						out["cracked_id"] = int(b2.get("id", -1))
						out["applied"] = true
						break
		_:
			pass

	return out


static func can_use_free_lantern(state: Dictionary, session_meta: Dictionary) -> bool:
	var comp := get_active_companion_meta(state)
	if str(comp.get("perk_type", "")) != "free_lantern":
		return false
	return not bool(session_meta.get("free_lantern_used", false))


static func consume_free_lantern(state: Dictionary, session_meta: Dictionary) -> bool:
	if not can_use_free_lantern(state, session_meta):
		return false
	session_meta["free_lantern_used"] = true
	return true
