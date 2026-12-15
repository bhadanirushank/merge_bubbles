class_name MascotDisplay
extends Control

## Reusable animated Ocean Kingdom animal mascot renderer & state machine.
## Drives species-specific animations (Idle, Blink, Happy, Excited, Celebrate,
## Surprised, Disappointed, Sleep, Wake, TapReaction) cleanly across Home, Splash,
## Perfect Win, and Level Failed screens with smooth theme-switch transitions.

signal tapped(mascot_id: String)

const CHAR_SHADER_PATH := "res://shaders/mascot_character.gdshader"

static var _shared_shader: Shader = null

var _mascot_id: String = MascotCatalog.DEFAULT_MASCOT_ID
var _species: String = "octopus"
var _species_index: int = 0
var _pose: String = "idle"
var _state: StringName = &"Idle"
var _interactive: bool = false
var _sparkle_color: Color = Color("#42D9D0")

var _body_holder: Control
var _fan_sprite: TextureRect
var _sprite: TextureRect
var _mat: ShaderMaterial
var _fx_node: _MascotFxOverlay
var _tap_btn: Button
var _out_holder: Control
var _crossfade_tw: Tween

var _time := 0.0
var _react_t := 0.0
var _react_duration := 0.68
var _blink_timer := 2.4
var _blink_t := 0.0
var _blink_active := false
var _wake_t := 0.0
var _last_pose_scale := Vector2.ONE
var _last_pose_offset := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_nodes()


func _ensure_nodes() -> void:
	if _body_holder != null:
		return
	_body_holder = Control.new()
	_body_holder.name = "BodyHolder"
	_body_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_body_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body_holder)

	_fan_sprite = TextureRect.new()
	_fan_sprite.name = "MascotFanLayer"
	_fan_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fan_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fan_sprite.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fan_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fan_sprite.visible = false
	_body_holder.add_child(_fan_sprite)

	_sprite = TextureRect.new()
	_sprite.name = "MascotSprite"
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_holder.add_child(_sprite)

	if _shared_shader == null:
		_shared_shader = load(CHAR_SHADER_PATH) as Shader
	if _shared_shader != null:
		_mat = ShaderMaterial.new()
		_mat.shader = _shared_shader
		_sprite.material = _mat

	_fx_node = _MascotFxOverlay.new()
	_fx_node.name = "MascotFx"
	_fx_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_holder.add_child(_fx_node)

	_tap_btn = Button.new()
	_tap_btn.name = "MascotTapButton"
	_tap_btn.flat = true
	_tap_btn.focus_mode = Control.FOCUS_ALL
	_tap_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_tap_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var empty := StyleBoxEmpty.new()
	_tap_btn.add_theme_stylebox_override("normal", empty)
	_tap_btn.add_theme_stylebox_override("hover", empty)
	_tap_btn.add_theme_stylebox_override("pressed", empty)
	_tap_btn.add_theme_stylebox_override("disabled", empty)
	var foc := StyleBoxFlat.new()
	foc.draw_center = false
	foc.border_color = Color("#FFE0A3")
	foc.set_border_width_all(2)
	foc.set_corner_radius_all(36)
	_tap_btn.add_theme_stylebox_override("focus", foc)
	_tap_btn.pressed.connect(_on_tap_pressed)
	_tap_btn.visible = _interactive
	add_child(_tap_btn)


func configure(mascot_id: String, pose: String = "idle", target_size: Vector2 = Vector2(198, 198), interactive: bool = false) -> void:
	_ensure_nodes()
	custom_minimum_size = target_size
	size = target_size
	_interactive = interactive
	_tap_btn.visible = interactive
	_tap_btn.disabled = not interactive
	_fx_node.custom_minimum_size = target_size
	_fx_node.size = target_size
	_apply_mascot_data(mascot_id, pose)
	_set_default_state_for_pose(pose)


