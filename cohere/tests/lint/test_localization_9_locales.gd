extends RefCounted


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	Localization.ensure_registered()
	OnboardingService.register_translations()

	var locales: Array[String] = []
	for entry in Localization.LANGUAGE_ENTRIES:
		locales.append(str(entry["locale"]))
	if locales.size() == 9:
		p += 1
	else:
		f += 1
		errs.append("Expected 9 supported locales, got %d" % locales.size())

	var required_keys := [
		"Ark",
		"Voyage",
		"Daily",
		"Journal",
		"Set Sail",
		"Daily Rescue",
		"Weekly Realm Festival",
		"Ark Supplies",
		"Daily Wheel",
		"Word Journal",
		"Settings",
		"Notifications",
		"Easy-Read Font",
		"Colorblind Patterns",
		"Reduce Motion",
		"Rescued!",
	]

	var missing_count := 0
	for loc in locales:
		TranslationServer.set_locale(loc)
		for key in required_keys:
			var translated := TranslationServer.translate(key)
			if loc != "en" and (translated == "" or translated == key):
				missing_count += 1
				errs.append("Missing translation for locale '%s' key '%s'" % [loc, key])
	TranslationServer.set_locale("en")
	if missing_count == 0:
		p += 1
	else:
		f += 1

	return {"passed": p, "failed": f, "errors": errs}
