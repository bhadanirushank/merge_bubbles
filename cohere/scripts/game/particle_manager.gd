class_name ParticleManager
extends Node2D

## Pooled lightweight VFX for rising bubble fountains, star sparkles, and HUD flyouts.

const COIN_TEX := preload("res://assets/textures/icon_coin.png")

var _mote_pool: Array[_MoteNode] = []
static var active_kingdom: String = "ocean"


static func set_active_kingdom(kingdom: String) -> void:
	active_kingdom = kingdom


func _ready() -> void:
	z_index = 60
	# Pre-warm pool to prevent runtime allocations in hot loops
	for _i in 48:
		var m := _MoteNode.new()
		m.visible = false
		m.set_process(false)
		add_child(m)
		_mote_pool.append(m)


func spawn_bubble_fountain(origin: Vector2, count: int = 32) -> void:
	var wave := _WaveRingNode.new()
	var wave_col := Color("#42D9D0")
	var particle_col := Color(0.32, 0.90, 0.88, 0.94)
	var kind := 0
	match active_kingdom:
		"fire":
			wave_col = Color("#FF8736")
			particle_col = Color(1.0, 0.68, 0.26, 0.94)
			kind = 1
		"ice":
			wave_col = Color("#8FEAFF")
			particle_col = Color(0.76, 0.96, 1.0, 0.95)
			kind = 2
		"heaven":
			wave_col = Color("#EFC66E")
			particle_col = Color(1.0, 0.92, 0.68, 0.94)
			kind = 3
		_:
			pass
	wave.configure(origin, wave_col)
	add_child(wave)

	for i in count:
		var m: _MoteNode = _acquire_mote()
		var spread_x: float = randf_range(-42.0, 42.0)
		var spread_y: float = randf_range(-18.0, 22.0)
		var rad: float = randf_range(4.0, 12.5)
		var up_spd: float = randf_range(-340.0, -130.0) if kind != 2 else randf_range(-190.0, 110.0)
		var drift_x: float = randf_range(-95.0, 95.0)
		m.configure_fountain(
			origin + Vector2(spread_x, spread_y),
			Vector2(drift_x, up_spd),
			rad,
			randf_range(0.70, 1.25),
			particle_col,
			kind
		)


func spawn_sparkle_burst(origin: Vector2, color: Color = Color(0.26, 0.85, 0.82), count: int = 16) -> void:
	var use_col: Color = color
	match active_kingdom:
		"fire":
			use_col = color.lerp(Color("#FFD17A"), 0.55)
		"ice":
			use_col = color.lerp(Color("#8FEAFF"), 0.55)
		"heaven":
			use_col = color.lerp(Color("#EFC66E"), 0.55)
		_:
			pass
	for i in count:
		var m: _MoteNode = _acquire_mote()
		var ang: float = (TAU / float(count)) * float(i) + randf_range(-0.2, 0.2)
		var spd: float = randf_range(95.0, 240.0)
		m.configure_sparkle(
			origin,
			Vector2(cos(ang), sin(ang)) * spd,
			randf_range(3.5, 6.5),
			randf_range(0.32, 0.58),
			use_col
		)


func spawn_stone_fusion(origin: Vector2, stage_color: Color) -> void:
	var wave := _WaveRingNode.new()
	wave.configure(origin, Color("#FF9A3C").lerp(stage_color, 0.35))
	add_child(wave)
	for i in 14:
		var m: _MoteNode = _acquire_mote()
		var ang: float = (TAU / 14.0) * float(i) + randf_range(-0.22, 0.22)
		var spd: float = randf_range(85.0, 210.0)
		m.configure_fountain(
			origin + Vector2(cos(ang), sin(ang)) * randf_range(6.0, 18.0),
			Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -45.0),
			randf_range(3.2, 6.4),
			randf_range(0.38, 0.68),
			Color(1.0, 0.72, 0.24).lerp(stage_color, 0.25),
			1
		)


func spawn_stone_rejection(origin: Vector2) -> void:
	for i in 9:
		var m: _MoteNode = _acquire_mote()
		var ang: float = (TAU / 9.0) * float(i) + randf_range(-0.3, 0.3)
		var spd: float = randf_range(90.0, 195.0)
		m.configure_sparkle(
			origin + Vector2(cos(ang), sin(ang)) * 18.0,
			Vector2(cos(ang), sin(ang)) * spd,
			randf_range(3.0, 5.2),
			randf_range(0.24, 0.42),
			Color(1.0, 0.22, 0.12)
		)


func spawn_stone_shatter(origin: Vector2, stone_radius: float = 64.0) -> void:
	var wave := _WaveRingNode.new()
	wave.configure(origin, Color("#FFB84D"))
	add_child(wave)
	var frag_cnt := 16
	for i in frag_cnt:
		var ang: float = (TAU / float(frag_cnt)) * float(i) + randf_range(-0.18, 0.18)
		var dist: float = randf_range(stone_radius * 0.15, stone_radius * 0.55)
		var shard := _RockShardNode.new()
		shard.configure(
			origin + Vector2(cos(ang), sin(ang)) * dist,
			Vector2(cos(ang), sin(ang)) * randf_range(120.0, 290.0) + Vector2(0.0, -110.0),
			randf_range(6.5, 13.5),
			randf_range(0.55, 0.92)
		)
		add_child(shard)
	for i in 28:
		var m: _MoteNode = _acquire_mote()
		var ang_s: float = randf_range(0.0, TAU)
		var spd_s: float = randf_range(110.0, 320.0)
		m.configure_fountain(
			origin + Vector2(randf_range(-24.0, 24.0), randf_range(-16.0, 16.0)),
			Vector2(cos(ang_s), sin(ang_s)) * spd_s + Vector2(0.0, -85.0),
			randf_range(3.5, 8.2),
			randf_range(0.55, 1.05),
			Color(1.0, 0.72, 0.24),
			1
		)