func transition_to_mascot(new_mascot_id: String, pose: String = "idle") -> void:
	_ensure_nodes()
	var m := MascotCatalog.get_mascot(new_mascot_id)
	var resolved_id := str(m["id"])
	if resolved_id == _mascot_id and _pose == pose and _sprite.texture != null:
		return

	# Clean any previous outgoing transition before launching a new one
	if _crossfade_tw != null and _crossfade_tw.is_valid():
		_crossfade_tw.kill()
	if _out_holder != null and is_instance_valid(_out_holder):
		_out_holder.queue_free()
		_out_holder = null

	if _sprite.texture != null and visible and is_inside_tree():
		var snap := TextureRect.new()
		snap.name = "OutgoingMascotSnapshot"
		snap.texture = _sprite.texture
		snap.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		snap.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		snap.size = _sprite.size
		snap.position = _body_holder.position
		snap.pivot_offset = snap.size * 0.5
		snap.scale = _body_holder.scale
		snap.rotation = _body_holder.rotation
		snap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(snap)
		move_child(snap, 0)
		_out_holder = snap

	_apply_mascot_data(resolved_id, pose)
	_set_default_state_for_pose(pose)
	MascotCatalog.evict_unused_except(resolved_id)

	if _out_holder != null and is_inside_tree():
		_body_holder.modulate.a = 0.0
		_crossfade_tw = create_tween().set_parallel(true)
		_crossfade_tw.tween_property(_out_holder, "modulate:a", 0.0, 0.20).set_trans(Tween.TRANS_SINE)
		_crossfade_tw.tween_property(_out_holder, "scale", _out_holder.scale * 0.90, 0.20).set_trans(Tween.TRANS_QUAD)
		_crossfade_tw.tween_property(_body_holder, "modulate:a", 1.0, 0.24).set_trans(Tween.TRANS_SINE)
		_crossfade_tw.chain().tween_callback(func() -> void:
			if _out_holder != null and is_instance_valid(_out_holder):
				_out_holder.queue_free()
				_out_holder = null
		)
	else:
		_body_holder.modulate.a = 1.0


func _apply_mascot_data(mascot_id: String, pose: String) -> void:
	var m := MascotCatalog.get_mascot(mascot_id)
	_mascot_id = str(m["id"])
	_species = str(m.get("species", "octopus"))
	_species_index = int(m.get("species_index", 0))
	_pose = pose
	_sparkle_color = m.get("sparkle_color", Color("#42D9D0")) as Color

	var fan_p := str(m.get("fan_layer", ""))
	var body_p := str(m.get("body_layer", ""))
	if _pose == "idle" and fan_p != "" and body_p != "" and ResourceLoader.exists(fan_p) and ResourceLoader.exists(body_p):
		_sprite.texture = ResourceLoader.load(body_p, "Texture2D", ResourceLoader.CACHE_MODE_REUSE) as Texture2D
		_fan_sprite.texture = ResourceLoader.load(fan_p, "Texture2D", ResourceLoader.CACHE_MODE_REUSE) as Texture2D
		_fan_sprite.visible = true
	else:
		_sprite.texture = MascotCatalog.load_pose_texture(_mascot_id, _pose)
		_fan_sprite.texture = null
		_fan_sprite.visible = false
	_last_pose_offset = m.get("display_offset", Vector2.ZERO) as Vector2
	match _pose:
		"win":
			_last_pose_scale = m.get("win_scale", Vector2.ONE) as Vector2
			_last_pose_offset = Vector2.ZERO
		"sad":
			_last_pose_scale = m.get("sad_scale", Vector2.ONE) as Vector2
			_last_pose_offset = Vector2.ZERO
		"sleep":
			_last_pose_scale = m.get("splash_scale", Vector2.ONE) as Vector2
			_last_pose_offset = Vector2.ZERO
		_:
			_last_pose_scale = m.get("display_scale", Vector2.ONE) as Vector2

	if _mat != null:
		_mat.set_shader_parameter("species_id", _species_index)
		var p_idx := 0
		if _pose == "win":
			p_idx = 1
		elif _pose == "sad":
			p_idx = 2
		elif _pose == "sleep":
			p_idx = 3
		_mat.set_shader_parameter("pose_mode", p_idx)
		_mat.set_shader_parameter("eye_l", m.get("eye_l", Vector2(0.35, 0.45)))
		_mat.set_shader_parameter("eye_r", m.get("eye_r", Vector2(0.55, 0.45)))
		_mat.set_shader_parameter("eye_rad", float(m.get("eye_rad", 0.082)))
		_mat.set_shader_parameter("lid_color", m.get("lid_color", Color("#42D9D0")))
		_mat.set_shader_parameter("glow_color", _sparkle_color)
		var mask_p := str(m.get("part_mask", ""))
		if mask_p != "" and ResourceLoader.exists(mask_p):
			_mat.set_shader_parameter("part_mask", ResourceLoader.load(mask_p, "Texture2D", ResourceLoader.CACHE_MODE_REUSE))
			_mat.set_shader_parameter("has_part_mask", 1.0)
		else:
			_mat.set_shader_parameter("has_part_mask", 0.0)
	if _fx_node != null:
		_fx_node.configure(_species_index, _sparkle_color)


