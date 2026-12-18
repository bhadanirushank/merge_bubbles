extends Node

## Central SceneRouter managing Word Ark's single active screen stack,
## bottom-sheet overlay stack, realm-tinted tide_wipe/fade transitions,
## InputGuard locking, and Godot 4 threaded background preloading.

signal screen_changed(scene_path: String, params: Dictionary)
signal sheet_changed(open_count: int)

const TIDE_WIPE_SEC := 0.45
const FADE_SEC := 0.20
const REDUCE_FADE_SEC := 0.12

var _overlay_layer: CanvasLayer
var _screen_host: Control
var _sheet_host: Control
var _curtain_host: Control
var _curtain_rect: ColorRect

var _stack: Array[Dictionary] = []
var _active_screen: Node = null
var _active_path: String = ""
var _sheets: Array[Control] = []
var _preloading: Dictionary = {}
var _preloaded_scenes: Dictionary = {}
var _transitioning: bool = false
var _nav_seq: int = 0
var _curtain_tween: Tween = null


func _ready() -> void:
	_ensure_layers()


func _ensure_layers() -> void:
	if _overlay_layer != null and is_instance_valid(_overlay_layer):
		return
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "SceneRouterLayer"
	_overlay_layer.layer = 15
	add_child(_overlay_layer)

	_screen_host = Control.new()
	_screen_host.name = "RouterScreenHost"
	_screen_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_screen_host)

	_sheet_host = Control.new()
	_sheet_host.name = "RouterSheetHost"
	_sheet_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_sheet_host)

	_curtain_host = Control.new()
	_curtain_host.name = "RouterCurtainHost"
	_curtain_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_curtain_host)

	_curtain_rect = ColorRect.new()
	_curtain_rect.name = "RouterTransitionCurtain"
	_curtain_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_curtain_rect.color = Color(0.02, 0.22, 0.34, 0.0)
	_curtain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain_rect.visible = false
	_curtain_host.add_child(_curtain_rect)


func _current_realm(realm_override: String = "") -> String:
	if realm_override != "":
		return realm_override.to_lower()
	var gm := get_node_or_null("/root/GameManager")
	if gm != null and gm.has_method("get_selected_kingdom"):
		return str(gm.call("get_selected_kingdom"))
	return "ocean"


func get_active_screen() -> Node:
	if _active_screen != null and is_instance_valid(_active_screen):
		return _active_screen
	return null


func get_active_path() -> String:
	return _active_path


func get_stack_depth() -> int:
	return _stack.size()


func get_sheet_count() -> int:
	var alive := 0
	for s in _sheets:
		if is_instance_valid(s) and s.visible:
			alive += 1
	return alive


func is_transitioning() -> bool:
	return _transitioning


func adopt_initial_screen(screen: Node, params: Dictionary = {}) -> void:
	_ensure_layers()
	if screen == null or not is_instance_valid(screen):
		return
	var sp := str(screen.scene_file_path)
	if _active_screen == screen:
		return
	_active_screen = screen
	_active_path = sp
	_stack = [{"path": sp, "params": params.duplicate(true)}]
	if screen.has_method("on_enter"):
		screen.call("on_enter", params)
	screen_changed.emit(sp, params)


func preload_scene(scene_path: String) -> void:
	if scene_path == "" or _preloaded_scenes.has(scene_path) or _preloading.has(scene_path):
		return
	if not ResourceLoader.exists(scene_path):
		return
	var err := ResourceLoader.load_threaded_request(scene_path, "PackedScene")
	if err == OK:
		_preloading[scene_path] = true


func get_preload_progress(scene_path: String) -> float:
	if _preloaded_scenes.has(scene_path):
		return 1.0
	if not _preloading.has(scene_path):
		return 0.0
	var arr := []
	var st := ResourceLoader.load_threaded_get_status(scene_path, arr)
	if st == ResourceLoader.THREAD_LOAD_LOADED:
		var res := ResourceLoader.load_threaded_get(scene_path)
		if res != null:
			_preloaded_scenes[scene_path] = res
		_preloading.erase(scene_path)
		return 1.0
	if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		_preloading.erase(scene_path)
		return 1.0
	if not arr.is_empty():
		return clampf(float(arr[0]), 0.0, 0.99)
	return 0.25


