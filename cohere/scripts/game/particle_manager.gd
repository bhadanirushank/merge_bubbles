class_name ParticleManager
extends Node2D

## Pooled lightweight VFX for rising bubble fountains, star sparkles, and HUD flyouts.

const COIN_TEX := preload("res://assets/textures/icon_coin.png")

var _mote_pool: Array[_MoteNode] = []


func _ready() -> void:
	z_index = 60
	# Pre-warm pool to prevent runtime allocations in hot loops
	for _i in 32:
		var m := _MoteNode.new()
		m.visible = false
		m.set_process(false)
		add_child(m)
		_mote_pool.append(m)


func spawn_bubble_fountain(origin: Vector2, count: int = 14) -> void:
	for i in count:
		var m: _MoteNode = _acquire_mote()
		m.configure_fountain(
			origin + Vector2(randf_range(-34.0, 34.0), randf_range(-10.0, 14.0)),
			Vector2(randf_range(-65.0, 65.0), randf_range(-360.0, -190.0)),
			randf_range(4.5, 9.5),
			randf_range(0.65, 1.05),
			Color(0.65, 0.90, 1.0, 0.80)
		)


func spawn_sparkle_burst(origin: Vector2, color: Color = Color(0.55, 0.94, 1.0), count: int = 16) -> void:
	for i in count:
		var m: _MoteNode = _acquire_mote()
		var ang: float = (TAU / float(count)) * float(i) + randf_range(-0.2, 0.2)
		var spd: float = randf_range(95.0, 240.0)
		m.configure_sparkle(
			origin,
			Vector2(cos(ang), sin(ang)) * spd,
			randf_range(3.5, 6.5),
			randf_range(0.32, 0.58),
			color
		)


func spawn_coin_fly(from_pos: Vector2, to_pos: Vector2, count: int = 10, on_arrive: Callable = Callable()) -> void:
	for i in count:
		var sp := Sprite2D.new()
		sp.texture = COIN_TEX
		sp.scale = Vector2(0.28, 0.28)
		sp.position = from_pos + Vector2(randf_range(-28.0, 28.0), randf_range(-14.0, 14.0))
		sp.z_index = 120
		add_child(sp)
		var delay: float = float(i) * 0.045
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.tween_property(sp, "position", to_pos, AnimationConfig.COIN_FLY_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(sp, "scale", Vector2(0.18, 0.18), AnimationConfig.COIN_FLY_TIME)
		tw.tween_callback(func() -> void:
			if is_instance_valid(sp):
				sp.queue_free()
			var am := get_node_or_null("/root/AudioManager")
			if am != null:
				am.call("play_sfx", "coin")
			if i == count - 1 and on_arrive.is_valid():
				on_arrive.call()
		)


func spawn_streak_fly(from_pos: Vector2, to_pos: Vector2, bonus: int = 1, on_arrive: Callable = Callable()) -> void:
	var lbl := Label.new()
	lbl.text = "+%d" % bonus
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Color(0.95, 1.0, 0.95))
	lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.08, 0.35))
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.position = from_pos - Vector2(16.0, 14.0)
	lbl.z_index = 120
	add_child(lbl)

	var mid: Vector2 = (from_pos + to_pos) * 0.5 + Vector2(0.0, 42.0)
	var tw := create_tween()
	tw.tween_property(lbl, "position", mid - Vector2(16.0, 14.0), AnimationConfig.STREAK_FLY_TIME * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "position", to_pos - Vector2(16.0, 14.0), AnimationConfig.STREAK_FLY_TIME * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(lbl):
			lbl.queue_free()
		if on_arrive.is_valid():
			on_arrive.call()
	)


func _acquire_mote() -> _MoteNode:
	for m in _mote_pool:
		if not m.visible:
			return m
	var extra := _MoteNode.new()
	add_child(extra)
	_mote_pool.append(extra)
	return extra


class _MoteNode extends Node2D:
	var _vel := Vector2.ZERO
	var _gravity: float = 0.0
	var _life: float = 0.0
	var _max_life: float = 0.6
	var _rad: float = 6.0
	var _col: Color = Color.WHITE
	var _is_star: bool = false

	func configure_fountain(pos: Vector2, vel: Vector2, rad: float, dur: float, col: Color) -> void:
		position = pos
		_vel = vel
		_gravity = -120.0
		_rad = rad
		_life = 0.0
		_max_life = dur
		_col = col
		_is_star = false
		visible = true
		set_process(true)
		queue_redraw()

	func configure_sparkle(pos: Vector2, vel: Vector2, rad: float, dur: float, col: Color) -> void:
		position = pos
		_vel = vel
		_gravity = 0.0
		_rad = rad
		_life = 0.0
		_max_life = dur
		_col = col
		_is_star = true
		visible = true
		set_process(true)
		queue_redraw()

	func _process(delta: float) -> void:
		_life += delta
		if _life >= _max_life:
			visible = false
			set_process(false)
			return
		_vel.y += _gravity * delta
		_vel *= 0.96 if _is_star else 0.985
		position += _vel * delta
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(1.0 - _life / _max_life, 0.0, 1.0)
		var c := Color(_col.r, _col.g, _col.b, _col.a * t)
		if _is_star:
			draw_line(Vector2(-_rad, 0), Vector2(_rad, 0), c, 2.0)
			draw_line(Vector2(0, -_rad), Vector2(0, _rad), c, 2.0)
			draw_circle(Vector2.ZERO, _rad * 0.45, Color(1, 1, 1, t))
		else:
			draw_circle(Vector2.ZERO, _rad, Color(c.r, c.g, c.b, c.a * 0.25))
			draw_arc(Vector2.ZERO, _rad, 0.0, TAU, 16, c, 1.4)
			draw_circle(Vector2(-_rad * 0.3, -_rad * 0.3), _rad * 0.22, Color(1, 1, 1, c.a * 0.8))