func _set_default_state_for_pose(pose: String) -> void:
	match pose:
		"win":
			play_state(&"Celebrate")
		"sad":
			play_state(&"Disappointed")
		"sleep":
			play_state(&"Sleep")
		_:
			play_state(&"Idle")


func play_state(state_name: StringName) -> void:
	_state = state_name
	match state_name:
		&"TapReaction":
			_react_duration = 0.68
			_react_t = _react_duration
			if _fx_node != null:
				_fx_node.trigger_burst()
		&"Happy", &"Excited", &"Celebrate":
			_react_duration = 0.90
			_react_t = 0.45 if state_name == &"Happy" else 0.72
			if _fx_node != null:
				_fx_node.trigger_burst()
		&"Surprised", &"Wake":
			_wake_t = 0.42
		&"Blink":
			_blink_active = true
			_blink_t = 0.0
		_:
			pass


func _on_tap_pressed() -> void:
	if _react_t > 0.14:
		return # Guard against stacked overlapping tap animations
	play_state(&"TapReaction")
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.call("play_sfx", "merge")
	tapped.emit(_mascot_id)


func get_current_mascot_id() -> String:
	return _mascot_id


func get_current_state() -> StringName:
	return _state


func get_species() -> String:
	return _species


func get_animation_profile() -> String:
	return str(MascotCatalog.get_mascot(_mascot_id).get("animation_profile", "octopus_tentacles"))


func get_active_child_sprite_count() -> int:
	return 1 if (_sprite != null and _sprite.texture != null) else 0


