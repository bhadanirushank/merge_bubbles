class_name BackdropsService
extends RefCounted

## Phase 9 Ark Backdrops customization helper (spec §6.8).
## Groups the 30 ThemeCatalog scenes by realm with unlock conditions and active state.


static func get_backdrops_by_realm(state: Dictionary) -> Dictionary:
	var unlocked: Array = state.get("unlocked_themes", [ThemeCatalog.DEFAULT_THEME_ID]) if state.get("unlocked_themes") is Array else [ThemeCatalog.DEFAULT_THEME_ID]
	var selected := ThemeCatalog.migrate_theme_id(str(state.get("selected_theme", ThemeCatalog.DEFAULT_THEME_ID)))
	var completed_n := (state.get("completed_levels", {}) as Dictionary).size() if state.get("completed_levels") is Dictionary else 0

	var grouped := {
		"ocean": [],
		"fire": [],
		"ice": [],
		"heaven": [],
	}
	for t in ThemeCatalog.all_themes():
		var kd := str(t.get("kingdom", "ocean"))
		if not grouped.has(kd):
			continue
		var tid := str(t.get("id", ""))
		var req := int(t.get("unlock_levels", 0))
		var is_unl := unlocked.has(tid) or completed_n >= req
		var d := t.duplicate(true)
		d["unlocked"] = is_unl
		d["selected"] = (tid == selected)
		d["remaining_levels"] = maxi(req - completed_n, 0)
		(grouped[kd] as Array).append(d)
	return grouped


static func select_backdrop(state: Dictionary, theme_id: String) -> bool:
	var canonical := ThemeCatalog.migrate_theme_id(theme_id)
	var unlocked: Array = state.get("unlocked_themes", [ThemeCatalog.DEFAULT_THEME_ID]) if state.get("unlocked_themes") is Array else []
	if not unlocked.has(canonical):
		return false
	state["selected_theme"] = canonical
	return true
