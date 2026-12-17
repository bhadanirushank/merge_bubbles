extends Node

## Centralized motion system implementing Word Ark's motion language,
## realm personalities, node-owned tween lifecycle, and Reduce Motion support.

signal busy_changed(busy_count: int)

const REDUCE_FADE_MAX := 0.12
const MAX_BLOCKING_TIMEOUT := 1.5
const BACK_OVERSHOOT_SAFE := 1.06

var busy: int = 0
var _owned_tweens: Dictionary = {}


func is_reduce_motion() -> bool:
	var acc := get_node_or_null("/root/AccessibilityService")
	if acc != null and acc.has_method("is_reduce_motion"):
		return bool(acc.call("is_reduce_motion"))
	return false


func should_enable_particles() -> bool:
	return not is_reduce_motion()


func is_blocking_busy() -> bool:
	return busy > 0


func get_effective_duration(normal_sec: float) -> float:
	if is_reduce_motion():
		return minf(maxf(normal_sec, 0.04), REDUCE_FADE_MAX)
	return maxf(normal_sec, 0.01)


func begin_busy() -> void:
	busy += 1
	busy_changed.emit(busy)
	var token := busy
	var timer := get_tree().create_timer(MAX_BLOCKING_TIMEOUT)
	timer.timeout.connect(func() -> void:
		if busy >= token and busy > 0:
			busy = maxi(busy - 1, 0)
			busy_changed.emit(busy)
	)


func end_busy() -> void:
	if busy > 0:
		busy -= 1
		busy_changed.emit(busy)


func _register_tween(target: Node, tw: Tween, duration_sec: float) -> Tween:
	if target == null or not is_instance_valid(target) or tw == null:
		return tw
	tw.bind_node(target)
	tw.set_meta(&"duration_sec", duration_sec)
	var nid: int = target.get_instance_id()
	if not _owned_tweens.has(nid):
		_owned_tweens[nid] = []
	var arr: Array = _owned_tweens[nid]
	arr.append(tw)

	if not target.has_meta(&"_mk_exit_wired"):
		target.set_meta(&"_mk_exit_wired", true)
		target.tree_exiting.connect(func() -> void:
			_kill_tweens_for_id(nid)
		)

	tw.finished.connect(func() -> void:
		_remove_tween_for_id(nid, tw)
	)
	return tw


func _remove_tween_for_id(nid: int, tw: Tween) -> void:
	if not _owned_tweens.has(nid):
		return
	var arr: Array = _owned_tweens[nid]
	arr.erase(tw)
	if arr.is_empty():
		_owned_tweens.erase(nid)


func _kill_tweens_for_id(nid: int) -> void:
	if not _owned_tweens.has(nid):
		return
	var arr: Array = _owned_tweens[nid].duplicate()
	_owned_tweens.erase(nid)
	for tw_var in arr:
		if tw_var is Tween and is_instance_valid(tw_var):
			var tw := tw_var as Tween
			if bool(tw.get_meta(&"is_blocking", false)):
				end_busy()
			tw.kill()


func kill_node_tweens(node: Node) -> void:
	if node == null:
		return
	_kill_tweens_for_id(node.get_instance_id())


func active_tween_count(node: Node = null) -> int:
	if node != null:
		var nid := node.get_instance_id()
		if not _owned_tweens.has(nid):
			return 0
		var alive := 0
		for tw_var in _owned_tweens[nid]:
			if tw_var is Tween and is_instance_valid(tw_var) and (tw_var as Tween).is_running():
				alive += 1
		return alive
	var total := 0
	for nid_key in _owned_tweens.keys():
		for tw_var in _owned_tweens[nid_key]:
			if tw_var is Tween and is_instance_valid(tw_var) and (tw_var as Tween).is_running():
				total += 1
	return total


func _center_pivot(node: Control) -> void:
	if node == null:
		return
	if node.size.x > 0.0 or node.size.y > 0.0:
		node.pivot_offset = node.size * 0.5
	else:
		node.pivot_offset = node.custom_minimum_size * 0.5


func _mark_blocking(tw: Tween) -> void:
	if tw == null:
		return
	tw.set_meta(&"is_blocking", true)
	begin_busy()
	tw.finished.connect(func() -> void:
		if bool(tw.get_meta(&"is_blocking", false)):
			tw.set_meta(&"is_blocking", false)
			end_busy()
	)


func press(node: Control, realm: String = "ocean") -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	kill_node_tweens(node)
	_center_pivot(node)
	if is_reduce_motion():
		var d := REDUCE_FADE_MAX * 0.65
		var tw_rm := node.create_tween()
		tw_rm.tween_property(node, "self_modulate", Color(0.88, 0.90, 0.94, 1.0), d)
		return _register_tween(node, tw_rm, d)
	var dur := 0.07 if realm.to_lower() == "fire" else 0.09
	var tw := node.create_tween().set_parallel(true)
	tw.tween_property(node, "scale", Vector2(0.94, 0.94), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "self_modulate", Color(0.92, 0.92, 0.94, 1.0), dur)
	return _register_tween(node, tw, dur)