func _process(delta: float) -> void:
	if not visible or _body_holder == null:
		return
	_time += delta

	# Natural randomized blink cycle (only while awake)
	if _pose != "sleep" and _state != &"Sleep":
		if _blink_active:
			_blink_t += delta
			if _blink_t >= 0.19:
				_blink_active = false
				_blink_t = 0.0
				_blink_timer = randf_range(2.5, 4.9)
		else:
			_blink_timer -= delta
			if _blink_timer <= 0.0:
				_blink_active = true
				_blink_t = 0.0
	else:
		_blink_active = false
		_blink_t = 0.0

	var react_hop := 0.0
	var react_sway := 0.0
	var react_sq := 0.0
	var react_n := 0.0
	if _react_t > 0.0:
		_react_t = maxf(_react_t - delta, 0.0)
		var p := 1.0 - (_react_t / maxf(_react_duration, 0.1))
		react_n = clampf(_react_t / maxf(_react_duration, 0.1), 0.0, 1.0)
		if _state == &"TapReaction" or _state == &"Celebrate" or _state == &"Excited" or _state == &"Happy":
			react_hop = -absf(sin(p * PI * 2.0)) * (15.0 if _species != "turtle" else 10.0) * (1.0 - p * 0.35)
			react_sq = sin(p * PI * 4.0) * 0.075 * (1.0 - p)
			react_sway = sin(p * PI * 3.0) * 0.08 * (1.0 - p)
		if _react_t == 0.0 and _state == &"TapReaction":
			_state = &"Idle"

	var wake_bump := 0.0
	if _wake_t > 0.0:
		_wake_t = maxf(_wake_t - delta, 0.0)
		var wp := 1.0 - (_wake_t / 0.42)
		wake_bump = sin(wp * PI) * 0.10
		if _wake_t == 0.0 and (_state == &"Wake" or _state == &"Surprised"):
			_state = &"Idle"

	# Species-specific baseline idle kinematics
	var bob_y := 0.0
	var bob_x := 0.0
	var rot := 0.0
	var br_x := 1.0
	var br_y := 1.0
	var energy := 1.0

	match _state:
		&"Sleep":
			bob_y = sin(_time * 1.55) * 4.5
			rot = sin(_time * 0.85) * 0.015
			var sb := sin(_time * 1.45) * 0.016
			br_x = 1.0 + sb
			br_y = 1.0 + sb
			energy = 0.35
		&"Disappointed":
			bob_y = 3.0 + sin(_time * 1.2) * 2.2
			rot = 0.032 + sin(_time * 0.9) * 0.014
			br_x = 1.01
			br_y = 0.985 + sin(_time * 1.3) * 0.008
			energy = 0.55
		_:
			match _species:
				"turtle":
					# Calm slow paddling & wise gentle head tilt
					bob_y = sin(_time * 1.35 + 0.2) * 5.2
					bob_x = cos(_time * 0.90) * 2.8
					rot = sin(_time * 0.95) * 0.032
					br_x = 1.0 + sin(_time * 1.7) * 0.014
					br_y = 1.0 - sin(_time * 1.7) * 0.012
				"jellyfish":
					# Pulsed upward swimming glide correlated cleanly with bell contraction
					var bell_cyc := sin(_time * 2.1)
					bob_y = -bell_cyc * 7.5 + sin(_time * 1.05) * 2.5
					bob_x = sin(_time * 0.85) * 4.5
					rot = cos(_time * 0.85) * 0.028
					br_x = 1.0 + bell_cyc * 0.026
					br_y = 1.0 - bell_cyc * 0.024
				"clownfish":
					# Playful figure-eight dart & cheerful fin sway inside hero area
					bob_x = sin(_time * 2.0) * 7.5
					bob_y = sin(_time * 4.0) * 4.0
					rot = cos(_time * 2.0) * 0.052
					br_x = 1.0 + sin(_time * 3.1) * 0.016
					br_y = 1.0 - sin(_time * 3.1) * 0.014
				"seahorse":
					# Graceful upright suspended curl & float
					bob_y = sin(_time * 1.55 + 0.5) * 6.5
					bob_x = sin(_time * 0.95) * 2.4
					rot = sin(_time * 1.15) * 0.028
					br_x = 1.0 + sin(_time * 2.0) * 0.013
					br_y = 1.0 - sin(_time * 2.0) * 0.010
				"anglerfish":
					# Curious hovering swim & gentle lure bob
					bob_y = sin(_time * 1.65) * 5.8
					bob_x = cos(_time * 1.15) * 4.2
					rot = sin(_time * 1.25) * 0.036
					br_x = 1.0 + sin(_time * 2.1) * 0.018
					br_y = 1.0 - sin(_time * 2.1) * 0.015
				"fire_dragon":
					# Cheerful hovering flutter-bob aligned with independent wing beat
					bob_y = sin(_time * 3.4) * 5.2 + sin(_time * 1.3) * 2.5
					bob_x = sin(_time * 1.1) * 2.6
					rot = cos(_time * 1.4) * 0.034
					br_x = 1.0 + sin(_time * 2.6) * 0.016
					br_y = 1.0 - sin(_time * 2.6) * 0.013
				"magma_turtle":
					# Steady warm breathing & ponderous cozy head nod
					bob_y = sin(_time * 1.45) * 4.0
					bob_x = cos(_time * 0.85) * 2.2
					rot = sin(_time * 1.05) * 0.026
					br_x = 1.0 + sin(_time * 1.8) * 0.015
					br_y = 1.0 - sin(_time * 1.8) * 0.012
				"fire_salamander":
					# Nimble curious head-tilt sway & sunny bounce
					bob_y = sin(_time * 2.1) * 4.8
					bob_x = sin(_time * 1.4) * 3.4
					rot = sin(_time * 1.7) * 0.042
					br_x = 1.0 + sin(_time * 2.4) * 0.016
					br_y = 1.0 - sin(_time * 2.4) * 0.013
				"fire_phoenix":
					# Joyful airy flight hover synced with crimson-gold wingbeats
					bob_y = sin(_time * 3.8) * 5.8 + sin(_time * 1.35) * 2.8
					bob_x = cos(_time * 1.2) * 3.0
					rot = sin(_time * 1.55) * 0.036
					br_x = 1.0 + sin(_time * 3.8) * 0.018
					br_y = 1.0 - sin(_time * 3.8) * 0.015
				"obsidian_wolf":
					# Gentle loyal puppy sit-breathe & curious head tilt
					bob_y = sin(_time * 1.7) * 3.6
					bob_x = sin(_time * 0.9) * 1.8
					rot = sin(_time * 1.25 + 0.4) * 0.034
					br_x = 1.0 + sin(_time * 2.0) * 0.016
					br_y = 1.0 - sin(_time * 2.0) * 0.014
				"fire_fox":
					# Sprightly nimble playful kit bounce & tail sway rhythm
					bob_y = -absf(sin(_time * 2.3)) * 4.2 + sin(_time * 1.4) * 2.0
					bob_x = sin(_time * 1.5) * 3.2
					rot = cos(_time * 1.7) * 0.044
					br_x = 1.0 + sin(_time * 2.6) * 0.017
					br_y = 1.0 - sin(_time * 2.6) * 0.014
				"flame_lion":
					# Proud warm heroic cub stance with steady chest swell
					bob_y = sin(_time * 1.85) * 3.8
					bob_x = cos(_time * 0.95) * 2.0
					rot = sin(_time * 1.15) * 0.028
					br_x = 1.0 + sin(_time * 2.1) * 0.017
					br_y = 1.0 - sin(_time * 2.1) * 0.014
				"solar_bird":
					# Serene radiant celestial glide synced with slow sun-wing beat
					bob_y = sin(_time * 2.4) * 6.4
					bob_x = cos(_time * 1.0) * 3.2
					rot = sin(_time * 1.25) * 0.032
					br_x = 1.0 + sin(_time * 2.8) * 0.016
					br_y = 1.0 - sin(_time * 2.8) * 0.014
				"ice_penguin":
					# Cheerful chubby penguin side-to-side waddle & tiny wing-flap bounce
					bob_x = sin(_time * 2.2) * 4.5
					bob_y = -absf(cos(_time * 2.2)) * 3.8
					rot = sin(_time * 2.2) * 0.068
					br_x = 1.0 + sin(_time * 4.4) * 0.016
					br_y = 1.0 - sin(_time * 4.4) * 0.014
				"arctic_fox":
					# Playful snow-fox curious head-tilt & nimble hop rhythm
					bob_y = -absf(sin(_time * 2.1)) * 3.6 + sin(_time * 1.3) * 1.8
					bob_x = sin(_time * 1.35) * 2.8
					rot = cos(_time * 1.45) * 0.042
					br_x = 1.0 + sin(_time * 2.5) * 0.015
					br_y = 1.0 - sin(_time * 2.5) * 0.013
				"ice_seal":
					# Squishy baby seal joyful body wiggle & gentle roll rock
					bob_y = sin(_time * 2.0) * 3.2
					bob_x = sin(_time * 1.2) * 2.4
					rot = sin(_time * 1.9) * 0.046
					br_x = 1.0 + sin(_time * 2.6) * 0.024
					br_y = 1.0 - sin(_time * 2.6) * 0.020
				"snowy_owl":
					# Soft owlet hover float with subtle curious head tilt
					bob_y = sin(_time * 3.0) * 5.0 + sin(_time * 1.2) * 2.2
					bob_x = cos(_time * 1.05) * 2.6
					rot = sin(_time * 1.35) * 0.052
					br_x = 1.0 + sin(_time * 3.2) * 0.017
					br_y = 1.0 - sin(_time * 3.2) * 0.014
				"ice_reindeer":
					# Merry hoof-tap bounce & proud gentle antler nod
					bob_y = -absf(sin(_time * 2.4)) * 4.0 + sin(_time * 1.2) * 1.5
					bob_x = sin(_time * 1.25) * 2.4
					rot = sin(_time * 1.6) * 0.036
					br_x = 1.0 + sin(_time * 2.4) * 0.016
					br_y = 1.0 - sin(_time * 2.4) * 0.013
				"arctic_hare":
					# Nimble triple-hop spring cadence with perked ear bounce
					bob_y = -absf(sin(_time * 2.9)) * 4.8 + sin(_time * 1.4) * 1.6
					bob_x = cos(_time * 1.55) * 2.8
					rot = sin(_time * 2.1) * 0.044
					br_x = 1.0 + sin(_time * 3.2) * 0.018
					br_y = 1.0 - sin(_time * 3.2) * 0.016
				"polar_bear":
					# Cozy chubby cub side-sway & happy tummy bounce
					bob_y = sin(_time * 1.9) * 3.8
					bob_x = sin(_time * 1.15) * 2.6
					rot = cos(_time * 1.35) * 0.038
					br_x = 1.0 + sin(_time * 2.2) * 0.022
					br_y = 1.0 - sin(_time * 2.2) * 0.018
				"woolly_mammoth":
					# Gentle woolly stomp & joyful trunk-lift bob
					bob_y = -absf(sin(_time * 1.85)) * 3.4 + sin(_time * 1.1) * 1.6
					bob_x = cos(_time * 1.05) * 2.2
					rot = sin(_time * 1.4) * 0.032
					br_x = 1.0 + sin(_time * 2.0) * 0.020
					br_y = 1.0 - sin(_time * 2.0) * 0.016
				"angel_bunny":
					# Cloud-soft joyful bunny hop, floppy ear bounce & flutter lift
					bob_y = -absf(sin(_time * 2.8)) * 5.2 + sin(_time * 1.4) * 1.6
					bob_x = sin(_time * 1.4) * 2.2
					rot = sin(_time * 2.2) * 0.038
					br_x = 1.0 + sin(_time * 2.8) * 0.018
					br_y = 1.0 - sin(_time * 2.8) * 0.015
				"baby_pegasus":
					# Cheerful hoof bounce paired with airy feathered wingbeat hover
					bob_y = -absf(sin(_time * 2.5)) * 4.4 + sin(_time * 3.8) * 2.2
					bob_x = cos(_time * 1.3) * 2.6
					rot = sin(_time * 1.6) * 0.034
					br_x = 1.0 + sin(_time * 2.5) * 0.016
					br_y = 1.0 - sin(_time * 2.5) * 0.014
				"celestial_unicorn":
					# Magical prancing jump rhythm with soft rainbow mane sway
					bob_y = -absf(sin(_time * 2.35)) * 5.4 + sin(_time * 1.25) * 1.8
					bob_x = sin(_time * 1.35) * 2.5
					rot = cos(_time * 1.5) * 0.036
					br_x = 1.0 + sin(_time * 2.4) * 0.017
					br_y = 1.0 - sin(_time * 2.4) * 0.015
				"divine_swan":
					# Graceful pearlescent float, head tilt, and serene feather wing breath
					bob_y = sin(_time * 1.75) * 4.8
					bob_x = cos(_time * 0.95) * 2.4
					rot = sin(_time * 1.45) * 0.048
					br_x = 1.0 + sin(_time * 2.1) * 0.016
					br_y = 1.0 - sin(_time * 2.1) * 0.013
				"moonlight_kitten":
					# Soft cat stretch breathing + nimble tail flick rhythm + curious head tilt
					bob_y = -absf(sin(_time * 2.0)) * 3.2 + sin(_time * 1.2) * 1.5
					bob_x = sin(_time * 1.15) * 2.2
					rot = sin(_time * 1.65) * 0.038
					br_x = 1.0 + sin(_time * 2.1) * 0.020
					br_y = 1.0 - sin(_time * 2.1) * 0.017
				"rainbow_peacock":
					# Playful rhythmic strut dance with gentle proud head nod
					bob_x = sin(_time * 2.1) * 3.8
					bob_y = -absf(cos(_time * 2.1)) * 3.4
					rot = sin(_time * 2.1) * 0.036
					br_x = 1.0 + sin(_time * 2.8) * 0.015
					br_y = 1.0 - sin(_time * 2.8) * 0.013
				"golden_deer":
					# Graceful nimble fawn step & noble gentle head lift
					bob_y = -absf(sin(_time * 2.15)) * 4.2 + sin(_time * 1.1) * 1.6
					bob_x = cos(_time * 1.15) * 2.4
					rot = sin(_time * 1.35) * 0.032
					br_x = 1.0 + sin(_time * 2.2) * 0.016
					br_y = 1.0 - sin(_time * 2.2) * 0.014
				"celestial_griffin":
					# Majestic aerial wingbeat hover & warm noble cub bounce
					bob_y = sin(_time * 3.4) * 5.2 + sin(_time * 1.25) * 2.4
					bob_x = cos(_time * 1.1) * 2.8
					rot = sin(_time * 1.45) * 0.034
					br_x = 1.0 + sin(_time * 3.4) * 0.017
					br_y = 1.0 - sin(_time * 3.4) * 0.014
				_:
					# Octopus: bouncy soft tentacle bob
					bob_y = sin(_time * 1.75 + 0.35) * 6.5
					rot = sin(_time * 1.15) * 0.036
					br_x = 1.0 + sin(_time * 2.2) * 0.018
					br_y = 1.0 - sin(_time * 2.2) * 0.014

			if _state == &"Celebrate" or _state == &"Excited" or _state == &"Happy":
				energy = 1.45
				bob_y += -absf(sin(_time * 2.6)) * 5.0

	var half := size * 0.5
	_body_holder.pivot_offset = half
	_body_holder.position = _last_pose_offset + Vector2(bob_x, bob_y + react_hop)
	_body_holder.rotation = rot + react_sway
	_body_holder.scale = Vector2(
		_last_pose_scale.x * (br_x - react_sq + wake_bump),
		_last_pose_scale.y * (br_y + react_sq + wake_bump)
	)

	if _fan_sprite != null and _fan_sprite.visible:
		_fan_sprite.pivot_offset = Vector2(size.x * 0.46, size.y * 0.58)
		var fan_open := 1.0 + sin(_time * 2.2) * 0.042 + react_n * 0.095 + (0.045 if _state == &"Celebrate" or _state == &"Happy" else 0.0)
		_fan_sprite.scale = Vector2(fan_open, 1.0 + (fan_open - 1.0) * 0.78)
		_fan_sprite.rotation = sin(_time * 1.75) * 0.028

	if _mat != null:
		_mat.set_shader_parameter("anim_time", _time)
		_mat.set_shader_parameter("energy", energy)
		var b_val := sin(clampf(_blink_t / 0.19, 0.0, 1.0) * PI) if _blink_active else 0.0
		_mat.set_shader_parameter("blink_amt", b_val)
		_mat.set_shader_parameter("reaction_amt", react_n)

	if _fx_node != null:
		_fx_node.step(delta, _time, react_n, _state == &"Celebrate" or _state == &"Happy")


