extends SceneTree

## Isolated comparison benchmark (Section 8):
## Godot built-in RigidBody2D + CircleShape2D stack vs Custom Circle Solver architecture.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var root2d := Node2D.new()
	root.add_child(root2d)

	var bounds := Rect2(12, 110, 516, 740)
	# Floor & Side Walls
	var wall_body := StaticBody2D.new()
	root2d.add_child(wall_body)
	for box in [
		[Vector2(bounds.get_center().x, bounds.end.y + 20), Vector2(bounds.size.x + 80, 40)],
		[Vector2(bounds.position.x - 20, bounds.get_center().y), Vector2(40, bounds.size.y * 2)],
		[Vector2(bounds.end.x + 20, bounds.get_center().y), Vector2(40, bounds.size.y * 2)],
	]:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = box[1]
		cs.shape = rect
		cs.position = box[0]
		wall_body.add_child(cs)

	var pm := PhysicsMaterial.new()
	pm.bounce = 0.24
	pm.friction = 0.15

	var bodies: Array[RigidBody2D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 20:
		var rb := RigidBody2D.new()
		rb.gravity_scale = 1.25 # ~1225 px/s^2 at default 980
		rb.linear_damp = 0.08
		rb.lock_rotation = true
		rb.physics_material_override = pm
		rb.can_sleep = true
		var cs := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 48.0
		cs.shape = circ
		rb.add_child(cs)
		var col := i % 5
		var row := i / 5
		rb.position = Vector2(68.0 + col * 100.0 + (row % 2) * 20.0 + rng.randf_range(-6.0, 6.0), -50.0 - row * 98.0)
		root2d.add_child(rb)
		bodies.append(rb)

	var t0 := Time.get_ticks_usec()
	var settle_frame := -1
	for f in 240:
		await physics_frame
		var moving := 0
		for rb in bodies:
			if rb.linear_velocity.length() > 12.0:
				moving += 1
		if moving == 0 and f > 30 and settle_frame == -1:
			settle_frame = f
	var elapsed_ms := float(Time.get_ticks_usec() - t0) / 1000.0

	var sleeping_cnt := 0
	var max_overlap := 0.0
	var min_y := 9999.0
	for i in bodies.size():
		if bodies[i].sleeping:
			sleeping_cnt += 1
		min_y = minf(min_y, bodies[i].position.y)
		for j in range(i + 1, bodies.size()):
			var d := bodies[i].position.distance_to(bodies[j].position)
			max_overlap = maxf(max_overlap, 96.0 - d)

	print("RIGIDBODY2D_BENCH frames=240 total_ms=%.2f avg_step_ms=%.3f settle_frame=%d sleeping=%d/20 max_overlap=%.2fpx top_y=%.1f" % [
		elapsed_ms, elapsed_ms / 240.0, settle_frame, sleeping_cnt, max_overlap, min_y
	])
	quit(0)
