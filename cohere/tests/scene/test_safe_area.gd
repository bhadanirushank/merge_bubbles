extends RefCounted

## Phase 2 scene test (AC-2.5): Verify BottomSheet keeps all content and
## controls strictly inside safe-area bounds when debug insets are active.

const BOTTOM_SHEET_SCENE := "res://ark/ui/components/bottom_sheet.tscn"
const ARK_BUTTON_SCENE := "res://ark/ui/components/ark_button.tscn"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("SAFE_AREA_FAIL: %s" % msg)


func _collect_buttons(node: Node, out: Array[Control]) -> void:
	if node is Control and not (node as Control).visible:
		return
	if node is BaseButton:
		out.append(node as Control)
	for ch in node.get_children():
		_collect_buttons(ch, out)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(BOTTOM_SHEET_SCENE) or not ResourceLoader.exists(ARK_BUTTON_SCENE):
		_chk(false, "BottomSheet and ArkButton scenes exist")
		return {"passed": _passed, "failed": _failed}

	var packed_sheet := load(BOTTOM_SHEET_SCENE) as PackedScene
	var packed_btn := load(ARK_BUTTON_SCENE) as PackedScene
	_chk(packed_sheet != null and packed_btn != null, "BottomSheet and ArkButton load cleanly")
	if packed_sheet == null or packed_btn == null:
		return {"passed": _passed, "failed": _failed}

	var host := Control.new()
	var vp_size := Vector2(390, 844)
	host.size = vp_size
	tree.root.size = Vector2i(390, 844)
	tree.root.add_child(host)

	var sheet := packed_sheet.instantiate() as Control
	host.add_child(sheet)
	sheet.call("set_debug_safe_insets", 59, 34, 12, 12)
	sheet.call("set_title", "Safe Area Sheet")

	var content_btn := packed_btn.instantiate() as Button
	content_btn.text = "Confirm Action"
	sheet.call("add_content", content_btn)
	sheet.call("open_sheet", true)

	await tree.process_frame
	await tree.process_frame
	await tree.process_frame

	var card := sheet.call("get_sheet_panel") as Control
	_chk(card != null, "BottomSheet exposes sheet panel")
	if card != null:
		var card_rect := card.get_global_rect()
		var safe_top := 59.0
		var safe_bottom := vp_size.y - 34.0
		var safe_h := safe_bottom - safe_top
		_chk(card_rect.position.y >= safe_top - 0.5, "Sheet top %.1f >= safe top %.1f" % [card_rect.position.y, safe_top])
		_chk(card_rect.end.y <= vp_size.y + 0.5, "Sheet frame reaches bottom edge cleanly")
		_chk(card_rect.size.y <= safe_h * 0.92 + 34.0 + 1.0, "Sheet body respects 92%% max height rule")

		var controls: Array[Control] = []
		_collect_buttons(card, controls)
		_chk(controls.size() >= 2, "Sheet has close + content controls (found=%d)" % controls.size())
		for c in controls:
			var r := c.get_global_rect()
			_chk(r.position.y >= safe_top - 0.5, "Control '%s' top %.1f >= safe_top %.1f" % [c.name, r.position.y, safe_top])
			_chk(r.end.y <= safe_bottom + 0.5, "Control '%s' bottom %.1f <= safe_bottom %.1f" % [c.name, r.end.y, safe_bottom])
			_chk(r.position.x >= 12.0 - 0.5, "Control '%s' left %.1f >= safe_left 12" % [c.name, r.position.x])
			_chk(r.end.x <= vp_size.x - 12.0 + 0.5, "Control '%s' right %.1f <= safe_right %.1f" % [c.name, r.end.x, vp_size.x - 12.0])

	host.queue_free()
	await tree.process_frame
	await tree.process_frame
	return {"passed": _passed, "failed": _failed}
