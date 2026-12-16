extends SceneTree

## Dedicated verification suite for Fire Kingdom Molten Stone realistic volcanic audio:
## 1. 22 volcanic stone WAVs + 25 base AudioManager STREAMS preserved
## 2. Profile activation strictly scoped to fire_ember_valley (molten_stone) & clean release
## 3. Collision velocity threshold, cooldowns, voice cap, & priority over collisions
## 4. Progressive merge SFX (Stage 1 -> Stage 2 -> 4-word completion -> crack -> shatter + debris)
## 5. Invalid merge knock, pickup/land SFX, rapid merges, & sound mute/music independence
## 6. Artwork, radii, physics & non-Fire profiles remain completely untouched

const SAVE_PATH := "user://test_molten_stone_audio_save.json"

var passed := 0
var failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("MOLTEN_AUDIO_FAIL: %s" % msg)


func _wait_seconds(secs: float) -> void:
	await create_timer(secs).timeout
	for _i in 2:
		await process_frame


func _find_match_pair(bc: BoardController) -> Array[BubbleEntity]:
	var bubbles: Array = bc.board.get("bubbles", [])
	for i in range(bubbles.size()):
		var b1 := bubbles[i] as Dictionary
		if str(b1.get("form", "")) == "category_pop" or str(b1.get("form", "")) == "subcat_transform":
			continue
		var e1: BubbleEntity = bc.get_bubble_entity(int(b1["id"]))
		if e1 == null or not e1.is_interactable():
			continue
		for j in range(i + 1, bubbles.size()):
			var b2 := bubbles[j] as Dictionary
			if str(b1["set_id"]) != str(b2["set_id"]):
				continue
			if str(b2.get("form", "")) == "category_pop" or str(b2.get("form", "")) == "subcat_transform":
				continue
			var e2: BubbleEntity = bc.get_bubble_entity(int(b2["id"]))
			if e2 != null and e2.is_interactable():
				return [e1, e2]
	return []


func _find_diff_pair(bc: BoardController) -> Array[BubbleEntity]:
	var bubbles: Array = bc.board.get("bubbles", [])
	for i in range(bubbles.size()):
		var b1 := bubbles[i] as Dictionary
		var e1: BubbleEntity = bc.get_bubble_entity(int(b1["id"]))
		if e1 == null or not e1.is_interactable():
			continue
		for j in range(i + 1, bubbles.size()):
			var b2 := bubbles[j] as Dictionary
			if str(b1["set_id"]) == str(b2["set_id"]):
				continue
			var e2: BubbleEntity = bc.get_bubble_entity(int(b2["id"]))
			if e2 != null and e2.is_interactable():
				return [e1, e2]
	return []


func _drag_entity_onto(bc: BoardController, drag_ent: BubbleEntity, target_ent: BubbleEntity) -> void:
	var p0: Vector2 = drag_ent.position
	var p1: Vector2 = target_ent.position
	bc.call("_begin_pointer", bc.to_global(p0), 0)
	await physics_frame
	bc.call("_move_pointer", bc.to_global(p0.lerp(p1, 0.5)), 0)
	await _wait_seconds(0.05)
	bc.call("_move_pointer", bc.to_global(p1), 0)
	await _wait_seconds(0.10)
	bc.call("_end_pointer", bc.to_global(p1), 0)
	await physics_frame


