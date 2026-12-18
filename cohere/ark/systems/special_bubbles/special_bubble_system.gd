class_name SpecialBubbleSystem
extends RefCounted

## Phase 7 Realm Special Bubbles (spec §6.3):
## Completing 2 categories in a row without a rejected merge spawns 1 Special Bubble
## in the Toolbelt tray (max 1 held; consumed in this level only; never saved).

signal special_spawned(kind: String)
signal special_consumed(kind: String)

const REALM_KINDS := {
	"ocean": "pearl_pulse",
	"fire": "ember_burst",
	"ice": "frost_hold",
	"heaven": "sky_breeze",
}

const KIND_META := {
	"pearl_pulse": {
		"title": "Pearl Pulse",
		"desc": "Auto-merges one word into its best group.",
		"realm": "ocean",
		"icon_path": "res://assets/textures/ui_hud/ui_booster_link.png",
	},
	"ember_burst": {
		"title": "Ember Burst",
		"desc": "Breaks one Frozen or Locked bubble.",
		"realm": "fire",
		"icon_path": "res://assets/textures/ui_hud/ui_booster_hammer.png",
	},
	"frost_hold": {
		"title": "Frost Hold",
		"desc": "Adds +3 Wind moves.",
		"realm": "ice",
		"icon_path": "res://assets/textures/ui_hud/ui_moves_arrows.png",
	},
	"sky_breeze": {
		"title": "Sky Breeze",
		"desc": "Reveals Hidden and unscrambles bubbles.",
		"realm": "heaven",
		"icon_path": "res://assets/textures/ui_hud/ui_booster_hint.png",
	},
}

var realm: String = "ocean"
var consecutive_categories: int = 0
var held_kind: String = ""


func _init(p_realm: String = "ocean") -> void:
	set_realm(p_realm)


func set_realm(p_realm: String) -> void:
	var r := p_realm.to_lower()
	realm = r if REALM_KINDS.has(r) else "ocean"


func reset() -> void:
	consecutive_categories = 0
	held_kind = ""


static func kind_for_realm(p_realm: String) -> String:
	return str(REALM_KINDS.get(p_realm.to_lower(), "pearl_pulse"))


static func get_special_meta(kind: String) -> Dictionary:
	var raw: Variant = KIND_META.get(kind, {})
	if raw is Dictionary:
		return (raw as Dictionary).duplicate(true)
	return {}


func on_category_completed() -> String:
	var cfg := EconomyService.get_config()
	if held_kind != "":
		return ""
	consecutive_categories += 1
	if consecutive_categories >= maxi(cfg.special_bubble_consecutive_categories, 1):
		consecutive_categories = 0
		held_kind = kind_for_realm(realm)
		special_spawned.emit(held_kind)
		return held_kind
	return ""


func on_merge_rejected() -> void:
	consecutive_categories = 0


func has_held() -> bool:
	return held_kind != ""


func consume_held() -> String:
	if held_kind == "":
		return ""
	var out := held_kind
	held_kind = ""
	consecutive_categories = 0
	special_consumed.emit(out)
	return out


static func apply_to_board(board: Dictionary, kind_or_realm: String) -> Dictionary:
	if board.is_empty() or str(board.get("status", "")) != "playing":
		return {"applied": false, "board": board, "reason": "not_playing"}

	var kind := kind_or_realm.to_lower()
	if REALM_KINDS.has(kind):
		kind = str(REALM_KINDS[kind])

	match kind:
		"pearl_pulse":
			return _apply_pearl_pulse(board, false)
		"ember_burst":
			return _apply_ember_burst(board)
		"frost_hold":
			return _apply_frost_hold(board)
		"sky_breeze":
			return _apply_sky_breeze(board)
		_:
			return {"applied": false, "board": board, "reason": "unknown_kind"}