func spawn_pearl_fusion(origin: Vector2, stage_color: Color) -> void:
	var wave := _WaveRingNode.new()
	wave.configure(origin, Color("#7FF5EE").lerp(stage_color, 0.35))
	add_child(wave)
	for i in 12:
		var m: _MoteNode = _acquire_mote()
		var ang: float = (TAU / 12.0) * float(i) + randf_range(-0.22, 0.22)
		var spd: float = randf_range(75.0, 195.0)
		m.configure_fountain(
			origin + Vector2(cos(ang), sin(ang)) * randf_range(6.0, 18.0),
			Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -55.0),
			randf_range(3.2, 6.2),
			randf_range(0.42, 0.74),
			Color(0.86, 0.98, 1.0).lerp(stage_color, 0.30),
			0
		)


func spawn_pearl_rejection(origin: Vector2) -> void:
	for i in 9:
		var m: _MoteNode = _acquire_mote()
		var ang: float = (TAU / 9.0) * float(i) + randf_range(-0.3, 0.3)
		var spd: float = randf_range(85.0, 185.0)
		m.configure_sparkle(
			origin + Vector2(cos(ang), sin(ang)) * 18.0,
			Vector2(cos(ang), sin(ang)) * spd,
			randf_range(3.0, 5.2),
			randf_range(0.24, 0.42),
			Color(1.0, 0.42, 0.56)
		)


func spawn_pearl_shatter(origin: Vector2, pearl_radius: float = 64.0) -> void:
	var wave := _WaveRingNode.new()
	wave.configure(origin, Color("#FFD699"))
	add_child(wave)
	var orb_cnt := 14
	for i in orb_cnt:
		var ang: float = (TAU / float(orb_cnt)) * float(i) + randf_range(-0.20, 0.20)
		var dist: float = randf_range(pearl_radius * 0.12, pearl_radius * 0.55)
		var bead := _PearlBeadNode.new()
		bead.configure(
			origin + Vector2(cos(ang), sin(ang)) * dist,
			Vector2(cos(ang), sin(ang)) * randf_range(95.0, 250.0) + Vector2(0.0, -105.0),
			randf_range(4.2, 8.8),
			randf_range(0.55, 0.98),
			i % 3 == 0
		)
		add_child(bead)
	for i in 24:
		var m: _MoteNode = _acquire_mote()
		var ang_s: float = randf_range(0.0, TAU)
		var spd_s: float = randf_range(100.0, 290.0)
		var col := Color(1.0, 0.92, 0.80) if (i % 3 == 0) else Color(0.56, 0.96, 0.96)
		m.configure_fountain(
			origin + Vector2(randf_range(-20.0, 20.0), randf_range(-16.0, 16.0)),
			Vector2(cos(ang_s), sin(ang_s)) * spd_s + Vector2(0.0, -75.0),
			randf_range(3.6, 8.0),
			randf_range(0.58, 1.05),
			col,
			0
		)


func spawn_ice_impact_sparkle(contact_pos: Vector2, impact_speed: float) -> void:
	var sparkle_cnt := 4 if impact_speed >= 260.0 else 2
	for i in sparkle_cnt:
		var m: _MoteNode = _acquire_mote()
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(45.0, 130.0)
		m.configure_sparkle(
			contact_pos + Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0)),
			Vector2(cos(ang), sin(ang)) * spd,
			randf_range(2.2, 4.2),
			randf_range(0.18, 0.34),
			Color(0.86, 0.98, 1.0)
		)


func spawn_ice_fusion(origin: Vector2, stage_color: Color, is_charged_stage: bool = false, merged_words: int = 2) -> void:
	var ice_col := Color("#30DED6") # Stage 2: Awakened Turquoise
	if merged_words >= 4:
		ice_col = Color("#FFE07A") # Stage 4: Royal Golden-White
	elif is_charged_stage or merged_words == 3:
		ice_col = Color("#B786FA") # Stage 3: Enchanted Lavender-Purple
	var wave := _WaveRingNode.new()
	wave.configure(origin, ice_col.lerp(stage_color, 0.25))
	add_child(wave)
	var mote_cnt := 18 if (is_charged_stage or merged_words >= 3) else 14
	for i in mote_cnt:
		var m: _MoteNode = _acquire_mote()
		var ang: float = (TAU / float(mote_cnt)) * float(i) + randf_range(-0.2, 0.2)
		var spd: float = randf_range(75.0, 210.0 if (is_charged_stage or merged_words >= 3) else 175.0)
		m.configure_fountain(
			origin + Vector2(cos(ang), sin(ang)) * randf_range(8.0, 22.0),
			Vector2(cos(ang), sin(ang)) * spd + Vector2(0.0, -45.0),
			randf_range(3.2, 6.4),
			randf_range(0.42, 0.78),
			ice_col.lerp(Color(0.95, 0.99, 1.0), 0.32),
			2
		)
	if is_charged_stage or merged_words >= 3:
		for s in 5:
			var ang_c: float = (TAU / 5.0) * float(s) + randf_range(-0.25, 0.25)
			var shard := _IceShardNode.new()
			shard.configure(
				origin + Vector2(cos(ang_c), sin(ang_c)) * 16.0,
				Vector2(cos(ang_c), sin(ang_c)) * randf_range(75.0, 145.0) + Vector2(0.0, -45.0),
				randf_range(4.2, 6.8),
				randf_range(0.32, 0.52),
				Color(0.76, 0.62, 0.98) if merged_words == 3 else Color(0.98, 0.86, 0.45)
			)
			add_child(shard)


func spawn_ice_crack_sparks(origin: Vector2, block_radius: float = 62.0) -> void:
	for i in 8:
		var m: _MoteNode = _acquire_mote()
		var ang: float = (TAU / 8.0) * float(i) + randf_range(-0.25, 0.25)
		var col := Color(1.0, 0.90, 0.50) if (i % 2 == 0) else Color(0.86, 0.98, 1.0)
		m.configure_sparkle(
			origin + Vector2(cos(ang), sin(ang)) * (block_radius * 0.45),
			Vector2(cos(ang), sin(ang)) * randf_range(65.0, 145.0),
			randf_range(2.6, 4.8),
			randf_range(0.22, 0.36),
			col
		)


func spawn_ice_rejection(origin: Vector2) -> void:
	for i in 8:
		var m: _MoteNode = _acquire_mote()
		var ang: float = (TAU / 8.0) * float(i) + randf_range(-0.25, 0.25)
		var col := Color(1.0, 0.38, 0.42) if i % 2 == 0 else Color(0.82, 0.94, 1.0)
		m.configure_sparkle(
			origin + Vector2(cos(ang), sin(ang)) * 18.0,
			Vector2(cos(ang), sin(ang)) * randf_range(75.0, 155.0),
			randf_range(2.8, 4.8),
			randf_range(0.22, 0.38),
			col
		)


