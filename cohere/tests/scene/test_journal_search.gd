extends RefCounted

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"
const JournalScript := preload("res://ark/systems/journal/word_journal_service.gd")

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("JOURNAL_SCENE_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0
	var gm := tree.root.get_node_or_null("/root/GameManager")
	var orig_state: Dictionary = (gm.get("state") as Dictionary).duplicate(true) if gm != null and gm.get("state") is Dictionary else {}

	var st := SaveService.default_data(1700000000)
	st["onboarding_done"] = true
	st["returning_sheet_seen"] = true
	JournalScript.record_discovered_card(st, "Tide Pool", ["Shell", "Kelp", "Crab"], "ocean", 1)
	JournalScript.record_discovered_card(st, "Ember Forge", ["Ash", "Magma", "Cinder"], "fire", 12)
	if gm != null:
		gm.set("state", st)
		gm.call("emit_all")

	var packed := load(SHELL_SCENE) as PackedScene
	var shell := packed.instantiate() as Control
	tree.root.add_child(shell)
	shell.call("set_viewport_size_override", Vector2(390, 844))
	shell.call("on_enter", {"tab": 3, "onboarding_just_completed": true})
	await tree.process_frame
	await tree.process_frame

	var search_edit := shell.find_child("JournalSearchInput", true, false) as LineEdit
	_chk(search_edit != null, "Journal tab exposes JournalSearchInput LineEdit")

	var cards_col := shell.find_child("JournalCardsList", true, false)
	var before_tiles := cards_col.find_children("*", "ArkCardTile", true, false) if cards_col != null else []
	_chk(before_tiles.size() == 2, "Journal shows both collected Word Cards initially (got %d)" % before_tiles.size())

	if search_edit != null:
		search_edit.text = "magma"
		search_edit.text_changed.emit("magma")
		await tree.process_frame
		await tree.process_frame
		var filtered_tiles := cards_col.find_children("*", "ArkCardTile", true, false) if cards_col != null else []
		_chk(filtered_tiles.size() == 1 and str(filtered_tiles[0].get("title")) == "Ember Forge", "Search 'magma' filters to Ember Forge")

	# Segment switching works without error
	var seg_ach := shell.find_child("JournalSeg_achievements", true, false) as BaseButton
	var seg_stats := shell.find_child("JournalSeg_stats", true, false) as BaseButton
	_chk(seg_ach != null and seg_stats != null, "Journal exposes segment buttons")
	if seg_ach != null:
		seg_ach.pressed.emit()
		await tree.process_frame

	shell.queue_free()
	await tree.process_frame
	if gm != null and not orig_state.is_empty():
		gm.set("state", orig_state)
		gm.call("emit_all")

	return {"passed": _passed, "failed": _failed}