static func _apply_pearl_pulse(board: Dictionary, is_fallback: bool) -> Dictionary:
	var res: Dictionary = MergeRuleEngine.apply_booster_compass(board)
	var events: Array = res.get("events", [])
	if events.is_empty() or str((events[0] as Dictionary).get("type", "")) == "booster_failed":
		return {
			"applied": false,
			"board": board,
			"effect": "pearl_pulse",
			"used_fallback": is_fallback,
			"reason": "no_pair",
		}
	var ev0: Dictionary = events[0]
	return {
		"applied": true,
		"board": res["board"],
		"events": events,
		"effect": "pearl_pulse",
		"used_fallback": is_fallback,
		"merged_keep_id": int(ev0.get("keep_id", -1)),
		"merged_drop_id": int(ev0.get("removed_id", -1)),
		"changed_ids": [int(ev0.get("keep_id", -1))],
		"moves_added": 0,
	}


static func _apply_ember_burst(board: Dictionary) -> Dictionary:
	var next: Dictionary = MergeRuleEngine.serialize_board(board)
	var bubbles: Array = next.get("bubbles", [])
	var target_idx := -1
	var target_id := -1
	for i in bubbles.size():
		var bd: Dictionary = bubbles[i]
		if int(bd.get("frozen_layers", 0)) > 0 or bool(bd.get("locked", false)):
			target_idx = i
			target_id = int(bd.get("id", -1))
			break
	if target_idx < 0:
		return _apply_pearl_pulse(board, true)

	var target: Dictionary = bubbles[target_idx]
	target["frozen_layers"] = 0
	target["locked"] = false
	bubbles[target_idx] = target
	next["bubbles"] = bubbles
	return {
		"applied": true,
		"board": next,
		"events": [{"type": "modifier_updated", "id": target_id}],
		"effect": "ember_burst",
		"used_fallback": false,
		"changed_ids": [target_id],
		"moves_added": 0,
	}


static func _apply_frost_hold(board: Dictionary) -> Dictionary:
	var cfg := EconomyService.get_config()
	var added := maxi(cfg.frost_hold_bonus_moves, 1)
	var next: Dictionary = MergeRuleEngine.serialize_board(board)
	next["moves"] = int(next.get("moves", 0)) + added
	next["status"] = "playing"
	return {
		"applied": true,
		"board": next,
		"events": [{"type": "bonus_moves", "added": added}],
		"effect": "frost_hold",
		"used_fallback": false,
		"changed_ids": [],
		"moves_added": added,
	}


static func _apply_sky_breeze(board: Dictionary) -> Dictionary:
	var next: Dictionary = MergeRuleEngine.serialize_board(board)
	var changed_ids: Array[int] = []
	var bubbles: Array = next.get("bubbles", [])
	for i in bubbles.size():
		var bd: Dictionary = bubbles[i]
		var bid := int(bd.get("id", -1))
		var touched := false
		if bool(bd.get("hidden", false)):
			bd["hidden"] = false
			touched = true
		if bool(bd.get("scrambled", false)):
			bd["scrambled"] = false
			touched = true
		if touched:
			bubbles[i] = bd
			changed_ids.append(bid)
	next["bubbles"] = bubbles

	if changed_ids.is_empty():
		var cfg := EconomyService.get_config()
		var added := maxi(cfg.sky_breeze_fallback_moves, 1)
		next["moves"] = int(next.get("moves", 0)) + added
		next["status"] = "playing"
		return {
			"applied": true,
			"board": next,
			"events": [{"type": "bonus_moves", "added": added}],
			"effect": "sky_breeze",
			"used_fallback": true,
			"changed_ids": [],
			"moves_added": added,
		}

	var evs: Array = []
	for cid in changed_ids:
		evs.append({"type": "modifier_updated", "id": cid})
	return {
		"applied": true,
		"board": next,
		"events": evs,
		"effect": "sky_breeze",
		"used_fallback": false,
		"changed_ids": changed_ids,
		"moves_added": 0,
	}
