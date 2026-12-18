extends RefCounted


func run_suite(tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var bc := BoardController.new()
	bc.configure_bounds(Rect2(12.0, 140.0, 516.0, 680.0))
	tree.root.add_child(bc)

	var t0 := Time.get_ticks_usec()
	bc.start_level(maxi(LevelRepository.count() - 1, 0))
	var load_ms := float(Time.get_ticks_usec() - t0) / 1000.0

	for _i in 4:
		await tree.process_frame

	var samples: Array[float] = []
	var dt := 1.0 / 60.0
	for _f in 300:
		var s := Time.get_ticks_usec()
		bc._physics_process(dt)
		bc._process(dt)
		samples.append(float(Time.get_ticks_usec() - s) / 1000.0)

	samples.sort()
	var total := 0.0
	for v in samples:
		total += v
	var avg_ms := total / float(samples.size())
	var p95_ms := samples[int(floor(float(samples.size()) * 0.95))]

	bc.queue_free()
	for _i in 4:
		await tree.process_frame

	if avg_ms <= 6.0 and p95_ms <= 12.0:
		p += 1
	else:
		f += 1
		errs.append("CPU frame budget exceeded: avg=%.3fms p95=%.3fms" % [avg_ms, p95_ms])

	if load_ms <= 1500.0:
		p += 1
	else:
		f += 1
		errs.append("Level load exceeded 1500ms budget: load=%.3fms" % load_ms)

	print("PHASE12_PERF_FRAME load_ms=%.3f avg_ms=%.3f p95_ms=%.3f" % [load_ms, avg_ms, p95_ms])
	return {"passed": p, "failed": f, "errors": errs}