func spawn_ice_shatter(origin: Vector2, block_radius: float = 65.0) -> void:
	# 1. Cold-gold shockwave + brilliant golden-white crystalline flash core
	var wave := _WaveRingNode.new()
	wave.configure(origin, Color("#FFE285"))
	add_child(wave)
	var flash := _IceFlashNode.new()
	flash.configure(origin, block_radius * 1.18, Color(1.0, 0.92, 0.62))
	add_child(flash)

	# 2. Translucent faceted GOLDEN and BLUE ice fragments bursting outward naturally
	var shard_cnt := 18
	for i in shard_cnt:
		var ang: float = (TAU / float(shard_cnt)) * float(i) + randf_range(-0.20, 0.20)
		var dist: float = randf_range(block_radius * 0.14, block_radius * 0.62)
		var shard := _IceShardNode.new()
		var tint := Color(0.98, 0.82, 0.36) if (i % 2 == 0) else Color(0.56, 0.88, 1.00)
		shard.configure(
			origin + Vector2(cos(ang), sin(ang)) * dist,
			Vector2(cos(ang), sin(ang)) * randf_range(115.0, 295.0) + Vector2(0.0, -110.0),
			randf_range(6.2, 13.0),
			randf_range(0.56, 0.98),
			tint
		)
		add_child(shard)

	# 3. Golden sparkles, icy blue snowflakes & frost mist particles
	for i in 28:
		var m: _MoteNode = _acquire_mote()
		var ang_s: float = randf_range(0.0, TAU)
		var spd_s: float = randf_range(90.0, 280.0)
		var col := Color(1.0, 0.90, 0.56) if (i % 2 == 0) else Color(0.68, 0.93, 1.0)
		m.configure_fountain(
			origin + Vector2(randf_range(-24.0, 24.0), randf_range(-18.0, 18.0)),
			Vector2(cos(ang_s), sin(ang_s)) * spd_s + Vector2(0.0, -65.0),
			randf_range(3.6, 8.6),
			randf_range(0.60, 1.12),
			col,
			2
		)


func spawn_cloud_impact_mist(contact_pos: Vector2, impact_speed: float) -> void:
	var n_motes := 5 if impact_speed >= 260.0 else 3
	for i in n_motes:
		var m: _MoteNode = _acquire_mote()
		var ang: float = randf_range(0.0, TAU)
		var col := Color(1.0, 0.96, 0.82) if (i % 2 == 0) else Color(0.86, 0.95, 1.0)
		m.configure_sparkle(
			contact_pos + Vector2(randf_range(-8.0, 8.0), randf_range(-8.0, 8.0)),
			Vector2(cos(ang), sin(ang)) * randf_range(28.0, 82.0),
			randf_range(2.2, 4.4),
			randf_range(0.22, 0.42),
			col
		)


func spawn_cloud_fusion(origin: Vector2, stage_color: Color, is_charged_stage: bool = false, merged_words: int = 2) -> void:
	var mist_col := Color("#9EE2FF") # Stage 2: Sky-blue pastel mist
	if merged_words >= 4:
		mist_col = Color("#FFE68A") # Stage 4: Royal golden light
	elif is_charged_stage or merged_words == 3:
		mist_col = Color("#E7B8FF") # Stage 3: Lavender-blush celestial shimmer
	var wave := _WaveRingNode.new()
	wave.configure(origin, mist_col.lerp(stage_color, 0.22))
	add_child(wave)

	for p in 4:
		var ang_p: float = (TAU / 4.0) * float(p) + randf_range(-0.35, 0.35)
		var puff := _CloudPuffNode.new()
		puff.configure(
			origin + Vector2(cos(ang_p), sin(ang_p)) * randf_range(10.0, 22.0),
			Vector2(cos(ang_p), sin(ang_p)) * randf_range(24.0, 56.0) + Vector2(0.0, -18.0),
			randf_range(9.0, 15.0),
			randf_range(0.42, 0.68),
			mist_col.lerp(Color(1.0, 0.99, 0.96), 0.55)
		)
		add_child(puff)

	var mote_cnt := 16 if (is_charged_stage or merged_words >= 3) else 12
	for i in mote_cnt:
		var m: _MoteNode = _acquire_mote()
		var ang: float = (TAU / float(mote_cnt)) * float(i) + randf_range(-0.22, 0.22)
		var col := Color(1.0, 0.92, 0.64) if (i % 3 == 0) else mist_col.lerp(Color(1.0, 0.98, 0.99), 0.38)
		m.configure_sparkle(
			origin + Vector2(cos(ang), sin(ang)) * randf_range(8.0, 24.0),
			Vector2(cos(ang), sin(ang)) * randf_range(45.0, 130.0) + Vector2(0.0, -24.0),
			randf_range(3.0, 5.8),
			randf_range(0.36, 0.68),
			col
		)


func spawn_cloud_rejection(origin: Vector2) -> void:
	for p in 3:
		var ang_p := (TAU / 3.0) * float(p) + randf_range(-0.3, 0.3)
		var puff := _CloudPuffNode.new()
		puff.configure(
			origin + Vector2(cos(ang_p), sin(ang_p)) * 14.0,
			Vector2(cos(ang_p), sin(ang_p)) * randf_range(28.0, 55.0),
			randf_range(7.0, 11.0),
			randf_range(0.28, 0.44),
			Color(1.0, 0.72, 0.76)
		)
		add_child(puff)