class _MascotFxOverlay extends Control:
	var _species_index := 0
	var _color := Color("#42D9D0")
	var _motes: Array[Dictionary] = []
	var _glow_alpha := 0.0

	func configure(species_index: int, color: Color) -> void:
		_species_index = species_index
		_color = color
		queue_redraw()

	func trigger_burst() -> void:
		_glow_alpha = 1.0
		var c := size * 0.5
		if c.x < 10.0:
			c = Vector2(99, 99)
		for i in 8:
			var ang := float(i) * (TAU / 8.0) + randf_range(-0.25, 0.25)
			var spd := randf_range(28.0, 56.0)
			_motes.append({
				"pos": c + Vector2(cos(ang), sin(ang)) * randf_range(28.0, 48.0),
				"vel": Vector2(cos(ang), sin(ang)) * spd,
				"life": 0.0,
				"max_life": randf_range(0.45, 0.72),
				"rad": randf_range(2.2, 4.4),
			})
		if _motes.size() > 20:
			_motes = _motes.slice(_motes.size() - 20)

	func step(delta: float, _t: float, react_n: float, festive: bool) -> void:
		_glow_alpha = maxf(_glow_alpha - delta * 1.4, 0.18 if festive else react_n * 0.5)
		var kept: Array[Dictionary] = []
		for m in _motes:
			var nl := float(m["life"]) + delta
			if nl < float(m["max_life"]):
				m["life"] = nl
				m["pos"] = (m["pos"] as Vector2) + (m["vel"] as Vector2) * delta
				m["vel"] = (m["vel"] as Vector2) * 0.94
				kept.append(m)
		_motes = kept
		if _glow_alpha > 0.01 or _motes.size() > 0:
			queue_redraw()

	func _draw() -> void:
		var rainbow_pal := [Color("#FF9DD8"), Color("#FFE082"), Color("#8FF2D6"), Color("#8EC8FF"), Color("#C8A8FF")]
		for idx in _motes.size():
			var m := _motes[idx]
			var p := clampf(float(m["life"]) / float(m["max_life"]), 0.0, 1.0)
			var a := (1.0 - p) * 0.85
			var pos := m["pos"] as Vector2
			var rad := float(m["rad"]) * (1.0 - p * 0.4)
			var base_c: Color = rainbow_pal[idx % rainbow_pal.size()] if _species_index == 27 else _color
			var col := Color(base_c.r, base_c.g, base_c.b, a)
			draw_circle(pos, rad, col)
			draw_circle(pos, float(m["rad"]) * 0.45, Color(1, 1, 1, a * 0.9))
			if _species_index >= 22:
				var glint := rad * 2.1
				var gcol := Color(base_c.r, base_c.g, base_c.b, a * 0.82) if _species_index == 27 else Color(1.0, 0.94, 0.72, a * 0.78)
				draw_line(pos - Vector2(glint, 0), pos + Vector2(glint, 0), gcol, 1.2)
				draw_line(pos - Vector2(0, glint), pos + Vector2(0, glint), gcol, 1.2)
