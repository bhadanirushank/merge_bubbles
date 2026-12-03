extends SceneTree

## Headless CPU frame-time & leak benchmark on the heaviest level (Level 35).


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var before_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	var bc := BoardController.new()
	bc.configure_bounds(Rect2(12.0, 140.0, 516.0, 680.0))
	root.add_child(bc)

	var t0 := Time.get_ticks_usec()
	bc.start_level(maxi(LevelRepository.count() - 1, 0))
	var load_ms := float(Time.get_ticks_usec() - t0) / 1000.0

	for _i in 5:
		await process_frame

	var samples: Array[float] = []
	var dt := 1.0 / 60.0
	for _f in 600:
		var s := Time.get_ticks_usec()
		bc._physics_process(dt)
		bc._process(dt)
		var elapsed_ms := float(Time.get_ticks_usec() - s) / 1000.0
		samples.append(elapsed_ms)

	samples.sort()
	var total := 0.0
	for v in samples:
		total += v
	var avg_ms := total / float(samples.size())
	var p95_ms := samples[int(floor(float(samples.size()) * 0.95))]
	var p99_ms := samples[int(floor(float(samples.size()) * 0.99))]
	var max_ms := samples[samples.size() - 1]
	var bubble_count: int = bc.board.get("bubbles", []).size()

	bc.queue_free()
	for _i in 4:
		await process_frame

	var after_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var orphan_delta := after_orphans - before_orphans

	print("PERF_SUMMARY load_ms=%.3f bubbles=%d avg_ms=%.3f p95_ms=%.3f p99_ms=%.3f max_ms=%.3f orphan_delta=%d" % [
		load_ms, bubble_count, avg_ms, p95_ms, p99_ms, max_ms, orphan_delta
	])

	if avg_ms > 4.0 or p95_ms > 8.0 or orphan_delta > 0:
		push_error("Performance or leak regression detected")
		quit(1)
		return

	print("PERF_OK")
	quit(0)
