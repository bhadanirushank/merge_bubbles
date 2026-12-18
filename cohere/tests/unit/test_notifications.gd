extends RefCounted

const NotifScript := preload("res://ark/services/notification_service.gd")


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	# 1. Honest non-iOS fallback copy (since this runs on Windows/macOS/headless)
	var fallback_msg: String = NotifScript.get_platform_status_text()
	if not NotifScript.is_native_available() and fallback_msg.find("iPhone and iPad") >= 0:
		p += 1
	else:
		f += 1
		errs.append("Non-iOS fallback should honestly report 'Available on iPhone and iPad', got '%s'" % fallback_msg)

	# 2. Pre-prompt timing: false before L10 / first Daily Rescue; true at L10 or first Daily; false once shown
	var st := SaveService.default_data(1700000000)
	if not NotifScript.should_show_pre_prompt(st):
		p += 1
	else:
		f += 1
		errs.append("Pre-prompt must not show on fresh install before L10 or Daily")

	for i in range(1, 11):
		st["completed_levels"][str(i)] = true
	if NotifScript.should_show_pre_prompt(st):
		p += 1
	else:
		f += 1
		errs.append("Pre-prompt should be eligible once Level 10 is completed")

	NotifScript.mark_pre_prompt_shown(st)
	if not NotifScript.should_show_pre_prompt(st) and bool(st["notification_prefs"]["prompt_shown"]):
		p += 1
	else:
		f += 1
		errs.append("Pre-prompt should not re-trigger after prompt_shown=true")

	# Daily Rescue trigger also makes pre-prompt eligible when < 10 levels
	var st_daily := SaveService.default_data(1700000000)
	st_daily["daily"]["last_date"] = "2026-12-18"
	if NotifScript.should_show_pre_prompt(st_daily):
		p += 1
	else:
		f += 1
		errs.append("Pre-prompt should trigger after first Daily Rescue")

	# 3. Schedule plan caps at 1 notification per calendar day even with hearts_full + daily enabled
	st["notification_prefs"]["enabled"] = true
	st["notification_prefs"]["daily_time"] = "19:00"
	st["notification_prefs"]["hearts_full"] = true
	var plan: Array[Dictionary] = NotifScript.build_schedule_plan(st, "2026-12-18", 1766050000, 1766060000)
	var by_day := {}
	var dup_day := false
	for item in plan:
		var day_k := str(item.get("date", ""))
		by_day[day_k] = int(by_day.get(day_k, 0)) + 1
		if int(by_day[day_k]) > 1:
			dup_day = true
	if not plan.is_empty() and not dup_day:
		p += 1
	else:
		f += 1
		errs.append("Daily notification planner must schedule <= 1 notification per day, got %s" % str(plan))

	# 4. Disabled notifications produces empty schedule
	st["notification_prefs"]["enabled"] = false
	var empty_plan: Array[Dictionary] = NotifScript.build_schedule_plan(st, "2026-12-18", 1766050000, 1766060000)
	if empty_plan.is_empty():
		p += 1
	else:
		f += 1
		errs.append("Disabled notification_prefs must yield 0 scheduled notifications")

	return {"passed": p, "failed": f, "errors": errs}