func spawn_cloud_dissolve(origin: Vector2, cloud_radius: float = 65.0) -> void:
	# Luminous royal heavenly dissolve: expanding light ring, warm flash, soft drifting cloud puffs & golden stars
	var wave := _WaveRingNode.new()
	wave.configure(origin, Color("#FFE488"))
	add_child(wave)
	var flash := _IceFlashNode.new()
	flash.configure(origin, cloud_radius * 1.25, Color(1.0, 0.95, 0.74))
	add_child(flash)

	var puff_cnt := 14
	for i in puff_cnt:
		var ang: float = (TAU / float(puff_cnt)) * float(i) + randf_range(-0.22, 0.22)
		var dist: float = randf_range(cloud_radius * 0.14, cloud_radius * 0.56)
		var puff := _CloudPuffNode.new()
		var tint := Color(1.0, 0.99, 0.97) if (i % 3 != 0) else Color(0.95, 0.89, 1.0)
		if i % 4 == 0:
			tint = Color(0.88, 0.96, 1.0)
		puff.configure(
			origin + Vector2(cos(ang), sin(ang)) * dist,
			Vector2(cos(ang), sin(ang)) * randf_range(42.0, 115.0) + Vector2(0.0, -54.0),
			randf_range(10.0, 19.0),
			randf_range(0.62, 1.08),
			tint
		)
		add_child(puff)

	for i in 26:
		var m: _MoteNode = _acquire_mote()
		var ang_s: float = randf_range(0.0, TAU)
		var spd_s: float = randf_range(65.0, 210.0)
		var col := Color(1.0, 0.92, 0.58) if (i % 2 == 0) else Color(0.86, 0.93, 1.0)
		m.configure_sparkle(
			origin + Vector2(randf_range(-24.0, 24.0), randf_range(-18.0, 18.0)),
			Vector2(cos(ang_s), sin(ang_s)) * spd_s + Vector2(0.0, -48.0),
			randf_range(3.6, 8.2),
			randf_range(0.58, 1.05),
			col
		)


func _chain_kingdom_colors(kingdom: String = "") -> Dictionary:
	var k := kingdom if kingdom != "" else active_kingdom
	match k:
		"fire":
			return {"trail": Color("#FF8A2B"), "glow": Color("#FFD15C"), "shard": Color("#382A2B"), "kind": 1}
		"ice":
			return {"trail": Color("#7EE6FF"), "glow": Color("#FFFFFF"), "shard": Color("#BDEFFF"), "kind": 2}
		"heaven":
			return {"trail": Color("#FFD664"), "glow": Color("#FFF7D6"), "shard": Color("#F5CA5C"), "kind": 3}
		_:
			return {"trail": Color("#52EAE4"), "glow": Color("#E0FFFF"), "shard": Color("#9BB6D0"), "kind": 0}


func spawn_chain_energy_trail(from_pos: Vector2, target_node: Node2D, kingdom: String = "", on_arrive: Callable = Callable()) -> void:
	var pal := _chain_kingdom_colors(kingdom)
	var comet := _ChainTrailNode.new()
	comet.configure(from_pos, target_node, Color(pal["trail"]), Color(pal["glow"]), self, on_arrive)
	add_child(comet)


func spawn_chain_crack(origin: Vector2, kingdom: String = "") -> void:
	var pal := _chain_kingdom_colors(kingdom)
	var kind: int = int(pal["kind"])
	for i in 8:
		var ang: float = (TAU / 8.0) * float(i) + randf_range(-0.25, 0.25)
		var spd: float = randf_range(80.0, 175.0)
		var m: _MoteNode = _acquire_mote()
		m.configure_sparkle(origin + Vector2(0, 12), Vector2(cos(ang), sin(ang)) * spd, randf_range(3.0, 5.2), randf_range(0.24, 0.42), Color(pal["glow"]))
	for j in 3:
		var ang_s: float = randf_range(0.0, TAU)
		var shard := _ChainShardNode.new()
		shard.configure(origin + Vector2(randf_range(-10.0, 10.0), 12.0), Vector2(cos(ang_s), sin(ang_s)) * randf_range(95.0, 165.0) + Vector2(0.0, -70.0), randf_range(4.2, 6.8), 0.45, Color(pal["shard"]), Color(pal["trail"]), kind == 1 or kind == 3)
		add_child(shard)


func spawn_chain_break(origin: Vector2, bubble_radius: float = 48.0, kingdom: String = "") -> void:
	var pal := _chain_kingdom_colors(kingdom)
	var kind: int = int(pal["kind"])
	var wave := _WaveRingNode.new()
	wave.configure(origin, Color(pal["trail"]))
	add_child(wave)

	for i in 10:
		var ang: float = (TAU / 10.0) * float(i) + randf_range(-0.18, 0.18)
		var shard := _ChainShardNode.new()
		shard.configure(
			origin + Vector2(cos(ang), sin(ang)) * randf_range(8.0, bubble_radius * 0.45),
			Vector2(cos(ang), sin(ang)) * randf_range(120.0, 260.0) + Vector2(0.0, -90.0),
			randf_range(5.0, 9.0),
			randf_range(0.45, 0.78),
			Color(pal["shard"]),
			Color(pal["trail"]),
			kind == 1 or kind == 3
		)
		add_child(shard)

	for i in 18:
		var m: _MoteNode = _acquire_mote()
		var ang_m: float = randf_range(0.0, TAU)
		var spd_m: float = randf_range(85.0, 240.0)
		var col_m: Color = Color(pal["glow"]) if (i % 2 == 0) else Color(pal["trail"])
		if kind == 3:
			m.configure_sparkle(origin, Vector2(cos(ang_m), sin(ang_m)) * spd_m, randf_range(4.0, 7.5), randf_range(0.38, 0.70), col_m)
		else:
			m.configure_fountain(origin, Vector2(cos(ang_m), sin(ang_m)) * spd_m + Vector2(0.0, -40.0), randf_range(3.6, 7.2), randf_range(0.42, 0.80), col_m, kind)