func release(node: Control, realm: String = "ocean") -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	kill_node_tweens(node)
	_center_pivot(node)
	if is_reduce_motion():
		var d := REDUCE_FADE_MAX * 0.75
		var tw_rm := node.create_tween()
		tw_rm.tween_property(node, "self_modulate", Color.WHITE, d)
		return _register_tween(node, tw_rm, d)
	var dur := 0.11 if realm.to_lower() == "fire" else 0.14
	var tw := node.create_tween().set_parallel(true)
	tw.tween_property(node, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "self_modulate", Color.WHITE, dur)
	return _register_tween(node, tw, dur)


func pop_in(node: Control, delay: float = 0.0, realm: String = "ocean") -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	kill_node_tweens(node)
	_center_pivot(node)
	if is_reduce_motion():
		node.scale = Vector2.ONE
		node.modulate.a = 0.0
		var d := REDUCE_FADE_MAX
		var tw_rm := node.create_tween()
		tw_rm.tween_property(node, "modulate:a", 1.0, d)
		return _register_tween(node, tw_rm, d)
	var dur := 0.18 if realm.to_lower() == "fire" else 0.22
	node.modulate.a = 0.0
	node.scale = Vector2(0.88, 0.88)
	var tw := node.create_tween().set_parallel(true)
	if delay > 0.0:
		tw.tween_interval(delay)
		tw.chain()
	tw.tween_property(node, "modulate:a", 1.0, dur * 0.75)
	tw.tween_property(node, "scale", Vector2.ONE, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return _register_tween(node, tw, dur)


func fade_in(node: CanvasItem, duration: float = 0.20, delay: float = 0.0) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	var dur := get_effective_duration(duration)
	node.modulate.a = 0.0
	var tw := node.create_tween()
	if delay > 0.0 and not is_reduce_motion():
		tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, dur).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	return _register_tween(node, tw, dur)