func _obtain_packed_scene(scene_path: String) -> PackedScene:
	if _preloaded_scenes.has(scene_path):
		var cached: Variant = _preloaded_scenes[scene_path]
		_preloaded_scenes.erase(scene_path)
		if cached is PackedScene:
			return cached as PackedScene
	if _preloading.has(scene_path):
		var res := ResourceLoader.load_threaded_get(scene_path)
		_preloading.erase(scene_path)
		if res is PackedScene:
			return res as PackedScene
	if ResourceLoader.exists(scene_path):
		return ResourceLoader.load(scene_path) as PackedScene
	return null


func push(scene_path: String, params: Dictionary = {}, transition: String = "tide_wipe", realm: String = "") -> void:
	_stack.append({"path": scene_path, "params": params.duplicate(true)})
	_navigate_to(scene_path, params, transition, realm, false)


func replace(scene_path: String, params: Dictionary = {}, transition: String = "tide_wipe", realm: String = "") -> void:
	if _stack.is_empty():
		_stack.append({"path": scene_path, "params": params.duplicate(true)})
	else:
		_stack[_stack.size() - 1] = {"path": scene_path, "params": params.duplicate(true)}
	_navigate_to(scene_path, params, transition, realm, false)


func pop(transition: String = "fade", realm: String = "") -> void:
	if _stack.size() <= 1:
		return
	_stack.pop_back()
	var prev: Dictionary = _stack[_stack.size() - 1]
	_navigate_to(str(prev.get("path", "")), prev.get("params", {}), transition, realm, true)


