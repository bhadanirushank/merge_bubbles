extends RefCounted

const SHELL_SCENE := "res://ark/ui/screens/shell/ark_shell.tscn"
const RESCUE_CARD_SCENE := "res://ark/ui/screens/results/rescue_card_screen.tscn"


func run_suite(tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var host := Control.new()
	host.size = Vector2(1024, 1366)
	tree.root.add_child(host)

	var packed := load(SHELL_SCENE) as PackedScene
	var shell := packed.instantiate() as Control
	host.add_child(shell)
	shell.call("set_viewport_size_override", Vector2(1024, 1366))
	shell.call("on_enter", {"tab": 1, "onboarding_just_completed": true})
	await tree.process_frame
	await tree.process_frame

	# 1. TabBar centered <= 560pt on iPad
	var tab_bar := shell.call("get_tab_bar") as Control
	if tab_bar != null and tab_bar.get_global_rect().size.x <= 560.5:
		p += 1
	else:
		f += 1
		errs.append("ArkTabBar width on iPad must stay <= 560pt")

	# 2. VoyageTab exposes side-by-side two-pane layout on iPad (>= 700px)
	var voyage_two_pane := shell.find_child("VoyageTwoPane", true, false) as Container
	var pane_left := shell.find_child("VoyageLeftPane", true, false) as Control
	var pane_right := shell.find_child("VoyageRightPane", true, false) as Control
	if voyage_two_pane != null and pane_left != null and pane_right != null and pane_right.global_position.x > pane_left.global_position.x + 120.0:
		p += 1
	else:
		f += 1
		errs.append("VoyageTab must lay out VoyageLeftPane & VoyageRightPane side-by-side at 1024px")

	# 3. JournalTab exposes 2-column grid on iPad (>= 700px)
	shell.call("select_tab", 3, false)
	await tree.process_frame
	await tree.process_frame
	var j_grid := shell.find_child("JournalCardsList", true, false) as GridContainer
	if j_grid != null and j_grid.columns == 2:
		p += 1
	else:
		f += 1
		errs.append("JournalTab JournalCardsList must switch to 2 columns at 1024px")

	host.queue_free()
	await tree.process_frame

	# 4. RescueCardScreen keeps CTAs <= 560pt centered on 1024x1366
	var rc_host := Control.new()
	rc_host.size = Vector2(1024, 1366)
	tree.root.add_child(rc_host)
	var rc := (load(RESCUE_CARD_SCENE) as PackedScene).instantiate() as Control
	rc_host.add_child(rc)
	rc.call("set_viewport_size_override", Vector2(1024, 1366))
	rc.call("configure", {"level_num": 3, "realm": "ocean", "tier": "easy", "stars": 3, "total_coins": 75, "coin_breakdown": {"base": 60, "treasure_tide": 15, "total": 75}}, false)
	await tree.process_frame
	await tree.process_frame
	var next_btn := rc.find_child("RescueCardNextButton", true, false) as Control
	if next_btn != null and next_btn.get_global_rect().size.x <= 560.5:
		p += 1
	else:
		f += 1
		errs.append("RescueCardNextButton must stay <= 560pt centered on iPad")
	rc_host.queue_free()
	await tree.process_frame

	return {"passed": p, "failed": f, "errors": errs}
