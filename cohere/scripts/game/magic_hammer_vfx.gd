class_name MagicHammerVFX
extends Node2D

## Premium 3D-style Magic Hammer Booster strike animation (~0.86s total).
## Uses the cleaned isolated golden hammer sprite from the supplied spritesheet
## (zero baked demo bubble) with handle-pivot swing kinematics, dynamic ribbon
## motion trails, exact target-head contact, impact flash, kingdom-aware sparks,
## and magical vanish sparkles. Purely cosmetic (no physics bodies).

const HAMMER_HERO_TEX := preload("res://assets/textures/hammer/hammer_hero.png")
const SFX_WHOOSH := preload("res://assets/audio/hammer/hammer_whoosh.wav")
const SFX_IMPACT_MAGIC := preload("res://assets/audio/hammer/hammer_impact_magic.wav")
const SFX_OCEAN_SPLASH := preload("res://assets/audio/hammer/hammer_ocean_splash.wav")

# Measured texture-space kinematics in 512x512 hammer_hero.png (center = (256,256)):
# Handle grip pivot sits at (395, 310); head strike bottom-center sits at (155, 371);
# head geometric core sits at (158, 224) for motion trail & sparkle anchors.
const HANDLE_PIVOT_PX := Vector2(395.0, 310.0)
const TEX_CENTER_PX := Vector2(256.0, 256.0)
const HEAD_STRIKE_PX := Vector2(155.0, 371.0)
const HEAD_CENTER_PX := Vector2(158.0, 224.0)

var _pivot: Node2D
var _flip_wrap: Node2D
var _sprite: Sprite2D
var _head_marker: Node2D
var _trail_line: Line2D
var _glow_trail: Line2D
var _on_impact: Callable
var _on_finished: Callable
var _impact_fired := false


static func _play_bus_sfx(host: Node, stream: AudioStream, volume_db: float = -1.5, pitch: float = 1.0) -> void:
	if host == null or not is_instance_valid(host) or stream == null:
		return
	var am := host.get_node_or_null("/root/AudioManager")
	if am != null and am.get("sfx_enabled") == false:
		return
	if am != null and am.get("_paused_by_app") == true:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = volume_db
	player.pitch_scale = pitch
	host.add_child(player)
	player.finished.connect(func() -> void:
		if is_instance_valid(player):
			player.queue_free()
	)
	player.play()


static func _play_kingdom_impact_audio(host: Node, kingdom: String) -> void:
	_play_bus_sfx(host, SFX_IMPACT_MAGIC, -1.8, randf_range(0.97, 1.03))
	var am := host.get_node_or_null("/root/AudioManager")
	match kingdom:
		"fire":
			if am != null:
				am.call("play_stone_shatter", "pop")
		"ice":
			if am != null:
				am.call("play_ice_shatter", "pop")
		"heaven":
			if am != null:
				am.call("play_cloud_dissolve", "pop")
		_:
			_play_bus_sfx(host, SFX_OCEAN_SPLASH, -1.2, randf_range(0.96, 1.04))


