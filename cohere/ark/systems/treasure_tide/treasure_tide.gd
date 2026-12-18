class_name TreasureTide
extends RefCounted

## Phase 7 Treasure Tide (spec §6.4):
## On win, each leftover move yields 5 coins capped at 60 (or cap + companion perk),
## animating floating bubbles that pop into coins with 50 ms stagger, tap-to-fast-forward,
## and instant display under Reduce Motion.

const BUBBLE_STAGGER_SEC := 0.05


static func calculate(leftover_moves: int, companion: Dictionary = {}) -> Dictionary:
	var cfg := EconomyService.get_config()
	var per_move := maxi(cfg.treasure_tide_per_move, 1)
	var cap := maxi(cfg.treasure_tide_cap, 0)
	if str(companion.get("perk_type", "")) == "treasure_tide_cap":
		cap += maxi(int(companion.get("perk_value", 0)), 0)
	var moves_clamped := maxi(leftover_moves, 0)
	var total_coins := mini(moves_clamped * per_move, cap)
	var max_bubbles := int(ceil(float(cap) / float(per_move))) if cap > 0 else 0
	var bubble_count := mini(moves_clamped, max_bubbles)
	return {
		"leftover_moves": moves_clamped,
		"coins_per_bubble": per_move,
		"cap": cap,
		"bubble_count": bubble_count,
		"total_coins": total_coins,
	}


class TidePlayer:
	extends Control

	signal finished

	var _host: Control = null
	var _total_lbl: Label = null
	var _base_total: int = 0
	var _tide_coins: int = 0
	var _bubble_count: int = 0
	var _realm: String = "ocean"
	var _completed: bool = false
	var _bubbles: Array[Panel] = []
	var _tweens: Array[Tween] = []

	func _init(host: Control, total_lbl: Label, base_without_tide: int, tide_coins: int, bubble_count: int, realm: String) -> void:
		_host = host
		_total_lbl = total_lbl
		_base_total = base_without_tide
		_tide_coins = tide_coins
		_bubble_count = bubble_count
		_realm = realm
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func start() -> void:
		var mk := ArkTheme.get_service(self, "MotionKit")
		var reduce_motion: bool = (mk != null and bool(mk.call("is_reduce_motion"))) or DisplayServer.get_name() == "headless"
		if _bubble_count <= 0 or _tide_coins <= 0 or reduce_motion:
			fast_forward()
			return

		var rt := ArkTokens.get_realm_tokens(_realm)
		var host_sz := _host.size if (_host != null and _host.size.x > 10.0) else Vector2(390.0, 844.0)
		var target_pos := Vector2(host_sz.x * 0.65, host_sz.y * 0.56)
		if _total_lbl != null and is_instance_valid(_total_lbl):
			var gr := _total_lbl.get_global_rect()
			if gr.size.x > 0.0:
				target_pos = gr.get_center()

		if _total_lbl != null:
			_total_lbl.text = "+%d" % _base_total

		var coins_per := int(round(float(_tide_coins) / float(maxi(_bubble_count, 1))))
		var state_box := {"accum": 0, "popped": 0}
		for i in _bubble_count:
			var orb := Panel.new()
			orb.custom_minimum_size = Vector2(20, 20)
			orb.size = Vector2(20, 20)
			orb.pivot_offset = Vector2(10, 10)
			orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.set_corner_radius_all(10)
			sb.set_border_width_all(1)
			sb.bg_color = Color(rt["glow"], 0.85)
			sb.border_color = ArkTokens.ACCENT_GOLD
			orb.add_theme_stylebox_override("panel", sb)

			var spread_x := (float(i) / float(maxi(_bubble_count - 1, 1)) - 0.5) * 180.0
			var start_p := Vector2(target_pos.x + spread_x, host_sz.y - 110.0)
			orb.position = start_p - Vector2(10, 10)
			orb.modulate.a = 0.0
			add_child(orb)
			_bubbles.append(orb)

			var delay := float(i) * BUBBLE_STAGGER_SEC
			var tw := orb.create_tween()
			_tweens.append(tw)
			tw.tween_interval(delay)
			tw.tween_property(orb, "modulate:a", 1.0, 0.08)
			tw.parallel().tween_property(orb, "position", target_pos - Vector2(10, 10), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(orb, "scale", Vector2(1.35, 1.35), 0.07)
			tw.tween_callback(func() -> void:
				if _completed or not is_instance_valid(self):
					return
				state_box["popped"] = int(state_box["popped"]) + 1
				var popped_n := int(state_box["popped"])
				if popped_n >= _bubble_count:
					state_box["accum"] = _tide_coins
				else:
					state_box["accum"] = mini(int(state_box["accum"]) + coins_per, _tide_coins)
				if _total_lbl != null and is_instance_valid(_total_lbl):
					_total_lbl.text = "+%d" % (_base_total + int(state_box["accum"]))
				var afx := ArkTheme.get_service(self, "AudioFx")
				if afx != null and (popped_n == 1 or popped_n % 3 == 0 or popped_n == _bubble_count):
					afx.call("play_sfx", "coin")
				orb.visible = false
				if popped_n >= _bubble_count:
					fast_forward()
			)

	func fast_forward() -> void:
		if _completed:
			return
		_completed = true
		for tw in _tweens:
			if tw != null and tw.is_valid():
				tw.kill()
		_tweens.clear()
		for b in _bubbles:
			if b != null and is_instance_valid(b):
				b.queue_free()
		_bubbles.clear()
		if _total_lbl != null and is_instance_valid(_total_lbl):
			_total_lbl.text = "+%d" % (_base_total + _tide_coins)
		finished.emit()

	func is_completed() -> bool:
		return _completed


static func start_overlay(host: Control, total_lbl: Label, base_without_tide: int, tide_coins: int, bubble_count: int, realm: String) -> TidePlayer:
	var player := TidePlayer.new(host, total_lbl, base_without_tide, tide_coins, bubble_count, realm)
	host.add_child(player)
	player.start()
	return player
