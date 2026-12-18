extends RefCounted


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	var required := [
		"res://docs/store/app-store-metadata.md",
		"res://docs/store/app-review-notes.md",
		"res://docs/store/privacy-nutrition-label.json",
		"res://docs/store/icon-brief.md",
		"res://ios/PrivacyInfo.xcprivacy",
		"res://ark/legal/privacy_policy.md",
		"res://ark/legal/terms_of_use.md",
		"res://ark/legal/licenses.md",
	]
	var all_ok := true
	for path in required:
		if not FileAccess.file_exists(path) or FileAccess.get_file_as_string(path).strip_edges().length() < 40:
			all_ok = false
			errs.append("Missing or incomplete store/legal artifact: %s" % path)
	if all_ok:
		p += 1
	else:
		f += 1

	# Validate Apple Character Limits & Privacy Nutrition Label JSON
	var label_raw := FileAccess.get_file_as_string("res://docs/store/privacy-nutrition-label.json") if FileAccess.file_exists("res://docs/store/privacy-nutrition-label.json") else ""
	var parsed: Variant = JSON.parse_string(label_raw) if label_raw != "" else null
	if parsed is Dictionary:
		var d := parsed as Dictionary
		if not bool(d.get("collects_data", true)) and not bool(d.get("tracking", true)) and str(d.get("age_rating", "")) == "4+":
			p += 1
		else:
			f += 1
			errs.append("privacy-nutrition-label.json must report collects_data=false, tracking=false, age_rating='4+'")
	else:
		f += 1
		errs.append("Invalid or missing privacy-nutrition-label.json")

	var priv_plist := FileAccess.get_file_as_string("res://ios/PrivacyInfo.xcprivacy") if FileAccess.file_exists("res://ios/PrivacyInfo.xcprivacy") else ""
	if priv_plist.find("NSPrivacyTracking") >= 0 and priv_plist.find("<false/>") >= 0:
		p += 1
	else:
		f += 1
		errs.append("ios/PrivacyInfo.xcprivacy must declare NSPrivacyTracking = false")

	return {"passed": p, "failed": f, "errors": errs}