func play_strike(
	target_pos: Vector2,
	target_radius: float,
	board_bounds: Rect2,
	kingdom: String,
	particles: ParticleManager,
	on_impact: Callable,
	on_finished: Callable
) -> void:
	_on_impact = on_impact
	_on_finished = on_finished
	_impact_fired = false
	z_index = 120

	# Choose strike side so the handle stays comfortably inside the playable screen width
	var bounds_mid_x: float = board_bounds.get_center().x if board_bounds.size.x > 10.0 else 270.0
	var flip_x: bool = target_pos.x > bounds_mid_x + maxf(target_radius * 1.15, 76.0)
	var sign_x: float = -1.0 if flip_x else 1.0

	var spr_scale: float = clampf((target_radius * 2.50) / 250.0, 0.40, 0.76)
	var contact_pos: Vector2 = target_pos - Vector2(0.0, target_radius * 0.12)

	# Local vectors from handle pivot in unrotated/unscaled space
	var v_strike_local: Vector2 = (HEAD_STRIKE_PX - HANDLE_PIVOT_PX) * spr_scale
	v_strike_local.x *= sign_x
	var v_head_local: Vector2 = (HEAD_CENTER_PX - HANDLE_PIVOT_PX) * spr_scale
	v_head_local.x *= sign_x

	# Compute exact impact rotation and pivot world position so hammer head bottom hits contact_pos
	var rot_rest: float = 0.04 * sign_x
	var rot_windup: float = 0.56 * sign_x
	var rot_impact: float = -0.34 * sign_x
	var rot_recoil: float = -0.16 * sign_x

	var impact_pivot_pos: Vector2 = contact_pos - v_strike_local.rotated(rot_impact)
	var appear_pivot_pos: Vector2 = impact_pivot_pos + Vector2(sign_x * 16.0, -52.0)
	var windup_pivot_pos: Vector2 = impact_pivot_pos + Vector2(sign_x * 28.0, -76.0)

	# Motion ribbon trails rendered in VFX node space (behind the hammer)
	_glow_trail = Line2D.new()
	_glow_trail.width = clampf(target_radius * 0.65, 22.0, 48.0)
	_glow_trail.default_color = Color(0.28, 0.94, 0.96, 0.36)
	_glow_trail.joint_mode = Line2D.LINE_JOINT_ROUND
	_glow_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_glow_trail.end_cap_mode = Line2D.LINE_CAP_ROUND
	var g_grad := Gradient.new()
	g_grad.set_color(0, Color(0.32, 0.95, 0.98, 0.0))
	g_grad.set_color(1, Color(1.0, 0.90, 0.42, 0.55))
	_glow_trail.gradient = g_grad
	add_child(_glow_trail)

	_trail_line = Line2D.new()
	_trail_line.width = clampf(target_radius * 0.34, 12.0, 26.0)
	_trail_line.default_color = Color(1.0, 0.94, 0.64, 0.72)
	_trail_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_trail_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	_trail_line.end_cap_mode = Line2D.LINE_CAP_ROUND
	var t_grad := Gradient.new()
	t_grad.set_color(0, Color(0.45, 0.98, 0.96, 0.0))
	t_grad.set_color(1, Color(1.0, 0.96, 0.76, 0.84))
	_trail_line.gradient = t_grad
	add_child(_trail_line)

	_pivot = Node2D.new()
	_pivot.name = "HammerPivot"
	_pivot.position = appear_pivot_pos
	_pivot.rotation = rot_rest
	_pivot.scale = Vector2(0.32, 0.32)
	_pivot.modulate.a = 0.0
	add_child(_pivot)

	_flip_wrap = Node2D.new()
	_flip_wrap.name = "HammerFlipWrap"
	_flip_wrap.scale = Vector2(sign_x * spr_scale, spr_scale)
	_pivot.add_child(_flip_wrap)

	_sprite = Sprite2D.new()
	_sprite.name = "HammerSprite"
	_sprite.texture = HAMMER_HERO_TEX
	_sprite.centered = true
	_sprite.offset = TEX_CENTER_PX - HANDLE_PIVOT_PX
	_flip_wrap.add_child(_sprite)

	_head_marker = Node2D.new()
	_head_marker.position = v_head_local
	_pivot.add_child(_head_marker)

	# 1. Arrival sparkles + sound cue
	if particles != null and is_instance_valid(particles):
		particles.spawn_sparkle_burst(contact_pos + Vector2(0.0, -target_radius * 0.8), Color(1.0, 0.88, 0.44), 10)
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "booster")

	var tw := create_tween()

	# Phase 1 (0.00 -> 0.14s): Hammer magnetically materializes & lifts above target
	tw.set_parallel(true)
	tw.tween_property(_pivot, "modulate:a", 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pivot, "scale", Vector2(1.08, 1.08), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pivot, "position:y", appear_pivot_pos.y - 12.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Phase 2 (0.14 -> 0.28s): Raise higher & rotate backward in strong anticipation
	tw.chain().set_parallel(true)
	tw.tween_property(_pivot, "scale", Vector2.ONE, 0.12)
	tw.tween_property(_pivot, "position", windup_pivot_pos, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pivot, "rotation", rot_windup, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# Start motion trail + downward whoosh right before swing acceleration
	tw.chain().tween_callback(func() -> void:
		if not is_instance_valid(self):
			return
		_play_bus_sfx(self, SFX_WHOOSH, -1.6, randf_range(0.96, 1.04))
	)

	# Phase 3 (0.28 -> 0.44s): Accelerating downward strike + continuous sampled swing ribbon arc
	tw.tween_method(
		func(u: float) -> void:
			_step_swing_arc(u, windup_pivot_pos, impact_pivot_pos, rot_windup, rot_impact, v_head_local),
		0.0,
		1.0,
		0.16
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

	# Phase 4 (0.44s): EXACT IMPACT MOMENT -> flash, shockwave, destroy object, kingdom fragments, SFX, squash!
	tw.chain().tween_callback(func() -> void:
		if not is_instance_valid(self) or _impact_fired:
			return
		_impact_fired = true
		_step_swing_arc(1.0, windup_pivot_pos, impact_pivot_pos, rot_windup, rot_impact, v_head_local)
		_pivot.scale = Vector2(1.13, 0.87)
		_play_kingdom_impact_audio(self, kingdom)
		var hm := get_node_or_null("/root/HapticManager")
		if hm != null:
			hm.call("pulse_pop")
		if particles != null and is_instance_valid(particles):
			particles.spawn_hammer_impact(target_pos, target_radius, kingdom)
		if _on_impact.is_valid():
			_on_impact.call()
	)

	# Phase 5 (0.44 -> 0.56s): Impact squash recovery & subtle mallet rebound
	tw.set_parallel(true)
	tw.tween_property(_pivot, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pivot, "rotation", rot_recoil, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pivot, "position", impact_pivot_pos + Vector2(sign_x * 6.0, -14.0), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_trail_line, "modulate:a", 0.0, 0.16)
	tw.tween_property(_glow_trail, "modulate:a", 0.0, 0.18)

	# Phase 6 (0.56 -> 0.84s): Magical vanish with rising golden-turquoise sparkles
	tw.chain().tween_callback(func() -> void:
		if not is_instance_valid(self):
			return
		if particles != null and is_instance_valid(particles) and is_instance_valid(_head_marker):
			particles.spawn_sparkle_burst(_head_marker.global_position, Color(0.54, 0.96, 1.0), 10)
	)
	tw.set_parallel(true)
	tw.tween_property(_pivot, "position:y", impact_pivot_pos.y - 34.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pivot, "scale", Vector2(0.68, 0.68), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_pivot, "modulate:a", 0.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	tw.chain().tween_callback(func() -> void:
		if _on_finished.is_valid():
			_on_finished.call()
		if is_instance_valid(self):
			queue_free()
	)


func _step_swing_arc(
	t: float,
	from_pos: Vector2,
	to_pos: Vector2,
	from_rot: float,
	to_rot: float,
	v_head_local: Vector2
) -> void:
	if not is_instance_valid(self) or not is_instance_valid(_pivot):
		return
	var u := clampf(t, 0.0, 1.0)
	_pivot.position = from_pos.lerp(to_pos, u)
	_pivot.rotation = lerpf(from_rot, to_rot, u)
	if not is_instance_valid(_trail_line) or not is_instance_valid(_glow_trail):
		return
	if u <= 0.02:
		_trail_line.points = PackedVector2Array()
		_glow_trail.points = PackedVector2Array()
		return
	var tail_u := maxf(0.0, u - 0.62)
	var pts := PackedVector2Array()
	var segs := 10
	for i in range(segs + 1):
		var s := lerpf(tail_u, u, float(i) / float(segs))
		var p := from_pos.lerp(to_pos, s) + v_head_local.rotated(lerpf(from_rot, to_rot, s))
		pts.append(p)
	_trail_line.points = pts
	_glow_trail.points = pts