func spawn_rescue_break(origin: Vector2, prison_radius: float = 56.0, kingdom: String = "") -> void:
	var pal := _chain_kingdom_colors(kingdom)
	var kind: int = int(pal["kind"])
	var wave := _WaveRingNode.new()
	wave.configure(origin, Color(pal["trail"]))
	add_child(wave)

	for i in 12:
		var ang: float = (TAU / 12.0) * float(i) + randf_range(-0.18, 0.18)
		var shard := _ChainShardNode.new()
		shard.configure(
			origin + Vector2(cos(ang), sin(ang)) * randf_range(8.0, prison_radius * 0.55),
			Vector2(cos(ang), sin(ang)) * randf_range(130.0, 290.0) + Vector2(0.0, -100.0),
			randf_range(5.5, 10.0),
			randf_range(0.50, 0.85),
			Color(pal["glow"]).lerp(Color(pal["shard"]), 0.4),
			Color(pal["trail"]),
			true
		)
		add_child(shard)

	for i in 26:
		var m: _MoteNode = _acquire_mote()
		var ang_m: float = randf_range(0.0, TAU)
		var spd_m: float = randf_range(90.0, 260.0)
		var col_m: Color = Color(pal["glow"]) if (i % 2 == 0) else Color(pal["trail"])
		if kind == 3:
			m.configure_sparkle(origin, Vector2(cos(ang_m), sin(ang_m)) * spd_m, randf_range(4.2, 8.0), randf_range(0.45, 0.82), col_m)
		else:
			m.configure_fountain(origin, Vector2(cos(ang_m), sin(ang_m)) * spd_m + Vector2(0.0, -55.0), randf_range(4.2, 8.8), randf_range(0.48, 0.90), col_m, kind)


func spawn_capsule_tick(origin: Vector2, kingdom: String = "") -> void:
	spawn_chain_crack(origin, kingdom)


func spawn_capsule_open(origin: Vector2, cap_radius: float = 54.0, kingdom: String = "") -> void:
	var k := kingdom if kingdom != "" else active_kingdom
	var pal := _chain_kingdom_colors(k)
	var kind: int = int(pal["kind"])
	var wave := _WaveRingNode.new()
	wave.configure(origin, Color(pal["trail"]))
	add_child(wave)

	if k == "ocean":
		# Iridescent mother-of-pearl beads & ocean bubbles
		for i in 12:
			var ang: float = (TAU / 12.0) * float(i) + randf_range(-0.2, 0.2)
			var bead := _PearlBeadNode.new()
			bead.configure(
				origin + Vector2(cos(ang), sin(ang)) * randf_range(8.0, cap_radius * 0.5),
				Vector2(cos(ang), sin(ang)) * randf_range(95.0, 235.0) + Vector2(0.0, -90.0),
				randf_range(4.0, 8.2),
				randf_range(0.50, 0.90),
				i % 3 == 0
			)
			add_child(bead)
	elif k == "fire":
		# Phoenix Egg: magical flames + rising golden/crimson phoenix feathers
		for i in 10:
			var ang_f: float = (TAU / 10.0) * float(i) + randf_range(-0.22, 0.22)
			var feather := _PhoenixFeatherNode.new()
			feather.configure(
				origin + Vector2(cos(ang_f), sin(ang_f)) * randf_range(8.0, cap_radius * 0.45),
				Vector2(cos(ang_f), sin(ang_f)) * randf_range(90.0, 210.0) + Vector2(0.0, -145.0),
				randf_range(7.0, 12.0),
				randf_range(0.65, 1.05),
				Color("#FF5824") if i % 2 == 0 else Color("#FFD24C")
			)
			add_child(feather)
	elif k == "ice":
		# Frozen Crystal: sharp translucent ice shards
		for i in 14:
			var ang_i: float = (TAU / 14.0) * float(i) + randf_range(-0.18, 0.18)
			var shard := _ChainShardNode.new()
			shard.configure(
				origin + Vector2(cos(ang_i), sin(ang_i)) * randf_range(8.0, cap_radius * 0.52),
				Vector2(cos(ang_i), sin(ang_i)) * randf_range(130.0, 280.0) + Vector2(0.0, -95.0),
				randf_range(5.5, 10.5),
				randf_range(0.48, 0.85),
				Color("#BFEFFF"),
				Color("#FFFFFF"),
				true
			)
			add_child(shard)
	else:
		# Heaven Celestial Lotus: blooming golden-ivory petals
		for i in 12:
			var ang_h: float = (TAU / 12.0) * float(i) + randf_range(-0.2, 0.2)
			var petal := _PhoenixFeatherNode.new()
			petal.configure(
				origin + Vector2(cos(ang_h), sin(ang_h)) * randf_range(8.0, cap_radius * 0.45),
				Vector2(cos(ang_h), sin(ang_h)) * randf_range(80.0, 195.0) + Vector2(0.0, -110.0),
				randf_range(6.5, 11.0),
				randf_range(0.60, 1.00),
				Color("#FFF8E6") if i % 2 == 0 else Color("#FFD766")
			)
			add_child(petal)

	for i in 24:
		var m: _MoteNode = _acquire_mote()
		var ang_m: float = randf_range(0.0, TAU)
		var spd_m: float = randf_range(85.0, 250.0)
		var col_m: Color = Color(pal["glow"]) if (i % 2 == 0) else Color(pal["trail"])
		if kind == 3:
			m.configure_sparkle(origin, Vector2(cos(ang_m), sin(ang_m)) * spd_m, randf_range(4.2, 7.8), randf_range(0.45, 0.80), col_m)
		else:
			m.configure_fountain(origin, Vector2(cos(ang_m), sin(ang_m)) * spd_m + Vector2(0.0, -50.0), randf_range(4.0, 8.2), randf_range(0.46, 0.88), col_m, kind)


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
	lbl.add_theme_font_override("font", UITheme.get_rounded_font(700))
	lbl.add_theme_font_size_override("font_size", 24)
	lbl.add_theme_color_override("font_color", Color(0.94, 1.0, 0.97))
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.17, 0.27))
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


class _WaveRingNode extends Node2D:
	var _life := 0.0
	var _max_life := 0.42
	var _col := Color("#42D9D0")

	func configure(pos: Vector2, col: Color) -> void:
		position = pos
		_col = col
		_life = 0.0
		z_index = -2

	func _process(delta: float) -> void:
		_life += delta
		if _life >= _max_life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(_life / _max_life, 0.0, 1.0)
		var r: float = lerpf(32.0, 138.0, 1.0 - pow(1.0 - t, 2.2))
		var a: float = (1.0 - t) * 0.72
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(_col.r, _col.g, _col.b, a), lerpf(5.0, 1.5, t), true)


