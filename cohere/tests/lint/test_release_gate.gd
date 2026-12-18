extends RefCounted


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	# 1. Compliance report present
	if FileAccess.file_exists("res://docs/compliance-report.md") and FileAccess.get_file_as_string("res://docs/compliance-report.md").length() >= 150:
		p += 1
	else:
		f += 1
		errs.append("Missing res://docs/compliance-report.md")

	# 2. Export presets hygiene (bundle id, exclusions, Data Not Collected)
	var exp := FileAccess.get_file_as_string("res://export_presets.cfg") if FileAccess.file_exists("res://export_presets.cfg") else ""
	if exp.find("com.wordark.animalrescue") >= 0 and exp.find("tests/*, tools/*") >= 0 and exp.find("collects_data=false") >= 0:
		p += 1
	else:
		f += 1
		errs.append("export_presets.cfg missing required Word Ark bundle id / exclusions / privacy flag")

	# 3. Verify BrandConfig constants are non-empty for offline identity & expose expected TODO_FROM_JJ_* gates
	if BrandConfig.GAME_NAME == "Word Ark" and BrandConfig.PLAYER_ID_PREFIX == "WA-" and BrandConfig.BUNDLE_ID == "com.wordark.animalrescue":
		p += 1
	else:
		f += 1
		errs.append("BrandConfig product constants mismatch")

	# 4. Final report present
	if FileAccess.file_exists("res://docs/FINAL-REPORT.md") and FileAccess.get_file_as_string("res://docs/FINAL-REPORT.md").length() >= 200:
		p += 1
	else:
		f += 1
		errs.append("Missing res://docs/FINAL-REPORT.md")

	return {"passed": p, "failed": f, "errors": errs}
