extends Node

## Phase 11 Notification Service (spec §6.12):
## - Max 1 notification per calendar day
## - Never requests OS permission on cold boot (pre-prompt triggers after L10 or first Daily Rescue)
## - Honest non-iOS fallback copy ("Available on iPhone and iPad")

const MAX_PER_DAY := 1
const ALLOWED_TIMES := ["08:00", "12:00", "19:00", "21:00"]


static func is_native_available() -> bool:
	return OS.get_name() == "iOS" and Engine.has_singleton("WordArkNative")


static func get_platform_status_text() -> String:
	if is_native_available():
		return TranslationServer.translate("Notifications ready on this device.")
	return TranslationServer.translate("Available on iPhone and iPad")


static func should_show_pre_prompt(state: Dictionary) -> bool:
	if state.is_empty():
		return false
	var prefs: Dictionary = state.get("notification_prefs", {}) if state.get("notification_prefs") is Dictionary else {}
	if bool(prefs.get("prompt_shown", false)):
		return false
	var completed_n := (state.get("completed_levels", {}) as Dictionary).size() if state.get("completed_levels") is Dictionary else 0
	var dy: Dictionary = state.get("daily", {}) if state.get("daily") is Dictionary else {}
	var has_daily := str(dy.get("last_date", "")) != ""
	return completed_n >= 10 or has_daily


static func mark_pre_prompt_shown(state: Dictionary) -> void:
	if state.is_empty():
		return
	if not (state.get("notification_prefs") is Dictionary):
		state["notification_prefs"] = {"enabled": false, "daily_time": "19:00", "hearts_full": true, "prompt_shown": true}
	else:
		(state["notification_prefs"] as Dictionary)["prompt_shown"] = true


static func request_permission_if_native() -> bool:
	if not is_native_available():
		return false
	Engine.get_singleton("WordArkNative").call("requestNotificationPermission")
	return true


static func build_schedule_plan(state: Dictionary, today_date: String = "", now_unix: int = -1, hearts_full_unix: int = 0) -> Array[Dictionary]:
	var prefs: Dictionary = state.get("notification_prefs", {}) if state.get("notification_prefs") is Dictionary else {}
	if not bool(prefs.get("enabled", false)):
		return []
	var d_str := today_date if today_date != "" else Time.get_date_string_from_system(false)
	var base_unix := now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())
	var time_str := str(prefs.get("daily_time", "19:00"))
	var parts := time_str.split(":")
	var hh := clampi(int(parts[0]) if parts.size() >= 1 else 19, 0, 23)
	var mm := clampi(int(parts[1]) if parts.size() >= 2 else 0, 0, 59)

	# Cap strictly at MAX_PER_DAY = 1 entry per calendar date
	var plan: Array[Dictionary] = []
	var scheduled_dates := {}

	var daily_fire := base_unix + 3600
	if hearts_full_unix > base_unix and bool(prefs.get("hearts_full", true)):
		plan.append({
			"id": "word_ark_hearts_full_%s" % d_str,
			"date": d_str,
			"category": "hearts_full",
			"title": TranslationServer.translate("Hearts Full"),
			"body": TranslationServer.translate("Your hearts are full. Ready to sail!"),
			"fire_unix": hearts_full_unix,
		})
		scheduled_dates[d_str] = true

	if not scheduled_dates.has(d_str):
		plan.append({
			"id": "word_ark_daily_%s" % d_str,
			"date": d_str,
			"category": "daily_reminder",
			"title": TranslationServer.translate("Daily Rescue"),
			"body": TranslationServer.translate("Your Ark friends miss you — today's Daily Rescue is ready!"),
			"fire_unix": daily_fire,
			"hour": hh,
			"minute": mm,
		})
		scheduled_dates[d_str] = true

	return plan


func sync_schedule_from_game_manager() -> int:
	if not is_native_available():
		return 0
	var gm := get_node_or_null("/root/GameManager")
	if gm == null or not (gm.get("state") is Dictionary):
		return 0
	var st := gm.get("state") as Dictionary
	var singleton := Engine.get_singleton("WordArkNative")
	singleton.call("cancelAllNotifications")
	var hs := get_node_or_null("/root/HeartsService")
	var now_u := int(Time.get_unix_time_from_system())
	var hearts_u := 0
	if hs != null and not bool(hs.call("is_full")):
		hearts_u = now_u + maxi(int(hs.call("get_seconds_until_next")), 60)
	var plan := build_schedule_plan(st, "", now_u, hearts_u)
	for item in plan:
		singleton.call("scheduleNotification", str(item["id"]), str(item["title"]), str(item["body"]), int(item["fire_unix"]), str(item["category"]))
	return plan.size()