class _MoteNode extends Node2D:
	var _vel := Vector2.ZERO
	var _gravity: float = 0.0
	var _life: float = 0.0
	var _max_life: float = 0.6
	var _rad: float = 6.0
	var _col: Color = Color.WHITE
	var _is_star: bool = false
	var _kind: int = 0

	func configure_fountain(pos: Vector2, vel: Vector2, rad: float, dur: float, col: Color, kind: int = 0) -> void:
		position = pos
		_vel = vel
		_kind = kind
		_gravity = 90.0 if kind == 2 else -175.0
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
		if not _is_star:
			_vel.x += sin(_life * 11.0 + _rad * 2.1) * 55.0 * delta
		_vel *= 0.96 if _is_star else 0.985
		position += _vel * delta
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(1.0 - _life / _max_life, 0.0, 1.0)
		var smooth_a: float = smoothstep(0.0, 0.35, t)
		var c := Color(_col.r, _col.g, _col.b, _col.a * smooth_a)
		if _is_star:
			draw_line(Vector2(-_rad, 0), Vector2(_rad, 0), c, 2.0)
			draw_line(Vector2(0, -_rad), Vector2(0, _rad), c, 2.0)
			draw_circle(Vector2.ZERO, _rad * 0.45, Color(1.0, 0.94, 0.76, smooth_a))
		elif _kind == 1:
			# Fire: glowing ember orb with hot golden core
			draw_circle(Vector2.ZERO, _rad * 0.95, Color(c.r, c.g * 0.65, 0.15, c.a * 0.35))
			draw_circle(Vector2.ZERO, _rad * 0.55, Color(1.0, 0.88, 0.48, c.a * 0.92))
		elif _kind == 2:
			# Ice: crisp 6-point snowflake crystal
			for k in 3:
				var ang: float = float(k) * PI / 3.0
				var dv := Vector2(cos(ang), sin(ang)) * (_rad * 0.88)
				draw_line(-dv, dv, Color(0.88, 0.98, 1.0, c.a * 0.88), 1.8)
			draw_circle(Vector2.ZERO, _rad * 0.28, Color(1, 1, 1, c.a * 0.92))
		elif _kind == 3:
			# Heaven: soft glowing golden-pearl feather / celestial orb
			draw_circle(Vector2.ZERO, _rad * 0.9, Color(1.0, 0.90, 0.65, c.a * 0.28))
			draw_line(Vector2(-_rad * 0.8, -_rad * 0.25), Vector2(_rad * 0.8, _rad * 0.25), Color(1.0, 0.98, 0.92, c.a * 0.88), 2.4)
			draw_circle(Vector2.ZERO, _rad * 0.38, Color(1.0, 0.97, 0.82, c.a * 0.90))
		else:
			# Ocean: miniature translucent water-pearl sphere
			draw_circle(Vector2.ZERO, _rad, Color(c.r * 0.35, c.g * 0.86, c.b, c.a * 0.26))
			draw_arc(Vector2.ZERO, _rad * 0.88, 0.25, 2.6, 12, Color(c.r, c.g, c.b, c.a * 0.36), maxf(_rad * 0.14, 1.0), true)
			draw_arc(Vector2.ZERO, _rad, 0.0, TAU, 20, Color(0.76, 1.0, 0.96, c.a * 0.72), maxf(_rad * 0.16, 1.2), true)
			draw_circle(Vector2(-_rad * 0.32, -_rad * 0.34), maxf(_rad * 0.26, 1.2), Color(1, 1, 1, c.a * 0.90))
			draw_circle(Vector2(_rad * 0.34, _rad * 0.32), maxf(_rad * 0.10, 0.8), Color(1.0, 0.90, 0.68, c.a * 0.52))


class _RockShardNode extends Node2D:
	var _vel := Vector2.ZERO
	var _spin := 0.0
	var _life := 0.0
	var _max_life := 0.75
	var _pts := PackedVector2Array()

	func configure(pos: Vector2, vel: Vector2, rad: float, dur: float) -> void:
		position = pos
		_vel = vel
		_spin = randf_range(-9.0, 9.0)
		rotation = randf_range(0.0, TAU)
		_max_life = dur
		z_index = 5
		var sides := 5
		for k in sides:
			var a := (TAU / float(sides)) * float(k) + randf_range(-0.25, 0.25)
			var r := rad * randf_range(0.62, 1.15)
			_pts.append(Vector2(cos(a), sin(a)) * r)

	func _process(delta: float) -> void:
		_life += delta
		if _life >= _max_life:
			queue_free()
			return
		_vel.y += 580.0 * delta
		_vel.x *= 0.97
		position += _vel * delta
		rotation += _spin * delta
		queue_redraw()

	func _draw() -> void:
		var a: float = clampf(1.0 - pow(_life / _max_life, 1.4), 0.0, 1.0)
		draw_colored_polygon(_pts, Color(0.14, 0.08, 0.08, a * 0.96))
		if _pts.size() >= 3:
			var glow_pts := PackedVector2Array()
			for p in _pts:
				glow_pts.append(p * 0.55)
			draw_colored_polygon(glow_pts, Color(0.95, 0.42, 0.10, a * 0.42))
			var ring := _pts.duplicate()
			ring.append(_pts[0])
			draw_polyline(ring, Color(1.0, 0.62, 0.18, a * 0.78), 1.4, true)


class _ChainTrailNode extends Node2D:
	var _start := Vector2.ZERO
	var _target_node: Node2D
	var _last_target := Vector2.ZERO
	var _ctrl := Vector2.ZERO
	var _col := Color("#52EAE4")
	var _core := Color.WHITE
	var _pm: ParticleManager
	var _on_arrive: Callable
	var _t := 0.0
	var _dur := 0.24
	var _emit_accum := 0.0

	func configure(from_pos: Vector2, target_node: Node2D, col: Color, core: Color, pm: ParticleManager, on_arrive: Callable) -> void:
		position = from_pos
		_start = from_pos
		_target_node = target_node
		_last_target = target_node.position if (target_node != null and is_instance_valid(target_node)) else from_pos
		var side: float = -1.0 if _last_target.x >= from_pos.x else 1.0
		_ctrl = (from_pos + _last_target) * 0.5 + Vector2(side * 38.0, -56.0)
		_col = col
		_core = core
		_pm = pm
		_on_arrive = on_arrive
		z_index = 20

	func _process(delta: float) -> void:
		_t += delta / _dur
		if _target_node != null and is_instance_valid(_target_node):
			_last_target = _target_node.position
		var u: float = clampf(_t, 0.0, 1.0)
		var inv: float = 1.0 - u
		position = inv * inv * _start + 2.0 * inv * u * _ctrl + u * u * _last_target
		_emit_accum += delta
		if _pm != null and _emit_accum >= 0.025:
			_emit_accum = 0.0
			var m := _pm._acquire_mote()
			m.configure_sparkle(position, Vector2(randf_range(-28.0, 28.0), randf_range(-28.0, 28.0)), randf_range(2.6, 4.4), 0.22, _col)
		queue_redraw()
		if _t >= 1.0:
			if _on_arrive.is_valid():
				_on_arrive.call()
			queue_free()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 12.0, Color(_col.r, _col.g, _col.b, 0.34))
		draw_circle(Vector2.ZERO, 6.2, _core)


