extends RefCounted

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"


func run_suite(tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	for _w in 3:
		await tree.process_frame
	var before_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# 1. Tab switch + sheet cycle on ArkShell
	var packed := load(SHELL_SCENE) as PackedScene
	var shell := packed.instantiate() as Control
	tree.root.add_child(shell)
	shell.call("on_enter", {"tab": 0, "onboarding_just_completed": true})
	await tree.process_frame

	for cycle in 3:
		for ti in [0, 1, 2, 3]:
			shell.call("select_tab", ti, false)
			await tree.process_frame

	shell.queue_free()
	for _i in 6:
		await tree.process_frame

	var after_shell_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if after_shell_orphans - before_orphans == 0:
		p += 1
	else:
		f += 1
		errs.append("ArkShell tab cycling leaked %d orphan nodes" % (after_shell_orphans - before_orphans))

	# 2. BoardController + LevelSession lifecycle
	var bc := BoardController.new()
	bc.configure_bounds(Rect2(12.0, 140.0, 516.0, 680.0))
	tree.root.add_child(bc)
	var ls := LevelSession.new()
	ls.bind(bc, tree.root.get_node_or_null("/root/GameManager"))
	bc.start_level(0)
	ls.start_session(0)
	ls.sync_from_board(bc.board)
	await tree.process_frame
	ls.unbind()
	bc.queue_free()
	for _i in 6:
		await tree.process_frame

	var after_board_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	if after_board_orphans - before_orphans == 0:
		p += 1
	else:
		f += 1
		errs.append("Board/Session cycle leaked %d orphan nodes" % (after_board_orphans - before_orphans))

	return {"passed": p, "failed": f, "errors": errs}
