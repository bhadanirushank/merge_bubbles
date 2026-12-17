extends RefCounted

## Phase 3 scene test (AC-3.4): Verify ArkShell keeps ResourceBar, TabBar, and
## visible controls inside debug safe-area insets across 375x667, 390x844,
## 430x932, and 1024x1366.

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("SHELL_SAFE_AREA_FAIL: %s" % msg)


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

	if not ResourceLoader.exists(SHELL_SCENE):
		_chk(false, "ArkShell scene exists at %s" % SHELL_SCENE)
		return {"passed": _passed, "failed": _failed}

	var packed := load(SHELL_SCENE) as PackedScene
	_chk(packed != null, "ArkShell loads cleanly")
	if packed == null:
		return {"passed": _passed, "failed": _failed}

	var viewports := [
		{"size": Vector2i(375, 667), "top": 47, "bottom": 34},
		{"size": Vector2i(390, 844), "top": 47, "bottom": 34},
		{"size": Vector2i(430, 932), "top": 59, "bottom": 34},
		{"size": Vector2i(1024, 1366), "top": 24, "bottom": 20},
	]

	for vp in viewports:
		var sz: Vector2i = vp["size"]
		var top_in: int = int(vp["top"])
		var bot_in: int = int(vp["bottom"])
		tree.root.size = sz

		var host := Control.new()
		host.size = Vector2(sz)
		tree.root.add_child(host)

		var shell := packed.instantiate() as Control
		host.add_child(shell)
		shell.call("set_viewport_size_override", Vector2(sz))
		shell.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
		await tree.process_frame
		await tree.process_frame
		await tree.process_frame

		var res_bar: Control = shell.call("get_resource_bar")
		var tab_bar: Control = shell.call("get_tab_bar")
		_chk(res_bar != null and tab_bar != null, "Shell exposes ResourceBar and TabBar at %dx%d" % [sz.x, sz.y])

		if res_bar != null and tab_bar != null:
			var rb_rect := res_bar.get_global_rect()
			var tb_rect := tab_bar.get_global_rect()
			_chk(rb_rect.position.y >= float(top_in) - 0.5, "ResourceBar top %.1f >= inset %d (%dx%d)" % [rb_rect.position.y, top_in, sz.x, sz.y])
			_chk(tb_rect.end.y <= float(sz.y - bot_in) + 0.5, "TabBar bottom %.1f <= safe_bottom %d (%dx%d)" % [tb_rect.end.y, sz.y - bot_in, sz.x, sz.y])
			_chk(rb_rect.end.y <= tb_rect.position.y, "ResourceBar does not overlap TabBar (%dx%d)" % [sz.x, sz.y])

			var btns: Array[Control] = []
			_collect_buttons(shell, btns)
			var out_of_bounds := 0
			var small_targets := 0
			for b in btns:
				var r := b.get_global_rect()
				if r.position.y < float(top_in) - 0.5 or r.end.y > float(sz.y - bot_in) + 0.5 or r.position.x < -0.5 or r.end.x > float(sz.x) + 0.5:
					out_of_bounds += 1
					push_error("SAFE_BOUNDS (%dx%d): button '%s' rect=%s" % [sz.x, sz.y, b.name, r])
				if r.size.x < 44.0 or r.size.y < 44.0:
					small_targets += 1
					push_error("TOUCH_TARGET (%dx%d): button '%s' size=%s" % [sz.x, sz.y, b.name, r.size])
			_chk(out_of_bounds == 0, "All visible shell buttons inside safe area at %dx%d" % [sz.x, sz.y])
			_chk(small_targets == 0, "All visible shell buttons >= 44pt at %dx%d" % [sz.x, sz.y])

		host.queue_free()
		await tree.process_frame
		await tree.process_frame

	return {"passed": _passed, "failed": _failed}