class _ChainShardNode extends Node2D:
	var _vel := Vector2.ZERO
	var _spin := 0.0
	var _life := 0.0
	var _max_life := 0.55
	var _fill := Color.SILVER
	var _rim := Color.WHITE
	var _is_glow := false
	var _pts := PackedVector2Array()

	func configure(pos: Vector2, vel: Vector2, rad: float, dur: float, fill_col: Color, rim_col: Color, glow_edge: bool) -> void:
		position = pos
		_vel = vel
		_spin = randf_range(-11.0, 11.0)
		rotation = randf_range(0.0, TAU)
		_max_life = dur
		_fill = fill_col
		_rim = rim_col
		_is_glow = glow_edge
		z_index = 6
		for k in 4:
			var a := (TAU / 4.0) * float(k) + randf_range(-0.22, 0.22)
			var rx := rad * (1.25 if (k % 2 == 0) else 0.72)
			_pts.append(Vector2(cos(a), sin(a)) * rx)

	func _process(delta: float) -> void:
		_life += delta
		if _life >= _max_life:
			queue_free()
			return
		_vel.y += 460.0 * delta
		_vel.x *= 0.98
		position += _vel * delta
		rotation += _spin * delta
		queue_redraw()

	func _draw() -> void:
		var a: float = clampf(1.0 - pow(_life / _max_life, 1.5), 0.0, 1.0)
		draw_colored_polygon(_pts, Color(_fill.r, _fill.g, _fill.b, a * 0.94))
		if _pts.size() >= 3:
			var ring := _pts.duplicate()
			ring.append(_pts[0])
			draw_polyline(ring, Color(_rim.r, _rim.g, _rim.b, a * (0.95 if _is_glow else 0.75)), 1.5, true)


class _PearlBeadNode extends Node2D:
	var _vel := Vector2.ZERO
	var _rad := 6.0
	var _life := 0.0
	var _max_life := 0.7
	var _rose := false

	func configure(pos: Vector2, vel: Vector2, rad: float, dur: float, is_rose: bool) -> void:
		position = pos
		_vel = vel
		_rad = rad
		_max_life = dur
		_rose = is_rose
		z_index = 6

	func _process(delta: float) -> void:
		_life += delta
		if _life >= _max_life:
			queue_free()
			return
		_vel.y += 280.0 * delta
		_vel.x *= 0.985
		position += _vel * delta
		queue_redraw()

	func _draw() -> void:
		var a: float = clampf(1.0 - pow(_life / _max_life, 1.5), 0.0, 1.0)
		var base := Color(1.0, 0.88, 0.90, a * 0.94) if _rose else Color(0.84, 0.98, 1.0, a * 0.94)
		var halo := Color(1.0, 0.82, 0.56, a * 0.42) if _rose else Color(0.45, 0.94, 0.92, a * 0.42)
		draw_circle(Vector2.ZERO, _rad * 1.32, halo)
		draw_circle(Vector2.ZERO, _rad, base)
		draw_circle(Vector2(-_rad * 0.30, -_rad * 0.32), _rad * 0.36, Color(1.0, 1.0, 1.0, a * 0.95))


class _PhoenixFeatherNode extends Node2D:
	var _vel := Vector2.ZERO
	var _rad := 9.0
	var _spin := 0.0
	var _life := 0.0
	var _max_life := 0.8
	var _col := Color("#FFD24C")

	func configure(pos: Vector2, vel: Vector2, rad: float, dur: float, col: Color) -> void:
		position = pos
		_vel = vel
		_rad = rad
		_spin = randf_range(-4.5, 4.5)
		rotation = randf_range(0.0, TAU)
		_max_life = dur
		_col = col
		z_index = 8

	func _process(delta: float) -> void:
		_life += delta
		if _life >= _max_life:
			queue_free()
			return
		_vel.y += 110.0 * delta
		_vel.x += sin(_life * 9.0 + _rad) * 48.0 * delta
		_vel *= 0.97
		position += _vel * delta
		rotation += _spin * delta
		queue_redraw()

	func _draw() -> void:
		var a: float = clampf(1.0 - pow(_life / _max_life, 1.6), 0.0, 1.0)
		var pts := PackedVector2Array([
			Vector2(0.0, -_rad * 1.15),
			Vector2(_rad * 0.48, -_rad * 0.15),
			Vector2(0.0, _rad * 1.05),
			Vector2(-_rad * 0.48, -_rad * 0.15),
		])
		draw_colored_polygon(pts, Color(_col.r, _col.g, _col.b, a * 0.92))
		draw_line(Vector2(0.0, -_rad), Vector2(0.0, _rad * 0.95), Color(1.0, 0.98, 0.85, a * 0.85), 1.4)


class _IceFlashNode extends Node2D:
	var _rad := 70.0
	var _life := 0.0
	var _max_life := 0.22
	var _tint := Color(0.76, 0.96, 1.0)

	func configure(pos: Vector2, rad: float, tint: Color = Color(0.76, 0.96, 1.0)) -> void:
		position = pos
		_rad = rad
		_tint = tint
		z_index = 9

	func _process(delta: float) -> void:
		_life += delta
		if _life >= _max_life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(_life / _max_life, 0.0, 1.0)
		var a: float = pow(1.0 - t, 1.8)
		var r: float = _rad * (0.45 + 0.72 * t)
		draw_circle(Vector2.ZERO, r, Color(_tint.r, _tint.g, _tint.b, a * 0.44))
		draw_circle(Vector2.ZERO, r * 0.56, Color(1.0, 0.99, 0.95, a * 0.80))