func _navigate_to(scene_path: String, params: Dictionary, transition: String, realm: String, is_resume: bool) -> void:
	_ensure_layers()
	close_all_sheets(true)
	_nav_seq += 1
	var my_seq := _nav_seq
	var ig := get_node_or_null("/root/InputGuard")
	var mk := get_node_or_null("/root/MotionKit")
	var reduce_m: bool = mk != null and bool(mk.call("is_reduce_motion"))

	if transition == "none" or scene_path == "":
		_swap_screen_immediate(scene_path, params, is_resume)
		return

	_transitioning = true
	if ig != null:
		ig.call("push_lock", "router_transition")

	var total_sec := REDUCE_FADE_SEC if reduce_m else (TIDE_WIPE_SEC if transition == "tide_wipe" else FADE_SEC)
	var half_sec := total_sec * 0.5
	var rt: Dictionary = ArkTokens.get_realm_tokens(_current_realm(realm))
	var base_col: Color = rt["surface"] if transition == "tide_wipe" else Color(0.015, 0.06, 0.10)
	_curtain_rect.visible = true
	_curtain_rect.color = Color(base_col.r, base_col.g, base_col.b, 0.0)

	if _curtain_tween != null and _curtain_tween.is_valid():
		_curtain_tween.kill()
	_curtain_tween = create_tween()
	_curtain_tween.tween_property(_curtain_rect, "color:a", 1.0, half_sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _curtain_tween.finished
	if not is_instance_valid(self) or my_seq != _nav_seq:
		if ig != null:
			ig.call("pop_lock", "router_transition")
		return

	_swap_screen_immediate(scene_path, params, is_resume)

	_curtain_tween = create_tween()
	_curtain_tween.tween_property(_curtain_rect, "color:a", 0.0, half_sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _curtain_tween.finished
	if not is_instance_valid(self) or my_seq != _nav_seq:
		if ig != null:
			ig.call("pop_lock", "router_transition")
		return

	_curtain_rect.visible = false
	_transitioning = false
	if ig != null:
		ig.call("pop_lock", "router_transition")


func _swap_screen_immediate(scene_path: String, params: Dictionary, is_resume: bool) -> void:
	var old_screen := get_active_screen()
	if old_screen != null:
		if old_screen.has_method("on_exit"):
			old_screen.call("on_exit")
		if old_screen.get_parent() != _screen_host:
			var cur_scene := get_tree().current_scene
			if cur_scene == old_screen:
				get_tree().current_scene = null
		old_screen.queue_free()
		_active_screen = null

	if scene_path == "":
		_active_path = ""
		return

	var packed := _obtain_packed_scene(scene_path)
	if packed == null:
		push_warning("SceneRouter: failed to load screen %s" % scene_path)
		return
	var next_screen := packed.instantiate()
	_screen_host.add_child(next_screen)
	_active_screen = next_screen
	_active_path = scene_path
	if is_resume and next_screen.has_method("on_resume"):
		next_screen.call("on_resume")
	elif next_screen.has_method("on_enter"):
		next_screen.call("on_enter", params)
	screen_changed.emit(scene_path, params)


func open_sheet(sheet_node_or_path: Variant, params: Dictionary = {}) -> Control:
	_ensure_layers()
	var sheet: Control = null
	if sheet_node_or_path is String:
		var sp := str(sheet_node_or_path)
		if ResourceLoader.exists(sp):
			var packed := ResourceLoader.load(sp) as PackedScene
			if packed != null:
				sheet = packed.instantiate() as Control
	elif sheet_node_or_path is PackedScene:
		sheet = (sheet_node_or_path as PackedScene).instantiate() as Control
	elif sheet_node_or_path is Control:
		sheet = sheet_node_or_path as Control

	if sheet == null:
		return null

	if sheet.get_parent() == null:
		_sheet_host.add_child(sheet)
	_sheets.append(sheet)
	_set_screen_input_blocked(true)

	if sheet.has_signal("dismissed"):
		var cb := Callable(self, "_on_sheet_dismissed").bind(sheet)
		if not sheet.is_connected("dismissed", cb):
			sheet.connect("dismissed", cb)

	if sheet.has_method("on_enter"):
		sheet.call("on_enter", params)
	var instant := bool(params.get("instant", false))
	if sheet.has_method("open_sheet"):
		sheet.call("open_sheet", instant)
	sheet_changed.emit(get_sheet_count())
	return sheet


func _on_sheet_dismissed(sheet: Control) -> void:
	if sheet != null and is_instance_valid(sheet):
		_sheets.erase(sheet)
		sheet.queue_free()
	var rem := get_sheet_count()
	_set_screen_input_blocked(rem > 0)
	sheet_changed.emit(rem)


func close_sheet(instant: bool = false) -> void:
	while not _sheets.is_empty():
		var top: Control = _sheets[_sheets.size() - 1]
		if not is_instance_valid(top):
			_sheets.pop_back()
			continue
		if top.has_method("close_sheet"):
			top.call("close_sheet", instant)
		else:
			_on_sheet_dismissed(top)
		return
	_set_screen_input_blocked(false)
	sheet_changed.emit(0)


func close_all_sheets(instant: bool = true) -> void:
	var copy := _sheets.duplicate()
	_sheets.clear()
	for s in copy:
		if is_instance_valid(s):
			s.queue_free()
	_set_screen_input_blocked(false)
	if not copy.is_empty():
		sheet_changed.emit(0)


func _set_screen_input_blocked(blocked: bool) -> void:
	var scr := get_active_screen()
	if scr is Control:
		var ctrl := scr as Control
		ctrl.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if blocked else Control.MOUSE_BEHAVIOR_INHERITED
		ctrl.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if blocked else Control.FOCUS_BEHAVIOR_INHERITED


func launch_gameplay_level(level_index: int, return_tab: int = 0, extra_params: Dictionary = {}) -> void:
	var params := {
		"embedded_router": true,
		"level_index": level_index,
		"return_tab": return_tab,
	}
	for k in extra_params.keys():
		params[k] = extra_params[k]
	push("res://scenes/main.tscn", params, "tide_wipe")


func reset_router() -> void:
	_nav_seq += 1
	_transitioning = false
	if _curtain_tween != null and _curtain_tween.is_valid():
		_curtain_tween.kill()
	if _curtain_rect != null:
		_curtain_rect.visible = false
	close_all_sheets(true)
	var active := get_active_screen()
	if active != null:
		active.queue_free()
	_active_screen = null
	_active_path = ""
	_stack.clear()
	var ig := get_node_or_null("/root/InputGuard")
	if ig != null and ig.has_method("clear_all"):
		ig.call("clear_all")
