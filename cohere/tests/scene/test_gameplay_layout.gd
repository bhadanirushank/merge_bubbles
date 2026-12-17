extends RefCounted

## Phase 6 scene layout test (AC-6.5): Gameplay screen keeps HUD, Rescue Pod,
## Toolbelt (>= 44pt targets), MechanicCallout, and board_play_rect inside
## safe-area insets with zero overlap at 375x667 and 1024x1366.

const HUD_SCENE := "res://ark/ui/screens/gameplay/ark_gameplay_hud.tscn"

var _passed := 0
var _failed := 0


func _chk(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("GAMEPLAY_LAYOUT_FAIL: %s" % msg)


func run_suite(tree: SceneTree) -> Dictionary:
	_passed = 0
	_failed = 0

	if not ResourceLoader.exists(HUD_SCENE):
		_chk(false, "ArkGameplayHUD scene exists at %s" % HUD_SCENE)
		return {"passed": _passed, "failed": _failed}

	var packed := load(HUD_SCENE) as PackedScene
	_chk(packed != null, "ArkGameplayHUD PackedScene loads")
	if packed == null:
		return {"passed": _passed, "failed": _failed}

	var configs := [
		{"size": Vector2(375, 667), "top": 47, "bot": 34, "tag": "375x667"},
		{"size": Vector2(1024, 1366), "top": 24, "bot": 20, "tag": "1024x1366"},
	]

	for cfg in configs:
		var vp: Vector2 = cfg["size"]
		var top_in: int = int(cfg["top"])
		var bot_in: int = int(cfg["bot"])
		var tag: String = str(cfg["tag"])

		var host := Control.new()
		host.size = vp
		tree.root.add_child(host)

		var hud := packed.instantiate() as Control
		host.add_child(hud)
		hud.call("set_viewport_size_override", vp)
		hud.call("set_debug_safe_insets", top_in, bot_in, 0, 0)
		hud.call("apply_session_snapshot", {
			"level_num": 15,
			"tier": "medium",
			"realm": "fire",
			"moves": 4,
			"groups_completed": 1,
			"groups_total": 3,
			"rescue_active": true,
			"rescue_mascot_id": "mascot_fire_dragon",
			"rescue_mascot_name": "Ember",
			"rescue_remaining": 2,
			"rescue_required": 2,
			"boosters": {"link": 2, "lightbulb": 1, "compass": 3, "hammer": 1},
			"unlocked_boosters": {"link": true, "lightbulb": true, "compass": true, "hammer": true},
		})
		hud.call("set_tutorial_banner", true, "Chain Lock", "Chained bubbles open after other groups are done.")
		await tree.process_frame
		await tree.process_frame

		var safe_rect := Rect2(Vector2(0, top_in), Vector2(vp.x, vp.y - top_in - bot_in))
		var pause_btn := hud.find_child("GameplayPauseButton", true, false) as Control
		var top_bar := hud.find_child("GameplayTopBar", true, false) as Control
		var rescue_chip := hud.find_child("RescuePodChip", true, false) as Control
		var toolbelt := hud.find_child("ToolbeltDock", true, false) as Control
		var callout := hud.find_child("MechanicCallout", true, false) as Control

		_chk(pause_btn != null and pause_btn.size.x >= 44.0 and pause_btn.size.y >= 44.0, "%s: Pause button >= 44x44pt" % tag)
		_chk(top_bar != null and rescue_chip != null and toolbelt != null, "%s: TopBar, RescuePodChip, ToolbeltDock exist" % tag)

		if top_bar != null and toolbelt != null:
			var top_r := top_bar.get_global_rect()
			var tool_r := toolbelt.get_global_rect()
			var play_rect: Rect2 = hud.call("get_board_play_rect")
			_chk(top_r.position.y >= safe_rect.position.y - 1.0, "%s: TopBar inside top safe inset" % tag)
			_chk(tool_r.end.y <= safe_rect.end.y + 1.0, "%s: Toolbelt inside bottom safe inset" % tag)
			_chk(not top_r.intersects(tool_r), "%s: TopBar and Toolbelt never overlap" % tag)
			_chk(play_rect.size.x >= 260.0 and play_rect.size.y >= 240.0, "%s: Board play rect has generous gameplay area" % tag)
			_chk(play_rect.position.y >= top_r.end.y - 2.0, "%s: Board play rect starts below TopBar" % tag)
			_chk(play_rect.end.y <= tool_r.position.y + 2.0, "%s: Board play rect ends above Toolbelt" % tag)
			if rescue_chip != null and rescue_chip.visible:
				var r_rect := rescue_chip.get_global_rect()
				_chk(not r_rect.intersects(top_r), "%s: RescuePodChip does not overlap TopBar" % tag)
				_chk(play_rect.position.y >= r_rect.end.y - 2.0, "%s: Board play rect clears RescuePodChip" % tag)
			if callout != null and callout.visible:
				var c_rect := callout.get_global_rect()
				_chk(c_rect.end.y <= tool_r.position.y + 1.0, "%s: MechanicCallout stays above Toolbelt" % tag)

		for kind in ["link", "lightbulb", "compass", "hammer"]:
			var b_ctrl := hud.find_child("ToolbeltBtn_%s" % kind, true, false) as Control
			_chk(b_ctrl != null and b_ctrl.visible and b_ctrl.size.x >= 44.0 and b_ctrl.size.y >= 44.0, "%s: ToolbeltBtn_%s >= 44x44pt" % [tag, kind])
			if b_ctrl != null:
				var br := b_ctrl.get_global_rect()
				_chk(safe_rect.encloses(br.grow(-1.0)), "%s: ToolbeltBtn_%s inside safe area" % [tag, kind])

		host.queue_free()
		await tree.process_frame

	return {"passed": _passed, "failed": _failed}