class _IceShardNode extends Node2D:
	var _vel := Vector2.ZERO
	var _spin := 0.0
	var _life := 0.0
	var _max_life := 0.8
	var _pts := PackedVector2Array()
	var _tint := Color(0.74, 0.93, 1.0)

	func configure(pos: Vector2, vel: Vector2, rad: float, dur: float, tint: Color = Color(0.74, 0.93, 1.0)) -> void:
		position = pos
		_vel = vel
		_spin = randf_range(-10.5, 10.5)
		rotation = randf_range(0.0, TAU)
		_max_life = dur
		_tint = tint
		z_index = 7
		var sides := 4 if randf() < 0.45 else 5
		for k in sides:
			var a := (TAU / float(sides)) * float(k) + randf_range(-0.28, 0.28)
			var r := rad * randf_range(0.55, 1.18)
			_pts.append(Vector2(cos(a), sin(a)) * r)

	func _process(delta: float) -> void:
		_life += delta
		if _life >= _max_life:
			queue_free()
			return
		_vel.y += 520.0 * delta
		_vel.x *= 0.982
		position += _vel * delta
		rotation += _spin * delta
		queue_redraw()

	func _draw() -> void:
		var a: float = clampf(1.0 - pow(_life / _max_life, 1.5), 0.0, 1.0)
		draw_colored_polygon(_pts, Color(_tint.r, _tint.g, _tint.b, a * 0.82))
		if _pts.size() >= 3:
			var facet_pts := PackedVector2Array()
			for p in _pts:
				facet_pts.append(p * 0.52)
			draw_colored_polygon(facet_pts, Color(minf(1.0, _tint.r + 0.25), minf(1.0, _tint.g + 0.16), minf(1.0, _tint.b + 0.18), a * 0.65))
			var ring := _pts.duplicate()
			ring.append(_pts[0])
			draw_polyline(ring, Color(1.0, 0.99, 0.96, a * 0.94), 1.4, true)


class _CloudPuffNode extends Node2D:
	var _vel := Vector2.ZERO
	var _life := 0.0
	var _max_life := 0.8
	var _rad := 12.0
	var _tint := Color(1.0, 0.99, 0.97)

	func configure(pos: Vector2, vel: Vector2, rad: float, dur: float, tint: Color = Color(1.0, 0.99, 0.97)) -> void:
		position = pos
		_vel = vel
		_rad = rad
		_max_life = dur
		_tint = tint
		z_index = 8

	func _process(delta: float) -> void:
		_life += delta
		if _life >= _max_life:
			queue_free()
			return
		_vel.y -= 28.0 * delta
		_vel *= 0.965
		position += _vel * delta
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(_life / _max_life, 0.0, 1.0)
		var a: float = sin(PI * clampf(t * 1.15, 0.0, 1.0)) * (1.0 - t * 0.65)
		var r: float = _rad * (0.72 + 0.55 * t)
		draw_circle(Vector2.ZERO, r, Color(_tint.r, _tint.g, _tint.b, a * 0.68))
		draw_circle(Vector2(-r * 0.34, -r * 0.14), r * 0.64, Color(1.0, 0.99, 0.97, a * 0.58))
		draw_circle(Vector2(r * 0.32, -r * 0.08), r * 0.58, Color(1.0, 0.96, 0.82, a * 0.52))


func spawn_hammer_impact(origin: Vector2, obj_radius: float = 60.0, kingdom: String = "ocean") -> void:
	var flash := _HammerImpactFlashNode.new()
	flash.configure(origin, maxf(obj_radius * 1.48, 72.0), kingdom)
	add_child(flash)

	match kingdom:
		"fire":
			spawn_stone_shatter(origin, obj_radius)
		"ice":
			spawn_ice_shatter(origin, obj_radius)
		"heaven":
			spawn_cloud_dissolve(origin, obj_radius)
			spawn_sparkle_burst(origin, Color("#FFE478"), 18)
		_:
			spawn_pearl_shatter(origin, obj_radius)
			spawn_bubble_fountain(origin, 18)

	# Golden-turquoise arcane mallet burst stars layered over kingdom shatter
	spawn_sparkle_burst(origin, Color(1.0, 0.90, 0.44), 14)


class _HammerImpactFlashNode extends Node2D:
	var _rad := 80.0
	var _life := 0.0
	var _max_life := 0.28
	var _ring_col := Color("#4CEEF0")

	func configure(pos: Vector2, rad: float, kingdom: String) -> void:
		position = pos
		_rad = rad
		match kingdom:
			"fire":
				_ring_col = Color("#FFAA3B")
			"ice":
				_ring_col = Color("#8CEFFF")
			"heaven":
				_ring_col = Color("#FFE680")
			_:
				_ring_col = Color("#54F0EE")
		z_index = 18

	func _process(delta: float) -> void:
		_life += delta
		if _life >= _max_life:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t: float = clampf(_life / _max_life, 0.0, 1.0)
		var a: float = pow(1.0 - t, 1.7)
		var r: float = _rad * (0.42 + 0.86 * t)
		# Outer turquoise/kingdom shockwave + brilliant golden-white core flash
		draw_arc(Vector2.ZERO, r * 1.15, 0.0, TAU, 40, Color(_ring_col.r, _ring_col.g, _ring_col.b, a * 0.85), lerpf(7.0, 1.5, t), true)
		draw_circle(Vector2.ZERO, r * 0.72, Color(1.0, 0.92, 0.56, a * 0.48))
		draw_circle(Vector2.ZERO, r * 0.36, Color(1.0, 0.99, 0.92, a * 0.88))
		for k in 8:
			var ang := (TAU / 8.0) * float(k) + 0.18
			var p1 := Vector2(cos(ang), sin(ang)) * (r * 0.24)
			var p2 := Vector2(cos(ang), sin(ang)) * (r * (1.28 if k % 2 == 0 else 0.92))
			draw_line(p1, p2, Color(1.0, 0.95, 0.74, a * 0.90), lerpf(4.2, 1.2, t), true)