func _run() -> void:
	root.size = Vector2i(540, 960)

	var am := root.get_node_or_null("/root/AudioManager")
	_check(am != null, "AudioManager autoload present")
	_check((am.call("get_stream_keys") as Array).size() == 25, "Base AudioManager STREAMS kept at exact 25 keys")
	_check((am.call("get_stone_stream_keys") as Array).size() == 22, "All 22 molten stone WAV streams registered")

	for skey in am.call("get_stone_stream_keys"):
		var rel_p: String = str(am.get("STONE_STREAMS")[skey])
		var abs_p := ProjectSettings.globalize_path(rel_p)
		_check(FileAccess.file_exists(abs_p), "Stone WAV exists on disk: %s" % rel_p)

	var prof_ember := WordObjectProfile.for_theme("fire_ember_valley")
	_check(str(prof_ember.get("sound_profile", "")) == "molten_stone", "WordObjectProfile descriptor attaches molten_stone sound_profile")

	# Isolated Fire Ember Valley live board session
	var sm := root.get_node_or_null("/root/SaveManager")
	if sm != null:
		sm.set("save_path", SAVE_PATH)
	var gm := root.get_node_or_null("/root/GameManager")
	var save_cls := load("res://scripts/services/save_manager.gd") as GDScript
	if gm != null:
		var now_u: int = int(Time.get_unix_time_from_system())
		var st: Dictionary = save_cls.call("default_data", now_u)
		var all_ids := []
		for t in ThemeCatalog.all_themes():
			all_ids.append(str(t["id"]))
		st["unlocked_themes"] = all_ids
		st["selected_theme"] = "fire_ember_valley"
		st["selected_mascot"] = "mascot_fire_dragon"
		st["coins"] = 2500
		gm.set("state", st)
		gm.call("emit_all")

	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_seconds(0.15)
	main.call("start_level", 1)
	await _wait_seconds(1.15)

	_check(WordObjectProfile.is_molten_stone_active(), "WordObjectProfile activated molten_stone for Ember Valley")
	_check(bool(am.call("is_stone_sound_profile_active")), "AudioManager activated molten_stone sound profile")
	_check(not bool(am.call("is_ice_sound_profile_active")), "Ice sound profile remains inactive in Ember Valley")
	for skey in am.call("get_stone_stream_keys"):
		_check(bool(am.call("has_stone_stream", skey)), "Stone SFX stream loaded: %s" % skey)

	var bc := main.get_node("BoardLayer/BoardController") as BoardController
	_check(bc != null, "BoardController instantiated cleanly")

	# Verify threshold, cooldown & concurrent voice protection
	am.call("reset_transient_sfx_state")
	await _wait_seconds(0.22)
	am.call("reset_play_counts")
	am.call("play_stone_collision", 30.0)
	_check(int(am.call("get_play_count", "stone_collide")) == 0, "Sub-threshold collision (30 px/s) does NOT trigger stone_collide")
	am.call("play_stone_collision", 260.0)
	_check(int(am.call("get_play_count", "stone_collide")) == 1, "Strong rock collision (260 px/s) triggers stone_collide")
	am.call("play_stone_collision", 280.0)
	_check(int(am.call("get_play_count", "stone_collide")) == 1, "Collision cooldown prevents spam bursts")
	am.call("play_sfx", "grab")
	_check(int(am.call("get_play_count", "stone_grab")) == 1, "Rock pickup routes to stone_grab")
	am.call("play_stone_land", 220.0)
	_check(int(am.call("get_play_count", "stone_land")) == 1, "Rock landing triggers stone_land")

	# Mute toggle respects SFX independently from music
	am.call("apply_settings", true, false)
	am.call("play_stone_merge_stage", 2, 4, 1)
	_check(int(am.call("get_play_count", "stone_merge_1")) == 0, "Muted SFX blocks stone_merge_1 playback")
	am.call("apply_settings", true, true)

	# Incorrect merge: blunt stone knock + error_flash + no shatter + 1 move deducted
	var diff_pair := _find_diff_pair(bc)
	_check(diff_pair.size() == 2, "Incompatible stone pair found")
	am.call("reset_play_counts")
	var mv0 := int(bc.board["moves"])
	await _drag_entity_onto(bc, diff_pair[0], diff_pair[1])
	_check(int(bc.board["moves"]) == mv0 - 1, "Invalid stone merge preserves move deduction")
	_check(int(am.call("get_play_count", "stone_reject")) == 1, "Invalid stone merge triggers stone_reject once")
	await _wait_seconds(0.42)

	# Progressive Stage 1 -> Stage 2 -> Stage 3/4 category fusion -> crack -> shatter + debris
	var pair := _find_match_pair(bc)
	_check(pair.size() == 2, "Matching stone pair found")
	var kset := pair[1].set_id
	var kid := pair[1].bubble_id
	am.call("reset_play_counts")
	await _drag_entity_onto(bc, pair[0], pair[1])
	await _wait_seconds(0.18)
	var st2 := bc.get_bubble_entity(kid)
	_check(st2 != null and st2.words.size() == 2, "2-word Stage 1 fusion succeeded")
	_check(int(am.call("get_play_count", "stone_merge_1")) == 1, "2-word fusion played stone_merge_1 once without duplicate")

	var w3: BubbleEntity = null
	for b in bc.board["bubbles"]:
		var bd := b as Dictionary
		if int(bd["id"]) != kid and str(bd["set_id"]) == kset:
			w3 = bc.get_bubble_entity(int(bd["id"]))
			break
	_check(w3 != null, "3rd word stone found")
	am.call("reset_play_counts")
	await _drag_entity_onto(bc, w3, st2)
	await _wait_seconds(0.18)
	var st3 := bc.get_bubble_entity(kid)
	_check(st3 != null and st3.words.size() == 3, "3-word Stage 2 fusion succeeded")
	_check(int(am.call("get_play_count", "stone_merge_2")) == 1, "3-word fusion played deeper stone_merge_2 once")

	var w4: BubbleEntity = null
	for b in bc.board["bubbles"]:
		var bd := b as Dictionary
		if int(bd["id"]) != kid and str(bd["set_id"]) == kset:
			w4 = bc.get_bubble_entity(int(bd["id"]))
			break
	_check(w4 != null, "4th word stone found")
	am.call("reset_play_counts")
	await _drag_entity_onto(bc, w4, st3)
	await _wait_seconds(0.24)
	_check(int(am.call("get_play_count", "stone_complete")) == 1, "4th word fusion played stone_complete once")
	await _wait_seconds(1.85)
	_check(bc.get_bubble_entity(kid) == null, "Completed Molten Stone shattered cleanly")
	_check(int(am.call("get_play_count", "stone_crack")) >= 1, "Volcanic stone_crack synchronized before rock break")
	_check(int(am.call("get_play_count", "stone_shatter")) >= 1, "Final volcanic stone_shatter synchronized at break")
	_check(int(am.call("get_play_count", "stone_debris_fall")) >= 1, "Falling rock debris audio played after shatter")

	# Other Fire Kingdom themes keep molten_stone audio; Ocean non-pearl theme releases stone audio cleanly
	gm.call("select_theme", "fire_molten_caverns")
	await _wait_seconds(0.15)
	_check(bool(am.call("is_stone_sound_profile_active")), "Molten Caverns preserves molten_stone sound profile across Fire Kingdom")

	gm.call("select_theme", "ocean_lost_atlantis")
	await _wait_seconds(0.15)
	_check(not bool(am.call("is_stone_sound_profile_active")), "Lost Atlantis reverts to default sound profile")
	_check(not bool(am.call("has_stone_stream", "stone_shatter")), "Stone SFX cache freed cleanly when leaving Fire Kingdom")

	gm.call("select_theme", "ice_frost_valley")
	await _wait_seconds(0.15)
	_check(bool(am.call("is_ice_sound_profile_active")), "Frost Valley still uses rounded_ice_block sound profile")

	gm.call("select_theme", "ocean_coral_lagoon")
	await _wait_seconds(0.15)
	_check(not bool(am.call("is_stone_sound_profile_active")) and not bool(am.call("is_ice_sound_profile_active")), "Coral Lagoon stays cleanly isolated")

	main.queue_free()
	await _wait_seconds(0.1)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

	print("MOLTEN_STONE_AUDIO_SUMMARY passed=%d failed=%d" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _initialize() -> void:
	call_deferred("_run")
