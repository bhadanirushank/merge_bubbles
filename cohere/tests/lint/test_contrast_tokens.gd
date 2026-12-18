extends RefCounted


func run_suite(_tree: SceneTree) -> Dictionary:
	var p := 0
	var f := 0
	var errs: Array[String] = []

	for pair in ArkTokens.get_contrast_pairs():
		var fg := pair["fg"] as Color
		var bg := pair["bg"] as Color
		var min_r := float(pair["min_ratio"])
		var ratio := ArkTokens.contrast_ratio(fg, bg)
		if ratio >= min_r:
			p += 1
		else:
			f += 1
			errs.append("Contrast failed for %s: %.2f < %.2f" % [str(pair["name"]), ratio, min_r])

	# Verify every realm tint surface meets WCAG AA >= 4.5:1 against TEXT_PRIMARY
	for realm_k in ArkTokens.REALM_TINTS.keys():
		var rt: Dictionary = ArkTokens.REALM_TINTS[realm_k]
		var surf := rt["surface"] as Color
		var r_primary := ArkTokens.contrast_ratio(ArkTokens.TEXT_PRIMARY, surf)
		if r_primary >= 4.5:
			p += 1
		else:
			f += 1
			errs.append("Realm '%s' surface fails TEXT_PRIMARY contrast: %.2f" % [realm_k, r_primary])

	return {"passed": p, "failed": f, "errors": errs}