func fade_out(node: CanvasItem, duration: float = 0.20) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	var dur := get_effective_duration(duration)
	var tw := node.create_tween()
	tw.tween_property(node, "modulate:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	return _register_tween(node, tw, dur)


func slide_up(node: Control, distance: float = 24.0, duration: float = 0.28) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	if is_reduce_motion():
		return fade_in(node, REDUCE_FADE_MAX)
	var target_y := node.position.y
	node.position.y = target_y + distance
	node.modulate.a = 0.0
	var tw := node.create_tween().set_parallel(true)
	tw.tween_property(node, "position:y", target_y, duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", 1.0, minf(duration, 0.20))
	return _register_tween(node, tw, duration)


func slide_down(node: Control, distance: float = 24.0, duration: float = 0.20) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	if is_reduce_motion():
		return fade_out(node, REDUCE_FADE_MAX)
	var target_y := node.position.y + distance
	var tw := node.create_tween().set_parallel(true)
	tw.tween_property(node, "position:y", target_y, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "modulate:a", 0.0, duration)
	return _register_tween(node, tw, duration)


func sheet_in(scrim: CanvasItem, sheet: Control, target_y: float, blocking: bool = true) -> Tween:
	if sheet == null or not is_instance_valid(sheet):
		return null
	kill_node_tweens(sheet)
	if is_reduce_motion():
		sheet.position.y = target_y
		sheet.modulate.a = 0.0
		if scrim != null and is_instance_valid(scrim):
			scrim.modulate.a = 0.0
		var tw_rm := sheet.create_tween().set_parallel(true)
		tw_rm.tween_property(sheet, "modulate:a", 1.0, REDUCE_FADE_MAX)
		if scrim != null and is_instance_valid(scrim):
			tw_rm.tween_property(scrim, "modulate:a", 1.0, REDUCE_FADE_MAX)
		return _register_tween(sheet, tw_rm, REDUCE_FADE_MAX)

	sheet.modulate.a = 1.0
	sheet.position.y = target_y + maxf(sheet.size.y, 320.0)
	var tw := sheet.create_tween().set_parallel(true)
	if scrim != null and is_instance_valid(scrim):
		scrim.modulate.a = 0.0
		tw.tween_property(scrim, "modulate:a", 1.0, 0.20)
	tw.tween_property(sheet, "position:y", target_y, 0.28).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	if blocking:
		_mark_blocking(tw)
	return _register_tween(sheet, tw, 0.28)


func sheet_out(scrim: CanvasItem, sheet: Control, hide_y: float, blocking: bool = true) -> Tween:
	if sheet == null or not is_instance_valid(sheet):
		return null
	kill_node_tweens(sheet)
	if is_reduce_motion():
		var tw_rm := sheet.create_tween().set_parallel(true)
		tw_rm.tween_property(sheet, "modulate:a", 0.0, REDUCE_FADE_MAX)
		if scrim != null and is_instance_valid(scrim):
			tw_rm.tween_property(scrim, "modulate:a", 0.0, REDUCE_FADE_MAX)
		return _register_tween(sheet, tw_rm, REDUCE_FADE_MAX)

	var tw := sheet.create_tween().set_parallel(true)
	if scrim != null and is_instance_valid(scrim):
		tw.tween_property(scrim, "modulate:a", 0.0, 0.20)
	tw.tween_property(sheet, "position:y", hide_y, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if blocking:
		_mark_blocking(tw)
	return _register_tween(sheet, tw, 0.20)


func stagger(items: Array[Control], max_animated: int = 12, step_sec: float = 0.03) -> void:
	var rm := is_reduce_motion()
	for i in items.size():
		var item := items[i]
		if item == null or not is_instance_valid(item):
			continue
		if i >= max_animated or rm:
			if rm:
				fade_in(item, REDUCE_FADE_MAX)
			else:
				item.modulate.a = 1.0
				item.position.y = 0.0
			continue
		item.modulate.a = 0.0
		item.position.y = 12.0
		var tw := item.create_tween().set_parallel(true)
		var delay := float(i) * step_sec
		if delay > 0.0:
			tw.tween_interval(delay)
			tw.chain()
		tw.tween_property(item, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.tween_property(item, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		_register_tween(item, tw, 0.22)


func count_roll(from_val: int, to_val: int, on_step: Callable, duration: float = 0.40, owner: Node = null) -> Tween:
	var host: Node = owner if owner != null else self
	if is_reduce_motion() or from_val == to_val:
		on_step.call(to_val)
		return null
	var tw := host.create_tween()
	tw.tween_method(func(v: float) -> void:
		on_step.call(int(round(v)))
	, float(from_val), float(to_val), duration).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	return _register_tween(host, tw, duration)


func fly_to(node: Control, from_pos: Vector2, to_pos: Vector2, duration: float = 0.45) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	if is_reduce_motion():
		node.position = to_pos
		return fade_in(node, REDUCE_FADE_MAX)
	node.position = from_pos
	var ctrl_mid := (from_pos + to_pos) * 0.5 + Vector2(0.0, -48.0)
	var tw := node.create_tween()
	tw.tween_method(func(t: float) -> void:
		var u := 1.0 - t
		node.position = (u * u) * from_pos + (2.0 * u * t) * ctrl_mid + (t * t) * to_pos
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	return _register_tween(node, tw, duration)


func pulse(node: Control, scale_peak: float = 1.08, duration: float = 0.24) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	_center_pivot(node)
	if is_reduce_motion():
		node.scale = Vector2.ONE
		var d := REDUCE_FADE_MAX
		var tw_rm := node.create_tween()
		tw_rm.tween_property(node, "modulate:a", 0.72, d * 0.5)
		tw_rm.tween_property(node, "modulate:a", 1.0, d * 0.5)
		return _register_tween(node, tw_rm, d)
	var half := duration * 0.5
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2(scale_peak, scale_peak), half).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, half).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return _register_tween(node, tw, duration)


func shake_soft(node: Control, amplitude: float = 6.0, duration: float = 0.18) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	if is_reduce_motion():
		return null
	var orig_x := node.position.x
	var step := duration / 4.0
	var tw := node.create_tween()
	tw.tween_property(node, "position:x", orig_x - amplitude, step).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "position:x", orig_x + amplitude, step).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "position:x", orig_x - amplitude * 0.5, step).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "position:x", orig_x, step).set_trans(Tween.TRANS_SINE)
	return _register_tween(node, tw, duration)


func bob_loop(node: Control, amplitude: float = 5.0, period: float = 2.6, realm: String = "ocean") -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	if is_reduce_motion():
		return null
	var p := period * (1.25 if realm.to_lower() == "heaven" else (0.80 if realm.to_lower() == "fire" else 1.0))
	var base_y := node.position.y
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "position:y", base_y - amplitude, p * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "position:y", base_y + amplitude, p * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _register_tween(node, tw, p)


func glow_loop(node: CanvasItem, min_alpha: float = 0.78, max_alpha: float = 1.0, period: float = 2.2) -> Tween:
	if node == null or not is_instance_valid(node):
		return null
	if is_reduce_motion():
		node.modulate.a = 1.0
		return null
	var tw := node.create_tween().set_loops()
	tw.tween_property(node, "modulate:a", min_alpha, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "modulate:a", max_alpha, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _register_tween(node, tw, period)
