extends RefCounted

## Phase 2 scene test (AC-2.4): Verify tools/ui_gallery.tscn renders every
## component without clipping at 130% text scale and Easy-Read across 375x667 and 1024x1366.

const GALLERY_SCENE := "res://tools/ui_gallery.tscn"
const EASY_READ_FONT := "res://ark/fonts/AtkinsonHyperlegible-Regular.ttf"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("TEXT_FIT_FAIL: %s" % msg)


func _collect_labels_and_buttons(node: Node, labels: Array[Label], buttons: Array[Button]) -> void:
	if node is Control and not (node as Control).visible:
		return
	if node is Label:
		labels.append(node as Label)
	elif node is Button:
		buttons.append(node as Button)
	for ch in node.get_children():
		_collect_labels_and_buttons(ch, labels, buttons)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(GALLERY_SCENE) or not ResourceLoader.exists(EASY_READ_FONT):
		_chk(false, "ui_gallery.tscn and AtkinsonHyperlegible-Regular.ttf exist")
		return {"passed": _passed, "failed": _failed}

	var acc := tree.root.get_node_or_null("/root/AccessibilityService")
	_chk(acc != null, "AccessibilityService autoload registered")
	if acc == null:
		return {"passed": _passed, "failed": _failed}

	var packed := load(GALLERY_SCENE) as PackedScene
	_chk(packed != null, "ui_gallery.tscn loads cleanly")
	if packed == null:
		return {"passed": _passed, "failed": _failed}

	acc.call("set_easy_read", true)
	acc.call("set_text_scale", 130)

	for sz: Vector2i in [Vector2i(375, 667), Vector2i(1024, 1366)]:
		tree.root.size = sz
		var gallery := packed.instantiate() as Control
		gallery.size = Vector2(sz)
		tree.root.add_child(gallery)
		if gallery.has_method("set_viewport_size_override"):
			gallery.call("set_viewport_size_override", Vector2(sz))
		await tree.process_frame
		await tree.process_frame
		await tree.process_frame

		var labels: Array[Label] = []
		var buttons: Array[Button] = []
		_collect_labels_and_buttons(gallery, labels, buttons)
		_chk(labels.size() >= 10 and buttons.size() >= 5, "Gallery %dx%d populated (%d labels, %d buttons)" % [sz.x, sz.y, labels.size(), buttons.size()])

		var clipped_labels := 0
		for lbl in labels:
			if lbl.text.strip_edges() == "":
				continue
			if lbl.get_line_count() > lbl.get_visible_line_count():
				clipped_labels += 1
				push_error("CLIPPED_LABEL (%dx%d): '%s' lines=%d visible=%d size=%s" % [sz.x, sz.y, lbl.text, lbl.get_line_count(), lbl.get_visible_line_count(), lbl.size])
			if lbl.autowrap_mode == TextServer.AUTOWRAP_OFF:
				var min_w := lbl.get_minimum_size().x
				if min_w > lbl.size.x + 2.0:
					clipped_labels += 1
					push_error("OVERFLOW_LABEL (%dx%d): '%s' min_w=%.1f size_x=%.1f" % [sz.x, sz.y, lbl.text, min_w, lbl.size.x])
		_chk(clipped_labels == 0, "Zero clipped/overflowed labels at %dx%d (clipped=%d)" % [sz.x, sz.y, clipped_labels])

		var clipped_buttons := 0
		for btn in buttons:
			if btn.size.y < 44.0 or btn.size.x < 44.0:
				clipped_buttons += 1
				push_error("SMALL_BUTTON (%dx%d): '%s' size=%s" % [sz.x, sz.y, btn.text, btn.size])
			if btn.text.strip_edges() != "":
				var min_sz := btn.get_minimum_size()
				if min_sz.x > btn.size.x + 2.0:
					clipped_buttons += 1
					push_error("OVERFLOW_BUTTON (%dx%d): '%s' min_w=%.1f size_x=%.1f" % [sz.x, sz.y, btn.text, min_sz.x, btn.size.x])
		_chk(clipped_buttons == 0, "Zero clipped/undersized buttons at %dx%d (issues=%d)" % [sz.x, sz.y, clipped_buttons])

		gallery.queue_free()
		await tree.process_frame
		await tree.process_frame

	acc.call("set_easy_read", false)
	acc.call("set_text_scale", 100)
	return {"passed": _passed, "failed": _failed}
