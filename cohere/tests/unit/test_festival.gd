extends RefCounted

const FestivalScript := preload("res://ark/systems/festival/festival_service.gd")


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	# 1. ISO week mod 4 rotates across all 4 realms deterministically
	var realms: Array[String] = []
	for w in [1, 2, 3, 4]:
		realms.append(FestivalScript.get_realm_for_week(w))
	if realms[0] != realms[1] and realms[1] != realms[2] and realms[2] != realms[3] and realms[0] == FestivalScript.get_realm_for_week(5):
		p += 1
	else:
		f += 1
		errs.append("Weekly Festival realm must rotate mod 4 cleanly, got %s" % str(realms))

	# 2. Each week yields 10 deterministic valid level indices
	var lvls_a: Array[int] = FestivalScript.get_week_levels(2026, 51)
	var lvls_b: Array[int] = FestivalScript.get_week_levels(2026, 51)
	var valid := lvls_a.size() == 10 and lvls_a == lvls_b
	for idx in lvls_a:
		if idx < 0 or idx >= LevelRepository.count():
			valid = false
	if valid:
		p += 1
	else:
		f += 1
		errs.append("Festival week must provide 10 valid deterministic levels, got %d" % lvls_a.size())

	# 3. Completing stages grants x1.5 coin reward, prevents dup claim, awards badge at 10/10
	var st := SaveService.default_data(1700000000)
	var r0: Dictionary = FestivalScript.record_stage_completion(st, 2026, 51, 0, 60)
	var r0_dup: Dictionary = FestivalScript.record_stage_completion(st, 2026, 51, 0, 60)
	if bool(r0.get("ok", false)) and int(r0.get("reward_coins", 0)) == EconomyService.festival_reward(60) and int((st["festival"]["progress"] as Array).size()) == 1 and not bool(r0_dup.get("ok", false)):
		p += 1
	else:
		f += 1
		errs.append("Festival stage completion should award 1.5x coins once per stage, got %s" % str(r0))

	for s_i in range(1, 9):
		FestivalScript.record_stage_completion(st, 2026, 51, s_i, 60)
	var r_last: Dictionary = FestivalScript.record_stage_completion(st, 2026, 51, 9, 60)
	var wid := FestivalScript.format_week_id(2026, 51)
	if bool(r_last.get("festival_completed", false)) and (st["festival"]["completed_weeks"] as Array).has(wid):
		p += 1
	else:
		f += 1
		errs.append("Completing all 10 Festival stages must award badge for %s" % wid)

	# 4. Week rollover resets current progress while preserving completed_weeks badge history
	var summary_next: Dictionary = FestivalScript.get_status(st, 2026, 52)
	if (summary_next.get("progress", []) as Array).is_empty() and int(summary_next.get("badges_count", 0)) == 1:
		p += 1
	else:
		f += 1
		errs.append("New ISO week should reset stage progress while keeping earned badges")

	return {"passed": p, "failed": f, "errors": errs}
