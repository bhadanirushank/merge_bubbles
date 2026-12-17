extends RefCounted

## Phase 5 scene test (AC-5.1): LevelGridSheet virtualized cell count stays
## <= (visible_rows + 2) * cols on large territories and 2,350-level range,
## adapts 5 cols (phone) / 6 cols (iPad), and recycles cells cleanly on scroll.

const GRID_SHEET_SCENE := "res://ark/ui/screens/voyage/level_grid_sheet.tscn"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("GRID_VIRT_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	_chk(ResourceLoader.exists(GRID_SHEET_SCENE), "level_grid_sheet.tscn exists")
	if not ResourceLoader.exists(GRID_SHEET_SCENE):
		return {"passed": _passed, "failed": _failed}

	var packed := load(GRID_SHEET_SCENE) as PackedScene
	_chk(packed != null, "LevelGridSheet loads cleanly")
	if packed == null:
		return {"passed": _passed, "failed": _failed}

	var orphan_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# 1) Phone viewport (390x844): 5 columns, largest territory (130 levels: 2221..2350)
	tree.root.size = Vector2i(390, 844)
	var host := Control.new()
	host.size = Vector2(390, 844)
	tree.root.add_child(host)

	var sheet := packed.instantiate() as Control
	host.add_child(sheet)
	sheet.call("set_viewport_size_override", Vector2(390, 844))
	sheet.call("set_debug_safe_insets", 47, 34, 0, 0)
	sheet.call("open_territory", "heaven_eternal_paradise")
	sheet.call("open_sheet", true)
	await tree.process_frame
	await tree.process_frame

	var cols_phone := int(sheet.call("get_columns"))
	var vis_rows_phone := int(sheet.call("get_visible_row_capacity"))
	var inst_cells_phone := int(sheet.call("get_instantiated_cell_count"))
	_chk(cols_phone == 5, "Phone LevelGrid uses 5 columns (got %d)" % cols_phone)
	_chk(vis_rows_phone >= 3, "Phone LevelGrid visible rows >= 3 (got %d)" % vis_rows_phone)
	var max_allowed_phone := (vis_rows_phone + 2) * cols_phone
	_chk(inst_cells_phone > 0 and inst_cells_phone <= max_allowed_phone, "Phone instantiated cells %d <= (visible %d + 2)*%d = %d" % [inst_cells_phone, vis_rows_phone, cols_phone, max_allowed_phone])
	_chk(inst_cells_phone < 130, "Phone LevelGrid virtualizes 130-level territory (instantiated=%d)" % inst_cells_phone)

	# Scroll to bottom and verify recycled cells bind to level 2350 without adding nodes
	sheet.call("scroll_to_level", 2350)
	await tree.process_frame
	await tree.process_frame
	var inst_after_scroll := int(sheet.call("get_instantiated_cell_count"))
	_chk(inst_after_scroll <= max_allowed_phone, "Instantiated cells stay <= %d after scroll (got %d)" % [max_allowed_phone, inst_after_scroll])
	var cell_2350: Variant = sheet.call("get_cell_for_level", 2350)
	_chk(cell_2350 != null, "Recycled pool binds cell for level 2350 at bottom")

	# 2) Stress test full 1..2350 range
	sheet.call("open_level_range", 1, 2350, "ocean", "All Levels")
	await tree.process_frame
	await tree.process_frame
	var inst_2350 := int(sheet.call("get_instantiated_cell_count"))
	_chk(inst_2350 <= max_allowed_phone, "2,350-level range still keeps <= %d cells (got %d)" % [max_allowed_phone, inst_2350])
	sheet.call("scroll_to_level", 1800)
	await tree.process_frame
	_chk(sheet.call("get_cell_for_level", 1800) != null, "Scrolling 2,350-level range recycles cleanly to level 1800")

	host.queue_free()
	await tree.process_frame
	await tree.process_frame

	# 3) iPad viewport (1024x1366): 6 columns
	tree.root.size = Vector2i(1024, 1366)
	var ipad_host := Control.new()
	ipad_host.size = Vector2(1024, 1366)
	tree.root.add_child(ipad_host)

	var ipad_sheet := packed.instantiate() as Control
	ipad_host.add_child(ipad_sheet)
	ipad_sheet.call("set_viewport_size_override", Vector2(1024, 1366))
	ipad_sheet.call("set_debug_safe_insets", 24, 20, 0, 0)
	ipad_sheet.call("open_territory", "heaven_eternal_paradise")
	ipad_sheet.call("open_sheet", true)
	await tree.process_frame
	await tree.process_frame

	var cols_ipad := int(ipad_sheet.call("get_columns"))
	var vis_rows_ipad := int(ipad_sheet.call("get_visible_row_capacity"))
	var inst_cells_ipad := int(ipad_sheet.call("get_instantiated_cell_count"))
	_chk(cols_ipad == 6, "iPad LevelGrid uses 6 columns (got %d)" % cols_ipad)
	_chk(inst_cells_ipad <= (vis_rows_ipad + 2) * cols_ipad, "iPad instantiated cells %d <= %d" % [inst_cells_ipad, (vis_rows_ipad + 2) * cols_ipad])

	ipad_host.queue_free()
	await tree.process_frame
	await tree.process_frame

	var orphan_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_chk(orphan_after - orphan_before <= 0, "LevelGridSheet leaves zero orphan nodes (delta=%d)" % (orphan_after - orphan_before))

	return {"passed": _passed, "failed": _failed}
